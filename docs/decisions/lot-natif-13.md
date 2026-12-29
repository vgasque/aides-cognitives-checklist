# Lot natif 13 — Finitions par plateforme (A2023)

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
