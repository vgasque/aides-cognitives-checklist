# Lot v6.11 — les corrections de l'audit design (A1071-A1088)

Un audit design complet a été mené sur l'application en marche (téléphone 390 × 844, tablette debout 820 × 1180, bureau
1440 × 900, clair et sombre, sans compte, connecté et administrateur simulés). L'auteur a validé toutes ses
propositions (« OK pour absolument toutes tes propositions ; s'il reste des décisions à prendre je te laisse les
prendre »), à une exception près, arbitrée avant : le catalogue garde ses volets au bureau (A1072). Chaque correction a
été comparée à sa maquette sur le même banc de captures. A1086 dit ce qui n'a PAS été fait, et pourquoi.

## A1071 — L'ombre des colonnes du catalogue n'est plus coupée

**Constat de l'auteur** (capture) : un rectangle gris autour des colonnes des catégories et des éléments. Les volets
défilent chacun (`overflow-y:auto`, A800), et un défileur ROGNE ce qui dépasse sa boîte : l'ombre des cartes
(`--shadow-work`, 0 6 px 24 px) s'arrêtait net à 4 px du bord.

**Décision** : `.ctg-v1,.ctg-v2{margin:-4px -20px -32px;padding:4px 20px 32px}`. La boîte du défileur s'agrandit de ce
que l'ombre demande, la marge négative rend la place : aucune carte ne bouge (géométrie mesurée identique).

## A1072 — Sous 900 px, le catalogue se parcourt ; au-dessus, il garde ses volets

**Mesure** : sur tablette debout, la colonne des titres faisait 113 px ; chaque titre était coupé et les rangées
montaient à 110-146 px.

**Décision** : sous le palier `zw900`, le catalogue prend le parcours du téléphone (les bibliothèques, puis la liste en
pleine largeur) : `ctgEtroit()` dans `renderCatalogue`. Franchir 900 px redessine (`syncZoomWidth`), comme la colonne
repliée de « Tout voir » (A981). C'est un palier de classe, pas une media query (règle 10).

**Forme refusée par l'auteur** : un seul affichage partout, volets retirés au bureau aussi (« c'est une vraie
régression sur desktop »). Au bureau et sur tablette couchée, les volets restent (A602, A1009).

## A1073 — Un seul bord gauche au bureau

**Mesure** : le titre de l'Accueil était à x = 358 (colonne de 960 px, alignée sur la recherche), celui de Suivi, Moi et
Sessions à x = 478 (colonne de 720 px centrée). Changer de lieu déplaçait le titre de 120 px sous un champ de
recherche immobile.

**Décision** : `.home-main>.hv-page` garde sa largeur de lecture (720 px) mais prend le bord gauche de la colonne de
960 px : `margin-inline:max(0px,calc((100% - 960px) / 2)) auto`. Le catalogue et Administration, qui occupent toute la
largeur, restent centrés.

## A1074 — Le texte d'un protocole est centré dans la fenêtre

**Mesure** (1440 px) : sommaire à x = 18, texte de 278 à 1058, 382 px vides à droite.

**Décision** : `.ref-grid.with-toc{grid-template-columns:minmax(var(--col-orient),1fr) minmax(0,780px) minmax(0,1fr)}`.
Le texte est centré (330 à 1110 à 1440 px) ; le sommaire reste à gauche, dans la première piste. À 1200 et 1280 px,
rien ne bouge : la première piste est déjà à sa largeur minimale.

**Écart avec la maquette, dit** : la maquette centrait la paire sommaire + texte. Le sommaire collé au bord gauche est
gardé (c'est le rail d'orientation de toutes les vues de lecture) ; c'est le texte qui est centré.

## A1075 — Le schéma s'ajuste à la largeur de son cadre

**Mesure** : dans l'éditeur et au téléphone, le schéma s'ouvrait à 100 % et débordait de son cadre.

**Décision** : `flowFit` (vrai au départ) fait calculer à `applyFlowZoom` l'échelle qui tient dans chaque cadre
(`flowFitK`, 25 % au moins, jamais plus de 100 %). « − », « + » et le pincer quittent l'ajustement ; « Largeur » y
revient. Un changement de largeur le recalcule tant qu'on n'a pas zoomé à la main.

## A1076 — Les pastilles de section de l'éditeur passent à la ligne

