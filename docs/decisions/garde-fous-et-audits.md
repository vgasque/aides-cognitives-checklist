# Garde-fous et audits — le détail (extrait d'AGENTS.md, v5.57.2)

> Contenu repris **À L'OCTET** depuis la section « Avant chaque commit » d'AGENTS.md (même patron
> que le découpage v5.10.3) — aucune réécriture. Ces paragraphes restent **NORMATIFS** : ils portent
> l'histoire et la raison de chaque garde-fou et de chaque piège de harnais. AGENTS.md garde la
> **procédure** (commandes, ordre, pièges à ne pas oublier) et renvoie ici pour le pourquoi.
> Empreinte du bloc extrait : sha256:052b1f8fe622.
>
> ⚠ Les chiffres de ce texte sont ceux de leur date (« dix-huit harnais », « onze harnais »…) :
> la liste à jour des contrôles est le script `check` de `package.json`, celle des harnais le
> tableau `HARNAIS` de `scripts/audit-run.mjs`.

## Avant chaque commit
- `npm run check` — garde-fous sans dépendance : **syntaxe** des scripts inline (attrape les
  templates mal fermés) **ET DE LA FEUILLE DE STYLE** (v4.74.2 — commentaires jamais imbriqués et
  tous fermés, accolades équilibrées, chaînes retirées d'abord). Ce dernier volet existe parce que
  le contrôle ne regardait que du JavaScript, alors qu'une erreur de parse CSS est aussi grave et
  BEAUCOUP plus silencieuse : un fermeur de commentaire en trop laisse du texte à nu, et le parseur,
  pour se resynchroniser, **AVALE LA RÈGLE SUIVANTE**. C'est arrivé deux fois de suite sur des
  commentaires coupés en deux, et la seconde fois **la v4.74.0 a livré un correctif mort** — la
  règle `.hs-wrap>.hs-row:hover` était mangée depuis sa publication, `npm run check` vert de bout en
  bout. Corollaire de méthode : après toute édition du CSS, ne pas se fier au vert de `check-colors`
  et `check-type`, qui travaillent au motif et ne voient pas une règle disparue. Puis **couleurs** (`check-colors.mjs`, cf. Conventions), **échelle
  typographique** (`check-type.mjs`, v4.71.1 — sept paliers, exemptions nommées et motivées),
  **polices** (`check-fonts.mjs`, v5.6 — trois familles embarquées, trois tokens ; une
  `font-family` écrite en clair est SILENCIEUSE, cf. A22),
  **espacement** (`check-space.mjs`, v5.0.0 — 1 356 déclarations, échelle fermée à 21 valeurs,
  migration à ≤ 1 px de déplacement : c'était la moitié du système sans aucun garde-fou),
  **rayons** (`check-radius.mjs`, v5.0.0 — dix-neuf valeurs distinctes pour trois tokens, ramenées
  à sept), et `check-type` couvre désormais AUSSI la bande d'AFFICHAGE (≥ 20 px : 20 · 24 · 26 ·
  34 · 40) **ET la liste « 16 px tactile » (v5.4.0, signalé à l'usage iPhone : « quand on clique
  à l'intérieur d'un protocole l'écran zoome »)** : le champ « Chercher dans la référence » était
  né en v5.0.0 à 12 px sans rejoindre le bloc `@media (hover:none) and (pointer:coarse)` de fin
  de feuille — la source de vérité unique des 16 px (v4.4.2), tenue À LA MAIN, donc un champ
  oublié était un trou silencieux (famille MUTE_SEL/placards). Le contrôle exige désormais que
  tout sélecteur posant < 16 px sur un jeton d'élément `input`/`textarea`/`select` figure dans
  cette liste ; il a immédiatement attrapé TROIS autres champs jamais signalés (phase de bloc à
  11 px, lignes du chapeau et nom de minuteur à 13,5). Limite dite : un champ stylé par sa seule
  CLASSE échappe au repérage statique. ⚠ Sa PREMIÈRE version était un no-op silencieux — écrite
  via un heredoc Python, son `\b` de regex était devenu un BACKSPACE (le piège « un patch scripté
  mutile en silence », déjà payé sur les `$$` SQL) et le test de réintroduction restait VERT ;
  rejoué rouge/vert après réparation, et la preuve dynamique (pointeur grossier émulé, corps
  calculé 16 px sur les quatre champs) est passée aux deux moteurs,
  **paliers de largeur** (`check-paliers.mjs`, v5.0.0 — l'échelle responsive cesse d'être
  déclarative ; cf. « Largeurs & échelles fermées »), et
  **fraîcheur des hashs CSP** (`csp-hashes.mjs --check`). Ce dernier existe parce que le piège s'est produit trois
  fois : on édite le script inline, on oublie de rejouer `node scripts/csp-hashes.mjs`, et la CSP
  bloque le SEUL script de l'app — elle ne démarre plus, et le symptôme (page blanche, ou
  « `__ac_test__` introuvable » côté tests) ne désigne pas sa cause. Le même contrôle refuse tout
  attribut `on*=` dans `index.html` : sous une CSP à hashs, `'unsafe-inline'` est ignoré et un
  gestionnaire inline est du code MORT et silencieux (c'est arrivé au bouton « Recharger » de
  l'écran d'échec de démarrage, seul recours d'une app installée).
  `check-anim.mjs` (v4.41.0) complète la série : **aucune propriété de MISE EN PAGE dans un
  `transition` ni dans un `@keyframes`** (cf. « ON ANIME LA COMPOSITION » dans Conventions). Les
  propriétés de PEINTURE seule (couleurs, ombres, contours) ne sont pas concernées — elles
  repeignent, elles ne remettent pas en page. UNE exemption, motivée dans le fichier :
  `.skiplink` (glissement de 120 ms, une fois par focus — pas une animation continue, et le
  convertir mettrait en jeu une position dépendant d'`env(safe-area-inset-top)`, soit un risque
  d'accessibilité pour un gain nul). Le contrôle a été vérifié CAPABLE D'ÉCHOUER (défaut
  réintroduit puis fichier restauré à l'octet) : un garde-fou qui ne peut pas échouer ne prouve
  rien — leçon v4.31.1.
  `check-sw.mjs` (v4.44.0) ferme le trou le plus gênant du dispositif : **la fonction dont tout
  dépend en intervention — exister hors ligne — était la seule que rien ne mesurait**, aucun des
  onze harnais ne regardant `sw.js` ni le manifeste (trois des défauts les plus graves de l'audit
  vivaient là et n'ont été trouvés qu'à la lecture). Quatre contrôles STATIQUES, donc instantanés,
  donc jouables à chaque commit : (1) toute entrée d'`ASSETS`/`CORE_ASSETS`/`PDFJS_ASSETS` existe
  sur le disque — une entrée fantôme dans `CORE_ASSETS` fait échouer `addAll`, qui est
  tout-ou-rien, et supprime le hors-ligne ENTIER ; (2) `CORE_ASSETS` ⊆ `ASSETS` ; (3) tout fichier
  servable de la RACINE est dans `ASSETS` — la règle 13 ne s'auto-exécutait pas (les fichiers en
  point sont exclus : ce sont les sondes gitignorées) ; (4) `CACHE` aligné sur `APP_VERSION`,
  c'est-à-dire la règle 1. Le comportement DYNAMIQUE (install, fetch, hors-ligne réel) reste hors
  de portée : il demande un navigateur et deux précautions documentées — désinscrire le worker et
  purger les caches entre exécutions (piège v4.30.0), sans quoi on teste la version précachée.
- `npm test` — exécute `tests.html` en headless sur **DEUX moteurs, Chromium ET WebKit** (v4.34.0 :
  iOS Safari est la cible principale et n'était jamais testé — toute la suite tournait sur Blink
  seul, alors que le dossier « bande basse iOS » a montré qu'un comportement WebKit peut couper
  l'écran sans qu'aucune mesure ne le voie). WebKit manquant = AVERTISSEMENT, pas échec
  (`npx playwright install webkit`). À défaut de npm, ouvrir `tests.html` **servi en http**
  (pas en `file://` : les iframes cross-origin y sont bloquées).
- **Si le CSS d'`index.html` a changé** : `npm run design:build` régénère `design/ds/` (source
  de vérité = le monofichier) — puis committer la régénération. `npm run design:check` échoue si
  `design/ds/` a dérivé du code (le CI le rejoue ; `release.sh` régénère automatiquement). Pousser
  le résultat vers le projet Claude Design distant reste un geste explicite (skill `/design-sync`).
  **⚠ PIÈGE VÉCU (v4.74.1) — `npm run design:check` PORTE `--strict`, ET `--strict` FAIT
  `git checkout -- design/ds`.** Il restaure donc les fichiers GÉNÉRÉS pour ne pas polluer l'espace
  de travail du CI ; joué APRÈS un `design:build` local et AVANT le `git add`, il efface la
  régénération qu'il vient lui-même de réclamer — et le commit part sans elle, le CI échoue sur
  exactement le message qu'on croyait avoir traité. L'ordre est donc : `design:build` → `git add
  design/ds` → (facultatif) `design:check`. **Ne jamais intercaler `design:check` entre les deux**,
  et vérifier au `git status` que les fiches sont bien STAGÉES avant de committer.
- `npm run audit` — **audit transverse (v4.23.0 ; SOCLE COMMUN + MOTEUR CHOISISSABLE v4.45.0)**.
  Les harnais partagent `scripts/harness.mjs` (serveur statique, table MIME, choix du
  moteur) : ils recopiaient le même bloc, et la DIVERGENCE avait déjà commencé —
  `audit-retour.mjs` était le seul dont la table MIME omettait `.ico`. Surtout, les onze d'alors
  lançaient `chromium.launch()` EN DUR : **iOS Safari, la cible principale déclarée, n'était
  auditée par AUCUN harnais**, alors que `npm test` tourne sur deux moteurs depuis v4.34.0. Le
  moteur se choisit désormais par `AC_ENGINE` (`chromium` par défaut, donc rien ne change sans
  décision ; un nom inconnu échoue bruyamment plutôt que de retomber en silence sur chromium) :
  `AC_ENGINE=webkit npm run audit`.
  **Le premier passage sur WebKit a immédiatement payé** : la sonde WCAG 2.4.11 signalait 8
  masquages sur 11 cibles, tous avec un bas NÉGATIF — les éléments n'étaient pas encore revenus
  à l'écran. Sur WebKit, le défilement induit par un focus PROGRAMMATIQUE est **asynchrone** ;
  la sonde lisait la géométrie d'avant et mesurait la synchronicité du moteur, pas
  l'application. Avec 60 ms d'attente : 0 sur les deux moteurs, à sélecteur et scénario
  identiques (variable isolée). RÈGLE : toute sonde qui lit une géométrie après `focus()` doit
  attendre. Il ne s'agissait donc pas d'un défaut d'accessibilité — mais on ne pouvait pas le
  savoir tant que les harnais ne tournaient que sur Blink., à rejouer dès qu'on touche au chrome de crise,
  au rail, à la feuille Plan, aux cartes de consultation ou à un token de couleur. **DIX-HUIT harnais Playwright qui
  MESURENT au lieu d'affirmer (liste exacte dans `scripts/audit-run.mjs` : a11y, doctrine,
  budget, verify, session-card, zoom-scroll, verify-live, modeseg, consulter, complications, exercice, **guide** (v5.48, A467),
  **k5**, **prompt**, retour, qr, partage, historique, **stockage**, **pliables** (v5.38, A405)).
  **LANCEUR PARALLÈLE À RAPPORT AGRÉGÉ (v5.0.0, `scripts/audit-run.mjs`)** : la chaîne `&&` de
  `package.json` payait la SOMME des durées (mesuré 9 min 42 s, dont 87 % dans doctrine/a11y/
  partage/k5) et son fail-fast CACHAIT tout ce qui suivait le premier rouge — l'incident « un
  harnais qui plante en emporte cinq » (v4.70.1), revécu à chaque itération. Le lanceur joue les
  dix-huit en concurrence (pool `AC_JOBS`, défaut 4 — 2 × cœurs, 8 au plus, borné par la mémoire disponible, depuis A565 et A572 —, lourds d'abord — temps mural ≈ le max, pas la
  somme) et rapporte TOUS les échecs d'une passe ; les sondes, leurs seuils et `AC_ENGINE` sont
  inchangés, et chaque harnais reste lançable seul. **CIBLAGE pendant l'itération** :
  `npm run audit -- partage qr` ne joue que les harnais nommés — la passe s'annonce alors
  « PARTIELLE » en toutes lettres (un vert partiel pris pour un complet serait pire que le statu
  quo), un nom inconnu ÉCHOUE bruyamment (une faute de frappe qui lancerait une passe vide aurait
  l'air verte), et la règle « avant chaque commit » reste la passe COMPLÈTE, que la CI rejoue.
  **SECTIONS CIBLABLES ET TRANCHES (v5.4.4, audit du dispositif lui-même — mesuré avant de
  décider)** : la boucle d'itération payait le harnais ENTIER pour confirmer UN témoin corrigé
  (doctrine : 216,7 s mesurées pour 51 sections indépendantes — seul état partagé, les compteurs
  ok/ko), et la passe complète avait doctrine pour temps mural À LUI SEUL (216,7 s = 100 % du
  mural, le pool absorbant les 19 autres pendant qu'il tourne). Quatre réponses, AUCUNE sonde
  changée : (1) **`--grep <motif>`** sur doctrine et partage (`secRunner`, harness.mjs) — chaque
  section est enveloppée dans `await sec('nom', …)`, une section ciblée se confirme en ~2-8 s au
  lieu de 217 ; motif sans correspondance = échec BRUYANT listant les sections (une passe vide
  aurait l'air verte), passe filtrée annoncée « PARTIELLE » jusque dans le bilan final. La
  transformation a été vérifiée par ÉQUIVALENCE DE SORTIE (737/737 et 291/291, diff byte à byte
  contre la sortie d'avant, hors ligne `##SEC`). (2) **`tranches: n`** dans `HARNAIS` : le lanceur
  joue doctrine en 4 processus `--shard k/n` (découpe au modulo, ordre gardé — **équilibrée par
  durées depuis v5.39.2** : le lanceur passe un plan `AC_PLAN` calculé sur les ⏱ de la passe
  précédente, modulo en l'absence de mesure), a11y en 2 (tranches
  du tableau SURFACES ; la sonde focus 2.4.11 ne tourne que dans la tranche 1), partage en 2 —
  temps mural de la passe complète ~217 → ~120 s. GARDE-FOU : chaque tranche imprime
  `##SEC joues=j total=N` et le lanceur VÉRIFIE que la somme couvre le total — une tranche qui
  perdrait des sections serait une troncature silencieuse, rouge fabriqué. (3) **`--rouges`
  REJOUE PAR SECTION (v5.4.4 ; affiné v5.10.5)** : chaque passe enregistre dans
  `.audit-etat.json` (racine, gitignoré) les harnais rouges ET, pour les harnais à secRunner
  (doctrine, partage), les NOMS des sections rouges lus dans la sortie capturée ; `--rouges`
  rejoue alors ces seules sections par `--grep` (noms exacts, ancrés, échappés) — confirmer un
  correctif tombe de ~2 min à quelques secondes. Toujours annoncé PARTIELLE, et TROIS garde-fous :
  l'attribution n'est tentée que si le harnais a atteint son bilan (`##SEC` présent — sinon repli
  sur le harnais ENTIER, jamais trop peu) ; un `--grep` qui rejoue moins de sections qu'attendu
  (renommée depuis ?) est FORCÉ ROUGE ; un rejeu par sections n'écrit JAMAIS de vert au cache.
  (4) **CACHE VERT PAR HARNAIS (v5.4.4 ; par harnais depuis v5.10.5)** : le cache était
  tout-ou-rien (un octet changé dans `audit-qr.mjs` faisait repayer doctrine, 217 s) ; l'empreinte
  SHA-256 est désormais PAR HARNAIS — socle commun (servables de la racine, vendor/,
  `harness.mjs`, `audit-run.mjs`, moteur) + son script + ses `deps` déclarées (audit-qr :
  `qr-decode.swift`). Une passe qui joue un harnais EN ENTIER et le trouve vert enregistre son
  empreinte ; la passe COMPLÈTE suivante ne rejoue que les harnais dont un intrant a changé et
  LISTE les autres « réutilisés » (même argument que le cache d'origine : entrées identiques →
  même verdict). Les `check-*.mjs` sont sciemment HORS empreinte : aucun harnais ne les lit, les
  inclure fabriquait des repasses complètes fantômes. `--force` rejoue tout ; un ciblage par noms
  ÉCRIT le vert du harnais joué mais ne consomme jamais le cache.
  **UNE MANŒUVRE, UNE SECTION (v5.6, demande de l'auteur : « optimise les audits, évite les
  doublons »)** : deux sections qui montent le MÊME décor pour mesurer deux propriétés d'un même
  geste paient deux fois le démarrage — et surtout, elles finissent par diverger (l'une apprend un
  piège que l'autre ignore). Quand une propriété nouvelle se mesure sur un contexte DÉJÀ dressé,
  elle rejoint la section qui le dresse ; quand elle demande une autre LARGEUR, on redimensionne
  (`setViewportSize`) au lieu de recharger — l'état de session et les volets survivent. Précédent :
  « acquitter un minuteur échu » a fusionné dans la section A9, qui fait déjà échoir un minuteur
  volet ouvert. ⚠ La limite est la LISIBILITÉ DU ROUGE : une section est une UNITÉ DE VERDICT, et
  l'on ne fusionne pas des mesures sans rapport pour économiser une page.
  **LE WORKFLOW QUI EN DÉCOULE** : une passe complète de
  DÉCOUVERTE en début de chantier (le rapport agrégé montre tous les rouges d'un coup), puis
  correction → section ciblée en secondes, puis UNE passe complète finale — la porte de commit est
  STRICTEMENT inchangée. **CE QUI N'A PAS ÉTÉ FAIT, et pourquoi** : pas de carte « fichier modifié
  → harnais à jouer » (monofichier + dix-neuf pièges de cascade : une édition CSS anodine casse
  des témoins dans des harnais sans rapport — une carte serait un vert menteur) ; pas de témoins
  auto-régénérés façon snapshots (un contrôle qui ne peut plus échouer ne prouve rien, leçon
  v4.31.1) ; k5 n'est pas découpé (scénario séquentiel monopage, ~67 s incompressibles).
  **GESTES D'AMORÇAGE PARTAGÉS (v5.0.0, `harness.mjs` : `amorce`/`ouvrirFiche`/`demarrerSession`)** :
  les dix-sept recopiaient « Commencer → fiches d'exemple → `.card-open` → `#sessStart` » avec des
  délais déjà divergents (120/350 ici, 200/700 là) — un changement du flux d'accueil coûtait
  jusqu'à dix-sept éditions. Une copie désormais, avec attentes sur CONDITIONS RÉELLES
  (`waitForFunction`) au lieu de délais fixes ; le point d'entrée reste le VRAI (doctrine v4.40.0).
  DEUX sites gardent leur amorçage inline À DESSEIN, commentés sur place dans `audit-doctrine.mjs` :
  la sonde de l'écran de bienvenue (l'amorçage est son SUJET de mesure, pas sa mise en condition)
  et la sonde qui injecte SA fiche sans poser les exemples (autre trajet, pas une copie).
  Ils tournent en CI en mode **NON BLOQUANT** (`continue-on-error`) : visibles à chaque
  push, mais un échec y demande un arbitrage humain, pas un blocage de merge. Les trois plus
  anciens, en détail :
  - `scripts/audit-a11y.mjs` — **25 surfaces × 2 thèmes, dont les 21 `.ai-modal` du monofichier
    et l'écran d'entrée de l'invité** (v4.40.0) : plancher typographique 11 px, contraste
    calculé sur le fond EFFECTIF (remontée des ancêtres + composition alpha, exemption « grand
    texte »), cibles (44 px en crise, 24 px ailleurs, halo `::after` compté), `--ink-3` en couleur
    de texte, « hors chemin » signalé par la seule opacité, et **focus visible sous de VRAIES
    touches Tab** — un `.focus()` programmatique ne déclenche pas `:focus-visible` et produisait
    des faux positifs en série. L'anneau est cherché sur l'élément ET ses ancêtres (motif
    `.card:has(.card-open:focus-visible)` : le bouton pose `outline:none`, la CARTE porte
    l'anneau, 3 niveaux plus haut) — mais sur un ancêtre on n'accepte QUE l'outline, son
    `box-shadow` étant en général une élévation permanente qui masquerait un vrai défaut.
    **UNE SONDE OUVRE PAR LE VRAI POINT D'ENTRÉE, ELLE NE RECONSTRUIT JAMAIS L'ÉTAT (v4.40.0)** :
    ni `classList.add('on')` sur une fenêtre (elle serait vide — rien à mesurer, verdicts faux), ni
    `state.view='read'; state.fiche=f; render()` à la main — c'est `openRead(id)` qui appelle
    `buildRuntime` + `bindStateToRuntime`, et sans lui le clic sur « démarrer la session » ne
    démarre RIEN (mesuré : `Runtime.started=false`, `liveSessions=0`). Trois surfaces ont ainsi
    mesuré pendant une version un contexte SANS session vive tout en annonçant l'inverse. Chaque
    fenêtre CONSTRUIT donc son contexte par les fonctions de l'app (session vive, sauvegarde de
    version, document joint, complication déclarée, session archivée pour le compte-rendu — qui
    exige le parcours complet, `exportSessionReport` prenant un **ID** et lisant les sessions
    ARCHIVÉES). `prep` accepte une FONCTION, sérialisée par Playwright : la CSP du projet interdit
    `eval()`, une sonde qui passe du code en chaîne est bloquée.
  - `scripts/audit-doctrine.mjs` — ECAM/QRH/AC 120-71B traduits en invariants observables :
    ordre du quai et position en px des boutons Plan/Réf. INCHANGÉS quel que soit l'état,
    débordement annoncé, memory items dans le flux et non recopiés dans la feuille, feuille
    carte Références inerte (0 coche, 0 démarrage), taper un nœud du plan ne démarre ni ne coche,
    snackbar mis en attente en session, mouvement nul sous `prefers-reduced-motion`.
  - `scripts/audit-verify.mjs` — la passe Do-Verify laisse un résultat CONSULTABLE (cf. trace de
    vérification). **Les sondes JETABLES s'écrivent à la racine en `.nom.mjs`** (pour trouver
    `playwright` dans `node_modules`) et sont ignorées par git ; seuls les harnais qui RESTENT
    vivent dans `scripts/`.
  - `check-sql.mjs` (v4.44.1) — `supabase/*.sql` n'était couvert par RIEN : ni servi, ni chargé
    par les tests, l'erreur ne se voyant qu'au collage dans l'éditeur SQL de Supabase, donc **sur
    une instance de production**. Vérifie les runs de dollars (un délimiteur de corps s'écrit
    `$$`), leur parité, et qu'aucun en-tête de fonction ne contient un `;` avant son corps.
    **PIÈGE À CONNAÎTRE AVANT TOUT PATCH SCRIPTÉ** : `String.prototype.replace()` interprète
    `$$` DANS LA CHAÎNE DE REMPLACEMENT comme un dollar littéral unique — comme `$&`, `` $` ``,
    `$'` et `$1`. Un script qui réinjecte du SQL contenant `$$` le mutile donc **en silence** :
    c'est arrivé en v4.44.0 sur deux fonctions trigger, et l'utilisateur l'a découvert en rejouant
    le schéma. Remède : passer une **fonction** de remplacement (aucune substitution n'y est
    faite), ou `split().join()`. Corollaire de méthode : le contrôle qui avait été fait à
    l'époque comptait les `$$` et vérifiait la PARITÉ — or un `$$` amputé ne matche plus le
    motif, il disparaît du compte des deux côtés et la parité reste vraie. Un contrôle aveugle au
    défaut qu'il prétend couvrir ne vaut rien (leçon v4.31.1, redite ici au prix fort).
    **UNE VARIABLE DÉCLARÉE DEUX FOIS (02/12/2026).** `rls-tests.sql` est un seul bloc `do $$` à 74 variables. À la
    v5.190, le bloc 27 a redéclaré `hal`, déjà pris par le bloc 26 : PostgreSQL refuse alors le bloc ENTIER à la
    lecture (« 42601: duplicate declaration »), avant sa première ligne. Le fichier est resté inexécutable trois
    versions (5.190 à 5.192) et c'est l'auteur qui l'a trouvé, en le collant. La cause de méthode : les blocs neufs
    étaient rejoués dans une base locale par un montage qui RECONSTRUISAIT le `declare` au lieu de lire celui du
    fichier — on vérifiait donc autre chose que ce qui était livré. Deux remèdes : `check-sql` relève toute
    variable déclarée deux fois (vérifié capable d'échouer : `hal` remis → rouge) ; et la vérification locale joue
    désormais `schema.sql` ENTIER (deux fois, pour le rejeu) puis `rls-tests.sql` ENTIER, tels quels, devant un
    faux Supabase minimal (rôles, `auth`, `storage`, `pgcrypto`). Ce montage n'est pas dans le dépôt.
  - **Un témoin vert à 2 px près est rouge ailleurs (02/12/2026, A806).** « L'intitulé des repères tient sur une
    ligne à 390 px » était vrai ici avec 2 px de marge, et faux sur le Chromium de la CI (une autre version, un
    texte un rien plus large) : rouge sur `main` depuis la v5.170, sur une application qui faisait exactement ce
    que la décision demande — A806 § 4 dit que l'intitulé S'ENROULE quand son aide ne tient pas. Le témoin mesure
    maintenant la place (largeur de l'intitulé + écart + largeur de l'aide, contre la largeur disponible) et attend
    le rendu qui lui correspond ; un second contrôle, à 340 px, exige l'aide dessous, entière. Vérifié capable
    d'échouer sur les deux défauts (aide en colonne d'office ; intitulé qui ne s'enroule plus). Règle : un témoin
    de mise en page juge la RÈGLE (« tient → une ligne, ne tient pas → dessous »), jamais un seuil de pixels qui
    n'est vrai que pour une version de police et de moteur.
    Même passe : le témoin d'A478-A483 lisait la fenêtre d'une bibliothèque 500 ms après le clic ; sous la charge
    d'une passe complète elle n'était pas toujours là. Il attend maintenant le champ, pas une durée.
  `check-upload.mjs` (v5.0.0) tient la porte des ENTRÉES DE FICHIER : un seul
  `<input type="file">` dans tout le fichier (il y en avait cinq), aucun `accept` écrit à la main
  (il vient de `UP_KINDS`, sur la même ligne que la signature qui sera vérifiée), aucun `accept`
  fourre-tout du genre « image/étoile » — c'est par là que le SVG entrait —, cinq champs par
  nature, et **le compte des sites qui lisent `.files`** : un quatrième serait, par construction,
  un chemin d'upload qui ne passe pas par `acceptFile`, c'est-à-dire le défaut d'avant ce chantier
  en train de revenir. Il neutralise les commentaires avant de mesurer (le fichier CITE la règle à
  plusieurs endroits) et cette approximation tombe du bon côté : sur-neutraliser fait ÉCHOUER, pas
  passer sous silence. Vérifié capable d'échouer sur ses cinq points, fichier restauré à l'octet.
  `check-actions.mjs` (v5.6) exige qu'un `data-*` ÉMIS ait un LECTEUR (cf. A112).
  `check-ids.mjs` (v5.10.2) est son symétrique pour les IDS : tout `getElementById('X')` littéral
  doit avoir une émission (`id="X"` ou fabrique déclarée — `upDropHtml`, `crtCard`). Quatre
  lecteurs fantômes (#crisisCtrl ×3, #planBtn ×2, #endSess) vivaient dans ce trou, dont un qui
  recalculait `--ctrl-h` à chaque évènement de défilement pour un élément inexistant.
  `check-actest.mjs` (v5.10.2) tient la SURFACE DE TEST : toute clé exportée vers `__ac_test__`
  doit être citée par `tests.html` ou un harnais, et les doublons du littéral échouent — c'est le
  trou par lequel `flattenFiche` (exportée, citée nulle part) est restée verte pendant que le
  diff de versions devenait aveugle sur cinq listes sur six. ⚠ `tests.html` se lit en OCTETS :
  `grep` sans `-a` le croit binaire et répond zéro sur TOUT — le piège qui a fait dire « 0
  test » à un audit entier (toujours `grep -a` sur ce fichier).
  `check-ring.mjs` (v5.19.6, A285) tient LA RESPIRATION DU BORD DE DÉCOUPE : aucune règle ciblant un
  corps de fenêtre par son `#id` ne pose une respiration inline < 4 px — la garde d'A268 qui laisse
  l'anneau de focus entier. Elle avait été reprise en silence par un RACCOURCI `padding` (spécificité
  d'un id contre celle de `.ai-card>.ai-body`), et la marge négative survivant seule décalait le contenu
  de 4 px vers la découpe. Les règles visant un DESCENDANT ne sont pas concernées. Vérifié capable
  d'échouer sur l'état d'avant correctif.
  `check-stick.mjs` (v5.12.1) tient LE DÉCALAGE « SOUS L'EN-TÊTE » : aucune propriété `top` ne
  s'ancre sur `--hdr-h` sans tenir compte de `--vvt` (le décalage du viewport visuel, clavier
  ouvert) — elles lisent `--hdr-off`, qui porte les deux. Il naît d'une récidive : la v5.12.0 a
  fait suivre le clavier au chrome collant mais n'a corrigé que TROIS des CINQ sites qui
  recopiaient le calcul, et `#refBar` — la barre de recherche d'une référence — continuait de
  disparaître dans le cas qu'on venait de réparer. Une exemption nommée (`.azrail`, dont le haut
  est gelé par mesure). Vérifié capable d'échouer.
  `check-tokens.mjs`, le sens inverse de `check-ids` et `check-fns.mjs` (v5.19.4, A283) ferment
  les trois trous de l'audit interne : token CSS déclaré ↔ lu (le cas `--hover`, survol inerte en
  production), sélecteur `#id` stylé → émis, déclaration top-niveau → citée ailleurs que sur sa
  ligne. Commentaires dépouillés d'abord (`strip-comments.mjs`, source unique) : un nom cité dans
  la doctrine n'est pas un usage. Asymétrie choisie : une citation en chaîne compte comme usage —
  jamais de faux rouge, au prix de morts manqués. Détail : A283.
  `check-harnais.mjs` (v5.0.0) rend auto-exécutoire la discipline née avec le lanceur parallèle :
  (1) tout `scripts/audit-*.mjs` sur disque figure dans `HARNAIS` (audit-run.mjs) et
  réciproquement — un harnais créé mais non listé ne tournerait JAMAIS dans `npm run audit`, et le
  trou serait silencieux (la fuite exacte de l'échelle des paliers, rejouée ici) ; (2) aucun
  harnais ne recopie l'amorçage « Commencer » — on passe par `amorce()`/`ouvrirFiche()`/
  `demarrerSession()` de `harness.mjs`, et une exemption se marque SUR PLACE par le commentaire
  « PAS `amorce()` ici » avec sa justification (jamais dans une liste du contrôle, qui se
  périmerait). Vérifié CAPABLE D'ÉCHOUER dans les deux sens (harnais fantôme → rouge ; copie
  d'amorçage réintroduite → rouge ; états restaurés).
  `check-pauses.mjs` (A567) garde l'optimisation d'A564 : dans un harnais, une pause FIXE de moins
  de 700 ms (`waitForTimeout(N)`, `setTimeout(r, N)`, `w(N)`) est une pause de rendu qui devrait
  être une attente de calme (`__acCalme(N)` / `calme(page, N)`). Cliquet par harnais
  (`scripts/pauses-plafond.json`, relevé à l'introduction : 312, dont 131 dans partage où il n'y
  avait rien à gagner) : au-dessus → rouge ; en dessous → rouge aussi, qui demande
  `node scripts/check-pauses.mjs --maj` pour que les pauses retirées ne puissent pas revenir. Une
  pause dont la DURÉE est le témoin se marque `// horloge : <raison>` sur sa ligne. Vérifié
  CAPABLE D'ÉCHOUER dans les deux sens (pause ajoutée → rouge ; pause retirée → rouge `--maj`).
- **Un témoin d'animation, de transition ou de délai ne se lit pas « N ms après le geste » (v5.137, après une passe
  complète rouge sans défaut).** Sous la charge d'une passe complète (39 tâches en parallèle), le premier rendu après
  un geste peut tomber APRÈS la fin d'une animation de 140 à 360 ms : un témoin qui cherche la classe ou l'animation
  après une pause mesure sa propre lenteur. Huit témoins l'ont fait, huit réécrits sans rien desserrer :
  (1) **une entrée se CAPTE à sa naissance** — écouteur `animationstart` en capture posé AVANT le geste, retiré après,
  et la capture dure JUSQU'À CE QUE les animations attendues soient parties (plafond 2,5 s ; une fenêtre fixe de 300 ms
  se refermait encore trop tôt à 8 tâches en parallèle) — animation absente = plafond atteint = rouge (A378, liens de
  coche ; fondu du segment de minuteur dans la capsule). ⚠ **Et l'animation DÉCLARÉE compte autant que l'animation
  JOUÉE** quand l'état est bref par dessein : `wt-arm` ne vit que 360 ms après la relance ; si la première image vient
  plus tard, le rendu suivant retire la classe avant toute image et le navigateur ne lance rien — c'est voulu (aucune
  animation périmée). Le témoin A378 relève donc aussi, par un observateur de mutations (avant toute image),
  l'`animationName` que la feuille de style déclare sur ce que le geste insère ou reclasse — et, quand même le premier
  rendu tombe au-delà de la fenêtre (10 exécutions parallèles), passe le minuteur RÉEL, armé par le tap RÉEL, par le
  modèle de l'app à l'instant de sa relance (`wtTimerModel` → `wtInner`) : ce qu'il demande doit porter `wtArm`. Règle
  CSS ou `arm` du modèle retirés → rouge (vérifié pour les deux) ; (2) **une transition se FIGE à un instant
  choisi** — attendre son `transitionrun`, la mettre en pause par l'API Web Animations, poser `currentTime`, lire,
  `finish()` (pastille du dock, A603/A605 — ⚠ à 10 % de la durée et non à la moitié : la courbe
  `cubic-bezier(.3,1.2,.4,1)` DÉPASSE, elle a déjà fait tout le chemin à mi-temps) ; (3) **une géométrie se mesure
  fenêtre POSÉE** — attendre `getAnimations()…finished` (filet borné, une animation infinie ne finit pas), et une
  largeur de gabarit se lit en `offsetWidth` (mise en page), pas au rectangle d'une carte encore à l'échelle .993
  (trois gabarits, 715 au lieu de 720) ; (4) **un délai se COMPTE en évènements, pas en millisecondes** —
  « dès le premier sondage raté » compte les sondages ratés avant la bascule (au plus un, A318, partage) ; la durée n'y
  reste qu'un plafond large, celui que la charge allongeait. ; (5) **une mesure de la synchro se tient à l'écart des synchros de fond** — un
  témoin précédent laisse une nouvelle tentative armée (`_retryTimer`) qui, sous charge, partait pendant la mesure (A764,
  réception des fichiers : la pastille cède alors, à juste titre, à la synchro en cours) ; on attend celle qui tourne,
  on désarme `_retryTimer` et `_pt`, et `Sync.full` est tenu le temps de la mesure. (6) **on attend l'APPEL, pas un texte qui
  était déjà là** — « ＋ 1 h » attendait que `.pp-endt` ait un texte, qu'il avait avant le geste : on attend que l'appel
  `link_extend` soit arrivé au serveur simulé (plafond 5 s ; `audit-lier`) ; (7) **« reste court » se lit comme un
  RAFRAÎCHISSEMENT** — le silence de l'hôte vu de l'invité, lu une fois après 2,5 s, tombait juste avant le sondage
  suivant (2 561 ms) : sur 6 s, il doit retomber au moins une fois et rester court à son plus bas (`audit-partage`) ;
  la forme nouvelle est PLUS stricte — hôte réduit au silence dès le départ, l'ancienne lisait 1 538 ms (vert), la
  nouvelle voit qu'il ne retombe jamais (rouge) ; (8) **la PRÉCONDITION d'un cas se pose au serveur simulé, pas à
  la course** (lot v5.139, `audit-lier` section 6, trois passes complètes rouges sur quatre : « Timeout 8000ms » sur la
  fenêtre « Appareil déconnecté ») — la session « pas encore envoyée » que le témoin dépose partait en fait au serveur
  quand une synchro passait avant la veille révoquée : la veille encore connectée la programme (`Sync.schedule`).
  Plus rien à retenir, la veille décidait `wipe` (rechargement) et non `ask` : comportement JUSTE de l'app, harnais
  faux. Allonger le délai n'y aurait rien fait. Reproduit à coup sûr en forçant `Sync.full()` avant la veille ; le
  serveur simulé REFUSE désormais l'envoi des sessions dans cette section (`sessKo`, 503), le témoin vérifie qu'elle
  n'a pas été reçue et rapporte son état au lieu de mourir sur le délai ; (9) **une liste se lit RELUE, pas « la
  requête est arrivée »** — A771 (doctrine, Stockage) lisait la liste dès que le DELETE avait atteint le serveur
  simulé, AVANT la relecture (`admAfter`), et `__acCalme(150)` rendait la main à son plafond sous charge : on attend
  que la liste de l'app compte le nombre attendu, rien en chargement (`relue(n)`, plafond 8 s ; relecture retirée de
  l'app → rouge). Chacun vérifié CAPABLE D'ÉCHOUER (animation, transition ou correctif retirés → rouge ;
  états restaurés) et stable à six exécutions parallèles.
- L'intégration continue (`.github/workflows/ci.yml`) rejoue, sur chaque push/PR :
  `npm run check` (syntaxe + couleurs + hashs CSP), `design:check --strict`, `npm ci`, `npm test`,
  puis `npm run audit` **en non bloquant** — depuis A566, en trois lots parallèles et un bilan. `npm ci` (et non `npm install`) : la CI installe
  exactement le contenu du lock, donc reproductible — `release.sh` synchronise désormais la
  version de `package-lock.json` avec les trois autres fichiers (elle était restée à 4.3.0).

---

## Annexe — la section « Règle de publication » d'AGENTS.md avant l'audit des instructions (à l'octet)

### Règle de publication (IMPÉRATIF) — texte d'origine
Publier une version = trois étapes, dans cet ordre :

1. `./release.sh X.Y.Z` — synchronise `APP_VERSION` (`index.html`) et `CACHE` (`sw.js`), ébauche
   l'entrée `CHANGELOG.md`, vérifie syntaxe et tests. **Ne jamais éditer ces numéros à la main**
   (un décalage casse la mise à jour du service worker). Le script **ne committe pas**.
2. Rédiger l'entrée `CHANGELOG.md` (contenu réel, pas de « à compléter » laissé en place).
3. Committer avec de **vraies notes de version** — format des messages du dépôt :
   `vX.Y.Z : <résumé en français des changements>` — puis taguer `vX.Y.Z`.

Les étapes 2 et 3 sont le travail de l'IA (ou de l'humain), jamais du script.
**Le CHANGELOG garde les 20 dernières versions** ; au-delà, déplacer les plus anciennes dans
**`docs/changelog/vN.md`, un fichier par VERSION MAJEURE** — telles quelles, sans réécriture, EN
FIN d'archive (convention constatée des lots déjà déplacés). La
règle existait et n'avait servi qu'une fois en 112 entrées : le fichier pesait alors 221 Ko, la
moitié de toute la documentation. **Et elle refuyait** (21 entrées re-mesurées à l'audit
v5.19.3, `release.sh` insère sans jamais élaguer) : `scripts/check-changelog.mjs` la rend
exécutoire depuis — compte ≤ 20 et aucune entrée en double avec une archive, dans `npm run
check` donc en CI, vérifié capable d'échouer (rouge sur l'état à 21 avant l'archivage).
**L'ARCHIVE UNIQUE AVAIT DÉPASSÉ LE FICHIER QU'ELLE SOULAGE (v5.0.0, audit)** : `CHANGELOG-archive.md`
atteignait **471 Ko pour 196 entrées** — plus que `CHANGELOG.md`, plus que tout `docs/`. La règle
déplaçait donc le volume sans jamais le borner, et l'archive devenait à son tour illisible et
inouvrable. Découpée par majeure, elle borne sa croissance par construction : une majeure close ne
grossit plus jamais. Le contenu est repris **à l'octet** (réconciliation vérifiée : 196 entrées
avant, 196 après, aucun contenu modifié) ; seule une coquille de crochet doublé sur `[4.29.8]` a
été normalisée pour que l'entrée reste analysable.
Versionnage sémantique : correctif → patch (Z), nouvelle fonctionnalité → mineure (Y).
Versionnage sémantique : correctif → patch (Z), nouvelle fonctionnalité → mineure (Y).
Ne jamais pousser (`git push`) sans demande explicite de l'utilisateur.

