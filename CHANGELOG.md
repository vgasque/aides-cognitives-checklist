# Journal des modifications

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

## [6.72.0] — 2026-12-30
Les images d'un protocole s'annotent, comme les PDF. Rien à rejouer sur le serveur, rien ne change dans le modèle.

- **Toucher une image d'un protocole l'ouvre dans la visionneuse**, avec « Annoter » : crayon, marqueur, formes, texte, notes et réponses,
  tampons, signature, gomme, pour moi ou pour la bibliothèque. Surligner, souligner et barrer suivent le texte d'un PDF : ils ne sont pas
  proposés sur une image.
- **Ce qu'on a dessiné se voit aussi dans le protocole**, sur l'image, sans l'ouvrir. L'impression n'en porte pas.
- **Télécharger l'image** : avec ou sans les annotations. L'image de l'application n'est jamais modifiée ; la compresser ne déplace rien.
- **« Remplacer… » donne une nouvelle image** : les annotations de l'ancienne ne viennent pas se poser dessus. Annuler les rend.
- Les images d'une aide gardent leur agrandissement d'avant.
- **Décisions** : A1563 à A1565 (`docs/decisions/lot-v6-72.md`) ; registre § 3.12.
- **Vérifié** : 2 662 tests (Chromium), 36 garde-fous, audit complet. WebKit est joué par la CI. **Non vérifié** : un vrai serveur, un
  iPhone ou un stylet, l'échange avec l'app native.

## [6.71.0] — 2026-12-30
Compléter un protocole avec un autre reprend aussi ses PDF. Rien à rejouer sur le serveur, rien ne change dans le modèle.

- **« Dans un protocole existant », à l'import, joint les documents PDF** avec le texte, les images et les vidéos ; les liens du texte
  mènent au bon document, à la bonne page.
- **Ce qui ne peut pas suivre est dit** : au-delà de 10 documents par protocole, ou quand le PDF n'est pas dans le fichier. Son lien
  devient alors du texte.
- **Décision** : A1562 (`docs/decisions/lot-v6-71.md`).
- **Vérifié** : 2 653 tests (Chromium), 36 garde-fous, audit complet. WebKit est joué par la CI. **Non vérifié** : un vrai serveur, un iPhone.

## [6.70.2] — 2026-12-30
Ce qu'un import, un export ou un déplacement perdait sans le dire. Rien à rejouer sur le serveur, rien ne change dans le modèle.

- **Des aides et des protocoles importés ensemble gardent leurs liens.** Venus d'un autre compte, « Voir aussi », la complication qui
  ouvre une autre aide et « Écrite d'après » ne menaient plus nulle part.
- **Un élément déplacé vers une autre bibliothèque, ou dupliqué dans « Perso », avant d'avoir reçu ses images les reçoit.** Il les
  cherchait là où elles n'étaient pas, sans fin.
- **Un export fait pendant que des images arrivent encore le dit** : combien manquent, et quoi faire. Elles étaient absentes du fichier
  sans un mot.
- **Compléter un protocole avec un autre qui porte un PDF le dit** : ce PDF n'est pas repris, et son lien devient du texte.
- **Dans un PDF annoté, sur ordinateur, le menu « À qui va » ne se ferme plus tout seul** quelques secondes après un geste.
- **Décisions** : A1557 à A1561 (`docs/decisions/lot-v6-70-2.md`).
- **Vérifié** : 2 653 tests (Chromium), 36 garde-fous, audit complet ; un compte et ses fichiers sur un serveur simulé. WebKit est joué
  par la CI. **Non vérifié** : un vrai serveur, un iPhone.

## [6.70.1] — 2026-12-29
Un compte supprimé perd tout accès, sur tous ses appareils. **À rejouer sur le serveur : `supabase/schema.sql`** (sans cela, rien ne
change). L'application elle-même ne change pas.

- **Un appareil resté connecté à un compte supprimé n'écrit plus rien en ligne.** Il était encore tenu pour « approuvé » le temps que sa
  connexion expire (15 minutes), et pouvait écrire dans l'espace Perso du compte disparu.
