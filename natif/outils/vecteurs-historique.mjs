// Produit les vecteurs de l'HISTORIQUE DE SESSIONS (lot natif 8) À PARTIR DE LA PWA : `Historique.swift` relit un
// enregistrement de la table `sessions` comme `sanitizeSession` le borne. Le script vérifie aussi que la PWA garde la
// clé `natif` (liste grise) et qu'elle la renvoie (`sessionToRow`) : une session écrite par l'app native revient entière.
// Usage, depuis la racine du dépôt, la PWA servie sur le port 8765 (`python3 -m http.server 8765`) :
//   node natif/outils/vecteurs-historique.mjs
import { chromium } from 'playwright';
import fs from 'fs';

const b = await chromium.launch(process.env.PW_CHROMIUM ? { executablePath: process.env.PW_CHROMIUM } : {});
const p = await b.newPage();
await p.goto('http://localhost:8765/index.html?__actest');
await p.waitForFunction(() => typeof sanitizeSession === 'function' && typeof sessionToRow === 'function');
const out = await p.evaluate(() => {
  const T = Date.UTC(2026, 11, 28, 3, 0, 0);
  const natif = { rep: [{ id: 'e9', t: T + 60e3, k: 'd', b: 'b2', o: 1, bloc: 'b2' }, { id: 'e10', t: T + 90e3, k: 'c', c: 'cx1', bloc: 'b3' }], fin: true };
  const brut = [
    { id: 's1', ficheId: 'f1', ficheTitle: 'ACR', aidRev: 1766890000000, name: 'Box 3', savedAt: T + 600e3, startedAt: T, live: false,
      checked: { '1:b1:0': true, '1:b1:1': true, '2:b2:0': false, 'mauvaise': true, '1:b1:99999': true },
      verified: { '1:b1:0': { a: null, t: T + 10e3 } }, vgaps: { '1:b1:1': { t: T + 11e3 } },
      stepTexts: { '1:b1:0': { b: 'Bilan', s: 'Appeler à l’aide' } },
      cxBack: { '3': { id: 'b2', t: T + 90e3 }, '9': { id: 'b1', t: 0 }, 'x': { id: 'b1' } },
      exercise: false, nav: ['b1', 'b2', 'cx1'], navSeq: [1, 2, 3], parc: [],
      counters: { cAdre: 3, toString: 4, 'a b': 1, cChoc: '2' },
      timers: { tRcp: { elapsedMs: 125000, cycles: 2, running: false, stoppedAt: T + 590e3, firstAt: T + 5e3 }, '__proto__': { elapsedMs: 1 } },
      extraTimers: [{ id: 'tx', label: '3 min', seconds: 180, autoloop: false }, 'x'], extraCounters: [{ id: 'nx', label: 'Remplissage' }],
      linkArm: {},
      events: [
        { id: 'e1', t: T + 20e3, label: '', ref: { type: 'counter', id: 'cAdre', v: 1 }, ck: '2:b2:0' },
        { id: 'e2', t: T + 30e3, label: 'Intubé', ref: null },
        { id: 'e3', t: T + 40e3, label: '', ref: { type: 'timer', id: 'tRcp', h: 1 }, voidAt: T + 45e3 },
        { id: 'e4', t: T + 50e3, label: 'Renommé', ref: { type: 'step', b: 'b1', i: 2 } },
        { id: 'e5', t: T + 55e3, label: '', ref: { type: 'bizarre' } },
        { id: 'e6', t: 0, label: 'sans heure' },
        { id: 'e7', t: T + 70e3, label: 'x'.repeat(300) },
        null,
      ],
      natif },
    { id: 's2', ficheId: '__proto__', live: 'false', exercise: 1, savedAt: T, nav: ['a'], navSeq: [1, 2] },
    { id: 's3', ficheId: 'f3', live: true, startedAt: T, savedAt: T + 1000 },
  ];
  const r = brut.map(d => ({ d, r: sessionFromRow({ id: d.id, data: JSON.parse(JSON.stringify(d)), exercise: !!d.exercise, updated_at: new Date(T).toISOString(), deleted_at: null }) }));
  // La PWA garde `natif`, et le renvoie.
  const garde = JSON.stringify(r[0].r.natif) === JSON.stringify(natif);
  const renvoie = JSON.stringify(sessionToRow(r[0].r, 'u').data.natif) === JSON.stringify(natif);
  return { r, garde, renvoie };
});
await b.close();
if (!out.garde || !out.renvoie) { console.error('La PWA ne garde pas la clé natif'); process.exit(1); }
fs.writeFileSync('natif/AidesKit/Tests/AidesMoteurTests/vecteurs-historique.json', JSON.stringify(out.r, null, 1));
console.log('vecteurs-historique :', out.r.length, 'enregistrements ; natif gardé et renvoyé');
