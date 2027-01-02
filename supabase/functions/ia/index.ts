// ia — L'IA BRANCHÉE (v5.178, A871)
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
//   · `ask`    : prend un envoi (`ia_take` : qui appelle, en a-t-il le droit, plafond du jour — et CE QUI SERT
//                est-il encore ce que l'appareil a affiché, A874), déchiffre la
//                clé, envoie la demande au fournisseur et rend sa réponse TELLE QUELLE. Pour la tâche `lire`,
//                elle va chercher le RÉSUMÉ de la parution sur PubMed, l'ajoute à la demande et le rend avec
//                la réponse : c'est l'app qui retrouvera, à la lettre, chaque phrase citée. Depuis la v6.6 (A1043),
//                une lecture peut porter L'ARTICLE joint par l'utilisateur (`doc`) : son texte, extrait sur l'appareil,
//                remplace le résumé ; et, pour Claude, Gemini et ChatGPT, le PDF lui-même part avec (tableaux,
//                figures). Mistral ne reçoit que le texte. Rien de l'article n'est gardé.
//                Depuis la v6.7 (A1045), la tâche `mesh` : l'app envoie le titre d'un protocole et ses titres de
//                sections, l'IA rend un descripteur MeSH par sujet ; l'app le vérifie dans MeSH. Rien d'autre du texte.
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
// BORNES : corps de 200 Kio (14,5 Mo pour une lecture qui joint un article : PDF de 10 Mo au plus, texte de 90 000
// caractères au plus), demande de 120 000 caractères, réponse de 60 000 (au-delà : `coupe`, jamais une
// réponse tronquée en silence), 60 envois et 30 vérifications de clé par compte et par jour (`ia_take`,
// `ia_tick`, en SQL : la fonction n'a pas d'état), 120 s par envoi, 20 s par liste de modèles. Un appel que
// l'appareil abandonne (« Annuler », fenêtre fermée) est coupé chez le fournisseur (`req.signal`).
// CE QUI N'EST PAS BORNÉ ICI (A874, à éprouver avec une vraie clé) : la longueur de la réponse demandée à Mistral,
// Gemini et ChatGPT — chacun a son propre plafond par modèle, et un nombre écrit ici sans pouvoir l'essayer aurait
// pu rendre un modèle inutilisable.
//
// DÉPLOIEMENT (une fois, puis à chaque modification de ce dossier) :
//     supabase functions deploy ia --no-verify-jwt
//     supabase secrets set IA_KEY_SECRET="$(openssl rand -base64 32)"      (UNE FOIS — 32 octets en base64)
//     supabase secrets set APP_ORIGIN=https://<adresse de l'app>            (déjà posé pour `link-claim`)
// `IA_KEY_SECRET` N'EST PAS DANS LA BASE : une copie de la base ne livre aucune clé. LE CHANGER REND TOUTES
// LES CLÉS ILLISIBLES — chacun ressaisit la sienne (l'app le dit : « clé à ressaisir »). Sans lui, ou sans
// `APP_ORIGIN`, la fonction REFUSE (`config`), comme `link-claim` (A663) : jamais de repli silencieux.
// `--no-verify-jwt` N'EST PAS OBLIGATOIRE ICI (rectifié le 30/11/2026, mesuré sur deux projets) : la vérification qui
// compte est faite plus bas — un jeton invalide est refusé par PostgREST au premier appel, avant tout travail. Avec la
// vérification de la passerelle ACTIVÉE, une vraie session (jeton signé ES256) passe, la clé publishable aussi, et un
// jeton à la signature fausse est arrêté par la passerelle avant la fonction : les deux réglages marchent, l'activé
// ajoute une barrière. (`link-claim`, lui, exige `--no-verify-jwt` : son appelant n'a pas encore de compte.)
// SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY et SUPABASE_ANON_KEY sont fournies par la plateforme.
import { createClient } from 'npm:@supabase/supabase-js@2.45.4';
import { claudeAsk, claudeModels } from './claude.ts';
import { autreAsk, autreModels } from './autres.ts';
import type { Rep, RepModeles, Fic } from './claude.ts';
import { coffre, sceller, ouvrir, resume } from './outils.ts';
import { tic, consigne } from './veille.ts';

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
const TASKS = ['relire', 'lire', 'cas', 'quiz', 'mesh', 'aide', 'revue', 'proto'];   // `quiz` : A878 (les questions d'une révision) ; `mesh` : A1045 (le descripteur MeSH de chaque sujet d'un protocole — la demande ne porte que son titre et ses titres de sections)
const CAP = [15, 30, 60];        // A896 : les plafonds de demandes par jour qu'un niveau d'usage peut choisir
const AUTO = [3, 5, 10, 20];   // A894 : les plafonds de lecture d'office qu'un utilisateur peut régler (le même jeu que l'app et que `ia_take`)
const MODEL = /^[A-Za-z0-9._:\/-]{1,80}$/;
const KEY = /^[\x21-\x7e]{16,300}$/;          // imprimable, sans espace : la forme de toute clé d'API
const BEARER = /^Bearer [A-Za-z0-9._-]{20,4000}$/;
const PMID = /^[0-9]{1,9}$/;
const LIB = /^[A-Za-z0-9_-]{1,64}$/;   // A899 : l'identifiant d'une bibliothèque, tel que l'app l'écrit
const MAX_BODY = 200_000, MAX_PROMPT = 120_000, MAX_REP = 60_000;
// A1043 — L'ARTICLE JOINT. Son texte (extrait par l'appareil, c'est lui qui servira à vérifier les citations) et, au
// choix, le PDF en base64 : il commence par « %PDF- » (« JVBERi0 »), 10 Mo au plus une fois décodé.
const MAX_DOC = 90_000, MAX_PDF_B64 = Math.ceil(10 * 1024 * 1024 / 3) * 4, MAX_BODY_DOC = 14_500_000;
const B64 = /^[A-Za-z0-9+/]+={0,2}$/;
const PDF_OK = ['claude', 'gemini', 'openai'];   // ceux qui lisent un PDF joint ; Mistral : le texte seul
// v6.41 — CRÉER UNE AIDE AVEC L'IA (A1276-) : `aide` écrit l'aide d'après les sources jointes, `revue` la relit. Leurs
// sources : le texte (lu sur l'appareil, 120 000 caractères au plus ; vide si les fichiers sont des images) et, au choix,
// les fichiers eux-mêmes — 8 au plus, PDF ou images, 10 Mo décodés en tout, chez un fournisseur qui les lit. Une aide
// est longue : 32 000 tokens de sortie, une réponse de 200 000 caractères.
// v6.44 (A1288) : `proto` écrit un PROTOCOLE d'après les mêmes sources, sous les mêmes bornes qu'une aide.
const DOC_TASKS = ['lire', 'aide', 'revue', 'proto'], AIDE_TASKS = ['aide', 'revue', 'proto'];
const MAX_DOC_AIDE = 120_000, MAX_FICS = 8, MAX_REP_AIDE = 200_000;
const MIMES: Record<string, string> = { 'application/pdf': 'JVBERi0', 'image/png': 'iVBORw0KGgo', 'image/jpeg': '/9j/', 'image/webp': 'UklGR' };
// Le modèle proposé d'office à qui branche Claude ; pour les autres, l'app fait choisir dans la liste.
const DEFAUT: Record<string, string> = { claude: 'claude-opus-5-5' };

