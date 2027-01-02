/* SOCLE COMMUN DES HARNAIS (v4.45.0) — serveur statique + choix du moteur.
 *
 * POURQUOI. Les onze harnais recopiaient le même serveur statique et la même table MIME : 90
 * occurrences redondantes sur 1 442 lignes. Ce n'est pas la duplication qui coûte, c'est ce
 * qu'elle produit — la DIVERGENCE avait déjà commencé, `audit-lecteur.mjs` étant le seul dont la
 * table MIME omettait `.ico`. Une copie qui dérive dans un harnais fait mesurer autre chose que
 * ce que mesurent les dix autres, sans que rien ne le signale.
 *
 * ET SURTOUT. Les onze lançaient `chromium.launch()` EN DUR. Or `npm test` tourne sur deux
 * moteurs depuis v4.34.0, précisément parce qu'iOS Safari est la cible principale déclarée et
 * qu'un comportement WebKit peut couper l'écran sans qu'aucune mesure ne le voie (dossier « bande
 * basse iOS »). Les harnais, eux, n'auditaient QUE Blink : la cible principale n'était couverte
 * par aucun d'eux. Le moteur se choisit désormais par `AC_ENGINE` :
 *
 *     npm run audit                    → chromium (défaut, inchangé)
 *     AC_ENGINE=webkit npm run audit   → WebKit, la cible iOS
 *
 * Le défaut reste chromium pour que rien ne change sans décision : passer WebKit en défaut, ou
 * jouer les deux systématiquement, se décide en connaissant le coût (le temps d'audit double) et
 * les écarts réels — qu'on peut enfin mesurer.
 */
import { createServer } from 'node:http';
import { readFile } from 'node:fs/promises';
import { extname } from 'node:path';
import * as pw from 'playwright';

export const ROOT = decodeURIComponent(new URL('../', import.meta.url).pathname);

/* Table MIME — SOURCE UNIQUE. `.ico` en fait partie : son absence dans une copie faisait servir
   le favicon en `application/octet-stream`, ce qui ne casse rien de visible mais suffit à faire
   diverger un harnais des autres. */
const MIME = {
  '.html': 'text/html', '.js': 'text/javascript', '.json': 'application/json',
  '.webmanifest': 'application/manifest+json', '.png': 'image/png',
  '.svg': 'image/svg+xml', '.ico': 'image/x-icon',
};

/* Serveur statique du dépôt, sur un port libre. Rend { port, srv } — les harnais gardent la main
   sur la fermeture, qu'ils font déjà tous (`srv.close()`), pour ne rien changer à leur structure. */
export async function serveApp() {
  const srv = createServer(async (q, r) => {
    try {
      let p = decodeURIComponent(q.url.split('?')[0]);
      if (p === '/') p = '/index.html';
      if (p.split(/[\\/]/).includes('..')) throw new Error('hors dépôt');   // A675 : jamais hors du dépôt
      const b = await readFile(ROOT + p.replace(/^\/+/, ''));
      r.writeHead(200, { 'content-type': MIME[extname(p)] || 'application/octet-stream' });
      r.end(b);
    } catch { r.writeHead(404); r.end('nf'); }
  });
  const port = await new Promise(r => srv.listen(0, '127.0.0.1', () => r(srv.address().port))   /* A675 : boucle locale SEULE — sans hôte, Node écoute sur toutes les interfaces, et le serveur de test était joignable du réseau */);
  return { port, srv };
}

/* Moteur choisi par AC_ENGINE (chromium par défaut). Un nom inconnu ÉCHOUE bruyamment : une faute
   de frappe qui retomberait silencieusement sur chromium ferait croire à un audit WebKit vert. */
