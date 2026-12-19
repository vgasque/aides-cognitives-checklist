/* AUDIT TRANSVERSE (lot 7) — WCAG 2.2 AA + règles projet, sur TOUTES les surfaces ajoutées
   par les lots 1 à 6. Tout est mesuré sur les styles CALCULÉS, dans les deux thèmes.
     • plancher typographique 11px (règle projet, plus stricte que WCAG)
     • contraste : texte >= 4.5:1 (>= 3:1 si "grand texte"), composants/bordures >= 3:1
     • cibles : >= 44px en mode crise (règle projet), >= 24px partout (WCAG 2.5.8)
     • focus visible au CLAVIER (parcours Tab réel, pas un .focus() programmatique)
     • règles projet : jamais --ink-3 en couleur de texte, « hors chemin » jamais par opacité seule
*/
import { serveApp, moteur, NOM_MOTEUR, ROOT, amorce, ouvrirFiche, demarrerSession, trancheArg, calme } from './harness.mjs';
/* Pauses de RENDU (< 700 ms) → attente de calme : `__acCalme(N)` dans la page, `calme(page, N)` côté Node ; les
   pauses d'HORLOGE (≥ 700 ms) restent des durées. Repli Node, et raison complète : A564, tête d'audit-doctrine.mjs. */
const __acCalme=m=>new Promise(r=>setTimeout(r,m));


const { port, srv } = await serveApp();

