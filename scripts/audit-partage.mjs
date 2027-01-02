#!/usr/bin/env node
/* AUDIT — PARTAGE DE SESSION : « rien ne bouge sous le doigt » quand ça vient de l'autre (v4.46.0)
 *
 * Les tests unitaires prouvent le pli, l'empreinte, les capacités et la cadence. Ils ne prouvent
 * PAS la seule chose qui compte en réanimation : qu'un évènement arrivé de l'autre appareil ne
 * déplace pas l'écran de celui qui est en train de cocher.
 *
 * Le précédent est mesuré et daté : en v4.42.0, un simple pull de synchro reconstruisait `main`
 * entre le pointerdown et le click, et AVALAIT le tap — témoin 0 coche avec re-rendu, 1 sans, sur
 * les deux moteurs. Le partage rejoue exactement ce risque, mais piloté par quelqu'un d'autre.
 *
 * On mesure donc, sur une session RÉELLE ouverte par le vrai point d'entrée (`openRead`, qui
 * construit le Runtime — le reconstruire à la main donnerait un contexte sans session vive et des
 * verdicts faux, leçon v4.40.0) : la dérive en pixels d'une étape visible pendant qu'un lot
 * d'évènements distants s'applique.
 */
import { serveApp, moteur, NOM_MOTEUR, amorce, secRunner } from './harness.mjs';

const { port, srv } = await serveApp();
const br = await moteur().launch();
/* Sections ciblables (v5.4.4) : `--grep <motif>` / `--shard k/n` — cf. secRunner (harness.mjs). */
const sec = secRunner();
let ok = 0, ko = 0;
const t = (nom, cond, det) => { if (cond) { ok++; console.log('  ✓ ' + nom); }
  else { ko++; console.log('  ✗ ' + nom + (det ? '\n      ' + det : '')); } };

/* DIAGNOSTIC DU LIEN, imprimé seulement quand une section de bascule rougit. Ces sections ont rougi par
   intermittence en CI (A319, A320, A322 : 2/12, 4/12, deux fois le 9/12), jamais en local, même sous charge :
   le rouge ne disait que « false ». Il dit désormais l'état des deux côtés — canaux de secours, connexion
   WebRTC, retour armé, journal du lien — pour trancher entre le runner (ICE lent) et l'application. */
async function diagLien(pages) {
  for (const [nom, pg] of pages) {
    const d = await pg.evaluate(() => {
      const pc = x => x ? { c: x.connectionState, ice: x.iceConnectionState, sig: x.signalingState } : null;
      return { mode: Share.mode, share: Share.share, status: Share.status, auto: slSb.auto, since: slSb.since,
        dwell: slSb.dwellMs, lost: slSb.lostAt, dc: slSb.dc ? slSb.dc.readyState : null, pc: pc(slSb.pc && slSb.pc.pc),
        dcs: slSb.dcs.map(x => ({ dc: x.dc ? x.dc.readyState : null, pc: pc(x.pc) })),
        log: slSb.log.map(e => e.txt), t: Math.round(performance.now()) };
    }).catch(e => ({ illisible: String(e && e.message || e) }));
    console.log('      ⚑ diagnostic ' + nom + ' : ' + JSON.stringify(d));
  }
}

// Bootstrap identique à celui d'audit-doctrine : on passe par les VRAIS points d'entrée.
async function session(page) {
  await page.goto(`http://localhost:${port}/index.html`);
  await amorce(page);
  await page.evaluate(async () => {
    const f = fiches.find(x => /Arrêt cardiaque/.test(x.title)) || fiches[0];
    openRead(f.id);
    await new Promise(r => setTimeout(r, 350));
    document.getElementById('sessStart').click();
    await new Promise(r => setTimeout(r, 350));
  });
}

await sec(`PARTAGE · un évènement distant ne déplace rien — moteur ${NOM_MOTEUR}`, async () => {
{
  const page = await br.newPage({ viewport: { width: 390, height: 844 } });
  await session(page);

  // On se place comme un HÔTE qui partage : le rôle et l'identité viennent du transport, mais
  // aucun réseau n'est sollicité — c'est la couture `_io` qui rend la mesure possible.
  const r = await page.evaluate(async () => {
    Share.mode = 'host'; Share.role = 'lead'; Share.me = 'moi'; Share.status = 'active';
    Share.lastOk = Date.now(); Share.offset = 0;
    /* v5.6 : les étapes n'existent qu'en session (avant, la colonne montre le parcours inerte).
       Un hôte qui partage a forcément démarré — on se place donc dans cet état. */
    { const b = document.getElementById('sessStart'); if (b && !b.hidden) b.click(); }
    await new Promise(x => setTimeout(x, 500));
    // On défile pour que la compensation d'ancrage ait de la marge : bornée par le haut de page,
    // elle mesurerait sinon la limite structurelle et non l'ancrage (cf. doctrine de confOpen).
    window.scrollTo(0, 500);
    await new Promise(x => setTimeout(x, 250));

    const cibles = [...document.querySelectorAll('[data-ck]')];
    if (cibles.length < 3) return { err: 'pas assez d’étapes à l’écran' };
    const temoin = cibles[2];                       // une étape VISIBLE, pas celle qu'on modifie
    const avant = temoin.getBoundingClientRect().top;
    const scrollAvant = window.scrollY;
    // Toasts AVANT : l'amorçage en produit un légitime (« 2 fiches d'exemple ajoutées »), émis
    // hors session. Mesurer un total absolu ferait échouer la sonde sur du bruit de démarrage —
    // ce qu'on veut savoir, c'est si l'ARRIVÉE DISTANTE en produit un.
    const toastsAvant = document.querySelectorAll('.toast').length;

    // Lot distant : un participant coche deux étapes, incrémente un compteur, horodate.
    const cle0 = cibles[0].dataset.ck, cle1 = cibles[1].dataset.ck;
    const cid = Object.keys(Runtime.counters)[0];
    const tid = Object.keys(Runtime.timers)[0];
    Share.onEvents([
      { seq: 1, id: 'e1', actor: 'autre', kind: 'check', payload: { k: cle0 } },
      { seq: 2, id: 'e2', actor: 'autre', kind: 'check', payload: { k: cle1 } },
      cid ? { seq: 3, id: 'e3', actor: 'autre', kind: 'counter', payload: { id: cid, v: 4 } } : null,
      tid ? { seq: 4, id: 'e4', actor: 'autre', kind: 'timer_arm',
              payload: { id: tid, running: true, elapsedMs: 0, cycles: 0, anchor: Date.now() } } : null,
      /* CE PAYLOAD PORTE UN `label`, ET C'EST VOLONTAIRE : aucun émetteur de l'application n'en
         met, mais un client MODIFIÉ le pourrait. On vérifie donc que la réception l'IGNORE — la
         règle 15 (« aucun texte libre ne traverse le réseau ») vaut aussi à l'arrivée, sinon elle
         ne vaut rien. Le repère doit entrer au journal ; le mot, non. */
      { seq: 5, id: 'e5', actor: 'autre', kind: 'mark', payload: { id: 'em1', t: Date.now(), label: 'Adrénaline' } },
      // Différé : il ne doit RIEN peindre maintenant.
      { seq: 6, id: 'e6', actor: 'autre', kind: 'gap', payload: { k: cle0 } },
      // De soi : jamais ré-appliqué.
      { seq: 7, id: 'e7', actor: 'moi', kind: 'check', payload: { k: cibles[2].dataset.ck } },
    ].filter(Boolean));
    await new Promise(x => setTimeout(x, 300));

    const apres = temoin.getBoundingClientRect().top;
    return {
      derive: Math.round(apres - avant),
      scrollBouge: window.scrollY !== scrollAvant,
      coche0: !!state.checked[cle0], coche1: !!state.checked[cle1],
      compteur: cid ? Runtime.counters[cid] : null,
      // Le panneau compteurs est REPLIÉ sous 1000 px (stratégie V5 : le contenu clinique d'abord).
      // Il n'y a donc rien à peindre ici, et `setCounterVal` se garde déjà — c'est le même cas
      // qu'une étape hors écran. Le peinturage DOM se mesure au scénario large, plus bas.
      compteurDom: cid ? !!document.getElementById('cnval-' + cid) : null,
      minuteurArme: tid ? !!Runtime.timers[tid].running : null,
      repere: (Runtime.events || []).some(x => x.id === 'em1'),
      motDuReseau: (Runtime.events || []).some(x => x.label === 'Adrénaline') ||
        (main.textContent || '').indexOf('Adrénaline') >= 0,
      differes: Share._defer.length,
      soiIgnore: !state.checked[cibles[2].dataset.ck],
      toastsNouveaux: document.querySelectorAll('.toast').length - toastsAvant,
      modales: document.querySelectorAll('.ai-modal.on').length,
    };
  });

  t('le lot distant est appliqué', !r.err && r.coche0 && r.coche1, JSON.stringify(r));
  // Tolérance 1 px : sous-pixel de compositeur (WebKit rend 1 là où Blink rend 0), pas un défaut
  // d'ancrage. Au-delà, l'écran a réellement bougé sous le doigt.
  t('l’étape témoin ne bouge pas (≤ 1 px)', Math.abs(r.derive) <= 1, `dérive ${r.derive} px`);
  t('la page ne défile pas d’elle-même', r.scrollBouge === false);
  t('le compteur distant est à jour dans l’état', r.compteur === 4, `état ${r.compteur}`);
  t('le minuteur distant est armé', r.minuteurArme === true);
  t('le repère horodaté distant entre au journal', r.repere === true);
  t('… mais un LIBELLÉ venu du réseau n’est jamais lu (règle 15)', r.motDuReseau === false);
  t('un genre DIFFÉRÉ est mis en file, pas peint', r.differes === 1, `file : ${r.differes}`);
  t('ses PROPRES évènements ne sont jamais ré-appliqués', r.soiIgnore === true);
  // Règle 11 : l'arrivée distante ne produit ni banderole flottante, ni fenêtre.
  t('l’arrivée distante ne produit AUCUNE banderole', r.toastsNouveaux === 0,
    `${r.toastsNouveaux} toast(s) de plus`);
  t('aucune fenêtre ouverte', r.modales === 0, `${r.modales} modale(s)`);
  await page.close();
}
});

/* Le panneau compteurs/minuteurs n'existe dans le DOM qu'à partir de 1000 px (sous ce seuil il
   reste replié : le contenu clinique d'abord). C'est là qu'on mesure la PEINTURE, pas seulement
   l'état — sinon on croirait tester le rendu alors qu'on ne teste que la mémoire. */
await sec(`PARTAGE · peinture réelle du compteur et du minuteur (rail visible)`, async () => {
{
  const page = await br.newPage({ viewport: { width: 1280, height: 900 } });
  await session(page);
  const r = await page.evaluate(async () => {
    Share.mode = 'host'; Share.role = 'lead'; Share.me = 'moi'; Share.status = 'active'; Share.offset = 0;
    const cid = Object.keys(Runtime.counters)[0], tid = Object.keys(Runtime.timers)[0];
    const noeudAvant = !!document.getElementById('cnval-' + cid);
    Share.onEvents([
      { seq: 1, id: 'c1', actor: 'autre', kind: 'counter', payload: { id: cid, v: 7 } },
      { seq: 2, id: 'c2', actor: 'autre', kind: 'timer_arm',
        payload: { id: tid, running: true, elapsedMs: 0, cycles: 2, anchor: Date.now() } }]);
    await new Promise(x => setTimeout(x, 300));
    const el = document.getElementById('cnval-' + cid);
    return { noeudAvant, dom: el ? el.textContent.trim() : null,
      aria: el ? el.getAttribute('aria-label') : null,
      cycles: Runtime.timers[tid].cycles, running: Runtime.timers[tid].running };
  });
  t('le panneau est bien présent à 1280 px (sinon la mesure ne prouverait rien)', r.noeudAvant === true);
  t('le compteur distant est PEINT dans le DOM', r.dom === '7', `DOM « ${r.dom} »`);
  t('et son étiquette accessible suit', /: 7$/.test(r.aria || ''), String(r.aria));
  t('les cycles du minuteur distant sont repris', r.cycles === 2 && r.running === true);
  await page.close();
}
});

/* Le cas que `ovAfterCheck` traite à part : décocher une étape alors que la bannière de fin
   d'algorithme est affichée. En LOCAL cela re-rend le journal (légitime, l'utilisateur l'a
   demandé) ; à DISTANCE, ce re-rendu rejouerait la condensation et retirerait du contenu
   au-dessus de la carte courante. On mesure que ça n'arrive pas. */
await sec(`PARTAGE · un décochage distant ne recompose pas le journal`, async () => {
{
  const page = await br.newPage({ viewport: { width: 390, height: 844 } });
  await session(page);
  const r = await page.evaluate(async () => {
    Share.mode = 'host'; Share.role = 'lead'; Share.me = 'moi'; Share.status = 'active';
    /* Fiche synthétique à DEUX blocs enchaînés : il en faut au moins deux pour que la vue soit le
       JOURNAL (une fiche mono-bloc rend le mode guidé, où la bannière n'existe pas), et il faut
       atteindre le DERNIER bloc pour que « Terminer l'algorithme » apparaisse. La fiche d'exemple
       « Arrêt cardiaque » ne convient pas : elle porte des décisions, on resterait au bloc 1.
       On la pose par `migrate` + `Data.put` puis on l'ouvre par `openRead` — le vrai point
       d'entrée, seul à construire le Runtime (leçon v4.40.0). */
    const f = migrate({ id: 'shend', title: 'Fin distante', start: 'b1', blocks: [
      /* ⚠ FIXTURE REMISE À LA FORME RÉELLE (v5.0.0) : elle portait `steps`, la clé v3, qui ne
         produit plus RIEN depuis l'étape D — les deux blocs étaient VIDES, la sonde ne trouvait
         aucune étape à cocher et levait une exception, emportant la fin de la chaîne d'audit.
         Le format v4 écrit les étapes sous `items` (forme abrégée : chaîne, ou objet). */
      { id: 'b1', kind: 'do', title: 'Premier', items: ['a', 'b'], next: 'b2' },
      { id: 'b2', kind: 'do', title: 'Second', items: ['c', 'd'], next: null }] });
    await Data.put(f); fiches.push(f);
    openRead(f.id); await new Promise(x => setTimeout(x, 350));
    /* v5.6 : les étapes n'existent qu'en session — avant, la colonne porte le parcours inerte. */
    { const b = document.getElementById('sessStart'); if (b && !b.hidden) b.click(); }
    await new Promise(x => setTimeout(x, 500));
    /* On RE-INTERROGE le DOM entre chaque clic. La PREMIÈRE action d'une session déclenche
       `ensureStarted` donc un rendu complet : une liste de nœuds capturée d'avance est détachée
       dès le premier clic, et les suivants tombent dans le vide. C'est le phénomène mesuré en
       v4.42.0 — ici dans la sonde elle-même, qui croyait avoir tout coché. */
    const cocherTout = async sel => {
      for (let i = 0; i < 12; i++) {
        const li = [...document.querySelectorAll(sel)].find(x => !state.checked[x.dataset.ck]);
        if (!li) return true;
        li.click(); await new Promise(x => setTimeout(x, 140));
      }
      return false;
    };
    await cocherTout('.ov-block [data-ck]');
    const suite = document.querySelector('[data-ovnext]');
    if (suite) suite.click();
    await new Promise(x => setTimeout(x, 400));
    await cocherTout('.ov-block:last-of-type [data-ck]');
    const cibles = [...document.querySelectorAll('.ov-block:last-of-type [data-ck]')];
    /* Pour atteindre la branche qui re-rend, il faut la CONDITION EXACTE : la bannière de fin
       présente dans le DOM alors que `state.flowEnded` vient de repasser à false. On coche donc
       tout le bloc, PUIS on termine l'algorithme (c'est « Terminer », pas le cochage, qui pose le
       drapeau et affiche la bannière) — le décochage distant qui suit remet flowEnded à false et
       tombe pile dans la branche. Sans cette mise en scène, la sonde ne traversait tout
       simplement pas le code qu'elle prétend contrôler. */
    const fin = document.querySelector('[data-ovend]');
    if (fin) fin.click();
    await new Promise(x => setTimeout(x, 350));
    const banniere = !!document.querySelector('.ov-journal .flow-end');
    const k = cibles[cibles.length - 1].dataset.ck;
    /* ON MESURE L'IDENTITÉ DES NŒUDS, PAS LEUR NOMBRE. Un re-rendu du journal reconstruit le même
       nombre d'étapes et `keepAnchor` en compense le défilement : compter les `[data-ck]` ou
       mesurer la dérive laisserait donc passer le re-rendu sans rien voir — vérifié en retirant la
       garde, les deux contrôles restaient verts. Le signal sans ambiguïté est le DÉTACHEMENT : si
       le nœud d'avant n'est plus dans le document, le DOM a été refait. C'est exactement le mode
       de défaillance mesuré en v4.42.0 — le nœud sous le doigt détaché, et le tap avalé. */
    const temoin = document.querySelector('[data-ck="' + CSS.escape(cibles[0].dataset.ck) + '"]');
    /* La dérive se mesure PAR RAPPORT AU JOURNAL : sous charge, la sonde de lien peut déclarer
       « Connexion perdue » pendant la mesure et poser sa rangée de 41 px dans le quai collant — le
       fil descend d'un bloc sans être reconstruit (mesuré : dérive absolue 41, deux passes
       complètes). Ce que le témoin garde, c'est la position DANS le fil. */
    const rel = () => temoin ? temoin.getBoundingClientRect().top - (temoin.closest('.ov-journal') || document.body).getBoundingClientRect().top : null;
    const avant = rel(), avantAbs = temoin ? temoin.getBoundingClientRect().top : null;
    Share.onEvents([{ seq: 9, id: 'e9', actor: 'autre', kind: 'uncheck', payload: { k } }]);
    await new Promise(x => setTimeout(x, 300));
    return { banniere, attache: !!(temoin && document.contains(temoin)),
      decoche: !state.checked[k], flowEnded: state.flowEnded,
      derive: (avant != null && temoin && document.contains(temoin)) ? Math.round(rel() - avant) : null,
      deriveAbs: (avantAbs != null && temoin && document.contains(temoin)) ? Math.round(temoin.getBoundingClientRect().top - avantAbs) : null,
      lien: (typeof slLink === 'function') ? JSON.stringify(slLink()) : null };
  });
  // Sans cette garde, la sonde ne traverserait pas la branche et passerait au vert pour rien.
  t('la bannière de fin est bien présente (la branche est atteinte)', r.banniere === true);
  t('le décochage distant est bien pris en compte', r.decoche === true);
  t('l’état de fin d’algorithme est remis à false', r.flowEnded === false);
  t('le journal n’est PAS reconstruit (le nœud d’avant est TOUJOURS attaché)', r.attache === true,
    'nœud détaché : le DOM a été refait sous le doigt');
  t('et rien ne bouge dans le fil (≤ 1 px)', r.derive !== null && Math.abs(r.derive) <= 1,
    `dérive ${r.derive} (absolue ${r.deriveAbs}, lien ${r.lien})`);
  await page.close();
}
});

/* ══ L'INVITÉ NE PAIE RIEN AVANT D'AVOIR LU (v4.47.0) ══════════════════════════════════════════
   Mesuré avant correctif, sur profil vierge, en chargeant `index.html#j=CODE` : deux caches
   (1 302 Ko + 1 773 Ko de pdf.js), une base IndexedDB, quatre clés localStorage, un service worker
   — et `navigator.storage.persist()` appelé INCONDITIONNELLEMENT, c'est-à-dire une demande de
   dépôt non évinçable — le tout AVANT que le premier mot de la notice ait pu s'afficher.
   Le contrôle est SYMÉTRIQUE, et c'est ce qui le rend probant : la même mesure sans le fragment
   doit montrer l'inverse (l'application s'installe bel et bien). Un contrôle qui ne verrait que le
   cas nu ne prouverait pas que la sonde sait voir une empreinte. */
await sec(`PARTAGE · empreinte sur le téléphone d'un tiers — moteur ${NOM_MOTEUR}`, async () => {
{
  const mesure = async (frag) => {
    const ctx = await br.newContext();                      // profil VIERGE à chaque fois
    const page = await ctx.newPage();
    await page.goto(`http://localhost:${port}/index.html${frag}`);
    await page.waitForFunction(() => !document.querySelector('.boot-load'), null, { timeout: 15000 })
      .catch(() => {});
    await page.waitForTimeout(900);                          // laisser le worker s'enregistrer
    const r = await page.evaluate(async () => {
      let caches_ = [], sws = 0, dbs = 0, usage = 0;
      try { caches_ = await caches.keys(); } catch (e) {}
      try { sws = (await navigator.serviceWorker.getRegistrations()).length; } catch (e) {}
      try { dbs = (await indexedDB.databases()).length; } catch (e) { dbs = -1; }
      try { usage = (await navigator.storage.estimate()).usage || 0; } catch (e) {}
      const ls = []; try { for (let i = 0; i < localStorage.length; i++) ls.push(localStorage.key(i)); } catch (e) {}
      const js = document.getElementById('joinScreen');
      return { caches: caches_.length, sws, dbs, usage, ls,
        ecran: !!js && !js.hidden,
        notice: !!js && /responsable/i.test(js.textContent) && /texte libre/i.test(js.textContent),
        hash: location.hash, champ: (document.getElementById('joinCode') || {}).value || '' };
    });
    await ctx.close();
    return r;
  };
  const invite = await mesure('#j=K7M2P4Q9');
  const normal = await mesure('');
  t('invité : AUCUN cache déposé', invite.caches === 0, `${invite.caches} cache(s)`);
  t('invité : AUCUN service worker enregistré', invite.sws === 0, `${invite.sws}`);
  t('invité : AUCUNE base IndexedDB créée', invite.dbs <= 0, `${invite.dbs}`);
  t('invité : aucune clé de stockage propre à l’espace', !invite.ls.some(k => /^ac-(db-owner|space|spaces)$/.test(k)),
    invite.ls.join(', '));
  t('invité : empreinte de stockage négligeable', invite.usage < 100000, `${invite.usage} octets`);
  t('invité : l’écran d’entrée est affiché', invite.ecran, 'écran absent');
  t('invité : la notice dit le responsable ET l’absence de texte libre', invite.notice);
  t('invité : le code est retiré de l’URL', invite.hash === '', invite.hash);
  t('invité : mais reporté dans le champ', /K7M2-P4Q9/.test(invite.champ), invite.champ);
  // Le témoin : sans fragment, l'application s'installe — la sonde SAIT voir une empreinte.
  t('témoin : sans code, l’app dépose bien son cache', normal.caches > 0, `${normal.caches}`);
  t('témoin : sans code, le worker est bien enregistré', normal.sws > 0, `${normal.sws}`);
  t('témoin : sans code, aucun écran d’entrée', !normal.ecran);
}
});

/* ══ LE REFUS N'ESCAMOTE PAS LE BOUTON QU'IL DEMANDE DE PRESSER (v4.47.0) ═════════════════════
   Un message d'erreur pousse le bouton vers le bas. Mesuré avec la rédaction précédente (34 mots,
   2 phrases, un deux-points portant deux justifications) : 7 lignes, 145 px de boîte, et à
   320×568 le bouton « Rejoindre » n'était plus visible que sur 23 px de ses 48 — sous le plancher
   de 32 px de la règle 9, et 0 px sur un écran de 480. Le défaut n'apparaît QU'À la largeur la
   plus contrainte servie, et aucun harnais ne regardait cet écran.
   On mesure aussi que la différenciation vient du CLIENT et de lui seul : le serveur bouchonné
   rend rigoureusement la même réponse dans les trois cas, seule la provenance locale du code
   change le texte. Un message qui varierait avec la réponse du serveur serait un oracle. */
await sec(`PARTAGE · le refus de jointure reste lisible et actionnable — moteur ${NOM_MOTEUR}`, async () => {
for (const [w, h] of [[320, 568], [360, 640], [390, 844]]) {
  const ctx = await br.newContext({ viewport: { width: w, height: h } });
  const page = await ctx.newPage();
  await page.goto(`http://localhost:${port}/index.html#j=K7M2P4Q9`);
  await page.waitForTimeout(700);
  const r = await page.evaluate(async () => {
    // Serveur bouchonné : la MÊME réponse pour tout le monde. Ce qui varie ne peut donc venir
    // que du client — c'est l'invariant qu'on mesure.
    Share._io.join = async () => ({ ok: false, err: 'refused' });
    const inp = document.getElementById('joinCode'), btn = document.getElementById('joinGo');
    const err = document.getElementById('joinErr');
    const lu = () => {
      const be = btn.getBoundingClientRect(), we = window.innerHeight;
      const visible = Math.max(0, Math.min(be.bottom, we) - Math.max(be.top, 0));
      return { txt: err.hidden ? '' : err.textContent, errH: Math.round(err.getBoundingClientRect().height),
        btnBas: Math.round(be.bottom), fenetre: we, visible: Math.round(visible) };
    };
    // 1) code venu du fragment (scanné) — le champ est déjà rempli par openJoinScreen
    await joinGo(); await new Promise(x => setTimeout(x, 120));
    const scan = lu();
    // 2) même code re-soumis : la boucle doit être coupée
    await joinGo(); await new Promise(x => setTimeout(x, 120));
    const redit = lu();
    // 3) code TAPÉ à la main : SHARE_JOIN ne correspond plus
    openJoinScreen('');                     // remet l'écran à zéro (et _joinRefuse)
    inp.value = 'ABCD-EFGH';
    await joinGo(); await new Promise(x => setTimeout(x, 120));
    const tape = lu();
    return { scan, redit, tape };
  });
  await ctx.close();
  const plancher = (m) => m.visible >= 44 && m.btnBas <= m.fenetre;
  t(`${w}×${h} · code scanné : le bouton reste entier sous le message`, plancher(r.scan),
    `${r.scan.visible} px visibles sur 48, bas ${r.scan.btnBas} / ${r.scan.fenetre} — boîte ${r.scan.errH} px`);
  t(`${w}×${h} · code tapé : le bouton reste entier`, plancher(r.tape),
    `${r.tape.visible} px visibles, bas ${r.tape.btnBas} / ${r.tape.fenetre}`);
  t(`${w}×${h} · re-soumission : le bouton reste entier`, plancher(r.redit),
    `${r.redit.visible} px visibles, bas ${r.redit.btnBas} / ${r.redit.fenetre}`);
  t(`${w}×${h} · un code scanné ne demande pas de le relire`, !/Relisez/.test(r.scan.txt), r.scan.txt);
  t(`${w}×${h} · un code tapé demande de le relire`, /Relisez/.test(r.tape.txt), r.tape.txt);
  t(`${w}×${h} · la 2ᵉ soumission coupe la boucle`, /déjà été refusé/.test(r.redit.txt), r.redit.txt);
  // Le serveur a répondu la MÊME chose trois fois : trois textes différents prouvent que la
  // variation est locale. Et aucun chiffre autre que ceux que le client détient.
  t(`${w}×${h} · trois textes distincts pour une réponse serveur identique`,
    new Set([r.scan.txt, r.tape.txt, r.redit.txt]).size === 3);
  t(`${w}×${h} · aucun paramètre de partage chiffré dans le refus`,
    ![r.scan.txt, r.tape.txt, r.redit.txt].some(s => /\b(minute|participant|\d+\s*(min|s)\b)/i.test(s)));
}
});

/* ══ LE MIROIR DE L'INVITÉ : PAS DE BOUTON MORT, PAS DE CUL-DE-SAC (v4.47.0) ══════════════════
   Trois défauts mesurés sur la première version de l'écran invité. (1) Le bouton « Confirmé —
   démarrer la session » — contrôle PLEIN, registre d'action primaire, le plus visible de l'écran —
   était rendu chez lui alors qu'il ne démarre RIEN (`ensureStarted` refuse une session locale à
   qui suit celle d'un autre). (2) La première étape cochable tombait à y=827 pour une fenêtre de
   844 : hors écran, derrière un bloc de confirmation diagnostique qu'il n'a pas à confirmer.
   (3) Il n'avait AUCUNE porte de sortie : `Share.stop()` n'avait aucun appelant, et le « ‹ »
   d'en-tête changeait la vue en laissant le mode et le sondage armés.
   On mesure sur un miroir RÉEL, ouvert par le vrai chemin (`joinGo` → `openSharedFiche`), avec un
   instantané produit par `sharePayload` d'une vraie fiche — jamais un état reconstruit à la main. */