export function moteur() {
  const nom = (process.env.AC_ENGINE || 'chromium').toLowerCase();
  if (!['chromium', 'webkit', 'firefox'].includes(nom)) {
    console.error(`harness : AC_ENGINE="${process.env.AC_ENGINE}" inconnu (chromium | webkit | firefox).`);
    process.exit(1);
  }
  const eng = pw[nom];
  return { ...eng, name: () => eng.name(), launch: async (o) => {
    /* AC_CHROMIUM (v5.111) : le même repli que `run-tests.mjs` — un Chromium déjà présent quand la
       révision attendue par Playwright n'est pas téléchargée (session distante, CI). */
    if (nom === 'chromium' && process.env.AC_CHROMIUM) o = { ...(o || {}), executablePath: process.env.AC_CHROMIUM };
    const br = await eng.launch(o);
    const nP = br.newPage.bind(br), nC = br.newContext.bind(br);
    br.newContext = async (...a) => { const c = await nC(...a); await c.addInitScript(installeCalme); return c; };
    br.newPage = async (...a) => { const p = await nP(...a); await p.addInitScript(installeCalme); return p; };
    return br; } };
}

/* Nom du moteur, pour que les harnais puissent l'afficher dans leur en-tête — un résultat qui ne
   dit pas sur quel moteur il a été obtenu n'est pas interprétable. */
export const NOM_MOTEUR = (process.env.AC_ENGINE || 'chromium').toLowerCase();

/* CONSTRUIRE DES ITEMS v4 DANS UNE FIXTURE DE HARNAIS (v5.0.0, étape D).
   Les fixtures sont bâties côté Node, où les fonctions de l'application n'existent pas ; et depuis
   que le modèle est v4, un bloc ne peut plus être décrit par un tableau de chaînes. Ce helper fait
   la même lecture que `v4MakeItem` : le préfixe de registre devient `level`, « :: » sépare le
   challenge de la réponse attendue. `migrate` posera les identités. */
export const items = arr => (arr || []).map(s => {
  const t = String(s || '');
  const level = /^\s*(⚠|!)/.test(t) ? 3 : (/^\s*△/.test(t) ? 2 : 1);
  const nu = t.replace(/^\s*(⚠️?|!|△)\s*/, '');
  const i = nu.indexOf('::');
  return i < 0 ? { do: nu.trim(), expect: '', level }
               : { do: nu.slice(0, i).trim(), expect: nu.slice(i + 2).trim(), level };
});

/* ══ GESTES PARTAGÉS D'AMORÇAGE (v5.0.0) ══════════════════════════════════════════════════════
 *
 * POURQUOI. Les dix-sept harnais recopiaient chacun le même trajet — « Commencer » → « Ajouter
 * les fiches d'exemple » → ouvrir une fiche par `.card-open` → `#sessStart` — et les copies
 * avaient DÉJÀ divergé sur leurs délais (120/350 ms ici, 150/400 là, 200/700 ailleurs) : la même
 * dérive que le serveur statique avant ce socle (v4.45.0), et que toute liste tenue en double
 * (`MUTE_SEL`, les placards…). Un changement du flux d'accueil coûtait jusqu'à dix-sept éditions.
 *
 * CE QUE CES GESTES NE CHANGENT PAS : le POINT D'ENTRÉE. La doctrine « une sonde ouvre par le
 * vrai point d'entrée, elle ne reconstruit jamais l'état » (v4.40.0) est tenue à l'identique —
 * on clique les vrais boutons ; seul l'ENDROIT où c'est écrit change (une copie au lieu de 17).
 *
 * ET CE QU'ILS AMÉLIORENT : les délais fixes deviennent des attentes sur CONDITIONS RÉELLES
 * (waitForFunction), donc ni trop courts sous charge (un pool parallèle d'audit-run.mjs affame
 * le CPU) ni payés à vide sur machine rapide. Un geste qui n'aboutit pas ÉCHOUE bruyamment au
 * timeout de Playwright au lieu de laisser la sonde mesurer un écran à moitié construit.
 */

