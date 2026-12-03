# Lot v6.5 — fragment A : l'écran d'avant la session, une seule porte pour s'entraîner, le menu ⋯ d'une aide (A959-A966)

> Fichier normatif. Les numéros A sont des adresses : ne jamais renuméroter. Plage du lot A : A959-A968
> (A967 et A968 non attribués).

**Origine.** Planches 2 (variante A), 5, 9 (variante A), 22 (partie « menu ⋯ ») et 10 (mots de ces écrans) de la
revue d'usage du lot v6.5, validées par l'auteur. Mesures au téléphone (390 × 844), aide d'exemple « Arrêt
cardiaque » : avant ce lot, « Quand l'utiliser » commençait à 339 px du haut, la page comptait 17 commandes et
1,7 écran ; après, 209 px, 14 commandes, 1,57 écran.

## A959 — Avant la session, le sur-titre se tait (amende A920)

**Le constat.** A920 avait retiré « SESSION » du sur-titre une fois la session lancée ; il restait « Avant la
session » au-dessus du titre de l'aide, sur l'écran où l'on ne fait justement rien d'autre que lire avant de
démarrer. Le mot ne dit rien que l'écran ne dise déjà (pas de chrono, un bouton « Démarrer »).

**Décision.** `#brandSur` n'écrit plus rien avant la session d'une aide ordinaire : la classe `pre` reste posée
(des témoins et des règles de mise en page la lisent), et `#brandSur.pre{display:none}` retire la ligne. Les trois
états qui portent une information gardent leur sur-titre : « ■ Aperçu », « ▲ Exercice », « ▪ Vous suivez ».
Purgés : `.brand-sur.pre .bs-m`, `html.zw360 .brand-sur.pre`.

## A960 — Les états d'une aide se lisent dans la ligne d'information, en texte (amende A933, A347)

**Le constat.** Sous le titre, deux pastilles (« à relire », « À compléter ») prenaient une ligne à elles et le
dessin d'un bouton, pour deux informations d'auteur qui ne demandent rien pendant un soin.

**Décision.**
- `readStateHtml(f)` remplace `statusChip` et la pastille `.tag.todo` dans `.read-meta` : des éléments
  `.read-st`, en texte gris, à la suite de la ligne (« SMUR · adulte · Validation : 01/2025 · à relire · exemple »).
  Insécables (`white-space:nowrap`) : un état ne se coupe jamais au milieu.
- Une aide d'exemple livrée (`SEED_TITLES`) dit « exemple » au lieu d'« à compléter » : c'est ce qu'elle est, et
  « À compléter » sur un exemple se lisait comme un reproche.
- L'explication reste accessible : le mot porte `data-todo`, `role="button"`, `tabindex="0"` et son `title` ; sa
  cible est élargie par un `::after` (11 px en haut et en bas) pour tenir les 32 px hors session.
- Aucune couleur : ni ambre ni △ (A933 tient). Purgés : les règles
  `body.view-read .read-meta :is(.status-tag,.tag.todo)` et `.read-meta .tag.todo::after`.

## A961 — La carte « Prendre en main cette aide » est purgée (renverse A917 pour la carte, amende A467)

**Le constat.** La carte d'entrée de l'exercice guidé occupait le haut de l'écran d'une aide d'exemple, au-dessus
de « Quand l'utiliser », et doublait la touche « ▲ Exercice » du quai.

**Décision.** La carte disparaît, avec tout ce qui ne servait qu'à elle (règle 14, vérifié au grep) :
`guideCardHtml`, l'écouteur `[data-gdgo]`/`[data-gdoff]`, les classes `.gd-card`, `.gd-cx`, `.gd-ci`, la
préférence `guidePref`/`guidePrefSet` et sa clé locale `ac-guide`. « Quand l'utiliser » remonte d'autant.
L'exercice guidé reste, on y entre par la touche « ▲ Exercice » (A963).

## A962 — Le bouton dit « Démarrer », sur une ligne (amende A330)

**Décision.** `#sessStart` ne porte plus qu'un libellé : « Démarrer » (« Démarrer l'essai » depuis l'éditeur).
La seconde ligne (`#sessStartSub`, `.sd-sub`) et la mémoire de l'astuce (`startHintSeen`, clé `ac-start-hint`)
sont purgées. Ce que la seconde ligne disait reste dit au lecteur d'écran, dans l'`aria-label` : « Démarrer —
chrono, minuteurs et journal ; démarre aussi à la première action ». Hauteur mesurée : 56 px (cible de crise
tenue).

