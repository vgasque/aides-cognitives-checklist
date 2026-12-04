/* AUDIT — PILE DE RETOUR + MENU ⋯ (ex-« mode lecteur », v4.28.0 → v5.0.0).
   LE MODE LECTEUR A ÉTÉ RETIRÉ AU LOT T14 ; ce harnais NE DISPARAÎT PAS AVEC LUI, et c'est la
   règle 14 appliquée dans le bon sens : sur ses quatorze contrôles, SIX ne mesuraient pas le
   lecteur. Ils restent, et ils sont tout ce qui les vérifie —
     · MENU ⋯ : l'ordre ECAM (conduite → session → gestion → export → danger), la normalisation
       des séparateurs (jamais en tête, jamais doublés), et le fait que deux entrées voisines ne
       portent JAMAIS le même dessin (ladder ≠ flow, archive ≠ history) ;
     · PILE DE RETOUR fiche → fiche : le « ‹ » porte le TITRE de l'origine et y ramène, la garde
       anti double-tap de 700 ms empêche deux taps nerveux de traverser deux niveaux, et passé la
       fenêtre de garde on ressort vers la bibliothèque.
   Supprimer ce fichier avec le lecteur aurait donc emporté six invariants sans rapport — c'est
   exactement la « purge à moitié faite » que la doctrine nomme, à l'envers. */
import { serveApp, moteur, NOM_MOTEUR, ROOT , items, amorce, ouvrirFiche, demarrerSession } from './harness.mjs';

const { port, srv } = await serveApp();
const br=await moteur().launch();const p=await br.newPage({viewport:{width:1000,height:950},deviceScaleFactor:2});
let ok=0,ko=0;const t=(n,c,d)=>{if(c){ok++;console.log('  ✓ '+n);}else{ko++;console.log('  ✗ '+n+(d?' — '+d:''));}};
p.on('pageerror',e=>{ko++;console.log('  ✗ ERREUR PAGE : '+e.message);});
await p.goto(`http://localhost:${port}/index.html`);
await amorce(p);
await p.evaluate(async()=>{const f=fiches.find(x=>/Arr.t cardiaque/.test(x.title));window.__fid=f.id;
 window.__oid=fiches.find(x=>x.id!==f.id).id;
 f.blocks.push({id:'cxL',kind:'do',title:'Laryngospasme — gestes',items:['Arrêter la stimulation','O2 pur'].map(x=>v4MakeItem(uid('i'),'do',x)),next:null});
 f.excursions=[{label:'Laryngospasme',target:'cxL'}];
 openRead(f.id);await new Promise(r=>setTimeout(r,400));});
console.log('=== menu ⋯ : ordre + icônes ===');
const m=await p.evaluate(async()=>{
 document.getElementById('hdrMore').click();await new Promise(r=>setTimeout(r,250));
 const kids=[...document.getElementById('moreMenu').children];
 const rows=kids.map(x=>x.classList.contains('mm-sep')?'—':x.textContent.replace(/\s+/g,' ').trim());
 document.dispatchEvent(new KeyboardEvent('keydown',{key:'Escape',bubbles:true}));await new Promise(r=>setTimeout(r,150));
 const ix=re=>rows.findIndex(x=>re.test(x));
 return {rows,noLeadSep:rows[0]!=='—',noDblSep:!rows.some((x,i)=>x==='—'&&rows[i-1]==='—'),
  /* A964 (lot v6.5, renverse A909 et A917 pour le menu) : avant la session, cinq rangées à plat — « Modifier » en tête,
     puis Partager, Ajouter à une collection, « Exporter… », « Plus › » ; ni tuiles, ni « Thème », ni rangée d'exercice,
     ni pli « L’aide › », ni « Complication ». */
  ordre:ix(/^Complication/)<0&&ix(/^L’aide/)<0&&ix(/Se repérer|Schéma|^Thème|S’entraîner|Exercice/)<0
    &&ix(/^Modifier/)===0&&ix(/^Modifier/)<ix(/Partager la session/)&&ix(/Partager la session/)<ix(/^Ajouter à une collection/)
    &&ix(/^Ajouter à une collection/)<ix(/^Exporter…/)&&ix(/^Exporter…/)<ix(/^Plus/)&&rows.filter(x=>x!=='—').length===5,
  icons:uiIcon('ladder')!==uiIcon('flow')&&uiIcon('archive')!==uiIcon('history')&&uiIcon('ladder').includes('svg')&&uiIcon('archive').includes('svg')};});
