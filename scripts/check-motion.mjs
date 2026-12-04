/* GARDE-FOU — ÉCHELLE DU MOUVEMENT FERMÉE (v6.11, A1087).
   Couleur, typographie, rayons et espacement avaient une échelle et un garde-fou ; le mouvement était le seul registre
   resté libre : neuf durées de transition (60 à 400 ms) et cinq courbes pour un seul jeton déclaré. Deux transitions à
   30 ms d'écart ne se lisent pas comme deux rythmes, elles se lisent comme une inattention.
   LA RÈGLE : toute `transition` écrit sa durée par `var(--dur-1|2|3)` et, si elle nomme une courbe, par
   `var(--ease-out)` ou `var(--ease-pop)`. `transition:none` reste libre.
   EXEMPTION NOMMÉE : `1s linear` — la barre d'un minuteur suit l'horloge, ce n'est pas un rythme d'interface.
   Les `animation` (images clés) ne sont pas couvertes : leur durée appartient à leur dessin. */
import { readFileSync } from 'node:fs';
const html = readFileSync(new URL('../index.html', import.meta.url), 'utf8');
const css = html.slice(html.indexOf('<style>'), html.indexOf('</style>')).replace(/\/\*[\s\S]*?\*\//g, m => m.replace(/[^\n]/g, ' '));
const base = html.slice(0, html.indexOf('<style>')).split('\n').length;
const DUR = /^var\(--dur-[123]\)$/, EASE = /^var\(--ease-(out|pop)\)$/;
const fautes = [];
const re = /transition(-duration|-timing-function|-delay)?\s*:\s*([^;}]+)/g;
let m;
while ((m = re.exec(css))) {
  const ligne = base + css.slice(0, m.index).split('\n').length - 1, v = m[2].replace(/!important/, '').trim();
  if (v === 'none') continue;
  /* découpe par transition (virgules hors parenthèses) */
  for (const part of v.split(/,(?![^(]*\))/)) {
    const p = part.trim();
    if (/\b1s linear$/.test(p)) continue;   // l'horloge d'un minuteur
    const mots = p.split(/\s+(?![^(]*\))/);
    if (m[1] === '-delay') continue;
    const reste = m[1] ? mots : mots.slice(1);   // en abrégé, le premier mot est la propriété
    if (!m[1] && !reste.length) { fautes.push([ligne, p, 'durée absente']); continue; }
    for (const w of reste) {
      if (DUR.test(w) || EASE.test(w)) continue;
      if (/^var\(--[\w-]+(,[^)]*)?\)$/.test(w) && !/dur|ease/.test(w)) continue;   // un délai porté par une variable
      fautes.push([ligne, p, '« ' + w + ' » hors échelle']);
    }
  }
}
if (fautes.length) {
  console.error('✗ check-motion : ' + fautes.length + ' transition(s) hors de l’échelle du mouvement (A1087)');
  for (const [l, p, why] of fautes) console.error('  index.html:' + l + '  ' + p + '  — ' + why);
  console.error('  Durées : var(--dur-1) 120 ms · var(--dur-2) 200 ms · var(--dur-3) 300 ms. Courbes : var(--ease-out), var(--ease-pop).');
  process.exit(1);
}
console.log('✓ check-motion : toutes les transitions sur l’échelle (3 durées, 2 courbes)');
