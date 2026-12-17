/* GARDE-FOU — ÉCHELLE DU MOUVEMENT FERMÉE (v6.11, A1087 ; étendu aux images clés v6.48, A1343).
   Couleur, typographie, rayons et espacement avaient une échelle et un garde-fou ; le mouvement était le seul registre
   resté libre : neuf durées de transition (60 à 400 ms) et cinq courbes pour un seul jeton déclaré. Deux transitions à
   30 ms d'écart ne se lisent pas comme deux rythmes, elles se lisent comme une inattention.
   LA RÈGLE : toute `transition` écrit sa durée par `var(--dur-1|2|3)` ET sa courbe par `var(--ease-out)` ou
   `var(--ease-pop)` (A1343 : vingt sur quarante n'en nommaient pas et retombaient sur le « ease » du navigateur).
   `transition:none` reste libre.
   EXEMPTION NOMMÉE : `1s linear` — la barre d'un minuteur suit l'horloge, ce n'est pas un rythme d'interface.
   A1343 — LES IMAGES CLÉS AUSSI (A1087 les laissait libres : 32 durées et 9 courbes, la même entrée `cbIn` jouée à 140,
   160, 220, 250 et 300 ms). Toute `animation` qui fait APPARAÎTRE, SE POSER ou SORTIR un objet suit la même échelle :
   --dur-1 (pastilles, surlignage), --dur-2 (menus, capsule, coche, toast), --dur-3 (feuilles, bascules de vue), courbe
   --ease-out, --ease-pop pour ce qui rebondit. Un délai s'écrit par une variable. Restent libres, NOMMÉES ci-dessous,
   les animations qui suivent une HORLOGE ou qui SIGNALENT (alarme, pouls, repère qui clignote, appui maintenu) : leur
   durée est leur sens. */
