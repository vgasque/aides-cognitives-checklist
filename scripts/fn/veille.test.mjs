// scripts/fn/veille.test.mjs — LA VEILLE APP FERMÉE (A897), exécutée par Node devant un faux PubMed, une fausse base et
// un faux fournisseur. Même banc que `ia.test.mjs` (voir son en-tête) : aucun réseau, aucune dépendance.
// Lancer : `npm run test:fn`.
const R = new URL('../../supabase/functions/ia/', import.meta.url).href;
const env = { APP_ORIGIN: 'https://app.test', SUPABASE_ANON_KEY: 'anon', SUPABASE_URL: 'https://x.supabase.co', SUPABASE_SERVICE_ROLE_KEY: 'svc', IA_KEY_SECRET: Buffer.alloc(32, 7).toString('base64'), VEILLE_SECRET: 's'.repeat(40) };
let handler; globalThis.Deno = { env: { get: k => env[k] }, serve: f => { handler = f; } };
globalThis.__rpc = [];
const V = await import(R + 'veille.ts');
let ko = 0; const t = (l, c, d) => { console.log((c ? '  ✓ ' : '  ✗ ') + l + (c ? '' : '\n      ' + JSON.stringify(d))); if (!c) ko++; };

// ---- les règles pures ----
t('typeDe : la même règle que `veilleTier` de l’app, sur les mêmes cas', [V.typeDe(['Journal Article', 'Practice Guideline']), V.typeDe(['Meta-Analysis']), V.typeDe(['Systematic Review']), V.typeDe(['Randomized Controlled Trial']), V.typeDe(['Case Reports']), V.typeDe(['Journal Article']), V.typeDe(null)].join() === 'reco,meta,meta,essai,reste,etude,etude');
const Q = '("Heart Arrest"[MeSH Terms] OR "Heart Arrest"[Title/Abstract]) AND ("Resuscitation"[ta])', RQ = '("Heart Arrest"[MeSH Major Topic] OR "Heart Arrest"[Title]) AND (Practice Guideline[pt] OR Guideline[pt] OR Consensus Development Conference[pt])';
const el = (id, plus) => Object.assign({ id, s: '2024/03/01', q: Q, r: RQ, pa: 'CONSIGNE\n\n=== PARUTION ===\n', pb: '\n\n=== TEXTE ===\nAdrénaline 1 mg toutes les 3 à 5 min' }, plus);
const planOk = { v: 1, p: 'claude', m: 'claude-sonnet-5-5', n: 5, cap: 30, ty: ['reco'], els: [el('a1'), el('a2')], skip: ['900'] };
{ const P = V.lirePlan(planOk, 2);
  t('lirePlan : une demande bien formée est lue ; les numéros déjà traités deviennent un ensemble', !!P && P.els.length === 2 && P.skip.has('900') && P.ty.join() === 'reco' && !!P.els[0].pa);
  t('lirePlan : une requête qui porte autre chose que des mots, guillemets, crochets et parenthèses fait écarter l’élément', V.lirePlan({ ...planOk, els: [el('a1', { q: Q + '&db=other' }), el('a2')] }, 2).els.map(e => e.id).join() === 'a2' && V.lirePlan({ ...planOk, els: [el('a1', { r: 'x; drop' })] }, 2) === null);
  t('lirePlan : identifiant, date ou doublon hors forme écartés ; aucune requête valable → demande refusée', V.lirePlan({ ...planOk, els: [el('__proto__ x'), el('a1', { s: '2024-03' }), el('a2'), el('a2')] }, 1).els.length === 1 && V.lirePlan({ els: [] }, 1) === null && V.lirePlan(null, 1) === null);
  t('lirePlan : un palier qui lit exige fournisseur, modèle, plafonds du jeu fermé et un type ; le palier 1 n’en a pas besoin et ne garde aucune demande d’IA', V.lirePlan({ ...planOk, n: 7 }, 2) === null && V.lirePlan({ ...planOk, cap: 45 }, 3) === null && V.lirePlan({ ...planOk, p: 'autre' }, 2) === null && V.lirePlan({ ...planOk, ty: ['etude'] }, 2) === null && !!V.lirePlan({ els: [el('a1')] }, 1) && V.lirePlan({ els: [el('a1')] }, 1).els[0].pa === undefined);
  t('parution : le même texte que l’app (`iaLireD`)', V.parution('pm:401', { t: 'Guidelines 2025', j: 'Resuscitation', d: '2025-10', ty: 'reco' }) === 'Guidelines 2025\nResuscitation · 10/2025\nPubMed : 401 — https://pubmed.ncbi.nlm.nih.gov/401/'); }

