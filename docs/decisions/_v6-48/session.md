# Lot v6.48 — chantier « session » : l'audit design, en session

**Origine.** Quatrième audit design (v6.47), constats du domaine « session » : S1 S2 I1 S3 S4 K3 T3 S6 S5 G2 K4 K5 S7
G6 S8 S11 S13 I2 T7 E1 (et les constats fusionnés T2, T5, T6, G3, S9, S12). L'auteur : « OK go pour corriger
ABSOLUMENT TOUS les constats », y compris ceux qui rouvrent une décision — amendées ici. Pour S11, l'auteur a choisi la
version « sans le fil » de la maquette (`audit-design-4/s11/`). Mesures : Playwright, 390 × 844, 820 × 1180,
1440 × 900, clair et sombre, sur les deux aides d'exemple.

## A1314 — Le minuteur qu'un geste relance se tait dans la capsule (S2, T6)

**Constat** : après la coche de « Adrénaline IM », la capsule du téléphone montrait « RÉÉVAL. A… 04:59 » et
« Adrénaline IM dans 04:59 » — le même nombre deux fois, seconde après seconde (l'échéance du geste EST la fin du
minuteur qu'il relance), le nom du minuteur coupé (109 px demandés pour 81), le compte du geste disparu.

**Décision.** La règle de la liste de la Conduite (`cdLieTu`, A1204 § 1) vaut pour la capsule : en voie étroite
(`!railOn()`), le minuteur relancé par le PREMIER compteur se tait tant qu'il n'est ni échu ni en pause — seulement
quand l'échéance de ce compteur vient de CE minuteur (`gstNext` hors passage de boucle : `!gstStep`). La tuile du geste
(`.seg.cnt.cnt-nx.cnt-lie`) prend la largeur libérée (228 px au lieu de 102), redit le compte (« 1 · Adrénaline IM
dans ») et porte la barre du minuteur (`.seg-bar`, `data-segbar`, peinte au tick même sans carte du minuteur à l'écran).
Échu ou en pause, la cellule du minuteur revient, en ambre, comme avant (A1152). Le rappel du chevron ne compte pas le
minuteur tu. Rien ne change pour l'ACR (le cycle et le compteur disent deux choses). `updateRtStrip` : `cnLie`, terme
de `fitKey`, `chevLblOf`. Mesuré : « 1 · Adrénaline IM dans 04:58 », tuile 209 px, libellé 189/189 (rien de coupé).

**Non fait** : le nom du minuteur PRÊT (« ▸ RÉÉVAL. ADR… », T6) reste en capitales et s'ellipse quand le compteur voisin
ne peut pas rendre sa largeur (A970) ; passer la capsule en bas de casse est une autre décision de dessin.

## A1315 — Le registre est le mot le plus sûr à lire de la tête ; la case critique a une autre forme (S1, T2)

**Constat** : « CRITIQUE », « VIGILANCE » en 11 px / 600 — le plus petit texte du bloc (capitale de 7,5 minutes d'arc à
60 cm, 16 au minimum) ; les deux cases au même dessin, deux teintes à 1,41:1 l'une de l'autre.

**Décision** (amende A570 « une seule typographie », A1291 § 2 « la tête en 600 », lot v5.30 « bordure à épaisseur
constante ») : le mot de registre porte la classe `mk-reg` (`stepTxtHtml`) et passe à `--t-body` (13,5) en 800 ;
« Double contrôle », le moment et la vérification restent en 600 gris. La tête vit dans la réserve de la rangée
(0 px de hauteur), posée 2 px plus haut (`bottom:calc(100% - 27px)`). La case critique à faire a un trait de 4 px
(2,5 pour les autres) : la forme porte la différence, en plus de la couleur et du mot ; cochée, elle redevient la case
verte pleine.

## A1316 — L'anneau d'une case VIGILANCE a la teinte de son mot (K3, S9)

**Constat** : le mot en `--warn` (#7a5900 / #fbbf24), l'anneau en `--warn-line` (#b45309) dans les deux thèmes : la nuit
3,14:1 sur la carte (le mot 9,45:1), le jour plus près du rouge (ΔE 0,089) que de son propre mot.

**Décision** (prolonge le lot v5.30, amende la seule couleur de l'anneau) : token dédié `--warn-ring`, #96690a le jour
(teinte 78°, 4,86:1 sur blanc, ΔE 0,136 du rouge), `var(--warn)` la nuit (9,45:1) ; redéclaré dans le bloc
d'impression. `--warn-line` garde ses autres emplois (filet de l'alarme, losange de décision) et sa valeur.

## A1317 — Plus de césure en plein mot dans les étapes et les titres de bloc (S3, T5)

**Constat** : `hyphens:auto` coupait « antéro-la- / térale », « réfrac- / taire », « relâ- / chement » : trois mots
coupés sur neuf libellés des deux premiers écrans.

**Décision** (amende A405 et A465 pour ces surfaces) : `ol.steps li .txt` (et sa précision `.stp-r`), `.ftxt`,
`.fold-card .fs-i` : `hyphens:manual`, `overflow-wrap:break-word` en filet, `text-wrap:pretty` (pas d'orphelin) ;
`.ov-t` et `.pk-t` : `hyphens:manual`, `text-wrap:balance`. Le quai et la capsule gardent leur césure (largeur
contrainte, A405). Mesuré : « antéro- / latérale » se coupe à son trait d'union, « si possible » ne reste plus seul.

## A1318 — Au téléphone, le compte « n/N étapes » rejoint la ligne du fil (S4, G3)

**Constat** : une ligne de 17 px pour « 0/12 étapes » ; le pied du bloc (« Continuer ») finissait à 798, le quai
commence à 778.

**Décision** (étend A1213, amende A1206 § 5 « le compte passe dessous ») : sous `zw700`, `.ov-prog.has-fil` ne passe
plus à la ligne, `.fil` en `display:contents`, le compte avant la porte « Tout voir » ; 8 px sous la capsule au lieu de
12, 4 px au-dessus de la carte. Seul le fil cède (il défile, A1222). Mesuré : carte de 215 à 190, pied à 775 (quai 778).
La bande plus courte révélait un écart d'échelle de `filIciVoir` sous le réglage de taille (boîtes mesurées agrandies,
`scrollLeft` non) : à 320 px et 130 %, « ici » sortait à gauche de 23 px — les mesures sont ramenées à l'échelle de la
bande (rapport `getBoundingClientRect().width / offsetWidth`, règle 10).

## A1319 — La nuit, « ＋ 1 choc » garde le bleu de l'action (K4)

**Décision** : la règle sombre qui passait `:is(.rt-dock.cd,.cdv) .gst .cn-btn.gst-go` à `--sys-ink` est retirée ; le
contour et le mot restent `--act` (7,66:1 sur la carte sombre). Règle 8 : bleu, l'action.

## A1320 — Le creux de « Horodater » se voit sur le verre clair (K5)

**Décision** (amende A518 pour `--sys-key`, garde A510 « creux neutre ») : sur les barres claires, `--sys-key` passe de
7 % à 16 % d'encre (1,39:1 sur le verre au lieu de 1,15:1 ; texte dessus 12,7:1). Thème sombre inchangé. Le segment de
compteur de la capsule (`--sys-2`) n'est pas changé.

## A1321 — La feuille du quai est opaque, sa suite se signale, ses pastilles se lisent d'un trait (S5)

**Constat** : 380 px de verre à 90 % laissaient lire le bloc en gras sous les pastilles ; 505 px de contenu pour 380, la
dernière pastille tranchée net ; six pastilles de six largeurs en 12 px.

**Décision** (amende A518 pour la seule `.ds-card`) : en thème clair `#dockSheet .ds-card` prend `--sys:var(--work)`,
sans flou ; un fondu collant de 24 px au bas (`::after`, inerte — `PE_MAX` de `check-anim` passe à 30) ; les pastilles
(`.ds-chip`) en rangées pleine largeur, 15 px. Capsule et quai gardent le verre.

## A1322 — « Reprendre » en contour tant que la complication n'est pas traitée (S6)

**Constat** : à l'ouverture d'une complication, « Reprendre : Mesures immédiates » était le seul aplat bleu de la carte,
au-dessus du salbutamol — partout ailleurs le bleu plein veut dire « c'est fait, on avance ».

**Décision** (amende la matière du lot v5.30 / J146, garde la place et le libellé) : `cxBackHtml(f,seq,tip,fait)` pose
`cx-att` (contour 1,5 px `--act`, fond transparent) tant qu'il reste une étape, `okay` (plein) quand tout est coché ;
`ovAfterCheck` bascule les deux classes à la coche, sans re-rendu. La flèche de fin « → » part (une seule flèche, celle
du retour) : le libellé tient sur une ligne, 44 px dans les deux états. Un bloc de décision (sans étapes) reste plein.

## A1323 — Aucun libellé d'action ni d'échéance de la Conduite ne dépend d'une ellipse (S7, G6)

**Constat** : « RELANCEF » (94 px pour 88, carte de 176 px dans une grille dont la seconde colonne est vide) ;
« Analyse du rythme da… » (163 pour 158) dans la Conduite de la colonne ; « Parco… » (57 pour 46).

**Décision** (prolonge A1204 § 1, A1179, A1294 § 4 ; amende C127 pour le titre du parcours) :
`.rt-dock.cd .rt-grid>.tmcard:only-child` prend la rangée ; « Relancer » d'un échu en casse de phrase 15/700 dans la
Conduite ; dans `.cdv`, `.tm-avant` passe sur sa ligne sous « CYCLE n », sans « · » ; `.rail-sec:has(.rail-lad)
.rail-title` ne s'ellipse plus (`flex:none`) — la position courante, en queue, cède. Mesuré : carte 362 px, bouton
276 px ; « Analyse du rythme dans » 227/227 ; « Parcours » 57/57.

**Non fait (G6, seconde moitié)** : la bande de la capsule de la tablette (105 px de chrono dans une rangée de 80) — le
constat propose deux pistes « à dessiner » (capsule dans l'en-tête dès que le titre laisse 140 px, ou colonne remontée
à la hauteur de la capsule) et note que la première contredit A354 (« tablettes comprises, la capsule reste sous
l'en-tête ») : la forme est à choisir par l'auteur sur maquette.

## A1324 — Les colonnes latérales descendent jusqu'au bas de la fenêtre et s'effacent (S8)

**Constat** : `.read-side` retranchait `--dock-h` de sa hauteur alors que le quai ne couvre que la colonne centrale :
86 à 93 px vides sous elle, la carte « Jalons » et un interrupteur coupés net.

**Décision** (amende A369 pour la réserve du quai ; la hauteur reste FIXE, ce que A369 voulait) : hauteur
`100dvh / zf − stick-top − 20px`, fondu de 28 px (`mask-image`, comme A1167), rembourrage bas de 28 px pour que la fin
du contenu sorte du fondu. Mesuré : colonne jusqu'à 888 / 900 au bureau, 1164 / 1180 sur tablette.

## A1325 — Le voile du quai à toutes les largeurs (G2)

**Constat** : au bureau et sur tablette le quai est une barre flottante de la colonne centrale ; le bloc se lisait
dessous et autour (liseré, « REMPLISSAGE : IV », la carte suivante ; avant la session, « (adaptez à votre
établissement) »).

**Décision** (amende A1167 « téléphone debout seulement ») : au-delà de 780 px, `#sessionDock::before` reprend le même
dégradé, borné aux marges de `.sd-in` (mêmes paliers que la géométrie du quai, `--col-orient`, `--col-state`,
`body.sv-fold`), 24 px au-dessus du quai ; inerte (hérite du quai), immobile, hors `zlat`. Mesuré : voile de 280 à 1080
au bureau, de 20 à 500 sur tablette, aligné au pixel sur `.sd-in`.

## A1326 — La touche verte qui ramène à une complication dit « Retour » (S13)

**Décision** (amende A1208, au nom d'A520 et A1086 : jamais un libellé réduit au glyphe) : hors tronc, `allBtnSync`
écrit « ⚡ Retour » (« Retour » seul sous `zw360`) ; le vert et le nom accessible (« Revenir à Bronchospasme
réfractaire ») ne changent pas. Mesuré : 56 px de mot dans une touche de 79.

## A1327 — L'échéance dépassée se voit à l'ouverture d'une aide ou d'un protocole (E1)

**Constat** : `body:is(.view-read,.view-pread) .read-meta :is(.tag,.status-tag,.card-date)` (gris, 500) battait
`.card-date.stale` par sa spécificité : une validation de 03/2022 se lisait comme une date à jour.

**Décision** (répare un effet de bord d'A960 / A1291 § 4 ; dessin d'A702) : dans `.read-meta`, l'échéance dépassée
(`reviewDue`) s'écrit « △ À revérifier 01/03/2022 » (`fmtDateShort`, la phrase entière en `title`), `--warn`, 700,
glyphe et mot ; la date en chasse fixe (`.rv-d`). Une date à jour reste « Validation : … » en gris.

## A1328 — Le titre de « Tout voir » est le nom de l'aide (T7)

**Décision** (amende A977 pour le libellé) : `#planModalTitle` montre le seul nom (`#pmName`), sur deux lignes au plus
(`.pm-ttl` : `-webkit-line-clamp:2`, interligne 1,2) ; « Tout voir — » / « Page — » passe dans `#pmPre`, en
`sr-only` : le nom accessible de la fenêtre (`aria-labelledby`) ne change pas. Mesuré : le nom entier en deux lignes
de 279 px.

## A1329 — Hors du téléphone, le bloc en cours monte d'un cran de l'échelle (T3)

**Constat** : 17,5 px aux trois formats ; à 80 cm (tablette posée, équipe autour), 10,4 minutes d'arc.

**Décision** (amende A345 pour la VALEUR du corps, garde le corps unique et la colonne unique) : au-dessus du palier
`zw700` (classe, pas une media query), dans `.ov-block.cur` : libellé `--t-step-l` (21), précision `--t-step` (17,5),
titre `--t-val` (24), minuteur lié 15, case 40 px (filet et tête recalés à 64 px). Le réglage « Taille du texte »
s'applique par-dessus.

## A1330 — « Tout voir » au téléphone, sans le fil (S11)

**Constat** : barre, capsule, fil, sélecteur, champ, barre de zoom : la Page commençait à 370 px (43,8 % de l'écran).

**Décision** (choix de l'auteur « sans le fil » ; amende A1206 § 5 « en Tout voir, le fil au-dessus du sélecteur », et
A979 pour la place du champ) : sous `zw700`, en session —
- le fil s'efface (`.sv-wrap>.fil`) : les trois vues montrent déjà « ici », la touche verte « Bloc n » ramène au bloc ;
- la recherche devient une loupe au bout du sélecteur (`.at-row`, `.at-find`, `[data-svfind]`) ; un toucher déplie le
  champ À LA PLACE du sélecteur (`.sv-wrap.sv-find`, `_svFind`, transitoire) ; vide et quitté, ou Échap, le sélecteur
  revient ; une requête en cours rouvre le champ ; au-delà de `zw700` la loupe ne se montre pas ;
- les commandes de zoom (− · % · + · Largeur, ordre d'A1078) flottent en pastille au-dessus du quai
  (`bottom:calc(var(--dock-h) + 8px)`), la feuille garde 64 px en bas ; clavier ouvert, elles rentrent dans le flux ;
- la Page reste ouverte à 100 % (A1215).
Mesuré : la Page commence à 210 px au lieu de 370 (+160 px).

## A1331 — Un vocabulaire d'appui (I1)

**Constat** : 49 contrôles sur 100 ne changeaient rien sous `:active` ; seul retour, le flash cyan du navigateur ; au
bureau 142 sur 160 avaient un appui égal au survol.

**Décision** (étend A1220, teinte d'A914) : instantané à l'aller (`transition:none`). Une rangée (étape, tête de bloc,
pliable, rangée de menu et de liste : `ol.steps li`, `.conf-head`, `.ov-tgl`, `.mm-row`, `.hc-row`, `.eso-row`,
`.ctg-row`, `.atyp-link`, repères du bloc `.pb-head` et `.pb-row`, rangée d'accueil par `:has(.card-open:active)`) se teinte en `--amb-2`, la case d'étape se
resserre à `scale(.92)` ; un bouton plein ou une pastille (`.cont-rest`, `.blk-ver`, `.pg-btn`, `.ctg-f`, `.seg-btn`,
`.hdr-pl`, pastille d'historique du fil `.fil-h`, commandes de la Conduite `.cn-btn`, `.tm-btn`, `.tm-metro`, `.cdv-full`, `.at-find`) s'assombrit
(`brightness(.93)`) ; un onglet du dock se resserre (`scale(.96)`). `-webkit-tap-highlight-color:transparent` sur ces
seuls contrôles. Au pointeur fin, un cran de plus que le survol (`brightness(.96)`). Le survol n'est pas touché (I5,
chantier matière).
Témoin `audit-survol` (section « appui en session », Chromium : `:active` forcé par CDP) : en session au téléphone, chaque
contrôle du bloc en cours, du fil, de la capsule et du quai change au moins une propriété, sans surbrillance du
navigateur — 18/18 ; vérifié capable d'échouer (sans les repères et la pastille d'historique : 4 muets).

## A1332 — L'anneau de focus de base (I2)

**Décision** (complète A237, A914) : `:where(button,a[href],summary,select,[tabindex]:not([tabindex="-1"]),[role=button]):focus-visible`
— 2 px `--act`, décalage 2 px, spécificité nulle : toute règle écrite gagne, tout contrôle neuf naît avec l'anneau ;
sur la Conduite la nuit, `--sys-ink`. Mesuré sous de vraies touches Tab au bureau (ACR, Conduite de la colonne) :
29 contrôles, 0 anneau du navigateur, clair et sombre.

## A1333 — non attribué
