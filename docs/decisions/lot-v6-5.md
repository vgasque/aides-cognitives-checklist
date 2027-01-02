# Lot v6.5 — l'audit d'interface mis en œuvre, en huit parties (A959-A1032)

> Fichier normatif. Les numéros A sont des adresses : ne jamais renuméroter.

**Origine.** L'audit d'interface de la v6.4 (23 planches, mesurées sur l'application : téléphone, bureau, tablette, thème sombre, écrans à compte), dont l'auteur a validé toutes les propositions (« je te laisse absolument tout modifier de l'ensemble de tes propositions »). Quand une planche offrait des variantes, c'est la variante A qui est construite ; les autres sont des formes écartées, dites sur place. Huit parties implémentées en parallèle puis intégrées ; chacune garde sa doctrine telle qu'écrite. Planches 18 et 23 : « à garder », rien à faire.

**Numéros non attribués** (plages réservées par partie, non consommées) : A967, A968, A976, A982-A984, A989, A994-A996, A1006, A1013, A1014.

**À l'intégration** (deux raccords entre parties) : le menu ⋯ de la lecture d'une aide dit « Versions » pour une aide de bibliothèque aussi (A966 rejoint A1004) ; le guide ne promet plus de saut depuis la vue « Liste » de « Tout voir » (A979 : elle ne conduit pas le parcours).

## Partie A — l'écran d'avant la session, une seule porte pour s'entraîner, le menu ⋯ d'une aide (A959-A966)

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

## Partie B — la session au téléphone (planches 7, 13 et les mots de la planche 10 qui vivent en session)

Audit d'interface de la v6.4.0, propositions validées par l'auteur. Ce fragment couvre l'en-tête de session, la
capsule, le pied de bloc et le quai. Le menu ⋯ (lot A), « Tout voir » (lot C) et l'écran d'avant la session (lot A)
ne sont pas touchés ici. Le geste de cocher, les registres et la confirmation maintenue pour terminer ne changent pas.

Mesures : Chromium (Playwright), aides d'exemple « Arrêt cardiaque (ACR) » et « Anaphylaxie », zone RÉELLEMENT
touchable balayée à `elementFromPoint` depuis le centre de la touche.

## A969 — Aucune touche du quai sous 44 px : « Fin » garde sa cible, le nom le plus long cède (planche 13)

**Le constat.** En session au téléphone, chaque touche du quai est en `flex:1 1 auto` (A571) : elle prend la largeur
de son mot. « Fin » mesurait 39 × 51 px à côté de « FV réfractaire » (ACR, 390 px), 32 × 44 px à côté de
« Bronchospasme » (Anaphylaxie, 390 px), 30 et 26 px à 360 px — sans halo : un toucher 20 px à droite de son centre
tombait sur « Tout voir ». La règle 9 demande 44 px en session ; la feuille de style ne les donnait à « Fin » que dans
le dernier cran (`lbl-fit`, A568) et sous 360 px effectifs. Le lot v5.30 décrivait « Fin » en « largeur de contenu » :
c'est cette phrase qui produisait 32 px quand le voisin est long.

**Décision.** Toute touche du quai de session a un plancher de largeur de 44 px (`min-width:var(--hit)` sur
`.sd-in:not(:has(.sd-start…)) .sd-key`) — sur la BOÎTE, pas par un halo : deux touches voisines ne peuvent pas se
partager un halo latéral. La place vient des voisines ; si un mot ne tient plus, c'est le quai entier qui descend d'un
cran (`fitQuaiLbls`, A511) — jamais la cible qui rétrécit.

**Mesures après** (zone touchable de « Fin », largeur × hauteur) : ACR 390 px — 44 × 52 (39 × 51 avant) ; Anaphylaxie
390 px — 44 × 44 (32 × 44) ; ACR 360 px — 44 × 44 (30 × 44) ; Anaphylaxie 360 px — 44 × 48 (26 × 44) ; 320 px, 430 px,
texte à 115 % et 130 %, tablette, bureau : inchangés (déjà ≥ 44).

**Effet de bord mesuré, corrigé.** « Fin » à 30 px débordait de sa boîte, et c'est ce débordement qui faisait
descendre le quai d'un cran (`deborde()` dans `fitQuaiLbls`). Protégée, elle ne déborde plus : sans autre geste, le nom
long passait sur deux lignes (quai de 66 px à 360 px sur l'ACR, et le quai du paysage bas 844 × 390 à 130 % prenait
plus de la moitié de l'écran — témoin « PAYSAGE BAS » rouge). `fitQuaiLbls` compte donc aussi un libellé ENROULÉ comme
un débordement (`enroule(l)` : hauteur > 1,6 interligne), sauf sous `zw360` où deux lignes sont la forme prévue (A568).
Le quai descend d'un cran comme avant : ACR 360 px en `lbl-s lbl-xs` (11 px, quai de 44 px), Anaphylaxie 360 px en
`lbl-fit` ; paysage bas : quai de 94 px (97 avant). Aucun mot coupé (A511).

**Amende** la ligne du lot v5.30 (« Fin » en largeur de contenu) et A571 (largeur du mot : plancher de 44 px).
Aucune décision renversée : c'était un écart entre la règle 9 et l'écran.

**Témoin.** `audit-a11y`, section « A969 » (cf. A975).

## A970 — Dans la capsule, le nom du minuteur prêt a sa largeur ; le compteur voisin lui rend la sienne (planche 7)

**Le constat.** Tant que le minuteur est prêt (tuile `.seg.rdy`, A916), son nom disposait de 76 px pour 90 : on lisait
« ▸ CYCLE RC ». Une fois lancé, « CYCLE RCP » s'écrivait en entier.

**Décision.** La tuile prête a DEUX formes, essayées dans cet ordre par la boucle d'ajustement de `updateRtStrip` :
- `rd` = 2, classe `rdy-w` : la tuile ne rétrécit pas (`flex-shrink:0`), le compteur voisin cède (`min-width:0`,
  rembourrage et écart resserrés à 6 px) et son nom passe sur deux lignes plus étroites — à condition que ce nom tienne
  encore sans ellipse (le contrôle d'A462 dans `tient` le vérifie), sinon la forme est refusée ;
- `rd` = 1 : la forme d'A916, nom ellipsé.
Le rang de sacrifice d'A916 ne change pas (1ᵉʳ compteur, puis le prêt, puis le 2ᵉ compteur). Le nom entier ne coûte
jamais le chevron : la forme `rdy-w` n'est pas essayée sans chevron. Dès qu'un minuteur est lancé, la tuile prête
n'existe plus et le compteur reprend sa largeur.

**Mesures.** ACR 390 px : « ▸ CYCLE RCP » entier (90/90 px), « Chocs délivrés » sur deux lignes dans 54 px (68 avant).
ACR 430 px : entier. Anaphylaxie 430 px : « ▸ RÉÉVAL. ADRÉN. » entier (ellipsé avant). Anaphylaxie 390 px : reste
ellipsé — « Adrénaline » ne peut pas céder assez sans s'ellipser ni perdre le chevron. ACR 360 px : reste ellipsé
(même raison). Aucun débordement de la capsule (`scrollWidth ≤ clientWidth`).

**Amende** A916 (une forme de plus pour la tuile prête) et A473/A462 (le premier compteur garde sa place et son nom
entier, mais plus sa largeur tant que rien n'est lancé).

**Formes écartées.** Sacrifier le chevron pour le nom entier (le chevron dit que la capsule s'ouvre). Retirer le
compteur de la capsule tant que le minuteur est prêt (A462 : le compte ne quitte pas la capsule). Le nom court du
compteur d'office (« 0 Chocs » sur le dessin) : le nom court est posé par l'auteur (A939), jamais inventé. Étendre la
règle au minuteur LANCÉ (« RÉÉVAL. ADRÉ… » reste ellipsé à 390 px sur l'Anaphylaxie) : hors de la planche, à décider.

## A971 — En session, titre et discriminant sur une ligne ; la catégorie quitte la barre d'une aide (planche 7)

**Le constat.** L'en-tête de session du téléphone tenait sur trois lignes : « SMUR », le titre, puis « · adulte » seul,
le point en tête de ligne — ce qu'A621 interdit à l'accueil. 70 px de haut.

**Décision.**
- Partout où la capsule est SOUS l'en-tête (téléphone, tablette, bureau < 1440 px), le titre tient sur UNE ligne et
  s'ellipse ; le discriminant reste entier à sa droite (`#brandDisc`, hors de la chaîne ellipsée — K6 tenue : ce n'est
  jamais lui qui est coupé). Le passage à la ligne d'A571/A712 ne reste que là où la capsule est DANS l'en-tête
  (`body.chrome-hdr`, ≥ 1440 px, hors `zw360` et hors paysage bas `zh500`) : le titre y est borné par elle
  (`--brand-max`) et la hauteur est déjà celle de la capsule. En paysage bas, une ligne aussi.
- Conséquence mesurée au téléphone : l'en-tête fait 60 px avant ET pendant la session (il sautait de 60 à 70 px au
  toucher de « Démarrer la session ») ; le bloc courant monte de 10 px (194 → 184).
- La catégorie · code ne monte plus dans la barre d'une AIDE, à aucun état (`setBarTitle` ne reçoit plus `cat` pour
  une aide) : elle est sur la tuile qu'on vient de toucher et dans la ligne d'identité de l'écran d'entrée. Le
  sur-titre d'un PROTOCOLE la garde (lot E). Le sur-titre d'une aide ne porte plus que le mot du mode quand il y en a
  un (« ▲ Exercice », « ▪ Vous suivez », « ■ Aperçu », « Avant la session ») ; en session ordinaire il est vide (A920)
  et l'en-tête tient sur une ligne.

**Mesures** (390 × 844, ACR) : en-tête 70 → 60 px, 3 lignes → 1 ; le haut du bloc courant remonte de 194 à 184 px.
Les 4 étapes du bloc 1 étaient déjà visibles sans défiler (4/4 avant, 4/4 après ; 5/5 sur l'Anaphylaxie) : le gain est
de 10 px, pas d'une étape entière — la hauteur de la barre est tenue par ses deux boutons de 44 px.

**Amende** A571 et A712 (titre sur deux lignes en session : seulement dans `chrome-hdr`), A920 (« la catégorie · code
reste » : elle part), **étend** A944 et A520 (avant la session → à tout état). La règle `#brandSur.pre .bs-cat` d'A944
n'a plus d'objet pour une aide ; elle est laissée en place dans ce fragment pour ne pas croiser le lot A, à purger à
l'intégration.

**Forme écartée.** Couper le discriminant plutôt que le titre (le dessin de la planche montre « · adul… ») : K6 et
l'audit externe v5.10.0 — « adulte / enfant » est ce qui distingue deux aides de même nom, il ne s'ellipse jamais.

## A972 — « n étapes restantes » est un texte ; « Continuer — … → » n'apparaît que lorsqu'il existe (planche 7)

**Le constat.** Sous le bloc, deux pastilles côte à côte : « Vérifier » et « Cochez les 4 restantes ». La seconde avait
la forme d'un bouton et n'en était pas un tant qu'il restait des étapes (`aria-disabled`).

**Décision.** Le pied de bloc sort d'une seule fabrique, `contCtlHtml` : un TEXTE `.cont-rest` (« 4 étapes restantes »,
« 1 étape restante » — l'unité d'A922), aligné à droite, de la hauteur du bouton (48 px) ; et le bouton « Continuer —
… → » (ou « Terminer l'algorithme ✓ »), posé d'emblée mais `hidden` tant qu'il reste des étapes. La coche bascule
`hidden` sur les deux nœuds (`ovAfterCheck`), sans re-rendu : le bouton paraît à la place du texte, rien ne saute au
moment où il arrive (règle 11). L'état fermé `.btn.cont.idle` et l'attribut `data-contlbl` sont purgés ; `cochezLbl`
devient `resteLbl`. Le bouton caché garde `aria-disabled="true"` : un clic programmatique reste sans effet.

**Renverse** A534 § 2 (« le bouton fermé dit “Cochez les 3 restantes” ») et, pour ce bouton seulement, l'application
d'A235 (« un cran fermé dit pourquoi ») : il n'y a plus de cran fermé, la cause est dite en clair à sa place.
**Amende** A571 § 4 (les deux capsules du pied : la seconde n'existe que prête).

**Formes écartées.** Variante de la planche 10 « 4 cases restantes » : l'unité de progression est l'étape (A922).
Garder le bouton et n'en changer que le dessin : il resterait une cible qui ne répond pas.

## A973 — Le bouton de relecture d'un bloc s'appelle « Relire à voix haute » (planche 10)

**Le constat.** « Vérifier » (bouton du pied de bloc), « △ À vérifier » (points cliniques de l'auteur) et « À relire »
(statut d'auteur) : trois mots voisins, trois sens, sur le même écran.

**Décision.** Le bouton `[data-ovverify]` s'écrit « Relire à voix haute » ; la passe qu'il ouvre garde son titre
(« Vérification — lisez l'étape à voix haute, constatez l'état réel », A931) et ses deux réponses (« Constaté ✓ »,
« △ Écart »). Le glossaire suit (`GLOSSAIRE` : « Relire à voix haute »). Le libellé est plus long : au téléphone
(< 560 px effectifs), quand « Continuer — … → » existe à côté, le bouton passe sur deux lignes et lui rend la largeur ;
sous 360 px effectifs il est sur deux lignes d'emblée. Mesuré à 320, 360, 390 et 430 px, texte à 100, 115 et 130 % :
la rangée du pied n'est jamais plus haute qu'avec « Vérifier ».

**Amende** A7 (v5.6, « Vérifier :: » au pied) et l'audit UX du 27/09/2026 (P4, libellé « Vérifier »). « △ À vérifier »
et « à relire » ne changent pas (A347, A933, A928-A931 non touchées).

## A974 — « Terminer » : l'accueil perd ses points de suspension ; le quai garde « Fin » (planche 10, mesuré)

**Décision.** Sur la bande « En cours » de l'accueil, « Terminer… » s'écrit « Terminer » (même geste : la confirmation
maintenue 1,2 s). Dans le menu ⋯, la rangée « Terminer la session… » relève du lot A (planche 5 : elle disparaît du
menu, « il est au quai »).

**Le quai garde « Fin », et c'est une mesure, pas un oubli.** « Terminer » a été essayé sur la touche du quai :
- il ne tient pas dans 44 px (57 à 61 px de touche à 12 px de corps) ;
- à 390 px il fait descendre TOUT le quai de l'ACR d'un cran (13,5 → 12 px, `lbl-s`), alors que « Fin » le laisse à
  13,5 px ;
- sous 360 px effectifs (téléphone, texte agrandi) et au dernier cran (`lbl-fit`), la touche est bornée à 44-48 px
  pour rendre la largeur aux noms longs (A465, A568) : « Terminer » y serait coupé, et le remplacer par « Fin » à ces
  largeurs ferait deux mots pour une touche (règle du libellé unique du quai).
La planche 13 et la planche 7 dessinent d'ailleurs « Fin ». Le nom accessible de la touche dit déjà « Terminer la
session — confirmation demandée », et la fenêtre qu'elle ouvre s'intitule « Terminer la session ? ».

**Forme écartée.** « Terminer » au quai (ci-dessus). À rouvrir seulement avec un quai à trois touches.

## A975 — Le harnais mesure la LARGEUR touchable des touches du quai

`audit-a11y` ne demandait que 24 px de large à une cible (44 px en hauteur) : « Fin » à 32 px passait au vert. Une
section « A969 » y joue une session sur les deux aides d'exemple, à 390 et 360 px, et exige pour chaque touche visible
du quai une zone RÉELLEMENT touchable (balayage `elementFromPoint`) d'au moins 44 × 44 px, et aucun mot débordant.
Vérifié capable d'échouer : le plancher d'A969 retiré, la section rougit sur « Fin » (39 px, 32 px).

`check-lexique` (tableau `RETIRES`) refuse le retour de « Cochez les n restantes », du bouton « Vérifier » du pied de
bloc et de « Terminer… ».

## Partie C — « Tout voir », un mot, une porte, trois vues ; la tablette tenue debout (A977-A981)

> Fichier normatif. Les numéros A sont des adresses : ne jamais renuméroter. Plage attribuée au lot C : A977 à A984 ;
> A982, A983 et A984 ne sont pas attribués.

**Origine.** L'audit d'interface de la v6.4, planches 3 (« Voir toute l'aide : un mot, une porte ») et 14 (« Tout
voir » sur une tablette tenue debout), validées par l'auteur. Variante A des deux planches ; les variantes B et C
sont des formes écartées, listées sous chaque décision.

**Le constat, mesuré par l'audit.** La même chose — l'aide entière, d'un regard — avait cinq noms et quatre portes :
colonne « Parcours », boutons « Page » et « Schéma » de l'en-tête, « Se repérer » et « Schéma » du menu ⋯ avant la
session ; « Tout voir » au quai et trois tuiles du menu pendant. « Schéma » y était deux fois. Le bouton « Page »
ouvrait une feuille titrée « Page — … », que le quai appelait « Tout voir ». Sur une tablette tenue debout
(820 × 1180), la feuille de l'ACR d'exemple fait 741 px ; la colonne des minuteurs en gardait 279, il restait 484 px :
à 100 % le bloc 4 était hors champ, et « Largeur » ramenait la feuille à 65 % (texte de 11 px rendu à 7 px).

## A977 — « Tout voir » : un mot, une porte, trois vues (renverse A910 « forme écartée » et A389 ; amende A520, A337, A461)

> **Renversée par A1621 (v6.87) pour le mot** : « Vue d'ensemble » hors de la session.

**Décision.**
- **Un seul bouton « Tout voir »**, à la même place avant et pendant : dans l'en-tête avant la session (`#hdrAll`, à la
  place de « Page », à toutes les largeurs), au quai pendant (`#allBtn`, inchangé).
- Il montre **trois vues** par le sélecteur segmenté de l'app : **Liste** (A979), **Page**, **Schéma**
  (`ALL_TABS=['liste','page','schema']`, `allTabsHtml` — un générateur pour les deux lieux).
- **Avant la session**, la porte ouvre la feuille plein écran `#planModal`, titrée « Tout voir — nom de l'aide », le
  sélecteur dans sa barre collante (`#pmSeg`). Rien n'y écrit `state.readMode` (regarder n'est pas régler, v5.6).
  **En session**, la touche du quai bascule la vue de travail comme avant (« Un bloc » ramène), et le sélecteur de
  A910 gagne « Liste » en tête.
- **Disparaissent** : le mot « Page » comme nom de bouton ; le second « Schéma » de l'en-tête au bureau (`#hdrSvg`,
  son câblage `data-prelink="svg"`) ; « Se repérer » comme nom de feuille. Le retrait des entrées « Se repérer » et
  « Schéma » du menu ⋯ est fait par le lot A (planches 5 et 22) ; tant qu'elles existent, « Se repérer » ouvre la même
  feuille sur la Liste (`openPlanSheet()` sans argument).
- **Restent, hors de la porte** : la colonne « Parcours » du bureau (permanente, elle ne s'ouvre pas) ; « Moniteur »
  (autre usage, appareil posé) ; dans Moi › Affichage, le format d'ouverture « Un bloc / Tout voir » garde son mot.
- **Une aide sans algorithme** n'a qu'une Page : la feuille s'ouvre sans sélecteur.
- `openPlanSheet('page')` reste la **Page seule**, sans sélecteur, titrée « Page — … » : c'est le « Plein écran » de la
  Page en session et « Voir sur la Page » d'« Apprendre » (A907) — une feuille qu'on regarde, pas une porte. « Page »
  y est le nom d'une vue, pas d'un bouton.
- Fermée, la feuille vide son sélecteur : il ne reste jamais deux `[data-alltab]` dans le document.
- Dans la feuille, le Schéma perd son bouton « plein écran » (la feuille l'est déjà) ; taper un nœud ferme la feuille
  puis y va, comme le plein écran du Schéma le faisait.

**La Page reste la vue d'ouverture** tant que rien n'est retenu (A978). La planche dessine « Liste » sélectionnée, mais
elle dessine un état, pas un défaut ; « s'ouvrir sur le plan » avait été mis de côté par l'auteur (A924, formes
écartées) et rien ici ne le rouvre.

**Formes écartées.**
- *Variante B — deux portes selon l'intention* : « Tout voir » pour lire (Page · Schéma) et « Aller à… » au quai pour
  sauter à un bloc (la Liste). Plus claire sur l'intention, mais deux boutons au lieu d'un.
- *Garder « Schéma » en bouton d'en-tête au bureau* à côté de « Tout voir » : c'est le doublon que la planche retire.
- *Faire de « Tout voir » une feuille aussi en session* : la touche du quai garde l'aller-retour « Tout voir » ⇄ « Un
  bloc » à la même place (A113, v5.6) ; la planche 14 la dessine ainsi.

**Témoins.** `audit-doctrine` : « CHAPEAU » (un seul bouton « Tout voir » dans l'en-tête, ni `#hdrPage` ni `#hdrSvg` ;
la feuille a trois vues, la Page d'abord ; Schéma et Liste rendus dans la feuille) ; « T8 » (trois façons de regarder
l'aide entière) ; « Remesure · A530-A533 » (844 × 390 : « Tout voir » dans l'en-tête, aucun bouton « Schéma ») ;
« Tout voir · trois vues, colonne repliée sur tablette debout (A977-A981) ».

## A978 — La dernière vue choisie se retient par appareil (renverse « onglet jamais persisté », lot T8, doctrine-js J172)

**Décision.** Changer de vue l'écrit dans la clé locale `ac-all-tab` de l'espace (`allTabSet`, `allTabPref`), lue à
l'ouverture d'une aide et à l'ouverture de la feuille. Une seule mémoire pour la feuille d'avant la session et pour
« Tout voir » en session : c'est la même porte. La clé est dans `WIPE_SPACE_KEYS` (A290) : elle part avec l'espace.
Elle n'est ni synchronisée ni partagée (règle 15 : rien de neuf ne sort de l'appareil).

**Ce qui n'est pas retenu.** L'échelle de la Page (`svZoom`, A924) et le zoom du Schéma repartent de la taille
d'auteur ; la requête de « Chercher dans l'aide » reste une consultation. L'impression force la Page le temps de
l'impression, puis rend la vue (sans écrire la clé).

**Forme écartée.** Retenir la vue par aide : la planche dit « par appareil », et une préférence par aide ferait
ouvrir deux aides voisines sur deux dessins différents.

## A979 — La vue « Liste » est l'ex-feuille « Se repérer » : mêmes gestes, rien de plus (amende A376, A388)

**Décision.** `allListeHtml` rend la liste numérotée à renvois écrits (`preFlowFlatHtml`, lieu `'sheet'` : dépliée),
dans la feuille comme dans « Tout voir » en session, où elle peint « ICI », le fait et le hors-chemin. Ses gestes ont
un site (`allListeAct`) : un renvoi (« → 3 », « ↺ 2 ») saute à la rangée de ce bloc **dans la liste** et la fait
clignoter ; un titre plie son bloc. La liste reste **inerte** : elle ne coche rien et ne déplace pas le parcours
(A376). En session, la vue Liste n'a pas de champ « Chercher dans l'aide » (il fouille la feuille de la Page).

**Purgés** (règle 14, vérifié au grep) : `ovPlanHtml` et l'en-tête `.ov-plan-h` (« Se repérer · le parcours en liste… »,
ses règles et `.ovs-t`/`.ovs-sub` sous lui) — masqué dans la feuille depuis v4.23.0, il n'avait plus d'autre lieu.

**Ce que la Liste ne fait pas.** Elle n'a pas de geste « aller à ce bloc » qui conduirait le parcours : la feuille
« Se repérer » n'en avait plus depuis A376 (`data-plgo` n'est plus émis). La variante B de la planche 3 en faisait une
porte « Aller à… » ; elle est écartée, et ajouter ce geste ici serait une décision de conduite de session à part
entière (un bloc jamais visité entre au bout du journal) — non prise dans ce lot.

## A980 — L'en-tête d'avant la session : `#hdrAll` remplace `#hdrPage`, `#hdrSvg` est purgé (amende A520, A532)

**Décision.** `#hdrPage` devient `#hdrAll` (`data-prelink="tout"`, même gabarit `.hdr-pl`, même icône que la touche
du quai) ; `#hdrSvg`, sa condition de largeur (`mqRail`, `paysageBas`) et la branche `svg` du câblage sont retirés.
Le coût, dit : avant la session, le schéma est à 2 touchers partout (« Tout voir », puis « Schéma ») — c'était 2 au
téléphone (menu ⋯) et 1 au bureau — et à 1 partout quand il est la vue retenue (A978).

**Suivi.** Guide « Prendre en main » (`GUIDE_GESTES`, ligne « Tout voir ») réécrit ; `design/ds/GUIDELINES.md`
(§ feuilles plein écran, § avant la session, § Tout voir, lexique des vues) ; `design/capture.mjs` ouvre la Page par
la nouvelle porte.

## A981 — « Tout voir » sur une tablette tenue debout : la colonne d'état se replie dans la capsule (amende A356, A308 ; laisse A924 et A926 en place)

**Décision.**
- En session, en « Tout voir », quand la mise en page dispose de **moins de 900 px** (`html.zw900`, posé par
  `syncZoomWidth` — jamais une media query, règle 10 ; 900 entre dans `ZOOM_W_STEPS`), la colonne de droite
  (minuteurs, compteurs, jalons, journal, repères) n'est plus rendue : `svReplie()` le décide, `railOn()` est
  désormais LA question « la colonne d'état existe-t-elle ? » pour la lecture d'une aide (capsule, volet, panneau des
  minuteurs, guide). `body.sv-fold` rend à la bande, au quai et à son volet la largeur entière.
- La capsule se comporte alors **comme au téléphone** : minuteur prêt (A916), compteurs, rappel « +n », chevron ; la
  toucher ouvre le volet des minuteurs et des compteurs (`.rt-dock`), Échap le referme. Les minuteurs restent donc à
  un toucher.
- **Quitter « Tout voir » rend la colonne** ; tourner la tablette aussi (franchir 900 re-rend la lecture, comme les
  autres paliers de structure). Le volet ouvert depuis la capsule repliée ne survit pas au retour de la colonne.
- Hors de « Tout voir », avant la session, et au-dessus de 900 px, rien ne change. Au téléphone non plus (la colonne
  n'y existe pas).

**Mesuré** (Chromium, 820 × 1180, ACR d'exemple, « Tout voir » › Page à 100 %) : défileur 784 px pour une feuille de
741 ; aucun défilement horizontal, aucun bord fondu (A926), « Largeur » inutile. Avant : 484 px pour 741. À
1180 × 820 la colonne est là (320 px) et la feuille tient déjà. Le palier vaut pour la mise en page : un bureau de
1100 px à 130 % de taille de texte (846 px effectifs) replie aussi, ce qu'une media query n'aurait pas vu.

**Formes écartées.**
- *Variante B — ne rien replier, ouvrir sur « Largeur »* : « Tout voir » s'ouvrirait à 65 % ; texte à 7 px, sous le
  plancher de 11 px (règle 9).
- *Variante C — la feuille sur une colonne* sous 741 px disponibles : plus de défilement horizontal nulle part, mais la
  feuille n'est plus l'image qu'on imprime.
- *Replier aussi en « Un bloc »* : la planche mesure le portrait comme le meilleur format de la session ; seule la vue
  d'ensemble y perdait.
- *Une media query à 900 px* : interdite pour un seuil de largeur (règle 10).

**À savoir.** 900 est un palier des classes `zw` seulement ; il n'entre pas dans l'échelle fermée des media queries
(`check-paliers` : 360 … 1440, inchangée). Le quai couvre toujours le bas de la feuille (mesuré par la planche, non
traité par elle : la page défile sous le quai, comme en « Un bloc »).

**Témoin.** `audit-doctrine` « Tout voir · trois vues, colonne repliée sur tablette debout (A977-A981) » : colonne
présente en « Un bloc », repliée en « Tout voir » ; feuille à 100 % sans défilement ni fondu ; capsule à minuteur prêt,
compteurs et chevron ; quai pleine largeur ; volet ouvert sans défilement, fermé par Échap ; retour de la colonne à
« Un bloc » et à 1180 × 820 ; nouveau repli à 820 × 1180.

## Partie D — quatre lieux, « Suivi », « Moi » en cinq rangées (A985-A988, A990-A993)

> Fichier normatif. Les numéros A sont des adresses : ne jamais renuméroter. Plage du lot D : A985 à A996
> (A989 et A994 à A996 non attribués).

**Origine.** Planches 4 (« La navigation : les mêmes lieux au téléphone et au bureau », variante A) et 8 (« Moi ») de
l'audit d'interface de la v6.4.0, validées par l'auteur. Mesuré avant : au téléphone, 4 onglets et une loupe
(Accueil, Bibliothèques, Sessions, Moi) ; au bureau, 7 entrées (Accueil, Bibliothèques, À faire, Veille, Apprendre,
Sessions, Moi) ; « À faire » à 1 clic au bureau, à 2 touchers au téléphone sous « Moi » ; « Moi » : 12 rangées à deux
lignes sous 4 intertitres (1,4 écran) ; la version écrite au pied de chaque onglet du téléphone.

## A985 — Quatre lieux, les mêmes au téléphone et au bureau (amende A600-A606, A517, A880, A886)

**Décision.** La barre d'onglets du téléphone et la colonne des écrans larges portent les MÊMES quatre entrées, dans
le même ordre : **Accueil** (soigner), **Bibliothèques** (ranger, écrire), **Suivi** (À faire, Veille, Apprendre),
**Moi** (régler). Bureau : 7 entrées → 4 ; les collections de la colonne restent sous la navigation.

**Mise en œuvre — les vues ne sont pas réécrites.** `state.homeTab` garde ses valeurs (`aides`, `biblio`, `todo`,
`veille`, `appr`, `sessions`, `me`, `admin`) ; `lieuDe(t)` dit à quel lieu chacune appartient (`todo`/`veille`/`appr`
→ `suivi`, `sessions` → `aides`, `admin` → `me`). `homeSideHtml` et `syncTabBar` ne marquent que le lieu
(`aria-current`, pastille). La rangée « Suivi » de la colonne est `[data-navsuivi]`, son compte `[data-suivin]`
(`suiviLieuN` : tâches à faire + parutions à lire, repeint par `suiviLieuPaint`) ; l'onglet du téléphone est
`[data-tab="suivi"]`. Les rangées `[data-sudoor]`, `[data-vldoor]`, `[data-apdoor]` de la colonne et leurs écouteurs
sont purgés (règle 14), comme la pastille « session en cours » de l'ancien onglet (`.tb-tab.live`, `.hs-live`) : la
bande d'une session en cours, en tête de l'accueil, la dit déjà (A590, inchangée).

**Ce qui suit.** Liens d'application (A586) : `#sessions` ouvre la page des sessions, `#chercher` la recherche,
`#bibliotheques` le catalogue — inchangés ; raccourcis du manifeste inchangés (ils passent par ces liens). Retour
système (A430) : un onglet n'est toujours pas un niveau au téléphone ; en large, tout lieu autre que l'Accueil en
est un (inchangé).

**Formes écartées (variantes de la planche).** B, « trois lieux » : pas d'onglet « Suivi », l'accueil ne montre une
rangée que s'il y a quelque chose à faire. C, « deux modes » Soigner / Préparer, sans onglets.

## A986 — « Suivi » : un lieu, trois onglets (amende A628, A852, A853, A880, A886)

**Décision.** « À faire », « Veille » et « Apprendre » sont les trois onglets d'une page « Suivi », au sélecteur
segmenté de l'application (`suiviSegHtml`, `.seg.sv-lieu`, `[data-suivitab]`), à TOUTES les largeurs. Au téléphone,
« À faire » reste à deux touchers (Suivi, puis l'onglet) ; les trois portes quittent « Moi » (le groupe « À
suivre », `suiviDoorHtml`, `veilleDoorHtml`, `apprDoorHtml`, `.su-door`, `.me-doors` : purgés).

**Mise en œuvre.** `renderHomeTab` pose le chapeau commun — le titre « Suivi » et le sélecteur — puis le conteneur que
chaque vue remplissait déjà (`#suiviPage`, `#veillePage`, `#apprPage`) : `suiviViewHtml`, `veilleViewHtml` et
`apprViewHtml` sont inchangées, leurs repeints aussi. `suiviOpenView`, `veilleOpenView` et `apprOpenView` mènent à
l'onglet dès qu'on est sur l'accueil, quelle que soit la largeur ; les fenêtres `#suiviModal`, `#veilleModal` et
`#apprModal` ne servent plus qu'ouvertes hors de l'accueil (depuis une aide, un éditeur). `syncHomeTabs` ne bascule
plus ces vues en fenêtre au téléphone. « Suivi » se rouvre sur le dernier onglet vu pendant le lancement
(`state.suiviTab`, `suiviGo`), sinon « À faire ». Les onglets suivent les interrupteurs existants (`suiviTabs`) :
pas de « Veille » ni d'« Apprendre » sur un poste partagé, pas d'« Apprendre » si la révision est coupée (A865) ; avec
un seul onglet, pas de sélecteur.

**Ce qui se perd, et dit.** La porte « Veille » de Moi écrivait « n à lire, dont n recommandations » : l'onglet
« Veille » ne porte plus que le nombre (« Veille 4 ») — le détail par type se lit dans la page, à un toucher. La porte
« Apprendre » n'avait pas de compte : l'onglet non plus.

**Le mot « Suivi ».** Il existe déjà dans les éditeurs (les notes et tâches d'un élément, A613). Le glossaire le dit
dans ses deux emplois, et les relie : les tâches écrites dans le « Suivi » d'un élément paraissent dans « À faire ».

## A987 — « Sessions » est une rangée de l'accueil (amende A517, A606 ; A590 inchangée)

**Constat.** Sur une installation neuve, l'onglet « Sessions » portait une rangée (« Rejoindre une session en
cours ») et une phrase (« Aucune session archivée. »).

**Décision.** Plus d'onglet ni d'entrée de colonne. Le lanceur porte, sous « Toutes les aides et protocoles », une
rangée **« Sessions · historique, rejoindre › »** (`homeSessRowHtml`, `.hc-sess`, `[data-sesshist]`) ; une
bibliothèque vide la porte aussi, sous son état vide. Elle ouvre la page des sessions (la vue `sessions`, inchangée),
coiffée de « ‹ Accueil » (`[data-sessback]`, `pgHeadHtml(…,{sessback})` au téléphone, `.adm-back` en large). La page
est un niveau du retour système au téléphone (`_hViewLevels`) ; retoucher « Accueil » la referme. La bande d'une
session en cours reste en tête de l'accueil.

**Limite dite.** Pendant une recherche, dans une collection ouverte ou en sélection, l'accueil n'est pas le lanceur :
la rangée n'y est pas (on revient à l'accueil au repos).

## A988 — Au téléphone, la recherche est un champ en tête de l'accueil (renverse A524 ; amende A517, A510 § 3, A538, A544, A934)

**Décision (planche 4).** Le bouton rond de la barre d'onglets (`#tbSrch`, `.tb-srch`) est purgé. Sous le grand
titre de l'accueil — et des Bibliothèques, qui gardent leur recherche (A934) — le champ « Rechercher une aide, un
protocole… ». C'est le VRAI champ (`#q`), et il y reste pendant la saisie : on tape là où l'on a touché, les
résultats viennent dessous, les crans de type (Tout · Aides · Protocoles) passent sous le champ.

**Ce que A524 avait refusé, et ce qui est construit.** A524 avait écarté un champ-leurre en tête de page qui ouvrait
le champ du bas (« deux barres de recherche, dont une totalement inutilisable — celle du haut renvoie à celle du
bas ») et gardé le rond. La forme alors écartée faute de demande — « garder le champ du haut en vrai champ et retirer
le rond » — est celle que la planche demande aujourd'hui : c'est elle qui est construite. Il n'y a donc PAS de leurre,
et plus qu'un seul lieu de recherche au téléphone.

**Mécanisme.** `#q` ne quitte pas l'en-tête (statique : son focus survit aux re-rendus, v4.56.0). La page lui laisse
une réserve sous son titre (`.hm-slot`, posée par `hmSrchPlace` depuis `bindPgHead`) et `hmSrchSync` y pose le dock
(`#homeDock` en `absolute`, place écrite en `--hm-top`/`--hm-left`/`--hm-w`, mesures divisées par `zoomF()` ; un
`ResizeObserver` la suit quand une bande ou les crans changent la hauteur). Le champ défile donc avec la page, comme
s'il y était, et ne doit plus rien au viewport visuel : les règles du dock collé au clavier (`html.kbd`, A192-A197,
C15) ne s'appliquent plus sous `html.tabnav` — elles restent pour le téléphone couché, qui n'a pas la barre d'onglets.
La bascule « champ ↔ barre d'onglets » est purgée (`_tbSrch`, `tbSearchMaybeClose`, A517/A544) : la barre d'onglets
reste pendant une recherche et ne s'efface que le temps de la frappe (`html.q-foc`), pour ne pas monter sur le
clavier. La hauteur de 62 px du champ (A538) n'a plus d'objet : 44 px. Pas de champ sur une bibliothèque vide ni en
sélection — sauf requête en cours, qu'il faut pouvoir effacer (A708).

**Non vérifié sur un appareil.** Le harnais ne pilote pas le clavier d'iOS : la tenue du champ au focus (pas de
panoramique, le champ est en haut de page) est à éprouver sur iPhone avant publication.

**Formes écartées.** Le champ-leurre qui ouvre le dock du bas (A524, refusé par l'auteur) ; le dock fixé en haut de
l'écran pendant la saisie (il recouvrait la rangée collée du titre).

## A990 — « Moi » : cinq rangées, une ligne chacune, sans intertitre (amende A880, A883, A886, A937)

**Décision (planche 8).** La racine de « Moi » : **le compte** (« Se connecter · facultatif », ou le compte
connecté), puis **Affichage et alarmes** (« auto · 100 % »), **Veille et IA** (« éteintes », « veille active », « IA
active », « actives »), **Données** (« 2 aides »), puis **Prendre en main**. 12 rangées → 5, 4 intertitres → 0, plus
de sous-ligne : la valeur est à droite (`.me-v`).

- **Affichage et alarmes** : les pages « Affichage » et « Alarmes » fondues (`ME_SECS.aff`) ; « Alarmes » suit sous
  son intertitre (`.me-al`). Une page pour un bouton disparaît.
- **Données** (`ME_SECS.dev`) : ce que l'appareil garde, « Exporter mes données » (avec ou sans compte — le bouton
  « Exporter » quitte la carte du compte), « Un problème ? », et le journal des sessions (étiquettes ; avec un compte,
  la synchronisation de l'historique) — la page « Journal : étiquettes et synchro » d'A937 est fondue ici.
- **Avec un compte — le choix, au plus simple** : ses rangées restent EN TÊTE, dans la carte du compte, une ligne
  chacune : l'adresse et l'état de synchro (la seule rangée à deux lignes : c'est l'identité), « Connecter un
  appareil » (qui ouvre toujours le viseur en un toucher, A883), « Connexions temporaires » (« n en cours » ; les
  fins de garde se lisent dans la page), « Bibliothèques » (invitations, ou « Perso et n partagées »), puis la porte
  d'Administration (inchangée, `#meAdmSlot`). Les ranger sous la page du compte aurait mis le viseur à trois touchers.
- La fenêtre « Moi » ouverte depuis une aide (`#authBody`) garde la page longue, dans le nouvel ordre.

**Non fait, et dit.** Le double réglage de pause de « Veille et IA » (A945 : le segmenté à trois états et « Tout
mettre en pause ») est relevé par la planche dans ses mesures, mais son « après » ne dessine pas cette fenêtre : elle
est laissée telle quelle (« Tout mettre en pause » arrête aussi la tâche du serveur, A897).

## A991 — « Mes collections » vont aux Bibliothèques (amende A475, A880)

**Décision.** La zone « Mes collections » de Moi est purgée (`acctCollsHtml`, `#acctColls`). Au bureau, la colonne
les liste déjà : son « Gérer » ouvre le menu des collections. Au téléphone, la racine du catalogue (et la liste d'une
bibliothèque unique) porte une rangée **« Mes collections · n »** (`ctgRacineGestion`, `[data-collmgr]`). Les deux
ouvrent `openCollsMenu` : la liste des collections (toucher ouvre la collection sur l'accueil) et « ＋ Nouvelle
collection… ». L'Accès direct n'y est plus compté comme une collection (relevé : « 1 collection » sur une
installation neuve, page qui n'en listait aucune).

## A992 — « Liens et raccourcis » disparaît comme page (amende A586)

**Décision.** La zone de Moi est purgée (`acctLinksHtml`, `#acctLinks`). Les cinq adresses d'application (Accès
direct, Chercher une aide, Créer une aide, Bibliothèques, Sessions) sont dans « Prendre en main », sous le glossaire
(`appLinksHtml`, `#guideLinks`) : toucher une rangée donne le lien, comme avant, avec la même note sur l'app
Raccourcis et la limite d'iOS. Le lien d'une aide reste dans son menu. Les liens d'une bibliothèque ou d'une
collection (`#bibliotheque=`, `#collection=`) restent LUS (`deepLinkFromHash`), mais n'ont plus de rangée qui les
donne — dit ici pour qu'on ne les croie pas purgés.

## A993 — La version s'écrit une fois, au pied de « Moi » (amende A373)

**Décision.** « v6.x » s'écrit sous la racine de « Moi » (`.me-ver`), à toutes les largeurs. Elle quitte le pied du
téléphone (`.foot-min`, `#footVer` : purgés — il s'affichait sous l'Accueil, les Bibliothèques, les Sessions et chaque
page de « Moi »), la rangée « Tout est prêt » de la colonne (`.foot-v`) et le cachet `#count`. Le compte rendu
imprimé et les messages de mise à jour gardent le numéro.

## Partie E — l'éditeur d'aide en sommaire puis section, le protocole qui dit son état une fois, les versions qui disent d'où elles viennent (A997-A1005)

> Fragment normatif du lot v6.5 (planches 6, 16 et 17, variante A). Les numéros A sont des adresses : ne jamais
> renuméroter. Plage attribuée : A997-A1006 ; **A1006 n'est pas attribué**.

**Origine.** La revue d'usage de la v6.4.0, planches 6 (« L'éditeur d'aide »), 16 (« Le protocole ») et 17 (« Versions »).
Mesuré sur l'ACR d'exemple au téléphone (390 × 844) : l'éditeur faisait 5,6 écrans de haut pour 136 commandes, le
bouton flottant « Ajouter » recouvrait de 1 à 4 commandes à 9 positions de défilement sur 10, et le sommaire de
8 pastilles n'en montrait que 3 entières. Sur un protocole en brouillon, « Brouillon » se lisait trois fois (pastille
d'en-tête, pastille sous le titre, bandeau).

## A997 — Au téléphone, l'éditeur d'aide s'ouvre sur un sommaire d'un écran ; une rangée ouvre sa section seule

**Amende A912** (la page longue et son sommaire collant ne valent plus qu'à partir de 1000 px) ; **amende A465**
(le repli de l'Identité n'existe plus sous 1000 px) ; prolonge A938 (la rangée résumée des minuteurs) et A521 (un
bloc s'ouvre sur sa page).

**Décision.**
- Sous 1000 px (`edSomOn()` : `state.view==='edit'` et pas `mqReadWide`), l'éditeur d'aide s'ouvre sur un
  **sommaire** : une rangée résumée par section, dans l'ordre de la lecture — **Identité** (code · catégorie),
  **Quand l'utiliser** (« 3 critères · 2 diagnostics »), **Ne pas oublier** (le compte), **Parcours** (une rangée par
  bloc, numérotée, puis « ＋ Ajouter un bloc »), **À tout moment** (« 1 complication · 1 revue »), **Minuteurs et
  compteurs** (« 2 · 2 »), **Repères, références, contexte** (« 2 · 1 » : repères · références), puis la rangée
  teintée des **remarques** (« 1 remarque » et sa première cible) quand la relecture en a.
- Toucher une rangée ouvre **la section seule** ; « ‹ » (et le retour système, un niveau de `_H_LAYERS`) ramène au
  sommaire, à sa position de défilement ; un second « ‹ » quitte l'éditeur. Une rangée de bloc ouvre la page du bloc
  (A521, inchangé).
- **Ce n'est pas une réécriture, c'est une navigation.** Le DOM reste celui de l'éditeur entier (les rendus de
  section existants) : `edSomTag` pose une zone (`data-edz`) sur chaque enfant direct de `main`, et trois classes sur
  `<body>` — `ed-nav`, `ed-som`, `ed-sec` — masquent le reste, exactement comme `ed-ov` / `ed-focus` depuis A521.
  Conséquence voulue : **aucune saisie ne se perd en changeant de section** (le brouillon, le focus et
  `edRedoKeepFocus` ne voient aucun re-rendu ; changer de section ne rend rien).
- Les résumés sont calculés par une fonction pure, `edSomResume(f)` (testée), et **repeints sur place** au retour au
  sommaire (`edSomPaint`) : ils suivent ce qui vient d'être écrit.
- **Disparaissent sous 1000 px** : les pastilles collantes `.ed-secs` (le sommaire est l'écran), la porte flottante
  « Ajouter » (A998), « Modifier ⌄ » de l'Identité (l'Identité est une section, toujours dépliée), et le compte de
  relecture de l'en-tête tant qu'on est au sommaire (la rangée des remarques le dit déjà).
- Les blocs qu'une complication ouvre et qu'aucune suite du parcours n'atteint (`edHorsParcours`, même calcul que la
  lecture) se rangent dans « À tout moment », avec leur complication, pas dans le Parcours.
- Une aide neuve et sans titre s'ouvre directement sur « Identité » (il faut la nommer d'abord, A465).
- Pendant un déplacement (prendre / poser), la zone du parcours entière se montre : on pose ailleurs.
- « Réordonner » (A808) reste sur le sommaire. Il tient la rangée posée sous le doigt en défilant : le sommaire tenant
  dans un écran, le tri donne de la course à la page (`min-height` d'un écran et demi pendant le tri seulement ;
  mesuré sans : la rangée posée finissait 96 px plus bas que le doigt).
- **Le bureau (≥ 1000 px) garde la page longue à côté de sa structure**, ses pastilles et sa porte : rien n'y change.
- Mesuré après (ACR d'exemple, 390 × 844) : 1,3 écran à l'ouverture, les rangées tenant toutes dans le premier ;
  16 commandes au lieu de 126 à 136. Le schéma (« aperçu automatique ») reste sous les rangées, replié.

**Coût, assumé par la planche.** Un toucher de plus pour corriger une étape (ouvrir son bloc).

**Formes écartées.**
- **Variante B, « modifier en lisant »** (l'écran de lecture passe en mode « Modification », un crayon par carte,
  « Essayer » disparaît) : écartée par l'auteur sur planche — elle revient sur l'existence d'un éditeur séparé.
- Un rendu par section (re-rendre `main` à chaque rangée) : écarté, il aurait perdu le focus et obligé à réécrire
  les écouteurs ; le masquage par classes ne coûte rien et garde la saisie.
- Compter les surveillances avec les repères dans « Repères, références, contexte » (« 5 · 1 » sur l'ACR) : écarté,
  la planche dit « 2 · 1 » ; les surveillances sont dites au nom accessible de la rangée.
- ⚠ Piège payé : la `<nav>` du sommaire s'est d'abord appelée `ed-som`, comme la classe d'état de `<body>` — la règle
  `.ed-som{display:flex}` s'appliquait alors à `<body>` et la page faisait 648 px de large sur un écran de 390. La
  `<nav>` s'appelle `eso-nav` ; la rangée `.eso-row` est une GRILLE à piste `minmax(0,1fr)` (en flex, le résumé ellipsé
  comptait dans la largeur minimale de la page).

## A998 — Chaque section porte son « ＋ Ajouter » ; la porte flottante quitte le téléphone

**Amende A441 et A446** (la porte « Ajouter » unique, collante, ne vaut plus qu'à partir de 1000 px).

**Décision.**
- Sous 1000 px, la porte flottante `#edAddOpen` n'est plus affichée. Chaque section se termine par son
  « ＋ Ajouter » (`edSecAddHtml`, table `ED_SEC_ADD`) : le Parcours ajoute un bloc ou une décision ; « Quand
  l'utiliser » un diagnostic différentiel ; « À tout moment » une complication ou une revue ; « Minuteurs et
  compteurs » un minuteur, un chronomètre ou un compteur ; « Repères, références, contexte » une surveillance, un
  repère, une image, un document ou une référence.
- Un seul type : il s'ajoute d'un toucher. Plusieurs : **la même feuille « Ajouter »**, réduite aux types de la
  section (`edAddOpen(f,seuls)`, `edPaletteHtml(seuls)`) — pas une seconde palette.
- Les listes gardent leur propre invitation (« ＋ Ajouter un critère », A807).
- **Défaut corrigé en passant** : « Ajouter › Bloc d'étapes » ouvrait le DERNIER `.blk` du document, qui peut être une
  revue « à tout moment » ; la cible est désormais `.ed-pec .blk` (`CIBLE` dans `edAdd`). Le titre tapé juste après
  l'ajout allait dans la revue.

- **Second défaut corrigé** : une ligne de liste ajoutée prend le focus AVANT le calcul de sa position (`edListVoir`).
  Au focus, la ligne déplie son détail (A807 : 142 px mesurés sur un repère) ; calculée avant, la position était juste
  puis l'ancrage de défilement du navigateur la décalait d'autant — dans une section ouverte seule, le titre de la
  liste sortait de l'écran (−73 px mesurés).

**Forme écartée.** Garder la porte flottante au téléphone, plus petite : c'est elle qui recouvrait les commandes.

## A999 — « n remarque(s) », plus « Relecture · n »

**Amende A933** (le compte reste neutre, sans △ ; seuls ses mots changent).

**Décision.** Le compte de l'en-tête de l'éditeur d'aide se lit « 1 remarque », « 12 remarques » ; son nom
accessible « n remarque(s) de relecture » commence par le texte vu (WCAG 2.5.3). Le volet de relecture titre de même
« n remarque(s) ». La mesure d'A933 tient (`hdrRevFit` : le mot cède à l'icône quand la rangée ne tient pas) ; elle
est rejouée quand on entre dans une section, où le compte réapparaît.

## A1000 — Un protocole dit son état une fois, sous le titre, avec sa conséquence

**Amende A460** (le brouillon par défaut reste ; ce sont ses trois redites qui partent).

**Décision.** En lecture d'un protocole, l'état non validé se dit **une seule fois**, sous le titre, en texte gris
(A933) : « ○ Brouillon · pas encore validé pour l'usage clinique », ou « △ À relire · signalé à relire avant
validation » (`protoEtatHtml`, pure, testée). Le bandeau et la pastille d'en-tête sont retirés de la lecture ; la
pastille d'état sous le titre ne reste que pour un protocole validé. L'éditeur de protocole garde sa pastille
d'état (c'est là qu'on le change).

**Forme écartée.** Garder le bandeau « pour être sûr » : trois redites ne rendaient pas l'état plus lisible, elles
repoussaient le texte d'un tiers d'écran.

## A1001 — « Modifier » dans l'en-tête d'un protocole

**Décision.** Qui peut modifier un protocole (`canEditFiche`) trouve « Modifier » dans l'en-tête de sa lecture
(`#hdrEdit`, peint par `applyViewChrome`) — hors aperçu d'essai. La rangée « Modifier » quitte alors le menu ⋯ ; pour
un lecteur, le menu garde la rangée inerte « Modifier · lecture seule », qui dit pourquoi.

**Portée.** Les protocoles seulement : le menu ⋯ d'une AIDE appartient à une autre planche du lot.

## A1002 — Le thème quitte l'en-tête d'un protocole : `#hdrTheme` est purgé

**Amende A519** (qui laissait un raccourci de thème dans l'en-tête d'un protocole).

**Décision.** Le bouton `#hdrTheme` n'existait plus que sur un protocole. Il est purgé (règle 14 : le bouton, ses
règles `.hdr-theme`, sa peinture dans `applyTheme`, son écouteur, les commentaires). Le thème se change, comme sur
une aide, par la rangée « Thème : … » du menu ⋯ (`themeMenuRow`), et dans Moi › Affichage.

## A1003 — « Document (PDF) » ouvre le sélecteur de fichier tant qu'il n'y a aucun PDF à proposer

**Précise A845-A846** (inchangées dès qu'un PDF existe).

**Décision.** `attAddMenu` : si `pdfCatalog(entity)` est vide — aucun PDF dans l'élément ni dans les espaces
lisibles —, « Ajouter › Document (PDF) » ouvre directement le sélecteur de fichier, sans le menu intermédiaire dont
la seule ligne était « Joindre un PDF… ». Vaut pour les deux éditeurs. Dès qu'un PDF existe, le choix d'A845-A846
revient, intact.

## A1004 — « Versions précédentes » : chaque ligne dit d'où elle vient

**Amende A661** (la fenêtre des versions) ; le libellé « Ma version écrasée » du menu d'un protocole et de l'éditeur
d'aide devient « Versions ».

**Décision.**
- **Un titre**, « Versions précédentes », partagée ou non : « Récupérer ma version écrasée » a vécu.
- Chaque ligne porte sa date (« 3 déc. · 21:41 », l'année seulement quand elle diffère) et, dessous, **son
  origine** : « avant modification », « remplacée par un autre appareil » (dans une bibliothèque : « remplacée par un
  coéquipier ou un autre appareil »), « avant restauration ».
- L'origine est **écrite avec la version** : le champ `src` de l'enregistrement du store `backups` (`'edit'`,
  `'sync'`, `'rest'`). Ce n'est pas un champ du modèle d'une aide : rien à migrer, rien ne voyage. Une version
  d'avant ce lot n'a pas de `src` : sa ligne ne dit que sa date — on n'invente pas une origine.
- La phrase du bas dit **les deux cas** : « Une version est gardée avant chaque séance de modification, et quand un
  autre appareil remplace la vôtre. Elles restent sur cet appareil. » ; dans une bibliothèque, elle ajoute que ce
  n'est pas l'historique partagé de l'équipe.
- Fonctions pures, testées : `versOrigine`, `versDate`, `versNoteTxt`.

**Hors portée.** Le menu ⋯ de la LECTURE d'une aide garde son libellé (« Ma version écrasée » pour une aide de
bibliothèque) : ce menu appartient à une autre planche du lot — à aligner à la fusion.

## A1005 — Le point de version est retenu à l'ouverture, écrit à la première modification ; le protocole a le même
> **Amendée par A1626** (v6.88) : on sort d'un éditeur par une croix, qui demande, ou par « Enregistrer ».


**Amende A660** (le point de version posé à l'ouverture de l'éditeur d'aide) et A661.

**Décision.**
- Ouvrir l'éditeur **retient** l'état d'avant (`versRetenir`) sans rien écrire. Le point est écrit par `versPoser`,
  dans `edCommit`, au **premier enregistrement qui change quelque chose** (le brouillon diffère de `draftBase`), avec
  `src:'edit'`. Ouvrir puis repartir sans rien changer ne laisse donc plus une version identique à l'actuelle.
- Un point par séance ; et pas de doublon si la dernière version gardée est déjà identique (`versSig`, qui ignore
  `dirty`).
- **Le protocole reçoit le même point** à l'ouverture de son éditeur (`openProtocolEdit`), sous la clé
  `versKey(id,'p')` : il n'avait jusque-là que les versions remplacées par la synchro.

**Forme écartée.** Écrire à l'ouverture puis supprimer à la sortie si rien n'a changé : deux écritures et une
suppression pour le cas le plus fréquent, et une fenêtre où la version inutile existe (fermeture brutale).

## Partie F — importer plusieurs fichiers, le catalogue d'une seule bibliothèque (A1007-A1012)

> Fichier normatif (fragment du lot v6.5, à réunir par l'intégrateur). Les numéros A sont des adresses : ne jamais
> renuméroter. Plage attribuée à ce fragment : A1007 à A1014 — **A1013 et A1014 ne sont pas attribués**.

**Origine.** Audit d'interface de la v6.4.0 (23 planches, validées en bloc par l'auteur le 03/12/2026), planches
**15 — « Importer plusieurs fichiers »** et **11 — « Bibliothèques, avec une seule bibliothèque »**. Chaque « avant »
est une mesure de l'audit ; les « après » ont été construits puis confrontés au dessin (téléphone 390 × 844, bureau
1280 × 800).

## A1007 — Plusieurs fichiers choisis d'un geste ouvrent UN seul atelier d'import (renverse A225)

**Le constat (planche 15, mesuré).** Trois fichiers choisis ensemble = trois ateliers l'un après l'autre (« fichier
1/3 », « 2/3 », « 3/3 ») et trois fois « Importer cet élément ». Chaque atelier montrait neuf commandes pour une seule
rangée, dont « Tout cocher », « 1 / 1 coché » et « Tout décocher ».

**Ce qui est renversé.** A225 (lot v5.16) : « l'import de données accepte plusieurs fichiers, en FILE, jamais en
parallèle ». Son argument — la destination, la fusion et les doublons se règlent PAR import — ne tient plus depuis que
l'atelier porte une destination PAR RANGÉE (A159-A169, A753) : elle se règle dans une seule liste.

**Décision.**
- `readImportFiles(files)` est la porte des deux gestes (dialogue « Créer », dépôt sur la bibliothèque). Un seul
  fichier : `readImportFile`, le chemin d'avant, au mot près. Plusieurs : tous les fichiers sont **lus d'abord**
  (`_importParse` : rien n'est écrit, rien n'est demandé), puis **un** atelier, puis **une** écriture (`_importLots`).
- `_importRead` est scindée en `_importParse(buf, ia)` — qui rend un **lot** `{imp, zipAtts, zipVids, notion,
  sameSpace, avis}` ou `{err}` — et `_importLots(lots, lbl, multi)`. Chaque élément garde **son lot** tout au long du
  parcours (`srcF`/`srcP`, puis `F.lot`/`P.lot`, filtrés dans le même passage que la destination — même raison
  qu'A159) : c'est le lot qui dit si les identifiants sont conservés (même espace, A709), comment le fichier nomme ses
  catégories (`L.cats`, table `catMap` indexée par bibliothèque, FICHIER et id source), et d'où viennent les documents
  PDF (`L.zipAtts`, `L.remap` — A669 par fichier) et les vidéos (`L.zipVids`).
- Toute donnée entrante passe toujours par `migrate()` / `migrateProtocol()` / `sanitizeCats()` (règle 5) : les points
  d'entrée n'ont pas bougé, seul leur appelant est partagé.
- **L'atelier** : titre « Importer · n fichiers » ; une rangée par élément, **le fichier d'origine en petit** en fin
  de sous-ligne (`.imp-src`) ; destination et catégorie par rangée, inchangées ; **un** bouton « Importer n éléments »
  (« Importer cet élément » pour un seul ; l'article de « Importer les n éléments » est retiré, comme sur le dessin).
- **« Tout cocher » et le compte n'apparaissent qu'à partir de deux rangées** : à une seule, la case maîtresse, « 1 / 1
  coché » et le bandeau « Ranger … dans » (qui redisait les deux pastilles de la rangée) sont retirés (`#impModal.imp-une`).
  Dans un groupe (« Aides », « Protocoles »), le compte « · k sur n » et le lien « Tout cocher / décocher » n'existent
  de même qu'à partir de deux rangées dans le groupe : l'en-tête d'un groupe d'une rangée dit « Aide » ou « Protocole ».
- **Ce qui n'a pas pu être lu se dit DANS l'atelier** (« Non lu : « x.json » (illisible) »), pas dans une notification
  que l'atelier recouvre ; un fichier illisible n'arrête pas les autres. Si aucun fichier n'est lisible, une seule
  notification les nomme tous. Les avis d'un export Notion (images introuvables, texte tronqué…) sont réunis en une
  notification, chaque avis précédé du nom de son fichier.

**Les cas que la file protégeait — ce qu'ils deviennent.**

| Cas | Dans la liste unique |
|---|---|
| Doublon d'un élément déjà présent (A130, A709) | Inchangé, mais décidé **par élément selon son fichier** : « ⟳ déjà présent » ne paraît que pour un fichier de ce même espace ; la question « Doublons » compte les éléments de tous les fichiers (`heurts`) ; « Remplacer » ne s'applique jamais à un élément venu d'un autre espace, même si son identifiant coïncide. |
| Le même élément dans deux fichiers (deux exports de la même bibliothèque) | A1008. |
| « Remplacer une bibliothèque » | **Gardé pour le fichier SEUL** : à plusieurs fichiers, on ajoute toujours (fusion), et l'atelier le dit dès qu'un des fichiers porte plus d'un élément (« pour remplacer une bibliothèque, importez son export seul »). « Remplacer le contenu d'une bibliothèque par ce que j'ai coché dans trois fichiers » n'est le geste de personne ; la file ne le proposait d'ailleurs jamais pour des fichiers d'un élément. C'est le seul cas renvoyé au fichier unique. |
| Archive .zip « avec documents », vidéos | Par lot : chaque élément retrouve les binaires de SON archive ; un document cité par plusieurs éléments du même fichier entre une fois (A669). |
| Images au-delà de 10 Mo (A759) | Par rangée, inchangé (`_impImgz` est indexé par rangée). |
| Notion (.md, .html, .zip) | Par lot ; « Dans : nouveau protocole / verser » reste par rangée (A611). |
| Fichier d'IA sans état (A660) | Inchangé : le drapeau est lu une fois à l'entrée et vaut pour les fichiers du geste. |
| Ouvrir l'élément importé (méthode IA) | Le dernier élément écrit, comme avant. |

**Formes écartées.** Aucune variante dessinée sur la planche. Écartées en construisant : un atelier par NATURE de
fichier (exports d'un côté, pages Notion de l'autre — deux « Importer » pour un geste) ; garder la file dès qu'un des
fichiers est une archive (la liste par lot suffit) ; proposer « Remplacer » sur l'union de plusieurs fichiers.

**Témoins.** `tests.html` (groupe A1008) ; `audit-doctrine`, section « A1007-A1008 » (trois fichiers par le vrai
`readImportFiles` : un atelier, le titre, le fichier d'origine sur chaque rangée, un seul « Importer 3 éléments »,
catégories de deux fichiers réconciliées ; un fichier seul : ni case maîtresse ni compte ; deux exports du même espace ;
un fichier illisible nommé) ; la section A753 suit (« Protocole » sans compte à une rangée), la section A638 aussi
(deux fichiers, puisque le bandeau ne paraît plus à une rangée).

**Trouvé en faisant suivre A638, et corrigé.** Le déroulant « Dans » est posé et borné sur sa hauteur « Nouveau » ; la
liste ne naît qu'au toucher de « Verser ». Dans une fenêtre basse (1280 × 600), sa tête COLLANTE — titre, deux cartes,
champ de recherche — occupait alors toute la hauteur bornée : la liste défilait dessous et aucune rangée ne pouvait se
voir. Le défaut dormait (l'ancienne hauteur de l'atelier faisait ouvrir le déroulant au-dessus, où il tenait de 5 px) ;
la nouvelle géométrie l'a montré. Quand la tête ne laisse pas la place d'une rangée, elle cesse de coller
(`.popmenu.tete-libre`) et la première rangée est amenée — le reste des déroulants n'est pas touché.

## A1008 — Le même élément dans deux fichiers choisis ensemble : les deux rangées se nomment, la plus récente seule part cochée

**Le constat.** La planche le dit elle-même : « ce que je n'ai pas vérifié : le cas des doublons et celui de deux
exports de bibliothèques entières, que la file protège aujourd'hui ». Dans la file, le second export rencontrait le
premier « déjà présent ». Dans une seule liste, les deux versions d'un même élément sont là ensemble, et rien ne les
reliait.

**Décision.** `impJumeaux(rows)` (pure, exportée au test) : pour deux rangées de même nature et de même identifiant
venues de **deux fichiers de ce même espace**, chacune nomme l'autre fichier — « ⟳ aussi dans « export-mardi.json » ·
plus ancien ici » (`.imp-twin`) — et **une seule part cochée : la plus récente** (`updatedAt` lu avant `migrate`, comme
A131 ; à horodatage égal ou absent, la première, et la rangée ne prétend alors rien sur l'âge). Cocher les deux reste
possible : la question « Doublons » (A130) les compte alors et décide — « Remplacer les existants » (la dernière
écrite l'emporte) ou « Garder les deux ».

Ne vaut pas pour des fichiers venus d'un autre espace (leurs identifiants sont régénérés : rien ne s'écrase, deux
copies entrent, et les deux rangées se voient avec leur fichier), ni pour deux fois le même identifiant dans UN
fichier (comportement d'avant).

**Formes écartées.** Décocher sans le dire ; refuser d'importer deux exports ensemble ; trancher en silence à
l'écriture.

## A1009 — Catalogue au bureau, une seule bibliothèque : la colonne des bibliothèques disparaît (amende A935, A730, A602)

**Le constat (planche 11, mesuré).** Au bureau, trois colonnes pour deux aides ; « Perso » écrit trois fois (colonne
« Votre bibliothèque », titre de la colonne des catégories, titre de la liste) ; 24 commandes à l'écran.

**Décision.** En volets (`renderCatalogueVolets`), quand il n'y a qu'une bibliothèque :
- le volet 1 n'est plus rendu ; il reste **deux volets** (`.ctg-volets.une`, 240 px + la liste), à toute largeur de la
  colonne gauche — sous 1200 px effectifs les catégories n'ont plus de bibliothèque sous laquelle se déplier, le volet
  reste (`html.zw1200 .ctg-volets.une .ctg-v2`) ;
- le volet des catégories est titré du nom de la bibliothèque, **écrit là, une fois**, puis « vous seul · 2 »
  (`.ctg-v2s`) ; sa carte porte « Tout · n » en tête (la seule façon de revenir d'une catégorie maintenant que la
  rangée de la bibliothèque n'existe plus), les catégories, puis **« Gérer… »** (`ctgGererRow`) ;
- « Gérer… » ouvre ce qu'il y a à gérer : les catégories (toujours le cas de « Perso »), ou la bibliothèque ; les deux
  (bibliothèque partagée dont on est administrateur) : un déroulant sous la rangée (`data-ctgger`). Mêmes portes, aux
  mêmes personnes qu'A730 ; le nom accessible dit ce qui s'ouvre ;
- « Partager avec une équipe… » (`ctgRacineGestion`) suit la carte, puisque le volet qui la portait a disparu ;
- la liste n'a **plus de titre visible** (un `h2` reste dans le plan du document) : ses filtres et « Sélectionner »
  tiennent la rangée de tête (`.ctg-th1`). Dans une catégorie, le titre est le nom de la catégorie et la sous-ligne ne
  redit plus la bibliothèque.

Dès qu'une deuxième bibliothèque arrive, les trois volets reviennent — rien n'est retenu. Le téléphone n'est pas
touché par cette décision (sa liste était déjà celle d'A935).

**Amende** A935 (qui gardait la colonne en la réduisant à une rangée), A730 (les portes de gestion sous les catégories :
elles y restent, en une rangée « Gérer… » dans la carte), A602 (trois volets ≥ 1200 px).

**Les catégories vides.** Le troisième point de la planche (« les catégories vides ne sont pas listées tant qu'on ne
les utilise pas ; elles restent proposées à la création ») était **déjà tenu** dans le catalogue (`ctgCatRows` ne rend
qu'une catégorie qui a des éléments, ou la courante — A606) et dans le filtre « Catégorie » (construit sur les éléments
visibles) ; elles restent proposées à la création, à l'import et dans « Gérer les catégories » (la capture « 8
catégories, 6 vides » de la planche est cette fenêtre de gestion, hors de ce fragment). Vérifié, rien à changer.

**Écart avec le dessin, voulu.** Les rangées de catégorie gardent « n à relire » sous le nom (A933) et « Tout » porte
l'icône de liste (alignement avec les pastilles) ; le dessin, schématique, ne les montre pas.

**Témoins.** `audit-doctrine` : sections A935 et A489 mises à jour (deux volets, « Perso » une fois en tête de la
colonne des catégories, « Tout » en tête de la carte, plus de filtre « Catégorie » en volets), section « A1009-A1011 ».

## A1010 — En volets avec une seule bibliothèque, le filtre « Catégorie » disparaît : la colonne le fait

**Le constat (mesuré).** Au bureau, la colonne des catégories et le filtre « Catégorie ⌄ » étaient visibles ensemble.

**Décision.** `ctgFiltresHtml(sansLib, sansCat)` : en volets et avec une seule bibliothèque, la pastille « Catégorie »
n'est pas rendue ; `state.ctf.cat` y est vidé (une valeur posée au téléphone ne filtre pas en silence une fois l'écran
élargi). Au téléphone, où il n'y a pas de colonne, le filtre reste. Avec plusieurs bibliothèques, « Tout » garde son
filtre « Catégorie » : il porte sur toutes les bibliothèques à la fois, ce que la colonne (les catégories d'UNE
bibliothèque) ne fait pas.

## A1011 — « À relire » et « Avec des tâches » quittent « Type » : deux états cochables (amende A601, A613)

**Le constat (mesuré).** Le filtre « Type » proposait Tout, Aides, Protocoles, À relire, Avec des tâches : deux natures
(un type, un état) dans une liste à choix unique — on ne pouvait pas demander « les protocoles à relire ».

**Décision.**
- `CTG_TYPES` ne porte plus que les types : « Aides et protocoles », « Aides », « Protocoles ». La pastille **dit ce
  qu'elle montre** (« Aides et protocoles ⌄ » au lieu de « Type ⌄ », comme sur le dessin) ; elle ne prend le bleu que
  lorsqu'elle restreint.
- `CTG_ETATS` : « À relire » et « Avec des tâches » sont des **pastilles cochables** (`.ctg-e`, `aria-pressed`,
  `state.ctf.rev` / `.todo`), cumulables entre elles et avec le type. Cochée : une coche et le bleu d'action (jamais la
  couleur seule, règle 8) ; chacune porte son compte. Une pastille d'état **ne paraît que si elle a des éléments** dans
  ce qu'on regarde, ou si elle est cochée (on doit pouvoir la décocher).
- « Tout effacer » les décoche ; un état coché vaut contexte de recherche comme avant (`srchCtx`, clé `e:`).
- Vaut partout où ces filtres existent : « Tout » (plusieurs bibliothèques), la liste de la bibliothèque unique,
  téléphone et bureau.

**Écart avec le dessin, dit.** Le dessin ne montre que deux pastilles (« Aides et protocoles ⌄ », « A → Z ⌄ ») ; le
texte de la planche demande des « états cochables » sans les dessiner. Sur une installation neuve, les deux aides
d'exemple sont « à relire » : la pastille « À relire 2 » paraît donc à côté du tri. « Avec des tâches » ne paraît
qu'à la première tâche.

**Formes écartées.** Les états comme cases DANS le menu du type (un menu à choix unique et à cases mêlés ; deux
touchers pour cocher) ; une troisième pastille « État ⌄ » ouvrant un menu de deux cases ; des pastilles d'état toujours
présentes (« Avec des tâches 0 » sur chaque écran).

## A1012 — La porte du dialogue « Créer » dit ce qu'elle accepte : « Importer un fichier »

**Le constat (mesuré).** La porte s'appelait « Importer un fichier (.json ou .zip) » ; l'écran suivant accepte
« .json · .zip · .md · .html (Notion) », et un `.md` s'importe bien.

**Décision.** La porte s'appelle « Importer un fichier ». La liste des formats vit à UN endroit, la zone de dépôt de
l'écran suivant (`UP_KINDS.data`, la même table que la signature vérifiée) ; la note de cet écran dit aussi les pages
Markdown et les exports Notion, et que plusieurs fichiers s'ouvrent dans une seule liste. `README.md` suit. La note
finale de l'écran des méthodes du dialogue « Créer » n'est pas touchée (autre fragment du lot).

## Partie G — ce qui attend sur l'accueil, « Gérer la bibliothèque », Administration › Règles, l'aide partagée

Planches 19, 20, 21 et 22 (hors menu ⋯) de l'audit d'interface. Décisions A1015 à A1024.
Rien ne change dans le schéma du serveur, ni dans ce qui sort de l'appareil (registre RGPD inchangé).

## A1015 — Une invitation, une demande de bibliothèque : une carte en tête d'accueil

**Amende A908** (« plus aucun bandeau sur l'accueil ») **et A686** (« Mes invitations, dans Moi ») ; **amende A685**
(le message « à voir dans Moi »).

**Ce qui était mesuré.** À la connexion, un message de 8 s (« Vous êtes invité à rejoindre … — à voir dans Moi »),
affiché seulement quand le nombre d'invitations augmentait, et qui recouvrait « ＋ Créer » au téléphone. Ensuite,
plus rien : l'accueil écrivait « Votre bibliothèque est vide » (110 mots), et le seul signe était « 1 invitation »
dans la rangée « Bibliothèques » de Moi. Même chose pour l'administrateur et une demande de bibliothèque
(« 1 à traiter » dans la rangée « Administration » de Moi). Accepter : 3 touchers.

**Décision.**
- Une invitation est une **carte en tête d'accueil** : le nom de la bibliothèque, « invitation de ‹ce qui précède
  l'arobase› · ‹rôle› », et deux boutons de même largeur, « Refuser » · « Rejoindre » (44 px). Elle reste tant qu'on
  n'a pas répondu. Accepter : 1 toucher. « Refuser » garde sa confirmation (A685).
- Pour l'administrateur de l'instance, une demande de bibliothèque en attente a la **même carte** : « ‹nom› »,
  « demande de bibliothèque · par ‹qui› · n invités · ‹rôle› », « Refuser » · « Créer ». Les deux gestes sont ceux
  d'Administration › À traiter (`decide_library_request`) ; « Refuser » se confirme ici (sur l'accueil, un toucher
  de travers est plus probable que dans Administration). Au-delà de deux demandes, une rangée « n autres demandes de
  bibliothèque · Administration › » y mène.
- Quand une carte attend, l'écran vide se réduit à **une phrase** : « Rien d'autre ici pour l'instant. Rejoignez la
  bibliothèque, ou créez votre première aide. »
- Le message de 8 s est **retiré** : la carte le remplace.
- **Jamais pendant une session** (règle 11) : la carte ne se pose pas tant qu'une session est vive sur l'appareil.
  Ni en sélection, ni sous un filtre ou une recherche, ni sur un appareil connecté temporairement (on n'y répond pas
  à une invitation, A685 ; pas d'Administration, A643).
- Les rangées de Moi › Bibliothèques (A685) et « À traiter » d'Administration **restent**.

A908 retirait des bandeaux d'information permanents ; cette carte demande une réponse et disparaît avec elle.

**Code.** `attenteHtml()` (UNE fonction) et UN point d'appel dans `renderHomeList` (`topH`) ; `attenteListe`,
`attenteN`, `attenteVideHtml`, `attReqAnswer`, `attenteRepaint`, `attReqsNorm`, `attAvant` ; `myAdmReqs` (lu par
`Sync.loadProfile` : `list_library_requests`, pour l'administrateur seulement) ; un écouteur délégué sur `main`
(`[data-attinv]`, `[data-attreq]`, `[data-attadm]`) ; CSS `.att-sec`, `.att-card`, `.att-t`, `.att-s`, `.att-act`,
`.att-more`, `.att-vide`.

**Formes écartées** (variantes de la planche) : B — une pastille chiffrée sur l'onglet « Moi » et dans la rangée
(toujours 3 touchers) ; C — le message d'aujourd'hui, qui resterait avec un bouton « Voir » (il recouvre toujours le
bas de l'écran).

## A1016 — Administration › Règles : six rangées qui disent l'état en vigueur, chacune ouvre sa page

**Amende A494** (« Administration devient une page à sections ») pour cette seule section ; amende A947 (le texte de
la veille app fermée).

**Ce qui était mesuré.** Téléphone : 5,1 écrans, 725 mots, 39 commandes ; six sujets sans lien sur une page. Une
rangée affichait un chemin de fichier (« supabase/veille-cron.sql »).

**Décision.**
- « Règles » est une liste de **six rangées** : Nouveaux comptes · Création de bibliothèques · Connexion temporaire ·
  IA de l'établissement · Veille app fermée · Quotas. Chacune écrit **l'état en vigueur** en sous-ligne (« approuvés
  dès l'e-mail vérifié », « personnes autorisées · 0 », « modifier : verrou 15 min · 28 h au plus », « aucune clé ·
  niveau Soutenu », « pas installée », « 2 000 aides · 2 000 protocoles ») et ouvre **sa page**. C'est le dessin de
  « Moi » (A880) et de « Veille et IA » (A896).
- Au téléphone (et en vue étroite) : la liste, puis une page — un niveau du retour (`admDepth` = 2), le titre de la
  fenêtre est la règle, le retour dit « Règles ». En vue large (≥ 900 px) : la liste à gauche de la page ouverte
  (« Nouveaux comptes » par défaut), la rangée courante marquée.
- **Aucune règle ne change de valeur ni de comportement** : le contenu de chaque page est celui de l'ancienne
  section, à l'octet près, confirmations sur place comprises (A661, A704). Le titre « Règles de l'instance » devient
  « Règles ».
- Le chemin de fichier **quitte l'écran** : « la tâche n'est pas installée, ou elle s'est arrêtée. Elle est à
  installer par la personne qui gère le serveur. » Le chemin reste dans `docs/deploiement-et-conformite.md`.

**Code.** `ADM_RG`, `_adm.rg`, `admRg(k)`, `admRgCur()`, `admRgPage()`, `admRgEtat(k)` ; `admReglesHtml` découpe son
contenu en pages (`cut`) ; `openAdmin(sec, rg)` ouvre directement une page ; `[data-admrg]` ; CSS `.adm-split.rg`.

**Forme écartée** (variante B) : la page entière gardée, les phrases d'explication repliées derrière un « ? » par
section — moins de mots, toujours une longue page.

## A1017 — Un seul nom : « Gérer la bibliothèque »

Le bouton s'appelait « Gérer la bibliothèque », la fenêtre « Modifier la bibliothèque », et le crayon d'un intertitre
ou la rangée de Moi disaient « Modifier la bibliothèque ». Le titre de la fenêtre **est** celui du bouton, partout
(titre, `aria-label`, infobulle).

## A1018 — Un seul régime dans « Gérer la bibliothèque » : le nom s'enregistre sur place

**Renverse** le gabarit « Nom → Annuler · Enregistrer » de la fenêtre (SPEC gestion § 3) et sa garde « Abandonner les
modifications ? ».

Le nom avait ses boutons « Annuler · Enregistrer », au-dessus de rôles et de retraits qui « s'appliquent
immédiatement » : deux régimes dans la même fenêtre. Désormais **tout s'applique sur place** : le nom s'enregistre en
quittant le champ ou sur Entrée (`libNameSave`), la ligne sous le champ le dit (« Enregistré en quittant le champ. »
puis « ✓ Nom enregistré. »). Un nom vide ne s'enregistre pas : le champ reprend le nom en vigueur et le dit. Fermer la
fenêtre enregistre un nom en cours de saisie — plus aucune confirmation d'abandon.

## A1019 — Les membres d'abord, les invités à part, avec leur compte

« MEMBRES · 3 » comptait deux invités en attente, et plus bas « Vous êtes le seul membre de cette bibliothèque ».
- « **Membres · n** » ne compte que ceux qui ont accepté ; « **Invités · n · en attente de leur réponse** » est un
  groupe à part, suivi de la rangée d'invitation (adresse, rôle, bouton « Inviter » en toutes lettres — le « ＋ »
  pointillé `.btn-add` est purgé).
- La phrase « Vous êtes le seul membre » lit **le même chiffre** que le titre « Membres » ; quand des invités
  attendent, elle le dit (« 2 invités n'ont pas encore répondu »).
- L'ordre : Nom → Membres → Invités / Inviter → IA → note de partage → Quitter → Zone sensible.
- Les messages disent que l'invitation s'accepte « sur son accueil » (A1015), plus « dans Moi ».
- L'adresse e-mail entière reste écrite ici (A1023 l'abrège ailleurs).

## A1020 — Moi › Bibliothèques : « Quitter « ‹nom› »… » est une rangée

**Amende A721 dans sa forme, pas dans son intention.** Pour un lecteur ou un éditeur, la rangée de la bibliothèque
portait un chevron « › » et ouvrait « Quitter « … » ? » : un chevron annonce une page, pas un départ. La rangée de la
bibliothèque redevient une rangée qui informe (nom, rôle, compte), suivie d'une rangée « Quitter « ‹nom› »… »
(registre `danger` des menus), qui ouvre la même confirmation (`libLeaveAsk`).

## A1021 — La phrase sous « L'IA peut lire cette bibliothèque » décrit la position où il est

**Amende A899** (le texte seulement). Allumé, la phrase commençait par « Éteint : aucun élément… ». Désormais, pour
l'administrateur : « Allumé : ses éléments peuvent partir vers l'IA de chaque membre, selon ses propres réglages. » /
« Éteint : aucun élément de cette bibliothèque n'est envoyé à une IA, quel que soit le réglage de ses membres. »
Ce que fermer veut dire reste dit par la confirmation (A899).

## A1022 — Dans le catalogue, le compte d'une bibliothèque emploie les mots de ses rangées

**Amende A933** (le libellé du compte). Une bibliothèque écrivait « 1 à relire » au-dessus de rangées « brouillon »,
« à compléter », « sans date » : aucune n'écrivait « à relire ». Le compte (bibliothèque, catégorie, sous-titre) est
dit **par état, avec les mots de `dirStateHtml`** : « 1 brouillon · 2 à relire · 1 à revérifier » (`ctgRelTxt`). C'est
le même ensemble que le filtre « À relire » (`ctgRelire`), qui ne change pas.

## A1023 — L'en-tête d'un élément partagé : « modifiée par ‹ce qui précède l'arobase› »

L'en-tête écrivait l'adresse entière (« · dernière modification par audit-admin@example.com ») : quatre lignes au
téléphone, dont une commençant par « · » (contraire à A621). Il écrit « modifiée par audit-admin » (« modifié par »
pour un protocole), placé juste après la bibliothèque ; son « · » est l'`::after` de l'élément précédent, jamais en
tête de ligne. L'adresse entière reste au survol (`title`) et dans la fenêtre des membres (A1019).

## A1024 — Le type de tâche « À compléter » s'affiche « À enrichir »

« À compléter » est déjà le mot du statut d'une aide (ses mentions « à compléter », `completionSpots`) : deux choses
sous un mot. Le type de tâche `completer` s'affiche **« À enrichir »**. La clé interne ne change pas : les tâches déjà
stockées et synchronisées gardent leur type — aucune migration, règle 12 non engagée.
Forme écartée : changer le mot du statut de l'aide (c'est l'objet de la planche 10, autre lot).

## Partie H — ce qui sort de l'appareil au premier lancement, et six petits écrans

Planches 1 et 12 de l'audit d'interface de la v6.4.0 (variante A). Plage A1025-A1032.

## A1025 — La veille est éteinte tant qu'on ne l'a pas activée

**Amende A852** (« la veille est un calcul, rien à tenir ») **et A877** (« la veille part du titre quand aucune
source ne cite d'article ») : le calcul et la recherche par le titre restent, mais **rien ne part avant un geste**.

**Constat (mesuré, planche 1).** Installation neuve, sans compte, « Découvrir avec 2 exemples », puis rien : à 7,9 s
l'app appelait `has-sante.fr` et `eutils.ncbi.nlm.nih.gov`, à 8,2 s `api.crossref.org`, et la requête PubMed portait
les mots du titre des aides. La bienvenue écrit pourtant « Sans compte, rien ne quitte cet appareil ». C'était la seule
contradiction de l'app entre ce qu'elle écrit et ce qu'elle fait.

**Décision.**
- Le modèle de la veille (`ac-veille`, `sanitizeVeille`) porte un champ **`on`** (booléen). `veilleOn()` continue de
  dire que la veille EXISTE sur cet appareil (jamais sur un appareil temporaire, A647) ; **`veilleActive()`** dit
  qu'elle a été ACTIVÉE. Tout ce qui envoie une requête ou compte des parutions passe par `veilleActive()` :
  `veilleRun`, `veilleFlux`, `veilleN`, la porte `veilleDoorHtml`.
- **Un seul geste l'active** : « Activer la veille » (`[data-vlact]` → `veilleActiver()`), sur la page qui écrit ce
  qui partira. La première recherche part alors aussitôt.
- **La veille app fermée (A897) et la lecture d'office (A893) suivent** : `vjobTier` vaut 0 et `iaAutoOn` est faux tant
  que la veille n'est pas activée — l'app n'écrit aucune demande préparée, le serveur ne cherche rien.
- **Les installations existantes ne sont pas coupées en silence.** `on` absent = un état d'AVANT ce champ :
  `veilleAvantOn(x)` (pure, testée) le lit « active » si la veille y a déjà servi — une recherche faite (`at`), un
  réglage daté (`cu`), une recherche gardée (`ca`), une parution reçue, lue ou écartée (`pub`, `st`), un élément réglé
  (`els`), une liste reçue (`fx.at`), une pause, la portée « tout PubMed », une revue ajoutée. Rien de cela : éteinte.
  Écrit par cette version, `on` fait foi dans les deux sens (`on:false` avec un historique reste éteint).
- **Avec un compte, l'activation suit le compte** (A875) : `on` entre dans les réglages (`veilleCfg`, donc `cu`) et
  dans ce qui voyage (`etatOut`). Dans `etatMerge`, « activée » est un OU : activée sur un appareil, la veille l'est sur
  les autres ; l'état d'un compte écrit par un appareil d'avant (sans `on`) vaut « active » par la même lecture
  (`veilleAvantOn` sur le document reçu) ; et **la synchro n'éteint jamais** — un appareil actif que le serveur dit
  éteint garde son état et renvoie le sien. Un appareil d'avant qui relit ce document ignore `on` et continue : il
  tournait déjà. Un appareil mis à jour dont la veille était active l'écrit et l'apprend au compte à sa
  première synchro (`_veilleAvant`, dans `Sync._syncEtat`) — même s'il n'avait jamais touché un réglage.
- **On l'arrête par la pause** (« En pause », qui voyage) : aucun second interrupteur « éteindre » n'est ajouté.
- Le schéma du serveur ne change pas (`user_state.data` est un document) : rien à rejouer.

**Formes écartées (planche 1).**
- **Variante B** — garder l'envoi d'office et corriger la phrase de la bienvenue (« Sans compte, vos aides restent sur
  cet appareil. La veille envoie les mots de leurs titres à PubMed ; elle se coupe dans Moi. ») : zéro code, mais la
  bienvenue passe de 81 à une centaine de mots et l'envoi précède toujours le choix.
- **Variante C** — attendre la première aide validée par l'utilisateur (les exemples et les « à relire » non suivis) :
  aucun écran en plus, mais l'envoi part toujours sans geste.
- Un interrupteur « Éteindre » distinct de la pause : deux commandes pour le même effet.

## A1026 — Éteinte, la page « Veille » est une carte ; les autres surfaces le disent

**Amende A857-A858, A948** (la page Veille : bande d'état, onglets d'état, filtre par élément, encadrés vides, « n
élément à régler », paragraphe du bas) pour le seul état « pas activée ».

- `veilleViewHtml` rend **une carte** (`veilleOffHtml`, `.vl-off`) : « Suivre ce qui paraît sur vos aides », la phrase
  de ce qui part (« L'app interroge PubMed avec les mots du titre de chaque aide, et lit les listes de la HAS et de la
  revue de la SFMU. Le contenu de vos aides ne part pas. »), le bouton « Activer la veille », et « Rien n'est envoyé
  tant que vous n'activez pas. ». Ni les quatre onglets d'état, ni les deux encadrés vides (« Rien à lire », « Pas
  encore reçues »), ni le lien « 1 élément à régler », ni le paragraphe du bas. Une fois activée, la page est celle
  d'avant, sans changement.
- **Veille et IA** : la carte de la veille devient une rangée « Veille des parutions · éteinte · rien n'est envoyé ·
  Activer… » qui mène à la page (elle n'active pas elle-même : le geste se fait là où ce qui part est écrit) ; la page
  « Réglages de veille », « Lire d'office » et « App fermée » n'existent pas dans cet état.
- **Moi** : « veille éteinte » à la place de « recherche active » ; **Données et dépannage** : « Veille des
  parutions : éteinte ».
- **Identité des éditeurs** (A881) : « Veille éteinte · Activer… » à la place du réglage par élément — rien à régler
  tant qu'elle n'est pas activée, et aucun réglage ne peut donc dater le bloc avant l'activation.
- La bienvenue n'est pas réécrite : « Sans compte, rien ne quitte cet appareil » redevient vraie.
- Le guide (`GUIDE_ETAPES`, `GUIDE_GESTES`, `GLOSSAIRE`) ne cite pas la veille : rien à y faire suivre.
- **Registre RGPD** (`docs/deploiement-et-conformite.md`) : § 3.4 ouvre sur « Éteinte tant qu'elle n'est pas
  activée » (ce que dit la carte, la règle des installations d'avant, l'arrêt par la pause) ; § 3.8 ajoute « le fait
  qu'elle est activée » à ce qui suit le compte ; § 3.10 dit « jamais tant que la veille n'est pas activée ».

## A1027 — « Partager cette session » se dessine tout de suite ; seul le code attend

**Constat (planche 12).** En direct, la feuille s'ouvrait avec son titre et rien d'autre, puis se remplissait : elle
attendait la fin du rassemblement réseau (`slGatherDone`, bornée à 5 s) avant de peindre quoi que ce soit.

**Décision.** `slOffer` peint la feuille « offer » AVANT d'attendre (`SL.payload` vide) : les trois étapes et le
cadre du code (`.sl-wait`, à la boîte exacte du code — rien ne bouge quand il arrive, « le code arrive ici… ») sont là
dès l'ouverture ; « Scanner la réponse » est désactivé jusqu'au code. Si le partage est arrêté pendant l'attente,
l'offre en vol est jetée (`SL!==S`) au lieu d'écrire sur un partage qui n'existe plus.

**Règle 15 : rien d'autre ne change.** Ni ce qui voyage, ni la négociation, ni la borne de 5 s, ni les mots des
étapes (ceux de la feuille — « Faites scanner ce code », « Scannez la réponse », « C'est tout » —, pas ceux du dessin).
Quand « par l'écran » est déjà choisi (`slSb.optic`), rien n'est pré-dessiné : la feuille d'arrivée n'est pas celle-là.

## A1028 — Un minuteur garde l'heure de son premier lancement (`firstAt`)

**Constat.** Le « Cycle RCP » lancé pendant une session de 4 s s'écrivait « 00:00 · 0 cycle(s) » au compte-rendu : la
ligne ne disait pas qu'il avait tourné. Le modèle ne datait que l'arrêt (`stoppedAt`).

**Décision.** Champ AJOUTÉ (règle 12 : libre) : `Runtime.timers[id].firstAt`, posé une fois au premier lancement
(`toggleTimer`, `tmRestart` — donc l'étape liée —, minuteur ajouté en session, lancement reçu d'un participant), gardé
par la remise à zéro, écrit dans l'instantané de session (`snapshotSession`) seulement quand il existe, relu par
`buildRuntime` (`tmFirstFrom`) et gardé par `sanitizeSession`. Le compte-rendu écrit « · lancé à HH:MM:SS » après la
valeur du minuteur. **Une session d'avant ce champ n'a pas l'heure : rien n'est tracé** (A700 : ce que le modèle ne
date pas n'est pas tracé — jamais d'heure déduite). Le format du partage ne change pas (règle 15) : l'heure est posée
localement, elle n'est pas un champ transmis. Avec l'historique de sessions synchronisé, l'heure monte avec la session,
comme les heures notées et `stoppedAt`.

## A1029 — Compte-rendu : pas de section vide, un seul bouton « Enregistrer… »

**Amende la tête de `#reportModal`** (v5.2.0, « SORTIE PDF UNIFIÉE » : deux boutons, « Fichier .html » et
« Enregistrer en PDF »).

- « Chronologie des actions » n'est écrite que s'il y a une heure notée (plus de tableau à quatre en-têtes pour
  « Aucune heure notée. ») — dans l'aperçu comme dans le document enregistré.
- « Étapes réalisées » porte son compte (« · 1 »). Sans étape cochée, la ligne « Aucune étape cochée. » RESTE : c'est
  une information de débriefing, pas un tableau vide.
- Les deux boutons deviennent **un**, « Enregistrer… » (`#reportSave`), qui propose « En PDF » ou « Fichier .html »
  par `openPickMenu` (feuille au téléphone, déroulant au bureau). Les deux sorties sont inchangées (`printReportDoc`,
  `downloadReportDoc`) ; `#reportPrint` et `#reportDownload` sont purgés.

## A1030 — La note de « Créer » sur l'état des fichiers importés descend dans l'atelier d'import

La note finale de deux lignes du dialogue « Créer » (« Un import garde l'état de son fichier ; rédigé avec l'IA, un
fichier sans état entre en ○ Brouillon. ») quitte l'écran des quatre portes et s'écrit en tête de l'atelier d'import
(`#impEtat`, sous la phrase d'introduction), là où elle s'applique. Les quatre portes restent, sous leurs noms.
Ajout localisé : le lot F refond l'atelier et peut déplacer ou reformuler cette ligne.

## A1031 — Bienvenue : « Partir de zéro » reste, le ✕ part

**Amende A908** (« Partir de zéro » ferme, comme ✕). Les deux faisaient la même chose : le **bouton** reste, il dit ce
qu'il fait. Le ✕ servait aussi de crochet à Échap, au retour système et au tirer-vers-le-bas (tous cliquaient
`.ai-x`) : `modalX(m)` rend désormais le ✕ d'une fenêtre ou, à défaut, le bouton qu'elle désigne par `data-aix` — la
bienvenue se ferme donc toujours au clavier, au retour et au geste. Rouverte depuis Moi › « Revoir l'accueil » avec des
éléments déjà là, le bouton s'écrit « Fermer » (« Partir de zéro » n'y aurait pas de sens).

**Forme écartée** : garder le ✕ et retirer « Partir de zéro » — une croix sans mot sur le premier écran, alors que les
trois autres sorties sont des boutons nommés.

## A1032 — Le témoin « rien ne sort d'une installation neuve », et l'amorçage des harnais

- Témoin neuf (`audit-doctrine`, section A1025) : installation neuve, bienvenue, « Découvrir avec 2 exemples », 15 s
  d'attente — **zéro requête hors de l'origine** ; la page « Veille » est la carte ; « Activer la veille » fait partir
  la première recherche, écrit `on` et le garde au rechargement ; un état d'avant où la veille a servi reste actif.
- `amorce()` (`scripts/harness.mjs`) ACTIVE la veille, comme elle relève déjà le seuil du lanceur (A911) : les
  témoins écrits contre la veille la mesurent une fois activée, et gardent leur objet. L'état par défaut a son témoin
  propre, hors `amorce()`.