- **Une suppression de compte qui n'aboutit pas le dit** : « Le compte n'a pas été supprimé. » Elle s'annonçait réussie.
- **Vérifié aussi** : un compte recréé avec la même adresse repart en attente de validation, sans aucune bibliothèque.
- **Décision** : A1556 (`docs/decisions/lot-v6-70-1.md`).
- **Vérifié** : `supabase/rls-tests.sql` (§ 30 nouveau) sur une base PostgreSQL de test, 36 garde-fous, 2 649 tests (Chromium).
  **Non vérifié** : l'instance de production ; l'audit complet est joué par la CI.

## [6.70.0] — 2026-12-29
Tout ce qui s'exporte se réimporte, même un protocole très lourd. Rien à rejouer sur le serveur, rien ne change dans le modèle.

- **Un protocole de plus de 80 Mo se partage entre plusieurs fichiers**, que l'application réunit à l'import. Il partait seul dans un
  fichier que l'application ne savait pas relire au-delà de 120 Mo.
- **À l'import, choisissez tous les fichiers d'un même geste**, dans n'importe quel ordre. S'il en manque un, l'application dit lequel,
  avant d'écrire quoi que ce soit.
- **Une archive de l'application se lit pièce par pièce**, sans être chargée en entier : jusqu'à 2 Go au lieu de 120 Mo. Un export Notion
  garde la limite de 120 Mo.
- **L'avancement se dit** pendant un gros import.
- **À savoir** : l'appareil qui importe doit avoir cette version ou une plus récente.
- **Décision** : A1555 (`docs/decisions/lot-v6-70.md`).
- **Vérifié** : 2 649 tests (Chromium), 36 garde-fous, audit complet ; WebKit est joué par la CI. Non essayé sur un iPhone.

## [6.69.1] — 2026-12-29
L'export de toutes les données marche aussi avec beaucoup de contenu. Rien à rejouer sur le serveur, rien ne change dans le modèle.

- **Un export de plus de 80 Mo part en plusieurs fichiers .zip.** « Avec les fichiers joints » ne faisait rien quand l'archive était trop
  lourde pour l'appareil. Une fenêtre prépare maintenant les fichiers l'un après l'autre ; un toucher enregistre chacun.
- **Pour tout retrouver, importez-les ensemble**, en les choisissant d'un seul geste. Chacun se réimporte aussi seul.
- **La question arrive tout de suite** et dit le poids et le nombre de fichiers.
- **Un enregistrement qui échoue le dit**, avec « Réessayer ». Il passait pour une annulation, sans un mot.
- **Limite** : un élément qui dépasse à lui seul 120 Mo s'exporte, mais l'application ne sait pas le réimporter ; la fenêtre le dit.
- **Décision** : A1554 (`docs/decisions/lot-v6-69-1.md`).
- **Vérifié** : 2 639 tests (Chromium), 36 garde-fous, audit complet ; WebKit est joué par la CI. Non essayé sur un iPhone.

## [6.69.0] — 2026-12-28
« Reprendre » suit votre compte. **À rejouer sur le serveur : `supabase/schema.sql`** (une seule ligne change ; sans cela, tout marche
comme avant, chaque appareil gardant ses reprises pour lui).

- **Une lecture laissée au téléphone se reprend à l'ordinateur**, à la même ligne d'un protocole ou à la même page d'un PDF.
- **Finie ou retirée d'un côté, elle l'est partout.**
- **La place part dès que vous quittez l'application**, sans attendre la synchronisation suivante.
- **Ce qui part** : quel élément, à quel endroit, quand. Aucun extrait, et votre compte seul le lit (registre § 3.8 et § 3.13).
- **Restent sur l'appareil** : les textes commencés, et la séance d'« Apprendre » avec ses réponses.
- **Décision** : A1553 (`docs/decisions/lot-v6-69.md`).
- **Vérifié** : 2 631 tests (Chromium), 36 garde-fous, audit complet ; WebKit est joué par la CI.

