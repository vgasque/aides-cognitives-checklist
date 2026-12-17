/* GARDE-FOU — ÉCHELLE DES CONTRÔLES (v6.11, A1088 ; fait appliquer A375).
   A375 a fermé l'échelle des contrôles : S 32 · M 40 · L 44 · XL 56. Elle n'avait pas de garde-fou, et elle a fui :
   six règles de `.btn` déclaraient 48 px, une 42. Ce garde-fou lit toute règle dont le sujet est un `.btn` et exige
   que la hauteur qu'elle déclare (`height`, `min-height`, en px) appartienne à l'échelle.
   Ce qu'il ne garde PAS, et pourquoi : les RANGÉES (`.mm-row`, `.eso-row`… : 48 px, leur contenu les agrandit) et les
   touches du quai (mesurées par `audit-a11y`, A969) — ce ne sont pas des `.btn`. */
import { readFileSync } from 'node:fs';
import { ECHELLES, REGLES, ROLES, PRIMITIVES } from '../design/contrat.mjs';   // A1450 : les échelles viennent du contrat de design
const html = readFileSync(new URL('../index.html', import.meta.url), 'utf8');
const debut = html.indexOf('<style>');
const css = html.slice(debut, html.indexOf('</style>')).replace(/\/\*[\s\S]*?\*\//g, m => m.replace(/[^\n]/g, ' '));
const base = html.slice(0, debut).split('\n').length;
const ECHELLE = ECHELLES.controles;   // A1450 : déclarée dans design/contrat.mjs
/* EXEMPTIONS — nommées par leur sélecteur et motivées. (Aucune à ce jour.) */
const EXEMPT = [];
const fautes = [];
const re = /([^{}]+)\{([^{}]*)\}/g;
let m;
while ((m = re.exec(css))) {
  const sel = m[1].trim();
  if (!sel.split(',').some(x => /\.btn\b(?!-)[^ >+~]*$/.test(x.trim()))) continue;
  if (EXEMPT.some(e => sel.includes(e))) continue;
  const r2 = /(?<![\w-])((?:min-)?height)\s*:\s*(\d+(?:\.\d+)?)px/g;
  let k;
  while ((k = r2.exec(m[2]))) {
    if (ECHELLE.includes(+k[2])) continue;
    fautes.push([base + css.slice(0, m.index).split('\n').length - 1 + (m[1].match(/^\s*/)[0].split('\n').length - 1), sel.slice(0, 80), k[1] + ':' + k[2] + 'px']);
  }
}
if (fautes.length) {
  console.error('✗ check-controls : ' + fautes.length + ' hauteur(s) de bouton hors de l’échelle ' + ECHELLE.join(' · ') + ' (A375, A1088)');
  for (const [l, s, v] of fautes) console.error('  index.html:' + l + '  ' + s + '  — ' + v);
  process.exit(1);
}
console.log('✓ check-controls : toute hauteur déclarée sur un .btn est sur l’échelle ' + ECHELLE.join(' · '));
