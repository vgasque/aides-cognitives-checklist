# Journal des modifications

## [6.86.0] — 2027-01-01
Annoter un PDF et compléter le protocole se font d'un même geste. Rien à rejouer sur le serveur pour cette version.

- **Consulter un PDF** ne montre plus aucune barre. « Annoter », en bas à gauche, fait venir les outils ; la croix les range.
- **Une seule rangée en bas** : 53 px au téléphone, au lieu de 93 et jusqu'à 246. Elle s'efface quand on descend dans la page.
- **Toucher un paragraphe** le choisit en entier. On le surligne, on le note, on le copie, ou on le met **« Au protocole »**.
- **Surlignez, notez, continuez** : après une pause, l'application propose de mettre au protocole ce que vous venez de poser.
- **Ce qui est ajouté se dit** : où la ligne est allée, sa forme qu'on change d'un toucher, et « Annuler ».
- **Un dessin** choisi part en image, avec son trait.
- **Au téléphone**, « Document · Protocole » mène de l'un à l'autre, à la même place des deux côtés.
- **Jamais un mot coupé** : un passage ou un surlignage arrêté au milieu de « 0,5 » prend « 0,5 ».
  Un surlignage posé avant cette version est relu dans la page quand il part au protocole ; s'il ne s'y relit pas, rien ne part et c'est dit.
- **Corrigé** : « Remplacer la ligne » manquait au téléphone ; Échap pendant le tracé d'une zone fermait le document.
- **Corrigé** : sur un téléphone couché, la capsule grandissait un instant à chaque rendu, et le volet des minuteurs descendait avec elle.
- **Décisions** : A1607-A1609 (`docs/decisions/lot-v6-86.md`).
- **Vérifié** : tests (Chromium), 36 garde-fous, audit complet. WebKit est joué par la CI. **Non vérifié** : un vrai iPhone, un vrai iPad.

## [6.85.0] — 2027-01-01
Une échéance reste visible quand vous n'êtes pas dans la session. Rien à rejouer sur le serveur pour cette version.

- **Le bandeau de session** : pendant une session, une ligne au bas de toutes les autres pages dit l'aide en cours et le temps qui reste avant la
  prochaine échéance. Un toucher ramène à la session.
- **À l'échéance**, la ligne passe à l'ambre, avec le geste à faire et depuis quand, et y reste jusqu'à « Vu ». Avant, l'annonce disparaissait
  après 10 secondes et plus rien à l'écran ne la rappelait.
- **Aussi par-dessus un document** ouvert pendant la session.
- « Vu » ne relance rien : le minuteur reste échu dans la session. Le son et les notifications n'ont pas changé.
- **Limite** : clavier ouvert, le bandeau s'efface ; le son et l'annonce de 10 secondes préviennent toujours.
- **Décision** : A1620 (`docs/decisions/lot-v6-85.md`).
- **Vérifié** : tests (Chromium), 36 garde-fous, audit complet. WebKit est joué par la CI. **Non vérifié** : un vrai iPhone.

## [6.84.1] — 2027-01-01
Deux défauts signalés à l'usage. Rien à rejouer sur le serveur.

- **Le défilement revient** : une tablette tournée pendant qu'un PDF était ouvert laissait la page figée, même une fois le PDF fermé.
- **Les menus s'ouvrent contre leur bouton** quand on annote un PDF ou une image (« À qui va », taille du texte, image ou tampon, plus
  d'outils). Ils partaient au bas de l'écran et emportaient la barre d'outils.
- **La bulle d'une annotation** près du bord droit tient sur une rangée, et reste dans ce qu'on voit quand le document est agrandi.
- **Au téléphone, « Copier » n'est plus coupé** dans la bulle d'un texte sélectionné.
- **Décisions** : A1605-A1606 (`docs/decisions/lot-v6-84-1.md`).
- **Vérifié** : tests (Chromium), 36 garde-fous, audit complet. WebKit est joué par la CI. **Non vérifié** : un vrai iPad.

