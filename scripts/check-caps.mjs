#!/usr/bin/env node
/* check-caps (audit design U1, A1291) — les capitales espacées ne sont pas une manière d'écrire un intertitre.
   A516 et A531 : un intertitre de groupe s'écrit en phrase (13,5 · 600 · --ink-2) ; restent en capitales, à dessein,
   les MOTS D'ÉTAT (registre ECAM, A345), l'eyebrow d'un en-tête, la Page (document imprimé), la rubrique `###` (A828)
   et les surfaces du cockpit de session. La dérive venait de lots qui recopiaient un intertitre ancien — 45 dessins de
   capitales relevés à la v6.45.1, dont une trentaine d'intertitres. Ce garde-fou n'admet `text-transform:uppercase`
   que sous un sélecteur de la liste ci-dessous, chacun avec sa raison. Un nouvel usage s'y ajoute EN LE NOMMANT : s'il
   n'est pas un mot d'état, c'est un intertitre, et il s'écrit en phrase. */
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { dirname, join } from 'node:path';
const ROOT = join(dirname(fileURLToPath(import.meta.url)), '..');
const html = readFileSync(join(ROOT, 'index.html'), 'utf8');
const css = html.slice(html.indexOf('<style>'), html.indexOf('</style>')).replace(/\/\*[\s\S]*?\*\//g, m => m.replace(/[^\n]/g, ' '));

const ADMIS = {
  // eyebrow d'un en-tête (A531)
  '.pg-eye': 'eyebrow', '.brand-sur': 'eyebrow de session', '#brandSub': 'eyebrow', '#joinScreen .join-eye': 'eyebrow',
  '.coll-k': 'eyebrow d’une collection',
  '.ctg-eye': 'eyebrow d’une bibliothèque (A1294 : le dessin de `.pg-eye`)',
  // mots d'état (A345, A531)
  '#crisisBand .cb-tag': 'état', '.fs-i .fs-mk': 'état', '.pf-tg>.pf-here': '« Ici »', '.stp-mk': 'Critique · Vigilance',
  'ol.steps li .stp-mks .stp-mk': 'Critique · Vigilance', '.pb-nm': 'état', '.pb-stt': 'état', '.cx-tag': 'état',
  '.tmcard.due .tm-main': 'Échu', '.ov-cur': '« En cours »', '.pk-tag': 'état', '.ov-curn.dec': 'état',
  '.blk-loop': 'état', '.sst-rg': 'importance (Critique, Vigilance)', '.vstp .v-tag': 'état', '.rev-panel>summary b': 'À revérifier',
  '.alert-toast .at-k': 'état d’alerte', '.ls-info .ls-k': 'état', '.ia-grade': 'grade d’une parution', '.gst-tag': 'état',
  '.tm-reset .tmr-hint': 'état', '.v-hint': 'mode « Vérification »', '.sh-p .r': 'rôle', '.auth-confirm': 'code',
  '.join-code': 'code de session', '.vl-src': 'surtitre de source (A948)', '.ed-grab .eg-h': '« en déplacement »',
  ':is(.blk,.li,.tmr,.mdb).grabbed::before': '« en déplacement »', '.tk-annex .tk-from': 'origine d’une heure',
  // cockpit de session (capsule, quai, Conduite) — registre ECAM
  '.ds-head': 'cockpit', '#cbTimers .seg-l': 'capsule', '.tmm-l': 'minuteur de la capsule', '.cd-dur small': 'Conduite',
  ':is(.rt-dock.cd,.cdv) .tmcard.tm-big>.tm-cyc': 'Conduite', ':is(.rt-dock.cd,.cdv) .gst-n': 'Conduite', '.cfz-sec': 'Frise',
  '.pp-ctrl-l': 'cockpit', '.sl-os': 'système d’un appareil',
  // la Page et le compte-rendu (document imprimé, A531)
  '.sv-csur': 'Page', '.sv-dh': 'Page', '.sv-t': 'Page', '.sv-here': 'Page', '.sv-fin': 'Page', '.sv-opt .to': 'Page',
  '.sv-sh2 .si': 'Page', '.sv-end': 'Page', '.report-preview h2': 'compte-rendu', '.report-preview .bd-k': 'compte-rendu',
  '.pf-bsi': 'parcours imprimé',
  // texte rédigé (A828) et ses composants
  '.md-h3': '### (A828)', '.md-doc .mdb-hlw.ta-h3 :is(.mdb-ta,.md-hl)': '### (A828)', '.md-call .mc-k': 'type d’encadré',
  '.md-tbl thead th': 'en-tête de tableau', '.cm-hue span': 'teinte', '.src-l': 'nature d’une source',
};
const hits = [];
for (const m of css.matchAll(/([^{}]+)\{([^{}]*text-transform:\s*uppercase[^{}]*)\}/g)) {
  const sel = m[1].trim().replace(/\s+/g, ' ');
  const sels = sel.split(/,(?![^()]*\))/).map(x => x.trim());
  if (ADMIS[sel] || sels.every(x => ADMIS[x])) continue;
  const ligne = html.slice(0, html.indexOf('<style>') + m.index + m[0].indexOf(m[1].trimStart())).split('\n').length;
  hits.push(`    index.html:${ligne}  ${sel}`);
}
if (hits.length) {
  console.error(`✗ check-caps : ${hits.length} règle(s) en capitales hors des mots d'état, eyebrows, Page et cockpit (A531) — un intertitre s'écrit en phrase, 13,5 · 600 · --ink-2 :`);
  console.error(hits.join('\n'));
  process.exit(1);
}
console.log(`✓ check-caps : capitales réservées à ${Object.keys(ADMIS).length} sélecteurs nommés (mots d'état, eyebrows, Page, cockpit)`);
