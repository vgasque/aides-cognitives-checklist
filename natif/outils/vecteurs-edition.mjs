// Produit les vecteurs de test des VERBES D'ÉDITION (lot natif 4) À PARTIR DE LA PWA (`listDel`, `listMove`,
// `listReorder`, `entrySpan`, `entryMoveSpan`, `entryDegrouper`, `entryVers`, `entryGroupes`, `entryRegleTxt`,
// `stepLignes`, `stepPlate`, `edLiensOk` de `__ac_test__`), pour que `Edition.swift` soit comparé à la source.
// Usage, depuis la racine du dépôt, la PWA servie sur le port 8765 (`python3 -m http.server 8765`) :
//   node natif/outils/vecteurs-edition.mjs
import { chromium } from 'playwright';
import fs from 'fs';
const ex = JSON.parse(fs.readFileSync('natif/AidesKit/Sources/AidesModele/Ressources/exemples.json','utf8'));
const b = await chromium.launch(process.env.PW_CHROMIUM?{executablePath:process.env.PW_CHROMIUM}:{});
const p = await (await b.newContext({ timezoneId: 'Europe/Paris' })).newPage();
await p.goto('http://localhost:8765/index.html?__actest');
await p.waitForFunction(() => window.__ac_test__ && window.__ac_test__.entryVers);
// Une aide synthétique : des critères hors groupe puis trois groupes (A1305), et des listes à plusieurs lignes.
const synth = {
  id: 'f-synth', title: 'Synthèse', category: '', code: 'SYN',
  items: [
    { id: 'c1', role: 'entry', do: 'Hors 1', level: 1 },
    { id: 'c2', role: 'entry', do: 'Hors 2', expect: '> 3', level: 1 },
    { id: 'g1', role: 'entry', do: 'Gravité', grp: { r: 'n', n: 2 }, level: 1 },
    { id: 'c3', role: 'entry', do: 'A', level: 1 },
    { id: 'c4', role: 'entry', do: 'B', level: 1 },
    { id: 'c5', role: 'entry', do: 'C', level: 1 },
    { id: 'g2', role: 'entry', do: '', grp: { r: 'un' }, level: 1 },
    { id: 'c6', role: 'entry', do: 'D', level: 1 },
    { id: 'g3', role: 'entry', do: 'Score', grp: { r: 'score', s: '≥ 4' }, level: 1 },
    { id: 'c7', role: 'entry', do: 'E', expect: '2 pts', level: 1 },
    { id: 'c8', role: 'entry', do: '', level: 1 },
    { id: 'w1', role: 'watch', do: 'PA', level: 1 }, { id: 'w2', role: 'watch', do: 'FC', level: 1 },
    { id: 'w3', role: 'watch', do: 'SpO2', level: 1 }, { id: 'w4', role: 'watch', do: 'Diurèse', level: 1 },
    { id: 's1', role: 'do', do: 'Étape', level: 1 },
  ],
  blocks: [{ id: 'b1', kind: 'do', title: 'Prise en charge', items: ['s1'], next: null }],
  start: 'b1', timers: [], counters: [], excursions: [], sources: [],
};
const aides = [ex[0], ex[1], synth];
const out = await p.evaluate(({aides}) => {
  const T = window.__ac_test__;
  const mig = k => T.migrate(JSON.parse(JSON.stringify(aides[k])));
  const ids = a => a.map(x => x.id);
  const listes = [];
  const listOps = [
    [0,'differentials','del',[1]], [0,'posology','move',[0,2]], [0,'posology','move',[2,0]], [0,'verify','move',[1,5]],
    [1,'confirmation','del',[0]], [1,'notForget','move',[0,1]], [2,'verify','move',[3,1]], [2,'verify','del',[3]],
    [2,'verify','reorder',[[3,0,2]]], [2,'confirmation','move',[1,4]],
  ];
  for (const [k, key, op, args] of listOps) {
    const f = mig(k);
    const L0 = T.listItems(f, key);
    if (op === 'del') T.listDel(f, key, args[0]);
    else if (op === 'move') T.listMove(f, key, args[0], args[1]);
    else T.listReorder(f, key, args[0].map(i => L0[i]));
    listes.push({ aide: k, liste: key, op, args, avant: ids(L0), apres: ids(T.listItems(f, key)), pool: ids(f.items) });
  }
  const f = mig(2), L = T.listItems(f, 'confirmation'), by = Object.fromEntries(L.map(x => [x.id, x]));
  const groupes = [];
  for (let i = 0; i < L.length; i++) groupes.push({ op: 'span', i, r: T.entrySpan(L, i) });
  for (const [from, n, to] of [[2,4,9],[2,4,0],[6,2,2],[8,3,2],[2,4,4],[0,1,11],[9,1,3]])
    groupes.push({ op: 'move', from, n, to, r: ids(T.entryMoveSpan(L, from, n, to)) });
  for (const i of [2, 6, 8, 0]) groupes.push({ op: 'degr', i, r: ids(T.entryDegrouper(L, i)) });
  const neuf = { id: 'gN', role: 'entry', do: '', grp: { r: 'tous' }, level: 1 };
  for (const [M, h] of [[['c1','c6'],'g1'],[['c3','c4'],null],[['c7','g2'],'gN'],[['c2'],'g3'],[['c5','c6','c7'],'g2']])
    groupes.push({ op: 'vers', M, h, r: ids(T.entryVers(L, M.map(x => by[x]), h === 'gN' ? neuf : h ? by[h] : null)) });
  const E = T.entryGroupes(L);
  const rang = { hors: ids(E.hors), groupes: E.groupes.map(g => ({ tete: g.h.id, l: ids(g.l) })), n: E.n };
  const regles = [[{r:'tous'},3],[{r:'un'},2],[{r:'n',n:2},3],[{r:'n'},0],[{r:'tranche'},4],[{r:'score',s:'≥ 4'},2],[{r:'score'},2]]
    .map(([g, m]) => ({ g, m, r: T.entryRegleTxt(g, m) }));
  const lignes = ['- Oxygène\n* Voie veineuse\n• Scope', '1. Un\n2) Deux\na. Trois\n[x] Quatre\n- [ ] Cinq',
    '  \n\u00a0Adrénaline\u00a0IM \r\n\r\n—  Remplissage', '+ un · deux\n· trois\n12. douze\n1234. pas une puce',
    Array.from({length: 70}, (_, i) => 'ligne ' + i).join('\n')].map(t => ({ t, r: T.stepLignes(t) }));
  const plates = [
    { id: 'a', role: 'do', do: 'x', level: 1 }, { id: 'b', role: 'do', do: 'x', level: 2 },
    { id: 'c', role: 'do', do: 'x', expect: 'y', level: 1 }, { id: 'd', role: 'do', do: 'x', memory: true, level: 1 },
    { id: 'e', role: 'do', do: 'x', starts: 't1', level: 1 }, { id: 'f', role: 'do', do: 'x', note: ' ', level: 1 },
    { id: 'g', role: 'do', do: 'x', repeat: 'once', level: 1 }, { id: 'h', role: 'do', do: 'x', dual: true, level: 1 },
  ].map(it => ({ it, r: T.stepPlate(it) }));
  const liens = [];
  for (const k of [0, 1]) {
    const a0 = mig(k);
    for (const t of a0.timers) { const a = mig(k); a.timers = a.timers.filter(x => x.id !== t.id); const r = T.edLiensOk(a);
      liens.push({ aide: k, minuteur: t.id, r: { liens: r.liens, seuils: r.seuils, jalons: r.jalons, compteurs: r.cns.map(c => c.n) } }); }
    for (const c of a0.counters) { const a = mig(k); a.counters = a.counters.filter(x => x.id !== c.id); const r = T.edLiensOk(a);
      liens.push({ aide: k, compteur: c.id, r: { liens: r.liens, seuils: r.seuils, jalons: r.jalons, compteurs: r.cns.map(c => c.n) } }); }
  }
  // La relecture (`reviewNotes`, `stepNote`) sur une aide qui porte chaque défaut.
  const long = 'Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua';
  const rel = T.migrate({ id: 'f-rel', title: 'Relecture', category: '', code: '',
    items: [
      ...[1,2,3,4].map(i => ({ id: 'm'+i, role: 'do', do: 'Rappel '+i, memory: true, level: 1 })),
      { id: 'm5', role: 'do', do: '**'+long.slice(0, 100)+'**', expect: 'valeur longue', memory: true, level: 3 },
      ...[1,2,3,4,5,6,7].map(i => ({ id: 's'+i, role: 'do', do: 'Étape '+i, level: 1 })),
      { id: 's8', role: 'do', do: 'Oxygène · voie veineuse · scope', level: 1 },
      { id: 's9', role: 'do', do: long, level: 1 },
      { id: 'd1', role: 'do', do: 'Seule', level: 1 },
    ],
    blocks: [
      { id: 'b1', kind: 'do', title: 'Prise en charge', items: ['m1','m2','m3','m4','m5','s1','s2'], next: 'b2' },
      { id: 'b2', kind: 'decision', question: 'Choquable ?', options: [{ label: 'Oui', target: 'b3' }, { label: 'Non', target: null }, { label: 'Peut-être', target: null }, { label: '', target: null }] },
      { id: 'b3', kind: 'do', title: '', items: ['s3','s4','s5','s6','s7','s8','s9','d1'], next: null },
    ],
    start: 'b1',
    timers: [{ id: 't1', label: 'Cycle', type: 'interval', seconds: 0 }, { id: 't2', label: '', type: 'interval', seconds: 120 }],
    counters: [], excursions: [{ label: 'Anaphylaxie', target: '' }, { label: 'Hypoxie', target: 'b3' }], sources: [] });
  const relecture = { aide: rel, notes: T.reviewNotes(rel).map(n => ({ at: n.at, cible: n.cible, txt: n.txt })),
    etapes: ['Oxygène · voie veineuse · scope', long, 'Simple', '1 + 1 mg', 'a + b + c'].map(t => ({ t, r: T.stepNote(t) })) };
  return { synth: aides[2], relecture, listes, groupes, rang, regles, lignes, plates, liens };
}, {aides});
fs.writeFileSync('natif/AidesKit/Tests/AidesModeleTests/vecteurs-edition.json', JSON.stringify(out, null, 1));
await b.close();