## [6.84.0] — 2027-01-01
« Suivi » devient « Travail » : tout ce qui s'écrit et se met à jour y est, et l'Accueil reste pour la crise et la lecture. Rien à rejouer sur
le serveur pour cette version.

- **« Travail »** remplace « Suivi » dans la barre du téléphone et la colonne. À faire, Veille et Apprendre n'ont pas bougé.
- **« Commencer »** : partir d'un PDF, d'un tableau blanc, ou sans source. L'application demande ensuite ce que vous créez, ou quel protocole ou
  quelle aide vous mettez à jour. Un protocole s'ouvre avec le PDF ou le tableau à côté ; une aide reçoit le PDF dans son éditeur.
- **« En cours »** réunit les mises à jour commencées, les brouillons et la séance d'« Apprendre » interrompue.
- **L'Accueil** ne montre plus les brouillons ni « Créer ». « Reprendre » n'y propose que vos lectures. « Créer » reste aux Bibliothèques, et sur
  l'Accueil quand une collection ou une catégorie est ouverte.
- **Limites** : le tableau blanc ne sert qu'aux protocoles ; un PDF ne s'affiche pas à côté d'une aide.
- **Décisions** : A1602-A1604 (`docs/decisions/lot-v6-84.md`).
- **Vérifié** : tests (Chromium), 36 garde-fous, audit complet. WebKit est joué par la CI. **Non vérifié** : un vrai iPhone.

## [6.83.0] — 2027-01-01
L'atelier, suite et fin de ce lot : les PDF scannés, les schémas et les tableaux. Rien à rejouer sur le serveur pour cette version.

- **Prendre une zone d'une page** : le bouton « Zone » du document trace un cadre. « En image » met la zone dans le protocole, avec le nom du
  document et la page en légende. « En tableau », quand la page a du texte en colonnes, en fait un tableau modifiable.
- **La source suit** : l'image et chaque ligne du tableau ramènent à leur place dans le document.
- **Corrigé** : ouvrir un bloc sans rien écrire suffisait parfois à faire passer un appareil devant l'autre ; le texte écrit ailleurs allait alors
  dans « Versions » au lieu d'être repris (depuis la 6.77.0).
- **À relire** : les colonnes sont déduites de la mise en page ; l'application ne corrige ni ne complète rien.
- **Limites** : un scan ne se lit pas en texte dans l'app web ; il se prend en image ou se retape. Protocoles seulement.
- **Décisions** : A1599-A1601 (`docs/decisions/lot-v6-83.md`) ; § 2 de la conformité complété.
- **Vérifié** : tests (Chromium), 36 garde-fous, audit complet. WebKit est joué par la CI. **Non vérifié** : un vrai iPhone.

## [6.82.0] — 2027-01-01
L'atelier, suite : les aides. Rien à rejouer sur le serveur pour cette version.

- **D'où vient une étape** : dans ses réglages, « D'où elle vient » la relie à un passage d'un PDF joint ou à une ligne d'un protocole. Vous
  pouvez remplacer l'étape, la compléter, en ajouter une, ou noter la source seulement. Son importance et ses minuteurs ne bougent pas.
- **« Sources »** (menu ⋯, avant la session) : chaque étape, son protocole et son document. Rien ne s'affiche pendant une session.
- **Remettre une aide à jour** : quand un PDF a une nouvelle version, ou quand le protocole d'où viennent des étapes a changé, le menu ⋯ de
  l'éditeur propose de les revoir : avant, maintenant, votre étape.
- **Limites** : le PDF s'ouvre en plein écran, pas à côté de l'aide. Une aide publiée s'enregistre au fur et à mesure, comme avant.
- **Décisions** : A1597-A1598 (`docs/decisions/lot-v6-82.md`) ; § 2 de la conformité complété avant le code.
- **Vérifié** : tests (Chromium), 36 garde-fous, audit complet. WebKit est joué par la CI. **Non vérifié** : un vrai iPhone, deux appareils réels.

