#!/usr/bin/env node
/* RÉFÉRENCES VISUELLES DU CONTRAT DE DESIGN (v6.48, A1455).
 *
 * Des captures PIXEL de quelques écrans témoins, dans les deux thèmes, prises sur l'app réelle et comparées au pixel.
 * Elles sont liées au contrat (`design/contrat.mjs`) par son EMPREINTE : `design/references/manifeste.json` porte
 * l'empreinte du contrat au moment de la capture, et `scripts/check-contrat.mjs` (dans `npm run check`) échoue si le
 * contrat a changé depuis — une modification du contrat exige de régénérer les références, c'est-à-dire de REGARDER ce
 * qu'elle change.
 *
 *   node design/reference.mjs --maj        capture et (ré)écrit les références + le manifeste
 *   node design/reference.mjs              compare l'app aux références (échec si un pixel diffère de plus de ECART sur un canal)
 *   node design/reference.mjs --dans <dir> capture dans <dir> sans toucher aux références (comparaison avant/après)
 *   node design/reference.mjs --diff <a> <b>  compare deux dossiers de captures
 *
 * Aucune dépendance ajoutée : Playwright (dépendance de DÉVELOPPEMENT, déjà là) capture ; la comparaison se fait dans un
 * canevas du navigateur (décodage PNG par le moteur), pas par une bibliothèque de diff.
 * ⚠ Les pixels dépendent du moteur, des polices du système de repli et de l'anticrénelage : une référence n'est
 * comparable qu'à une capture prise sur LA MÊME MACHINE (même moteur, même révision). C'est pourquoi la comparaison au
 * pixel n'est pas dans `npm run check` (qui ne tient que le lien d'empreinte) : elle se joue avant/après une
 * modification, sur un même poste. Mouvement réduit, aucun réseau, capture reprise jusqu’à deux images identiques de suite : deux passes donnent les mêmes octets (vérifié). L’horloge n’est PAS figée (`page.clock` bloque l’amorçage) : les écrans de session sont pris dans la même seconde que leur départ. */
import { mkdirSync, writeFileSync, readFileSync, readdirSync, existsSync } from 'node:fs';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import { serveApp, moteur, amorce, ouvrirFiche, demarrerSession, calme, NOM_MOTEUR } from '../scripts/harness.mjs';
import { empreinteContrat } from './contrat-lib.mjs';

const ICI = dirname(fileURLToPath(import.meta.url));
const REF = join(ICI, 'references');
const argv = process.argv.slice(2);
const SEUIL = 0;   // pixels différents admis par écran : zéro — le contrat promet « identique au pixel »
/* Écart admis par canal (0-255) : le lissage d'un coin arrondi varie de ±1 d'un lancement à l'autre (mesuré : 10 pixels
   du coin d'une carte de « Moi », un lancement sur deux, écart 1). Au-delà de 2, c'est un pixel différent. Un
   changement de valeur plus fin que 2 n'échappe pas pour autant : il change le contrat, donc son empreinte (point 8 de
   check-contrat). */
const ECART = 2;

/* Les écrans témoins. Peu, mais chacun porte une matière différente : ambiance et cartes (accueil), lecture d'une aide,
   matière système et registres (session), rangées groupées (Moi), et le bureau. */
/* A1479 · Comparer le rendu effectif des familles, même si une règle locale a
   pris le dessus sur celle que vérifie check-composants. */
async function verifierStyle(page, e) {
  const erreurs = await page.evaluate(temoin => {
    const erreurs = [];
    const rayon = getComputedStyle(document.documentElement).getPropertyValue('--r-1').trim();
    const afficher = el => el.getClientRects().length && getComputedStyle(el).visibility === 'visible';
    if (temoin && ![...document.querySelectorAll(temoin)].some(afficher)) erreurs.push(temoin + ' absent');
    const controler = (selecteur, attendu) => {
      for (const el of document.querySelectorAll(selecteur)) {
        if (!afficher(el)) continue;
        const css = getComputedStyle(el);
        for (const [k,v] of Object.entries(attendu)) if (css[k] !== v)
          erreurs.push((el.id || el.className) + ' · ' + k + ' = ' + css[k] + ' au lieu de ' + v);
      }
    };
    controler('.bar .hdr-back,.bar .hdr-more,.bar .hdr-pl,.pg-top .pg-btn,.pg-top .sel-tog,.pg-ib',
      {borderRadius:rayon,boxShadow:'none',backgroundColor:'rgba(0, 0, 0, 0)'});
    controler('.acct-card.acct-list,.ctg-book,.esl-grp,.eso-grp:not(.eso-rev),.ref-main .md-body,.ed-palette .ep-row,.vi-card',
      {borderRadius:'0px',boxShadow:'none',borderLeftWidth:'0px'});
    controler('#homeDock #q,.ctg-f,.mdb-chip,.ai-card .dlg-actions .btn', {borderRadius:rayon});
    controler('.hv-page .sv-lieu .seg-pill', {height:'3px',borderRadius:'0px'});
    return [...new Set(erreurs)];
  }, e.temoin);
  if (erreurs.length) throw new Error(e.nom + ' — ' + erreurs.join(', '));
}

