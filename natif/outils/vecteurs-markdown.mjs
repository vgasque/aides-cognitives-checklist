// Produit les vecteurs du MINI-MARKDOWN (lot natif 5) À PARTIR DE LA PWA : `mdBlocks` (la découpe en blocs) et
// `mdInline` (le rendu en ligne, en HTML), de `__ac_test__`, pour que `MiniMarkdown.swift` soit comparé à la source.
// Usage, depuis la racine du dépôt, la PWA servie sur le port 8765 (`python3 -m http.server 8765`) :
//   node natif/outils/vecteurs-markdown.mjs
import { chromium } from 'playwright';
import fs from 'fs';
const blocs = [
  '# Titre\n## Sous-titre\n### Rubrique\nUn paragraphe\nsur deux lignes.\n\nUn autre.',
  '- un\n- deux\n  - sous-un\n    - sous-sous\n- trois\n\n1. premier\n2. second',
  '3. reprise\n4. suite',
  '- [ ] à faire\n- [x] fait\n- [] pas une tâche\n  1. [X] sous-tâche',
  '> [!WARNING] Attention à la dose\n> deuxième ligne\n\n> citation simple\n> suite\n\n> ⚠ alerte glyphe\n\n> [!inconnu] reste texte',
  '```\n| pas | un tableau |\n**pas gras**\n```\napres',
  '```\nnon refermé',
  '| A | B | C |\n|:--|:-:|--:|\n| 1 | 2 |\n| 4 | 5 | 6 | 7 |\n{widths="20 30 50"}\nFin',
  '| Seule |\n|---|',
  '---\n***\n![Schéma](img:i1)\n![Film](vid:v1){width=45% align=center}\n![x](img:__proto__)',
  '- élément\n\n    ![image](img:i2){width=50%}\n- suivant\n    ![vid](vid:v2)',
  '- puce\n  qui continue\n  encore\nNon indenté',
  '    - indenté sans liste\n- puis normal',
  'Paragraphe\n- liste après paragraphe\n  1. sous numérotée',
  '1) parenthèse\n2) deux\n- autre type',
  '- a\n  - b\n    - c\n      - d\n        - e\n          - f\n            - g trop profond',
  '\r\n# Titre CRLF\r\ntexte\r\n',
  '#pas titre\n####  quatre dièses\n- \n*  étoile',
  '> - liste dans encadré\n> - deux',
];
const enLigne = [
  'texte simple', '**gras** et *italique* et ***les deux***', '**gras avec *italique* dedans**', '~~barré~~ et ==surligné==',
  '5 * 3 = 15 et 2 * 2', 'PaO2 == 60 ou SpO2 == 90', '`code **pas gras**` puis **gras**',
  '[lien](https://exemple.org/a?b=1&c=2) et [mail](mailto:a@b.fr) et [tel](tel:+33612345678)',
  '[doc](att:a1) et [page](att:a1#p12) et [mauvais](javascript:alert(1)) et [proto](att:__proto__)',
  '[**gras** lien](https://x.org/==y==)', '<script>alert("x")</script> & \'apostrophe\'',
  '****gras quatre****', '****titre** : suite**', '**suite **titre****', 'un * seul', '*a*b*c*', '==  ==',
  'mélange `a` `b` **c** `d`', 'url nue https://x.org', '[a](http://insecure.org)', '[sans fin](https://x.org',
  '\u0000nul', 'é**à**ü',
];
const b = await chromium.launch(process.env.PW_CHROMIUM ? { executablePath: process.env.PW_CHROMIUM } : {});
const p = await (await b.newContext()).newPage();
await p.goto('http://localhost:8765/index.html?__actest');
await p.waitForFunction(() => window.__ac_test__ && window.__ac_test__.mdBlocks);
const out = await p.evaluate(({ blocs, enLigne }) => {
  const T = window.__ac_test__;
  return {
    blocs: blocs.map(e => ({ entree: e, sortie: T.mdBlocks(e) })),
    enLigne: enLigne.map(e => ({ entree: e, sortie: T.mdInline(e) })),
  };
}, { blocs, enLigne });
fs.writeFileSync('natif/AidesKit/Tests/AidesModeleTests/vecteurs-markdown.json', JSON.stringify(out, null, 1) + '\n');
console.log('vecteurs-markdown.json écrit');
await b.close();
