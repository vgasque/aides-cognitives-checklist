/* GARDE-FOU — AUCUN NOM D'ICÔNE FANTÔME (v5.0.0).

   POURQUOI. `uiIcon(nom)` retombe sur `${P[name]||''}` : un nom absent de la table ne lève RIEN,
   il rend un <svg> de la bonne taille et SANS AUCUN TRACÉ. Le résultat est un blanc parfaitement
   dimensionné à côté du libellé — invisible à la relecture, invisible à `check-classes` (la classe
   `.tic` est bien émise), invisible aux harnais (l'élément existe et se mesure). C'est ainsi que
   `user` a vécu dans la pastille de provenance : « 🕮 Partagée » portait son dessin, « Perso »
   portait 11 px de vide, et personne ne pouvait le voir autrement qu'à l'œil, sur l'écran de
   recherche d'un compte possédant au moins une bibliothèque partagée.

   ET C'EST LA LEÇON CONSTANTE DU DOSSIER : partout où une règle est restée DÉCLARATIVE, elle a
   fui — les paliers responsive avaient douze valeurs pour neuf déclarées, l'échelle d'espacement
   n'avait aucun garde-fou. Un contrôle ne rend pas le système pur, il l'empêche de dériver.

   DEUX SENS, comme `check-harnais` :
   (1) tout nom PASSÉ à `uiIcon`/`headerIcon` existe dans sa table — c'est le défaut vécu ;
   (2) toute entrée de table a un tracé NON VIDE — une clé qui vaudrait '' serait le même blanc,
       en pire, puisqu'elle aurait l'air d'exister.

   PORTÉE, ET CE QU'IL NE VOIT PAS. Seuls les noms écrits en TOUTES LETTRES sont vérifiables ;
   dix appels passent une variable (`uiIcon(l.ic)`, `uiIcon(x.ic)`…) et sortent par construction du
   champ d'un contrôle statique. Ce n'est pas une faiblesse à corriger par de l'astuce : les
   valeurs de ces variables sont, elles, des littéraux de tables voisines (`EMPTY_INTRO`, les
   entrées de menu), et un nom fautif y produirait le même blanc. Le contrôle couvre le chemin par
   lequel le défaut est arrivé, il ne prétend pas couvrir l'autre — le dire vaut mieux que de
   laisser croire à une couverture totale. */
import { readFileSync } from 'node:fs';
const html = readFileSync(new URL('../index.html', import.meta.url), 'utf8');

/* La table d'une fabrique d'icônes : de `const P={` qui suit sa déclaration jusqu'au `};` qui la
   ferme. On lit les CLÉS et leur valeur brute — une valeur vide est un défaut à part entière. */
function table(fn) {
  const i = html.indexOf(`function ${fn}(`);
  if (i < 0) return null;
  const a = html.indexOf('const P={', i);
  const b = html.indexOf('};', a);
  if (a < 0 || b < 0) return null;
  const corps = html.slice(a + 'const P={'.length, b);
  const cles = new Map();
  // `nom:` en début d'entrée, suivi soit d'un littéral, soit d'une CONSTANTE partagée.
  for (const m of corps.matchAll(/(?:^|,)\s*(?:\/\*[^]*?\*\/\s*|\/\/[^\n]*\n\s*)*'?([a-zA-Z0-9_-]+)'?\s*:\s*('(?:[^'\\]|\\.)*'|[A-Z_][A-Z0-9_]*)/g))
    cles.set(m[1], m[2]);
  return cles;
}

/* Le PREMIER argument d'un appel, quel qu'il soit (ternaire compris) : on avance en comptant les
   parenthèses jusqu'à la virgule de premier niveau, puis on en extrait les littéraux. Prendre
   naïvement toutes les chaînes de l'appel ferait entrer la taille et les options dans le compte. */
function nomsPasses(fn) {
  const out = [];
  const rx = new RegExp(`\\b${fn}\\(`, 'g');
  let m;
  while ((m = rx.exec(html))) {
    let i = m.index + m[0].length, p = 0, arg = '';
    for (; i < html.length; i++) {
      const c = html[i];
      if (c === '(') p++;
      else if (c === ')') { if (!p) break; p--; }
      else if (c === ',' && !p) break;
      arg += c;
    }
    /* ⚠ NE GARDER QUE LES LITTÉRAUX EN POSITION DE VALEUR. Le premier argument est souvent un
       ternaire dont la CONDITION compare à une chaîne — `relKindOf(id)==='p'?'book':'doc'` : le
       `'p'` n'est pas un nom d'icône, et le prendre pour tel produisait quatre faux positifs.
       On retire donc les opérandes de comparaison avant d'extraire. */
    const val = arg.replace(/[=!]==?\s*'(?:[^'\\]|\\.)*'/g, '');
    for (const s of val.matchAll(/'([a-zA-Z0-9_-]+)'/g)) out.push({ nom: s[1], ligne: html.slice(0, m.index).split('\n').length });
  }
  return out;
}

