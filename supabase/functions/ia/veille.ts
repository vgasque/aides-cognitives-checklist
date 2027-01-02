// ia/veille.ts — LA VEILLE APP FERMÉE (v5.190, A897)
//
// Appelée par la tâche planifiée du serveur (`supabase/veille-cron.sql`), jamais par un appareil. Pour chaque compte
// dont le rendez-vous est passé, elle EXÉCUTE la demande que l'app a préparée (`veille_jobs.plan`) :
//   · CHERCHER — pour chaque élément suivi, les deux requêtes PubMed telles que l'app les a écrites (la sienne, et celle
//     des recommandations), puis le titre, la revue, la date et le type des parutions trouvées ;
//   · LIRE (paliers 2 et 3) — pour les parutions nouvelles du type choisi, la MÊME demande que « Lire avec une IA » :
//     la demande écrite par l'app, la parution, son résumé de PubMed. La réponse est gardée TELLE QUELLE ; c'est l'app
//     qui la contrôlera à l'ouverture (chaque extrait retrouvé à la lettre), comme toute autre réponse.
//
// CE QU'ELLE NE FAIT PAS : décider, interpréter, écrire dans une aide, marquer « lu ». Elle ne construit AUCUNE requête
// et AUCUNE demande : une seule logique, celle de l'app. Elle ne lit que des adresses écrites ici (PubMed, les quatre
// fournisseurs). Elle ne journalise ni requête, ni titre, ni réponse — seulement la classe d'une erreur.
//
// LES BORNES SONT CELLES DE LA LECTURE D'OFFICE (A893-A896) : chaque lecture est prise par `ia_take_srv`, donc comptée
// dans le jour du compte, sous SON plafond de lectures d'office et SON plafond de demandes — refusée avant tout
// fournisseur au-delà. Toute erreur ARRÊTE la série jusqu'à la semaine suivante : jamais de boucle qui consomme.
// Jamais deux fois la même parution (`lus`, et ce que l'app dit avoir déjà traité : `skip`).
//
// UN PASSAGE EST REPRENABLE : la durée d'une fonction est bornée, la recherche de quarante éléments ne l'est pas. Le
// curseur (`state`) est rendu à la base après chaque étape ; le passage suivant reprend là.
import type { Rep } from './claude.ts';
import { resume, texte } from './outils.ts';

type Rpc = (fn: string, args?: Record<string, unknown>) => PromiseLike<{ data: unknown; error: unknown }>;
export type Deps = {
  rpc: Rpc;                                                         // la clé de SERVICE
  cleDe: (uid: string, provider: string, src: string) => Promise<string | null>;   // A898 : `src` — la clé du compte, ou celle de l'établissement
  demander: (provider: string, cle: string, model: string, prompt: string, signal: AbortSignal) => Promise<Rep>;
  pause?: (ms: number) => Promise<void>;                            // le banc d'essai la remplace
  maintenant?: () => number;
};
type El = { id: string; s: string; q: string; r: string; pa?: string; pb?: string; lib?: string };   // A899 : `lib` — la bibliothèque de l'élément
type Plan = { p: string; m: string; n: number; cap: number; ty: string[]; els: El[]; skip: Set<string> };
type Pub = { t: string; j: string; d: string; ty: string };
type Etat = { ph: 'c' | 'l'; i: number; els: Record<string, { ids: string[]; n: number; q: string; s: string }>; pub: Record<string, Pub>; file: { k: string; e: string }[]; sat: number; ko: number };