### `check-classes`, troisième contrôle — un état émis a sa règle (v5.181.2, A884)

La purge d'A844 (v5.166) a retiré `.mdb-chip.on` alors que six gabarits l'émettaient encore : `mdb-chip` et `on` gardant
chacune une règle, le contrôle « une classe émise a une règle » restait vert. Le troisième contrôle part des états
conditionnels des gabarits (`${cond?' on':''}`, `sel`, `open`) et exige une règle qui vise la classe AVEC l'état. Un état
sans dessin propre s'inscrit dans `ETAT_EXEMPT`, avec sa raison. Vérifié capable d'échouer sur le défaut d'origine.

## Trois témoins qui lisaient un mot-clé calculé (01/12/2026)

Trois contrôles d'`audit-doctrine` étaient rouges à chaque passe complète depuis de nombreuses versions, et cités
comme « connus » dans chaque message de commit : A753 « feuille du bas » et les deux de « LA PAGE · un seul axe
vertical ». Enquête menée à part, à la demande de l'auteur : **les trois témoins étaient périmés, l'application
saine.** Le Chromium de l'environnement d'audit (158) ne sérialise plus les valeurs calculées comme celui sur lequel
ils avaient été écrits — vérifié sur une page vierge, hors de l'application :

- `align-items:flex-end` se lit « flow-end » : le témoin d'A753 comparait à `'flex-end'`. Il **mesure** désormais
  (le bas de la carte est le bas de la fenêtre, pleine largeur, à 1 px).