/* ══ CIBLAGE PAR SECTION ET TRANCHES (v5.4.4) ═════════════════════════════════════════════════
 *
 * POURQUOI. La boucle d'itération payait le harnais ENTIER pour confirmer UN témoin corrigé :
 * doctrine = 216,7 s mesurées pour 51 sections indépendantes (~4,3 s chacune), donc corriger puis
 * confirmer une section coûtait ~40 fois son prix. Et la passe complète avait doctrine pour temps
 * mural À LUI SEUL (le pool absorbe les 19 autres pendant qu'il tourne) : la seule façon de
 * raccourcir la passe sans toucher une sonde est de le DÉCOUPER en tranches parallélisables.
 *
 * CE QUE ÇA NE CHANGE PAS : les sondes, leurs seuils, leur ordre. `sec(nom, fn)` enveloppe chaque
 * bloc déjà autonome (seul état partagé mesuré avant refonte : les compteurs ok/ko) ; sans
 * argument, tout tourne comme avant, dans le même ordre, avec les mêmes en-têtes.
 *
 * LES GARDE-FOUS, les mêmes que la passe PARTIELLE d'audit-run (non négociables) :
 *   - un ciblage s'ANNONCE (« PASSE PARTIELLE — j/N sections ») et marque le bilan final ;
 *   - un --grep sans AUCUNE correspondance ÉCHOUE bruyamment en listant les sections connues
 *     (une faute de frappe qui lancerait une passe vide aurait l'air verte) ;
 *   - chaque exécution imprime une ligne machine `##SEC joues=j total=N [tranche=k/n]` :
 *     audit-run VÉRIFIE que la somme des tranches couvre le total — une tranche qui perdrait des
 *     sections serait une troncature silencieuse, le défaut que ce dépôt refuse partout.
 *
 * Usage dans un harnais à sections :
 *     const sec = secRunner();
 *     await sec('ECAM · constance positionnelle du quai', async () => { … });
 *     const bilan = sec.bilan();   // imprime ##SEC (+ l'annonce PARTIELLE) et rend {joues,total,partiel}
 *
 *     node scripts/audit-doctrine.mjs --grep quai      → les seules sections dont le nom matche
 *     node scripts/audit-doctrine.mjs --shard 2/4      → une section sur quatre (modulo, ordre gardé)
 *
 * TRANCHES ÉQUILIBRÉES (v5.39.2). Le modulo laissait doctrine 3/4 à 168 s contre 95 (les lourdes
 * tombaient ensemble). audit-run passe désormais, avec --shard, un PLAN `AC_PLAN` = {n, affect:
 * {nom: k}} calculé sur les durées ⏱ de la passe précédente ; une section absente du plan
 * (nouvelle, renommée) retombe sur le modulo. Chaque section reste donc jouée par UNE tranche et
 * une seule — le contrôle ##SEC d'audit-run le vérifie comme avant. Les 155 sections de doctrine
 * et partage ont été jouées SEULES avant ce changement (toutes vertes) : l'ordre de regroupement ne
 * change aucun verdict. Sans AC_PLAN (CI, premier passage, lancement à la main), rien ne change.
 */
function planArg(tranche) {
  const brut = process.env.AC_PLAN;
  if (!brut || !tranche) return null;
  let p;
  try { p = JSON.parse(brut); } catch { console.error('AC_PLAN illisible (JSON attendu).'); process.exit(1); }
  if (!p || p.n !== tranche.n || !p.affect || typeof p.affect !== 'object'
      || Object.values(p.affect).some(k => !Number.isInteger(k) || k < 1 || k > p.n)) {
    console.error(`AC_PLAN incohérent avec --shard ${tranche.k}/${tranche.n}.`); process.exit(1);
  }
  return p.affect;
}
export function trancheArg() {
  const argv = process.argv.slice(2);
  const i = argv.indexOf('--shard');
  if (i < 0) return null;
  const m = /^([1-9]\d*)\/([1-9]\d*)$/.exec(argv[i + 1] || '');
  if (!m || +m[1] > +m[2]) { console.error('--shard attend k/n avec 1 ≤ k ≤ n (ex. 2/4).'); process.exit(1); }
  return { k: +m[1], n: +m[2] };
}

