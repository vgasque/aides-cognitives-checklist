/* AUDIT — COMPLICATIONS « À TOUT MOMENT » (v4.26.x). Entrée PAR L'ÉVÉNEMENT, modèle QRH : UN
   déclencheur constant (« ⚡ Complication(s) ») ouvre un INDEX par événement — pas un bouton par
   urgence. Excursion tracée, « Terminer » supprimé pendant, RETOUR nommé toujours actif (retour
   sur le passage interrompu, coches gardées, carte ⚡ rangée juste avant — A333, v5.27.0 ; la
   doctrine « cases neuves » d'A126 est renversée), sections « À tout moment » hors numérotation,
   cible externe = autre aide, zéro chrome sans déclaration, sélecteur filtrable de l'éditeur. */
import { serveApp, moteur, NOM_MOTEUR, ROOT , items, amorce, ouvrirFiche, demarrerSession } from './harness.mjs';

const { port, srv } = await serveApp();
const br=await moteur().launch();const p=await br.newPage({viewport:{width:1000,height:950},deviceScaleFactor:2});
let ok=0,ko=0;const t=(n,c,d)=>{if(c){ok++;console.log('  ✓ '+n);}else{ko++;console.log('  ✗ '+n+(d?' — '+d:''));}};
p.on('pageerror',e=>{ko++;console.log('  ✗ ERREUR PAGE : '+e.message);});
await p.goto(`http://localhost:${port}/index.html`);
await amorce(p);
await p.evaluate(()=>{const f=fiches.find(x=>/Arr.t cardiaque/.test(x.title));
 f.blocks.push({id:'cxL',kind:'do',title:'Laryngospasme — gestes',items:['Arrêter la stimulation','⚠ PPC + subluxation mandibulaire','Approfondir la sédation'].map(x=>v4MakeItem(uid('i'),'do',x)),next:null});
 const autre=fiches.find(x=>x.id!==f.id);
 f.excursions=[{label:'Laryngospasme',target:'cxL'},{label:'Anaphylaxie',target:autre.id}];
 window.__autre=autre.id;window.__acr=f.id;});
await ouvrirFiche(p,/Arr.t cardiaque/);
await demarrerSession(p);
console.log('=== déclencheur constant + index ===');
const d1=await p.evaluate(async()=>{
 /* v5.6 : le déclencheur ⚡︎ est une TOUCHE DU DOCK, à position constante, et l'index est le
    VOLET qu'elle ouvre. La doctrine mesurée est inchangée — UN objet à index plutôt qu'un bouton
    par urgence, des rangées qui annoncent la destination, aucune fenêtre qui couvre. */
 const btns=[...document.querySelectorAll('#sessionDock #cxKey')].filter(b=>!b.hidden);
 const lbl=btns.map(b=>b.textContent.replace(/\s+/g,' ').trim());
 btns[0].click();await new Promise(r=>setTimeout(r,350));
 const rows=[...document.querySelectorAll('#dockSheet .ds-row')].map(x=>x.textContent.replace(/\s+/g,' ').trim());
 const destSvg=[...document.querySelectorAll('#dockSheet .ds-row .ds-dest')].map(x=>!!x.querySelector('svg'));   // A1414 : le ↗ est le tracé `link`
 const on=!document.getElementById('dockSheet').hidden;
 const couvre=[...document.querySelectorAll('.ai-modal.on')].length;
 /* ⚠ ON RE-INTERROGE LE DOM : le volet peut avoir re-rendu le journal — le bouton d'avant serait
    un nœud DÉTACHÉ, le cliquer ne ferait rien et le témoin mesurerait l'état inchangé. */
 document.querySelector('#cxKey').click();await new Promise(r=>setTimeout(r,300));
 return {nb:btns.length,lbl,rows,destSvg,on,couvre,ferme:document.getElementById('dockSheet').hidden};});
t('UN SEUL bouton, mot constant + compte',
  d1.nb===1&&/^2\s*Complication$/.test(d1.lbl[0]), JSON.stringify(d1.lbl));   // A571 : « Complication » (A1641) + le nombre en pastille sur l'éclair (textContent : « 2Complication »)
t('l’index liste les 2 événements en grandes rangées',
  d1.rows.length===2&&/Laryngospasme/.test(d1.rows[0])&&/Anaphylaxie/.test(d1.rows[1]), JSON.stringify(d1.rows));
/* ⚠ L'INDEX EST UN VOLET, PAS UNE FENÊTRE (v5.0.0, audit design ; v5.6 : il monte du dock) :
   mesurée, la fenêtre couvrait 38 % de l'écran à 320 px pendant un soin. Un volet est aussi un
   index unique — la doctrine QRH porte sur l'objet, pas sur la modalité. */
