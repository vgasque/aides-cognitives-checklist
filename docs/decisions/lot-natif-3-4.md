# Lot natif 3.4 — l'onglet « Suivi » et la recherche en tête de l'accueil

## A1537 — L'app native a les quatre lieux de la PWA : Accueil, Bibliothèque, Suivi, Moi

**Constat.** L'app native avait un onglet « Recherche » (rôle `.search` d'iOS) à la place de « Suivi ». La PWA a
quatre lieux (A985) et sa recherche est un vrai champ en tête de l'accueil (A988). La direction A (A1535) demande les
écrans de la PWA, avec iOS seulement pour les menus, les gestes et les réglages.

**Décision.**
- L'onglet « Recherche » est retiré, et `RechercheView` purgée. La recherche se fait dans le champ en tête de
  l'accueil, qui existait déjà, avec les mêmes règles (A735, A739).
- L'onglet « Suivi » (`SuiviView`) dessine « À faire » comme la PWA (A851). En tête, « △ En retard ou échu » réunit
  les tâches dont l'échéance est passée et les éléments validés à revalider (`Bibliotheque.aRevalider`, avec
  `Revision.aReverifier`, A698, A1111). Suivent « D’abord » et « Ensuite », puis « Plus tard » et « Fait », repliés
  (le titre du groupe est le bouton, « Afficher » ou « Masquer »).
  Le texte d'une rangée ouvre l'élément. La case coche la tâche. Le crayon ouvre sa feuille. Un appui long propose
  de la supprimer.
- Le modèle est celui de la PWA (`aid_followups`, `sanitizeSuiviItem`) : `ElementSuivi` garde
  `{id, ent, k, lib, body, author, at, t:{type, ref, refTxt, prio, due, done, by}}`. Il est relu par `Suivi.lire`
  (clés interdites écartées, doublons retirés, priorité bornée de 1 à 3, échéance « AAAA-MM-JJ » ou vide) et rangé
  par `Suivi.ordre` (`suiviOrd`). Il est gardé localement dans `suivi.json`. Une tâche ne s'ajoute qu'à un élément
  qui existe. Celle d'un élément supprimé ne s'affiche plus.
- « Ajouter une tâche… » se trouve dans le menu ⋯ d'une aide et d'un protocole. Sa feuille (`FeuilleTache`) demande
  le type, le texte (avec « Avec quoi ? » pour une fusion ou une confrontation), la priorité et l'échéance.

**Ce qui reste.** Les notes, la portée « pour l'équipe » et le partage passent par la synchro (lot 8). La Veille et
« Apprendre » viendront au lot 10. L'onglet Suivi n'a donc pas encore de segmenté.

**Vérifié.** Les tests `SuiviTests` passent : la forme et ses garde-fous, l'ordre « À faire » et l'aller-retour
disque. La syntaxe SwiftUI a été vérifiée. La compilation et les captures se font sur le Mac.

## Bibliothèque et Moi au dessin de la PWA (même décision, deuxième partie)

Les deux lieux ont été redessinés d'après des captures de la PWA à 390 px.
- **Bibliothèque.** On y trouve le grand titre et son compte (« n éléments · m à traiter »), puis le champ de
  recherche de l'accueil (`ChampRecherche`). Viennent ensuite les puces de filtre (`Puce`, pleine quand elle est
  choisie, A1469) : « À traiter n », le tri, le type et la catégorie.
  La liste tient en une seule carte. Chaque rangée montre la pastille de catégorie, le titre, la ligne d'information
  et l'étoile « accès direct ». En dessous, deux cartes : « Gérer les catégories » et « Collections »
  (`RangeeListe`, A1482).
  « Sélectionner » remplace l'étoile par une case. La barre du bas porte Ranger, Collection, le compte et Supprimer.
  La `List` d'iOS et son `EditMode` sont retirés, et le geste de glisser part avec eux. L'appui long garde les mêmes
  actions.
  « Créer » attend l'éditeur (lot 4). Les deux états vides sont séparés (A1107).
- **Moi.** La page affiche des cartes de rangées et la version en pied. Ce lot n'a que « Données » (sessions
  terminées, corbeille). Le rangement est passé dans la Bibliothèque, comme dans la PWA (A1147).
  Le compte, « Affichage et alarmes », « Veille et IA » et « Prendre en main » arriveront avec leurs lots. On ne
  montre aucune rangée qui ne mène nulle part (A1160).
- **Suivi.** L'état vide est une carte tiretée au texte centré, comme dans la PWA.

### Rectificatif : le compteur de la capsule de l'Anaphylaxie (iPhone, 402 pt)