`.ed-secs{flex-wrap:wrap}` : au bureau, le sommaire collant (A912) défilait de côté et cachait ses dernières sections.

## A1077 — Le titre d'un bloc, une étape et sa réponse attendue s'écrivent sur plusieurs lignes

**Mesure** (téléphone) : « Rechercher les causes réversibles » mesurait 318 px dans un champ de 231 ; le détail d'une
étape était coupé de même. L'auteur ne voyait jamais en entier le texte que l'équipe lira.

**Décision** : ces trois champs deviennent des `<textarea rows="1" class="ta1">` à hauteur automatique
(`field-sizing:content`, et `taFit` pour les moteurs qui ne l'ont pas). La valeur reste UNE ligne : Entrée garde son
rôle (A829), un saut de ligne collé devient une espace. Le modèle ne change pas. Les harnais qui visaient
`input[data-sf]` visent `textarea[data-sf]`.

## A1078 — Une seule barre de zoom

**Mesure** : quatre surfaces, quatre ordres (« 1:1 » ici, « Ajuster » là, le pourcentage avant ou après).

**Décision** : partout « − · % · + · Largeur ». Le mot « Largeur » d'A925 est gardé (la maquette disait « Ajuster » :
un seul mot pour un seul geste, et celui-là existait). Dans « Tout voir », la barre du Schéma rejoint la rangée
d'outils de la fenêtre (`#pmTools`), à la place de celle de la Page. La visionneuse PDF garde « Page » en plus.

## A1079 — « Quitter » une bibliothèque passe derrière « ⋯ »

**Constat** : A1020 posait « Quitter « nom »… » en rouge permanent sous chaque bibliothèque dont on est lecteur ou
éditeur. La règle 8 dit que rien de permanent n'est rouge.

**Décision** (amende A1020, A721) : la rangée de la bibliothèque porte un bouton « ⋯ » de 44 px (`.lib-more`,
`data-libmore`), dont le menu a une entrée, « Quitter « nom »… », au registre danger. La confirmation est inchangée.

## A1080 — Une invitation au téléphone : les boutons sous le texte

Sous 480 px (`zw480`), « Refuser » et « Rejoindre » passent sous la ligne « invitation de … », qui n'est plus coupée
(`.mm-row.inv-row`, `.inv-act`).

## A1081 — « Nouvelle bibliothèque » : une action principale à l'ouverture

**Constat** : à l'ouverture, la fenêtre montrait trois boutons, dont « Créer une collection » en bouton principal, et
une notice « Personne n'est invité » avant qu'on ait rien saisi.

**Décision** (amende A477) : à l'ouverture, « Annuler » et le bouton principal (« Créer la bibliothèque » ou « Envoyer
la demande »), verrouillé tant que le nom est vide. Le garde-fou n'apparaît qu'au moment de valider sans invité : la
notice, « Créer plutôt une collection », et le bouton principal devient « Créer quand même » ou « Demander quand
même ». Ajouter une adresse le fait disparaître.

## A1082 — La fenêtre « Moi » d'une aide porte la même racine

**Constat** : depuis une aide, « Moi » ouvrait l'ancienne page longue ; le lieu « Moi » montrait cinq rangées (A990).

**Décision** (amende A886) : `meOn()` vaut aussi pour la fenêtre (`meModal`). Elle montre la racine, chaque rangée
ouvre sa section dans la fenêtre, avec « ‹ Moi » en tête du corps et le titre de la fenêtre qui suit. « Veille et IA »
y ouvre sa fenêtre (`iaSetOpen`) : sa page vit dans l'accueil. Fermer la fenêtre revient à la racine.

## A1083 — Administration : l'onglet qui déborde se voit, un seul aplat dans la file

Les onglets prennent le fondu de « Tout voir » (A926, `svFondu`) au bord qui déborde, et l'onglet courant est amené en
vue. Dans « À traiter », « Approuver » et « Créer » sont en contour ; ils se remplissent quand leur rangée est survolée
ou porte le focus (quatre aplats bleus se suivaient).

## A1084 — Des mots et des états vides

- Les feuilles de réglages d'une étape et d'un minuteur se ferment par « Terminé », comme celle d'une image (« OK »
  disparaît : trois mots fermaient sans rien annuler).