export function grepArg() {
  const argv = process.argv.slice(2);
  const i = argv.indexOf('--grep');
  if (i < 0) return null;
  if (!argv[i + 1]) { console.error('--grep attend un motif (testé insensible à la casse sur le nom de section).'); process.exit(1); }
  return new RegExp(argv[i + 1], 'i');
}

export function secRunner() {
  const grep = grepArg(), tranche = trancheArg(), plan = planArg(tranche);
  let idx = 0, joues = 0;
  const noms = [];
  async function sec(nom, fn) {
    const i = idx++; noms.push(nom);
    if (grep && !grep.test(nom)) return;
    if (tranche) {
      const k = plan && Object.hasOwn(plan, nom) ? plan[nom] : (i % tranche.n) + 1;
      if (k !== tranche.k) return;
    }
    joues++;
    console.log('\n══ ' + nom + ' ══');
    const t0 = Date.now();
    await fn();
    // Durée par section : c'est elle qui dit où va le temps mural d'une tranche (lot v5.24.2).
    console.log(`   ⏱ ${((Date.now() - t0) / 1000).toFixed(1)} s`);
  }
  sec.bilan = () => {
    if ((grep || tranche) && !joues) {
      console.error('\n✗ ciblage sans AUCUNE section correspondante — sections connues :\n  · ' + noms.join('\n  · '));
      process.exit(1);
    }
    console.log(`##SEC joues=${joues} total=${idx}` + (tranche ? ` tranche=${tranche.k}/${tranche.n}` : '') + (plan ? ' plan=durées' : ''));
    if (grep || tranche) console.log(`⚠ PASSE PARTIELLE — ${joues}/${idx} sections` +
      (tranche ? ` (tranche ${tranche.k}/${tranche.n})` : '') + ' ; le harnais entier reste dû avant commit.');
    return { joues, total: idx, partiel: !!(grep || tranche) };
  };
  return sec;
}

/* ATTENDRE QUE L'ÉCRAN SE POSE, AU LIEU D'UNE DURÉE (A564). `__acCalme(max)`, dans la page, rend la main dès
   que TOUT ce qui peut encore changer l'écran s'est tu :
     · une image au moins peinte (deux rAF), et AUCUNE mutation du DOM depuis 80 ms ;
     · aucun minuteur de l'app (`setTimeout`) dont l'échéance tombe avant le plafond — anti-rebonds, re-rendus
       différés : ils ne mutent le DOM qu'APRÈS, 80 ms de calme ne les verraient pas venir ;
     · aucun `requestAnimationFrame` en attente, aucune transaction IndexedDB ouverte, aucun `fetch` en vol —
       sous charge, une écriture lente laisserait passer 80 ms de silence AVANT son effet ;
     · aucune animation FINIE en cours sur un ÉLÉMENT. Ignorées : l'animation infinie (halo d'alarme : elle ne
       finira jamais) et celle d'un PSEUDO-élément (anneau d'ouverture `sd-ring`, A493 : 0,8 s + 3 × 1,3 s sur un
       ::after) — aucune sonde ne mesure une boîte de pseudo, et elle ne déplace aucun élément mesuré.
   PLAFOND = l'ancienne durée fixe : `calme(600)` à la place de `w(600)` ne rend jamais une sonde plus lente, ni ne
   la fait lire plus tard qu'avant.
   CE QU'ELLE NE REMPLACE PAS, et qui reste une durée : une attente d'HORLOGE (garde de 700 ms, tick de 300 ms d'un
   `setInterval` — non suivi, il est perpétuel —, seconde d'un minuteur, fenêtre du geste local d'A474, minute qui
   passe), et l'attente qui précède un témoin NÉGATIF (« rien n'a bougé ») sans témoin de cas rencontré.
   POSÉE AVANT TOUT CODE DE L'APP, sur toute page de tout harnais : `moteur().launch()` rend un navigateur dont
   `newPage`/`newContext` ajoutent ce script d'initialisation (Playwright l'injecte hors CSP). */
