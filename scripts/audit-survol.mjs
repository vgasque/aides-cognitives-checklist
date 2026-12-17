/* AUDIT — LE SURVOL ENTOURE CE QU'IL TEINTE (A913, v6.3.1). Signalé par l'auteur, et pas pour la première fois : « à
   chaque fois que tu ajoutes des boutons comme ça il y a des problèmes de hover ». Les rangées de Moi (« Bibliothèques »,
   « Mes collections »…) prenaient leur teinte de survol à 0 px de leur texte : posées sans rembourrage dans la gouttière
   de leur carte, la teinte commençait sur la première lettre et s'arrêtait sur le chevron. Le défaut ne se voit QU'AU
   SURVOL, donc ni sur une capture ni à un garde-fou statique : chaque nouvelle liste groupée pouvait le rejouer.
   CE QUE CE HARNAIS FAIT : sur une liste d'écrans hors session (accueil, Bibliothèques, Sessions, la racine de Moi et
   ses pages, Veille, Apprendre, À faire, Veille et IA, Créer, Prendre en main, l'écran d'une aide et son menu ⋯,
   l'éditeur et, A938, la feuille d'un minuteur, d'un compteur, d'une complication), au pointeur fin, il survole chaque contrôle visible (deux par dessin — même balise, mêmes classes, même
   parent —, pour rester court) et, si son fond CHANGE au survol, il mesure l'air entre le bord de la teinte et son
   contenu (texte par Range, icônes) : moins de 4 px d'un côté = rouge. Un texte coupé (« … ») se mesure à la boîte qui
   le coupe — sa Range court au-delà, ce n'est pas ce qu'on voit. Trois formats : bureau clair, bureau sombre, tablette ;
   et une fenêtre étroite à la souris, où les menus sont des feuilles du bas. Vérifié capable d'échouer : sur la v6.3.0,
   15 écrans rouges sur 64 — la racine de Moi, « Mes collections », « Liens et raccourcis » et la relecture de l'éditeur
   (0 à 3 px d'air) dans les trois formats, plus le menu ⋯ d'une aide en feuille du bas (« Thème », 2 px).
   A914 (v6.3.1) — DEUX TÉMOINS DE PLUS, parce que l'auteur a demandé ensuite « le hover est-il le même parmi tous les
   boutons de ce type ? Je ne le vois pas dans Veille et Apprendre » : (1) TOUT CE QUI SE CLIQUE RÉPOND AU SURVOL (A530) —
   le fond, le bord, la couleur, le soulignement de l'élément, de ses enfants ou de la rangée qui le porte change ; un
   contrôle qui ne bouge pas est rouge ; (2) UNE FAMILLE, UNE TEINTE — une rangée de page (large, hors menu) se teinte de
   `--amb-2`, une rangée de menu du bleu de l'action à 8 % ; une rangée sélectionnée, désactivée ou destructive est hors
   compte. Et la teinte prise par la RANGÉE qui porte le bouton (`.su-row` d'une tâche) se mesure à cette rangée.
   Vérifié capable d'échouer : sur la v6.3.1 avant A914, rouges « ne répond pas » dans Veille (pastilles, drapeau),
   Apprendre (rangées), À faire (portes, tâches) et Veille et IA ; « autre teinte » à la racine de Moi (bleu de menu).
   A1349 (v6.48) — UN PLANCHER D'ÉCART : une teinte de survol qui existe mais ne se voit pas ne vaut pas mieux qu'aucune
   (« Horodater » 1,02, la croix de suppression 1,04, les rangées de la structure de l'éditeur 1,07). Le fond survolé,
   COMPOSÉ sur ce qui le porte, s'écarte du fond au repos d'un rapport de luminance de 1,10 au moins — la famille tient
   1,16 à 1,18, et 1,10 est le plus petit pas de la rampe des gris (`--amb-2` → `--line`, 1,11) : un plancher plus haut
   forcerait des gris hors rampe (A1335). Une rangée posée sur la PAGE (`--amb`) se teinte de `--line`, le cran suivant :
   `--amb-2` n'y fait que 1,07 ; sur une carte, `--amb-2` reste la teinte de la famille (amende A914 sur ce point). Et l'écran de SESSION au bureau (quai, colonne Conduite) entre dans la liste : il était né après A914.
   Vérifié capable d'échouer : sur la v6.47, « Horodater », la croix et la structure de l'éditeur sous le plancher. */