t('… et il ne COUVRE rien (volet, pas fenêtre)', d1.couvre===0, `${d1.couvre} fenêtre(s) ouverte(s)`);
t('… re-taper la touche le referme (V1)', d1.ferme===true, JSON.stringify({ferme:d1.ferme}));
/* BIFURCATION ANNONCÉE : chaque rangée dit sa DESTINATION avant le tap — « → bloc n · retour ↩ »
   pour une cible interne, « ↗ » pour une aide externe. On sait où l'on va, et qu'on reviendra. */
t('la cible externe annonce ce qu’elle ouvre (↗, tracé depuis A1414)',
  d1.destSvg[1]===true&&/ouvre une autre aide/.test(d1.rows[1]), JSON.stringify(d1.rows[1]));
t('la cible interne annonce sa destination ET son retour',
  /→/.test(d1.rows[0])&&/retour/.test(d1.rows[0]), JSON.stringify(d1.rows[0]));
t('re-presser le déclencheur referme l’index', d1.ferme);
/* A337 (v5.28) : EN SESSION LE MENU NE RÉPÈTE PAS LE DOCK — la touche ⚡ du quai est constante,
   la rangée « Complications (2) » du menu ⋯ n'existe donc plus qu'AVANT la session. */
const dm=await p.evaluate(()=>{document.getElementById('hdrMore').click();
 const rows=[...document.querySelectorAll('#moreMenu .mm-row')].map(x=>x.textContent.replace(/\s+/g,' ').trim());
 document.getElementById('hdrMore').click();
 return {menu:rows.filter(x=>/Complication/.test(x)),dock:!document.getElementById('cxKey').hidden};});
t('menu ⋯ en session : AUCUNE rangée Complication — le dock la porte (A337)', dm.menu.length===0&&dm.dock===true, JSON.stringify(dm));
console.log('=== entrée / excursion / retour ===');
const d2=await p.evaluate(async()=>{
 /* Une coche AVANT l'évènement : A333 mesure qu'elle survit au retour. */
 {const li=document.querySelector('.ov-block.cur ol.steps li:not(.done)');if(li)li.click();}await new Promise(r=>setTimeout(r,250));
 {const b=document.querySelector('#cxKey');if(b)b.click();}await new Promise(r=>setTimeout(r,300));
 [...document.querySelectorAll('#dockSheet .ds-row')].find(x=>/Laryngo/.test(x.textContent)).click();
 await new Promise(r=>setTimeout(r,450));
 const cur=document.querySelector('.ov-block.cur');
 return {bout:state.nav[state.nav.length-1],tag:!!cur.querySelector('.cx-tag'),
  pastille:!!cur.querySelector('.ov-n .bolt')&&!/\d/.test(cur.querySelector('.ov-n').textContent),terminer:!!cur.querySelector('[data-ovend]'),
  reprendre:(cur.querySelector('[data-cxback]')||{}).textContent||null};});
t('l’événement entre au bout du journal', d2.bout==='cxL');
t('passage marqué « ⚡ complication », pastille ⚡ (icône `bolt`, sans numéro)', d2.tag&&d2.pastille===true, JSON.stringify(d2));
t('« Terminer l’algorithme » supprimé pendant l’excursion', d2.terminer===false);
t('« ↩ Reprendre » nomme le bloc interrompu', !!d2.reprendre&&/Reprendre/.test(d2.reprendre), ''+d2.reprendre);
/* A333 (v5.27.0, décision de l'auteur — renverse A126) : « Reprendre » RAMÈNE le passage
   interrompu au bout du journal (même visite, mêmes coches) et la carte ⚡ se range juste avant
   lui ; plus de second passage vide sous un ancien replié. */
const d3=await p.evaluate(async()=>{const n=state.nav.length;
 const iq=state.nav[n-2],sq=state.navSeq[n-2];           // le passage interrompu, replié
 const coches=k=>Object.keys(state.checked).filter(x=>x.startsWith(k+':')&&state.checked[x]).length;
 const avant=coches(sq);
 document.querySelector('[data-cxback]').click();await new Promise(r=>setTimeout(r,450));
 const cards=[...document.querySelectorAll('.ov-block')];const cur=document.querySelector('.ov-block.cur');
 return {meme:state.nav.length===n,bout:state.nav[n-1]===iq&&state.navSeq[n-1]===sq,coches:coches(sq)===avant&&avant>0,
  ouvert:!!cur&&!cur.classList.contains('closed')&&cur.dataset.ovb===iq,
  avantLui:cards.length>=2&&!!cards[cards.length-2].querySelector('.ov-n .bolt')/* A1473 : la carte repliée se marque par sa tuile ⚡ */,
  unSeul:cards.filter(c=>c.dataset.ovb===iq).length===1,cartes:cards.length>=2};});
