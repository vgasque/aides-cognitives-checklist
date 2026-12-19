#!/usr/bin/env node
/* GARDE-FOU — LE CONTRAT DE DESIGN EST LA SEULE SOURCE (v6.48, A1450-A1456).
   `design/contrat.mjs` déclare les primitives, les rôles (tokens CSS), les composants et les échelles fermées. Ce
   contrôle tient le lien entre ce contrat et ce qui tourne :
     1. `:root` et `html[data-theme="dark"]` d'index.html = EXACTEMENT la projection des rôles — un token de plus, de
        moins ou d'une autre valeur, dans un sens ou dans l'autre (A1451) ;
     2. la recopie du clair pour l'impression depuis le sombre (A662, « à tenir avec lui ») = le clair du contrat ;
     3. toute COULEUR écrite dans une déclaration de token, où qu'elle soit (contexte, accent, impression), est une
        primitive du contrat — aucune valeur brute hors contrat (A1452 a) ;
     4. `PALETTE` (catégories) et `ZOOM_W_STEPS` (paliers de mise en page) du script = le contrat ;
     5. intégrité des étages (A1452 d) : un rôle ne lit qu'une primitive — ou un DÉRIVÉ nommé et motivé, qui ne lit que
        des rôles ou env() ; un composant ne lit que des rôles (aucune couleur, aucune primitive) ;
     6. rayons écrits en chiffres alors que leur token existe (8, 10, 12, 14 → --r-1…--r-4) : un CLIQUET
        (`design/cliquets.json`) qui ne peut que descendre ;
     7. la doc de langage `design/LANGAGE.md` est celle que le contrat génère (A1454) ;
     8. les références visuelles (`design/references/manifeste.json`) portent l'empreinte du contrat courant : le
        contrat a changé → `node design/reference.mjs --maj`, et regarder les images (A1455).
   `--maj` : repose le cliquet sur le niveau atteint s'il a BAISSÉ (jamais s'il monte).
   VÉRIFIÉ CAPABLE D'ÉCHOUER sur chacun des huit points (décision A1456). */
import { readFileSync, writeFileSync, existsSync } from 'node:fs';
import { join } from 'node:path';
import { RACINE, ROLES, COMPOSANTS, ECHELLES, PRIMITIVES, PLATEFORMES, TEXTES, lireIndex, cssDe, blocsTokens, declarations, norm, primitive,
  projection, couleursDuContrat, empreinteContrat, docLangage } from '../design/contrat-lib.mjs';

const html = lireIndex();
const { css, debut } = cssDe(html);
const ligne = i => html.slice(0, debut + i).split('\n').length;
const fautes = [];
const F = (q, m) => fautes.push(`[${q}] ${m}`);

