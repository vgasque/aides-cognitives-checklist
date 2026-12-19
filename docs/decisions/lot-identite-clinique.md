# Identité clinique — branche de test

## A1477 — Un même langage de lecture de l’accueil à la session

La maquette retenue conserve le symbole et le nom. Le gris chaud (#f8f8f5) porte les
en-têtes et le blanc les contenus en thème clair. Le bleu ardoise (#314f77) marque les
commandes et le bloc courant. Les registres d’alarme, les états et le thème sombre
gardent leurs fonctions. Le filet vertical identifie le bloc actif sans modifier la
géométrie des cases. Les décisions et les vérifications gardent leur cadre propre.

La largeur d’une épingle est celle de la liste au téléphone (amende A537 et A1359).
Le bureau peut en juxtaposer plusieurs. Le titre reste celui de l’auteur, sans
découpe automatique sur une ponctuation. La barre d’onglets conserve le geste
de glissement et le calcul des largeurs d’A1153. Son indicateur est maintenant
un filet de 3 px. Les libellés complets restent accessibles dans les modes compacts.

Écart assumé avec la planche fixe : en session la barre conserve le titre compact
et le discriminant. La hauteur disponible pour les alarmes et les commandes
prime sur le maintien du grand titre à la même position. Pas de nouvelle
commande ni de changement des données.

Le sous-ensemble AC Sans provient d’IBM Plex Sans, avec le répertoire clinique
d’A1415 et un nom interne distinct pour respecter l’OFL. Les valeurs sont
en IBM Plex Mono, la marque et les titres imprimés en Source Serif 4.
Les références de design, le manifeste et les icônes suivent le contrat.
La clé du cache des polices et des icônes passe à v3.

Pour la recette, servir la racine du dépôt en HTTPS sur une origine de test
isolée. Vérifier la réouverture hors ligne, l’accès par une épingle, le démarrage
d’un exercice, les échéances et la lecture à 130 % sur le téléphone cible.

## A1478 — Fenêtres secondaires et contrôle du rendu

Les pages ouvertes en fenêtre reprennent le titre à 600 et le filet des pages
principales. Les dialogues courts restent compacts. Le bouton de fermeture
conserve sa cible et son anneau de focus, sans ombre au repos (amende A1416).
Dans Créer, les deux types sont des rangées séparées par un filet. Les groupes
d’édition et les menus reprennent le petit rayon. Les actions indisponibles des
dialogues gardent une encre lisible sur un fond distinct. Le retour et les
explications du compte ainsi que les liens de veille disposent de 44 px en lecture.
Aucun changement des gestes de fermeture, des minuteries ou des données.

Le contrôle d’accessibilité rapproche les dialogues présents au démarrage des
scénarios déclarés et vérifie que la surface visée est visible. L’onglet Moi et la
fenêtre du compte nécessitent deux parcours différents. La gestion des membres
et la création d’une bibliothèque utilisent un contexte local fictif. Le test
de confirmation emploie la signature courante de confirmDlg. Le dessin SVG du
schéma en plein écran suit la même exception typographique que le dessin dans
la fiche. Le test vérifie l’agrandissement et mesure les commandes de la barre.

Voir [l’inventaire et les captures](../audit-identite/README.md).

Les contrôles de présentation suivent les choix d’A1477 et A1478 pour la graisse
des titres (600), le bleu ardoise et les actions sans ombre. Les contrôles
d’envoi des parcours A853, A900 et A1281 démarrent avec la veille désactivée,
comme à l’installation. Le banc commun activait la veille et déclenchait les
lectures HAS et PubMed pendant les scénarios longs. Aucun filtrage des requêtes
observées et aucun changement des réglages dans l’application.

La séparation du bloc actif sombre utilise le filet des commandes. Le contour
d’un bloc terminé reprend le registre « fait ». Le compteur de l’horodatage
dispose d’une réserve supplémentaire dans la barre horizontale. La capsule
conserve sa hauteur de 56 ou 64 px et la couleur du volet lorsqu’il est ouvert.

## A1479 — Une commande garde son dessin en changeant de page

À partir de la révision a4f3c1a, les fenêtres avaient un en-tête commun mais
certains parcours réintroduisaient des boutons flottants et des groupes de
cartes. La comparaison porte désormais aussi sur les composants à l’intérieur
des fenêtres et sur les changements de contexte.

- Les commandes de barre sont à plat, avec le même survol en lecture et en
  édition. Les filtres de la bibliothèque, du suivi et des sélecteurs partagent
  une seule règle. Le rayon des champs et commandes est de 8 px. Le curseur
  intérieur des réglages segmentés a un rayon de 3 px.
- La navigation de Suivi reprend le filet de l’onglet actif. Les réglages de
  valeur conservent une zone de sélection pleine. Les indicateurs cliniques,
  les interrupteurs et les catégories conservent leurs formes distinctives.
- Les groupes de destinations et la palette d’ajout emploient des filets
  horizontaux. Les fenêtres continuent de se détacher du fond. Les états
  d’alerte, de confirmation et de priorité conservent leurs couleurs.
- Les écrans témoins de design comprennent maintenant les protocoles, l’éditeur,
  la palette, les réglages, les tâches, la bibliothèque, les sessions et le suivi.
  Avant de produire chaque référence, le navigateur vérifie la présence de la
  surface attendue et les styles calculés des familles communes. Cela complète
  la comparaison pixel par pixel et le contrôle de présence des dialogues.

Les planches de comparaison se trouvent dans [la revue visuelle](../audit-identite/README.md).

### Intégration de main 6.55.2

La branche reprend les règles maîtresses de la v6.55.2 et ses correctifs de
positionnement. Les rayons, les graisses et les ombres passent par les rôles
du contrat. La zone de tri conserve une cible de 44 px. Le fond du titre se
prolonge dans les marges sans élargir le titre par rapport à la recherche.
Les retours de Conduite et les commandes des deux éditeurs suivent le même
dessin. Les filtres emploient le bleu de survol pour rester perceptibles
sur les deux fonds.

Les scénarios de comparaison alimentent les deux vues de protocole et
la bibliothèque, préparent la création d’une bibliothèque avec un profil
fictif et ouvrent une note avec son identifiant d’aide. La session passe
réellement au deuxième bloc. Le compte rendu utilise l’identifiant archivé.
La comparaison des références fige uniquement la date du navigateur de test
des sessions, sans masquer les chiffres ni changer les minuteurs de l’application.