t('Reprendre = RETOUR sur le passage interrompu, même visite, aucun passage neuf (A333)', d3.meme&&d3.bout, JSON.stringify(d3));
t('… ses coches d’avant l’évènement sont gardées', d3.coches, JSON.stringify(d3));
t('… il est le bout, ouvert, seul de son bloc, la carte ⚡ juste avant lui', d3.ouvert&&d3.avantLui&&d3.unSeul, JSON.stringify(d3));
t('l’excursion reste tracée (cartes conservées)', d3.cartes);
const d4=await p.evaluate(async()=>{const n0=state.nav.filter(x=>x==='cxL').length;
 document.querySelector('#cxKey').click();await new Promise(r=>setTimeout(r,300));
 [...document.querySelectorAll('#dockSheet .ds-row')].find(x=>/Laryngo/.test(x.textContent)).click();
 await new Promise(r=>setTimeout(r,400));
 return state.nav.filter(x=>x==='cxL').length>n0;});
t('un événement qui SE REPRODUIT = nouveau passage', d4);
console.log('=== bloc de DÉCISION courant (limite v4.26.0 levée) ===');
const d5=await p.evaluate(async()=>{
 document.querySelector('[data-cxback]').click();await new Promise(r=>setTimeout(r,400));
 document.querySelectorAll('.ov-block.cur ol.steps li:not(.done)').forEach(li=>li.click());await new Promise(r=>setTimeout(r,250));
 const nb=document.querySelector('.ov-block.cur [data-ovnext]');if(nb)nb.click();await new Promise(r=>setTimeout(r,450));
 const cur=document.querySelector('.ov-block.cur');
 /* v5.6 : le déclencheur ⚡︎ a quitté la carte pour le DOCK — la propriété mesurée reste la
    même (« il existe aussi quand le bloc courant est une décision »), seule son adresse change :
    il est désormais à position CONSTANTE, ce qui la renforce plutôt qu'il ne l'affaiblit. */
 const k=document.getElementById('cxKey');
 return {dec:cur.classList.contains('dec'),btn:!!k&&!k.hidden};});
t('le déclencheur vit AUSSI sur un bloc de décision courant', d5.dec&&d5.btn, JSON.stringify(d5));
console.log('=== échelle / statique / externe / sans ===');
/* A388/A389 : « À TOUT MOMENT » FERME LE PARCOURS, dans ses trois lieux (colonne, carte d'entrée, feuille
   « Se repérer ») — l'onglet « Parcours » de « Tout voir » qui la portait a vécu. Deux invariants : la section
   EXISTE, une rangée par complication, avec un éclair et SANS numéro ; et le tronc numéroté n'est pas
   pollué par son bloc. (Les sélecteurs d'avant visaient l'Échelle purgée en A376 : ils passaient à vide.) */
const d6=await p.evaluate(async()=>{const w=m=>new Promise(r=>setTimeout(r,m));
 const lad=document.querySelector('.read-plan .pf-flat,.read-side .pf-flat');
 const lire=r=>({exc:r?r.querySelectorAll('.pf-row.exc').length:0,
   sec:r?[...r.querySelectorAll('.pf-segl')].some(x=>/tout moment/i.test(x.textContent)):false,
   numero:r?[...r.querySelectorAll('.pf-row.exc .pf-badge')].some(x=>/\d/.test(x.textContent)):true,
   pollue:r?[...r.querySelectorAll('.pf-row:not(.exc) .pf-title')].some(x=>/Laryngo/.test(x.textContent)):true});
 const colonne=lire(lad);
 openPlanSheet();await w(500);
 const feuille=lire(document.querySelector('#planModal .pf-flat'));
 closePlanSheet();await w(300);
 return {colonne,feuille};});
t('colonne : « À tout moment » ferme la liste, une rangée ⚡ sans numéro, tronc non pollué',
  d6.colonne.sec&&d6.colonne.exc===1&&!d6.colonne.numero&&!d6.colonne.pollue, JSON.stringify(d6.colonne));
