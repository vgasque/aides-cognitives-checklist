// Produit les vecteurs de la VEILLE (A2202) À PARTIR DE LA PWA : `Veille.swift`, `EtatVeille.swift`, `CalculVeille.swift` et
// `RechercheVeille.swift` sont comparés à la source — termes et requêtes, lecture de PubMed, de la HAS et de Crossref, état
// relu et envoyé, fusion de deux appareils, et une recherche ENTIÈRE rejouée sur un faux PubMed : mêmes adresses
// demandées, même état à la fin. Aucune requête réelle. Fuseau et horloge fixés.
// Usage, depuis la racine du dépôt, la PWA servie sur le port 8765 (`python3 -m http.server 8765`) :
//   node natif/outils/vecteurs-veille.mjs
import { chromium } from 'playwright';
import fs from 'fs';

const b = await chromium.launch(process.env.PW_CHROMIUM ? { executablePath: process.env.PW_CHROMIUM } : {});
const ctx = await b.newContext({ timezoneId: 'Europe/Paris' });
const p = await ctx.newPage();
p.on('pageerror', e => console.error('page :', e.message));
await p.goto('http://localhost:8765/index.html?__actest');
await p.waitForFunction(() => typeof veilleRun === 'function');
const out = await p.evaluate(async () => {
  const T0 = Date.parse('2026-12-20T10:00:00Z'), vraiST = window.setTimeout.bind(window), net = JSON.parse.bind(JSON), J = x => net(JSON.stringify(x));
  Date.now = () => T0;
  const VraieDate = Date; window.Date = class extends VraieDate { constructor(...a) { a.length ? super(...a) : super(T0); } static now() { return T0; } };
  const titres = ['Arrêt cardiaque de l’adulte (ACR)', 'ACR', 'État de mal épileptique tonico-clonique', 'SAMU 49 - Tachycardie ventriculaire', 'Prise en charge de la douleur', '', 'Intoxication au CO',
    'Traumatisme du membre inférieur : genou, cheville', 'Œdème aigu du poumon — OAP', 'Hémorragie du post-partum', 'de la', 'POS URGENCES ANGERS | Fracture du col', 'AVC et AIT', 'Hyperkaliémie', 'L’asthme aigu grave de l’enfant'];
  const corps = ['# Entorse de cheville\ntexte\n## Fracture du col fémoral\n# Bilan\n# Surveillance\n', '# 1. Brûlure\n# 2) Électrisation :\n# III - Noyade\n### rien\n```\n# pas ceci\n```\n', '# Un seul\n', '',
    '# Entorse de cheville\n# Entorse de cheville\n# Luxation d’épaule [lien](x)\n# **Plaie** de main\n'];
  const src = [['PMID 12345678'], ['https://pubmed.ncbi.nlm.nih.gov/33773825/ et PMID: 1234567', 'PMID 33773825'], ['SFAR 2024'], []];
  const proto = (id, title, body, x) => migrateProtocol(Object.assign({ id, title, body, kind: 'protocol', status: 'validated', validatedAt: '2026-03' }, x || {}));
  const aide = (id, title, x) => migrate(Object.assign({ id, title, kind: 'procedure', status: 'validated', validatedAt: '2026-05', items: [], blocks: [{ id: 'b1', title: 'B', kind: 'steps', steps: [] }] }, x || {}));
  const o = {};
  o.titres = titres.map(t => ({ t, mots: veilleMotsTitre(t), sigles: veilleSigles(t), parties: veillePartsTitre(t), expr: veilleExprTitre(t), cle: veilleAutoCle({ title: t, sources: [] }), fr: veilleFrMots(t) }));
  o.sources = src.map(s => ({ s, r: veillePmids({ sources: s }) }));
  o.sujets = corps.map(c => { const S = veilleSujetsDe(proto('p', 'P', c)); return { c, r: S, k: veilleSjCle(S), ks: S.map(veilleSujKey) }; });
  const ters = [['Heart Arrest'], ['Heart Arrest', 'Anaphylaxis']];
  o.requetes = []; for (const t of ters) for (const ou of [false, true]) { for (const sc of ['soc', 'all']) for (const so of [[], ['erc', 'has'], VEILLE_SOCS.map(s => s.id)]) o.requetes.push({ t, ou, sc, so, r: veilleQuery(t, sc, so, VEILLE_SOCS, ou) }); o.requetes.push({ t, ou, reco: veilleRecoQuery(t, ou) }); }
  o.depuis = ['2026-03', '2025-11-04', '', 'x'].map(v => ({ v, r: veilleSince({ validatedAt: v }) }));
  o.societes = VEILLE_SOCS; o.web = veilleWebUrl('("a b"[x])', '2026/01/01');
  o.termes = ['  Heart   Arrest ', 'a<b>"c"', 'é’è-1', 'x'.repeat(90)].map(t => ({ t, r: veilleTerm(t) }));
  o.rangs = [['Journal Article'], ['Meta-Analysis'], ['Practice Guideline', 'Review'], ['Randomized Controlled Trial'], ['Letter'], ['Case Reports', 'Journal Article'], [], ['Systematic Review']].map(t => ({ t, r: veilleTier(t) }));
  o.pres = [[{ A: 10, B: 8, C: 2 }, 12], [{ A: 5, B: 5, C: 4, D: 2, E: 2, F: 2, G: 1 }, 12], [{ A: 2 }, 2], [{ b: 3, B: 3, a: 3 }, 4]].map(([x, n]) => ({ x, n, a: veilleTitreTermes(x, n), s: veilleSugg(x, n) }));
  o.reporter = [[['Entorse de cheville', 'Fracture'], ['Entorse de la cheville et du pied', 'Fracture'], { 'entorse cheville': '-', [veilleSujKey('Entorse de cheville')]: '-' }], [['A un', 'B deux trois'], ['C quatre', 'B deux six'], { [veilleSujKey('B deux trois')]: 'T:Burns' }], [['Noyade'], ['Brûlure'], { noyade: '+' }]]
    .map(([a, z, d]) => { const R = veilleSjReport(a, z, d); return { a, z, d, r: J(R.d), m: R.moved }; });
  o.en = [['Heart Arrest', 'Cardiac arrest in adults'], ['Pulmonary Edema', 'Acute lung oedema'], ['Anaphylaxis', 'Anaphylactic shock'], ['Acute Disease', 'x'], ['Hemorrhage', 'Bleeding']].map(([t, x]) => ({ t, x, r: veilleFxMatchEn(t, x) }));
  o.fr = [['ACR de l’adulte', 'Prise en charge de l’arrêt cardiaque'], ['Asthme aigu grave', 'Asthmes : suivi'], ['Syndrome coronarien aigu', 'Coronariens'], ['', 'x']].map(([t, x]) => ({ t, x, r: veilleFxMatchFr(veilleFrMots(t), x) }));

  // --- un faux PubMed, déterministe
  const h = s => { let n = 7; for (const c of s) n = (n * 31 + c.charCodeAt(0)) % 1000003; return n; };
  const MESH = { 'Heart Arrest': ['C14.280.383'], 'Ankle Injuries': ['C26.558.100'], 'Leg Injuries': ['C26.558'], 'Hip Fractures': ['C26.404.061'], 'Burns': ['C26.200'], 'Drowning': ['C26.271'], 'Status Epilepticus': ['C10.228.140.490'], 'Pain': ['C23.888.592'], 'Tachycardia, Ventricular': ['C14.280.067'], 'Anaphylaxis': ['C20.543.480'], 'Hyperkalemia': ['C18.452.950'] };
  const noms = Object.keys(MESH), dit = {}, urls = [];
  const sujet = t => /cheville|ankle/i.test(t) ? 'Ankle Injuries' : /col|hip/i.test(t) ? 'Hip Fractures' : /brul/i.test(t) ? 'Burns' : /noyade/i.test(t) ? 'Drowning' : /epilep/i.test(t) ? 'Status Epilepticus' : /tachy/i.test(t) ? 'Tachycardia, Ventricular' : /kali/i.test(t) ? 'Hyperkalemia' : /inferieur/i.test(t) ? 'Leg Injuries' : /douleur/i.test(t) ? '?' : '';
  const art = {};
  const rep = u => {
    if (u.startsWith(VEILLE_HAS_URL)) return '<?xml version="1.0"?><rss><channel>' + [['p_1', 'Prise en charge de l&#8217;arrêt cardiaque', 'arret'], ['p_2', '<![CDATA[Douleur &amp; enfant : repères]]>', 'Mauvais_Chemin'], ['c_33', 'Cancer du sein', 'sein']]
      .map(([i, t, c], n) => `<item><title>${t}</title><link>https://www.has-sante.fr/jcms/${i}/fr/${c}</link><pubDate>${n === 2 ? 'Mon, 02 Feb 2026 23:30:00 GMT' : 'Tue, 30 Jun 2026 22:30:00 GMT'}</pubDate></item>`).join('') + '<item><title>Hors</title><link>https://ailleurs.fr/x</link></item></channel></rss>';
    if (u.startsWith(VEILLE_CR_URL)) return JSON.stringify({ message: { items: [{ DOI: '10.1684/afmu.2026.0101', title: ['Cardiac arrest: a randomized trial'], published: { 'date-parts': [[2026, 9]] } }, { DOI: '10.1684/afmu.2026.0102', title: ['Hip <i>fractures</i>: letter'], published: { 'date-parts': [[2026]] } }, { DOI: '10.1/x', title: ['Non'] }] } });
    const q = new URL(u).searchParams, term = q.get('term') || '', ids = (q.get('id') || '').split(',');
    if (u.includes('esearch.fcgi?db=mesh')) { const n = term.replace(/"|\[MH\]/g, ''), i = noms.indexOf(n); return JSON.stringify({ esearchresult: { idlist: i < 0 ? [] : ['68' + (1000 + i), '67' + (1000 + i)] } }); }
    if (u.includes('esummary.fcgi?db=mesh')) return JSON.stringify({ result: Object.fromEntries(ids.map(i => { const n = noms[+i.slice(2) - 1000]; return [i, i.startsWith('68') ? { ds_meshui: 'D0' + i, ds_meshterms: [n, n + ' syn'], ds_idxlinks: MESH[n].map(treenum => ({ treenum })) } : { ds_meshui: 'C9', ds_meshterms: [n] }]; })) });
    if (u.includes('esearch')) {
      if (term.includes('[tt]')) { const s = sujet(term), n = s ? (term.startsWith('"') ? 2 : 4 + h(term) % 5) : h(term) % 3; const L = []; for (let i = 0; i < n; i++) { const id = String(1000000 + h(term + i)); art[id] = s || 'x'; L.push(id); } return JSON.stringify({ esearchresult: { count: String(n), idlist: L } }); }
      const reco = term.includes('MeSH Major Topic'), n = reco ? h(term) % 4 : h(term) % 31, L = []; for (let i = 0; i < Math.min(25, n); i++) L.push(String(2000000 + h((reco ? 'r' : 'a') + (i % 3 ? term : '') + i)));
      return JSON.stringify({ esearchresult: { count: String(n), idlist: L } }); }
    if (u.includes('efetch')) return '<?xml version="1.0"?><PubmedArticleSet>' + ids.map((id, i) => { const s = art[id] || 'Heart Arrest', L = s === '?' ? [noms[i % 4], noms[(i + 1) % 4], 'Humans'] : s === 'x' ? ['Humans'] : [s, 'Humans', i % 3 ? 'Adult' : 'Pain'];
      return `<PubmedArticle><MeshHeadingList>${L.map((t, k) => `<MeshHeading><DescriptorName UI="D${k}" MajorTopicYN="${k ? 'N' : 'Y'}">${t}</DescriptorName></MeshHeading>`).join('\n')}</MeshHeadingList></PubmedArticle>`; }).join('') + '</PubmedArticleSet>';
    return JSON.stringify({ result: Object.fromEntries(ids.map(i => { const k = +i; return [i, { title: `Study ${i} &lt;i&gt;of&lt;/i&gt; <b>care</b> &amp; co.`, source: ['Resuscitation', 'Crit Care', 'BMJ'][k % 3], sortpubdate: `2026/${String(k % 12 + 1).padStart(2, '0')}/03 00:00`, pubtype: [['Practice Guideline'], ['Meta-Analysis'], ['Randomized Controlled Trial'], ['Journal Article'], ['Letter']][k % 5] }]; })) });
  };
  let coupe = -1; const coupes = [];
  window.fetch = async u => { u = String(u); urls.push(u); if (coupe >= 0 && urls.length > coupe && u.includes('eutils')) { coupes.push(u); throw new Error('coupé'); } const r = rep(u); dit[u] = r; return new Response(r, { status: 200 }); };
  window.setTimeout = (f, ms, ...a) => ms >= 10000 ? vraiST(f, ms, ...a) : vraiST(f, 0, ...a);
  const etat = () => { const v = J(veille); delete v.lec; return v; };
  const passe = async (nom, force) => { urls.length = 0; coupes.length = 0; const av = etat(), A = J(fiches), P = J(protocols); _fxMemo = null; await veilleRun(force); const t = T => veilleItems(true).filter(it => veilleTab(it, T)).map(it => it.k);
    return { nom, force: !!force, avant: av, aides: A, protos: P, urls: urls.slice(), coupes: coupes.slice(), apres: etat(), panne: _vlErr, lire: veilleItems().filter(it => veilleTab(it, 'lire')).map(it => it.k), onglets: { star: t('star'), lues: t('lues'), ecart: t('ecart') },
      items: veilleItems(true).map(it => [it.k, it.ents.map(e => e.id), veilleSrc(it), veilleLien(it.k, it.p)]),
      els: veilleEls().map(e => ({ id: e.id, t: veilleTermsOf(e), m: veilleMode(e), sec: veilleElSec(e), c: veilleCause(e), p: (P => P && { t: P.terms, r: P.rows.map(x => [x.s, x.t, x.st, x.v || '', x.by || '', !!x.f]) })(veilleSjEffOf(e)) })) }; };
  fiches = titres.slice(0, 7).map((t, i) => aide('a' + i, t)).concat([aide('src', 'Anaphylaxie', { sources: src[1] }), aide('lib1', 'Hyperkaliémie', { validatedAt: '' }), aide('nov', 'Zzz inconnu', {}), aide('br', 'Brouillon', { status: 'draft' })]);
  protocols = corps.map((c, i) => proto('p' + i, ['Traumatisme du membre inférieur', 'Brûlures et noyade', 'Fracture du col', 'Douleur', 'Cheville et main'][i], c));
  veille = sanitizeVeille(null); veille.on = true;
  o.passes = [];
  o.passes.push(await passe('tout neuf'));
  o.passes.push(await passe('rien à faire'));
  { const ks = veilleItems(true).map(it => it.k); ks.slice(0, 12).forEach((k, i) => { veille.st[k] = { s: ['lu', 'cf', 'ec', '', 're'][i % 5], at: T0 - i * 1000, u: T0 - i * 900 }; if (i % 4 === 0) veille.st[k].star = true; }); }
  veille.els.a2 = { m: 'man', t: ['Status Epilepticus'] }; veille.els.a3 = { m: 'off', t: [] };
  { const k = veilleSujKey('Fracture du col fémoral'); veille.els.p0 = { m: 'sj', t: [], d: { [k]: '+', [veilleSujKey('Entorse de cheville')]: 'T:Ankle Injuries' }, n: { [k]: 'Fracture du col fémoral' }, r: {} }; }
  protocols[0] = proto('p0', 'Traumatisme du membre inférieur', '# Entorse de cheville\n# Fracture du col du fémur\n# Noyade\n'); fiches[6].title = 'Hyperkaliémie menaçante'; veille.scope = 'all'; veille.socs = ['erc', 'sfmu'];
  _veilleCfg0 = veilleCfg(veille);
  o.passes.push(await passe('réglé et classé'));
  coupe = 6; o.passes.push(await passe('coupure', true)); coupe = -1;
  o.reponses = dit;

  // --- l'état : relu, envoyé, fusionné
  const sale = { on: 1, scope: 'all', socs: ['erc', 'zz', 'xabc'], socx: [{ id: 'xabc', n: ' EUSEM ', ta: 'Eur J <Emerg>', url: 'javascript:x' }, { id: 'xvide', n: 'N', ta: '', url: '' }, { id: 'erc', n: 'x', ta: 'y' }], pause: '2026-13', els: { a: { m: 'off' }, b: { m: 'man', t: ['x', 'Heart Arrest', 'Heart Arrest'] }, c: { m: 'man', t: [] }, 'pas sûr!': { m: 'off' }, d: { m: 'sj', d: { 'Une Section': '-', 'autre': 'T:Burns', 'non': 'zz' }, n: { 'Une Section': 'Une Section' }, r: { q: 'x' } } },
    elu: { a: 5, b: -1, c: 'x' }, st: { 'pm:1': { s: 'lu', at: 3 }, 'pm:2': { s: 'zz', star: true }, 'pm:3': {}, 'nul': { s: 'lu' }, 'fx:has:p_1': { s: 'ec', at: 2, u: 9 }, 'pm:4': { s: '', u: 4 } },
    pub: { 'pm:1': { t: 'T', j: 'J', d: '2026-03', ty: 'reco' }, 'pm:9': { t: 'pas cité' }, 'fx:has:p_1': { t: 'H', j: 'HAS', d: 'x', ty: 'zz', u: 'chemin-ok' } }, fx: { at: 4, ids: ['fx:has:p_1', 'fx:has:p_1', 'pm:1'] },
    ca: { a: { at: 5, k: 'k', e: 'net', ids: ['pm:1', 'pm:77'], a: ['Burns'], ak: 't3:x', n: 3, r: 'zz', s: [['A b', 2.7], ['A b', 3], ['C', 3], ['Dd', 0]], sn: 200, sj: [{ s: 'S', t: 'Burns', tn: ['C26.200', 'zz'], r: 'inconnu', d: 4 }, { t: 1 }], sk: 'p1:s', so: 'ia' }, b: 3 }, cu: 12, tc: 1 };
  const sain = v => { const r = J(sanitizeVeille(v)); delete r.lec; return r; };
  o.lus = [null, {}, sale, { socs: ['erc'] }, { on: false, at: 4 }, o.passes[2].apres].map(x => ({ x, r: sain(x) }));
  o.sorties = [sale, o.passes[2].apres].map(x => ({ x, r: J(etatOut('veille', sanitizeVeille(x))) }));
  const E1 = o.passes[0].apres, E2 = o.passes[2].apres, vari = f => { const x = J(E2); f(x); return x; };
  const paires = [[E1, E2], [E2, E1], [{}, E2], [E2, {}], [E2, E2], [sale, E2], [E2, sale],
    [E2, vari(x => { x.cu = T0 + 9; x.scope = 'soc'; x.on = false; x.ca.a0.a = ['Zebra']; x.ca.a0.td = 5; x.ca.p1.sd = 4; x.ca.p1.sj[0].t = 'Pain'; })],
    [vari(x => { x.ca.a4.ak = 't3:autre'; x.elu = { a2: 50 }; x.ca.p0.sk = ''; }), vari(x => { x.elu = { a2: 60, a3: 1 }; delete x.els.a2; x.ca.p1.so = 'ia'; x.ca.a4.ta = T0 + 3; })]];
  o.fusions = paires.map(([l, r]) => { const d = J(etatOut('veille', sanitizeVeille(r))), m = etatMerge('veille', sanitizeVeille(l), d); const v = J(sanitizeVeille(J(m.v))); delete v.lec; return { l, r: d, v, change: !!m.change, pousse: !!m.pousse, rech: !!m.rech }; });
  // --- l'équipe
  const st = { l1: { 'pm:1': { s: 'lu', at: 5 }, 'pm:2': { s: 'ec', at: 5 }, 'pm:3': { s: '', at: 5 } }, l2: { 'pm:1': { s: 'cf', at: 7 }, 'pm:2': { s: 'ec', at: 2 } } };
  o.equipe = []; for (const L of [null, ['l1'], ['l1', 'l2'], ['l2', 'l3']]) for (const k of ['pm:1', 'pm:2', 'pm:3']) o.equipe.push({ L, k, r: vluAgg(st, L, k) }); o.equipeSt = st;
  o.t0 = T0; return o;
});
await b.close();
fs.writeFileSync('natif/AidesKit/Tests/AidesBibliothequeTests/vecteurs-veille.json', JSON.stringify(out));
console.log('passes :', out.passes.map(x => x.nom + ' ' + x.urls.length + ' adresses').join(' · '), '·', Object.keys(out.reponses).length, 'réponses ·', JSON.stringify(out).length, 'octets');