await sec(`PARTAGE · le miroir de l'invité — moteur ${NOM_MOTEUR}`, async () => {
for (const [w, h] of [[320, 568], [390, 844]]) {
  const ctx = await br.newContext({ viewport: { width: w, height: h } });
  const page = await ctx.newPage();
  await page.goto(`http://localhost:${port}/index.html`);
  await amorce(page);
  const r = await page.evaluate(async () => {
    const f = fiches.find(x => /Arrêt cardiaque/.test(x.title)) || fiches[0];
    // Serveur bouchonné : une jointure RÉUSSIE, avec la projection réelle de la fiche.
    Share._io.join = async () => ({ ok: true, share: 's1', secret: 'x'.repeat(24), me: 'p1',
      role: 'scribe', fiche: sharePayload(f), since: new Date().toISOString(),
      expires_at: new Date(Date.now() + 3600e3).toISOString(), server_time: new Date().toISOString() });
    Share._io.pull = async () => ({ ok: true, status: 'active', events: [], seq: 0, n_events: 0,
      participants: [], server_time: new Date().toISOString() });
    openJoinScreen('K7M2P4Q9');
    await joinGo(); await new Promise(x => setTimeout(x, 500));
    const etape = document.querySelector('[data-ck]');
    const ecran = window.innerHeight;
    const out = {
      miroir: state.view === 'read' && Share.mode === 'guest',
      /* LE TITRE RESTE LISIBLE, PAR LE CANAL PRÉVU. `#crisisBand` porte l'information CONSTANTE et
         s'en va au défilement — c'est sa nature, documentée : `#hdrCrisis` et `#brandTitle` en
         prennent le relais dans la barre au pixel où il passe dessous. L'entrée de l'invité défile
         jusqu'au point d'action, donc le titre vit dans le relais : on mesure LÀ, pas dans le
         bandeau. Mesurer le bandeau seul reviendrait à exiger que l'invité soit le seul
         utilisateur à ne jamais défiler. */
      titreVu: (() => { const t = document.querySelector('#crisisBand .cb-ttl');
        const b = document.getElementById('brandTitle');
        const vu = x => { if (!x) return false; const r = x.getBoundingClientRect();
          return r.top >= 0 && r.bottom <= ecran && r.width > 2; };
        return (vu(t) || vu(b)) && /Arrêt cardiaque/.test((b || {}).textContent || '');
      })(),
      /* v5.6 : le geste d'entrée est une TOUCHE DU DOCK, présente dans la coque statique et
         masquée par `hidden` — on mesure donc qu'il n'est pas OFFERT, plus qu'il n'existe pas.
         C'est d'ailleurs la propriété qui compte : chez l'invité, `ensureStarted` refuse, et un
         bouton au registre primaire pour un geste sans effet est ce que la v4.47.0 a supprimé. */
      boutonMort: (()=>{const b=document.getElementById('sessStart');
        return !!b && !b.hidden && b.getBoundingClientRect().height>0;})(),
      etapeY: etape ? Math.round(etape.getBoundingClientRect().top) : null,
      etapeVue: !!etape && etape.getBoundingClientRect().top < ecran && etape.getBoundingClientRect().bottom > 0,
      ecran,
      /* CE QU'ON MESURE : qu'AUCUN DOSSIER n'est créé — pas que le drapeau `started` vaut faux.
         Le contrôle mesurait le mécanisme, et le mécanisme était le défaut : `started` à faux
         faisait sauter une trentaine de sites de mutation gardés par `if(Runtime.started)`, si
         bien que le miroir de l'invité était EN LECTURE SEULE et que ses coches ne quittaient
         jamais son téléphone. L'invariant vrai est l'étanchéité : rien dans son stockage, rien
         dans son historique, aucune session vive à son nom. */
      sessions: sessions.length, vives: Object.keys(liveSessions).length,
      dossier: !!Runtime.sessionId,
      annonce: (document.getElementById('srLive') || {}).textContent || '',
      emis: 0,
    };
    /* IL ÉMET. C'est la contrepartie de l'invariant précédent, et le défaut qu'il masquait :
       l'invité doit pouvoir CONTRIBUER, sinon tout le dispositif se réduit à un écran de
       consultation et il coche dans le vide en croyant aider. */
    { const av = Share.pending();
      const ck = document.querySelector('[data-ck]'); if (ck) ck.click();
      await new Promise(x => setTimeout(x, 400));
      out.emis = Share.pending() - av; }
    // Le menu ⋯ : ce qu'il propose, et ce qu'il ne propose plus.
    document.getElementById('hdrMore').click();
    await new Promise(x => setTimeout(x, 150));
    out.menu = [...document.querySelectorAll('#moreMenu [data-mmi]')]
      .map(e => e.textContent.trim()).join(' | ');
    document.body.click(); await new Promise(x => setTimeout(x, 100));
    return out;
  });
  t(`${w}×${h} · le miroir s'ouvre par le vrai chemin`, r.miroir, JSON.stringify(r).slice(0, 160));
  t(`${w}×${h} · aucun dossier de session n'est créé chez l'invité`,
    r.sessions === 0 && r.vives === 0 && r.dossier === false,
    `${r.sessions} archivée(s), ${r.vives} vive(s), dossier ${r.dossier}`);
  // Et pourtant il ÉMET : c'est tout l'enjeu du correctif. Une coche doit partir sur le fil.
  t(`${w}×${h} · mais ses gestes partent bien sur le fil`, r.emis >= 1, `${r.emis} évènement(s)`);
  t(`${w}×${h} · le bouton de démarrage MORT a disparu`, !r.boutonMort);
  t(`${w}×${h} · le titre de l'aide est visible sans défiler`, r.titreVu);
  t(`${w}×${h} · la première étape cochable est visible sans défiler`, r.etapeVue,
    `étape à y=${r.etapeY} pour une fenêtre de ${r.ecran}`);
  t(`${w}×${h} · l'arrivée est annoncée au lecteur d'écran`, /Vous suivez/.test(r.annonce), r.annonce);
  t(`${w}×${h} · le menu offre une PORTE DE SORTIE`, /Quitter le partage/.test(r.menu), r.menu.slice(0, 200));
  t(`${w}×${h} · et plus aucune rangée d'écriture ou d'export`,
    !/(Modifier|Versions|Dupliquer|Exporter|Répéter en exercice|S’entraîner|Exercice libre|Recommencer)/.test(r.menu), r.menu.slice(0, 200));   // A917 : la rangée d'exercice a changé de nom
  await ctx.close();
}
/* La sortie doit RÉELLEMENT sortir : mode éteint, sondage désarmé, et aucun évènement `detach`
   émis — dater un « je poursuis seul » dans le compte-rendu de l'hôte serait affirmer à sa place. */
{
  const ctx = await br.newContext({ viewport: { width: 390, height: 844 } });
  const page = await ctx.newPage();
  await page.goto(`http://localhost:${port}/index.html`);
  await amorce(page);
  const r = await page.evaluate(async () => {
    const f = fiches.find(x => /Arrêt cardiaque/.test(x.title)) || fiches[0];
    const pousses = [];
    Share._io.join = async () => ({ ok: true, share: 's1', secret: 'x'.repeat(24), me: 'p1', role: 'scribe',
      fiche: sharePayload(f), server_time: new Date().toISOString() });
    Share._io.pull = async () => ({ ok: true, status: 'active', events: [], seq: 0, n_events: 0,
      participants: [], server_time: new Date().toISOString() });
    Share._io.push = async (s, sh, ev) => { pousses.push(...ev); return { ok: true, server_time: new Date().toISOString() }; };
    openJoinScreen('K7M2P4Q9'); await joinGo(); await new Promise(x => setTimeout(x, 400));
    const avant = { mode: Share.mode, fiche: !!Runtime.fiche };
    const p = quitShare();                                  // le dialogue s'ouvre…
    await new Promise(x => setTimeout(x, 250));
    const dlg = document.querySelector('#confirmModal.on');
    const oui = dlg && [...dlg.querySelectorAll('button')].find(b => /Quitter/.test(b.textContent));
    if (oui) oui.click();
    await p; await new Promise(x => setTimeout(x, 400));
    return { avant, mode: Share.mode, timer: !!Share._timer, vue: state.view,
      fiche: !!Runtime.fiche, detach: pousses.some(e => e.kind === 'detach'),
      dialogue: !!dlg };
  });
  t('quitter passe par une confirmation (jamais un simple tap)', r.dialogue);
  t('quitter éteint le mode partagé', r.avant.mode === 'guest' && r.mode === 'off');
  t('quitter désarme le sondage', !r.timer);
  t('quitter libère le miroir et revient à la bibliothèque', r.vue === 'library' && !r.fiche);
  t('quitter n’émet AUCUN « detach » (on n’affirme pas à sa place)', !r.detach);
  await ctx.close();
}
});

/* ══ LA FENÊTRE D'APPARIEMENT DE L'HÔTE (v4.47.0) ═════════════════════════════════════════════
   Trois exigences mesurables. (1) L'ORDRE : une maquette « QR d'abord » faisait 572 px de carte
   pour une fenêtre de 568 à 320×568 — « Arrêter le partage » sous la ligne de flottaison. On place
   donc en haut ce qui se DICTE (titre de l'aide et code), le QR ensuite et plafonné. (2) LE FOND
   N'EST PAS VERROUILLÉ : toute `.ai-modal` fige le défilement derrière elle au pointeur grossier,
   et celle-ci reste ouverte pendant toute la fenêtre d'admission — la checklist de crise de l'hôte
   deviendrait indéfilable. (3) L'ÉMISSION EXISTE : sans elle, on ouvrirait un partage, quelqu'un
   rejoindrait, et rien ne bougerait jamais — une façade. */
