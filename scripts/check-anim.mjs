#!/usr/bin/env node
/* ON ANIME LA COMPOSITION, JAMAIS LA MISE EN PAGE — garde-fou auto-exécutoire (v4.41.0).
 *
 * POURQUOI CE FICHIER EXISTE. `.tm-bar`, la barre de progression d'un minuteur, était en
 * `transition:width 1s linear`. `width` est une propriété de MISE EN PAGE : animée en continu,
 * elle force une passe de layout par image. Mesuré en session vive, un minuteur d'intervalle
 * armé, panneau ouvert, six secondes sans le moindre geste : 118 layouts/s et 123 recalculs de
 * style/s, pour 126,8 ms/s de fil principal à CPU nominal, 206,9 à ×4 et 377,3 à ×6 — jusqu'à
 * 38 % d'un cœur brûlés à ne rien faire, pendant toute la durée d'une réanimation. En
 * `transform:scaleX()` : 2 layouts/s, 13,3 / 14,3 / 27,7 ms/s, pour un rendu identique à une
 * colonne d'anticrénelage près.
 *
 * La règle était déjà respectée PARTOUT ailleurs (19 keyframes sur 19 n'animent que des
 * propriétés composées, et `.t-life` faisait déjà le bon geste depuis longtemps) : c'est
 * exactement le profil d'une règle qu'on connaît, qu'on applique presque toujours, et qu'un seul
 * oubli suffit à trahir sans que rien ne le signale. D'où ce contrôle.
 *
 * CE QUI EST REFUSÉ : une propriété de MISE EN PAGE dans un `transition` ou dans un `@keyframes`.
 * CE QUI EST ADMIS : `transform` et `opacity` (composées), et les propriétés de PEINTURE SEULE
 * (couleurs, ombres, contours) — elles provoquent un repaint, jamais un layout, et le projet s'en
 * sert massivement pour les survols. Ce contrôle ne les regarde pas.
 */
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { dirname, join } from 'node:path';

const ROOT = join(dirname(fileURLToPath(import.meta.url)), '..');

/* Propriétés dont l'animation force un recalcul de mise en page. `all` en fait partie : il
   embarque tout, donc les propriétés de layout aussi — un `transition:all` est un chèque en
   blanc, refusé pour la même raison. */
const LAYOUT = new Set(['all',
  'width', 'height', 'min-width', 'min-height', 'max-width', 'max-height',
  'block-size', 'inline-size', 'min-block-size', 'min-inline-size', 'max-block-size', 'max-inline-size',
  'top', 'right', 'bottom', 'left', 'inset', 'inset-block', 'inset-inline',
  'margin', 'margin-top', 'margin-right', 'margin-bottom', 'margin-left', 'margin-block', 'margin-inline',
  'padding', 'padding-top', 'padding-right', 'padding-bottom', 'padding-left', 'padding-block', 'padding-inline',
  'border-width', 'border-top-width', 'border-right-width', 'border-bottom-width', 'border-left-width',
  'font-size', 'font-weight', 'line-height', 'letter-spacing', 'word-spacing', 'text-indent',
  'flex', 'flex-basis', 'flex-grow', 'flex-shrink', 'order', 'vertical-align',
  'gap', 'row-gap', 'column-gap', 'columns', 'column-width', 'column-count', 'grid-template-columns', 'grid-template-rows']);

/* EXEMPTIONS — chacune motivée, jamais « ça passait déjà ».
   `.skiplink` : le lien d'évitement glisse de -60 px à sa place au focus, sur 120 ms, UNE fois
   par focus. Ce n'est pas le phénomène que la règle vise (une animation CONTINUE pendant un
   soin) : le coût est de quelques images, jamais répété. Le convertir en `transform` obligerait
   à recomposer une position qui dépend d'`env(safe-area-inset-top)`, au risque de laisser le
   lien à moitié visible ou hors d'atteinte — une régression d'accessibilité (WCAG 2.4.1, saut
   de blocs) pour un gain nul. Décision : on n'y touche pas, et on le DIT. */
const EXEMPT = [{ sel: '.skiplink', prop: 'top' }];