## A963 — Une seule porte pour s'entraîner : « ▲ Exercice », dont le choix DÉMARRE (renverse A917 pour le menu, amende A460, A467)

**Le constat.** Trois entrées menaient à l'exercice (la carte, la rangée « S'entraîner sur cette aide › » du
menu ⋯, la touche du quai), et la touche ne démarrait rien : elle ARMAIT un état, l'écran changeait de couleur, et
il fallait encore presser « Démarrer l'exercice ». Un état de plus à comprendre, pour rien.

**Décision.**
- **Une porte** : la touche `#exoKey` du quai d'avant la session. Elle ouvre un choix (`exoChoix(f,trigger)`,
  par `openPickMenu` : feuille du bas au téléphone, déroulant flottant au bureau, `deskFlot()`), titré
  « S'entraîner », avec la phrase « Aucune trace clinique. » et deux options : « Exercice libre · comme en vrai »
  et, sur une aide qui a un guide (`guideFor(f)`), « Exercice guidé · pas à pas · 4 min ».
- **Le choix démarre.** `startExercise(f)` lance la session d'exercice par le même geste que « Démarrer »
  (`startSessionGesture()`), et `guideStart(f)` fait de même puis ouvre la première bulle. Il n'y a plus d'état
  « exercice armé » : `cancelExercise`, la branche armée de `quitExercise`, `.sd-key.sd-exo.on` et le libellé
  « Démarrer l'exercice » sont purgés.
- **Le guide suit.** L'étape `start` de `GUIDE_ETAPES` ne demande plus de presser « Démarrer » (c'est fait) : elle
  le DIT — « L'exercice a démarré », puis « Suivant ». `GUIDE_GESTES` (« Démarrer une session », « Tout voir »)
  est réécrit en conséquence.
- Le choix s'affiche même quand il n'a qu'une option (aide sans guide) : la phrase « Aucune trace clinique. » et
  « comme en vrai » sont l'information qu'on doit lire avant de lancer un chrono.

**Formes écartées (planche 9).** B : deux touches dans le quai (« Libre », « Guidé ») — une touche de plus sur
l'écran de toutes les aides, pour un geste rare. C : garder l'état armé avec un bouton « Démarrer l'exercice »
— c'est le défaut constaté.

## A964 — Le menu ⋯ d'une aide : quatre entrées en session, cinq avant, aucun pli en session (renverse A909, amende A337, A519, A520)

**Le constat.** Le menu d'une aide mêlait trois niveaux : des tuiles (« Se repérer », « Schéma »), un intertitre
« Session », un pli « L'aide › » qui cachait « Modifier », et « Terminer… » en double de la touche « Fin » du quai.