## [6.68.0] — 2026-12-28
Une séance d'« Apprendre » interrompue se reprend. Rien à rejouer sur le serveur, rien ne change dans le modèle.

- **L'application fermée pendant une séance ne la fait plus repartir de zéro.** « Reprendre », sur l'accueil et en tête
  d'« Apprendre », rouvre le même exercice, avec la réponse en cours de frappe. Les questions et les cas écrits par une IA sont
  gardés aussi : pas de nouvelle demande.
- **« Arrêter » interrompt la séance** ; c'est la croix de la carte qui l'abandonne. Les réponses déjà jugées restent dans vos
  résultats dans les deux cas.
- **Une seule séance, la dernière commencée**, pendant sept jours. Si le texte de l'aide ou du protocole a changé, elle n'est plus
  proposée : elle serait corrigée contre un texte périmé.
- **Sur l'appareil seulement** (registre § 3.13). Rien en session, ni sur un appareil connecté temporairement.
- **Décision** : A1552 (`docs/decisions/lot-v6-68.md`).
- **Vérifié** : 2 623 tests (Chromium), 36 garde-fous, audit complet ; WebKit est joué par la CI.

## [6.67.1] — 2026-12-28
Quatre défauts trouvés par la passe d'audit du 28 décembre. Rien à rejouer sur le serveur, rien ne change dans le modèle.

- **Signal avant la fin d'un minuteur** : il sonne de nouveau après une relance. Un minuteur relancé par un geste après
  avoir déjà prévenu arrivait au bout du passage suivant sans signal.
- **Application rouverte, minuteur déjà échu** : la Conduite dit « dernière fois il y a plus de 4:00 ». Elle comptait depuis
  la dernière sauvegarde et annonçait un délai trop court (4 min 05 pour une dose notée 10 minutes plus tôt).
- **Compte rendu** : la chronologie nomme un compteur ajouté pendant la session (« Relais masseur »), au lieu de
  « Compteur n° 1 ».
- **« Comparer » deux versions d'un protocole**, ou un fichier importé avec le vôtre, dit quand des lignes ont changé
  d'ordre. La fenêtre annonçait « Aucune différence de contenu ».
- **Décisions** : A1548 à A1551 (`docs/decisions/lot-v6-67-1.md`).
- **Vérifié** : 2 619 tests (Chromium), 36 garde-fous, audit complet ; WebKit est joué par la CI avant la mise en ligne.

## [6.67.0] — 2026-12-28
Les brouillons : aucun ne se perd, et « Reprendre » montre le dernier. Rien à rejouer sur le serveur, rien ne change dans le modèle.

- **Corrigé : une aide ou un protocole sans titre était effacé** dès qu'on en commençait un autre, ou qu'on modifiait un
  élément existant. Chaque brouillon a maintenant sa place, sans limite de durée. « Créer » propose le dernier et ouvre la
  liste des autres.
- **Corrigé : un PDF joint à une aide sans titre** disparaissait à la relance de l'application.
- **Une note ou une tâche de suivi commencée** est gardée quand la fenêtre se ferme, comme une réponse dans un PDF :
  rouverte, elle dit « Note commencée à 6 h 31 · Repartir de zéro ». Seul « Annuler » l'abandonne.
- **Sur l'accueil, « Reprendre » montre un seul brouillon**, le dernier qu'on écrivait ; « 6 autres brouillons », sur une
  ligne, ouvre leur liste, ceux sans titre en tête. Une lecture ne le chasse pas. La croix le retire de la carte sans rien
  supprimer.
- **Sur l'appareil seulement** (registre § 3.13). Les textes écrits par une IA restent dans Suivi › « À traiter ».
- **Corrigé : l'annotation d'un collègue sur un PDF ouvert** pouvait apparaître sans être annoncée, quand la synchronisation du
  retour dans l'application l'apportait avant la relève du document.
- **Décisions** : A1544 à A1547 (`docs/decisions/lot-v6-67.md`).
- **Vérifié** : 2 616 tests (Chromium), 36 garde-fous, audit complet ; WebKit est joué par la CI.