L'essai iPhone montrait la capsule sans le compteur « Adrénaline IM » : le minuteur gardait son nom entier
(« Réévaluation après adrénaline ») sur deux lignes de 96 pt, et le compteur restait sur une ligne de 88 pt. Le nom court
d'office de la PWA est porté à l'identique (`Libelle.court` = `autoShort`, 14 caractères ; `Libelle.courtTete` =
`autoShortHead`, 20 caractères, pour les touches de complication du quai), vérifié contre les valeurs relevées sur
`index.html` (`NomCourtTests`) ; le nom du compteur est borné à 72 pt, donc sur deux lignes comme dans la PWA.

### Rectificatif : l'alarme d'un cycle qui repart seul, hors de la session

L'essai `testLAlarmeSAnnonceHorsDeLaSession` lançait le cycle RCP (2 min, il repart seul), quittait la session : à
l'échéance on entendait le son, mais aucune bande ne disait lequel. La bande et la tuile de l'accueil ne lisaient que
`estEchu` (`tmIsDue`, conforme : un cycle qui repart n'est jamais « échu »). Comme `onTimerFired` → `showBanner` de la
PWA, l'échéance elle-même est maintenant annoncée : l'horloge garde une annonce par minuteur qui repart seul quand sa
session n'est pas à l'écran (`Horloge.annonces`, « △ Cycle RCP · cycle terminé », ou l'action écrite par l'auteur), et
la dit au lecteur d'écran (`announce`). Elle part quand la session est rouverte ou terminée. Une seule source pour la
bande et la tuile : `AlarmesHorsSession.lignes`. `estEchu` n'a pas changé.

### Rectificatif : la capsule du téléphone ouvre la Conduite, sans chevron ni « RACS »

Essai iPhone (402 pt) : dans l'ACR, le cycle RCP en marche n'était plus dans la capsule — sa tuile portait « RACS »
(≈ 92 pt) et la capsule un chevron (38 pt), si bien qu'aucune rangée avec le cycle ne tenait ; dans l'Anaphylaxie, le
chevron chassait encore « Adrénaline IM ». Comme `#cbTimers` (A916) : la capsule entière ouvre la Conduite, seul un
minuteur PRÊT se lance d'un toucher ; un minuteur en marche ou échu, un compteur, la session ouvrent la Conduite (un
compteur ne prend plus de « +1 » sur un effleurement ; l'action d'accessibilité « Ajouter » reste). « RACS » vit dans
la tuile de la Conduite seulement. Sans Conduite pour l'aide, la capsule garde ses gestes d'avant.

### Rectificatif : les notifications d'arrière-plan réconciliées, plus posées au départ

Essai iPad (`testLAlarmeNotifieAppEnArrierePlan`) : une fois aucune bannière en 2 min 50 d'arrière-plan, une autre fois
une notification d'une session close 35 s après le départ d'un nouveau cycle. Elles étaient posées au passage en
arrière-plan, sans attendre le système, juste avant la suspension, et la liste de ce qui était posé vivait en mémoire.
Désormais (`Alarmes.reconcilier`) : posées dès qu'un minuteur part, s'arrête ou change (`Horloge`, signature des
minuteurs en marche), et à chaque fois la file du système est relue — ce qui n'appartient à aucun minuteur en marche
part, ce qui manque est ajouté et attendu ; l'identifiant porte le numéro du cycle, donc une même échéance garde son
identifiant et son heure. Au premier plan, le délégué les tait (l'app sonne et l'annonce elle-même) ; une app tuée
prévient encore pour une session qu'elle reprendra.

Suite (journal du simulateur iPad) : une pose refusée par le système (« local client does not exist », app tout juste
installée) est reprise après 1, 3, 10 puis 30 s ; une seconde réconciliation part 4 s après le lancement (file pas
encore chargée juste après un redémarrage). Notifications refusées par l'utilisateur, ou poses toujours refusées :
l'écran de session le dit sur place, en ambre, tant qu'un minuteur tourne (`NoticeAlarmes`) — jamais une fenêtre.

## Rectificatif — une complication rejointe par son aperçu se reprend (27/12/2026)

« Aller à ce bloc », dans l'aperçu d'un bloc qui est la cible d'une complication, ouvrait ce bloc comme une
réponse : aucun passage interrompu n'était gardé et « Reprendre » manquait. La PWA faisait de même. Sur décision
de l'auteur (« Corriger les deux apps »), `Session.allerA` passe désormais par `ouvrirComplication` pour une cible
de complication : le bloc d'où l'on vient est gardé dans `retours`, « Reprendre » y ramène, l'heure est notée comme
au toucher de la touche ⚡. Test du noyau : `allerAComplicationReprend`.

Précision alignée sur la PWA (A1538, `peekEstCx`) : une suite directe du bloc en cours (son suivant, les réponses d'une
décision) reste une avancée ordinaire, même quand l'aide la liste aussi en complication. Test : `allerASuiteDirecteResteUneAvancee`.
