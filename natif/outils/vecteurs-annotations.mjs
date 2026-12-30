// Produit les vecteurs des ANNOTATIONS D'UN PDF (lot natif 6 bis) À PARTIR DE LA PWA : `Annotations.swift` est comparé à
// la source — lecture et bornes (`annClean`, `annNorm`), histoire (`annDo`, `annUndo`, `annRedo`, `annOut`), synchro
// (`annFusion`, `annEnvoi`, `annNeuves`), droits, fil, liste, géométrie (`annBox`, `annHit`, `annMove`, `annDroite`,
// `annForme`, `annContrainte`, `annTete`, `annSimplifie`, `annCoupe`), texte (`annQuads`, `annTexte`, `annBouts`,
// `annEtendre`) et redimensionnement (`annPoignees`, `annRedimX`, `annRzMot`), `annTour`.
// Usage, depuis la racine du dépôt, la PWA servie sur le port 8765 (`python3 -m http.server 8765`) :
//   node natif/outils/vecteurs-annotations.mjs
import { chromium } from 'playwright';
import fs from 'fs';

const b = await chromium.launch(process.env.PW_CHROMIUM ? { executablePath: process.env.PW_CHROMIUM } : {});
const p = await b.newPage();
await p.goto('http://localhost:8765/index.html?__actest');
await p.waitForFunction(() => typeof annClean === 'function');
const out = await p.evaluate(() => {
  const IM = 'data:image/png;base64,iVBORw0KGgo=';
  const lus = [
    { id: 'a1', t: 'hl', p: 0, c: 'vert', w: 2, at: 1000, q: [10, 20, 30, 20, 10, 10, 30, 10], qt: '  passage  ' },
    { id: 'a2', t: 'pen', p: 3, ps: [[1, 2, 3, 4, 5, 6]], sg: 1, by: 'moi', s: 'lib1', au: 'v@x.fr', f: 'abcdef12' },
    { id: 'a3', t: 'mk', p: 1, ps: [[1, 2]], sg: 1, c: 'violet', w: 7 },
    { id: 'a4', t: 'txt', p: 0, r: [0, 0, 50, 20], tx: 'Bonjour', pt: 18, s: 'lib1', au: 'x' },
    { id: 'a5', t: 'txt', p: 0, r: [0, 0, 50, 20], s: 'vieux texte' },
    { id: 'a6', t: 'note', p: 2, r: [5, 5, 23, 23], tx: '   ' },
    { id: 'a7', t: 'rep', p: 2, pa: 'a6', tx: 'réponse' },
    { id: 'a8', t: 'rep', p: 2, pa: '__proto__', tx: 'x' },
    { id: 'a9', t: 'img', p: 0, r: [0, 0, 10, 10], im: IM },
    { id: 'b1', t: 'img', p: 0, r: [10, 0, 0, 10], im: IM },
    { id: 'b2', t: 'img', p: 0, r: [0, 0, 10, 10], im: 'data:image/gif;base64,AAAA' },
    { id: 'b3', t: 'stp', p: 0, r: [0, 0, 10, 10], tx: 'Validé le 28/12/2026' },
    { id: 'b4', t: 'stp', p: 0, r: [0, 0, 10, 10], tx: 'Validé le 2/12/2026' },
    { id: 'b5', t: 'arr', p: 4, g: [0, 0, 100, 50], del: 5, by: '' },
    { id: 'b6', t: 'rect', p: 4, g: [0, 0, 100] },
    { id: 'b7', t: 'hl', p: 0, q: [1, 2, 3] },
    { id: 'b8', t: 'xx', p: 0 },
    { id: 'b9', t: 'hl', p: 1.5, q: [1, 2, 3, 4, 5, 6, 7, 8] },
    { id: 'c1', t: 'ell', p: 10000, g: [0, 0, 1, 1] },
    { id: 'c2', t: 'line', p: 0, g: [0, 0, 2e6, 1] },
    { id: 'toString', t: 'line', p: 0, g: [0, 0, 1, 1] },
    { id: 'c3', t: 'note', p: 0, r: [0, 0, 1, 1], tx: 'n', f: 'court' , at: -4, del: 0 },
    'chaîne', null, [1, 2],
  ];
  const clean = lus.map(x => annClean(x));

  // histoire
  const N = (o) => JSON.parse(JSON.stringify(o));
  const A = { id: 'h1', t: 'pen', p: 0, c: 'rouge', w: 1, at: 1, ps: [[0, 0, 10, 10]] };
  const B = { id: 'h2', t: 'img', p: 1, c: 'jaune', w: 1, at: 2, r: [0, 0, 20, 20], im: IM };
  const histoire = [];
  {
    const st = annVide();
    annDo(st, [{ id: 'h1', b: null, x: A }], 10); histoire.push(N(annOut(st)));
    annDo(st, [{ id: 'h2', b: null, x: B }], 20); histoire.push(N(annOut(st)));
    const B2 = annMove(B, 5, 5);
    annDo(st, [{ id: 'h2', b: B, x: B2 }], 30); histoire.push(N(annOut(st)));
    annDo(st, [{ id: 'h1', b: A, x: null }], 40); histoire.push(N(annOut(st)));
    annUndo(st, 50); histoire.push(N(annOut(st)));
    annUndo(st, 60); histoire.push(N(annOut(st)));
    annRedo(st, 70); histoire.push(N(annOut(st)));
    annDo(st, [{ id: 'h1', b: A, x: null }], 80); histoire.push(N(annOut(st)));
    st.h = []; st.r = []; histoire.push(N(annOut(st)));
    st.d = { h1: 90 }; st.sc = 'm'; histoire.push(N(annOut(st)));
  }
  // norm
  const raws = [
    histoire[2], histoire[7], histoire[9],
    { v: 1, a: { x1: { id: 'x2', t: 'pen', p: 0, ps: [[1, 1]] }, x3: { id: 'x3', t: 'pen', p: 0, ps: [[1, 1]] } },
      h: [{ t: 5, c: [{ id: 'x3', b: null, x: { id: 'x3', t: 'pen', p: 0, ps: [[1, 1]] } }] }, { t: 6, c: [] }, 'x', { c: [{ id: 'x3', b: null, x: null }] }],
      r: null, d: { x3: 7, __proto__: 3, 'mauvais id': 4, x4: -1 }, sc: 'x' },
    null, 'x', { a: [1] },
  ];
  const norm = raws.map(r => N(annOut(annNorm(r))));

  // fusion
  const fusions = [];
  {
    const base = () => { const st = annNorm({ v: 1, a: { f1: { id: 'f1', t: 'pen', p: 0, ps: [[0, 0, 1, 1]], at: 1 }, f2: { id: 'f2', t: 'note', p: 0, r: [0, 0, 18, 18], tx: 'n', s: 'L1', by: 'u2' } } }); st.d = { f1: 500 }; return st; };
    const rows = [
      [{ id: 'f1', at: 400, data: { t: 'pen', p: 0, ps: [[9, 9, 9, 9]] }, owner: 'u1' }],
      [{ id: 'f1', at: 600, data: { t: 'pen', p: 0, ps: [[9, 9, 9, 9]] }, owner: 'u1' }],
      [{ id: 'f2', at: 100, del: true }],
      [{ id: 'f3', at: 100, lib: 'L1', owner: 'u3', author: 'c@x.fr', data: { t: 'rep', p: 0, pa: 'f2', tx: 'ok' } }],
      [{ id: 'f3', at: 100, lib: null, owner: null, data: { t: 'txt', p: 0, r: [0, 0, 5, 5] } }],
      [{ id: 'f2', at: 100, lib: 'L1', owner: 'u2', data: { t: 'note', p: 0, r: [0, 0, 18, 18], tx: 'n', c: 'jaune', w: 1, at: 0 } }],
      [{ id: '__proto__', at: 1, data: {} }, { id: 'f4', at: 1, data: 'x' }, { id: 'f5', del: true, at: 1 }],
      [{ id: 'f1', at: 0, del: true }],
    ];
    for (const r of rows) { const st = base(); const n = annFusion(st, r); fusions.push({ rows: r, n, st: N(annOut(st)), neuves: annNeuves(st, r, new Set(['f1']), 'u3') }); }
  }
  // envoi
  const envois = [];
  {
    const st = annNorm({ v: 1, a: {
      e1: { id: 'e1', t: 'pen', p: 0, ps: [[0, 0]] },
      e2: { id: 'e2', t: 'pen', p: 0, ps: [[0, 0]], s: 'L1', by: 'moi' },
      e3: { id: 'e3', t: 'pen', p: 0, ps: [[0, 0]], s: 'L1', by: 'autre', del: 9 },
      e4: { id: 'e4', t: 'rep', p: 0, pa: 'e9', tx: 'r', s: 'L2', by: 'moi' },
      e5: { id: 'e5', t: 'pen', p: 0, ps: [[0, 0]], by: 'autre' },
      e6: { id: 'e6', t: 'pen', p: 0, ps: [[0, 0]], s: 'L2', by: 'moi' },
    } });
    st.d = { e1: 1767000000000, e2: 1767000000500, e3: 1767000001000, e4: 1767000002000, e5: 3, e6: 4, e7: 5 };
    for (const roles of [{ L1: 'admin', L2: 'reader' }, { L1: 'editor' }, {}]) {
      const r = annEnvoi(st, 'att1', 'moi', l => roles[l]);
      envois.push({ roles, rows: r.rows, ids: r.ids, drop: r.drop.sort() });
    }
  }
  // droits
  const X = [{ t: 'pen' }, { t: 'pen', s: 'L', by: 'moi' }, { t: 'pen', s: 'L', by: 'autre' }, { t: 'rep', s: 'L', by: 'moi' }, { t: 'pen', s: 'L' }];
  const droits = [];
  for (const x of X) for (const roles of [{ L: 'admin' }, { L: 'editor' }, { L: 'reader' }, {}]) droits.push({ x, roles, d: annDroit(x, 'moi', l => roles[l]) });
  // fil et liste
  const stF = annNorm({ v: 1, a: {
    n1: { id: 'n1', t: 'note', p: 1, r: [10, 700, 28, 718], tx: 'note' },
    r1: { id: 'r1', t: 'rep', p: 1, pa: 'n1', tx: 'b', at: 20 },
    r2: { id: 'r2', t: 'rep', p: 1, pa: 'n1', tx: 'a', at: 10 },
    r3: { id: 'r3', t: 'rep', p: 1, pa: 'n1', tx: 'c', at: 10, del: 3 },
    l1: { id: 'l1', t: 'pen', p: 0, ps: [[0, 100, 10, 200]], by: 'autre' },
    l2: { id: 'l2', t: 'rect', p: 0, g: [0, 300, 50, 350], s: 'L' },
    l3: { id: 'l3', t: 'hl', p: 1, q: [0, 800, 10, 800, 0, 790, 10, 790], f: 'ancienfp1' },
    l4: { id: 'l4', t: 'txt', p: 0, r: [0, 300, 40, 320], tx: 'x', by: 'moi' },
  } });
  const fil = annFil(stF, 'n1').map(x => x.id);
  const listes = {};
  for (const f of ['tout', 'moi', 'lib']) for (const fp of [null, 'nouveaufp']) listes[f + ':' + fp] = annListe(stF, f, 'moi', fp).map(r => [r.x.id, r.p, r.y, r.n]);
  const ailleurs = [annAilleurs(stF, null), annAilleurs(stF, 'nouveaufp'), annAilleurs(stF, 'ancienfp1')];

  // géométrie
  const G = [
    { id: 'g1', t: 'pen', p: 0, w: 2, ps: [[0, 0, 10, 0, 10, 10], [50, 50]] },
    { id: 'g2', t: 'mk', p: 0, w: 0, ps: [[0, 0, 100, 0]] },
    { id: 'g3', t: 'rect', p: 0, w: 1, g: [100, 100, 0, 0] },
    { id: 'g4', t: 'ell', p: 0, w: 1, g: [0, 0, 100, 50] },
    { id: 'g5', t: 'arr', p: 0, w: 2, g: [0, 0, 100, 0] },
    { id: 'g6', t: 'line', p: 0, w: 1, g: [0, 0, 0, 0] },
    { id: 'g7', t: 'hl', p: 0, w: 1, q: [0, 20, 30, 20, 0, 10, 30, 10, 0, 8, 20, 8, 0, 0, 20, 0] },
    { id: 'g8', t: 'txt', p: 0, w: 1, r: [10, 10, 60, 30], tx: 'a' },
    { id: 'g9', t: 'img', p: 0, w: 1, r: [0, 0, 40, 20], im: IM },
    { id: 'h1', t: 'stp', p: 0, w: 1, r: [0, 0, 40, 12], tx: 'Vu' },
    { id: 'h2', t: 'txt', p: 0, w: 2, pt: 24, r: [0, 0, 80, 30], tx: 'a' },
    { id: 'h3', t: 'pen', p: 0, w: 1, ps: [[5, 5]] },
  ];
  const pts = [[5, 0], [50, 1], [50, 25], [0, 25], [100, 50], [-3, -3], [10, 5], [50, 50], [25, 15], [101, 101], [60, 0]];
  const geo = G.map(x => ({
    x, box: annBox(x), boite: annBoite(x), sorte: annPoigneeSorte(x),
    hit: pts.map(pt => [annHit(x, pt[0], pt[1], 2, false), annHit(x, pt[0], pt[1], 2, true)]),
    move: annMove(x, 3, -4), poignees: annPoignees(x, false), cotes: annPoignees(x, true),
    tete: x.t === 'arr' ? annTete(x) : null,
  }));
  const redim = [];
  for (const x of G) for (const h of ['a', 'b', 'nw', 'ne', 'sw', 'se', 'n', 's', 'w', 'e']) for (const pt of [[120, 80], [-20, -10], [2, 1], [0, 0], [30, 60]]) for (const maj of [false, true]) {
    const y = annRedimX(x, h, pt, maj); redim.push({ i: G.indexOf(x), h, pt, maj, y, mot: annRzMot(x, y) });
  }
  const traces = [
    [0, 0, 20, 1, 40, -1, 60, 0.5, 100, 1], [0, 0, 1, 20, -1, 40, 0, 100], [0, 0, 30, 30, 60, 62, 100, 100], [0, 0, 1, 1],
    [0, 0, 50, 40, 100, 0], [0, 0, 100, 0, 100, 100, 0, 100, 0, 2, 1, 1],
    (() => { const o = []; for (let i = 0; i <= 24; i++) { const a = i / 24 * 2 * Math.PI; o.push(50 + 50 * Math.cos(a), 30 + 30 * Math.sin(a)); } return o; })(),
    [0, 0, 100, 0, 100, 100, 0, 100],
  ];
  const formes = traces.map(t => ({ t, droite: annDroite(t, 2), forme: annForme(t, 2), simple: annSimplifie(t, 30) }));
  const contraintes = [];
  for (const t of ['rect', 'ell', 'line', 'arr']) for (const pt of [[30, 10], [-30, 10], [10, -40], [0, 0], [17, 19]]) contraintes.push({ t, pt, g: annContrainte(t, [5, 5], pt) });
  const coupes = ['Une phrase assez longue pour être coupée en morceaux', '  espaces  devant\net ligne\n\nvide', 'motextrêmementlongsansespace court', ''].map(t => [t, annCoupe(t, 12)]);

  // texte
  const runs = [
    { x: 10, y: 700, w: 100, h: 10, n: 10, str: 'Adrénaline' },
    { x: 115, y: 700, w: 60, h: 10, n: 6, str: ' 1 mg,' },
    { x: 10, y: 685, w: 140, h: 10, n: 14, str: 'toutes les 4 m' },
    { x: 10, y: 670, w: 0, h: 10, n: 0, str: '' },
    { x: 10, y: 655, w: 90, h: 10, n: 9, str: 'in été là' },
  ];
  const fr = (i, k) => runs[i].n ? k / runs[i].n : 0;
  const texte = [];
  for (const [a, bb] of [[{ i: 0, k: 2 }, { i: 1, k: 3 }], [{ i: 2, k: 5 }, { i: 0, k: 0 }], [{ i: 0, k: 0 }, { i: 4, k: 9 }], [{ i: 1, k: 6 }, { i: 1, k: 2 }], [{ i: 3, k: 0 }, { i: 3, k: 0 }]]) {
    const q = annQuads(runs, a, bb, fr);
    texte.push({ a, b: bb, q, t: annTexte(runs, a, bb), bouts: annBouts(runs, fr, q) });
  }
  const sous = [[50, 703], [200, 690], [12, 660], [0, 0], [130, 650]].map(pt => [pt, annRunAt(runs, pt[0], pt[1])]);
  const etendre = [];
  { const x = { id: 'e', t: 'hl', p: 0, c: 'jaune', w: 1, at: 0, q: annQuads(runs, { i: 0, k: 2 }, { i: 1, k: 3 }, fr) };
    const bo = annBouts(runs, fr, x.q);
    for (const h of ['a', 'b']) for (const pt of [[40, 703], [140, 688], [60, 657], [0, 0]]) etendre.push({ h, pt, y: annEtendre(runs, fr, x, bo, h, pt) });
    etendre.push({ x, bo }); }
  const mots = [['un mot là', 4, true], ['un mot là', 4, false], ['un mot là', 0, false], ['un mot là', 9, true], ['ab  cd', 3, true]].map(([s, k, f]) => [s, k, f, annMot(s, k, f)]);
  const neuvesTxt = [[0, 0], [1, 0], [3, 0], [0, 1], [0, 2], [1, 1], [2, 3]].map(([a, r]) => [a, r, annNeuvesTxt({ a, r })]);
  const tours = [0, 1, 2, 3, -1, 5].map(k => [k, annTour([1, 2, 0, -3], k)]);
  return { lus, clean, histoire, raws, norm, fusions, envois, droits, fil, listes, ailleurs, geo, G, pts, redim, formes, contraintes, coupes,
    runs, texte, sous, etendre, mots, neuvesTxt, tours };
});
await b.close();
fs.writeFileSync('natif/AidesKit/Tests/AidesModeleTests/vecteurs-annotations.json', JSON.stringify(out, null, 0) + '\n');
console.log('vecteurs-annotations.json :', Object.keys(out).map(k => k + '=' + (Array.isArray(out[k]) ? out[k].length : '·')).join(' '));
