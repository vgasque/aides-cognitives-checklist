/* AUDIT — MODE EXERCICE (v4.27.0, pilier EMIC « se familiariser ») + COMPTE-RENDU ENRICHI (toutes
   sessions). Fidélité : écran identique, seule l'ANNONCIATION change (bandeau hachuré « ▲ Exercice »,
   chrono bleu au lieu du « ● Session » vert). Zéro trace clinique : groupes séparés dans
   l'historique, carte-bilan et compte-rendu filigranés. Le compte-rendu restitue ⚡ complications
   (horodatées) et la trace do-verify (constats + écarts) — pour les sessions RÉELLES aussi. */
import { serveApp, moteur, NOM_MOTEUR, ROOT , items, amorce, ouvrirFiche, calme } from './harness.mjs';

const { port, srv } = await serveApp();
const br=await moteur().launch();const p=await br.newPage({viewport:{width:1000,height:950},deviceScaleFactor:2});
let ok=0,ko=0;const t=(n,c,d)=>{if(c){ok++;console.log('  ✓ '+n);}else{ko++;console.log('  ✗ '+n+(d?' — '+d:''));}};
p.on('pageerror',e=>{ko++;console.log('  ✗ ERREUR PAGE : '+e.message);});
await p.goto(`http://localhost:${port}/index.html`);
await amorce(p);
await p.evaluate(()=>{const f=fiches.find(x=>/Arr.t cardiaque/.test(x.title));window.__fid=f.id;
 f.blocks.push({id:'cxL',kind:'do',title:'Laryngospasme — gestes',items:['Arrêter la stimulation'].map(x=>v4MakeItem(uid('i'),'do',x)),next:null});
 f.excursions=[{label:'Laryngospasme',target:'cxL'}];});
await ouvrirFiche(p,/Arr.t cardiaque/);
console.log('=== entrée en exercice ===');
/* A963 (témoin réécrit — planche 9 du lot v6.5, renverse A917) : UNE porte, la touche « ▲ Exercice » du quai. Elle
   ouvre un choix (« Exercice libre », « Exercice guidé ») et le choix DÉMARRE : plus d'état armé. On mesure que le
   menu ⋯ ne porte plus aucune rangée d'exercice, que la touche propose les deux, et que « Exercice libre » ouvre une
   session démarrée et marquée (bandeau hachuré). */
const e1=await p.evaluate(async()=>{
 document.getElementById('hdrMore').click();await new Promise(r=>setTimeout(r,250));
 const top=[...document.querySelectorAll('#moreMenu .mm-row')].map(x=>x.textContent.replace(/\s+/g,' '));
 closeMoreMenu();
 const ek=document.getElementById('exoKey');
 const cle={vis:!ek.hidden,txt:ek.textContent.trim(),haut:!!ek.closest('header.bar'),carte:!!document.querySelector('.gd-card,[data-gdgo]')};
 ek.click();await __acCalme(250);
 const pli=[...document.querySelectorAll('.catmenu .mm-row')].map(x=>x.textContent.replace(/\s+/g,' '));
 const avant={exo:!!Runtime.exercise,started:!!Runtime.started};
 const row=[...document.querySelectorAll('.catmenu .mm-row')].find(x=>/Exercice libre/.test(x.textContent));
 if(!row)return {row:false,top,pli,cle};
 window.__e1menu={top,pli,cle,avant};
 row.click();await new Promise(r=>setTimeout(r,450));
 const cb=document.getElementById('crisisBand');
 return {row:true,exo:cb.classList.contains('exo'),tag:cb.querySelector('.cb-tag').textContent,
  flag:Runtime.exercise,started:Runtime.started,live:!!liveSessions[Runtime.ficheId],
  cleApres:!document.getElementById('exoKey').hidden,startApres:!document.getElementById('sessStart').hidden,
  hatch:getComputedStyle(cb,'::before').backgroundImage.includes('repeating')&&getComputedStyle(cb,'::before').opacity==='1'};});
