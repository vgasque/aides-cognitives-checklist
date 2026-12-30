// L'ÉCHANGE D'ANNOTATIONS PWA ↔ APP NATIVE, prouvé dans les deux sens, sur un PDF et sur une image de protocole (A1563, A2045).
// — PWA → app : la PWA pose, modifie, supprime, enregistre et envoie (`annDo`, `annSale`, `annOut`, `annEnvoi`) ; les lignes, dites
//   comme le serveur les rend, et ce que la PWA en relit sur un autre appareil sont comparés à `EtatAnnotations`.
// — app → PWA : `annotations-natives.json`, écrit par l'essai Swift (`AC_CROISE=1 swift test --filter AnnotationsCroisees`),
//   est lu ici par la PWA (`annFusion`, `annNorm`), qui rend ce qu'elle en garde, en montre et en réécrit.
// Usage, depuis la racine, une PWA ≥ 6.72 servie sur le port 8765 (ou à l'adresse PWA=…) : l'essai Swift avec AC_CROISE=1, puis ce script, puis l'essai.
import { createRequire } from 'module';
import fs from 'fs';
const { chromium } = createRequire(import.meta.url)('playwright');

const D = new URL('../AidesKit/Tests/AidesModeleTests/', import.meta.url);
const natif = JSON.parse(fs.readFileSync(new URL('annotations-natives.json', D)));
const b = await chromium.launch(process.env.PW_CHROMIUM ? { executablePath: process.env.PW_CHROMIUM } : {});
const p = await b.newPage();
await p.goto((process.env.PWA || 'http://localhost:8765') + '/index.html?__actest');
await p.waitForFunction(() => typeof annClean === 'function' && typeof imgVp === 'function');
const out = await p.evaluate((natif) => {
  const N = o => JSON.parse(JSON.stringify(o)), T = 1767000000000, ROLES = { L1: 'editor' };
  const IM = 'data:image/png;base64,iVBORw0KGgo=';
  const serveur = (rows, me) => rows.map(r => ({ id: r.id, lib: r.library_id, owner: me, author: r.library_id ? 'moi@exemple.fr' : null, del: r.deleted, at: Date.parse(r.updated_at), data: r.data }));
  const vues = (st, fp) => annVuesIci(st, fp).map(x => x.id).sort();
  // Où tombe chaque annotation, en fraction de l'image : ce que l'œil compare d'un appareil à l'autre.
  const place = (st, vp) => annVives(st).filter(x => x.t !== 'rep').map(x => { const c = annCadre(vp, annBox(x)); return [x.id, c[0] / vp.width, c[1] / vp.height, (c[0] + c[2]) / vp.width, (c[1] + c[3]) / vp.height]; }).sort((a, b) => a[0] < b[0] ? -1 : 1);
  const sens1 = [];
  for (const cas of [{ nom: 'image', att: 'i-photo1', w: 4032, h: 3024, f: null, fp: '@L1' }, { nom: 'pdf', att: 'doc1', w: 595, h: 842, f: 'abcdef0123456789', fp: 'abcdef0123456789' }]) {
    const vp = cas.nom === 'image' ? imgVp(cas.w, cas.h) : imgVp(600, 849), st = annVide(); let t = T, k = 0;
    const faire = c => { t += 1500; annDo(st, c, t); annSale(st, { c }, t); };
    const pose = (o, s) => { const x = { id: cas.nom[0] + 'w' + (++k), p: cas.nom === 'image' ? 0 : 2, c: 'jaune', w: 1, at: t, by: 'moi', ...(cas.f ? { f: cas.f } : {}), ...(s ? { s } : {}), ...o }; faire([{ id: x.id, b: null, x }]); return st.a[x.id]; };
    const pen = pose({ t: 'pen', c: 'rouge', ps: [annSimplifie([10, 10, 50.123, 60.456, 90.5, 20], 0.5)] });
    pose({ t: 'mk', w: 2, ps: [[100, 100, 300, 100]] }, 'L1');
    for (const g of ['rect', 'ell', 'line', 'arr']) pose({ t: g, c: 'bleu', g: annContrainte(g, [20, 30], [220.4, 120.6]) }, g === 'ell' ? 'L1' : null);
    const txt = pose({ t: 'txt', c: 'noir', pt: 18, r: [40, 200, 240, 260], tx: 'Voie IO « tibia »\nœdème : à refaire' }, 'L1');
    const note = pose({ t: 'note', r: [300, 300, 318, 318], tx: 'Repère à 2 cm ?' }, 'L1');
    pose({ t: 'rep', pa: note.id, tx: 'Oui, sous la tubérosité' }, 'L1');
    pose({ t: 'img', r: [400, 50, 500, 110], im: IM });
    pose({ t: 'stp', c: 'rouge', r: [420, 380, 560, 420], tx: annValide(T) }, 'L1');
    pose({ t: 'pen', sg: 1, ps: annSigPs({ ps: [[0, 0, 40, 30, 80, 5]], w: 80, h: 30 }, 30, 420, 120) });
    if (cas.nom === 'pdf') for (const g of ['hl', 'ul', 'st']) pose({ t: g, q: [10, 720, 90, 720, 10, 708, 90, 708], qt: 'Adrénaline' });
    faire([{ id: pen.id, b: N(pen), x: annMove(pen, 12.345, -4.2) }]);
    faire([{ id: txt.id, b: N(txt), x: { ...N(txt), tx: 'Voie IO', pt: 24 } }]);
    const jete = pose({ t: 'line', g: [0, 0, 60, 60] }); faire([{ id: jete.id, b: N(jete), x: null }]);
    const garde = N(annOut(st)), envoi = annEnvoi(st, cas.att, 'moi', l => ROLES[l]);
    const rows = serveur(N(envoi.rows), 'moi'), autre = annVide(); annFusion(autre, rows);
    sens1.push({ ...cas, garde, rows, relu: N(annOut(autre)), vues: vues(autre, cas.fp), ailleursLib: vues(autre, cas.nom === 'image' ? '@L9' : 'autrefichier'), place: place(autre, vp), W: vp.width, H: vp.height });
  }
  const sens2 = natif.map(c => {
    const vp = c.nom === 'image' ? imgVp(c.w, c.h) : imgVp(600, 849);
    const st = annVide(), n = annFusion(st, c.rows), d = annNorm(c.garde);
    for (const r of c.rows) annSale(st, { c: [{ id: r.id }] }, r.at);
    return { nom: c.nom, n, st: (() => { const o = N(annOut(st)); delete o.d; return o; })(), norm: N(annOut(d)), vues: vues(st, c.fp), place: place(st, vp),
      renvoi: N(annEnvoi(st, c.att, 'moi', l => ROLES[l]).rows) };
  });
  return { version: APP_VERSION, sens1, sens2 };
}, natif);
await b.close();
fs.writeFileSync(new URL('vecteurs-annotations-croisees.json', D), JSON.stringify(out) + '\n');
console.log('PWA', out.version, ':', out.sens1.map(c => c.nom + ' ' + c.rows.length + ' lignes').join(', '), '·', out.sens2.map(c => c.nom + ' ' + c.n + ' lues').join(', '));
