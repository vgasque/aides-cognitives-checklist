# Lot natif 3.1 — Ce qui était cassé ou dangereux dans l'app native, réparé avant toute refonte visuelle

## A1534 — Les réparations de sûreté de l'app native : alarmes partout, étapes nécessaires tenues, aucune aide perdue

**Contexte.** Après l'essai sur TestFlight, l'auteur a jugé l'app native « très différente de la PWA » et « rien ne
fonctionne ». L'audit (Claude Doc « Audit de l'app native ») a séparé ce qui relève de la présentation — en attente
du choix d'une direction visuelle par l'auteur — de ce qui est CASSÉ OU DANGEREUX quelle que soit l'apparence. Ce lot
ne répare que le second ; aucune mise en page n'est refaite.

**Décision.**

1. **Une seule horloge pour toutes les sessions vives** (`App/Apple/Horloge.swift`). Elle vivait dans l'écran de
   session : fermé, plus rien ne sonnait. Elle tourne désormais pour l'app entière (quatre pas par seconde), fait
   avancer, prévient avant l'échéance et sonne pour chaque session vive, où que l'on soit. En arrière-plan, chaque
   session vive pose ses notifications locales ; au premier plan et au lancement, toutes sont retirées
   (`Alarmes.toutRetirer`) — une app tuée laissait sonner les notifications d'une session close. L'autorisation est
   demandée aussi pour un exercice.
2. **« Continuer » n'existe qu'une fois les étapes nécessaires faites** (`contCtlHtml`) : avant, il était toujours
   actif sous « n étapes restantes ». Son libellé est celui de la PWA, « Continuer — X → ». Le moteur ne l'interdit
   pas (les vecteurs de la PWA avancent sans cocher) : c'est la vue qui le tient, comme la PWA. La fin d'une
   complication garde son retour toujours actif (v4.26.0).
3. **« Terminer l'algorithme ✓ »** sur un bloc final hors complication (`Session.terminerAlgorithme`, champ
   `algorithmeTermine` = `flowEnded`, relu sans perte des sessions d'avant), puis « Algorithme terminé —
   surveillance en cours » ; il retombe à l'entrée de tout autre bloc.
4. **Aucune aide perdue.** `charger()` installait les exemples PAR-DESSUS un `aides.json` illisible. Il distingue
   désormais absent (premier lancement) et illisible : un fichier illisible (aides, protocoles, catégories) est
   copié à côté (`*.illisible-<date>.json`), jamais remplacé par les exemples, et l'accueil le dit.
5. **Les exemples comme dans la PWA** (`addSeedFichesOnce`) : « à relire », Anaphylaxie dans Urgences et l'ACR dans
   SMUR, les huit catégories par défaut (`defaultCats`, id `c-<slug>`) créées au premier lancement.
6. **Un minuteur échu a son « Vu »** (`ack`) : l'annonce se tait, l'échéance reste dite sur la tuile (J48).
7. **« Fin » dit ce qui reste ouvert** (`endSessOpenTxt`, `Session.resteOuvert`) : étapes critiques non cochées des
   blocs parcourus, minuteurs qui tournent — dit, jamais interdit — et « Terminer » se maintient 1,2 s (A346).
8. **Une seule complication s'ouvre d'un toucher** ; plusieurs gardent leur menu.
9. **Nommer** : la session (menu ⋯) et une ligne du journal de la Conduite (toucher son libellé ; le nom reste sur
   l'appareil, règle 15).
10. **La session n'est écrite que si elle change** : le pas de l'horloge la réécrivait quatre fois par seconde.
11. **Bibliothèque** : la sélection n'est liée qu'en mode « Sélectionner » (un toucher sélectionnait au lieu
    d'ouvrir) ; en sélection, la barre d'onglets cède la place à la barre de sélection (elle la recouvrait sur
    iPhone) ; « CollectionPerso », nom de type affiché par erreur dans Moi, devient « Collection ».

**Vérifié.** `swift test` (AidesKit, Linux) : fin d'algorithme, ce qui reste ouvert, fichier illisible gardé,
exemples rangés, écriture évitée. L'interface (SwiftUI) ne se compile que sur Xcode : à vérifier sur appareil.
