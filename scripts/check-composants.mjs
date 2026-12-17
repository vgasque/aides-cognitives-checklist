#!/usr/bin/env node
/* GARDE-FOU — UN COMPOSANT EST DESSINÉ UNE FOIS, ET IL A SES ÉTATS (v6.48, A1452 b-c, A1453).
   Lit `design/contrat.mjs` (COMPOSANTS) :
     1. la RÈGLE MAÎTRESSE de chaque composant (son sélecteur exact) porte la matière que le contrat lui donne — fond,
        bord, rayon, ombre —, en rôles ; comparée valeur résolue à valeur résolue (un `14px` là où le contrat dit
        `var(--r-4)` passe ici : le rendu est le même ; c'est `check-contrat` qui compte les rayons écrits en chiffres) ;
     2. une MATIÈRE RECOPIÉE : une règle hors de la maîtresse qui redéclare toute la matière d'un composant (mêmes
        valeurs résolues) est un second dessin du même objet. Compté par composant, CLIQUET (`design/cliquets.json`) :
        le compte ne peut que descendre — la sortie est d'ajouter le sélecteur à la règle maîtresse (ou de lui donner
        la classe du composant), pas de recopier ;
     3. un composant INTERACTIF a ses trois états : survol (`:hover`), appui (`:active`), focus (`:focus-visible` ou
        `:focus`) — cherchés dans toute règle dont un sélecteur nomme une de ses classes ;
     4. une règle qui pose `cursor:pointer` sur une classe qui n'a AUCUN `:hover` nulle part : compté, CLIQUET. Ce que
        la lecture statique ne voit pas (survol hérité d'un parent, classe posée par le script) relève du survol RÉEL,
        mesuré par `audit-survol` (A914) — ce contrôle-ci empêche seulement la dette de grandir.
   `--maj` : repose les cliquets sur le niveau atteint quand il a BAISSÉ. */
import { readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { RACINE, COMPOSANTS, lireIndex, cssDe, regles, decl, resoudre, norm, fendre, projection } from '../design/contrat-lib.mjs';

const html = lireIndex();
const { css, debut } = cssDe(html);
const ligne = i => html.slice(0, debut + i).split('\n').length;
const R = regles(css);
const { clair } = projection();
const res = v => norm(resoudre(resoudre(v, clair), clair));
const CLIQ = join(RACINE, 'design', 'cliquets.json');
const cliq = JSON.parse(readFileSync(CLIQ, 'utf8'));
const maj = process.argv.includes('--maj');
const fautes = [];
let baisse = false;
/* Les états manquants CONNUS à l'entrée en vigueur (dette nommée, cliquet) : un manque neuf est rouge, un manque
   réglé sort de la liste au prochain --maj. */
const dette = new Set(cliq.etatsManquants || []);

for (const [nom, c] of Object.entries(COMPOSANTS)) {
  const props = Object.entries(c.matiere || {});
  /* 1. la règle maîtresse */
  if (c.maitre) {
    const m = R.filter(r => r.sel === c.maitre);
    if (!m.length) fautes.push(`${nom} : règle maîtresse « ${c.maitre} » introuvable — le contrat et la feuille ont divergé`);
    else for (const [p, v] of props) {
      const vu = m.map(r => decl(r.corps, p)).filter(Boolean).pop();
      if (!vu) fautes.push(`${nom} : la règle maîtresse ${c.maitre} (index.html:${ligne(m[0].at)}) ne déclare pas ${p} (contrat : ${v})`);
      else if (res(vu) !== res(v)) fautes.push(`${nom} : ${c.maitre} déclare ${p}:${vu} (index.html:${ligne(m[0].at)}), le contrat dit ${v}`);
    }
  }
  /* 2. la matière recopiée */
  /* (une matière qui ne dessine rien — fond et bord nuls, la rangée de menu — n'a pas de copie qui compte : ce serait
     compter les remises à zéro de bouton) */
  const dessine = props.some(([p, v]) => /^(background|border)$/.test(p) && !/^(none|0|transparent)$/.test(v));
  if (props.length >= 3 && dessine) {
    const copies = R.filter(r => r.sel !== c.maitre && !/^(from|to|\d)/.test(r.sel) && props.every(([p, v]) => { const x = decl(r.corps, p); return x && res(x) === res(v); }));
    const max = (cliq.matiereRecopiee || {})[nom];
    if (max === undefined || copies.length > max) {
      fautes.push(`${nom} : ${copies.length} règle(s) recopient sa matière hors de sa règle maîtresse (cliquet : ${max ?? 'absent'}) — ajouter le sélecteur à la règle maîtresse plutôt que recopier :`);
      copies.slice(-6).forEach(r => fautes.push(`      index.html:${ligne(r.at)}  ${r.sel.slice(0, 90)}`));
    } else if (copies.length < max && maj) { cliq.matiereRecopiee[nom] = copies.length; baisse = true; }
  }
  /* 3. les états */
  /* `:is(.a,.b):hover` en tête de sélecteur vaut `.a:hover` et `.b:hover` : la forme groupée de la feuille (A914). */
  function deplier(s) {
    s = s.trim();
    if (!s.startsWith(':is(')) return [s];
    let d = 0, k = 3;
    for (; k < s.length; k++) { if (s[k] === '(') d++; else if (s[k] === ')' && !--d) break; }
    return fendre(s.slice(4, k)).map(x => x.trim() + s.slice(k + 1));
  }
  if (c.interactif) {
    const sels = R.flatMap(r => fendre(r.sel));
    for (const cl of c.classes) {
      const rx = new RegExp('\\.' + cl.replace(/[-]/g, '\\-') + '(?![\\w-])');
      /* L'état du composant LUI-MÊME : un sélecteur fait de la seule classe et de pseudo-classes (`.btn:hover`,
         `.btn:not(:disabled):active`), pas un état de variante (`.btn.primary:hover`) ni prêté par un contexte (`.lv-act .btn:hover`) — retirer le survol maître doit faire rougir, même si dix contextes
         en redessinent un. */
      const de = sels.flatMap(deplier).filter(s => s.trim().replace(/::?[\w-]+(\((?:[^()]|\([^()]*\))*\))?/g, '') === '.' + cl);
      const a = { survol: de.some(s => /:hover/.test(s)), appui: de.some(s => /:active/.test(s)), focus: de.some(s => /:focus(-visible)?\b/.test(s)) };
      for (const e of c.etats) {
        const k = `${nom}:.${cl}:${e}`;
        if (a[e]) { if (dette.has(k)) { dette.delete(k); baisse = maj || baisse; if (!maj) console.log(`  △ ${k} est réglé : npm run … check-composants -- --maj le retire de la dette`); } continue; }
        if (!dette.has(k)) fautes.push(`${nom} : la classe .${cl} n'a pas d'état « ${e} » (${{ survol: ':hover', appui: ':active', focus: ':focus-visible' }[e]}) — un contrôle répond (A914, A1220)`);
      }
    }
  }
}

/* 4. cursor:pointer sans aucun survol */
{
  const avecSurvol = new Set();
  for (const r of R) for (const s of fendre(r.sel)) if (/:hover/.test(s)) for (const m of s.matchAll(/\.([\w-]+)/g)) avecSurvol.add(m[1]);
  const sans = new Set();
  for (const r of R) if (/cursor\s*:\s*pointer/.test(r.corps)) for (const s of fendre(r.sel)) {
    const sujet = s.split(/[ >+~]+/).pop().replace(/::?[\w-]+(\([^)]*\))?/g, '');
    const cls = [...sujet.matchAll(/\.([\w-]+)/g)].map(m => m[1]);
    if (cls.length && !cls.some(x => avecSurvol.has(x))) sans.add(cls.join('.'));
  }
  const n = sans.size, max = cliq.pointerSansSurvol;
  if (n > max) { fautes.push(`${n} classe(s) cliquables (cursor:pointer) sans aucun :hover (cliquet : ${max}) — un contrôle répond au survol (A914) :`);
    [...sans].slice(-12).forEach(x => fautes.push('      .' + x)); }
  else if (n < max && maj) { cliq.pointerSansSurvol = n; baisse = true; }
  if (process.argv.includes('--liste')) console.log([...sans].sort().map(x => '  .' + x).join('\n'));
  var nPointer = n;
}

if (baisse && maj) cliq.etatsManquants = [...dette].sort();
if (baisse) { writeFileSync(CLIQ, JSON.stringify(cliq, null, 2) + '\n'); console.log('  cliquets reposés sur le niveau atteint'); }
if (fautes.length) {
  console.error(`✗ check-composants : ${fautes.filter(f => !f.startsWith('      ')).length} écart(s) aux composants du contrat :`);
  fautes.slice(0, 60).forEach(f => console.error('    ' + f));
  process.exit(1);
}
const rec = Object.entries(cliq.matiereRecopiee || {}).map(([k, v]) => `${k} ${v}`).join(', ');
console.log(`✓ check-composants : ${Object.keys(COMPOSANTS).length} composants à leur règle maîtresse, états présents ; matières recopiées (cliquet) : ${rec} ; cliquables sans survol : ${nPointer}/${cliq.pointerSansSurvol}.`);
