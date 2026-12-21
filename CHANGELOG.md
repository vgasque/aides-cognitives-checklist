# Journal des modifications

## [6.63.0] — 2026-12-21
Retours sur les annotations des PDF, à l'usage sur iPhone. **Serveur à rejouer** (`supabase/schema.sql`) pour que les
réponses à ses propres notes « pour moi » se synchronisent ; sans cela elles restent sur l'appareil.

- **Changer la taille ou la couleur d'un texte pendant qu'on l'écrit** : la barre montre « A− · 14 pt · A+ » et la
  couleur du texte en cours ; les toucher change le texte sur place, sans le terminer ni fermer le clavier. La liste des
  tailles, ouverte pendant la frappe, rend le clavier une fois le choix fait.
- **Se répondre à soi-même** : une note « pour moi » a son fil, comme une note de la bibliothèque ; la réponse reste pour
  soi. Le serveur ne l'accepte que de l'auteur de la note, sur le même document.
- **Les feuilles du bas ne font plus défiler la page** en s'ouvrant (« Poser dans la page », « Outils », les tailles, et
  toute feuille de menu de l'application) : la rangée cochée prenait le focus avant que la feuille soit montée, et Safari
  faisait défiler tout le contenu pour la montrer.
- **La feuille des tailles** : douze rangées, sans champ « Filtrer… » ni pastilles grises vides.
- **Dupliquer** une annotation (texte, forme, trait, image, tampon, note) : « Dupliquer » dans sa bulle, ⌘D au clavier.
  La copie se pose juste en bas à droite, choisie, prête à être déplacée ; ↶ la retire.
- **La bulle d'une annotation tient dans la page** : au téléphone elle débordait de l'écran (ses couleurs sont déjà dans
  la barre du bas, elle ne les redit plus) ; ailleurs elle passe à la ligne au lieu de sortir.
- **Décision** : A1509 (`docs/decisions/lot-v6-63.md`), qui amende A1497 (une note « pour moi » n'avait pas de fil).
- **Vérifié** : 2 527 tests (Chromium), 36 garde-fous, audit complet ; simulation iPhone 390 px au toucher.
  **Non vérifié** : WebKit (la CI le joue), un iPhone réel.

## [6.62.0] — 2026-12-21
La taille du texte d'une annotation se règle en points. Rien à rejouer sur le serveur ; rien ne casse pour un appareil
resté sur une version antérieure.

- **Douze tailles, de 8 à 48 pt**, au lieu des trois de l'épaisseur (Fin, Moyen, Épais). Le champ ajouté `pt` est
  accompagné de l'ancien cran le plus proche : une version antérieure montre le texte à la taille la plus voisine.
- **Au bureau**, avec l'outil Texte ou un texte sélectionné, la barre montre « A− · 14 pt · A+ » à la place des trois
  épaisseurs ; toucher la valeur ouvre la liste entière.
- **Au téléphone, la barre ne grandit pas** : en mode Texte, les six couleurs se replient en une pastille et
  « A− · 24 pt · A+ » prend leur place ; toucher la pastille déplie les couleurs, choisir une couleur les replie
  (93 px de haut dans les trois cas, mesurés). Le menu « ⋯ » ne parle plus de taille.
- **Sur un texte déjà posé** : le changement est annulable (↶), synchronisé, et le PDF téléchargé écrit la même taille.
  La taille des prochains textes se retient par appareil, à part de l'épaisseur des traits.
- **Décision** : A1508 (`docs/decisions/lot-v6-62.md`), avec les formes montrées et écartées sur planche.
- **Vérifié** : 2 522 tests (Chromium), 36 garde-fous, audit complet 40/40 ; captures à 390 et 320 px.
  **Non vérifié** : WebKit (la CI le joue), un iPhone réel.

## [6.61.1] — 2026-12-21
Les annotations des PDF (v6.57 à v6.61) rejoignent la branche principale, avec la chasse aux bugs de la v6.56.2.
Rien à rejouer sur le serveur ; rien ne change dans le modèle.

- **Contient la v6.56.2** : Entrée sur une sélection qui va jusqu'au bout d'une étape la remplace ; un menu de choix
  quitté au clavier se ferme.
- **Numéros de décision** : celles de la v6.56.2, publiées sous A1487-A1488, deviennent **A1506-A1507** — A1487 à A1505
  étaient déjà attribués aux annotations (`docs/decisions/lot-v6-56-2.md` le dit en tête).
- **Une version de plus que la 6.61.0** pour que tout appareil qui l'avait déjà (aperçu de la branche) reçoive la
  fusion : le service worker ne se met à jour qu'à un numéro nouveau.

## [6.61.0] — 2026-12-21
La relève du document ouvert, et une deuxième passe d'audit des annotations (A1504-A1505,
`docs/decisions/lot-v6-61.md`). **Rien à rejouer sur le serveur.** Registre RGPD mis à jour avant le code
(`docs/deploiement-et-conformite.md` § 3.12, « Quand ça part »).