- `overflow-y:clip` avec l'autre axe en `auto` se lit `clip`, plus `hidden` (ce que `lot-v5-28.md` avait mesuré, en
  le disant : « c'est ce que `clip` devient »). Le témoin accepte `clip` ou `hidden` ; `auto`, `scroll` et `visible`
  restent rouges.

Chaque témoin corrigé a été prouvé capable d'échouer (défaut réintroduit dans le CSS → rouge → fichier restauré).
**La règle qui en sort** (reprise dans `AGENTS.md`, « Écrire ou modifier un harnais ») : un témoin mesure, il ne
compare pas un mot-clé calculé. Et un rouge « connu » qu'on cite de commit en commit est une dette : il masque le
suivant.

Dans le même commit : une recherche de veille forcée par un harnais attend désormais celle du démarrage (à 8 s, elle
tient le verrou et `veilleRun` rend la main sans rien faire) — la section A854 échouait une fois sur quatre sous
charge.

## Le banc d'essai de la fonction serveur `ia` (v5.189.0, A896)

`npm run test:fn` exécute `supabase/functions/ia/index.ts` ENTIER sous Node (types retirés à la volée, Node ≥ 22.18),
devant une fausse base et un faux fournisseur : `scripts/fn/hooks.mjs` remplace les deux imports `npm:` par des
doublures, `ia.test.mjs` remplace `fetch` et `Deno`. Aucun réseau, aucune dépendance.

