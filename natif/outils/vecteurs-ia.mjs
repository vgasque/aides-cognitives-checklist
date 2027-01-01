// Produit les vecteurs de L'IA (A2203) À PARTIR DE LA PWA : demandes, contrôle des réponses, réglages et règle de
// l'établissement, cas cliniques (chapitres, choix, semaine), état d'« Apprendre ». Textes inventés.
// Usage, depuis la racine du dépôt, la PWA servie sur le port 8765 (`python3 -m http.server 8765`) :
//   node natif/outils/vecteurs-ia.mjs
import { chromium } from 'playwright';
import fs from 'fs';

const b = await chromium.launch(process.env.PW_CHROMIUM ? { executablePath: process.env.PW_CHROMIUM } : {});
const ctx = await b.newContext({ timezoneId: 'Europe/Paris' });
const p = await ctx.newPage();
await p.goto('http://localhost:8765/index.html?__actest');
await p.waitForFunction(() => typeof iaRelire === 'function');
const out = await p.evaluate(() => {
  const J = x => JSON.parse(JSON.stringify(x === undefined ? null : x));
  const T = 'Anaphylaxie\n\nPremiers gestes\n- Adrénaline intramusculaire : 0,5 mg, face antéro-latérale de la cuisse\n- Oxygène à haut débit\n- Remplissage vasculaire : 500 mL de cristalloïdes\n\nAux urgences\nSurveillance d’au moins six heures\n- Prescrire un auto-injecteur\n« Jamais » de corticoïdes seuls';
  const rep = 'Je fais de l’adrénaline en intramusculaire, puis je remplis. J’appelle le réanimateur. Je donne 1 mg';
  const longue = 'Un homme de 40 ans est amené après une piqûre de guêpe. Il est pâle, la pression est à 75/40 mmHg, la fréquence à 130/min.\n\n\n\nIl siffle.';
  const abs = 'We recommend intramuscular adrenaline as first-line treatment (Grade 1B). Corticosteroids are not recommended as first-line. High certainty.';
  const relires = [
    { acquis: [{ cite: 'Adrénaline intramusculaire' }, { cite: 'inventé de toutes pièces' }, { cite: 'Adrénaline intramusculaire' }, 3, null], manques: [{ cite: "Surveillance d'au moins six heures" }, { cite: 'court' }], partiel: [{ vous: 'je remplis', cite: 'Remplissage vasculaire : 500 mL' }, { vous: 'absent', cite: 'Oxygène à haut débit' }],
      ecarts: [{ vous: '1 mg', cite: '0,5 mg, face antéro-latérale' }, { vous: 'x', cite: 'Oxygène' }], hors: [{ vous: 'J’appelle le réanimateur' }, { vous: 'non dit' }, { vous: 'J’appelle le réanimateur' }] },
    {}, { acquis: 'x', hors: [{ vous: 'JE  FAIS' }], manques: [{ cite: '"Jamais" de corticoïdes' }, { cite: 'Oxygène  à\nhaut débit' }] }];
  const lires = [
    { niveau: 'reco', points: [{ cite: 'Adrénaline intramusculaire', effet: 'confirme', src: 'recommend intramuscular adrenaline', grade: '1B', note: 'même voie' }, { cite: 'Jamais » de corticoïdes', effet: 'x', src: 'Corticosteroids are not recommended', grade: 'Grade 9Z', note: 'dit 2 fois' },
      { cite: 'absent du texte', effet: 'nuance', src: 'High certainty' }, { cite: 'Oxygène à haut débit', effet: 'contredit', src: 'phrase absente' }, { cite: 'Oxygène à haut débit', effet: 'contredit', src: 'High certainty.', grade: '5 mg' }], absents: ['La surveillance prolongée', 'après 24 heures', '', 4] },
    { niveau: 'zzz', points: [], absents: [] }, { niveau: 'essai', points: [{ cite: 'Oxygène à haut débit', src: 'High certainty', effet: 'nuance' }] }];
  const cas = [
    [{ situation: longue, question: 'Quels sont vos premiers gestes ?', cite: ['Prescrire un auto-injecteur', 'Adrénaline intramusculaire', 'faux extrait ici', 'Oxygène à haut débit'] }, T, false],
    [{ situation: longue, cite: 'Oxygène à haut débit' }, T, false], [{ hors: true }, T, false], [{ situation: longue + ' Il a reçu 1 mg.', cite: 'Oxygène à haut débit' }, T, false],
    [{ situation: longue + ' CRP 120 mg/L, Hb 9 g/dL, 20 mL/kg.', cite: 'Oxygène à haut débit' }, T, false], [{ situation: longue + ' CRP 120 mg/L, Hb 9 g/dL.', cite: 'Oxygène à haut débit' }, T, false],
    [{ situation: 'trop court' }, T, false], [{ situation: longue, cite: ['rien de vrai'] }, T, false],
    [{ situation: longue, question: 'Que faites-vous ?', sujet: 'Choc anaphylactique', attendus: ['Adrénaline intramusculaire', 'Appeler du renfort', 'court', 'Appeler du renfort'] }, null, true],
    [{ situation: longue, sujet: 'Choc', attendus: ['Adrénaline 0,5 mg', 'Appeler du renfort'] }, null, true], [{ situation: longue, sujet: '', attendus: ['Adrénaline intramusculaire', 'Appeler du renfort'] }, null, true],
    [{ hors: true, situation: longue, sujet: 'Choc', attendus: ['Adrénaline intramusculaire', 'Appeler du renfort'] }, null, true],
    [{ situation: longue, sujet: 'Anaphylaxie', attendus: [{ t: 'Adrénaline en premier', src: 'recommend intramuscular adrenaline' }, { t: 'Pas de corticoïdes seuls', src: 'Corticosteroids are not recommended' }, { t: 'Ligne sans source', src: 'inventée' }, { t: 'Ligne nue' }] }, abs, 'src'],
    [{ hors: true }, abs, 'src'], [{ situation: longue, sujet: 'A', attendus: [{ t: 'Une seule ligne', src: 'High certainty' }] }, abs, 'src']];
  const quiz = [{ questions: [{ q: 'Quel est le premier traitement ?', cite: ['Adrénaline intramusculaire', 'faux'] }, { q: 'Combien de temps surveiller, 6 h ?', cite: ['Oxygène à haut débit'] }, { q: 'Court ?', cite: 'Oxygène à haut débit' }, { q: 'Que prescrire à la sortie du patient ?', cite: 'Prescrire un auto-injecteur' }, { q: 'Quel est le premier traitement ?', cite: 'Oxygène à haut débit' }] },
    { questions: [{ q: 'Une seule question valable ?', cite: 'Oxygène à haut débit' }] }, {}];
  const brutes = ['{"a":1}', 'Voici : ```json\n{"a":{"b":2}}\n``` fin', 'rien', '{cassé}', '[1,2]', '', 'x}{'];
  const ias = [null, {}, { on: true }, { on: true, cap: 30 }, { cap: '30' }, { on: true, t: { relire: false, quiz: true }, cons: { relire: ' a\u0000b ', lire: 3, cas: 'x'.repeat(2100) }, rev: false, srv: { p: 'mistral', m: 'mistral-large', h: 'ab12', e: true }, auto: { on: true, n: 10 }, aj: { d: '2027-01-01', n: 4.7 }, cap: 60, bg: 3, cu: 12 },
    { on: true, auto: { on: false, n: 7 }, bg: 3, cap: 30 }, { srv: { p: 'zz', m: 'a' } }, { srv: { p: 'claude', m: 'a b', h: 'é9*-zz' } }, { on: true, cap: 60, auto: { on: true, n: 20 } }, { on: true, cap: 30, auto: { on: true, n: 5 }, t: { relire: true, lire: true, cas: true, quiz: true } }];
  const etabs = [null, {}, { niv: 'lim', cap: 60, perso: false, four: ['mistral', 'x', 'mistral', 'claude'], cons: { relire: ' Sois bref \u0001', zz: 'a' }, key: { provider: 'gemini', model: 'gemini-pro', hint: 'zzzzz' } }, { niv: 'nor', cap: 15 }, { niv: 'q', cap: 12, four: [], key: { provider: 'nul' } }, { niv: 'sou', cap: '30', key: { provider: 'claude', model: 'a b' } }];
  const niveaux = ['lim', 'nor', 'sou'];
  const proto = (id, title, body) => migrateProtocol({ id, title, body, kind: 'protocol' });
  const L10 = n => Array.from({ length: n }, (_, i) => '- Ligne ' + i + ' assez longue pour porter un cas clinique').join('\n');
  const P = [proto('p1', 'Traumatismes', '# Cheville\n' + L10(6) + '\n\n# **Poignet** et main\nun\ndeux\n\ntrois\n# Court\nun\n```\n# pas un titre\n```\n# \n#sans\nA\nB\n'),
    proto('p2', 'Seul', '# Un seul\n' + L10(20)), proto('p3', '', 'Court'), proto('p4', 'Long', '# A\r\n' + L10(30) + '\r\n# B\r\n' + L10(3)), proto('p5', 'Code', '```\n# x\na\nb\nc\n# y\na\nb\nc\n```'), proto('p6', 'T', '| a | b |\n|---|---|\n| 1 | 2 |\n\n## S\n' + L10(8))];
  const E = [seed(), seed2(), ...P];
  const aprs = [null, {}, { mode: 'ia', src: 'pm', lieu: 'SMUR', non: { a: 1, 'b!': 1 }, cas: ['a', 'b', '__proto__', 'c', 'd', 'e', 'f', 'g'], lib: ['Sujet un', ' ', 'x'.repeat(100), 4], pm: ['123', 'abc', 45], ch: { p1: { t: 'c', j: ['A', '', 'B', 'C', 'D', 'E'] }, p2: null, p3: { t: 'z' } }, hl: { 'p1|SMUR': 1, 'p1|Ailleurs': 1, 'zz': 1 },
    sem: { w: '2026-53', f: { Urgences: 'p1', SMUR: 'libre', Autre: 'x' }, c: { Urgences: { id: 'p1', s: 'Situation\u0000 un', q: 'Que faire ?', ch: 'Cheville', a: ['x', ' ', 'y'] }, SMUR: { id: 'libre', s: 'S', q: 'Q', a: ['un seul'] }, Régulation: { id: 'libre', s: 'S', q: 'Q', a: ['un', 'deux'], sj: 'Sujet', r: ['r1', 'r2'], o: 'PMID 1' } } } },
    { sem: { w: '2026-533', f: { SMUR: 'a' } }, src: 'zz', lieu: 4 }, { sem: { w: '2026-5', c: { SMUR: { id: 'libre', s: 'S', q: 'Q', a: ['un', 'deux'], r: ['r1', ''] } } } }];
  const IDS = ['a', 'b', 'c', 'd', 'e', 'f', 'g', 'h', 'i', 'j', 'k'];
  const choix = []; [0, 1, 7, 101, -3].forEach(t => [1, 2, 4, 11].forEach(n => [[], ['a'], ['b', 'a', 'c']].forEach((vus, k) => { const non = k === 1 ? ['a', 'c'] : []; const r = apprCasChoix(IDS.slice(0, n).map(id => ({ e: { id } })), id => non.includes(id), vus, t); choix.push({ n, t, vus, non, r: r ? r.id : null }); })));
  const semaine = []; [0, 1, 2, 5, 52].forEach(t => [0, 1, 2, 3, 4, 10].forEach(n => semaine.push({ n, t, r: apprCasSemaine(IDS.slice(0, n), t, ['Urgences', 'Régulation', 'SMUR']) })));
  const gardees = [{ e: 'p1', at: 5, t: 'Titre', ref: 'J · 2026', r: { niveau: 'reco', points: [{ cite: 'un extrait', effet: 'contredit', src: 'a sentence', grade: '1B', note: 'sans chiffre' }, { cite: '', src: 'x' }, { cite: 'c', src: 's', effet: 'q', grade: '***', note: '3 fois' }], absents: ['a', 'b2', 5], rej: 2.9, chif: -1 } }, { e: '__proto__', r: {} }, { e: 'a' }, null, { e: 'a', r: { points: 'x' } }];
  const mot = (k, d, c) => iaPrompt(k, d, c, true);
  return {
    norm: ['L’Été  « Ça »', '**gras** ==s==', 'ﬁn a', '', '" x "'].map(s => ({ s, r: iaNorm(s) })),
    cite: [['Oxygène à', T, 0], ['oxygène', T, 8], ['haut débit\n- Remplissage', T, 0], ['x'.repeat(321), 'x'.repeat(400), 0], ['né', 'né', 2]].map(([c, t, m]) => ({ c, t, m, r: iaCite(c, t, m || undefined) })),
    parse: brutes.map(s => ({ s, r: J(iaParse(s)) })), T, rep, abs,
    relire: relires.map(o => ({ o, r: iaRelire(o, T, rep) })),
    lire: lires.flatMap(o => [false, true].map(art => { const r = iaLire(o, T, abs, art); return { o, art, r, v: iaVerdict(r), note: iaLireNote(r, { titre: ' Une parution ', ref: art ? '' : 'J · 2026' }) }; })),
    cas: cas.map(([o, t, l]) => ({ o, t, l: l === true ? 'libre' : l || '', r: J(iaCas(o, t === null ? undefined : t, l)) })),
    quiz: quiz.map(o => ({ o, r: iaQuiz(o, T) })),
    mesh: [[{ t: ['Ankle Injuries', 4, ' x;y '] }, 3], [{ t: ['a'] }, 2], [{}, 0]].map(([o, n]) => ({ o, n, r: iaMeshParse(o, n) })),
    typo: ['Que faire ? « oui » : non !', 'a  ?'].map(s => ({ s, r: iaTypo(s) })),
    art: ['a\r\nb\u0000 c   d \n\n\n\n e', 'x'.repeat(90010), ''].map(s => ({ s, r: artTexte(s) })),
    demandes: {
      relire: mot('relire', { q: 'Que faire ?', texte: T, rep }, ''), relireC: mot('relire', { q: 'Q', texte: T, rep }, '  Ma consigne '), lire: mot('lire', { pub: 'Titre\nJ', texte: T }, ''), lireArt: mot('lire', { pub: 'Titre\nJ', texte: T, art: { t: 'x' } }, ''),
      cas: mot('cas', { lieu: 'SMUR', texte: T }, ''), libre: mot('cas', { lieu: 'SMUR', libre: true, vus: '' }, ''), libreV: mot('cas', { lieu: 'Urgences', libre: true, vus: 'a\nb' }, ''), src: mot('cas', { lieu: 'Régulation', libre: true, vus: '', doc: abs }, ''), quiz: mot('quiz', { texte: T }, ''), mesh: iaMeshPrompt(' Trauma ', ['Cheville', 'Poignet']) },
    err: ['cle', 'modele', 'plafond', 'debit', 'refus', 'coupe', 'demande', 'fournisseur', 'refuse', 'regle', 'niveau', 'reseau', 'config', 'hors', 'zz'].flatMap(e => [0, 15, 60].map(m => ({ e, m, r: iaErrMsg(e, 'mistral', m) }))),
    ia: ias.map(x => { const v = sanitizeIa(x), n = iaNiveau(v); return { x, v: J(v), n, out: J(etatOut ? v : v), pose: niveaux.map(k => J(iaNivPose(J(v), k))), borne: etabs.map(E => { const w = J(v); iaEtabBorne(w, iaEtabNorm(E)); return J(w); }) }; }),
    fusion: ias.flatMap(a => ias.map(r => ({ a, r, m: J(etatMerge('ia', sanitizeIa(a), r)) }))),
    etab: etabs.map(E => { const n = iaEtabNorm(E); return { E, r: J(n), max: iaEtabMax(n), ouvre: niveaux.map(k => iaNivOuvert(k, n)) }; }),
    gardees: gardees.map(x => ({ x, r: J(veilleLecOk(x)) })),
    els: E.map(e => { const C = Array.isArray(e.blocks) ? [] : apprChapitres(e.body); return { e: J(e), C, score: apprCasScore(e), tout: apprCasTexte(e, null), ch: C.map(c => apprCasTexte(e, c)), ou: ['Ligne 2 assez longue', 'Adrénaline', 'choquable', 'rien du tout'].map(c => ({ c, r: iaOu(e, c) })) }; }),
    propose: [[], ['Cheville'], ['A', 'B', 'C'], ['C', 'A', 'B']].map(j => ({ j, r: apprChapPropose([{ t: 'A' }, { t: 'B' }, { t: 'C' }], j) })),
    choix, semaine, apr: aprs.map(x => ({ x, r: J(sanitizeAppr(x)) })),
    pm: ['Urgences', 'Régulation', 'SMUR'].map(l => ({ l, r: apprPmQuery(l, 2027) })),
    nc: ['« Un » | deux ;', '**Gras** : L’eau.', '  '].map(s => ({ s, r: apprNormCite(s) })),
  };
});
await b.close();
const url = new URL('../AidesKit/Tests/AidesBibliothequeTests/vecteurs-ia.json', import.meta.url);
fs.writeFileSync(url, JSON.stringify(out) + '\n');
console.log(Object.entries(out).map(([k, v]) => k + ':' + (Array.isArray(v) ? v.length : 1)).join(' '), fs.statSync(url).size);