t('« Tout voir » › Liste (feuille, ex-« Se repérer ») : idem', d6.feuille.sec&&d6.feuille.exc===1&&!d6.feuille.numero&&!d6.feuille.pollue, JSON.stringify(d6.feuille));
const d7=await p.evaluate(async()=>{const w=m=>new Promise(r=>setTimeout(r,m));
 document.getElementById('allBtn').click();await w(600);
 /* On s'assure d'être sur « Page » (l'onglet survit à la fermeture de « Tout voir »). */
 {const pg=document.querySelector('[data-alltab="page"]');if(pg)pg.click();}await w(600);
 /* ⚠ CE TÉMOIN A CHANGÉ DE PORTEUR, PAS D'OBJET (lot Page, v5.10.0). La section « ⚡ À tout
    moment » vivait en PIED du tableau, sous une bande-intertitre ; depuis la feuille, une
    complication n'est plus la suite de l'algorithme — c'est ce qui peut survenir pendant qu'on
    le déroule, donc elle vit dans la COLONNE DE RÉFÉRENCE, à côté des surveillances. Ce qui est
    mesuré reste la PROPRIÉTÉ : elle est là, elle porte ⚡ et non un numéro de séquence (le
    numéroter la ferait lire comme « l'étape d'après », défaut mesuré en v4.26.0), et elle est
    HORS de la grille de l'algorithme. */
 const cell=document.querySelector('.sv-ref .sv-cell.sv-cx');
 return {ref:!!cell,horsGrille:!document.querySelector('.sv-algo .sv-cx'),
   num:cell?(cell.querySelector('.sv-n .bolt')?'⚡':cell.querySelector('.sv-n').textContent.trim()):null};});
t('Statique : la complication vit dans la colonne de référence, sans numéro (⚡)',
  d7.ref&&d7.horsGrille&&d7.num==='⚡', JSON.stringify(d7));
/* LE SCHÉMA DIT AUSSI « À TOUT MOMENT » (v5.0.9). Il était la SEULE des quatre vues de structure
   où une cible de complication se dessinait comme un bloc d'étapes ordinaire — donc comme l'étape
   d'après, le défaut mesuré en v4.26.0. On mesure la PROPRIÉTÉ (le nœud se distingue par un mot
   ET par le registre, et les autres nœuds ne l'empruntent pas), jamais la valeur d'un hex isolé —
   un témoin qui figerait la teinte rougirait sur un changement de token qui serait juste. */
const dsvg=await p.evaluate(async()=>{const w=m=>new Promise(r=>setTimeout(r,m));
 {const sc=document.querySelector('[data-alltab="schema"]');if(sc)sc.click();}await w(700);
 const svg=document.querySelector('#allSheet .flow-scroll svg')||document.querySelector('.flow-scroll svg');
 if(!svg)return {err:'pas de svg'};
 const lire=g=>({lab:g.getAttribute('aria-label')||'',
   mots:[...g.querySelectorAll('text')].map(t=>t.textContent).join(' | '),
   bd:(g.querySelector('.fn-bd')||{getAttribute:()=>null}).getAttribute('stroke')});
 const tous=[...svg.querySelectorAll('.fnode')].map(lire);
 const cx=tous.find(n=>/Laryngospasme/.test(n.lab)),autres=tous.filter(n=>!/Laryngospasme/.test(n.lab));
 return {n:tous.length,cx,autresCadres:[...new Set(autres.map(a=>a.bd))],
   autresMots:autres.filter(a=>/TOUT MOMENT/.test(a.mots)).length};});
t('… et le contrôle RENCONTRE SON CAS (le nœud existe dans le schéma)', !!(dsvg.cx), JSON.stringify(dsvg&&dsvg.err));
t('Schéma : la cible ⚡ porte « À TOUT MOMENT » en toutes lettres', !!(dsvg.cx&&/TOUT MOMENT/.test(dsvg.cx.mots)), JSON.stringify(dsvg.cx&&dsvg.cx.mots));
t('… et l’annonce au lecteur d’écran le dit aussi', !!(dsvg.cx&&/tout moment/i.test(dsvg.cx.lab)), JSON.stringify(dsvg.cx&&dsvg.cx.lab));
t('… son cadre passe au registre ALERTE, les autres NON', !!(dsvg.cx&&dsvg.cx.bd&&!dsvg.autresCadres.includes(dsvg.cx.bd)), JSON.stringify({cx:dsvg.cx&&dsvg.cx.bd,autres:dsvg.autresCadres}));
t('… et aucun autre nœud n’emprunte le mot', dsvg.autresMots===0, ''+dsvg.autresMots);
const d8=await p.evaluate(async()=>{
 document.getElementById('allBtn').click();await new Promise(r=>setTimeout(r,500));
 document.querySelector('#cxKey').click();await new Promise(r=>setTimeout(r,300));
 [...document.querySelectorAll('#dockSheet .ds-row')].find(x=>/Anaphyl/.test(x.textContent)).click();
 await new Promise(r=>setTimeout(r,500));
 return {ouvert:state.fiche&&state.fiche.id===window.__autre};});