t('A963 · A1633 · « S’exercer », en haut de l’aide, mène à « Exercice libre »', e1.row, JSON.stringify(e1));
{const m=await p.evaluate(()=>window.__e1menu||{});
 t('A963 · … le menu ⋯ ne porte plus aucune rangée d’exercice, ni la page de carte « Prendre en main »',
   (m.top||[]).length>0&&!(m.top||[]).some(x=>/S’entraîner|Exercice|exercice/.test(x))&&m.cle&&!m.cle.carte, JSON.stringify(m.top));
 t('A963 · … la touche propose « Exercice libre » et « Exercice guidé »',
   m.cle&&m.cle.vis&&m.cle.haut&&/^S’exercer$/.test(m.cle.txt)&&(m.pli||[]).length===2&&/Exercice libre/.test(m.pli[0])&&/Exercice guidé/.test(m.pli[1]), JSON.stringify(m.pli));
 t('A963 · … ouvrir le choix ne lance ni n’arme rien', m.avant&&!m.avant.exo&&!m.avant.started, JSON.stringify(m.avant));}
t('bandeau HACHURÉ + « ▲ Exercice » (jamais confondable)', e1.exo&&/Exercice/.test(e1.tag)&&e1.hatch, JSON.stringify(e1));
t('A963 · le choix DÉMARRE : session d’exercice lancée, aucun état armé (ni « Démarrer », ni « Annuler »)', e1.flag&&e1.started&&e1.live&&!e1.cleApres&&!e1.startApres, JSON.stringify(e1));
// v4.29.0 : le placard SUIT LE TITRE (retour utilisateur — hachurer le quai était illisible) :
// au défilement, l'EN-TÊTE prend la hachure (.ttl-on), le quai reste PROPRE.
const e1c=await p.evaluate(async()=>{
 window.scrollTo(0,700);await new Promise(r=>setTimeout(r,400));
 const h=document.querySelector('header.bar');
 const res={ttl:h.classList.contains('ttl-on'),exo:h.classList.contains('exo'),
  bg:getComputedStyle(h,'::before').backgroundImage.includes('repeating')&&getComputedStyle(h,'::before').opacity==='1',
  dockNet:getComputedStyle(document.getElementById('crisisDock')).backgroundImage==='none',
  fade:getComputedStyle(document.getElementById('crisisBand'),'::before').transitionDuration!=='0s'};
 window.scrollTo(0,0);await new Promise(r=>setTimeout(r,300));
 return res;});
t('le placard SUIT LE TITRE : en-tête hachuré au défilement, quai PROPRE, hachure en FONDU', e1c.ttl&&e1c.exo&&e1c.bg&&e1c.dockNet&&e1c.fade, JSON.stringify(e1c));
// Lisibilité des hachures DANS LES DEUX THÈMES (v4.28.0, retour utilisateur : surface/surface-2
// était quasi invisible en sombre) : delta mesuré entre les deux bandes (surface vs primary-soft).
const e1b=await p.evaluate(async()=>{
 const probe=c=>{const d=document.createElement('div');d.style.color=`var(${c})`;document.body.appendChild(d);
   const v=getComputedStyle(d).color;d.remove();return (v.match(/\d+/g)||[0,0,0]).slice(0,3).map(Number);};
 const delta=()=>{const a=probe('--work'),b=probe('--primary-soft');return a.reduce((t2,x,i)=>t2+Math.abs(x-b[i]),0);};
 const dl=delta();
 document.documentElement.dataset.theme='dark';await new Promise(r=>setTimeout(r,120));
 const dd=delta();
 document.documentElement.dataset.theme='light';await new Promise(r=>setTimeout(r,120));
 return {dl,dd};});