**Pourquoi.** Jusqu'à la v5.188 le code de la fonction n'était que relu : ni Deno ni projet Supabase de test ne sont
joignables d'ici, et un outil de compilation à télécharger n'est pas une option. Le banc ferme la moitié du trou : il
prouve que le chemin écrit fait ce qu'on en attend (arguments passés à la base, refus avant le fournisseur, replis
devant un schéma d'avant).

**Ce qu'il ne dit pas.** Que Deno accepte le fichier ; qu'un vrai fournisseur répond dans la forme attendue ; que le
SQL appelé existe (c'est `supabase/rls-tests.sql`, à rejouer sur le projet). Il n'est PAS dans `npm run check` : il
demande une version de Node que la CI ne garantit pas. À lancer à la main après toute édition de
`supabase/functions/ia/`.

**Pour l'étendre.** Une doublure rend ce que `globalThis.__db(qui, nom, args)` décide et note chaque appel dans
`globalThis.__rpc` (`qui` : `moi`, le client de l'appelant, ou `admin`, celui de la clé de service). Une nouvelle
fonction Edge se branche de la même façon : importer son `index.ts` après avoir posé `globalThis.Deno`.

**La veille app fermée y est aussi (v5.190.0, A897)** : `scripts/fn/veille.test.mjs` exécute `veille.ts` devant un
faux PubMed (`fetch` remplacé — tout hôte autre que PubMed fait échouer le test), une fausse base et un faux
fournisseur, avec une horloge et une pause injectées (`Deps.maintenant`, `Deps.pause`) : aucun test n'attend.
`typeDe` y est gardée sur les mêmes cas que `veilleTier` dans `tests.html` — ce sont deux copies de la même règle,
la seule duplication admise entre l'app et le serveur.


## `check-motion` et `check-controls` (v6.11.0, A1087-A1088)

Deux échelles restaient déclaratives, et l'audit design les a trouvées en fuite, comme toutes celles qui l'ont été
avant elles.

**`check-motion`** : toute `transition` de la feuille écrit sa durée par `var(--dur-1|2|3)` et, si elle nomme une
courbe, par `var(--ease-out)` ou `var(--ease-pop)`. Mesuré avant : neuf durées (60 à 400 ms) et cinq courbes pour un
jeton. Exception nommée dans le script : `1s linear`, la barre d'un minuteur, qui suit l'horloge. Les `animation` ne
sont pas couvertes. Vérifié capable d'échouer (une durée `.17s` réintroduite, rouge, fichier restauré).

**`check-controls`** : toute hauteur déclarée (`height`, `min-height`, en px) par une règle dont le sujet est un `.btn`
appartient à l'échelle d'A375 : 32 · 40 · 44 · 56. Mesuré avant : six règles à 48 px, une à 42. Il ne garde ni les
rangées (48 px, agrandies par leur contenu) ni les touches du quai (`audit-a11y`, A969). Vérifié capable d'échouer
(`.invite-row .btn` remis à 42 px, rouge, fichier restauré).

## check-caps et check-typo (v6.45.2, A1291)

L'audit du langage design a relevé 45 dessins de capitales espacées dans la feuille, dont une trentaine d'intertitres
que A531 avait déjà mis en phrase : des lots récents recopiaient un intertitre ancien. `check-caps` n'admet
`text-transform:uppercase` que sous une liste NOMMÉE de sélecteurs (mots d'état, eyebrows, Page, compte-rendu, `###`,
cockpit), chacun avec sa raison ; un usage nouveau s'y ajoute en le nommant, ou s'écrit en phrase. `check-typo` lit la
prose comme `check-lexique` (feuille de style, commentaires et prompts d'IA blanchis) et refuse une apostrophe
d'élision droite et une espace simple avant « ? ». Vérifiés capables d'échouer : un « Terminer la session ? » et un
« l\'élément » réintroduits → rouge.

## check-echelles (v6.45.3, A1292)

Corps, espacement, rayons, mouvement et hauteur des boutons avaient leur garde-fou ; graisse, interligne et
interlettrage n'en avaient aucun, et la feuille comptait 13 graisses (pour une police embarquée de 500 à 800), 24
interlignes et 23 interlettrages. Un corps écrit en chiffres là où son token existe (434 déclarations) échappait aussi
à l'échelle. `check-echelles` lit le `<style>` commentaires blanchis, saute `@font-face` et les étapes d'animation, et
exige : graisse 500 · 600 · 700 · 800 ; interligne 1 · 1,1 · 1,2 · 1,3 · 1,45 · 1,55 ou une valeur en px ;
interlettrage 0 · .07 em · −.01 em · −.02 em hors exemptions nommées (codes à saisir, capsule, pastille serrée) ; aucun
`font-size` en chiffres égal à un token ; `opacity:var(--op-off)` sur un état désactivé. Vérifié capable d'échouer
(`font-weight:650`, `line-height:1.4`, `font-size:12px` réintroduits → rouge, fichier restauré).

## check-typo étendu, check-controls complété à la main (v6.45.5, A1294)

`check-typo` refuse aussi un guillemet « suivi d'une espace simple, une espace simple suivie de », et un morceau
`' ?'`, `' !'` ou `' ;'` concaténé seul (A1291 ne voyait que le texte écrit d'un bloc : 608 guillemets et une
quinzaine de « ? » assemblés lui échappaient). Vérifié capable d'échouer sur chaque défaut réintroduit.
`check-controls` ne lit toujours que les `.btn` : l'audit élargi a ramené à la main une vingtaine de contrôles hors
`.btn` (sélecteurs, poignées, onglets de grille, segments) à 32 · 40 · 44 · 56 ; les étendre au garde-fou demanderait
une liste nommée des familles de contrôles, laissée à un lot suivant.

## check-familles, le banc et la galerie (v6.49, A1465-A1466)

`check-familles` (36ᵉ garde-fou) compte, par composant du contrat, les règles qui redessinent la famille selon son
CONTEXTE (`.x .btn{border-radius:…}`) : fond, bord, rayon, ombre, hauteur, rembourrage, corps, graisse. Une variante
composée sur le même élément (`.btn.primary`) n'est pas comptée, ni un token de composant posé par le contexte
(`.x{--btn-sh:none}`) : c'est la voie voulue. Cliquet descendant (`design/cliquets.json`, `familles`) ; `--liste <famille>`
montre les règles, `--maj` repose le cliquet quand il a baissé.

`check-contrat` gagne un point 9 : chaque bloc `html[data-platform="…"]` d'index.html est égal à `PLATEFORMES` du
contrat, ne réécrit que des tokens de composant, n'écrit aucune couleur, et ne descend ni sous 44 px pour un bouton ni
sous 32 px pour une puce ; les styles de texte `TEXTES` sont sur les échelles. `check-tokens` exempte les tokens de
composant de la règle « aucun alias pur » (A416) — ils sont des alias voulus, et eux seuls.

`design/banc.mjs` (pas un garde-fou de `npm run check` : il dépend de la machine) photographie 39 surfaces × 4 tailles ×
2 thèmes et compare deux séries au pixel ; les horloges sont masquées. `design/galerie.mjs` rend les familles du contrat
pour l'actuel et chaque thème de plateforme.