const modeles = (provider: string, cle: string, signal: AbortSignal): Promise<RepModeles> =>
  provider === 'claude' ? claudeModels(cle, signal) : autreModels(provider, cle, signal);
// A1301 : `fixe` — le texte des sources d'une aide, qui ne change pas d'un tour de questions à l'autre. Il passe AVANT la
// demande (qui, elle, grandit de nos échanges) : le début de la demande est identique d'un tour à l'autre, et le
// fournisseur peut le relire en cache (Claude : marqué ; OpenAI, Gemini : d'eux-mêmes sur un début identique).
const demander = (provider: string, cle: string, model: string, prompt: string, signal: AbortSignal, pdf?: string | Fic[], max?: number, fixe?: string): Promise<Rep> =>
  provider === 'claude' ? claudeAsk(cle, model, prompt, signal, pdf, max, fixe) : autreAsk(provider, cle, model, fixe ? fixe + '\n\n' + prompt : prompt, signal, pdf);
// L'appareil qui abandonne coupe l'appel au fournisseur ; au-delà du délai, la fonction abandonne d'elle-même.
const jusqua = (req: Request, ms: number) => AbortSignal.any([req.signal, AbortSignal.timeout(ms)]);
// A1300 : une aide, une revue, un protocole s'écrivent jusqu'à 380 s (la fonction en vit 400 au plus hors offre gratuite) ;
// la ligne reste vivante par un espace toutes les `POULS_MS`.
const AIDE_MS = 380_000, POULS_MS = 15_000;
// Le statut HTTP d'un refus : l'app lit `err`, le statut sert aux journaux et aux outils.
const STATUT: Record<string, number> = { refuse: 403, regle: 403, niveau: 403, bibliotheque: 403, cle: 409, modele: 409, change: 409, deja: 409, plafond: 429, plafond_auto: 429, resume: 424, debit: 429,
  refus: 422, coupe: 422, lecture: 422, demande: 422, fournisseur: 502 };

