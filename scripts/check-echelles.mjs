#!/usr/bin/env node
/* check-echelles (audit design U14, A1292) — les échelles que les autres garde-fous ne fermaient pas.
   Corps, espacement, rayons, mouvement et hauteur des boutons avaient leur check ; graisse, interligne et
   interlettrage n'en avaient pas, et la feuille comptait 13 graisses (pour une police qui n'en a que quatre :
   Manrope de 500 à 800 — un 400 s'affichait en 500, un 560 inventait une graisse), 24 interlignes et 23
   interlettrages. Un corps écrit en chiffres là où son token existe (12px ×122, 13.5px ×116…) échappait aussi au
   multiplicateur de l'échelle. Ce garde-fou exige :
   - font-weight : 500 · 600 · 700 · 800 (ou un token --w-*, ou inherit) ;
   - line-height : 1 · 1,1 · 1,2 · 1,3 · 1,45 · 1,55, ou une hauteur en px (boîte fixe), ou inherit/normal ;
   - letter-spacing : 0 · .07em (capitales) · −.01em · −.02em (grands titres), hors exemptions nommées ;
   - font-size : jamais 11 · 12 · 13.5 · 15 · 17.5 · 21 · 24 px en chiffres — le token (--t-cap … --t-val) ;
   - un contrôle désactivé : opacity:var(--op-off) ;
   - (v6.48, A1338) une ombre PORTÉE (flou > 0, hors `inset`) s'écrit par un token d'élévation — `--shadow-work` (1, posé),
     `--shadow-float` (2, flottant), `--shadow-menu` (3, déroulant), `--shadow-dlg` / `--shadow-up` (4, fenêtre, feuille),
     `--shadow-cur` (le bloc en cours, exception nommée) — et ces tokens n'ont qu'UNE encre, rgba(20,24,29,…). Six ombres et
     deux encres coexistaient, un menu pesait moins qu'une feuille. Un anneau (flou 0) n'est pas une ombre. Exemption
     nommée : l'alarme (`.alert-toast`, son pouls), qui porte l'ombre ambrée de son registre. */
