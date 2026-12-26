// Produit les vecteurs de test du MOMENT des étapes (A382, A1173) À PARTIR DE LA PWA (`momentOf`, `momPass`,
// `stepsDone` de `__ac_test__`), pour que `Moment.swift` soit comparé à la source.
// Usage, depuis la racine du dépôt, la PWA servie sur le port 8765 (`python3 -m http.server 8765`) :
//   node natif/outils/vecteurs-moteur.mjs
// Chaque scénario est une suite de gestes rejouée à l'identique par le test Swift ; ce script tient le parcours,
// les coches, les comptes et les minuteurs lancés (sans horloge : aucun minuteur n'arrive à échéance), puis demande
// à la PWA le moment de chaque étape du bloc courant.
import { chromium } from 'playwright';
import fs from 'fs';
const ex = JSON.parse(fs.readFileSync('natif/AidesKit/Sources/AidesModele/Ressources/exemples.json','utf8'));
const b = await chromium.launch(process.env.PW_CHROMIUM?{executablePath:process.env.PW_CHROMIUM}:{});
const p = await (await b.newContext({ timezoneId: 'Europe/Paris' })).newPage();
await p.goto('http://localhost:8765/index.html?__actest');
await p.waitForFunction(() => window.__ac_test__ && window.__ac_test__.momentOf);
const scenarios = [
  // ACR : choquable trois fois (adrénaline dès le 3ᵉ choc, un passage sur 2), puis non choquable, puis choquable.
  { aide: 1, gestes: [['c',3],['k'],['o',0],['c',0],['k'],['o',0],['c',0],['k'],['o',0],['c',0],['c',1],['c',2],['k'],
    ['o',0],['c',0],['k'],['o',1],['c',1],['k'],['o',1],['k'],['o',1],['c',1],['k'],['o',0],['c',0],['c',3],['k'],['o',0]] },
  // Anaphylaxie : adrénaline IM comptée (relance le minuteur de 5 min), puis réfractaire où l'IM attend l'échéance.
  { aide: 0, gestes: [['c',2],['c',0],['k'],['o',1],['c',1],['k'],['o',1],['k'],['o',0]] },
];
const out = await p.evaluate(({ex, scenarios}) => {
  const T = window.__ac_test__;
  return scenarios.map(sc => {
    const f = T.migrate(JSON.parse(JSON.stringify(ex[sc.aide])));
    const by = Object.fromEntries(f.blocks.map(x => [x.id, x]));
    const pool = Object.fromEntries(f.items.map(x => [x.id, x]));
    const its = bl => (bl.items||[]).map(i => pool[i]).filter(Boolean);
    const nav = [], navSeq = [], checked = {}, cn = {}, run = {};
    f.counters.forEach(c => { cn[c.id] = c.start||0; });
    const enter = id => { nav.push(id); navSeq.push(nav.length); const t = by[id].timer; if (t) run[t] = 1; };
    const cur = () => by[nav[nav.length-1]];
    enter(f.blocks[0].id);
    const etat = () => {
      const bl = cur(), seq = navSeq[navSeq.length-1];
      const tid = it => it.starts || ((f.counters.find(c => c.id === it.counts)||{}).timerId) || '';
      const mom = bl.kind === 'decision' ? [] : its(bl).map((it, i) => {
        const ps = it.repeat === 'pass' ? T.momPass(f, nav, navSeq, checked, it, seq) : null;
        const suf = ':'+bl.id+':'+i;
        const before = it.repeat === 'once' && Object.keys(checked).some(k => checked[k] && k.endsWith(suf) && !k.startsWith(seq+':'));
        return { mo: T.momentOf(it, id => +cn[id]||0, id => run[id] ? 'run' : '', before, tid(it), ps), ps };
      });
      return { bloc: bl.id, mom, faites: T.stepsDone(f, nav, navSeq, checked) };
    };
    const pas = [etat()];
    for (const [g, n] of sc.gestes) {
      const bl = cur(), seq = navSeq[navSeq.length-1];
      if (g === 'c') { const k = seq+':'+bl.id+':'+n; if (checked[k]) delete checked[k]; else { checked[k] = true;
          const it = its(bl)[n]; if (it.starts) run[it.starts] = 1;
          if (it.counts) { const c = f.counters.find(x => x.id === it.counts); cn[c.id] += c.step||1; if (c.timerId) run[c.timerId] = 1; } } }
      else if (g === 'k') enter(bl.next);
      else if (g === 'o') enter(bl.options[n].target);
      pas.push(etat());
    }
    return { aide: sc.aide, gestes: sc.gestes, pas };
  });
}, {ex, scenarios});
fs.writeFileSync('natif/AidesKit/Tests/AidesMoteurTests/vecteurs-moment.json', JSON.stringify(out, null, 1));
await b.close();
