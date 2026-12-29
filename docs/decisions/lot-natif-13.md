# Lot natif 13 — Finitions par plateforme (A2023-A2025)

## A2023 — Les menus du Mac et de l'iPad : les adresses de l'app au clavier, jamais pendant une session ; une seule fenêtre

**Ce qui est décidé.**

1. **Les gestes qui ont une adresse dans la PWA (`LienApp`, A586) prennent une commande et un raccourci**
   (`App/Apple/Commandes.swift`, `CommandesApp`). Barre des menus du Mac, et liste des raccourcis qu'un clavier d'iPad
   montre quand on maintient ⌘ :
   - Fichier : « Créer une aide ou un protocole… » (⌘N), « Rejoindre une session… » (⌘J) ;
   - « Réglages… » (⌘,) mène à Moi, où vivent affichage, alarmes et compte — pas de seconde fenêtre de réglages ; sur le
     Mac seulement : sur l'iPad, ⌘, appartient au système, qui ouvrait parfois l'app Réglages (essai sur iPad Pro), et ⌘4
     y mène à Moi ; « Rechercher » met le champ au clavier même quand l'accueil naît de la bascule d'onglet (`chercherPris`) ;
   - Édition : « Rechercher » revient à l'accueil et met son champ au clavier — **⌘F sur le Mac, ⇧⌘F sur l'iPhone et
     l'iPad** (`CommandesApp.toucheChercher`). Pourquoi pas ⌘F sur iOS : c'est la commande « Rechercher » du menu Édition
     du système (`find:`) ; une commande de l'app sur la même touche tombait en double et n'agissait pas (journal d'iOS :
     « duplicate modifierFlags: command, input: F »), retirer le menu du système n'y faisait rien, et la recevoir au bout
     de la chaîne de réponse (un délégué `find(_:)`) n'avait aucun effet visible non plus (rouge 2 fois sur 2 sur le Mac
     de l'auteur, 29/12/2026 ; délégué retiré). ⌥⌘F est « Rechercher et remplacer » du même menu, ⌘K le lien de
     l'éditeur : ⇧⌘F n'est pas dans le menu Édition standard d'UIKit (à confirmer sur un clavier d'iPad). Le Mac garde ⌘F, à essayer à la main. Dans le lecteur PDF, que les menus ne servent pas
     (il couvre la fenêtre), la même touche met au clavier son champ « Chercher dans le document » (bouton invisible) ;
   - Aller : Accueil, Bibliothèque, Suivi, Moi (⌘1 à ⌘4), Sessions (⌘5).
   Une commande ne fait qu'aiguiller, par les mêmes chemins qu'un lien (`RacineView.ordres`) : elle n'écrit rien.
2. **Jamais pendant une session à l'écran (règle 11).** La fenêtre publie ses ordres (`focusedSceneValue`) avec
   `enSession` (session reprise, invité d'un partage, écran de session ouvert) : toutes les commandes se grisent. Un
   ⌘2 n'emporte pas le mode crise. **Ni quand une présentation couvre la fenêtre** (relecture de d94f9e6) : éditeur
   d'aide ou de protocole, PDF, « Tout voir », feuille (tâche, brouillons, catégories, atelier d'import, rejoindre).
   Chacune se compte à sa racine (`couvreLaFenetre()`, `Aiguillage.couvert`) : « Rechercher », « Créer » et
   « Sessions » vident le chemin de l'accueil, ce qui aurait fermé l'éditeur en pleine frappe. Une feuille ouverte
   depuis une présentation déjà comptée n'a pas besoin de l'être. Les raccourcis propres à un écran (⌘Z des éditeurs, ⌘⌥1 des titres, ⌘D d'une
   annotation) restent à leur écran.
3. **Une seule fenêtre sur le Mac.** « Nouvelle fenêtre » est remplacé par « Créer… » : deux fenêtres pouvaient montrer
   la même session vive et doubler ses gestes, et l'horloge qui fait sonner les minuteurs est unique. Le PLAN prévoyait
   « plusieurs fenêtres » ; c'est écarté tant qu'une session ne sait pas appartenir à une seule fenêtre. Réversible :
   rendre le groupe `.newItem`.