t('hachures LISIBLES dans les deux thèmes (delta bande/bande ≥ 30, clair ET sombre)', e1b.dl>=30&&e1b.dd>=30, JSON.stringify(e1b));
// UN PLACARD EST UN PLACARD (v5.0.5, signalé à l'usage) : porté par DEUX boîtes — l'en-tête et le
// bandeau —, il ne doit pas se briser à leur frontière.
// ⚠ ON MESURE LA PROPRIÉTÉ, PAS LE MÉCANISME. La première version de ce témoin exigeait
// `background-attachment:fixed`, c'est-à-dire la solution du jour ; elle serait donc passée au
// rouge le jour où l'on a dû en changer (WebKit ne repeint pas un fond fixé en même temps qu'il
// défile — vert en headless, faux sur l'appareil). Ce qui reste vrai quel que soit le moyen, c'est
// que les deux GRILLES de tuiles partent du même point de l'écran : on recompose donc l'origine de
// chacune (coin de sa boîte de rembourrage + background-position) et on compare la phase, modulo
// le côté de la tuile. Et l'on vérifie que la tuile est RACCORDABLE — bandes en pourcentage, deux
// périodes par tuile —, sans quoi un décalage coudrait à chaque report.
// ⚠ Il rencontre son cas d'abord : sans hachure posée on lirait « none / none » et on déclarerait
// aligné un placard qui n'existe pas.
const e1d=await p.evaluate(()=>{
 const h=document.querySelector('header.bar'),cb=document.getElementById('crisisBand');
 // Boîte du ::before (inset:0) = boîte de REMBOURRAGE du parent, bordures déduites.
 const org=e=>{const r=e.getBoundingClientRect(),s=getComputedStyle(e),b=getComputedStyle(e,'::before');
  const p=b.backgroundPosition.split(' ');
  const px=parseFloat(p[0])||0,py=parseFloat(p[1]!==undefined?p[1]:p[0])||0;
  return {x:r.left+parseFloat(s.borderLeftWidth)+px, y:r.top+parseFloat(s.borderTopWidth)+py,
   img:b.backgroundImage, tuile:parseFloat(b.backgroundSize)||0};};
 const out={};
 for(const c of ['exo','inv','ess']){
  for(const e of [h,cb]){e.classList.remove('exo','inv','ess');e.classList.add(c);}
  const a=org(h),z=org(cb),T=a.tuile||1;
  const ph=v=>Math.min(((v%T)+T)%T, T-((v%T)+T)%T);
  out[c]={pose:/repeating/.test(a.img)&&/repeating/.test(z.img),
   meme:a.img===z.img&&a.tuile===z.tuile&&a.tuile>0,
   /* LA PÉRIODE S'EXPRIME EN % DE LA LIGNE DE DÉGRADÉ, ET ELLE DIVISE LA TUILE — c'est cela
      qui la rend raccordable à n'importe quelle taille, sans jamais écrire √2 dans la feuille.
      ⚠ CE CONTRÔLE EXIGEAIT « 50 % » EN DUR, c'est-à-dire DEUX périodes par tuile : il encodait
      le mécanisme du jour au lieu de la propriété, et il est passé au rouge le jour où la
      maquette a demandé un filet fin (quatre périodes de 25 %) — sur un dessin parfaitement
      raccordable. Un témoin qui fige un chiffre rougit sur un changement juste (leçon v5.0.0,
      et la doctrine du placard le disait déjà en toutes lettres). On mesure donc : la dernière
      borne est un POURCENTAGE, et 100 en est un multiple entier. */
   raccord:(()=>{const pc=[...a.img.matchAll(/([\d.]+)%/g)].map(m=>parseFloat(m[1]));
     if(!pc.length)return false;const per=Math.max(...pc);
     return per>0&&per<=100&&Math.abs(100/per-Math.round(100/per))<1e-6;})(),
   dx:+ph(z.x-a.x).toFixed(2), dy:+ph(z.y-a.y).toFixed(2)};
 }
 for(const e of [h,cb]){e.classList.remove('inv','ess');e.classList.add('exo');}
 return out;});
t('le contrôle rencontre son cas : les 3 placards posent bien une hachure',
  ['exo','inv','ess'].every(c=>e1d[c].pose), JSON.stringify(e1d));
t('la hachure TRAVERSE la frontière en-tête/bandeau (grilles en phase, 3 placards)',
  ['exo','inv','ess'].every(c=>e1d[c].meme&&e1d[c].dx<=1&&e1d[c].dy<=1), JSON.stringify(e1d));
t('… et la tuile est RACCORDABLE (période en % de la ligne, pas en px)',
  ['exo','inv','ess'].every(c=>e1d[c].raccord), JSON.stringify(e1d));