- « Apprendre » ne dit plus « Indisponible pendant une session en cours » hors de toute session ; il reste « Les
  résultats restent sur cet appareil. »
- Au téléphone, l'accueil sans aucun élément s'intitule « Accueil » et ne propose plus « Sélectionner ».
- Le numéro de version de « Moi » passe de `--ink-3` à `--ink-2` (contraste mesuré 2,13 : 1).
- Le champ de la réponse attendue d'une étape fait 32 px de haut au moins.
- La fenêtre « Suivi » d'un élément sans note le dit : « Aucune note ni tâche sur cet élément. »
- Au téléphone, où l'étoile des tuiles n'est pas affichée, l'intertitre dit « Accès direct · épinglés ».

## A1085 — « Partager » : l'état ne précède pas la réalité

La ligne d'état de la feuille dit « Préparation… » tant que le code n'est pas à l'écran, puis « ● Partagé ». Quand le
serveur ne répond pas, la bascule vers le partage en direct ne passe plus par une notification posée sur les
consignes : la ligne d'état le dit (« Serveur injoignable : le partage se fait en direct, par le Wi-Fi commun. »,
pendant deux minutes). Le quai de session n'est pas touché (A317).

## A1086 — Ce que l'audit proposait et qui n'a pas été fait
> **Amendée par A1626** (v6.88) : on sort d'un éditeur par une croix, qui demande, ou par « Enregistrer ».


- **« Essayer » en icône seule sous 430 px** : A520 a décidé le contraire (« jamais un libellé réduit au glyphe » ;
  c'est l'état « À relire » qui quitte l'en-tête étroit). La proposition ignorait cette décision : elle est retirée.
- **« × » à 44 px partout** : remesuré, c'est déjà le cas. Les deux croix font 40 px avec un halo de 44 ; l'audit avait
  lu 46 px sur la zone touchable. Seul « OK » était un écart (A1084).
- **Le pli d'une section de protocole à 32 px** : sa cible fait déjà 32 px par un halo (A822).
- **« Fermer » en mot dans « Tout voir »** : gardé. C'est une surface de session, où un mot vaut mieux qu'un glyphe.
- **Les titres de rangée de 15 à 17,5 px au téléphone** (A375) : non proposé à l'application ; l'échelle de l'auteur
  tient, et rien n'a montré une gêne.
- **Les rangées à 48 px** (`.mm-row`, `.eso-row`…) : remesurées en hauteur visible, ce sont elles qui faisaient
  l'essentiel des « hors échelle » de l'audit. Ce sont des rangées, que leur contenu agrandit, pas des contrôles ;
  les ramener à 44 ou 52 changerait la densité de tous les menus. Elles ne sont pas touchées (A1088).

## A1087 — Une échelle du mouvement

**Mesure** : neuf durées de transition (60 à 400 ms) et cinq courbes, pour un seul jeton déclaré.

**Décision** : trois durées (`--dur-1` 120 ms, `--dur-2` 200 ms, `--dur-3` 300 ms) et deux courbes (`--ease-out`,
et `--ease-pop` qui dépasse un peu sa cible : la pastille des onglets, du segmenté, de l'interrupteur). Les 26
transitions écrites en dur les emploient. La proposition disait 320 ms : 300 est gardé, c'est la valeur de huit des dix
transitions longues, et rien ne change pour elles. Exception nommée : la barre d'un minuteur (1 s, linéaire) suit
l'horloge. Les animations à images clés ne sont pas couvertes.

**Garde-fou** : `scripts/check-motion.mjs` (vérifié capable d'échouer).

## A1088 — Les boutons reviennent sur l'échelle d'A375, et un garde-fou la tient

**Mesure** : six règles de `.btn` déclaraient 48 px, une 42.

**Décision** : elles passent à 44 (« Reprendre » de la carte de session, « Continuer » en « Tout voir » et son voisin
« Relire à voix haute », les actions du compte-rendu et de la feuille « Partager », « Inviter », le bouton du menu des
catégories et son champ). Les filtres du catalogue passent de 36 à 32, « Copier le prompt » de 42 à 40.

**Garde-fou** : `scripts/check-controls.mjs` exige que toute hauteur déclarée sur un `.btn` soit 32, 40, 44 ou 56
(vérifié capable d'échouer). Il ne garde ni les rangées ni les touches du quai (mesurées par `audit-a11y`, A969).