function installeCalme() {
  if (window.__acCalme) return;
  const sT = window.setTimeout.bind(window), cT = window.clearTimeout.bind(window);
  const rAF = window.requestAnimationFrame.bind(window), cAF = window.cancelAnimationFrame.bind(window);
  const dus = new Map(), rafs = new Set(); let idb = 0, net = 0;
  window.setTimeout = function (fn, ms, ...a) {
    const id = sT(function () { dus.delete(id); return typeof fn === 'function' ? fn.apply(this, a) : undefined; }, ms, ...a);
    dus.set(id, performance.now() + (+ms || 0)); return id; };
  window.clearTimeout = id => { dus.delete(id); return cT(id); };
  window.requestAnimationFrame = fn => { const id = rAF(t => { rafs.delete(id); return fn(t); }); rafs.add(id); return id; };
  window.cancelAnimationFrame = id => { rafs.delete(id); return cAF(id); };
  try {
    const tx = IDBDatabase.prototype.transaction;
    IDBDatabase.prototype.transaction = function (...a) {
      const t = tx.apply(this, a); idb++; let fini = false;
      const f = () => { if (!fini) { fini = true; idb--; } };
      t.addEventListener('complete', f); t.addEventListener('abort', f); t.addEventListener('error', f); return t; };
  } catch (e) {}
  if (window.fetch) { const fe = window.fetch.bind(window);
    window.fetch = (...a) => { net++; const p = fe(...a); p.then(() => net--, () => net--); return p; }; }
  const tourne = a => { try { return a.playState === 'running' && a.effect && !a.effect.pseudoElement
    && a.effect.getComputedTiming().iterations !== Infinity; } catch (e) { return false; } };
  /* A1627 : sortir comme un auteur qui garde son travail. Au premier niveau d'un éditeur modifié, la croix pose une question :
     on sort par « Enregistrer » ; partout ailleurs, par le bouton de retour. */
  window.__acSortir = () => { const b = document.getElementById('hdrBack');
    const d = state.view === 'edit' ? state.draft : state.view === 'protocolEdit' ? state.pdraft : null;
    const change = d && b.classList.contains('croix') && (!_edOrig || edSig(d) !== _edOrig.sig);
    const fin = document.getElementById('hdrFin');
    (change && fin.textContent === 'Enregistrer' ? fin : b).click();   // dans l'atelier, la croix garde tout à part sans rien demander
    setTimeout(() => { if (confirmModal.classList.contains('on') && !document.getElementById('confirmAlt').hidden) document.getElementById('confirmYes').click(); }, 150); };   // sans titre : « Garder en brouillon »
  window.__acCalme = (max, q = 80) => new Promise(res => {
    const t0 = performance.now(), fin = t0 + max; let last = t0, peint = false;
    const mo = new MutationObserver(() => { last = performance.now(); });
    mo.observe(document, { subtree: true, childList: true, attributes: true, characterData: true });
    rAF(() => rAF(() => { peint = true; }));
    const minuteur = () => { for (const d of dus.values()) if (d <= fin) return true; return false; };
    const tic = () => {
      const now = performance.now();
      const motif = { mutation: now - last < q, minuteur: minuteur(), raf: rafs.size > 0, idb: idb > 0, net: net > 0,
        animation: document.getAnimations().some(tourne) };
      const occupe = !peint || Object.values(motif).some(Boolean);
      if (now >= fin || !occupe) {
        /* Relevé du motif quand le plafond est atteint (mesure seulement, jamais lu pour un verdict) : une attente
           qui bute toujours sur son plafond n'a rien gagné, et c'est lui qui dit pourquoi. */
        window.__acCalmeMotif = now >= fin ? motif : null;
        mo.disconnect(); res(); }
      else sT(tic, 16);
    };
    sT(tic, 16);
  });
}
/* Repli pour une page créée hors de `moteur().launch()` : poser `__acCalme` après coup (les minuteurs déjà
   armés lui échappent alors — d'où l'injection à la création, qui est la règle). */