import { readFileSync } from 'node:fs';
import { ECHELLES, REGLES, ROLES, PRIMITIVES } from '../design/contrat.mjs';   // A1450 : les échelles viennent du contrat de design
const html = readFileSync(new URL('../index.html', import.meta.url), 'utf8');
const css = html.slice(html.indexOf('<style>'), html.indexOf('</style>')).replace(/\/\*[\s\S]*?\*\//g, m => m.replace(/[^\n]/g, ' '));
const base = html.slice(0, html.indexOf('<style>')).split('\n').length;
/* A1450 : les durées et les courbes sont les rôles que le contrat nomme (ECHELLES.durees, ECHELLES.courbes). */
const alt = l => l.map(n => n.replace(/[-]/g, '\\-')).join('|');
const DUR = new RegExp('^var\\((' + alt(ECHELLES.durees) + ')\\)$'), EASE = new RegExp('^var\\((' + alt(ECHELLES.courbes) + ')\\)$');
/* Les animations qui ne sont pas des entrées : horloge (minuteur, battement, vie d'un accusé, appui maintenu, chargement)
   ou signal (alarme, pouls d'état, éclair d'un repère, invitation à toucher). */
const SIGNAUX = new Set(ECHELLES.animationsLibres);   // A1450 : la liste vit dans le contrat
const fautes = [];
const ligneDe = i => base + css.slice(0, i).split('\n').length - 1;
const re = /(?<![-\w])transition(-duration|-timing-function|-delay)?\s*:\s*([^;}]+)/g;
let m;
while ((m = re.exec(css))) {
  const ligne = ligneDe(m.index), v = m[2].replace(/!important/, '').trim();
  if (v === 'none') continue;
  if (m[1] === '-delay') continue;
  /* découpe par transition (virgules hors parenthèses) */
  for (const part of v.split(/,(?![^(]*\))/)) {
    const p = part.trim();
    if (/\b1s linear$/.test(p)) continue;   // l'horloge d'un minuteur
    const mots = p.split(/\s+(?![^(]*\))/);
    const reste = m[1] ? mots : mots.slice(1);   // en abrégé, le premier mot est la propriété
    if (!m[1] && !reste.length) { fautes.push([ligne, p, 'durée absente']); continue; }
    let courbe = false;
    for (const w of reste) {
      if (EASE.test(w)) { courbe = true; continue; }
      if (DUR.test(w)) continue;
      if (/^var\(--[\w-]+(,[^)]*)?\)$/.test(w) && !/dur|ease/.test(w)) continue;   // un délai porté par une variable
      fautes.push([ligne, p, '« ' + w + ' » hors échelle']);
    }
    if (!m[1] && !courbe) fautes.push([ligne, p, 'courbe absente (le « ease » du navigateur) → var(--ease-out)']);
  }
}
const KW = /^(both|forwards|backwards|none|normal|reverse|alternate|infinite|running|paused|\d+)$/;
const ra = /(?<![-\w])animation(-name|-duration|-timing-function|-delay)?\s*:\s*([^;}]+)/g;
let nAnim = 0;
while ((m = ra.exec(css))) {
  const ligne = ligneDe(m.index), v = m[2].replace(/!important/, '').trim();
  if (v === 'none' || m[1] === '-delay' || m[1] === '-name') continue;
  /* une durée ou une courbe posée à part : on retrouve le nom de l'animation dans la même règle */
  if (m[1]) {
    const debut = css.lastIndexOf('{', m.index), fin = css.indexOf('}', m.index);
    const corps = css.slice(debut, fin);
    let nom = (corps.match(/animation(?:-name)?\s*:\s*([\w-]+)/) || [])[1];
    if (!nom) {   // une règle qui ne règle que la durée (réduire les animations) : le nom vit dans la règle de son sélecteur
      const sel = css.slice(css.lastIndexOf('}', debut) + 1, debut).replace(/@media[^{]*\{/, '').trim().split(',')[0].trim();
      const x = new RegExp(sel.replace(/[.*+?^${}()|[\]\\]/g, '\\$&') + '[^{]*\\{[^}]*animation:\\s*([\\w-]+)').exec(css);
      if (x) nom = x[1];
    }
    if (nom && SIGNAUX.has(nom)) continue;
    if (!(m[1] === '-duration' ? DUR : EASE).test(v)) fautes.push([ligne, 'animation' + m[1] + ':' + v, 'hors échelle']);
    continue;
  }
  for (const part of v.split(/,(?![^(]*\))/)) {
    const mots = part.trim().split(/\s+(?![^(]*\))/), nom = mots[0];
    if (SIGNAUX.has(nom)) continue;
    nAnim++;
    let dur = false, courbe = false;
    for (const w of mots.slice(1)) {
      if (DUR.test(w)) { dur = true; continue; }
      if (EASE.test(w)) { courbe = true; continue; }
      if (KW.test(w)) continue;
      if (dur && /^var\(--[\w-]+(,[^)]*)?\)$/.test(w) && !/dur|ease/.test(w)) continue;   // le délai, par une variable
      fautes.push([ligne, part.trim(), '« ' + w + ' » hors échelle']);
    }
    if (!dur) fautes.push([ligne, part.trim(), 'durée absente ou hors échelle (images clés, A1343)']);
    if (!courbe) fautes.push([ligne, part.trim(), 'courbe absente → var(--ease-out) ou var(--ease-pop)']);
  }
}
if (fautes.length) {
  console.error('✗ check-motion : ' + fautes.length + ' transition(s) ou animation(s) hors de l’échelle du mouvement (A1087, A1343)');
  for (const [l, p, why] of fautes) console.error('  index.html:' + l + '  ' + p + '  — ' + why);
  console.error('  Durées : var(--dur-1) 120 ms · var(--dur-2) 200 ms · var(--dur-3) 300 ms. Courbes : var(--ease-out), var(--ease-pop).');
  console.error('  Une animation qui suit une horloge ou qui signale s’ajoute à ECHELLES.animationsLibres (design/contrat.mjs), avec sa raison.');
  process.exit(1);
}
console.log('✓ check-motion : transitions et ' + nAnim + ' animation(s) d’entrée sur l’échelle (3 durées, 2 courbes)');
