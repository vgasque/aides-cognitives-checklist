# Journal des modifications

## [6.60.0] — 2026-12-21
Annoter un PDF, lot 3, fin : images, tampons, signature ; le texte du PDF se sélectionne ; le document remplacé ; la
barre du téléphone (A1499-A1502, `docs/decisions/lot-v6-60.md`). **Rien à rejouer sur le serveur.** Registre RGPD mis à
jour avant le code (`docs/deploiement-et-conformite.md` § 3.12).

- **Image ou tampon** : une image de l'appareil, réduite sur l'appareil ; un tampon « Vu », « À revoir » ou « Validé le
  … » (liste fermée) ; posés d'un toucher, agrandis par leur coin en gardant la proportion.
- **Ma signature** : tracée une fois au doigt, au stylet ou à la souris, gardée sur cet appareil seulement, posée d'un
  toucher là où l'on signe.
- **Le PDF téléchargé** écrit l'image et le tampon en Stamp, lisibles dans tout lecteur.
- **Sélectionner le texte d'un PDF** ouvre une bulle : surligner en quatre couleurs, souligner, barrer, note, copier —
  sans passer en mode « Annoter ». Hors de ce mode, toucher une annotation ouvre sa pastille.
- **Un document remplacé** ne montre plus les annotations posées sur l'ancien fichier : elles restent gardées, et une
  ligne en tête du document le dit.
- **Au téléphone**, Souligner, Barrer, Image, l'épaisseur et Rétablir passent dans « ⋯ » : la barre tient à 320 px.

## [6.59.0] — 2026-12-21
Annoter un PDF, lot 3, première partie : formes, trait redressé, notes et réponses, liste des annotations (A1496-A1498,
`docs/decisions/lot-v6-59.md`). **Serveur à rejouer** : `supabase/schema.sql` (un lecteur répond aux notes de la
bibliothèque), puis `supabase/rls-tests.sql`. Tant qu'il ne l'est pas, une réponse de lecteur reste sur son appareil.
Registre RGPD mis à jour avant le code (`docs/deploiement-et-conformite.md` § 3.12).

- **Formes** : rectangle, ellipse, ligne, flèche ; Maj donne un carré, un cercle, une ligne à 45° près. La sélection
  prend une forme par l'intérieur ; la gomme ne passe que sur son trait.
- **Le trait se redresse, comme dans l'outil de marquage d'Apple** : le marqueur tracé à peu près droit devient une
  bande droite (horizontale s'il l'était presque) ; tenir le trait immobile à sa fin le redresse tout de suite, et au
  stylo un rond devient une ellipse, un carré un rectangle. L'écriture à main levée n'est jamais touchée sans ce
  maintien.
- **Notes** : une pastille sur la page, son fil ouvert à côté d'elle, dans la page. Une note pour la bibliothèque
  reçoit des réponses, **un lecteur compris** ; chacun modifie et supprime ses messages. Hors du mode « Annoter », un
  toucher sur la pastille ouvre le fil.
- **La liste des annotations** : à droite de la page au bureau, en feuille au téléphone ; « Toutes · Les miennes ·
  Équipe », rangée par page ; un surlignage cite le passage qu'il couvre ; une rangée mène à l'annotation.