const sansCommentaires = s => s.replace(/\/\*[\s\S]*?\*\//g, '');

/* Découpe une liste CSS sur les virgules DE PREMIER NIVEAU : `cubic-bezier(.2,0,0,1)` contient
   des virgules qui n'en sont pas. Un `split(',')` naïf produirait des « propriétés » fantômes. */
function partsTopLevel(s) {
  const out = []; let cur = '', prof = 0;
  for (const c of s) {
    if (c === '(') prof++; else if (c === ')') prof--;
    if (c === ',' && prof === 0) { out.push(cur); cur = ''; } else cur += c;
  }
  if (cur.trim()) out.push(cur);
  return out;
}

const html = readFileSync(join(ROOT, 'index.html'), 'utf8');
const styles = [...html.matchAll(/<style>([\s\S]*?)<\/style>/g)].map(m => m[1]);
if (!styles.length) { console.error('check-anim : aucune feuille <style> trouvée dans index.html.'); process.exit(1); }

const fautes = [];
let nTrans = 0, nKf = 0;

for (const brut of styles) {
  const css = sansCommentaires(brut);

  /* 1. Les transitions. On remonte au sélecteur du bloc pour que le message soit actionnable. */
  for (const m of css.matchAll(/transition(?:-property)?\s*:\s*([^;}]+)/g)) {
    nTrans++;
    const avant = css.slice(0, m.index);
    const ouvre = avant.lastIndexOf('{');
    const sel = ouvre < 0 ? '?' : avant.slice(Math.max(avant.lastIndexOf('}', ouvre), avant.lastIndexOf('{', ouvre - 1)) + 1, ouvre).trim().replace(/\s+/g, ' ');
    for (const part of partsTopLevel(m[1])) {
      const p = part.trim().split(/\s+/)[0].replace(/!important$/, '').toLowerCase();
      if (!LAYOUT.has(p)) continue;
      if (EXEMPT.some(e => sel.includes(e.sel) && e.prop === p)) continue;
      fautes.push({ ou: `transition « ${sel} »`, prop: p });
    }
  }

  /* 2. Les keyframes. On lit les propriétés DÉCLARÉES dans chaque bloc d'étapes. */
  for (const m of css.matchAll(/@keyframes\s+([\w-]+)\s*\{/g)) {
    nKf++;
    // Lecture du bloc en comptant les accolades : un @keyframes contient des sous-blocs.
    let i = m.index + m[0].length, prof = 1;
    while (i < css.length && prof > 0) { if (css[i] === '{') prof++; else if (css[i] === '}') prof--; i++; }
    const corps = css.slice(m.index + m[0].length, i - 1);
    for (const d of corps.matchAll(/([-a-z]+)\s*:/g)) {
      const p = d[1].toLowerCase();
      if (LAYOUT.has(p) && !EXEMPT.some(e => e.sel === '@' + m[1] && e.prop === p))
        fautes.push({ ou: `@keyframes ${m[1]}`, prop: p });
    }
  }
}

/* ══ A68, CONDITION 2 ET 4 — RIEN N'ATTEND LA FIN D'UNE ANIMATION (v5.6) ═══════════════════════
   La doctrine d'animation était énoncée trois fois, à trois endroits, en trois formulations. Une
   fois écrite (A68), une seule de ses cinq conditions n'était vérifiable par rien : « un second
   geste pendant l'animation est honoré immédiatement ». Elle est respectée aujourd'hui PAR
   CONSTRUCTION — les cinq `animationend` du fichier ne font que RETIRER une classe — mais rien
   n'empêche le prochain lot d'y accrocher une mutation d'état, et ce jour-là l'application
   attendrait une animation pour appliquer un geste.
   CE QUI EST MESURÉ : le corps d'un gestionnaire `animationend` ne contient ni rendu, ni écriture
   sur `state`/`Runtime`, ni persistance. Le NETTOYAGE (classList.remove, style, hidden) reste
   libre — c'est exactement l'usage légitime.
   ⚠ LA PORTÉE EST CELLE D'UNE HEURISTIQUE, ET ON LE DIT : on lit le texte qui suit l'écouteur
   jusqu'à la fin de son expression. Un gestionnaire qui appellerait une fonction NOMMÉE écrivant
   l'état passerait au travers — la sonde attrape l'écriture directe, pas l'indirection. */
const VERBES = /\brender\w*\s*\(|\bstate\.[A-Za-z_$][\w$]*\s*=|\bRuntime\.[A-Za-z_$][\w$]*\s*=|\bpersist\w*\s*\(|\bData\.put/;
let nAe = 0;
for (const m of html.matchAll(/addEventListener\s*\(\s*['"]animationend['"]\s*,/g)) {
  nAe++;
  // Corps du gestionnaire : de la virgule à la parenthèse fermante de l'appel, parenthèses comptées.
  let i = m.index + m[0].length, prof = 1, deb = i;
  while (i < html.length && prof > 0) {
    const c = html[i];
    if (c === '(') prof++; else if (c === ')') prof--;
    i++;
  }
  const corps = html.slice(deb, i - 1);
  const v = corps.match(VERBES);
  if (v) fautes.push({ ou: `animationend (ligne ${html.slice(0, m.index).split('\n').length})`, prop: `écrit l'état : ${v[0]}` });
}

/* CLIQUET DE `pointer-events:none` (A68, condition 4). Les 18 occurrences actuelles sont toutes
   des ANNONCIATEURS ou du décor — une loupe dans un champ, un dégradé de fondu, un halo, le flash
   d'alarme, la coque du dock qui laisse passer les taps. Aucune n'intercepte un geste. Les nommer
   une par une serait une liste de bruit ; en revanche une NOUVELLE occurrence mérite une décision,
   parce que c'est par là qu'un voile bloquant entrerait. Le compte ne peut donc que DESCENDRE. */
/* v5.7 — 19 : `#blkReturn` (P1, la barre de retour au bloc courant). C'est une COQUE
   d'annonciateur, exactement comme `#dockSheet` et `#sessionDock` qui la précèdent : la coque
   couvre toute la largeur et ne doit rien intercepter, seul le bouton qu'elle porte est tapable
   (`.bkr{pointer-events:auto}`). Sans cela elle volerait les taps sur la colonne d'action tant
   qu'elle est à l'écran — c'est-à-dire précisément quand on défile pour lire. */
/* v5.14.3 : +1 — `#scanOv .sc-flash`, le flash vert de lecture de l'écran de scan (maquette
   03b). Annonciateur pur : une couche pleine qui s'allume 240 ms à la lecture d'un code et ne
   reçoit JAMAIS un tap — le cas exact que A68/4 autorise. */
/* 21 depuis v5.18.2 : le SOL du dock sous clavier (#homeDock::after, aplat opaque sous la
   barre d'accessoires iOS) est un annonciateur au sens strict d'A68/4 — il ne reçoit rien.
   22 depuis v5.18.3 : même statut pour le SOL de la zone sûre du haut (body.view-home::before,
   la bande de l'encoche — l'en-tête statique ne la couvre plus une fois défilé). */
/* 24 depuis v5.48.1 (A467) : `#gdVeil`, le voile de l'exercice guidé. C'est précisément le voile dont ce
   cliquet se méfie — et il est inerte À DESSEIN : l'auteur a voulu « estomper un peu » sans rien bloquer, le
   guide avance par le geste réel fait SOUS le voile. Il n'existe qu'en exercice guidé, jamais en session. */
const PE_MAX = 33   /* A1586 : + le passage du PDF qu'on vient de retrouver (.pdf-srcf), teinte pure qui s'efface — le texte sous elle se sélectionne ; A1487 : + le calque des annotations d'une page PDF (.pdf-ann), dessin pur — les gestes sont lus sur la page en dessous ; A1321 : + le fondu collant au bas de la feuille du quai (#dockSheet .ds-card::after), annonciateur pur — la pastille sous lui doit recevoir le toucher  ; A1342 : + la fenêtre qui SORT (.ai-modal.aim-out), voile en fondu pendant 200 ms qui laisse passer le toucher — c’est l’inverse d’un voile bloquant ; A1204 : + la Conduite en « Lecture seule » (.cdx.ro), un cadenas choisi par l’utilisateur et levé par le seul bouton de la tête — ce n’est pas un voile, l’écran ne bloque rien d’autre ; A794 : + la vidéo mesurée (.vid-cap), invisible et posée une seconde, qui ne doit jamais recevoir un toucher ; v5.26.0 (A331) : + l’anneau d’arrivée du quai (.sd-in::after), annonciateur pur ; A517 : + la coque de la barre d’onglets (ses deux îlots reçoivent le toucher) ; A776 : + la ligne de dépôt (.mdd-line), annonciateur pur — le fichier lâché doit passer au travers ; A785 : + le cadre du média sélectionné (.mdm), annonciateur — seule sa poignée reçoit le pointeur */;
const nPe = styles.map(sansCommentaires).join('\n').split(/pointer-events\s*:\s*none/).length - 1;
if (nPe > PE_MAX)
  fautes.push({ ou: `pointer-events:none × ${nPe}`, prop: `cliquet à ${PE_MAX} (A68/4)` });

/* Trois familles de faute, trois explications : un message qui ne désigne pas sa cause envoie
   chercher la panne du mauvais côté (leçon « Fichier illisible », v5.0.0). */
const fMep = fautes.filter(f => !/^écrit l'état|^cliquet/.test(f.prop));
const fAe  = fautes.filter(f => /^écrit l'état/.test(f.prop));
const fPe  = fautes.filter(f => /^cliquet/.test(f.prop));
if (fAe.length) {
  console.error(`✗ check-anim : ${fAe.length} gestionnaire(s) \`animationend\` qui ÉCRIVENT l'état.\n`);
  for (const f of fAe) console.error(`    ${f.ou} → ${f.prop}`);
  console.error('\n  A68, conditions 2 et 4 : l\'état est appliqué D\'ABORD, l\'animation le décore, et un');
  console.error('  second geste pendant l\'animation est honoré IMMÉDIATEMENT. Un `animationend` qui');
  console.error('  mute l\'état fait attendre l\'application — en crise, c\'est un geste perdu.');
  console.error('  `animationend` ne sert qu\'à NETTOYER : retirer une classe, un style, un hidden.');
}
if (fPe.length) {
  console.error(`✗ check-anim : ${fPe.length} dépassement du cliquet \`pointer-events:none\`.\n`);
  for (const f of fPe) console.error(`    ${f.ou} → ${f.prop}`);
  console.error('\n  A68, condition 4 : rien n\'est inerte au pointeur sauf un ANNONCIATEUR qui ne reçoit');
  console.error('  rien (halo, dégradé, flash, coque de dock). C\'est par là qu\'un voile bloquant');
  console.error('  entrerait. Si la nouvelle occurrence est bien un annonciateur, monter PE_MAX —');
  console.error('  c\'est une DÉCISION, et elle doit se voir dans un diff.');
}
if (fMep.length) {
  console.error('✗ check-anim : ' + fMep.length + ' animation(s) de propriété de MISE EN PAGE.\n');
  for (const f of fMep) console.error(`    ${f.ou} → ${f.prop}`);
  console.error('\n  Animer une propriété de mise en page force un layout PAR IMAGE pendant toute');
  console.error('  la durée de l\'animation (mesuré sur .tm-bar : 118 layouts/s, jusqu\'à 38 % d\'un');
  console.error('  cœur en pleine réanimation). Passer par `transform` / `opacity`, qui sont');
  console.error('  composées — cf. `.tm-bar` (scaleX) et `.t-life`. Si l\'animation est ponctuelle');
  console.error('  et ne peut pas se convertir sans risque, l\'ajouter à EXEMPT avec sa RAISON.');
}
if (fautes.length) process.exit(1);
console.log(`✓ check-anim : ${nTrans} transition(s), ${nKf} keyframes, ${nAe} animationend (aucun n'écrit d'état),`
  + ` ${nPe}/${PE_MAX} pointer-events:none — aucune animation de propriété de mise en page` +
  (EXEMPT.length ? ` (${EXEMPT.length} exemption documentée : ${EXEMPT.map(e => e.sel + '/' + e.prop).join(', ')}).` : '.'));
