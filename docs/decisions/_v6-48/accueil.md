# Lot v6.48 — chantier « accueil » : la grille des écrans de lieu

**Origine.** Audit design du 17/12/2026 (constats G1, G4, G5, G7-G11, H1-H9, H11, H12 du chantier « accueil »),
mesuré au téléphone (390 × 844), sur tablette (820 × 1180) et au bureau (1440 × 900), clair et sombre. L'auteur :
« OK go pour corriger ABSOLUMENT TOUS les constats », y compris ceux qui rouvrent une décision (H2, H12, et par
conséquence H1, H4, H8, G8) : chaque décision amendée l'est ci-dessous, par écrit. La matière des cartes (fond, bord,
ombre) est le chantier « matière » ; celui-ci tient la grille, les marges, les retraits et les écarts.

Les mesures « après » sont prises sur l'application réelle (jeu réaliste : 114 éléments, 12 catégories, 3 bibliothèques,
8 épinglés, 5 récents, 4 collections ; et le jeu des deux aides d'exemple).

## A1354 — L'en-tête de l'accueil sur la grille du contenu ; un module de tuile ; le compte à côté de son intitulé

**Constat G1** : à 1440 px, champ de recherche 365 → 1005 et « Créer » jusqu'à 1325 pour un contenu 357,5 → 1317,5 ; à
820 px, « Créer » finit 13 px au-delà des cartes. Cause : la gouttière de l'en-tête était calculée sur toute la largeur,
sans le rembourrage de `.home-main` (22 px) ni la place de sa barre de défilement (`scrollbar-gutter:stable`). Deux
modules de tuiles l'un sous l'autre (234 et 153 px) ; le compte d'un groupe calé à droite, à 840 px de son intitulé.

**Décision.**
- `--home-g` intègre les 22 px de `.home-main` et la place mesurée de sa barre de défilement (`--home-sb`, posé par
  `homeSbSync()` depuis `syncZoomWidth`) ; `header.bar`, `#sysBanner` et `.sel-flot` la reprennent à droite.
- Le champ de l'en-tête remplit la colonne jusqu'à « Créer » (`#homeDock .hdr-search{flex:1 1 auto}`, la borne de
  640 px est retirée).
- `.hc-cgrid` (catégories) et les tuiles de collections (A1358) prennent le module de l'Accès direct :
  `repeat(auto-fill,minmax(min(100%/2 - 4px,200px),1fr))` — quatre colonnes au bureau, deux au téléphone.
- En large, le compte d'un groupe de l'accueil est collé à son intitulé (`.dir-lr` masqué, `.hc-shn` à 2 px) — amende
  A1291 (« compte nu calé à droite ») pour l'accueil en large seulement ; le téléphone garde le compte à droite.

**Après** : bureau, champ 357,5 → 1221,5, « Créer » 1231,5 → 1317,5 (contenu 357,5 → 1317,5) ; tablette, 272 → 783 des
deux côtés.

## A1355 — Une grammaire de l'espace : six tokens de rôle pris dans l'échelle fermée

**Constats G4, G10, G11** : neuf retraits de texte dans une carte (12 à 25 px), sept écarts entre groupes (0 à 28 px),
cinq hauteurs de rangée (48 à 58 px). `check-space` ferme l'échelle mais ne nomme aucun rôle.