t('cible EXTERNE : ouvre l’autre aide', d8.ouvert, JSON.stringify(d8));
const d9=await p.evaluate(async()=>{const f2=fiches.find(x=>x.id===window.__autre);f2.excursions=[];
 render();await new Promise(r=>setTimeout(r,400));
 const k=document.getElementById('cxKey');
 return {btn:(k&&!k.hidden)?1:0,sec:document.querySelectorAll('main .pf-row.exc').length};});   // A389 : la rangée ⚡ du parcours (la feuille refermée garde son contenu : on mesure la page)
t('fiche SANS complications : zéro chrome ⚡', d9.btn===0&&d9.sec===0, JSON.stringify(d9));
console.log('=== éditeur : sélecteur filtrable à deux groupes ===');
const d10=await p.evaluate(async()=>{
 openEdit(window.__autre);await new Promise(r=>setTimeout(r,450));
 /* v4.70.1 : la sonde cliquait `#addCx`, l'un des SIX boutons d'ajout que la v4.65.0 a
    remplacés par UNE porte « ＋ Bloc · décision · minuteur… ». Elle plantait donc depuis, et
    comme `npm run audit` chaîne les harnais par `&&`, elle emportait les CINQ suivants avec
    elle. On passe désormais par la porte réelle — c'est le chemin de l'auteur. */
 document.getElementById('edAddOpen').click();await new Promise(r=>setTimeout(r,350));
 document.querySelector('#edAddBody [data-edadd="cx"]').click();await new Promise(r=>setTimeout(r,400));
 /* A938 : la complication créée ouvre SA FEUILLE ; la cible y est le sélecteur « Ouvre » (`[data-tmscible]`). */
 const row=document.querySelector('#tmSetModal.on [data-tmscible]');if(!row)return {row:false};
 row.click();await new Promise(r=>setTimeout(r,350));
 // A641 : le sélecteur est un choix d'openPickMenu (feuille au téléphone), plus une fenêtre centrée.
 const m=[...document.querySelectorAll('.popmenu')].find(x=>x.getClientRects().length&&x.querySelector('[data-pickopt]'));
 const heads=m?[...m.querySelectorAll('.mm-head')].map(x=>x.textContent):[];
 const titre=m?(m.querySelector('.mm-title')||{}).textContent||'':'';
 const filtre=!!(m&&m.querySelector('.catmenu-filter'));
 const first=m&&m.querySelector('[data-pickopt]');const pickId=first?first.dataset.pickopt:'';if(first)first.click();
 await new Promise(r=>setTimeout(r,350));
 const btn=document.querySelector('#tmSetBody [data-tmscible]');
 const res={row:true,heads,titre,filtre,cible:state.draft.excursions[0].target===pickId,
  nom:btn?btn.textContent.trim():null,modalFermee:![...document.querySelectorAll('.popmenu')].some(x=>x.getClientRects().length&&x.querySelector('[data-pickopt]')),
  feuille:document.getElementById('tmSetModal').classList.contains('on')};
 // … et la rangée résumée de la page, relue derrière la feuille, dit où la complication mène.
 document.querySelector('#tmSetModal .sst-ok').click();await __acCalme(350);
 const sub=document.querySelector('.tmr[data-xi="0"] .tmr-tx>span');res.rangee=sub?sub.textContent:'';
 return res;});
t('le sélecteur filtrable s’ouvre, titré pour la complication', d10.row&&d10.filtre&&/Cible de la complication/.test(d10.titre), JSON.stringify({titre:d10.titre,filtre:d10.filtre}));
t('deux groupes : blocs de la fiche PUIS aides & protocoles', d10.heads&&d10.heads.length===2&&/Blocs/.test(d10.heads[0]), JSON.stringify(d10.heads));
t('choisir pose la cible et referme ; le bouton affiche le nom', d10.cible&&d10.modalFermee&&!!d10.nom&&!/Choisir/.test(d10.nom), JSON.stringify({nom:d10.nom}));
t('… la feuille de la complication reste ouverte, et sa rangée dit « ouvre … » (A938)', d10.feuille&&/^ouvre /.test(d10.rangee), JSON.stringify({feuille:d10.feuille,rangee:d10.rangee}));
await p.close();await br.close();srv.close();
console.log(`\n${ok}/${ok+ko} OK${ko?` — ${ko} ÉCHEC(S)`:''}`);process.exit(ko?1:0);
