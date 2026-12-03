# Lot v6.5 — fragment C : « Tout voir », un mot, une porte, trois vues ; la tablette tenue debout (A977-A981)

> Fichier normatif. Les numéros A sont des adresses : ne jamais renuméroter. Plage attribuée au lot C : A977 à A984 ;
> A982, A983 et A984 ne sont pas attribués.

**Origine.** L'audit d'interface de la v6.4, planches 3 (« Voir toute l'aide : un mot, une porte ») et 14 (« Tout
voir » sur une tablette tenue debout), validées par l'auteur. Variante A des deux planches ; les variantes B et C
sont des formes écartées, listées sous chaque décision.

**Le constat, mesuré par l'audit.** La même chose — l'aide entière, d'un regard — avait cinq noms et quatre portes :
colonne « Parcours », boutons « Page » et « Schéma » de l'en-tête, « Se repérer » et « Schéma » du menu ⋯ avant la
session ; « Tout voir » au quai et trois tuiles du menu pendant. « Schéma » y était deux fois. Le bouton « Page »
ouvrait une feuille titrée « Page — … », que le quai appelait « Tout voir ». Sur une tablette tenue debout
(820 × 1180), la feuille de l'ACR d'exemple fait 741 px ; la colonne des minuteurs en gardait 279, il restait 484 px :
à 100 % le bloc 4 était hors champ, et « Largeur » ramenait la feuille à 65 % (texte de 11 px rendu à 7 px).

## A977 — « Tout voir » : un mot, une porte, trois vues (renverse A910 « forme écartée » et A389 ; amende A520, A337, A461)

**Décision.**
- **Un seul bouton « Tout voir »**, à la même place avant et pendant : dans l'en-tête avant la session (`#hdrAll`, à la
  place de « Page », à toutes les largeurs), au quai pendant (`#allBtn`, inchangé).
- Il montre **trois vues** par le sélecteur segmenté de l'app : **Liste** (A979), **Page**, **Schéma**
  (`ALL_TABS=['liste','page','schema']`, `allTabsHtml` — un générateur pour les deux lieux).
- **Avant la session**, la porte ouvre la feuille plein écran `#planModal`, titrée « Tout voir — nom de l'aide », le
  sélecteur dans sa barre collante (`#pmSeg`). Rien n'y écrit `state.readMode` (regarder n'est pas régler, v5.6).
  **En session**, la touche du quai bascule la vue de travail comme avant (« Un bloc » ramène), et le sélecteur de
  A910 gagne « Liste » en tête.
- **Disparaissent** : le mot « Page » comme nom de bouton ; le second « Schéma » de l'en-tête au bureau (`#hdrSvg`,
  son câblage `data-prelink="svg"`) ; « Se repérer » comme nom de feuille. Le retrait des entrées « Se repérer » et
  « Schéma » du menu ⋯ est fait par le lot A (planches 5 et 22) ; tant qu'elles existent, « Se repérer » ouvre la même
  feuille sur la Liste (`openPlanSheet()` sans argument).
