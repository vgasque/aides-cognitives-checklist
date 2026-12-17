#!/usr/bin/env node
/* design/contrat-sync.mjs — RÉÉCRIT LES VALEURS des tokens d'index.html d'après le contrat (A1451).

   Le contrat (design/contrat.mjs) est la seule source ; `:root`, `html[data-theme="dark"]` et la recopie d'impression
   (A662) en sont la PROJECTION, vérifiée par scripts/check-contrat.mjs. Ce script fait le travail mécanique quand on
   change une valeur dans le contrat : il remplace, sur place, la VALEUR de chaque déclaration qui diffère — et rien
   d'autre. Il ne touche ni à l'ordre, ni aux commentaires de doctrine qui entourent chaque token (c'est la raison pour
   laquelle les blocs sont vérifiés et non régénérés en entier : A1451).

   Ce qu'il NE fait PAS, exprès : ajouter ou retirer un token. Un rôle neuf s'écrit à la main dans index.html, à sa
   place et avec son commentaire, puis dans ROLES ; le script dit ce qui manque et sort en erreur.

   Usage : node design/contrat-sync.mjs          réécrit index.html
           node design/contrat-sync.mjs --voir   montre ce qu'il réécrirait, sans écrire
   Après : node scripts/csp-hashes.mjs n'est PAS nécessaire (seul le <style> change), puis npm run check. */
import { writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { RACINE, lireIndex, cssDe, blocsTokens, declarations, norm, projection } from './contrat-lib.mjs';

const VOIR = process.argv.includes('--voir');
const html = lireIndex();
const { debut, css } = cssDe(html);
const { clair: bc, sombre: bs } = blocsTokens(css);
const { clair: pc, sombre: ps } = projection();
const edits = [], manque = [];

const planifier = (bornes, attendu, quel, deref = false) => {
  if (!bornes) { manque.push(`${quel} : bloc introuvable`); return; }
  const vus = new Set();
  for (const d of declarations(css.slice(bornes[0] + 1, bornes[1]))) {
    vus.add(d.nom);
    if (!attendu.has(d.nom)) { manque.push(`${quel} : ${d.nom} n'est pas dans le contrat — l'ajouter à ROLES`); continue; }
    let v = attendu.get(d.nom);
    if (deref && v.startsWith('var(')) v = attendu.get(v.slice(4, -1)) ?? v;
    if (norm(v) === norm(d.val)) continue;
    /* Position de la valeur dans le HTML : css est le <style> aux commentaires blanchis, de même longueur. */
    const at = debut + bornes[0] + 1 + d.at;
    const dv = html.indexOf(d.val, at);
    edits.push({ at: dv, len: d.val.length, de: d.val, vers: v, quel, nom: d.nom });
  }
  if (!deref) for (const nom of attendu.keys()) if (!vus.has(nom)) manque.push(`${quel} : ${nom} est au contrat, absent d'index.html — l'écrire à la main, à sa place`);
};
planifier(bc, pc, ':root');
planifier(bs, ps, 'sombre');
{
  const i = css.indexOf('html[data-theme="dark"]{color-scheme:light;');
  if (i >= 0) planifier([css.indexOf('{', i), css.indexOf('}', i)], pc, 'impression', true);
}

for (const e of edits) console.log(`  ${e.quel} ${e.nom} : ${e.de} → ${e.vers}`);
for (const m of manque) console.error(`✗ ${m}`);
if (!VOIR && edits.length) {
  let out = html;
  for (const e of edits.sort((a, b) => b.at - a.at)) out = out.slice(0, e.at) + e.vers + out.slice(e.at + e.len);
  writeFileSync(join(RACINE, 'index.html'), out);
}
console.log(`${VOIR ? '(voir) ' : ''}✓ contrat-sync : ${edits.length} valeur(s) ${VOIR ? 'à réécrire' : 'réécrite(s)'}${manque.length ? ` ; ${manque.length} écart(s) à traiter à la main` : ''}.`);
process.exit(manque.length ? 1 : 0);
