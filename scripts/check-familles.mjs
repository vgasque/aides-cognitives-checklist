#!/usr/bin/env node
/* GARDE-FOU — UNE FAMILLE SE DESSINE PAR SA RÈGLE ET SES VARIANTES, PAS PAR SON CONTEXTE (v6.49, A1465, N3 de l'audit).
   L'audit design de la cinquième passe a compté 84 règles « .contexte .btn » qui redessinent un bouton selon l'endroit
   où il est posé (dont 27 qui redisent la même chose) : c'est ce qui fait qu'un même « Terminé » a trois rayons. La
   SORTIE est connue : une variante nommée (`.btn.sm`, `.btn.ghost`), ou un TOKEN de composant posé par le contexte
   (`.carte{--btn-sh:none}`), jamais une forme redessinée.

   Ce contrôle lit les composants du contrat (`design/contrat.mjs`, COMPOSANTS) et compte, pour chacun, les règles dont
   le SUJET porte une classe du composant SOUS UN CONTEXTE (un combinateur avant lui : `.x .btn`, `.x>.btn`) et qui
   déclarent une propriété de FORME ou de MATIÈRE (fond, bord, rayon, ombre, hauteur, rembourrage, corps, graisse).
   Une variante (la classe composée sur le même élément, `.btn.primary:hover`) n'est pas comptée ; un token de
   composant posé par le contexte (`--btn-…:`) non plus — c'est la voie voulue.
   CLIQUET par famille (`design/cliquets.json`, clé `familles`) : le compte ne peut que descendre.
   `--maj` repose les cliquets sur le niveau atteint quand il a BAISSÉ ; `--liste <famille>` montre les règles. */
import { readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { RACINE, COMPOSANTS, lireIndex, cssDe, regles, fendre } from '../design/contrat-lib.mjs';

const html = lireIndex();
const { css, debut } = cssDe(html);
const ligne = i => html.slice(0, debut + i).split('\n').length;
const R = regles(css);
const CLIQ = join(RACINE, 'design', 'cliquets.json');
const cliq = JSON.parse(readFileSync(CLIQ, 'utf8'));
cliq.familles ||= {};
const maj = process.argv.includes('--maj');
const iL = process.argv.indexOf('--liste'), liste = iL >= 0 ? process.argv[iL + 1] : null;
const FORME = /(?<![-\w])(background(-color)?|border(-(top|right|bottom|left))?(-(width|color|style))?|border-radius|box-shadow|min-height|height|padding(-(top|right|bottom|left|inline|block))?|font-size|font-weight)\s*:/;

/* Le sujet d'un sélecteur (dernier composé) et s'il est précédé d'un contexte. `:is()`/`:where()` en tête sont dépliés. */
function sujets(sel) {
  const out = [];
  for (let s of fendre(sel)) {
    s = s.replace(/::?[\w-]+(\((?:[^()]|\([^()]*\))*\))?/g, m => /^:(is|where)\(/.test(m) ? m : '');
    const parts = s.trim().split(/\s*[ >+~]\s*/).filter(Boolean);
    const sujet = parts.pop() || '';
    out.push({ sujet, contexte: parts.length > 0 });
  }
  return out;
}

const fautes = [];
let baisse = false;
const bilan = [];
for (const [nom, c] of Object.entries(COMPOSANTS)) {
  if (!c.maitre || !(c.classes || []).length) continue;
  const rx = new RegExp('\\.(' + c.classes.map(x => x.replace(/-/g, '\\-')).join('|') + ')(?![\\w-])');
  const hors = [];
  for (const r of R) {
    if (/^(from|to|\d)/.test(r.sel) || /^@/.test(r.sel)) continue;
    if (!FORME.test(r.corps.replace(/--[\w-]+\s*:[^;]*;?/g, ''))) continue;
    if (sujets(r.sel).some(x => x.contexte && rx.test(x.sujet))) hors.push(r);
  }
  const n = hors.length, max = cliq.familles[nom];
  bilan.push(`${nom} ${n}`);
  if (liste === nom) hors.forEach(r => console.log(`  index.html:${ligne(r.at)}  ${r.sel.slice(0, 110)}`));
  if (max === undefined) { if (maj) { cliq.familles[nom] = n; baisse = true; } else fautes.push(`${nom} : pas de cliquet (npm run … check-familles -- --maj le pose à ${n})`); }
  else if (n > max) {
    fautes.push(`${nom} : ${n} règle(s) redessinent la famille selon son CONTEXTE (cliquet : ${max}) — une variante nommée ou un token de composant (--${nom === 'bouton' ? 'btn' : '…'}-…) posé par le contexte :`);
    hors.slice(-6).forEach(r => fautes.push(`      index.html:${ligne(r.at)}  ${r.sel.slice(0, 90)}`));
  } else if (n < max && maj) { cliq.familles[nom] = n; baisse = true; }
}
if (baisse) { writeFileSync(CLIQ, JSON.stringify(cliq, null, 2) + '\n'); console.log('  cliquets des familles reposés sur le niveau atteint'); }
if (fautes.length) {
  console.error(`✗ check-familles : ${fautes.filter(f => !f.startsWith('      ')).length} famille(s) redessinée(s) par contexte au-delà du cliquet :`);
  fautes.forEach(f => console.error('    ' + f));
  process.exit(1);
}
console.log(`✓ check-familles : règles qui redessinent une famille par son contexte (cliquet descendant) : ${bilan.join(', ')}.`);
