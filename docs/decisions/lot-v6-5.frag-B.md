# Lot v6.5 — fragment B : la session au téléphone (planches 7, 13 et les mots de la planche 10 qui vivent en session)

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

## Notes de version

- En session au téléphone, la touche « Fin » du quai garde une zone touchable d'au moins 44 px de large, quel que soit
  le nom de la complication voisine (elle tombait à 32 px à côté de « Bronchospasme ») ; c'est le nom le plus long qui
  cède.
- L'en-tête de session tient sur une ligne : le titre, puis le discriminant (« · adulte »), qui n'est plus seul en tête
  de ligne. La catégorie n'est plus répétée dans la barre d'une aide.
- Dans la capsule, le nom du minuteur prêt s'écrit en entier quand le compteur voisin peut lui céder de la place
  (« ▸ CYCLE RCP », plus « CYCLE RC »).
- Sous un bloc, « Cochez les 4 restantes » devient un texte, « 4 étapes restantes » ; le bouton « Continuer — … → »
  n'apparaît que lorsque le bloc est coché, à la même place.
- Le bouton « Vérifier » d'un bloc s'appelle « Relire à voix haute » (le guide et le glossaire suivent).
- Sur l'accueil, « Terminer… » s'écrit « Terminer ». Au quai, la touche reste « Fin » : « Terminer » n'y tient pas
  sans réduire les autres mots.

## Carte par sujet

Lignes à ajouter à la carte d'`AGENTS.md` :

- **Mode crise : session, quai, capsule, volet** — A969 (touches du quai : plancher de 44 px de large, le nom long
  cède), A970 (minuteur prêt : `rdy-w`, le compteur voisin cède sa largeur, `krRang`), A971 (en-tête de session sur une
  ligne, `#brandDisc` ; plus de catégorie dans la barre d'une aide), A972 (« n étapes restantes » : `contCtlHtml`,
  `resteLbl`, `.cont-rest`, `[data-ovrest]` ; `.btn.cont.idle`, `data-contlbl`, `cochezLbl` purgés), A973 (« Relire à
  voix haute »), A974 (« Terminer » à l'accueil ; « Fin » gardé au quai, mesuré).
- **Étapes, statuts, contenu clinique** — A972 (le pied de bloc dit ce qui reste en texte).
- **Écran d'entrée d'une aide, exercice, guide** — A973 (`GLOSSAIRE` : « Relire à voix haute » ; `GUIDE_ETAPES` :
  « Continuer » apparaîtra).
- **Chrome, fenêtres, clavier, zoom, iOS, retour système** — A971 (titre de session ellipsé sur une ligne hors
  `chrome-hdr` — amende A571, A712).
- **Outillage, garde-fous, audits** — A975 (`audit-a11y` : largeur touchable des touches du quai ; `check-lexique` :
  trois mots retirés).

Ligne du tableau des fichiers : `lot-v6-5.md` | A969-A975 | La session au téléphone : « Fin » à 44 px, en-tête sur une
ligne, minuteur prêt entier, « n étapes restantes » en texte, « Relire à voix haute ».
