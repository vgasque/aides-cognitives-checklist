# Lot v6.48 — chantier « système » : le jeu de styles de la session, les trois familles, l'échelle, et les restes

**Origine.** Quatrième audit design (v6.47), constats du domaine « système » : T8, T11, T14, D4, D7, D8, D9, D10 ; plus
les restes de la vague 1 (accueil « Hors domaine », Moi M11, matière I3 et K6). L'auteur : « OK go pour corriger
ABSOLUMENT TOUS les constats », y compris ceux qui rouvrent une décision — amendées ici ; pour T8, la proposition (dix
styles de session) est approuvée sans planche. Mesures : Playwright (Chromium), 390 × 844, 820 × 1 180, 1 440 × 900,
sur l'ACR d'exemple, session démarrée, sondes jetables `.t8.mjs` et `.mono.mjs`.

## A1424 — Un écran de session tient dans un jeu de styles (T8)

**Constat T8** : 24 styles (corps, graisse, famille, couleur, capitales) au téléphone, 36 sur tablette, 43 au bureau ;
le corps 13,5 en 600, 700 et 800 ; au quai, « FV réfractaire » en 700 quand « Fin », « Tout voir » et « Horodater »
sont en 800 ; « Bloc 1 » (12/700) héritait l'interlettrage négatif du titre ; cinq jeux de capitales.

**Décision** — le jeu de la session, sans valeur hors échelle :

| Rôle | Dessin | Où |
|---|---|---|
| valeur | Plex Mono 600 ou 700, à la taille de son instrument | capsule, cycle, compteurs, minuteur lié (A1425) |
| titre de bloc | 21/800 (24 au-dessus de `zw700`, A1329) | `.ov-t` |
| étape | 17,5/700 (21 dans le bloc en cours au-dessus de `zw700`) | `ol.steps .txt` |
| précision | 15/500 (17,5 au-dessus de `zw700`) | `.stp-r` |
| intitulé | 15/700 | barre, têtes de carte, « Relire à voix haute », numéros du fil |
| commande | 13,5/800 | quai entier (complication comprise), « n étapes restantes », « Plein écran », « ‹ Aide », « ＋ 1 choc » |
| information | 13,5/600 | discriminant, minuteur lié, « Analyse du rythme dans », jalon, note locale |
| méta | 12/600 | « Bloc 1 », « 0/16 étapes », « Voir la suivante », compteur de la capsule, sous-lignes du volet |
| mot d'état | 12/800 capitales, .07 em | « EN COURS », « ● SESSION », nom du minuteur de la capsule, « CYCLE 1 », « SI », « ICI », « maintenir » |
| registre d'étape | 13,5/800 capitales, .07 em (A1315) | « CRITIQUE », « VIGILANCE » |

