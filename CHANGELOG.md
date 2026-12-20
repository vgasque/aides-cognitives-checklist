# Journal des modifications

## [6.55.6] — 2026-12-20
Un rôle, un dessin : les cartes, les rangées de liste, les sous-titres et les titres ont chacun une seule forme, écrite
au contrat de design ; toute feuille du bas a sa croix (A1482-A1483, `docs/decisions/lot-v6-55-6.md`). Rien à faire sur
le serveur ; rien ne change dans le modèle.

- **La carte** : quatre dessins coexistaient (sans filet sur l'accueil, avec filet et ombre aux Bibliothèques, filet
  sans ombre dans Moi, sans filet dans Suivi, filet d'une autre teinte dans Veille et IA). Toutes ont maintenant le
  même fond, le même filet, le rayon de 14 et l'ombre le jour. `.su-card` et `.vi-card` entrent dans la règle maîtresse.
- **La rangée de liste** devient un composant du contrat (`rangee-liste`) : icône de tête 18 px dans une case de 24,
  texte au même bord partout, chevron 14 px à l'encre décorative, même retrait droit. Avant : chevrons de 14, 16 et
  18 px en trois encres, icônes de 14 à 20 px.
- **Le sous-titre d'une rangée** est au style « meta » (12, graisse 500) partout ; il était en 400, 500 ou 600 selon
  le lieu.
- **Titres** : au bureau, le titre de chaque lieu est à 28 comme celui de l'accueil (24 ailleurs) ; au téléphone,
  toute fenêtre plein écran a le titre d'une page (24), plus 17,5 pour treize d'entre elles.
- **La croix** (décision de l'auteur, « Croix partout ») : les menus en feuille (Trier, Type, Catégorie, « Gérer… »,
  le ⋯ d'une aide) portent la même croix ronde que les fenêtres, sur la ligne du titre, au-dessus des rangées. Ils se
  ferment toujours aussi en tirant la poignée ou en touchant le voile.
- **Témoin ajouté** (`audit-doctrine`, A1482) : à 390 px clair et sombre et à 1 280 px, il parcourt les quatre lieux
  et Moi et exige une seule valeur par rôle (carte, chevron, icône, bord du texte, sous-titre, titres, croix) ; éprouvé
  capable d'échouer. Le témoin d'A537 suit (le groupe compact a la matière de la carte).
- **Non vérifié** sur iPhone ni sous WebKit (absent du poste) ; la CI joue WebKit.

## [6.55.5] — 2026-12-19
Un seul dessin d'intertitre de groupe dans les quatre lieux (A1481, `docs/decisions/lot-v6-55-5.md`). Rien à faire sur
le serveur ; rien ne change dans le modèle.

- **« Vos bibliothèques »** (signalé sur iPhone) : l'intertitre était en 12 px gras, collé au bord des cartes, sans
  compte. Il prend le dessin de ceux de l'accueil (13,5 · 600 · gris, au bord du texte des cartes) et son compte à
  droite, comme « Collections ».
- **Suivi et Moi › Veille et IA** : les intertitres (« D'abord », « Cette semaine », « Veille »…) et leurs comptes
  s'alignent sur ceux de l'accueil ; les cartes de Suivi prennent le même retrait que les autres cartes de l'app
  (14 → 16 px), et la note sous un groupe part du texte de la carte.
- Restent à dessein : « D'abord » en gras à l'encre, « △ En retard ou échu » en ambre.
- **Témoin ajouté** (`audit-doctrine`, A1481) : il mesure les intertitres de groupe des quatre lieux au téléphone et
  échoue au premier qui n'a pas le corps, la graisse ou le bord de ceux de l'accueil. Les garde-fous existants ne
  vérifiaient que des valeurs sur l'échelle (12 px et le gras en font partie), jamais le rôle ni le retrait.
- **Banc visuel** (390 et 1440 px, clair et sombre) : seules bougent les surfaces de Suivi, de Moi › Veille et IA, la
  carte « Suivi » de l'éditeur et les notes sous un groupe.
- **Non vérifié** sur iPhone ni sous WebKit (absent du poste) ; la CI joue WebKit.

## [6.55.4] — 2026-12-19
Un menu en feuille fige la page derrière lui, et le tirer ne fait plus rebondir son contenu (A1479-A1480, `docs/decisions/lot-v6-55-3.md`). Rien à faire
sur le serveur ; rien ne change dans le modèle.

- **« Gérer… » et les autres fenêtres courtes** (signalé sur iPhone après la v6.55.3) : la fenêtre suivait le doigt
  pendant qu'iOS faisait aussi rebondir son contenu. Le geste pris, la fenêtre le garde seule. Une fenêtre longue
  défile comme avant ; une rangée de pastilles qui défile de côté aussi.
- **La page derrière « Gérer… » ne défile plus** (A1480, précisé par l'auteur) : un menu en feuille (« Gérer… »,
  « Ranger », le menu ⋯…) fige maintenant la page derrière lui, comme une fenêtre. Glisser à côté ne la fait plus
  bouger ; toucher à côté ferme toujours le menu.
- **Témoins** ajoutés à la section A1478 d'`audit-doctrine`, éprouvés capables d'échouer.
- **Non vérifié** sur iPhone ni sous WebKit (absent du poste).

## [6.55.3] — 2026-12-19
Toute feuille qui porte une poignée se ferme en la tirant (A1478, `docs/decisions/lot-v6-55-3.md`). Rien à faire sur
le serveur ; rien ne change dans le modèle.

- **« Gérer… » des Bibliothèques se ferme en le tirant vers le bas** (signalé au téléphone). Le dessin des feuilles
  avait été unifié en v6.50, pas leur geste : il restait câblé à quatre fenêtres nommées. Se tirent désormais aussi
  tous les menus en feuille (Ranger, Catégorie, Bibliothèque, collections…), le menu ⋯, « Images du texte » et la
  revue d'une aide écrite par l'IA (qui demande avant de jeter, comme son ✕).
- **Le geste suit la classe**, plus une liste : toute feuille du bas ajoutée demain se tire d'office.
- **« Gérer » de l'accueil** (ouvert depuis « Affichage ») devient une feuille du bas au téléphone, comme ses voisines ;
  au bureau, inchangé.
- **Nouveau témoin** dans `audit-doctrine` (section A1478), éprouvé capable d'échouer.
- **Non vérifié** sur iPhone ni sous WebKit (absent du poste) ; la CI joue WebKit.

## [6.55.2] — 2026-12-19
Les bulles du haut ne se recouvrent plus (A1476,
`docs/decisions/lot-v6-55-2.md`). Rien à faire sur le serveur ; rien ne change dans le modèle.

- **« ‹ Bibliothèques » ne passe plus sous « Sélectionner »** dans Bibliothèques › « Tout » (signalé sur un iPhone de
  402 pt ; 18 px de recouvrement mesurés). La rangée collée donne la place aux boutons d'abord : la droite garde sa
  largeur, le retour cède et finit en « … », le petit titre prend ce qui reste. « Sélectionner » et « Créer » ont
  8 px entre eux au lieu de se toucher.
- **Nouveau témoin** dans `audit-doctrine` : aucun bouton de la rangée ne recouvre son voisin ni ne sort de l'écran,
  à l'accueil, dans « Tout » et dans une bibliothèque, de 320 à 440 px, à 100 et 130 %. Il manquait : les témoins
  existants mesuraient le débord et le texte coupé, jamais le recouvrement.
- **Non vérifié** sous WebKit (absent du poste) ; la CI le joue.

## [6.55.1] — 2026-12-19
iOS 27.3 : 16 px rendus en haut de l'app installée (A1475, `docs/decisions/lot-v6-55-1.md`). Rien à faire sur le
serveur ; rien ne change dans le modèle.

- **Safari 27.3 corrige le flou trop marqué du bord haut des apps de l'écran d'accueil** (notes de Safari 27.3,
  « Web Apps »). La descente de 16 px qui écartait l'en-tête de ce flou depuis la v5.30.3 (A373) est retirée là où
  la correction existe : tout le contenu remonte de 16 px sous l'heure. Les iPhone restés en iOS 27.0 à 27.2 la
  gardent.
- Le sol opaque sous l'heure et la bande unique une fois défilé restent : le flou est atténué, pas supprimé.
- Retour arrière en une ligne si le haut paraît encore délavé sur iOS 27.3 : retirer le bloc `@supports` d'A1475.
- **Non vérifié sur iPhone** ni sous WebKit (absent du poste) ; la CI joue WebKit.

## [6.55.0] — 2026-12-19
L'unité, lot 7 : le premier regard et la copie (A1474).
- « Collections » sans possessif partout où le mot s'affiche (titres, menus, feuilles, onglet de Moi) ; la notice dit « Les collections sont à vous seul. » ; `check-lexique` retire « Mes / Vos collections ».
- La bannière système au corps de l'information, « Nouvelle version prête. ».
- La carte d'une invitation ou d'une demande au dessin des cartes (`--card-pad`, bord d'action) ; un seul bouton plein, celui de la première carte ; en grille à partir de 780 px.
- Bienvenue à 320 px et 130 % : les liens l'un sous l'autre, sans « · » orphelin.
- Des mots pour un soignant : « l'établissement » au lieu de « l'instance », « État du serveur », « Mise à jour à », phrases de Moi › Données réécrites.
- Non retenus, et pourquoi (`lot-v6-55.md`) : la couleur du manifeste (A1388), deux tuiles par rangée au téléphone (A537), H09, H10, M14.

## [6.54.0] — 2026-12-19
L'unité, lot 6 sur 8 : le mode crise (A1473, `docs/decisions/lot-v6-54.md`). Rien à faire sur le serveur ; rien ne
change dans le modèle.

- **À 320 px et 130 %, la session dit ses noms en entier** : le nom de l'aide ne cède plus la place à « · adulte »,
  « 0/4 » monte sur la ligne de « Bloc 1 » (« Reconnaissance & alerte » ne se coupe plus au milieu du mot), la
  capsule dit « +2 » ou rien, jamais « 2. ».
- **Une complication se dit une fois** : « Complication » en mot ambre sur la ligne « En cours », la tuile ⚡ comme
  numéro ; la pastille « ⚡ COMPLICATION » du titre est retirée.
- **Sur un très grand écran** (au-delà de 1 440 px), le quai suit la colonne centrale au lieu de couvrir la colonne
  d'état.
- **Imprimer depuis « Tout voir »** n'imprime plus la fenêtre ni la Page en double.
- **La Conduite plein écran** : la piste « Cartes | Frise » se voit, le nom de l'aide passe sur deux lignes,
  « Conduite » n'est plus coupé dans la colonne.
- **Le compte rendu** : une vraie marge, un bilan en chiffres clés au même dessin (la durée en tête), les valeurs des
  compteurs et minuteurs alignées à droite.
- **Les grands chiffres de la Conduite** lisent une échelle d'affichage du contrat (`--t-d1` à `--t-d6`) au lieu de
  sept exemptions ; aucun pixel ne change.
- **Reporté** (maquette à relire d'abord) : le geste compté et le journal de la Conduite à un seul dessin, le retour
  et les boutons de session en variantes nommées, le registre CRITIQUE/VIGILANCE à une écriture, la capsule sur
  tablette, la barre de zoom unique.
- **Vérifié** : 2 367 tests (Chromium), 36 garde-fous ; audit complet 40/40 ; banc de 312 captures relu, captures
  dédiées (complication, compte rendu, quai à 1 920 et 2 560 px). **Non vérifié** : WebKit (la CI le joue), un iPhone.

## [6.53.0] — 2026-12-19
L'unité, lots 4 et 5 sur 8 : le texte, les états (A1471-A1472, `docs/decisions/lot-v6-53.md`). Les deux lots
partent ensemble : l'audit complet du lot 4 a tourné pendant l'écriture du lot 5, il a été rejoué une fois sur
l'ensemble. Rien à faire sur le serveur ; rien ne change dans le modèle.

- **Le texte sur l'échelle** : le code d'un protocole (`ACR-01`…) au corps du texte, en 600, au rayon commun ; les
  étiquettes de champ en 600 partout.
- **Les pastilles de section de l'éditeur** rejoignent la règle maîtresse de la puce (même bord, même choisi plein).
- **Un interrupteur désactivé se voit** (opacité commune des contrôles éteints, curseur neutre).
- **Au doigt, l'anneau d'ouverture d'une fenêtre se tait** : il reste au clavier.
- **Mouvement réduit** : les fenêtres et les feuilles apparaissent en fondu court au lieu de surgir.
- **Vérifié** : 2 367 tests (Chromium), 36 garde-fous ; audit complet 40/40 ; banc de 312 captures relu.
  **Non vérifié** : WebKit (la CI le joue), un iPhone.

## [6.52.0] — 2026-12-19
L'unité, lot 3 sur 8 : les surfaces (A1470, `docs/decisions/lot-v6-52.md`). Rien à faire sur le serveur ; rien ne
change dans le modèle.

- **La carte a une règle maîtresse** : sa matière (fond, filet, rayon, ombre) était recopiée dans 40 règles ; elle
  vit en un seul lieu qui nomme ses porteurs. Aucun pixel ne change à cette étape (vérifié au banc) ; une refonte de
  la carte se fera désormais en une ligne.
- **La nuit, la pastille choisie d'un segmenté se voit** (« Thème », « Taille du texte »…) : elle avait la couleur
  de la carte.
- **Les rangées de réglage respirent** : même retrait à gauche et à droite, le segmenté ne colle plus au bord.
- **Vérifié** : 2 367 tests (Chromium), 36 garde-fous ; audit complet 39/40, la section « lien perdu » du partage
  rouge sous charge puis verte rejouée seule (7/7), rien du partage n'a changé ; banc de 312 captures relu.
  **Non vérifié** : WebKit (la CI le joue), un iPhone.

## [6.51.0] — 2026-12-19
L'unité, lot 2 sur 8 : les commandes (A1469, `docs/decisions/lot-v6-51.md`). Rien à faire sur le serveur ; rien ne
change dans le modèle.

- **En-tête des éditeurs** : ses cinq boutons ont le rayon, le corps et la graisse des autres boutons ; « 1 remarque »
  s'écrit à l'encre et non plus en légende grise ; le retour et « ⋯ » de la barre ne portent plus d'ombre.
- **Une seule puce de filtre** : même bord (plus marqué, une puce se vise), même graisse, et une puce choisie est
  pleine partout (les filtres des Bibliothèques et les pastilles du suivi étaient teintés).
- **Une seule étiquette d'état** (« à relire », « brouillon », synchro, veille…) : même rayon, même graisse ; seule la
  couleur du registre change.
- **Un seul trait d'icône** : 1,75 px à l'écran, quelle que soit la taille de l'icône (il allait de 0,6 à 2,2 px) ; les
  icônes en points (⋯, ⠿) gardent le leur.
- **Vérifié** : 2 367 tests (Chromium), 40/40 tâches de l'audit, 36 garde-fous ; banc de 312 captures relu (le trait
  des icônes touche tous les écrans, d'un dixième de pixel). **Non vérifié** : WebKit (la CI le joue), un iPhone.

## [6.50.0] — 2026-12-19
L'unité, lot 1 sur 8 : les fenêtres (A1467-A1468, `docs/decisions/lot-v6-50.md`). Rien à faire sur le serveur ; rien ne
change dans le modèle.

- **Thèmes de plateforme retirés** (A1467, décision de l'auteur) : les blocs `apple-2026` et `material-3` sont partis,
  `PLATEFORMES` est vide. Reste la structure : chaque composant lit ses propres réglages, et `check-contrat` refuse
  tout thème qui toucherait autre chose qu'eux.
- **Une seule feuille du bas** au téléphone (`.ai-modal.bas`) pour « Créer », « Affichage », les réglages d'une étape,
  d'un minuteur et d'une image, l'atelier d'import et la revue de l'IA : même hauteur (92 % de l'écran visible), même
  poignée, même rayon, et elle arrive du bas. Les réglages d'une étape ou d'un minuteur apparaissaient au milieu de
  l'écran avec un fondu ; l'atelier et la revue montaient à 94 %.
- **La croix de fermeture se voit** : un rond gris sur la carte blanche (il était blanc sur blanc), blanc sans filet ni
  ombre sur une page, centré sur le titre.
- **« Terminé »** d'une feuille de réglages est une action en texte bleu, plus un bouton plein.
- **La nuit**, menus et fenêtres ne portent plus d'ombre noire sur le fond noir.
- **Les confirmations posent leur question en titre** (« Supprimer la session du … ? ») au lieu de « Confirmer ».
- **Vérifié** : 2 367 tests (Chromium), 40/40 tâches de l'audit, 36 garde-fous ; banc de 312 captures relu (seules
  les fenêtres et les ombres de nuit changent). **Non vérifié** : WebKit (la CI le joue), un iPhone.
- **Doc** : les entrées 6.43.0 et 6.44.0 du journal rejoignent `docs/changelog/v6.md` (20 entrées gardées).

## [6.49.0] — 2026-12-19
L'unité, lot 0 sur 8 : les fondations invisibles (A1465-A1466, `docs/decisions/lot-v6-49.md`), d'après l'audit design
de la cinquième passe. **Aucun pixel ne change** : 312 captures (39 surfaces, 4 tailles, 2 thèmes) identiques avant et
après, horloges masquées. Rien à faire sur le serveur ; rien ne change dans le modèle.

- **Tokens de composant (étage 3 du contrat)** : bouton, puce, segmenté, rangée de menu, carte, fenêtre, notice, champ et
  anneau de focus lisent leurs propres réglages (`--btn-*`, `--chip-*`, `--card-*`, `--sheet-*`, `--field-*`,
  `--focus-*`…), qui valent les rôles d'avant. Un contexte pose un réglage au lieu de redessiner la famille ; les
  42 copies de la matière de carte et les 151 anneaux de focus recopiés lisent désormais ces réglages.
- **Thèmes de plateforme (étage 4), inactifs** : `apple-2026` et `material-3`, un bloc chacun, qui ne réécrivent que
  l'étage 3 ; vérifiés par `check-contrat` (point 9). Ils ne servent qu'à la galerie ; en adopter un sera une décision.
- **Empilement en sept strates** (`--z-collant` … `--z-dessus`) : les 47 `z-index` globaux s'écrivent par leur strate.
- **Quatorze styles de texte nommés** au contrat (`TEXTES`), cible du lot 4.
- **Outils** : `design/banc.mjs` (banc de non-régression au pixel), `design/galerie.mjs` (les familles et les thèmes de
  plateforme), `check-familles` (36ᵉ garde-fou : cliquet des règles qui redessinent une famille par son contexte).
- **Vérifications** : `npm run check`, `npm test` (Chromium ; WebKit non installé ici, joué par la CI), passe d'audit
  complète (40/40 tâches vertes) ; références visuelles reprises sur cette machine.

## [6.48.3] — 2026-12-19
Une ombre à angles vifs autour des sections de l'accueil, signalée sur iPhone (A1464, `docs/decisions/lot-v6-48-3.md`).
Rien à faire sur le serveur ; rien ne change dans le modèle.

- **Bug corrigé — ombres coupées sur l'accueil** : « Accès direct », « Vos collections », « Ouvertes récemment » et
  chaque groupe du répertoire étaient entourés d'un rectangle d'ombre aux coins carrés, intertitre compris. Le groupe
  (transparent) portait l'ombre de carte depuis la v6.48 ; seule la carte arrondie la porte désormais.
- **Témoin** : section « v6.48.3 · A1464 » d'`audit-doctrine` (aucune ombre sans fond sur l'accueil, lanceur et
  répertoire, 390 et 1 280 px), rouge sur la v6.48.2, verte sur la v6.48.3.
- **Vérifications** : `npm run check`, `npm test` (Chromium ; WebKit non installé ici, joué par la CI) et passe d'audit
  complète.

## [6.48.2] — 2026-12-18
Chasse aux bugs du 18/12/2026 (A1462-A1463, `docs/decisions/lot-v6-48-2.md`) : deux défauts du partage « par l'écran »
quand la caméra est refusée, reproduits et mesurés avant correction. Rien à faire sur le serveur ; rien ne change dans
le modèle ; rien de nouveau ne traverse le réseau (règle 15 inchangée).

- **Bug corrigé — « Recevoir » du bandeau « Par l'écran »** : caméra refusée, le toucher ne disait rien (erreur de page,
  ou carte « Caméra non autorisée » peinte dans une feuille fermée). La feuille du partage s'ouvre et dit le refus, avec
  « Autoriser la caméra » et « Continuer sans partage ».
- **Bug corrigé — « Recevoir en retour »** : caméra refusée, le code de l'hôte restait figé sous « en cours d'envoi »
  et les deux boutons de la carte ne faisaient rien. L'envoi reprend, « Autoriser la caméra » réessaie, « Continuer
  sans partage » ferme la feuille.
- **Témoin** : section « v6.48.2 · A1462-A1463 » d'`audit-doctrine`, rouge sur la v6.48.1 (4 contrôles sur 4), verte
  sur la v6.48.2.
- **Passe sans autre constat** : débordements (5 formats, 100 et 130 %, clair et sombre), « Moi » en deux volets au
  bureau, `migrate` rejoué au hasard, environ 20 000 touchers au hasard.
- **Vérifications** : `npm run check`, `npm test` (Chromium ; WebKit non installé ici, joué par la CI) et passe d'audit
  complète.

## [6.48.1] — 2026-12-18
Les régressions de la v6.48 signalées sur l'app publiée — « du contenu plus large que le reste et des boutons mal
placés » —, retrouvées en comparant 18 écrans en v6.47 et en v6.48 au téléphone, sur tablette et au bureau (A1461,
`docs/decisions/lot-v6-48-1.md`). Rien à faire sur le serveur ; rien ne change dans le modèle.

- **Le champ de recherche** ne dépasse plus la page qu'il coiffe : au bureau, sans « Créer » (Suivi, Sessions, Moi,
  Administration), il s'arrête au bord de la page au lieu de courir sur toute la colonne.
- **« adulte · à relire »** : le point de séparation reprend sa place au milieu de son écart, il ne colle plus au mot
  d'avant.
- **Le contenu rédigé vide** d'un protocole : « Écrire le contenu » et « Coller du Markdown… » partent du bord gauche
  de la carte, alignés sur les champs d'Identité, au lieu d'être centrés.
- Un témoin d'audit nouveau (« A1461 ») garde les trois.


## [6.48.0] — 2026-12-17
Le quatrième audit design corrigé en entier — ses 105 constats, y compris les 17 qui rouvraient une décision écrite — et
un CONTRAT DE DESIGN pour que l'unité du langage tienne d'une version à l'autre (A1314-A1460,
`docs/decisions/lot-v6-48.md`). Rien à faire sur le serveur ; rien ne change dans le modèle.