export async function poserCalme(page) {
  try { await page.evaluate(installeCalme); } catch (e) {}
}
/* Côté Node : `await calme(page, 600)` à la place de `page.waitForTimeout(600)`. */
export async function calme(page, max) {
  try { await page.evaluate(m => window.__acCalme ? window.__acCalme(m) : new Promise(r => setTimeout(r, m)), max); }
  catch (e) { await page.waitForTimeout(max); }
}

/* LES DEUX EXEMPLES ONT UN AN, QUEL QUE SOIT LE JOUR DU BANC : livrés « validés 2025-01 » pour 24 mois, ils sont échus
   depuis le 1er janvier 2027, et neuf témoins qui comptent les échéances sont passés au rouge ce jour-là sans qu'une
   ligne ait changé. La date est posée À LA SOURCE (`seed`, `seed2`), donc elle est aussi celle du disque après un
   rechargement ; les témoins de « À revérifier » datent eux-mêmes leur aide. À appeler AVANT d'ajouter les exemples. */
export async function exemplesDunAn(page) {
  await page.evaluate(() => {
    const d = new Date(), an = (d.getFullYear() - 1) + '-' + String(d.getMonth() + 1).padStart(2, '0');
    const date = f => { f.validatedAt = an; return f; }, s1 = seed, s2 = seed2;
    seed = c => date(s1(c)); seed2 = c => date(s2(c));
  });
}

/* Traverser l'écran de bienvenue et poser les fiches d'exemple. Prérequis : `page.goto` déjà
   fait par le harnais (les URL et viewports varient). Rendu final attendu : l'accueil avec au
   moins une rangée ouvrable. */
export async function amorce(page) {
  /* BANC HERMÉTIQUE (v5.14.19) : la sonde de joignabilité du sélecteur de mode interroge le
     VRAI serveur — une porte de commit ne dépend jamais du réseau du poste. Ici, joignable. */
  try { await page.evaluate(() => { window.__acNetOk = true; }); } catch (e) {}
  await poserCalme(page);
  await page.waitForFunction(() => !document.querySelector('.boot-load'));
  await exemplesDunAn(page);
  const parExemples = await page.evaluate(() => {
    /* v5.30 : l'écran de bienvenue propose « Découvrir avec 2 exemples » (ajoute les fiches
       d'exemple et ferme) ; l'ancienne porte « Commencer » reste comprise. */
    const b = [...document.querySelectorAll('button')].find(x => /Découvrir avec 2 exemples|Commencer/.test(x.textContent));
    if (b) b.click();
    return !!b && /Découvrir avec 2 exemples/.test(b.textContent);
  });
  /* v5.39.11 (A439) — LA PORTE « EXEMPLES » A DÉJÀ AJOUTÉ LES FICHES : on attend qu'elles soient
     là, on ne cherche PAS le bouton « Ajouter les fiches d'exemple ». L'ajout est asynchrone
     (deux écritures IndexedDB) et, pendant ce temps, l'accueil derrière affiche encore ce bouton :
     sous charge, l'amorçage le trouvait et ajoutait les exemples une SECONDE fois (mesuré à
     CPU ÷6 : 4 lancements sur 6 finissaient à 4 fiches ; vu dans la passe complète sous charge,
     section A129 « avant 2/0 · pendant 4/0 »). */
  if (parExemples) {
    await page.waitForFunction(() => typeof fiches !== 'undefined' && fiches.length >= 2
      && !!document.querySelector('.card-open'));
    await repertoire(page);
    return;
  }
  /* A908 : l'accueil n'a plus de bandeau « Besoin d'exemples ? » (#seedAdd). Le vrai point d'entrée qui reste, hors
     premier lancement, est Moi › « Revoir l'accueil » : on rouvre la bienvenue et on prend sa porte des exemples. */
  await page.evaluate(() => {
    if (document.querySelector('.card-open')) return;
    if (typeof openWelcome === 'function') openWelcome();
    const s = document.getElementById('welcomeSeed');
    if (s && !s.hidden) s.click();
  });
  await page.waitForFunction(() => typeof fiches !== 'undefined' && fiches.length > 0
    && !!document.querySelector('.card-open'));
  await repertoire(page);
}

