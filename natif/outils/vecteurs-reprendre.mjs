// Produit les vecteurs de « REPRENDRE » (lot natif 7 bis) À PARTIR DE LA PWA : `Reprendre.swift` est comparé à la source —
// lecture et bornes (`reprSan`), retraits (`reprXSan`), deux appareils mis d'accord (`reprMerge`), poser et retirer une
// lecture (`reprPut`, `reprOte`, joués dans la page avec une horloge fixée), mots (`reprQuand`, `reprOu`), `protoSig`.
// Fuseau fixé : Europe/Paris (le test Swift lit le même calendrier).
// Usage, depuis la racine du dépôt, la PWA servie sur le port 8765 (`python3 -m http.server 8765`) :
//   node natif/outils/vecteurs-reprendre.mjs
import { chromium } from 'playwright';
import fs from 'fs';

const b = await chromium.launch(process.env.PW_CHROMIUM ? { executablePath: process.env.PW_CHROMIUM } : {});
const ctx = await b.newContext({ timezoneId: 'Europe/Paris' });
const p = await ctx.newPage();
await p.goto('http://localhost:8765/index.html?__actest');
await p.waitForFunction(() => typeof reprSan === 'function');
const out = await p.evaluate(() => {
  const NOW = Date.UTC(2026, 11, 28, 13, 5, 0), J = 864e5;
  const brut = [
    { k: 'p', id: 'p1', at: NOW - 1000, ln: 12.4, y: -30.6, h: 'Prise en charge', hi: 1, pc: 37.5, s: 'abc' },
    { k: 'p', id: 'p1', at: NOW - 5000, ln: 3 },
    { k: 'p', id: 'p2', at: NOW - 2 * J, ln: 2e6, y: 3e5, h: 'x'.repeat(200), hi: 2000, pc: 0, s: '0123456789abcdefghij' },
    { k: 'p', id: 'p3', at: NOW - 3 * J, ln: 'x' },
    { k: 'p', id: 'p4', at: NOW - 3 * J, ln: 0, y: 0, pc: 100.4, h: 42 },
    { k: 'd', id: 'd1', at: NOW - 4 * J, p: 3, n: 40, e: 'f1' },
    { k: 'd', id: 'd2', at: NOW - 4 * J, p: 1.6, n: 40, e: 'f1' },
    { k: 'd', id: 'd3', at: NOW - 4 * J, p: 40, n: 40, e: 'f1' },
    { k: 'd', id: 'd4', at: NOW - 4 * J, p: 5, n: 40, e: '__proto__' },
    { k: 'd', id: 'd5', at: NOW - 5 * J, p: 5, n: 40, e: 'f2' },
    { k: 'p', id: 'p6', at: NOW - 6 * J, ln: 1 },
    { k: 'p', id: 'p7', at: NOW - 7 * J, ln: 1 },
    { k: 'p', id: 'p8', at: NOW + 2 * J, ln: 1 },
    { k: 'x', id: 'p9', at: NOW, ln: 1 },
    { k: 'p', id: 'toString', at: NOW, ln: 1 },
    { k: 'p', id: 'a b', at: NOW, ln: 1 },
    null, 'chaîne', [1],
  ];
  const sans = [brut, [], null, 'x', brut.slice(5), [{ k: 'p', id: 'q1', at: NOW, ln: 1 }, { k: 'p', id: 'q2', at: NOW, ln: 2 }, { k: 'p', id: 'q1', at: NOW, ln: 9 }]];
  const xs = [{ 'p:p1': NOW - 10, 'd:d1': NOW - J, 'p:toString': NOW, 'x:y': NOW, 'p:a:b': NOW, 'p:z': NOW - 8 * J, 'p:w': 'x', 'p:v': NOW + 2 * J, 'p:b': NOW - 10, 'p:a': NOW - 10 },
    null, [1], Object.fromEntries(Array.from({ length: 50 }, (_, i) => ['p:k' + i, NOW - i]))];
  const L1 = [{ k: 'p', id: 'p1', at: NOW - 100, ln: 4 }, { k: 'd', id: 'd1', at: NOW - 200, p: 3, n: 9, e: 'f1' }];
  const L2 = [{ k: 'p', id: 'p1', at: NOW - 50, ln: 8 }, { k: 'p', id: 'p2', at: NOW - 300, ln: 1 }];
  const fus = [
    [{ L: L1, x: {} }, { L: L2, x: {} }],
    [{ L: L1, x: {} }, { L: L2, x: { 'd:d1': NOW - 150 } }],
    [{ L: L1, x: { 'p:p2': NOW - 300 } }, { L: L2, x: {} }],
    [{ L: L1, x: {} }, { L: L1, x: {} }],
    [{ L: L1, x: {} }, null],
    [null, { L: L2, x: { 'p:p1': NOW } }],
    [{ L: [{ k: 'p', id: 'a', at: NOW, ln: 1 }], x: {} }, { L: [{ k: 'p', id: 'a', at: NOW, ln: 2 }], x: {} }],
  ];
  const r = {
    now: NOW,
    sans: sans.map(v => ({ v, r: reprSan(v, NOW) })),
    xs: xs.map(v => ({ v, r: reprXSan(v, NOW) })),
    fus: fus.map(([l, d]) => ({ l, d, r: reprMerge(l, d, NOW) })),
    quand: [NOW, NOW - 3600e3 * 10, NOW - J, NOW - J - 3600e3 * 6, NOW - 2 * J, NOW - 5 * J, NOW - 6 * J, NOW - 9 * J, NOW + 3600e3]
      .flatMap(at => [false, true].map(c => ({ at, c, r: reprQuand(at, NOW, c) }))),
    ou: [{ k: 'd', p: 3, n: 40 }, { k: 'p', h: 'Section', pc: 30 }, { k: 'p', h: '', pc: 55 }].map(e => ({ e, r: reprOu(e) })),
    sig: ['', 'abc', 'Adrénaline 1 mg', '😀 émoji\n# Titre', 'x'.repeat(1000)].map(t => ({ t, r: protoSig(t) })),
  };
  // Poser et retirer, dans la page : l'horloge fixée, le stockage de cet espace.
  const vrai = Date.now, K = spaceKey('ac-repr'), KX = spaceKey('ac-repr-x');
  const jeu = (L, x, gestes) => {
    localStorage.setItem(K, JSON.stringify(L)); localStorage.setItem(KX, JSON.stringify(x));
    const pas = [];
    for (const g of gestes) {
      Date.now = () => g.t;
      if (g.put) reprPut(JSON.parse(JSON.stringify(g.put))); else reprOte(g.k, g.id);
      pas.push({ L: JSON.parse(localStorage.getItem(K) || '[]'), x: JSON.parse(localStorage.getItem(KX) || '{}') });
    }
    Date.now = vrai; localStorage.removeItem(K); localStorage.removeItem(KX);
    return { L, x, gestes, pas };
  };
  r.jeux = [
    jeu([], {}, [
      { t: NOW, put: { k: 'p', id: 'p1', ln: 4, y: 10, h: 'A', hi: 0, pc: 20, s: 'z' } },
      { t: NOW + 10, put: { k: 'd', id: 'd1', e: 'f1', p: 4, n: 20 } },
      { t: NOW + 20, put: { k: 'p', id: 'p2', ln: 1, y: 0, h: '', hi: 0, pc: 50, s: 'z' } },
      { t: NOW + 30, put: { k: 'p', id: 'p3', ln: 1, y: 0, h: '', hi: 0, pc: 50, s: 'z' } },
      { t: NOW + 40, put: { k: 'p', id: 'p4', ln: 1, y: 0, h: '', hi: 0, pc: 50, s: 'z' } },
      { t: NOW + 50, k: 'p', id: 'p2' },
      { t: NOW + 60, k: 'p', id: 'absent' },
      { t: NOW + 70, put: { k: 'p', id: 'p1', ln: 9, y: 0, h: 'B', hi: 0, pc: 60, s: 'z' } },
    ]),
    jeu([], { 'p:p1': NOW + 1000 }, [{ t: NOW, put: { k: 'p', id: 'p1', ln: 4, y: 0, h: '', hi: 0, pc: 20, s: 'z' } }, { t: NOW + 5, k: 'p', id: 'p1' }]),
  ];
  return r;
});
fs.writeFileSync('natif/AidesKit/Tests/AidesBibliothequeTests/vecteurs-reprendre.json', JSON.stringify(out));
console.log('vecteurs-reprendre.json :', Object.entries(out).map(([k, v]) => k + ' ' + (Array.isArray(v) ? v.length : '')).join(', '));
await b.close();