const e2=await p.evaluate(async()=>{
 /* v5.6 : avant la session, la colonne montre le PARCOURS INERTE — il n'y a pas d'étape à
    cocher, et le geste d'entrée est la touche du dock. Ce que ce contrôle mesure ne change pas :
    la première action ouvre une session MARQUÉE exercice. A963 : le choix a déjà démarré l'exercice. */
 document.querySelector('.ov-block.cur ol.steps li').click();await new Promise(r=>setTimeout(r,400));
 return {started:Runtime.started,strip:document.getElementById('cbTimers').textContent,
  exoChip:!!document.querySelector('#cbTimers .seg.glb.exo'),
  snapExo:(sessions.find(x=>x.id===Runtime.sessionId)||{}).exercise};});
t('la 1ʳᵉ action démarre une session MARQUÉE exercise', e2.started&&e2.snapExo===true);
t('le chrono d’état dit « ▲ Exercice », pas « ● Session »', e2.exoChip&&/Exercice/.test(e2.strip)&&!/Session/.test(e2.strip), e2.strip);
// BOUTON « Quitter l'exercice… » sur le placard (v4.28.0, demande utilisateur) : même dialogue
// que le menu ⋯, titre à la PORTÉE de l'action ; « Poursuivre » n'interrompt rien.
const e2b=await p.evaluate(async()=>{
 const qb=document.getElementById('cbExoQuit');
 const vis=!qb.hidden,txt=qb.textContent;
 qb.click();await new Promise(r=>setTimeout(r,350));
 const ttl=document.getElementById('endSessTitle').textContent;
 document.getElementById('endSessNo').click();await new Promise(r=>setTimeout(r,250));
 return {vis,txt,ttl,encore:Runtime.exercise&&Runtime.started};});
t('bouton « Quitter l’exercice… » sur le placard → dialogue « Terminer l’exercice ? »',
  e2b.vis&&/Quitter l’exercice/.test(e2b.txt)&&/Terminer l’exercice\s\?/.test(e2b.ttl), JSON.stringify(e2b));
t('« Poursuivre » n’interrompt rien (l’exercice continue)', e2b.encore);
// matière pour le compte-rendu : une complication + une passe de vérification avec écart
await p.evaluate(async()=>{
 /* v5.6 : l'entrée sur complication est une TOUCHE DU DOCK. À UN seul événement elle entre
    directement (règle B) ; à deux ou plus elle ouvre le volet, où l'on choisit la rangée. */
 {const k=document.getElementById('cxKey');
  if(k&&!k.hidden){k.click();await new Promise(r=>setTimeout(r,350));
    const row=document.querySelector('#dockSheet .ds-row:not([disabled])');
    if(row)row.click();}}
 await new Promise(r=>setTimeout(r,450));
 document.querySelector('[data-cxback]').click();await new Promise(r=>setTimeout(r,400));
 const vb=document.querySelector('.ov-block.cur [data-ovverify]');vb.click();await new Promise(r=>setTimeout(r,350));
 document.querySelector('[data-ovvok]').click();await new Promise(r=>setTimeout(r,250));
 document.querySelector('[data-ovvgap]').click();await new Promise(r=>setTimeout(r,250));
 const x=document.querySelector('[data-ovvx]');if(x)x.click();await new Promise(r=>setTimeout(r,350));});
