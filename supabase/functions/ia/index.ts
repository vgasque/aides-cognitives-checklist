// ia — L'IA BRANCHÉE (v5.173, A865)
//
// LA SEULE PIÈCE DU PROJET QUI PARLE À UN FOURNISSEUR D'IA. L'app ne le fait jamais : sa CSP ne s'ouvre à
// aucun d'eux (une origine de plus dans `connect-src` serait une sortie de plus pour des données volées),
// et une clé d'IA gardée sur un appareil se lirait depuis n'importe quel script de la page.
//
// CE QU'ELLE FAIT, ET RIEN D'AUTRE — trois actions, toutes pour le compte CONNECTÉ :
//   · `key`    : reçoit la clé d'un fournisseur, la fait VÉRIFIER par lui (la liste de ses modèles), la
//                CHIFFRE (AES-GCM, secret `IA_KEY_SECRET`, liée au compte et au fournisseur) et la range.
//                Elle rend les 4 derniers caractères et la liste des modèles — jamais la clé ;
//   · `models` : relit la liste des modèles d'un fournisseur déjà branché ;
//   · `ask`    : prend un envoi (`ia_take` : qui appelle, en a-t-il le droit, plafond du jour), déchiffre la
//                clé, envoie la demande au fournisseur et rend sa réponse TELLE QUELLE. Pour la tâche `lire`,
//                elle va chercher le RÉSUMÉ de la parution sur PubMed, l'ajoute à la demande et le rend avec
//                la réponse : c'est l'app qui retrouvera, à la lettre, chaque phrase citée.
//
// CE QU'ELLE NE FAIT PAS :
//   · elle ne décide de rien et ne contrôle pas la réponse — le contrôle (format fermé, citations
//     retrouvées mot pour mot, aucune valeur chiffrée de l'IA) reste dans l'app, le même que pour une
//     réponse collée à la main ;
//   · elle ne garde RIEN : ni la demande, ni la réponse, ni le titre de l'élément. Elle ne les écrit pas
//     non plus dans ses journaux (seule la CLASSE d'une erreur y paraît) ;
//   · elle ne lit aucune identité dans le corps de la requête : `ia_me` et `ia_take` sont appelées AVEC LE
//     JETON DE L'APPELANT, c'est PostgREST qui vérifie sa signature et dit qui il est ;
//   · elle n'appelle aucune adresse reçue : quatre hôtes de fournisseurs et PubMed, écrits ici en dur.
//
// UN APPAREIL TEMPORAIRE (A647) est refusé par `ia_me` et `ia_take` : il ne branche rien et n'envoie rien.
//
// BORNES : corps de 200 Kio, demande de 120 000 caractères, réponse rendue de 60 000, 60 envois par compte
// et par jour (`ia_max`, en SQL : la fonction n'a pas d'état), 120 s par appel au fournisseur.
//
// DÉPLOIEMENT (une fois, puis à chaque modification de ce dossier) :
//     supabase functions deploy ia --no-verify-jwt
//     supabase secrets set IA_KEY_SECRET="$(openssl rand -base64 32)"      (UNE FOIS — 32 octets en base64)
//     supabase secrets set APP_ORIGIN=https://<adresse de l'app>            (déjà posé pour `link-claim`)
// `IA_KEY_SECRET` N'EST PAS DANS LA BASE : une copie de la base ne livre aucune clé. LE CHANGER REND TOUTES
// LES CLÉS ILLISIBLES — chacun ressaisit la sienne (l'app le dit : « clé à ressaisir »). Sans lui, ou sans
// `APP_ORIGIN`, la fonction REFUSE (`config`), comme `link-claim` (A663) : jamais de repli silencieux.
// `--no-verify-jwt` : la passerelle ne sait pas lire les clés publishable, et la vérification qui compte
// est faite plus bas — un jeton invalide est refusé par PostgREST au premier appel, avant tout travail.
// SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY et SUPABASE_ANON_KEY sont fournies par la plateforme.
import { createClient } from 'npm:@supabase/supabase-js@2.45.4';
import { claudeAsk, claudeModels } from './claude.ts';
import { autreAsk, autreModels } from './autres.ts';
import type { Rep, RepModeles } from './claude.ts';
import { coffre, sceller, ouvrir, resume } from './outils.ts';

