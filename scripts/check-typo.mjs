#!/usr/bin/env node
/* check-typo (audit design U12, A1291) — la typographie française du texte AFFICHÉ.
   1. L'apostrophe d'élision est courbe : « l’aide », jamais « l'aide » (plus de 1 300 courbes contre une
      centaine de droites avant la v6.46 ; un « ' » droit se lit comme une faute de frappe à côté).
   2. Un « ? » final est précédé d'une espace INSÉCABLE : avec une espace simple, « ? » part seul à la ligne
      sous le titre d'une feuille (« Terminer la session / ? » à 320 px et 130 %).
   3. (A1294) Les guillemets français tiennent leur contenu par une espace INSÉCABLE : « X » s'écrit «\u00a0X\u00a0»
      — avec une espace simple, « » part seul en fin ou en début de ligne. Même règle pour « ? », « ! », « ; » écrits
      seuls dans une chaîne de concaténation (`' ?'`, `' !'`, `' ;'`).
   4. (A1408, D11) LA VOIX DES MESSAGES : un `toast(`, un `confirmDlg(` ou un `announce(` parle du soignant, pas du
      logiciel. Mots refusés dans leur texte : « navigateur » (on dit « cet appareil »), « stockage saturé » (« Plus de
      place sur cet appareil »), « l’app » (« l’application »), « JSON », « schema.sql », « cloud ». Trois familles :
      la panne ou la perte garde « ⚠ » ; la consigne de saisie (un plafond, « au plus », « d’abord ») n'en porte aucun ;
      l'accusé est court. Au-delà de 16 mots, un message se raccourcit : leur nombre ne peut que baisser (cliquet
      `MSG_LONGS`, à abaisser quand on en raccourcit).
   On ne lit que la prose : feuille de style, commentaires, AI_PROMPT et AI_PROMPT_PROTO exemptés (ce sont des
   consignes à une IA, pas de l'interface). Le texte d'une chaîne JS délimitée par « ' » ne peut pas contenir
   d'apostrophe droite sans « \' » : les deux formes sont lues. */
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { dirname, join } from 'node:path';
const ROOT = join(dirname(fileURLToPath(import.meta.url)), '..');
const orig = readFileSync(join(ROOT, 'index.html'), 'utf8');
const blank = m => m.replace(/[^\n]/g, ' ');
let s = orig.replace(/<style[\s\S]*?<\/style>/g, blank)
  .replace(/<!--[\s\S]*?-->/g, blank)
  .replace(/\/\*[\s\S]*?\*\//g, blank)
  .replace(/(^|[^:'"`\\])\/\/[^\n]*/gm, (m, a) => a + blank(m.slice(a.length)));
for (const nom of ['AI_PROMPT', 'AI_PROMPT_PROTO']) {
  const i = s.indexOf(`const ${nom}=\``), j = s.indexOf('`;', i);
  if (i < 0 || j < 0) { console.error(`✗ check-typo : ${nom} introuvable — exemption périmée.`); process.exit(1); }
  s = s.slice(0, i) + blank(s.slice(i, j)) + s.slice(j);
}
const ELISION = /(?<![\p{L}\\$])(?:[lLdDnNcCsSjJmMtT]|[qQ]u|[jJ]usqu|[lL]orsqu|[pP]uisqu)\\?'(?=[\p{L}])/gu;
const QUESTION = /[\p{L}\d»)…] \?(?=[\s<"'`\\]|$)/gmu;   // « \ » : « ?\n » dans une chaîne (A1294)
const GUILLEMET = /« | »/gu;
const PONCT_SEULE = /(['"`]) [?!;]\1/gu;
const lignes = s.split('\n'), src = orig.split('\n'), hits = [];
lignes.forEach((l, i) => {
  for (const [re, quoi] of [[ELISION, 'apostrophe droite'], [QUESTION, 'espace simple avant « ? »'], [GUILLEMET, 'espace simple dans « »'], [PONCT_SEULE, 'espace simple avant « ? ! ; » concaténé']])
    for (const m of l.matchAll(re))
      hits.push(`    index.html:${i + 1}  ${quoi}  …${src[i].slice(Math.max(0, m.index - 36), m.index + 24).trim()}…`);
});
/* 4. La voix des messages (A1408). Les littéraux d'une ligne qui appelle toast/confirmDlg/announce, lus sur la
   source sans commentaires (`s`). Une chaîne sans lettres ou en bas-de-casse à tirets (une clé) est ignorée. */
const MSG_LONGS = 51;
const CALL = /\b(toast|confirmDlg|announce)\(/;
const LIT = /'((?:[^'\\\n]|\\.)*)'|`((?:[^`\\]|\\.)*?)`/g;
const BAN = /navigateur|[Ss]tockage saturé|\b[Ll]’app\b|\bJSON\b|schema\.sql|\bcloud\b/;
const CONSIGNE = /^⚠[\s\S]*(?:au plus|maximum|d’abord)/;
let longs = 0;
lignes.forEach((l, i) => {
  const m = l.match(CALL); if (!m) return;
  const lits = [...l.slice(m.index).matchAll(LIT)].map(x => x[1] ?? x[2]).filter(t => /\p{L}{3}/u.test(t) && !/^[a-z-]+$/.test(t));
  const txt = lits.join(' ');
  if (BAN.test(txt)) hits.push(`    index.html:${i + 1}  voix du logiciel dans un message  …${txt.slice(0, 80)}…`);
  if (CONSIGNE.test(txt.trim())) hits.push(`    index.html:${i + 1}  « ⚠ » sur une consigne de saisie  …${txt.slice(0, 80)}…`);
  if (txt.split(/\s+/).filter(w => /\p{L}/u.test(w)).length > 16) longs++;
});
if (longs > MSG_LONGS) hits.push(`    ${longs} messages de plus de 16 mots (cliquet : ${MSG_LONGS}) — raccourcissez le message neuf`);
else if (longs < MSG_LONGS) console.log(`△ check-typo : ${longs} messages longs, abaissez MSG_LONGS à ${longs}`);
if (hits.length) {
  console.error(`✗ check-typo : ${hits.length} écart(s) de typographie dans le texte affiché — « ’ » courbe, « ? », « ! », « ; » concaténés et l'intérieur de « » en espace insécable (\\u00a0) :`);
  console.error(hits.slice(0, 40).join('\n'));
  process.exit(1);
}
console.log('✓ check-typo : apostrophes courbes, « ? » et guillemets insécables dans tout le texte affiché ; messages à la voix du soignant');
