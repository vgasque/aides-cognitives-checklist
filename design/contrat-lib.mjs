/* Outils du contrat de design (v6.48, A1450-A1456) — lus par `scripts/check-contrat.mjs`, `scripts/check-composants.mjs`,
   `design/contrat-sync.mjs`, `design/build.mjs` (doc de langage) et `design/reference.mjs` (empreinte). Sans dépendance. */
import { readFileSync } from 'node:fs';
import { createHash } from 'node:crypto';
import { fileURLToPath } from 'node:url';
import { dirname, join } from 'node:path';
import { PRIMITIVES, ROLES, COMPOSANTS, ECHELLES, REGLES, PLATEFORMES, TEXTES } from './contrat.mjs';

export { PRIMITIVES, ROLES, COMPOSANTS, ECHELLES, REGLES, PLATEFORMES, TEXTES };
export const RACINE = join(dirname(fileURLToPath(import.meta.url)), '..');
export const lireIndex = () => readFileSync(join(RACINE, 'index.html'), 'utf8');

/* Le <style> de l'app, commentaires remplacés par des blancs de même longueur (indices et lignes exacts). */
export const cssDe = html => {
  const d = html.indexOf('<style>');
  return { debut: d, css: html.slice(d, html.indexOf('</style>')).replace(/\/\*[\s\S]*?\*\//g, c => c.replace(/[^\n]/g, ' ')) };
};
/* Le corps du PREMIER bloc qui commence par `debut` (accolades équilibrées) : [ouvrante, fermante]. */
export const bornesBloc = (css, debut, depuis = 0) => {
  const i = css.indexOf(debut, depuis); if (i < 0) return null;
  const j = css.indexOf('{', i); let d = 0;
  for (let k = j; k < css.length; k++) { if (css[k] === '{') d++; else if (css[k] === '}' && !--d) return [j, k]; }
  return null;
};
/* Les blocs de tokens de l'app : `:root{` (clair) et le premier `html[data-theme="dark"]{` qui déclare des tokens. */
export const blocsTokens = css => {
  const r = bornesBloc(css, ':root{');
  let s = null, p = 0;
  while ((s = bornesBloc(css, 'html[data-theme="dark"]{', p))) { if (/--[\w-]+\s*:/.test(css.slice(s[0], s[1]))) break; p = s[1]; }
  return { clair: r, sombre: s };
};
/* Les déclarations `--x:valeur` d'un bloc, dans l'ordre. */
export const declarations = texte => {
  const out = [];
  for (const m of texte.matchAll(/(?<![\w-])(--[\w-]+)\s*:\s*([^;{}]*?)\s*(?=;|$)/g)) out.push({ nom: m[1], val: m[2].trim(), at: m.index });
  return out;
};

/* Normaliser une valeur pour comparer : casse, espaces, #rgb → #rrggbb. */
export const norm = v => String(v).trim().toLowerCase().replace(/\s+/g, ' ').replace(/\s*([,()])\s*/g, '$1')
  .replace(/#([0-9a-f])([0-9a-f])([0-9a-f])\b/g, '#$1$1$2$2$3$3');

/* Résoudre « famille.nom » en valeur brute. */
export const primitive = ref => {
  const k = ref.indexOf('.'); const fam = ref.slice(0, k), nom = ref.slice(k + 1);
  const f = PRIMITIVES[fam]; if (!f || Array.isArray(f) || !(nom in f)) return undefined;
  return f[nom];
};
const valeurRole = v => v == null ? v : typeof v === 'string' ? primitive(v) : v.expr;

/* La projection attendue des rôles : Map nom → valeur, pour chaque thème. */
export const projection = () => {
  const clair = new Map(), sombre = new Map();
  for (const [nom, r] of Object.entries(ROLES)) {
    if (r.clair !== null && r.clair !== undefined) clair.set(nom, valeurRole(r.clair));
    if (r.sombre !== undefined) sombre.set(nom, valeurRole(r.sombre));
  }
  return { clair, sombre };
};

/* Toutes les valeurs de couleur des primitives, normalisées (pour la règle « aucune couleur hors contrat »). */
export const couleursDuContrat = () => {
  const s = new Set();
  const ajoute = v => { if (typeof v === 'string' && /^(#|rgba?\()/.test(v.trim())) s.add(norm(v)); };
  for (const [fam, f] of Object.entries(PRIMITIVES)) {
    if (fam === 'ombre') continue;
    for (const v of Array.isArray(f) ? f : Object.values(f)) ajoute(v);
  }
  return s;
};

/* Empreinte du CONTENU du contrat (pas de ses commentaires) : elle lie les références visuelles. */
export const empreinteContrat = () => createHash('sha256')
  .update(JSON.stringify({ PRIMITIVES, ROLES, COMPOSANTS, ECHELLES, PLATEFORMES, TEXTES })).digest('hex').slice(0, 16);

/* Règles CSS à plat : { sel, corps, at } (sélecteur nettoyé ; les @media sont traversés, pas listés). */
export const regles = css => {
  const out = [];
  for (const m of css.matchAll(/([^{}]+)\{([^{}]*)\}/g)) {
    let sel = m[1]; const cf = sel.lastIndexOf('*/'); if (cf >= 0) sel = sel.slice(cf + 2);
    sel = sel.trim().replace(/\s+/g, ' ');
    out.push({ sel, corps: m[2], at: m.index + m[1].length });
  }
  return out;
};
export const decl = (corps, prop) => {
  const x = corps.match(new RegExp('(?<![-\\w])' + prop.replace(/[-]/g, '\\-') + '\\s*:\\s*([^;}]+)'));
  return x ? x[1].replace(/!important/, '').trim() : null;
};
/* Résoudre var(--x) par la projection CLAIRE (une indirection au plus suffit pour la matière). */
export const resoudre = (v, clair) => String(v).replace(/var\((--[\w-]+)\)/g, (t, n) => clair.has(n) ? clair.get(n) : t);
/* Découper un sélecteur aux virgules hors parenthèses. */
export const fendre = sel => { const out = []; let d = 0, c = '';
  for (const ch of sel) { if (ch === '(') d++; if (ch === ')') d--; if (ch === ',' && !d) { out.push(c.trim()); c = ''; } else c += ch; }
  out.push(c.trim()); return out.filter(Boolean); };

/* ═══ LA DOC DE LANGAGE, générée (A1454) ═══ */
export function docLangage() {
  const L = [];
  const p = (...x) => L.push(...x);
  const { clair, sombre } = projection();
  const ref = v => v == null ? '—' : typeof v === 'string' ? '`' + v + '`' : 'dérivé';
  p('# Langage de design — Aides cognitives', '',
    '> **FICHIER GÉNÉRÉ** depuis `design/contrat.mjs` par `npm run design:build` — ne pas l’éditer : `npm run check` échoue',
    '> s’il diffère du contrat. Empreinte du contrat : `' + empreinteContrat() + '`.', '',
    'Le contrat est la SEULE source du langage visuel. Trois étages, un sens de lecture : **primitives** (valeurs brutes) →',
    '**rôles** (les tokens CSS, qui ne lisent qu’une primitive) → **composants** (qui ne lisent que des rôles).', '',
    '## Règles qui ne se refondent pas', '');
  for (const [k, v] of Object.entries(REGLES.registres)) p(`- **${k}** — ${v}`);
  p(`- **Plancher typographique** : ${REGLES.plancherTypo} px, partout.`,
    `- **Cibles tactiles** : ≥ ${REGLES.ciblesCrise} px en mode crise, ≥ ${REGLES.ciblesHorsCrise} px ailleurs ; champs ≥ ${REGLES.champTactile} px au toucher.`,
    `- **Zoom et largeurs** : ${REGLES.zoom}`, `- **Matières** : ${REGLES.matieres}`, '');
  p('## Rôles (tokens CSS)', '', '| Token | Famille | Ce qu’il veut dire | Clair | Sombre |', '|---|---|---|---|---|');
  for (const [nom, r] of Object.entries(ROLES)) {
    const c = clair.has(nom) ? '`' + clair.get(nom) + '`' + (typeof r.clair === 'string' ? ' (' + ref(r.clair) + ')' : '') : '—';
    const s = sombre.has(nom) ? '`' + sombre.get(nom) + '`' + (typeof r.sombre === 'string' ? ' (' + ref(r.sombre) + ')' : '') : (clair.has(nom) ? 'idem (fixe)' : '—');
    p(`| \`${nom}\` | ${r.famille}${r.registre ? ' · ' + r.registre : ''} | ${r.dit} | ${c.replace(/\|/g, '\\|')} | ${s.replace(/\|/g, '\\|')} |`);
  }
  const derives = Object.entries(ROLES).flatMap(([n, r]) => ['clair', 'sombre'].filter(t => r[t] && typeof r[t] === 'object').map(t => [n, t, r[t]]));
  p('', '### Dérivés (exceptions nommées à « un rôle ne lit qu’une primitive »)', '');
  for (const [n, t, d] of derives) p(`- \`${n}\` (${t}) = \`${d.expr}\` — ${d.motif}`);
  p('', '## Échelles fermées', '',
    `- **Corps** (px) : ${ECHELLES.corps.join(' · ')} — tokens \`--t-cap\` … \`--t-val\` ; un corps s’écrit par son token.`,
    ...ECHELLES.corpsExemptions.map(e => `  - hors échelle, ${e.val} px : ${e.motif}`),
    `  - cliquet du plancher : au plus ${ECHELLES.plancherMax} déclarations à 11 px.`,
    `- **Graisses** : ${ECHELLES.graisses.join(' · ')}`,
    `- **Interlignes** : ${ECHELLES.interlignes.join(' · ')} (ou une hauteur en px pour une boîte fixe)`,
    `- **Interlettrages** : ${ECHELLES.interlettrages.join(' · ')} (exemptions : ${ECHELLES.interlettragesExemptions.join(', ')})`,
    `- **Espacements** (px) : ${ECHELLES.espacements.join(' · ')}`,
    `- **Rayons** (px) : ${ECHELLES.rayons.join(' · ')} — tokens \`--r-1\` … \`--r-4\` ; 3 = filet, 999 = pilule des puces et jetons`,
    `- **Hauteurs de bouton** (px) : ${ECHELLES.controles.join(' · ')} ; rangées ${ECHELLES.rangees.join(' · ')} (pas des contrôles)`,
    `- **Durées** : ${ECHELLES.durees.join(' · ')} ; **courbes** : ${ECHELLES.courbes.join(' · ')} ; animations libres (horloge, signal) : ${ECHELLES.animationsLibres.join(', ')}`,
    `- **Ombres** (élévation, une encre \`rgba(${PRIMITIVES.ombre.encre},…)\`) : ${ECHELLES.ombres.join(' · ')}`,
    `- **Paliers de media query** (px) : ${ECHELLES.paliersMedia.join(' · ')}`,
    `- **Paliers de mise en page** (\`html.zw…\`, ZOOM_W_STEPS) : ${ECHELLES.paliersZoom.join(' · ')}`, '');
  p('## Primitives', '');
  for (const [fam, f] of Object.entries(PRIMITIVES)) {
    if (Array.isArray(f)) { p(`- **${fam}** : ${f.map(v => '`' + v + '`').join(' ')}`); continue; }
    p(`- **${fam}** : ${Object.entries(f).map(([k, v]) => k + ' `' + v + '`').join(' · ')}`);
  }
  p('', '## Composants', '');
  for (const [nom, c] of Object.entries(COMPOSANTS)) {
    p(`### ${nom}`, '', `- Règle maîtresse : ${c.maitre ? '`' + c.maitre + '`' : '**aucune** (la matière est recopiée : cliquet `design/cliquets.json`)'}`,
      `- Matière : ${Object.entries(c.matiere).map(([k, v]) => '`' + k + ':' + v + '`').join(' ; ')}`);
    if (c.interactif) p(`- États exigés : ${c.etats.join(', ')}`);
    if (c.hauteurs) p(`- Hauteurs : échelle « ${c.hauteurs} » (${ECHELLES[c.hauteurs].join(' · ')} px)`);
    p(`- ${c.regle}`, '');
  }
  p('## Étage 3 — tokens de composant (A1465)', '',
    'Une règle maîtresse lit SES tokens ; ils valent les rôles qu’elle lisait. Un contexte ou une plateforme les réécrit',
    'sans toucher une règle.', '', '| Composant | Tokens |', '|---|---|');
  const parComp = {};
  for (const [n, r] of Object.entries(ROLES)) if (r.famille === 'composant') (parComp[r.composant] ||= []).push(n);
  for (const [c, ns] of Object.entries(parComp)) p(`| ${c} | ${ns.map(n => '`' + n + '`').join(' ')} |`);
  p('', '## Étage 4 — thèmes de plateforme (A1465)', '',
    'Un bloc `html[data-platform="…"]` qui ne réécrit que l’étage 3. Aucun n’est actif dans l’application : ils',
    's’éprouvent dans la galerie (`node design/galerie.mjs`). Passer à l’un d’eux est une décision de l’auteur.', '');
  for (const [k, v] of Object.entries(PLATEFORMES)) {
    p(`### ${k}`, '', v.dit, '', Object.entries(v.tokens).map(([t, x]) => '`' + t + ':' + x + '`').join(' · '), '');
  }
  p('## Styles de texte nommés (A1465)', '', '| Style | Corps | Graisse | Interligne | Famille | Usage |', '|---|---|---|---|---|---|');
  for (const [k, v] of Object.entries(TEXTES)) p(`| ${k} | \`${v.corps}\` | ${v.graisse} | ${v.interligne} | \`${v.famille}\` | ${v.usage} |`);
  p('');
  p('## Garde-fous qui lisent ce contrat', '',
    '- `check-contrat` : `:root` et le thème sombre = la projection des rôles (deux sens) ; la recopie d’impression = le clair ;',
    '  toute couleur d’une déclaration de token est une primitive ; `PALETTE` et `ZOOM_W_STEPS` du script = le contrat ;',
    '  un rôle ne lit qu’une primitive (ou un dérivé nommé), un composant que des rôles ; rayons écrits en chiffres (cliquet) ;',
    '  cette doc à jour ; les références visuelles liées à l’empreinte du contrat.',
    '- `check-composants` : la règle maîtresse de chaque composant porte sa matière ; une matière recopiée hors de sa règle',
    '  maîtresse est comptée (cliquet) ; un composant interactif a son survol, son appui et son focus ; une règle qui pose',
    '  `cursor:pointer` sans aucun survol est comptée (cliquet ; le reste au survol réel, `audit-survol`).',
    '- `check-type`, `check-echelles`, `check-space`, `check-radius`, `check-controls`, `check-motion`, `check-paliers`,',
    '  `check-colors`, `check-tokens` : leurs échelles viennent d’ici.', '');
  return L.join('\n');
}