console.log('=== A1632 · le panneau du bas (exercice libre, téléphone) ===');
{const W=p.viewportSize();await p.setViewportSize({width:390,height:844});
 const g=await p.evaluate(async()=>{const o={};const pan=()=>document.getElementById('panHead'),bt=()=>[...pan().querySelectorAll('[data-pan]')].map(b=>b.dataset.pan).join();
  render();await __acCalme(300);
  const f=state.fiche,id='zt'+Date.now(),D={id,type:'interval',label:'Cycle essai',seconds:120,autoloop:true,onDue:'Analyse du rythme',halt:'RACS',resume:'Nouvel arrêt'};
  f.timers=(f.timers||[]).concat(D);if(Runtime.fiche!==f)Runtime.fiche.timers=f.timers;
  const av=Runtime.timers;
  const t=Object.assign({},D,{running:true,elapsedMs:20000,lastStart:Date.now(),cycles:0,firstAt:Date.now()-20000});Runtime.timers={[id]:t};
  syncDock();await __acCalme(300);
  const k=[...document.querySelectorAll('#sessionDock .sd-key')].filter(x=>x.offsetWidth).sort((a,b)=>a.getBoundingClientRect().left-b.getBoundingClientRect().left);
  o.touches=k.map(x=>x.id);o.larg=k.map(x=>Math.round(x.getBoundingClientRect().width));o.mot=document.getElementById('allBtn').innerText.trim();
  o.tete=pan().innerText;o.caps=getComputedStyle(document.getElementById('crisisDock')).display;o.b0=bt();o.bande=getComputedStyle(document.getElementById('crisisBand')).display;o.sur=document.getElementById('brandSur').innerText;o.hach=document.querySelector('header.bar').classList.contains('exo');
  document.getElementById('hdrMore').click();await __acCalme(300);o.menu=[...document.querySelectorAll('#moreMenu .mm-row')].map(x=>x.innerText.trim()).pop();closeMoreMenu();
  const pl=()=>k.map(x=>Math.round(x.getBoundingClientRect().top)).join();const y0=pl();
  t.elapsedMs=108000;t.lastStart=Date.now();tickAll();o.b1=bt();o.bouge=pl()!==y0;
  pan().querySelector('[data-pan=next]').click();o.sourd=t.cycles===0&&t.running;
  t.elapsedMs=120200;t.lastStart=Date.now();tickAll();o.seul=t.cycles;o.b2=bt();o.ambre=pan().classList.contains('due');
  await new Promise(r=>setTimeout(r,700));
  pan().querySelector('[data-pan=next]').click();o.apres=t.cycles;o.b3=bt();
  tmHaltDo(t,1);await __acCalme(300);o.b4=bt();o.arret=pan().innerText;
  tmHaltDo(t,2);await __acCalme(300);o.b5=bt();
  pan().querySelector('.spn-o').click();await __acCalme(300);o.cd=cdVisible();o.repli=pan().hidden;
  document.getElementById('allBtn').click();await __acCalme(300);o.ret=!cdVisible()&&!pan().hidden;
  f.timers=f.timers.filter(x=>x.id!==id);if(Runtime.fiche!==f)Runtime.fiche.timers=f.timers;Runtime.timers=av;Runtime.events=(Runtime.events||[]).filter(e=>!(e.ref&&e.ref.id===id));render();return o;});
 t('A1632 · les touches ont la même largeur, dans l’ordre de l’app : complication · Horodater · Vue d’ensemble ; la capsule du haut se tait',
  g.touches.join()==='cxKey,tkKey,allBtn'&&Math.max(...g.larg)-Math.min(...g.larg)<=2&&/Vue d’ensemble/.test(g.mot)&&g.caps==='none',JSON.stringify(g));
 t('A1632 · la tête dit ce que compte le temps, sans bouton tant que rien ne presse',/Cycle 1 · Analyse du rythme dans/.test(g.tete)&&/01:[34]\d/.test(g.tete)&&g.b0==='',g.tete);
 t('A1632 · dans les 15 dernières secondes, « Analyse du rythme » et « RACS » viennent seuls, sourds 0,6 s, sans déplacer les touches',g.b1==='next,halt'&&g.sourd&&!g.bouge,JSON.stringify([g.b1,g.sourd,g.bouge]));
 t('A1632 · reparti seul, le cycle attend l’analyse en ambre ; la dire ne compte pas un tour de plus',g.seul===1&&g.b2==='next,halt'&&g.ambre&&g.apres===1&&g.b3==='',JSON.stringify(g));
 t('A1632 · cycle arrêté : « RACS depuis » et « Nouvel arrêt » ; la reprise retire les boutons',g.b4==='resume'&&/RACS depuis/.test(g.arret)&&g.b5==='',JSON.stringify([g.b4,g.arret,g.b5]));
 t('A1632 · toucher la tête ouvre la Conduite (la tête se replie) ; la touche verte ramène au bloc',g.cd&&g.repli&&g.ret,JSON.stringify(g));
 t('A1632 · « ▲ Exercice · mm:ss » sous le titre, en-tête hachuré, dit une fois ; « Terminer l’exercice… » est au menu ⋯',g.bande==='none'&&g.hach&&/Exercice\s*·\s*\d\d:\d\d/.test(g.sur)&&/^Terminer l’exercice…$/.test(g.menu),JSON.stringify([g.bande,g.hach,g.sur,g.menu]));
 await p.setViewportSize(W);await calme(p,700);}
