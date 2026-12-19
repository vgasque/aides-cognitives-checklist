#!/usr/bin/env node
/* LE BANC DE NON-RÉGRESSION VISUELLE (v6.49, A1465).
 *
 * `design/reference.mjs` tient douze captures liées au contrat ; elles ne voient ni les fenêtres, ni les éditeurs, ni la
 * Conduite, ni les tailles extrêmes. Le banc est son grand frère JETABLE : il photographie, sur la machine courante,
 * une soixantaine de surfaces (les lieux, la lecture, les deux éditeurs, la session et la Conduite, et chaque fenêtre
 * ouverte par son point d'entrée) à quatre tailles et deux thèmes, puis compare deux séries au pixel. Rien n'est
 * gardé dans le dépôt : on photographie AVANT une modification, on photographie APRÈS, on compare.
 *
 *   node design/banc.mjs --dans <dossier> [--tailles t320,t390,tab,bur] [--themes light,dark] [--seul <motif>]
 *   node design/banc.mjs --diff <avant> <apres>          liste les captures qui diffèrent (écart > 2 sur un canal)
 *
 * Un lot qui ne doit RIEN changer (une fondation) se prouve par un --diff vide ; un lot qui touche une famille se lit
 * par la LISTE des captures qui bougent : une surface hors de la famille visée qui bouge est une régression.
 * Mouvement réduit, aucun réseau, horloges masquées (magenta), chaque capture reprise jusqu'à deux images identiques de suite.
 * Une taille × un thème = un processus ; ils tournent en parallèle (AC_JOBS, 8 au plus). */
import { mkdirSync, writeFileSync, readFileSync, readdirSync, existsSync } from 'node:fs';
import { join } from 'node:path';
import { fork } from 'node:child_process';
import { fileURLToPath } from 'node:url';
import { cpus } from 'node:os';
import { serveApp, moteur, amorce, demarrerSession, ouvrirBloc, calme } from '../scripts/harness.mjs';

const argv = process.argv.slice(2);
const arg = k => { const i = argv.indexOf(k); return i >= 0 ? argv[i + 1] : null; };
const ECART = 2;

/* Les tailles : la plus étroite (320 px à 130 %, le pire cas de la règle 10), le téléphone, la tablette debout, le bureau. */
const TAILLES = {
  t320: { w: 320, h: 568, zoom: 130, mobile: true },
  t390: { w: 390, h: 844, mobile: true },
  tab: { w: 820, h: 1180, mobile: true },
  bur: { w: 1440, h: 900 },
};

