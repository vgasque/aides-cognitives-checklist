# Identité clinique · revue des fenêtres

Branche de test `design/identite-clinique`. Les captures proviennent de l’application servie localement dans Chromium. Les exemples sont fictifs. Les dimensions sont celles des fenêtres du navigateur en pixels CSS.

## Comparaison avec main 6.55.2

- [Créer sur téléphone](main-creation.png) montre `main` à gauche et la branche de test à droite.
- [Données sur ordinateur](main-bureau.png) montre `main` en haut et la branche de test en bas.

![Création depuis main, puis sur la branche de test](main-creation.png)

## Les 39 vues du banc visuel sur téléphone

| Parcours sur la branche de test | Clair | Sombre |
| --- | --- | --- |
| Navigation, compte et bibliothèques | [12 vues](parcours-clair.png) | [12 vues](parcours-sombre.png) |
| Accueil, outils et éditeurs | [12 vues](outils-clair.png) | [12 vues](outils-sombre.png) |
| Lecture, réglages de session et confirmations | [15 vues](lecture-session-clair.png) | [15 vues](lecture-session-sombre.png) |

Les rectangles magenta du banc masquent les horloges et les durées pour les comparaisons automatiques. Ils sont absents de l’application. Les [planches de détail](#planches) montrent le compte rendu et les minuteurs sans ces masques. La liste des 39 vues comprend des pages et des états successifs d’une même page. Elle est distincte de l’inventaire des dialogues.

## Comparaisons sur téléphone

Chaque planche montre à gauche la branche de test précédente (`a4f3c1a`) et à droite la branche actualisée avec `main` (`dfccbf2`, v6.55.2). Les captures sont prises à 390 × 844 avec les mêmes exemples. Les contours de focus peuvent varier selon le dernier geste.

| Parcours | Détail à comparer |
| --- | --- |
| [Moi](avant-apres-moi.png) | Séparation des groupes et alignement des intitulés |
| [Suivi](avant-apres-suivi.png) | Repère de l’onglet actif et état vide |
| [Sessions](avant-apres-sessions.png) | Retour à l’accueil et rangée de connexion |
| [Protocole](avant-apres-protocole.png) | Titre, sommaire et commandes de suivi |
| [Édition](avant-apres-edition.png) | En-tête et listes de réglages |
| [Ajout](avant-apres-ajout.png) | Regroupement des types de contenu |
| [Veille et IA](avant-apres-reglages.png) | Hiérarchie des réglages et sélection |
| [Tâche](avant-apres-tache.png) | Choix, champs et actions de bas de page |

![Ajout, avant à gauche et après à droite](avant-apres-ajout.png)

![Suivi, avant à gauche et après à droite](avant-apres-suivi.png)

## Planches

| Thème | Captures de gauche à droite |
| --- | --- |
| [Création](creation.png) | Créer, ajouter à l’aide, réglage d’une étape, réglage d’un minuteur |
| [Compte et suivi](compte.png) | Moi en fenêtre, bibliothèque, nouvelle tâche, consignes IA |
| [Lecture](lecture.png) | Menu de lecture, plan des complications, fin d’exercice ou de session, compte rendu |
| [Thème sombre](sombre.png) | Création, administration, veille, invitation à rejoindre une session |

Les contours bleus indiquent le focus du clavier. Les captures montrent le premier écran des listes longues. Elles ne constituent pas une validation médicale du contenu.

## Inventaire

Les 42 dialogues déclarés dans la page sont répartis ci-dessous. Le nom entre accents graves est l’identifiant du conteneur. Pour l’entrée d’un invité, le dialogue est la carte à l’intérieur de `joinScreen`.

| Parcours | Fenêtres | Traitement |
| --- | --- | --- |
| Entrée et aide | `welcomeModal`, `guideModal` | Marque réservée à l’entrée. Le guide adopte l’en-tête des pages. |
| Créer et importer | `createModal`, `aiRevModal`, `impModal` | Types en liste, séparation fine. Retour vers les méthodes depuis les outils IA et import. |
| Ajouter et rédiger | `edAddModal`, `imgzModal`, `mdToolModal`, `miModal` | Même hiérarchie. Les commandes de tableau, de collage et d’image restent propres à l’outil. |
| Paramétrer une aide | `stepSetModal`, `tmSetModal` | Feuille compacte pour l’étape, le minuteur, le compteur et la complication. L’aperçu conserve ses signaux. |
| Bibliothèque | `viewSheet`, `mgrSheet`, `catModal`, `newLibModal`, `membersModal` | Affichage et gestion en feuilles. Groupes de réglages sobres. Les couleurs des catégories restent fonctionnelles. |
| Compte et poste | `authModal`, `storageModal`, `syncErrModal`, `linkModal`, `admModal` | Même titre de page en fenêtre et dans la navigation. L’erreur et la confirmation locale restent distinctes. |
| Suivi | `suiviBlkModal`, `suiviModal`, `suiviEdModal`, `apprModal` | Nouvelle tâche ouverte par-dessus le suivi de fiche. Les pages À faire et Apprendre existent aussi hors des onglets. |
| Veille et IA | `veilleModal`, `iaSetModal`, `veilleElModal`, `iaModal` | Réglages, consignes, source, choix de lecture. Les formulaires courts restent compacts. |
| Historique | `sessModal`, `versModal`, `trashModal` | En-tête fixe et liste défilante. Les actions destructrices restent rouges. |
| Session | `planModal`, `shareModal`, `endSessModal`, `reportModal`, `confirmModal` | Lecture et bilan conservent leurs chiffres alignés. L’arrêt garde son appui maintenu. |
| Invitation | `scanOv`, `joinScreen` | Fond de visée pour la caméra et formulaire lisible à 320 px pour l’invité. |
| Documents | `flowFull`, `lightbox`, `pdfModal` | Priorité au document. Les barres de zoom et de fermeture restent accessibles. Le PDF et les images ne sont pas recolorés. |

## Surfaces supplémentaires

- Les deux alertes créées à la demande couvrent l’échec du démarrage et le changement de règle d’administration.
- Autres parcours contrôlés dans le navigateur — menu de lecture, sélecteurs de document et d’aide liée, choix et bulle d’exercice, panneau des complications, notification après un geste, éditeurs d’aide et de protocole.
- Les fenêtres système de sélection de fichier, d’impression, de partage natif et de permission caméra suivent le système de l’appareil.

## Vérification de la branche actualisée

Les 2 367 tests fonctionnels passent sur Chromium et WebKit. Les 28 références de rendu couvrent 14 configurations en clair et en sombre. Les contrôles de style comparent les rayons, les filets, les ombres et le fond des commandes visibles.

Le banc visuel prépare un protocole, une bibliothèque partagée fictive et une session archivée. Il exige un élément visible dans six parcours auparavant susceptibles de photographier la page sous-jacente. Le nombre de captures attendues tient compte des formats et des thèmes choisis.

Les deux versions ont fourni chacune 312 captures, soit 39 vues en deux thèmes à 320 × 568 (texte à 130 %), 390 × 844, 820 × 1180 et 1440 × 900. Le contrôle vérifie aussi le passage au deuxième bloc. Aucune capture de deux vues distinctes au même format dans un même thème n’est identique sur la branche actualisée. La différence de pixels renseigne sur la couverture, sans garantir la qualité esthétique de chaque état.

L’audit général a réussi 35 tâches sur 40 à la première passe, dont les 1 210 contrôles d’accessibilité. Après correction, la première tranche de doctrine (658 contrôles), les trois sections concernées des tranches 3 et 4 (21 contrôles), les survols et appuis (343 contrôles) et la stabilité au repos (8 contrôles) ont réussi séparément. Le test du groupe d’accueil exige désormais un groupe présent à coins droits. Le scénario A1285 isole la veille périodique pour observer les requêtes du seul parcours de relecture. Le contrôle des seuils de contraste demeure inchangé.

## Historique de la passe précédente (`a4f3c1a`)

Les 42 dialogues et les deux alertes ont été ouverts dans les deux thèmes. Les 86 scénarios du contrôle d’accessibilité ont donné 1 210 contrôles réussis, avec 343 contrôles supplémentaires de survol et d’appui. Les 40 tâches des 28 suites de l’audit général ont réussi sous Chromium. Les 2 367 tests fonctionnels ont réussi sur chacun des deux moteurs, Chromium et WebKit.

Les tests du bleu d’action, du poids des titres et de l’absence d’ombre sur les commandes d’entrée suivent la nouvelle identité. Les scénarios hors ligne A853, A900 et A1281 ont été isolés des requêtes périodiques de veille en reprenant le réglage de première installation. Les seuils de contraste et de taille tactile restent inchangés.

## Reproduire

Après installation des dépendances de développement et des navigateurs Playwright, lancer `node scripts/audit-a11y.mjs` depuis la racine. Le script exerce les deux thèmes. Il vérifie qu’un dialogue déclaré dispose d’un scénario et que les surfaces ciblées ont une taille et une position visibles. Il mesure le texte, le contraste, les cibles et le focus. Les vues de la bibliothèque, de lecture et les états de session complètent les cas de fenêtres. Les captures complètes se génèrent avec `AC_JOBS=2 node design/banc.mjs --dans .banc` et les références se vérifient avec `node design/reference.mjs`. La suite générale se lance avec `npm run audit`.

L’essai utilise des comptes fictifs, un scanner sans flux caméra, une connexion par appareil hors ligne et des documents de démonstration. La validation sur le serveur de test reste à faire avec le cache PWA, un compte administrateur, un second appareil et la caméra réelle. Les variantes de contenu de chaque compte et toutes les combinaisons de droits ne sont pas exhaustivement reproduites.

## Captures intégrées

Sélectionner une planche pour l’agrandir.

### Création et réglages

![Créer, ajouter à une aide, régler une étape et un minuteur](creation.png)

### Compte et suivi

![Moi, gestion des membres, tâche et consignes IA](compte.png)

### Lecture et session

![Menu, complications, arrêt et compte rendu](lecture.png)

### Thème sombre

![Création, administration, veille et entrée invité](sombre.png)