const fautes = [];
let verifies = 0, dynamiques = 0;
for (const fn of ['uiIcon', 'headerIcon', 'pic']) {
  const t = table(fn === 'pic' ? 'uiIcon' : fn);   // A1414 : `pic(nom)` est `uiIcon(nom)` posé dans le texte — même table
  if (!t) { fautes.push({ ligne: 0, msg: `table de ${fn}() introuvable — le contrôle ne mesure plus rien` }); continue; }
  if (fn === 'pic') { for (const { nom, ligne } of nomsPasses(fn)) { verifies++; if (!t.has(nom)) fautes.push({ ligne, msg: `pic('${nom}') — ce nom n'est PAS dans la table de uiIcon` }); } continue; }
  for (const [k, v] of t)
    if (v === "''" || v === '""') fautes.push({ ligne: 0, msg: `${fn}() : l'entrée « ${k} » a un tracé VIDE` });
  const passes = nomsPasses(fn);
  const appels = (html.match(new RegExp(`\\b${fn}\\(`, 'g')) || []).length;
  dynamiques += appels - new Set(passes.map(p => p.ligne)).size;
  for (const { nom, ligne } of passes) {
    verifies++;
    if (!t.has(nom)) fautes.push({ ligne, msg: `${fn}('${nom}') — ce nom n'est PAS dans la table : rendu = un <svg> vide, silencieusement` });
  }
}

if (fautes.length) {
  console.log(`\n✗ check-icons : ${fautes.length} nom(s) d'icône fantôme ou vide :`);
  fautes.forEach(f => console.log(`   ${f.ligne ? 'index.html:' + f.ligne + '  ' : ''}${f.msg}`));
  console.log('\n  Ajoutez le tracé à la table, ou corrigez le nom au point d’appel.');
  console.log('  Un nom absent ne lève aucune erreur : il rend un blanc à la bonne taille.\n');
  process.exit(1);
}

/* SENS 3 (assainissement v5.20.x) : toute ENTRÉE de table doit être citée hors de la table —
   trois en-têtes ont vécu en fantômes (dictionnaire + règles CSS + un commentaire, zéro émission).
   Le corpus de citation est donc index.html SANS commentaires, SANS la feuille de style (un
   sélecteur `.x` sur une classe jamais émise est une règle morte, pas un usage d'icône) et SANS
   les tables elles-mêmes ; plus tests.html (brut : le dépouilleur JS s'y étrangle sur une chaîne
   `accept="image/*"`, mesuré) et scripts/ dépouillés. Citation en chaîne = usage (jamais de faux
   rouge — un nom d'icône porté par une variable vit par le littéral de sa table voisine). */