## [6.81.0] — 2027-01-01
L'atelier, suite : mettre à jour un protocole quand sa fiche change. Rien à rejouer sur le serveur pour cette version.

- **« Un document a une nouvelle version… »** (menu ⋯) : vous dites quel PDF remplace l'autre. Les lignes dont le passage n'a pas bougé suivent
  la nouvelle version. Les autres s'affichent une par une : avant, maintenant, votre ligne, avec les mots qui ont changé.
- **Vous décidez** : remplacer la ligne, la garder, la modifier, la retirer, ou choisir un autre passage.
- **Les passages nouveaux** du document sont listés à part.
- **Vous pouvez vous arrêter et reprendre** : le protocole publié ne change qu'à « Terminer ».
- **Limites** : seules les lignes qui ont une source sont comparées. Le rapprochement peut se tromper de passage, vous pouvez en choisir un
  autre. Un PDF scanné n'a pas de texte à comparer.
- **Décisions** : A1596 (`docs/decisions/lot-v6-81.md`) ; § 2 de la conformité complété avant le code.
- **Vérifié** : tests (Chromium), 36 garde-fous, audit complet. WebKit est joué par la CI. **Non vérifié** : un vrai iPhone.

## [6.80.0] — 2027-01-01
L'atelier, suite : voir d'où vient chaque ligne d'un protocole. Rien à rejouer sur le serveur pour cette version.

- **« Sources » en lecture** (menu ⋯) : chaque ligne dit sa page, « tableau » ou « sans source ». Toucher une page montre le passage et ouvre le
  PDF à cet endroit. « Toutes les sources » les rassemble. Rien ne s'affiche tant qu'on ne le demande pas, ni pendant une session.
- **Relier un protocole déjà écrit** : l'application propose les lignes qui se lisent mot pour mot dans un PDF joint. Vous confirmez, le texte
  ne change pas.
- **Limites** : un PDF scanné n'a pas de texte à lire. Un texte présent plusieurs fois renvoie à sa première place.
- **Décisions** : A1594-A1595 (`docs/decisions/lot-v6-80.md`) ; § 2 de la conformité complété avant le code.
- **Vérifié** : tests (Chromium), 36 garde-fous, audit complet. WebKit est joué par la CI. **Non vérifié** : un vrai iPhone.

## [6.79.0] — 2027-01-01
L'atelier, suite : un tableau de travail à côté du protocole. Rien à rejouer sur le serveur pour cette version.

- **« Partir d'un tableau… »** : une page blanche s'ouvre à côté du protocole. Vous y écrivez au clavier, au doigt ou au stylet, vous
  dessinez, vous posez une photo. Seul ce que vous prenez entre dans le protocole.
- **Un texte écrit se prend d'un toucher** : Titre, Texte, Puce ou Attention. « Les placer… » les met tous d'un seul geste.
- **La ligne dit « tableau »** et vous y ramène.
- **En équipe** : les éditeurs de la bibliothèque le partagent, les lecteurs ne le reçoivent pas.
- **Limites** : l'écriture au stylet reste un dessin. Le tableau ne part ni dans une copie ni dans un export, et l'application le dit.
- **Décisions** : A1593 (`docs/decisions/lot-v6-79.md`).
- **Vérifié** : tests (Chromium), 36 garde-fous, audit complet. WebKit est joué par la CI. **Non vérifié** : un vrai stylet sur iPad.

## [6.78.0] — 2027-01-01
L'atelier, suite : surligner en lisant, puis tout placer d'un coup ; et une ligne dit la valeur que son passage n'écrit pas.
Rien à rejouer sur le serveur pour cette version.