/* A911 — L'ACCUEIL EST LE LANCEUR DÈS LE PREMIER ÉLÉMENT (`LANCEUR_SEUIL` = 0). Les témoins écrits contre
   l'accueil-RÉPERTOIRE (rangées, rangement, feuille « Affichage », sélection, collections) le mesuraient sur les deux
   exemples, sous l'ancien seuil de 20. Ils gardent leur objet : le répertoire existe toujours, il se montre dès que le
   seuil est relevé — ce que A606 faisait déjà pour les grands jeux (`LANCEUR_SEUIL=1e9`). L'amorçage le relève donc ;
   le lanceur PAR DÉFAUT a son témoin propre, hors `amorce()` (audit-doctrine, section T13), et les sections qui
   mesurent le lanceur le posent elles-mêmes à 0. */
async function repertoire(page) {
  /* … et ils partent d'un accueil SANS épingle : depuis A911 les exemples arrivent à l'Accès direct, et un témoin qui
     épingle pour mesurer (étoiles, tuiles, comptes de rangées) les désépinglerait. L'état réel du premier jour —
     lanceur, deux exemples épinglés — a son témoin propre, hors `amorce()`. */
  /* A1025/A1032 — … et d'une veille ACTIVÉE : elle est éteinte à l'installation, or les témoins de la veille la
     mesurent en marche (recherche, lecture, réglages). Même arbitrage que le seuil du lanceur : l'amorçage l'active,
     sans dater le réglage (`_veilleCfg0` suit) ; l'état par défaut — éteinte, zéro requête — a son témoin propre, hors
     `amorce()` (audit-doctrine, section A1025). */
  await page.evaluate(() => { LANCEUR_SEUIL = 1e9; pins = []; try { localStorage.setItem(spaceKey('ac-pins'), '[]'); } catch (e) {}
    if (typeof veille !== 'undefined' && !veille.on) { veille.on = true; _veilleCfg0 = veilleCfg(veille); }
    if (state.view === 'library' || state.view === 'home') render(); });
  await page.waitForFunction(() => !!document.querySelector('.card-open'));
}

/* A1173 — L'ACR D'EXEMPLE REVIENT « UN PASSAGE SUR 2 » (il revenait « à l'échéance » jusqu'à la v6.15.2). Les témoins
   écrits contre « à l'échéance » sur cet exemple (A382, A569, A570, A391) gardent leur objet — ce réglage existe
   toujours et l'Anaphylaxie le porte — : ils le reposent ici, APRÈS `amorce()` et AVANT d'ouvrir l'aide. Le réglage
   par défaut de l'exemple a son témoin propre (audit-doctrine, section A1173-A1174). */
export async function acrEcheance(page) {
  await page.evaluate(() => { fiches.forEach(f => { (f.items || []).forEach(it => { if (it.repeat === 'pass') { it.repeat = 'due'; delete it.every;
      /* A1176 : l'exemple COMPTE désormais la dose (le compteur relance le minuteur) ; le réglage d'avant LANÇAIT le minuteur. */
      const c = (f.counters || []).find(x => x.id === it.counts);
      if (c && c.timerId) { it.starts = c.timerId; delete it.counts; c._av = 1; } } });
    (f.counters || []).forEach(c => { if (c._av) { delete c._av; delete c.timerId; } }); }); });
}

/* A1178 — LE VOLET SOUS LA CAPSULE, pour les sections qui le mesurent. Depuis la v6.17.1, une aide qui compte un geste
   ouvre la Conduite en PLEIN ÉCRAN au téléphone (`cdOn`) : les deux aides d'exemple en comptent, et le volet accroché à
   la capsule ne se voit plus que sur une aide sans compteur. Ces sections gardent l'aide d'exemple et neutralisent le
   seul prédicat — à rappeler après chaque rechargement (une déclaration de fonction du script le repose). */