// A898 — LA CLÉ QUI SERT : celle du compte (liée au compte et au fournisseur) ou celle de l'établissement (liée à
// « etab » et au fournisseur : une ligne recopiée d'une table à l'autre ne s'ouvre pas).
// deno-lint-ignore no-explicit-any
async function cleQuiSert(adm: any, k: CryptoKey, uid: string, p: string, src: string): Promise<string | null> {
  if (src === 'etab') {
    const { data } = await adm.from('ai_org_key').select('key_enc').eq('provider', p).maybeSingle();
    return data?.key_enc ? await ouvrir(k, 'etab', p, data.key_enc) : null;
  }
  const { data } = await adm.from('ai_keys').select('key_enc').eq('user_id', uid).eq('provider', p).maybeSingle();
  return data?.key_enc ? await ouvrir(k, uid, p, data.key_enc) : null;
}
// Deux chaînes sont-elles égales — sans que la durée de la réponse dise où elles diffèrent.
function memes(a: string, b: string): boolean {
  const x = new TextEncoder().encode(a), y = new TextEncoder().encode(b);
  let d = x.length ^ y.length;
  for (let i = 0; i < Math.max(x.length, y.length); i++) d |= (x[i % (x.length || 1)] ?? 0) ^ (y[i % (y.length || 1)] ?? 0);
  return d === 0;
}

// A2222 : la clé de réservation d'une demande — même jeu de formes que la base (`ia_resa`), et la bonne pour l'usage.
const CLE: Record<string, RegExp> = { lire: /^lire:(pm:\d{1,9}|fx:(has|afmu):[A-Za-z0-9_.]{3,24})$/, cas: /^cas:\d{4}-\d{1,2}:(urg|reg|smur)$/,
  aide: /^ecrire:[A-Za-z0-9_-]{1,64}$/, proto: /^ecrire:[A-Za-z0-9_-]{1,64}$/ };