const ORIGINS = (Deno.env.get('APP_ORIGIN') ?? '').split(',')
  .map((o) => o.trim().replace(/\/+$/, '')).filter((o) => o && o !== '*');
const corsFor = (req: Request) => {
  const o = req.headers.get('origin') ?? '';
  const allow = ORIGINS.includes(o) ? o : ORIGINS[0];   // A663 : jamais `*`
  return {
    ...(allow ? { 'Access-Control-Allow-Origin': allow } : {}), 'Vary': 'Origin',
    'Access-Control-Allow-Headers': 'authorization, apikey, content-type, x-client-info',
    'Access-Control-Allow-Methods': 'POST, OPTIONS',
  };
};
const OPTS = { auth: { persistSession: false, autoRefreshToken: false } };
const PROVIDERS = ['claude', 'mistral', 'gemini', 'openai'];
const TASKS = ['relire', 'lire', 'cas'];
const MODEL = /^[A-Za-z0-9._:\/-]{1,80}$/;
const KEY = /^[\x21-\x7e]{16,300}$/;          // imprimable, sans espace : la forme de toute clé d'API
const BEARER = /^Bearer [A-Za-z0-9._-]{20,4000}$/;
const PMID = /^[0-9]{1,9}$/;
const MAX_BODY = 200_000, MAX_PROMPT = 120_000, MAX_REP = 60_000;
// Le modèle proposé d'office à qui branche Claude ; pour les autres, l'app fait choisir dans la liste.
const DEFAUT: Record<string, string> = { claude: 'claude-opus-5-5' };

const modeles = (provider: string, cle: string): Promise<RepModeles> =>
  provider === 'claude' ? claudeModels(cle) : autreModels(provider, cle);
const demander = (provider: string, cle: string, model: string, prompt: string): Promise<Rep> =>
  provider === 'claude' ? claudeAsk(cle, model, prompt) : autreAsk(provider, cle, model, prompt);
// Le statut HTTP d'un refus : l'app lit `err`, le statut sert aux journaux et aux outils.
const STATUT: Record<string, number> = { refuse: 403, cle: 409, modele: 409, plafond: 429, resume: 424, debit: 429,
  refus: 422, coupe: 422, demande: 422, fournisseur: 502 };