// ---- un faux PubMed, une fausse base, un faux fournisseur ----
const pm = { vus: [], ko: 0, idsA: ['401', '402', '403'], idsB: ['401'], abs: true };
const SUM = { 401: { title: 'Guidelines <i>2025</i>', source: 'Resuscitation', sortpubdate: '2025/10/01 00:00', pubtype: ['Practice Guideline'] }, 402: { title: 'A meta-analysis', source: 'Resuscitation', sortpubdate: '2025/09/01 00:00', pubtype: ['Meta-Analysis'] }, 403: { title: 'A case', source: 'Resuscitation', sortpubdate: '2025/04/01 00:00', pubtype: ['Case Reports'] }, 900: { title: 'Old guideline', source: 'Circulation', sortpubdate: '2024/04/01 00:00', pubtype: ['Guideline'] } };
globalThis.fetch = async (u) => { u = String(u); pm.vus.push(u);
  if (!u.startsWith('https://eutils.ncbi.nlm.nih.gov/entrez/eutils/')) throw new Error('hôte inattendu : ' + u);
  if (pm.ko > 0) { pm.ko--; return new Response('trop', { status: 429 }); }
  const J = o => new Response(JSON.stringify(o), { status: 200, headers: { 'content-type': 'application/json' } });
  if (u.includes('esearch.fcgi')) { const reco = decodeURIComponent(u).includes('[MeSH Major Topic]'), ids = reco ? pm.idsB : pm.idsA; return J({ esearchresult: { count: String(ids.length), idlist: ids } }); }
  if (u.includes('esummary.fcgi')) { const ids = /id=([0-9,]+)/.exec(u)[1].split(','), result = { uids: ids }; ids.forEach(i => { if (SUM[i]) result[i] = { uid: i, ...SUM[i] }; }); return J({ result }); }
  if (u.includes('efetch.fcgi')) return new Response(pm.abs ? '<PubmedArticleSet><Abstract><AbstractText Label="RESULTS">A shorter delay to the first shock was associated with better survival.</AbstractText></Abstract></PubmedArticleSet>' : '<PubmedArticleSet/>', { status: 200 });
  return new Response('nf', { status: 404 }); };
const base = { saves: [], take: () => ({ data: { ok: true, uid: 'u1', provider: 'claude', model: 'claude-sonnet-5-5', n: 1, max: 30, a: 1 } }), toks: [] };
const ia = { vus: [], rep: { ok: true, text: '{"acces":"texte","points":[]}', tin: 2000, tout: 100 } };
let horloge = 1_800_000_000_000;
const deps = { rpc: async (fn, a) => { if (fn === 'veille_save_srv') { base.saves.push(a); return { data: true, error: null }; } if (fn === 'ia_take_srv') { base.prise = a; return base.take(a); } if (fn === 'ia_tok_srv') { base.toks.push(a); return { data: null, error: null }; } return { data: null, error: null }; },
  cleDe: async () => 'sk-test', demander: async (p, cle, m, prompt) => { ia.vus.push({ p, cle, m, prompt }); return ia.rep; }, pause: async () => {}, maintenant: () => horloge };
const job = (plus) => Object.assign({ uid: 'u1', tier: 2, plan: planOk, rev: 3, state: null, lus: [], prep: null }, plus);
const dernier = () => base.saves[base.saves.length - 1];

