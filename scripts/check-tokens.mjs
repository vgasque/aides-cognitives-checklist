#!/usr/bin/env node
/* ============================================================================
   check-tokens — un token CSS se vérifie déclaré ET lu (audit v5.19.4, A280).

   POURQUOI : `var(--hover)` était lu par deux règles et déclaré NULLE PART —
   déclaration invalide au calcul, deux survols INERTES en production, invisibles
   de check-colors (qui vérifie les valeurs, pas l'usage) ; et six tokens
   déclarés n'étaient lus par personne, dont --hit-crisis. Même famille que
   check-classes, transposée aux tokens.

   DEUX SENS : (1) tout token DÉCLARÉ (`--x:` — CSS, setProperty, style inline
   des gabarits) doit être LU (`var(--x`, getPropertyValue) quelque part —
   index.html, tests.html ou un harnais ; (2) tout token LU par `var(--x)` SANS
   repli doit être déclaré quelque part (un `var(--x, repli)` se suffit).
   Commentaires retirés d'abord : la doctrine cite des tokens, elle ne les
   déclare pas. Exemptions NOMMÉES ci-dessous, avec leur raison.

   TROISIÈME SENS (v5.38.1, A416) : aucun ALIAS PUR — un token dont TOUTES les déclarations valent
   le même `var(--x)` n'est qu'un second nom de --x. Trente-huit avaient survécu à la refonte v5.6
   (« les anciens noms pointent vers les nouveaux ») : deux noms par valeur, une doctrine qui citait
   --critical/--verify quand le code lisait --crit/--warn. On lit --x directement. Un alias
   CONTEXTUEL (redéfini ailleurs : --on-primary la nuit ; --ink-soft l'était en contraste renforcé, purgé en A1351) reste un
   vrai token sémantique.

   QUATRIÈME SENS (v6.48, A1335) : LA RAMPE DES GRIS. Le jour comptait 18 neutres rendus, la nuit 24, dont des
   gris sans teinte à côté de la famille bleutée et des pas à ΔE 0,009. Neuf pas par thème, tous sur la teinte 255° ;
   tout token déclaré par un hex NEUTRE (gris, ou gris bleuté : r ≤ g ≤ b, écart ≤ 40) en est un pas. Dans `:root`,
   la rampe du jour — sauf la matière SYSTÈME (`--sys…`, `--on-sys…`, `--ctl-sys`), sombre dans les deux thèmes, qui
   lit l'une ou l'autre ; dans le thème sombre, la rampe de nuit ; ailleurs, l'une ou l'autre. Les teintes de
   registre (`--primary…`) et l'accent choisi (`--accent`) ne sont pas des gris. Exemptions NOMMÉES dans RAMPE_EXEMPT, avec leur raison.
   ============================================================================ */
import { readFileSync, readdirSync } from 'node:fs';
import { stripComments } from './strip-comments.mjs';
import { ECHELLES, REGLES, ROLES, PRIMITIVES } from '../design/contrat.mjs';   // A1450 : les échelles viennent du contrat de design

const ROOT = new URL('../', import.meta.url);
const idx = stripComments(readFileSync(new URL('index.html', ROOT), 'utf8'));
let readersExt = readFileSync(new URL('tests.html', ROOT), 'utf8');
for (const f of readdirSync(new URL('scripts/', ROOT)))
  if (f.endsWith('.mjs') && f !== 'check-tokens.mjs') readersExt += readFileSync(new URL('scripts/' + f, ROOT), 'utf8');

const EXEMPT = new Set([
  // A1500 : posé par l'app sur chaque page d'un PDF, LU par le calque de texte de pdf.js (styles écrits par la bibliothèque, hors de ce fichier)
  'scale-factor',
]);