Deno.serve(async (req: Request) => {
  const CORS = corsFor(req);
  const json = (o: unknown, status = 200) =>
    new Response(JSON.stringify(o), { status, headers: { ...CORS, 'content-type': 'application/json' } });
  const non = (err: string) => json({ ok: false, err }, STATUT[err] ?? 400);
  if (req.method === 'OPTIONS') return new Response('ok', { headers: CORS });
  if (req.method !== 'POST') return json({ ok: false, err: 'method' }, 405);
  const anon = Deno.env.get('SUPABASE_ANON_KEY'), k = await coffre();
  if (!ORIGINS.length || !anon || !k) {
    console.error('ia : configuration incomplète —', !ORIGINS.length ? 'APP_ORIGIN manquant' : !anon ? 'SUPABASE_ANON_KEY manquante' : 'IA_KEY_SECRET absent ou mal formé (32 octets en base64)');
    return json({ ok: false, err: 'config' }, 503);
  }
  const auth = req.headers.get('authorization') ?? '';
  if (!BEARER.test(auth)) return json({ ok: false, err: 'refuse' }, 401);
  if (Number(req.headers.get('content-length') ?? '0') > MAX_BODY) return json({ ok: false, err: 'bad_request' }, 400);
  let body: Record<string, unknown>;
  try {
    const raw = await req.text();
    if (raw.length > MAX_BODY) return json({ ok: false, err: 'bad_request' }, 400);
    body = JSON.parse(raw);
  } catch { return json({ ok: false, err: 'bad_request' }, 400); }
  if (!body || typeof body !== 'object') return json({ ok: false, err: 'bad_request' }, 400);
  const a = String(body.a ?? ''), provider = String(body.provider ?? '');

  const url = Deno.env.get('SUPABASE_URL')!, svc = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
  // DEUX clients : celui de L'APPELANT (son jeton — PostgREST dit qui il est) et celui de la clé de service.
  const moi = createClient(url, anon, { ...OPTS, global: { headers: { Authorization: auth } } });
  const admin = createClient(url, svc, OPTS);
  const cleDe = async (uid: string, p: string): Promise<string | null> => {
    const { data } = await admin.from('ai_keys').select('key_enc').eq('user_id', uid).eq('provider', p).maybeSingle();
    return data?.key_enc ? await ouvrir(k, uid, p, data.key_enc) : null;
  };

  if (a === 'key' || a === 'models') {
    if (!PROVIDERS.includes(provider)) return json({ ok: false, err: 'bad_request' }, 400);
    const me = await moi.rpc('ia_me');
    if (me.error || me.data?.ok !== true) return json({ ok: false, err: 'refuse' }, 401);
    if (me.data.poste === true || !me.data.uid) return non('refuse');
    const uid = String(me.data.uid);
    if (a === 'models') {
      const cle = await cleDe(uid, provider);
      if (!cle) return non('cle');
      const m = await modeles(provider, cle);
      return m.ok ? json({ ok: true, models: m.models.filter((x) => MODEL.test(x)).slice(0, 80) }) : non(m.err);
    }
    const cle = String(body.key ?? '').trim();
    if (!KEY.test(cle)) return json({ ok: false, err: 'bad_request' }, 400);
    const m = await modeles(provider, cle);   // le fournisseur dit si la clé vaut — avant de rien ranger
    if (!m.ok) return non(m.err);
    const liste = m.models.filter((x) => MODEL.test(x)).slice(0, 80);
    const model = liste.includes(DEFAUT[provider]) ? DEFAUT[provider] : null;
    const put = await admin.rpc('ia_key_put_srv', { p_uid: uid, p_provider: provider,
      p_enc: await sceller(k, uid, provider, cle), p_hint: cle.slice(-4), p_model: model });
    if (put.error) { console.error('ia : écriture de la clé refusée'); return json({ ok: false, err: 'serveur' }, 500); }
    return json({ ok: true, hint: cle.slice(-4), model, models: liste });
  }

  if (a === 'ask') {
    const task = String(body.task ?? ''), prompt = typeof body.prompt === 'string' ? body.prompt : '';
    const pmid = String(body.pmid ?? '');
    if (!TASKS.includes(task) || !prompt.trim() || prompt.length > MAX_PROMPT || (task === 'lire' && !PMID.test(pmid)))
      return json({ ok: false, err: 'bad_request' }, 400);
    const tk = await moi.rpc('ia_take');
    if (tk.error) return json({ ok: false, err: 'refuse' }, 401);
    if (tk.data?.ok !== true) return non(String(tk.data?.err ?? 'refuse'));
    const uid = String(tk.data.uid), p = String(tk.data.provider), model = String(tk.data.model);
    const cle = PROVIDERS.includes(p) && MODEL.test(model) ? await cleDe(uid, p) : null;
    if (!cle) return non('cle');
    let abs = '';
    if (task === 'lire') { abs = await resume(pmid); if (!abs) return non('resume'); }
    const r = await demander(p, cle, model, abs ? prompt + '\n\n=== RÉSUMÉ DE LA PARUTION (PubMed) ===\n' + abs : prompt);
    if (!r.ok) return non(r.err);
    return json({ ok: true, text: r.text.slice(0, MAX_REP), provider: p, model, n: tk.data.n, max: tk.data.max, ...(abs ? { abs } : {}) });
  }
  return json({ ok: false, err: 'bad_request' }, 400);
});
