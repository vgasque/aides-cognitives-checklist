// Produit les vecteurs du NOYAU DU PARTAGE DE SESSION (`shareFold`, `shareDiff`, `shareCan`, codes d'appariement,
// `shareNavNorm`) À PARTIR DE LA PWA, pour que `Partage.swift` soit comparé à la source. Usage, depuis la racine du
// dépôt, la PWA servie sur le port 8765 :
//   node natif/outils/vecteurs-partage.mjs
// Les identifiants des vecteurs sont tous sûrs : `safeId` en régénère un neuf (au hasard) pour un identifiant
// fautif, ce qu'aucun vecteur ne peut figer — la règle se vérifie à part, par propriété, dans le test Swift.
import { chromium } from 'playwright';
import fs from 'fs';
const b = await chromium.launch(process.env.PW_CHROMIUM?{executablePath:process.env.PW_CHROMIUM}:{});
const p = await (await b.newContext({ timezoneId: 'Europe/Paris' })).newPage();
await p.goto('http://localhost:8765/index.html?__actest');
await p.waitForFunction(() => window.__ac_test__ && window.__ac_test__.shareFold);
const E = (kind, payload, actor, ts) => ({ kind, payload, actor: actor||null, ts: ts||'2026-12-28T10:00:00.000Z' });
const plis = [
  [E('session_start',{t:1766916000000,exo:true,id:'s-abc'}), E('nav',{nav:['b1'],navSeq:[1]}), E('check',{k:'1:b1:0'}),
   E('check',{k:'1:b1:1'}), E('uncheck',{k:'1:b1:0'}), E('counter',{id:'c1',v:3}),
   E('timer_arm',{id:'t1',running:true,elapsedMs:0,cycles:0,anchor:1766916001000}),
   E('timer_stop',{id:'t1',running:false,elapsedMs:42000,cycles:1,anchor:1766916001000},null,'2026-12-28T10:00:43.000Z'),
   E('mark',{id:'e1',t:1766916010000,ref:{type:'counter',id:'c1',v:3}},'p1'), E('mark',{id:'e2',t:1766916020000,ref:{type:'step',b:'b1',i:1}}),
   E('mark',{id:'e3',t:1766916030000,ref:null}), E('mark_void',{id:'e3',on:true,t:1766916031000}),
   E('mark',{id:'e1',t:1766916011000,ref:{type:'core',k:'renfort'}},'p2'),
   E('nav',{nav:['b1','b2','x1'],navSeq:[1,2,3],cxb:{'3':{id:'b2',t:5},'9':{id:'b1',t:1}}}), E('flow_end',{on:true}),
   E('verify',{k:'1:b1:1',t:1766916040000},'p1'), E('gap',{k:'2:b2:0',t:1766916050000},'p2'),
   E('offline_mark',{t:1766916060000,ref:{type:'timer',id:'t1',h:1}},'p3')],
  // Clés fautives, navigation incohérente, références hors du jeu fermé : ramenées à l'inoffensif, jamais recopiées.
  [E('check',{k:'b1:0'}), E('check',{k:'1:b 1:0'}), E('check',{k:'1:b1:00000'}), E('check',{k:'2:b2:3'}),
   E('nav',{nav:['b1','b2'],navSeq:[1]}), E('nav',{nav:[],navSeq:[]}), E('nav',{nav:['b1','b2'],navSeq:[1,-4]}),
   E('mark',{id:'e1',t:'x',ref:{type:'step',b:'b1',i:12000}}), E('mark',{id:'e2',t:5,ref:{type:'poso',i:2}}),
   E('mark',{id:'e3',t:6,ref:{type:'core',k:'inconnu'}}), E('mark',{id:'e4',t:7,ref:{type:'tag',k:'t-x'}}),
   E('mark',{id:'e5',t:8,ref:{type:'timer',id:'t1',h:3}}), E('mark',{id:'e6',t:9,ref:{type:'counter',id:'c1',v:-2.6}}),
   E('mark',{id:'e7',t:10,ref:{type:'bizarre'}}), E('mark_void',{id:'e9',on:true,t:1}), E('mark_void',{id:'e2',on:true}),
   E('counter',{id:'c2',v:'7'}), E('counter',{v:1}), E('verify',{k:'2:b2:3'}), E('check',{k:'2:b2:3'}),
   E('session_start',{t:0}), E('inconnu',{k:'1:b1:0'}), E('timer_reset',{id:'t2',running:false})],
];
const diffs = [
  [null, {checked:{'1:b1:0':true},verified:{},vgaps:{},counters:{c1:1},timers:{t1:{running:true,elapsedMs:0,cycles:0,anchor:100,stoppedAt:0}},
    events:[{id:'e1',t:5,ref:{type:'counter',id:'c1',v:1},voidAt:null}],nav:['b1'],navSeq:[1],flowEnded:false,cxb:{},exercise:true,startedAt:99}],
  [{checked:{'1:b1:0':true,'1:b1:1':true},verified:{'1:b1:0':{a:null,t:4}},vgaps:{},counters:{c1:1},timers:{t1:{running:true,elapsedMs:0,cycles:0,anchor:100,stoppedAt:0}},
    events:[{id:'e1',t:5,ref:null,voidAt:null},{id:'e2',t:6,ref:null,voidAt:null}],nav:['b1'],navSeq:[1],flowEnded:false,cxb:{},exercise:false,startedAt:99},
   {checked:{'1:b1:1':true,'2:b2:0':true},verified:{'1:b1:0':{a:null,t:8}},vgaps:{'1:b1:1':{a:null,t:9}},counters:{c1:2},timers:{t1:{running:false,elapsedMs:900,cycles:1,anchor:100,stoppedAt:1000}},
    events:[{id:'e1',t:5,ref:{type:'core',k:'bilan'},voidAt:null},{id:'e2',t:6,ref:null,voidAt:7},{id:'e3',t:11,ref:null,voidAt:12}],
    nav:['b1','b2'],navSeq:[1,2],flowEnded:true,cxb:{'2':{id:'b1',t:3}},exercise:false,startedAt:99}],
  [{checked:{},verified:{},vgaps:{},counters:{},timers:{},events:[{id:'e1',t:5,ref:null,voidAt:7}],nav:['b1'],navSeq:[1],flowEnded:true,cxb:{},exercise:false,startedAt:0},
   {checked:{},verified:{},vgaps:{},counters:{},timers:{},events:[{id:'e1',t:5,ref:null,voidAt:null}],nav:['b1'],navSeq:[1],flowEnded:false,cxb:{},exercise:false,startedAt:0}],
];
const out = await p.evaluate(({plis, diffs}) => {
  const T = window.__ac_test__;
  const roles = ['lead','scribe','viewer','autre'];
  const kinds = ['sig','check','uncheck','verify','gap','counter','timer_arm','timer_stop','timer_reset','mark','mark_void','nav','flow_end','cx',
    'presence','detach','offline_mark','handoff','end','session_start','inconnu'];
  const can = roles.map(r => kinds.map(k => T.shareCan(r, k)));
  const codes = ['ABCD-EFGH','abcd efgh','ABCDEFG','ABCDEFGHJ','ABCD0FGH','I1O0ABCD','2345-6789','zz99zz99','']
    .map(c => [c, T.shareCodeValid(c)]);
  return { plis: plis.map(ev => ({ ev, pli: T.shareFold(ev) })), diffs: diffs.map(([a, bb]) => ({ a, b: bb, out: T.shareDiff(a, bb) })),
    roles, kinds, can, codes };
}, { plis, diffs });
fs.writeFileSync('natif/AidesKit/Tests/AidesMoteurTests/vecteurs-partage.json', JSON.stringify(out, null, 1));
console.log('vecteurs-partage.json :', out.plis.length, 'plis,', out.diffs.length, 'différences');
await b.close();
