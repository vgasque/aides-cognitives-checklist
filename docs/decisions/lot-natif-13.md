# Lot natif 13 — Finitions par plateforme (A2023-A2024)

## A2023 — Les menus du Mac et de l'iPad : les adresses de l'app au clavier, jamais pendant une session ; une seule fenêtre

**Ce qui est décidé.**

1. **Les gestes qui ont une adresse dans la PWA (`LienApp`, A586) prennent une commande et un raccourci**
   (`App/Apple/Commandes.swift`, `CommandesApp`). Barre des menus du Mac, et liste des raccourcis qu'un clavier d'iPad
   montre quand on maintient ⌘ :
   - Fichier : « Créer une aide ou un protocole… » (⌘N), « Rejoindre une session… » (⌘J) ;
   - « Réglages… » (⌘,) mène à Moi, où vivent affichage, alarmes et compte — pas de seconde fenêtre de réglages ;
   - Édition : « Rechercher » (⌘F) revient à l'accueil et met son champ au clavier ;
   - Aller : Accueil, Bibliothèque, Suivi, Moi (⌘1 à ⌘4), Sessions (⌘5).
   Une commande ne fait qu'aiguiller, par les mêmes chemins qu'un lien (`RacineView.ordres`) : elle n'écrit rien.
2. **Jamais pendant une session à l'écran (règle 11).** La fenêtre publie ses ordres (`focusedSceneValue`) avec
   `enSession` (session reprise, invité d'un partage, écran de session ouvert) : toutes les commandes se grisent. Un
   ⌘2 n'emporte pas le mode crise. **Ni quand une présentation couvre la fenêtre** (relecture de d94f9e6) : éditeur
   d'aide ou de protocole, PDF, « Tout voir », feuille (tâche, brouillons, catégories, atelier d'import, rejoindre).
   Chacune se compte à sa racine (`couvreLaFenetre()`, `Aiguillage.couvert`) : « Rechercher », « Créer » et
   « Sessions » vident le chemin de l'accueil, ce qui aurait fermé l'éditeur en pleine frappe. Une feuille ouverte
   depuis une présentation déjà comptée n'a pas besoin de l'être. ⌘F vers le champ « Chercher » d'un PDF ouvert : pas encore. Les raccourcis propres à un écran (⌘Z des éditeurs, ⌘⌥1 des titres, ⌘D d'une
   annotation) restent à leur écran.
3. **Une seule fenêtre sur le Mac.** « Nouvelle fenêtre » est remplacé par « Créer… » : deux fenêtres pouvaient montrer
   la même session vive et doubler ses gestes, et l'horloge qui fait sonner les minuteurs est unique. Le PLAN prévoyait
   « plusieurs fenêtres » ; c'est écarté tant qu'une session ne sait pas appartenir à une seule fenêtre. Réversible :
   rendre le groupe `.newItem`.

**Essai** : `testLesRaccourcisDuClavier` (⌘, mène à Moi ; ⌘F met le champ au clavier ; en session, ⌘2 et ⌘F ne font
rien) ; `testLesRaccourcisNeFermentPasLEditeur` (éditeur ouvert, une étape écrite : ⌘2, ⌘F, ⌘N ne le ferment pas).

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