Règles touchées : `.ov-curn` (600, `letter-spacing:0`), `.sd-key .dp-lbl.sd-name` (800), `.cont-rest .cr-n` (800),
`#cbTimers .seg-l` (`--t-cap`, .07 em ; le resserrement à .2 px sous 430 px retiré), `#cbTimers .seg.cnt .seg-l`
(600), `.tm-reset .tmr-hint` (800), `.rt-jlc` et `.rt-jlc small`, `.rt-ss` (600), `.local` (600 : un 400 qui
s'affichait en 500), `.tm-big>.tm-avant` (600), `.tm-big>.tm-cyc` (`--t-cap`), `.cdv-full` et `.cd-back` (800),
`:is(.rt-dock.cd,.cdv) .gst .cn-btn.gst-go` (le corps de la commande), `.fil-d` (700), `.pf-all`, `.pf-sep` (600).

**Mesure** (formes = corps, graisse, famille, capitales ; entre parenthèses, couleur comprise) :
téléphone 15 → 12 formes (24 → 22), tablette 25 → 18 (36 → 30), bureau 30 → 19 (43 → 32). Au téléphone, neuf
dessins de Manrope et trois valeurs mono. Ce qui reste au-dessus de dix sur tablette et au bureau est voulu : le cran
haut du bloc en cours (A1329, qui double titre, étape et précision), la colonne Conduite (« Démarrer » au dessin d'une
étape, rangées 15/600 « Son activé », « Ajouter un minuteur ») et la colonne du parcours (numéros 12/800).
**Laissé** : `.tm-reset .tmr-lab` (12/700, la durée du bouton « Relancer ») — l'élément porte aussi « Maintenir… »
pendant l'appui : il n'est pas une valeur pure, il reste tel quel.

**Amende** A1291 § 2 (mots d'état 11/800 : désormais 12/800, A1426), A969 (graisse des touches du quai), A1178 /
A1204 (corps du bouton d'un geste dans la Conduite : 15 → 13,5).

## A1425 — Les trois familles ont un emploi, et il est gardé (T11, D9)

**Constat T11, D9** : la notice des polices disait « le serif ne sort que sur un titre de fiche » alors que le titre
d'une aide est en Manrope depuis le lot v5.30 ; Plex Mono écrivait des mots (« SI », « ICI », « continuer ↓ 3 »,
« Ctrl K », le compte de la colonne) et était demandé en 400, 500, 800 et 900 quand seules 600 et 700 sont
embarquées ; « 02:00 » du minuteur lié en Manrope 13,5/700 pendant que la capsule l'écrit en mono.

**Décision.**
- **Le serif signe** : la marque (colonne, en-tête, bienvenue, chargement, écran « Rejoindre une session ») et le
  document (cartouche de la Page et du protocole imprimé, titre du compte rendu). Jamais le contenu clinique ni la
  session. `#joinScreen .join-eye` (« Aides cognitives ») passe du dessin de sur-titre à celui de la marque (serif
  15/600, encre) — amende A1294 pour cet élément. `.sv-ctitle` en 600 (la seule graisse embarquée).
- **Le mono mesure** : temps, durées, comptes d'un instrument, codes, dates de validation, doses de la Page — en 600 ou
  700. `.wt-v` passe en mono (amende A570 : « le mono reste à la capsule » ; la même valeur ne change plus de police
  d'un bout de l'écran à l'autre). Les mots sortent du mono, au dessin des mots d'état (12/800, .07 em) : `.pf-bsi`,
  `.sv-opt .si`, `.sv-opt.jl .si`, `.sv-si`, `.sv-sh2 .si`, `.sv-here`, `.sv-opt .to` ; `.dock-kbd` en Manrope comme
  `.kc` ; `.rail-n` et `.hs-n` quittent le mono (un compte de liste n'est pas une mesure, A1291). Graisses fixées :
  `.sv-m`, `.read-meta .card-date` (600), `.tm-mt b` (700, `<b>` demandait 900), `.tm-val,.cn-val`, `.rx-sz`
  (500 → 600), `.ds-cn`, `.crt-n` (800 → 700) — rendu inchangé pour ces quatre, le moteur prenait déjà la voisine.
- **Manrope tient tout le reste.**
- La règle est écrite dans `vendor/fonts/README.txt` (§ « Ce que ce poids achète ») et en tête du `<style>`.

**Garde-fous.** `check-fonts` § 2 bis : liste nommée `SERIF_OK` des sélecteurs qui lisent `--f-title` (vérifié capable
d'échouer : `--f-title` posé sur `.pdf-title` → rouge). `check-echelles` : une règle mono qui déclare une graisse la
déclare 600 ou 700 (`MONO_POIDS` ; rouge sur quatre règles avant correction). Limite dite : une graisse héritée ne se
voit pas statiquement.

**Mesure après** (sonde `.mono.mjs`, accueil, lecture, session, « Tout voir », 390 et 1 440) : aucun texte en mono hors
600 et 700 ; aucun mot en mono hors doses et réponses de la Page ; serif sur la marque et le cartouche seulement.

## A1426 — 11 et 12 ne font plus qu'un cran (T14)

**Constat T14** : 11 · 12 · 13,5 · 15 au bas de l'échelle, quatre corps en 4 px, côte à côte sur 42 écrans sur 58.

**Décision** (rouvre A6 / A350 sur un point, garde l'échelle fermée) : `--t-cap` vaut 12 px, comme `--t-meta`. L'échelle
compte six crans : 12 · 13,5 · 15 · 17,5 · 21 · 24. Les mots d'état, sur-titres, étiquettes de touche et comptes
gagnent 1 px ; aucun texte ne descend. `check-type` (`PALIERS`) refuse désormais 11 ; `check-echelles` ne mappe plus
11 px sur `--t-cap`. Les deux tokens restent (leur fusion de NOM est l'affaire du chantier « contrat ») ; `.kc` passe
par le token ; la feuille du compte rendu (gabarit autonome) suit, 11 → 12. La règle 9 (plancher 11 px) tient
toujours : l'échelle n'y descend plus, AGENTS.md est à relire à la fusion.

**Re-mesuré** : capsule (A970) — au téléphone, « CYCLE RCP » de la capsule passe de 13,5/800 à 12/800 .07 em, la tuile
ne s'ellipse pas davantage ; dock (A1168, déjà à 12) inchangé.

## A1427 — Moi et l'écran d'une aide sur la grammaire d'espace (restes G4, G7, G10, G11 de l'accueil)

**Constats** (accueil.md, « Hors domaine ») : dans Moi, retraits de 12 et 18 px dans les cartes, notes sous une carte
au bord de la carte (0 px), écarts de 6, 10 et 18 px entre groupes, rangées de 48 px ; au bureau, « n étapes
restantes » étiré sur 588 px. Le chantier « moi » (A1396) avait déjà réuni « Thème » et « Taille du texte » dans une
carte à filet ; le reste n'était pas fait.

**Changé** (mesuré à 390 et 1440 px, `.moi.mjs`, `.cont.mjs`, `.conf.mjs`) :
- `.acct-list .mm-row` : débord et retrait par `--card-pad` (12 → 16), hauteur `--row-h` (48 → 52) ; filets et
  niveaux 2-3 suivent `--card-pad` ; `.acct-list` padding `4px var(--card-pad)`.
- `.set-row` : `min-height:var(--row-h)`, retrait gauche `--card-pad` (18 → 16), marge basse `--gap-lie` ;
  `.set-grp` marge basse 6 → `--gap-lie`.
- Notes sous une carte : `:is(.acct-zone,.ms)>:is(.st-hint,.set-more)` et `.me-grp>p` en `padding-inline:var(--card-pad)`
  (0 → 16 : la note part du texte de la carte). `.ms` est en `display:contents` : un sélecteur `.acct-zone>` ne
  l'atteignait pas.
- `.acct-card` padding `12px var(--card-pad)`, marge basse `--gap-groupe` (10 → 16) ; `.acct-zone` marge haute
  `--gap-groupe` (18 → 16) ; `.auth-stats-h` `0 var(--card-pad)` / `--gap-lie`.
- `.conf-block` marge basse `--gap-groupe` ; `.conf-block.fold-card` (écran d'une aide) 10 → `--gap-lie` : les cartes
  repliées d'avant la session sont une liste, l'écran ne s'allonge pas (6 cartes : −12 px au lieu de +36).
- `.cont-rest` au bureau (`html:not(.zw900) .flow-ctrl .cont-rest{flex:0 1 360px;margin-left:auto}`) : 360 px calé à
  droite (mesuré x703 w360 dans une colonne de 766) ; au téléphone inchangé (188 px).

**Écarté** : `.dev-note`, cité par l'audit, n'est plus émis (check-classes) — pas de règle ajoutée.

## A1428 — Le « · » ne finit plus une ligne non plus (amende A621)

**Constat** (accueil.md, « Observé, non traité ») : dans une rangée de liste dont la pastille de bibliothèque passe à la
ligne, la première ligne finissait par « · » (« Protocole · Métabolique · », puis la pastille). A621 avait collé le
point à ce qui le PRÉCÈDE pour qu'il ne commence jamais une ligne — il restait donc suspendu au bout de la précédente.
Même défaut avant l'état (« · » puis « à relire » à la ligne) et après la pastille (point flottant à mi-hauteur d'une
pastille sur deux lignes).

**Changé** : le point vit dans l'élément qui le SUIT (pastille, élément après la pastille, état `.dir-st`), en
`::before` absolu posé hors de sa boîte (`right:calc(100% + 3 à 5px)`) ; l'élément d'avant ne garde qu'une cale
(`content:"\a0 "`, `padding-left:.55em` — même largeur que l'ancien « \a0· », 12,8 px ; derrière la pastille, sa
marge de 14 px). La sous-ligne `.dir-book:not(.pinned) .dir-sub` porte `overflow-x:clip` : un élément qui commence
une ligne part du bord, son point tombe à gauche du bord et est rogné. Au milieu d'une ligne, le point se dessine dans
la cale, centré (mesuré à 4× : 3,5 / 6 px → centré à 1 px près). Le point de la pastille est au corps de la sous-ligne
(13,5, `--t-meta` en compacte) et descendu de 2 px : la pastille (12 px) est calée sur la ligne de base, pas sa boîte.

**Mesuré** (`.a621.mjs`, 390 · 320 · 1024 px) : aucune ligne ne commence ni ne finit par « · » ; une pastille renvoyée
à la ligne y commence au bord (x = 0). Tuiles (`.pinned`, A1359) et liste plate de recherche (`.dir-grid.flat`, A1364)
non touchées : elles ont leur régime.

**Témoin mis à jour** : `audit-doctrine` « A587-A589 » attendait `content:none` sur le `::before` de la pastille
(« le point hors de la pastille », A589 §2) ; il vérifie désormais que ce point est posé hors du fond (absolu, à gauche
de la boîte) — la propriété voulue par A589 (pas de point DANS le fond) tient. « A621 » inchangé, vert.

**Forme écartée** : la pastille toujours sur sa propre ligne (régime des tuiles) — une ligne de plus sur chaque rangée
qui tenait sur une ligne. Une mesure en JS (classe posée quand la pastille a sauté) — des centaines de rangées
remesurées à chaque largeur, pour ce que le rognage fait seul.

## A1429 — Administration › IA dans la voix de Moi (achève A1399, M11) ; la page des réglages de l'IA démarre de nouveau

**Constat** (moi.md, A1399 « PARTIEL ») : Administration › Règles › IA de l'établissement parlait encore en réglages
d'informaticien — « Niveau le plus haut · Soutenu », « Tours de questions avant d'écrire », « 15 demandes par jour au
plus, rien sans geste », « lecture d'office », le nom du modèle en sous-ligne de la clé, « Tenu par le serveur ».

**Changé** (libellés seulement ; aucune règle, aucune valeur, aucun appel ne change) :
- « Niveau le plus haut » → « Usage le plus large permis » ; ses sous-lignes (`ADM_IA_NIV`) disent l'effet :
  « jusqu'à 15 demandes par jour ; rien ne part sans qu'on le demande », « … ; lit d'elle-même 5 parutions par jour »,
  « … 20 parutions par jour » ; la confirmation reprend le libellé.
- « Demandes par jour et par compte » → « Demandes par jour, pour chaque compte » (« tout compris, avec sa clé ou
  celle de l'établissement »).
- « Tours de questions avant d'écrire » → « Questions de l'IA avant d'écrire » (« quand elle écrit une aide ou un
  protocole : combien de fois elle peut demander des précisions, puis elle écrit ») ; la valeur et le menu disent
  « 2 fois » au lieu de « 2 » / « 2 tours ».
- La rangée « Clé » dit le fournisseur seul (« Mistral — Branchée ») ; le modèle reste dans l'écran de la clé, comme
  dans Moi (A1399 ; A874 vise l'écran d'ENVOI, qui le nomme toujours).
- Notes : « Tenu par le serveur, pour toutes les clés » → « quelle que soit sa clé » ; la consigne « Ajoutée à chaque
  demande de cet usage, pour tous les comptes ».
- Moi › Veille et IA › Réglages détaillés : la rangée vers les consignes se nomme « Une par usage » sous l'intertitre
  « Consignes » (la page garde son titre « Consignes données à l'IA ») — à 390 px et 130 % son libellé passait sur deux
  lignes (`audit-doctrine` A896, « titres »).

**Réparé en passant — régression de fusion** : `iaPgTete` purgée par le chantier « signes » (A1416, retour au-dessus du
titre) était encore appelée par trois pages réécrites par le chantier « moi » (`iaConsoHtml`, `iaDetHtml`,
`iaConsListHtml`) : ouvrir « Réglages détaillés », « Consommation » ou « Consignes » levait `ReferenceError` (vu par
`audit-doctrine` A898). Les trois appels retirés ; le retour est `#iaSetBack` (A1416).

**Témoins mis à jour** (`audit-doctrine`, A896 et A898 ; ils encodaient l'état d'avant A1399 ou d'avant ce lot) :
« l'application » au lieu de « l'app » dans la phrase du niveau ; « Réglages détaillés » n'a plus les quatre consignes
mais une porte vers leur page ; la rangée d'un membre dit « Mistral · branchée · Établissement » ; la clé de
l'établissement dit « Mistral — Branchée » sans le modèle ; les deux nouveaux libellés d'Administration. A896 10/10,
A898 et A1302 17/17.

## A1430 — La nuit, la pastille de plusieurs catégories et le point d'intertitre s'éclaircissent aussi (achève A1345, K6)

**Constat** (matiere.md, A1345) : la pastille multi-catégorie `.cat-multi` (homonymes de plusieurs bibliothèques, A299)
gardait la nuit ses couleurs pensées pour le blanc ; le point d'intertitre `.dir-dot` (groupes rangés par catégorie)
n'était pas couvert non plus (`.dir-dot:not(.cat-multi){background:var(--catcol)}`, sans règle de nuit).

**Changé** : `catDotHtml` écrit, à côté de `--catcols`, `--catcols-n` — les mêmes parts, chaque couleur passée par
`color-mix(in oklab,‹couleur› 55%,var(--ink))` (le mélange d'A1345), via une aide `catStops(cols,f)` ;
`html[data-theme="dark"] .cat-multi` dessine le dégradé de `--catcols-n`. La règle de nuit d'A1345 s'étend à
`:is(.cat-dot,.dir-dot):not(.cat-multi)`. La couleur enregistrée n'est jamais réécrite (A314, A408) ; aucun token
ajouté (`--catcols-n` est une variable locale de la pastille, comme `--catcol`).

**Mesuré** (`.k6.mjs`) : prune #7a2f6b + #2f6b7a — le jour inchangé (rgb 122,47,107 | 47,107,122) ; la nuit
oklab L 0,66 et 0,69 (au lieu de 0,43 et 0,49), la même clarté que la pastille seule d'A1345.

## A1431 — Le régime dégradé du quai et de la tête d'étape sous 12 px (complète A1424, A1426 ; amende A1259)

**Constat** (passe `audit-doctrine` après A1424-A1426) : deux propriétés tenues jusque-là par le cran de 11 px et la
graisse 700 ne tenaient plus à 320 × 130 % (246 px de mise en page) :
- au quai, « FV réfractaire » : « réfractaire » (63,7 px à 12/800) dans une touche de 59 px (« QUAI · texte agrandi »,
  A465/A511) ;
- dans l'étape critique à double contrôle, « DOUBLE CONTRÔLE » se coupait en deux lignes DANS sa marque (24 px de haut)
  et la tête mordait le texte de l'étape d'avant (A1202 : air −5,5 px).

**Changé** :
- `html.zw360 #sessionDock.lbl-fit .sd-key .dp-lbl{font-weight:700}` — au dernier cran sous 360 px effectifs, régime
  dégradé d'A510, les mots du quai repassent en 700 ; la base de « Horodater » passe de 5,75 à 5,3 corps
  (`calc(5.3 * var(--t-cap) + 2px)`, 65,6 px pour un mot de 59,4) : le nom de la complication garde 66 px pour 62,4.
- `ol.steps:not(.rev)>li>.txt>.stp-mks>.stp-mk{white-space:nowrap}` — un mot de tête est un atome ; il passe entier à
  la ligne vers le haut (A1202) ; `html.zw360 …>.stp-mk{letter-spacing:0}` (0 est sur l'échelle d'A1292) : « DOUBLE
  CONTRÔLE » tient dans sa colonne (157,6 px pour 162).

**Mesuré** : `audit-doctrine` « QUAI · texte agrandi » (8 tailles), « A1202 », « A1259 », « A1103 » : 17/17.

## Témoins mis à jour par ce chantier (hors des sections citées plus haut)

- `audit-doctrine` « la pastille d'un homonyme suit le périmètre » : les couleurs se lisent dans `--catcols` seul
  (`--catcols-n`, A1430, les redit).
- `audit-doctrine` A871-A873 et A1294 : ils encodaient l'état d'avant A1399 (chantier « moi ») et ne pouvaient pas
  tourner tant que `iaPgTete` levait (A1429) — la rangée de la voie dit « Claude · branchée » sans le modèle ; les
  consignes s'ouvrent depuis leur page (`[data-iapg="cons"]`).

## Non faits dans ce chantier, et pourquoi

- **D4** (documentation du design system, `design/ds/`, `build.mjs`, `GUIDELINES.md`) : la doc générée et ses contrôles
  sont confiés au chantier parallèle « contrat » ; `design/ds/` ne se committe pas ici. Seule la RÈGLE d'emploi des
  familles (D9) est écrite, dans `vendor/fonts/README.txt` et `check-fonts` (A1425) — à reprendre dans `GUIDELINES.md`
  par « contrat ».
- **D7** (renommer les tokens par famille) et **D8** (échelles de rayon, d'empilement, d'opacité, tailles d'affichage
  nommées) : c'est le contrat de tokens du `:root`, que « contrat » peut déplacer ou renommer ; deux chantiers qui
  renomment les mêmes 107 propriétés se défont l'un l'autre à la fusion. Aucun token n'a été ajouté ici.
- **D10** (primitives `.surface` / `.group` et un contrôle qui refuse une 54ᵉ carte ; commentaires retirés de la
  feuille servie) : la primitive et son contrôle sont un garde-fou de contrat (« contrat ») ; retirer les commentaires
  à la publication se ferait dans `release.sh`, qu'on ne touche pas.
- **I3, sortie animée des menus `.popmenu`** (laissée par A1342) — non faite, pour trois raisons mesurées :
  1. un menu fermé est RETIRÉ du DOM (`close` d'`openPickMenu` : `menu.remove()`), et 215 sélecteurs des harnais
     (6 fichiers) et 4 du code le repèrent à sa seule classe (`.popmenu`, `.popmenu [data-pickopt]`,
     `.catmenu.popmenu`, `[...querySelectorAll('.popmenu')].pop()`, `.ai-modal.on,.popmenu`) — une image fantôme qui
     garde la classe serait trouvée à la place du menu suivant pendant 150 ms (sous-menus « Plus › », menu rouvert) ;
  2. les commandes du menu sont des `data-*` lus par délégation : un fantôme qui les garde reste cliquable par un
     `querySelector(...).click()` ; qui les retire, ou qui change de classe, perd son dessin — 70 règles ne dessinent un
     menu que sous `.popmenu` et sous ses ancêtres (`html.zw…`, `html[data-theme]`, `.md-toolbar>`), si bien qu'un
     fantôme renommé, ou rangé dans une racine d'ombre, ne ressemble plus au menu au moment où il part ;
  3. figer le style calculé de chaque nœud (≈ 350 propriétés × jusqu'à 80 nœuds) au moment de fermer coûterait sur le
     chemin d'un menu de session (menu ⋯), sans ses pseudo-éléments.
  Faisable seulement avec un repérage changé partout (`.popmenu:not(.pm-out)` dans le code et les 215 sélecteurs), à
  valider par une passe complète des harnais — hors des limites de ce chantier.