console.log('=== terminer + débrief ===');
const e3=await p.evaluate(async()=>{
 /* A1641 : « Terminer… » est la dernière rangée du menu ⋯, à toute largeur — le geste passe par elle. */
 document.getElementById('hdrMore').click();await new Promise(r=>setTimeout(r,250));
 const menu=[...document.querySelectorAll('#moreMenu .mm-row')].map(x=>x.textContent.replace(/\s+/g,' ').trim());
 [...document.querySelectorAll('#moreMenu .mm-row')].pop().click();await new Promise(r=>setTimeout(r,400));
 const lbl=document.getElementById('endSessTitle').textContent;
 const btn=[...document.querySelectorAll('.ai-modal.on button,.dlg-confirm.on button')].find(x=>/^Terminer/.test(x.textContent.trim()));
 if(btn){btn.click();await new Promise(r=>setTimeout(r,500));}
 const card=document.querySelector('.last-sess');
 return {lbl,menu,carte:card?card.textContent.replace(/\s+/g,' ').trim().slice(0,60):null,exo:card&&card.classList.contains('exo')};});
t('A964 · A1641 · en session le menu ⋯ tient en 4 rangées : Partager, Recommencer, Thème, Terminer — ni « Moniteur » (purgé), ni « L’aide › »',
  e3.menu.length===4&&/^Terminer l’exercice/.test(e3.menu[3])&&/Partager la session/.test(e3.menu[0])&&/^Recommencer le parcours/.test(e3.menu[1])&&/^Thème/.test(e3.menu[2]), JSON.stringify(e3.menu));
t('A1641 · la dernière rangée du menu ⋯ ouvre « Terminer l’exercice ? »', !!e3.lbl&&/exercice/.test(e3.lbl), ''+e3.lbl);
t('carte-bilan « Exercice terminé », registre exercice', e3.exo&&/Exercice terminé/.test(e3.carte), ''+e3.carte);
const e4=await p.evaluate(async()=>{
 document.getElementById('lsrReport').click();await new Promise(r=>setTimeout(r,450));
 const h=document.getElementById('reportBody').innerHTML;
 const on=document.querySelector('#reportModal.on,.ai-modal.on #reportBody');
 document.dispatchEvent(new KeyboardEvent('keydown',{key:'Escape',bubbles:true}));await new Promise(r=>setTimeout(r,250));
 return {wm:/class="wm">EXERCICE/.test(h),meta:/répétition sans patient/.test(h),
  cx:/class="tic bolt"/.test(h)&&/Laryngospasme/.test(h),gap:/△ écart/.test(h),ver:/constatée/.test(h)};});
t('compte-rendu FILIGRANÉ « EXERCICE »', e4.wm&&e4.meta, JSON.stringify(e4));
t('compte-rendu : la complication ⚡ y figure (horodatée)', e4.cx);
t('compte-rendu : la trace do-verify y figure (constat + écart)', e4.gap&&e4.ver);
console.log('=== historique scindé + méta ===');
const e5=await p.evaluate(async()=>{
 openSessHist(window.__fid);await new Promise(r=>setTimeout(r,350));
 const gh=[...document.querySelectorAll('#sessBody .sess-gh')].map(x=>x.textContent);
 const badge=document.querySelectorAll('#sessBody .sess-exotag').length;
 closeSessHist();await new Promise(r=>setTimeout(r,200));
 return {gh,badge};});
t('historique : groupe « Exercices (1) », badge sur la rangée', e5.gh.some(x=>/Exercices \(1\)/.test(x))&&e5.badge===1, JSON.stringify(e5));
const e6=await p.evaluate(async()=>{
 openRead(window.__fid);await new Promise(r=>setTimeout(r,450));
 const pill=document.querySelector('.read-meta .tag.exo2');
 /* A963 : la date vit sur « Exercice libre », dans le choix de la touche « ▲ Exercice ». */
 document.getElementById('exoKey').click();await __acCalme(250);
 const row=[...document.querySelectorAll('.catmenu .mm-row')].find(x=>/Exercice libre/.test(x.textContent));
 const sub=row?row.textContent.replace(/\s+/g,' '):'';
 document.dispatchEvent(new KeyboardEvent('keydown',{key:'Escape',bubbles:true}));await new Promise(r=>setTimeout(r,200));
 return {pill:!!pill,sub,jamais:document.querySelector('main').textContent.indexOf('jamais répétée')>=0};});