- **Surligner pour plus tard** : à côté du protocole, un passage sélectionné peut être surligné au lieu d'être pris tout de suite. Au pied du
  PDF, « Les placer… » ouvre la liste dans l'ordre du document : vous dites ce que chacun devient, un seul geste les met dans le protocole.
  Vos surlignages d'avant y sont aussi. Ceux posés pendant ce travail restent pour vous.
- **« D'où vient cette ligne »** : toucher « p. 2 » montre le passage d'origine, ouvre le PDF à cette page, ou détache la ligne de sa source.
- **Une valeur absente du passage se signale** : une ligne retouchée à « 20 min » alors que son passage ne l'écrit pas affiche « △ 20 min ».
  L'application ne corrige rien et ne propose aucune valeur.
- **Limites** : un surlignage de plus de 300 caractères posé avant cette version n'a gardé que son début. Un passage de plus de 600
  caractères n'est pas comparé.
- **Décisions** : A1591-A1592 (`docs/decisions/lot-v6-78.md`) ; registre réglementaire § 2 complété avant le code.
- **Vérifié** : 2 769 tests (Chromium), 36 garde-fous, audit complet. WebKit est joué par la CI. **Non vérifié** : un vrai iPhone.

## [6.77.0] — 2027-01-01
L'atelier, suite : une mise à jour commencée sur un appareil se reprend sur un autre. **Le serveur est à rejouer** (`supabase/schema.sql`) ;
une seule fois suffit pour cette version et la 6.76.0.

- **Commencer ici, reprendre là-bas** : avec un compte, le texte en cours, ses sources, la page du PDF et la ligne suivent sur vos autres
  appareils. Le protocole publié ne change toujours qu'à « Terminer », et personne d'autre ne voit votre travail avant.
- **Rien n'est écrasé** : retravaillé sur deux appareils sans réseau, le plus récent reste et l'autre est dans « Versions ». L'application le dit.
- **« Terminer » sur un appareil** range le travail sur les autres.
- **Une image ou un PDF ajouté pendant le travail** arrive aussi sur l'autre appareil.
- **Un travail commencé sans compte** reste gardé à part quand on l'emporte dans un compte.
- **Limites** : sans compte ou sur un appareil temporaire, le travail reste où il est. Une aide en cours d'écriture ne suit pas encore.
- **Décisions** : A1589-A1590 (`docs/decisions/lot-v6-77.md`).
- **Vérifié** : 2 760 tests (Chromium), 36 garde-fous, audit complet vert ; le schéma et ses tests joués sur un PostgreSQL 16 local. WebKit est joué
  par la CI. **Non vérifié** : deux appareils réels sur un vrai serveur.

## [6.76.0] — 2027-01-01
L'atelier, premier lot visible : écrire ou mettre à jour un protocole à côté de son PDF. **Le serveur est à rejouer**
(`supabase/schema.sql`) avant de s'en servir en équipe.

- **Le PDF à côté du protocole** : moitié d'écran sur tablette et ordinateur, plein écran au téléphone avec une carte qui ramène au texte.
  On y entre par le menu ⋯ (« Écrire à côté du PDF »), la carte des documents, ou « Partir d'un PDF… » d'un protocole vide.
- **Un passage sélectionné devient une ligne** : titre, texte, puce ou encadré « Attention ». Le texte pris se modifie librement.
- **Mettre à jour un protocole existant** : toucher une ligne, puis un passage, propose « Remplacer la ligne » ou « Compléter ».
- **Chaque ligne dit d'où elle vient**, dans l'éditeur : « p. 1 » ramène au passage, et la marge du PDF montre ce qui est déjà pris. Une ligne
  retouchée garde sa source et se dit « reformulée ».
- **Quitter et revenir** : un protocole publié ne change pas avant « Terminer ». Sa lecture propose « Reprendre », à la page et à la ligne
  où l'on était. La version d'avant reste dans « Versions ».