const ECRANS = [
  { nom: 'accueil-tel', w: 390, h: 844, mobile: true, aller: async () => {} },
  { nom: 'aide-tel', w: 390, h: 844, mobile: true, aller: async p => { await ouvrirFiche(p, /Arrêt cardiaque/); } },
  { nom: 'session-tel', w: 390, h: 844, mobile: true, aller: async p => { await ouvrirFiche(p, /Arrêt cardiaque/); await demarrerSession(p); } },
  { nom: 'moi-tel', w: 390, h: 844, mobile: true, aller: async p => { await p.evaluate(() => document.querySelector('.tb-tab[data-tab="me"]').click()); } },
  ...[
    ['bibliotheque', '.ctg-f', () => { setHomeTab('biblio'); }],
    ['suivi', '.sv-lieu .seg-btn.on', () => { setHomeTab('todo'); }],
    ['sessions', '#sessJoin', () => { setHomeTab('sessions'); }],
    ['protocole', '.ref-main .md-body', () => {
      protocols.push(migrateProtocol({...blankProtocol(),id:'ptest',title:'Protocole de transfert',
        body:'# Préparation\n\n- Vérifier les documents\n- Confirmer la destination\n\n## Transport\n\nInformation de l’équipe.'}));
      openProtocolRead('ptest');
    }],
    ['edition', '.eso-grp', async () => { await openEdit(fiches[0].id); }],
    ['ajout', '#edAddModal .ep-row', async () => { await openEdit(fiches[0].id);edAddOpen(state.draft); }],
    ['reglages', '#iaSetModal .vi-card', () => { iaSetOpen('root'); }],
    ['tache', '#suiviEdModal .mdb-chip', () => { suiviEdOpen({ent:fiches[0].id,k:'task'}); }],
  ].map(([nom,temoin,ouvrir])=>({nom:nom+'-tel',temoin,w:390,h:844,mobile:true,aller:p=>p.evaluate(ouvrir)})),
  { nom: 'accueil-bureau', w: 1440, h: 900, aller: async () => {} },
  { nom: 'session-bureau', w: 1440, h: 900, aller: async p => { await ouvrirFiche(p, /Anaphyla/); await demarrerSession(p); } },
];
const THEMES = ['light', 'dark'];

async function capturer(dossier) {
  mkdirSync(dossier, { recursive: true });
  const { port, srv } = await serveApp();
  const br = await moteur().launch();
  const noms = [];
  try {
    for (const e of ECRANS) for (const th of THEMES) {
      const ctx = await br.newContext({ viewport: { width: e.w, height: e.h }, deviceScaleFactor: 1, hasTouch: !!e.mobile,
        isMobile: !!e.mobile, reducedMotion: 'reduce', colorScheme: th, locale: 'fr-FR', timezoneId: 'Europe/Paris' });
      const page = await ctx.newPage();
      await page.addInitScript(t => { try { localStorage.setItem('ac-theme', t); } catch (x) {} }, th);
      await page.route(u => !/^https?:\/\/(127\.0\.0\.1|localhost)/.test(String(u)), r => r.abort());
      await page.goto(`http://127.0.0.1:${port}/index.html`);
      await amorce(page);
      // Même instant de départ pour les compteurs des quatre captures de session.
      if (e.nom.startsWith("session-")) await page.clock.setFixedTime(new Date("2026-12-19T10:00:00Z"));
      await e.aller(page);
      await page.evaluate(() => { document.activeElement && document.activeElement.blur && document.activeElement.blur(); });
      await calme(page, 1200);
      await page.evaluate(() => document.fonts && document.fonts.ready);
      await verifierStyle(page,e);
      const nom = `${e.nom}-${th === 'light' ? 'clair' : 'sombre'}.png`;
      /* Stabilité : on reprend jusqu'à deux captures identiques de suite (une transition, une ligne qui arrive). */
      let png = await page.screenshot({ animations: 'disabled', caret: 'hide' });
      for (let k = 0; k < 8; k++) {
        await calme(page, 400);
        const b = await page.screenshot({ animations: 'disabled', caret: 'hide' });
        if (b.equals(png)) break;
        png = b;
      }
      writeFileSync(join(dossier, nom), png);
      noms.push(nom);
      await ctx.close();
    }
  } finally { await br.close(); srv.close(); }
  return noms;
}