- **Session** : le registre se lit en mot (CRITIQUE, VIGILANCE) et la case critique a sa forme ; un minuteur qu'un geste
  relance se tait dans la capsule ; plus de césure en plein mot ; quai et feuille du quai opaques, le voile du quai à
  toutes les largeurs ; « Reprendre » en contour tant que la complication n'est pas traitée ; aucun libellé de la
  Conduite ne dépend d'une ellipse ; au téléphone, « Tout voir » sans le fil (+160 px, loupe au bout du segmenté, zoom
  flottant au-dessus du quai — amende A1206 § 5) ; un vocabulaire d'appui sous le doigt et un anneau de focus commun ;
  dix styles de texte au lieu de 26 à 42 par écran ; l'échéance de revérification se voit à l'ouverture.
- **Matière** : une rampe de gris à neuf pas par thème, quatre niveaux d'élévation, un seul dessin de carte (un filet la
  nuit), le verre opaque en session et assumé à 80 % sur les onglets, une feuille du bas qui arrive du bas et une fenêtre
  qui sort, des rayons concentriques, un plancher de survol mesuré, la nuit plus lisible (vert, sélection, catégories).
- **Accueil** : une grammaire de l'espace (`--card-pad`, `--gap-*`, `--row-h`) appliquée à tous les écrans de lieu, des
  tuiles à hauteur égale dont la méta tient une chose par ligne, les collections en tuiles au bureau, les filtres du
  catalogue sur une rangée qui défile, l'état ordinaire qui se tait, un « · » qui ne finit ni ne commence une ligne.