- **Un appareil resté sur une ancienne version n'efface plus les sources** : le serveur les garde (c'est l'objet de la mise à jour).
- **Limites** : une mise à jour en cours reste sur l'appareil où on l'a commencée ; un PDF scanné n'a pas de texte à sélectionner.
- **Décisions** : A1584-A1588 (`docs/decisions/lot-v6-76.md`).
- **Vérifié** : 2 746 tests (Chromium), 36 garde-fous, audit complet (un contrôle sans lien rouge sous charge, vert rejoué seul) ; le schéma
  et ses tests joués sur un PostgreSQL 16 local. WebKit est joué par la CI. **Non vérifié** : un iPhone et un iPad réels.

## [6.75.1] — 2027-01-01
Premier pas de l'atelier : l'application sait lire et garder d'où vient chaque ligne. Rien ne change à l'écran, rien à rejouer sur le
serveur.

- **Un protocole et une aide peuvent porter la source de leurs lignes** : le passage d'un PDF, un tableau de travail, une publication, un
  autre protocole, une note. Cette version les garde ; l'affichage viendra avec l'atelier.
- **Pourquoi maintenant** : une version qui ne connaît pas ce format l'effacerait. Il faut donc que tous les appareils sachent le garder
  avant que l'atelier l'écrive.
- **Dans une aide**, une étape, un bloc, un minuteur et un compteur peuvent chacun porter la leur : le même format servira à créer et à
  mettre à jour.
- **Les sources suivent** une copie, un import, un export, un versement dans un autre protocole.
- **Une session partagée ne les transmet pas.**
- **Décision** : A1583 (`docs/decisions/lot-v6-75-1.md`) ; format commun avec l'app native, `docs/formats/sources-lignes.md`.
- **Vérifié** : 2 715 tests (Chromium), 36 garde-fous, audit complet vert. WebKit est joué par la CI.

## [6.75.0] — 2027-01-01
Les PDF d'un protocole restent sous la main pendant toute la lecture. Rien à rejouer sur le serveur, rien ne change dans le modèle.

- **Un trombone en haut d'un protocole**, avec le nombre de PDF. Il reste visible quand on descend dans le texte : plus besoin de remonter.
- **Chaque PDF avec l'aperçu de sa première page**, son nom et sa taille. Un seul PDF s'ouvre tout de suite.
- **Dans une aide**, « Documents » est dans le menu ⋯, avant et pendant une session, et chez la personne qui suit une session partagée.
- **Au téléphone**, « Modifier » devient un crayon, pour laisser la place au trombone.
- La liste « Documents » reste aussi dans la page.
- **Décision** : A1582 (`docs/decisions/lot-v6-75.md`), même présentation que l'app native.
- **Vérifié** : 2 678 tests (Chromium), 36 garde-fous, audit complet vert ; du téléphone étroit à l’ordinateur. WebKit est joué par la CI.
  **Non vérifié** : un iPhone.

## [6.74.0] — 2027-01-01
Cinq ajouts dans Suivi et Apprendre, les mêmes que dans l'application pour iPhone, iPad et Mac. Rien à rejouer sur le serveur, rien ne
change dans le modèle.

- **« ＋ Tâche » dans « À faire »** : on choisit l'aide ou le protocole, puis on écrit la tâche. Il fallait ouvrir l'élément d'abord.
- **« Revalider » sur la rangée**, sur un grand écran : la date de validation passe au mois courant, après confirmation. L'état d'avant
  reste dans « Versions précédentes ».
- **« Rien à faire » propose une suite** : la révision de la semaine, et la veille si elle est éteinte ou s'il y a à lire.
- **« À revoir » dans « Apprendre »** : les éléments dont des points ont été manqués. Un toucher lance une révision qui commence par eux.
- **Les trois dernières séances** se lisent sur la page ; « Tout voir » ouvre la liste.
- **Décisions** : A1578-A1581 (`docs/decisions/lot-v6-74.md`).
- **Vérifié** : garde-fous statiques sans erreur, 2 678 tests sous Chromium (WebKit, absent de la machine de travail, tourne en
  intégration continue), passe d’audit complète sans rouge (3 824 contrôles de doctrine).