- **Dans le PDF téléchargé** : formes en traits, la note en pastille et son fil en texte à côté, chaque message
  précédé de son auteur (pdf.js n'écrit ni formes ni notes natives).
- **Témoins** : `tests.html` (groupes « A1496 », « A1497 », « A1498 », 40 contrôles) ; `audit-doctrine`, section
  « A1496-A1498 » au vrai pointeur (vue rouge le redressement et la réponse du lecteur retirés) ;
  `rls-tests.sql` § 8.4quater.

## [6.58.1] — 2026-12-21
Correctif du lot 2 des annotations (A1495, `docs/decisions/lot-v6-58-1.md`). Rien à faire sur le serveur.

- **Une annotation « Texte » garde sa portée et se synchronise** : son texte s'écrivait dans le champ de la portée.
  Posée pour la bibliothèque, elle devenait « pour moi » et ne partait jamais ; arrivée du serveur, elle perdait son
  texte. Le texte s'écrit désormais `tx` ; une annotation « Texte » d'avant se relit en place, pour soi.
- **Témoins** : `tests.html` (groupe « A1495 », 5 contrôles) ; `audit-doctrine`, section « A1492 » (un texte tapé pour la
  bibliothèque part avec son texte — vu rouge le correctif retiré).

## [6.58.0] — 2026-12-21
Les annotations des PDF se synchronisent : chacune est **pour moi** ou **pour la bibliothèque** (A1492-A1494,
`docs/decisions/lot-v6-58.md`). Deuxième des trois lots. **Serveur à rejouer** : `supabase/schema.sql` (nouvelle table
`pdf_annotations`), puis `supabase/rls-tests.sql`. Tant qu'il ne l'est pas, rien ne change : les annotations restent sur
l'appareil. Registre RGPD mis à jour avant le code (`docs/deploiement-et-conformite.md` § 3.12).

- **« Bibliothèque ▾ » / « Pour moi ▾ »** dans la barre d'un document de bibliothèque où l'on est éditeur : par défaut,
  ce qu'on pose va à la bibliothèque ; « Pour moi » se retient par document. Document de Perso, lecteur ou sans
  compte : tout est pour soi, et le choix n'est pas montré.
- **La bulle d'une annotation dit à qui et de qui** : la sienne se change d'espace (« Bibliothèque ▾ ») ; celle d'un
  collègue dit « Bibliothèque · de ‹avant l'arobase› », sans couleur ni « Modifier ». Chacun modifie les siennes ;
  l'administrateur de la bibliothèque supprime celles des autres (ce geste ne se défait pas).
- **Synchro par annotation** : hors ligne d'abord, le plus récent gagne, un geste fait ici et pas encore parti n'est
  jamais écrasé ; ce qui arrive n'entre pas dans l'histoire (↶ n'annule que ses propres gestes) ; rien ne redessine la
  page pendant une session ; une bibliothèque quittée emporte ses annotations de l'appareil.
- **Serveur** : `pdf_annotations` (une ligne par annotation, 256 Ko au plus), auteur et document posés par le serveur
  (`pdf_annotations_guard`), aucune suppression réelle (un drapeau, la ligne ne garde que sa marque), branchée à
  `purge_user_data`, aux règles de l'appareil temporaire et aux politiques `_link_dead`.
- **Témoins** : `tests.html` (26 contrôles : `annFusion`, `annEnvoi`, `annDroit`, `annSale`) ; `audit-doctrine`, section
  « A1492 » (compte simulé : portée choisie, envoi, annotation d'un collègue, lecteur, bibliothèque quittée) ;
  `rls-tests.sql` § 8.4ter, rejoué sur une base locale (schéma deux fois, tests entiers) et vu rouge garde neutralisée.

## [6.57.0] — 2026-12-20
On peut annoter un PDF dans l'application, et le télécharger avec ses annotations (A1487-A1491,
`docs/decisions/lot-v6-57.md`). Premier des trois lots demandés : tout reste sur l'appareil ; la synchro « pour moi /
pour la bibliothèque » vient au lot 2. Rien à faire sur le serveur ; rien ne change dans le modèle des aides et des
protocoles.

- **« Annoter »** dans la barre d'un document : Sélection, Surligner, Souligner, Barrer, Stylo, Feutre, Texte, Gomme ;
  six couleurs, trois épaisseurs. Surligner, souligner et barrer suivent le texte du document (en rectangle sur une page
  scannée). Une annotation touchée se déplace, change de couleur, se modifie ou se supprime depuis sa bulle.
- **Le document joint n'est jamais réécrit** : les annotations sont un calque à côté, qui suit le zoom.
- **Non destructif** : une suppression se reprend, et ↶ / ↷ se gardent avec le document — en le rouvrant un autre jour,
  on annule encore. La barre dit ce qu'elle annulera. ⌘Z, ⇧⌘Z, Suppr, Échap au clavier.
- **Stylet (Apple Pencil)** : il entre seul dans le mode, et dès lors le doigt fait défiler ; la paume est ignorée
  pendant un trait. « Doigt » rend le dessin au doigt, deux doigts déplacent la page.
- **Télécharger** demande « Avec les annotations » ou « Sans » : « Avec » écrit de vraies annotations PDF (trait,
  surlignage, texte) dans une copie, lisibles et modifiables par tout lecteur ; soulignement et barré y sont des traits.
- **Pas pendant une session** : le document montre ses annotations, sans « Annoter ».
- **Témoins** : 37 tests (`tests.html`) et une section d'`audit-doctrine` (8 contrôles : dessin, texte suivi,
  réouverture et rétablir, gomme, PDF relu par pdf.js, stylet, doigt, session).
- **Non vérifié** sur iPad ni sous WebKit (absent du poste) : le comportement de l'Apple Pencil est à essayer sur
  l'appareil ; la CI joue WebKit.

## [6.56.1] — 2026-12-20
La synchronisation est plus rapide quand il n'y a rien, ou peu, à échanger : elle ne relit plus tous les documents et
vidéos de l'appareil à chaque passage, lit les aides et les protocoles une fois, la liste du serveur une fois, et fait
ses requêtes indépendantes ensemble (A1486, `docs/decisions/lot-v6-56-1.md`). Rien à faire sur le serveur ; rien ne
change dans le modèle.

- **Pourquoi** (signalé : « la synchronisation est très lente même lorsqu'il n'y a pas de fichier à charger ») : mesuré
  sur un serveur simulé à 150 ms (300 aides, 80 protocoles illustrés, 20 PDF, 4 vidéos), un passage sans rien à faire
  prenait **5,0 s** — 19 requêtes l'une après l'autre et ~2 s de lectures locales. Il en prend **1,8 s**.
- **Les documents et les vidéos** ne sont plus lus en entier pour savoir s'ils sont à envoyer : chacun a une fiche
  (chemin, espace, drapeau), écrite dans la même transaction que lui. Un fichier n'est lu que pour partir.
- **Les aides et les protocoles** sont lus une fois par passage (quatre fois avant), tant que rien n'y est écrit.
- **La liste des éléments du serveur** est lue une fois : la vérification des bibliothèques reprend celle du tirage.
- **En parallèle** : le profil (bibliothèques, droits, demandes), les règles de la connexion temporaire et la durée de
  la corbeille ; puis catégories, notes, suivi, état personnel et « lu » partagé.
- **Témoin** (`audit-doctrine`, section A1486) : six contrôles, vérifiés capables d'échouer.
- **Non vérifié** sur iPhone ni sous WebKit (absent du poste) ; la CI joue WebKit. La première synchro après la mise à
  jour lit une fois chaque fichier pour écrire sa fiche.

## [6.56.0] — 2026-12-20
« Apprendre » n'a plus de sélecteur « Les questions » : la façon de réviser, avec votre IA ou d'après le texte, se
choisit sur la révision elle-même (A1484, `docs/decisions/lot-v6-56.md`, option C de l'audit du 20/12/2026). Rien à
faire sur le serveur ; rien ne change dans le modèle (`appr.mode` garde sa clé et ses valeurs).

- **Pourquoi** : le segmenté « Tirées du texte · Ouvertes » était un mode de toute la page posé au milieu. Il changeait
  la révision au-dessus de lui (l'IA écrit aussi les questions) et faisait paraître les cas cliniques dessous, sans le
  dire, et il doublait les interrupteurs de Moi › Veille et IA.
- **« Cette semaine · ‹titre› »** porte deux rangées fixes : « Questions de votre IA » (réponse libre, relue par votre
  IA) puis « Exercices du texte » (corrigés à la lettre). Chacune lance la révision dans sa façon et la retient. Sans
  relecture par l'IA, ou pour une bibliothèque fermée à l'IA, une seule rangée, comme avant.
- **« Réviser quel élément ? »** choisit la façon en tête de la feuille (« Sans IA · Avec votre IA »), comme le lieu
  d'un cas clinique ; basculer réécrit le compte de chaque élément sans fermer la feuille.
- **Les cas cliniques** ne dépendent plus d'un mode de la page, seulement de leur interrupteur dans Veille et IA. La
  note au pied le rappelle.
- **L'étiquette « IA »** (grise) au bout de ce qui passe par votre IA : la rangée « Questions de votre IA », chaque cas
  de la semaine, « Un autre cas clinique » ; jamais « Exercices du texte » (A1485, la planche C).
- **Purgés** : le segmenté, sa seconde ligne de libellé (`.seg-sub`) et ses règles.
- **Témoins** (`audit-doctrine`) : la section A951-A953 réécrite pour A1484 et A1485 ; A866, A878 et A891 mis au niveau.
- **Non vérifié** sur iPhone ni sous WebKit (absent du poste) ; la CI joue WebKit.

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