t('avant la session : Modifier < Partager < Collection < « Exporter… » < « Plus › » — cinq rangées, ni tuile ni pli « L’aide › » (A964)', m.ordre, JSON.stringify(m.rows));
t('séparateurs normalisés (jamais en tête, jamais doublés)', m.noLeadSep&&m.noDblSep);
t('icônes distinctes : ladder ≠ flow, archive ≠ history', m.icons);
console.log('=== pile de retour + garde double-tap ===');
const r5=await p.evaluate(async()=>{
 const A=fiches.find(x=>x.id===window.__fid);
 openRel(window.__oid);await new Promise(r=>setTimeout(r,400));
 const lbl=document.getElementById('hdrBackLbl').textContent;
 const hb=document.getElementById('hdrBack');
 /* LA GARDE SE LIT AU MOMENT DES TAPS (v5.111.2, deux rouges en CI, PR #83 et #84) : `.guarded` vit 700 ms à partir du
    premier tap. Lue 400 ms APRÈS le troisième, elle tombait au-delà des 700 ms sur un runner lent — la marque était
    partie, à bon droit, et le témoin rougissait sur une horloge, pas sur l'application. Elle se lit donc juste après les
    taps ; si même ce moment dépasse 700 ms (machine saturée), son absence est le comportement attendu. */
 const t0=performance.now();
 hb.click();await new Promise(r=>setTimeout(r,150));hb.click();hb.click();   // horloge : 150 ms, le rythme d'un double tap nerveux
 const garde=document.getElementById('hdrBack').classList.contains('guarded'),tg=Math.round(performance.now()-t0);
 await new Promise(r=>setTimeout(r,400));
 const apres={vue:state.view,surOrigine:!!(state.fiche&&state.fiche.id===window.__fid),guard:garde||tg>=700,tg};
 await new Promise(r=>setTimeout(r,800));
 document.getElementById('hdrBack').click();await new Promise(r=>setTimeout(r,400));
 return {lblA:A.title,lbl,apres,fin:state.view};});
t('« ‹ » porte le TITRE de la fiche d’origine', r5.lbl===r5.lblA, r5.lbl);
t('triple tap nerveux : on est sur l’ORIGINE, jamais à la bibliothèque (garde 700 ms + .guarded)',
  r5.apres.vue==='read'&&r5.apres.surOrigine&&r5.apres.guard, JSON.stringify(r5.apres));
t('après la fenêtre de garde, « ‹ » sort vers la bibliothèque (pile vidée)', r5.fin==='library');
console.log('=== retour SYSTÈME : une entrée d’historique par niveau (A430) ===');
/* La capture que Safari (et le retour prédictif d'Android) fait glisser est celle de l'entrée
   d'historique : la pile doit donc COMPTER les niveaux à l'écran, à chaque pas. */
const hs=()=>p.evaluate(()=>({v:state.view,d:history.state&&history.state.d,L:_histLevels(),fid:state.fiche&&state.fiche.id,mod:_openModals().length}));
const retour=async()=>{await p.evaluate(()=>history.back());await p.waitForTimeout(950);return hs();};
await p.evaluate(()=>{state.view='library';render();});await p.waitForTimeout(300);
await p.evaluate(()=>{openRead(window.__fid);openRel(window.__oid);openAuth();});await p.waitForTimeout(400);
const h0=await hs();
t('A → lien B → fenêtre : trois entrées, une par niveau', h0.d===3&&h0.L===3, JSON.stringify(h0));
const [A,B]=await p.evaluate(()=>[window.__fid,window.__oid]);
const h1=await retour(),h2=await retour(),h3=await retour();
t('retour ×3 : fenêtre fermée, puis B → A, puis l’accueil — pile alignée à chaque pas',
  h1.mod===0&&h1.fid===B&&h1.d===2&&h2.fid===A&&h2.d===1&&h3.v==='library'&&h3.d===0, JSON.stringify([h1,h2,h3]));
await p.evaluate(()=>{openRead(window.__fid);openAuth();});await p.waitForTimeout(300);
await p.evaluate(()=>_topModal().querySelector('.ai-x').click());await p.waitForTimeout(600);
const h4=await hs();
t('fermer par ✕ retire l’entrée (le retour suivant ne tombe pas à vide)', h4.d===1&&h4.L===1&&h4.mod===0, JSON.stringify(h4));
const h5=await retour();await p.evaluate(()=>history.forward());await p.waitForTimeout(950);const h6=await hs();
t('geste AVANT : rien ne se rouvre, l’historique redescend', h5.v==='library'&&h6.v==='library'&&h6.d===0, JSON.stringify(h6));
/* (v5.30, A354 : le témoin « pile du QUAI » — Tout voir → Consulter → Un bloc — est parti avec la colonne
   Consulter du cockpit et sa touche ; « Un bloc » est désormais le seul retour du quai.) */
