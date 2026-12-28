// Produit les vecteurs de l'EXPORT ET DE L'IMPORT (lot natif 7) À PARTIR DE LA PWA : `exportLeger`, `normalizeImport`,
// `stripJsonFences`, `spaceTag` (de `__ac_test__`) et `catSlug` (fonction pure, lue dans `index.html`), pour que
// `Echange.swift` soit comparé à la source.
// Usage, depuis la racine du dépôt, la PWA servie sur le port 8765 (`python3 -m http.server 8765`) :
//   node natif/outils/vecteurs-echange.mjs
import { chromium } from 'playwright';
import fs from 'fs';
const src = fs.readFileSync('index.html', 'utf8');
const catSlug = new Function('return ' + /function catSlug\(name\)\{[^\n]*\}/.exec(src)[0])();
const ex = JSON.parse(fs.readFileSync('natif/AidesKit/Sources/AidesModele/Ressources/exemples.json', 'utf8'));
const b = await chromium.launch(process.env.PW_CHROMIUM ? { executablePath: process.env.PW_CHROMIUM } : {});
const p = await (await b.newContext({ timezoneId: 'Europe/Paris' })).newPage();
await p.goto('http://localhost:8765/index.html?__actest');
await p.waitForFunction(() => window.__ac_test__ && window.__ac_test__.exportLeger);
const illustree = JSON.parse(JSON.stringify(ex[0]));
illustree.images = [{ id: 'i1', data: 'data:image/png;base64,AAAA', w: 10, h: 10, caption: 'Schéma', scale: 100 }];
illustree.docs = [{ id: 'a1', name: 'Reco.pdf', size: 12 }];
if (illustree.blocks && illustree.blocks[0]) { illustree.blocks[0].image = 'data:image/png;base64,AAAA'; illustree.blocks[0].imageW = 10; illustree.blocks[0].imageH = 10; }
const out = await p.evaluate(({ illustree }) => {
  const T = window.__ac_test__;
  const proto = { id: 'p1', title: 'Protocole', body: '# Titre\n![Schéma](img:i2){width=50%}\nTexte avec [la reco](att:a2#p3) et [autre](att:a3).\n| A | ![x](img:i2) |\n|---|---|\n  ![Film](vid:v1){align=center}  \nFin ![dans](img:i2) la ligne.', images: [{ id: 'i2', data: 'data:image/png;base64,BBBB' }], docs: [{ id: 'a2', name: 'R.pdf', size: 3 }], videos: [{ id: 'v1', name: 'f.mp4', size: 9, mime: 'video/mp4' }] };
  const enveloppe = { version: 3, origin: 'spx', categories: [{ id: 'c1', name: 'Urgences', color: '#c00' }], fiches: [illustree], protocols: [proto] };
  const imports = [
    { aids: [{ id: 'f1', title: 'A' }, null, {}, 3, { id: 'r1', kind: 'reference', title: 'Réf' }] },
    { fiches: [{ id: 'f2', title: 'B' }], protocols: [{}, { id: 'p1' }], categories: [] },
    'texte', null,
  ];
  return {
    leger: { entree: enveloppe, sortie: T.exportLeger(enveloppe) },
    normaliser: imports.map(e => ({ entree: e, sortie: T.normalizeImport(e) })),
    clotures: ['```json\n{"a":1}\n```', '\uFEFF  {"b":2}  ', '```\n[1]\n```', '```x', 'rien'].map(e => ({ entree: e, sortie: T.stripJsonFences(e) })),
    etiquettes: ['', 'u-123', 'Étienne'].map(e => ({ entree: e, sortie: T.spaceTag(e) })),
  };
}, { illustree });
out.slugs = ['Urgences', 'SMUR — nuit', 'Réanimation pédiatrique', '  ', 'Œdème aigu', 'a'.repeat(60)].map(e => ({ entree: e, sortie: catSlug(e) }));
fs.writeFileSync('natif/AidesKit/Tests/AidesBibliothequeTests/vecteurs-echange.json', JSON.stringify(out, null, 1) + '\n');
console.log('vecteurs-echange.json écrit');
await b.close();
