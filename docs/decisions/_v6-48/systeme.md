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