// ---- CHERCHER ----
let r = await V.passe(job(), deps, horloge + 110_000), s1 = dernier();
t('chercher : deux requêtes par élément (la sienne, les recommandations), bornées à la date de l’élément, vers PubMed seulement', r === 'cherche' && pm.vus.filter(u => u.includes('esearch')).length === 4 && pm.vus.every(u => u.includes('tool=aides-cognitives')) && pm.vus.filter(u => u.includes('esearch')).every(u => u.includes('mindate=2024/03/01')), { r, n: pm.vus.length });
t('chercher : les parutions sont décrites UNE fois (le second élément ne les redemande pas), le titre nettoyé, le type calculé', pm.vus.filter(u => u.includes('esummary')).length === 1 && s1.p_prep.pub['pm:401'].t === 'Guidelines 2025' && s1.p_prep.pub['pm:401'].ty === 'reco' && s1.p_prep.pub['pm:403'].ty === 'reste' && s1.p_prep.pub['pm:402'].d === '2025-09', s1.p_prep.pub);
t('chercher : le résultat rend à chaque élément ses parutions et la requête qui les a trouvées (l’app vérifiera que c’est encore la sienne)', s1.p_prep.els.a1.ids.join() === 'pm:401,pm:402,pm:403' && s1.p_prep.els.a1.q === Q && s1.p_prep.els.a2.s === '2024/03/01' && s1.p_rev === 3 && s1.p_uid === 'u1', s1.p_prep.els);
t('palier 2 : la file de lecture ne porte que les recommandations — ni la méta-analyse, ni le cas ; une seule fois pour deux éléments ; la suite est immédiate', s1.p_state.ph === 'l' && s1.p_state.file.map(f => f.k + ':' + f.e).join() === 'pm:401:a1' && new Date(s1.p_next).getTime() === horloge, s1.p_state);
base.saves.length = 0; pm.vus.length = 0;
r = await V.passe(job({ tier: 3, plan: { ...planOk, ty: ['reco', 'meta', 'essai'], skip: ['401'] } }), deps, horloge + 110_000);
t('palier 3 : recommandations puis méta-analyses ; ce que l’app dit avoir déjà traité (`skip`) n’est pas relu', dernier().p_state.file.map(f => f.k).join() === 'pm:402', dernier().p_state);
base.saves.length = 0;
r = await V.passe(job({ tier: 1, plan: { els: [el('a1')] } }), deps, horloge + 110_000);
t('palier 1 : chercher sans lire — aucune file, aucune IA, rendez-vous dans sept jours', r === 'cherche' && dernier().p_state === null && new Date(dernier().p_next).getTime() === horloge + 7 * 864e5 && ia.vus.length === 0 && !base.prise, dernier());
base.saves.length = 0; pm.vus.length = 0;
r = await V.passe(job({ lus: ['401'] }), deps, horloge + 110_000);
t('jamais deux fois : une parution que le serveur a déjà lue n’entre pas dans la file', dernier().p_state === null, dernier().p_state);
// le temps manque : le curseur est rendu, la suite reprend à l'élément suivant
base.saves.length = 0; pm.vus.length = 0; let tours = 0; const lente = { ...deps, maintenant: () => horloge + (tours++ >= 1 ? 105_000 : 0) };
r = await V.passe(job(), lente, horloge + 110_000);
t('un passage trop court rend son curseur (un élément fait, le suivant à faire) sans écrire de résultat', r === 'suite' && dernier().p_state.ph === 'c' && dernier().p_state.i === 1 && dernier().p_prep === null && !!dernier().p_state.els.a1, dernier());
const repris = dernier().p_state; base.saves.length = 0; pm.vus.length = 0;
r = await V.passe(job({ state: repris }), deps, horloge + 110_000);
t('repris : seul l’élément restant est cherché, et le résultat porte les deux', r === 'cherche' && pm.vus.filter(u => u.includes('esearch')).length === 2 && Object.keys(dernier().p_prep.els).join() === 'a1,a2', { n: pm.vus.length });
// PubMed refuse
base.saves.length = 0; pm.ko = 1; r = await V.passe(job(), deps, horloge + 110_000);
t('PubMed ne répond pas : le passage rend la main, reprend dans une heure au même élément ; deux fois de suite, la semaine suivante', r === 'pubmed' && dernier().p_state.i === 0 && dernier().p_state.ko === 1 && new Date(dernier().p_next).getTime() === horloge + 3600_000, dernier());
pm.ko = 1; const st2 = dernier().p_state; base.saves.length = 0; r = await V.passe(job({ state: st2 }), deps, horloge + 110_000);
t('… la seconde fois : plus rien jusqu’à la semaine suivante', r === 'pubmed' && dernier().p_state === null && new Date(dernier().p_next).getTime() === horloge + 7 * 864e5, dernier());
r = await V.passe(job({ plan: { els: 'x' } }), deps, horloge + 110_000);
t('une demande illisible n’exécute rien et attend une semaine', r === 'plan' && dernier().p_state === null && dernier().p_prep === null);