- **Éditeurs et documents** : le texte d'un protocole a une mesure et l'éditeur écrit à la largeur de la lecture ; liens,
  surligné, sources en bloc du document ; « Supprimer » neutre au repos ; le compte rendu et le protocole imprimé sur un
  même papier, à pied paginé ; le vrai logo au premier lancement ; **l'icône prend le bleu de l'application** (sur
  iPhone, elle ne change qu'en réinstallant l'application sur l'écran d'accueil).
- **Moi, Suivi, Administration** : « Moi » en deux volets au bureau, « Affichage et alarmes » en une carte, la
  synchronisation en interrupteur, les membres d'une bibliothèque en liste groupée, « Veille et IA » et Administration ›
  IA sans mot d'informaticien, la voix des messages (le soignant, pas le logiciel), chaque fenêtre à sa largeur.
- **Signes** : tout pictogramme est un tracé, plus jamais un caractère (`check-icons`) ; les polices embarquées portent
  les signes cliniques (re-découpées, nouveau cache) ; la croix dessinée ; les chiffres d'un compte qui change
  tabulaires ; trois familles à emploi gardé (la serif pour la marque et le document, le mono pour les valeurs) ; 11 et
  12 px ne font plus qu'un cran.
- **Le contrat de design** (`design/contrat.mjs`, règle 16 d'`AGENTS.md`) : primitives → rôles → composants, échelles
  fermées déclarées une fois ; `:root` et le sombre vérifiés contre lui (`check-contrat`, `node design/contrat-sync.mjs`) ;
  les garde-fous lisent leurs échelles dans le contrat ; `check-composants` (un composant dessiné une fois, ses états
  écrits, cliquets dans `design/cliquets.json`) ; `design/LANGAGE.md` généré ; douze captures de référence liées à son
  empreinte (`node design/reference.mjs`). Une refonte totale réécrit les valeurs du contrat, les contrôles restent.
  35 garde-fous au lieu de 33.
- **À arbitrer par l'auteur** : le vert de nuit `#6fd596` (A1336) ; la porte « ＋ Ajouter » en matière de page (A1380,
  amende A446) ; le nom du minuteur prêt en capitales qui peut encore s'ellipser (A1314) et la bande de la capsule sur
  tablette (A1323, deux formes à dessiner) ; la sortie animée des menus `.popmenu` non faite (A1342, demande de changer
  leur repérage partout).