/* Les surfaces : un nom, un point de départ, un geste. Le geste passe par le VRAI point d'entrée (règle des harnais). */
const accueil = p => p.evaluate(() => { state.view = 'library'; setHomeTab('aides'); render(); });
const lieu = t => p => p.evaluate(t => { state.view = 'library'; setHomeTab(t); render(); }, t);
const moi = k => async p => { await lieu('me')(p); if (k) await p.evaluate(k => meGo(k), k); };
const lire = async p => { await p.evaluate(() => openRead(fiches.find(f => /Arrêt cardiaque/.test(f.title)).id)); await p.waitForFunction(() => document.body.classList.contains('view-read')); };
const protocole = edition => p => p.evaluate(edition => {
  const x = migrateProtocol({ ...blankProtocol(), id: 'ptest', title: 'Protocole de transfert',
    body: '# Préparation\n\n- Vérifier les documents\n- Confirmer la destination\n\n## Transport\n\nInformation de l’équipe.' });
  protocols.push(x);
  return edition ? openProtocolEdit(x.id) : openProtocolRead(x.id);
}, edition);
const proto = protocole(false);
const editer = p => p.evaluate(() => openEdit(fiches.find(f => /Arrêt/.test(f.title)).id));
const editerP = protocole(true);
const session = async p => { await lire(p); await demarrerSession(p); };
const fen = (depart, geste) => async p => { await depart(p); await calme(p, 600); await p.evaluate(`(${geste.toString()})(); void 0`); };
// A1479. Une capture de la page sous-jacente ne valide pas la fenêtre demandée.
const TEMOINS = {
  protocole: '.view-pread .ref-main .md-body', 'editeur-proto': '.view-pedit .md-ed',
  'moi-biblios': '#acctLibs', 'f-nouvelle-biblio': '#newLibModal',
  'f-suivi-note': '#suiviEdModal #svBody', 'f-compte-rendu': '#reportModal .report-preview',
};
const SURFACES = [
  ['accueil', accueil],
  ['bibliotheques', lieu('biblio')],
  ['suivi', lieu('todo')],
  ['sessions', lieu('sessions')],
  ['moi', moi()],
  ['moi-affichage', moi('aff')],
  ['moi-donnees', moi('dev')],
  ['moi-ia', moi('ia')],
  ['moi-biblios', async p => {
    await p.evaluate(() => {
      Auth.signedIn = () => true;
      myLibraries = [{ id: 'lib1', name: 'Équipe déchocage', role: 'admin' }];
    });
    await moi('libs')(p);
  }],
  ['aide', lire],
  ['protocole', proto],
  ['editeur-aide', editer],
  ['editeur-proto', editerP],
  ['session', session],
  ['session-bloc2', async p => {
    await session(p);
    await p.evaluate(() => {
      const f = state.fiche, id = f.blocks[1].id;
      jumpToBlock(f, id);
      if (!latestPass(state.nav, state.navSeq, id)) throw new Error('Second bloc non atteint');
    });
  }],
  ['conduite', async p => { await session(p); await p.evaluate(() => { if (railOn()) state.cdFull = true; else state.rtOpen = 'dock'; render(); }); }],
  ['tout-voir', fen(lire, () => openPlanSheet('tout'))],
  ['f-creer', fen(accueil, () => openCreateDlg())],
  ['f-affichage', fen(accueil, () => openViewSheet())],
  ['f-categories', fen(accueil, () => openCatMgr())],
  ['f-bienvenue', fen(accueil, () => openWelcome())],
  ['f-guide', fen(accueil, () => openGuide())],
  ['f-stockage', fen(accueil, () => openStorageInfo())],
  ['f-nouvelle-biblio', fen(accueil, () => { Auth.signedIn = () => true; myCanCreateLib = true; openNewLib(); })],
  ['f-corbeille', fen(accueil, () => openTrash())],
  ['f-veille-ia', fen(accueil, () => iaSetOpen())],
  ['f-confirmer', fen(accueil, () => confirmDlg('Supprimer « Anaphylaxie » ?', { ok: 'Supprimer', danger: true, detail: 'Elle reste 30 jours dans la corbeille.' }))],
  ['f-toast', fen(accueil, () => toast('Aide dupliquée dans Perso.', 60000))],
  ['f-import', fen(accueil, () => _importRead(new TextEncoder().encode(JSON.stringify({ version: 3, fiches: [fiches[0]] })).buffer, 'export.json'))],
  ['f-moi', fen(lire, () => openAuth())],
  ['f-suivi-note', fen(lire, () => suiviEdOpen({ ent: state.fiche.id, k: 'note' }))],
  ['f-versions', fen(lire, () => openVersions(state.fiche.id))],
  ['f-menu-plus', fen(lire, () => { const b = document.getElementById('hdrMore') || document.querySelector('.hdr-more'); b && b.click(); })],
  ['f-etape', fen(async p => { await editer(p); await calme(p, 600); await ouvrirBloc(p); }, () => { const b = document.querySelector('[data-stepset]'); b && b.click(); })],
  ['f-minuteur', fen(editer, () => tmSetOpen('t', 0))],
  ['f-compteur', fen(editer, () => tmSetOpen('n', 0))],
  ['f-ajouter-bloc', fen(editer, () => edAddOpen(state.draft))],
  ['f-terminer', fen(session, () => confirmEndSession(Runtime))],
  ['f-compte-rendu', async p => {
    await session(p);
    await p.evaluate(() => {
      const id = Runtime.sessionId;
      endSession(Runtime);
      exportSessionReport(id);
    });
  }],
];

async function capturerUne(tag, theme, dossier, seul) {
  const T = TAILLES[tag];
  const { port, srv } = await serveApp();
  const br = await moteur().launch();
  let n = 0;
  try {
    for (const [nom, aller] of SURFACES) {
      if (seul && !new RegExp(seul).test(nom)) continue;
      const ctx = await br.newContext({ viewport: { width: T.w, height: T.h }, deviceScaleFactor: 1, hasTouch: !!T.mobile,
        isMobile: !!T.mobile, reducedMotion: 'reduce', colorScheme: theme, locale: 'fr-FR', timezoneId: 'Europe/Paris' });
      const page = await ctx.newPage();
      await page.addInitScript(([t, z]) => { try { localStorage.setItem('ac-theme', t); if (z) localStorage.setItem('ac-zoom', String(z)); } catch (x) {} }, [theme, T.zoom || 0]);
      await page.route(u => !/^https?:\/\/(127\.0\.0\.1|localhost)/.test(String(u)), r => r.abort());
      try {
        await page.goto(`http://127.0.0.1:${port}/index.html`);
        await amorce(page);
        await page.evaluate(() => { LANCEUR_SEUIL = 0; render(); });
        await aller(page);
        if (TEMOINS[nom]) await page.locator(TEMOINS[nom]).first().waitFor({ state: 'visible', timeout: 8000 });
        await page.evaluate(() => { const a = document.activeElement; a && a.blur && a.blur(); });
        await calme(page, 1200);
        await page.evaluate(() => document.fonts && document.fonts.ready);
        /* Les HORLOGES (durée de session, temps d'un cycle) avancent d'une capture à l'autre : elles sont masquées. */
        await page.evaluate(() => { for (const e of document.querySelectorAll('body *')) if ([...e.childNodes].some(n => n.nodeType === 3 && /\b\d{1,2}:\d{2}\b/.test(n.textContent)) || (e.children.length <= 3 && /^\s*\d{1,2}\s*:\s*\d{2}\s*$/.test(e.textContent))) e.setAttribute('data-banc-horloge', ''); });
        const opts = { animations: 'disabled', caret: 'hide', mask: [page.locator('[data-banc-horloge]')], maskColor: '#ff00ff' };
        let png = await page.screenshot(opts);
        for (let k = 0; k < 8; k++) {
          await calme(page, 400);
          const b = await page.screenshot(opts);
          if (b.equals(png)) break;
          png = b;
        }
        writeFileSync(join(dossier, `${nom}--${tag}-${theme === 'light' ? 'clair' : 'sombre'}.png`), png);
        n++;
      } catch (e) { console.error(`  △ ${nom} ${tag} ${theme} : ${String(e.message).slice(0, 140)}`); }
      await ctx.close();
    }
  } finally { await br.close(); srv.close(); }
  return n;
}