**Essai** : `testLesRaccourcisDuClavier` (depuis Moi, ⇧⌘F met le champ de l'accueil au clavier ; en session, ⌘J et ⇧⌘F ne
font rien) ; `testLesRaccourcisNeFermentPasLEditeur` (éditeur ouvert, une étape écrite : ⌘J, ⇧⌘F, ⌘N ne le ferment pas).
Aucun chiffre dans les essais : le simulateur est en AZERTY, où `typeKey("4", .command)` part en ⌘⇧4 (la capture d'écran
d'iPadOS). ⌘1 à ⌘5 sur un vrai clavier français restent à essayer à la main.

## A2024 — Spotlight, Raccourcis, glisser entre apps : une aide se trouve et s'ouvre par le système, par le chemin d'un lien

**Ce qui est décidé.**

1. **Une intention, « Ouvrir une aide ou un protocole »** (`App/Apple/Raccourcis.swift`, `OuvrirElement`), pour
   Spotlight, Siri et l'app Raccourcis. Elle ne fait que poser le lien `aidescognitives://a=<id>` ; l'écran le suit
   par `suivre`, donc avec ses refus : rien par-dessus une session (règle 11), rien par-dessus un éditeur, un PDF ou une
   feuille ouverts (`Aiguillage.couvert`, A2023 — ce refus vaut désormais aussi pour un lien venu de l'extérieur), et
   la phrase « Ce lien vise une aide absente de cet appareil » quand l'élément n'est pas là. Deux phrases pour Siri
   (« Ouvrir une aide dans Aides cognitives », « Ouvrir un protocole… ») ; le choix propose l'Accès direct, puis les
   récents, puis l'ordre alphabétique, et se cherche avec la recherche de l'accueil (`Catalogue.liste`).
2. **L'index de Spotlight porte le titre et la nature, rien d'autre** (`IndexedEntity`) : ni le contenu, ni les doses.
   Il reste sur l'appareil. Il est refait trois secondes après tout changement d'élément ou de titre, et entièrement
   à chaque bascule d'espace (un compte ne trouve jamais les éléments d'un autre) ; une bibliothèque d'« Essayer »
   n'est jamais indexée, un élément à la corbeille en sort.
3. **Glisser entre apps (iPad, Mac).** Une rangée ou une tuile de l'accueil, un élément des Bibliothèques se glisse
   vers une autre app : il y arrive comme son lien `aidescognitives://a=<id>`, jamais comme son contenu (le lien ne
   transporte aucune donnée, A586). Dans l'autre sens, un fichier de l'app (.json, .zip, PWA comprise) glissé sur la
   fenêtre ouvre l'atelier d'import, comme « Importer un fichier… » — rien n'est écrit avant (`DepotImport`, lu par la représentation de fichier `.json` / `.zip` de `FichierDepose`, que livrent le Finder comme l'app Fichiers ; le lien d'une tuile reposée sur sa fenêtre n'y correspond pas) ; jamais
   pendant une session ni sous une feuille ouverte.
4. **Pas de widget ni de commande par Siri qui agirait sur une session** (démarrer, cocher, relancer) : un geste de soin
   reste un geste à l'écran. Les widgets restent à faire (lot 13), en lecture seule.

**Essai** : aucun automatique (XCUITest n'atteint ni Spotlight, ni Siri, ni le glisser entre deux apps) ; à vérifier à
la main : chercher le titre d'une aide dans Spotlight, toucher le résultat, l'aide s'ouvre ; en session, rien ne
change ; sur iPad, glisser une tuile dans Notes y pose le lien ; glisser un export .json sur la fenêtre ouvre l'atelier.

## A2025 — Le widget « Accès direct » : les épinglés, en lecture seule, un toucher pour ouvrir

**Décision.** L'extension de widgets de l'iPhone et de l'iPad (celle de l'activité en direct) porte un second widget,
« Accès direct » : petit (le premier épinglé), moyen (quatre, en deux colonnes), grand (huit), et un rectangle d'écran
verrouillé (deux). Toucher un titre ouvre l'élément par son lien d'application (`aidescognitives://a=<id>`, A586), donc
avec les refus du lien : rien pendant une session (règle 11), rien par-dessus un éditeur ou une feuille (A2023). Un petit
widget et l'écran verrouillé n'ont qu'une zone de toucher : l'élément seul, sinon la liste d'Accès direct.

1. **Ce que le widget lit.** Un instantané écrit par l'app dans le conteneur du groupe d'apps
   `group.fr.aidescognitives.app` (`InstantaneAccesDirect`) : identifiant, titre, nature — comme l'index de Spotlight
   (A2024), rien du contenu, rien d'une session. Il est réécrit quand l'Accès direct, un titre ou l'espace change, et le
   widget n'est rechargé que si le fichier a changé ; aucun rafraîchissement programmé. « Essayer » n'y écrit rien.
2. **Ce que le widget ne fait pas.** Il n'agit sur rien : pas de bouton qui démarre une session, coche ou relance un
   minuteur — le mode crise reste dans l'app (règle 11). Le fichier lu vient d'un autre processus : il est borné et
   assaini à la lecture (règle 5 : identifiants à la forme d'un identifiant, huit au plus, titres coupés à 120).
3. **Vide.** Sans épinglé, le widget dit « Épinglez une aide dans l'app pour la retrouver ici. » et ouvre l'Accès direct.
4. **Pas encore.** Le widget du Mac (une extension macOS à part) et les complications de la montre, qui liront le même
   instantané.

**À faire une fois** (XCODE-CLOUD.md) : créer le groupe d'apps et le cocher sur les App ID de l'app et de l'extension ;
c'est un préalable à la prochaine build signée — déclaré dans les droits, un groupe absent du profil fait échouer la
signature de toute l'archive, pas seulement le widget.

**Essai** : à la main (XCUITest n'atteint pas l'écran d'accueil) — épingler une aide, ajouter le widget, toucher le titre :
l'aide s'ouvre ; en session, rien ne change ; retirer l'épingle : le widget suit.