t('méta SANS pastille exercice (v4.29.0 : elle captait l’œil pour rien) — la date vit dans le choix de la touche « Exercice »', e6.pill===false&&/dernier :/.test(e6.sub), JSON.stringify({pill:e6.pill,sub:e6.sub}));
t('AUCUN rappel « jamais répétée » nulle part (décision utilisateur)', e6.jamais===false);
console.log('=== session RÉELLE : le même panneau (A1634), compte-rendu enrichi aussi ===');
/* A1634 : le panneau est un écran de téléphone ; la suite (compte rendu) ne dépend pas de la largeur. */
await p.setViewportSize({width:390,height:844});await calme(p,700);
const e7=await p.evaluate(async()=>{
 document.getElementById('sessStart').click();await new Promise(r=>setTimeout(r,400));
 const cb=document.getElementById('crisisBand');
 const real={pan:document.body.classList.contains('pan-on')||!document.getElementById('panHead').hidden,capsule:document.getElementById('crisisDock').offsetHeight>0,fin:!!document.getElementById('endKey'),mot:document.getElementById('allBtn').innerText.trim(),tag:cb.querySelector('.cb-tag').textContent,exo:cb.classList.contains('exo'),
   /* v5.6 (A14) : la pilule de mode a cédé la place au SUR-TITRE, dans la zone d'identité —
      un seul énoncé du mode, du côté où l'œil arrive. Le témoin suit le composant. */
   pilule:(document.getElementById('brandSur')||{}).textContent||'',
   strip:document.getElementById('cbTimers').textContent,menu:((_moreRows||[]).slice(-1)[0]||{}).label||''};
 const pn=()=>document.getElementById('panHead'),pq=async()=>{updateRtStrip();await __acCalme(250);},sur=()=>document.getElementById('brandSur').textContent.replace(/\u00a0/g,' ').trim();
 /* A1634 : sur une copie de l'état — tout est rendu avant la suite. */
 const T=Runtime.timers,C=Runtime.fiche,al={};
 Runtime.timers={};[['z1','Un'],['z2','Deux']].forEach(([id,l])=>{Runtime.timers[id]={id,label:l,type:'interval',seconds:60,elapsedMs:60000,running:false,ack:false,cycles:0,lastStart:0,firstAt:Date.now()-60000};});
 await pq();al.tete=pn().querySelector('.spn-l').textContent;al.cs=pn().querySelector('.spn-c').textContent;
 await new Promise(r=>setTimeout(r,650));{const v=pn().querySelector('[data-pan="vu"]');al.vu=!!v;if(v)v.click();}await pq();   // horloge : les boutons parus sont sourds 0,6 s
 al.apres=pn().querySelector('.spn-l').textContent;al.cs2=pn().querySelector('.spn-c').textContent;
 const sh={},K={mode:Share.mode,status:Share.status,role:Share.role,participants:Share.participants,isStale:Share.isStale},sid=Runtime.sessionId;
 Share.mode='host';Share.status='active';Share.participants=[{id:'a',last_seen:new Date().toISOString()}];Share.isStale=()=>false;await pq();sh.hote=sur();
 Share.isStale=()=>true;await pq();sh.fige=sur();sh.off=document.getElementById('brandSur').classList.contains('off');
 Share.mode='guest';Share.status='revoked';Share.role='scribe';Runtime.sessionId=null;
 Object.values(Runtime.timers).forEach(t=>{t.ack=true;t.elapsedMs=0;t.firstAt=0;});await pq();sh.coupe=sur();
 await new Promise(r=>setTimeout(r,650));{const g=pn().querySelector('[data-pan="go"]');if(g)g.click();sh.gele=!!g&&!Object.values(Runtime.timers).some(t=>t.running);}   // horloge : les boutons parus sont sourds 0,6 s
 Object.assign(Share,K);Runtime.sessionId=sid;
 Runtime.timers={};const cs0=C.timers,cn0=C.counters;C.timers=[];C.counters=[];await pq();const sans={tete:pn().textContent};pn().querySelector('.spn-o').click();await __acCalme(400);sans.cd=cdVisible();
 C.timers=cs0;C.counters=cn0;Runtime.timers=T;state.rtOpen=null;render();await __acCalme(300);
 /* v5.6 : l'entrée sur complication est une TOUCHE DU DOCK (règle B : à un seul événement,
    elle entre directement ; à deux ou plus, elle ouvre le volet). */
 {const k=document.getElementById('cxKey');
  if(k&&!k.hidden){k.click();await new Promise(r=>setTimeout(r,350));
    const row=document.querySelector('#dockSheet .ds-row:not([disabled])');
    if(row)row.click();}}
 await new Promise(r=>setTimeout(r,450));
 endSession(Runtime);resetRuntime();state.fiche=null;state.view='library';render();await new Promise(r=>setTimeout(r,400));
 const card=document.querySelector('.last-sess');
 exportSessionReport(lastEndedSession.id);await new Promise(r=>setTimeout(r,400));
 const h=document.getElementById('reportBody').innerHTML;
 return {real,al,sh,sans,carte:card?card.textContent.slice(0,40):null,
  wm:/class="wm">EXERCICE/.test(h),cx:/class="tic bolt"/.test(h)&&/Laryngospasme/.test(h)};});