// ---- LIRE ----
const prepL = s1.p_prep, etatL = s1.p_state; base.saves.length = 0; pm.vus.length = 0; ia.vus.length = 0; base.prise = null;
r = await V.passe(job({ state: etatL, prep: prepL }), deps, horloge + 110_000);
t('lire : la lecture est PRISE sur le compte du jour avant tout (lecture d’office : plafonds du compte), pour le fournisseur et le modèle que l’app a affichés', r === 'lu' && JSON.stringify(base.prise) === '{"p_uid":"u1","p_provider":"claude","p_model":"claude-sonnet-5-5","p_auto":5,"p_cap":30,"p_cle":"lire:pm:401"}', { r, p: base.prise });
t('lire : la demande est celle de l’app, avec la parution et le résumé de PubMed — rien d’autre', ia.vus.length === 1 && ia.vus[0].prompt === 'CONSIGNE\n\n=== PARUTION ===\nGuidelines 2025\nResuscitation · 10/2025\nPubMed : 401 — https://pubmed.ncbi.nlm.nih.gov/401/\n\n=== TEXTE ===\nAdrénaline 1 mg toutes les 3 à 5 min\n\n=== RÉSUMÉ DE LA PARUTION (PubMed) ===\nRESULTS : A shorter delay to the first shock was associated with better survival.' && ia.vus[0].cle === 'sk-test', ia.vus[0]);
t('lire : ce que la base a rendu n’est pas modifié sur place', !prepL.lec['pm:401'] && etatL.file.length === 1);
t('lire : la réponse est gardée TELLE QUELLE avec le résumé (l’app la contrôlera), la parution notée lue, les tokens comptés, rendez-vous dans une semaine', dernier().p_prep.lec['pm:401'].text === ia.rep.text && /shorter delay/.test(dernier().p_prep.lec['pm:401'].abs) && dernier().p_prep.lec['pm:401'].e === 'a1' && dernier().p_lus.join() === '401' && dernier().p_state === null && JSON.stringify(base.toks[0]) === '{"p_uid":"u1","p_in":2000,"p_out":100}' && new Date(dernier().p_next).getTime() === prepL.at + 7 * 864e5, dernier());
// A898 : la clé de l'établissement et sa consigne
base.saves.length = 0; ia.vus.length = 0; base.toks.length = 0; let srcVu = null;
base.take = () => ({ data: { ok: true, uid: 'u1', provider: 'claude', model: 'claude-sonnet-5-5', n: 1, max: 30, a: 1, src: 'etab', cons: { lire: 'Citez la source.', cas: 'autre' } } });
r = await V.passe(job({ state: etatL, prep: prepL }), { ...deps, cleDe: async (u, p, src) => { srcVu = src; return 'sk-etab'; } }, horloge + 110_000);
t('établissement : la tâche lit avec la clé que la base désigne (« etab »), ajoute la consigne de l’établissement avant le résumé, et compte les tokens à sa part', r === 'lu' && srcVu === 'etab' && ia.vus[0].cle === 'sk-etab' && /3 à 5 min\n\n=== CONSIGNE DE L’ÉTABLISSEMENT ===\nCitez la source\.\n\n=== RÉSUMÉ/.test(ia.vus[0].prompt) && !/autre/.test(ia.vus[0].prompt) && base.toks[0].p_etab === true, { r, srcVu, p: ia.vus[0] && ia.vus[0].prompt.slice(-260), tok: base.toks[0] });
t('consigne : rien si l’établissement n’en a pas écrit pour cet usage ; bornée ; un objet piégé ne donne rien', V.consigne({ lire: '  ' }, 'lire') === '' && V.consigne(null, 'lire') === '' && V.consigne({ lire: 'x'.repeat(3000) }, 'lire').length < 2100 && V.consigne({}, 'constructor') === '' && V.consigne({ lire: 7 }, 'lire') === '');
// A899 : la bibliothèque de l'élément
{ const P = V.lirePlan({ ...planOk, els: [el('a1', { lib: 'lib-1' }), el('a2', { lib: 'un id; drop' })] }, 2);
  t('lirePlan : la bibliothèque d’un élément est gardée si elle a la forme d’un identifiant, ignorée sinon', P.els[0].lib === 'lib-1' && !('lib' in P.els[1])); }