- **Vérifications** : `npm run check` (35), `npm test` 2 367/2 367 et passe d'audit complète verte sur Chromium. WebKit
  non joué dans cet environnement. Polices re-découpées : le test hors ligne sur un appareil DÉJÀ installé reste à faire
  (règle 13).

## [6.47.0] — 2026-12-16
Les critères d'entrée au doigt, en lot et au clavier (A1307-A1313, `docs/decisions/lot-v6-47.md`), à la suite de
l'audit d'ergonomie des critères (téléphone, tablette, bureau). Rien à faire sur le serveur ; rien ne change dans le
modèle.

- **Bug corrigé — le premier clic compte** : avec un critère en cours de frappe, « ＋ Ajouter un critère », « ＋ Ajouter
  un groupe « ou » », « Dégrouper » et « Tout dégrouper » perdaient leur premier clic (la rangée refermait ses outils et
  le bouton remontait sous le pointeur).
- **Bug corrigé — déplacer au doigt** : pendant un déplacement, toucher le texte d'un critère vise la destination
  (« Poser ici ») ; à la souris, il pose. Le champ ne s'ouvre plus sous le doigt.
- **« Déplacer vers… »** : dans les outils d'un critère, un menu des groupes (« Sans groupe », chaque groupe,
  « Nouveau groupe « ou » »). Le « ⋯ » d'un groupe propose « Dégrouper » et « Supprimer le groupe et ses critères ».
