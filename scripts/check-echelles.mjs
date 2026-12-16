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
   - un contrôle désactivé : opacity:var(--op-off). */
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { dirname, join } from 'node:path';
const ROOT = join(dirname(fileURLToPath(import.meta.url)), '..');
const html = readFileSync(join(ROOT, 'index.html'), 'utf8');
const debut = html.indexOf('<style>');
const css = html.slice(debut, html.indexOf('</style>')).replace(/\/\*[\s\S]*?\*\//g, m => m.replace(/[^\n]/g, ' '));
const ligne = i => html.slice(0, debut + i).split('\n').length;
const POIDS = new Set(['500', '600', '700', '800', 'inherit']);
const INTERL = new Set(['1', '1.1', '1.2', '1.3', '1.45', '1.55', 'inherit', 'normal']);
const LETTRES = new Set(['0', '.07em', '-.01em', '-.02em', 'normal', 'inherit']);
// Exemptions nommées : un code à saisir ou à recopier (`.auth-code`, `.join-code`, le code de session `.sh-code`) se lit
// chiffre à chiffre ; la capsule et la pastille d'importance serrée
// ont été mesurées dans leur boîte (A970, A1201) ; le texte rédigé d'un protocole garde l'interligne de son aide-mémoire.
const LETTRES_EXEMPT = ['.auth-code', '.sh-code', '.join-code', '#cbTimers .seg-l', '.sst-mv .sst-rg'];
const INTERL_EXEMPT = ['.md-syn>.hint'];
const TOKENS = { '11px': '--t-cap', '12px': '--t-meta', '13.5px': '--t-body', '15px': '--t-item', '17.5px': '--t-step', '21px': '--t-step-l', '24px': '--t-val' };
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
if (hits.length) {
  console.error(`✗ check-echelles : ${hits.length} valeur(s) hors échelle (A1292) :`);
  console.error(hits.slice(0, 40).map(h => '    ' + h).join('\n'));
  process.exit(1);
}
console.log('✓ check-echelles : graisses, interlignes, interlettrages, corps en tokens et désactivés sur leur échelle');