base.saves.length = 0; ia.vus.length = 0; base.prise = null; base.take = (a) => a.p_lib === 'lib-fermee' ? { data: { ok: false, err: 'bibliotheque' } } : { data: { ok: true, uid: 'u1', provider: 'claude', model: 'claude-sonnet-5-5', n: 1, max: 30, a: 1 } };
r = await V.passe(job({ plan: { ...planOk, els: [el('a1', { lib: 'lib-fermee' }), el('a2')] }, state: { ...etatL, file: [{ k: 'pm:401', e: 'a1' }, { k: 'pm:402', e: 'a2' }] }, prep: { ...prepL, pub: { ...prepL.pub } } }), deps, horloge + 110_000);
t('bibliothèque fermée à l’IA : la tâche la déclare à la base, qui refuse — aucun fournisseur appelé, cette parution est passée et la file CONTINUE (la série ne s’arrête pas)', r === 'bibliotheque' && base.prise.p_lib === 'lib-fermee' && ia.vus.length === 0 && dernier().p_state.file.length === 1 && dernier().p_state.file[0].e === 'a2' && dernier().p_prep === null && new Date(dernier().p_next).getTime() === horloge, { r, p: base.prise, d: dernier() });
base.take = () => ({ data: { ok: true, uid: 'u1', provider: 'claude', model: 'claude-sonnet-5-5', n: 1, max: 30, a: 1 } });
// A2222 : la réservation — ce qu'un appareil lit ou a lu n'est pas relu ; une demande qui échoue la rend ; un schéma d'avant s'en passe
{ const f2 = { ...etatL, file: [{ k: 'pm:401', e: 'a1' }, { k: 'pm:402', e: 'a1' }] }, rendues = [], dR = { ...deps, rpc: async (fn, a) => { if (fn === 'ia_resa_rend_srv') { rendues.push(a.p_cle); return { data: null, error: null }; } return deps.rpc(fn, a); } };
  base.saves.length = 0; ia.vus.length = 0; base.take = () => ({ data: { ok: false, err: 'deja', fait: true } });
  r = await V.passe(job({ state: f2, prep: prepL }), dR, horloge + 110_000);
  t('« deja » : aucun fournisseur appelé, la parution est passée, la file continue sans attendre', r === 'deja' && ia.vus.length === 0 && dernier().p_state.file.length === 1 && new Date(dernier().p_next).getTime() === horloge && dernier().p_prep === null, dernier());
  base.saves.length = 0; base.take = () => ({ data: { ok: true, uid: 'u1', provider: 'claude', model: 'claude-sonnet-5-5', n: 1, max: 30, a: 1 } });
  r = await V.passe(job({ state: f2, prep: prepL }), dR, horloge + 110_000); t('une lecture réussie garde sa réservation', r === 'lu' && !rendues.length, rendues);
  const avant = ia.rep; ia.rep = { ok: false, err: 'debit' }; r = await V.passe(job({ state: f2, prep: prepL }), dR, horloge + 110_000); t('une lecture qui échoue rend sa réservation', r === 'debit' && rendues.join() === 'lire:pm:401', rendues); ia.rep = avant;
  base.saves.length = 0; rendues.length = 0; base.take = (a) => 'p_cle' in a ? { error: { message: 'function does not exist' } } : { data: { ok: true, uid: 'u1', provider: 'claude', model: 'claude-sonnet-5-5', n: 1, max: 30, a: 1 } };
  r = await V.passe(job({ state: f2, prep: prepL }), dR, horloge + 110_000); t('schéma d’avant : la lecture se fait sans réservation', r === 'lu' && !('p_cle' in base.prise), base.prise);
  base.saves.length = 0; }