**Décision.** Tokens déclarés dans `:root` (section « 5 bis. GRAMMAIRE DE L'ESPACE ») :
`--card-pad:16px` (retrait du texte dans une carte), `--gap-lie:8px` (intertitre et son groupe, titre et premier
contenu, filtres et leur liste), `--gap-groupe:16px` (deux cartes d'un ensemble), `--gap-section:24px` (avant un
intertitre de section), `--row-h:52px` (rangée de lieu ou de réglage, celle d'A1293), `--row-h-menu:48px` (rangée de
menu ou de sommaire, A1088). Ils sont appliqués aux écrans de lieu (A1356-A1368) ; les écrans d'autres chantiers ne
les reçoivent que là où c'était mécanique (voir « Hors domaine » plus bas).

## A1356 — Les touches de catégorie au rayon et au retrait de leurs voisines

**Constat G9** : tuile d'Accès direct rayon 14, retrait 14 ; touche de catégorie rayon 12, ombre, retrait 12, 48 px ;
« Sessions » rayon 14, 52 px.

**Décision.** `.hc-cat` : `min-height:var(--row-h)`, `padding:0 var(--card-pad)`, `border-radius:var(--r-4)`, fond
`--work` ; le filet intérieur est retiré (la matière est au chantier « matière »). A1150 (« des touches, pas des
rangées ») est tenu : elles restent séparées, en grille.

## A1357 — « Vos collections » au dessin des autres intertitres de l'accueil

**Constat H6** : `.hc-sh` en 17,5 / 700 / encre pleine, 12 px plus à gauche que « Accès direct » et « Ouvertes
récemment » (13,5 / 600 / `--ink-2`).

**Décision.** `.hc-sh` : `font-size:var(--t-body)`, `font-weight:600`, `--ink-2`, `padding:0 var(--card-pad)`,
`margin-bottom:var(--gap-lie)` — achève A1294.

## A1358 — Au bureau, les collections en tuiles qui ouvrent la collection

**Constat H4** : la colonne de gauche liste déjà les collections ; la page les redisait dans une carte de 208 px de haut,
nom et compte à 870 px l'un de l'autre, et poussait « Ouvertes récemment » sous la ligne de flottaison.

**Décision (amende A587 § 2 au bureau).** Hors `tabnav` et hors `zw900`, « Vos collections » est une grille de tuiles
d'une ligne (`.hc-ctiles`, `.hc-ct` : icône, nom, compte — 52 px, module d'A1354) ; une tuile OUVRE la collection
(`data-hcopen`, `collSeen`) au lieu de la déplier sur place. Le téléphone et la tablette debout gardent la rangée groupée
qui se déplie d'A587 § 2. Le franchissement de `zw900` re-rend l'accueil. Forme refusée rappelée (tête du lot v6.14) :
retirer les collections de l'accueil — non concernée.

**Après** : quatre collections en une rangée de 52 px ; « Ouvertes récemment » remonte, ses cinq rangées visibles.

## A1359 — Les tuiles d'Accès direct à hauteur égale, la méta ancrée en bas, une chose par ligne

**Constat H1** : trois hauteurs de tuile (97,9 · 117,4 · 113,5 px), une méta d'une à trois lignes, des « · » suspendus,
une césure automatique dans « Intubation en sé-quence rapide ».

