// Produit les vecteurs des GESTES DE L'ÉDITEUR DE PROTOCOLE (lot natif 6) À PARTIR DE LA PWA, pour que
// `EditionMarkdown.swift` soit comparé à la source : les poseurs qui écrivent dans un champ (`mdWrapSel`, `mdBlkType`,
// `mdCalloutLines`, `mdPrefixLines`, `mdListEnter`) sont joués dans un vrai <textarea> ; les fonctions pures
// (`mdListLvl`, `mdLineMove`, `mdTableAt`, `mdTableMd`, `mdTblLarges`, `mdGrille`, `mdLint`, `mdLintAll`…) directement.
// Usage, depuis la racine du dépôt, la PWA servie sur le port 8765 (`python3 -m http.server 8765`) :
//   node natif/outils/vecteurs-md-edition.mjs
import { chromium } from 'playwright';
import fs from 'fs';

const T1 = 'Intro\n- un\n- deux\n    - sous\n- trois\n\n1. a\n2. b\n3. c\n\nFin';
const champ = [
  // [texte, a, b, geste, argument]
  ['mot gras ici', 4, 8, 'wrap', '**'], ['mot **gras** ici', 6, 10, 'wrap', '**'], ['mot **gras** ici', 4, 12, 'wrap', '**'],
  ['un *mot* là', 4, 7, 'wrap', '*'], ['un **mot** là', 5, 8, 'wrap', '*'], ['', 0, 0, 'wrap', '=='], ['ab', 1, 1, 'wrap', '~~'],
  ['é**à**ü', 3, 4, 'wrap', '**'], ['x', 1, 1, 'wrap', '`'],
  ['Une ligne', 2, 2, 'blk', 'h2'], ['## Titre', 3, 3, 'blk', 'h1'], ['# Titre', 0, 7, 'blk', 'p'], ['- a\n- b', 0, 7, 'blk', 'ul'],
  ['a\nb\n\nc', 0, 6, 'blk', 'ol'], ['- a\n- b', 0, 7, 'blk', 'ol'], ['    - sous\n    - deux', 0, 20, 'blk', 'ol'], ['> cité', 2, 2, 'blk', 'ul'],
  ['- [ ] tâche', 3, 3, 'blk', 'p'], ['Titre', 0, 0, 'blk', 'h3'], ['avant\n## déjà\naprès', 8, 8, 'blk', 'h2'], ['', 0, 0, 'blk', 'ul'],
  ['texte', 2, 2, 'callout', 'CAUTION'], ['> [!NOTE]\n> ligne\n> deux', 12, 12, 'callout', 'WARNING'], ['a\n\nb', 0, 4, 'callout', 'TIP'],
  ['x\n> cité\ny', 3, 3, 'callout', 'NOTE'], ['', 0, 0, 'callout', 'CAUTION'],
  ['un\ndeux', 0, 7, 'prefix', '- [ ] '], ['- a\n1. b', 0, 8, 'prefix', '- [ ] '], ['ligne', 0, 0, 'prefix', '> '], ['> [!TIP] x', 0, 0, 'prefix', '> '],
  ['- un', 4, 4, 'enter'], ['- ', 2, 2, 'enter'], ['3. trois', 8, 8, 'enter'], ['- [x] fait', 10, 10, 'enter'], ['> cite', 6, 6, 'enter'],
  ['> ', 2, 2, 'enter'], ['texte', 5, 5, 'enter'], ['- un\n    - ', 11, 11, 'enter'], ['1. a\n    1. b\n    2. ', 21, 21, 'enter'],
  ['- un', 2, 2, 'enter'], ['- a', 1, 3, 'enter'], ['- \nsuite', 2, 2, 'enter'],
];
const lvl = [
  [T1, 15, 15, false], [T1, 15, 15, true], [T1, 21, 21, true], [T1, 9, 9, false], [T1, 6, 20, false], [T1, 6, 30, true],
  [T1, 40, 40, false], [T1, 0, 0, false], ['- a\n  suite\n- b\n  suite b', 13, 13, false], ['- a\n- b\n    ![x](img:i1)', 6, 6, false],
  ['1. a\n2. b', 7, 7, false], ['- a\n    - b\n        - c\n            - d\n                - e\n                    - f\n- g', 68, 68, false],
];
const mv = [
  [T1, 7, 7, 1], [T1, 7, 7, -1], [T1, 12, 12, 1], [T1, 26, 26, 1], [T1, 31, 31, -1], [T1, 0, 0, -1], [T1, 0, 0, 1], [T1, 41, 41, 1],
  ['a\nb\nc', 2, 3, 1], ['a\nb\nc', 2, 4, -1], ['- a\n    - x\n- b', 0, 0, 1], ['- a\n    - x\n    - y\n- b', 6, 6, 1], ['3. a\n4. b', 0, 0, 1],
  ['- a\n\n- b', 0, 0, 1], ['- a\ntexte\n- b', 8, 8, -1],
];
const tab = [
  ['| A | B |\n|---|:-:|\n| 1 | 2 |\n| 3 | 4 |', 5], ['avant\n\n| A | B | C |\n|:--|:-:|--:|\n| 1 | 2 |\n| 4 | 5 | 6 | 7 |\n{widths="20 30 50"}\nFin', 12],
  ['| | |\n|---|---|\n| **Clé** | val |\n| **Autre** | v2 |', 3], ['| x |\n|---|\n| a<br>b |', 2], ['texte', 2], ['| A |\n| B |', 2],
  ['| a \\| b | c |\n|---|---|\n| 1 | 2 |', 3], ['| A | B |\n|---|---|\n| 1 | 2 |\n{widths="1 2"}', 0], ['| A | B | C |\n|---|---|---|\n| x | y | z |\n{widths="1 1 1"}', 0],
];
const tabNeufs = [
  { head: ['Nom', 'Dose'], rows: [['Adré', '1 mg'], ['a|b', 'ligne\nautre']], align: ['l', 'r'], hh: true, hc: false },
  { head: ['', ''], rows: [['Clé', 'v'], ['', 'x']], align: [], hh: false, hc: true, cw: [30, 70] },
  { head: ['é', 'à', 'ü'], rows: [['  espaces   multiples ', '', '']], align: ['c', '', ''], hh: true, hc: false, cw: [1, 1, 1] },
];
const larges = [
  '| ' + Array.from({ length: 14 }, (_, i) => 'c' + i).join(' | ') + ' |\n|' + '---|'.repeat(14) + '\n| ' + Array.from({ length: 14 }, (_, i) => i).join(' | ') + ' |',
  '| ' + Array.from({ length: 15 }, (_, i) => 'c' + i).join(' | ') + ' |\n|' + '---|'.repeat(15) + '\n| ' + Array.from({ length: 13 }, (_, i) => i).join(' | ') + ' |  |  |',
  '```\n| ' + Array.from({ length: 14 }, (_, i) => i).join(' | ') + ' |\n|' + '---|'.repeat(14) + '\n```',
  '| a | b |\n|---|---|\n| 1 | 2 |',
];
const grilles = [
  ['Avant\nLibellé 1\n![](img:a)\nLibellé 2\n![](img:b){width=50%}\n![](vid:c)\nAprès', 2], ['# Titre\n- puce\n![x](img:a)\n![y](img:b)\n![z](img:c)', 3],
  ['![](img:a)', 2], ['un|deux\n![](img:a)\n![](img:b)', 9], ['![](img:a)\n![](img:b)\n![](img:c)\n![](img:d)\n![](img:e)', 0],
];
const lint = [
  ['# Titre\n### Sous sans titre\n## Ok\n### Bien', []], ['[doc](att:a1) et [doc2](att:zz#p3) et [vide](https://)', ['a1']],
  ['| A | B |\n|---|---|\n| 1 |\n| 1 | 2 | 3 |\n| 1 | 2 |', []], ['**Physiopathologie :**\n\n**Phrase.**\n\n**Mesure** : HbCO', []],
  ['## Intoxication\n**Physiopathologie**\n**Clinique**', []], ['> [!NOTE]\n\nAdrénaline .5 mg puis 5,0 mg et 10 ug, 4 U, 2 cc', []],
  ['`.5 mg` dans le code et .5 mg dehors', []], ['```\n.5 mg\n```\n**Titre**', []], ['Dose 1.50 mL et 0,25 mg et 2.0g', []],
  ['| ' + Array.from({ length: 14 }, (_, i) => i).join(' | ') + ' |\n|' + '---|'.repeat(14) + '\n| ' + Array.from({ length: 14 }, (_, i) => i).join(' | ') + ' |', []],
];
const lintConv = [['## A\n### Déjà\n**B**', ['3|Déjà']], ['# A\n## X\n**B**\n## Y\n**C**', ['2|X']]];
const lintAll = [
  ['Adré .5 mg puis 5,0 mg, 10 ug, 4 U', 'dose'], ['## Intoxication\n**Physiopathologie**\nTexte\n**Clinique**\n# Autre\n**Sous**', 'titre'],
];
const cont = ['- a', '- ', '3. x', '9) y', '- [x] t', '> c', '>', '    - sous', 'texte', '+ plus', '* étoile', '999. n'];
const cw = [[[1, 1, 1], 3], [[1, 2], 2], [[1, 1, 1, 1, 1, 1], 6], [[20, 30, 50], 3], [[0, 0], 2], [[1, 1], 3], [[33, 67], 2], [[7, 13, 80], 3]];