Deno.serve(async (req: Request) => {
  const CORS = corsFor(req);
  const json = (o: unknown, status = 200) =>
    new Response(JSON.stringify(o), { status, headers: { ...CORS, 'content-type': 'application/json' } });
  const non = (err: string, plus: Record<string, unknown> = {}) => json({ ok: false, err, ...plus }, STATUT[err] ?? 400);
  if (req.method === 'OPTIONS') return new Response('ok', { headers: CORS });
  if (req.method !== 'POST') return json({ ok: false, err: 'method' }, 405);
  const anon = Deno.env.get('SUPABASE_ANON_KEY'), k = await coffre();
  if (!ORIGINS.length || !anon || !k) {
    console.error('ia : configuration incomplète —', !ORIGINS.length ? 'APP_ORIGIN manquant' : !anon ? 'SUPABASE_ANON_KEY manquante' : 'IA_KEY_SECRET absent ou mal formé (32 octets en base64)');
    return json({ ok: false, err: 'config' }, 503);
  }
  // A897 — LA TÂCHE DE VEILLE (app fermée). Ce n'est pas un compte qui appelle : c'est la base, à heure fixe, avec un
  // secret que seuls elle et cette fonction connaissent (`VEILLE_SECRET`, 32 caractères au moins). Sans ce secret posé,
  // la porte n'existe pas. La comparaison ne dit rien par sa durée. La tâche répond tout de suite et travaille ensuite
  // (`EdgeRuntime.waitUntil`) : l'appelant n'attend pas, et un passage dure ce que dure une fonction.
  const sv = req.headers.get('x-veille-secret');
  if (sv !== null) {
    const attendu = Deno.env.get('VEILLE_SECRET') ?? '';
    if (attendu.length < 32 || !memes(sv, attendu)) return json({ ok: false, err: 'refuse' }, 401);
    const adm = createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!, OPTS);
    const travail = tic({
      rpc: (fn, args) => adm.rpc(fn, args),
      cleDe: (uid, p, src) => cleQuiSert(adm, k, uid, p, src),
      demander,
    }, Date.now() + 110_000).catch(() => { console.error('veille : le passage a échoué'); return { faits: ['erreur'] }; });
    const bord = (globalThis as { EdgeRuntime?: { waitUntil?: (p: Promise<unknown>) => void } }).EdgeRuntime;
    if (bord?.waitUntil) { bord.waitUntil(travail); return json({ ok: true }, 202); }
    return json({ ok: true, n: (await travail).faits.length });
  }
  const auth = req.headers.get('authorization') ?? '';
  if (!BEARER.test(auth)) return json({ ok: false, err: 'refuse' }, 401);
  if (Number(req.headers.get('content-length') ?? '0') > MAX_BODY_DOC) return json({ ok: false, err: 'bad_request' }, 400);
  let body: Record<string, unknown>, long = false;
  try {
    const raw = await req.text();
    if (raw.length > MAX_BODY_DOC) return json({ ok: false, err: 'bad_request' }, 400);
    long = raw.length > MAX_BODY;
    body = JSON.parse(raw);
  } catch { return json({ ok: false, err: 'bad_request' }, 400); }
  if (!body || typeof body !== 'object') return json({ ok: false, err: 'bad_request' }, 400);
  // A1043 : seule une demande qui joint des sources (lecture d'un article, aide écrite ou relue) dépasse 200 Kio.
  if (long && !(body.a === 'ask' && DOC_TASKS.includes(String(body.task)) && body.doc && typeof body.doc === 'object')) return json({ ok: false, err: 'bad_request' }, 400);
  const a = String(body.a ?? ''), provider = String(body.provider ?? '');

  const url = Deno.env.get('SUPABASE_URL')!, svc = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
  // DEUX clients : celui de L'APPELANT (son jeton — PostgREST dit qui il est) et celui de la clé de service.
  const moi = createClient(url, anon, { ...OPTS, global: { headers: { Authorization: auth } } });
  const admin = createClient(url, svc, OPTS);
  const cleDe = (uid: string, p: string, src = 'perso') => cleQuiSert(admin, k, uid, p, src);
  // A898 : `scope: 'etab'` — la clé de L'ÉTABLISSEMENT. Les mêmes gestes (vérifier, ranger, relire les modèles), pour
  // l'administrateur de l'application seul : `ia_etab_tick` le dit, avec SON jeton.
  const etab = body.scope === 'etab';
  if (body.scope !== undefined && body.scope !== 'etab') return json({ ok: false, err: 'bad_request' }, 400);

  if (a === 'key' || a === 'models') {
    if (!PROVIDERS.includes(provider)) return json({ ok: false, err: 'bad_request' }, 400);
    // A874 : `ia_tick` dit qui appelle ET compte la vérification — avant tout appel à un fournisseur.
    const me = await moi.rpc(etab ? 'ia_etab_tick' : 'ia_tick');
    if (me.error) return json({ ok: false, err: 'refuse' }, 401);
    if (me.data?.ok !== true || !me.data.uid) return non(String(me.data?.err ?? 'refuse'));
    const uid = String(me.data.uid);
    if (a === 'models') {
      const cle = await cleDe(uid, provider, etab ? 'etab' : 'perso');
      if (!cle) return non('cle');
      const m = await modeles(provider, cle, jusqua(req, 20_000));
      return m.ok ? json({ ok: true, models: m.models.filter((x) => MODEL.test(x)).slice(0, 80) }) : non(m.err);
    }
    const cle = String(body.key ?? '').trim();
    if (!KEY.test(cle)) return json({ ok: false, err: 'bad_request' }, 400);
    if (!etab) {   // A898 : l'établissement peut ne pas permettre la clé personnelle, ou ne pas admettre ce fournisseur — refusé avant de la faire vérifier
      const r = await moi.rpc('ia_me'), E = (r.data?.etab ?? null) as { perso?: boolean; four?: unknown } | null;
      if (E && (E.perso === false || (Array.isArray(E.four) && !E.four.includes(provider)))) return non('regle');
    }
    const m = await modeles(provider, cle, jusqua(req, 20_000));   // le fournisseur dit si la clé vaut — avant de rien ranger
    if (!m.ok) return non(m.err);
    const liste = m.models.filter((x) => MODEL.test(x)).slice(0, 80);
    const model = liste.includes(DEFAUT[provider]) ? DEFAUT[provider] : null;
    const put = etab
      ? await admin.rpc('ia_etab_put_srv', { p_provider: provider, p_enc: await sceller(k, 'etab', provider, cle), p_hint: cle.slice(-4), p_model: model })
      : await admin.rpc('ia_key_put_srv', { p_uid: uid, p_provider: provider,
        p_enc: await sceller(k, uid, provider, cle), p_hint: cle.slice(-4), p_model: model });
    if (put.error) { console.error('ia : écriture de la clé refusée'); return json({ ok: false, err: 'serveur' }, 500); }
    return json({ ok: true, hint: cle.slice(-4), model, models: liste });
  }

  if (a === 'ask') {
    const task = String(body.task ?? ''), prompt = typeof body.prompt === 'string' ? body.prompt : '';
    const pmid = String(body.pmid ?? ''), vu = String(body.model ?? '');
    // A894 : `auto` = une lecture D'OFFICE (l'appareil l'envoie sans geste) ; sa valeur est le plafond du jour réglé par
    // l'utilisateur. Jeu fermé, et seulement pour l'usage « lire » : toute autre forme est une requête mal faite.
    const auto = body.auto === undefined || body.auto === null ? null : Number(body.auto);
    // A896 : `cap` = le plafond de demandes par jour choisi par le compte (son niveau d'usage). Jeu fermé.
    const cap = body.cap === undefined || body.cap === null ? null : Number(body.cap);
    // A1043 : l'article joint. Une lecture qui en porte un n'a pas besoin de numéro PubMed (une recommandation de la HAS).
    const doc = body.doc === undefined || body.doc === null ? null : body.doc as Record<string, unknown>;
    let art = '', pdf = '';
    const fic: Fic[] = [];
    const aideT = AIDE_TASKS.includes(task);
    if (aideT && (doc === null || body.auto !== undefined && body.auto !== null)) return json({ ok: false, err: 'bad_request' }, 400);   // une aide s'écrit et se relit toujours d'après ses sources, jamais d'office
    if (doc !== null) {
      if (!DOC_TASKS.includes(task) || typeof doc !== 'object' || typeof doc.t !== 'string' || body.auto !== undefined && body.auto !== null) return json({ ok: false, err: 'bad_request' }, 400);
      art = doc.t.replace(/[\u0000-\u0008\u000b\u000c\u000e-\u001f\u007f]/g, ' ').trim();
      if (aideT ? art.length > MAX_DOC_AIDE : (art.length < 200 || art.length > MAX_DOC)) return json({ ok: false, err: 'bad_request' }, 400);
      if (doc.pdf !== undefined && doc.pdf !== null) {
        const b = doc.pdf;
        if (aideT || typeof b !== 'string' || b.length > MAX_PDF_B64 || b.length % 4 || !b.startsWith('JVBERi0') || !B64.test(b)) return json({ ok: false, err: 'bad_request' }, 400);
        pdf = b;
      }
      if (doc.f !== undefined && doc.f !== null) {   // v6.41 : les fichiers d'une aide
        const L = doc.f;
        if (!aideT || !Array.isArray(L) || !L.length || L.length > MAX_FICS) return json({ ok: false, err: 'bad_request' }, 400);
        let tot = 0;
        for (const x of L) {
          const m = x && typeof x === 'object' ? String((x as Fic).m ?? '') : '', b = x && typeof x === 'object' ? (x as Fic).b : null;
          if (!Object.prototype.hasOwnProperty.call(MIMES, m) || typeof b !== 'string' || b.length % 4 || !b.startsWith(MIMES[m]) || !B64.test(b)) return json({ ok: false, err: 'bad_request' }, 400);
          tot += b.length; fic.push({ m, b });
        }
        if (tot > MAX_PDF_B64) return json({ ok: false, err: 'bad_request' }, 400);
      }
      if (aideT && art.length < 200 && !fic.length) return json({ ok: false, err: 'bad_request' }, 400);   // ni texte ni fichier : rien à lire
    }
    if (!TASKS.includes(task) || !prompt.trim() || prompt.length > MAX_PROMPT || (task === 'lire' && !art && !PMID.test(pmid)) || (pmid && !PMID.test(pmid))
        || !PROVIDERS.includes(provider) || !MODEL.test(vu) || (auto !== null && (task !== 'lire' || !AUTO.includes(auto)))
        || (cap !== null && !CAP.includes(cap)))
      return json({ ok: false, err: 'bad_request' }, 400);
    // A874 : `provider` et `model` sont ce que L'APPAREIL A AFFICHÉ (« part chez … ») ; s'ils ne servent plus : `change`.
    // Les arguments facultatifs ne partent que s'ils servent : devant un schéma d'avant (sans `p_cap`), la demande est
    // rejouée sans plafond choisi — l'app tient le sien de son côté ; le plafond de la lecture d'office reste tenu.
    const args: Record<string, unknown> = { p_provider: provider, p_model: vu };
    if (auto !== null) args.p_auto = auto;
    if (cap !== null) args.p_cap = cap;
    // A899 : la bibliothèque de l'élément, quand l'app la déclare — la base refuse si elle est fermée à l'IA.
    const lib = typeof body.lib === 'string' && LIB.test(body.lib) ? body.lib : null;
    if (body.lib !== undefined && body.lib !== null && lib === null) return json({ ok: false, err: 'bad_request' }, 400);
    if (lib !== null) args.p_lib = lib;
    // A2222 : la réservation, quand l'app en déclare une — un autre appareil du compte fait déjà cette demande : `deja`.
    const resa = body.cle === undefined || body.cle === null ? null : String(body.cle);
    if (resa !== null && !(Object.hasOwn(CLE, task) && CLE[task].test(resa))) return json({ ok: false, err: 'bad_request' }, 400);
    if (resa !== null) args.p_cle = resa;
    let tk = await moi.rpc('ia_take', args);
    if (tk.error && resa !== null) { delete args.p_cle; tk = await moi.rpc('ia_take', args); }   // un schéma d'avant : rien n'y est réservé
    if (tk.error && lib !== null) { delete args.p_lib; tk = await moi.rpc('ia_take', args); }   // un schéma d'avant : la règle n'y existe pas encore
    if (tk.error && cap !== null) tk = await moi.rpc('ia_take', { p_provider: provider, p_model: vu, ...(auto !== null ? { p_auto: auto } : {}) });
    if (tk.error) return json({ ok: false, err: 'refuse' }, 401);
    if (tk.data?.ok !== true) return non(String(tk.data?.err ?? 'refuse'), { ...(tk.data?.fait === true ? { fait: true } : {}), ...(Number.isFinite(tk.data?.a) ? { a: tk.data.a } : {}), ...(Number.isFinite(tk.data?.max) ? { max: tk.data.max } : {}), ...(Number.isFinite(tk.data?.n) ? { n: tk.data.n } : {}) });   // A894 : le compte des lectures d'office, quand c'est lui qui refuse
    const uid = String(tk.data.uid), p = String(tk.data.provider), model = String(tk.data.model);
    const compte = { n: tk.data.n, max: tk.data.max, ...(Number.isFinite(tk.data.a) ? { a: tk.data.a } : {}) };   // l'envoi est PRIS : tout refus qui suit le dit, l'app tient son compte
    // A898 : la clé qui sert est celle que la base a désignée (`src`) — celle du compte, ou celle de l'établissement.
    const src = tk.data.src === 'etab' ? 'etab' : 'perso';
    // Rendue quand la demande échoue, et après l'écriture d'un texte (il peut demander un second tour). Après une lecture ou
    // un cas réussis, elle tient jusqu'au bout de ses dix minutes : le temps que le résultat arrive au compte.
    const rend = async () => { if ('p_cle' in args) try { await admin.rpc('ia_resa_rend_srv', { p_uid: uid, p_cle: args.p_cle }); } catch { /* elle expire seule */ } };
    const perdu = async (err: string) => { await rend(); return non(err, compte); };
    const cle = PROVIDERS.includes(p) && MODEL.test(model) ? await cleDe(uid, p, src) : null;
    if (!cle) return await perdu('cle');
    // LA CONSIGNE DE L'ÉTABLISSEMENT est ajoutée ICI, par le serveur : l'appareil ne peut pas l'omettre.
    const cons = consigne(tk.data.cons, task);
    let abs = '';
    if (task === 'lire' && !art) { abs = await resume(pmid); if (!abs) return await perdu('resume'); }
    // A1043 : l'article remplace le résumé. Le PDF ne part que chez un fournisseur qui le lit.
    // v6.41 : de même les fichiers d'une aide ; chez Mistral, le texte seul — et sans texte, il n'y a rien à lire.
    const envoiePdf = PDF_OK.includes(p) && (!!pdf || fic.length > 0);
    if (aideT && !envoiePdf && art.length < 200) return await perdu('lecture');
    const fin = async (): Promise<[Record<string, unknown>, number]> => {
    const fixe = aideT ? (art ? '=== SOURCES (jointes par l’utilisateur, texte lu sur son appareil) ===\n' + art : '') : undefined;   // '' : des fichiers seuls, le dernier marqué
    const r = await demander(p, cle, model, prompt + cons + (abs ? '\n\n=== RÉSUMÉ DE LA PARUTION (PubMed) ===\n' + abs : '')
      + (art && !aideT ? '\n\n=== ARTICLE (joint par l’utilisateur) ===\n' + art : ''),
      jusqua(req, aideT ? AIDE_MS : 120_000), envoiePdf ? (fic.length ? fic : pdf) : undefined, aideT ? 32_000 : undefined, fixe);
    if (!r.ok) return [{ ok: false, err: r.err, ...compte }, STATUT[r.err] ?? 400];
    // A896 : les tokens de cette réponse, tels que le fournisseur les rend — additionnés au jour du compte. Un échec ici
    // ne prive pas de la réponse (le compte des tokens est une information, pas une barrière).
    const tin = Number.isFinite(r.tin) ? Math.max(0, Math.floor(r.tin as number)) : 0, tout = Number.isFinite(r.tout) ? Math.max(0, Math.floor(r.tout as number)) : 0;
    if (tin || tout) { try { await admin.rpc('ia_tok_srv', { p_uid: uid, p_in: tin, p_out: tout, ...(src === 'etab' ? { p_etab: true } : {}) }); } catch { /* compte non tenu */ } }
    if (r.text.length > (aideT ? MAX_REP_AIDE : MAX_REP)) return [{ ok: false, err: 'coupe', ...compte }, STATUT.coupe];
    return [{ ok: true, text: r.text, provider: p, model, src, ...compte, ...(tin || tout ? { tin, tout } : {}), ...(abs ? { abs } : {}), ...(art ? { art: true, pdf: envoiePdf } : {}) }, 200];
    };
    if (!aideT) { let r: [Record<string, unknown>, number] | null = null; try { r = await fin(); } finally { if (!r || r[0].ok !== true) await rend(); } return json(r[0], r[1]); }
    // A1300 — ÉCRIRE UNE AIDE PREND PLUS DE 150 s. La plateforme coupe une requête restée MUETTE 150 s (« request idle
    // timeout », 504) : l'aide écrite après les questions de l'IA, longue, n'arrivait jamais. La réponse part donc tout de
    // suite (200) et garde la ligne vivante par un espace toutes les 15 s ; le JSON suit, que les espaces de tête ne
    // gênent pas (`JSON.parse` les ignore). Le statut est 200 même pour un refus : l'app lit `err`, jamais le statut.
    // La durée totale reste bornée par celle d'une fonction (150 s sur l'offre gratuite de Supabase, 400 s au-delà).
    const enc = new TextEncoder();
    const flux = new ReadableStream<Uint8Array>({
      async start(c) {
        let vif = true;
        const pouls = setInterval(() => { if (vif) try { c.enqueue(enc.encode(' ')); } catch { vif = false; } }, POULS_MS);
        try { c.enqueue(enc.encode(' ')); } catch { vif = false; }
        let o: Record<string, unknown>;
        try { o = (await fin())[0]; } catch { console.error('ia : erreur inattendue (aide)'); o = { ok: false, err: 'fournisseur', ...compte }; }
        clearInterval(pouls); await rend();
        if (vif) try { c.enqueue(enc.encode(JSON.stringify(o))); c.close(); } catch { /* l'appareil est parti */ }
      },
    });
    return new Response(flux, { status: 200, headers: { ...CORS, 'content-type': 'application/json', 'cache-control': 'no-store' } });
  }
  return json({ ok: false, err: 'bad_request' }, 400);
});