import { serveApp, moteur, amorce, calme, ouvrirFiche, demarrerSession, NOM_MOTEUR } from './harness.mjs';

const { port, srv } = await serveApp();
const br = await moteur().launch();
let ok = 0, ko = 0; const t = (n, c, d) => { if (c) { ok++; console.log('  ✓ ' + n); } else { ko++; console.log('  ✗ ' + n + (d ? ' — ' + d : '')); } };
const AIR = 4, ECART = 1.10;
const home = (tab, sec) => `state.view='library';state.homeTab='${tab}';state.meSec=${sec ? `'${sec}'` : 'null'};render();`;
const ACR = `fiches.find(f=>/Arrêt/.test(f.title)).id`;
const FIN = 'for(const k in liveSessions)endSession(liveSessions[k]);resetRuntime();';
const ECRANS = [
  ['Accueil', home('aides')], ['Bibliothèques', home('biblio')], ['Sessions', home('sessions')], ['Moi', home('me')],
  // A990 : « Moi » n'a plus que trois pages (Mes collections, Liens et raccourcis, Alarmes et Journal sont fondues ou parties).
  ...[['aff', 'Affichage et alarmes'], ['dev', 'Données'], ['compte', 'Compte']]
    .map(([k, l]) => ['Moi › ' + l, home('me', k)]),
  // A985-A986 : « Suivi » est un lieu, ses trois onglets des pages — on y entre par la colonne et par le segmenté, les vrais gestes.
  ['Veille', home('aides'), '[data-navsuivi]', '.sv-lieu [data-suivitab="veille"]'], ['Veille › En avant', home('aides'), '[data-navsuivi]', '.sv-lieu [data-suivitab="veille"]', '.su-chips .mdb-chip:nth-child(2)'],
  ['Apprendre', home('aides'), '[data-navsuivi]', '.sv-lieu [data-suivitab="appr"]'], ['Apprendre › Réviser', home('aides'), '[data-navsuivi]', '.sv-lieu [data-suivitab="appr"]', '[data-appick]'],
  // A952 (v6.4) : la feuille d'un cas — le segmenté « Où », la liste « Sur », le second bouton « Tout le protocole ▾ · ou un chapitre »
  ['Apprendre › Un cas clinique', home('me') + "ia.on=true;Object.keys(ia.t).forEach(k=>{ia.t[k]=true;});iaSave();appr.mode='ia';apprSave();protocols.push(migrateProtocol(Object.assign(blankProtocol(),{id:'pSvL6',title:'Trauma du membre',body:'# Hanche\\n\\n- Rotation externe et raccourcissement\\n- Radiographie du bassin\\n\\n# Cheville\\n\\n- Critères d’Ottawa et douleur osseuse\\n- Appui impossible sur quatre pas',status:'validated',validatedAt:'2026-01'})));setHomeTab('appr');", '[data-apcasm]'], ['À faire', home('veille'), '.sv-lieu [data-suivitab="todo"]'],
  ['Veille et IA', home('me') + 'iaSetOpen();'], ['Veille et IA › Réglages détaillés', home('me') + "iaSetOpen('det');"], ['Veille et IA › Réglages de veille', home('me') + "iaSetOpen('veille');"], ['Veille et IA › Éléments suivis', home('me') + "iaSetOpen('els');"],   // A1229 ['Créer', home('aides') + 'openCreateDlg();'], ['Prendre en main', home('aides') + 'openGuide();'],
  ['écran d’une aide', `openRead(${ACR});`],
  // A1349 : la session au bureau — le quai, la colonne Conduite (« ＋ 1 choc », métronome, « Démarrer » du minuteur).
  ['session', `openRead(${ACR});`, '#sessStart'],
  /* La session ouverte à l'écran d'avant se TERMINE ici, sans la question : le menu ⋯ est mesuré tel qu'avant la session, et
     `openEdit` d'une aide en session attend « Terminer la session et modifier ? » (K5) — le harnais restait suspendu. */
  ['menu ⋯ d’une aide', FIN + `openRead(${ACR});`, '#hdrMore'], ['éditeur d’aide', `openEdit(${ACR});`],
  // A938 : la feuille de réglages d'un minuteur (« Lancé par » à deux étapes), d'un compteur, d'une complication.
  // A997 (lot v6.5) : sous 1000 px l'éditeur s'ouvre sur son sommaire — la rangée vit dans SA section, ouverte d'abord (`SEC`).
  ['éditeur › un minuteur', `openEdit(${ACR}).then(()=>SEC('tools'));`, '.tmr[data-ti="1"] .tmr-b'], ['éditeur › un compteur', `openEdit(${ACR}).then(()=>SEC('tools'));`, '.tmr[data-ci="0"] .tmr-b'],
  ['éditeur › une complication', `openEdit(${ACR}).then(()=>SEC('any'));`, '.tmr[data-xi="0"] .tmr-b'],
  ['éditeur › une section (téléphone, tablette)', `openEdit(${ACR}).then(()=>SEC('entry'));`],
  /* A934 : l'écran de résultats — la pastille du contexte (✕), les crans de type et le compte, puis le vide et sa piste
     (« Essayer « cardiaque » », A739 n'ayant rien rapproché). EN DERNIER : ils posent une requête, que les écrans d'avant ne doivent pas voir. */
  ['recherche en contexte', `colls.push({id:'svq',name:'Garde',ids:[${ACR}],ic:''});state.coll='svq';state.q='anaphyl';` + home('aides')],
  ['recherche vide, sa piste', `state.coll=null;state.q='cardiaquement';` + home('aides')],
];
const FORMATS = [
  { nom: 'bureau clair', vp: { width: 1440, height: 900 } },
  { nom: 'bureau sombre', vp: { width: 1440, height: 900 }, sombre: true },
  { nom: 'tablette au pointeur', vp: { width: 820, height: 1180 } },
  { nom: 'fenêtre étroite à la souris (feuilles du bas)', vp: { width: 390, height: 844 }, seuls: ['Moi', 'Moi › Données', 'menu ⋯ d’une aide', 'écran d’une aide', 'Apprendre › Un cas clinique'] },
];