const AUDIT = `(() => {
  const px=v=>parseFloat(v)||0;
  const parse=c=>{const m=String(c).match(/rgba?\\(([^)]+)\\)/);if(!m)return null;
    const p=m[1].split(',').map(x=>parseFloat(x));return {r:p[0],g:p[1],b:p[2],a:p.length>3?p[3]:1};};
  /* Composition « source over » AVEC l'alpha du dessous : l'ancienne forme rendait a:1 dès le
     premier mélange, si bien que deux voiles translucides empilés (bouton blanc 7 % sur carte blanche
     7 %) devenaient un fond BLANC opaque — faux « + » à 1,21:1 dans le volet Outils, et faux verts
     possibles pour un texte sombre sur la même pile (audit UX 27/09/2026). */
  const over=(f,b)=>{const a=f.a+b.a*(1-f.a);if(a<=0)return {r:0,g:0,b:0,a:0};
    const m=k=>(f[k]*f.a+b[k]*b.a*(1-f.a))/a;return {r:m('r'),g:m('g'),b:m('b'),a};};
  function bgOf(el){
    let e=el,acc=null;
    while(e&&e.nodeType===1){
      const c=parse(getComputedStyle(e).backgroundColor);
      if(c&&c.a>0){ acc=acc?over(acc,c):c; if(acc.a>=0.999) return acc; }
      e=e.parentElement;
    }
    const body=parse(getComputedStyle(document.body).backgroundColor)||{r:255,g:255,b:255,a:1};
    return acc?over(acc,body):body;
  }
  const lin=v=>{v/=255;return v<=0.03928?v/12.92:Math.pow((v+0.055)/1.055,2.4);};
  const lum=c=>0.2126*lin(c.r)+0.7152*lin(c.g)+0.0722*lin(c.b);
  const ratio=(a,b)=>{const l1=lum(a),l2=lum(b);const hi=Math.max(l1,l2),lo=Math.min(l1,l2);return (hi+0.05)/(lo+0.05);};
  const visible=el=>{const cs=getComputedStyle(el);
    if(cs.display==='none'||cs.visibility==='hidden'||px(cs.opacity)===0)return false;
    const r=el.getBoundingClientRect();return r.width>0&&r.height>0;};
  const ownText=el=>[...el.childNodes].some(n=>n.nodeType===3&&n.textContent.trim().length);

  const out={typo:[],contrast:[],targets:[],soft:[],misc:[]};
  // #crisisCtrl AJOUTÉ en v4.32.0 : le SCOPE listait le quai d'ÉTAT (#crisisDock) mais pas la
  // rangée de COMMANDES, séparée de lui en v4.25.0. Le trou cachait un défaut réel — les boutons
  // « Se repérer » / « Consulter » mesuraient 38 px là où la crise exige 44. Une surface ajoutée
  // à l'app doit être ajoutée ICI dans le même geste, sinon elle n'est jamais mesurée.
  // .dir-wrap + .azrail REMPLACENT .cards en v4.56.0 (accueil « poste accès direct ») : un
  // sélecteur qui ne matche plus rien ferait passer l'accueil sans l'avoir mesuré (v4.31.1).
  /* ══ LA PORTÉE EST INVERSÉE EN CRISE (v5.6, planche 8f) ═══════════════════════════════════
     Une LISTE DE RACINES est un contrôle par liste blanche : elle ne mesure que ce qu'on a pensé
     à y mettre, et le dossier a déjà payé ce trou trois fois (la rangée de commandes oubliée en
     v4.32.0 — deux boutons à 38 px là où la crise exige 44 ; le sélecteur .cards devenu mort en
     v4.56.0 ; le schéma jamais mesuré nulle part). Dès qu'une session est à l'écran, on mesure
     donc TOUT ce que la page contient, et ce sont les EXEMPTIONS qui se nomment une par une.
     L'inversion a immédiatement payé : le lien d'évitement (.skiplink) faisait 40 px — le recours
     de qui navigue au clavier était le seul contrôle sous-dimensionné de l'écran de crise, et il
     ne vivait dans AUCUNE racine. Corrigé, puis zéro violation aux six états mesurés
     (320/390/1280, volet ouvert, index déplié, « Tout voir »).
     HORS CRISE, la liste de racines demeure : ces écrans (accueil, éditeurs, fenêtres) n'ont pas
     le contrat des 44 px, et les mesurer entièrement mêlerait des surfaces dont la doctrine
     diffère. L'inversion vise ce que la doctrine protège le plus. */
  const CRISE=document.body.classList.contains('view-read')&&!!document.getElementById('crisisDock')
              &&!document.getElementById('crisisDock').hidden;
  const SCOPE=window.__acScope||(CRISE?'body'
    :'#crisisBand,.brand-sur,#crisisDock,#sessionDock,#dockSheet,#planModal,.read-side,.annex-row,.dir-wrap,.azrail,.list-edit,.pos-more');
  const roots=[...document.querySelectorAll(SCOPE)].filter(visible);
  const seen=new Set();
  roots.forEach(root=>{
    [root,...root.querySelectorAll('*')].forEach(el=>{
      if(seen.has(el)||!visible(el))return;seen.add(el);
      /* UNE EXEMPTION, NOMMÉE ET MOTIVÉE : le SCHÉMA buildFlowSVG (.flow-scroll). Il est
         entré dans une surface mesurée le jour où la colonne droite de l'éditeur a cessé d'être
         une maquette pour porter l'algorithme — il n'a jamais été conforme au plancher de 11 px,
         nulle part (ni dans le flux de l'éditeur, ni dans le panneau « Algorithme » de lecture,
         ni en plein écran), simplement aucun de ces logements n'était dans le SCOPE.
         Il en est exempté parce que ce n'est pas du TEXTE mais un DESSIN à échelle variable :
         son corps n'a pas de valeur absolue (zoom 25–400 %, visionneuse plein écran, pincement
         natif), et chacun de ses mots existe en TAILLE PLEINE dans le contenu qu'il résume — le
         schéma n'est jamais la seule source. Même frontière que check-type, qui borne l'échelle
         fermée au texte et laisse dehors les AFFICHAGES.
         NE PAS élargir cette exemption à autre chose : tout le reste de #editSide reste mesuré. */
      // Même dessin en plein écran. Les boutons de zoom et de fermeture restent dans la mesure.
      if(el.closest&&el.closest('.flow-scroll,#flowFull .ff-scroll > svg[data-bw]'))return;
      const cs=getComputedStyle(el);
      const fs=px(cs.fontSize);
      if(ownText(el)&&el.textContent.trim()){
        // plancher typographique (règle projet)
        if(fs&&fs<11) out.typo.push({sel:el.className||el.tagName,px:fs,txt:el.textContent.trim().slice(0,28)});
        /* contraste du texte
           ATTENTION — L'OPACITE HERITEE COMPTE (v5.0.0, audit design A1-2). C'etait un defaut de
           la SONDE, pas de l'application, et il la rendait aveugle partout a la fois : la passe
           composait bien l'alpha de la COULEUR (une notation rgba), mais ignorait la propriete
           opacity sur l'element et sur ses ancetres. Or opacity compose le rendu exactement comme
           un alpha : getComputedStyle continue de rapporter l'encre PLEINE, si bien qu'un texte
           reellement peint a 2,55:1 etait mesure a 5,93 et declare conforme.
           C'est ce qui a laisse passer l'ETAPE COCHEE (opacity .6 + --done-ink), c'est-a-dire
           l'etat le plus frequent de l'application. Le defaut n'etait donc pas qu'il manquait un
           etat a la liste : c'est que l'instrument ne POUVAIT PAS le voir. Ajouter l'etat sans
           corriger la sonde aurait produit un vert de plus, et un vert faux.
           On multiplie les opacites jusqu'a la racine, puis on compose l'encre sur son fond
           effectif. Une valeur inferieure a 1 sur un ANCETRE compte autant que sur l'element :
           c'est le groupe entier qui est peint en transparence.
           NOTE DE MAINTENANCE : ce bloc vit dans un litteral gabarit (la sonde est une chaine
           evaluee dans la page). Aucun accent grave ni sequence dollar-accolade ici, sous peine
           de refermer le gabarit — erreur commise en ecrivant ce commentaire. */
        const opAcc=(()=>{let o=1,n=el;while(n&&n.nodeType===1){o*=px(getComputedStyle(n).opacity);n=n.parentElement;}return o;})();
        const fg0=parse(cs.color);
        const fg=fg0?{r:fg0.r,g:fg0.g,b:fg0.b,a:fg0.a*opAcc}:null;
        if(fg){
          const eff=fg.a<1?over(fg,bgOf(el)):fg;
          const rr=ratio(eff,bgOf(el));
          const big=fs>=24||(fs>=18.66&&px(cs.fontWeight)>=700);
          const need=big?3:4.5;
          if(rr<need-0.01) out.contrast.push({sel:el.className||el.tagName,px:fs,ratio:+rr.toFixed(2),need,txt:el.textContent.trim().slice(0,28)});
        }
        // règle projet : --ink-3 est DÉCORATIF, jamais une couleur de texte
        const soft=getComputedStyle(document.documentElement).getPropertyValue('--ink-3').trim();
        if(soft){const s=parse(soft)||null;const f2=parse(cs.color);
          if(s&&f2&&Math.abs(s.r-f2.r)<2&&Math.abs(s.g-f2.g)<2&&Math.abs(s.b-f2.b)<2)
            out.soft.push({sel:el.className||el.tagName,txt:el.textContent.trim().slice(0,28)});}
      }
      // cibles interactives
      if(el.matches('button,[role="button"],a[href],summary,input,select,[tabindex="0"]')){
        // La CIBLE est la zone qui accepte le pointeur, pas le seul élément (WCAG 2.5.8).
        // Une case à cocher DANS un <label> est activée par tout le label : mesurer la case seule
        // produisait un faux positif — la case d'une ancienne fenêtre faisait 13×13 px, mais son label 358×65, et
        // cliquer sur le texte coche bien la case (vérifié). Même esprit que la recherche de
        // l'anneau de focus sur les ANCÊTRES, déjà en place plus haut.
        const lab=(el.tagName==='INPUT'||el.tagName==='SELECT')?el.closest('label'):null;
        const cible=lab||el;
        const r=cible.getBoundingClientRect();
        const cs2=getComputedStyle(el);
        /* ⚠ ON MESURE LE HALO, ON NE LE SUPPOSE PLUS (v5.6). Le contrôle créditait 8 px dès
           qu'un élément était en position relative — c'est-à-dire l'inset de -4px du chrome,
           écrit en dur. Tout halo PLUS GRAND était donc sous-compté (une cible de 46 px était
           déclarée trop petite), et tout halo plus PETIT ou absent était SURcompté — ce second
           sens est le dangereux : une position relative posée pour un tout autre motif offrait
           8 px gratuits à la mesure. On lit les quatre insets réels du pseudo-élément, et l'on
           ne compte que ce qui DÉBORDE de la boîte.
           ⚠ AUCUN ACCENT GRAVE DANS CE FICHIER : la sonde entière est une CHAÎNE GABARIT
           (const AUDIT = ...), un accent grave y ferme le gabarit et le reste du code devient
           du texte — erreur de syntaxe à 100 lignes de là, sur un mot français. */
        const ha=getComputedStyle(el,'::after');
        const neg=v=>{const n=parseFloat(v);return (isFinite(n)&&n<0)?-n:0;};
        const hasHalo=ha&&ha.content&&ha.content!=='none'&&ha.position==='absolute';
        const haloY=hasHalo?neg(ha.top)+neg(ha.bottom):0;
        const haloX=hasHalo?neg(ha.left)+neg(ha.right):0;
        /* A713 : UN LIEN ETIRE (son ::after en inset 0 couvre son conteneur positionne, pas lui : la rangee entiere
           accepte le tap) se mesure sur ce conteneur. Releve du seuil a 32 px (regle 9) : sans cela le titre
           d une rangee d accueil, 25 px de haut dans une rangee de 60, rougissait a tort. */
        const etire=hasHalo&&cs2.position==='static'&&!haloY&&!haloX&&parseFloat(ha.top)===0&&parseFloat(ha.left)===0&&el.offsetParent;
        const rz=etire?el.offsetParent.getBoundingClientRect():r;
        const h=Math.round(rz.height+haloY),w=Math.round(rz.width+haloX);
        const crisis=document.body.classList.contains('view-read');
        const need=crisis?44:32;   /* regle 9 : 32 px hors session (le seuil etait 24) */
        if(h<need||w<24) out.targets.push({sel:el.className||el.tagName,w,h,need,txt:(el.textContent||'').trim().slice(0,24)});
        /* ⚠ LE HALO SE VÉRIFIE EN CAPTURE, PAS SEULEMENT EN GÉOMÉTRIE (audit design v5.19).
           La sonde lisait les insets du ::after et créditait la surface — sans jamais vérifier
           qu'un tap dans le halo ATTEINT l'élément. Or un ancêtre en overflow:hidden rogne le
           pseudo-élément : le halo existe en géométrie et n'existe pas au doigt. Mesuré sur
           « filtres : aides » (.dir-hf, 72×18, halo -8px rogné par .dir-hs) : elementFromPoint
           à 5 px au-dessus du rectangle rendait .dir-wrap, pas le bouton — un vert faux, la
           famille exacte de la leçon v4.31.1 (un contrôle aveugle au défaut qu'il couvre).
           On ne teste que les éléments dont la conformité REPOSE sur le halo (boîte seule sous
           le seuil), au MILIEU de chaque côté à halo non nul, et seulement si le point est dans
           la fenêtre — hors fenêtre on s'abstient, on ne fabrique pas de rouge. */
        else if(hasHalo&&cible===el&&(r.height<need||r.width<24)){
          const iw=window.innerWidth,ih=window.innerHeight;
          const cx=r.left+r.width/2,cy=r.top+r.height/2;const pts=[];
          /* GARDE D'OCCLUSION : si le CENTRE même de l'élément n'est pas atteignable (fenêtre
             ouverte par-dessus, voile), le halo n'est pas le sujet — la première passe de cette
             sonde a rougi sur le chrome DERRIÈRE la feuille Plan, un rouge fabriqué. On ne juge
             la capture du halo que d'un élément dont la boîte, elle, capte. */
          const c0=(cx>0&&cy>0&&cx<iw&&cy<ih)?document.elementFromPoint(cx,cy):null;
          if(!c0||(c0!==el&&!el.contains(c0))){/* occlus ou hors fenêtre : pas de verdict */}
          else{
          if(r.height<need){if(neg(ha.top)>0.5)pts.push([cx,r.top-neg(ha.top)/2]);
            if(neg(ha.bottom)>0.5)pts.push([cx,r.bottom+neg(ha.bottom)/2]);}
          if(r.width<24){if(neg(ha.left)>0.5)pts.push([r.left-neg(ha.left)/2,cy]);
            if(neg(ha.right)>0.5)pts.push([r.right+neg(ha.right)/2,cy]);}
          for(const p of pts){
            if(p[0]<1||p[1]<1||p[0]>iw-1||p[1]>ih-1)continue;
            const hit=document.elementFromPoint(p[0],p[1]);
            /* A1154 — UNE COUCHE COLLANTE N'EST PAS UN VOISIN. Le halo d'un élément du flux qui passe SOUS une couche
               collante ou fixe (le champ de recherche de la Liste, sa rangée ‹ n / m ›) est rogné par la position de
               défilement, pas par le dessin : un cran de défilement le dégage. Même règle que le centre occlus plus
               haut — pas de verdict. Un élément lui-même collant, ou rogné par un voisin du flux, reste jugé. */
            const couche=x=>{for(let e=x;e&&e!==document.body;e=e.parentElement){const ps=getComputedStyle(e).position;if(ps==='sticky'||ps==='fixed')return true;}return false;};
            if(hit&&hit!==el&&!el.contains(hit)&&couche(hit)&&!couche(el))continue;
            if(hit&&hit!==el&&!el.contains(hit)){
              out.targets.push({sel:(el.className||el.tagName)+' — halo rogné, capture perdue',w,h,need,txt:(el.textContent||'').trim().slice(0,24)});
              break;}
          }}
        }
      }
    });
  });
  // « hors chemin » : jamais signalé par la seule opacité (règle projet + WCAG 1.4.1)
  document.querySelectorAll('.rail-lad .pl-line.off').forEach(el=>{
    const o=px(getComputedStyle(el).opacity);
    if(o<1) out.misc.push({sel:'.rail-lad .pl-line.off',pb:'opacité '+o+' — hors chemin doit être en encre + mention'});
  });
  return out;
})()`;

const browser = await moteur().launch();
const errs=[]; let fails=0, checks=0;
let inventaireFait=false;
const report=(label,arr,fmt)=>{ checks++; if(!arr.length){return;} fails++;
  console.log('  ✗ '+label);
  arr.slice(0,6).forEach(x=>console.log('      '+fmt(x)));
  if(arr.length>6)console.log('      … +'+(arr.length-6)+' autres'); };