/* v4.70.1 : la session RÉELLE n'a plus d'étiquette de bandeau — le mode se lit dans la barre,
   une seule fois. A920 (témoin réécrit — planche 15) : « SESSION » se lisait DEUX fois, au sur-titre (A519) et à la
   capsule ; le sur-titre se tait, la capsule le dit. On mesure les deux moitiés : sur-titre sans « Session », capsule
   avec « ● Session », bandeau nu. */
t('A1634 · session réelle : bandeau nu, « ● Session · mm:ss » sous le titre, une seule fois à l’écran',
  e7.real.tag===''&&/^Session · \d\d:\d\d$/.test(e7.real.pilule.replace(/\u00a0/g,' ').trim())&&!e7.real.exo&&!e7.real.capsule,JSON.stringify(e7.real));
t('A1634 · une VRAIE session a le panneau : trois touches, ni capsule ni « Fin » ; « Terminer la session… » est la dernière rangée du menu ⋯',
  e7.real.pan&&!e7.real.capsule&&!e7.real.fin&&/Vue d.ensemble/.test(e7.real.mot)&&/^Terminer la session…/.test(e7.real.menu),JSON.stringify(e7.real));
t('A1634 · deux alarmes : la tête dit la première, la seconde est nommée à côté ; « Vu » passe à la suivante, jamais un oubli muet',
  /△/.test(e7.al.tete)&&/échu :/.test(e7.al.cs)&&e7.al.vu&&/△/.test(e7.al.apres)&&!/échu :/.test(e7.al.cs2),JSON.stringify(e7.al));
t('A1634 · le partage se dit sous le titre : « Partagé » et son compte ; lien figé, le vert tombe ; un accès retiré rend les boutons du panneau sourds',
  /^Partagé · 1/.test(e7.sh.hote)&&/lien figé/.test(e7.sh.fige)&&e7.sh.off&&/Partage coupé/.test(e7.sh.coupe)&&e7.sh.gele,JSON.stringify(e7.sh));
t('A1634 · sans minuteur, la tête reste : le temps depuis le début, et la porte de la Conduite',/Depuis le début/.test(e7.sans.tete)&&e7.sans.cd,JSON.stringify(e7.sans));
t('carte-bilan réelle : « Session terminée »', /Session terminée/.test(e7.carte||''), ''+e7.carte);
t('compte-rendu RÉEL : ⚡ complication restituée, SANS filigrane', e7.cx&&!e7.wm, JSON.stringify({cx:e7.cx,wm:e7.wm}));
await p.close();await br.close();srv.close();
console.log(`\n${ok}/${ok+ko} OK${ko?` — ${ko} ÉCHEC(S)`:''}`);process.exit(ko?1:0);