- **Sélection** : « Sélectionner » au pied de la liste (ou Maj-clic, ⌘-clic au bureau) ; une case par critère et par
  groupe ; une barre « Grouper · Déplacer vers… · Supprimer ». ↶ annule chaque action.
- **Clavier** : Entrée crée le critère suivant dans le même groupe, ⌫ retire un critère vide ou le recolle, ↑ ↓
  changent de ligne, ⌥↑ ⌥↓ déplacent (un titre emporte son groupe), ⌘Z défait le geste entier.
- **Messages** : une suppression ou un dégroupage dit ce qui part (le critère, la règle du groupe) et que ↶ annule.
- **Lecture** : des critères hors groupe à côté de groupes sont titrés « Sans groupe » (carte, journal, Page).
- **Finitions** : les outils d'un critère sur une ligne (valeur, **B**, Déplacer…, ✕) ; un groupe neuf ne crée plus
  de critère vide ; le retour d'« Essayer » revient à la même hauteur de l'éditeur, section comprise au téléphone.
- **Témoins** : `tests.html` (`entryLignes`, `entryVers`, `entryNomGrp`) ; `audit-doctrine` : le témoin du vol de clic
  focalise désormais un champ AU-DESSUS du bouton (il restait vert sur le défaut), section « v6.47 · A1307-A1313 » au
  toucher réel. Les deux vus rouges, correctif neutralisé. WebKit non joué dans cet environnement.