**Décision.** Le constructeur du menu (`_moreBuild`) écrit deux listes plates, sans tuile ni intertitre.
- **En session** (`Runtime.started`) : « Moniteur » (`conduiteRows()`), « Partager la session… »
  (`partageRows()`), « Recommencer le parcours » (si l'aide a un parcours), « Thème » (l'état en sous-ligne).
  Rien d'autre : ni « L'aide › », ni « Terminer » (c'est la touche « Fin »), ni « Se repérer » / « Schéma »
  (c'est « Tout voir » / « Page », A910), ni gestion.
- **Avant la session** : « Modifier » en tête, au premier niveau (si `canEditFiche`), « Partager la session… »,
  « Ajouter à une collection… », « Exporter… » (une rangée, sous-ligne « fichier ou PDF », qui ouvre les deux
  sorties), « Plus › » (« Versions », « Dupliquer dans « Perso » », « Copier le lien direct », et « Historique
  des sessions » quand il y en a). « Thème » quitte ce menu : avant la session, Moi › Affichage suffit.
- La nature `tiles` de `setMoreMenu` est purgée (`conduiteTiles`, `.mm-tiles`, `.mm-tile`) ; la règle de débord
  d'A913 perd son `:not(.mm-tile)` et garde son poids par une classe doublée (`.acct-list .mm-row.mm-row`).
- La rangée « S'entraîner sur cette aide › » quitte le menu (A963).
- Au téléphone, « Schéma » avant la session se trouve dans la feuille « Page » (segmenté Page · Schéma, A910).

**Forme écartée (planche 5).** Un crayon « Modifier » dans l'en-tête : un contrôle d'auteur de plus sur l'écran
de soin, pour un geste fait hors urgence ; « Modifier » en tête du menu coûte un toucher de plus et rien à l'écran.

## A965 — Lecture seule : une ligne sous le menu, plus de rangée grisée (amende A364)

**Le constat.** Chez un lecteur, le menu montrait « Modifier · lecture seule » grisée : une commande qui ne
répond pas, et qui ne dit pas pourquoi.

**Décision.** La rangée est ABSENTE quand `canEditFiche(f)` est faux, ainsi que « Versions » ; le menu se termine
par une ligne `{note}` — nature nouvelle de `mmRowHtml`, rendue en `<p class="mm-ro" role="note">` avec le
cadenas : « Lecture seule dans « ‹bibliothèque› » » (`libName(f.library)`, échappé par `esc()`). Ce n'est pas
une rangée : elle ne se survole pas, ne se focalise pas, et ne compte pas parmi les commandes.

## A966 — « Versions » remplace « Ma version écrasée » dans le menu d'une aide

**Décision.** La rangée s'appelle « Versions », en lecture (sous « Plus › ») comme dans l'éditeur d'une aide.
La fenêtre qu'elle ouvre est inchangée. Le compte dessiné sur la planche 22 (« Versions · aucune ») n'est pas
écrit : il exige une lecture asynchrone du stockage avant d'ouvrir le menu, et un menu n'attend jamais.

## Formes écartées (planche 2)

- **Variante B** : « Quand l'utiliser » replié derrière une ligne — c'est la première chose à lire, elle ne se
  cache pas.
- **Variante C** : le bouton « Démarrer » dans l'en-tête — hors de portée du pouce, et un en-tête qui change de
  rôle entre l'avant et le pendant.

## Notes de version

- Avant la session, l'écran d'une aide commence par « Quand l'utiliser » : le sur-titre « Avant la session » et
  la carte « Prendre en main cette aide » sont retirés.
- Les états « à relire », « brouillon », « à compléter » se lisent en texte gris dans la ligne d'information ; une
  aide d'exemple dit « exemple ».
- Le bouton de départ dit « Démarrer », sur une ligne.
- S'entraîner : une seule porte, la touche « ▲ Exercice ». Elle propose « Exercice libre » ou « Exercice guidé »
  et le choix démarre aussitôt ; il n'y a plus d'exercice « armé » à confirmer.
- Menu ⋯ d'une aide en session : Moniteur, Partager la session…, Recommencer le parcours, Thème — rien d'autre.
- Menu ⋯ avant la session : Modifier en premier, Partager la session…, Ajouter à une collection…, Exporter…
  (fichier ou PDF), Plus › (versions, dupliquer, lien direct, historique des sessions). « Thème » se règle dans
  Moi › Affichage.
- En lecture seule, le menu ne montre plus « Modifier » grisée : une ligne dit « Lecture seule dans « … » ».
- « Ma version écrasée » s'appelle « Versions ».
- Rien à faire sur le serveur. Les clés locales `ac-guide` et `ac-start-hint` ne sont plus lues.

## Carte par sujet

- **Étapes, statuts, contenu clinique** : A960 (états en texte dans la ligne d'information : `readStateHtml`,
  `.read-st`, « exemple » pour une aide livrée).
- **Mode crise : session, quai, capsule, volet** : A959 (sur-titre muet avant la session, `#brandSur.pre` —
  amende A920), A962 (« Démarrer » sur une ligne ; `#sessStartSub`, `startHintSeen` purgés), A964 (menu ⋯ en
  session : quatre rangées, `conduiteRows`, `partageRows` ; tuiles `.mm-tile` purgées — renverse A909, amende
  A337, A519).
- **Écran d'entrée d'une aide, exercice, guide** : A961 (carte « Prendre en main cette aide » purgée :
  `guideCardHtml`, `.gd-card`, `guidePref`), A963 (une porte, « ▲ Exercice » : `exoChoix`, le choix démarre,
  plus d'état armé, `cancelExercise` purgé ; étape `start` du guide — renverse A917, amende A460, A467).
- **Bibliothèques, comptes, Moi, Administration** : A965 (lecture seule : ligne `.mm-ro` sous le menu, nature
  `{note}` de `mmRowHtml` — amende A364).
- **Éditeurs (aide et référence)** : A966 (« Versions » dans le menu de l'éditeur d'aide).
- **Chrome, fenêtres, clavier, zoom, iOS, retour système** : A964 (menu ⋯ d'avant la session : Modifier,
  Partager, Collection, « Exporter… », « Plus › » ; « Thème » en session seulement).
- **Outillage, garde-fous, audits** : A963-A964 (`audit-exercice`, `audit-guide`, `audit-retour`,
  `audit-doctrine`, `audit-a11y` réécrits sur la porte unique et le menu plat).