// le plafond du jour
base.saves.length = 0; ia.vus.length = 0; base.take = () => ({ data: { ok: false, err: 'plafond_auto', a: 5 } });
r = await V.passe(job({ state: etatL, prep: prepL }), deps, horloge + 110_000);
t('le plafond du jour atteint : aucun fournisseur appelé, la file est gardée, rendez-vous le lendemain', r === 'plafond_auto' && ia.vus.length === 0 && dernier().p_state.file.length === 1 && new Date(dernier().p_next).getTime() > horloge && new Date(dernier().p_next).getTime() - horloge <= 864e5 + 600_000 && new Date(dernier().p_next).getUTCHours() === 0, dernier());
// l'IA a changé
base.saves.length = 0; base.take = () => ({ data: { ok: false, err: 'change' } });
r = await V.passe(job({ state: etatL, prep: prepL }), deps, horloge + 110_000);
t('l’IA du compte a changé depuis la demande préparée : rien ne part, la série s’arrête et le dit (`arret`)', r === 'change' && ia.vus.length === 0 && dernier().p_state === null && dernier().p_prep.arret === 'change', dernier());
// le fournisseur échoue
base.saves.length = 0; base.take = () => ({ data: { ok: true, uid: 'u1', provider: 'claude', model: 'claude-sonnet-5-5', n: 2, max: 30, a: 2 } }); ia.rep = { ok: false, err: 'debit' };
r = await V.passe(job({ state: { ...etatL, file: [{ k: 'pm:401', e: 'a1' }, { k: 'pm:402', e: 'a1' }] }, prep: prepL }), deps, horloge + 110_000);
t('une erreur du fournisseur ARRÊTE la série (la file est abandonnée) : jamais de boucle qui consomme', r === 'debit' && dernier().p_state === null && dernier().p_prep.arret === 'debit' && !dernier().p_prep.lec['pm:401'], dernier());
// pas de résumé
base.saves.length = 0; ia.vus.length = 0; ia.rep = { ok: true, text: '{}' }; pm.abs = false;
r = await V.passe(job({ state: { ...etatL, file: [{ k: 'pm:401', e: 'a1' }, { k: 'pm:402', e: 'a1' }] }, prep: prepL }), deps, horloge + 110_000);
t('une parution sans résumé : aucun fournisseur appelé, elle est notée « vide » et la file continue', r === 'resume' && ia.vus.length === 0 && dernier().p_prep.lec['pm:401'].vide === true && dernier().p_state.file.length === 1 && new Date(dernier().p_next).getTime() === horloge, dernier());
pm.abs = true;
// une réponse trop longue
base.saves.length = 0; ia.rep = { ok: true, text: 'x'.repeat(30_001) };
r = await V.passe(job({ state: etatL, prep: prepL }), deps, horloge + 110_000);
t('une réponse démesurée n’est pas gardée : la série s’arrête (`coupe`)', r === 'coupe' && !dernier().p_prep.lec['pm:401'] && dernier().p_prep.arret === 'coupe', { r, d: dernier() });
// trop peu de temps pour une lecture
base.saves.length = 0; ia.vus.length = 0; base.prise = null;
r = await V.passe(job({ state: etatL, prep: prepL }), deps, horloge + 30_000);
t('moins de 50 s devant soi : la lecture n’est pas commencée (rien n’est pris, rien ne part)', r === 'suite' && ia.vus.length === 0 && base.prise === null);