await p.close();
console.log('=== retour SYSTÈME au TÉLÉPHONE (390 px) — socle du lot 4 de la refonte (A504, A510 §2) ===');
/* Jusqu'ici la pile n'était jouée qu'à 1000 px. A517 (lot 4) : au téléphone, Sessions et Moi sont des ONGLETS —
   comme sur iOS, un onglet n'est PAS un niveau de retour (A510 §2) ; Administration, ouverte depuis Moi, reste une
   page-fenêtre et compte un niveau.
   Changé sciemment (A514 l'annonçait) : avant, chacune était une page-fenêtre d'un niveau. Depuis une aide, Moi
   reste une fenêtre (l'accueil n'est pas à l'écran). */
{const q=await br.newPage({viewport:{width:390,height:844},hasTouch:true,isMobile:true});
 q.on('pageerror',e=>{ko++;console.log('  ✗ ERREUR PAGE : '+e.message);});
 await q.goto(`http://localhost:${port}/index.html`);await amorce(q);
 /* `AC_RETOUR_ESSAI=1` : la pile n'est plus synchronisée — ce témoin DOIT rougir (preuve d'échec). */
 if(process.env.AC_RETOUR_ESSAI==='1')await q.evaluate(()=>{window._histSync=function(){};});
 // Un retour sans entrée quitte l'app : la lecture le dit (« sorti ») au lieu de planter.
 const hq=()=>q.evaluate(()=>({v:state.view,t:homeTab(),d:history.state&&history.state.d,L:_histLevels(),mod:_openModals().length})).catch(()=>({v:'sorti'}));
 const rq=async()=>{await q.evaluate(()=>history.back()).catch(()=>{});await q.waitForTimeout(950);return hq();};
 await q.evaluate(()=>openSessHist());await q.waitForTimeout(400);
 const s0=await hq();
 // A987 : « Sessions » n'est plus un onglet — une page ouverte depuis l'accueil, donc UN niveau, que le retour défait.
 t('390 · Sessions est une page de l’accueil : aucune fenêtre, UN niveau de retour (A987)', s0.mod===0&&s0.t==='sessions'&&s0.L===1&&s0.d===1, JSON.stringify(s0));
 const s1=await rq();
 t('390 · retour depuis Sessions : l’accueil, pile vidée', s1.v==='library'&&s1.t==='aides'&&s1.L===0&&!(s1.d>0), JSON.stringify(s1));
 await q.evaluate(()=>openAuth());await q.waitForTimeout(400);
 const m0=await hq();
 t('390 · Moi : idem', m0.mod===0&&m0.t==='me'&&m0.L===0&&!(m0.d>0), JSON.stringify(m0));
 await q.evaluate(()=>openAdmin&&openAdmin());await q.waitForTimeout(500);
 const d0=await hq(),d1=await rq();
 t('390 · Administration depuis Moi : une fenêtre d’un niveau, le retour ramène à l’onglet Moi', d0.mod===1&&d0.d===1&&d1.mod===0&&d1.t==='me'&&d1.d===0&&d1.v==='library', JSON.stringify([d0,d1]));
 await q.evaluate(()=>setHomeTab('aides'));await q.waitForTimeout(300);
 if((await hq()).v==='sorti'){await q.goto(`http://localhost:${port}/index.html`);await q.waitForFunction(()=>!document.querySelector('.boot-load'));if(process.env.AC_RETOUR_ESSAI==='1')await q.evaluate(()=>{window._histSync=function(){};});}
 await ouvrirFiche(q,/Arrêt cardiaque/);await q.waitForTimeout(300);
 await q.evaluate(()=>openAuth());await q.waitForTimeout(400);
 const a0=await hq(),a1=await rq(),a2=await rq();
 t('390 · aide puis Moi : deux niveaux, défaits dans l’ordre (fenêtre, puis l’aide)', a0.d===2&&a1.mod===0&&a1.v==='read'&&a2.v==='library'&&a2.d===0, JSON.stringify([a0,a1,a2]));
 await q.close();}