async function comparer(a, b) {
  const br = await moteur().launch();
  const page = await br.newPage();
  const res = [];
  try {
    const noms = [...new Set([...readdirSync(a), ...readdirSync(b)])].filter(n => n.endsWith('.png')).sort();
    for (const n of noms) {
      if (!existsSync(join(a, n)) || !existsSync(join(b, n))) { res.push({ n, diff: -1 }); continue; }
      const da = 'data:image/png;base64,' + readFileSync(join(a, n)).toString('base64');
      const db = 'data:image/png;base64,' + readFileSync(join(b, n)).toString('base64');
      const r = await page.evaluate(async ([x, y, E]) => {
        const lit = s => new Promise((ok, ko) => { const i = new Image(); i.onload = () => ok(i); i.onerror = ko; i.src = s; });
        const [ia, ib] = await Promise.all([lit(x), lit(y)]);
        if (ia.width !== ib.width || ia.height !== ib.height) return { diff: ia.width * ia.height, taille: true };
        const px = i => { const c = document.createElement('canvas'); c.width = i.width; c.height = i.height;
          const g = c.getContext('2d'); g.drawImage(i, 0, 0); return g.getImageData(0, 0, i.width, i.height).data; };
        const pa = px(ia), pb = px(ib); let d = 0, x0 = 1e9, y0 = 1e9, x1 = -1, y1 = -1;
        for (let k = 0; k < pa.length; k += 4) if (Math.abs(pa[k] - pb[k]) > E || Math.abs(pa[k + 1] - pb[k + 1]) > E || Math.abs(pa[k + 2] - pb[k + 2]) > E) {
          d++; const p = k / 4, xx = p % ia.width, yy = (p / ia.width) | 0;
          x0 = Math.min(x0, xx); y0 = Math.min(y0, yy); x1 = Math.max(x1, xx); y1 = Math.max(y1, yy); }
        return { diff: d, boite: d ? [x0, y0, x1, y1] : null };
      }, [da, db, ECART]);
      res.push({ n, ...r });
    }
  } finally { await br.close(); }
  return res;
}

if (argv[0] === '--un') {
  const [, tag, theme, dossier, seul] = argv;
  const n = await capturerUne(tag, theme, dossier, seul === '-' ? null : seul);
  process.send ? process.send(n) : console.log(n);
  process.exit(0);
} else if (argv[0] === '--diff') {
  const res = await comparer(argv[1], argv[2]);
  const ko = res.filter(r => r.diff);
  for (const r of ko) console.log(`  ✗ ${r.n} : ${r.diff === -1 ? 'absente d’un côté' : r.diff + ' pixel(s)' + (r.boite ? ' dans ' + r.boite.join(',') : '')}`);
  console.log(`${ko.length ? '✗' : '✓'} ${res.length - ko.length}/${res.length} capture(s) identiques au pixel.`);
  process.exit(ko.length ? 1 : 0);
} else if (argv[0] === '--dans') {
  const dossier = argv[1]; mkdirSync(dossier, { recursive: true });
  const tailles = (arg('--tailles') || Object.keys(TAILLES).join(',')).split(',');
  const themes = (arg('--themes') || 'light,dark').split(',');
  const seul = arg('--seul') || '-';
  const jobs = Math.min(+(process.env.AC_JOBS || 0) || Math.min(8, cpus().length), 8);
  const file = tailles.flatMap(t => themes.map(th => [t, th]));
  let total = 0;
  const ICI = fileURLToPath(import.meta.url);
  await Promise.all(Array.from({ length: Math.min(jobs, file.length) }, async () => {
    while (file.length) {
      const [t, th] = file.shift();
      const captures = await new Promise(ok => { const c = fork(ICI, ['--un', t, th, dossier, seul]); let n = 0; c.on('message', m => { n = m; }); c.on('exit', () => ok(n)); });
      total += captures; // Addition après la réponse pour conserver les résultats des autres processus.
    }
  }));
  const attendu = tailles.length * themes.length * SURFACES.filter(([nom]) => seul === '-' || new RegExp(seul).test(nom)).length;
  const complet = attendu > 0 && total === attendu;
  console.log(`${complet ? '✓' : '✗'} ${total}/${attendu} capture(s) dans ${dossier}`);
  if (!complet) process.exitCode = 1;
} else {
  console.log('usage : node design/banc.mjs --dans <dossier> | --diff <avant> <apres>');
}
