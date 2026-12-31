// LA MÊME SESSION, JOUÉE PAR LES DEUX APPS (troisième audit, A2084). Des aides tirées au hasard (blocs, boucles, minuteurs,
// compteurs, étapes liées, « un passage sur N », complications, arrêt du cycle), puis une suite de gestes tirés parmi ceux
// que l'écran propose. La PWA joue avec SES fonctions, l'horloge remplacée ; `SondesSessionPWA.swift` rejoue et compare
// l'état ENTIER après chaque geste. Rien n'est gardé dans le dépôt.
//   python3 -m http.server 8765 &   (racine du dépôt)
//   node natif/outils/hasard-session.mjs /tmp/sessions.json [graine] [sessions] [gestes]
//   VECTEURS_SESSION=/tmp/sessions.json swift test --filter SondesSessionPWA
import { chromium } from 'playwright';
import fs from 'fs';
const ex = JSON.parse(fs.readFileSync('natif/AidesKit/Sources/AidesModele/Ressources/exemples.json', 'utf8'));
const b = await chromium.launch(process.env.PW_CHROMIUM ? { executablePath: process.env.PW_CHROMIUM } : {});
const p = await (await b.newContext({ timezoneId: 'Europe/Paris' })).newPage();
p.on('pageerror', e => console.error('page : ' + e.message));
await p.goto('http://localhost:8765/index.html?__actest');
await p.waitForFunction(() => window.__ac_test__ && window.__ac_test__.momentOf);
const out = await p.evaluate(({ ex, graine, N, G }) => {
  const T = window.__ac_test__; let e = graine >>> 0;
  const rnd = () => { e = (e + 0x6D2B79F5) >>> 0; let t = e; t = Math.imul(t ^ (t >>> 15), t | 1); t ^= t + Math.imul(t ^ (t >>> 7), t | 61); return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
  const ent = n => Math.floor(rnd() * n), un = a => a[ent(a.length)], si = q => rnd() < q;
  // Tout ce qui ne fait que PEINDRE se tait : seul l'état compte ici.
  for (const n of ['render', 'renderOvOnly', 'renderSvOnly', 'renderTkOnly', 'ovAdvanceRender', 'persistLive', 'updateRtStrip', 'refreshTimersDOM', 'syncTimerBtns', 'ensureAudio', 'tick', 'cxScrollTo',
    'ovScrollTo', 'ovScrollToInst', 'onTimerFired', 'paintCnAgo', 'paintWitness', 'setCounterVal', 'metroSync', 'syncBrandCap', 'syncBlkReturn', 'tmReflow', 'renderKeepAnchor', 'bipCourt', 'announce', '_histSync', 'allBtnSync', 'momWatch', 'wakeApply'])
    if (typeof window[n] === 'function') window[n] = () => {}; 
  let now = 1.8e12; const vrai = Date.now; Date.now = () => now;
  const aide = k => {
    if (k % 5 === 0) return T.migrate(JSON.parse(JSON.stringify(ex[k % 2 ? 0 : (k / 5) % 2])));
    const nb = 2 + ent(6), tm = [], cn = [], it = [], bl = [];
    for (let i = 0; i < 1 + ent(3); i++) tm.push({ id: 't' + i, label: 'Minuteur ' + i, type: si(.8) ? 'interval' : 'stopwatch', seconds: un([30, 60, 120, 240]), autoloop: si(.4), onDue: '' });
    const ids = Array.from({ length: nb }, (_, i) => 'b' + i);
    tm.forEach(t => { if (t.autoloop && si(.5)) { t.halt = 'RACS'; t.resume = 'Nouvel arrêt'; if (si(.7)) { t.haltTo = un(ids); if (si(.5)) t.resumeTo = un(ids); } } });
    for (let i = 0; i < ent(3); i++) cn.push({ id: 'n' + i, label: 'Doses ' + i + (si(.5) ? ' (dose)' : ''), step: un([1, 1, 1, 2]), start: un([0, 0, 0, 1]), timerId: si(.6) ? un(tm).id : '' });
    const poso = Array.from({ length: ent(3) }, (_, i) => ({ id: 'p' + i, role: 'dose', do: 'Produit ' + i + ' : 1 mg', expect: '', level: 1, note: '' }));
    it.push(...poso); let n = 0;
    ids.forEach((id, i) => { const g = rnd(), kind = i && g < .3 ? 'decision' : (i && g < .38 ? 'review' : 'do');
      const x = { id, kind, title: 'Bloc ' + i, items: [], milestones: [] };
      if (kind === 'decision') { x.question = 'Q ?'; x.options = Array.from({ length: 2 + ent(2) }, (_, j) => ({ label: 'R' + j, target: un(ids) })); }
      else { for (let j = 0; j < 1 + ent(4); j++) { const s = { id: 's' + n++, role: 'do', do: 'Geste ' + n, expect: si(.3) ? 'fait' : '', level: 1, note: '' };
          if (si(.35)) s.starts = un(tm).id; else if (cn.length && si(.5)) s.counts = un(cn).id;
          if (cn.length && si(.25)) s.from = { counter: un(cn).id, n: 1 + ent(3) };
          if (si(.45)) { s.repeat = un(['pass', 'pass', 'due', 'once', 'need']); if (s.repeat === 'pass') s.every = 2 + ent(3); }
          if (poso.length && si(.3)) s.poso = un(poso).id; if (si(.08)) s.review = un(ids);
          it.push(s); x.items.push(s.id); if (si(.05)) x.items.push(s.id); }
        if (kind === 'do') { x.next = si(.85) ? un(ids) : null; if (si(.3)) x.timer = un(tm).id; } }
      if (si(.25)) x.milestones.push(cn.length && si(.5) ? { at: 'count', n: 1 + ent(3), counter: un(cn).id, text: 'J' + i } : { at: 'pass', n: 1 + ent(3), text: 'J' + i });
      bl.push(x); });
    const xs = si(.6) ? Array.from({ length: 1 + ent(2) }, () => ({ label: 'Compl', target: un(ids) })) : [];
    return T.migrate({ id: 'f' + k, title: 'Aide ' + k, code: 'A', category: '', status: 'validated', schemaVersion: 4, items: it, blocks: bl, timers: tm, counters: cn, excursions: xs, start: 'b0' });
  };
  const nu = x => x === undefined ? null : x, L = x => (x || []).length;
  const sessions = [];
  for (let k = 0; k < N; k++) {
    const f = aide(k); if (!L(f.blocks) || !f.start && !f.blocks[0]) continue;
    now = 1.8e12 + k * 1e7; const t0 = now;
    state.view = 'read'; state.fiche = f; state.previewFrom = null; state.readMode = 'overview'; state.peek = null; state.ovFold = {}; state.flowEnded = false; state.ovVerify = null; state.momArm = null;
    freshRuntime(f, null); state.navPos = state.nav.length - 1; ensureStarted();
    const by = Object.fromEntries(f.blocks.map(x => [x.id, x])), R = () => Runtime;
    const bout = () => by[state.nav[state.nav.length - 1]], sq = () => state.navSeq[state.navSeq.length - 1];
    const etat = () => { const B = bout(), s = sq(), its = B && B.kind !== 'decision' ? bItems(B) : [];
      const moOf = (it, i) => stepMoment(it, s, B.id, i);
      const TM = {}; for (const t of Object.values(Runtime.timers)) TM[t.id] = [t.running ? 1 : 0, t.elapsedMs + (t.running ? now - t.lastStart : 0), tmIsDue(t) ? 1 : 0, t.ack ? 1 : 0, t.autoloop ? (t.cycles || 0) : 0, tmHalted(Runtime, t) ? 1 : 0, null];
      const sd = stepsDone(f, state.nav, state.navSeq, state.checked, state.nav.length - 1), vn = B && B.kind !== 'decision' ? visitNeed(B, s, state.checked) : { tot: 0, dn: 0 };
      const h = B ? momNextHtml(f, B) : ''; const cb = (Runtime.cxBack || {})[s];
      return { nav: state.nav.map((x, i) => x + '#' + state.navSeq[i]), ck: Object.keys(state.checked).filter(x => state.checked[x]).sort(), cn: { ...Runtime.counters }, tm: TM,
        mo: its.map((it, i) => { const m = moOf(it, i); return m ? [m.st, nu(m.why), m.req ? 1 : 0, m.first ? 1 : 0] : null; }), sd: [sd.d, sd.t], vn: [vn.tot, vn.dn],
        pb: B && B.kind !== 'decision' ? posBandModel(f, B, s, state.checked, moOf).map(r => [r.id, r.name, r.body, r.stt]) : [], nx: [...h.matchAll(/mn-n">([^<]*)</g)].map(m => m[1]),
        ev: f.counters.map(c => cnEvents(c.id).length), jl: B ? (B.milestones || []).map(j => { const pi = passInfo(state.nav, state.nav.length - 1); return jalonProg(j, pi.pass, Runtime.counters[j.counter]).active ? 1 : 0; }) : [],
        gt: f.counters.map(c => { const g = gstTag(c.id); return g ? [g[0] ? 1 : 0, g[1]] : null; }), cb: cb ? cb.id : null }; };
    const pas = [[null, etat()]];
    for (let z = 0; z < G; z++) {
      const B = bout(), s = sq(), g = [];
      if (B.kind === 'decision') (B.options || []).forEach((o, i) => { if (o.target && by[o.target]) g.push(['o', i], ['o', i]); });
      else { bItems(B).forEach((_, i) => g.push(['c', i], ['c', i])); if (B.kind !== 'review' && B.next && by[B.next]) g.push(['k'], ['k'], ['k']); }
      (f.excursions || []).forEach((x, i) => { /* Un bloc déjà passé rouvert en complication : la PWA revient au dernier passage du MÊME bloc (`cxResume`), l'app au passage interrompu, plus juste. */ if (by[x.target] && !state.nav.includes(x.target)) g.push(['x', x.target]); });
      if ((Runtime.cxBack || {})[s]) g.push(['r'], ['r']);
      f.counters.forEach(c => { g.push(['+', c.id], ['-', c.id]); });
      f.timers.forEach(d => { const t = Runtime.timers[d.id]; g.push(['t', d.id], ['z', d.id]); if (tmIsDue(t) && !t.ack) g.push(['v', d.id], ['v', d.id]);
        if (d.autoloop && d.type === 'interval') { if (t.running) { g.push(['n', d.id]); if (d.halt) g.push(['h', d.id], ['h', d.id]); } if (tmHalted(Runtime, t)) g.push(['H', d.id], ['H', d.id], ['H', d.id]); } });
      const evs = (Runtime.events || []).filter(x => x.ref && x.ref.type === 'counter');
      if (evs.length) { const i = ent(evs.length); if (!evs[i].voidAt || !evs[i].ck) g.push(['e', i]); }
      for (let q = 0; q < 6; q++) g.push(['w', un([200, 3000, 9000, 11000, 31000, 65000, 130000, 400000])]);
      const m = un(g), t = m[1] !== undefined && Runtime.timers[m[1]];
      now += 137;
      if (m[0] === 'w') { now += m[1]; }
      try { tickAll(); } catch (x) {}
      if (m[0] === 'c') { const key = s + ':' + B.id + ':' + m[1]; applyCheck(key, !state.checked[key]); }
      else if (m[0] === 'k') { linkEnter(f, B.next); navAdvance(B.next); }
      else if (m[0] === 'o') { const c = B.options[m[1]].target; linkEnter(f, c); ovNavPush(c); state.navPos = state.nav.length - 1; }
      else if (m[0] === 'x') cxEnter(f, m[1]);
      else if (m[0] === 'r') cxResume(f, Runtime.cxBack[s].id);
      else if (m[0] === '+') cnBump(m[1], f.counters.find(c => c.id === m[1]).step || 1);
      else if (m[0] === '-') { const c = f.counters.find(c => c.id === m[1]); Runtime.counters[c.id] = Math.max(0, (Runtime.counters[c.id] || 0) - (c.step || 1)); }
      else if (m[0] === 't') toggleTimer(t); else if (m[0] === 'z') resetTimer(t); else if (m[0] === 'v') t.ack = true;
      else if (m[0] === 'n') { t.cycles = (t.cycles || 0) + 1; tmRestart(t); }
      else if (m[0] === 'h' || m[0] === 'H') { const h = m[0] === 'h' ? 1 : 2; tmHaltGo(Runtime, t, h); const d = tmDef(Runtime, t), to = d && d.haltTo, ok = id => !!id && f.blocks.some(x => x && x.id === id && x.kind !== 'review'), cur = state.nav[state.navPos];
        if (ok(to)) { const va = h === 1 ? (cur !== to ? to : '') : (cur === to ? (ok(d.resumeTo) ? d.resumeTo : state.nav[state.navPos - 1]) : ''); if (ok(va)) { state.flowEnded = false; linkEnter(f, va); navAdvance(va); } } }
      else if (m[0] === 'e') { const E = evs[m[1]]; if (E.ck && !E.voidAt) delete state.checked[E.ck]; else if (E.ck && E.voidAt) state.checked[E.ck] = true; evRetire(E); }
      /* Le repère d'une coche affichée : la PWA décoche (`li.click`), et passé dix secondes sa décoche ne rend pas le minuteur ; l'app
         le rend toujours (voulu, A1177). On joue donc ici le chemin d'une case absente de l'écran, le même dans les deux. */
      pas.push([[now - t0, ...m], etat()]);
    }
    sessions.push({ aide: f, t0, pas });
  }
  Date.now = vrai; return sessions;
}, { ex, graine: +(process.argv[3] || 1), N: +(process.argv[4] || 100), G: +(process.argv[5] || 40) });
fs.writeFileSync(process.argv[2], JSON.stringify(out));
console.log(out.length + ' sessions, ' + out.reduce((a, s) => a + s.pas.length, 0) + ' états');
await b.close();
