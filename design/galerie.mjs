#!/usr/bin/env node
/* LA GALERIE DES FAMILLES (v6.49, A1465, N2 de l'audit).
 *
 * Une planche par thème × plateforme : chaque composant du contrat rendu avec les VRAIES règles de l'application (la
 * page est l'app elle-même, servie et amorcée ; la galerie est posée par-dessus, dans un calque plein écran), dans ses
 * variantes et ses états. C'est ici que s'éprouve un thème de plateforme (étage 4) avant toute décision : la même
 * planche, l'attribut `data-platform` posé sur <html>, montre ce que deviendrait l'application.
 *
 *   node design/galerie.mjs [--dans <dossier>]     (défaut : .galerie/, ignoré par git)
 *
 * Écrit `<plateforme>-<thème>.png` pour la plateforme actuelle (« actuel ») et chaque entrée de PLATEFORMES (vide
 * depuis A1467 : la galerie montre alors les familles du design actuel, clair et sombre). */
import { mkdirSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { serveApp, moteur, amorce, calme, ROOT } from '../scripts/harness.mjs';
import { PLATEFORMES } from './contrat.mjs';

const argv = process.argv.slice(2);
const i = argv.indexOf('--dans');
const OUT = i >= 0 ? argv[i + 1] : join(ROOT, '.galerie');
mkdirSync(OUT, { recursive: true });

const PLANCHE = `
<div id="galerie" style="position:fixed;inset:0;z-index:2147483000;overflow:auto;background:var(--amb);color:var(--ink);font-family:var(--f-ui);padding:24px">
 <h2 style="font-size:var(--t-val);font-weight:800;margin:0 0 4px">Galerie des familles</h2>
 <p style="font-size:var(--t-meta);color:var(--ink-2);margin:0 0 20px" id="galPlat"></p>
 <div style="display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:24px;align-items:start">
  <section><h3 class="gal-h" style="font-size:var(--t-body);font-weight:600;color:var(--ink-2);margin:0 0 8px">Bouton</h3>
   <div style="display:flex;flex-wrap:wrap;gap:8px;align-items:center">
    <button class="btn primary">Démarrer</button><button class="btn">Annuler</button><button class="btn sm">Petit</button>
    <button class="btn danger">Supprimer</button><button class="btn" disabled>Désactivé</button></div></section>
  <section><h3 style="font-size:var(--t-body);font-weight:600;color:var(--ink-2);margin:0 0 8px">Puce de filtre</h3>
   <div style="display:flex;flex-wrap:wrap;gap:8px"><button class="catchip on" aria-pressed="true">Toutes</button><button class="catchip">Cardio</button><button class="catchip">Pédiatrie</button></div></section>
  <section><h3 style="font-size:var(--t-body);font-weight:600;color:var(--ink-2);margin:0 0 8px">Segmenté</h3>
   <div class="seg" style="--seg-n:3"><span class="seg-pill"></span><button class="seg-btn on">Liste</button><button class="seg-btn">Page</button><button class="seg-btn">Schéma</button></div></section>
  <section><h3 style="font-size:var(--t-body);font-weight:600;color:var(--ink-2);margin:0 0 8px">Champ</h3>
   <label class="field"><span>Nom de l’aide</span><input type="text" value="Arrêt cardiaque"></label></section>
  <section><h3 style="font-size:var(--t-body);font-weight:600;color:var(--ink-2);margin:0 0 8px">Carte</h3>
   <div style="background:var(--card-bg);border:1px solid var(--card-bd);border-radius:var(--card-r);box-shadow:var(--card-sh);padding:var(--card-pad)">
    <div style="font-size:var(--t-item);font-weight:600">Anaphylaxie</div><div style="font-size:var(--t-meta);color:var(--ink-2)">Urgences · validée</div></div></section>
  <section><h3 style="font-size:var(--t-body);font-weight:600;color:var(--ink-2);margin:0 0 8px">Notice</h3>
   <div class="notice">Les aides restent sur cet appareil tant que vous n’êtes pas connecté.</div></section>
  <section><h3 style="font-size:var(--t-body);font-weight:600;color:var(--ink-2);margin:0 0 8px">Rangée de menu</h3>
   <div style="background:var(--work);border-radius:var(--r-4);padding:6px;box-shadow:var(--shadow-menu)">
    <button class="mm-row">Modifier</button><button class="mm-row">Dupliquer</button><button class="mm-row">Exporter…</button></div></section>
  <section><h3 style="font-size:var(--t-body);font-weight:600;color:var(--ink-2);margin:0 0 8px">Fenêtre</h3>
   <div class="ai-card" style="max-width:none;margin:0"><div style="font-size:var(--t-step);font-weight:800;margin-bottom:8px">Supprimer « Anaphylaxie » ?</div>
    <p style="font-size:var(--t-body);color:var(--ink-2);margin:0 0 16px">Elle reste 30 jours dans la corbeille.</p>
    <div style="display:flex;gap:8px;justify-content:flex-end"><button class="btn">Annuler</button><button class="btn primary">Supprimer</button></div></div></section>
 </div>
</div>`;

const { port, srv } = await serveApp();
const br = await moteur().launch();
let n = 0;
try {
  for (const plat of ['actuel', ...Object.keys(PLATEFORMES)]) for (const th of ['light', 'dark']) {
    const ctx = await br.newContext({ viewport: { width: 1100, height: 900 }, deviceScaleFactor: 1, reducedMotion: 'reduce', colorScheme: th, locale: 'fr-FR' });
    const page = await ctx.newPage();
    await page.addInitScript(t => { try { localStorage.setItem('ac-theme', t); } catch (x) {} }, th);
    await page.route(u => !/^https?:\/\/(127\.0\.0\.1|localhost)/.test(String(u)), r => r.abort());
    await page.goto(`http://127.0.0.1:${port}/index.html`);
    await amorce(page);
    await page.evaluate(([h, p]) => {
      document.body.insertAdjacentHTML('beforeend', h);
      if (p !== 'actuel') document.documentElement.setAttribute('data-platform', p);
      document.getElementById('galPlat').textContent = p === 'actuel' ? 'Plateforme : actuelle (aucun thème de plateforme)' : 'Plateforme : ' + p;
    }, [PLANCHE, plat]);
    await calme(page, 800);
    await page.evaluate(() => document.fonts && document.fonts.ready);
    writeFileSync(join(OUT, `${plat}-${th === 'light' ? 'clair' : 'sombre'}.png`), await page.screenshot({ animations: 'disabled', caret: 'hide' }));
    n++;
    await ctx.close();
  }
} finally { await br.close(); srv.close(); }
console.log(`✓ ${n} planche(s) de galerie dans ${OUT}`);