- **Les annotations d'un collègue arrivent pendant qu'on lit** : un document ouvert est relevé à l'ouverture, puis
  toutes les 45 secondes tant que l'app est au premier plan. Ce qui arrive est dessiné à sa place, et une ligne le dit
  (« Une nouvelle annotation sur ce document. »).
- **Ce qu'on annote part tout seul**, quelques secondes après le dernier geste (une rafale de traits fait un seul envoi),
  et même si l'on ferme le document juste après.
- Pas de « direct » trait à trait : aucune connexion tenue ouverte, rien en arrière-plan.
- **Répondre à une note pendant qu'une collègue répond** ne ferme plus le clavier et ne déplace plus le curseur.
- **Une note supprimée par son autrice pendant qu'on y répond** : la réponse non partie est dite.
- **Vérifié** : relève pendant un trait, trente traits rapides, réseau lent, erreur du serveur, hors ligne, rafale de
  zooms, clavier ouvert, vingt ouvertures-fermetures ; `npm test` 2 516 verts (Chromium), audit complet.

## [6.60.1] — 2026-12-21
Audit de robustesse des annotations PDF (A1503, `docs/decisions/lot-v6-60-1.md`). Rien à rejouer sur le serveur.

- **Une image déplacée souvent ne gonfle plus le document** : l'histoire d'annulation ne recopie plus l'image à chaque
  pas (100 déplacements : 31,6 Mo → 0,19 Mo), et annuler après réouverture la ramène toujours.
- **Le stylo suit la pointe sur une page chargée** : pendant un geste, seul le tracé en cours est redessiné.
- **Après un zoom**, le fil d'une note reste à côté de sa pastille, le texte en cours garde sa taille, la bulle de
  sélection sa place.
- **Au téléphone, le clavier ne cache plus la note** qu'on écrit.
- **Vérifié** : zooms répétés (boutons, Ctrl + molette), 500 annuler/rétablir, synchro pendant un trait, réouverture ;
  banc visuel avant/après le chantier sans régression ; `npm test` 2 511 verts (Chromium), audit complet 40/40.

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

## [6.56.2] — 2026-12-21
Chasse aux bugs du 21/12/2026 : deux défauts du clavier au bureau, reproduits et mesurés avant correction
(A1506-A1507 — publiées sous A1487-A1488, renumérotées à la fusion —, `docs/decisions/lot-v6-56-2.md`). Rien à faire sur le serveur ; rien ne change dans le modèle.

- **Entrée sur une sélection qui va jusqu'au bout d'une étape** (éditeur d'aide) : l'étape gardait le texte
  sélectionné et une étape vide naissait dessous. La sélection est maintenant remplacée, comme au milieu d'une étape et
  comme dans les critères d'entrée ; ↶ rend l'étape entière (A1506).
- **Un menu de choix quitté au clavier se ferme** : Tab hors d'un déroulant (par exemple « Confronter à… » dans une
  tâche de suivi) puis « Annuler » fermait la fenêtre mais laissait le déroulant posé, invisible. Il gardait le retour
  système (qui ne quittait plus l'aide), le premier Échap de la fenêtre suivante et les raccourcis de l'éditeur ; une
  rangée touchée ensuite levait une erreur de page. Le focus qui quitte le menu le ferme désormais, comme un toucher
  dehors ; un menu orphelin laisse passer les touches (A1507).
- **Témoin** (`audit-doctrine`, section « v6.56.2 · A1506-A1507 ») : six contrôles, rouges à 4 sur la v6.56.1.
- **Passe sans autre défaut** : environ 9 000 touchers au hasard à cinq formats, 1 400 frappes dans l'éditeur de
  protocole, menus en feuille à 320 et 375 px à 130 %. Observation à arbitrer : l'échéance de revérification d'une
  validation datée au 31 ou au 29/02 déborde sur le mois suivant.
- **Non vérifié** sous WebKit (absent du poste) ; la CI joue WebKit.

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
