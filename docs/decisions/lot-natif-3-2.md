# Lot natif 3.2 — L'app native au dessin de la PWA (direction A)

## A1535 — Mêmes écrans, couleurs et polices que la PWA ; iOS seulement pour les menus, les gestes et les réglages

> **Amendé par A2037** (`lot-natif-ios.md`) : la forme est celle d'iOS (police du système, matières, composants) ; `theme-swift.mjs` et `polices.py` sont retirés.

**Contexte.** Après TestFlight, l'auteur a jugé l'interface native « immonde » et « très différente de l'app
actuelle PWA » : le mode crise, l'accueil, « rien » n'avait l'affichage attendu. L'audit a proposé des directions
visuelles sur planches (`/mnt/project-files/natif-audit/`) ; l'auteur a choisi **A. « La PWA telle quelle »** :
mêmes écrans, couleurs et polices que la PWA ; iOS n'apporte que les menus, les gestes et les réglages. Cela
amende A1529 sur un point : « le design du système (Liquid Glass) » n'est plus la cible de la présentation.

**Décision.**

1. **Le contrat de design est la seule source, côté natif aussi** (règle 16). `natif/outils/theme-swift.mjs` lit
   `PRIMITIVES` et `ROLES` de `design/contrat.mjs`, résout chaque rôle en clair et en sombre (`var()`,
   `rgb(var())`) et écrit `natif/App/Apple/Theme+Contrat.swift` (`Color.Contrat.*`, `Mesure.*`) ; `--verifier`
   échoue si le fichier ne correspond plus au contrat. Aucune couleur littérale dans les vues.
2. **Les trois familles de la PWA** (Manrope, IBM Plex Mono, Source Serif 4), converties des woff2 de
   `vendor/fonts/` (`natif/outils/polices.py`), enregistrées au lancement (`Theme.enregistrerPolices`) ; les
   valeurs chiffrées en Plex Mono, comme `--f-num`.
3. **Le mode crise au dessin de la PWA** : fond `--amb`, en-tête sur une ligne (‹, titre · discriminant, ⋯), la
   capsule (« ● SESSION » et sa durée, minuteurs prêts, en cours, échus, compteurs), le fil (« ici » plein bleu,
   suites en tireté), le bloc courant en carte « EN COURS » bordée de bleu, les étapes à case ronde de 36 pt
   (4 pt rouge pour une critique, anneau ambre pour une vigilance, plein vert une fois faite), les mots
   CRITIQUE / VIGILANCE / DOUBLE CONTRÔLE, le pied « n étapes restantes · Voir la suivante ↓ » puis
   « Continuer — X → » ou « Terminer l'algorithme ✓ », et le quai en pilule blanche (Fin, Tout voir ou « Bloc n »,
   complication, Conduite, « Horodater · n »).
4. **La Conduite au dessin de la PWA** : tête « ‹ Aide », titre, durée ; le fil et le métronome ; la carte du cycle
   (« CYCLE n · Analyse du rythme dans », temps à `--t-d2`, pause ronde, jauge, bouton plein qui dit ce qu'on
   confirme, « RACS » maintenu) ; les gestes en cartes (compte à `--t-d1`, moment en mots, « il y a mm:ss ·
   1 fois sur N », « ＋ ») ; le journal ; le quai, dont la touche verte ramène au bloc.
5. **L'accueil et l'écran d'entrée d'une aide** : l'accueil en titre, champ de recherche, groupes à intertitre
   et compte (sessions, « Accès direct · épinglés » en tuiles, collections, récents) et la rangée « Sessions » ;
   l'entrée d'une aide en titre et ligne d'information en mots, cartes « Quand l'utiliser » (groupes à règle dite
   et « ou »), « Ne pas oublier », puis les cartes repliables (Parcours, À vérifier, Diagnostics différentiels,
   Repères posologiques), et au pied « ▲ Exercice » en tireté et « Démarrer » plein.
6. **Ce qui reste iOS** : menus contextuels, feuilles, gestes (pincer, maintenir), notifications, réglages.

**Pas encore fait.** Les trois colonnes de l'iPad en session (Parcours · bloc · Conduite) ; Bibliothèques, Suivi
et Moi restent à l'ancien dessin ; l'éditeur (lot 4) reste en pause. Aucune capture native n'a encore été
comparée aux planches : le code SwiftUI se compile hors de ce conteneur.

**Formes refusées.** B (« iOS natif, inspiré de la PWA ») et C (hybride) sur planches : l'auteur veut retrouver
l'app qu'il connaît.
