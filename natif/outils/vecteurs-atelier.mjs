// Produit les vecteurs de L'ATELIER (prendre un passage d'un PDF, A2210) À PARTIR DE LA PWA, pour comparer
// `SuiviDesLignes.swift` à la source. Usage, depuis la racine du dépôt, la PWA (6.77 ou après) servie sur le port 8765 :
// node natif/outils/vecteurs-atelier.mjs
import { chromium } from 'playwright';
import fs from 'fs';
const b = await chromium.launch(process.env.PW_CHROMIUM ? { executablePath: process.env.PW_CHROMIUM } : {});
const p = await (await b.newContext()).newPage();
await p.goto((process.env.PWA || 'http://localhost:8765/index.html') + '?__actest');
await p.waitForFunction(() => window.__ac_test__ && window.__ac_test__.atlPose);
const out = await p.evaluate(() => {
  const O = []; const add = (f, args, r) => O.push({ f, args, r: r === undefined ? null : r });
  const D = ['', 'Texte', '# A\n- un\n  - deux\n- trois', '1. un\n2. deux\n    1. in\n\nFin', '# A\n\n- un\n- deux', '- [ ] tâche\n- [x] **faite**', '|a|b|\n|---|---|\n|c `d`|![x](img:i1)|\n\nAprès ==le== tableau',
    '> [!WARNING]\n> Ne pas\n\n### Sous\nIntro\nsuite', '```\ncode\n```\n---\n![Lég](img:i1){width=50%}\n***gras ital*** ~~non~~ [lien](https://x.fr)', '# Adultes\n- Adrénaline 0,5 mg IM\n- Oxygène 15 L/min\n# Enfants\n- Adrénaline 0,01 mg/kg IM\n- Oxygène 15 L/min'];
  const T = ['Oxygène\nau masque', '• Oxygène\nau masque\n• Voie veineuse\n• Remplissage', '– Réani-\nmation  sous-\ncutanée', ' \n', 'x', '1\u00a0mg/ml\n- puis\n- après'];
  for (const t of T) { add('texte', [t], atlTexte(t)); add('puces', [t], atlPuces(t)); }
  for (const d of D) { const L = d.split('\n'); add('lignes', [d], srcLignes(d));
    for (const l of L) add('nue', [l], srcNue(l));
    for (let ln = -1; ln <= L.length; ln++) for (const t of T) {
      for (const k of ['titre', 'texte', 'puce', 'attention']) add('pose', [d, ln, k, t], atlPose(d, ln, k, t));
      add('change', [d, ln, t, false], atlChange(d, ln, t, false)); add('change', [d, ln, t, true], atlChange(d, ln, t, true)); } }
  const S = ['Oxygène 15 L/min', '•  oxygène 15 l/min', 'Oxygène à fort débit', 'OXYGENE', '', 'a', 'Adrénaline 0,5 mg IM', 'Adrénaline IM 0,5 mg', '½ dose', '5 µg/kg'];
  for (const a of S) for (const c of S) { add('sim', [a, c], srcSim(a, c)); add('fidele', [a, c], srcFidele(a, c)); }
  // des textes qui changent, avec une source par ligne
  const src = [{ k: 'note', n: 'x' }], de = d => srcLignes(d).map((r, i) => ({ id: 'l' + i, t: r.t, ...(r.h ? { h: r.h } : {}), s: [{ k: 'note', n: 'n' + i }] }));
  for (const d of D.slice(1)) { const A = de(d), L = d.split('\n'); const V = [];
    for (let i = 0; i < L.length; i++) { V.push(L.filter((_, k) => k !== i), L.map((l, k) => k === i ? l + ' en plus' : l), [...L.slice(0, i), L[i].slice(0, 6), L[i].slice(6), ...L.slice(i + 1)], [...L.slice(0, i), (L[i] || '') + ' ' + (L[i + 1] || '').replace(/^[-\s]+/, ''), ...L.slice(i + 2)], [...L.slice(i), ...L.slice(0, i)]); }
    for (const v of V.map(x => x.join('\n'))) { add('suivre', [d, v, A], srcSuivre(A, d, v)); add('loc', [v, A], Object.fromEntries(srcLoc(v, A))); add('purge', [v, A], srcPurge(v, A)); } }
  return O;
});
fs.writeFileSync('natif/AidesKit/Tests/AidesModeleTests/vecteurs-atelier.json', '[\n' + out.map(x => JSON.stringify(x)).join(',\n') + '\n]\n');
console.log(out.length + ' cas');
await b.close();