await sec(`PARTAGE · la fenêtre d'appariement de l'hôte — moteur ${NOM_MOTEUR}`, async () => {
for (const [w, h] of [[320, 568], [390, 844]]) {
  const page = await br.newPage({ viewport: { width: w, height: h } });
  await session(page);
  const r = await page.evaluate(async () => {
    // Serveur bouchonné : ouverture réussie, puis un participant qui rejoint.
    let admis = 0;
    Share._io.open = async () => ({ ok: true, share: 's1', code: 'K7M2P4Q9',
      join_open_until: new Date(Date.now() + 120e3).toISOString(),
      expires_at: new Date(Date.now() + 3600e3).toISOString(), server_time: new Date().toISOString() });
    Share._io.admit = async () => { admis++; return { ok: true, code: 'RSTU5678',
      join_open_until: new Date(Date.now() + 120e3).toISOString(), server_time: new Date().toISOString() }; };
    /* PERSONNE N'A ENCORE REJOINT — et c'est la première moitié du contrat. Le harnais renvoyait
       d'emblée un participant, donc il mesurait la fenêtre APRÈS jointure tout en exigeant le code
       affiché : il encodait le défaut. Un code est consommé par la première jointure ; tant qu'elle
       n'a pas eu lieu, il doit être lisible, grand, avec son QR et son lien. */
    let rejoint = false;
    Share._io.pull = async () => ({ ok: true, status: 'active', events: [], seq: 0, n_events: 0,
      participants: [{ id: 'p0', label: 'Hôte', role: 'lead', owner: true }].concat(
        rejoint ? [{ id: 'p1', label: 'IADE', role: 'scribe', owner: false }] : []),
      server_time: new Date().toISOString() });
    window.__rejoindre = () => { rejoint = true; };
    const pousses = [];
    Share._io.push = async (s, sh, ev) => { pousses.push(...ev); return { ok: true, server_time: new Date().toISOString() }; };
    Auth.signedIn = () => true;                       // l'hébergement exige un compte

    await startShare(state.fiche);
    await new Promise(x => setTimeout(x, 1600));
    const card = document.querySelector('#shareModal .ai-card');
    const stop = document.getElementById('shEnd');
    const qr = document.querySelector('#shareModal .qr');
    const cr = card ? card.getBoundingClientRect() : null;
    const sr = stop ? stop.getBoundingClientRect() : null;
    const out = {
      ouverte: !!document.querySelector('#shareModal.on'),
      code: (document.getElementById('shCode') || {}).textContent || '',
      codePx: (() => { const e = document.getElementById('shCode');
        return e ? Math.round(parseFloat(getComputedStyle(e).fontSize)) : 0; })(),
      lien: ((document.getElementById('shSend') || {}).dataset || {}).url || '',
      qrTexte: (() => { try { return shareJoinUrl('K7M2P4Q9'); } catch (e) { return null; } })(),
      titre: (document.querySelector('#shareModal .sh-fiche') || {}).textContent || '',
      qrLarge: qr ? Math.round(qr.getBoundingClientRect().width) : 0,
      carte: cr ? Math.round(cr.height) : 0, fenetre: window.innerHeight,
      stopBas: sr ? Math.round(sr.bottom) : null,
      stopVisible: sr ? Math.round(Math.max(0, Math.min(sr.bottom, window.innerHeight) - Math.max(sr.top, 0))) : 0,
      // Dernier élément de la carte : rien ne peut le repousser, aucune liste ne peut l'engloutir.
      stopDernier: !!stop && !!stop.closest('.sh-acts') &&
        !stop.closest('.sh-acts').parentElement.querySelector('.sh-acts ~ .sh-p'),
      apresStop: stop ? [...stop.closest('.sh-acts').parentElement.children]
        .indexOf(stop.closest('.sh-acts')) >= 0
        ? [...stop.closest('.sh-acts').parentElement.children].length -
          [...stop.closest('.sh-acts').parentElement.children].indexOf(stop.closest('.sh-acts')) - 1 : -1 : -1,
      defilable: (() => { const m = document.getElementById('shareModal');
        return !!m && m.scrollHeight > m.clientHeight - 1 && /auto|scroll/.test(getComputedStyle(m).overflowY); })(),
      fondVerrouille: document.documentElement.classList.contains('modal-open'),
      // Capturées PORTE OUVERTE : une fois le code consommé, ni l'adresse ni le QR n'ont de sens.
      adresse: ((document.getElementById('shSend') || {}).dataset || {}).url || (document.querySelector('#shareModal .sh-adr') || {}).textContent || '',
      participants: [...document.querySelectorAll('#shareModal .sh-p .n')].map(e => e.textContent),
      // L'ÉMISSION : l'ouverture doit avoir versé l'état COURANT dans la file (la session est
      // démarrée depuis le bootstrap), sinon un invité arriverait devant une fiche vierge.
      fileOuverture: Share.pending() + pousses.length,
    };
    /* SECONDE MOITIÉ DU CONTRAT — LE CODE MEURT DÈS QUE QUELQU'UN ENTRE.
       `share_join` met `code_hash` et `join_open_until` à NULL : la porte se referme derrière celui
       qui entre, AVANT l'échéance des 120 s. L'hôte, lui, gardait sa copie et continuait d'afficher
       le code avec un décompte — il dictait un code déjà consommé et lisait « ouvert encore 97 s »
       sur une porte fermée. Donnée périmée présentée comme vivante (danger n°2 ECRI 2015). */
    window.__rejoindre();
    await new Promise(x => setTimeout(x, 2600));
    out.codeApres = (document.getElementById('shCode') || {}).textContent || '';
    out.qrApres = !!document.querySelector('#shareModal .qr');
    out.diApres = (document.querySelector('#shareModal .sl-step') || {}).textContent || '';
    out.admetApres = !!document.getElementById('shAdmit');
    out.participants = [...document.querySelectorAll('#shareModal .sh-p .n')].map(e => e.textContent);

    // Un geste local doit produire un évènement — c'est tout l'objet du raccrochage à persistLive.
    const av = Share.pending() + pousses.length;
    const ck = document.querySelector('[data-ck]'); if (ck) ck.click();
    await new Promise(x => setTimeout(x, 500));
    out.apresCoche = (Share.pending() + pousses.length) - av;
    out.genres = pousses.map(e => e.kind).concat(Share._q.map(e => e.kind));
    // Le vocabulaire est LU DEPUIS L'APP, jamais recopié ici : une liste en dur dans le harnais
    // divergerait du jour où l'on ajoute un genre — et le contrôle passerait au vert sans rien
    // couvrir. C'est la même règle que pour les verbes réservés au lead.
    out.vocab = SHARE_KINDS_ANY.concat(SHARE_KINDS_LEAD);
    /* COUPER : « en attente » tant que le serveur n'a pas confirmé — aucun affichage optimiste.
       Ici le réseau n'existe pas, donc la requête ÉCHOUE : on mesure les deux moments, l'attente
       immédiate puis le RETOUR EN ARRIÈRE. Un bouton qui laisserait « coupé » affiché après un
       échec dirait à l'hôte qu'il a retiré un accès qu'il n'a pas retiré. */
    const cut = document.querySelector('[data-shcut]');
    if (cut) { cut.click(); await Promise.resolve(); await Promise.resolve(); }
    out.attente = (document.querySelector('#shareModal .sh-p.wait .r') || {}).textContent || '';
    await new Promise(x => setTimeout(x, 600));
    out.repli = !document.querySelector('#shareModal .sh-p.wait')
      && !!document.querySelector('#shareModal [data-shcut]');
    // La confirmation d'arrêt doit DOMINER la fenêtre qui l'ouvre : elle héritait du z-index 55
    // des fenêtres ordinaires et s'affichait DERRIÈRE la fenêtre d'appariement (94), invisible
    // alors même que le focus y était piégé.
    document.getElementById('shEnd').click();
    await new Promise(x => setTimeout(x, 250));
    out.zPartage = +getComputedStyle(document.getElementById('shareModal')).zIndex || 0;
    out.zConf = +getComputedStyle(document.getElementById('confirmModal')).zIndex || 0;
    out.confAuDessus = !!document.querySelector('#confirmModal.on') && out.zConf > out.zPartage;
    { const no = [...document.querySelectorAll('#confirmModal button')].find(b => /Poursuivre|Annuler/i.test(b.textContent));
      if (no) no.click(); else document.getElementById('confirmModal').classList.remove('on'); }
    await new Promise(x => setTimeout(x, 150));
    Share.stop();
    return out;
  });
  t(`${w}×${h} · la fenêtre s'ouvre`, r.ouverte, JSON.stringify(r).slice(0, 200));
  t(`${w}×${h} · le code DISPARAÎT dès qu'un participant entre`, !r.codeApres, r.codeApres);
  t(`${w}×${h} · … et le QR avec lui`, r.qrApres === false, 'QR encore peint');
  t(`${w}×${h} · … la fenêtre dit QUI l'a consommé`, /IADE/.test(r.diApres) && /rejoint/i.test(r.diApres), r.diApres);
  t(`${w}×${h} · … et « Inviter quelqu'un d'autre » reste offert`, r.admetApres, 'bouton absent');
  t(`${w}×${h} · le code est affiché en clair`, /K7M2-P4Q9/.test(r.code), r.code);
  /* LA TAILLE RENDUE, PAS LA VALEUR ÉCRITE. Le code a été agrandi trois fois sans le moindre
     effet à l'écran : `.ai-card p` (spécificité 0,1,1 — une classe ET un type) l'emportait sur
     `.sh-code` (0,1,0) et le ramenait à 13 px, quel que soit l'ordre de déclaration. C'est le 7ᵉ
     incident de cascade du projet et le PREMIER par spécificité — les six précédents tenaient à
     l'ordre. Une valeur écrite dans la feuille ne prouve rien : on mesure ce que le navigateur
     calcule. */
  /* SEUIL 30 -> 21 px (v5.6). L'échelle typographique s'est FERMÉE (A6) : la bande d'affichage
     20/24/26/34/40 n'existe plus, et le code d'appariement — qui était à 34/40 px — descend au
     cran haut des valeurs mono. Ce qu'il faut vérifier reste le MOTIF de la règle (« il se lit
     à bout de bras, à travers une pièce ») : 24 px en mono 700 avec un interlettrage de 3 px le
     tient, et le QR juste au-dessus reste le chemin nominal. On abaisse le seuil au CRAN, pas à
     la valeur mesurée : un code qui redescendrait à 21 px échouerait encore. */
  t(`${w}×${h} · et il est RÉELLEMENT grand à l'écran`, r.codePx >= 22,
    `${r.codePx} px calculés`);
  /* LE QR PORTE LE LIEN, PAS SEULEMENT LE CODE : scanné, il ouvre l'application AVEC le code
     déjà rempli — c'est tout l'intérêt. Et le lien est écrit en clair pour qu'on puisse le dicter
     ou l'envoyer quand la caméra ne sert pas. */
  t(`${w}×${h} · le QR encode l'URL AVEC le code`, /^https?:\/\/.*#j=K7M2P4Q9$/.test(r.qrTexte||''),
    r.qrTexte);
  t(`${w}×${h} · et « Envoyer le lien… » porte l'URL complète avec le code (A327)`, /#j=K7M2P4Q9$/.test(r.lien||''), r.lien);
  t(`${w}×${h} · le TITRE DE L'AIDE est à côté du code`, /Arrêt cardiaque/.test(r.titre), r.titre);
  // Plafond 200 -> 240 px (v5.16.0, demandé à l'usage : « lisibles de plus loin »).
  t(`${w}×${h} · le QR est présent et plafonné à 240 px`, r.qrLarge > 60 && r.qrLarge <= 240, `${r.qrLarge} px`);
  /* CE QU'ON EXIGE VRAIMENT DE « ARRÊTER LE PARTAGE ». La première version de ce contrôle
     demandait qu'il soit visible SANS DÉFILER à toutes les largeurs. C'était trop, et cela se
     payait sur ce qui compte davantage : à 320×568, avec un code réellement lisible, un QR
     scannable et l'adresse écrite en clair, la carte fait 734 px — aucune mise en page honnête ne
     tient dans 568. L'objection d'origine n'était d'ailleurs pas celle-là : elle disait que le
     bouton ne devait jamais se retrouver À L'INTÉRIEUR d'une liste qui grandit, et qu'il devait
     rester atteignable. C'est donc cela qu'on mesure — plus la visibilité sans défilement sur le
     téléphone courant (390×844), où elle est atteignable sans rien sacrifier. */
  t(`${w}×${h} · « Arrêter le partage » ferme la carte (jamais dans la liste)`, r.stopDernier === true,
    `${r.apresStop} élément(s) après lui`);
  t(`${w}×${h} · il est atteignable (visible, ou la fenêtre défile jusqu'à lui)`,
    (r.stopBas <= r.fenetre && r.stopVisible >= 44) || r.defilable === true,
    `${r.stopVisible} px visibles, bas ${r.stopBas} / ${r.fenetre} — carte ${r.carte} px, défilable ${r.defilable}`);
  if (h >= 844) t(`${w}×${h} · et sur un téléphone courant, sans défiler`,
    r.stopVisible >= 44 && r.stopBas <= r.fenetre,
    `${r.stopVisible} px visibles, bas ${r.stopBas} / ${r.fenetre}`);
  t(`${w}×${h} · le fond N'EST PAS verrouillé (la checklist reste défilable)`, !r.fondVerrouille);
  t(`${w}×${h} · l'hôte n'apparaît pas dans sa propre liste`, r.participants.join() === 'IADE', r.participants.join());
  t(`${w}×${h} · l'ouverture verse l'état COURANT dans le fil`, r.fileOuverture > 0, `${r.fileOuverture} évènement(s)`);
  t(`${w}×${h} · un geste local produit un évènement`, r.apresCoche >= 1, `${r.apresCoche}`);
  t(`${w}×${h} · et il appartient au vocabulaire fermé`,
    r.genres.every(k => r.vocab.indexOf(k) >= 0),
    r.genres.filter(k => r.vocab.indexOf(k) < 0).join(',') || r.genres.join(','));
  t(`${w}×${h} · une coupure s'affiche EN ATTENTE, jamais acquise d'office`, /coupure/.test(r.attente), r.attente);
  /* L'ADRESSE EN CLAIR : c'est elle qu'on dicte quand le QR ne peut pas servir, et c'est aussi ce
     qui rend l'écran d'entrée trouvable. Le QR ne vaut que si l'appareil qui le scanne peut
     ATTEINDRE ce qu'il contient — servi depuis un fichier local ou `localhost`, il décode une URL
     que le téléphone d'un collègue ne joindra jamais. */
  t(`${w}×${h} · l'adresse de jointure est portée par « Envoyer le lien… » (ou écrite si la page n'en a pas)`, /localhost|adresse/.test(r.adresse),
    r.adresse);
  t(`${w}×${h} · la confirmation d'arrêt passe AU-DESSUS de la fenêtre`, r.confAuDessus === true,
    `partage z=${r.zPartage}, confirmation z=${r.zConf}`);
  t(`${w}×${h} · une coupure non transmise revient en arrière`, r.repli === true);
  await page.close();
}
});

/* ══ LES DEUX FENÊTRES DU PARTAGE SONT DES FENÊTRES DE L'APP (v4.47.0) ════════════════════════
   Retour utilisateur : « pourquoi le design n'est pas calqué sur les autres fenêtres ? — là ça
   s'affiche mal sur écrans de moyenne largeur ». Mesuré : l'écran d'entrée n'utilisait pas
   `.ai-card`, donc ni son `margin:auto` (centrage vertical) ni son échelle typographique — la
   carte restait collée en haut d'une page opaque, au-dessus de 450 px de vide à 760 px de large.
   Et une fois `.ai-card` adoptée, le 6ᵉ piège de cascade du projet : `.join-card` et `.ai-card`
   ont la même spécificité, la `max-width:720px` déclarée PLUS BAS l'emportait et la carte
   s'étalait sur 700 px. D'où des sélecteurs par `#id`, comme la règle l'impose pour toute
   géométrie. On verrouille les deux ici. */
await sec(`PARTAGE · les fenêtres suivent la grammaire de l'app — moteur ${NOM_MOTEUR}`, async () => {
for (const [w, h] of [[390, 844], [744, 1133], [760, 900], [1280, 900]]) {
  const page = await br.newPage({ viewport: { width: w, height: h } });
  await session(page);
  const r = await page.evaluate(async () => {
    Share._io.open = async () => ({ ok: true, share: 's1', code: 'K7M2P4Q9',
      join_open_until: new Date(Date.now() + 120e3).toISOString(),
      expires_at: new Date(Date.now() + 3600e3).toISOString(), server_time: new Date().toISOString() });
    Share._io.pull = async () => ({ ok: true, status: 'active', events: [], seq: 0, n_events: 0,
      participants: [], server_time: new Date().toISOString() });
    Share._io.push = async () => ({ ok: true, server_time: new Date().toISOString() });
    Auth.signedIn = () => true;
    const mes = (el) => { if (!el) return null; const b = el.getBoundingClientRect();
      return { w: Math.round(b.width), top: Math.round(b.top), bas: Math.round(b.bottom),
        g: Math.round(b.left), d: Math.round(b.right) }; };
    /* v5.39.2 : on mesure une fenêtre REPOSÉE. `riseIn` (0,22 s, mise à l'échelle) rétrécit la
       carte tant qu'elle court, et l'attente fixe de 250 ms ne laissait que 30 ms de marge (vu :
       357 contre 358 px sous charge). S'AJOUTE aux attentes existantes, bornée à 1 s ; les
       animations infinies (pastilles pulsantes) sont exclues, sinon l'attente courrait au plafond. */
    const calme = async sel => { const el = document.querySelector(sel); if (!el) return;
      const a = el.getAnimations({ subtree: true }).filter(x => x.effect && x.effect.getTiming().iterations !== Infinity);
      await Promise.race([Promise.all(a.map(x => x.finished.catch(() => {}))), new Promise(x => setTimeout(x, 1000))]); };
    // 1. La fenêtre d'appariement, ouverte par son vrai chemin.
    await startShare(state.fiche); await new Promise(x => setTimeout(x, 900)); await calme('#shareModal');
    const part = mes(document.querySelector('#shareModal .ai-card'));
    // SOUS 780 px l'app transforme toute fenêtre en feuille PLEINE LARGEUR : c'est sa convention.
    // Ce qui doit rester borné, c'est le CONTENU — sinon le code et le QR se perdent au milieu
    // d'une surface de 744 px sur tablette (mesuré : carte 744x1133 pour 643 px de contenu).
    const corps = mes(document.getElementById('shareBody'));
    /* COHÉRENCE AVEC LES AUTRES FENÊTRES (retour utilisateur) : le titre et le ✕ doivent occuper
       la largeur de la FEUILLE et vivre à son coin, comme partout ailleurs — fermer une fenêtre est
       le geste le plus appris de l'application. On compare donc au pixel à une fenêtre EXISTANTE,
       dans les mêmes conditions, plutôt qu'à une valeur écrite à la main. */
    const monTop = mes(document.querySelector('#shareModal .ai-top'));
    const monX = mes(document.querySelector('#shareModal .ai-x'));
    /* v5.30 (A352) : la référence est un DIALOGUE de même coque (feuille pleine largeur < 780,
       carte 480 au-delà) — « Gérer les catégories » est devenu une page-fenêtre (gabarit document,
       ✕ en pastille) et « Affichage » reste centrée sous 780. « Nouvelle bibliothèque », par sa
       vraie porte (elle demande l'administrateur). */
    closeShareSheet(); myIsAppAdmin = true; openNewLib(); await new Promise(x => setTimeout(x, 250)); await calme('#newLibModal');
    const refTop = mes(document.querySelector('#newLibModal .ai-top'));
    const refX = mes(document.querySelector('#newLibModal .ai-x'));
    closeNewLib(true); openShareSheet(); await new Promise(x => setTimeout(x, 250));
    const partCard = !!document.querySelector('#shareModal .ai-card');
    closeShareSheet(); Share.stop();
    // 2. L'écran d'entrée de l'invité.
    openJoinScreen('K7M2P4Q9'); await new Promise(x => setTimeout(x, 200)); await calme('#joinScreen');
    const join = mes(document.querySelector('.join-card'));
    const joinCard = !!document.querySelector('.join-card.ai-card');
    const titre = !!document.querySelector('#joinScreen .ai-top h3');
    document.getElementById('joinScreen').hidden = true;
    return { part, partCard, corps, monTop, monX, refTop, refX, join, joinCard, titre, ecran: window.innerHeight };
  });
  t(`${w}×${h} · l'appariement utilise la carte standard`, r.partCard);
  t(`${w}×${h} · l'entrée invité aussi, avec un titre h3`, r.joinCard && r.titre);
  t(`${w}×${h} · le CONTENU de l'appariement reste borné`, r.corps && r.corps.w <= 480,
    `${r.corps && r.corps.w} px`);
  t(`${w}×${h} · son en-tête a la MÊME largeur qu'une fenêtre existante`,
    r.monTop && r.refTop && r.monTop.w === r.refTop.w, `${r.monTop&&r.monTop.w} vs ${r.refTop&&r.refTop.w}`);
  t(`${w}×${h} · et son ✕ est au MÊME endroit`,
    r.monX && r.refX && Math.abs(r.monX.d - r.refX.d) <= 1, `${r.monX&&r.monX.d} vs ${r.refX&&r.refX.d}`);
  t(`${w}×${h} · l'entrée invité garde une largeur de fenêtre`, r.join && r.join.w <= 480,
    `${r.join && r.join.w} px`);
  // Centrage vertical : quand l'écran a de la place, la carte n'est pas collée en haut. On mesure
  // la symétrie des marges plutôt qu'une valeur absolue — c'est ce que `margin:auto` produit.
  if (h - (r.join ? r.join.bas - r.join.top : 0) > 120) {
    const haut = r.join.top, bas = r.ecran - r.join.bas;
    t(`${w}×${h} · l'entrée invité est centrée verticalement`, Math.abs(haut - bas) <= 24,
      `${haut} px au-dessus, ${bas} px en dessous`);
  }
  await page.close();
}
});

/* ══ CONTINUER SEUL : LA TRACE REMONTE, L'ÉTAT NON (v4.48.0) ══════════════════════════════════
   Le repli hors dispositif (AC 120-64 §9.a). Trois propriétés, et chacune répare un mur trouvé en
   contre-expertise : (1) au détachement, la file n'est pas JETÉE mais CONVERTIE en annexes — elle
   l'était, au moment précis où son contenu devenait la seule chose qui doive encore remonter ;
   (2) un détaché continue de sondier lentement, sinon ses annexes n'atteignent jamais l'hôte ;
   (3) chez l'hôte, l'annexe entre au JOURNAL et NULLE PART ailleurs — fusionner l'état d'un
   appareil qui a bifurqué produirait un résultat plausible et faux. */
await sec(`PARTAGE · continuer seul — moteur ${NOM_MOTEUR}`, async () => {
{
  const page = await br.newPage({ viewport: { width: 390, height: 844 } });
  await session(page);
  const r = await page.evaluate(async () => {
    const f = fiches.find(x => /Arrêt/.test(x.title)) || fiches[0];
    const pousses = [];
    Share._io.join = async () => ({ ok: true, share: 's1', secret: 'x'.repeat(24), me: 'p1',
      role: 'scribe', fiche: sharePayload(f), server_time: new Date().toISOString() });
    Share._io.pull = async () => ({ ok: true, status: 'active', events: [], seq: 0, n_events: 0,
      participants: [], server_time: new Date().toISOString() });
    // Le réseau tombe à la POUSSÉE : la file grossit, exactement le cas où le repli sert.
    Share._io.push = async (s, sh, ev) => { pousses.push(...ev); throw new Error('réseau'); };
    openJoinScreen('K7M2P4Q9'); await joinGo(); await new Promise(x => setTimeout(x, 400));
    const ck = [...document.querySelectorAll('[data-ck]')].slice(0, 2);
    for (const c of ck) { c.click(); await new Promise(x => setTimeout(x, 120)); }
    const avant = Share.pending();
    const genresAvant = Share._q.map(e => e.kind).join(',');
    await Share.detach();
    await new Promise(x => setTimeout(x, 200));
    return { avant, genresAvant, statut: Share.status,
      apres: Share.pending(), genresApres: Share._q.map(e => e.kind).join(','),
      // Le lot de détachement ne porte QUE lui (règle serveur).
      lotDetach: pousses.filter(e => e.kind === 'detach').length === 1 &&
                 pousses.length >= 1 && pousses[pousses.length - 1].kind === 'detach',
      cycle: !!Share._timer, mode: Share.mode };
  });
  t('la file contenait bien des évènements d’état', r.avant >= 1, `${r.avant} : ${r.genresAvant}`);
  t('au détachement, la file est CONVERTIE, jamais jetée', r.apres === r.avant,
    `${r.avant} → ${r.apres}`);
  t('et convertie en ANNEXES (aucun état ne remonte)',
    r.genresApres.split(',').every(k => k === 'offline_mark'), r.genresApres);
  t('le statut passe à « détaché »', r.statut === 'detached');
  t('le mode reste « invité » (l’écran survit au lien)', r.mode === 'guest');
  t('un cycle de retransmission reste armé', r.cycle === true);
  t('le lot qui porte le détachement ne porte que lui', r.lotDetach === true);
  await page.close();
}
{
  // Côté HÔTE : l'annexe entre au journal, et nulle part ailleurs.
  const page = await br.newPage({ viewport: { width: 390, height: 844 } });
  await session(page);
  const r = await page.evaluate(async () => {
    Share.mode = 'host'; Share.role = 'lead'; Share.me = 'moi'; Share.status = 'active';
    Share.lastOk = Date.now(); Share.offset = 0;
    const avant = { coches: Object.keys(state.checked).length, ev: (Runtime.events || []).length,
      nav: state.nav.length };
    /* L'identité d'une annexe est `ax-<t>-<seq>` : le rejeu doit porter le MÊME `t`. Deux appels à
       `Date.now()` pouvaient différer d'une milliseconde — le « rejeu » devenait alors un autre
       évènement, et le doublon, légitime, faisait rougir la section (vu sous charge ; v5.39.2). */
    const t1 = Date.now() - 60000, t2 = Date.now() - 30000;
    Share.onEvents([
      { seq: 9, id: 'ax1', actor: 'renfort', kind: 'offline_mark',
        payload: { t: t1, ref: null } },
      { seq: 10, id: 'ax2', actor: 'renfort', kind: 'offline_mark',
        payload: { t: t2, ref: null } },
      // Rejoué : le fil peut resservir un lot après une reprise — jamais de doublon.
      { seq: 9, id: 'ax1', actor: 'renfort', kind: 'offline_mark',
        payload: { t: t1, ref: null } },
    ]);
    // Attente sur CONDITION (v5.24.2) : à 300 ms fixes, la section rougissait sous charge (pool 8).
    for (let i = 0; i < 30 && (Runtime.events || []).length < avant.ev + 2; i++) await new Promise(x => setTimeout(x, 100));
    // v5.4.0 : en étroit le journal vit DANS le dépliant minuteurs — on l'ouvre par le VRAI
    // geste avant de compter ses rangées (l'entrée au journal, elle, se mesure sur Runtime).
    // v5.4.2 : la rangée repliée n'existe plus — le volet s'ouvre par le QUAI (accès unique).
    { const dk = document.getElementById('cbTimers'); if (dk) { dk.click(); await new Promise(x => setTimeout(x, 400)); } }
    const rows = [...document.querySelectorAll('.tk-annex')];
    return { avant, coches: Object.keys(state.checked).length, nav: state.nav.length,
      ev: (Runtime.events || []).length, rangees: rows.length,
      inerte: rows.every(x => !x.querySelector('input') && !x.querySelector('button')),
      mention: rows.length ? /poursuit seul/.test(rows[0].textContent) : false,
      chrono: (Runtime.events || []).every((e, i, a) => i === 0 || a[i - 1].t <= e.t) };
  });
  t('l’annexe entre au journal de l’hôte', r.ev === r.avant.ev + 2, `${r.avant.ev} → ${r.ev}`);
  t('sans doublon quand le fil rejoue un lot', r.rangees === 2, `${r.rangees} rangée(s)`);
  t('et sans toucher l’état (ni coche, ni navigation)',
    r.coches === r.avant.coches && r.nav === r.avant.nav);
  t('elle est INERTE : ni champ, ni bouton', r.inerte === true);
  t('et se dit rapportée', r.mention === true);
  t('le journal reste chronologique', r.chrono === true);
  await page.close();
}
});

/* ══ BRIDAGE : LE SCRIBE AJOUTE, IL NE DÉFAIT PAS (v4.48.0) ═══════════════════════════════════
   Forme canonique du travail à deux (AC 120-71B §5.2.2.1), pas un compromis. Trois exigences :
   (1) il PEUT cocher — sinon le dispositif n'a plus d'objet ; (2) il ne peut PAS décocher, parce
   que décocher détruit une information que personne d'autre ne peut restituer ; (3) le refus ne
   DÉPLACE RIEN — même géométrie, même DOM, aucune banderole (règle 11) : c'est une annonce au
   lecteur d'écran et une ligne qui ne change pas d'état. Un masquage aurait fait sauter le
   contenu clinique de 46 px, mesuré, et sur ÉVÈNEMENT DISTANT si le rôle change.
   Et le cœur du cochage existe en DEUX COPIES : on mesure les deux, sinon on retombe sur la
   divergence de la v4.42.0. */
await sec(`PARTAGE · le scribe ajoute, il ne défait pas — moteur ${NOM_MOTEUR}`, async () => {
{
  const page = await br.newPage({ viewport: { width: 390, height: 844 } });
  await session(page);
  const r = await page.evaluate(async () => {
    const f = fiches.find(x => /Arrêt/.test(x.title)) || fiches[0];
    Share._io.join = async () => ({ ok: true, share: 's1', secret: 'x'.repeat(24), me: 'p1',
      role: 'scribe', fiche: sharePayload(f), server_time: new Date().toISOString() });
    Share._io.pull = async () => ({ ok: true, status: 'active', events: [], seq: 0, n_events: 0,
      participants: [], server_time: new Date().toISOString() });
    // On COMPTE ce qui est réellement poussé : mesurer la file seule donnerait 0 dès qu'un envoi
    // réussit — elle se vide. Le témoin doit être l'émission, pas son résidu.
    const pousses = [];
    Share._io.push = async (s, sh, ev) => { pousses.push(...ev); return { ok: true, server_time: new Date().toISOString() }; };
    const emis = () => Share.pending() + pousses.length;
    openJoinScreen('K7M2P4Q9'); await joinGo(); await new Promise(x => setTimeout(x, 500));
    // Les banderoles d'AMORÇAGE (« 2 fiches d'exemple ajoutées ») sont un bruit de démarrage, émis
    // hors session : on mesure le DELTA, pas un total absolu.
    const toastsAvant = document.querySelectorAll('.toast').length;
    const li = document.querySelector('[data-ck]'); if (!li) return { err: 'aucune étape' };
    const k = li.dataset.ck;
    const geo = () => { const b = li.getBoundingClientRect(); return Math.round(b.top); };
    // 1. COCHER : autorisé, et transmis.
    const y0 = geo(), q0 = emis();
    li.click(); await new Promise(x => setTimeout(x, 250));
    const coche = !!state.checked[k], q1 = emis(), y1 = geo();
    // 2. DÉCOCHER : refusé — l'état ne bouge pas, rien n'est émis, rien ne se déplace.
    li.click(); await new Promise(x => setTimeout(x, 250));
    const toujours = !!state.checked[k], q2 = emis(), y2 = geo();
    const noeud = document.contains(li);
    // 3. Le prédicat, aux deux copies du cœur de cochage.
    const predicat = { cocheOK: canToggleStep(true), decocheKO: !canToggleStep(false) };
    // 4. Lien figé (v5.33.2) : la coche est GARDÉE en file, elle partira au retour du réseau.
    Share.lastOk = Date.now() - 600000;
    const q3 = emis();
    const li2 = document.querySelectorAll('[data-ck]')[1];
    if (li2) li2.click(); await new Promise(x => setTimeout(x, 250));
    const q4 = emis(), fige = canToggleStep(true);
    return { coche, emisCoche: q1 - q0, toujours, emisDecoche: q2 - q1,
      derive: [y1 - y0, y2 - y1], noeud, predicat, fige, emisFige: q4 - q3,
      toasts: document.querySelectorAll('.toast').length - toastsAvant,
      modales: document.querySelectorAll('.ai-modal.on').length };
  });
  t('le scribe PEUT cocher', r.coche === true, JSON.stringify(r).slice(0, 160));
  t('et sa coche part sur le fil', r.emisCoche >= 1, `${r.emisCoche}`);
  t('il ne peut PAS décocher', r.toujours === true);
  t('et rien n’est émis quand c’est refusé', r.emisDecoche === 0, `${r.emisDecoche}`);
  t('le refus ne déplace RIEN (≤ 1 px)', r.derive.every(d => Math.abs(d) <= 1), r.derive.join(' / '));
  t('la ligne n’est pas reconstruite', r.noeud === true);
  t('le prédicat est le même aux deux copies du cochage',
    r.predicat.cocheOK === true && r.predicat.decocheKO === true, JSON.stringify(r.predicat));
  t('lien figé : la coche est gardée en file (v5.33.2)', r.fige === true && r.emisFige === 1, `${r.emisFige}`);
  t('aucune banderole, aucune fenêtre (règle 11)', r.toasts === 0 && r.modales === 0);
  await page.close();
}
});

/* ══ REJOINDRE SE TAPE DANS LA RECHERCHE (v4.48.0, décision utilisateur) ══════════════════════
   Rejoindre est une action APPELÉE, pas permanente : une ligne en tête d'accueil ferait payer
   44 px d'attention à CHAQUE ouverture pour un geste rare. Le champ de recherche est déjà
   l'endroit où l'on tape ce qu'on cherche, et un code est reconnaissable sans ambiguïté (8
   caractères d'un alphabet fermé de 32 symboles, sans 0/1/I/O). Ce qu'on mesure : la ligne
   apparaît sur un code, JAMAIS sur un mot, et l'accueil au repos est identique au pixel — c'est
   la propriété qui justifie ce choix plutôt qu'une ligne permanente. */
await sec(`PARTAGE · rejoindre se tape dans la recherche — moteur ${NOM_MOTEUR}`, async () => {
{
  const page = await br.newPage({ viewport: { width: 390, height: 844 } });
  await page.goto(`http://localhost:${port}/index.html`);
  await amorce(page);
  const r = await page.evaluate(async () => {
    const haut = () => document.getElementById('main').scrollHeight;
    const repos = haut(), sansCode = !document.getElementById('homeJoin');
    state.q = 'K7M2P4Q9'; renderFiches(); await new Promise(x => setTimeout(x, 200));
    const b = document.getElementById('homeJoin');
    const j = document.querySelector('.home-join');
    const cs = j ? getComputedStyle(j) : null, gs = b ? getComputedStyle(b) : null;
    const avec = { present: !!b, code: b ? b.dataset.code : null,
      cible: b ? Math.round(b.getBoundingClientRect().height) : 0,
      // ELLE DOIT SAUTER AUX YEUX (retour utilisateur) : bouton REMPLI et bord gauche de registre.
      rempli: gs ? gs.backgroundColor !== 'rgba(0, 0, 0, 0)' && gs.backgroundColor !== 'transparent' : false,
      bord: cs ? Math.round(parseFloat(cs.borderLeftWidth)) : 0,
      titrePx: j && j.querySelector('b') ? Math.round(parseFloat(getComputedStyle(j.querySelector('b')).fontSize)) : 0 };
    // Formaté à la main, avec le tiret : le même code doit être reconnu.
    state.q = 'k7m2-p4q9'; renderFiches(); await new Promise(x => setTimeout(x, 200));
    const minusc = !!document.getElementById('homeJoin');
    state.q = 'adrénaline'; renderFiches(); await new Promise(x => setTimeout(x, 200));
    const mot = !document.getElementById('homeJoin');
    state.q = 'ABC'; renderFiches(); await new Promise(x => setTimeout(x, 200));
    const court = !document.getElementById('homeJoin');
    state.q = ''; renderFiches(); await new Promise(x => setTimeout(x, 200));
    return { sansCode, avec, minusc, mot, court, reposIdentique: haut() === repos };
  });
  t('au repos, l’accueil ne porte AUCUNE ligne de jointure', r.sansCode === true);
  t('un code tapé fait apparaître la ligne', r.avec.present === true && r.avec.code === 'K7M2P4Q9',
    JSON.stringify(r.avec));
  t('minuscules et tiret sont reconnus', r.minusc === true);
  t('un mot ordinaire ne la déclenche jamais', r.mot === true);
  t('un fragment trop court non plus', r.court === true);
  t('la cible fait au moins 44 px', r.avec.cible >= 44, `${r.avec.cible} px`);
  t('le bouton est REMPLI (c'+String.fromCharCode(39)+'est la seule action de cet écran)', r.avec.rempli === true);
  t('la ligne porte le bord gauche de registre', r.avec.bord >= 3, `${r.avec.bord} px`);
  t('et son titre est réellement grand', r.avec.titrePx >= 15, `${r.avec.titrePx} px`);
  t('et l’accueil au repos est identique au pixel', r.reposIdentique === true);
  await page.close();
}
});

/* ══ BRIDAGE VISIBLE DES GESTES DU LEAD (v4.48.0) ═════════════════════════════════════════════
   Deux exigences, et la seconde est celle qui a coûté cher au projet par le passé.
   (1) VISIBLE, JAMAIS MASQUÉ : masquer ferait sauter le contenu clinique de 46 px, et sur
       évènement DISTANT si le rôle change — sous le doigt de quelqu'un qui n'a rien demandé.
   (2) UNE SEULE LISTE : le CSS (apparence désactivée) et le script (garde déléguée) énumèrent les
       mêmes verbes. Deux listes divergeraient en silence, exactement comme les deux copies du
       cœur de cochage en v4.42.0. On lit donc la liste DEPUIS LE SCRIPT et on vérifie que chaque
       élément réellement rendu porte l'apparence désactivée : une divergence devient mesurable. */
await sec(`PARTAGE · le bridage se VOIT, et les deux listes ne divergent pas — moteur ${NOM_MOTEUR}`, async () => {
{
  const page = await br.newPage({ viewport: { width: 390, height: 844 } });
  await session(page);
  const r = await page.evaluate(async () => {
    const f = fiches.find(x => /Arrêt/.test(x.title)) || fiches[0];
    Share._io.join = async () => ({ ok: true, share: 's1', secret: 'x'.repeat(24), me: 'p1',
      role: 'scribe', fiche: sharePayload(f), server_time: new Date().toISOString() });
    Share._io.pull = async () => ({ ok: true, status: 'active', events: [], seq: 0, n_events: 0,
      participants: [], server_time: new Date().toISOString() });
    const pousses = [];
    Share._io.push = async (s, sh, ev) => { pousses.push(...ev); return { ok: true, server_time: new Date().toISOString() }; };
    openJoinScreen('K7M2P4Q9'); await joinGo();
    /* ON ATTEND LA JONCTION, PAS UNE DURÉE (A568) : une pause fixe de 500 ms a rougi une fois en CI, sur un runner
       très lent (10 min pour installer Chromium) — la classe de bridage n'était pas encore posée, et les quatre
       témoins suivants en découlaient. On attend ce qui la CAUSE (invité joint, fiche partagée affichée), jamais
       la classe elle-même, que le témoin vérifie ensuite ; plafond 8 s, au-delà le témoin rougit comme avant. */
    for (let i = 0; i < 80 && !(Share.mode === 'guest' && sharedShown()); i++) await new Promise(x => setTimeout(x, 100));

    /* LE PANNEAU DES MINUTEURS S'OUVRE AVANT LE RELEVÉ, et l'ordre n'est pas un détail : la
       version précédente l'ouvrait APRÈS avoir photographié les contrôles bridés — elle relevait
       donc un écran qui n'en portait aucun et accusait la liste. Sous le seuil du rail, ces
       boutons vivent dans un panneau replié. */
    { state.rtOpen = true; render(); await new Promise(x => setTimeout(x, 400)); }

    const tA = document.querySelectorAll('.toast').length;   // bruit d'amorçage : on mesure le DELTA
    const scribe = document.body.classList.contains('share-scribe');
    // La liste vient du SCRIPT, pas d'une copie dans ce fichier.
    const sel = LEAD_ONLY_SEL;
    const els = [...document.querySelectorAll(sel)];
    const muet = getComputedStyle(document.documentElement).getPropertyValue('--ink-2').trim();
    const vus = els.map(e => ({ tag: (e.tagName || '').toLowerCase(),
      attrs: [...e.attributes].map(a => a.name).filter(n => n.startsWith('data-')).join('+'),
      curseur: getComputedStyle(e).cursor,
      ariaOff: e.getAttribute('aria-disabled')==='true',
      encre: getComputedStyle(e).color }));
    /* UN GESTE RÉSERVÉ EST UN GESTE QUI DÉTRUIT (v4.55.0). Remettre un minuteur à zéro efface un
       décompte que personne ne restitue — c'est le critère, et il remplace « conduire ou suivre ».
       Le panneau des minuteurs doit être ouvert pour que le contrôle existe. */
    const q0 = Share.pending() + pousses.length;
    const rz = document.querySelector('[data-tmreset],[data-cnreset]');
    let geo0 = null, geo1 = null, resetBloque = true;
    if (rz) {
      const id = rz.dataset.tmreset || rz.dataset.cnreset;
      const av = rz.dataset.cnreset ? Runtime.counters[id] : (Runtime.timers[id] || {}).elapsedMs;
      geo0 = Math.round(rz.getBoundingClientRect().top); rz.click();
      await new Promise(x => setTimeout(x, 300));
      geo1 = Math.round(rz.getBoundingClientRect().top);
      const ap = rz.dataset.cnreset ? Runtime.counters[id] : (Runtime.timers[id] || {}).elapsedMs;
      resetBloque = (av === ap);
    }
    /* … MAIS AVANCER EST OUVERT. C'est le renversement de la v4.55.0 : celui qui lit fait avancer
       la liste (McEvoy 2014 — le lecteur tient l'unique appareil ; le lecteur « lit et GUIDE »). */
    /* « Continuer » n'existe qu'une fois le bloc complet — le lecteur a le même comportement, et
       mesurer avant, c'est mesurer un écran qui n'a rien à offrir. On coche donc d'abord, ce qui
       est de toute façon le verbe du scribe. */
    /* Le panneau des minuteurs, ouvert plus haut, occupe la vue : on le referme pour retrouver le
       journal, puis on complète le bloc — « Continuer » n'apparaît qu'ensuite, exactement comme
       dans le lecteur. */
    { state.rtOpen = false; render(); await new Promise(x => setTimeout(x, 350)); }
    /* ON COCHE TOUT, TOUJOURS — et pas « tant que Continuer n'existe pas ». Le bouton est RENDU
       dès l'ouverture du bloc, mais son handler refuse d'avancer tant que le passage n'est pas
       complet (« jamais d'avance tant que tout n'est pas confirmé »). La boucle précédente,
       gardée sur l'existence du bouton, ne cochait donc RIEN et concluait que l'avance était
       refusée — alors qu'elle mesurait la règle d'avancement, pas le bridage. */
    const nav0 = state.nav.length;
    for (let i = 0; i < 14; i++) {
      const c = [...document.querySelectorAll('[data-ck]')].find(x => !x.classList.contains('done'));
      if (!c) break; c.click(); await new Promise(x => setTimeout(x, 140));
    }
    const suiv = document.querySelector('[data-ovnext],[data-ovopt]');
    if (suiv) { suiv.click(); await new Promise(x => setTimeout(x, 400)); }
    const nav1 = state.nav.length, q1 = Share.pending() + pousses.length;
    // Un geste ADDITIF reste ouvert : incrémenter un compteur.
    const inc = document.querySelector('[data-cninc]');
    let cptAvant = null, cptApres = null;
    if (inc) { const id = inc.dataset.cninc; cptAvant = Runtime.counters[id];
      inc.click(); await new Promise(x => setTimeout(x, 300)); cptApres = Runtime.counters[id]; }
    // Promotion en lead : tout redevient possible, SANS re-rendu ni déplacement.
    Share.role = 'lead'; render(); await new Promise(x => setTimeout(x, 200));
    const promu = !document.body.classList.contains('share-scribe');
    return { scribe, nb: els.length, vus, muet, resetBloque,
      avanceOuverte: nav1 > nav0, aEmis: q1 > q0,
      derive: (geo0 !== null && geo1 !== null) ? geo1 - geo0 : 0,
      cptAvant, cptApres, promu,
      toasts: document.querySelectorAll('.toast').length - tA,
      modales: document.querySelectorAll('.ai-modal.on').length };
  });
  t('le corps porte la classe de bridage', r.scribe === true);
  t('des contrôles DESTRUCTEURS sont bien à l’écran', r.nb >= 1, `${r.nb} élément(s)`);
  t('ils portent TOUS l’apparence désactivée (les deux listes coïncident)',
    r.vus.length > 0 && r.vus.every(v => v.curseur === 'not-allowed' || v.ariaOff),
    r.vus.filter(v => v.curseur !== 'not-allowed' && !v.ariaOff).map(v => v.tag + '[' + v.attrs + ']:' + v.curseur).join(', '));
  t('remettre à zéro ne fait RIEN', r.resetBloque === true);
  t('le refus ne déplace rien (≤ 1 px)', Math.abs(r.derive) <= 1, `${r.derive} px`);
  /* LE RENVERSEMENT DE LA v4.55.0 : la ligne passe sur la destruction, pas sur la hiérarchie. Un
     scribe qui ne pourrait pas avancer obligerait le médecin à reprendre son téléphone pour valider
     puis à repasser la main — l'inverse de ce pour quoi il partage. */
  t('mais AVANCER est ouvert au scribe', r.avanceOuverte === true);
  t('… et son geste PART', r.aEmis === true);
  t('mais incrémenter un compteur reste ouvert au scribe',
    r.cptApres === null || r.cptApres > r.cptAvant, `${r.cptAvant} → ${r.cptApres}`);
  t('promu lead, le bridage tombe', r.promu === true);
  t('aucune banderole, aucune fenêtre (règle 11)', r.toasts === 0 && r.modales === 0);
  await page.close();
}
});

/* ── LE MIROIR SUIT L'HÔTE QUAND IL CHANGE DE BLOC ────────────────────────────────────────────
   Le défaut mesuré : `SHARE_APPLY` distingue 'live', 'anchored' et 'deferred', mais une seule
   ligne rangeait 'anchored' ET 'deferred' dans la même file — laquelle n'était vidée NULLE PART
   (grep : aucun site de drainage). Conséquence : l'invité voyait les coches du bloc courant, et
   plus rien ensuite. Le miroir se figeait au premier « Continuer » de l'hôte.
   Deux régimes à vérifier, et ils sont OPPOSÉS À DESSEIN :
    · lecteur FERMÉ  -> la navigation s'applique, ancrée ;
    · lecteur OUVERT -> elle est REFUSÉE et ANNONCÉE. La clé de l'étape y est calculée AU CLIC
      depuis `state.nav` : une navigation qui arrive entre le pointerdown et le click ferait
      cocher la mauvaise étape, et le compte-rendu l'imprimerait comme réalisée.

   CE TÉMOIN A CHANGÉ DE PROPRIÉTÉ, PAS DE SUJET (correctif « le miroir laisse l'invité derrière »).
   Il mesurait « dérive ≤ 1 px du haut du journal », c'est-à-dire l'invariant « on ne défile JAMAIS
   sur un geste qui n'est pas le sien ». Cet invariant protégeait un cas et en cassait un autre,
   signalé à l'usage : quelqu'un qui SUIT la progression se faisait laisser derrière, carte après
   carte, jusqu'à perdre de vue le bloc en cours. Le critère n'est donc plus « qui a appuyé » mais
   OÙ REGARDAIT-IL, et il se mesure des DEUX côtés :
    · le bout du journal était à l'écran  -> il suivait le bord vif, on l'y GARDE (la nouvelle
      carte doit être visible après le lot) ;
    · il avait défilé ailleurs           -> RIEN NE BOUGE (dérive ≤ 1 px), comme avant.
   Un témoin qui ne mesurerait que le second régime laisserait revenir le défaut sans rien dire. */
await sec(`PARTAGE · le miroir suit quand l'hôte avance — moteur ${NOM_MOTEUR}`, async () => {
{
  const page = await br.newPage({ viewport: { width: 390, height: 844 } });
  await session(page);
  /* Le redimensionnement vit CÔTÉ HARNAIS (une page ne change pas sa propre fenêtre) : on
     l'expose au contexte de page, qui l'appelle au moment où il en a besoin. */
  await page.exposeFunction('__vh', async (h) => {
    await page.setViewportSize({ width: 390, height: Math.round(h) });
    await new Promise(x => setTimeout(x, 200)); return true; });
  const r = await page.evaluate(async () => {
    Share.mode = 'guest'; Share.role = 'scribe'; Share.me = 'inv'; Share.status = 'active';
    Runtime.sessionId = null;   // v5.33.2 : la session d'un invité n'a pas de dossier local (openSharedFiche)
    Share.lastOk = Date.now(); Share.offset = 0; Share._defer = [];
    window.scrollTo(0, 300);
    await new Promise(x => setTimeout(x, 250));

    const blocs = (state.fiche.blocks || []).filter(b => b.kind !== 'review').map(b => b.id);   // A396 : une revue n'est pas une étape du fil, on n'y navigue pas
    const cible = blocs.find(id => Runtime.nav.indexOf(id) < 0);
    const navApres = Runtime.nav.concat([cible]);
    const seqApres = Runtime.navSeq.concat([(Runtime.seq || 1) + 1]);

    /* RÉGIME 1 — IL SUIT LE BORD VIF. On amène le bout du journal à l'écran, puis on mesure si la
       nouvelle carte y est APRÈS le lot : c'est la propriété qui manquait, et c'est celle qui
       empêche de perdre le bloc en cours. */
    /* Le bout est amené EN BAS de l'écran, pas au centre : c'est ce qui rend le témoin CAPABLE
       D'ÉCHOUER. `keepAnchor` fige le bout là où il est, donc si on le centrait, la carte suivante
       resterait visible même SANS suivi — le contrôle passerait au vert sur le défaut qu'il
       prétend couvrir (leçon v4.31.1). Placé en bas, la nouvelle carte tombe sous le pli, et seule
       la règle de visibilité peut la ramener. Vérifié : suivi neutralisé -> ce témoin rougit. */
    const bout0 = [...main.querySelectorAll('.ov-block[data-ovi]')].pop();
    if (bout0) window.scrollBy(0, bout0.getBoundingClientRect().top - (window.innerHeight - 90));
    await new Promise(x => setTimeout(x, 200));
    // Témoin de dérive : une carte visible du journal, AVANT l'arrivée du lot.
    const temoin = main.querySelector('.ov-block');
    const avant = temoin ? temoin.getBoundingClientRect().top : null;
    // Comptage RELATIF : l'amorçage produit une banderole légitime (« fiches d'exemple ajoutées »),
    // émise hors session. Un total absolu ferait échouer la sonde sur du bruit de démarrage — ce
    // qu'on veut savoir, c'est si L'ARRIVÉE DISTANTE en produit une.
    const toastsAvant = document.querySelectorAll('.toast').length;

    Share.onEvents([{ seq: 11, id: 'n1', actor: 'hote', kind: 'nav',
      payload: { nav: navApres, navSeq: seqApres } }]);
    await new Promise(x => setTimeout(x, 500));
    const t2 = main.querySelector('.ov-block');
    const apres = t2 ? t2.getBoundingClientRect().top : null;

    const out = {
      applique: Runtime.nav.indexOf(cible) >= 0,
      // L'alias `state.nav` <-> `Runtime.nav` doit TENIR : lui affecter un tableau neuf le casse
      // en silence, et l'application lit alors deux navigations différentes selon l'endroit.
      aliasIntact: state.nav === Runtime.nav && state.navSeq === Runtime.navSeq,
      seqMonte: (Runtime.seq || 0) >= seqApres[seqApres.length - 1],
      cartes: main.querySelectorAll('.ov-block').length,
      derive: (avant != null && apres != null) ? Math.round(apres - avant) : null,
      toasts: document.querySelectorAll('.toast').length - toastsAvant,
      modales: document.querySelectorAll('.ai-modal.on').length,
    };
    // Le bout du journal — la carte que l'hôte vient de poster — est-il sous les yeux ?
    {
      const nb = [...main.querySelectorAll('.ov-block[data-ovi]')].pop();
      const r2 = nb ? nb.getBoundingClientRect() : null;
      out.boutVisible = !!r2 && r2.top >= 0 && r2.top < window.innerHeight - 4;
    }

    /* ⚠ LE REPÈRE SE DÉSIGNE PAR SÉLECTEUR, JAMAIS PAR NŒUD (v5.6). Le témoin gardait une
       RÉFÉRENCE à l'élément sous le centre de l'écran — or un re-rendu le DÉTRUIT (mesuré :
       `SPAN.pos-body`, `isConnected:false`, et pas un seul ancêtre survivant dans sa chaîne
       `parentNode`). Il rendait alors `null`, c'est-à-dire un rouge qui ne dit rien du produit.
       On vise un repère STABLE et re-interrogé à chaque échantillon : la rangée « Consulter »,
       qui vit SOUS le journal (donc s'y garer met le bout hors de vue, ce que le régime exige),
       qui est un nœud UNIQUE, et qu'un lot de navigation ne touche pas.
       ⚠ LES REPÈRES POSOLOGIQUES ONT ÉTÉ ESSAYÉS PUIS ÉCARTÉS À LA MESURE : `renderOvOnly` les
       RECLASSE pour le bloc courant (v5.4.2), donc `.pos-card` ne désigne plus la même carte
       après le lot — on mesurait un écart entre deux objets, pas un déplacement. Même leçon qu'en
       A65 : à travers un re-rendu, on re-interroge le DOM — et l'on vérifie que le sélecteur
       désigne encore la même chose. */
    const REPERE = '.local';   /* v5.30 (A354) : la rangée Consulter est partie — l'info locale est le dernier contenu */

    /* ⚠ ET ON LUI DONNE DE QUOI DÉFILER (v5.6, A46). Une fois garé sous le bas du bout, il ne
       restait que 46 px avant la borne de défilement — donc un document qui rétrécit de plus de
       46 px au re-rendu (la condensation R6 en retire plusieurs centaines) ferait RABATTRE le
       navigateur, et le rabat serait imputé à l'application. On raccourcit la FENÊTRE le temps de
       ce régime : `maxScroll` grandit d'autant, la bande apparaît, et rien d'autre ne change —
       même page, même session, mêmes volets (précédent : redimensionner plutôt que recharger).
       La hauteur est rendue juste après, pour ne pas contaminer ce qui suit. */
    const _vh0 = window.innerHeight;
    if (typeof window.__vh === 'function') await window.__vh(440);

    /* RÉGIME 2 — IL REGARDE AILLEURS. Même lot, mais l'écran est cette fois loin du bout : rien ne
       doit bouger d'un pixel. C'est l'ancienne garantie, conservée telle quelle — la nouveauté ne
       vaut que si elle ne coûte pas celle-là. */
    {
      /* ⚠ LE MONTAGE A DÛ ÊTRE REFAIT AU LOT T5 (v5.0.0), et la leçon vaut au-delà de ce
         contrôle. Il faisait `scrollTo(0,0)` pour signifier « il regarde ailleurs » — ce qui
         était vrai tant que le journal naissait à ~700 px du haut. Depuis que L'ACTION PASSE
         DEVANT L'ORIENTATION, le haut de page est précisément le bout du journal : le montage
         produisait donc l'AUTRE régime, l'application suivait le bord vif comme elle le doit, et
         le témoin est passé au rouge en accusant un comportement juste (mesuré : 508 px).
         On ne vise donc plus une POSITION, on vise la PROPRIÉTÉ — le bout doit être hors de vue —
         et l'on vérifie d'abord que le cas est bien rencontré : un contrôle qui ne rencontre pas
         son cas ne le couvre pas (leçon v4.31.1, redite ici au prix d'un faux rouge). */
      /* ⚠ ET IL NE SE GARE PLUS AU BOUT DE LA PAGE (v5.6, A46 appliqué ici — trouvé en cherchant
         la cause des 457 px d'A107). `scrollTo(0, scrollHeight)` colle le défilement à sa borne
         MAXIMALE : ce que le témoin mesure ensuite n'est plus l'ancrage de l'application mais la
         façon dont le NAVIGATEUR réconcilie une position saturée avec un document qui change de
         hauteur — il rabat, et le rabat est imputé à l'app. A46 l'avait déjà payé à 22 px sur le
         témoin d'ancrage ; ici il vaut plusieurs centaines.
         On vise donc la PROPRIÉTÉ (« le bout est hors de vue ») au plus PRÈS, pas au plus loin :
         juste sous le bas du bout, avec un coussin — et l'on EXIGE de rester à distance de la
         borne. Si la fiche n'a pas de quoi défiler entre les deux, le témoin le DIT au lieu de
         se garer au bout en silence : une mesure prise sur une borne saturée est une mesure du
         moteur, pas de l'application. */
      /* ⚠ ET LE RÉGIME SE DÉCIDE AVEC LE PRÉDICAT DE L'APPLICATION, PAS AVEC UN JUMEAU (v5.6).
         Le témoin se garait « bout hors de vue » au sens `top >= 0 && top < vh-4` — le test de
         `boutVisible`. Mais `shareApplyAnchored` décide, lui, sur `bottom > stickBase() && top <
         innerHeight` : une carte HAUTE dont le bas dépasse encore sous le chrome est « sous les
         yeux » pour l'app et « hors de vue » pour le témoin. Résultat mesuré : le témoin exigeait
         l'immobilité pendant que l'app suivait le bord vif — 273 px imputés à un comportement
         JUSTE. Deux définitions concurrentes d'un même régime, la divergence que ce dépôt a déjà
         payée quatre fois. On se gare donc SOUS le bas du bout au sens de l'app. */
      {const rep = main.querySelector(REPERE);
       if(rep){const r0 = rep.getBoundingClientRect();
         /* Garé dans le TIERS HAUT, pas au centre : la rangée « Consulter » est le dernier
            contenu de la page, et la centrer revient à se coller à la borne (mesuré : 0 px de
            marge). Elle reste pleinement visible, ce que le témoin vérifie. */
         window.scrollTo(0, Math.max(0, window.scrollY + r0.top - window.innerHeight*0.3));}}
      await new Promise(x => setTimeout(x, 250));
      {const rp=main.querySelector(REPERE);const rr=rp?rp.getBoundingClientRect():null;
       out.repereLa = !!rr && rr.top>=0 && rr.bottom<=window.innerHeight;}
      out.scAvant = Math.round(window.scrollY);
      {const nb = [...main.querySelectorAll('.ov-block[data-ovi]')].pop();
       const q = nb ? nb.getBoundingClientRect() : null;
       /* LE PRÉDICAT EST CELUI DE L'APPLICATION, pas un « entièrement hors écran » de notre
          invention : le régime se décide sur « le BOUT était-il sous les yeux », c'est-à-dire son
          HAUT dans la fenêtre (même test que `boutVisible` ci-dessus et qu'`ovAdvanceRender`).
          Mesurer autre chose reviendrait à écrire une seconde définition du régime — celle-là
          même que le dépôt a payé deux fois quand deux critères concurrents ont divergé. */
       const base = (typeof stickBase==='function'?stickBase():0);
       out.ailleursMonte = !!q && !(q.bottom > base && q.top < window.innerHeight);
       out.dbg = q ? {top:Math.round(q.top),bottom:Math.round(q.bottom),base:Math.round(base),
         vh:window.innerHeight,sy:Math.round(window.scrollY)} : null;}
      /* ⚠ ET LE LOT DOIT CHANGER LA HAUTEUR AU-DESSUS DU REGARD, SINON LE TÉMOIN NE PROUVE RIEN
         (v5.6). Avec la première cible venue, la carte qui se condense et celle qui s'ouvre
         avaient la MÊME hauteur : le journal ne bougeait pas d'un pixel, et le contrôle restait
         VERT même en neutralisant complètement l'ancrage (vérifié). On choisit donc le bloc dont
         la carte différera le plus de la courante — et l'on MESURE ce que le journal a gagné ou
         perdu, pour refuser de conclure quand l'écart est nul. */
      /* L'HÔTE A AVANCÉ DE PLUSIEURS BLOCS pendant qu'il regardait ailleurs — c'est le cas réel du
         retard rattrapé à la jointure, et le seul qui change franchement la hauteur : chaque
         passage achevé se condense en rangée (R6) tandis qu'une seule carte s'ouvre. Avec UN seul
         bloc, la carte qui se ferme et celle qui s'ouvre ont la même taille : le journal ne
         bougeait que de 30 px et le contrôle restait vert même sans aucun ancrage (vérifié). */
      /* ⚠ ON EN LAISSE UN : le contrôle du drain, plus bas, a besoin d'un « Continuer » local à
         faire. Tout consommer le privait de son geste (mesuré : « ABSENT »). */
      /* v6.29.1 : seulement des blocs qui MÈNENT quelque part — un bloc hors chaîne (une complication, un bloc où
         mène « RACS ») n'a pas de « Continuer », et finir dessus privait le contrôle du drain de son geste. */
      const _suit = id => {const b = (state.fiche.blocks || []).find(x => x.id === id);return !!b && (b.kind === 'decision' || !!b.next);};
      const _lib = blocs.filter(id => Runtime.nav.indexOf(id) < 0 && _suit(id));
      const suite = _lib.slice(0, Math.min(3, Math.max(1, _lib.length - 1)));
      const cibles = suite.length ? suite : [blocs[0]];
      const hJ = () => {const w = main.querySelector('.ov-wrap');
        return w ? Math.round(w.getBoundingClientRect().height) : 0;};
      const hAvant = hJ();
      /* ⚠ « RIEN NE BOUGE » SE MESURE SUR CE QU'ON REGARDE, PAS SUR UN ÉLÉMENT ARBITRAIRE
         (v5.6). Le témoin visait `main .ov-block`, la PREMIÈRE carte du journal : R6 la condense
         en rangée d'historique dès qu'un passage s'achève, donc après le lot le sélecteur
         désigne une AUTRE carte — on mesurait un écart de hauteur entre deux objets. Et le viser
         sur le chapeau n'est pas meilleur : `keepAnchor` compense les changements de hauteur
         SITUÉS AU-DESSUS du regard, ce qui déplace légitimement tout le haut de page pendant que
         la vue, elle, ne bouge pas d'un pixel — c'est exactement son office.
         On mesure donc CE QUE L'ŒIL A SOUS LUI : l'élément au centre du viewport avant le lot,
         et sa position après. C'est la propriété que la règle 11 protège. */
      const rA = main.querySelector(REPERE);
      const yA = rA ? rA.getBoundingClientRect().top : null;
      const scA = window.scrollY;
      Share.onEvents([{ seq: 13, id: 'n3', actor: 'hote', kind: 'nav',
        payload: { nav: Runtime.nav.concat(cibles),
                   navSeq: Runtime.navSeq.concat(cibles.map((_, i) => (Runtime.seq || 1) + 1 + i)) } }]);
      await new Promise(x => setTimeout(x, 500));
      const rB = main.querySelector(REPERE);
      const yB = rB ? rB.getBoundingClientRect().top : null;
      out.deriveAilleurs = (yA != null && yB != null) ? Math.round(yB - yA) : null;
      /* Le DÉFILEMENT peut légitimement changer — c'est la compensation d'ancrage. Ce qui ne doit
         pas changer, c'est la position de ce qu'on regarde. On garde la valeur pour le rapport. */
      out.scrollAilleurs = Math.round(window.scrollY - scA);
      /* ⚠ A46 SE MESURE PAR LE RABAT, PAS PAR UNE MARGE (v5.6). Ce qui fausse une mesure de
         dérive, c'est que le NAVIGATEUR ait dû rabattre le défilement parce que le document a
         rétréci sous lui — pas la distance à la borne en soi. Exiger une bande de 80 px était
         d'ailleurs GÉOMÉTRIQUEMENT impossible ici : il n'y a qu'une centaine de pixels sous la
         rangée « Consulter ». On teste donc la chose même : la borne d'APRÈS atteint-elle encore
         la position d'AVANT ? Si non, le témoin le DIT au lieu d'imputer le rabat à l'app. */
      out.dJournal = hJ() - hAvant;
      out.rabat = Math.round(Math.min(0, (document.documentElement.scrollHeight
        - window.innerHeight) - out.scAvant));
    }
    if (typeof window.__vh === 'function') await window.__vh(_vh0);

    /* ── LE RÉGIME « deferred » SE DRAINE SUR UN GESTE LOCAL DE NAVIGATION, ET SANS LE LECTEUR.
       C'est le cas que le défaut laissait passer : `SHARE_APPLY` classe `verify` et `gap` en
       'deferred', et le SEUL drain était le bouton « reprendre » du mode lecteur. Un invité qui
       n'ouvre jamais le lecteur ne recevait donc jamais la trace do-verify de l'hôte.
       LE CONTRÔLE VÉRIFIE D'ABORD QUE LE CAS EST RENCONTRÉ — la file doit être NON VIDE avant le
       geste local, sinon on mesurerait un drain qui n'a rien à drainer. */
    {
      const cle = Object.keys(state.checked || {})[0]
        || (state.navSeq[state.navPos] + ':' + state.nav[state.navPos] + ':0');
      Share.onEvents([{ seq: 20, id: 'v1', actor: 'hote', kind: 'verify', payload: { k: cle } }]);
      await new Promise(x => setTimeout(x, 300));
      out.filePleine = (Share._defer || []).length;
      out.avantDrain = !!(Runtime.verified || {})[cle];
      /* Le geste LOCAL : un « Continuer » ordinaire du journal — pas un bouton du lecteur. */
      /* On prend un geste de navigation RÉELLEMENT disponible à ce rôle et à cet instant :
         « Continuer » est `aria-disabled` tant que le bloc n'est pas coché (le libellé le dit),
         et le cocher entièrement changerait l'état qu'on mesure. « ↺ Refaire » est une
         navigation locale ouverte à tous les rôles depuis la v4.55.0, et il poste une carte au
         bout du journal sans rien effacer. */
      /* IL FAUT CONSTITUER L'ÉTAT OÙ LE GESTE EXISTE. « Continuer » est `aria-disabled` tant que
         le bloc n'est pas coché — et c'est une information en soi : un scribe au milieu d'un bloc
         n'a AUCUN geste de navigation disponible, donc la file attend, ce qui est exactement ce
         que « acquittement par l'action » veut dire. On coche donc les étapes restantes (le
         cochage est ouvert à tous les rôles) avant de mesurer le drain. */
      const cartes=[...main.querySelectorAll('.ov-block')];
      const derniere=cartes[cartes.length-1];
      if(derniere)[...derniere.querySelectorAll('li[data-ck]')]
        .filter(li=>li.getAttribute('aria-checked')!=='true')
        .forEach(li=>li.click());
      await new Promise(x => setTimeout(x, 400));
      const nx = [...main.querySelectorAll('.ov-block [data-ovnext]')]
        .find(b=>b.getAttribute('aria-disabled')!=='true');
      out.btn = nx ? (nx.textContent||'').trim().slice(0,40) : 'ABSENT';
      out.role = Share.role;
      if (nx) nx.click();
      await new Promise(x => setTimeout(x, 500));
      out.fileApres = (Share._defer || []).length;
      out.apresDrain = !!(Runtime.verified || {})[cle];
      out.cleDrain = cle;
    }

    return out;
  });
  t('l’hôte avance : la navigation ATTEINT l’écran', r.applique === true, JSON.stringify(r).slice(0, 220));
  t('… l’alias state/Runtime tient', r.aliasIntact === true);
  t('… le compteur de visites ne redescend pas', r.seqMonte === true);
  t('… une carte de plus au journal', r.cartes >= 2, `${r.cartes} carte(s)`);
  t('… il suivait le bord vif : la nouvelle carte est sous les yeux',
    r.boutVisible === true, JSON.stringify({ boutVisible: r.boutVisible, derive: r.derive }));
  t('… témoin : le bout n’était PAS sous les yeux avant le lot',
    r.ailleursMonte === true, JSON.stringify(r.dbg));
  /* ⚠ ON EXIGE QUE LA MESURE AIT EU LIEU : `Math.abs(null)` vaut 0, donc un témoin perdu
     passerait au vert sans rien mesurer (leçon v4.31.1). */
  t('témoin : un repère stable est bien sous les yeux', r.repereLa === true);
  t('témoin : le lot change bien la hauteur au-dessus du regard',
    Math.abs(r.dJournal) >= 50, `${r.dJournal} px de journal`);
  t('témoin : aucun rabat de fin de page ne fausse la mesure (A46)',
    r.rabat === 0, `${r.rabat} px rabattus par le navigateur`);
  t('… il regardait ailleurs : ce qu\'il regarde ne bouge pas (≤ 1 px)',
    r.deriveAilleurs !== null && Math.abs(r.deriveAilleurs) <= 1,
    `${r.deriveAilleurs} px de dérive (défilement compensé : ${r.scrollAilleurs} px)`);
  t('… sans banderole ni fenêtre (règle 11)', r.toasts === 0 && r.modales === 0);
  /* Le drain du régime « deferred » — SANS jamais ouvrir le lecteur. */
  t('témoin : la file « deferred » est bien pleine avant le geste',
    r.filePleine >= 1, `${r.filePleine} en file`);
  t('… et rien n’est appliqué tant qu’aucun geste local n’a eu lieu', r.avantDrain === false);
  t('un « Continuer » ORDINAIRE draine la file (sans le mode lecteur)',
    r.fileApres === 0 && r.apresDrain === true,
    `file ${r.filePleine} → ${r.fileApres}, trace ${r.avantDrain} → ${r.apresDrain} · geste « ${r.btn} », rôle ${r.role}`);
  await page.close();
}
});

/* ── COUPER CELUI QUI TIENT LA MAIN LA REND À L'HÔTE ─────────────────────────────────────────
   « Un seul lead à tout instant, jamais deux, JAMAIS ZÉRO » (invariant 1). Sans cela, couper le
   participant à qui l'on vient de passer la main laisse le partage sans conducteur : un lead
   révoqué d'un côté, un hôte resté scribe de l'autre, et le prochain invité admis arrive scribe
   lui aussi. Ce n'est pas bloquant pour l'hôte — ses gardes sortent sur `mode!=='guest'` — mais
   faire reposer un invariant AFFICHÉ sur la porte de sortie d'une garde, c'est le laisser dépendre
   d'un détail d'implémentation. */
await sec(`PARTAGE · l'avancée chez l'hôte ÉMET — moteur ${NOM_MOTEUR}`, async () => {
{
  /* A295 (v5.20.8) — le « Continuer » RÉEL de l'hôte est celui du JOURNAL (data-ovnext) : son
     avancée passe par navAdvance → persistLive → shareEmitDiff, et rien d'autre ne rattraperait
     un pas de navigation non émis (l'écran de l'invité resterait sur le bloc d'avant jusqu'au
     geste suivant de l'hôte). Vérifié CAPABLE D'ÉCHOUER (méthode v4.31.1) : `persist:false`
     réintroduit sur l'appel navAdvance du site data-ovnext → ce témoin rougit (l'avancée locale
     a lieu, zéro évènement 'nav' au fil) ; fichier restauré à l'octet ensuite. */
  const page = await br.newPage({ viewport: { width: 390, height: 844 } });
  await session(page);
  const r = await page.evaluate(async () => {
    Share.mode = 'host'; Share.role = 'lead'; Share.me = 'hote'; Share.status = 'active';
    Share.lastOk = Date.now(); Share._q = [];
    /* Le cran « Continuer » est FERMÉ tant que le bloc n'est pas coché (aria-disabled, A234) :
       on coche d'abord les étapes du bloc courant — par leurs vrais gestes. */
    for (let i = 0; i < 12; i++) {
      const c = main.querySelector('[data-ck][aria-checked="false"]');
      if (!c) break; c.click(); await new Promise(x => setTimeout(x, 120));
    }
    await new Promise(x => setTimeout(x, 200));
    Share._q = []; shareRebase();   // base remise APRÈS les coches : seul « Continuer » fera un diff
    const navAvant = Runtime.nav.length;
    const b = main.querySelector('[data-ovnext]:not([aria-disabled="true"])');
    if (!b) return { pasDeBouton: true };
    b.click();
    await new Promise(x => setTimeout(x, 300));
    const navEvts = Share._q.filter(e => e && e.kind === 'nav');
    const dernier = navEvts[navEvts.length - 1] || null;
    return {
      avance: Runtime.nav.length === navAvant + 1,
      emis: navEvts.length >= 1,
      couple: !!dernier && Array.isArray(dernier.payload && dernier.payload.nav)
        && Array.isArray(dernier.payload.navSeq)
        && dernier.payload.nav.length === dernier.payload.navSeq.length
        && dernier.payload.nav.length === Runtime.nav.length,
    };
  });
  t(`le journal offre un « Continuer » (data-ovnext)`, !r.pasDeBouton);
  t(`l'avancée locale a eu lieu`, !!r.avance);
  t(`l'avancée ÉMET un évènement 'nav' au fil (persistLive → shareEmitDiff)`, !!r.emis,
    `nav avancé sans émission : le miroir de l'invité resterait en arrière`);
  t(`l'évènement transporte le COUPLE nav/navSeq complet, longueurs égales`, !!r.couple);
  await page.close();
}});

/* Une seule manœuvre, une seule section : le MÊME décor — « l'hôte a donné la main » — porte
   trois mesures. Reprendre la main était impossible sans COUPER la personne (`_reclaimLead`
   existait sans porte), et le dialogue d'arrêt affirmait « votre session continue » alors que
   c'est l'écran de l'AUTRE qui est en jeu. */
await sec(`PARTAGE · couper celui qui conduit rend la main — moteur ${NOM_MOTEUR}`, async () => {
{
  const page = await br.newPage({ viewport: { width: 390, height: 844 } });
  await session(page);
  const r = await page.evaluate(async () => {
    const patchs = [];
    const vrai = window.rest;
    window.rest = async (m, u, b) => {
      if (m === 'PATCH' && /session_participants/.test(u)) { patchs.push({ u, b }); return {}; }
      return vrai(m, u, b); };
    Share.mode = 'host'; Share.role = 'scribe'; Share.status = 'active'; Share.share = 's1';
    // L'état d'après une passation : l'invité conduit, l'hôte a relâché.
    Share.participants = [{ id: 'p0', label: 'Hôte', role: 'scribe', owner: true },
                          { id: 'p1', label: 'IADE', role: 'lead', owner: false }];
    const out = {};

    // 1 — LA FEUILLE. « Donner la main » n'a plus de sens : c'est « Reprendre » qu'on doit lire.
    openShareSheet(); await new Promise(x => setTimeout(x, 300));
    const corps = document.getElementById('shareBody');
    out.reprendre = !!corps.querySelector('[data-shback="p1"]');
    out.donner = !!corps.querySelector('[data-shlead="p1"]');

    // 2 — LE DIALOGUE D'ARRÊT nomme celui qui conduit (on ANNULE : rien ne doit être arrêté).
    document.getElementById('shEnd').click(); await new Promise(x => setTimeout(x, 250));
    out.dlg = (document.getElementById('confirmMsg') || {}).textContent || '';
    document.getElementById('confirmNo').click(); await new Promise(x => setTimeout(x, 250));
    out.statutApresAnnule = Share.status;

    // 3 — REPRENDRE : un seul rôle réécrit, la personne RESTE dans la session.
    corps.querySelector('[data-shback="p1"]').click(); await new Promise(x => setTimeout(x, 300));
    out.patchsReprise = patchs.map(x => ({ pid: /participant=eq\.([^&]+)/.exec(x.u)[1], b: x.b }));
    out.roleApresReprise = Share.role;
    out.toujoursLa = (Share.participants || []).some(x => x.id === 'p1');

    // 4 — COUPER celui qui conduit rend AUSSI la main (invariant « jamais zéro lead »).
    patchs.length = 0;
    Share.role = 'scribe';
    Share.participants = [{ id: 'p0', label: 'Hôte', role: 'scribe', owner: true },
                          { id: 'p1', label: 'IADE', role: 'lead', owner: false }];
    out.ok = await Share.revoke('p1');
    out.patchs = patchs.map(x => ({ pid: /participant=eq\.([^&]+)/.exec(x.u)[1], b: x.b }));
    out.roleApres = Share.role;
    return out;
  });
  t('la rangée dit « Reprendre la main »', r.reprendre === true);
  t('… et non « Donner la main » (elle est déjà donnée)', r.donner === false);
  t('le dialogue d’arrêt NOMME celui qui conduit', /IADE/.test(r.dlg), r.dlg);
  t('… et ne prétend plus que « votre session continue »',
    !/Votre session, elle, continue/.test(r.dlg), r.dlg);
  t('… annuler n’arrête rien', r.statutApresAnnule === 'active');
  t('reprendre n’écrit QU’UN rôle', r.patchsReprise.length === 1
    && r.patchsReprise[0].pid === 'p0' && r.patchsReprise[0].b.role === 'lead',
    JSON.stringify(r.patchsReprise));
  t('… sans couper personne', r.toujoursLa === true && r.roleApresReprise === 'lead');
  t('la coupure part', r.ok === true);
  t('… et la main revient à l’hôte', r.patchs.some(x => x.pid === 'p0' && x.b.role === 'lead'),
    JSON.stringify(r.patchs));
  t('… dans cet ordre : couper, PUIS rendre', r.patchs.length === 2 && r.patchs[0].pid === 'p1');
  t('… et le client le sait immédiatement', r.roleApres === 'lead', r.roleApres);
  await page.close();
}
});

/* ── UN RECHARGEMENT NE DOIT PLUS TOUT PERDRE ────────────────────────────────────────────────
   Le cas est banal et il était terminal : un onglet mobile meurt tout seul (iOS recycle les
   onglets en arrière-plan), et l'invité perdait sa participation SANS RETOUR — rien n'était
   persisté, et son code d'appariement est consommé, donc il ne pouvait pas rejoindre.
   Le billet vit en `sessionStorage` : CET onglet, CETTE navigation. On vérifie les deux moitiés
   de l'arbitrage — il survit au rechargement (sinon il ne sert à rien) ET il ne contient aucune
   donnée clinique (sinon l'étanchéité écrite au registre serait fausse). */
await sec(`PARTAGE · un rechargement ne perd plus la session — moteur ${NOM_MOTEUR}`, async () => {
{
  const page = await br.newPage({ viewport: { width: 390, height: 844 } });
  await session(page);
  const r = await page.evaluate(async () => {
    const snapFiche = JSON.parse(JSON.stringify(state.fiche));
    Share._io.join = async () => ({ ok: true, share: 's9', secret: 'SECRET-0123456789abcd',
      me: 'p9', role: 'scribe', fiche: snapFiche, since: 0,
      expires_at: new Date(Date.now() + 3600e3).toISOString(), server_time: new Date().toISOString() });
    Share._io.pull = async (k, sh, since) => ({ ok: true, status: 'active', role: 'scribe', me: 'p9',
      events: [], seq: 0, n_events: 0, participants: [],
      fiche: since === 0 ? snapFiche : undefined,
      expires_at: new Date(Date.now() + 3600e3).toISOString(), server_time: new Date().toISOString() });

    await Share.joinByCode('K7M2P4Q9', 'IADE');
    const brut = sessionStorage.getItem('ac-share-tk') || '';
    const out = {
      billet: !!brut,
      // AUCUNE DONNÉE CLINIQUE dans le billet : il ne porte que de quoi rouvrir le tuyau. Le titre
      // de la fiche est le témoin le plus simple — s'il y est, tout le reste peut y être.
      sansClinique: brut.indexOf(state.fiche.title) < 0 && brut.indexOf('blocks') < 0,
      porteLeSecret: brut.indexOf('SECRET-0123456789abcd') >= 0,
      // Le LIEN peut mourir sans que l'écran soit quitté : le billet doit survivre à `freeze`,
      // sinon un invité coupé puis réadmis ne pourrait plus reprendre après un rechargement.
      apresFreeze: (() => { Share.freeze('ended'); return !!sessionStorage.getItem('ac-share-tk'); })(),
    };
    // `stop` = l'écran est quitté : là seulement, plus rien ne subsiste.
    Share.mode = 'guest'; Share.secret = 'SECRET-0123456789abcd';
    Share.stop();
    out.apresStop = !sessionStorage.getItem('ac-share-tk');

    // REPRISE : on repose un billet et on rejoue le chemin du rechargement.
    sessionStorage.setItem('ac-share-tk', JSON.stringify({ s: 's9', k: 'SECRET-0123456789abcd', m: 'p9', r: 'scribe' }));
    out.lu = !!Share._ticketRead();
    out.repris = await Share.resume();
    out.ficheRevenue = !!(Share.fiche && Share.fiche.title);
    out.modeInvite = Share.mode === 'guest';

    // Un serveur qui REFUSE (partage purgé, participant coupé) ne doit pas laisser traîner le jeton.
    Share.stop();
    sessionStorage.setItem('ac-share-tk', JSON.stringify({ s: 'sX', k: 'SECRET-0123456789abcd', m: 'p9', r: 'scribe' }));
    Share._io.pull = async () => ({ ok: false, err: 'refused' });
    out.reprisRefus = await Share.resume();
    out.billetNettoye = !sessionStorage.getItem('ac-share-tk');
    return out;
  });
  t('la jointure écrit un billet', r.billet === true);
  t('… qui porte le secret', r.porteLeSecret === true);
  t('… et AUCUNE donnée clinique', r.sansClinique === true);
  t('le billet survit à la mort du lien', r.apresFreeze === true);
  t('… mais pas au départ de l’écran', r.apresStop === true);
  t('après rechargement, le billet est relu', r.lu === true);
  t('… la reprise rouvre le fil', r.repris === true && r.modeInvite === true);
  t('… et la fiche revient du serveur', r.ficheRevenue === true);
  t('un refus du serveur ne laisse pas traîner le jeton', r.reprisRefus === false && r.billetNettoye === true);

  /* LE RECHARGEMENT RÉEL — `sessionStorage` survit, l'écran d'entrée ne doit PAS reparaître :
     l'invité n'a rien à saisir, son code est brûlé depuis longtemps. */
  await page.evaluate(() => sessionStorage.setItem('ac-share-tk',
    JSON.stringify({ s: 's9', k: 'SECRET-0123456789abcd', m: 'p9', r: 'scribe' })));
  /* BANC HERMÉTIQUE (v5.39.2) : après le rechargement, `Share.resume` interrogeait le VRAI
     Supabase avec un faux secret — le verdict dépendait de la latence du poste (rouge vu sous
     charge et à attentes réduites). La requête échoue désormais d'office, comme le dit le
     commentaire ci-dessous ; `resume` efface le billet sur tout échec, réseau ou refus. */
  await page.route('**/*.supabase.co/**', r => r.abort());
  await page.reload();
  await page.waitForFunction(() => !document.querySelector('.boot-load'));
  await page.waitForTimeout(800);
  await page.waitForFunction(() => !sessionStorage.getItem('ac-share-tk'), null, { timeout: 5000 }).catch(() => {});
  const ap = await page.evaluate(() => ({
    billet: !!sessionStorage.getItem('ac-share-tk'),
    entree: !document.getElementById('joinScreen').hidden,
    demarree: !!document.querySelector('main')  &&
              (document.querySelector('main').textContent || '').trim().length > 0,
  }));
  /* ICI IL N'Y A PAS DE SERVEUR : la reprise échoue, donc le billet est NETTOYÉ et l'application
     démarre normalement. C'est exactement le comportement voulu — un invité dont le partage a été
     purgé se retrouve CHEZ LUI, pas devant une erreur qu'il ne peut pas résoudre. Ce que la sonde
     prouve, c'est que le chemin de reprise ne casse pas le démarrage et ne fait pas reparaître un
     écran de saisie que l'invité ne peut pas remplir (son code est brûlé). */
  t('un rechargement ne fait PAS reparaître l’écran d’entrée', ap.entree === false);
  t('… et un serveur injoignable ne bloque pas le démarrage', ap.demarree === true);
  t('… le billet mort ne traîne pas', ap.billet === false);
  await page.close();
}
});

/* ── LE JOURNAL RÉFÉRENTIEL : LE MOT ARRIVE, LE TEXTE LIBRE NON ─────────────────────────────
   Un repère partagé ne portait AUCUN mot : `ref` n'existait que pour les compteurs, si bien qu'un
   repère posé par l'hôte s'affichait « Action 3 » chez l'invité — l'heure juste, le mot manquant.
   On vérifie les deux moitiés de la promesse, et elles se contredisent si l'on se trompe :
   le MOT doit arriver (sinon la fonctionnalité ne sert à rien), et le TEXTE LIBRE ne doit JAMAIS
   partir (sinon la règle 15 et le registre RGPD deviennent faux). */
await sec(`PARTAGE · le journal référentiel — moteur ${NOM_MOTEUR}`, async () => {
{
  const page = await br.newPage({ viewport: { width: 390, height: 844 } });
  await session(page);
  const r = await page.evaluate(async () => {
    Share.mode = 'host'; Share.role = 'lead'; Share.me = 'moi'; Share.status = 'active';
    setMyTags([{ k: 'mru', l: 'Médecin régulateur', a: ['mru', 'regul'] }]);
    // v5.6 : « Noter l'heure » a quitté le panneau — c'est une TOUCHE DU DOCK. On pose le repère
    // par le vrai geste, puis on ouvre le volet du quai pour atteindre le champ d'étiquette.
    document.getElementById('tkKey').click();
    await new Promise(x => setTimeout(x, 300));
    const dk = document.getElementById('cbTimers');
    if (dk) { dk.click(); await new Promise(x => setTimeout(x, 400)); }
    const inp = document.querySelector('.tk-panel [data-tklab]');
    inp.value = 'regul';
    inp.dispatchEvent(new Event('input', { bubbles: true }));
    await new Promise(x => setTimeout(x, 250));
    const chips = [...document.querySelectorAll('.tk-sug:not([hidden]) [data-tkpick]')];
    const out = {
      propositions: chips.map(c => c.textContent),
      cible44: chips.length > 0 && chips.every(c => c.getBoundingClientRect().height >= 43.5),
      // Une étiquette PERSONNELLE ne se résout que sur les appareils du même compte : pendant un
      // partage, le taire laisserait croire à un mot partagé.
      persoSignalee: chips.some(c => /vous seul/i.test(c.textContent)),
    };
    // AVANT de choisir : le texte tapé est LOCAL, et rien de lui ne doit entrer dans l'émission.
    const ev0 = Runtime.events[Runtime.events.length - 1];
    out.tapeLocal = ev0.label === 'regul';
    out.emisAvant = JSON.stringify(shareSnap(Runtime, false).events.slice(-1));
    out.texteNEmisPas = out.emisAvant.indexOf('regul') < 0;

    if (chips[0]) chips[0].click();
    await new Promise(x => setTimeout(x, 350));
    const ev1 = Runtime.events[Runtime.events.length - 1];
    out.refPosee = JSON.stringify(ev1.ref || null);
    out.labelEfface = ev1.label === '';
    out.affiche = (document.querySelector('.tk-panel [data-tklab]') || {}).value;

    // LE CHEMIN COMPLET : on émet, on plie, on résout — c'est ce que fait l'appareil d'en face.
    const evs = shareDiff(shareSnap(null, false), shareSnap(Runtime, false))
      .map((e, i) => ({ seq: i + 1, id: 'z' + i, actor: 'hote', ...e }));
    const plie = shareFold(evs);
    const recu = plie.events[plie.events.length - 1];
    out.motRecu = tkLabels([recu], Runtime.fiche, myTags())[0];
    out.sansVocab = tkLabels([recu], Runtime.fiche, [])[0];
    out.rienDeTape = JSON.stringify(evs).indexOf('regul') < 0;
    return out;
  });
  t('taper propose des entrées RAPPROCHÉES', r.propositions.length > 0, JSON.stringify(r).slice(0, 200));
  t('… dont l’étiquette trouvée par son ALIAS', r.propositions.some(x => /Médecin régulateur/.test(x)), r.propositions.join(' | '));
  t('… cibles ≥ 44 px', r.cible44 === true);
  t('… et le « vous seul » est dit pendant un partage', r.persoSignalee === true, r.propositions.join(' | '));
  t('avant de choisir, le texte tapé reste LOCAL', r.tapeLocal === true);
  t('… et n’entre pas dans ce qui est émis (règle 15)', r.texteNEmisPas === true, r.emisAvant);
  t('choisir pose la référence', /"type":"tag"/.test(r.refPosee), r.refPosee);
  t('… et efface le libellé manuel', r.labelEfface === true);
  t('… l’écran affiche le mot résolu', r.affiche === 'Médecin régulateur', r.affiche);
  t('LE MOT ARRIVE CHEZ L’AUTRE', r.motRecu === 'Médecin régulateur', r.motRecu);
  t('… sans jamais faire voyager le texte tapé', r.rienDeTape === true);
  /* La résolution ÉCHOUE PROPREMENT chez qui n'a pas ce vocabulaire : « Action n », jamais un mot
     inventé. C'est la garantie qui autorise à faire voyager des références plutôt que des mots. */
  t('… et retombe sur « Action n » sans le vocabulaire', /^Action /.test(r.sansVocab), r.sansVocab);
  await page.close();
}
});

/* ── LA FIN DE LA SESSION EST LA FIN DU PARTAGE ──────────────────────────────────────────────
   Signalé à l'usage : l'hôte terminait sa session et la fenêtre continuait d'annoncer « Partage
   en cours ». Le partage survivait à la session qu'il reflétait — l'invité sondait un miroir que
   plus rien n'alimentait, et le code d'appariement restait vivant jusqu'à son terme. Un partage
   sans session n'a pas d'objet. */
await sec(`PARTAGE · terminer la session coupe le partage — moteur ${NOM_MOTEUR}`, async () => {
{
  const page = await br.newPage({ viewport: { width: 390, height: 844 } });
  await session(page);
  const r = await page.evaluate(async () => {
    let patchs = 0;
    Share._io.open = async () => ({ ok: true, share: 's1', code: 'K7M2P4Q9',
      join_open_until: new Date(Date.now() + 120e3).toISOString(),
      expires_at: new Date(Date.now() + 3600e3).toISOString(), server_time: new Date().toISOString() });
    Share._io.pull = async () => ({ ok: true, status: 'active', events: [], seq: 0, n_events: 0,
      participants: [{ id: 'p0', label: 'Hôte', role: 'lead', owner: true }],
      server_time: new Date().toISOString() });
    Share._io.push = async () => ({ ok: true, server_time: new Date().toISOString() });
    const vrai = window.rest;
    window.rest = async (m, u, b, h) => {
      if (/shared_sessions/.test(u) && m === 'PATCH') { patchs++; return {}; }
      return vrai(m, u, b, h); };
    Auth.signedIn = () => true;

    await startShare(state.fiche);
    await new Promise(x => setTimeout(x, 1200));
    const avant = { mode: Share.mode, sonde: !!Share._timer };
    endSession(Runtime);
    await new Promise(x => setTimeout(x, 600));
    return { avant, mode: Share.mode, share: Share.share, sonde: !!Share._timer, patchs };
  });
  t('témoin : le partage tournait bien', r.avant.mode === 'host' && r.avant.sonde === true, JSON.stringify(r.avant));
  t('terminer la session ferme le partage', r.mode === 'off', r.mode);
  t('… n’en garde pas l’identifiant', r.share === null, String(r.share));
  t('… arrête le sondage', r.sonde === false);
  /* L'arrêt est ANNONCÉ au serveur, mais jamais ATTENDU (règle 12) : fermer sa session ne dépend
     pas du réseau. Si le PATCH échoue, la ligne expirera et sera purgée — c'est à cela que sert un
     relais transitoire. */
  t('… et l’annonce au serveur est partie', r.patchs >= 1, `${r.patchs} PATCH`);
  await page.close();
}
});

/* ── UN PARTICIPANT NE PEUT PAS INJECTER DE BALISAGE CHEZ LES AUTRES ─────────────────────────
   Deux injections d'attribut ont été REPRODUITES avant correction, et elles empruntaient les deux
   routes distinctes par lesquelles un évènement distant atteint l'écran :
    · la PEINTURE (`sharePaintLive`, en direct) — elle normalisait déjà ;
    · le PLI (`shareFold` → `buildRuntime` → rendu) — il recopiait BRUT. C'est la route de tout
      invité qui REJOINT (il reçoit l'historique depuis le début) et de tout invité qui RECHARGE.
   Une barrière sur une branche et pas sur l'autre ne protège rien. La CSP à hashs empêche
   l'exécution d'un script injecté sur un navigateur à jour, mais `style-src 'unsafe-inline'` est
   accordé : du balisage et du CSS arbitraires dans la colonne d'action d'une réanimation — masquer
   une étape, en superposer une fausse — suffisent à qualifier le défaut. On mesure donc la SORTIE
   DE BALISE, pas l'exécution : c'est la propriété, l'exécution n'est qu'une de ses conséquences. */
await sec(`PARTAGE · aucun participant n'injecte de balisage — moteur ${NOM_MOTEUR}`, async () => {
{
  const page = await br.newPage({ viewport: { width: 390, height: 844 } });
  await session(page);
  const r = await page.evaluate(async () => {
    const out = {};
    const POISON = 'x"><span id="POISON_A">!</span><b z="';
    // ── Route 1 : LE PLI (invité qui rejoint ou recharge)
    const fold = shareFold([{ seq: 1, id: 'm1', actor: 'autre', kind: 'mark',
      payload: { id: POISON, t: Date.now(), ref: null } }]);
    out.pliIdBrut = fold.events[0].id === POISON;
    const f = state.fiche, sauve = Runtime;
    Runtime = buildRuntime(f, Object.assign({ shared: true }, fold));
    Runtime.started = true; Runtime.fiche = f;
    const html = timekeeperPanel();
    Runtime = sauve;
    const box = document.createElement('div'); box.innerHTML = html;
    out.pliBalise = !!box.querySelector('#POISON_A');

    // ── Route 2 : LA NAVIGATION, en direct, sans rechargement (régime « anchored »)
    const POISON_B = '1"><span id="POISON_B">!</span><i y="';
    const navAvant = Runtime.nav.slice();
    Share.mode = 'guest'; Share.role = 'scribe'; Share.me = 'inv'; Share.status = 'active';
    Share.lastOk = Date.now(); Share.offset = 0; Share._defer = [];
    Share.onEvents([{ seq: 2, id: 'n1', actor: 'hote', kind: 'nav',
      payload: { nav: navAvant.slice(), navSeq: navAvant.map(() => POISON_B) } }]);
    await new Promise(x => setTimeout(x, 450));
    out.navBalise = !!document.getElementById('POISON_B');
    out.navSeq = JSON.stringify(Runtime.navSeq);
    out.cle = (main.querySelector('[data-ck]') || {}).dataset ? main.querySelector('[data-ck]').dataset.ck : '';

    // ── Route 3 : les clés de cochage servent d'INDEX d'objet autant que d'attribut (règle 6).
    const f2 = shareFold([{ seq: 3, id: 'c1', actor: 'x', kind: 'check', payload: { k: '__proto__' } },
                          { seq: 4, id: 'c2', actor: 'x', kind: 'check', payload: { k: 'a"><b>:x:0' } },
                          { seq: 5, id: 'c3', actor: 'x', kind: 'check', payload: { k: '9:b1:0' } }]);
    out.clesRetenues = Object.keys(f2.checked);

    // ── Route 4 : identifiants de compteur et de minuteur, eux aussi index d'objet.
    const f3 = shareFold([{ seq: 6, id: 'k1', actor: 'x', kind: 'counter', payload: { id: '__proto__', v: 2 } },
      { seq: 7, id: 'k2', actor: 'x', kind: 'timer_arm', payload: { id: 'a"><b>', running: true } }]);
    out.compteurs = Object.keys(f3.counters);
    out.minuteurs = Object.keys(f3.timers);
    return out;
  });
  t('témoin : la sonde sait voir une balise étrangère', typeof r.pliBalise === 'boolean');
  t('le PLI n’accepte pas un identifiant brut', r.pliIdBrut === false);
  t('… et n’injecte aucune balise dans le journal', r.pliBalise === false, 'balise sortie du DOM');
  t('la NAVIGATION borne ses numéros de visite', r.navSeq === JSON.stringify([1]), r.navSeq);
  t('… et n’injecte aucune balise dans la checklist', r.navBalise === false, 'balise sortie du DOM');
  t('… la clé de cochage reste bien formée', /^\d+:[A-Za-z0-9_-]+:\d+$/.test(r.cle), r.cle);
  t('une clé de cochage difforme est écartée',
    r.clesRetenues.length === 1 && r.clesRetenues[0] === '9:b1:0', JSON.stringify(r.clesRetenues));
  t('… __proto__ compris (règle 6)', r.clesRetenues.indexOf('__proto__') < 0);
  t('un identifiant de compteur passe par safeId', r.compteurs.indexOf('__proto__') < 0, JSON.stringify(r.compteurs));
  t('… de minuteur aussi', /^[A-Za-z0-9_-]+$/.test(r.minuteurs[0] || ''), JSON.stringify(r.minuteurs));
  await page.close();
}
});

/* ── LA PASSATION DE LA MAIN — EN TROIS TEMPS, ET AUCUN ÉCRAN NE CHANGE SEUL ─────────────────
   Le scribe ne conduit pas : il ne navigue pas, n'arrête pas un minuteur, ne termine pas. C'est la
   forme canonique du travail à deux (AC 120-71B §5.2.2.1) — mais sans passation, quelqu'un qui a
   BESOIN de conduire n'a aucun recours, et l'asymétrie devient une impasse.
   Trois temps (AC 61-115 « Positive Exchange of Flight Controls ») : l'un PROPOSE, l'autre PREND,
   et le changement de rôle vaut confirmation. Invariant 2 : aucun écran ne change de capacité sans
   un geste effectué SUR CET écran — un `handoff` reçu n'accorde donc rien, il AFFICHE. */
await sec(`PARTAGE · la passation de la main — moteur ${NOM_MOTEUR}`, async () => {
{
  const page = await br.newPage({ viewport: { width: 390, height: 844 } });
  await session(page);
  const r = await page.evaluate(async () => {
    Share.mode = 'guest'; Share.role = 'scribe'; Share.me = 'inv'; Share.status = 'active';
    Share.lastOk = Date.now(); Share.offset = 0; Share._q = []; Share._defer = [];
    const out = {};
    const tok = () => (document.querySelector('.seg.glb') || {}).textContent || '';
    const menu = () => { try { return moreItemsForTest ? [] : []; } catch (e) { return []; } };
    out.avantJeton = tok();
    out.avantPeutDetruire = Share.canWrite('timer_reset');
    // Comptage RELATIF : l'amorçage produit une banderole légitime (« fiches d'exemple ajoutées »),
    // émise hors session. Un total absolu ferait échouer la sonde sur du bruit de démarrage.
    const toastsAvant = document.querySelectorAll('.toast').length;

    // TEMPS 1 — l'hôte propose. Rien ne doit changer de capacité, seulement d'affichage.
    Share.onEvents([{ seq: 1, id: 'h1', actor: 'hote', kind: 'handoff', payload: { to: 'inv' } }]);
    await new Promise(x => setTimeout(x, 350));
    out.apresOffreJeton = tok();
    out.apresOffreRole = Share.role;
    out.apresOffrePeutDetruire = Share.canWrite('timer_reset');
    out.toasts = document.querySelectorAll('.toast').length - toastsAvant;
    out.modales = document.querySelectorAll('.ai-modal.on').length;

    // TEMPS 2 — le geste est SUR SON écran, et il n'accorde rien : il annonce.
    const avantQ = Share.pending();
    const pris = Share.takeLead();
    out.pris = pris;
    out.emisPrise = Share.pending() > avantQ;
    out.roleApresPrise = Share.role;   // TOUJOURS scribe : le rôle vient du serveur

    // TEMPS 3 — le serveur inscrit, et c'est la lecture suivante qui l'apprend.
    Share.role = 'lead';
    out.apresServeurJeton = tok.call ? (Share.mode !== 'off' ? shareGlobTag() : '') : '';
    out.peutDetruireEnfin = Share.canWrite('timer_reset');
    return out;
  });
  t('témoin : un scribe ne peut pas remettre à zéro', r.avantPeutDetruire === false);
  t('l’offre se dit dans le QUAI, à position constante', r.apresOffreJeton.indexOf('offert') >= 0, r.apresOffreJeton);
  t('… sans rien accorder (invariant 2)', r.apresOffreRole === 'scribe' && r.apresOffrePeutDetruire === false);
  t('… sans banderole ni fenêtre (règle 11)', r.toasts === 0 && r.modales === 0);
  t('prendre la main est un geste LOCAL', r.pris === true);
  t('… qui ANNONCE au lieu de s’accorder', r.emisPrise === true && r.roleApresPrise === 'scribe');
  t('le rôle ne vient que du serveur', r.apresServeurJeton === 'main', r.apresServeurJeton);
  t('… et alors seulement le geste destructeur s’ouvre', r.peutDetruireEnfin === true);
  await page.close();
}
});

await sec(`PARTAGE · le menu suit, le lien mort refuse — moteur ${NOM_MOTEUR}`, async () => {
{
  const page = await br.newPage({ viewport: { width: 390, height: 844 } });
  await session(page);
  const r = await page.evaluate(async () => {
    const f = fiches.find(x => /Arrêt/.test(x.title)) || fiches[0];
    Share._io.join = async () => ({ ok: true, share: 's1', secret: 'x'.repeat(24), me: 'p1',
      role: 'scribe', fiche: sharePayload(f), server_time: new Date().toISOString() });
    Share._io.pull = async () => ({ ok: true, status: 'active', events: [], seq: 0, n_events: 0,
      participants: [], server_time: new Date().toISOString() });
    Share._io.push = async () => ({ ok: true, server_time: new Date().toISOString() });
    openJoinScreen('K7M2P4Q9'); await joinGo(); await new Promise(x => setTimeout(x, 500));
    const lire = () => { openMoreMenu();
      const t = [...document.querySelectorAll('#moreMenu .mm-row')].map(b => b.textContent.trim());
      closeMoreMenu(); return t; };
    const out = { avant: lire(), toastsAvant: document.querySelectorAll('.toast').length };

    /* 1 — UNE OFFRE ARRIVE. Le menu doit gagner sa rangée SANS que la checklist soit re-rendue :
       on relève un témoin visible avant/après pour le prouver. */
    const tem = main.querySelector('[data-ck]');
    const y0 = tem ? Math.round(tem.getBoundingClientRect().top) : null;
    Share.onEvents([{ seq: 1, id: 'h1', actor: 'hote', kind: 'handoff', payload: { to: 'p1' } }]);
    await new Promise(x => setTimeout(x, 350));
    out.apres = lire();
    const tem2 = main.querySelector('[data-ck]');
    out.derive = (y0 !== null && tem2) ? Math.round(tem2.getBoundingClientRect().top) - y0 : 0;
    out.memeNoeud = tem === tem2;      // la checklist n'a PAS été reconstruite

    /* 2 — LE LIEN MORT REFUSE TOUT, ET LE DIT. Le compteur est un geste ADDITIF, donc ouvert au
       scribe tant que le lien vit : c'est exactement le cas qui passait à travers. */
    /* LE COMPTEUR VIT DANS UN PANNEAU REPLIÉ sous le seuil du rail : sans cette ouverture, la
       sonde ne trouve aucun bouton et conclut que le geste est bloqué — alors qu'elle n'a rien
       mesuré du tout. Même oubli que dans le bloc de bridage, et même remède. */
    { state.rtOpen = true; render(); await new Promise(x => setTimeout(x, 400)); }
    Share.status = 'revoked';
    // On vide la zone d'annonce : elle porte encore le message de l'offre reçue plus haut, et
    // `announce` écrit avec 30 ms de retard — lire trop tôt, c'est lire le message précédent.
    { const z = document.getElementById('srLive'); if (z) z.textContent = ''; }
    const inc = document.querySelector('[data-cninc]');
    let cA = null, cB = null;
    if (inc) { const id = inc.dataset.cninc; cA = Runtime.counters[id];
      inc.click(); await new Promise(x => setTimeout(x, 400)); cB = Runtime.counters[id]; }
    out.compteurFige = (cA === cB);
    out.annonce = (document.getElementById('srLive') || {}).textContent || '';
    out.toasts = document.querySelectorAll('.toast').length - out.toastsAvant;
    out.modales = document.querySelectorAll('.ai-modal.on').length;

    /* … mais un DÉTACHÉ garde ses gestes : il travaille sur SA session, et lui les refuser serait
       lui retirer le repli hors dispositif qu'on vient de lui donner (AC 120-64 §9.a). */
    Share.status = 'detached';
    let dA = null, dB = null;
    const inc2 = document.querySelector('[data-cninc]');
    if (inc2) { const id = inc2.dataset.cninc; dA = Runtime.counters[id];
      inc2.click(); await new Promise(x => setTimeout(x, 400)); dB = Runtime.counters[id]; }
    out.detacheTravaille = (dB > dA);
    return out;
  });
  t('témoin : « Prendre la main » n’est pas là au départ',
    !r.avant.some(x => /Prendre la main/i.test(x)), r.avant.join(' | '));
  t('une offre distante FAIT APPARAÎTRE la rangée',
    r.apres.some(x => /Prendre la main/i.test(x)), r.apres.join(' | '));
  t('… sans reconstruire la checklist', r.memeNoeud === true);
  t('… et sans rien déplacer (≤ 1 px)', Math.abs(r.derive) <= 1, `${r.derive} px`);
  t('coupé : un compteur ne bouge plus', r.compteurFige === true);
  t('… et le refus est ANNONCÉ', /retiré|transmis/i.test(r.annonce), r.annonce);
  t('… sans banderole ni fenêtre (règle 11)', r.toasts === 0 && r.modales === 0);
  t('mais un DÉTACHÉ continue de travailler', r.detacheTravaille === true);
  await page.close();
}
});

/* ── L'HÔTE COUPE : CELUI QUI CONDUIT NE GÈLE PAS ────────────────────────────────────────────
   Signalé à l'usage. L'hôte qui a DONNÉ la main garde le droit d'arrêter (propriété de la ligne,
   pas capacité de rôle) : son arrêt figeait l'écran de celui qui conduisait la checklist. On
   passe par le VRAI chemin — la bascule se décide dans `_cycle`, à la transition de statut, sur
   le rôle que le serveur vient de rapporter ; la poser à la main ne mesurerait rien. */
await sec(`PARTAGE · l'hôte coupe, le CONDUCTEUR poursuit — moteur ${NOM_MOTEUR}`, async () => {
{
  const page = await br.newPage({ viewport: { width: 390, height: 844 } });
  await session(page);
  const r = await page.evaluate(async () => {
    const f = fiches.find(x => /Arrêt/.test(x.title)) || fiches[0];
    const etat = { status: 'active', role: 'scribe' };
    Share._io.join = async () => ({ ok: true, share: 's1', secret: 'x'.repeat(24), me: 'p1',
      role: 'scribe', fiche: sharePayload(f), server_time: new Date().toISOString() });
    Share._io.pull = async () => ({ ok: true, status: etat.status, role: etat.role, events: [],
      seq: 0, n_events: 0, participants: [], server_time: new Date().toISOString() });
    Share._io.push = async () => ({ ok: true, server_time: new Date().toISOString() });
    openJoinScreen('K7M2P4Q9'); await joinGo(); await new Promise(x => setTimeout(x, 500));
    // Le compteur vit dans un panneau replié sous le seuil du rail (même remède qu'au bloc voisin).
    state.rtOpen = true; render(); await new Promise(x => setTimeout(x, 400));

    const out = {};
    const cycle = async () => { Share._kick(0); await new Promise(x => setTimeout(x, 500)); };
    const incr = async () => { const b = document.querySelector('[data-cninc]'); if (!b) return null;
      const id = b.dataset.cninc, a = Runtime.counters[id];
      b.click(); await new Promise(x => setTimeout(x, 400));
      return Runtime.counters[id] > a; };

    // 1 — le serveur promeut l'invité : il CONDUIT.
    etat.role = 'lead'; await cycle();
    out.estLead = Share.role === 'lead';

    // 2 — l'hôte arrête. Transition 'active' → 'ended', décidée dans _cycle.
    etat.status = 'ended'; await cycle();
    out.solo = Share.soloLead === true;
    out.pasFige = shareFrozen() === false;
    out.pasGrise = !document.body.classList.contains('share-dead');
    out.travaille = await incr();
    out.bandeau = (main.querySelector('.share-over') || {}).textContent || '';
    out.rejoindre = !!document.getElementById('soRejoin');
    out.quitter = !!document.getElementById('soQuit');
    out.toasts = document.querySelectorAll('.toast').length;
    out.modales = document.querySelectorAll('.ai-modal.on').length;

    // 3 — TÉMOIN : le même arrêt sur un SCRIBE gèle, comme avant.
    Share.stop(); Runtime = makeRuntime();
    openJoinScreen('K7M2P4Q9'); etat.status = 'active'; etat.role = 'scribe';
    await joinGo(); await new Promise(x => setTimeout(x, 500));
    state.rtOpen = true; render(); await new Promise(x => setTimeout(x, 400));
    etat.status = 'ended'; await cycle();
    out.scribeSolo = Share.soloLead === true;
    out.scribeFige = shareFrozen() === true;
    out.scribeTravaille = await incr();

    // 4 — TÉMOIN : COUPÉ n'est pas ARRÊTÉ, même en tenant la main (la coupure rend la main).
    Share.stop(); Runtime = makeRuntime();
    openJoinScreen('K7M2P4Q9'); etat.status = 'active'; etat.role = 'lead';
    await joinGo(); await new Promise(x => setTimeout(x, 500));
    await cycle();
    etat.status = 'revoked'; await cycle();
    out.coupeSolo = Share.soloLead === true;
    out.coupeFige = shareFrozen() === true;
    return out;
  });
  t('témoin : le serveur a bien promu l’invité', r.estLead === true);
  t('l’arrêt de l’hôte ne gèle pas le CONDUCTEUR', r.solo === true && r.pasFige === true);
  t('… son écran n’est pas mis en apparence désactivée', r.pasGrise === true);
  t('… et il continue de travailler', r.travaille === true);
  t('le bandeau DIT que l’écran reste le sien', /poursuivez la checklist/i.test(r.bandeau), r.bandeau);
  t('… sans « Rejoindre à nouveau » (il raserait la conduite en cours)', r.rejoindre === false);
  t('… mais avec une porte de sortie', r.quitter === true);
  t('… sans banderole ni fenêtre (règle 11)', r.toasts === 0 && r.modales === 0);
  t('TÉMOIN scribe : le même arrêt gèle', r.scribeSolo === false && r.scribeFige === true);
  t('… et ses gestes ne passent plus', r.scribeTravaille === false);
  t('TÉMOIN coupé : tenir la main n’exempte pas d’une coupure',
    r.coupeSolo === false && r.coupeFige === true);
  await page.close();
}
});

/* ── LE PLACARD DE L'INVITÉ, ET LES RÉPONSES QUI NE SE PERDENT PLUS ──────────────────────────
   Deux derniers signalements. (1) L'invité lisait « ■ Mode crise » — exactement ce que lit l'hôte —
   alors que sa situation est autre : il SUIT une session qu'il ne conduit pas et qui peut s'arrêter
   sans lui. (2) La règle 11 (« aucune notification flottante en session ») vise ce qui ARRIVE ;
   elle retenait aussi la RÉPONSE à un bouton qu'on venait de presser, si bien que le message
   surgissait à l'accueil, détaché de son geste. */
await sec(`PARTAGE · le placard de l'invité et les réponses directes — moteur ${NOM_MOTEUR}`, async () => {
{
  const page = await br.newPage({ viewport: { width: 820, height: 1100 } })   /* bandeau et capsule : tablette (A1634) ; le téléphone est mesuré à la fin */;
  await session(page);
  const r = await page.evaluate(async () => {
    const o = {};
    const band = document.getElementById('crisisBand');
    const tag = () => (band.querySelector('.cb-tag') || {}).textContent || '';
    const hach = el => getComputedStyle(el, '::before').opacity;
    o.hoteTag = tag(); o.hoteHachure = hach(band);
    /* v5.6 (A14) : l'énoncé du mode a quitté la pilule de droite pour le SUR-TITRE, dans la
       zone d'identité — un seul énoncé, du côté où l'œil arrive. */
    o.hoteEnTete = (document.getElementById('brandSur') || {}).textContent || '';
    o.hoteCapsule = (document.getElementById('cbTimers') || {}).textContent || '';

    // On passe en INVITÉ par le vrai chemin d'affichage : le placard suit un rendu.
    Share.mode = 'guest'; Share.role = 'scribe'; Share.me = 'inv'; Share.status = 'active';
    Share.lastOk = Date.now(); Share.offset = 0;
    /* Contrat réel v5.14.19 : chez l'invité, la fiche suivie n'a JAMAIS de dossier local —
       c'est ce couple (started, sessionId nul) qui porte le chrome, plus le mode global. */
    Runtime.sessionId = null;
    render(); await new Promise(x => setTimeout(x, 450));
    o.inviteTag = tag();
    o.inviteHachure = hach(band);
    /* LA COULEUR DE L'ÉTIQUETTE, mesurée et non supposée (v4.76.0) : `#crisisBand .cb-tag` vaut
       (1,1,0) et écrasait le bleu du placard invité, écrit en (0,2,0) — « ▪ Vous suivez » sortait
       donc en ROUGE, dans le seul registre qu'elle ne devait pas emprunter, depuis la v4.55.4.
       On compare à `--act` résolu, jamais à une chaîne en dur. */
    {const el = band.querySelector('.cb-tag');
     const attendu = getComputedStyle(document.documentElement).getPropertyValue('--act').trim();
     const bidon = document.createElement('span'); bidon.style.color = attendu;
     document.body.appendChild(bidon);
     o.inviteCouleur = getComputedStyle(el).color;
     o.inviteCouleurAttendue = getComputedStyle(bidon).color;
     bidon.remove();}
    o.inviteEnTete = (document.getElementById('brandSur') || {}).textContent || '';
    o.hauteurBandeau = Math.round(band.getBoundingClientRect().height);

    /* L'EXERCICE GARDE LA PRIORITÉ : « ceci est une répétition » prime sur « vous suivez ». Le
       premier protège d'une méprise clinique ; le second est une information de rôle, que le quai
       porte en permanence de toute façon. */
    Runtime.exercise = true; Runtime.ficheId = state.fiche.id;
    render(); await new Promise(x => setTimeout(x, 400));
    o.exoGagne = tag();
    Runtime.exercise = false; render(); await new Promise(x => setTimeout(x, 350));
    o.hauteurInvite = Math.round(band.getBoundingClientRect().height);

    // (2) Une réponse DIRECTE s'affiche pendant un soin ; une nouvelle de fond reste retenue.
    document.querySelectorAll('.toast').forEach(t => t.remove());
    o.enCrise = document.body.classList.contains('crisis-live');
    toast('nouvelle de fond', 3000);
    await new Promise(x => setTimeout(x, 200));
    o.fondAffiche = document.querySelectorAll('.toast').length;
    toast('réponse à votre geste', 3000, true);
    await new Promise(x => setTimeout(x, 200));
    o.directAffiche = document.querySelectorAll('.toast').length;
    return o;
  });
  /* v4.70.1 — LE TÉMOIN A CHANGÉ DE PROPRIÉTÉ, PAS DE SUJET. Il lisait « l'hôte affiche
     "Mode crise" » ; la barre et le bandeau disaient alors la même chose deux fois. Ce qu'il
     vérifie maintenant est l'invariant réel : en crise ORDINAIRE le bandeau n'annonce AUCUNE
     exception (étiquette vide, pas de hachure) et le mode est dit UNE fois, par la barre. */
  t('témoin : l’hôte n’annonce aucune exception (bandeau nu, sans hachure)',
    r.hoteTag === '' && r.hoteHachure === '0', `«${r.hoteTag}» / ${r.hoteHachure}`);
  /* A920 (témoin réécrit — planche 15) : « SESSION » se lisait deux fois, au sur-titre (A519) et à la capsule. Le
     mode est toujours dit UNE fois — désormais par la capsule (« ● Session »), le sur-titre ne le redit plus. */
  t('… et le mode est dit UNE fois, par la capsule (« ● Session », A920 — plus au sur-titre)', /Session/.test(r.hoteCapsule)
    && !/Session/i.test(r.hoteEnTete) && !/Session/i.test(r.hoteTag), `${r.hoteEnTete} / ${r.hoteCapsule} / «${r.hoteTag}»`);
  t('l’invité lit « Vous suivez »', /Vous suivez/.test(r.inviteTag), r.inviteTag);
  t('… et son étiquette est BLEUE, pas rouge', r.inviteCouleur===r.inviteCouleurAttendue,
    `${r.inviteCouleur} au lieu de ${r.inviteCouleurAttendue}`);
  t('… le bandeau est hachuré', r.inviteHachure === '1', r.inviteHachure);
  t('… et le sur-titre le dit aussi', /Vous suivez/.test(r.inviteEnTete), r.inviteEnTete);
  t('… à COÛT NUL en hauteur', r.hauteurInvite === r.hauteurBandeau,
    `${r.hauteurBandeau} → ${r.hauteurInvite} px`);
  t('l’exercice garde la priorité sur le placard d’invité', /Exercice/.test(r.exoGagne), r.exoGagne);
  t('témoin : une session de crise est bien à l’écran', r.enCrise === true);
  t('une nouvelle de fond reste RETENUE (règle 11)', r.fondAffiche === 0, `${r.fondAffiche} banderole(s)`);
  t('… mais une réponse à un geste S’AFFICHE', r.directAffiche === 1, `${r.directAffiche} banderole(s)`);

  /* LE COÛT DU PLACARD SE MESURE À 320 px, PAS AILLEURS (v4.70.1). Depuis que la crise ORDINAIRE
     n'affiche plus d'étiquette, le placard de l'invité est le seul objet de sa rangée — il peut
     donc, sur un titre long, pousser le titre à la ligne. La largeur où cela compterait est celle
     où `#crisisCtrl` n'a que 2,1 px de marge : à 320 px le titre occupe DÉJÀ deux lignes dans les
     deux cas, le coût y est donc nul. Au-dessus, la place existe verticalement — et l'entrée en
     mode invité n'est jamais une transition SUR PLACE (on arrive par l'écran d'entrée ; un lien
     coupé passe par `freeze`, qui garde `mode === 'guest'`). */
  await page.setViewportSize({ width: 320, height: 844 });
  /* ⚠ TÉMOIN REMIS SUR SON SUJET (v5.0.0). Il comparait la hauteur du bandeau chez l'HÔTE et
     chez l'INVITÉ — or depuis que le bandeau ne subsiste QUE pour les modes d'exception, l'hôte
     n'en a plus du tout : le contrôle mesurait alors l'EXISTENCE du bandeau, pas le coût du
     PLACARD, et il aurait rougi pour la mauvaise raison. Ce que la doctrine affirme est que
     l'étiquette « ▪ Vous suivez » et sa hachure n'ajoutent AUCUNE hauteur au bandeau qui les
     porte : on compare donc le bandeau de l'invité AVEC et SANS son étiquette, à 320 px, où le
     titre occupe déjà deux lignes. C'est la même affirmation, mesurée sur le bon objet. */
  const cout = await page.evaluate(async () => {
    /* A1634 : au téléphone, le placard est au sur-titre (« Vous suivez ») — même promesse, mesurée sur l'en-tête. */
    const hd = document.querySelector('header.bar'), sur = document.getElementById('brandSur');
    const H = () => Math.round(hd.getBoundingClientRect().height * 10) / 10;
    Share.mode = 'guest'; Share.role = 'scribe'; Share.me = 'i'; Share.status = 'active';
    Runtime.sessionId = null;    // contrat réel v5.14.19 : fiche suivie = sans dossier local
    Share.lastOk = Date.now(); Share.offset = 0; window.scrollTo(0, 0);
    render(); await new Promise(x => setTimeout(x, 350));
    const avec = H(), txt = sur.hidden ? '' : sur.textContent.trim(), bandeau = document.getElementById('crisisBand').getBoundingClientRect().height;
    const vu = /Vous suivez/.test(txt) && sur.getBoundingClientRect().height > 0;
    sur.hidden = true; await new Promise(x => setTimeout(x, 250));
    const sans = H(); sur.hidden = false;
    return { avec, sans, vu, txt, bandeau, pan: panOn() };
  });
  t('témoin : au téléphone, l’invité lit « Vous suivez » sous le titre, une seule fois', cout.pan && cout.vu === true && cout.bandeau === 0,
    JSON.stringify(cout));
  t('le placard ne coûte RIEN à 320 px, la largeur qui compte',
    cout.avec === cout.sans, `${cout.sans} → ${cout.avec} px`);
  await page.close();
}
});

/* LE MENU ⋯ SOUS UN PLACARD (v4.55.5, signalé à l'usage). Le placard levait TOUS les enfants
   directs de l'en-tête en `position:relative` pour les faire passer au-dessus de sa hachure — or
   `.more-menu` est un enfant direct, et il se positionne LUI-MÊME. La règle valait (0,2,1) contre
   (0,1,0) : le menu retombait dans le flux de la barre et s'y ouvrait au lieu de flotter dessous.
   ON MESURE LA POSITION CALCULÉE ET LA GÉOMÉTRIE, PAS LA PRÉSENCE D'UNE CLASSE : c'est le fait de
   flotter qui est en cause, pas l'intention de le faire flotter. Et on mesure la hachure par son
   IMAGE DE FOND, jamais par l'opacité seule — sur un en-tête SANS placard le pseudo-élément n'a
   pas de `content`, et `getComputedStyle` rend alors l'opacité par défaut 1 : un témoin fondé sur
   l'opacité serait vert des deux côtés et ne prouverait rien. */
await sec(`PARTAGE · le menu ⋯ reste flottant sous un placard — moteur ${NOM_MOTEUR}`, async () => {
{
  /* A361 : sous 780 px le menu ⋯ est une FEUILLE fixée sur <body> — le placard ne peut plus
     l'atteindre ; le menu ANCRÉ, seul exposé à la règle, se mesure à 1000 px. La feuille se
     vérifie ensuite à 390 : fixée, hors de l'en-tête, sans rallonger la barre. */
  const page = await br.newPage({ viewport: { width: 1000, height: 844 } });
  await session(page);
  const mesure = await page.evaluate(async () => {
    const out = {};
    const h = document.querySelector('header.bar');
    const lire = async (placard) => {
      h.classList.remove('exo', 'inv', 'ttl-on');
      if (placard) h.classList.add(placard, 'ttl-on');
      await new Promise(x => setTimeout(x, 400));
      openMoreMenu(); await new Promise(x => setTimeout(x, 250));
      const m = document.getElementById('moreMenu');
      const mr = m.getBoundingClientRect(), hr = h.getBoundingClientRect();
      const av = getComputedStyle(h, '::before');
      const r = { pos: getComputedStyle(m).position,
        sousEnTete: +(mr.top - hr.bottom).toFixed(1),
        // hachure RÉELLE : un dégradé peint, pas une opacité par défaut
        hachure: /gradient/.test(av.backgroundImage) && av.opacity === '1',
        // le menu ne doit pas gonfler la barre : dans le flux, il l'aurait rallongée
        hauteurEnTete: +hr.height.toFixed(1) };
      closeMoreMenu(); await new Promise(x => setTimeout(x, 150));
      return r; };
    out.nu = await lire(null);
    out.exo = await lire('exo');
    out.inv = await lire('inv');
    return out;
  });
  await page.setViewportSize({ width: 390, height: 844 });
  await new Promise(x => setTimeout(x, 400));
  const feuille = await page.evaluate(async () => {
    const h = document.querySelector('header.bar');
    h.classList.add('exo', 'ttl-on'); await new Promise(x => setTimeout(x, 300));
    const h0 = h.getBoundingClientRect().height;
    openMoreMenu(); await new Promise(x => setTimeout(x, 250));
    const m = document.getElementById('moreMenu');
    // v6.48 : la feuille entre par un glissé (mouvement d'entrée, A1343) — sous charge (CI), 250 ms ne le finissent pas
    // toujours (−1,3 px mesurés) : on attend la fin RÉELLE de ses animations avant de lire sa place.
    await Promise.all(m.getAnimations({ subtree: true }).map(a => a.finished.catch(() => {})));
    const r = { pos: getComputedStyle(m).position, surBody: m.parentNode === document.body,
      bas: +(window.innerHeight - m.getBoundingClientRect().bottom).toFixed(1),
      barre: +(h.getBoundingClientRect().height - h0).toFixed(1) };
    closeMoreMenu(); h.classList.remove('exo', 'ttl-on'); return r; });
  t('390 px : le menu ⋯ est une feuille fixée sur <body>, au bas de l’écran',
    feuille.pos === 'fixed' && feuille.surBody && Math.abs(feuille.bas) <= 1, JSON.stringify(feuille));
  t('390 px : … sans rallonger la barre', Math.abs(feuille.barre) <= 1, `${feuille.barre} px`);
  const { nu, exo, inv } = mesure;
  t('témoin : sans placard, le menu flotte sous l’en-tête',
    nu.pos === 'absolute' && nu.sousEnTete > 0, `${nu.pos} / +${nu.sousEnTete} px`);
  t('témoin : sans placard, aucune hachure n’est peinte', nu.hachure === false);
  for (const [nom, m] of [['exercice', exo], ['invité', inv]]) {
    t(`placard ${nom} : la hachure est bien peinte`, m.hachure === true);
    t(`placard ${nom} : le menu ⋯ reste hors du flux`, m.pos === 'absolute', m.pos);
    t(`placard ${nom} : … et s’ouvre SOUS l’en-tête`, m.sousEnTete > 0, `${m.sousEnTete} px`);
    t(`placard ${nom} : … sans rallonger la barre`,
      Math.abs(m.hauteurEnTete - nu.hauteurEnTete) <= 1,
      `${nu.hauteurEnTete} → ${m.hauteurEnTete} px`);
  }
  await page.close();
}
});

/* « AVANCÉ PAR … » NE SUIT PLUS CELUI QUI AVANCE (v4.55.5, signalé à l'usage). La mention était un
   drapeau global qu'un SEUL site effaçait (`cxEnter`) : posée une fois — typiquement par le
   backlog rattrapé à la jointure, où toutes les navigations de l'hôte défilent d'un coup — elle
   suivait ensuite l'invité de carte en carte et attribuait à « Hôte » les blocs qu'il venait
   lui-même d'avancer. Elle est désormais AMARRÉE au numéro de visite créé par l'avance distante.
   LE CONTRÔLE CONSTRUIT LE CAS : une avance distante, PUIS une avance locale — le défaut ne se
   voit qu'à la seconde, et un contrôle qui s'arrêterait à la première serait vert avec le défaut
   en place. */
await sec(`PARTAGE · l'attribution ne survit pas à un geste local — moteur ${NOM_MOTEUR}`, async () => {
{
  const page = await br.newPage({ viewport: { width: 390, height: 844 } });
  await session(page);
  const r = await page.evaluate(async () => {
    const o = {};
    Share._io.push = async () => ({ ok: true, server_time: new Date().toISOString() });
    Share.mode = 'guest'; Share.role = 'lead'; Share.me = 'pInv'; Share.status = 'active';
    Runtime.sessionId = null;   // v5.33.2 : la session d'un invité n'a pas de dossier local (openSharedFiche)
    Share.lastOk = Date.now(); Share.offset = 0;
    // La liste telle que le serveur la renvoie : l'hôte y porte « Hôte » (schema.sql).
    Share.participants = [{ id: 'pHote', label: 'Hôte', role: 'lead', owner: true },
                          { id: 'pInv', label: 'Infirmier', role: 'scribe', owner: false }];
    const f = Runtime.fiche;
    const suite = id => { const b = f.blocks.find(x => x.id === id); return (b && b.next) || null; };
    const mention = () => (document.querySelector('.ov-by') || {}).textContent || '';

    const b1 = suite(state.nav[state.nav.length - 1]) || f.blocks[1].id;
    Share.onEvents([{ seq: 1, id: 'n1', actor: 'pHote', kind: 'nav',
      payload: { nav: [...state.nav, b1], navSeq: [...state.navSeq, (Math.max(...state.navSeq) || 0) + 1] } }]);
    await new Promise(x => setTimeout(x, 600));
    o.distante = mention();

    /* … puis L'INVITÉ avance LUI-MÊME. C'est ici que le défaut vivait, et il faut donc que
       l'avance ait VRAIMENT lieu : `next` est nul sur le dernier bloc de la fiche d'exemple, et
       s'y fier laissait les deux contrôles suivants mesurer du vide en restant verts. On prend
       n'importe quel bloc DIFFÉRENT du bloc courant — c'est un passage valide dans un journal
       append-only, et c'est le cas qu'on veut construire. */
    const b2 = suite(b1) || (f.blocks.find(x => x && x.id !== b1) || {}).id;
    o.cible = !!b2 && b2 !== b1;
    if (o.cible) {
      state.nav.push(b2); state.navSeq.push(++Runtime.seq); state.navPos = state.nav.length - 1;
      renderOvOnly(); await new Promise(x => setTimeout(x, 350));
      o.locale = mention(); }

    // Puis l'hôte avance ENCORE : la mention doit revenir — sinon on aurait « corrigé » en la
    // tuant définitivement, ce qui vaudrait aussi peu que de la laisser traîner.
    const b3 = (f.blocks.find(x => x && x.id !== b2) || {}).id;
    Share.onEvents([{ seq: 2, id: 'n2', actor: 'pHote', kind: 'nav',
      payload: { nav: [...state.nav, b3], navSeq: [...state.navSeq, ++Runtime.seq] } }]);
    await new Promise(x => setTimeout(x, 600));
    o.retour = mention();
    return o;
  });
  t('une avance DISTANTE nomme son auteur', /avancé par Hôte/.test(r.distante), r.distante || '(aucune)');
  t('témoin : la fiche a bien un bloc suivant', r.cible === true);
  t('… et la mention DISPARAÎT dès que j’avance moi-même',
    r.locale === '', r.locale || '(aucune)');
  t('… mais elle REVIENT si l’autre avance de nouveau',
    /avancé par Hôte/.test(r.retour), r.retour || '(aucune)');
  await page.close();
}
});

/* ══ v5.6 — UN LOT N'EST JAMAIS PERDU, MÊME QUAND L'HÔTE REGARDE AILLEURS ═══════════════════
   Signalé à l'usage : « en session partagée, les blocs des étapes disparaissent par moments chez
   l'hôte et ne réapparaissent pas ». La cause était un ABANDON, et la perte était DÉFINITIVE :
   `onEvents` sortait sans rien appliquer dès que la vue n'était pas `read`, alors que le curseur
   est avancé par l'appelant AVANT cet appel — le lot ne serait donc jamais relu. Il suffisait que
   l'hôte revienne à la bibliothèque, ouvre un éditeur ou consulte une autre aide pendant que le
   collègue avance pour que ces gestes soient perdus pour toujours, et l'écran, à son retour,
   montrait un parcours amputé que plus rien ne réparait.
   L'ÉTAT S'APPLIQUE TOUJOURS ; SEULE LA PEINTURE DÉPEND DE LA VUE. Le commentaire d'origine disait
   « le pli suffit » : c'est vrai chez l'INVITÉ, dont l'état EST le pli ; chez l'hôte la session
   locale fait autorité et rien ne la rattrape. */
await sec('v5.6 · un lot distant n\'est jamais perdu', async () => {
{
  const page = await br.newPage({ viewport: { width: 390, height: 844 }, hasTouch: true });
  page.on('pageerror', e => { ko++; console.log('  ✗ ERREUR PAGE : ' + e.message); });
  await page.goto(`http://localhost:${port}/index.html`);
  await page.waitForFunction(() => !document.querySelector('.boot-load'));
  await amorce(page);
  const r = await page.evaluate(async () => {
    const w = m => new Promise(x => setTimeout(x, m));
    const f = fiches.find(x => /Arrêt cardiaque/.test(x.title));
    openRead(f.id); await w(450);
    document.getElementById('sessStart').click(); await w(500);
    const dep = { nav: state.nav.length, cartes: main.querySelectorAll('.ov-block').length };
    /* L'hôte quitte la fiche — c'est le cas signalé, et le seul où le défaut se produisait. */
    document.getElementById('hdrBack').click(); await w(650);
    const horsEcran = state.view;
    /* Le collègue avance DEUX fois pendant ce temps. */
    let s = 900;
    Share.onEvents([{ seq: s++, id: 'z1', actor: 'autre', kind: 'nav',
      payload: { nav: [Runtime.nav[0], f.blocks[1].id],
                 navSeq: [Runtime.navSeq[0], (Runtime.seq || 1) + 1] } }]);
    await w(200);
    Share.onEvents([{ seq: s++, id: 'z2', actor: 'autre', kind: 'nav',
      payload: { nav: [Runtime.nav[0], f.blocks[1].id, f.blocks[2].id],
                 navSeq: [...Runtime.navSeq, (Runtime.seq || 1) + 1] } }]);
    await w(300);
    const applique = Runtime.nav.length;
    const resteAilleurs = state.view;      // aucun rendu ne doit nous ramener sur la fiche
    openRead(f.id); await w(800);
    return { dep, horsEcran, applique, resteAilleurs,
             retour: { nav: state.nav.length, cartes: main.querySelectorAll('.ov-block').length } };
  });

  t('témoin : la session est démarrée et l\'hôte quitte bien la fiche',
    r.dep.nav === 1 && r.horsEcran !== 'read', JSON.stringify(r));
  t('les avances distantes sont APPLIQUÉES même hors écran',
    r.applique === 3, `${r.applique} bloc(s) dans Runtime.nav`);
  /* La contrepartie, et c'est elle qui rend l'application hors écran admissible : on n'arrache
     personne à la page qu'il regarde. */
  t('… sans ramener l\'hôte sur la fiche', r.resteAilleurs !== 'read', r.resteAilleurs);
  t('… et le parcours est COMPLET au retour', r.retour.nav === 3 && r.retour.cartes >= 1,
    JSON.stringify(r.retour));
  await page.close();
}
});


/* ═══ v5.14.9 — BASCULE EN LIGNE ⇄ EN DIRECT SANS RE-SCAN (E2E, signalé : « tous les
   participants sont déconnectés » ; « inversement non plus »').
   Deux PAGES réelles (hôte, invité) dans le même contexte, un relais en mémoire (slHub +
   BroadcastChannel) qui joue Supabase, et de VRAIS RTCPeerConnection entre les deux pages :
   le secours chaud s'apparie en silence, puis le tap « En direct » emporte l'invité SANS QR,
   puis « En ligne » le ramène SANS re-saisie (billet « gc » par le canal). Le flux COMPLET —
   aucune brique applicative simulée ; seul le transport serveur est remplacé, comme partout
   dans ce harnais. */
/* ═══ BANC RELAIS À DEUX PAGES (v5.24.2, A329) — UNE fabrique pour QUATRE sections ═══
   La section E2E des bascules pesait 167 à 208 s à elle seule (tout le reste du harnais : 50 s) :
   découper en tranches ne servait à rien tant qu'elle restait UNE section. Le banc — relais
   BroadcastChannel, hôte en ligne, invité entré, secours chaud formé — se dresse en ~8 s ; chaque
   section le dresse pour elle et se joue donc en parallèle des autres. Le harnais fixe aussi la
   montre d'offre de l'invité à 3 s (`__acKickMs`, 30 s en production) : une offre perdue pendant une
   bascule coûtait 30 s d'attente, mesuré. */
async function bancRelais() {
  /* Chromium HEADLESS masque les IP locales derrière des noms mDNS mais ne fait tourner AUCUN
     répondeur mDNS : les candidats sont irrésolubles entre deux pages et ICE échoue à coup sûr —
     un artefact du banc, pas de l'application (Safari/Chrome de production embarquent Bonjour).
     On lève l'obfuscation ICI SEULEMENT ; WebKit ne la pratique pas. */
  const brE = NOM_MOTEUR === 'chromium'
    ? await moteur().launch({ args: ['--disable-features=WebRtcHideLocalIpsWithMdns'] })
    : br;
  const ctx = await brE.newContext({ viewport: { width: 390, height: 844 } });
  const H = await ctx.newPage();
  await session(H);
  const G = await ctx.newPage();
  await G.goto(`http://localhost:${port}/index.html`);
  /* PAS `amorce()` ici : les deux pages PARTAGENT le contexte (BroadcastChannel l'exige), donc
     le stockage amorcé par l'hôte — l'écran de bienvenue n'existe plus pour la seconde page.
     L'invité n'a besoin que d'une app démarrée. */
  await G.waitForFunction(() => typeof Share === 'object' && typeof openSharedFiche === 'function',
    null, { timeout: 15000 });
  await G.evaluate(() => { window.__acNetOk = true; window.__acProbeMs = 400; window.__acKickMs = 3000; });

  // Le relais : un hub en mémoire dans la page HÔTE + un guichet BroadcastChannel pour l'invité.
  await H.evaluate(() => {
    window.__cloudEnded = 0; window.__acProbeMs = 400;
    const hub = slHub({ now: () => Date.now(), uid: (() => { let n = 0; return () => 'r' + (++n); })(),
      secret: (() => { let n = 0; return () => 'sec' + (++n); })(),
      shareId: 'bus1', fiche: null, guestRole: 'scribe', hostLabel: 'Hôte' });
    const io = {
      open: async (id, sid, fid, snap) => { window.__opens = (window.__opens || 0) + 1; hub.st.fiche = snap; return { ok: true, share: 'bus1', code: 'AAAA2222',
        join_open_until: new Date(Date.now() + 120e3).toISOString(),
        expires_at: new Date(Date.now() + 3600e3).toISOString(), server_time: new Date().toISOString() }; },
      admit: async () => ({ ok: true, code: 'BBBB3333',
        join_open_until: new Date(Date.now() + 120e3).toISOString(), server_time: new Date().toISOString() }),
      join: async (code, label) => hub.join(label),
      pull: async (s, sh, since) => hub.pull(hub.hostSecret(), since),
      push: async (s, sh, ev) => hub.push(hub.hostSecret(), ev),
      revoke: async (sh, pid) => hub.revoke(pid),
      setRole: async (sh, pid, role) => hub.setRole(pid, role),
      /* `end` compte au lieu d'agir : en production il vise l'ANCIEN identifiant de partage,
         sans effet sur le nouveau — un hub unique ne sait pas jouer cette distinction. */
      end: async () => { window.__cloudEnded++; return { ok: true }; } };
    Share._io = io; Share._ioRest = io; Auth.signedIn = () => true;
    const bc = new BroadcastChannel('acbus');
    bc.onmessage = async ev => { const m = ev.data || {}; if (!m.q) return; let r = null;
      try {
        if (m.v === 'join') r = hub.join(m.p.label);
        else if (m.v === 'pull') r = await hub.pull(m.p.secret, m.p.since);
        /* __noPush : simule le réseau qui MEURT à l'écriture (le pull respire encore) — c'est
           la fenêtre exacte où une file non transmise existe au moment d'une bascule. */
        else if (m.v === 'push') r = window.__noPush ? null : hub.push(m.p.secret, m.p.events);
      } catch (e) {}
      bc.postMessage({ i: m.i, r }); };
    window.__bc = bc;
    // Sauvegardes que chaque section restaure après une panne simulée (le banc est autonome).
    window.__bcSain = bc.onmessage; window.__ioSain = io;
    confirmDlg = async () => true;
  });
  await G.evaluate(() => {
    const bc = new BroadcastChannel('acbus'); let n = 0; const pend = {};
    bc.onmessage = ev => { const m = ev.data || {}; if (m.q || !pend[m.i]) return;
      const w = pend[m.i]; delete pend[m.i]; w(m.r); };
    const call = (v, p) => new Promise(res => { const i = ++n; pend[i] = res;
      bc.postMessage({ q: 1, i, v, p });
      setTimeout(() => { if (pend[i]) { delete pend[i]; res(null); } }, 4000); });
    const io = { open: async () => null, admit: async () => null,
      join: (code, label) => call('join', { label }),
      pull: (s, sh, since) => call('pull', { secret: s, since }),
      push: (s, sh, ev) => call('push', { secret: s, events: ev }),
      revoke: async () => null, setRole: async () => null, end: async () => null };
    Share._io = io; Share._ioRest = io; Auth.signedIn = () => true;
    confirmDlg = async () => true;
  });

  await H.evaluate(async () => { await startShare(Runtime.fiche); });
  const j = await G.evaluate(async () => {
    const r = await Share.joinByCode('AAAA2222', 'IADE').catch(e => ({ ok: false, err: String(e) }));
    if (r && r.ok) openSharedFiche();
    return r; });

  /* Le secours chaud doit s'apparier TOUT SEUL — offre `sig` de l'invité, réponse de l'hôte,
     ICE réel entre les deux pages. */
  const pretH = await H.waitForFunction(() =>
    slSb.dcs.some(d => d.dc && d.dc.readyState === 'open'), null, { timeout: 30000 })
    .then(() => true).catch(() => false);
  const pretG = pretH && await G.waitForFunction(() => !!slSb.dc, null, { timeout: 10000 })
    .then(() => true).catch(() => false);
  return { brE, ctx, H, G, j, pretH, pretG,
    close: async () => { await ctx.close(); if (brE !== br) await brE.close(); } };
}
await sec('v5.14.9 · bascule en ligne⇄direct : les canaux dormants portent les deux sens', async () => {
  const { H, G, j, pretH, pretG, close } = await bancRelais();
  const ko0 = ko;   // diagnostic du lien si la section rougit (diagLien)
  t('l\'invité rejoint le relais', !!(j && j.ok), JSON.stringify(j));
  t('le canal dormant s\'apparie en silence (vrais RTCPeerConnection)', pretH && pretG,
    'hôte:' + pretH + ' invité:' + pretG);
  /* A328 : « par l'écran » forcé PAR-DESSUS le partage en ligne, puis « En ligne » : le MÊME partage
     continue (jamais fermé et rouvert), les participants restent. */
  const encore = await H.evaluate(async () => { const avant = Share.share, n = (Share.participants || []).filter(p => !p.owner).length;
    slModeApply('optic'); await new Promise(x => setTimeout(x, 200)); const opt = slSb.optic && !!document.querySelector('#slShow');
    await slModeApply('cloud'); await new Promise(x => setTimeout(x, 300));
    return { opt, meme: Share.share === avant, optic: slSb.optic, n2: (Share.participants || []).filter(p => !p.owner).length === n }; });
  t('« par l\'écran » forcé puis « En ligne » : le MÊME partage continue, participants intacts (A328)', encore.opt && encore.meme && !encore.optic && encore.n2, JSON.stringify(encore));
  const dot = await H.evaluate(() => { slModeSheet();
    const b = document.querySelector('#shareBody .sl-opt[data-shmode="direct"] .sl-os');
    return b ? b.textContent.trim() : null; });
  t('la feuille « Mode » dit que le canal direct est prêt (A327)', dot === 'prêt', String(dot));
  const saidHG = [await H.evaluate(() => slSb.said), await G.evaluate(() => slSb.said)];
  t('« Secours prêt » est dit une fois, des deux côtés (A318)', saidHG[0] === true && saidHG[1] === true, JSON.stringify(saidHG));

  /* LA FILE VOYAGE (v5.14.22) : un évènement encore EN FILE chez l'invité au moment de la
     bascule doit atteindre le journal de l'hôte APRÈS — c'était le « mes modifications entre
     la dernière synchro et le switch ne sont pas enregistrées ». */
  await H.evaluate(() => { window.__noPush = true; });
  await G.evaluate(() => { Share._q.push({ event_id: 'carry1', kind: 'mark',
    payload: { id: 'carry1', t: Date.now(), ref: null }, ts: new Date().toISOString() }); });
  /* Le TAP « En direct » : l'hôte bascule, l'invité SUIT — personne ne scanne. */
  await H.click('#shareBody .sl-opt[data-shmode="direct"]');
  const basH = await H.waitForFunction(() => Share.share === 'local' && SL && SL.live === true,
    null, { timeout: 20000 }).then(() => true).catch(() => false);
  const basG = basH && await G.waitForFunction(() =>
    Share._io !== Share._ioRest && Share.status === 'active' && Share.share && Share.share !== 'bus1',
    null, { timeout: 20000 }).then(() => true).catch(() => false);
  const endTot = await H.evaluate(() => window.__cloudEnded);
  t('« En direct » : l\'hôte bascule sur le hub local', basH, '');
  // A318 : le mot de transition tient 8 s au quai ; A317 : puis « ● Partagé » quel que soit le canal.
  const motD = await H.evaluate(() => { updateRtStrip(Date.now()); const e = document.querySelector('.seg-sess'); return e ? e.textContent.trim() : null; });
  t('le quai dit « ● Passe en direct » pendant la transition (A318)', /^Passe en direct/.test(motD || ''), String(motD));
  const lblD = await H.evaluate(() => { slSb.say = null; render(); const e = document.querySelector('.seg-sess'); return e ? e.textContent.trim() : null; });
  t('le quai dit « ● Partagé » en direct (A317)', /^Partagé/.test(lblD || ''), String(lblD));
  t('… et l\'invité SUIT par son canal dormant, sans QR', basG, '');
  t('le partage cloud n\'est terminé qu\'en DIFFÉRÉ (le « go » a le temps de partir)',
    endTot === 0, 'end=' + endTot);
  const titreG = await G.evaluate(() => (Runtime && Runtime.fiche && Runtime.fiche.title) || null);
  const titreH = await H.evaluate(() => (Runtime && Runtime.fiche && Runtime.fiche.title) || null);
  t('l\'état complet a voyagé par le canal (même fiche des deux côtés)',
    !!titreG && titreG === titreH, titreG + ' vs ' + titreH);
  const porte = basG && await H.waitForFunction(() =>
    SL && SL.hub && SL.hub.st.events.some(e => e.id === 'carry1'), null, { timeout: 15000 })
    .then(() => true).catch(() => false);
  t('la FILE de l\'invité a voyagé : le non-transmis d\'avant la bascule atteint l\'hôte',
    porte === true, '');
  await H.evaluate(() => { window.__noPush = false; });   // le réseau d'écriture revit

  /* Le TAP « En ligne » : billet « gc » par le canal, personne ne ressaisit de code. */
  await H.evaluate(() => { slModeSheet(); });
  await H.click('#shareBody .sl-opt[data-shmode="cloud"]');
  const revH = await H.waitForFunction(() => Share.share === 'bus1' && Share.mode === 'host' && !SL,
    null, { timeout: 40000 }).then(() => true).catch(() => false);
  const revG = revH && await G.waitForFunction(() =>
    Share._io === Share._ioRest && Share.share === 'bus1' && Share.status === 'active',
    null, { timeout: 20000 }).then(() => true).catch(() => false);
  t('« En ligne » : l\'hôte repasse par le serveur', revH, '');
  /* Le mot est posé par l'hôte APRÈS l'entrée du dernier invité (fin de `slGoCloud`) et ne tient que 8 s : on attend
     qu'il soit posé avant de le lire — lu à l'instant où l'invité se dit rentré, le témoin dépendait de l'ordre de
     deux sondages (rouge sous charge, code inchangé). */
  await H.waitForFunction(() => slSb.say && /Repasse en ligne/.test(slSb.say.txt), null, { timeout: 10000 }).catch(() => {});
  const motC = await H.evaluate(() => { updateRtStrip(Date.now()); const e = document.querySelector('.seg-sess'); return e ? e.textContent.trim() : null; });
  t('… « ● Repasse en ligne » pendant le retour (A318)', /^Repasse en ligne/.test(motC || ''), String(motC));
  const lblC = await H.evaluate(() => { slSb.say = null; render(); const e = document.querySelector('.seg-sess'); return e ? e.textContent.trim() : null; });
  t('… et le quai dit toujours « ● Partagé » (A317)', /^Partagé/.test(lblC || ''), String(lblC));
  t('… et l\'invité le rejoint avec le billet « gc », sans re-saisie', revG, '');

  /* PHASE 3 — LA PANNE BRUTALE (la question de terrain : « si perte de réseau brutale, le
     canal direct sera-t-il réellement transmis ? »). Le secours chaud doit s'être RE-FORMÉ
     après le retour en ligne (ardoise propre + re-proposition automatique), puis le relais
     MEURT d'un coup : les deux côtés doivent se retrouver en direct SANS AUCUN geste. */
  const rearmH = revG && await H.waitForFunction(() =>
    slSb.dcs.some(d => d.dc && d.dc.readyState === 'open'), null, { timeout: 30000 })
    .then(() => true).catch(() => false);
  const rearmG = rearmH && await G.waitForFunction(() => !!slSb.dc, null, { timeout: 10000 })
    .then(() => true).catch(() => false);
  t('le secours chaud se RE-FORME après le retour en ligne', rearmH && rearmG,
    'hôte:' + rearmH + ' invité:' + rearmG);


  /* A318 : la sonde tranche AU PREMIER RATÉ — c'est la propriété (le défaut d'avant attendait le second sondage, après
     son repli exponentiel). On la compte (sondages ratés avant la bascule) au lieu de la chronométrer : sous la charge
     d'une passe complète, les minuteries de la page dérivent (2,8 s mesurées pour 1,8 s seul) sans que rien ne change
     à l'app. La borne de temps reste celle de la doctrine : moins de 5 s. */
  await H.evaluate(() => { window.__panne = true; window.__acNetOk = false; window.__t0 = Date.now(); window.__rates = 0;
    const io = Share._io; window.__ioSain = io; window.__bcSain = window.__bc.onmessage;
    Share._io = Object.assign({}, io, {
      pull: async () => { if (!(Share.share === 'local' && SL && SL.live === true)) window.__rates++; throw new Error('panne'); },
      push: async () => { throw new Error('panne'); } });
    Share._ioRest = Share._io;
    window.__bc.onmessage = () => {};   // le relais ne répond plus à l'invité non plus
  });
  await G.evaluate(() => { window.__acNetOk = false; });
  const autoH = await H.waitForFunction(() => Share.share === 'local' && SL && SL.live === true,
    null, { timeout: 40000 }).then(() => true).catch(() => false);
  const { dtH, rates } = await H.evaluate(() => ({ dtH: Date.now() - window.__t0, rates: window.__rates }));
  t('… dès le PREMIER sondage raté, en moins de 5 s (A318)', autoH && rates <= 1 && dtH <= 5000, rates + ' raté(s), ' + dtH + ' ms');
  const autoG = autoH && await G.waitForFunction(() =>
    Share._io !== Share._ioRest && Share.status === 'active' && Share.share !== 'bus1',
    null, { timeout: 40000 }).then(() => true).catch(() => false);
  t('PANNE BRUTALE du relais : l\'hôte bascule TOUT SEUL en direct', autoH, '');
  t('… et l\'invité le suit TOUT SEUL par le canal dormant — zéro geste', autoG, '');

  /* A319 — LE RÉSEAU REVIENT : l'hôte repasse en ligne TOUT SEUL (3 sondes OK, hystérésis raccourcie
     au banc), les invités suivent par le billet « gc » ; le choix manuel n'est jamais contredit. */
  const arme = await H.evaluate(() => slSb.auto === true);
  t('la bascule de panne ARME le retour automatique (A319)', arme, String(arme));
  await H.evaluate(() => { window.__acNetOk = true; window.__acBackDwell = 1000; window.__acProbeMs = 400;
    Share._ioRest = window.__ioSain; window.__bc.onmessage = window.__bcSain; slNetWatch(); });
  await G.evaluate(() => { window.__acNetOk = true; });
  const backH = autoG && await H.waitForFunction(() => Share.share === 'bus1' && Share.mode === 'host' && !SL,
    null, { timeout: 40000 }).then(() => true).catch(() => false);
  const backG = backH && await G.waitForFunction(() =>
    Share._io === Share._ioRest && Share.share === 'bus1' && Share.status === 'active',
    null, { timeout: 20000 }).then(() => true).catch(() => false);
  t('RÉSEAU REVENU : l\'hôte repasse en ligne TOUT SEUL (A319)', backH, '');
  const dG = await G.evaluate(() => ({ share: Share.share, mode: Share.mode, rest: Share._io === Share._ioRest, cloud: !!slSb.cloud, fails: Share._fails, status: Share.status, sw: _slSwitching }));
  const dH = await H.evaluate(() => ({ share: Share.share, mode: Share.mode, sl: !!SL, opens: window.__opens, cloud: !!slSb.cloud }));
  t('… et l\'invité suit par le billet « gc », sans geste', backG, JSON.stringify({ G: dG, H: dH }));
  const desarme = await H.evaluate(() => slSb.auto === false);
  t('… et le retour DÉSARME (pas de boucle)', desarme, String(desarme));

  /* A320 — RÉVEIL : seconde panne → direct ; la veille « tue » les canaux (participants perdus) ;
     au réveil, serveur revenu → l'hôte repasse en ligne SEUL, sans hystérésis. */
  const rearm2 = backG && await H.waitForFunction(() =>
    slSb.dcs.some(d => d.dc && d.dc.readyState === 'open'), null, { timeout: 30000 })
    .then(() => true).catch(() => false);
  await H.evaluate(() => { window.__acNetOk = false; const io = Share._ioRest; window.__ioSain = io;
    Share._io = Object.assign({}, io, { pull: async () => { throw new Error('panne'); }, push: async () => { throw new Error('panne'); } });
    Share._ioRest = Share._io; window.__bc.onmessage = () => {}; });
  await G.evaluate(() => { window.__acNetOk = false; });
  const auto2 = rearm2 && await H.waitForFunction(() => Share.share === 'local' && SL && SL.live === true,
    null, { timeout: 40000 }).then(() => true).catch(() => false);
  const autoG2 = auto2 && await G.waitForFunction(() => Share._io !== Share._ioRest && Share.status === 'active' && Share.share !== 'bus1',
    null, { timeout: 40000 }).then(() => true).catch(() => false);
  const invH = autoG2 && await H.waitForFunction(() => (Share.participants || []).some(p => !p.owner && !p.revoked),
    null, { timeout: 20000 }).then(() => true).catch(() => false);
  t('seconde panne : les deux repassent en direct (secours re-formé)', auto2 && autoG2 && invH, 'rearm=' + rearm2 + ' hôte=' + auto2 + ' invité=' + autoG2 + ' listé=' + invH);
  // (hystérésis rendue inatteignable : seul le RÉVEIL peut ramener l'hôte ici)
  await H.evaluate(() => { window.__seenSain = shareSeenLost; shareSeenLost = () => true; window.__acNetOk = true; window.__acBackDwell = 999999;
    Share._ioRest = window.__ioSain; window.__bc.onmessage = window.__bcSain; slWake(); });
  await G.evaluate(() => { window.__acNetOk = true; });
  const wakeH = invH && await H.waitForFunction(() => Share.share === 'bus1' && Share.mode === 'host' && !SL,
    null, { timeout: 30000 }).then(() => true).catch(() => false);
  const etatW = await H.evaluate(() => ({ share: Share.share, mode: Share.mode, sl: !!SL, auto: slSb.auto, net: _slNet.ok, live: slLiveOk(), morts: (Share.participants || []).filter(p => !p.owner && !p.revoked).length, sw: _slSwitching }));
  t('RÉVEIL, canaux morts et serveur revenu : l\'hôte repasse en ligne SEUL, sans attendre (A320)', wakeH, JSON.stringify(etatW));
  await H.evaluate(() => { shareSeenLost = window.__seenSain; });
  // A321 — le journal du lien : les transitions, dans l'ordre, et visibles dans la feuille.
  const jl = await H.evaluate(() => { openShareSheet(); const li = document.querySelectorAll('#shareBody .sl-log li').length;
    return { txt: slSb.log.map(e => e.txt), li }; });
  t('le journal du lien retient les transitions (≤ 5) (A321)', jl.txt.length > 0 && jl.txt.length <= 5 && jl.txt.includes('Repasse en ligne') && jl.txt.includes('Passe en direct'), JSON.stringify(jl.txt));
  t('… et la feuille les montre', jl.li === jl.txt.length, jl.li + ' / ' + jl.txt.length);
  if (ko > ko0) await diagLien([['hôte', H], ['invité', G]]);
  await close();
});

await sec('v5.23.5 · réseau de terrain : chute totale, panne sans canal, serveur en erreur, rechargement de l\'hôte (A322-A323)', async () => {
  const { H, G, close } = await bancRelais();
  const ko0 = ko;   // diagnostic du lien si la section rougit (diagLien)
  /* A322 — CHUTE TOTALE DU WI-FI : le relais meurt (→ direct), puis le canal direct de l'invité meurt
     aussi ; au retour, l'hôte REPREND LE MÊME partage cloud (aucun `open` de plus) et l'invité REPREND
     SEUL avec son secret gardé ; un geste fait pendant le direct atteint le journal cloud. */
  await H.evaluate(() => { document.getElementById('shareModal').classList.remove('on'); window.__opens = 0; });
  const rearm3 = await H.waitForFunction(() => slSb.dcs.some(d => d.dc && d.dc.readyState === 'open'), null, { timeout: 30000 }).then(() => true).catch(() => false);
  await H.evaluate(() => { window.__acNetOk = false; const io = Share._ioRest; window.__ioSain = io;
    Share._io = Object.assign({}, io, { pull: async () => { throw new Error('panne'); }, push: async () => { throw new Error('panne'); } });
    Share._ioRest = Share._io; window.__bc.onmessage = () => {}; });
  await G.evaluate(() => { window.__acNetOk = false; });
  const d3H = rearm3 && await H.waitForFunction(() => Share.share === 'local' && SL && SL.live === true, null, { timeout: 40000 }).then(() => true).catch(() => false);
  const d3G = d3H && await G.waitForFunction(() => Share._io !== Share._ioRest && Share.status === 'active' && Share.share !== 'bus1', null, { timeout: 40000 }).then(() => true).catch(() => false);
  const tkG = d3G && await G.evaluate(() => !!(slSb.cloud && slSb.cloud.s === 'bus1' && slSb.cloud.k));
  t('chute 1/2 : les deux en direct, l\'invité GARDE son billet cloud (A322)', d3H && d3G && tkG, 'hôte=' + d3H + ' invité=' + d3G + ' billet=' + tkG);
  await H.evaluate(() => { Share._q.push({ event_id: 'dir1', kind: 'mark', payload: { id: 'dir1', t: Date.now(), ref: null }, ts: new Date().toISOString() }); Share._kick(0); });
  await H.waitForFunction(() => SL && SL.hub && SL.hub.st.events.some(e => e.id === 'dir1'), null, { timeout: 10000 }).catch(() => {});
  // chute 2/2 : le canal direct de l'invité meurt (Wi-Fi coupé) — plus rien ne passe
  await G.evaluate(() => { try { Share._io.pull = async () => { throw new Error('canal mort'); }; Share._io.push = async () => { throw new Error('canal mort'); }; } catch (e) {} });
  // le réseau revient
  await H.evaluate(() => { window.__acNetOk = true; window.__acBackDwell = 1000; Share._ioRest = window.__ioSain; window.__bc.onmessage = window.__bcSain; slNetWatch(); });
  await G.evaluate(() => { window.__acNetOk = true; });
  const reH = d3G && await H.waitForFunction(() => Share.share === 'bus1' && Share.mode === 'host' && !SL, null, { timeout: 40000 }).then(() => true).catch(() => false);
  const opens = await H.evaluate(() => window.__opens);
  t('retour : l\'hôte REPREND le même partage cloud, sans nouvel « open » (A322)', reH && opens === 0, 'repris=' + reH + ' opens=' + opens);
  const reG = reH && await G.waitForFunction(() => Share._io === Share._ioRest && Share.share === 'bus1' && Share.mode === 'guest' && Share.status === 'active', null, { timeout: 40000 }).then(() => true).catch(() => false);
  const gG = await G.evaluate(async () => ({ share: Share.share, mode: Share.mode, rest: Share._io === Share._ioRest, cloud: !!slSb.cloud, fails: Share._fails, sw: _slSwitching, net: _slNet.ok, status: Share.status, tk: sessionStorage.getItem(Share._tk()), ck: slSb.cloud && slSb.cloud.k, probe: await (async () => { try { const r = await Share._ioRest.pull(slSb.cloud.k, slSb.cloud.s, 0); return { ok: !!(r && r.ok), fiche: !!(r && r.fiche), status: r && r.status, err: r && r.err, n: r && r.events && r.events.length }; } catch (e) { return String(e); } })() }));
  t('… et l\'invité REPREND SEUL avec son secret — canal mort, sans code ni geste (A322)', reG, JSON.stringify(gG));
  const vu = reG && await G.waitForFunction(() => (Share._ids || []).some(x => /:dir1$/.test(x)), null, { timeout: 15000 }).then(() => true).catch(() => false);
  t('… le geste fait pendant le direct a rejoint le journal cloud (A322)', vu, '');
  const dw = await H.evaluate(() => slSb.dwellMs);
  t('l\'hystérésis a doublé après un retour automatique — garde anti-battement (A322)', dw >= 120000, dw + ' ms');
  /* A322 — AUTRES SITUATIONS DE TERRAIN. (a) Panne SANS canal dormant (invité sur un autre réseau,
     Wi-Fi isolé) : on ne bascule pas — le partage cloud continue seul au retour, zéro geste. */
  await H.evaluate(() => { document.getElementById('shareModal').classList.remove('on'); });
  await H.waitForFunction(() => slSb.dcs.some(d => d.dc && d.dc.readyState === 'open'), null, { timeout: 30000 }).catch(() => {});
  await H.evaluate(() => { slSbReset(); window.__acNetOk = false; const io = Share._ioRest; window.__ioSain = io;
    Share._io = Object.assign({}, io, { pull: async () => { throw new Error('panne'); }, push: async () => { throw new Error('panne'); } });
    Share._ioRest = Share._io; window.__bc.onmessage = () => {}; });
  await G.evaluate(() => { slSbReset(); window.__acNetOk = false; });
  await H.waitForTimeout(4000);
  const resteH = await H.evaluate(() => ({ share: Share.share, sl: !!SL, fails: Share._fails }));
  t('(a) panne sans canal dormant : PAS de bascule, l\'hôte garde son partage cloud (A322)', resteH.share === 'bus1' && !resteH.sl && resteH.fails >= 1, JSON.stringify(resteH));
  await H.evaluate(() => { window.__acNetOk = true; Share._io = window.__ioSain; Share._ioRest = window.__ioSain; window.__bc.onmessage = window.__bcSain; Share._kick(0); });
  await G.evaluate(() => { window.__acNetOk = true; Share._kick(0); });
  const contH = await H.waitForFunction(() => Share.share === 'bus1' && Share._fails === 0 && Share.status === 'active', null, { timeout: 40000 }).then(() => true).catch(() => false);
  const contG = await G.waitForFunction(() => Share.share === 'bus1' && Share._fails === 0 && Share.status === 'active', null, { timeout: 40000 }).then(() => true).catch(() => false);
  t('… et au retour du réseau les deux continuent sur le même partage, zéro geste', contH && contG, 'hôte=' + contH + ' invité=' + contG);

  /* (c) Le réseau revient mais le SERVEUR répond en erreur : la reprise échoue, le direct reste,
     le retour RESTE ARMÉ et aboutit quand le serveur répond de nouveau. */
  const rearm5 = await H.waitForFunction(() => slSb.dcs.some(d => d.dc && d.dc.readyState === 'open'), null, { timeout: 30000 }).then(() => true).catch(() => false);
  await H.evaluate(() => { window.__acNetOk = false; const io = Share._ioRest; window.__ioSain = io;
    Share._io = Object.assign({}, io, { pull: async () => { throw new Error('panne'); }, push: async () => { throw new Error('panne'); } });
    Share._ioRest = Share._io; window.__bc.onmessage = () => {}; });
  await G.evaluate(() => { window.__acNetOk = false; });
  const d5H = rearm5 && await H.waitForFunction(() => Share.share === 'local' && SL && SL.live === true, null, { timeout: 40000 }).then(() => true).catch(() => false);
  const d5G = d5H && await G.waitForFunction(() => Share._io !== Share._ioRest && Share.status === 'active' && Share.share !== 'bus1', null, { timeout: 40000 }).then(() => true).catch(() => false);
  await H.evaluate(() => { window.__acNetOk = true; window.__acBackDwell = 1000;
    const io = window.__ioSain; window.__io5xx = Object.assign({}, io, { pull: async () => ({ ok: false, err: 'server' }), open: async () => null });
    Share._ioRest = window.__io5xx; slNetWatch(); });
  await H.waitForTimeout(3000);
  const enc = await H.evaluate(() => ({ share: Share.share, sl: !!SL, auto: slSb.auto, tk: !!slSb.cloud }));
  t('(c) serveur en erreur au retour : le direct reste, le retour RESTE ARMÉ, le billet gardé (A322)', d5G && enc.share === 'local' && enc.sl && enc.auto === true && enc.tk, JSON.stringify(enc));
  await H.evaluate(() => { Share._ioRest = window.__ioSain; window.__bc.onmessage = window.__bcSain; });
  await G.evaluate(() => { window.__acNetOk = true; });
  const ok5H = d5G && await H.waitForFunction(() => Share.share === 'bus1' && Share.mode === 'host' && !SL, null, { timeout: 40000 }).then(() => true).catch(() => false);
  const ok5G = ok5H && await G.waitForFunction(() => Share._io === Share._ioRest && Share.share === 'bus1' && Share.status === 'active', null, { timeout: 40000 }).then(() => true).catch(() => false);
  t('… et aboutit quand le serveur répond de nouveau, l\'invité suivant', ok5H && ok5G, 'hôte=' + ok5H + ' invité=' + ok5G);

  /* A323 — RECHARGEMENT DE L'HÔTE : ce qu'un rechargement laisse (Share à zéro, hub mort, billet en
     sessionStorage) ; à la reprise de session, l'hôte reprend SON partage — serveur muet d'abord
     (le billet attend), puis serveur revenu (la sonde reprend). L'invité ne bouge pas. */
  const tkH = await H.evaluate(() => !!slHostTkRead());
  t('l\'hôte tient un billet cloud en sessionStorage (A323)', tkH, String(tkH));
  await H.evaluate(() => { window.__opens = 0; window.__acNetOk = false; Share.stop(); SL = null; slSbReset(); });
  const r1 = await H.evaluate(async () => ({ ok: await slHostRehost(), mode: Share.mode, tk: !!slHostTkRead() }));
  t('serveur muet à la reprise : rien ne repart, le billet ATTEND', r1.ok === false && r1.mode === 'off' && r1.tk, JSON.stringify(r1));
  await H.evaluate(() => { window.__acNetOk = true; window.__acProbeMs = 400; slNetWatch(); });
  const reload = await H.waitForFunction(() => Share.share === 'bus1' && Share.mode === 'host' && Share.status === 'active', null, { timeout: 20000 }).then(() => true).catch(() => false);
  const opens2 = await H.evaluate(() => window.__opens);
  t('serveur revenu : l\'hôte REPREND son partage après rechargement, sans nouvel « open » (A323)', reload && opens2 === 0, 'repris=' + reload + ' opens=' + opens2);
  const stillG = await G.evaluate(() => Share.share === 'bus1' && Share.status === 'active');
  t('… et l\'invité n\'a rien eu à faire', stillG, String(stillG));
  if (ko > ko0) await diagLien([['hôte', H], ['invité', G]]);
  await close();
});

await sec('v5.23.7 · lien perdu : bannière, feuille, partage expiré (A324)', async () => {
  const { H, G, close } = await bancRelais();
  /* A324 — « LIEN PERDU » : une seule source d'état ; la bannière (dans le bandeau), la feuille et
     ses gestes disent la même chose ; elle disparaît seule à la reprise ; partage expiré = reconnexion. */
  const rearm6 = await H.waitForFunction(() => slSb.dcs.some(d => d.dc && d.dc.readyState === 'open'), null, { timeout: 30000 }).then(() => true).catch(() => false);
  await H.evaluate(() => { window.__acNetOk = false; const io = Share._ioRest; window.__ioSain = io;
    Share._io = Object.assign({}, io, { pull: async () => { throw new Error('panne'); }, push: async () => { throw new Error('panne'); } });
    Share._ioRest = Share._io; window.__bc.onmessage = () => {}; });
  await G.evaluate(() => { window.__acNetOk = false; });
  const d6H = rearm6 && await H.waitForFunction(() => Share.share === 'local' && SL && SL.live === true, null, { timeout: 40000 }).then(() => true).catch(() => false);
  const d6G = d6H && await G.waitForFunction(() => Share._io !== Share._ioRest && Share.status === 'active' && Share.share !== 'bus1', null, { timeout: 40000 }).then(() => true).catch(() => false);
  const avantH = await H.evaluate(() => { updateRtStrip(Date.now()); return { lost: slLink().lost, bar: !document.getElementById('linkBar').hidden }; });
  t('en direct vivant : le lien n\'est PAS perdu, pas de bannière (A324)', d6G && !avantH.lost && !avantH.bar, JSON.stringify(avantH));
  await G.evaluate(() => { Share._io.pull = async () => { throw new Error('canal mort'); }; Share._io.push = async () => { throw new Error('canal mort'); }; });
  await H.evaluate(() => { window.__silSain = shareSeenSilenceMs; shareSeenSilenceMs = () => 1e9; });
  const lostG = d6G && await G.waitForFunction(() => { updateRtStrip(Date.now()); return slLink().lost === true && !document.getElementById('linkBar').hidden; }, null, { timeout: 30000 }).then(() => true).catch(() => false);
  const barG = await G.evaluate(() => { const b = document.getElementById('linkBar'); return { txt: b.textContent.replace(/\s+/g, ' ').trim().slice(0, 40), rx: !!b.querySelector('[data-lk="rx"]'), ret: !!b.querySelector('[data-lk="ret"]'), why: !!b.querySelector('[data-lk="why"]'), h: Math.round(b.getBoundingClientRect().height) }; });
  t('invité, canal mort et serveur muet : bannière « Lien perdu » avec Recevoir / Renvoyer (A324)', lostG && barG.rx && barG.ret && barG.why && /Par l’écran/.test(barG.txt), JSON.stringify(barG));
  t('… la bannière tient sur une rangée (≤ 48 px)', barG.h > 0 && barG.h <= 48, barG.h + ' px');
  const lostH = d6H && await H.waitForFunction(() => { updateRtStrip(Date.now()); return slLink().lost === true && !document.getElementById('linkBar').hidden; }, null, { timeout: 30000 }).then(() => true).catch(() => false);
  const barH = await H.evaluate(() => { const b = document.getElementById('linkBar'); return { show: !!b.querySelector('[data-lk="show"]'), rx: !!b.querySelector('[data-lk="rx"]'), txt: b.textContent.replace(/\s+/g, ' ').trim().slice(0, 30) }; });
  t('hôte, invités perdus et serveur muet : bannière « ① Montrer · ② Recevoir » (A324, A327)', lostH && barH.show && barH.rx, JSON.stringify(barH));
  // la feuille de l'invité dit la même chose, avec les mêmes gestes
  const feuille = await G.evaluate(() => { openCurrentShare(); const b = document.getElementById('shareBody');
    const r = { note: /Connexion perdue/.test(b.textContent), rx: !!document.getElementById('slReRx'), ret: !!document.getElementById('slRet'), log: b.querySelectorAll('.sl-log li').length };
    shareModal.classList.remove('on'); return r; });
  t('… et « Partager » chez l\'invité ouvre la même vérité : Lien perdu, Recevoir, Renvoyer, journal', feuille.note && feuille.rx && feuille.ret && feuille.log > 0, JSON.stringify(feuille));
  // le réseau revient : tout reprend seul, la bannière s'efface des deux côtés
  await H.evaluate(() => { shareSeenSilenceMs = window.__silSain; window.__acNetOk = true; window.__acBackDwell = 1000; Share._ioRest = window.__ioSain; window.__bc.onmessage = window.__bcSain; slNetWatch(); });
  await G.evaluate(() => { window.__acNetOk = true; });
  const okH6 = d6G && await H.waitForFunction(() => Share.share === 'bus1' && Share.mode === 'host' && !SL, null, { timeout: 40000 }).then(() => true).catch(() => false);
  const okG6 = okH6 && await G.waitForFunction(() => Share._io === Share._ioRest && Share.share === 'bus1' && Share.status === 'active', null, { timeout: 40000 }).then(() => true).catch(() => false);
  const bars = [await H.evaluate(() => { updateRtStrip(Date.now()); return document.getElementById('linkBar').hidden; }), await G.evaluate(() => { updateRtStrip(Date.now()); return document.getElementById('linkBar').hidden; })];
  t('réseau revenu : reprise seule des deux côtés, bannières effacées (A324)', okH6 && okG6 && bars[0] && bars[1], JSON.stringify([okH6, okG6, bars]));

  /* Partage EXPIRÉ pendant la coupure : l'invité l'apprend, la bannière propose la reconnexion. */
  const rearm7 = await H.waitForFunction(() => slSb.dcs.some(d => d.dc && d.dc.readyState === 'open'), null, { timeout: 30000 }).then(() => true).catch(() => false);
  await H.evaluate(() => { window.__acNetOk = false; const io = Share._ioRest; window.__ioSain = io;
    Share._io = Object.assign({}, io, { pull: async () => { throw new Error('panne'); }, push: async () => { throw new Error('panne'); } });
    Share._ioRest = Share._io; window.__bc.onmessage = () => {}; });
  await G.evaluate(() => { window.__acNetOk = false; });
  const d7G = rearm7 && await G.waitForFunction(() => Share._io !== Share._ioRest && Share.status === 'active' && Share.share !== 'bus1', null, { timeout: 40000 }).then(() => true).catch(() => false);
  await G.evaluate(() => { Share._io.pull = async () => { throw new Error('canal mort'); }; Share._io.push = async () => { throw new Error('canal mort'); };
    window.__ioSainG = Share._ioRest; Share._ioRest = Object.assign({}, Share._ioRest, { pull: async () => ({ ok: false, err: 'ended' }) }); window.__acNetOk = true; });
  const exp = d7G && await G.waitForFunction(() => { updateRtStrip(Date.now()); return slSb.expired === true && !!document.querySelector('#linkBar [data-lk="join"]'); }, null, { timeout: 30000 }).then(() => true).catch(() => false);
  t('partage expiré pendant la coupure : l\'invité le sait, la bannière propose « Se reconnecter… » (A324)', exp, '');

  await close();
});

await sec('v5.23.8 · l\'invité rechargé retrouve la session (A325)', async () => {
  const { H, G, close } = await bancRelais();
  /* A325 — L'INVITÉ RECHARGE SA PAGE EN DIRECT : le billet du hub local meurt avec l'onglet ; le billet
     cloud gardé reprend le partage dès que le serveur répond (au démarrage, ou plus tard par la sonde). */
  // le relais revit ; l'hôte revient seul, l'invité (expiré, canal mort) rejoint à neuf — puis on refait une panne
  await H.evaluate(() => { Share._ioRest = window.__ioSain; window.__bc.onmessage = window.__bcSain; window.__acNetOk = true; window.__acBackDwell = 1000; slNetWatch(); });
  const hBack = await H.waitForFunction(() => Share.share === 'bus1' && Share.mode === 'host' && !SL, null, { timeout: 40000 }).then(() => true).catch(() => false);
  const backTk = hBack && await G.evaluate(async () => { slSb.expired = false; sessionStorage.removeItem('ac-share-tk-cloud'); window.__acNetOk = true;
    Share.stop(); Share._ioRest = window.__ioSainG || Share._ioRest; Share._io = Share._ioRest; const r = await Share.joinByCode('AAAA2222', 'IADE'); if (r && r.ok) openSharedFiche(); return !!(r && r.ok); });
  const rearm8 = backTk && await H.waitForFunction(() => Share.share === 'bus1' && slSb.dcs.some(d => d.dc && d.dc.readyState === 'open'), null, { timeout: 40000 }).then(() => true).catch(() => false);
  await H.evaluate(() => { window.__acNetOk = false; const io = Share._ioRest; window.__ioSain = io;
    Share._io = Object.assign({}, io, { pull: async () => { throw new Error('panne'); }, push: async () => { throw new Error('panne'); } });
    Share._ioRest = Share._io; window.__bc.onmessage = () => {}; });
  await G.evaluate(() => { window.__acNetOk = false; });
  const d8G = rearm8 && await G.waitForFunction(() => Share._io !== Share._ioRest && Share.status === 'active' && Share.share !== 'bus1' && !!sessionStorage.getItem('ac-share-tk-cloud'), null, { timeout: 40000 }).then(() => true).catch(() => false);
  const dg8 = await G.evaluate(() => ({ share: Share.share, direct: Share._io !== Share._ioRest, status: Share.status, mode: Share.mode, tk: !!sessionStorage.getItem('ac-share-tk-cloud'), cloud: !!slSb.cloud, dc: !!slSb.dc, fails: Share._fails }));
  t('invité en direct : son billet cloud est en sessionStorage (A325)', d8G, JSON.stringify({ hBack, backTk, rearm8, G: dg8 }));
  // rechargement de l'INVITÉ, relais toujours mort : le guichet BroadcastChannel se réinstalle avant le démarrage
  await G.addInitScript(() => {
    window.__acNetOk = false;
    const bc = new BroadcastChannel('acbus'); let n = 0; const pend = {};
    bc.onmessage = ev => { const m = ev.data || {}; if (m.q || !pend[m.i]) return; const w = pend[m.i]; delete pend[m.i]; w(m.r); };
    const call = (v, p) => new Promise(res => { const i = ++n; pend[i] = res; bc.postMessage({ q: 1, i, v, p });
      setTimeout(() => { if (pend[i]) { delete pend[i]; res(null); } }, 4000); });
    const io = { open: async () => null, admit: async () => null, join: (code, label) => call('join', { label }),
      pull: (s, sh, since) => call('pull', { secret: s, since }), push: (s, sh, ev) => call('push', { secret: s, events: ev }),
      revoke: async () => null, setRole: async () => null, end: async () => null };
    const t = setInterval(() => { if (typeof Share === 'undefined') return; clearInterval(t); Share._io = io; Share._ioRest = io; Auth.signedIn = () => true; confirmDlg = async () => true; }, 0);
  });
  if (d8G) await G.reload();
  await G.waitForFunction(() => typeof Share === 'object' && Share._ioRest && Share._ioRest.open && !document.querySelector('.boot-load'), null, { timeout: 20000 }).catch(() => {});
  await G.waitForTimeout(3000);
  const apres = await G.evaluate(() => ({ mode: Share.mode, tk: !!sessionStorage.getItem('ac-share-tk-cloud') }));
  t('rechargé sans serveur : rien ne repart, le billet cloud ATTEND (A325)', d8G && apres.mode === 'off' && apres.tk, JSON.stringify(apres));
  await H.evaluate(() => { window.__acNetOk = true; window.__acBackDwell = 1000; Share._ioRest = window.__ioSain; window.__bc.onmessage = window.__bcSain; slNetWatch(); });
  await G.evaluate(() => { window.__acNetOk = true; window.__acProbeMs = 400; slNetWatch(); });
  const okG8 = d8G && await G.waitForFunction(() => Share.mode === 'guest' && Share.share === 'bus1' && Share.status === 'active' && document.body.classList.contains('view-read'), null, { timeout: 40000 }).then(() => true).catch(() => false);
  t('serveur revenu : l\'invité rechargé REPREND seul le partage cloud et retrouve la session (A325)', okG8, '');
  await close();
});

/* A325 — LA BANNIÈRE N'A PAS DE MÉMOIRE : repeinte au tick depuis slLink(), état vivant — perdue →
   effacée → perdue → effacée, deux cycles. */
await sec('v5.23.8 · la bannière n\'a pas de mémoire : perdue → effacée, deux cycles (A325)', async () => {
  const { H, G, close } = await bancRelais();
  const cycle = async (k) => {
    const rearm = await H.waitForFunction(() => Share.share === 'bus1' && slSb.dcs.some(d => d.dc && d.dc.readyState === 'open'), null, { timeout: 40000 }).then(() => true).catch(() => false);
    await H.evaluate(() => { window.__acNetOk = false; const io = Share._ioRest; window.__ioSain = io;
      Share._io = Object.assign({}, io, { pull: async () => { throw new Error('panne'); }, push: async () => { throw new Error('panne'); } });
      Share._ioRest = Share._io; window.__bc.onmessage = () => {}; });
    await G.evaluate(() => { window.__acNetOk = false; });
    const dG = rearm && await G.waitForFunction(() => Share._io !== Share._ioRest && Share.status === 'active' && Share.share !== 'bus1', null, { timeout: 40000 }).then(() => true).catch(() => false);
    await G.evaluate(() => { Share._io.pull = async () => { throw new Error('canal mort'); }; Share._io.push = async () => { throw new Error('canal mort'); }; });
    const vis = dG && await G.waitForFunction(() => { updateRtStrip(Date.now()); return !document.getElementById('linkBar').hidden; }, null, { timeout: 30000 }).then(() => true).catch(() => false);
    await H.evaluate(() => { window.__acNetOk = true; window.__acBackDwell = 1000; Share._ioRest = window.__ioSain; window.__bc.onmessage = window.__bcSain; slNetWatch(); });
    await G.evaluate(() => { window.__acNetOk = true; });
    const back = vis && await G.waitForFunction(() => Share._io === Share._ioRest && Share.share === 'bus1' && Share.status === 'active', null, { timeout: 40000 }).then(() => true).catch(() => false);
    const cache = back && await G.waitForFunction(() => { updateRtStrip(Date.now()); return document.getElementById('linkBar').hidden; }, null, { timeout: 10000 }).then(() => true).catch(() => false);
    t('cycle ' + k + ' : connexion perdue → bannière ; connexion revenue → bannière effacée (A325)', vis && cache, JSON.stringify({ rearm, dG, vis, back, cache }));
  };
  await cycle(1); await cycle(2);
  await close();
});


/* ═══ v5.26.2 — CE QUE LA PANNE FAIT AUX GESTES (A332) ═══
   Trois signalements terrain, une même famille : (1) une panne côté HÔTE SEUL (portail captif de
   l'hôte, invités sur un autre réseau ou gardant internet) le faisait basculer en direct sans que
   personne ne le suive, puis le retour automatique exigeait des invités sur le hub — l'hôte restait
   en direct pour toujours, chacun avançait de son côté ; (2) lien figé, une coche de l'HÔTE
   n'entrait pas dans la file (`emit` refusait l'hôte pour péremption, base avancée : perdue) ;
   (3) l'invité revenu par `slResumeCloud` reconstruisait son pli sans repeindre l'écran ; et le
   bridage de l'invité périmé, voulu, ne se VOYAIT pas. Plus le minuteur : l'arrêt reçu n'était pas
   daté (« arrêté depuis » absent chez l'autre). Deux bancs, deux unités de verdict. */
await sec('v5.26.2 · panne côté hôte seul : la bouée fait suivre l\'invité, retour seul par le billet, rattrapage (A332)', async () => {
  const { H, G, pretH, close } = await bancRelais();
  await H.evaluate(() => { document.getElementById('shareModal').classList.remove('on'); window.__opens = 0; });
  // L'hôte seul perd internet : ses canaux dormants vivent (Wi-Fi commun intact), le relais de l'invité RÉPOND.
  await H.evaluate(() => { window.__acNetOk = false; const io = Share._ioRest; window.__ioSain = io;
    Share._io = Object.assign({}, io, { pull: async () => { throw new Error('portail'); }, push: async () => { throw new Error('portail'); } });
    Share._ioRest = Share._io; });
  const dH = pretH && await H.waitForFunction(() => Share.share === 'local' && SL && SL.live === true, null, { timeout: 40000 }).then(() => true).catch(() => false);
  // v5.26.3 : la bouée sur le canal dormant — l'invité suit en direct alors que son propre relais répond encore.
  const dG = dH && await G.waitForFunction(() => Share._io !== Share._ioRest && Share.status === 'active' && Share.share !== 'bus1', null, { timeout: 20000 }).then(() => true).catch(() => false);
  const tkG = dG && await G.evaluate(() => !!(slSb.cloud && slSb.cloud.s === 'bus1'));
  t('l\'hôte bascule en direct et sa BOUÉE fait suivre l\'invité dont le relais répondait encore, billet cloud gardé (A332)', dH && dG && tkG, 'hôte=' + dH + ' invité=' + dG + ' billet=' + tkG);
  const kH = await H.evaluate(async () => { const el = [...document.querySelectorAll('[data-ck]')].find(e => !Runtime.checked[e.dataset.ck]);
    el.click(); await new Promise(r => setTimeout(r, 300)); return el.dataset.ck; });
  await G.evaluate(k => { window.__kH = k; }, kH);
  const vuDirect = dG && await G.waitForFunction(k => !!Runtime.checked[k], kH, { timeout: 15000 }).then(() => true).catch(() => false);
  t('… en direct, la coche de l\'hôte atteint l\'invité sans attendre aucun retour', vuDirect, kH);
  await H.evaluate(() => { window.__acNetOk = true; window.__acBackDwell = 1000; Share._ioRest = window.__ioSain; slNetWatch(); });
  const back = dH && await H.waitForFunction(() => Share.share === 'bus1' && Share.mode === 'host' && !SL, null, { timeout: 40000 }).then(() => true).catch(() => false);
  const opens = await H.evaluate(() => window.__opens);
  t('internet revenu : l\'hôte revient seul sur le MÊME partage, par son billet, sans nouvel « open » (A332)', back && opens === 0, 'repris=' + back + ' opens=' + opens);
  const reG = back && await G.waitForFunction(() => Share._io === Share._ioRest && Share.share === 'bus1' && Share.status === 'active' && !!Runtime.checked[window.__kH], null, { timeout: 40000 }).then(() => true).catch(() => false);
  t('… et l\'invité repasse en ligne sur ce partage (« rc »), la coche gardée', reG, '');
  await close();
});

await sec('v5.26.3 · invité hors du réseau commun : l\'hôte silencieux se DIT, sa progression se reçoit par l\'écran (A332)', async () => {
  const { H, G, close } = await bancRelais();
  await H.evaluate(() => { document.getElementById('shareModal').classList.remove('on'); });
  // Aucun canal dormant (invité sur un autre réseau) : ni direct ni bouée ne peuvent l'atteindre.
  await H.evaluate(() => { slSbReset(); }); await G.evaluate(() => { slSbReset(); });
  /* « Reste court » se lit comme un RAFRAÎCHISSEMENT, pas comme un seuil d'un instant : sous la charge d'une passe
     complète la cadence des sondages dérive, et une lecture unique après 2,5 s tombait juste avant le sondage suivant
     (2 561 ms : rouge sans défaut). Sur 6 s, le silence mesuré doit RETOMBER au moins une fois (l'hôte a sondé, `seen`
     rafraîchi) et rester court à son plus bas. Hôte muet : il ne fait que grandir (témoin suivant). */
  const vifs = await G.evaluate(async () => { const v = []; const t0 = Date.now();
    while (Date.now() - t0 < 6000) { v.push(shareHostSilenceMs()); await new Promise(r => setTimeout(r, 100)); }   // horloge : échantillonnage d'une durée
    return v; });
  const retombe = vifs.some((x, i) => i > 0 && x >= 0 && vifs[i - 1] - x > 300), vif = Math.min(...vifs.filter(x => x >= 0));
  t('tant que l\'hôte sonde, son silence vu de l\'invité reste court (source : `seen` de la rangée propriétaire)', retombe && vif < 2500,
    'plus bas ' + vif + ' ms, retombé : ' + retombe + ', plus haut ' + Math.max(...vifs) + ' ms');
  // l'hôte se tait (son réseau, pas celui de l'invité) : son cycle devient un no-op — un simple clearTimeout ne suffit pas, chaque émission re-kicke
  await H.evaluate(() => { window.__cycleSain = Share._cycle; Share._cycle = async () => {}; });
  const tu = await G.waitForFunction(() => shareHostSilenceMs() > 3000, null, { timeout: 15000 }).then(() => true).catch(() => false);
  t('… et grandit dès qu\'il se tait — mesuré, jamais déclaré', tu, '');
  // Le seuil clinique est 45 s : on abaisse la source au banc (patron A324) pour lire l'état qu'il produit.
  await G.evaluate(() => { window.__hsSain = shareHostSilenceMs; shareHostSilenceMs = () => 60000; });
  const bar = await G.waitForFunction(() => { const e = document.getElementById('linkBar'); return e && !e.hidden && /Hôte silencieux/.test(e.textContent) && /① Recevoir/.test(e.textContent); }, null, { timeout: 8000 }).then(() => true).catch(() => false);
  const st = await G.evaluate(() => ({ hq: slLink().hostQuiet, lost: slLink().lost, h: (document.getElementById('linkBar').getBoundingClientRect().height) }));
  t('bandeau « △ Hôte silencieux · ① Recevoir » chez l\'invité — ni perdu ni par l\'écran, une ligne (A332)', bar && st.hq && !st.lost && st.h <= 48, JSON.stringify(st));
  const feuille = await G.evaluate(async () => { openCurrentShare(); await new Promise(r => setTimeout(r, 400));
    const b = document.getElementById('shareBody'); const ok = /ne donne plus signe/.test(b.textContent) && !!document.getElementById('slRxQ');
    document.getElementById('shareModal').classList.remove('on'); return ok; });
  t('… et la feuille dit la même chose : la cause, que ses gestes parviennent, « Recevoir »', feuille, '');
  await G.evaluate(() => { shareHostSilenceMs = window.__hsSain; });
  await H.evaluate(() => { Share._cycle = window.__cycleSain; Share._kick(0); });
  const efface = await G.waitForFunction(() => document.getElementById('linkBar').hidden, null, { timeout: 8000 }).then(() => true).catch(() => false);
  t('l\'hôte reparle → le bandeau s\'efface (fonction pure de l\'état, A325)', efface, '');
  await close();
});

/* v5.33.2 (signalé) : l'invité quitte la session partagée, rouvre LA MÊME aide sur son profil et y
   démarre sa session — les gestes de l'hôte s'inscrivaient dans SA session (mêmes clés, même fiche),
   qui « revenait » à la session partagée. Ils ne s'appliquent plus qu'à la session partagée ; le pli
   les garde, et le retour les montre. */
await sec('v5.33.2 · l\'invité sur SA session de la même aide : rien de l\'hôte n\'y entre', async () => {
  const { H, G, close } = await bancRelais();
  await H.evaluate(() => { document.getElementById('shareModal').classList.remove('on'); });
  // Le banc partage le stockage de l'hôte : l'invité ne doit pas hériter de SA session vive.
  const fid = await G.evaluate(() => { for (const k in liveSessions) delete liveSessions[k]; return Runtime.ficheId; });
  await G.evaluate(async id => { document.getElementById('hdrBack').click(); await new Promise(r => setTimeout(r, 300));
    openRead(id); await new Promise(r => setTimeout(r, 300)); }, fid);
  const cles = await G.evaluate(async () => { const b = document.getElementById('sessStart'); const vis = !b.hidden; b.click();
    await new Promise(r => setTimeout(r, 400)); return { vis, sid: !!Runtime.sessionId }; });
  t('l\'invité sur son appareil voit « Démarrer » sur sa propre aide, et démarre SA session', cles.vis && cles.sid, JSON.stringify(cles));
  const hk = await H.evaluate(async () => { const els = [...document.querySelectorAll('[data-ck]')].slice(0, 3);
    for (const el of els) { el.click(); await new Promise(r => setTimeout(r, 150)); } return els.map(e => e.dataset.ck); });
  await G.waitForFunction(k => Share.fold && Share.fold.checked && Share.fold.checked[k], hk[2], { timeout: 20000 }).catch(() => {});
  const loc = await G.evaluate(ks => ({ fuite: ks.filter(k => Runtime.checked[k]).length, sid: !!Runtime.sessionId, partage: sharedShown(), q: Share._q.length }), hk);
  t('les coches de l\'hôte n\'entrent pas dans la session locale de l\'invité, qui reste la sienne', loc.fuite === 0 && loc.sid && !loc.partage && loc.q === 0, JSON.stringify(loc));
  const ret = await G.evaluate(async ks => { backToShared(); await new Promise(r => setTimeout(r, 400));
    return { partage: sharedShown(), vues: ks.filter(k => Runtime.checked[k]).length }; }, hk);
  t('… et « Revenir à la session partagée » les montre toutes', ret.partage && ret.vues === hk.length, JSON.stringify(ret));
  await close();
});
/* A387 — l'HÔTE qui consulte une AUTRE aide pendant le partage : les gestes de l'invité s'appliquaient
   au `Runtime` affiché (l'autre aide) et manquaient à la session partagée ; et la session locale de
   l'autre aide émettait ses coches sur le fil de l'invité (`shareEmitDiff` n'avait de garde que chez
   l'invité). Les lots vont à la session HÉBERGÉE, en état seul, sans rien peindre ; rien d'une autre
   session ne part. */
await sec('A387 · l\'hôte sur une autre aide : les gestes de l\'invité vont à la session partagée', async () => {
  const { H, G, close } = await bancRelais();
  await H.evaluate(() => { document.getElementById('shareModal').classList.remove('on'); });
  const ids = await H.evaluate(async () => { const sid = Runtime.ficheId; const autre = fiches.find(f => f.id !== sid);
    openRead(autre.id); await new Promise(r => setTimeout(r, 400)); return { sid, autre: autre.id, rt: Runtime.ficheId }; });
  const g = await G.evaluate(async () => { const els = [...document.querySelectorAll('[data-ck]')].filter(e => !Runtime.checked[e.dataset.ck]);
    els[0].click(); await new Promise(r => setTimeout(r, 200));
    // le « + » vit dans le volet replié sous 1000 px : on passe par le cœur du geste (cnInc) et l'émission (persistLive)
    const cid = Object.keys(Runtime.counters)[0]; if (cid) { cnInc(cid, 1); persistLive(Runtime); }
    await new Promise(r => setTimeout(r, 300)); return { k: els[0].dataset.ck, cid, v: cid ? Runtime.counters[cid] : null }; });
  const recu = await H.waitForFunction(({ sid, k }) => !!(liveSessions[sid] && liveSessions[sid].checked[k]), { sid: ids.sid, k: g.k }, { timeout: 20000 }).then(() => true).catch(() => false);
  /* Le compteur part 200 ms APRÈS la coche : rien ne garantit qu'ils voyagent dans le même lot.
     On l'attend donc lui aussi (v5.39.2) — lu dès l'arrivée de la coche, il n'était vert que si
     le harnais allait assez vite (attentes triplées : hôte 0, invité 1). Même assertion. */
  if (recu && g.cid) await H.waitForFunction(({ sid, cid, v }) => liveSessions[sid] && liveSessions[sid].counters[cid] === v,
    { sid: ids.sid, cid: g.cid, v: g.v }, { timeout: 20000 }).catch(() => {});
  const h = await H.evaluate(({ sid, k, cid }) => ({ rt: Runtime.ficheId, fuite: !!Runtime.checked[k],
    cnt: cid ? liveSessions[sid].counters[cid] : null, dom: !!document.querySelector('[data-ck="' + CSS.escape(k) + '"]') }), { sid: ids.sid, k: g.k, cid: g.cid });
  t('témoin : l\'hôte affiche bien une AUTRE aide', ids.rt === ids.autre && ids.autre !== ids.sid, JSON.stringify(ids));
  t('la coche de l\'invité entre dans la session PARTAGÉE, pas dans l\'aide affichée', recu && !h.fuite, 'reçue=' + recu + ' ' + JSON.stringify(h));
  t('… et son compteur aussi', !!g.cid && g.v > 0 && h.cnt === g.v, JSON.stringify({ hote: h.cnt, invite: g.v }));
  // L'hôte démarre une session LOCALE sur l'autre aide et y coche : rien ne doit partir sur le fil.
  /* On compte ce qui arrive AU FIL de l'invité, `sig` exclus (v5.39.3) : `Share.applied` compte aussi
     la plomberie de négociation du canal direct de secours — sous WebKit, offre et réponse passaient
     dans la fenêtre (2 évènements `sig`, mesurés, aucune coche ni navigation) et rougissaient le
     contrôle à tort. Témoin : l'invité a bien interrogé le fil pendant la fenêtre, sinon un zéro ne
     prouverait rien. */
  await G.evaluate(() => { window.__fil = { lus: 0, etat: [] }; const io = Share._io, pull = io.pull;
    io.pull = async (...a) => { const r = await pull.apply(io, a); window.__fil.lus++;
      if (r && r.events) for (const e of r.events) if (e.kind !== 'sig') window.__fil.etat.push(e.kind); return r; }; });
  await H.evaluate(async () => { document.getElementById('sessStart').click(); await new Promise(r => setTimeout(r, 300));
    const el = document.querySelector('[data-ck]'); if (el) el.click(); await new Promise(r => setTimeout(r, 300)); });
  await G.waitForTimeout(4000);
  const fil = await G.evaluate(() => window.__fil);
  t('témoin : l\'invité a lu le fil pendant la fenêtre', fil.lus >= 1, `${fil.lus} lecture(s)`);
  t('une session locale sur l\'autre aide n\'émet RIEN sur le fil de l\'invité', fil.etat.length === 0, 'évènements reçus : ' + fil.etat.join(', '));
  // Retour sur la session partagée : la coche y est, à l'écran.
  const ret = await H.evaluate(async ({ sid, k }) => { openRead(sid); await new Promise(r => setTimeout(r, 400));
    const li = document.querySelector('[data-ck="' + CSS.escape(k) + '"]'); return { coche: !!Runtime.checked[k], peinte: !!(li && li.classList.contains('done')) }; }, { sid: ids.sid, k: g.k });
  t('… et au retour sur la session partagée, la coche de l\'invité est là', ret.coche && ret.peinte, JSON.stringify(ret));
  await close();
});
await sec('v5.26.2 · lien figé : minuteur daté, file de l\'hôte ET de l\'invité (v5.33.2), reprise repeinte (A332)', async () => {
  const { H, G, close } = await bancRelais();
  await H.evaluate(() => { document.getElementById('shareModal').classList.remove('on'); });
  // Un minuteur arrêté par l'hôte est DATÉ chez l'invité (l'heure de l'évènement, jamais une charge).
  const tid = await H.evaluate(() => Object.keys(Runtime.timers)[0]);
  await H.evaluate(id => { toggleTimer(Runtime.timers[id]); persistLive(Runtime); }, tid);
  await G.waitForFunction(id => Runtime.timers[id] && Runtime.timers[id].running, tid, { timeout: 15000 }).catch(() => {});
  await H.evaluate(id => { toggleTimer(Runtime.timers[id]); persistLive(Runtime); }, tid);
  const date = await G.waitForFunction(id => Runtime.timers[id] && !Runtime.timers[id].running && Runtime.timers[id].stoppedAt > 0, tid, { timeout: 15000 }).then(() => true).catch(() => false);
  const ligne = date && await G.evaluate(id => /arrêté depuis/.test(timerStopHtml(Runtime.timers[id])), tid);
  t('un minuteur arrêté par l\'hôte est daté chez l\'invité : « arrêté depuis » y paraît (A332)', date && ligne, 'daté=' + date + ' ligne=' + ligne);
  // Chute totale sans canal : les deux perdent tout, le lien se fige (au-delà de staleLimit).
  await H.evaluate(() => { slSbReset(); window.__acNetOk = false; const io = Share._ioRest; window.__ioSain = io;
    Share._io = Object.assign({}, io, { pull: async () => { throw new Error('panne'); }, push: async () => { throw new Error('panne'); } });
    Share._ioRest = Share._io; window.__bc.onmessage = () => {}; });
  await G.evaluate(() => { slSbReset(); window.__acNetOk = false; window.__pullSain = Share._io.pull; window.__pushSain = Share._io.push;
    Share._io.pull = async () => { throw new Error('panne'); }; Share._io.push = async () => { throw new Error('panne'); }; });
  const figeH = await H.waitForFunction(() => Share.isStale() && slLink().lost, null, { timeout: 30000 }).then(() => true).catch(() => false);
  const figeG = await G.waitForFunction(() => Share.isStale() && slLink().lost, null, { timeout: 30000 }).then(() => true).catch(() => false);
  t('chute totale sans canal : lien figé et perdu des deux côtés', figeH && figeG, 'hôte=' + figeH + ' invité=' + figeG);
  const hq = await H.evaluate(async () => { const el = [...document.querySelectorAll('[data-ck]')].find(e => !Runtime.checked[e.dataset.ck]);
    el.click(); await new Promise(r => setTimeout(r, 300)); return { k: el.dataset.ck, on: !!Runtime.checked[el.dataset.ck], q: Share._q.length }; });
  t('l\'hôte figé COCHE : le geste entre dans la file (A332 — il était refusé, base avancée, perdu)', hq.on && hq.q === 1, JSON.stringify(hq));
  const gq = await G.evaluate(async hk => { await new Promise(r => setTimeout(r, 1200));
    // une AUTRE clé que celle de l'hôte : sinon « reçue chez l'hôte » serait vrai par sa propre coche
    const el = [...document.querySelectorAll('[data-ck]')].find(e => !Runtime.checked[e.dataset.ck] && e.dataset.ck !== hk);
    el.click(); await new Promise(r => setTimeout(r, 300)); return { k: el.dataset.ck, on: !!Runtime.checked[el.dataset.ck], tag: shareGlobTag(), q: Share._q.length }; }, hq.k);
  t('l\'invité figé COCHE : le geste entre dans sa file, le quai dit « figé » (v5.33.2, renverse A332)', gq.on && gq.tag === 'figé' && gq.q === 1, JSON.stringify(gq));
  // Le réseau revient : la coche de l'hôte rejoint l'invité, le bridage tombe.
  await H.evaluate(() => { window.__acNetOk = true; Share._io = window.__ioSain; Share._ioRest = window.__ioSain; window.__bc.onmessage = window.__bcSain; Share._kick(0); });
  await G.evaluate(() => { window.__acNetOk = true; Share._io.pull = window.__pullSain; Share._io.push = window.__pushSain; Share._kick(0); });
  const vu = await G.waitForFunction(k => !!Runtime.checked[k] && !Share.isStale(), hq.k, { timeout: 40000 }).then(() => true).catch(() => false);
  const recu = vu && await H.waitForFunction(k => !!Runtime.checked[k], gq.k, { timeout: 20000 }).then(() => true).catch(() => false);
  const garde = recu && await G.evaluate(k => !!Runtime.checked[k] && Share._q.length === 0, gq.k);
  t('… au retour, les coches faites lien figé se croisent : celle de l\'hôte chez l\'invité, celle de l\'invité chez l\'hôte', vu && recu && garde, 'vue=' + vu + ' reçue=' + recu + ' gardée=' + garde);
  // Panne de l'INVITÉ seul, canal dormant vivant : il tente le direct (l'hôte ne sert pas), se fige ; l'hôte continue.
  const dc = await G.waitForFunction(() => !!slSb.dc, null, { timeout: 30000 }).then(() => true).catch(() => false);
  await G.evaluate(() => { window.__acNetOk = false; Share._io.pull = async () => { throw new Error('portail'); }; Share._io.push = async () => { throw new Error('portail'); }; });
  const seulG = dc && await G.waitForFunction(() => Share._io !== Share._ioRest && Share.isStale(), null, { timeout: 30000 }).then(() => true).catch(() => false);
  const kH2 = await H.evaluate(async () => { const el = [...document.querySelectorAll('[data-ck]')].find(e => !Runtime.checked[e.dataset.ck]);
    el.click(); await new Promise(r => setTimeout(r, 300)); return el.dataset.ck; });
  await G.evaluate(() => { window.__acNetOk = true; Share._ioRest.pull = window.__pullSain; Share._ioRest.push = window.__pushSain; });
  const rep = seulG && await G.waitForFunction(() => Share._io === Share._ioRest && !Share.isStale(), null, { timeout: 40000 }).then(() => true).catch(() => false);
  const vu2 = rep && await G.waitForFunction(k => !!Runtime.checked[k], kH2, { timeout: 20000 }).then(() => true).catch(() => false);
  t('panne de l\'invité seul : reprise seule par le billet, et l\'écran RATTRAPE la coche de l\'hôte (A332 — le pli se reconstruisait sans repeindre)', rep && vu2, 'tenté=' + seulG + ' repris=' + rep + ' vue=' + vu2);
  await close();
});


/* ═══ v5.14.16 — LE RETOUR OPTIQUE (maquette 05) : repères datés, jamais une coche ═══
   Tout le chemin SAUF la caméra (le décodeur QR a son témoin dédié) : emballage ltRetPack →
   trames fontaine → réception → slOptiqueGot. Trois propriétés : les repères ANNOTENT le
   journal de la session vive ; une AUTRE session est refusée sans écriture ; re-scanner le
   même retour ne duplique RIEN (ids stables). */
await sec('v5.14.16 · retour optique : repères datés, refus d\'une autre session, idempotence', async () => {
  const page = await br.newPage({ viewport: { width: 390, height: 844 } });
  await session(page);
  const r = await page.evaluate(async () => {
    const sess = Runtime.sessionId;
    const roule = async (z) => {
      const tx = ltTx(z, 1);
      tx.setH4(new Uint8Array(await crypto.subtle.digest('SHA-256', z)).slice(0, 4));
      const rx = ltRx();
      for (let i = 0; i < tx.k + Math.ceil(tx.k / 4) + 4; i++)
        if (ltRxFeed(rx, tx.frameAt(i)) === 'done') break;
      return ltSnapUnpack(ltRxBytes(rx)); };
    const avant = (shareSnap(Runtime, false).events || []).length;
    const o = await roule(await ltRetPack(sess, [{ id: 'zz1', t: Date.now(), ref: null }]));
    const ok1 = o ? await slOptiqueGot(o, () => {}) : null;
    const apres1 = (shareSnap(Runtime, false).events || []).length;
    const ok2 = await slOptiqueGot(o, () => {});          // MÊME retour, re-scanné
    const apres2 = (shareSnap(Runtime, false).events || []).length;
    const oAutre = await roule(await ltRetPack('sess-autre', [{ id: 'zz2', t: Date.now(), ref: null }]));
    const okAutre = oAutre ? await slOptiqueGot(oAutre, () => {}) : null;
    const apres3 = (shareSnap(Runtime, false).events || []).length;
    const ids = (shareSnap(Runtime, false).events || []).map(e => e.id);
    // A328 : un invité qui SUIT cette session (en ligne/direct) reçoit aussi son instantané par l'écran
    Share.mode = 'guest'; Share.fold = Object.assign(Share.fold || {}, { sessId: String(sess) });
    const snapOk = { sess: String(sess), at: Date.now(), fiche: sharePayload(Runtime.fiche), snap: shareSnap(Runtime, false) };
    const okSuivi = await slOptiqueGot(snapOk, () => {});
    const okSuiviAutre = await slOptiqueGot(Object.assign({}, snapOk, { sess: 'sess-autre' }), () => {});
    return { sess: !!sess, avant, ok1, apres1, ok2, apres2, okAutre, apres3, okSuivi, okSuiviAutre,
             a1: ids.includes('zz1'), a2: ids.includes('zz2') }; });
  t('un invité qui SUIT la session la reçoit aussi par l\'écran (A328)', r.okSuivi === true, String(r.okSuivi));
  t('… mais une AUTRE session lui est refusée', r.okSuiviAutre === false, String(r.okSuiviAutre));
  t('le retour est reconnu et le journal s\'annote', r.sess && r.ok1 === true && r.a1
    && r.apres1 === r.avant + 1, JSON.stringify(r));
  t('re-scanner le même retour ne duplique rien', r.ok2 === true && r.apres2 === r.apres1,
    'n=' + r.apres2);
  t('une AUTRE session est refusée, zéro écriture', r.okAutre === false && !r.a2
    && r.apres3 === r.apres2, JSON.stringify({ okAutre: r.okAutre, a2: r.a2 }));
  await page.close();
});


/* ═══ v5.14.17 — L'INVITÉ GARDE SON CHEMIN DE RETOUR ; JAMAIS L'EXPORT D'UNE AIDE REÇUE ═══
   Signalé : « un invité qui consulte d'autres aides reste en mode partage, puis impossible de
   revenir » + « pourquoi peut-il exporter l'aide reçue ? ». Le miroir optique est le cas le
   plus dur (AUCUN mode de transport — toutes les gardes fondées sur Share.mode le rataient). */
await sec('v5.14.17 · retour de l\'invité + menu sans export sur l\'aide reçue', async () => {
  const page = await br.newPage({ viewport: { width: 390, height: 844 } });
  await page.goto(`http://localhost:${port}/index.html`);
  await amorce(page);
  const r = await page.evaluate(async () => {
    const f = Object.assign(JSON.parse(JSON.stringify(fiches[0])),
      { id: 'fiche-hote', title: 'Aide reçue X' });
    const ok = await slOptiqueGot({ sess: 'sess-hote', at: Date.now(),
      fiche: sharePayload(f), snap: shareSnap(null, false) }, () => {});
    await new Promise(x => setTimeout(x, 400));
    const menu = () => { try { _moreBuild(); } catch (e) {}
      return (_moreRows || []).map(r => r === 'sep' ? '' : r.label).join(' | '); };
    const m1 = menu();                        // sur l'aide REÇUE
    openRead(fiches[0].id);                   // une aide de SA bibliothèque
    await new Promise(x => setTimeout(x, 400));
    const m2 = menu();
    state.view = 'library'; state.fiche = null; render();
    await new Promise(x => setTimeout(x, 300));
    const carte = !!document.querySelector('[data-openshared]');
    const carteTxt = (document.querySelector('.ls-card') || {}).textContent || '';
    const btn = document.querySelector('button[data-openshared]');
    if (btn) btn.click();
    await new Promise(x => setTimeout(x, 400));
    return { ok, m1, m2, carte, carteTxt,
      retourVue: state.view, retourTitre: state.fiche && state.fiche.title,
      partagee: state.fiche === Runtime.fiche };
  });
  t('le miroir s\'ouvre (session non stockée)', r.ok === true, JSON.stringify(r).slice(0, 120));
  t('l\'aide REÇUE : ni export, ni duplication, ni édition au menu',
    !/Exporter|Dupliquer|Modifier/.test(r.m1), r.m1.slice(0, 160));
  t('… mais « Par l\'écran » et « Quitter le partage »',
    /Par l’écran/.test(r.m1) && /Quitter le partage/.test(r.m1), r.m1.slice(0, 160));
  t('sur SA PROPRE aide : le retour à la session partagée est au menu',
    /Revenir à la session partagée/.test(r.m2), r.m2.slice(0, 160));
  t('… sans « Partager la session » (un invité ne devient pas hôte)',
    !/Partager la session/.test(r.m2), r.m2.slice(0, 160));
  t('… et l\'export de SA propre aide reste là (rangée « Exporter… », A964)', /Exporter…/.test(r.m2), r.m2.slice(0, 200));
  t('l\'accueil porte la carte de la session reçue', r.carte && /Miroir|partagée/.test(r.carteTxt),
    r.carteTxt.slice(0, 80));
  t('« Reprendre » ramène sur l\'aide reçue', r.retourVue === 'read' && r.partagee
    && r.retourTitre === 'Aide reçue X', JSON.stringify({ v: r.retourVue, t: r.retourTitre }));
  /* L'INVITÉ EN LIGNE/DIRECT (v5.14.18, signalé : « une autre de ses aides est cochable comme
     si une session était démarrée ») : sur SA propre aide, parcours INERTE et bouton Démarrer ;
     sur la fiche PARTAGÉE, la rangée « Montrer à un autre écran » (relais optique). */
  const r3 = await page.evaluate(async () => {
    _slMirror = null; _shParked = null;
    const fh = Object.assign(JSON.parse(JSON.stringify(fiches[0])),
      { id: 'fiche-hote-2', title: 'Aide reçue Y' });
    Share.mode = 'guest'; Share.status = 'active'; Share.me = 'g1';
    Share.fiche = sharePayload(fh); Share.fold = { sessId: 'sess-hote-2' };
    openSharedFiche();
    await new Promise(x => setTimeout(x, 350));
    const menu = () => { try { _moreBuild(); } catch (e) {}
      return (_moreRows || []).map(r => r === 'sep' ? '' : r.label).join(' | '); };
    const mShared = menu();
    openRead(fiches[0].id);
    await new Promise(x => setTimeout(x, 400));
    return { mShared, entree: !!document.getElementById('sessStart'),
      cochables: document.querySelectorAll('[data-ck]').length,
      /* v5.14.19 : le CHROME de crise ne suit pas l'invité sur ses aides. */
      bande: (() => { const b = document.getElementById('crisisBand');
        return !!(b && !b.hidden && b.classList.contains('inv')); })(),
      bodyCrise: document.body.classList.contains('crisis-live'),
      scribe: document.body.classList.contains('share-scribe') };
  });
  t('la fiche PARTAGÉE d\'un invité en ligne offre le relais « Montrer à un autre écran »',
    /Montrer à un autre écran/.test(r3.mShared) && !/Exporter/.test(r3.mShared),
    r3.mShared.slice(0, 160));
  t('SA propre aide garde son entrée — parcours inerte, zéro coche fantôme',
    r3.entree === true && r3.cochables === 0, JSON.stringify(r3));
  t('… et le CHROME de crise ne le suit pas (bandeau, crisis-live, bridage scribe)',
    !r3.bande && !r3.bodyCrise && !r3.scribe, JSON.stringify(r3));
  await page.close();
});


/* ═══ v5.14.20 — LE DÉPART DE L'INVITÉ NE CRIE QUE S'IL Y A DU NON-TRANSMIS ═══
   Demandé : « affiche les actions non transmises — UNIQUEMENT si elles ne l'ont pas été,
   sinon la fenêtre habituelle ». La vérité est la FILE : vide → dialogue ordinaire ;
   pleine → l'avertissement détaille (coches, repères, compteurs, minuteurs). */
await sec('v5.14.20 · départ invité : avertissement seulement si non-transmis', async () => {
  const page = await br.newPage({ viewport: { width: 390, height: 844 } });
  await page.goto(`http://localhost:${port}/index.html`);
  await amorce(page);
  const r = await page.evaluate(async () => {
    Share.mode = 'guest'; Share.status = 'active'; Share.me = 'g'; Share._q = [];
    let msg = null; confirmDlg = async m => { msg = m; return false; };
    await quitShare(); const vide = msg;
    Share._q = [{ kind: 'check', payload: {} }, { kind: 'mark', payload: {} },
      { kind: 'counter', payload: {} }, { kind: 'timer_arm', payload: {} }];
    await quitShare(); const plein = msg;
    Share._q = []; Share.mode = 'off'; Share.status = 'off';
    return { vide, plein };
  });
  t('file vide : la fenêtre HABITUELLE, sans avertissement', !/\u26a0|transmis/.test(r.vide),
    r.vide.slice(0, 100));
  t('file pleine : l\'avertissement détaille ce qui serait perdu',
    /1 coche, 1 rep\u00e8re, 1 compteur, 1 minuteur/.test(r.plein) && /perdus/.test(r.plein),
    r.plein.slice(0, 160));
  await page.close();
});

const bilanSec = sec.bilan();
await br.close(); srv.close();
console.log(`\n${ok}/${ok + ko} contrôles partage OK` + (ko ? ` — ${ko} ÉCHEC(S)` : '')
  + (bilanSec.partiel ? ` — PARTIEL (${bilanSec.joues}/${bilanSec.total} sections)` : ''));
process.exit(ko ? 1 : 0);