**Décision (amende A1128 sur un point : l'état passe sous la catégorie).** Grille `grid-auto-rows:1fr` ; la tuile est
une colonne, `.dir-sub` en `margin-top:auto` ; bibliothèque (si partagée), catégorie, état, chacun sur sa ligne, sans
séparateur (la règle du « · » des tuiles est retirée) ; `hyphens:manual` sous `zw560` (un titre médical ne se coupe pas
au milieu d'un mot). L'ordre d'A1128 est gardé.

**Après** : toutes les tuiles d'une grille à la même hauteur (115,5 px au jeu réaliste), méta à 12 px du bas, aux trois
formats ; plus aucun « · » suspendu.

## A1360 — Un bouton de la rangée collante ne plie jamais son libellé

**Constat H5** : « ‹ SMUR 72 » sur deux lignes dans une pilule de 40 px, 72 px libres à côté.

**Décision.** `.pg-top .pg-btn{white-space:nowrap}` ; le bouton de gauche peut rétrécir (`.pg-l{min-width:0}`,
`max-width:100%`) et son nom s'ellipse (`.pg-bk-t`) plutôt que de passer à la ligne.

**Après** : « ‹ SMUR 72 » sur une ligne (18 → 134,5) ; « ‹ Déchocage CH Le Mans » aussi.

## A1361 — Au téléphone et sur tablette debout, les filtres du catalogue sur une rangée qui défile

**Constat H7** : cinq puces sur deux lignes (72 px), première aide à 279 px (33 % de l'écran) ; « A → Z » et « À
traiter » hors de l'écran en une ligne.

**Décision.** Sous `tabnav` ou `zw900`, `.ctg-fs` ne passe plus à la ligne : rangée qui défile, bord fondu d'A926
(`svFondu`, `.ctg-fs.fd-r/.fd-l`), débord jusqu'aux bords au téléphone. Ordre d'usage (validé par l'auteur) :
« À traiter » et les autres états d'abord, puis le tri, le type, la bibliothèque, la catégorie (`ctgFiltresHtml`).

**Après** : barre de 32 px (+ 4 px de marge pour l'anneau), première rangée à 242,8 px au téléphone.

## A1362 — « Gérer les catégories » détaché de la liste

**Constat G5** (bibliothèque unique) : la liste et la carte « Gérer les catégories » se touchaient (0 px), coins pincés ;
« Mes collections » à 16 px.

**Décision.** `.ctg-page>.dir-wrap{margin-bottom:var(--gap-groupe)}`. **Après** : 16 px, comme les cartes suivantes.

## A1363 — Dans une liste, l'état ordinaire se tait

**Constat H2** : « Tout », 98 rangées sur 114 répètent « Validé(e) MM/AAAA », dans 92 cas sur une ligne à part avec un
« · » suspendu ; 75,9 px de moyenne, six rangées visibles.

**Décision (amende A1123 et A933 pour les listes).** `dirStateHtml(x,fem,isLive,liste)` ne rend rien pour un élément
validé ET daté quand `liste` est vrai — les rangées du répertoire, du catalogue et des récents (`!_rowCtx.tile&&!inQ`).
« brouillon », « à relire », « △ À revérifier », « sans date » restent écrits : ils deviennent les seuls mots d'état de
la liste. Les tuiles d'Accès direct (A1128), les résultats d'une recherche et l'atelier d'import gardent l'état complet.

## A1364 — La méta d'un résultat de recherche passe à la ligne au lieu de se comprimer

**Constat H3** : au téléphone, catégorie et bibliothèque coupées à trois lettres (« Tra… », « SM ») dans une sous-ligne de
254 px ; au bureau, l'état à 600 px du titre.

**Décision (applique A589 « jamais tronquée »).** `.dir-grid.flat .dir-sub` passe à la ligne ; catégorie et pastille de
bibliothèque ne rétrécissent plus ; l'état suit la méta (au téléphone sur sa ligne, au bureau après un « · »), plus
poussé au bord droit.

**Après** : téléphone, cartes de 122 px (143 avec un nom de bibliothèque long), rien de coupé ; bureau, 103 px.

## A1365 — Dans le volet des bibliothèques, une sous-ligne d'une ligne

**Constat H8** : « partagée · 4 brouillons · 2 à revérifier » sur deux lignes dans 160 px ; rangées de 75 à 96 px contre
57 au volet voisin.

**Décision (amende A1022 dans le volet, reprend le mot d'A1146).** Dans `.ctg-v1`, la sous-ligne dit « n à traiter »
(`ctgTraiterTxt`) au lieu du détail ; elle tient sur une ligne (ellipse au besoin) ; gouttière de 8 px.

**Après** : trois rangées de bibliothèque à 57,1 px.

## A1366 — Le vide d'une recherche donne deux gestes ; une correction se lit comme un titre

**Constat H9** : « zzqxw » au téléphone, deux phrases puis 51 % de vide, aucun geste ; crans de type affichés sans
effet possible ; la correction en 13,5 gris sur deux lignes.

**Décision.**
- Sous les deux phrases de `srchVideHtml`, « Effacer la recherche » (`data-srchclear`, le geste de la croix du champ) et
  « Parcourir les bibliothèques » (`data-srchtout` : vide la requête, ouvre « Tout » du catalogue), `.btn` contour, dans
  `.srch-acts`.
- Les crans « Tout · Aides · Protocoles » ne paraissent pas quand ils ne peuvent rien changer (`srchCransUtiles` : rien
  trouvé dans « Tout », aucun document) — au bureau (`srchBarHtml`) comme au téléphone (`syncDockFilt`).
- La correction : « Résultats pour « anaphylaxie » » en 15 encre pleine (`.fix-t`), et dessous, en 13,5 gris,
  « au lieu de « anafilaxie » » (`.fix-s`). Le témoin d'`audit-doctrine` (« v5.6 · tolérance orthographique ») lit la
  nouvelle phrase.

## A1367 — « Par catégorie » quand elle mène ailleurs que l'écran, y compris avec un historique

**Constats H11, H12** : le premier jour, deux tuiles et deux catégories qui mènent aux deux mêmes aides, puis 58 % de
vide ; dès qu'une aide a été ouverte, la section disparaît — 114 éléments, quatre touchers pour une aide ni épinglée ni
récente.

**Décision (amende A1150 : « Dès qu'il y a un historique, les récents reprennent leur place » ; seuil « dès deux
catégories »).** Dans `lanceurBasHtml`, `vus` = tuiles + récents ; « Par catégorie » paraît quand la liste dépasse `vus`
et compte au moins deux catégories, AVEC ou SANS historique, placée SOUS « Ouvertes récemment » ; son compte d'intertitre
se tait (il redisait le total). Tant que tout tient en tuiles, une rangée d'invitation `.hc-inv` (« ＋ Créer une aide »,
« Importer un fichier » — les portes de « Créer ») compose le bas, et « Toutes les aides et protocoles » se tait (il
menait aux mêmes éléments). Pas de bandeau (A908) : une rangée de la page.

**Après** : deux exemples → tuiles, invitation, « Sessions » ; 114 éléments avec historique → tuiles, récents, « Par
catégorie » (quatre colonnes au bureau, deux au téléphone), « Sessions ».

## A1368 — La grammaire appliquée aux écrans de lieu

**Constats G4, G10, G11 (partie lieu).**
- Titre et sous-titre de page sur le bord des cartes : `.pg-ttl{margin:2px 0 12px}`, `.pg-sub{margin:4px 0 0}`.
- Retraits : tuiles d'Accès direct, intertitres de groupe (`.dir-book .dir-l`), touches de catégorie à `--card-pad`.
- Écarts : `.qa-sec`, `.hc-sec`, `.dir-book` à `--gap-section` ; intertitre → groupe `.dir-book .dir-g` 10 → 8
  (`--gap-lie`) ; filtres → liste du catalogue 19,8 → 8 (`.ctg-fs`) ; sous-titre de bibliothèque `--gap-lie` ;
  `.ctg-book` à `--gap-groupe`.
- Hauteurs : `.ctg-row` à `--row-h` ; les volets du catalogue (un sommaire) à `--row-h-menu`.

## A1369 — La réserve du rail A→Z seulement là où le rail peut venir

**Constat G8** : au téléphone, 18 px de marge à gauche et 26 à droite sur Moi, Suivi et le lanceur ; cartes décentrées
de 4 px par rapport à la barre d'onglets, et 8 px plus étroites que sur l'écran d'une aide.

**Décision (amende C53 de `doctrine-css.md`).** `body.home-liste` est posé par `renderHomeList` sur les vues qui peuvent
porter le rail (répertoire hors lanceur, « Tout » et catégorie du catalogue, résultats d'une recherche) ; la réserve
`--home-pr:8px` n'existe que là, et y reste constante rail ou pas — ce que C53 protège. `.pg-top` suit (`--home-pr`).

**Après** : accueil, Moi, Suivi, racine des Bibliothèques : cartes 18 → 372 (centrées sur la barre d'onglets) ; « Tout »
et recherche : 18 → 364 comme avant.

## A1370 — Le segmenté de « Suivi » à sa mesure

**Constat G7** : 720 px au bureau, 236 px par cran pour un mot de 42 px.

**Décision.** `.sv-lieu{max-width:420px}`, calé à gauche sur le titre ; hauteur inchangée (40 px). **Après** : bureau
357,5 → 777,5, pastille de 136 px ; téléphone inchangé (354 px).

## Hors domaine — signalé, non fait ici

- **G7, session** : « n étapes restantes » (`.cont-rest`, 588 px au bureau) à borner à 360 px calé à droite —
  chantier « session ».
- **G7, Moi** : rangées dans une colonne de 560 px — chantier « moi ».
- **G4, Moi** : `.acct-list .mm-row` (12 → 16), `.set-row` (padding-left 18 → 16), notes sous une carte (`.st-hint`,
  `.set-more`, `.dev-note`, `.me-grp>p`) à `--card-pad` — chantier « moi ».
- **G10, Moi et écran d'une aide** : `.acct-card` (10 → 16, `--gap-groupe`), `.acct-zone` (18 → 16), `.set-row`
  (6 / 12 → 8 dans un groupe), `.auth-stats-h`, `.conf-block` (10 → 16, à vérifier sur la hauteur de l'écran d'une aide)
  — chantiers « moi » et « session ».
- **G11, Moi** : rangées de Moi 48 → 52 (`--row-h`), `.set-row` 58 → 52 (le segmenté garde 44), « Thème » et « Taille du
  texte » réunis dans une carte à filet — chantier « moi ». `.mm-row` (menus) reste à 48 : `--row-h-menu` est prêt.
- **G9, matière** : le filet intérieur de `.hc-cat` est retiré pour la mettre au plat des tuiles voisines ; fond, bord et
  ombre des cartes restent au chantier « matière ».
- **Observé, non traité** : dans une rangée de liste dont la pastille de bibliothèque passe à la ligne, le « · » qui la
  précède reste en fin de ligne (« Protocole · Métabolique · » puis la pastille) — antérieur à ce lot, A621 à reprendre.