// ---- surfaces à auditer -------------------------------------------------
/* ⚠ CINQ SURFACES MANQUAIENT, ET LE PLANCHER SERVI N'ÉTAIT PAS AUDITÉ (audit design v5.0.0).
   La bibliothèque n'était mesurée qu'à 1100 px — c'est-à-dire JAMAIS en voie étroite, là où vivent
   les chips de filtre, le rail A→Z et les rangées du répertoire. La lecture d'une RÉFÉRENCE, le
   mode STATIQUE, le MONITEUR et l'éditeur de PROTOCOLE n'y étaient pas du tout. Et 320 px — le
   plancher que le dossier déclare servir, celui de WCAG 1.4.10 — n'était mesuré que sur l'écran
   d'entrée invité. Un défaut hors scope n'est pas un défaut absent (leçon v4.75.0). */
const SURFACES = [
  /* A1465 · Passer par les fonctions de rendu, avec des données locales.
     Chaque contexte est jeté après une seule fenêtre. */
  {nom:'schéma agrandi', w:390, scope:'#flowFull', fn:async()=>{
    openFlowFull(fiches[0]);
    const svg=document.querySelector('#flowFull .ff-scroll > svg[data-bw]');
    const largeur=svg.getBoundingClientRect().width;
    document.querySelector('[data-zoomf="in"]').click();
    if(svg.getBoundingClientRect().width<=largeur)throw new Error('Le schéma ne s’agrandit pas');
    document.querySelector('[data-zoomf="reset"]').click();}},
  {nom:'image agrandie', w:390, scope:'#lightbox', fn:async()=>{
    openLightbox(document.createElement('canvas').toDataURL(),'Exemple');}},
  {nom:'revue IA', w:390, scope:'#aiRevModal', fn:async()=>{
    await revueOuvrir(JSON.stringify({version:3,fiches:[fiches[0]],categories:[],protocols:[]}),{});}},
  {nom:'ajout dans l’aide', w:390, scope:'#edAddModal', prep:'edit', fn:async()=>{edAddOpen(state.draft);}},
  {nom:'compression', w:390, scope:'#imgzModal', fn:async()=>{
    imgzPropose(new Map([[document.createElement('canvas').toDataURL(),1]]),{ctx:'Exemple'});}},
  {nom:'connexion hors ligne', w:390, scope:'#linkModal', fn:async()=>{
    Sync.online=()=>false;await Link.start('connect');}},
  {nom:'suivi de la fiche', w:390, scope:'#suiviBlkModal', fn:async()=>{suiviBlkOpen(fiches[0].id);}},
  {nom:'suivi', w:390, scope:'#suiviModal', fn:async()=>{openRead(fiches[0].id);await __acCalme(400);suiviOpenView();}},
  {nom:'révision', w:390, scope:'#apprModal', fn:async()=>{ia.rev=true;openRead(fiches[0].id);await __acCalme(400);apprOpenView();}},
  {nom:'tâche de suivi', w:390, scope:'#suiviEdModal', fn:async()=>{suiviBlkOpen(fiches[0].id);suiviEdOpen({ent:fiches[0].id,k:'task'});}},
  {nom:'veille', w:390, scope:'#veilleModal', fn:async()=>{openRead(fiches[0].id);await __acCalme(400);veilleOpenView();}},
  {nom:'réglages IA', w:390, scope:'#iaSetModal', fn:async()=>{iaSetOpen('root');}},
  {nom:'consignes IA', w:390, scope:'#iaSetModal', fn:async()=>{iaSetOpen('cons');}},
  {nom:'ajout de veille', w:390, scope:'#veilleElModal', fn:async()=>{veilleAddOpen();}},
  {nom:'veille d’une aide', w:390, scope:'#veilleElModal', fn:async()=>{veilleElOpen(fiches[0].id);}},
  {nom:'choix de lecture', w:390, scope:'#iaModal', fn:async()=>{
    ia.rev=true;ia.on=true;ia.t.lire=true;iaAsk('lire',{choix:true,title:'Exemple'});}},
  {nom:'partage en session', w:390, scope:'#shareModal', prep:'read', fn:async()=>{openShareSheet();}},
  {nom:'scanner sans caméra', w:390, scope:'#scanOv', fn:async()=>{
    slScanStart=async()=>{};await slScanOverlay({title:'Scanner un code'});}},
  {nom:'menu de lecture', w:390, scope:'#moreMenu', fn:async()=>{
    openRead(fiches[0].id);await __acCalme(400);openMoreMenu();}},
  {nom:'Moi depuis la bibliothèque', w:390, scope:'#meView', fn:async()=>{openAuth();}},
  {nom:'connexion depuis une aide', w:320, scope:'#authModal', fn:async()=>{
    openRead(fiches[0].id);await __acCalme(400);openAuth(true);}},
  {nom:'créer par import', w:390, scope:'#createModal', fn:async()=>{await openCreateDlg();renderCreateDlg('import');}},
  {nom:'créer avec une IA', w:390, scope:'#createModal', fn:async()=>{await openCreateDlg();renderCreateDlg('ia');}},
  {nom:'échec au démarrage', w:320, scope:'.boot-card', noSeed:true,
    init:()=>{navigator.storage.persist=()=>{throw new Error('Stockage indisponible');};}},

  { nom:'bibliothèque',        w:1100, prep:null },
  { nom:'bibliothèque étroite',w:320,  prep:null },
  { nom:'lecture 320',         w:320,  prep:'read' },
  { nom:'lecture étroite',     w:390,  prep:'read' },
  { nom:'lecture + rail',      w:1280, prep:'read' },
  { nom:'feuille Plan',        w:1280, prep:'plan', surface:'#planModal' },
  { nom:'éditeur',             w:1100, prep:'edit' },
  { nom:'dialogue Créer',      w:390,  prep:'dlg:openCreateDlg',  scope:'#createModal' },
  { nom:'gérer catégories',    w:390,  prep:'dlg:openCatMgr',     scope:'#catModal' },
  { nom:'fenêtre Compte',      w:390,  scope:'#authModal', fn:async()=>{
      openRead(fiches[0].id);await __acCalme(400);openAuth();} },
  { nom:'où sont mes fiches',  w:390,  prep:'dlg:openStorageInfo',scope:'#storageModal' },
  { nom:'prendre en main',     w:390,  prep:'dlg:openGuide',      scope:'#guideModal' },   // A466
  /* A467 : la bulle de l'exercice guidé, ouverte par son vrai point d'entrée. A961/A963 : la carte d'entrée a vécu —
     c'est le choix de la touche « ▲ Exercice » qu'on mesure à sa place, et le guide démarre l'exercice lui-même. */
  { nom:'choix de la touche Exercice', w:390, scope:'.catmenu', fn: async()=>{
      const f=fiches.find(x=>/Arrêt cardiaque/.test(x.title));openRead(f.id);await __acCalme(400);
      document.getElementById('exoKey').click();await __acCalme(300); } },
  { nom:'bulle exercice guidé', w:390, scope:'#gdTip', fn: async()=>{
      const f=fiches.find(x=>/Arrêt cardiaque/.test(x.title));await guideStart(f);await __acCalme(600); } },
  { nom:'bienvenue',           w:390,  scope:'#welcomeModal', noSeed:true, fn: async()=>{} },
  /* v5.44 : la fenêtre des outils du contenu rédigé (une fenêtre, deux corps), ouverte par ses vraies
     fonctions depuis un éditeur de référence réel. */
  { nom:'tableau en grille',   w:390,  scope:'#mdToolModal', fn: async()=>{
      const p=migrateProtocol({...blankProtocol(),title:'Référence',body:'| Médicament | Dose |\n|---|---|\n| Adrénaline | 0,5 mg |'});
      protocols.push(p);await openProtocolEdit(p.id);const ta=document.getElementById('p-body');ta.focus();ta.setSelectionRange(2,2);mdTblOpen(ta); } },
  /* A583 : la feuille d'une image de référence, ouverte par sa vignette dans un éditeur réel. */
  { nom:'feuille d’une image', w:390,  scope:'#miModal', fn: async()=>{
      const c=document.createElement('canvas');c.width=8;c.height=6;const data=c.toDataURL('image/png');
      const p=migrateProtocol({...blankProtocol(),title:'Référence',body:'![](img:i_a)',images:[{id:'i_a',data,w:8,h:6,caption:'',scale:100}]});
      protocols.push(p);await openProtocolEdit(p.id);await __acCalme(200);document.querySelector('[data-mitile]').click(); } },
  /* A585 : la même feuille dans l'éditeur d'AIDE (légende, « Affichée dans », remplacer, retirer). */
  { nom:'feuille d’une image d’aide', w:390, scope:'#miModal', fn: async()=>{
      const f=fiches.find(x=>/Arrêt cardiaque/.test(x.title));await openEdit(f.id);await __acCalme(300);
      const c=document.createElement('canvas');c.width=8;c.height=6;
      state.draft.images=[{id:'g1',data:c.toDataURL('image/png'),w:8,h:6,caption:'Sonde'}];renderEditor();await __acCalme(200);
      document.querySelector('[data-mitile]').click(); } },
  { nom:'texte collé',         w:390,  scope:'#mdToolModal', fn: async()=>{
      const p=migrateProtocol({...blankProtocol(),title:'Référence',body:'a'});
      protocols.push(p);await openProtocolEdit(p.id);const ta=document.getElementById('p-body');
      mdPasteOpen(ta,mdFromPaste('<p><b>Conduite</b></p><ul><li>Allonger</li></ul>','Conduite\nAllonger'),'Conduite\nAllonger'); } },
  { nom:'confirmation',        w:390,  scope:'#confirmModal', fn: async()=>{
      confirmDlg('Cette action est irréversible. Les sessions liées restent dans l’historique.',
        {title:'Supprimer la fiche ?',yes:'Supprimer',danger:true}); } },
  { nom:'historique sessions', w:390,  scope:'#sessModal', fn: async()=>{
      const f=fiches.find(x=>/Arrêt cardiaque/.test(x.title));
      openRead(f.id);await __acCalme(400);
      document.getElementById('sessStart').click();await __acCalme(450);
      openSessHist(); } },
  { nom:'terminer la session', w:390,  scope:'#endSessModal', fn: async()=>{
      const f=fiches.find(x=>/Arrêt cardiaque/.test(x.title));
      openRead(f.id);await __acCalme(400);
      document.getElementById('sessStart').click();await __acCalme(450);
      confirmEndSession(f); } },
  /* L'index ⚡ n'est plus une FENÊTRE mais un dépliant DANS la carte (v5.0.0, audit design) : la
     surface change de porteur, pas de nature — on l'ouvre par son vrai point d'entrée, et il faut
     DEUX événements pour qu'un index existe (à un seul, l'événement est le bouton). */
  { nom:'excursions',       w:390,  scope:'#dockSheet', fn: async()=>{
      const f=fiches.find(x=>/Arrêt cardiaque/.test(x.title));
      f.excursions=[{label:'Laryngospasme',target:f.blocks[1].id},
                    {label:'Choc réfractaire',target:f.blocks[0].id}];
      await Data.put(f);openRead(f.id);await __acCalme(400);
      const sb=document.getElementById('sessStart');if(sb)sb.click();
      await __acCalme(500);
      const b=document.querySelector('#cxKey');if(b)b.click();
      await __acCalme(350); } },
  { nom:'versions précédentes',w:390,  scope:'#versModal', fn: async()=>{
      const f=fiches.find(x=>/Arrêt cardiaque/.test(x.title));
      await Data.putBackup({bid:uid('bk'),ficheId:f.id,at:Date.now(),data:JSON.parse(JSON.stringify(f))});
      openVersions(f.id); } },
  { nom:'corbeille (A1170)',    w:390,  scope:'#trashModal', fn: async()=>{
      const f=fiches.find(x=>/Anaphylaxie/.test(x.title));
      await softDelete(f);fiches=fiches.filter(x=>x.id!==f.id);
      await openTrash(); } },
  { nom:'visionneuse PDF',     w:390,  scope:'#pdfModal', fn: async()=>{
      const f=fiches.find(x=>/Arrêt cardiaque/.test(x.title));
      const by=new TextEncoder().encode('%PDF-1.4\n1 0 obj<</Type/Catalog/Pages 2 0 R>>endobj\n2 0 obj<</Type/Pages/Kids[3 0 R]/Count 1>>endobj\n3 0 obj<</Type/Page/Parent 2 0 R/MediaBox[0 0 300 400]>>endobj\ntrailer<</Root 1 0 R>>');
      await IDB.putAtt({id:'att-x',buf:by.buffer,size:by.byteLength,type:'application/pdf',createdAt:Date.now(),dirty:0});
      await openPdfViewer({id:'att-x',name:'Protocole.pdf',size:by.byteLength},f); } },
  { nom:'membres bibliothèque',w:390,  scope:'#membersModal', fn: async()=>{
      myLibraries=[{id:'lib-x',name:'Urgences',role:'admin'}];
      rest=async(_,path)=>path.endsWith('/list_members')
        ?[{email:'membre@example.org',role:'admin'},{email:'invitation@example.org',role:'editor',pending:true}]
        :[{ai_ok:true}];
      await openMembers('lib-x'); } },
  /* ADMINISTRATION (v5.55, A494) — remplace « comptes en attente ». Aucun serveur ici : la lecture de l'instance
     est POSÉE (fixture), puis la page s'ouvre par son VRAI point d'entrée (`openAdmin`) ; `_admBusy` tient la
     relecture, qui sinon remplacerait la fixture par des sections « schéma à rejouer ». 60 comptes : la liste
     passe en recherche + filtres + sélection, la forme qu'on veut mesurer. */
  { nom:'administration',      w:390,  scope:'#admModal', fn: async()=>{
      const acc=[];for(let i=0;i<60;i++)acc.push({user_id:'00000000-0000-0000-0000-'+String(i).padStart(12,'0'),email:'compte'+i+'@hopital.exemple',status:i<5?'pending':'approved',is_admin:i===9,can_create:i===10,libraries:i%3,created_at:new Date(Date.UTC(2026,8,1+i)).toISOString()});
      _admD={t:Date.now(),stats:{users:55,fiches_perso:10,fiches_shared:30,protocols:4,shares_live:1,shares_rows:3,sessions:20,libraries:2,storage_bytes:2e6,attachments_bytes:9e6,images_bytes:3e6,videos_bytes:4e6},
        acc,un:null,libs:[{id:'lib-a',name:'Urgences',creator:'compte3@hopital.exemple',members:12,admins:0,aids:8,protocols:1}],
        reqs:[{id:'r1',email:'compte2@hopital.exemple',name:'Pédiatrie',invitees:['x@y.fr'],role:'editor',created_at:new Date().toISOString()}],
        mode:'creators',users:acc.map(u=>({user_id:u.user_id,email:u.email,is_admin:u.is_admin,can_create:u.can_create})),approval:true};
      _admBusy=Promise.resolve(_admD);openAdmin(); } },
  { nom:'administration · comptes', w:390, scope:'#admModal', fn: async()=>{
      const acc=[];for(let i=0;i<60;i++)acc.push({user_id:'00000000-0000-0000-0000-'+String(i).padStart(12,'0'),email:'compte'+i+'@hopital.exemple',status:i<5?'pending':'approved',is_admin:i===9,can_create:false,libraries:1,created_at:new Date(Date.UTC(2026,8,1+i)).toISOString()});
      _admD={t:Date.now(),stats:null,acc,un:null,libs:[],reqs:[],mode:'admins',users:[],approval:true};
      _admBusy=Promise.resolve(_admD);openAdmin('comptes');
      await __acCalme(200);document.querySelector('#admBody [data-admsel]').click();
      await __acCalme(150);document.querySelector('#admBody [data-admpick]').click(); } },
  { nom:'administration · règles (liste, A1016)', w:390, scope:'#admModal', fn: async()=>{
      _admD={t:Date.now(),stats:null,acc:[{user_id:'00000000-0000-0000-0000-000000000001',email:'a@hopital.exemple',status:'pending',is_admin:false,can_create:false,libraries:0}],un:null,libs:[],reqs:[],mode:'creators',
        users:[{user_id:'00000000-0000-0000-0000-000000000002',email:'b@hopital.exemple',is_admin:false,can_create:true}],approval:true};
      _admBusy=Promise.resolve(_admD);openAdmin('regles');
      await __acCalme(200); } },
  { nom:'administration · règles', w:390, scope:'#admModal', must:'#admModal [role=alertdialog]', fn: async()=>{
      _admD={t:Date.now(),stats:null,acc:[{user_id:'00000000-0000-0000-0000-000000000001',email:'a@hopital.exemple',status:'pending',is_admin:false,can_create:false,libraries:0}],un:null,libs:[],reqs:[],mode:'creators',
        users:[{user_id:'00000000-0000-0000-0000-000000000002',email:'b@hopital.exemple',is_admin:false,can_create:true}],approval:true};
      _admBusy=Promise.resolve(_admD);openAdmin('regles','nc');
      await __acCalme(200);document.querySelector('#admBody [data-admap]').click(); } },
  { nom:'erreur de synchro',   w:390,  scope:'#syncErrModal', fn: async()=>{
      if(typeof openSyncErr==='function')openSyncErr('La synchronisation a échoué : réseau indisponible.'); } },
  { nom:'joindre un document', w:390,  scope:'.popmenu.sheet', must:'.popmenu.sheet [data-pickopt]', fn: async()=>{
      const f=fiches.find(x=>/Arrêt cardiaque/.test(x.title));
      const by=new TextEncoder().encode('%PDF-1.4\ntrailer<</Root 1 0 R>>');
      await IDB.putAtt({id:'att-y',buf:by.buffer,size:by.byteLength,type:'application/pdf',createdAt:Date.now(),dirty:0});
      // Un document joint AILLEURS : sans lui, la liste filtrable serait vide et ne mesurerait rien.
      const g=fiches.find(x=>x.id!==f.id);
      if(g){g.docs=[{id:'att-y',name:'Annexe partagée.pdf',size:by.byteLength}];await Data.put(g);}
      openEdit(f.id);await __acCalme(500);
      attAddMenu(state.draft,()=>{}); } },   // A846 : le choix de document (recherche, parcourir)
  /* ATELIER D'IMPORT (v5.7, A129) : la surface où l'on décide de ce qui entre dans la
     bibliothèque. Ouverte par son VRAI point d'entrée — `readImportFile`, l'entonnoir des trois
     portes — avec un fichier qui porte les DEUX natures et une pastille de relecture : sans
     elles, la moitié des objets de la rangée ne serait pas mesurée. */
  { nom:'atelier d\'import',    w:390,  scope:'#impModal', must:'.imp-row', fn: async()=>{
      const j=JSON.stringify({version:3,categories:[],fiches:[
        {id:'a11ya',title:'Import — aide validée',status:'validated',start:'ba',
         blocks:[{id:'ba',kind:'do',title:'Gestes',items:['Un geste','Un autre']}]},
        {id:'a11yb',title:'Import — aide à relire',status:'draft',start:'bb',
         blocks:[{id:'bb',kind:'do',title:'Long',items:['1','2','3','4','5','6','7','8','9']}]}],
        protocols:[{id:'a11yc',title:'Import — référence',status:'review',body:'Texte',sources:['Recos 2024']}]});
      readImportFile(new File([j],'a11y.json'));
      await __acCalme(600); } },
  /* A383 : la feuille « Réglages de l'étape », ouverte par son bouton, sur une étape d'un bloc qui se
     répète — les trois sections (importance, coche, moment) sont alors toutes rendues. */
  { nom:'réglages de l\'étape', w:390,  scope:'#stepSetModal', fn: async()=>{
      const f=fiches.find(x=>/Arrêt cardiaque/.test(x.title));
      openEdit(f.id);await __acCalme(500);
      const li=[...document.querySelectorAll('.blk .li')].find(l=>/Adrénaline/.test(l.querySelector('textarea[data-sf]').value));
      li.querySelector('.li-set').click();await __acCalme(300); } },
  /* A938 : la feuille de réglages d'un minuteur, d'un compteur, d'une complication, ouverte par SA rangée. Le minuteur
     de l'adrénaline porte tout : nom trop long (« Nom court » ouvert), durée, interrupteur, « Lancé par » à deux étapes. */
  { nom:'réglages d\'un minuteur', w:390, scope:'#tmSetModal', fn: async()=>{
      const f=fiches.find(x=>/Arrêt cardiaque/.test(x.title));
      openEdit(f.id);await __acCalme(500);
      const i=state.draft.timers.findIndex(t=>/Adrénaline/.test(t.label));
      document.querySelector('.tmr[data-ti="'+i+'"] .tmr-b').click();await __acCalme(300); } },
  { nom:'réglages d\'un compteur', w:390, scope:'#tmSetModal', fn: async()=>{
      const f=fiches.find(x=>/Arrêt cardiaque/.test(x.title));
      openEdit(f.id);await __acCalme(500);
      document.querySelector('.tmr[data-ci="0"] .tmr-b').click();await __acCalme(300); } },
  { nom:'réglages d\'une complication', w:390, scope:'#tmSetModal', fn: async()=>{
      const f=fiches.find(x=>/Arrêt cardiaque/.test(x.title));
      openEdit(f.id);await __acCalme(500);
      document.querySelector('.tmr[data-xi="0"] .tmr-b').click();await __acCalme(300); } },
  { nom:'lier une aide',      w:390,  scope:'.popmenu.sheet', must:'.popmenu.sheet [data-pickopt]', fn: async()=>{
      const f=fiches.find(x=>/Arrêt cardiaque/.test(x.title));
      openEdit(f.id);await __acCalme(500);
      openRelPicker(state.draft,()=>{}); } },
  { nom:'compte-rendu',        w:390,  scope:'#reportModal', fn: async()=>{
      // exportSessionReport prend un ID et lit `sessions` (les ARCHIVÉES) : le seul chemin est
      // donc de dérouler la session complète — ouvrir, démarrer, terminer.
      const f=fiches.find(x=>/Arrêt cardiaque/.test(x.title));
      openRead(f.id);await __acCalme(400);
      document.getElementById('sessStart').click();await __acCalme(500);
      confirmEndSession(f);await __acCalme(300);
      document.getElementById('endSessYes').click();await new Promise(r=>setTimeout(r,800));
      const last=sessions[sessions.length-1];
      if(last)exportSessionReport(last.id); } },
  /* ÉCRAN D'ENTRÉE D'UN INVITÉ (v4.47.0) : la SEULE surface que verra un soignant sans compte, sur
     son propre téléphone, en pleine intervention. Elle n'est pas une `.ai-modal` — elle échappait
     donc au balayage des 20 fenêtres. Mesurée à 320 px, la largeur la plus contrainte servie :
     c'est un écran qu'on remplit debout, sur l'appareil qu'on a en main.
     Point d'entrée RÉEL (`openJoinScreen`, la fonction qu'appellent le démarrage par appariement
     ET le bandeau système), jamais un `hidden=false` posé à la main. Le dépliage de la notice est
     le geste de l'utilisateur, pas une reconstruction d'état : sans lui, le texte qui porte
     l'information légale ne serait pas mesuré du tout. */
  { nom:'mode statique',       w:390,  prep:'read', fn: async()=>{
      const b=document.getElementById('allBtn'); if(b)b.click();
      await __acCalme(500); } },
  { nom:'lecture de référence',w:390,  fn: async()=>{
      protocols.push(migrateProtocol({id:'pA11y',title:'Référence témoin',kind:'reference',
        body:'# Titre A\n\ntexte de la référence\n\n## Sous-titre\n\n- [ ] tâche\n\n## Autre\n\ntexte'}));
      openProtocolRead('pA11y'); await __acCalme(500); } },
  { nom:'éditeur de protocole',w:1100, fn: async()=>{
      protocols.push(migrateProtocol({id:'pEd',title:'Référence à écrire',kind:'reference',body:'# A\n\nx'}));
      await openProtocolEdit('pEd'); await __acCalme(500); } },
  /* ═══ ÉTATS ═══ (audit design v5.0.0 — ACTION 1, et c'est la plus importante du rapport).
     Ce harnais ouvrait chaque surface AU REPOS. Or DEUX violations AA ont vécu à l'écran sans
     qu'il les voie, parce qu'elles n'existent qu'après un geste : le surlignage de recherche
     (3,64:1 en clair, 1,76:1 en sombre) et le vert du retour d'excursion (1,9:1 en sombre). Un
     harnais qui ne mesure que le repos ne couvre pas la moitié de ce qu'il prétend couvrir.
     Chaque entrée ci-dessous CONSTRUIT son état par les gestes réels de l'application. */
  /* BIBLIOTHÈQUE VIDE — le premier écran d'un nouveau venu, et il n'était mesuré nulle part : la
     surface « bibliothèque » est ouverte AVEC les fiches d'exemple, donc l'état vide n'existe
     jamais dans le balayage. Il porte pourtant du texte à 13,5 px en encre douce et des glyphes
     de registre (rouge, ambre, gris d'absence) : exactement ce que ce harnais existe pour voir.
     ⚠ ON VIDE LES LISTES, ON NE FABRIQUE PAS L'ÉCRAN : c'est `renderHomeList` qui décide, sur la
     même condition que chez l'utilisateur (rien à afficher, aucun filtre, droit de créer). */
  { nom:'état · bibliothèque vide', w:390, must:'.emp-intro.emp-court [data-emptynew]', fn: async()=>{
      fiches.length=0; protocols.length=0;
      state.section='all'; state.q=''; state.cat=''; state.view='library';
      render(); await __acCalme(400); } },
  /* FILTRES POSÉS (audit design v5.19 ; A429 : les puces .af-bar remplacent la phrase .dir-hf) : le déclencheur n'existe
     qu'avec un filtre actif — il ne vivait donc dans AUCUNE surface mesurée, et son halo rogné
     par .dir-hs (overflow:hidden) est resté invisible au harnais. Un défaut hors scope n'est
     pas un défaut absent (leçon v4.75.0, redite). Le filtre se pose par l'état que l'app lit
     elle-même (state.section), puis render() décide — on ne fabrique pas l'écran. */
  { nom:'état · filtres posés', w:1100, must:'.af-bar', fn: async()=>{
      state.section='fiches'; state.view='library'; render();
      await __acCalme(400); } },
  { nom:'état · recherche active', w:390, prep:'read', must:'mark.pf-h', fn: async()=>{
      const b=document.getElementById('allBtn'); if(b)b.click();
      await __acCalme(600);
      const q=document.getElementById('pfQ');
      if(q){q.value='adrénaline';q.dispatchEvent(new Event('input',{bubbles:true}));}
      await __acCalme(450); } },
  { nom:'état · excursion (retour)', w:390, prep:'read', must:'[data-cxback]', fn: async()=>{
      /* ⚠ ON NE RÉ-OUVRE PAS LA FICHE : `openRead` reconstruit le Runtime, donc la session
         démarrée par la préparation disparaîtrait — et `cxEnter` refuse d'enregistrer un retour
         hors session. On ajoute la déclaration et l'on re-rend le journal, rien de plus. */
      const f=state.fiche;
      f.excursions=[{label:'Laryngospasme',target:f.blocks[1].id}];
      /* v5.6 : l'entrée sur complication est passée au DOCK. La touche ⚡︎ est peinte par le
         chrome (applyViewChrome), pas par le journal : un `renderOvOnly` ne la ferait pas
         paraître, et le témoin mesurerait un écran où rien n'a été construit. */
      render(); await __acCalme(400);
      const k=document.getElementById('cxKey'); if(k)k.click();
      await __acCalme(350);
      const g=document.querySelector('#dockSheet [data-cxgo]'); if(g)g.click();
      await new Promise(r=>setTimeout(r,700)); } },
  { nom:'état · minuteur échu', w:390, prep:'read', must:'.seg.due,.tmcard.due', fn: async()=>{
      /* Les minuteurs du Runtime sont un DICTIONNAIRE par id, pas un tableau — et l'échéance se
         calcule sur `elapsedMs` + `lastStart`, pas sur une durée nue. On arme, puis on antidate. */
      const R=Runtime, ks=Object.keys(R.timers||{});
      const src=(state.fiche.timers||[])[0];
      /* ⚠ ET IL FAUT COUPER `autoloop` : un minuteur à cycles se REMET À ZÉRO à l'échéance, donc
         il n'est jamais « échu » — l'état qu'on veut mesurer ne pouvait pas exister. */
      if(ks.length&&src){const t=R.timers[ks[0]];
        t.autoloop=false;src.autoloop=false;
        t.running=true;t.elapsedMs=0;t.lastStart=Date.now()-((src.seconds||60)*1000+9000);}
      if(typeof tickAll==='function')tickAll();
      await __acCalme(500); } },
  /* Le volet Outils ouvert n'était mesuré par aucune surface : « MAINTENIR » y tenait 2,64:1
     (collision de cascade, audit UX 27/09/2026 N1). Minuteur arrêté : la remise à zéro est active. */
  { nom:'état · volet Outils', w:390, prep:'read', must:'.rt-dock .tm-reset .tmr-hint', fn: async()=>{
      const k=document.getElementById('cbTimers'); if(k)k.click();
      await __acCalme(600); } },
  { nom:'état · index ⚡ déplié', w:390, prep:'read', must:'#dockSheet .ds-row', fn: async()=>{
      const f=state.fiche;
      f.excursions=[{label:'Laryngospasme',target:f.blocks[1].id},
                    {label:'Choc réfractaire',target:f.blocks[0].id}];
      renderOvOnly(); await __acCalme(350);
      const b=document.querySelector('#cxKey'); if(b)b.click();
      await __acCalme(450); } },
  /* ═══ ÉTATS D'ITEM (v5.0.0, audit design A1-2) ═══
     LES CINQ ÉTATS DE SURFACE ci-dessus mesuraient des ÉCRANS après un geste. Aucun ne mesurait
     l'état d'un ITEM — et c'est par là qu'une violation AA a survécu à 443 contrôles verts :
     l'étape COCHÉE, c'est-à-dire l'état le plus fréquent de toute l'application (en réanimation,
     la moitié des lignes à l'écran le sont), composait un texte à 2,55:1 en clair et 1,95:1 en
     SOMBRE. Le harnais ouvrait la fiche, mesurait des lignes vierges, et concluait.
     « Un contrôle qui ne rencontre pas son cas ne le couvre pas » est la leçon la plus redite de
     ce dossier ; elle n'avait pas été appliquée à la couverture du harnais lui-même. */
  { nom:'état · étape cochée', w:390, prep:'read', must:'ol.steps li.done .txt', fn: async()=>{
      /* On coche par le VRAI geste (clic sur la rangée), jamais en posant `.done` à la main :
         c'est `applyCheck` qui écrit l'état, et une classe posée de force mesurerait un rendu
         que l'application ne produit pas. Deux étapes, dont une SIGNALÉE si elle existe — la
         boîte teintée `.crit` change le fond effectif, donc le contraste à mesurer. */
      const li=[...document.querySelectorAll('ol.steps li[data-ck]')];
      if(li[0])li[0].click();
      const sig=li.find(e=>e.classList.contains('crit')||e.classList.contains('vigil'));
      if(sig)sig.click(); else if(li[1])li[1].click();
      /* La transition d'état dure 250 ms : mesurer avant, c'est mesurer une couleur en vol. */
      await __acCalme(600); } },
  { nom:'état · trace do-verify', w:390, prep:'read', must:'.stp-vf', fn: async()=>{
      /* La passe Do-Verify laisse DEUX marqueurs DURABLES et distincts de `checked` (v4.23.0) :
         « ✓✓ constaté » (`.stp-vf.ok`) et « △ écart » (`.stp-vf.gap`), peints sur la rangée par
         `paintStepTrace`. On mesure la TRACE, c'est-à-dire ce qui reste APRÈS la passe — c'est
         elle qu'on relit au débriefing, et elle vit sur la liste ordinaire.
         ⚠ Il faut SORTIR de la passe (`data-ovvx`) : pendant, les rangées sont des `.vstp`, un
         autre composant. Mesurer là aurait couvert l'écran de passe et laissé la trace dehors —
         exactement le trou que ces entrées existent pour fermer. */
      const v=document.querySelector('[data-ovverify]'); if(v)v.click();
      await __acCalme(450);
      const ok=document.querySelector('[data-ovvok]'); if(ok)ok.click();
      await __acCalme(350);
      const gap=document.querySelector('[data-ovvgap]'); if(gap)gap.click();
      await __acCalme(350);
      const x=document.querySelector('[data-ovvx]'); if(x)x.click();
      await __acCalme(600); } },
  { nom:'état · bloc hors chemin', w:1280, prep:'read', must:'.pl-line.off,.sv-cell.off,[class*="off"]', fn: async()=>{
      /* Le « hors chemin » est signalé par une encre douce PLUS la mention en toutes lettres —
         jamais par l'opacité seule (le harnais a une sonde dédiée pour ça). Il faut donc une
         DÉCISION dont une branche a été prise pour que l'autre devienne hors chemin. */
      const o=document.querySelector('[data-ovopt]'); if(o)o.click();
      await new Promise(r=>setTimeout(r,700)); } },
  { nom:'état · contrôles fermés (scribe)', w:390, prep:'read', must:'body.share-scribe', fn: async()=>{
      /* La grammaire de « fermé » du fichier — encre douce, filet neutre, `--amb-2`, ombre
         retirée — sert TROIS régimes (scribe, mode déplacement, lien mort). WCAG 1.4.3 exempte
         les composants inactifs du seuil, mais la sonde vérifie le reste de la surface, et
         surtout que le grisé ne déborde pas sur le contenu CLINIQUE, qui doit rester lisible. */
      document.body.classList.add('share-scribe');
      await __acCalme(400); } },
  { nom:'état · lien de partage mort', w:390, prep:'read', must:'.share-dead,[data-sharedead],#srLive', fn: async()=>{
      if(typeof Share!=='undefined'&&Share.freeze){Share.mode='guest';Share.freeze('over');}
      await __acCalme(500); } },
  { nom:'entrée invité',       w:320,  scope:'#joinScreen', fn: async()=>{
      openJoinScreen('K7M2P4Q9');
      const d=document.querySelector('#joinScreen .join-info'); if(d)d.open=true; } },
  /* LA FEUILLE DE FILTRES n'était ouverte par AUCUNE des surfaces de ce tableau (v5.19.6) — et
     c'est par là qu'un `#id` a pu reprendre en silence la respiration d'A268 (`padding` en
     raccourci) et rogner l'anneau de focus des chips, sept mois durant, sur la surface que l'on
     ouvre le plus souvent depuis la recherche. Point d'entrée RÉEL : le déclencheur `#filtTog`,
     qui n'existe que PENDANT une recherche (v5.18) — on pose donc la requête dans l'état que
     l'application lit elle-même, puis `render()` décide. */
  /* v5.30 (A353) : la feuille Filtrer a fusionné dans « Affichage » (chips de catégorie, segments).
     A556 : `#filtTog` est PURGÉ et, au téléphone, cette feuille ne fait plus que présenter (« Trier et présenter ») ;
     les chips de filtre — la surface qui avait rogné l'anneau de focus — ne vivent plus qu'en LARGE : on l'audite
     donc à 1100, par sa porte réelle (« Affichage », `#rangBtn`), et la feuille du téléphone à part. */
  { nom:'feuille affichage & filtres',  w:1100,  scope:'#viewSheet', must:'#viewSheetBody .catchip', fn: async()=>{
      state.view='library'; render();
      await __acCalme(350);
      const t=main.querySelector('#rangBtn'); if(t)t.click();
      await __acCalme(450); } },
  /* A556 : la feuille « Afficher » du grand titre porte désormais des réglages (crans de type) en tête de ses rangées. */
  { nom:'feuille afficher (titre)',  w:390,  scope:'.popmenu.sheet', must:'.popmenu.sheet [data-pknat]', fn: async()=>{
      state.view='library'; render();
      await __acCalme(350);
      const t=main.querySelector('#pgPick'); if(t)t.click();
      await __acCalme(450); } },
  { nom:'feuille trier et présenter',  w:390,  scope:'#viewSheet', must:'#viewSheetBody [data-vs^="sort:"]', fn: async()=>{
      state.view='library'; render();
      await __acCalme(350);
      const t=main.querySelector('#rangBtn'); if(t)t.click();
      await __acCalme(450); } },
  /* LA FEUILLE « GÉRER » (v5.20.0) : la contrepartie ÉTROITE des rangées de gestion de la colonne
     gauche — elle n'existe donc que sous 780 px, et rien d'autre ici ne l'ouvre. Point d'entrée
     RÉEL : la rangée « Gérer… » de la feuille « Afficher » du titre (A556 ; feuille Affichage en v5.30, `#mgrBtn` au socle). Elle ne s'ouvre que s'il y a une bibliothèque à administrer (sinon
     la rangée va DROIT au gestionnaire de catégories) : on pose donc le profil que l'application
     lit elle-même, puis `render()` décide. */
  { nom:'feuille gérer',       w:390,  scope:'#mgrSheet', must:'#mgrSheetBody [data-libedit]', fn: async()=>{
      myLibraries=[{id:'lib1',name:'Équipe déchocage',role:'admin'}];
      state.view='library'; render();
      await __acCalme(350);
      main.querySelector('#pgPick').click(); await __acCalme(300);   // A556 : la rangée vit dans « Afficher »
      const t=document.querySelector('.popmenu.sheet [data-pickopt="mgr"]'); if(t)t.click();
      await __acCalme(450); } },
  { nom:'nouvelle biblio.',    w:390,  scope:'#newLibModal', fn: async()=>{
      Auth.signedIn=()=>true;myCanCreateLib=true;openNewLib(); } },
  {nom:'notification après un geste', w:320, scope:'.toast.on', fn:async()=>{
    toast('Geste annulé',8000,true);}},
];

