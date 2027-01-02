#!/usr/bin/env node
/* check-lexique (A461) — le texte affiché dit « aide » et « protocole », jamais « fiche ».
   Le mot reste libre dans le code : on ne lit que la prose (déterminant, nombre, interpolation
   ou majuscule en tête de chaîne). Exempté : le prompt IA, qui décrit le JSON. */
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
{ const i = s.indexOf('const AI_PROMPT=`'), j = s.indexOf('`;', i);
  if (i < 0 || j < 0) { console.error('✗ check-lexique : AI_PROMPT introuvable — exemption périmée.'); process.exit(1); }
  s = s.slice(0, i) + blank(s.slice(i, j)) + s.slice(j); }

const DET = "la|une|cette|chaque|aucune|toute|toutes les|les|des|ces|vos|nos|mes|ses|leurs|de|en|sa|ma|ta|votre|notre"
  + "|nouvelle|nouvelles|même|autre|autres|par|sur|plusieurs|quelle|seule|d[’']|l[’']";
const RE = new RegExp(`(?:(?<=(?:^|[^\\p{L}])(?:${DET})\\s)|(?<=d[’']|\\}\\s|\\d\\s|[>'"\`]))(f|F)iches?(?![\\p{L}\\d_\\-])`, 'gu');

const lignes = s.split('\n'), src = orig.split('\n'), hits = [];
lignes.forEach((l, i) => {
  for (const m of l.matchAll(RE)) {
    const avant = l[m.index - 1] || '', apres = l.slice(m.index + m[0].length);
    // Après un guillemet, seule une PROSE compte : majuscule, ou un mot qui suit (« 'fiches' » est une clé).
    if (/['"`>]/.test(avant) && m[1] === 'f' && !/^\s\p{L}/u.test(apres)) continue;
    hits.push(`    index.html:${i + 1}  …${src[i].slice(Math.max(0, m.index - 40), m.index + 40).trim()}…`);
  }
});
/* A623 — « RÉFÉRENCE » AU SENS DU TYPE (signalé par l'auteur : « il reste des mentions “Références” ? on avait dit
   qu'on renommait tout “Protocole” »). A461 réserve « Références » à la BIBLIOGRAPHIE d'une aide ou d'un protocole ; le
   type se dit « protocole ». On refuse donc « référence » après un déterminant de désignation (une, la, cette, nouvelle,
   chaque, aucune, par, d’une…) et « aides et références ». Restent libres : « Références » (la section), « de
   référence », « Référence » seul (l'entrée « source citée » de la palette), « référence courte » (le code). */
const DET2 = "une|la|cette|chaque|aucune|nouvelle|par|toute|d[’']une";
const RE2 = new RegExp(`(?:(?<=(?:^|[^\\p{L}])(?:${DET2})\\s)|(?<=aides et\\s)|(?<=d[’']une\\s))[Rr]éférences?(?![\\p{L}])`, 'gu');
lignes.forEach((l, i) => {
  for (const m of l.matchAll(RE2))
    hits.push(`    index.html:${i + 1}  …${src[i].slice(Math.max(0, m.index - 40), m.index + 40).trim()}… (« référence » au sens du type)`);
});
/* A932 — LES MOTS QUE LA v6.4 A RETIRÉS NE REVIENNENT PAS (planches 5 et 18, validées par l'auteur). Chacun nommait
   une chose de deux façons, ou deux choses d'un seul mot : « Veille » est l'onglet des parutions, « repère » reste aux
   doses, l'éditeur dit ce que la lecture affiche, le lien porte le nom de la section où il mène, « challenge » est un
   anglicisme que personne ne dit au déchocage, « Ajusté » empruntait le signe d'une ouverture plein écran. */
const RETIRES = [
  [/Veille (?:coupée|active)/g, '« Garder l’écran allumé » · « Écran toujours allumé » / « L’écran peut s’éteindre »'],
  [/Repère posé/g, '« Heure notée »'],
  [/Condition d[’']entrée/g, '« Quand l’utiliser »'],
  [/[Dd]iagnostics? à éliminer/g, '« Diagnostics différentiels »'],
  [/lisez le challenge/g, '« lisez l’étape à voix haute »'],
  [/⤢ Ajusté/g, '« Largeur »'],
  /* A972-A974 (lot v6.5) */
  [/Cochez (?:les '|la restante)/g, '« n étapes restantes », un texte'],
  [/>Vérifier<\/button>`:''/g, '« Relire à voix haute » (le bouton du pied de bloc)'],
  [/>Terminer…</g, '« Terminer »'],
  /* A1474 (lot v6.55, audit 5 H14) : un objet, un nom, sans possessif */
  [/(?:Mes|Vos) collections/g, '« Collections »'],
  /* A1621 (lot v6.87) */
  [/(?<!À )Ne pas oublier/g, '« À ne pas oublier »'],
];
lignes.forEach((l, i) => {
  for (const [rx, mot] of RETIRES) for (const m of l.matchAll(rx))
    hits.push(`    index.html:${i + 1}  …${src[i].slice(Math.max(0, m.index - 30), m.index + 40).trim()}… (mot retiré : ${mot})`);
});
if (hits.length) {
  console.error(`✗ check-lexique : ${hits.length} « fiche », « référence » (le type) ou mot retiré dans du texte affiché :`);
  hits.forEach(h => console.error(h));
  console.error('  -> écrire « aide » (parcours à cocher), « protocole » (texte à lire), ou « données »');
  console.error('     quand le texte vise les deux (compte, synchro, stockage). Cf. A461.');
  process.exit(1);
}
console.log('✓ check-lexique : aucun « fiche » ni mot retiré dans le texte affiché (aide · protocole ; prompt IA exempté).');