/* ── 5. Intégrité des étages (d'abord : une projection fausse rendrait le reste illisible) ── */
const estRole = n => Object.prototype.hasOwnProperty.call(ROLES, n);
for (const [nom, r] of Object.entries(ROLES)) {
  if (!r.dit) F('5', `${nom} : rôle sans « dit » (ce qu'il veut dire)`);
  for (const th of ['clair', 'sombre']) {
    const v = r[th];
    if (v === undefined || v === null) continue;
    if (typeof v === 'string') {
      if (primitive(v) === undefined) F('5', `${nom} (${th}) : « ${v} » n'est pas une primitive — un rôle ne lit qu'une primitive`);
    } else if (v && typeof v.expr === 'string') {
      if (!v.motif) F('5', `${nom} (${th}) : dérivé sans motif — un dérivé est une exception NOMMÉE`);
      if (/#[0-9a-f]{3,8}\b|rgba?\(\s*\d/i.test(v.expr)) F('5', `${nom} (${th}) : dérivé qui écrit une couleur brute (${v.expr}) — en faire une primitive`);
      for (const m of v.expr.matchAll(/var\((--[\w-]+)/g)) if (!estRole(m[1])) F('5', `${nom} (${th}) : dérivé qui lit ${m[1]}, qui n'est pas un rôle du contrat`);
    } else F('5', `${nom} (${th}) : valeur illisible`);
  }
}
const MOTS_LIBRES = new Set(['none', 'solid', 'dashed', '0', '1px', '1.5px', '2px', '999px', 'transparent']);
for (const [nom, c] of Object.entries(COMPOSANTS)) {
  for (const [prop, v] of Object.entries(c.matiere || {})) {
    for (const m of v.matchAll(/var\((--[\w-]+)/g)) if (!estRole(m[1])) F('5', `composant ${nom} : ${prop} lit ${m[1]}, qui n'est pas un rôle — un composant ne lit que des rôles`);
    const reste = v.replace(/var\([^)]*\)/g, ' ').trim().split(/\s+/).filter(Boolean);
    for (const w of reste) if (!MOTS_LIBRES.has(w)) F('5', `composant ${nom} : ${prop}:${v} écrit « ${w} » — une valeur brute ; lire un rôle`);
  }
  if (c.interactif && !(c.etats || []).length) F('5', `composant ${nom} : interactif sans états déclarés`);
  if (c.hauteurs && !ECHELLES[c.hauteurs]) F('5', `composant ${nom} : échelle de hauteurs « ${c.hauteurs} » inconnue`);
}

/* ── 1. :root et sombre = la projection ── */
const { clair: bc, sombre: bs } = blocsTokens(css);
if (!bc || !bs) F('1', 'bloc :root ou html[data-theme="dark"] introuvable');
const { clair: pc, sombre: ps } = projection();
const compare = (bornes, attendu, quel) => {
  if (!bornes) return;
  const vus = new Map();
  for (const d of declarations(css.slice(bornes[0] + 1, bornes[1]))) {
    if (vus.has(d.nom)) F('1', `${quel} : ${d.nom} déclaré deux fois (index.html:${ligne(bornes[0] + 1 + d.at)})`);
    vus.set(d.nom, d);
  }
  for (const [nom, d] of vus) {
    const l = ligne(bornes[0] + 1 + d.at);
    if (!attendu.has(nom)) F('1', `${quel} : ${nom}:${d.val} (index.html:${l}) n'est pas dans le contrat — l'ajouter à ROLES (design/contrat.mjs)`);
    else if (norm(attendu.get(nom)) !== norm(d.val)) F('1', `${quel} : ${nom} vaut « ${d.val} » (index.html:${l}), le contrat dit « ${attendu.get(nom)} » — node design/contrat-sync.mjs`);
  }
  for (const nom of attendu.keys()) if (!vus.has(nom)) F('1', `${quel} : ${nom} est dans le contrat mais absent d'index.html`);
};
compare(bc, pc, ':root');
compare(bs, ps, 'sombre');

/* ── 2. La recopie d'impression ── */
{
  const i = css.indexOf('html[data-theme="dark"]{color-scheme:light;');
  if (i < 0) F('2', 'recopie du clair pour l\'impression introuvable (html[data-theme="dark"]{color-scheme:light;…})');
  else {
    const b = [css.indexOf('{', i), css.indexOf('}', i)];
    for (const d of declarations(css.slice(b[0] + 1, b[1]))) {
      if (!pc.has(d.nom)) { F('2', `impression : ${d.nom} n'est pas un rôle du clair`); continue; }
      /* --on-primary : le clair le dérive de --work, l'impression l'écrit en dur (le papier est blanc) — même valeur. */
      const att = pc.get(d.nom).startsWith('var(') ? pc.get(pc.get(d.nom).slice(4, -1)) : pc.get(d.nom);
      if (norm(att) !== norm(d.val)) F('2', `impression : ${d.nom} vaut « ${d.val} » (index.html:${ligne(b[0] + 1 + d.at)}), le clair du contrat « ${att} »`);
    }
  }
}

/* ── 3. Aucune couleur brute hors contrat dans une déclaration de token ── */
{
  const admis = couleursDuContrat();
  const ombres = new Set(Object.values(PRIMITIVES.ombre).map(norm));   // une ombre du contrat porte sa propre encre
  for (const d of declarations(css)) {
    if (ombres.has(norm(d.val))) continue;
    for (const m of d.val.matchAll(/#[0-9a-fA-F]{3,8}\b|rgba?\([^)]*\)/g)) {
      if (/var\(/.test(m[0])) continue;           // rgb(var(--ok-rgb)) : un dérivé, pas une couleur brute
      if (!admis.has(norm(m[0]))) F('3', `${d.nom}:${d.val} (index.html:${ligne(d.at)}) — « ${m[0]} » n'est pas une primitive du contrat`);
    }
  }
}

/* ── 4. PALETTE et ZOOM_W_STEPS ── */
{
  const p = html.match(/const PALETTE=\[([^\]]+)\]/);
  const pal = p ? p[1].split(',').map(s => norm(s.replace(/['"\s]/g, ''))) : null;
  if (!pal || pal.join() !== PRIMITIVES.categories.map(norm).join()) F('4', `PALETTE du script ≠ PRIMITIVES.categories du contrat (${pal ? pal.join(' ') : 'introuvable'})`);
  const z = html.match(/const ZOOM_W_STEPS=\[([^\]]+)\]/);
  const zw = z ? z[1].split(',').map(Number) : null;
  if (!zw || zw.join() !== ECHELLES.paliersZoom.join()) F('4', `ZOOM_W_STEPS du script ≠ ECHELLES.paliersZoom (${zw ? zw.join(' ') : 'introuvable'})`);
}

/* ── 6. Rayons écrits en chiffres (cliquet) ── */
const CLIQ = join(RACINE, 'design', 'cliquets.json');
const cliq = JSON.parse(readFileSync(CLIQ, 'utf8'));
const valTok = new Map(Object.entries(ROLES).filter(([n]) => /^--r-\d$/.test(n)).map(([n, r]) => [primitive(r.clair), n]));
const bruts = [];
for (const m of css.matchAll(/(?<![-\w])border-radius\s*:\s*([^;}]+)/g))
  for (const v of m[1].match(/\b\d+(?:\.\d+)?px\b/g) || []) if (valTok.has(v)) bruts.push(`index.html:${ligne(m.index)}  ${v} → var(${valTok.get(v)})`);
if (bruts.length > cliq.rayonsBruts) {
  F('6', `${bruts.length} rayon(s) écrits en chiffres alors que leur token existe (cliquet : ${cliq.rayonsBruts}) — écrire var(--r-n) :`);
  bruts.slice(-8).forEach(b => fautes.push('      ' + b));
}
if (process.argv.includes('--maj') && bruts.length < cliq.rayonsBruts) {
  cliq.rayonsBruts = bruts.length; writeFileSync(CLIQ, JSON.stringify(cliq, null, 2) + '\n');
  console.log(`  cliquet des rayons bruts reposé à ${bruts.length}`);
}

/* ── 7. La doc de langage ── */
{
  const f = join(RACINE, 'design', 'LANGAGE.md');
  const attendu = docLangage();
  if (!existsSync(f) || readFileSync(f, 'utf8') !== attendu) F('7', 'design/LANGAGE.md diffère du contrat — npm run design:build (la doc est GÉNÉRÉE, ne pas l\'éditer)');
}

/* ── 8. Les références visuelles suivent le contrat ── */
{
  const f = join(RACINE, 'design', 'references', 'manifeste.json');
  const e = empreinteContrat();
  if (!existsSync(f)) F('8', 'design/references/manifeste.json absent — node design/reference.mjs --maj');
  else {
    const m = JSON.parse(readFileSync(f, 'utf8'));
    if (m.contrat !== e) F('8', `le contrat a changé (${m.contrat} → ${e}) : régénérer les références visuelles — node design/reference.mjs --maj, et regarder ce qui a changé`);
    for (const n of m.captures || []) if (!existsSync(join(RACINE, 'design', 'references', n))) F('8', `référence ${n} manquante`);
  }
}

/* ── 9. Les thèmes de plateforme (étage 4, A1465) ── */
{
  const vus = new Set();
  for (const m of css.matchAll(/html\[data-platform="([\w-]+)"\]\s*\{/g)) {
    const nom = m[1]; vus.add(nom);
    const P = PLATEFORMES[nom];
    const b = [css.indexOf('{', m.index), css.indexOf('}', m.index)];
    if (!P) { F('9', `html[data-platform="${nom}"] (index.html:${ligne(m.index)}) n'est pas dans PLATEFORMES du contrat`); continue; }
    const dans = new Map(declarations(css.slice(b[0] + 1, b[1])).map(d => [d.nom, d.val]));
    for (const [t, v] of dans) {
      if (!(t in P.tokens)) F('9', `${nom} : ${t}:${v} (index.html:${ligne(m.index)}) n'est pas dans le contrat`);
      else if (norm(P.tokens[t]) !== norm(v)) F('9', `${nom} : ${t} vaut « ${v} », le contrat dit « ${P.tokens[t]} »`);
    }
    for (const t of Object.keys(P.tokens)) if (!dans.has(t)) F('9', `${nom} : ${t} est au contrat mais absent d'index.html`);
  }
  for (const [nom, P] of Object.entries(PLATEFORMES)) {
    if (!vus.has(nom)) F('9', `PLATEFORMES.${nom} n'a pas de bloc html[data-platform="${nom}"] dans index.html`);
    for (const [t, v] of Object.entries(P.tokens)) {
      const r = ROLES[t];
      if (!r || r.famille !== 'composant') F('9', `${nom} : ${t} n'est pas un token de composant — une plateforme ne réécrit QUE l'étage 3`);
      if (/#[0-9a-f]{3,8}\b|rgba?\(|hsla?\(|oklch\(/i.test(v)) F('9', `${nom} : ${t}:${v} écrit une couleur — lire un rôle (var(--…))`);
      for (const x of v.matchAll(/var\((--[\w-]+)/g)) if (!estRole(x[1])) F('9', `${nom} : ${t} lit ${x[1]}, qui n'est pas un rôle`);
    }
    /* Les règles qui ne se refondent pas (REGLES) : cible de crise, puce, bord de champ lisible. */
    const px = t => parseFloat(P.tokens[t] ?? '');
    if (P.tokens['--btn-h'] && px('--btn-h') < 44) F('9', `${nom} : --btn-h < 44 px — la cible de crise ne se refond pas`);
    if (P.tokens['--chip-h'] && px('--chip-h') < 32) F('9', `${nom} : --chip-h < 32 px — la cible hors crise ne se refond pas`);
    if (P.tokens['--field-bd'] && !/^var\(/.test(P.tokens['--field-bd'])) F('9', `${nom} : --field-bd doit lire un rôle (le bord d'un champ se vise, 3:1)`);
  }
  for (const [k, v] of Object.entries(TEXTES)) {
    if (!estRole(v.corps)) F('9', `style de texte ${k} : corps ${v.corps} n'est pas un rôle`);
    if (!ECHELLES.graisses.includes(v.graisse)) F('9', `style de texte ${k} : graisse ${v.graisse} hors échelle`);
    if (!ECHELLES.interlignes.includes(v.interligne)) F('9', `style de texte ${k} : interligne ${v.interligne} hors échelle`);
  }
}

if (fautes.length) {
  console.error(`✗ check-contrat : ${fautes.length} écart(s) au contrat de design (design/contrat.mjs) :`);
  fautes.slice(0, 50).forEach(f => console.error('    ' + f));
  process.exit(1);
}
console.log(`✓ check-contrat : ${pc.size} rôles clairs et ${ps.size} sombres = le contrat ; impression, couleurs, PALETTE, ZOOM_W_STEPS, étages, doc et références à jour ; rayons bruts ${bruts.length}/${cliq.rayonsBruts} ; ${Object.keys(PLATEFORMES).length} thème(s) de plateforme, ${Object.keys(TEXTES).length} styles de texte.`);
