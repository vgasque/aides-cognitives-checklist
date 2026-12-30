// Produit les vecteurs de L'ÉDITEUR PAR BLOCS (A2044) À PARTIR DE LA PWA, pour comparer `BlocsMarkdown.swift` à la source.
// Usage, depuis la racine du dépôt, la PWA servie sur le port 8765 : node natif/outils/vecteurs-blocs.mjs
import { chromium } from 'playwright';
import fs from 'fs';
const DOCS = [
  '# Titre\nIntro\nsuite\n\n- un\n- deux\n    - sous\n      suite de sous\n    - sous 2\n- trois\n\n1. a\n2. b\n3. c\n\nFin',
  'Para\n## H\n> [!WARNING]\n> Texte\n---\n```\ncode\n\n- x\n```\n![Radio](img:i1){width=50%}\n\n![](vid:v1)\n\n| A | B |\n|---|---|\n| 1 | ![x](img:i1)<br>![](img:i2) |\n| ![leg](img:i3){width=30%} | texte |\nAprès',
  '\n\nSeul\n\n\n', '', '- a\n\n  ![](img:i1)\n\n- b\n  - c\n\nTexte\n- collé\n\n* étoile\n+ plus',
  '3. trois\n4. quatre\n    1. in\n    2. on\n5. cinq\n\ntexte é « à » 🚑\n\n- [ ] tâche\n- [x] faite\n![](img:i1){width=33% align=center}',
];
const b = await chromium.launch(process.env.PW_CHROMIUM ? { executablePath: process.env.PW_CHROMIUM } : {});
const p = await (await b.newContext()).newPage();
await p.goto('http://localhost:8765/index.html?__actest');
await p.waitForFunction(() => window.__ac_test__ && window.__ac_test__.mdBlocks);
const out = await p.evaluate((DOCS) => {
  const O = []; const add = (f, args, r) => O.push({ f, args, r: r === undefined ? null : r });
  const S = [];
  for (const d of DOCS) {
    const R = mdBlockRanges(d), L = d.split('\n'), n = R.length;
    add('plages', [d], R);
    for (let i = 0; i < n; i++) {
      add('dup', [d, i], mdBlkDup(d, i)); add('del', [d, i], mdBlkDel(d, i)); add('ins', [d, i, 'Neuf\nx'], mdBlkIns(d, i, 'Neuf\nx'));
      for (let t = 0; t <= n; t++) add('move', [d, [i], t], mdBlkMoveSet(d, [i], t));
      add('move', [d, [i, (i + 2) % n], 1], mdBlkMoveSet(d, [i, (i + 2) % n], 1));
      add('puces', [d, [i]], mdPuces(d, [i])); add('puces', [d, [i, i + 1]], mdPuces(d, [i, i + 1]));
      S.push(L.slice(R[i].a, R[i].e).join('\n'));
    }
    add('ins', [d, -1, 'Tête'], mdBlkIns(d, -1, 'Tête'));
    for (let l = 0; l < L.length; l++) {
      add('item', [d, l], mdListItemAt(d, l)); add('medIns', [d, l, ['![](img:n1)', '![](img:n2)']], mdListMediaIns(d, l, ['![](img:n1)', '![](img:n2)']));
      add('medOte', [d, l], mdListMedOte(d, l)); add('span', [d, l], mdLiSpan(L, l)); add('lignes', [d, l, ['![](img:n1)', '![](img:n2)']], mdLinesIns(d, l, ['![](img:n1)', '![](img:n2)']));
      const sp = mdLiSpan(L, l); if (!sp) continue;
      const pay = L.slice(sp.a, sp.e).map(x => x.trim() ? x.slice(Math.min(sp.ind, x.match(/^\s*/)[0].length)) : '');
      for (let t = 0; t <= L.length; t++) { const s2 = mdLiSpan(L, t);
        for (const dst of [{ at: t, sep: true }, { at: t, ind: s2 ? s2.ind : 0, mk: '-' }, { at: t, ind: 0, mk: '3.' }])
          add('pose', [d, [{ a: sp.a, e: sp.e, blk: t % 2 === 0 }], pay, dst], mdLiPose(d, [{ a: sp.a, e: sp.e, blk: t % 2 === 0 }], pay, dst)); }
    }
    for (const [k, id] of [['img', 'i1'], ['img', 'i2'], ['img', 'i3'], ['vid', 'v1']]) {
      for (let o = 0; o < 3; o++) { add('w', [d, k, id, o, 47], mdMedSetW(d, k, id, o, 47)); add('w', [d, k, id, o, 0], mdMedSetW(d, k, id, o, 0));
        add('al', [d, k, id, o, 'right'], mdMedSetAl(d, k, id, o, 'right')); add('al', [d, k, id, o, 'left'], mdMedSetAl(d, k, id, o, 'left')); add('cap', [d, k, id, o, ' a|b ]\n c '], mdMedSetCap(d, k, id, o, ' a|b ]\n c ')); }
      add('ote', [d, k, id, null], mdMedOte(d, k, id)); add('ote', [d, k, id, [10, 13]], mdMedOte(d, k, id, [10, 13]));
    }
  }
  S.push('', '## ', 'x\ny\n', '> cité\n> deux', '- a\n- ', '- a\n- b\n\n- c', '```\na\n\n', '> [!TIP] ok\n> ', '- a\n\n- b');
  for (const s of S) {
    for (const a of new Set([0, 1, 2, 3, s.length >> 1, s.length])) { if (a > s.length) continue;
      add('enter', [s, a, a], mdLiveEnter(s, a, a)); for (const k of ['list', 'q']) add('exit', [s, a, k], mdLiveExit(s, a, k));
      add('conv', [s, a], mdLiveConv(s, a)); add('medAt', [s, a], mdMedAt(s, a)); add('br', [s, a], mdBrSeg(s, a)); }
    if (s.length > 4) add('enter', [s, 1, 4], mdLiveEnter(s, 1, 4));
    for (const c of ['para', 'un\n deux\ntrois']) { add('merge', [s, c], mdLiveMerge(s, c)); add('attach', [s, c], mdLiveAttach(s, c)); }
    add('unlist', [s], mdUnlistImgs(s));
    if (mdTableAt(s, 0)) { const X = ['![Lég](img:z1){width=20%}', '![](vid:z2)', '![](img:z3)'];
      for (let r = 0; r < 4; r++) for (let c = 0; c < 3; c++) { add('place', [s, r, c, X, null], mdTblPlace(s, r, c, X)); add('place', [s, r, c, X.slice(0, 1), null], mdTblPlace(s, r, c, X.slice(0, 1))); for (let i = 0; i < 2; i++) add('celOte', [s, r, c, i], mdTblCellOte(s, r, c, i)); }
      add('place', [s, 0, 0, X, 'row'], mdTblPlace(s, 0, 0, X, 'row')); add('place', [s, 0, 0, X, 'col'], mdTblPlace(s, 0, 0, X, 'col'));
      add('sortir', [s], mdTblSortir(s)); }
  }
  for (const s of ['| | |\n|---|---|\n| ![](img:a) | ![](img:b) |\n{widths="30 70"}', '| T | U |\n|---|---|\n| ![](img:a) | ![c](vid:b) |']) { add('sortir', [s], mdTblSortir(s)); add('place', [s, 0, 0, ['![](img:q)'], 'col'], mdTblPlace(s, 0, 0, ['![](img:q)'], 'col')); }
  for (const [body, a, n, x] of [[DOCS[0], 1, 2, { cur: 'Intro', nxt: 'suite' }], [DOCS[0], 1, 2, { cur: 'Intro', nxt: '' }], [DOCS[0], 4, 6, { cur: '- un', nxt: '', rest: '- trois' }], ['a\nb', 0, 1, { cur: '', nxt: 'z' }], ['a', 0, 1, { cur: 'a', nxt: '' }], ['a\n- b', 0, 1, { cur: 'a', nxt: 'c' }]])
    add('split', [body, a, n, x], mdLiveSplit(body, a, n, x));
  return O;
}, DOCS);
fs.writeFileSync('natif/AidesKit/Tests/AidesModeleTests/vecteurs-blocs.json', '[\n' + out.map(x => JSON.stringify(x)).join(',\n') + '\n]\n');
console.log(out.length + ' cas');
await b.close();