## [6.73.1] — 2027-01-01
Cocher puis décocher une étape ne laisse plus de trace. Rien à rejouer sur le serveur, rien ne change dans le modèle.

- **« Déjà faite » ne surprend plus au moment d'agir.** Une étape à faire une seule fois, cochée en avance à un passage précédent, se
  disait encore à venir, puis « Déjà faite » une fois le seuil atteint. Elle le dit maintenant tout de suite.
- **« Déjà faite » se corrige** : touchez l'étape, puis « Pas faite ». Elle redevient à faire, et le seuil la redemande. « Refaire » la
  coche de nouveau.
- **La coche verte est réservée à ce qui est fait.** « Chocs délivrés ≥ 3 » est en bleu, avec une flèche, tant que l'étape reste à faire ;
  une échéance atteinte dit « C'est le moment ».
- **Une dose décochée arrête son minuteur**, même après 10 secondes. S'il reste une dose, il repart d'elle. Relancé ou mis en pause à la
  main, il n'est pas touché. Cela vaut aussi quand l'heure d'une dose a été corrigée avant celle d'une autre.
- **Une dose retirée au journal ne se retire plus deux fois** quand on décoche ensuite sa case : une vraie dose disparaissait du compte.
- **Une étape cochée avant son moment** est enregistrée et partagée aussitôt, plus au geste suivant.
- **Décision** : A1577 (`docs/decisions/lot-v6-73-1.md`), mêmes règles que l'app native.
- **Vérifié** : 2 678 tests (Chromium), 36 garde-fous, audit complet (un contrôle rouge, A829, éditeur de protocole : il l'est déjà sur la v6.72.3) ; défauts reproduits sur la v6.72.3. WebKit est joué par la CI.
  **Non vérifié** : un iPhone, une session partagée entre deux vrais appareils.

## [6.73.0] — 2027-01-01
L'accueil vide est un départ, le même que dans l'application pour iPhone, iPad et Mac. Rien à rejouer sur le serveur, rien ne change
dans le modèle, et l'accueil d'une bibliothèque déjà remplie ne change pas.

- **« Commencez votre bibliothèque »** : sur un accueil vide, un dessin, une phrase et trois portes qui disent ce qu'elles font —
  « Créer », « Importer un fichier », « Ajouter les 2 exemples ». Côte à côte sur un grand écran, l'une sous l'autre au téléphone.
- **« Vous avez déjà un compte ? »** mène à la connexion, sans compte seulement.
- **Une bibliothèque partagée vide** ne propose pas les exemples.
- **Décision** : A1576 (`docs/decisions/lot-v6-73.md`).
- **Vérifié** : 2 677 tests (Chromium), 36 garde-fous, audit complet ; clair et sombre, du téléphone étroit à l'ordinateur. WebKit est
  joué par la CI. **À savoir** : un témoin des réglages de veille (A875) échoue par moments, aussi sur la version précédente.

## [6.72.3] — 2027-01-01
Cinq défauts corrigés, dont un qui effaçait des collections. Rien à rejouer sur le serveur, rien ne change dans le modèle.

- **Un appareil neuf ou en retard n'efface plus les catégories, les épingles, les collections et les réglages du compte.** Se
  connecter sur un second appareil, ou ouvrir une aide pendant la synchronisation du lancement, pouvait les remplacer partout par
  ceux de cet appareil. Seul ce qu'on a changé ici part ; ce qui a changé ailleurs est gardé.
- **« Les emporter dans ce compte » ajoute au compte** : ses catégories, épingles et collections étaient remplacées.
- **Une catégorie renommée garde ses protocoles** : ils la perdaient au lancement suivant. À savoir : un protocole déjà détaché est à
  ranger de nouveau à la main.
- **Un protocole créé sans compte se retrouve** : sans aucune aide à côté de lui, l'application ne proposait pas de l'emporter à la
  connexion, et le lien « hors compte » n'existait pas.
- **Un élément dont l'identifiant est déjà pris dans un autre compte** garde ses liens, son suivi, ses épingles, ses collections et ses
  versions.
- **À savoir** : à la première synchronisation de cette version, une épingle ou une collection retirée juste avant peut revenir une fois.
- **Décisions** : A1571 à A1575 (`docs/decisions/lot-v6-72-3.md`).
- **Vérifié** : 2 677 tests (Chromium), 36 garde-fous, audit complet ; sept témoins rouges sur la v6.72.1. WebKit est joué par la CI.
  **Non vérifié** : un vrai serveur, un iPhone.

## [6.72.2] — 2027-01-01
Ce qu'un collègue vient d'écrire n'est plus remplacé sans un mot. Rien à rejouer sur le serveur, rien ne change dans le modèle.

- **Deux personnes modifient la même aide ou le même protocole presque en même temps** : la version la plus récente reste, comme avant,
  mais l'autre est gardée dans « Versions » et l'application le dit. Elle disparaissait sans avis.
- **De même si l'élément est supprimé d'un côté et modifié de l'autre** : l'avis dit où retrouver la version modifiée.
- **Une modification enregistrée pendant une synchronisation n'est plus remplacée** par la copie d'avant.
- **Même si l'autre écrit à l'instant de l'envoi** : l'application vérifie que personne n'a écrit entre-temps, sinon elle relit et recommence.
- **Un envoi dont la réponse s'est perdue** n'ajoute plus de version inutile dans « Versions ».
- **Bienvenue** : « Hors ligne d'abord. Vos aides restent sur cet appareil, sauf si vous vous connectez. » L'ancienne phrase promettait
  que rien ne quittait l'appareil, ce qui est faux pour qui rejoint une session sans compte.
- **La bienvenue a la présentation de l'app iOS** : mêmes textes, mêmes icônes, même ordre. Elle dit aussi que l'application est réservée
  aux professionnels de santé, et de ne jamais écrire de données patient. Sur un petit téléphone, elle s'ouvre en haut.
- **Décisions** : A1567 à A1570 (`docs/decisions/lot-v6-72-2.md`).
- **Vérifié** : 2 668 tests (Chromium), 36 garde-fous, audit complet ; deux comptes devant un serveur simulé, défaut reproduit sur la
  v6.72.1. WebKit est joué par la CI. **Non vérifié** : un vrai serveur, un iPhone.
- **Onze témoins d'audit restent rouges, les mêmes sur la v6.72.1** : depuis le 01/01/2027, les aides d'exemple (validées en 01/2025)
  sont à revérifier, et ces témoins ne l'attendaient pas. L'application n'est pas en cause ; ils ne sont pas corrigés ici.

## [6.72.1] — 2026-12-31
Ce qu'on écrit hors ligne arrive sur les autres appareils. Rien à rejouer sur le serveur, rien ne change dans le modèle.

- **Une note, une tâche ou une annotation de PDF écrite sans réseau, puis envoyée plus d'une minute après, arrive sur les autres
  appareils.** Elle atteignait le serveur, mais aucun autre appareil ne la recevait.
- **Ce qui s'était déjà perdu ainsi revient** : chaque appareil relit tout une fois, à la première synchronisation de cette version, puis
  une fois par semaine.
- **Une bibliothèque rejointe apporte aussi les notes et les tâches d'équipe écrites avant votre arrivée.**
- **À savoir** : une note d'équipe partie plus tard porte la date de son envoi, plus celle de sa saisie.
- **Décision** : A1566 (`docs/decisions/lot-v6-72-1.md`) ; registre § 3.12.
- **Vérifié** : 2 664 tests (Chromium), 36 garde-fous, audit complet ; deux appareils devant un serveur simulé, trois témoins rouges
  sur la v6.72.0. WebKit est joué par la CI. **Non vérifié** : un vrai serveur, un iPhone.