const declared = new Set();
for (const m of idx.matchAll(/--([A-Za-z][\w-]*)\s*:/g)) declared.add(m[1]);
for (const m of idx.matchAll(/setProperty\(\s*['"`]--([\w-]+)/g)) declared.add(m[1]);

const read = new Set(), noFallback = new Set();
for (const m of idx.matchAll(/var\(\s*--([A-Za-z][\w-]*)\s*(,)?/g)) {
  read.add(m[1]); if (!m[2]) noFallback.add(m[1]);
}
for (const m of (idx + readersExt).matchAll(/(?:getPropertyValue|removeProperty)\(\s*['"`]--([\w-]+)/g)) read.add(m[1]);
for (const m of readersExt.matchAll(/var\(\s*--([A-Za-z][\w-]*)/g)) read.add(m[1]);

const morts = [...declared].filter(t => !read.has(t) && !EXEMPT.has(t)).sort();
const valeurs = new Map();
for (const m of idx.matchAll(/--([A-Za-z][\w-]*)\s*:\s*([^;}"'`]+)/g)) {
  if (!valeurs.has(m[1])) valeurs.set(m[1], []); valeurs.get(m[1]).push(m[2].trim()); }
/* A1465 — l'ÉTAGE 3 : un token de composant est un alias VOULU (il vaut un rôle aujourd'hui, un contexte ou une
   plateforme le réécrit) — seuls ces noms-là, déclarés `famille: 'composant'` au contrat, sortent de la règle A416. */
const COMPOSANT_TOK = new Set(Object.entries(ROLES).filter(([, r]) => r.famille === 'composant').map(([n]) => n.slice(2)));
const purs = [...valeurs].filter(([t]) => !COMPOSANT_TOK.has(t)).filter(([, vs]) => vs.every(v => /^var\(--[\w-]+\)$/.test(v)) && new Set(vs).size === 1)
  .map(([t, vs]) => [t, vs[0].slice(4, -1)]).sort();
const fantomes = [...noFallback].filter(t => !declared.has(t) && !EXEMPT.has(t)).sort();
let ko = 0;
if (morts.length) {
  ko++;
  console.error('✗ check-tokens : ' + morts.length + ' token(s) déclarés et lus NULLE PART :');
  morts.forEach(t => console.error('    --' + t + ' — déclaration morte (ou lecteur oublié)'));
}
if (fantomes.length) {
  ko++;
  console.error('✗ check-tokens : ' + fantomes.length + ' token(s) lus par var() SANS repli et déclarés NULLE PART :');
  fantomes.forEach(t => console.error('    --' + t + ' — déclaration invalide au calcul : la propriété ne peint RIEN (le cas --hover)'));
}
if (purs.length) {
  ko++;
  console.error('✗ check-tokens : ' + purs.length + ' alias PUR(S) — un second nom pour une même valeur (A416) :');
  purs.forEach(([t, x]) => console.error('    --' + t + ' ← var(' + x + ') — lire ' + x + ' directement'));
}
/* A1450 : la rampe vit dans le contrat (PRIMITIVES.gris : j0-j8 le jour, n0-n8 la nuit). */
const RAMPE = {
  jour: Object.entries(PRIMITIVES.gris).filter(([k]) => k[0] === 'j').map(([, v]) => v),
  nuit: Object.entries(PRIMITIVES.gris).filter(([k]) => k[0] === 'n').map(([, v]) => v),
};
const RAMPE_EXEMPT = new Set([
  // Nuit : la matière système ÉCLAIRCIE (#333b47) porte ses propres crans, que la rampe des surfaces n'a pas —
  'nuit:sys-hi',     // le creux d'une touche ouverte (⚡ « Complications ») : #39414c ne s'écarterait que de 1,04:1 du quai
  'nuit:sys-edge',   // le bord d'une touche du quai : il tient 3:1 sur #333b47, que #6b7480 (2,4:1) ne tient pas
  'nuit:ctl-sys',    // le bord d'un contrôle sur la matière système : même raison (C2, 3:1)
  'tous:sys-ink-2',  // l'encre secondaire relevée DANS le volet de nuit (#c0c8d3) : 4,62:1 sur ses cartes, mesuré (N1)
]);
const neutre = h => { const [r, g, b] = [1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16)); return r <= g && g <= b && b - r <= 40; };
const bloc = (src, debut) => { const i = src.indexOf(debut); if (i < 0) return ''; let d = 0; const j = src.indexOf('{', i);
  for (let k = j; k < src.length; k++) { if (src[k] === '{') d++; else if (src[k] === '}' && !--d) return src.slice(j + 1, k); } return ''; };
const css = idx.slice(idx.indexOf('<style'), idx.indexOf('</style>'));
const blocRoot = bloc(css, ':root{'), blocNuit = bloc(css, 'html[data-theme="dark"]{');
const horsRampe = [];
const passe = (texte, quelle) => { for (const m of texte.matchAll(/--([A-Za-z][\w-]*)\s*:\s*(#[0-9a-fA-F]{6})\s*(?=[;}]|$)/g)) {
  const [, t, h0] = m, h = h0.toLowerCase(); if (!neutre(h) || /^(primary|accent)/.test(t)) continue;   // une teinte de registre, un accent choisi (« ardoise ») : pas des gris
  const q = quelle === 'jour' && /^(sys|on-sys|ctl-sys)/.test(t) ? 'tous' : quelle;
  const ok = q === 'tous' ? RAMPE.jour.includes(h) || RAMPE.nuit.includes(h) : RAMPE[q].includes(h);
  if (!ok && !RAMPE_EXEMPT.has(q + ':' + t)) horsRampe.push(`--${t}:${h} (${q === 'tous' ? 'hors des deux rampes' : 'rampe ' + (q === 'jour' ? 'du jour' : 'de nuit')})`); } };
passe(blocRoot, 'jour'); passe(blocNuit, 'nuit');
passe(css.replace(blocRoot, '').replace(blocNuit, ''), 'tous');
if (horsRampe.length) {
  ko++;
  console.error('✗ check-tokens : ' + horsRampe.length + ' gris HORS RAMPE (A1335) — prendre le pas le plus proche, ou nommer une exemption :');
  horsRampe.forEach(x => console.error('    ' + x));
}
if (ko) process.exit(1);
console.log('✓ check-tokens : ' + declared.size + ' token(s) déclarés, tous lus ; ' +
  noFallback.size + ' lu(s) sans repli, tous déclarés ; aucun alias pur ; tous les gris sur leur rampe (2 × 9 pas).');