## [6.46.1] — 2026-12-16
Les groupes de critères se défont et se déplacent (A1306, `docs/decisions/lot-v6-46-1.md`), d'après les retours sur la
v6.46.0. Rien à faire sur le serveur ; rien ne change dans le modèle.

- **Dégrouper** : au pied de chaque groupe, « Dégrouper » à côté de « ＋ Ajouter un critère ». Le groupe part, ses
  critères restent, rangés « Sans groupe ». « Tout dégrouper » rend la liste à plat. ↶ annule. Le ✕ d'un titre de
  groupe dégroupe aussi : il versait les critères dans le groupe d'avant.
- **Déplacer un groupe** l'emporte avec ses critères ; avant, son titre partait seul et ses critères changeaient de
  groupe. Il se pose entre deux groupes, jamais au milieu d'un autre.
- **Déplacer un critère** : chaque destination dit où il tombe : « Sans groupe », « Dans « … » · en tête », « … · en
  fin ». C'est vrai au toucher comme au glisser.
- **Ajouter un critère dans un groupe** : chaque groupe a son « ＋ Ajouter un critère » ; l'ajout général, qui écrivait
  toujours dans le dernier groupe, s'efface tant qu'il y a des groupes.
- **Marges** : la règle du groupe s'aligne sur son titre, à sa largeur ; « ou » et « Sans groupe » sont entre les
  rangées ; le filet du groupe descend jusqu'à son pied.