const b = await chromium.launch(process.env.PW_CHROMIUM ? { executablePath: process.env.PW_CHROMIUM } : {});
const p = await (await b.newContext()).newPage();
await p.goto('http://localhost:8765/index.html?__actest');
await p.waitForFunction(() => window.__ac_test__ && window.__ac_test__.mdBlocks);
const out = await p.evaluate((E) => {
  const ta = document.createElement('textarea'); document.body.appendChild(ta);
  const jouer = ([v, a, b, op, arg]) => {
    ta.value = v; ta.focus(); ta.setSelectionRange(a, b);
    let r = true;
    if (op === 'wrap') mdWrapSel(ta, arg); else if (op === 'blk') mdBlkType(ta, arg); else if (op === 'callout') mdCalloutLines(ta, arg);
    else if (op === 'prefix') mdPrefixLines(ta, arg); else if (op === 'enter') r = mdListEnter(ta);
    const s = { v: ta.value, a: ta.selectionStart, b: ta.selectionEnd };
    return { entree: [v, a, b, op, arg ?? null], sortie: r === false || (op === 'blk' && s.v === v) ? null : s };
  };
  const app = (v, r) => r ? { v: v.slice(0, r.from) + r.seg + v.slice(r.to), a: r.sa, b: r.sb } : null;
  const pt = x => ({ k: x.k, ln: x.ln, cible: x.cible, sub: x.sub, from: x.from, to: x.to, was: x.was, fix: x.fix ?? null, g: x.g ?? null, niv: x.niv ?? null });
  return {
    champ: E.champ.map(jouer),
    niveau: E.lvl.map(([v, a, b, o]) => ({ entree: [v, a, b, o], sortie: app(v, mdListLvl(v, a, b, o)) })),
    deplacer: E.mv.map(([v, a, b, d]) => ({ entree: [v, a, b, d], sortie: mdLineMove(v, a, b, d) })),
    tableau: E.tab.map(([v, pos]) => { const t = mdTableAt(v, pos); return { entree: [v, pos], sortie: t, md: t ? mdTableMd(t) : null }; }),
    tableauNeuf: E.tabNeufs.map(t => ({ entree: t, md: mdTableMd(t) })),
    larges: E.larges.map(v => { const r = mdTblLarges(v); return { entree: v, sortie: r, txt: mdTblLargeTxt(r) }; }),
    grille: E.grilles.map(([s, n]) => ({ entree: [s, n], sortie: mdGrille(s, n) })),
    grilleN: [1, 2, 3, 4, 5, 6, 7, 8, 9, 10].map(k => [k, mdGrilleN(k)]),
    relecture: E.lint.map(([s, d]) => ({ entree: [s, d], sortie: mdLint(s, d.map(id => ({ id }))).map(pt) })),
    relectureConv: E.lintConv.map(([s, c]) => ({ entree: [s, c], sortie: mdLint(s, [], new Set(c)).map(pt) })),
    toutCorriger: E.lintAll.map(([s, k]) => ({ entree: [s, k], sortie: mdLintAll(s, [], k, []) })),
    suite: E.cont.map(l => ({ entree: l, sortie: mdListCont(l) })),
    longueur: [0, 39999, 40000, 47499, 47500, 50000, 50001, 51234].map(k => [k, mdLenTxt(k)]),
    parts: E.cw.map(([q, n]) => ({ entree: [q, n], sortie: mdTblCw(q, n) })),
  };
}, { champ, lvl, mv, tab, tabNeufs, larges, grilles, lint, lintConv, lintAll, cont, cw });
fs.writeFileSync('natif/AidesKit/Tests/AidesModeleTests/vecteurs-md-edition.json', JSON.stringify(out, null, 1) + '\n');
console.log('vecteurs-md-edition.json écrit');
await b.close();
