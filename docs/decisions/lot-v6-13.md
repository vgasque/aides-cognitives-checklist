# Lot v6.13 — L'audit design mis en œuvre

**Origine.** Audit design complet de la v6.12.9 (04/12/2026) : quatre tailles d'écran, clair et sombre, quatre états de
compte, chaque écran capturé puis mesuré, chaque proposition dessinée en planche « avant / après ». Demande de
l'auteur : « implémente absolument toutes les propositions, vérifie la concordance avec les maquettes-planches à chaque
fois, prends les décisions seul », **sauf Y3** (retirer la liste des collections de l'accueil : « ça rendrait la page
d'accueil très vide »). Chaque résultat a été recapturé dans l'app et comparé à sa planche, en clair et en sombre.

**Non fait, et pourquoi.** Y3 : écarté par l'auteur. L'accueil garde « Vos collections ».

Rien à faire sur le serveur ; aucun changement du modèle de données.

## A1115 — Un jalon de boucle s'écrit en entier (M4)

Dans la colonne d'état (tablette, bureau), la rangée d'un jalon coupait son libellé par « … » (« Adrénaline 1 mg tous
les 2 cy… »). Un jalon est une consigne : `.rt-jlc` passe à la ligne (`overflow-wrap:anywhere`), son détail
(`small`) sous lui, en `--t-meta`. Aucune ellipse dans cette rangée.

## A1116 — « À faire » : la rangée d'une revalidation porte le nom de l'élément (M5)

Les rangées calculées (`suiviDueRowHtml`) s'intitulaient toutes « Revalider », le nom de l'aide en seconde ligne : une
liste de dix rangées se lisait « Revalider, Revalider, Revalider ». Le titre (`.su-l`) est désormais le nom de
l'élément ; la seconde ligne (`.su-s`) dit « À revalider · Aide ou Protocole · bibliothèque · validée MM/AAAA · délai ».
Le filtre « Pour moi · Pour l'équipe » (`.su-bar`) n'existe que si l'on a une équipe (`suiviEquipe()`) : sans
bibliothèque partagée, il ne filtrait rien.

## A1117 — La porte « ＋ Ajouter » de l'éditeur ne couvre plus ce qu'on remplit (M1)

Flottante en bas à droite, la porte couvrait la fin de la rangée en cours de saisie. Au bureau (≥ 1 000 px), elle vit
dans l'en-tête (`#hdrAdd`, `.hdr-add`, peint par `applyViewChrome`) : c'est la même porte, son clic passe par
`.ed-door`, et `pickTrig` y ancre le déroulant. Sous 1 000 px, elle devient une barre pleine largeur collée en bas
(`.ed-door:not(.flat)`), opaque (`box-shadow` de la couleur de page, `clip-path`), donc rien ne passe dessous à demi.
**Forme écartée :** la laisser flottante en la rendant translucide : elle masque moins, mais on tape toujours dessus.

## A1118 — Une rangée de liste s'écrit sur plusieurs lignes (M3)

« Quand l'utiliser », « Ne pas oublier », « À vérifier », les diagnostics : chaque rangée était un `<input>` d'une
ligne, la fin d'un critère long sortait du champ. `listEditor` émet un `textarea.ta1` (auto-ajusté, `taFit`) et, par
dessus, son miroir de lecture (`.li-rd`, `liRdHtml` : `esc()` d'abord, `**gras**` ensuite), montré tant que la rangée
n'a pas le focus. Toucher le miroir donne le focus au champ ; la saisie le repeint. Le miroir a la taille de son champ
(16 px, 15 dans « Ne pas oublier »), au pixel.

## A1119 — En section, la pastille des remarques se réduit à son icône (Y6)

Au téléphone, la section ouverte d'un éditeur d'aide montre déjà ses remarques ; la pastille « n remarques » de
l'en-tête les redisait. Dans `body.ed-sec`, elle garde son icône et son compte (`.hr-ic`), son mot se tait (`.hr-w`).
Au sommaire, elle était déjà masquée. **Constat rectifié de l'audit :** la redite n'existe qu'en section, pas partout.

## A1120 — Le menu ⋯ d'un protocole suit celui d'une aide (Y1)

Sept entrées à plat, dont « Thème ». Il devient : Modifier, Collection (`collMenuRow`), « Exporter… » (fichier, PDF),
« Plus » (Versions, Dupliquer, Copier le lien), et la note de lecture seule. Le thème se règle dans Moi › Affichage,
comme pour une aide hors session (A964, A1002).

## A1121 — « Bibliothèque » au singulier quand il n'y en a qu'une (Y2)

> **Renversée par A1622 (v6.87)** : toujours « Bibliothèques ».

Avec la seule bibliothèque « Perso », l'onglet, l'entrée de la colonne et le titre du catalogue disaient
« Bibliothèques ». `biblioLbl()` accorde ; `syncTabBar` repeint l'onglet et son nom accessible, puis recale le dock.
Le titre du catalogue d'une seule bibliothèque est « Bibliothèque », son sur-titre ne redit pas « Perso ».
Amende A935, A1009 et A489 pour ce seul mot.

## A1122 — Réglages d'une étape : l'exemple s'efface, « Lier » se replie (Y4)

La feuille portait deux exemples permanents (`.sst-ex`) et deux réglages rares (lier à une revue, à un repère) au même
poids que l'importance. Les exemples partent ; « Lier à une revue ou à un repère » est un repli (`details.sst-more`,
`data-fold="sstlk"`), ouvert d'office quand un lien existe, et dit son état dans son intitulé.

## A1123 — Un seul état par rangée de liste (Y5, amende A933 et A460)

Une rangée pouvait porter « à relire · △ À revérifier · à compléter ». `dirStateHtml` n'en rend plus qu'un, dans cet
ordre : session en cours, brouillon, « △ À revérifier » (l'échéance prime), « à relire », sans date, « Validé(e)
MM/AAAA ». « À compléter » quitte les rangées (il reste dans « À faire » et dans l'élément). `.dir-stw` est purgée.

## A1124 — Un seul nom pour créer une bibliothèque (Y7) ; où sont les données (Y8)

« Partager avec une équipe… » (catalogue) et « Nouvelle bibliothèque » (Moi) ouvraient la même fenêtre. Le catalogue
dit comme Moi : `libNewLbl()` (« Nouvelle bibliothèque », ou « Demander une bibliothèque… » sans le droit). « Gérer
les bibliothèques » menait déjà à Moi › Bibliothèques : rien à changer. Amende A489, qui avait choisi
« Partager avec une équipe… » pour ne pas voisiner « Nouvelle collection » : deux noms pour une même fenêtre coûtaient
plus que ce voisinage. Dans « Où sont enregistrées vos données ? »,
les chemins décrits étaient ceux d'avant la refonte : « Moi › Données › Exporter mes données » et « Créer › Importer
un fichier » les remplacent.

## A1125 — Administration part du même bord que Moi et Suivi (N1, complète A1073)

Centrée sur 1 100 px, la page commençait 70 px à gauche des autres à 1 440 px : le titre sautait en passant de Moi à
Administration. Elle garde sa mesure et part du bord de la colonne de 960 px. Seuls les volets du catalogue restent
centrés.

## A1126 — Cinq crans au téléphone : une liste à coche (N2, amende A704)

Règles › Connexion temporaire › « Créer, modifier » : cinq options dans un segmenté de 260 px coupaient
« Confir-mer ». Sous `html.zw430`, un `.adm-tseg` de cinq crans devient une liste d'une colonne, la pastille se tait,
le cran choisi porte une coche bleue. Même DOM, mêmes boutons radio ; le glissé ne s'arme pas (il exige deux crans côte
à côte). Les segmentés de deux ou trois crans ne changent pas.

## A1127 — « Gérer » les collections : 35 px touchables au moins (N3)

Mesuré 31 px sur tablette (boîte de 23 px et halo de 4). Le halo passe à 6 px ; le dessin ne bouge pas.

## A1128 — Tuiles d'accès direct : une méta, toujours dans le même ordre (N4, amende A589 § 1)

Deux tuiles voisines portaient trois lignes et deux, la bibliothèque prenant la place de la catégorie sur l'une.
Désormais : catégorie puis état sur une ligne (la catégorie cède par « … », le « · » suit ce qui précède, A621) ; la
bibliothèque au-dessus, seulement si elle n'est pas « Perso » (`searchLibTag`). Correctif trouvé en chemin : une aide
sans catégorie prenait dans sa tuile le retrait de 40 px des rangées à avatar.

## A1129 — « Terminer la session ? » en une phrase (N5)

56 mots avant un geste, en fin de réanimation. Il reste : le contexte (aide, durée), ce qui est encore ouvert (P2), et
« Tout s'arrête ; le compte-rendu horodaté reste dans l'historique. Maintenez « Terminer » pour confirmer. ». La
consigne « Relâcher avant la fin annule » (`.endsess-hint`) est purgée : le bouton dit sa durée.

## A1130 — Moi › Affichage : « Plus de réglages » (N6)

« Ouvrir les aides en » et « Tableaux larges » pesaient autant que le thème et la taille du texte. Ils vivent sous un
repli (`details.set-more`, `data-fold="affplus"`), après la couleur d'accent.

## A1131 — Veille : un seul état vide, qui porte la raison (N7, amende A1107 et A948)

PubMed injoignable donnait un bandeau ambre et deux états vides. La liste vide dit pourquoi : « Rien à afficher ·
PubMed n'a pas répondu » avec « Réessayer », ou « Rien à lire » ; la phrase des deux sources pas encore lues
(`veilleFxAttend`) s'y ajoute. Le bandeau ambre ne reste que s'il y a des parutions à l'écran. Liste non vide, la même
phrase est une note sous la liste. La règle `.empty+.empty` est purgée.

## A1132 — L'écran de recherche s'intitule « Recherche » (amende A934)

La requête s'affichait en titre de 34 px, au-dessus de résultats qui la surlignent et d'un champ qui la montre.
`srchTitre()` rend un titre fixe.

## A1133 — « Modifier » ouvre l'éditeur sur le bloc lu (I2, complète A1093)

A1093 ramenait de l'éditeur à sa place de lecture ; l'aller ouvrait toujours le sommaire. `lectBloc()` relève le bloc
courant d'une session (ou, en « Tout voir », le premier bloc sous la barre quand la page a défilé) ; `openEdit` le
prend avant la question « Terminer la session et modifier ? », `renderEditor` ouvre la page de ce bloc (`state.edFocus`,
A521). « ‹ » remonte au sommaire, puis à la lecture. Depuis l'écran d'entrée d'une aide : le sommaire, comme avant.
**Ce n'est pas** la forme refusée « modifier en lisant » : on est dans l'éditeur.

## A1134 — En session, ce qu'on consulte une fois tient en une carte (I1, amende A578)

Sous le bloc en cours, jusqu'à six cartes repliées (400 px au téléphone). « Ne pas oublier » et les revues ne bougent
pas. À vérifier, diagnostics, repères et références se regroupent dès qu'il y en a deux : une carte (`data-sf="cons"`,
`.sf-cons`) titrée de ce qu'elle contient, ouverte sur des sections intitulées (`.sf-grp`, `.sf-gt`) qui gardent leur
`data-sf`. Avant la session, les cartes restent une par une. `openFoldCard` ouvre aussi le groupe en session.
**Forme écartée :** des pastilles sur une ligne (variante A de la planche) : un défilement horizontal de plus sous le
bloc, des mots coupés à 320 px.

## A1135 — Téléphone couché, moins de 420 px de mise en page : le quai passe sur le côté (M2, amende A511, clôt l'observation d'A1114)

667 × 375 à 130 % : en-tête 104 px, barre de zoom 68, quai 95 ; il restait 108 px pour lire en « Tout voir », 176 en
session. En session, le quai devient une colonne à droite (`html.zlat`, posée par `syncDock` d'après
`quaiLateral()` : paysage bas, hauteur ÷ zoom < 420, session démarrée). Mêmes touches, même ordre ; `--dock-h` vaut 0
et tout ce qui s'accrochait au bas (volet, barre de retour, notification) s'arrête à gauche du quai (`--lat-w`,
mesurée). En « Tout voir », la barre de zoom se pose dans la rangée de l'en-tête (`body.sv-lat`, position mesurée sur
le bouton ⋯) ; le titre et le bouton du compte lui cèdent la place, et « ● SESSION » se réduit à son point vert pour
que le chrono reste entier. Avant « Démarrer », rien ne change.
**Formes écartées :** A, une seule bande haute (le quai garde ses 95 px) ; C, un quai réduit à des icônes (un nom de
complication ne se devine pas).