console.log('=== retour SYSTÈME : un parcours d’historique EN RETARD ne fait pas reculer deux fois (A563) ===');
/* Sous charge, le parcours de `history.go` peut arriver après le filet de 1 s : l'ancien filet le
   croyait perdu, relançait `history.go`, et l'app sortait de son document (vu en audit, pool 6 sur
   4 cœurs : « Execution context was destroyed »). Le retard est SIMULÉ en différant `history.go` —
   c'est le navigateur qui tarde, pas la page : un thread principal bloqué retarde les deux à la fois
   et ne reproduit rien (mesuré). */
{const q=await br.newPage({viewport:{width:1000,height:950}});
 q.on('pageerror',e=>{ko++;console.log('  ✗ ERREUR PAGE : '+e.message);});
 let charges=0;q.on('domcontentloaded',()=>charges++);
 await q.goto(`http://localhost:${port}/index.html`);await amorce(q);
 const c0=charges;
 for(const retard of [1200,2500]){
   await q.evaluate(async r=>{const g=window.__acGo||(window.__acGo=history.go.bind(history));window.__goN=0;
     history.go=n=>{window.__goN++;setTimeout(()=>g(n),r);};
     openCatMgr();await new Promise(x=>setTimeout(x,400));   // A606 : la porte de la colonne a déménagé au catalogue ; c'est la fenêtre qui compte
     window.__ouvert=_histLevels();_topModal().querySelector('.ai-x').click();},retard);
   await q.waitForTimeout(retard+1500);
   const h=await q.evaluate(()=>({ouvert:window.__ouvert,d:history.state&&history.state.d,L:_histLevels(),go:window.__goN,app:typeof fiches!=='undefined'})).catch(()=>({app:false}));
   t(`parcours différé de ${retard} ms : UN seul recul, l’app reste sur son document, pile alignée`,
     h.app&&h.ouvert===1&&charges===c0&&h.go===1&&h.d===0&&h.L===0, JSON.stringify({...h,url:q.url(),charges:charges-c0}));
   if(!h.app)break;}
 await q.close();}
console.log('=== retour SYSTÈME : le filet d’un parcours déjà arrivé ne relance pas le suivant (A657) ===');
/* Vu en CI (doctrine « aucun rognage », 390 px) : la fermeture de l'écran d'accueil lance un premier
   `history.go` ; son filet échoit 1 s plus tard, PENDANT le parcours de la fermeture du Plan, encore
   en route. Il lisait `_hSkip` (celui du second parcours) et une profondeur « changée », se recalait
   et relançait `history.go` : double recul, l'aide se refermait (`state.fiche` nul). Reproduit en
   calant la seconde fermeture ~900 ms après le premier parcours, et en différant la seconde seule. */
{const q=await br.newPage({viewport:{width:1000,height:950}});
 q.on('pageerror',e=>{ko++;console.log('  ✗ ERREUR PAGE : '+e.message);});
 await q.goto(`http://localhost:${port}/index.html`);await amorce(q);
 const h=await q.evaluate(async()=>{const wt=m=>new Promise(r=>setTimeout(r,m));
   const g=window.__acGo||(window.__acGo=history.go.bind(history));let n=0,t1=0;
   history.go=k=>{n++;if(n===1){t1=performance.now();g(k);}else setTimeout(()=>g(k),400);};
   openCatMgr();await __acCalme(400);_topModal().querySelector('.ai-x').click();await __acCalme(100);   // 1er parcours, immédiat
   if(!t1)return {err:'aucun history.go à la fermeture de la fenêtre'};
   openRead(fiches[0].id);await __acCalme(150);openPlanSheet();await __acCalme(150);
   const due=t1+900-performance.now();if(due>0)await wt(due);
   document.getElementById('planX').click();                                              // 2ᵈ parcours, en route quand le filet du 1er échoit
   await wt(2000);   // horloge : laisser échoir le filet du 1er parcours (1 s) puis arriver le 2ᵈ (+ 0,4 s)
   return {go:n,view:state.view,fiche:!!state.fiche,d:history.state&&history.state.d,L:_histLevels(),tard:Math.round(performance.now()-t1)};});
 t('fermer une feuille ~0,9 s après une autre fermeture, parcours lent : UN seul recul, l’aide reste ouverte, pile alignée',
   !h.err&&h.go===2&&h.view==='read'&&h.fiche&&h.d===h.L&&h.L===1, JSON.stringify(h));
 await q.close();}
await br.close();srv.close();
console.log(`\n${ok}/${ok+ko} OK${ko?` — ${ko} ÉCHEC(S)`:''}`);process.exit(ko?1:0);