## [6.46.0] — 2026-12-16
Les critères d'entrée d'une aide se rangent en groupes, à règle dite en mots, et portent une valeur (A1305,
`docs/decisions/lot-v6-46.md`), à la suite de l'audit des critères d'entrée (scores, tableaux, listes). Rien à faire
sur le serveur ; aucun champ ne part (un champ `grp` s'ajoute).

- **Groupes** : dans l'éditeur, « ＋ Grouper les critères », puis « ＋ Ajouter un groupe « ou » ». Chaque groupe a un
  titre facultatif et une règle choisie dans une liste fermée : « Tous », « Un seul suffit », « Au moins n parmi m »,
  « Selon la tranche », « Score » (avec le seuil écrit par l'auteur). Deux groupes à la suite se lisent « ou ». Un seul
  niveau.
- **Une valeur à droite** : un critère peut porter un seuil ou des points (« PAS < 90 mmHg ou −30 % »), alignés à
  droite en lecture, sur la Page et dans l'éditeur.
- **L'app recopie, elle ne calcule rien** : les critères ne se cochent pas, aucun total, aucun « rempli ». Paragraphe
  ajouté au § 2 réglementaire (`docs/deploiement-et-conformite.md`), écrit avant le code.
- **Bugs corrigés** : le compte de « Quand l'utiliser » (et du journal, et du sommaire de l'éditeur) comptait les
  intertitres comme des critères ; la Page imprimait une case devant un intertitre (« ET », « OU »).
- **L'IA** : le prompt décrit les groupes (`{"groupe", "regle", "n", "seuil"}` dans `confirmation`) et ne se contredit
  plus (« un critère cochable par ligne » alors qu'on ne coche pas) ; l'import les lit par `migrate`.
- **L'aide d'exemple « Anaphylaxie »** prend les critères WAO 2020 : deux groupes, « ou », la valeur d'hypotension.
- **Mis de côté, à la demande de l'auteur : le score calculé** (cocher des critères pour obtenir un total). Il ferait
  de l'app un dispositif médical (règle 11 du MDR, classe IIa au moins) ; la piste de l'article 5.5 (fabrication en
  interne) est notée, à évaluer avant tout code.
- **Témoins** : `tests.html` (`entryGrpSan`, `entryGroupes`, `entryOf`, `entryRegleTxt`, `entryLignes`, aller-retour
  par `migrate`) ; `audit-prompt` (le prompt décrit les groupes, sa forme passe `migrate`) ; section « CHAPEAU »
  d'`audit-doctrine` tenue (les gestes à retenir restent au-dessus de « Démarrer » à 390 × 844).
- **Non vérifié** : WebKit (absent du poste), un vrai iPhone ; la CI joue WebKit.