/* Comparer deux PNG dans un canevas : le moteur décode, on compte les pixels qui diffèrent. */
async function comparer(a, b) {
  const br = await moteur().launch();
  const page = await br.newPage();
  const res = [];
  try {
    const noms = readdirSync(a).filter(n => n.endsWith('.png')).sort();
    for (const n of noms) {
      if (!existsSync(join(b, n))) { res.push({ n, diff: -1 }); continue; }
      const da = 'data:image/png;base64,' + readFileSync(join(a, n)).toString('base64');
      const db = 'data:image/png;base64,' + readFileSync(join(b, n)).toString('base64');
      const r = await page.evaluate(async ([x, y, E]) => {
        const lit = s => new Promise((ok, ko) => { const i = new Image(); i.onload = () => ok(i); i.onerror = ko; i.src = s; });
        const [ia, ib] = await Promise.all([lit(x), lit(y)]);
        if (ia.width !== ib.width || ia.height !== ib.height) return { diff: ia.width * ia.height, taille: true };
        const px = i => { const c = document.createElement('canvas'); c.width = i.width; c.height = i.height;
          const g = c.getContext('2d'); g.drawImage(i, 0, 0); return g.getImageData(0, 0, i.width, i.height).data; };
        const pa = px(ia), pb = px(ib); let d = 0, x0 = 1e9, y0 = 1e9, x1 = -1, y1 = -1;
        for (let k = 0; k < pa.length; k += 4) if (Math.abs(pa[k] - pb[k]) > E || Math.abs(pa[k + 1] - pb[k + 1]) > E || Math.abs(pa[k + 2] - pb[k + 2]) > E || Math.abs(pa[k + 3] - pb[k + 3]) > E) {
          d++; const p = k / 4, xx = p % ia.width, yy = (p / ia.width) | 0;
          x0 = Math.min(x0, xx); y0 = Math.min(y0, yy); x1 = Math.max(x1, xx); y1 = Math.max(y1, yy); }
        return { diff: d, boite: d ? [x0, y0, x1, y1] : null };
      }, [da, db, ECART]);
      res.push({ n, ...r });
    }
  } finally { await br.close(); }
  return res;
}

const rapport = res => {
  let ko = 0;
  for (const r of res) {
    if (r.diff === -1) { ko++; console.error(`  ✗ ${r.n} : capture absente`); continue; }
    if (r.diff > SEUIL) { ko++; console.error(`  ✗ ${r.n} : ${r.diff} pixel(s) différent(s)${r.taille ? ' (taille)' : ''}${r.boite ? ' dans ' + r.boite.join(',') : ''}`); }
    else console.log(`  ✓ ${r.n} : identique`);
  }
  return ko;
};

if (argv[0] === '--diff') {
  const ko = rapport(await comparer(argv[1], argv[2]));
  process.exit(ko ? 1 : 0);
} else if (argv[0] === '--dans') {
  const n = await capturer(argv[1]);
  console.log(`✓ ${n.length} capture(s) dans ${argv[1]} (${NOM_MOTEUR})`);
} else if (argv[0] === '--maj') {
  const n = await capturer(REF);
  writeFileSync(join(REF, 'manifeste.json'), JSON.stringify({ contrat: empreinteContrat(), moteur: NOM_MOTEUR, captures: n.sort() }, null, 2) + '\n');
  console.log(`✓ ${n.length} référence(s) écrites dans design/references/ (${NOM_MOTEUR}) ; manifeste lié au contrat ${empreinteContrat()}`);
} else {
  const tmp = join(ICI, '..', '.ref-courante');
  await capturer(tmp);
  console.log('Comparaison aux références (design/references/) :');
  const ko = rapport(await comparer(REF, tmp));
  if (ko) { console.error(`✗ ${ko} écran(s) diffèrent. Si le changement est voulu : node design/reference.mjs --maj (et relire les images).`); process.exit(1); }
  console.log('✓ références identiques au pixel.');
}