import { readFileSync } from 'node:fs';
import { ECHELLES, REGLES, ROLES, PRIMITIVES } from '../design/contrat.mjs';   // A1450 : les échelles viennent du contrat de design
import { fileURLToPath } from 'node:url';
import { dirname, join } from 'node:path';
const ROOT = join(dirname(fileURLToPath(import.meta.url)), '..');
const html = readFileSync(join(ROOT, 'index.html'), 'utf8');
const debut = html.indexOf('<style>');
const css = html.slice(debut, html.indexOf('</style>')).replace(/\/\*[\s\S]*?\*\//g, m => m.replace(/[^\n]/g, ' '));
const ligne = i => html.slice(0, debut + i).split('\n').length;
const POIDS = new Set([...ECHELLES.graisses.map(String), 'inherit']);
const INTERL = new Set([...ECHELLES.interlignes, 'inherit', 'normal']);
const LETTRES = new Set([...ECHELLES.interlettrages, 'normal', 'inherit']);
// Exemptions nommées : un code à saisir ou à recopier (`.auth-code`, `.join-code`, le code de session `.sh-code`) se lit
// chiffre à chiffre ; la capsule et la pastille d'importance serrée
// ont été mesurées dans leur boîte (A970, A1201) ; le texte rédigé d'un protocole garde l'interligne de son aide-mémoire.
const LETTRES_EXEMPT = ECHELLES.interlettragesExemptions;
const INTERL_EXEMPT = ECHELLES.interlignesExemptions;
/* Les corps et leur token, lus dans le contrat : tout rôle --t-* (A1450). */
const TOKENS = Object.fromEntries(Object.entries(ROLES).filter(([n]) => /^--t-/.test(n)).map(([n, r]) => [PRIMITIVES[r.clair.split('.')[0]][r.clair.split('.')[1]], n]));
const hits = [];
for (const m of css.matchAll(/([^{}]+)\{([^{}]*)\}/g)) {
  const sel = m[1].trim().replace(/\s+/g, ' '), body = m[2], at = m.index + m[1].length;
  if (sel.includes('@font-face') || /^\d|^from|^to/.test(sel)) continue;
  for (const d of body.matchAll(/(?<![-\w])(font-weight|line-height|letter-spacing|font-size|opacity)\s*:\s*([^;}!]+)/g)) {
    const [, prop, raw] = d, v = raw.trim(), l = ligne(at + d.index);
    if (v.startsWith('var(')) continue;
    if (prop === 'font-weight' && !POIDS.has(v)) hits.push(`index.html:${l}  ${sel}  font-weight:${v}  → 500 · 600 · 700 · 800`);
    if (prop === 'line-height' && !INTERL.has(v) && !/px$/.test(v) && !INTERL_EXEMPT.some(x => sel.includes(x)))
      hits.push(`index.html:${l}  ${sel}  line-height:${v}  → 1 · 1,1 · 1,2 · 1,3 · 1,45 · 1,55`);
    if (prop === 'letter-spacing' && !LETTRES.has(v) && !LETTRES_EXEMPT.some(x => sel.includes(x)))
      hits.push(`index.html:${l}  ${sel}  letter-spacing:${v}  → 0 · .07em · −.01em · −.02em`);
    if (prop === 'font-size' && TOKENS[v]) hits.push(`index.html:${l}  ${sel}  font-size:${v}  → var(${TOKENS[v]})`);
    if (prop === 'opacity' && /:disabled|\[disabled\]|\[aria-disabled/.test(sel) && v !== '1')
      hits.push(`index.html:${l}  ${sel}  opacity:${v}  → var(--op-off)`);
  }
}
/* A1425 (v6.48, audit T11) — LE MONO N'A QUE DEUX GRAISSES. IBM Plex Mono n'est embarqué qu'en 600 et 700 : une règle qui
   le demande en 400, 500, 800 ou 900 faisait choisir au moteur la graisse voisine (ou la synthétiser) — trois graisses
   mesurées à l'écran pour deux fichiers. Une règle qui pose `font-family:var(--f-mono)` (ou un `font:` qui le nomme) et
   déclare une graisse la déclare 600 ou 700. Ce qu'il ne voit pas : une graisse HÉRITÉE d'un parent — d'où la mesure
   d'écran (sonde du lot) et, dans le doute, une graisse déclarée sur la règle mono. */
const MONO_POIDS = new Set(['600', '700', 'inherit', 'var(--w-ui)', 'var(--w-strong)']);
for (const m of css.matchAll(/([^{}]+)\{([^{}]*)\}/g)) {
  const sel = m[1].trim().replace(/\s+/g, ' '), body = m[2], at = m.index + m[1].length;
  const mono = /font-family\s*:\s*var\(--f-mono\)/.test(body) || /(?<![-\w])font\s*:[^;}]*var\(--f-mono\)/.test(body);
  if (!mono) continue;
  for (const d of body.matchAll(/(?<![-\w])font-weight\s*:\s*([^;}!]+)/g)) {
    const v = d[1].trim();
    if (!MONO_POIDS.has(v)) hits.push(`index.html:${ligne(at + d.index)}  ${sel}  font-weight:${v} sur le mono  → 600 · 700 (A1425)`);
  }
  const sh = /(?<![-\w])font\s*:\s*(\d{3})\s/.exec(body);
  if (sh && !MONO_POIDS.has(sh[1])) hits.push(`index.html:${ligne(at + sh.index)}  ${sel}  font:${sh[1]} … mono  → 600 · 700 (A1425)`);
}
const OMBRE_EXEMPT = ECHELLES.ombresExemptions;   // l'alarme et les images clés de son pouls
const coupe = v => { const a = []; let p = 0, c = ''; for (const ch of v) { if (ch === '(') p++; if (ch === ')') p--; if (ch === ',' && !p) { a.push(c.trim()); c = ''; } else c += ch; } a.push(c.trim()); return a; };
for (const m of css.matchAll(/([^{}]+)\{([^{}]*)\}/g)) {
  const sel = m[1].trim().replace(/\s+/g, ' '), at = m.index + m[1].length;
  for (const d of m[2].matchAll(/(?<![-\w])(box-shadow|--shadow-[\w-]+)\s*:\s*([^;}!]+)/g)) {
    const [, prop, raw] = d, l = ligne(at + d.index);
    for (const part of coupe(raw.trim())) {
      if (/^(none|inherit|initial)$/.test(part) || /\binset\b/.test(part)) continue;
      if (prop.startsWith('--shadow-')) {
        for (const c of part.matchAll(/rgba?\(([^)]*)\)/g)) if (!new RegExp('^\\s*' + PRIMITIVES.ombre.encre.split(',').join('\\s*,\\s*') + '\\s*,').test(c[1]))
          hits.push(`index.html:${l}  ${sel}  ${prop}:${part}  → une seule encre, rgba(20,24,29,…) (A1338)`);
        continue;
      }
      if (/^var\(--shadow-/.test(part) || OMBRE_EXEMPT.some(x => sel.includes(x))) continue;
      if (/^var\(/.test(part)) continue;   // un anneau ou un token de contexte (--dock-ring…) : pas d'ombre portée
      const n = part.replace(/[a-z-]+\((?:[^()]|\([^()]*\))*\)/g, ' ').trim().split(/\s+/);
      if (parseFloat(n[2] || '0') > 0) hits.push(`index.html:${l}  ${sel}  box-shadow:${part}  → un token d'élévation --shadow-* (A1338)`);
    }
  }
}
if (hits.length) {
  console.error(`✗ check-echelles : ${hits.length} valeur(s) hors échelle (A1292) :`);
  console.error(hits.slice(0, 40).map(h => '    ' + h).join('\n'));
  process.exit(1);
}
console.log('✓ check-echelles : graisses (le mono en 600 · 700), interlignes, interlettrages, corps en tokens, désactivés et ombres (quatre niveaux, une encre) sur leur échelle');