for (const F of FORMATS) {
  if (process.env.SV_FMT && !new RegExp(process.env.SV_FMT).test(F.nom)) continue;   // pour itérer sur un format
  console.log(`=== ${F.nom} — ${F.vp.width}×${F.vp.height} ===`);
  const ctx = await br.newContext({ viewport: F.vp, colorScheme: F.sombre ? 'dark' : 'light' });
  /* A1099 — BANC HERMÉTIQUE : la veille cherchait pour de vrai sur PubMed, la HAS et Crossref (recherche du démarrage, 8 s).
     Selon ce qu'elles rendaient, des replis (« Essais · 2 », « HAS, autres sujets · 50 ») apparaissaient ou non, et la
     section Veille était rouge une passe sur deux en CI, verte hors réseau. Le réseau est coupé ; le repli est semé. */
  await ctx.route(/^https?:\/\/(?!localhost|127\.0\.0\.1)/, r => r.abort());
  const page = await ctx.newPage(); page.on('pageerror', e => { ko++; console.log('  ✗ ERREUR PAGE : ' + e.message); });
  await page.goto(`http://localhost:${port}/index.html`);
  await amorce(page);
  // Les transitions coupées : la teinte de survol se lit à son terme dès le mouvement du pointeur, sans pause d'horloge.
  await page.addStyleTag({ content: '*,*::before,*::after{transition:none!important;animation-duration:0s!important}' });
  await page.evaluate(() => { window.SEC = z => { if (edSomOn()) edSecSet(z); }; });   // A997 : sans effet au bureau, où la page longue reste
  // Des parutions et des tâches, sans quoi Veille et « À faire » n'ont aucune rangée à survoler.
  await page.evaluate(() => { const f = fiches.find(x => /Arrêt/.test(x.title)) || fiches[0]; f.status = 'validated'; f.validatedAt = '2024-03';
    veille.els[f.id] = { m: 'man', t: ['heart arrest'] };
    veille.pub['pm:401'] = { t: 'Guidelines 2025 for resuscitation', j: 'Resuscitation', d: '2025-10', ty: 'reco' };
    veille.pub['pm:402'] = { t: 'Une méta-analyse', j: 'NEJM', d: '2025-09', ty: 'meta' };
    veille.pub['pm:403'] = { t: 'Un essai randomisé', j: 'Lancet', d: '2025-08', ty: 'essai' };   // A1099 : le 3ᵉ groupe est un repli (`.su-fold`)
    veille.ca[f.id] = { at: Date.now(), k: 'x', e: '', ids: ['pm:401', 'pm:402', 'pm:403'], a: [], ak: '' }; veilleSave();
    suivi.push(sanitizeSuiviItem({ id: 'svt1', ent: f.id, k: 'task', body: 'Relire la posologie', at: Date.now(), t: { prio: 1 } }),
      sanitizeSuiviItem({ id: 'svt2', ent: f.id, k: 'task', body: 'Ajouter la référence', at: Date.now(), t: { prio: 2, due: '2020-01-01' } })); suiviSave(); });
  // L'empreinte de ce que le survol peut changer : l'élément, ses premiers enfants, et les deux rangées qui le portent.
  await page.evaluate(() => { const g = c => [c.backgroundColor, c.backgroundImage, c.borderTopColor, c.borderLeftColor, c.color, c.textDecorationLine, c.boxShadow, c.filter, c.opacity, c.transform, c.stroke, c.strokeWidth].join('|');
    const f = x => g(getComputedStyle(x)) + '/' + g(getComputedStyle(x, '::before'));   // la case ronde d'une tâche est son ::before
    window.__svEmp = e => [f(e), ...[...e.querySelectorAll('*')].slice(0, 30).map(f), e.parentElement ? f(e.parentElement) : '', e.parentElement && e.parentElement.parentElement ? getComputedStyle(e.parentElement.parentElement).backgroundColor : ''].join('#'); });
  /* A1349 : le fond d'un élément COMPOSÉ sur ses ancêtres (une teinte à 8 % se lit sur ce qui la porte), en luminance. */
  await page.evaluate(() => { const lin = v => { v /= 255; return v <= .03928 ? v / 12.92 : ((v + .055) / 1.055) ** 2.4; };
    const rgba = c => { let m = c.match(/color\(srgb ([^)]+)\)/); if (m) { const a = m[1].split(/[ ,/]+/).filter(Boolean).map(Number); return [a[0] * 255, a[1] * 255, a[2] * 255, a.length > 3 ? a[3] : 1]; }
      m = c.match(/rgba?\(([^)]+)\)/); if (!m) return [0, 0, 0, 0]; const a = m[1].split(/[ ,/]+/).filter(Boolean).map(Number); return [a[0], a[1], a[2], a.length > 3 ? a[3] : 1]; };
    window.__svFond = e => { const pile = []; for (let x = e; x; x = x.parentElement) { const c = rgba(getComputedStyle(x).backgroundColor); if (c[3] > 0) pile.push(c); if (c[3] >= 1) break; }
      let r = [255, 255, 255]; if (!pile.length || pile[pile.length - 1][3] < 1) r = rgba(getComputedStyle(document.body).backgroundColor).slice(0, 3);
      for (const c of pile.reverse()) r = r.map((v, i) => v * (1 - c[3]) + c[i] * c[3]);
      return .2126 * lin(r[0]) + .7152 * lin(r[1]) + .0722 * lin(r[2]); }; });
  const TEINTE = await page.evaluate(() => { const d = document.createElement('div'); document.body.appendChild(d);
    const lire = v => { d.style.background = v; return getComputedStyle(d).backgroundColor; };
    const r = { page: lire('var(--amb-2)'), menu: lire('color-mix(in srgb,var(--act) 8%,transparent)'), surAmb: lire('var(--line)') };
    d.style.background = 'var(--amb)'; r.Lamb = window.__svFond(d); d.remove(); return r; });
  for (const [nom, js, ...clics] of ECRANS) {
    if (F.seuls && !F.seuls.includes(nom)) continue;
    if (process.env.SV_SEUL && !new RegExp(process.env.SV_SEUL).test(nom)) continue;   // pour itérer sur un écran
    await page.mouse.move(1, 1);
    for (let k = 0; k < 3; k++) await page.keyboard.press('Escape');
    await calme(page, 300);
    // Veille dessine ses rangées après sa lecture du stockage (~1 s) : l'attente est celle d'un rendu, bornée.
    try { await page.evaluate(js); await calme(page, 600); for (const c of clics) { await page.click(c, { timeout: 2000 }); await calme(page, 1200); } }
    catch (e) { t(`${nom} : l'écran s'ouvre`, false, e.message.split('\n')[0].slice(0, 120)); continue; }
    const n = await page.evaluate(() => {
      document.querySelectorAll('[data-sv-i]').forEach(e => e.removeAttribute('data-sv-i'));
      const sig = Object.create(null); let i = 0;
      const top = [...document.querySelectorAll('.ai-modal.open, .ai-modal[open], .popmenu')].filter(m => m.getClientRects().length).pop();
      for (const e of (top || document).querySelectorAll('button,a[href],[role=button],[role=option],[role=menuitem],[role=radio],[role=tab],summary')) {
        const r = e.getBoundingClientRect();
        if (!r.width || !r.height || e.closest('[hidden],[inert]') || getComputedStyle(e).visibility === 'hidden') continue;
        if (e.disabled || e.getAttribute('aria-disabled') === 'true' || e.classList.contains('inert') || getComputedStyle(e).pointerEvents === 'none') continue;
        const k = e.tagName + '.' + (e.getAttribute('class') || '') + '<' + ((e.parentElement && e.parentElement.getAttribute('class')) || '');
        if ((sig[k] = (sig[k] || 0) + 1) > 2) continue;
        e.setAttribute('data-sv-i', i++);
      }
      return i;
    });
    const fautes = [], muets = [], teintes = [], faibles = [];
    for (let i = 0; i < n; i++) {
      const h = await page.$(`[data-sv-i="${i}"]`); if (!h) continue;
      const avant = await h.evaluate(e => { e.scrollIntoView({ block: 'center', inline: 'nearest' }); return { bg: getComputedStyle(e).backgroundColor, pbg: e.parentElement ? getComputedStyle(e.parentElement).backgroundColor : '', emp: window.__svEmp(e), L: window.__svFond(e), pL: e.parentElement ? window.__svFond(e.parentElement) : 0 }; }).catch(() => null);
      if (!avant) continue;
      const b = await h.boundingBox(); if (!b || b.width < 2) continue;
      const cible = await page.evaluate(([x, y]) => { const e = document.elementFromPoint(x, y); return e ? e.closest('[data-sv-i]') && e.closest('[data-sv-i]').getAttribute('data-sv-i') : null; }, [b.x + b.width / 2, b.y + b.height / 2]);
      if (cible !== String(i)) continue;   // recouvert (voile, barre collante) : le pointeur ne l'atteindrait pas ici
      await page.mouse.move(b.x + b.width / 2, b.y + b.height / 2);
      const m = await h.evaluate((e0, [avant, TEINTE]) => {
        const vide = c => /^rgba\(0, 0, 0, 0\)$|\/ 0\)$/.test(c);
        // Ce qui est déjà choisi (segment courant, rangée ouverte, onglet actif) n'a pas à répondre : il dit son état.
        const SEL = '.on,.sel,.cur,[aria-checked="true"],[aria-selected="true"],[aria-pressed="true"],[aria-current]:not([aria-current="false"])';
        const choisi = e0.matches(SEL) || (e0.parentElement && e0.parentElement.matches(SEL));
        const repond = choisi || window.__svEmp(e0) !== avant.emp;
        const quoi = (e0.getAttribute('aria-label') || e0.textContent).trim().replace(/\s+/g, ' ').slice(0, 40), cls0 = e0.getAttribute('class') || e0.tagName.toLowerCase();
        // Ce qui se teinte : l'élément, ou la rangée qui le porte (une tâche : `.su-row` autour de son bouton).
        let e = null;
        if (getComputedStyle(e0).backgroundColor !== avant.bg && !vide(getComputedStyle(e0).backgroundColor)) e = e0;
        else if (e0.parentElement && getComputedStyle(e0.parentElement).backgroundColor !== avant.pbg && !vide(getComputedStyle(e0.parentElement).backgroundColor)) e = e0.parentElement;
        const r = { repond, txt: quoi, cls: cls0 };
        if (!e) return r;
        const s = getComputedStyle(e), bg = s.backgroundColor;
        // Famille : une RANGÉE (large, pas un bouton) dans un menu ou dans la page. Sélectionnée, destructive : hors compte.
        const P = e.parentElement.getBoundingClientRect(), E = e.getBoundingClientRect();
        const rangee = E.width >= 220 && E.width >= P.width * 0.6 && !e.matches('.btn,.chip,[class*="-chip"]');
        const hors = choisi || e.matches('.danger,' + SEL) || !!e.closest('.eso-rev');   // A1349 : une rangée sur l'aplat d'un registre se teinte de ce registre
        if (rangee && !hors) { r.fam = e.closest('.popmenu') ? 'menu' : 'page'; r.teinte = bg; r.attendue = TEINTE[r.fam];
          if (r.fam === 'page' && Math.abs((e === e0 ? avant.L : avant.pL) - TEINTE.Lamb) < .004) r.attendue = TEINTE.surAmb; }   // A1349 : au repos sur la page, le cran suivant
        const B = E, R = document.createRange();
        const tw = document.createTreeWalker(e, NodeFilter.SHOW_TEXT, { acceptNode: x => x.nodeValue.trim() ? 1 : 2 });
        let L = Infinity, D = -Infinity, x;
        // Un texte coupé (« … », `overflow:hidden`) se mesure à la boîte qui le coupe : c'est là que finit ce qu'on voit.
        const clip = n => { let a = -Infinity, b = Infinity; for (let p = n.parentElement; p && p !== e.parentElement; p = p.parentElement) { const o = getComputedStyle(p); if (o.overflowX !== 'visible') { const q = p.getBoundingClientRect(); a = Math.max(a, q.left + parseFloat(o.paddingLeft)); b = Math.min(b, q.right - parseFloat(o.paddingRight)); } } return [a, b]; };
        while ((x = tw.nextNode())) { const [ca, cb] = clip(x); R.selectNodeContents(x); for (const q of R.getClientRects()) if (q.width) { L = Math.min(L, Math.max(q.left, ca)); D = Math.max(D, Math.min(q.right, cb)); } }
        for (const q of [...e.querySelectorAll('svg,img')].map(y => y.getBoundingClientRect())) if (q.width) { L = Math.min(L, q.left); D = Math.max(D, q.right); }
        if (L === Infinity) return r;
        /* A1349 : l'écart de luminance entre le fond survolé et le fond au repos, l'un et l'autre composés sur leur support. */
        const L0 = e === e0 ? avant.L : avant.pL, L1 = window.__svFond(e);
        if (!hors && !e.matches('.danger')) r.ecart = Math.round((Math.max(L0, L1) + .05) / (Math.min(L0, L1) + .05) * 100) / 100;
        r.g = Math.round(L - B.left); r.d = Math.round(B.right - D); r.tcls = e.getAttribute('class') || e.tagName.toLowerCase();
        return r;
      }, [avant, TEINTE]);
      await page.mouse.move(1, 1);
      const nomc = c => '.' + c.split(' ').filter(Boolean).join('.');
      if (!m.repond) muets.push(`« ${m.txt} » (${nomc(m.cls)})`);
      if (m.fam && m.teinte !== m.attendue) teintes.push(`« ${m.txt} » (${nomc(m.tcls)}, rangée de ${m.fam}) : ${m.teinte} au lieu de ${m.attendue}`);
      if (m.ecart !== undefined && m.ecart < ECART) faibles.push(`« ${m.txt} » (${nomc(m.cls)}) : ${m.ecart}`);
      if (m.g !== undefined && (m.g < AIR || m.d < AIR)) fautes.push(`« ${m.txt} » (${nomc(m.tcls)}) : ${m.g} px à gauche, ${m.d} px à droite`);
    }
    const liste = a => process.env.SV_TOUT ? a.join(' ; ') : a.slice(0, 6).join(' ; ') + (a.length > 6 ? ` ; et ${a.length - 6} autres` : '');
    // A1349 : l'écran de session n'entre que pour la RÉPONSE et l'ÉCART ; l'air d'A913 vise les listes hors session (la capsule
    // et la bascule d'un bloc, sans rembourrage, y sont à 0 px — relevé, laissé au lot de la session).
    if (nom !== 'session') t(`${nom} : ${n} contrôles survolés, la teinte laisse ${AIR} px autour de son contenu`, !fautes.length, liste(fautes));
    t(`${nom} : chaque contrôle répond au survol (A530)`, !muets.length, 'ne répond pas : ' + liste(muets));
    t(`${nom} : une rangée de page prend --amb-2, une rangée de menu le bleu à 8 %`, !teintes.length, liste(teintes));
    t(`${nom} : le fond survolé s'écarte du repos d'au moins ${ECART}:1 (A1349)`, !faibles.length, liste(faibles));
  }
  await ctx.close();
}
/* A1331 (v6.48) — L'APPUI EN SESSION. Au doigt, 49 contrôles sur 100 ne changeaient rien sous `:active` ; seul retour, le
   flash cyan du navigateur, et un soignant ganté appuyait deux fois (la seconde touche décochait l'étape). Témoin : en
   session au téléphone (Anaphylaxie, une étape critique cochée pour que la capsule porte son minuteur), chaque contrôle
   du bloc en cours, du fil, de la capsule et du quai, `:active` FORCÉ (CDP), change au moins une propriété de lui-même
   ou de ses enfants, et la surbrillance du navigateur y est coupée. Chromium seul (forcePseudoState est du CDP).
   Vérifié capable d'échouer : sans `.pb-head`/`.pb-row`/`.fil-h` dans la règle, trois rouges (repères, historique). */