- **Restent, hors de la porte** : la colonne « Parcours » du bureau (permanente, elle ne s'ouvre pas) ; « Moniteur »
  (autre usage, appareil posé) ; dans Moi › Affichage, le format d'ouverture « Un bloc / Tout voir » garde son mot.
- **Une aide sans algorithme** n'a qu'une Page : la feuille s'ouvre sans sélecteur.
- `openPlanSheet('page')` reste la **Page seule**, sans sélecteur, titrée « Page — … » : c'est le « Plein écran » de la
  Page en session et « Voir sur la Page » d'« Apprendre » (A907) — une feuille qu'on regarde, pas une porte. « Page »
  y est le nom d'une vue, pas d'un bouton.
- Fermée, la feuille vide son sélecteur : il ne reste jamais deux `[data-alltab]` dans le document.
- Dans la feuille, le Schéma perd son bouton « plein écran » (la feuille l'est déjà) ; taper un nœud ferme la feuille
  puis y va, comme le plein écran du Schéma le faisait.

**La Page reste la vue d'ouverture** tant que rien n'est retenu (A978). La planche dessine « Liste » sélectionnée, mais
elle dessine un état, pas un défaut ; « s'ouvrir sur le plan » avait été mis de côté par l'auteur (A924, formes
écartées) et rien ici ne le rouvre.

**Formes écartées.**
- *Variante B — deux portes selon l'intention* : « Tout voir » pour lire (Page · Schéma) et « Aller à… » au quai pour
  sauter à un bloc (la Liste). Plus claire sur l'intention, mais deux boutons au lieu d'un.
- *Garder « Schéma » en bouton d'en-tête au bureau* à côté de « Tout voir » : c'est le doublon que la planche retire.
- *Faire de « Tout voir » une feuille aussi en session* : la touche du quai garde l'aller-retour « Tout voir » ⇄ « Un
  bloc » à la même place (A113, v5.6) ; la planche 14 la dessine ainsi.

**Témoins.** `audit-doctrine` : « CHAPEAU » (un seul bouton « Tout voir » dans l'en-tête, ni `#hdrPage` ni `#hdrSvg` ;
la feuille a trois vues, la Page d'abord ; Schéma et Liste rendus dans la feuille) ; « T8 » (trois façons de regarder
l'aide entière) ; « Remesure · A530-A533 » (844 × 390 : « Tout voir » dans l'en-tête, aucun bouton « Schéma ») ;
« Tout voir · trois vues, colonne repliée sur tablette debout (A977-A981) ».

## A978 — La dernière vue choisie se retient par appareil (renverse « onglet jamais persisté », lot T8, doctrine-js J172)

**Décision.** Changer de vue l'écrit dans la clé locale `ac-all-tab` de l'espace (`allTabSet`, `allTabPref`), lue à
l'ouverture d'une aide et à l'ouverture de la feuille. Une seule mémoire pour la feuille d'avant la session et pour
« Tout voir » en session : c'est la même porte. La clé est dans `WIPE_SPACE_KEYS` (A290) : elle part avec l'espace.
Elle n'est ni synchronisée ni partagée (règle 15 : rien de neuf ne sort de l'appareil).

**Ce qui n'est pas retenu.** L'échelle de la Page (`svZoom`, A924) et le zoom du Schéma repartent de la taille
d'auteur ; la requête de « Chercher dans l'aide » reste une consultation. L'impression force la Page le temps de
l'impression, puis rend la vue (sans écrire la clé).

**Forme écartée.** Retenir la vue par aide : la planche dit « par appareil », et une préférence par aide ferait
ouvrir deux aides voisines sur deux dessins différents.

## A979 — La vue « Liste » est l'ex-feuille « Se repérer » : mêmes gestes, rien de plus (amende A376, A388)

**Décision.** `allListeHtml` rend la liste numérotée à renvois écrits (`preFlowFlatHtml`, lieu `'sheet'` : dépliée),
dans la feuille comme dans « Tout voir » en session, où elle peint « ICI », le fait et le hors-chemin. Ses gestes ont
un site (`allListeAct`) : un renvoi (« → 3 », « ↺ 2 ») saute à la rangée de ce bloc **dans la liste** et la fait
clignoter ; un titre plie son bloc. La liste reste **inerte** : elle ne coche rien et ne déplace pas le parcours
(A376). En session, la vue Liste n'a pas de champ « Chercher dans l'aide » (il fouille la feuille de la Page).

**Purgés** (règle 14, vérifié au grep) : `ovPlanHtml` et l'en-tête `.ov-plan-h` (« Se repérer · le parcours en liste… »,
ses règles et `.ovs-t`/`.ovs-sub` sous lui) — masqué dans la feuille depuis v4.23.0, il n'avait plus d'autre lieu.

**Ce que la Liste ne fait pas.** Elle n'a pas de geste « aller à ce bloc » qui conduirait le parcours : la feuille
« Se repérer » n'en avait plus depuis A376 (`data-plgo` n'est plus émis). La variante B de la planche 3 en faisait une
porte « Aller à… » ; elle est écartée, et ajouter ce geste ici serait une décision de conduite de session à part
entière (un bloc jamais visité entre au bout du journal) — non prise dans ce lot.

## A980 — L'en-tête d'avant la session : `#hdrAll` remplace `#hdrPage`, `#hdrSvg` est purgé (amende A520, A532)

**Décision.** `#hdrPage` devient `#hdrAll` (`data-prelink="tout"`, même gabarit `.hdr-pl`, même icône que la touche
du quai) ; `#hdrSvg`, sa condition de largeur (`mqRail`, `paysageBas`) et la branche `svg` du câblage sont retirés.
Le coût, dit : avant la session, le schéma est à 2 touchers partout (« Tout voir », puis « Schéma ») — c'était 2 au
téléphone (menu ⋯) et 1 au bureau — et à 1 partout quand il est la vue retenue (A978).

**Suivi.** Guide « Prendre en main » (`GUIDE_GESTES`, ligne « Tout voir ») réécrit ; `design/ds/GUIDELINES.md`
(§ feuilles plein écran, § avant la session, § Tout voir, lexique des vues) ; `design/capture.mjs` ouvre la Page par
la nouvelle porte.

## A981 — « Tout voir » sur une tablette tenue debout : la colonne d'état se replie dans la capsule (amende A356, A308 ; laisse A924 et A926 en place)

**Décision.**
- En session, en « Tout voir », quand la mise en page dispose de **moins de 900 px** (`html.zw900`, posé par
  `syncZoomWidth` — jamais une media query, règle 10 ; 900 entre dans `ZOOM_W_STEPS`), la colonne de droite
  (minuteurs, compteurs, jalons, journal, repères) n'est plus rendue : `svReplie()` le décide, `railOn()` est
  désormais LA question « la colonne d'état existe-t-elle ? » pour la lecture d'une aide (capsule, volet, panneau des
  minuteurs, guide). `body.sv-fold` rend à la bande, au quai et à son volet la largeur entière.
- La capsule se comporte alors **comme au téléphone** : minuteur prêt (A916), compteurs, rappel « +n », chevron ; la
  toucher ouvre le volet des minuteurs et des compteurs (`.rt-dock`), Échap le referme. Les minuteurs restent donc à
  un toucher.
