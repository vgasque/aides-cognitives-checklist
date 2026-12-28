// Produit les vecteurs du PLAN (`flowPlan`) et du FIL (`filModel`, A1206) À PARTIR DE LA PWA, pour que `Plan.swift`
// et `Fil.swift` soient comparés à la source. Usage, depuis la racine du dépôt, la PWA servie sur le port 8765 :
//   node natif/outils/vecteurs-fil.mjs
// Les plans portent sur les deux aides d'exemple et sur des graphes construits pour éprouver la convergence (A344),
// les boucles, les sorties et les orphelins. Les fils rejouent des gestes (coche, continuer, option, complication,
// reprise), comme le test Swift.
import { chromium } from 'playwright';
import fs from 'fs';
const ex = JSON.parse(fs.readFileSync('natif/AidesKit/Sources/AidesModele/Ressources/exemples.json','utf8'));
const B = (id, kind, title, x) => Object.assign({ id, kind, title }, x||{});
const D = (id, opts) => B(id, 'decision', 'Décision '+id, { question: '?', options: opts.map(([label, target]) => ({ label, target })) });
const F = (id, next) => B(id, 'do', 'Bloc '+id, { items: [], next: next||'' });
const graphe = (id, blocks, x) => Object.assign({ id, title: 'G '+id, blocks, items: [], start: blocks[0].id, schema: 4 }, x||{});
const graphes = [
  graphe('g1', [D('a',[['oui','b'],['non','c']]), F('b','d'), F('c','d'), F('d')]),
  graphe('g2', [F('a','b'), D('b',[['encore','a'],['fini','c']]), F('c')]),
  graphe('g3', [D('a',[['un','b'],['deux','c'],['trois','d']]), F('b','e'), F('c','e'), F('d'), F('e','a'), F('x'), F('y')],
    { excursions: [{ target: 'x', label: 'X' }] }),
  graphe('g4', [D('a',[['p','b'],['q','c'],['vide','']]), D('b',[['r','d'],['s','e']]), F('d','f'), F('e','f'), F('c','f'), F('f')]),
  graphe('g5', [F('a','b'), D('b',[['choc','c'],['pas','d'],['racs','z']]), F('c','e'), F('d','e'), D('e',[['boucle','b'],['sortie','z']]), F('z')]),
];
const b = await chromium.launch(process.env.PW_CHROMIUM?{executablePath:process.env.PW_CHROMIUM}:{});
const p = await (await b.newContext({ timezoneId: 'Europe/Paris' })).newPage();
await p.goto('http://localhost:8765/index.html?__actest');
await p.waitForFunction(() => window.__ac_test__ && window.__ac_test__.filModel);
const scenarios = [
  { aide: 1, gestes: [['c',0],['c',1],['c',2],['c',3],['k'],['o',0],['c',0],['k'],['o',0],['c',0],['k'],['o',0],['c',0],['k'],['o',1],['k'],['o',1],['c',0],['k'],['o',0],['k']] },
  { aide: 0, gestes: [['c',0],['k'],['o',1],['x',0],['c',0],['r'],['c',1],['k'],['o',0]] },
  { aide: 0, gestes: [['c',0],['c',1],['c',2],['c',3],['c',4],['k'],['o',1],['c',0],['c',1],['c',2],['c',3],['k'],['o',1],['c',0],['c',1],['c',2],['c',3],['k'],['o',1],['c',0],['c',1],['c',2],['c',3],['k'],['o',1],['k']] },
  { aide: 0, gestes: [['x',0],['r'],['c',0],['c',1],['c',2],['k'],['x',0],['r'],['o',0]] },
];
const out = await p.evaluate(({ex, graphes, scenarios}) => {
  const T = window.__ac_test__;
  const plan = f => T.flowPlan(f).items.map(it => it.k==='block' ? ['block',it.id,it.depth] : it.k==='bropen' ? ['bropen',it.dec,it.oi,it.label,it.tgt,it.depth]
    : it.k==='brclose' ? ['brclose'] : it.k==='link' ? ['link',it.to,it.from==null?null:it.from,it.depth,!!it.back] : ['end',it.depth]);
  // Les rangées du Schéma, relues dans le dessin : nœuds groupés par ordonnée, rangés par abscisse.
  const rangees = f => { const svg = buildFlowSVG(f, false), rows = {}, cx = [];
    for (const m of svg.matchAll(/data-fnode="([^"]+)" transform="translate\(([-\d.]+),([-\d.]+)\)"[^>]*aria-label="([^"]*)"/g)) {
      (rows[+m[3]] = rows[+m[3]] || []).push([+m[2], m[1]]); if (m[4].startsWith('À tout moment')) cx.push(m[1]); }
    return { rows: Object.keys(rows).map(Number).sort((a, b) => a - b).map(y => rows[y].sort((a, b) => a[0] - b[0]).map(r => r[1])), cx: cx.sort() }; };
  const aides = ex.map(x => T.migrate(JSON.parse(JSON.stringify(x))));
  const plans = aides.map(f => ({ items: plan(f), order: T.flowPlan(f).order, schema: rangees(f) }))
    .concat(graphes.map(g => { const f = T.migrate(JSON.parse(JSON.stringify(g))); return { brut: g, items: plan(f), order: T.flowPlan(f).order, schema: rangees(f) }; }));
  const fils = scenarios.map(sc => {
    const f = aides[sc.aide];
    const by = Object.fromEntries(f.blocks.map(x => [x.id, x]));
    const nav = [], navSeq = [], checked = {}, cxb = {}, pile = [], cn = {}, run = {};
    const pool = Object.fromEntries(f.items.map(x => [x.id, x]));
    f.counters.forEach(c => { cn[c.id] = c.start||0; });
    // La complétude d'un passage lit le moment des étapes dans l'état vivant : on le pose comme le ferait la session.
    Runtime.fiche = f; state.fiche = f; state.nav = nav; state.navSeq = navSeq; state.checked = checked;
    Runtime.counters = cn; Runtime.timers = run;
    const enter = id => { nav.push(id); navSeq.push(nav.length); const t = by[id].timer; if (t) run[t] = { running: true }; };
    enter(f.start || f.blocks[0].id);
    const etat = () => [3, 1].map(keep => T.filModel(f, nav, navSeq, checked, cxb, keep));
    const pas = [etat()];
    for (const [g, n] of sc.gestes) {
      const bl = by[nav[nav.length-1]], seq = navSeq[navSeq.length-1];
      if (g === 'c') { const k = seq+':'+bl.id+':'+n; if (checked[k]) delete checked[k]; else { checked[k] = true;
          const it = pool[bl.items[n]]; if (it.starts) run[it.starts] = { running: true };
          if (it.counts) { const c = f.counters.find(x => x.id === it.counts); cn[c.id] += c.step||1; if (c.timerId) run[c.timerId] = { running: true }; } } }
      else if (g === 'k') enter(bl.next);
      else if (g === 'o') enter(bl.options[n].target);
      else if (g === 'x') { const t = f.excursions[n].target; pile.push(bl.id); enter(t); if (bl.id !== t) cxb[navSeq[navSeq.length-1]] = bl.id; }
      else if (g === 'r') {
        // `cxResume` (A333) : on REVIENT sur le passage interrompu (`navRestore`), un passage neuf seulement s'il est introuvable.
        const back = pile.pop(), bout = nav.length - 1; let k = -1;
        if (cxb[navSeq[bout]]) for (let i = bout - 1; i >= 0; i--) if (nav[i] === back) { k = i; break; }
        if (k >= 0) { const id = nav.splice(k, 1)[0], sq = navSeq.splice(k, 1)[0]; nav.push(id); navSeq.push(sq); } else enter(back);
      }
      pas.push(etat());
    }
    return { aide: sc.aide, gestes: sc.gestes, pas };
  });
  return { plans, fils };
}, {ex, graphes, scenarios});
fs.writeFileSync('natif/AidesKit/Tests/AidesMoteurTests/vecteurs-fil.json', JSON.stringify(out, null, 1));
await b.close();