if (NOM_MOTEUR === 'chromium') {
  console.log('=== appui en session — 390×844 au doigt (A1331) ===');
  const ctx = await br.newContext({ viewport: { width: 390, height: 844 }, hasTouch: true, isMobile: true });
  await ctx.route(/^https?:\/\/(?!localhost|127\.0\.0\.1)/, r => r.abort());
  const page = await ctx.newPage(); page.on('pageerror', e => { ko++; console.log('  ✗ ERREUR PAGE : ' + e.message); });
  await page.goto(`http://localhost:${port}/index.html`); await amorce(page);
  await page.addStyleTag({ content: '*,*::before,*::after{transition:none!important;animation-duration:0s!important}' });
  await ouvrirFiche(page, /Anaphyl/); await demarrerSession(page); await calme(page, 600);
  await page.evaluate(() => { const li = document.querySelector('.ov-block.cur ol.steps li.crit'); if (li) li.click(); }); await calme(page, 600);
  const n = await page.evaluate(() => {
    const g = c => [c.backgroundColor, c.backgroundImage, c.borderTopColor, c.color, c.boxShadow, c.filter, c.opacity, c.transform].join('|');
    const f = x => g(getComputedStyle(x)) + '/' + g(getComputedStyle(x, '::before'));
    window.__apEmp = e => [f(e), ...[...e.querySelectorAll('*')].slice(0, 30).map(f)].join('#');
    let i = 0; const sig = Object.create(null);
    for (const e of document.querySelectorAll('.ov-block.cur ol.steps li, .ov-block.cur button, .ov-block.cur summary, #sessionDock button, #cbTimers button, #cbTimers [role=button], .fil button')) {
      const r = e.getBoundingClientRect(); if (!r.width || !r.height || e.closest('[hidden],[inert]') || e.disabled) continue;
      const k = e.tagName + '.' + (e.getAttribute('class') || ''); if ((sig[k] = (sig[k] || 0) + 1) > 2) continue;
      e.setAttribute('data-ap-i', i++); e.__apAv = window.__apEmp(e);
    }
    return i; });
  const cdp = await ctx.newCDPSession(page); await cdp.send('DOM.enable'); await cdp.send('CSS.enable');
  const { root } = await cdp.send('DOM.getDocument', { depth: -1 });
  const muets = [], cyan = [];
  for (let i = 0; i < n; i++) {
    const { nodeId } = await cdp.send('DOM.querySelector', { nodeId: root.nodeId, selector: `[data-ap-i="${i}"]` }); if (!nodeId) continue;
    await cdp.send('CSS.forcePseudoState', { nodeId, forcedPseudoClasses: ['active'] });
    const r = await page.evaluate(i => { const e = document.querySelector(`[data-ap-i="${i}"]`); const hl = getComputedStyle(e).webkitTapHighlightColor;
      return { c: e.getAttribute('class') || e.tagName.toLowerCase(), t: (e.getAttribute('aria-label') || e.textContent).trim().replace(/\s+/g, ' ').slice(0, 30), ch: window.__apEmp(e) !== e.__apAv, hl: !hl || /^rgba\(0, 0, 0, 0\)$|\/ 0\)$|transparent/.test(hl) }; }, i);
    await cdp.send('CSS.forcePseudoState', { nodeId, forcedPseudoClasses: [] });
    if (!r.ch) muets.push(`« ${r.t} » (.${r.c.split(' ').filter(Boolean).join('.')})`);
    if (!r.hl) cyan.push(`« ${r.t} »`);
  }
  t(`session : ${n} contrôles, chacun change sous le doigt (:active)`, n > 10 && !muets.length, `${n} contrôles ; muets : ` + muets.join(' ; '));
  t('session : la surbrillance du navigateur est coupée là où l’appui est dessiné', !cyan.length, cyan.join(' ; '));
  await ctx.close();
}
await br.close(); srv.close();
console.log(`\n${ok}/${ok + ko} OK${ko ? ` — ${ko} ÉCHEC(S)` : ''}`); process.exit(ko ? 1 : 0);