const EUTILS = 'https://eutils.ncbi.nlm.nih.gov/entrez/eutils/';
const ID = /^[A-Za-z0-9_-]{1,64}$/, SINCE = /^\d{4}\/\d{2}\/01$/, PMID = /^[0-9]{1,9}$/;
// Ce que l'app écrit dans une requête PubMed : des mots, des guillemets, des crochets, des parenthèses. Rien d'autre
// n'est exécuté — et la requête part de toute façon encodée, vers un hôte écrit ici.
const REQ = /^[A-Za-zÀ-ÿ0-9 '’"()\[\]\/-]{3,1500}$/;
const PROVIDERS = ['claude', 'mistral', 'gemini', 'openai'], MODEL = /^[A-Za-z0-9._:\/-]{1,80}$/;
const TYPES = ['reco', 'meta', 'essai'], SEMAINE = 7 * 864e5, MAX_TXT = 30_000, MAX_LEC = 40;

// LA MÊME RÈGLE que `veilleTier` dans l'app (index.html) : le type le plus fort gagne. Deux copies, gardées par le banc
// d'essai (`scripts/fn/veille.test.mjs`) sur les mêmes cas que `tests.html`.
export function typeDe(pt: unknown): string {
  const s = (Array.isArray(pt) ? pt : []).join('|').toLowerCase();
  if (/guideline|consensus development/.test(s)) return 'reco';
  if (/meta-analysis|systematic review/.test(s)) return 'meta';
  if (/randomized controlled trial|clinical trial/.test(s)) return 'essai';
  if (/case reports|letter|editorial|comment|news|erratum|biography|historical article/.test(s)) return 'reste';
  return 'etude';
}

// LA DEMANDE PRÉPARÉE, relue avec méfiance : tout ce qui n'a pas la forme attendue fait refuser l'élément, ou la demande.
export function lirePlan(x: unknown, tier: number): Plan | null {
  if (!x || typeof x !== 'object') return null;
  const o = x as Record<string, unknown>, lit = tier > 1, els: El[] = [];
  for (const v of (Array.isArray(o.els) ? o.els : []).slice(0, 40)) {
    if (!v || typeof v !== 'object') continue;
    const e = v as Record<string, unknown>, id = String(e.id ?? ''), s = String(e.s ?? ''), q = String(e.q ?? ''), r = String(e.r ?? '');
    if (!ID.test(id) || !SINCE.test(s) || !REQ.test(q) || !REQ.test(r) || els.some((y) => y.id === id)) continue;
    const pa = typeof e.pa === 'string' ? e.pa : '', pb = typeof e.pb === 'string' ? e.pb : '';
    const lib = typeof e.lib === 'string' && ID.test(e.lib) ? { lib: e.lib } : {};
    els.push(lit && pa.trim() && pb.trim() && pa.length + pb.length <= 100_000 ? { id, s, q, r, pa, pb, ...lib } : { id, s, q, r, ...lib });
  }
  if (!els.length) return null;
  const p = String(o.p ?? ''), m = String(o.m ?? ''), n = Number(o.n), cap = Number(o.cap);
  const ty = (Array.isArray(o.ty) ? o.ty : []).map(String).filter((t, i, l) => TYPES.includes(t) && l.indexOf(t) === i);
  if (lit && (!PROVIDERS.includes(p) || !MODEL.test(m) || ![3, 5, 10, 20].includes(n) || ![15, 30, 60].includes(cap) || !ty.length)) return null;
  const skip = new Set<string>((Array.isArray(o.skip) ? o.skip : []).slice(0, 4000).map(String).filter((k) => PMID.test(k)));
  return { p, m, n, cap, ty, els, skip };
}

async function pubmed(chemin: string): Promise<Record<string, unknown>> {
  const r = await fetch(EUTILS + chemin + '&tool=aides-cognitives', { signal: AbortSignal.timeout(15_000) });
  if (!r.ok) throw new Error('pubmed');
  const j = await r.json();
  if (!j || typeof j !== 'object') throw new Error('pubmed');
  return j as Record<string, unknown>;
}
async function chercher(q: string, depuis: string): Promise<{ ids: string[]; n: number }> {
  const j = await pubmed('esearch.fcgi?db=pubmed&retmode=json&retmax=25&sort=pub+date&datetype=edat&mindate=' + depuis + '&maxdate=3000&term=' + encodeURIComponent(q));
  const er = (j.esearchresult && typeof j.esearchresult === 'object' ? j.esearchresult : {}) as Record<string, unknown>;
  return { ids: (Array.isArray(er.idlist) ? er.idlist : []).map(String).filter((x) => PMID.test(x)).slice(0, 25),
    n: Math.max(0, Math.min(999999, Math.floor(Number(er.count)) || 0)) };
}
async function decrire(ids: string[], pub: Record<string, Pub>): Promise<void> {
  if (!ids.length) return;
  const j = await pubmed('esummary.fcgi?db=pubmed&retmode=json&id=' + ids.join(','));
  const R = (j.result && typeof j.result === 'object' ? j.result : {}) as Record<string, unknown>;
  for (const id of ids) {
    const v = Object.prototype.hasOwnProperty.call(R, id) ? R[id] as Record<string, unknown> : null;
    if (!v || typeof v !== 'object') continue;
    const d = /^(\d{4})\/(\d{2})/.exec(String(v.sortpubdate ?? ''));
    pub['pm:' + id] = { t: texte(String(v.title ?? '')).slice(0, 220), j: String(v.source ?? v.fulljournalname ?? '').slice(0, 90),
      d: d ? d[1] + '-' + d[2] : '', ty: typeDe(v.pubtype) };
  }
}
// A898 — LA CONSIGNE DE L'ÉTABLISSEMENT, pour un usage : ajoutée par le serveur à la fin de la demande de l'app (un
// membre ne peut pas la retirer). Un texte borné ; rien si l'établissement n'en a pas écrit pour cet usage.
export function consigne(cons: unknown, usage: string): string {
  const c = cons && typeof cons === 'object' && Object.prototype.hasOwnProperty.call(cons, usage) ? (cons as Record<string, unknown>)[usage] : '';
  const t = typeof c === 'string' ? c.trim().slice(0, 2000) : '';
  return t ? '\n\n=== CONSIGNE DE L’ÉTABLISSEMENT ===\n' + t : '';
}
// La parution, telle que l'app la décrit dans sa demande (`iaLireD` : titre, revue et date, numéro et adresse).
const dateFr = (d: string) => d ? (d.slice(5, 7) ? d.slice(5, 7) + '/' : '') + d.slice(0, 4) : '';
export const parution = (k: string, p: Pub) => [p.t, [p.j, dateFr(p.d)].filter(Boolean).join(' · '),
  'PubMed : ' + k.slice(3) + ' — https://pubmed.ncbi.nlm.nih.gov/' + k.slice(3) + '/'].filter(Boolean).join('\n');

const demain = (t: number) => { const d = new Date(t); return Date.UTC(d.getUTCFullYear(), d.getUTCMonth(), d.getUTCDate() + 1, 0, 10); };
type Job = { uid: string; tier: number; plan: unknown; rev: number; state: unknown; lus: unknown; prep: unknown };

// UN PASSAGE pour un compte, jusqu'à l'heure limite. Rend ce qu'il a fait (pour les journaux et le banc) : une classe, jamais un contenu.
export async function passe(job: Job, deps: Deps, limite: number): Promise<string> {
  const t = deps.maintenant ?? Date.now, pause = deps.pause ?? ((ms: number) => new Promise<void>((r) => setTimeout(r, ms)));
  const rendre = async (state: unknown, prep: unknown, lus: unknown, next: number) => {
    await deps.rpc('veille_save_srv', { p_uid: job.uid, p_rev: job.rev, p_state: state, p_prep: prep, p_lus: lus, p_next: new Date(next).toISOString() }); };
  const plan = lirePlan(job.plan, job.tier);
  if (!plan) { await rendre(null, null, null, t() + SEMAINE); return 'plan'; }   // une demande illisible attend que l'app en dépose une autre
  const avant = (job.prep && typeof job.prep === 'object' ? job.prep : {}) as { pub?: Record<string, Pub>; lec?: Record<string, unknown> };
  const lus = (Array.isArray(job.lus) ? job.lus : []).map(String).filter((k) => PMID.test(k));
  let st = job.state as Etat | null;
  if (!st || typeof st !== 'object' || (st.ph !== 'c' && st.ph !== 'l')) st = { ph: 'c', i: 0, els: {}, pub: {}, file: [], sat: 0, ko: 0 };

  if (st.ph === 'c') {
    // ----- CHERCHER : un élément à la fois, à la cadence que PubMed demande -----
    for (; st.i < plan.els.length; st.i++) {
      if (limite - t() < 12_000) { await rendre(st, null, null, t()); return 'suite'; }
      const e = plan.els[st.i];
      try {
        const A = await chercher(e.q, e.s); await pause(400);
        const B = await chercher(e.r, e.s); await pause(400);
        const ids = B.ids.concat(A.ids).filter((x, i, l) => l.indexOf(x) === i).slice(0, 50);
        for (const id of ids) { const vu = avant.pub?.['pm:' + id]; if (vu && !st.pub['pm:' + id]) st.pub['pm:' + id] = vu; }   // déjà décrite la semaine passée : pas redemandée
        const manque = ids.filter((id) => !st!.pub['pm:' + id]);
        if (manque.length) { await decrire(manque, st.pub); await pause(400); }
        st.els[e.id] = { ids: ids.map((id) => 'pm:' + id).filter((k) => st!.pub[k]), n: Math.max(A.n, A.ids.length), q: e.q, s: e.s };
        st.ko = 0;
      } catch {
        // PubMed n'a pas répondu : on rend la main, et on reprend à cet élément dans une heure. Deux fois de suite : la semaine prochaine.
        st.ko = (st.ko || 0) + 1;
        if (st.ko >= 2) { await rendre(null, null, null, t() + SEMAINE); return 'pubmed'; }
        await rendre(st, null, null, t() + 3600_000); return 'pubmed';
      }
    }
    // ----- la recherche est finie : le résultat est écrit, la file de lecture dressée -----
    const cite = new Set<string>(); Object.values(st.els).forEach((x) => x.ids.forEach((k) => cite.add(k)));
    const pub: Record<string, Pub> = {}; cite.forEach((k) => { pub[k] = st!.pub[k]; });
    const lec: Record<string, unknown> = {};
    Object.keys(avant.lec ?? {}).filter((k) => cite.has(k)).slice(-MAX_LEC).forEach((k) => { lec[k] = avant.lec![k]; });   // les lectures gardées restent, tant que la parution est citée
    const file: { k: string; e: string }[] = [];
    if (job.tier > 1) {
      for (const e of plan.els) { if (!e.pa) continue;
        for (const k of st.els[e.id]?.ids ?? []) { const id = k.slice(3);
          if (plan.ty.includes(pub[k].ty) && !plan.skip.has(id) && !lus.includes(id) && !lec[k] && !file.some((f) => f.k === k)) file.push({ k, e: e.id }); } }
      file.sort((a, b) => TYPES.indexOf(pub[a.k].ty) - TYPES.indexOf(pub[b.k].ty) || String(pub[b.k].d).localeCompare(String(pub[a.k].d)) || a.k.localeCompare(b.k));
    }
    const sat = t(), prep = { v: 1, at: sat, tier: job.tier, els: st.els, pub, lec };
    const suite = file.length ? { ph: 'l', i: 0, els: {}, pub: {}, file: file.slice(0, 60), sat, ko: 0 } : null;
    await rendre(suite, prep, null, suite ? sat : sat + SEMAINE);
    return 'cherche';
  }

  // ----- LIRE : une parution par passage, prise sur le compte du jour AVANT tout fournisseur -----
  // une COPIE : ce que la base a rendu n'est jamais modifié sur place
  const prep = { ...(job.prep && typeof job.prep === 'object' ? job.prep : { v: 1, at: st.sat, tier: job.tier, els: {}, pub: {} }) } as
    { pub: Record<string, Pub>; lec: Record<string, unknown>; arret?: string };
  prep.lec = { ...(prep.lec && typeof prep.lec === 'object' ? prep.lec : {}) };
  const fin = st.sat + SEMAINE, arret = async (pourquoi: string) => { await rendre(null, { ...prep, arret: pourquoi }, lus, Math.max(fin, t() + 3600_000)); return pourquoi; };
  const it = st.file[0], e = it ? plan.els.find((x) => x.id === it.e) : undefined, p = it ? prep.pub?.[it.k] : undefined;
  if (!it) { await rendre(null, null, lus, Math.max(fin, t() + 3600_000)); return 'fini'; }
  const reste = { ...st, file: st.file.slice(1) }, apres = (f: { file: unknown[] }) => (f.file.length ? t() : Math.max(fin, t() + 3600_000));
  if (!e || !e.pa || !e.pb || !p || job.tier < 2) { await rendre(reste.file.length ? reste : null, null, lus, apres(reste)); return 'saute'; }
  if (limite - t() < 50_000) { await rendre(st, null, null, t()); return 'suite'; }
  // A2222 : la même réservation qu'un appareil — la tâche ne relit pas ce qu'un appareil lit ou a lu. Un schéma d'avant ne la connaît pas.
  const prise = { p_uid: job.uid, p_provider: plan.p, p_model: plan.m, p_auto: plan.n, p_cap: plan.cap, ...(e.lib ? { p_lib: e.lib } : {}) };
  let resa = true, tk = await deps.rpc('ia_take_srv', { ...prise, p_cle: 'lire:' + it.k });
  if (tk.error) { resa = false; tk = await deps.rpc('ia_take_srv', prise); }
  const rend = async () => { if (resa) try { await deps.rpc('ia_resa_rend_srv', { p_uid: job.uid, p_cle: 'lire:' + it.k }); } catch { /* elle expire seule */ } };
  const d = (tk.data && typeof tk.data === 'object' ? tk.data : {}) as Record<string, unknown>;
  if (tk.error) return await arret('refuse');
  if (d.ok !== true) {
    const err = String(d.err ?? 'refuse');
    if (err === 'plafond' || err === 'plafond_auto') { await rendre(st, null, null, demain(t())); return err; }   // le jour est plein : la file attend demain
    // A899 : la bibliothèque de cet élément est fermée à l'IA — cette parution est passée, la file continue (rien n'est parti, rien n'est compté)
    // A2222 : `deja`, elle est lue ou en cours de lecture ailleurs — passée de même
    if (err === 'bibliotheque' || err === 'deja') { await rendre(reste.file.length ? reste : null, null, lus, apres(reste)); return err; }
    return await arret(err);                                                                                      // `change`, `cle`, `modele`, `refuse` : la série s'arrête
  }
  const src = d.src === 'etab' ? 'etab' : 'perso';
  const cle = await deps.cleDe(job.uid, plan.p, src);
  if (!cle) { await rend(); return await arret('cle'); }
  const id = it.k.slice(3), abs = await resume(id);
  if (!abs) {   // pas de résumé : rien à lire — la parution est notée, la file continue
    prep.lec = { ...prep.lec, [it.k]: { e: it.e, at: t(), vide: true } }; lus.push(id);
    await rendre(reste.file.length ? reste : null, borner(prep), lus.slice(-400), apres(reste)); return 'resume';
  }
  const r = await deps.demander(plan.p, cle, plan.m, e.pa + parution(it.k, p) + e.pb + consigne(d.cons, 'lire') + '\n\n=== RÉSUMÉ DE LA PARUTION (PubMed) ===\n' + abs,
    AbortSignal.timeout(Math.max(10_000, Math.min(120_000, limite - t() - 5_000))));
  if (!r.ok) { await rend(); return await arret(r.err); }
  const tin = Number.isFinite(r.tin) ? Math.max(0, Math.floor(r.tin as number)) : 0, tout = Number.isFinite(r.tout) ? Math.max(0, Math.floor(r.tout as number)) : 0;
  if (tin || tout) { try { await deps.rpc('ia_tok_srv', { p_uid: job.uid, p_in: tin, p_out: tout, ...(src === 'etab' ? { p_etab: true } : {}) }); } catch { /* compte non tenu */ } }
  if (r.text.length > MAX_TXT) { await rend(); return await arret('coupe'); }
  prep.lec = { ...prep.lec, [it.k]: { e: it.e, at: t(), text: r.text, abs } }; lus.push(id);
  delete prep.arret;
  await rendre(reste.file.length ? reste : null, borner(prep), lus.slice(-400), apres(reste));
  return 'lu';
}
// Les lectures gardées : les quarante plus récentes.
function borner<T extends { lec: Record<string, unknown> }>(prep: T): T {
  const K = Object.keys(prep.lec);
  if (K.length > MAX_LEC) { const lec: Record<string, unknown> = {}; K.slice(-MAX_LEC).forEach((k) => { lec[k] = prep.lec[k]; }); return { ...prep, lec }; }
  return prep;
}

// LE PASSAGE DE LA TÂCHE : un compte à la fois, tant qu'il reste du temps. Un compte qui lève une erreur imprévue est
// rendu tel quel, avec un rendez-vous dans une heure — il ne bloque pas les autres.
export async function tic(deps: Deps, limite: number): Promise<{ faits: string[] }> {
  const t = deps.maintenant ?? Date.now, faits: string[] = [];
  for (let tour = 0; tour < 12 && limite - t() > 20_000; tour++) {
    const due = await deps.rpc('veille_due_srv', { p_n: 1 });
    if (due.error) throw new Error('base');
    const job = (Array.isArray(due.data) ? due.data[0] : null) as Job | null;
    if (!job) break;
    try { faits.push(await passe(job, deps, limite)); }
    catch {
      console.error('veille : un passage a échoué');
      try { await deps.rpc('veille_save_srv', { p_uid: job.uid, p_rev: job.rev, p_state: job.state ?? null, p_prep: null, p_lus: null, p_next: new Date(t() + 3600_000).toISOString() }); } catch { /* verrou : dix minutes */ }
      faits.push('erreur');
    }
  }
  return { faits };
}