/* Tranches (v5.4.4, `--shard k/n`) : découpe de SURFACES au modulo — le lanceur joue les n
   tranches en parallèle, chacune couvrant les DEUX thèmes de ses surfaces ; la somme des lignes
   `##SEC` est vérifiée par audit-run (aucune troncature silencieuse). La section focus 2.4.11 ne
   tourne que dans la tranche 1 (la dupliquer mesurerait deux fois la même chose). */
const tranche = trancheArg();
const SURF = tranche ? SURFACES.filter((_, i) => i % tranche.n === tranche.k - 1) : SURFACES;

for (const theme of ['light','dark']) {
  console.log('\n══════ THÈME '+(theme==='dark'?'SOMBRE':'CLAIR')+' ══════');
  for (const S of SURF) {
    const page = await browser.newPage({ viewport:{width:S.w,height:900}, colorScheme:theme });
    page.on('pageerror',e=>errs.push(`${S.nom}/${theme}: ${e.message}`));
    // Les fenêtres liées au COMPTE interrogent Supabase : hors réseau, la console crie
    // « ERR_INTERNET_DISCONNECTED ». C est le contexte de la sonde, pas un défaut de la page —
    // on ne filtre QUE ce motif, pour ne pas masquer une vraie erreur.
    const bruitReseau=/ERR_INTERNET_DISCONNECTED|Failed to load resource|net::ERR_/;
    page.on('console',m=>{ if(m.type()==='error'&&!bruitReseau.test(m.text())) errs.push(`${S.nom}/${theme}: ${m.text()}`); });
    if(S.init)await page.addInitScript(S.init);
    if(S.scope==='#veilleModal')await page.route(u=>u.hostname!=='localhost',r=>r.abort());
    await page.goto(`http://localhost:${port}/index.html`);
    if(S.init)await page.locator(S.scope).waitFor({state:'visible'});
    else await page.waitForFunction(()=>!document.querySelector('.boot-load'),null,{timeout:10000});
    // A1465 · Rapprocher les fenêtres déclarées de la liste complète même en mode --shard.
    if(!inventaireFait){
      const absentes=await page.evaluate(scopes=>{
        const cibles=scopes.flatMap(sel=>[...document.querySelectorAll(sel)]);
        return [...document.querySelectorAll('[role="dialog"]')]
          .filter(d=>!cibles.some(c=>c===d||(c.id==='joinScreen'&&c===d.parentElement)))
          .map(d=>d.id||d.getAttribute('aria-labelledby')||d.outerHTML.slice(0,100));
      },SURFACES.map(s=>s.surface||s.scope).filter(Boolean));
      report('fenêtre sans scénario',absentes,id=>id);
      inventaireFait=true;
    }
    if (!S.noSeed) { await amorce(page);
    await page.evaluate(async(kind)=>{
      const a=[...document.querySelectorAll('button')].find(b=>b.textContent.trim()==='Toutes'); if(a)a.click();
      if(!kind)return;
      const c=[...document.querySelectorAll('.card-open')].find(x=>/Arrêt cardiaque/.test(x.textContent));
      const id=c.dataset.open;
      const f=fiches.find(x=>x.id===id);
      f.posology=['△ **ADRÉNALINE — IV** : 1 mg / 3–5 min','**Remplissage** : cristalloïdes','**O₂** : haut débit','**Amiodarone** : 300 mg'];
      f.sources=['Réanimation — recommandations 2023.'];
      if(kind==='edit'){openEdit(id);await __acCalme(350);return;}
      c.click();
      /* VT (direction A, lot 7) : sous startViewTransition le rendu d'openRead est différé d'une
         frame — on attend la CONDITION réelle (le bouton existe), pas un délai fixe : c'est la
         discipline d'amorce()/ouvrirFiche(), que cette sonde inline n'appliquait pas. */
      for(let i=0;i<40&&!document.getElementById('sessStart');i++)await __acCalme(50);
      document.getElementById('sessStart').click();
      await __acCalme(300);
      /* LOT T8 (v5.0.0) — le bouton « Se repérer » a QUITTÉ la rangée de commandes : son Échelle
         est devenue l'onglet « Parcours » du cran « Toute la fiche ». La FEUILLE, elle, existe
         toujours (menu ⋯, « complet » depuis le rail) et reste donc à mesurer : on l'ouvre par sa
         fonction plutôt que par un bouton disparu. Sans ce correctif la sonde ne rougissait pas —
         elle levait une exception et EMPORTAIT les seize harnais suivants (`&&` en chaîne), le
         défaut de la v4.70.1 exactement. */
      if(kind==='plan'){const b=document.getElementById('planBtn');
        if(b)b.click();else if(typeof openPlanSheet==='function')openPlanSheet();
        await __acCalme(300);}
    }, S.prep && S.prep.indexOf('dlg:')===0 ? null : S.prep); }
    // Fenêtres ouvertes par leur VRAI point d'entrée (jamais un classList.add('on') : une modale
    // forcée vide n'a pas le contenu qu'on veut mesurer, et produirait des verdicts faux).
    if (S.prep && S.prep.indexOf('dlg:') === 0) {
      const fn = S.prep.slice(4);
      await page.evaluate(async (f) => { try { window[f] ? window[f]() : eval(f + '()'); } catch (e) {}
        await __acCalme(400); }, fn);
    }
    // Fenêtres à contexte construit : leur préparation est une vraie fonction.
    if (S.fn) { await page.evaluate(S.fn); await page.waitForTimeout(700); }
    if (S.scope) await page.evaluate(s => { window.__acScope = s; }, S.scope);
    await calme(page, 250);

    /* ⚠ UN ÉTAT QUI NE S'EST PAS CONSTRUIT EST UN REPOS QU'ON MESURE EN CROYANT MESURER AUTRE
       CHOSE — c'est la leçon la plus redite du dossier. Chaque entrée d'état déclare donc CE QUI
       DOIT EXISTER, et son absence est un ÉCHEC, pas un silence. */
    // Une destination peut ouvrir un onglet au lieu de sa fenêtre. Une racine vide
    // rendrait TOUS les contrôles de la fenêtre verts par défaut.
    const surface=S.surface||S.scope;
    if(surface){
      const visible=await page.evaluate(sel=>[...document.querySelectorAll(sel)].some(e=>{
        const r=e.getBoundingClientRect();
        return r.width>0&&r.height>0&&r.right>0&&r.bottom>0&&r.left<innerWidth&&r.top<innerHeight
          &&getComputedStyle(e).visibility==='visible';
      }),surface);
      checks++;
      if(!visible){fails++;console.log('  ✗ '+S.nom+' · surface invisible '+surface);await page.close();continue;}
    }
    if (S.must) {
      const vu = await page.evaluate(sel=>!!document.querySelector(sel), S.must);
      checks++; if(!vu){fails++;console.log(`\n── ${S.nom} (${S.w}px)`);
        console.log(`  ✗ l'état ne s'est pas construit — rien ne correspond à « ${S.must} »`);
        await page.close(); continue;}
    }
    const res = await page.evaluate(AUDIT);
    console.log(`\n── ${S.nom} (${S.w}px)`);
    const before=fails;
    report('typo < 11px', res.typo, x=>`${x.px}px · ${x.sel} · « ${x.txt} »`);
    report('contraste insuffisant', res.contrast, x=>`${x.ratio}:1 (seuil ${x.need}) · ${x.px}px · ${x.sel} · « ${x.txt} »`);
    report('cible trop petite', res.targets, x=>`${x.w}×${x.h} (seuil ${x.need}) · ${x.sel} · « ${x.txt} »`);
    report('--ink-3 utilisé comme couleur de TEXTE', res.soft, x=>`${x.sel} · « ${x.txt} »`);
    report('règle projet', res.misc, x=>`${x.sel} — ${x.pb}`);

    // ---- focus visible : VRAIES touches Tab (`:focus-visible` ne s'applique qu'au clavier —
    //      un .focus() programmatique produisait des faux positifs). ------------------------
    const nom=el=>el;
    await page.evaluate(()=>{document.body.focus?.();});
    const badFocus=[];const vus=new Set();
    for(let i=0;i<60;i++){
      await page.keyboard.press('Tab');
      const info=await page.evaluate(()=>{
        const el=document.activeElement;
        if(!el||el===document.body)return null;
        const cs=getComputedStyle(el);
        const outl=e=>{const c=getComputedStyle(e);
          return c.outlineStyle!=='none'&&(parseFloat(c.outlineWidth)||0)>0;};
        // L'anneau peut être porté par un ANCÊTRE (motif .card:has(.card-open:focus-visible) :
        // le bouton pose outline:none, la CARTE porte l'anneau — 3 niveaux au-dessus).
        // Sur un ancêtre on n'accepte QUE l'outline : son box-shadow est en général une simple
        // élévation permanente, qui masquerait un vrai défaut.
        const cs0=getComputedStyle(el);
        let ring3=outl(el)||(cs0.boxShadow&&cs0.boxShadow!=='none');
        let a=el.parentElement;for(let k=0;k<4&&a&&!ring3;k++,a=a.parentElement){if(outl(a))ring3=true;}
        const ow=parseFloat(cs.outlineWidth)||0, os=cs.outlineStyle, sh=cs.boxShadow;
        const cls=(typeof el.className==='string'?el.className:(el.getAttribute('class')||''))||el.tagName;
        const key=cls+'|'+(el.textContent||'').trim().slice(0,20);
        return {key,cls,
          txt:((el.textContent||el.getAttribute('aria-label')||'').trim().slice(0,26)),
          vis:ring3};
      });
      if(!info)break;
      if(vus.has(info.key))break; vus.add(info.key);
      if(!info.vis)badFocus.push(info.cls+' | '+info.txt);
    }
    checks++;
    if(badFocus.length){fails++;
      console.log(`  ✗ focus NON visible au clavier (${badFocus.length}/${vus.size})`);
      [...new Set(badFocus)].slice(0,6).forEach(x=>console.log('      '+x));
    }
    if(fails===before)console.log('  ✓ conforme');
    await page.close();
  }
}
// ---- WCAG 2.2 § 2.4.11 « Focus Not Obscured (Minimum) » ------------------------------------
// Un Shift+Tab remontant ne doit JAMAIS déposer l'élément focalisé ENTIÈREMENT sous les couches
// collantes (en-tête + commandes + quai). Sonde ajoutée par l'audit externe v4.30.0 — échec
// mesuré AVANT correctif : 3 masquages TOTAUX à 360 px en session (dont l'étape critique
// « ⚠ RCP immédiate »). Correctif : html{scroll-padding-top:calc(var(--stick-top)+8px)}.
// On émule le cas réel : l'élément est envoyé AU-DESSUS du viewport, puis focalisé — le
// défilement déclenché par le focus est celui du navigateur, le seul que scroll-padding pilote.
if (!tranche || tranche.k === 1) {
console.log('\n══════ WCAG 2.2 · 2.4.11 focus non masqué (session, 360 px) ══════');
{
  const page = await browser.newPage({ viewport:{width:360,height:780} });
  await page.goto(`http://localhost:${port}/index.html`);
  await page.waitForFunction(()=>!document.querySelector('.boot-load'),null,{timeout:10000});
  await amorce(page);
  await ouvrirFiche(page,/Arrêt cardiaque/);
  await demarrerSession(page);
  const bad = await page.evaluate(async()=>{
    const layers=['header.bar','#crisisDock'].map(s=>document.querySelector(s)).filter(Boolean);
    const stick=()=>Math.max(...layers.map(e=>e.getBoundingClientRect().bottom));
    const foc=[...document.querySelectorAll('main a[href],main button,main input,main [tabindex="0"]')].filter(e=>e.offsetParent);
    const out=[];
    for(const el of foc){
      const y=el.getBoundingClientRect().top+scrollY;
      scrollTo(0,y+400);                      // l'élément passe AU-DESSUS du viewport (cas Shift+Tab)
      el.focus();
      // ATTENDRE LE DÉFILEMENT (v4.45.0) : sur WebKit — la cible iOS — le défilement induit par un
      // focus programmatique est ASYNCHRONE. Lire la géométrie dans la foulée, comme on le faisait,
      // renvoyait la position d'AVANT : 8 « masquages » signalés sur 11 cibles, avec des bas
      // NÉGATIFS (-352, -237, -138 px), c'est-à-dire des éléments encore hors écran. Le harnais
      // mesurait la synchronicité du moteur, pas la conformité de l'app. Avec l'attente : 0 sur
      // les deux moteurs, à sélecteur et scénario identiques (variable isolée). Le défaut n'est
      // apparu qu'en jouant enfin les harnais sur WebKit — ils lançaient tous Chromium en dur.
      await __acCalme(60);
      const r=el.getBoundingClientRect();
      if(r.height>0&&r.bottom<=stick())out.push((el.textContent||'').trim().slice(0,32)||el.className);
    }
    scrollTo(0,0); return out;
  });
  checks++;
  if(bad.length){ fails++;
    console.log(`  ✗ focus ENTIÈREMENT masqué sous les couches collantes (${bad.length})`);
    bad.slice(0,6).forEach(x=>console.log('      '+x));
  } else console.log('  ✓ aucun élément focalisé entièrement masqué');
  await page.close();
}
/* A969/A975 — LA LARGEUR TOUCHABLE DES TOUCHES DU QUAI. La sonde générale ci-dessus ne demande que 24 px de LARGE à
   une cible (44 en hauteur) : « Fin » mesurait 39 px à côté de « FV réfractaire » et 32 px à côté de « Bronchospasme »,
   et passait au vert. Ici on balaie la zone RÉELLEMENT touchable (elementFromPoint depuis le centre, dans les quatre
   sens) de chaque touche visible du quai, en session, sur les deux aides d exemple, aux largeurs où le défaut vivait ;
   et aucun mot ne doit déborder de sa touche (le nom long cède par un cran, jamais par une coupe). */
console.log('\n══════ A969 · quai de session : chaque touche garde 44 × 44 px touchables ══════');
for (const [aide, w] of [[/Arrêt cardiaque/,390],[/Anaphylaxie/,390],[/Arrêt cardiaque/,360],[/Anaphylaxie/,360]]) {
  const page = await browser.newPage({ viewport:{width:w,height:780}, hasTouch:true });
  await page.goto(`http://localhost:${port}/index.html`);
  await page.waitForFunction(()=>!document.querySelector('.boot-load'),null,{timeout:10000});
  await amorce(page);
  await ouvrirFiche(page,aide);
  await demarrerSession(page);
  await calme(page,600);
  const m = await page.evaluate(()=>{
    const zone=e=>{const r=e.getBoundingClientRect(),cx=r.left+r.width/2,cy=r.top+r.height/2;
      const hit=(x,y)=>{const h=document.elementFromPoint(x,y);return !!h&&e.contains(h);};
      if(!hit(cx,cy))return {w:0,h:0};
      let l=0,d=0,u=0,b=0;
      while(l<90&&hit(cx-l-1,cy))l++;while(d<90&&hit(cx+d+1,cy))d++;while(u<90&&hit(cx,cy-u-1))u++;while(b<90&&hit(cx,cy+b+1))b++;
      return {w:l+d+1,h:u+b+1};};
    return [...document.querySelectorAll('#sessionDock .sd-key:not([hidden])')].map(k=>{const z=zone(k),lb=k.querySelector('.dp-lbl');
      return {id:k.id,txt:(k.textContent||'').trim(),w:z.w,h:z.h,coupe:!!lb&&(lb.scrollWidth>lb.clientWidth||lb.scrollHeight>lb.clientHeight+2)};});
  });
  const bad = m.filter(k=>k.w<44||k.h<44||k.coupe);
  checks++;
  const nom = `${aide.source} · ${w} px`;
  if (m.length<4 || bad.length) { fails++;
    console.log(`  ✗ ${nom} : touche(s) du quai sous 44 × 44 px touchables, ou mot coupé (${m.length} touche(s) mesurée(s))`);
    bad.forEach(k=>console.log(`      ${k.id} « ${k.txt} » ${k.w} × ${k.h}${k.coupe?' — mot coupé':''}`));
  } else console.log(`  ✓ ${nom} : ${m.map(k=>k.txt+' '+k.w+'×'+k.h).join(' · ')}`);
  await page.close();
}
}

await browser.close(); srv.close();
if(errs.length){console.log('\nErreurs page :');[...new Set(errs)].forEach(e=>console.log('  '+e));}
/* Ligne machine pour audit-run : joues/total en unités « surface × thème » (+2 pour les sections
   focus et quai — A975 —, jouées dans la seule tranche 1) — la somme des tranches doit couvrir le total. */
console.log(`##SEC joues=${SURF.length*2+((!tranche||tranche.k===1)?2:0)} total=${SURFACES.length*2+2}`+(tranche?` tranche=${tranche.k}/${tranche.n}`:''));
if(tranche)console.log(`⚠ PASSE PARTIELLE — tranche ${tranche.k}/${tranche.n} (${SURF.length}/${SURFACES.length} surfaces) ; le harnais entier reste dû avant commit.`);
console.log(`\n${checks-fails}/${checks} contrôles OK${fails?` — ${fails} ÉCHEC(S)`:''}${errs.length?` — ${errs.length} erreur(s)`:''}${tranche?` — PARTIEL (tranche ${tranche.k}/${tranche.n})`:''}`);
process.exit(fails||errs.length?1:0);