- **Quitter « Tout voir » rend la colonne** ; tourner la tablette aussi (franchir 900 re-rend la lecture, comme les
  autres paliers de structure). Le volet ouvert depuis la capsule repliée ne survit pas au retour de la colonne.
- Hors de « Tout voir », avant la session, et au-dessus de 900 px, rien ne change. Au téléphone non plus (la colonne
  n'y existe pas).

**Mesuré** (Chromium, 820 × 1180, ACR d'exemple, « Tout voir » › Page à 100 %) : défileur 784 px pour une feuille de
741 ; aucun défilement horizontal, aucun bord fondu (A926), « Largeur » inutile. Avant : 484 px pour 741. À
1180 × 820 la colonne est là (320 px) et la feuille tient déjà. Le palier vaut pour la mise en page : un bureau de
1100 px à 130 % de taille de texte (846 px effectifs) replie aussi, ce qu'une media query n'aurait pas vu.

**Formes écartées.**
- *Variante B — ne rien replier, ouvrir sur « Largeur »* : « Tout voir » s'ouvrirait à 65 % ; texte à 7 px, sous le
  plancher de 11 px (règle 9).
- *Variante C — la feuille sur une colonne* sous 741 px disponibles : plus de défilement horizontal nulle part, mais la
  feuille n'est plus l'image qu'on imprime.
- *Replier aussi en « Un bloc »* : la planche mesure le portrait comme le meilleur format de la session ; seule la vue
  d'ensemble y perdait.
- *Une media query à 900 px* : interdite pour un seuil de largeur (règle 10).

**À savoir.** 900 est un palier des classes `zw` seulement ; il n'entre pas dans l'échelle fermée des media queries
(`check-paliers` : 360 … 1440, inchangée). Le quai couvre toujours le bas de la feuille (mesuré par la planche, non
traité par elle : la page défile sous le quai, comme en « Un bloc »).

**Témoin.** `audit-doctrine` « Tout voir · trois vues, colonne repliée sur tablette debout (A977-A981) » : colonne
présente en « Un bloc », repliée en « Tout voir » ; feuille à 100 % sans défilement ni fondu ; capsule à minuteur prêt,
compteurs et chevron ; quai pleine largeur ; volet ouvert sans défilement, fermé par Échap ; retour de la colonne à
« Un bloc » et à 1180 × 820 ; nouveau repli à 820 × 1180.

## Notes de version

- **« Tout voir » : un mot, une porte, trois vues.** Avant la session, l'en-tête porte un seul bouton « Tout voir »
  (à la place de « Page ») ; il ouvre une feuille à trois vues, Liste · Page · Schéma. En session, « Tout voir » au
  quai montre les mêmes trois vues. La Liste est l'ancienne feuille « Se repérer ». Le bouton « Schéma » de l'en-tête
  au bureau disparaît : le schéma est une vue de « Tout voir ».
- **La dernière vue choisie est retenue sur l'appareil** (Liste, Page ou Schéma) ; sans choix, « Tout voir » s'ouvre
  sur la Page, comme avant.
- **Tablette tenue debout :** en « Tout voir », la colonne des minuteurs se replie dans la capsule, comme au
  téléphone ; la feuille tient à 100 % sans défiler de côté (ACR d'exemple, 820 × 1180). Les minuteurs restent à un
  toucher (la capsule) et reviennent en colonne dès qu'on quitte « Tout voir » ou qu'on tourne la tablette.
- Rien à faire sur le serveur ; aucun changement du modèle de données.

## Carte par sujet

- **Mode crise : session, quai, capsule, volet** — A981 (« Tout voir » sous 900 px : `svRepliable`, `svReplie`,
  `railOn`, `body.sv-fold`, palier `zw900` ; la capsule porte minuteur prêt et compteurs, la colonne revient en « Un
  bloc »).
- **Parcours, Se repérer, Page, Schéma** — A977 (« Tout voir » : une porte, trois vues Liste · Page · Schéma :
  `ALL_TABS`, `allTabsHtml`, `#hdrAll`, `#pmSeg`, `openPlanSheet('tout')` ; renverse A910 « forme écartée », amende
  A520), A978 (la vue retenue par appareil : `ac-all-tab`, `allTabPref`, `allTabSet`), A979 (la Liste, ex-« Se
  repérer » : `allListeHtml`, `allListeAct`, `.all-liste` ; `ovPlanHtml` et `.ov-plan-h` purgés), A980 (`#hdrPage` →
  `#hdrAll`, `#hdrSvg` purgé).
- **Chrome, fenêtres, clavier, zoom, iOS, retour système** — A981 (`ZOOM_W_STEPS` gagne 900 : un palier des classes
  `zw`, pas une media query).
- **Données, stockage, synchro, sécurité** — A978 (`ac-all-tab` dans `WIPE_SPACE_KEYS`).
- **Outillage, garde-fous, audits** — A977-A981 (`audit-doctrine` : section « Tout voir · trois vues, colonne repliée
  sur tablette debout » ; témoins de l'en-tête et des onglets mis à jour).