// ---- la tâche : un compte à la fois, un échec n'arrête pas les autres ----
{ const file = [job({ uid: 'u1', tier: 1, plan: { els: [el('a1')] } }), job({ uid: 'u2', tier: 1, plan: { els: [el('a1')] } })], pris = []; base.saves.length = 0;
  const d2 = { ...deps, rpc: async (fn, a) => { if (fn === 'veille_due_srv') { pris.push(a.p_n); return { data: file.length ? [file.shift()] : [], error: null }; } if (fn === 'veille_save_srv' && a.p_uid === 'u1' && a.p_prep) throw new Error('base'); return deps.rpc(fn, a); } };
  const out = await V.tic(d2, horloge + 110_000);
  t('tic : les comptes sont pris un par un ; celui dont l’écriture échoue est rendu avec un rendez-vous dans une heure, le suivant est servi', out.faits.join() === 'erreur,cherche' && pris.join() === '1,1,1' && base.saves.some(s => s.p_uid === 'u1' && s.p_prep === null && new Date(s.p_next).getTime() === horloge + 3600_000) && base.saves.some(s => s.p_uid === 'u2' && s.p_prep), { out, pris }); }

// ---- la porte de la tâche, dans la fonction ----
await import(R + 'index.ts');
const appel = async (h) => { globalThis.__rpc.length = 0; globalThis.__db = (qui, nom) => nom === 'veille_due_srv' ? { data: [], error: null } : { data: null, error: null };
  const x = await handler(new Request('https://x/functions/v1/ia', { method: 'POST', headers: { authorization: 'Bearer ' + 'a'.repeat(40), 'content-type': 'application/json', ...h }, body: '{}' })); return { s: x.status, j: await x.json(), rpc: globalThis.__rpc.slice() }; };
let a = await appel({ 'x-veille-secret': 's'.repeat(40) });
t('la porte : avec le secret, la tâche prend son travail par la clé de SERVICE', a.s === 200 && a.j.ok === true && a.rpc.length === 1 && a.rpc[0].qui === 'admin' && a.rpc[0].nom === 'veille_due_srv', a);
a = await appel({ 'x-veille-secret': 's'.repeat(39) + 't' });
t('la porte : un secret faux est refusé, rien n’est appelé', a.s === 401 && a.j.err === 'refuse' && a.rpc.length === 0, a);
a = await appel({ 'x-veille-secret': '' }); t('la porte : un secret vide est refusé', a.s === 401 && a.rpc.length === 0, a);
env.VEILLE_SECRET = 'court'; a = await appel({ 'x-veille-secret': 'court' });
t('la porte : sans secret posé sur la fonction (ou trop court), elle n’existe pas', a.s === 401 && a.rpc.length === 0, a);
env.VEILLE_SECRET = 's'.repeat(40); globalThis.EdgeRuntime = { waitUntil: (p) => { globalThis.__bg = p; } };
a = await appel({ 'x-veille-secret': 's'.repeat(40) }); await globalThis.__bg;
t('la porte : sur la plateforme, elle répond tout de suite (202) et travaille ensuite', a.s === 202 && a.j.ok === true && !!globalThis.__bg, a);
delete globalThis.EdgeRuntime;

console.log(ko ? '\n✗ ' + ko + ' échec(s) — veille app fermée' : '\n✓ veille app fermée : tout est vert');
process.exit(ko ? 1 : 0);