export async function voletCapsule(page) { await page.evaluate(() => { window.cdOn = () => false; }); }

/* Ouvrir une fiche par son bouton-titre `.card-open` — le sélecteur que la doctrine protège
   (« quatorze harnais ouvrent une fiche par ce sélecteur »). `motif` : RegExp ou chaîne testée
   sur le libellé. Aucune rangée ne correspond → échec BRUYANT, jamais un écran d'accueil mesuré
   en croyant mesurer une fiche. */
export async function ouvrirFiche(page, motif) {
  const src = motif instanceof RegExp ? motif.source : String(motif);
  await page.evaluate((s) => {
    const re = new RegExp(s, 'i');
    const c = [...document.querySelectorAll('.card-open')].find(x => re.test(x.textContent));
    if (!c) throw new Error(`ouvrirFiche : aucune rangée ne correspond à /${s}/i`);
    c.click();
  }, src);
  await page.waitForFunction(() => document.body.classList.contains('view-read'));
}

/* Presser « Démarrer » (`#sessStart` — « Confirmé — démarrer la session » avant A962) et attendre que la session ait
   RÉELLEMENT démarré (`Runtime.started`) — c'est la mesure qui distingue le vrai point d'entrée
   d'un état reconstruit (v4.40.0 : Runtime.started=false quand on court-circuite openRead). */
export async function demarrerSession(page) {
  await page.evaluate(() => {
    const b = document.getElementById('sessStart');
    if (!b) throw new Error('demarrerSession : #sessStart introuvable (fiche non ouverte ?)');
    b.click();
  });
  await page.waitForFunction(() => typeof Runtime !== 'undefined' && !!Runtime.started);
  // Deux rAF : laisser retomber le re-rendu de démarrage avant que la sonde ne mesure.
  await page.evaluate(() => new Promise(r => requestAnimationFrame(() => requestAnimationFrame(r))));
}

/* A517 — OUVRIR LA RECHERCHE PAR SON VRAI GESTE. Sous la barre d'onglets du téléphone, le champ de l'accueil
   n'existe qu'une fois la recherche OUVERTE (le rond de la barre) ; ailleurs il est toujours là. Idempotent :
   à appeler avant chaque frappe dans #q. `remplir` = ouvrir puis taper (page.fill). */
/* A521 : dans l'éditeur, un bloc s'ouvre SUR SA PAGE par sa rangée de structure (liste du fil ou colonne) —
   le vrai geste ; sans `bid`, le premier bloc d'étapes. */
export async function ouvrirBloc(page, bid) {
  await page.evaluate(async id=>{id=id||(document.querySelector('.ed-pec .blk:not(.blk-dec)')||{dataset:{}}).dataset.bid;
    /* A997 (lot v6.5) : au téléphone, une section ouverte masque la liste du Parcours — on revient d'abord au sommaire. */
    if(typeof edSecSet==='function'&&state.edSec&&!state.edFocus){edSecSet(null);await new Promise(x=>setTimeout(x,150));}
    const r=[...document.querySelectorAll('.esl-row[data-edgo],.eds-row[data-edgo]')].find(x=>x.dataset.edgo===id&&x.offsetParent);
    if(r)r.click();await new Promise(x=>setTimeout(x,250));},bid||null);
}
/* A988 : au téléphone le champ de recherche est en tête de l'accueil et des Bibliothèques — rien à « ouvrir » ; depuis un
   autre lieu (Suivi, Moi), `tbSearchOpen` y ramène, comme le lien d'application. */
export async function ouvrirRecherche(page) {
  const ferme = await page.evaluate(() => document.documentElement.classList.contains('tabnav')
    && !document.documentElement.classList.contains('tb-q'));
  if (ferme) { await page.evaluate(() => tbSearchOpen()); await page.waitForTimeout(150); }
}
export async function remplir(page, v) { await ouvrirRecherche(page); await page.fill('#q', v); }