const EXEMPT_TABLE = new Map([
  // nom -> raison (aucune à ce jour — une entrée consommée par un chemin invisible s'exempte ICI)
]);
{
  const { stripComments } = await import('./strip-comments.mjs');
  const { readdirSync } = await import('node:fs');
  let corpus = stripComments(html).replace(/<style>[\s\S]*?<\/style>/g, '<style></style>');
  // Les tables tombent du corpus : une clé ne se cite pas elle-même.
  for (const fn of ['uiIcon', 'headerIcon']) {
    const i = corpus.indexOf(`function ${fn}(`);
    if (i < 0) continue;
    const a = corpus.indexOf('const P={', i), b = corpus.indexOf('};', a);
    if (a >= 0 && b >= 0) corpus = corpus.slice(0, a) + corpus.slice(b);
  }
  corpus += readFileSync(new URL('../tests.html', import.meta.url), 'utf8');
  for (const f of readdirSync(new URL('../scripts/', import.meta.url)))
    if (f.endsWith('.mjs')) corpus += stripComments(readFileSync(new URL('../scripts/' + f, import.meta.url), 'utf8'));
  const fantomes = [];
  for (const fn of ['uiIcon', 'headerIcon']) {
    const t = table(fn);
    if (!t) continue;
    for (const k of t.keys())
      if (!EXEMPT_TABLE.has(k) && !new RegExp('(?<![\\w$-])' + k.replace(/[.*+?^${}()|[\]\\]/g, '\\$&') + '(?![\\w$-])').test(corpus))
        fantomes.push(`${fn}() : entrée « ${k} » citée NULLE PART hors de la table — tracé mort`);
  }
  if (fantomes.length) {
    console.log(`\n✗ check-icons : ${fantomes.length} entrée(s) de table jamais consommée(s) :`);
    fantomes.forEach(m => console.log('   ' + m));
    process.exit(1);
  }
}
/* SENS 4 (A1414, v6.48) — AUCUN PICTOGRAMME ÉCRIT EN CARACTÈRE. Vingt-deux pictogrammes vivaient en texte (◎ ⇣ ▤ ⇄ ⠿
   ＋ ▲ ● ★ ⏱ ◆ ≡ ▶ ↺ …) : aucun n'est dans les polices embarquées, six polices de repli les dessinaient, chacune à sa
   graisse et à sa taille — l'écran paraissait assemblé (constat T1 de l'audit v6.48). Chacun a désormais un tracé dans
   la table ; ce contrôle empêche le retour du caractère.
   (a) LISTE FERMÉE : ces points de code ne paraissent plus nulle part hors commentaire. Une ligne qui en a besoin COMME
       TEXTE (une regex qui reconnaît la puce d'un texte collé) le dit sur place : `picto-texte` dans son commentaire.
   (b) LA PLACE D'UN PICTOGRAMME : un `aria-hidden="true">X<`, un `ic:'X'`, un `g:'X'` ou un `content:"X"` fait d'un
       seul signe hors des polices (△ ⚠ ✓ ⌘ …) est un pictogramme en caractère, quel que soit le signe. Les touches
       de clavier (`<kbd>`, `⌘K`) sont du texte : elles portent `kbd`/`kc` sur la ligne, ou sont exemptées ici.
       Ce que (b) ne voit pas : un signe accolé à un mot (« △ À relire » dans une phrase) — c'est un MOT marqué de
       son registre, que l'auteur garde (A1414 § « ce qui reste du texte »). */
{
  const garde = s => s.replace(/[^\n]/g, ' ');
  const nu = html.replace(/\/\*[\s\S]*?\*\//g, garde).replace(/<!--[\s\S]*?-->/g, garde)
    .replace(/(^|[^:'"`\\])\/\/[^\n]*/g, (m, a) => a + garde(m.slice(a.length)));
  const brut = html.split('\n'), L = nu.split('\n');
  const BANNIS = [...'◎⇣▤⇄⇆⠿＋＃▸★⏱◆◇≡▶↺▲●○■▪✕▣↧⛶⏸⋯▾⌄⌃↗↵↩№'];
  const HORS_POLICE = /[\u2190-\u21FF\u2300-\u23FF\u2460-\u27BF\u2B00-\u2BFF\uFF01-\uFF0F\u00D7]/u;
  const DANS_POLICE = new Set([...'←↑→↓']);   // A1415 : ajoutés aux sous-ensembles embarqués
  const PLACES = [/aria-hidden="true">\s*([^<\s]{1,2})\s*</g, /\bic:\s*'([^']{1,2})'/g, /\bg:\s*'([^']{1,2})'/g, /content:\s*["']([^"']{1,3})["']/g, />\s*(×)\s*<\/button>/g];   // A1416 : la croix d'un bouton est le tracé `x`
  const vus = [];
  L.forEach((l, i) => {
    if (brut[i].includes('picto-texte')) return;
    for (const c of BANNIS) if (l.includes(c)) vus.push(`index.html:${i + 1}  « ${c} » — pictogramme écrit en caractère : uiIcon/pic (table), ou « + » pour un plus`);
    if (/<kbd|class="kc"/.test(l)) return;
    for (const r of PLACES) for (const m of l.matchAll(r))
      if ([...m[1]].some(c => HORS_POLICE.test(c) && !DANS_POLICE.has(c)) && !/^⌘/.test(m[1]))
        vus.push(`index.html:${i + 1}  « ${m[1].trim()} » à la place d'un pictogramme (${m[0].slice(0, 40)}) — un tracé de la table`);
  });
  if (vus.length) {
    console.log(`\n✗ check-icons : ${vus.length} pictogramme(s) écrit(s) en caractère (A1414) :`);
    vus.forEach(v => console.log('   ' + v));
    console.log('\n  Un caractère pictogramme sort d\'une police de repli : dessin, graisse et taille changent d\'un appareil à l\'autre.\n');
    process.exit(1);
  }
}
console.log(`✓ check-icons : ${verifies} nom(s) d’icône littéral(aux) vérifié(s), tous présents et tracés ;`
  + ` entrées de table toutes citées (appels à nom calculé : hors portée d’un contrôle statique).`);
