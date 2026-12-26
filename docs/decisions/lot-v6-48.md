# Lot v6.48 — Le quatrième audit design corrigé en entier, et le contrat de design

**Origine.** Quatrième audit design (17/12/2026) : 105 constats mesurés sur 58 écrans, trois formats, clair et sombre
(artefact « Audit design 4 »). L'auteur : « OK go pour corriger absolument tous les constats », y compris les 17 qui
rouvraient une décision écrite ; pour S11, il a choisi « Sans le fil (+160 px) ». Et : « comment mettre des garde-fous
pour qu'il y ait une unicité du design […] même si le design change fondamentalement un jour » — réponse : le contrat
de design (A1450-A1456).

Le lot a été fait en neuf chantiers (six en parallèle, puis système, contrat, et la fusion rendue verte) ; chaque
chantier garde ci-dessous sa partie. Numéros attribués : A1314-A1332, A1334-A1351, A1354-A1370, A1374-A1391,
A1394-A1408, A1414-A1419, A1424-A1431, A1450-A1456, A1460. Non attribués : A1333, A1352-A1353, A1371-A1373,
A1392-A1393, A1409-A1413, A1420-A1423, A1432-A1449, A1457-A1459.


# Chantier « session » : l'audit design, en session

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


# Chantier « matière » : les échelles de la matière

**Origine.** Audit design du 17/12/2026 (constats K1, K2, K6-K13, I3-I7, D6, G12, G13 du chantier « matière »), mesuré au
téléphone (390 × 844), sur tablette (820 × 1180) et au bureau (1440 × 900), clair et sombre. L'auteur : « OK go pour
corriger ABSOLUMENT TOUS les constats », y compris ceux qui rouvrent une décision (K1, K13, I4) : chaque décision amendée
l'est ci-dessous, par écrit. Ce chantier pose les ÉCHELLES de la matière — une rampe de gris par thème, quatre niveaux
d'élévation, un dessin de carte, le verre, le mouvement des images clés, un plancher de survol — par des tokens déclarés
une fois, et les garde-fous qui les tiennent. Les états d'appui (I1) sont du chantier « session ».

Les mesures « après » sont prises sur l'application réelle par une sonde Playwright (styles calculés, deux thèmes, trois
formats) et par `audit-survol` (survol réel, fonds composés).

## A1334 — Un seul dessin de carte : un filet la nuit, des séparateurs qui se voient, deux niveaux le jour

**Constat K1** : la nuit, trois filets de carte coexistaient — `--work-line` #667080 à 3,15:1 sur la carte (145 cartes),
`--line-strong` #2c313a à 1,21:1 (cartes de la Conduite) et `--line` #1c1f25 à 1,05:1 (43 séparateurs invisibles) ;
le cadre décoratif (3,15:1) se confondait avec le bord d'une case (`--ctl-line`, 3,33:1, ΔE OKLab 0,015), et six cadres
clairs entouraient le bloc en cours, dont le bord bleu n'était plus le seul trait fort.

**Décision.**
- Nuit : `--work-line` #39414c (1,53:1 sur la carte, 1,86:1 sur la page), `--line` #2c313a (1,21:1 sur la carte).
  Le seuil de 3:1 reste à ce qui se vise (`--ctl-line`, inchangé — C2).
- Le même filet pour toutes les cartes : `.tmcard`, `.gst`, `.local`, `.cd-back`, `.cdv-full`, `.cdx-ro`, le métronome
  de la Conduite (`:is(.cd-foot,.cdv-met) .tm-metro`), `.cont-rest` au repos la nuit, les tuiles épinglées
  (`.dir-book.pinned .dir-row`, anneau interne) et `.hc-cat`.

**Après** (sonde, 390/820/1440, sombre) : `.tmcard`, `.gst`, `.local`, `.cont-rest` bordés de rgb(57,65,76) partout ;
le bord bleu du bloc en cours est le seul trait au-dessus de 3:1.

**Constat K2** (même décision, le jour) : la même carte blanche était dessinée de sept façons — filet #ededed avec ou
sans ombre, aucun bord (tuiles « Accès direct »), anneau #e3e6ea (« Par catégorie »), filet #c3ccd6 (cartes de la
Conduite, 1,62:1 à côté d'un bloc à 1,07:1), fond #fafafb. **Décision, jour** : deux niveaux seulement. Carte posée :
fond `--work`, filet opaque `--work-line` #dfe3e8 (1,18:1 sur la page, au lieu d'un noir à 8 %, gris sans teinte) et
ombre de contact `--shadow-work` (A1338) — `.tmcard`, `.gst`, `.local`, cartes de la Conduite
(`:is(.rt-dock.cd,.cdv) :is(.tmcard,.gst)`, qui quittent `--line-strong`), tuiles épinglées et `.hc-cat` (anneau interne
plus ombre, aucune géométrie ne bouge), `.acct-card`, `.le-grp`, `.eso-grp`, `.pre-rows`, `.rt-gl`, `.set-row`. Objet
flottant : `--shadow-float`, inchangé. Le bloc en cours garde son bord bleu et `--shadow-cur`. **Après** (sonde, 820 et
1440, clair) : `.tmcard`, `.gst`, `.local` bordés de rgb(223,227,232) avec 0 1px 2px à 5 %.

**Amende** doctrine-css.md **C5** (v5.6, variante C) sur la valeur du filet seulement : la matière à 1,22:1 tient ; le
filet de carte passe de 3,15 à 1,53:1, la nuit, parce que les cartes se comptent aussi par leur matière et que le
3:1 appartient à ce qui se touche.

## A1335 — La rampe des gris : neuf pas par thème, tenus par `check-tokens`

**Constat K10** : 18 neutres rendus le jour, 24 la nuit ; des gris sans teinte (#ededed, nés de transparences noires) à
côté de la famille bleutée à 255° ; deux filets sur une même carte à ΔE 0,023 ; la nuit, `--line` (L 0,24) plus sombre
que la carte qui le porte (L 0,26).

**Décision.** Neuf pas nommés par thème, tous sur la teinte 255° :
- jour : #ffffff (carte), #f4f5f7 (page), #eceef1 (creux), #dfe3e8 (filet), #c3ccd6 (filet fort), #828c98 (contrôle),
  #5b6472, #1d232b, #14181d (encres et matière système) ;
- nuit, la luminance monte avec l'élévation : #0d0f13 (page), #14181e (creux), #1e232b (carte), #2c313a (filet),
  #39414c (bord de carte), #333b47 (système), #6b7480 (contrôle), #9aa5b3, #e6eaf0 (encres).

Valeurs ramenées sur la rampe : jour `--work-line` rgba(20,24,29,.08) → #dfe3e8 (le filet devient opaque, de la
famille), `--line` #e3e6ea → #dfe3e8, `--ink-3` #a3abb6 → #828c98 (le pas « contrôle » : `--ink-3` est un décor,
3,41:1 au lieu de 2,3:1), `--sys-hi` #2b333e → #2c313a, `--ctl-sys` #6a7381 → #6b7480 ; nuit `--amb-2` → #14181e,
`--line` → #2c313a, `--ink-3` → #6b7480, `--hover-dk` → #2c313a (A1340). La copie des tokens du jour pour
l'impression suit.

**Garde-fou** : `check-tokens`, quatrième sens — tout token déclaré par un hex neutre (r ≤ g ≤ b, écart ≤ 40) est un pas
de la rampe de son thème (`:root` → jour, sauf la matière système `--sys…`/`--on-sys…`/`--ctl-sys` qui lit l'une ou
l'autre ; thème sombre → nuit ; ailleurs, l'une ou l'autre). Hors gris : `--primary…` (registre) et `--accent` (choisi).
Exemptions nommées, avec leur raison : nuit `--sys-hi` et `--sys-edge`/`--ctl-sys` (crans de la matière système
éclaircie, 3:1 tenu sur #333b47 que #6b7480 ne tient pas), `--sys-ink-2` du volet de nuit (#c0c8d3, mesuré N1).
Vérifié capable d'échouer : `--line:#e3e6ea` réintroduit → rouge (deux déclarations, `:root` et la copie d'impression).

## A1336 — La nuit, le vert à la saturation des autres registres

**Constat K12** : en OKLCH, le vert de nuit #4ade80 (C 0,182) avait plus du double de la saturation du bleu (C 0,082) ;
la touche verte du quai était l'objet le plus lumineux de l'écran après le texte, devant le rouge.

**Décision.** `--ok-sys` et `--ok-rgb` de nuit vers oklch(0,80 0,14 152) ≈ #6fd596 (8,74:1 sur la carte). Rouge et
ambre inchangés. La valeur a été choisie sur l'écran de session (le constat demandait une validation à l'œil) : elle
garde le vert franc de « ● SESSION » et de la touche de retour, sans l'éblouissement.

## A1337 — Le verre : opaque en session, assumé à 80 % sur les onglets

**Constat K13** : `--glass` (carte à 90 %, flou 24 px, saturation 1,6) ne laissait passer que 2 % de ce qui défile
dessous (pixel 254 sur la page, 249 sur un aplat noir) : on payait un flou recalculé à chaque défilement, en pleine
session, pour un effet invisible.

**Décision** (issue A + B du constat).
- Session, thème clair : la capsule, le quai, le volet de la Conduite (`#cbTimers`, `.sd-in`, `.ds-card`, `.rt-dock`)
  prennent la matière de travail opaque (`--sys:var(--work)` dans leur contexte clair), leur filet et `--shadow-float` ;
  `backdrop-filter` et ses replis (`@supports`, `prefers-reduced-transparency`) sont retirés pour eux.
- Hors session : la barre d'onglets et la rangée collée gardent le verre, assumé à 80 % (`--glass`) — aucun texte de
  registre n'y est en jeu, donc la mesure d'A510 (« ● SESSION » à 3,4:1 sous 90 %) ne s'y applique pas.

**Après** : `#sessionDock .sd-in` et `#cbTimers`, clair, fond rgb(255,255,255), `backdrop-filter: none` aux trois
formats (avant : rgba 90 % et `blur(24px) saturate(1.6)`).

**Amende** **A503** (verre clair de la capsule et du quai) et **A510 § 1** (90 % et repli opaque) : le repli opaque
devient la règle en session ; **A517** et **A518** pour la matière du volet de la Conduite. Forme non reproposée : le
verre à 78 % sur le quai (A510).

## A1338 — Quatre niveaux d'élévation, une encre, tenus par `check-echelles`

**Constat K11** : six ombres portées, deux encres (rgba(20,24,29) et noir pur) ; un menu (20 %) pesait moins qu'une
feuille (26 %) ; `--shadow-work` (0 6px 24px à 6 %) portée par 234 objets dont 134 petits boutons, invisible sur la page.

**Décision.**
1. posé (carte) : `--shadow-work` = 0 1px 2px rgba(20,24,29,.05) ;
2. flottant (quai, capsule, onglets, boutons ronds) : `--shadow-float`, inchangé ;
3. déroulant : `--shadow-menu` = 0 8px 28px rgba(20,24,29,.18) ;
4. fenêtre et feuille : `--shadow-dlg` = 0 12px 40px rgba(20,24,29,.26), `--shadow-up` (0 -12px 32px, même densité).
`--shadow-cur` reste l'exception nommée du bloc en cours. La nuit reste sans ombre (`none`). Les boutons posés dans
une carte ne portent plus d'ombre (`:is(.ai-card,.acct-card,.ed-card,.stg-card,.blk,.ov-block,.fold-card,.set-row,
.le-grp,.sess-row,.coll-head,.rt-gl,.local,.ref-toc,.pre-flow) :is(.btn,.ed-ic,.fz){box-shadow:none}`) ; `.ds-card`
prend `--shadow-up`, `.pdf-page` `--shadow-work`.

**Garde-fou** : `check-echelles` — toute ombre portée (flou > 0, hors `inset`) s'écrit par un token `--shadow-*`, et ces
tokens n'ont qu'une encre, rgba(20,24,29,…). Exemption nommée : l'alarme (`.alert-toast` et son pouls), ombre ambrée de
son registre. Vérifié capable d'échouer : `.pdf-page{box-shadow:0 4px 12px …}` et `--shadow-menu` en noir → deux rouges.

## A1339 — La nuit, la sélection se voit

**Constat K8** : `--primary-soft` de nuit #12263f faisait 1,03:1 avec la carte : « où suis-je » ne tenait qu'à une
nuance de bleu sombre.

**Décision.** Nuit : `--primary-soft` #1b3a63 (1,38:1 sur la carte, `--act` dessus 5,56:1), `--primary-100` #24497a,
`--primary-200` #355f92 (leurs pas de survol décalés d'autant). Le principe de la v5.6 (« l'écart par le bleu, pas par
la lumière ») tient : la teinte reste un bleu.

## A1340 — Le survol de nuit sur la rampe

`--hover-dk` (survol des rangées de nuit) prend le pas « filet » #2c313a de la rampe (A1335), au lieu d'une valeur
hors rampe ; écart mesuré au survol par `audit-survol` (A1349).

## A1341 — Une fenêtre, une ombre

**Constat I7** : à 1440 px, sur 37 fenêtres `.ai-modal`, 14 portaient `--shadow-dlg`, 19 l'ombre de travail (0 6px 24px)
et 3 (`#stepSetModal`, `#tmSetModal`, `#miModal`) `--shadow-up`, l'ombre d'une feuille ancrée en bas — projetée vers le
haut sous une carte centrée.

**Décision.** `.ai-card` porte `--shadow-dlg` ; au-dessus de 780 px, les trois feuilles centrées aussi (même condition
que leur rayon complet). `--shadow-up` reste la matière des feuilles du téléphone et du quai.

**Après** (sonde) : tablette et bureau, 36 fenêtres sur 37 à `--shadow-dlg` (la 37ᵉ, plein écran, sans ombre) ;
téléphone, 7 feuilles à `--shadow-up`, 29 fenêtres à `--shadow-dlg`.

## A1342 — Une feuille du bas arrive du bas, et une fenêtre sort

**Constat I3** : la feuille « Créer » jouait `riseIn` (celle d'une fenêtre centrée), le menu ⋯ en feuille `menuIn` (qui
la faisait descendre de 4 px), « Choisir la catégorie » rien ; aucune image clé de sortie : feuille et voile retirés
d'un coup.

**Décision.**
- `@keyframes sheetIn{from{transform:translateY(100%)}}` pour toute feuille du bas : `.popmenu.sheet`, et au téléphone
  la carte d'une `.ai-modal` rendue en feuille (hors `.pdf-modal`, `.dlg-confirm`, `.dlg-center`, `.sheet-full`), en
  `--dur-3`, `--ease-out`, sans fondu de la carte ; le voile en fondu (`veilIn`, `--dur-2`). Au bureau, `riseIn`
  (`--dur-2`) et `menuIn` (`--dur-1`) restent.
- Une fenêtre SORT : fermer reste immédiat (la classe `on` part, le focus est rendu, le fond déverrouillé, le retour
  système suit) ; une image inerte (`.aim-out`, `inert`, `pointer-events:none`) glisse vers le bas (`sheetOut`) ou
  s'efface (`veilOut`) en `--dur-2`, puis la classe tombe (`_modalSortie`, appelée par l'observateur des fenêtres).
  Jamais pour la visionneuse PDF ni sous `prefers-reduced-motion`.
- `check-anim` : le cliquet `pointer-events:none` passe à 30 (la fenêtre qui sort laisse passer le toucher — l'inverse
  d'un voile bloquant).

**Laissé** : la sortie des menus `.popmenu` (retirés du DOM à la fermeture, et repérés par leur classe par le code et
les harnais) — une image fantôme y demanderait de changer le repérage partout ; entrée faite, sortie non.

**Amende** le commentaire « Micro-animations (v4.3.2) » et **ON ANIME LA COMPOSITION** (conventions-de-code) : il y a
désormais une animation de sortie, des fenêtres seulement, qui ne retient rien.

## A1343 — L'échelle du mouvement couvre les images clés

**Constat I4** : 40 transitions sur l'échelle mais 20 sans courbe (« ease » du navigateur) ; 32 durées et 9 courbes
d'animations, `cbIn` jouée à 140, 160, 220, 250 et 300 ms.

**Décision.** Toute animation d'entrée ou de sortie prend une durée `--dur-1` (pastilles, surlignage), `--dur-2` (menus,
capsule, coche, toast, voile) ou `--dur-3` (feuilles, bascules de vue), et la courbe `--ease-out`, ou `--ease-pop` pour
ce qui rebondit (`pop`, `exoPop`). Les 37 transitions sans courbe reçoivent `--ease-out`. Restent exemptées PAR LEUR NOM
les animations qui suivent une horloge ou qui alertent : `alarmPulse`, `sd-ring`, `spin`, `accSpin`, `accPulse`,
`bootLate`, `cdBeat`, `tLife`, `holdfill`, `sldot`, `pulse`, `toastPulse`, `fl`, `sf`, `foldSpot`, `revFl`, `moOpen`,
`wtOk`, `ovBump`, `grabWake`.

**Garde-fou** : `check-motion` étendu — une transition nomme une durée ET une courbe de l'échelle ; une animation hors
liste des signaux nomme `var(--dur-N)` et `var(--ease-out|pop)` (un `animation-duration` isolé se résout par le nom de
la règle du même sélecteur). Vérifié capable d'échouer : `capIn` à `.14s` → 4 fautes ; une transition sans courbe → 1.

**Amende** **A1087**, qui laissait les images clés hors échelle (« leur durée appartient à leur dessin ») : pour les
entrées et les sorties, non ; pour les signaux d'horloge et d'alerte, oui.

## A1344 — L'épingle sans registre

**Constat K9** : `.pinbtn.on` prenait `--warn` (#7a5900, un brun), la couleur exacte de « VIGILANCE ».

**Décision.** Allumée en `--ink-2` pleine (5,98:1), éteinte en contour : l'état est porté par le plein et le vide. Règle 8
appliquée (ce qui ne demande rien n'a pas de couleur).

## A1345 — La nuit, la pastille de catégorie éclaircie

**Constat K6** : la pastille `.cat-dot` gardait la nuit la couleur pensée pour le blanc (Urgences #7a2f6b à 1,84:1).

**Décision.** `html[data-theme="dark"] .cat-dot:not(.cat-multi){background:color-mix(in oklab,var(--catcol,…) 55%,
var(--ink))}` — la couleur passe par `--catcol`, la couleur enregistrée n'est jamais réécrite (A314, A408). La pastille
multi-catégorie (`.cat-multi`, un dégradé de plusieurs couleurs) n'est pas couverte.

## A1346 — Des rayons concentriques

**Constat G12** : pastille du segmenté à 10 px dans un contenant de 12 px rembourré de 4 (attendu 8) ; tuiles de la
capsule à 12 dans 14 rembourré de 6 ; étiquette « Ctrl K » à 8 dans un champ de 12 ; la carte du texte d'un protocole
à 12 px sans ombre sous un sommaire à 14 px avec ombre.

**Décision.** Rayon intérieur = rayon extérieur moins le rembourrage, sur l'échelle de `check-radius` : `.seg-pill` et
`#cbTimers .seg` à `--r-1` (8), `.dock-kbd` à 3 px ; `.ref-main .md-body` à `--r-4`, filet `--work-line` et
`--shadow-work`, comme le sommaire.

## A1347 — Les filets des listes groupées partent du texte et s'arrêtent au retrait

**Constat G13** : cinq arrêts différents (du texte au bord, pleine largeur, en retrait des deux côtés…).

**Décision.** Le filet part de l'axe du texte et s'arrête à 16 px du bord droit de la carte : `.dir-book .dir-row`,
`.hc-row`, `.ctg-row`, `.hc-open` (`right 16px bottom` / `calc(100% - 32px)`, 56 px avec un avatar) ; la structure de
l'éditeur (`.eso-row`) passe d'un `border-top` pleine largeur à un filet peint de 16 px à 16 px. Le dégradé d'A913 reste
là où il sert le survol.

## A1348 — La notification flottante dans la famille flottante

**Constat I6** : seul rectangle à coins de 8 px dans une interface de pilules, graisse 400 (que Manrope n'a pas), barre
de vie de 3 px sur toute la largeur, durée fixe de 4 500 ms.

**Décision.** `.toast` : rayon 999 px sur une ligne, `--r-4` sur plusieurs (`.toast.multi`, posée par `toast()` après
mesure), graisse 600, rembourrage 12 px 20 px, sans bord le jour (bord `--sys-line` la nuit) ; `.t-life` rentrée de 20 px,
2 px, arrondie, opacité .35. Durée par défaut proportionnelle : 2 500 ms + 60 ms par caractère, bornée à 8 000 ms. Règle
11 (aucun toast en session) et A553 (un accusé remplace le précédent) inchangées.

**Après** (sonde, trois formats, deux thèmes) : rayon 999 px, graisse 600, rembourrage 12 px 20 px, bord 0 le jour.

## A1349 — Un plancher de survol, tenu par `audit-survol`

**Constat I5** : le survol existait mais ne se voyait pas sur une dizaine de contrôles (« Horodater » 1,02, rangées de
la structure 1,07, « Créer » et « Sélectionner » 1,08…), et rien ne bougeait sur les commandes de la Conduite.

**Mesuré avant** (`audit-survol`, bureau clair, v6.47 + rampe) : Accueil — « Créer » 1,08, « Affichage », « Sélectionner »
1,08, intitulés « SMUR », « Urgences » du répertoire 1,07 ; écran d'une aide — titres de la Page 1,07 ; session —
capsule 1,07, « Horodater » 1,02, « Relire à voix haute » 1,08, titre du bloc courant 1,03 ; éditeur d'aide — croix
« Supprimer la ligne » 1,04, rangées de la structure 1,07 ; ne répondaient pas : « Démarrer » du cycle, « ＋ 1 choc »,
« ＋ 1 dose », métronome.

**Décision.**
- Le fond survolé, composé sur ce qui le porte, s'écarte du repos d'un rapport de luminance de **1,10** au moins, dans
  les deux thèmes. Le constat proposait 1,12 : 1,10 est le plus petit pas de la rampe (`--amb-2` → `--line`, 1,11) ; un
  plancher plus haut forcerait des gris hors rampe (A1335), et tous les contrôles relevés (1,02 à 1,08) restent dessous.
- Une rangée ou un bouton posé sur la PAGE (`--amb`) prend le cran suivant, `--line` (1,18:1) : `.dir-lt`, `.pf-tg`
  (et `--primary-100` sur le bloc courant), `.eds-row` (structure de l'éditeur), `.hdr-new` de l'accueil, la capsule
  de l'en-tête. Les boutons gris (`.rang-btn`, `.sel-tog`, « Relire à voix haute ») gardent `--line` sur leur aplat
  `--amb-2`, qui passe le plancher avec le `--line` de la rampe (1,11).
- La croix d'un champ de recherche (`.srch-x`) prend `--line` (1,07 → au-dessus du plancher).
- La croix de suppression (`.ed-ic.del`) : le rouge à 22 % sur la carte et le bord `--crit-line`. Sur une carte, `--amb-2`
  reste la teinte de la famille.
- « Horodater » monte d'un cran sur son propre aplat : nouveau token `--sys-key-hi` (blanc 18 % sur la matière système,
  22 % la nuit, encre 14 % dans le contexte clair de la session) — le survol générique `--sys-2` était plus clair que
  son repos.
- « Démarrer » du cycle, « ＋ 1 … » et le métronome : `filter:brightness(.94)` le jour, `1.15` la nuit — le vocabulaire
  de « Démarrer » de session.
- Le fil de session (A1206), sur tablette et au bureau, répond au survol : une case `.fil-p` éclaire sa forme `.fil-d`
  de `--amb-2` (la case « ici », un éclat de son aplat, `brightness(.94)` / `1.15`) ; `button.fil-h` (hors état ouvert) et
  `.fil-all`, gris, montent à `--line`. Le schéma sous le sommaire de l'éditeur (`.eso-fp .fp-tgl`) est posé sur la page :
  `--line`. La rangée des remarques (`.eso-rev>.eso-row`), sur l'aplat ambré, prend l'ambre un cran plus fort
  (`color-mix(in oklab,var(--warn) 10%,var(--warn-soft))`, 1,05 → au-dessus du plancher) ; le témoin de famille l'exempte
  (une rangée sur l'aplat d'un registre se teint de ce registre).
- `audit-survol` : quatrième témoin par écran (`ECART`, `__svFond`), l'écran de SESSION entre dans la liste (réponse et
  écart ; l'air d'A913 vise les listes hors session — la capsule et la bascule d'un bloc y sont à 0 px, relevé pour le
  chantier « session ») ; le témoin de famille attend `--line` d'une rangée dont le fond AU REPOS est la page (une rangée-carte, `.sess-join`,
  garde `--amb-2`). `SV_FMT` filtre les
  formats pour itérer. La session ouverte par l'écran « session » se termine sans la question avant l'écran suivant
  (`FIN`) : `openEdit` d'une aide en session attend « Terminer la session et modifier ? » et le harnais restait suspendu.

**Vérifié capable d'échouer** : sur l'application d'avant ce lot, 4 écrans rouges au seul bureau clair (Accueil,
Bibliothèques, écran d'une aide, session). **Après** : verts.

**Complète** **A914** (une famille, une teinte : la teinte d'une rangée de page dépend de son support) et **A530**.

## A1350 — Le bord d'un champ est celui de ce qui se vise

**Constat K7** : le jour, le champ de recherche avait un filet à 1,07:1 contre la page, les champs de l'éditeur à
1,40:1 ; la nuit ils tenaient 3,15:1. `--ctl-line` (3,41:1) n'était lu, le jour, que par les cases à cocher.

**Décision.** Les champs de texte et listes déroulantes bordés prennent `--ctl-line` : `.hdr-search input` (`#q`),
`.search input`, `.tg-row input`, `.mem-act select`, `.invite-row` (champ et liste), le champ de `#suiviEdModal`,
`.rt-find input`, `.jl-e1 input[type=number]`, `.crg-sel`, `.crg-n`, `.crg-s`, `.li-val`, `.adm-q`, `.adm-tools select`,
`.vl-q`, `.ia-in`, `.catmenu-filter`, `.att-erow input`, `.cm-add input`, `.cm-confirm select`. Les champs sans cadre
des listes de l'éditeur ne changent pas. Applique **C2**.

**Après** (sonde) : `#q` bordé de rgb(130,140,152) le jour, rgb(107,116,128) la nuit, aux trois formats.

## A1351 — Un seul token de texte secondaire, que le contraste renforcé relève

**Constat D6** : sous `prefers-contrast: more`, seul `--ink-soft` (253 lectures) était relevé vers `--ink` ; `--ink-2`
(451 lectures) ne bougeait pas — 0 texte gris sur 14 renforcé à l'accueil.

**Décision.** Le relèvement passe sur `--ink-2` (`@media (prefers-contrast:more){:root,html[data-theme="dark"]{…;
--ink-2:var(--ink)}}`), toutes les lectures de `var(--ink-soft)` deviennent `var(--ink-2)` (index.html, `design/build.mjs`,
`scripts/audit-partage.mjs`), et `--ink-soft` disparaît. **Amende A416** sur le nom (l'alias contextuel n'a plus de
raison d'être) et « Design tokens » (texte secondaire = `--ink-2`), pas sur l'intention.


# Chantier « accueil » : la grille des écrans de lieu

**Origine.** Audit design du 17/12/2026 (constats G1, G4, G5, G7-G11, H1-H9, H11, H12 du chantier « accueil »),
mesuré au téléphone (390 × 844), sur tablette (820 × 1180) et au bureau (1440 × 900), clair et sombre. L'auteur :
« OK go pour corriger ABSOLUMENT TOUS les constats », y compris ceux qui rouvrent une décision (H2, H12, et par
conséquence H1, H4, H8, G8) : chaque décision amendée l'est ci-dessous, par écrit. La matière des cartes (fond, bord,
ombre) est le chantier « matière » ; celui-ci tient la grille, les marges, les retraits et les écarts.

Les mesures « après » sont prises sur l'application réelle (jeu réaliste : 114 éléments, 12 catégories, 3 bibliothèques,
8 épinglés, 5 récents, 4 collections ; et le jeu des deux aides d'exemple).

## A1354 — L'en-tête de l'accueil sur la grille du contenu ; un module de tuile ; le compte à côté de son intitulé

**Constat G1** : à 1440 px, champ de recherche 365 → 1005 et « Créer » jusqu'à 1325 pour un contenu 357,5 → 1317,5 ; à
820 px, « Créer » finit 13 px au-delà des cartes. Cause : la gouttière de l'en-tête était calculée sur toute la largeur,
sans le rembourrage de `.home-main` (22 px) ni la place de sa barre de défilement (`scrollbar-gutter:stable`). Deux
modules de tuiles l'un sous l'autre (234 et 153 px) ; le compte d'un groupe calé à droite, à 840 px de son intitulé.

**Décision.**
- `--home-g` intègre les 22 px de `.home-main` et la place mesurée de sa barre de défilement (`--home-sb`, posé par
  `homeSbSync()` depuis `syncZoomWidth`) ; `header.bar`, `#sysBanner` et `.sel-flot` la reprennent à droite.
- Le champ de l'en-tête remplit la colonne jusqu'à « Créer » (`#homeDock .hdr-search{flex:1 1 auto}`, la borne de
  640 px est retirée).
- `.hc-cgrid` (catégories) et les tuiles de collections (A1358) prennent le module de l'Accès direct :
  `repeat(auto-fill,minmax(min(100%/2 - 4px,200px),1fr))` — quatre colonnes au bureau, deux au téléphone.
- En large, le compte d'un groupe de l'accueil est collé à son intitulé (`.dir-lr` masqué, `.hc-shn` à 2 px) — amende
  A1291 (« compte nu calé à droite ») pour l'accueil en large seulement ; le téléphone garde le compte à droite.

**Après** : bureau, champ 357,5 → 1221,5, « Créer » 1231,5 → 1317,5 (contenu 357,5 → 1317,5) ; tablette, 272 → 783 des
deux côtés.

## A1355 — Une grammaire de l'espace : six tokens de rôle pris dans l'échelle fermée

**Constats G4, G10, G11** : neuf retraits de texte dans une carte (12 à 25 px), sept écarts entre groupes (0 à 28 px),
cinq hauteurs de rangée (48 à 58 px). `check-space` ferme l'échelle mais ne nomme aucun rôle.

**Décision.** Tokens déclarés dans `:root` (section « 5 bis. GRAMMAIRE DE L'ESPACE ») :
`--card-pad:16px` (retrait du texte dans une carte), `--gap-lie:8px` (intertitre et son groupe, titre et premier
contenu, filtres et leur liste), `--gap-groupe:16px` (deux cartes d'un ensemble), `--gap-section:24px` (avant un
intertitre de section), `--row-h:52px` (rangée de lieu ou de réglage, celle d'A1293), `--row-h-menu:48px` (rangée de
menu ou de sommaire, A1088). Ils sont appliqués aux écrans de lieu (A1356-A1368) ; les écrans d'autres chantiers ne
les reçoivent que là où c'était mécanique (voir « Hors domaine » plus bas).

## A1356 — Les touches de catégorie au rayon et au retrait de leurs voisines

**Constat G9** : tuile d'Accès direct rayon 14, retrait 14 ; touche de catégorie rayon 12, ombre, retrait 12, 48 px ;
« Sessions » rayon 14, 52 px.

**Décision.** `.hc-cat` : `min-height:var(--row-h)`, `padding:0 var(--card-pad)`, `border-radius:var(--r-4)`, fond
`--work` ; le filet intérieur est retiré (la matière est au chantier « matière »). A1150 (« des touches, pas des
rangées ») est tenu : elles restent séparées, en grille.

## A1357 — « Vos collections » au dessin des autres intertitres de l'accueil

**Constat H6** : `.hc-sh` en 17,5 / 700 / encre pleine, 12 px plus à gauche que « Accès direct » et « Ouvertes
récemment » (13,5 / 600 / `--ink-2`).

**Décision.** `.hc-sh` : `font-size:var(--t-body)`, `font-weight:600`, `--ink-2`, `padding:0 var(--card-pad)`,
`margin-bottom:var(--gap-lie)` — achève A1294.

## A1358 — Au bureau, les collections en tuiles qui ouvrent la collection

**Constat H4** : la colonne de gauche liste déjà les collections ; la page les redisait dans une carte de 208 px de haut,
nom et compte à 870 px l'un de l'autre, et poussait « Ouvertes récemment » sous la ligne de flottaison.

**Décision (amende A587 § 2 au bureau).** Hors `tabnav` et hors `zw900`, « Vos collections » est une grille de tuiles
d'une ligne (`.hc-ctiles`, `.hc-ct` : icône, nom, compte — 52 px, module d'A1354) ; une tuile OUVRE la collection
(`data-hcopen`, `collSeen`) au lieu de la déplier sur place. Le téléphone et la tablette debout gardent la rangée groupée
qui se déplie d'A587 § 2. Le franchissement de `zw900` re-rend l'accueil. Forme refusée rappelée (tête du lot v6.14) :
retirer les collections de l'accueil — non concernée.

**Après** : quatre collections en une rangée de 52 px ; « Ouvertes récemment » remonte, ses cinq rangées visibles.

## A1359 — Les tuiles d'Accès direct à hauteur égale, la méta ancrée en bas, une chose par ligne

**Constat H1** : trois hauteurs de tuile (97,9 · 117,4 · 113,5 px), une méta d'une à trois lignes, des « · » suspendus,
une césure automatique dans « Intubation en sé-quence rapide ».

**Décision (amende A1128 sur un point : l'état passe sous la catégorie).** Grille `grid-auto-rows:1fr` ; la tuile est
une colonne, `.dir-sub` en `margin-top:auto` ; bibliothèque (si partagée), catégorie, état, chacun sur sa ligne, sans
séparateur (la règle du « · » des tuiles est retirée) ; `hyphens:manual` sous `zw560` (un titre médical ne se coupe pas
au milieu d'un mot). L'ordre d'A1128 est gardé.

**Après** : toutes les tuiles d'une grille à la même hauteur (115,5 px au jeu réaliste), méta à 12 px du bas, aux trois
formats ; plus aucun « · » suspendu.

## A1360 — Un bouton de la rangée collante ne plie jamais son libellé

**Constat H5** : « ‹ SMUR 72 » sur deux lignes dans une pilule de 40 px, 72 px libres à côté.

**Décision.** `.pg-top .pg-btn{white-space:nowrap}` ; le bouton de gauche peut rétrécir (`.pg-l{min-width:0}`,
`max-width:100%`) et son nom s'ellipse (`.pg-bk-t`) plutôt que de passer à la ligne.

**Après** : « ‹ SMUR 72 » sur une ligne (18 → 134,5) ; « ‹ Déchocage CH Le Mans » aussi.

## A1361 — Au téléphone et sur tablette debout, les filtres du catalogue sur une rangée qui défile

**Constat H7** : cinq puces sur deux lignes (72 px), première aide à 279 px (33 % de l'écran) ; « A → Z » et « À
traiter » hors de l'écran en une ligne.

**Décision.** Sous `tabnav` ou `zw900`, `.ctg-fs` ne passe plus à la ligne : rangée qui défile, bord fondu d'A926
(`svFondu`, `.ctg-fs.fd-r/.fd-l`), débord jusqu'aux bords au téléphone. Ordre d'usage (validé par l'auteur) :
« À traiter » et les autres états d'abord, puis le tri, le type, la bibliothèque, la catégorie (`ctgFiltresHtml`).

**Après** : barre de 32 px (+ 4 px de marge pour l'anneau), première rangée à 242,8 px au téléphone.

## A1362 — « Gérer les catégories » détaché de la liste

**Constat G5** (bibliothèque unique) : la liste et la carte « Gérer les catégories » se touchaient (0 px), coins pincés ;
« Mes collections » à 16 px.

**Décision.** `.ctg-page>.dir-wrap{margin-bottom:var(--gap-groupe)}`. **Après** : 16 px, comme les cartes suivantes.

## A1363 — Dans une liste, l'état ordinaire se tait

**Constat H2** : « Tout », 98 rangées sur 114 répètent « Validé(e) MM/AAAA », dans 92 cas sur une ligne à part avec un
« · » suspendu ; 75,9 px de moyenne, six rangées visibles.

**Décision (amende A1123 et A933 pour les listes).** `dirStateHtml(x,fem,isLive,liste)` ne rend rien pour un élément
validé ET daté quand `liste` est vrai — les rangées du répertoire, du catalogue et des récents (`!_rowCtx.tile&&!inQ`).
« brouillon », « à relire », « △ À revérifier », « sans date » restent écrits : ils deviennent les seuls mots d'état de
la liste. Les tuiles d'Accès direct (A1128), les résultats d'une recherche et l'atelier d'import gardent l'état complet.

## A1364 — La méta d'un résultat de recherche passe à la ligne au lieu de se comprimer

**Constat H3** : au téléphone, catégorie et bibliothèque coupées à trois lettres (« Tra… », « SM ») dans une sous-ligne de
254 px ; au bureau, l'état à 600 px du titre.

**Décision (applique A589 « jamais tronquée »).** `.dir-grid.flat .dir-sub` passe à la ligne ; catégorie et pastille de
bibliothèque ne rétrécissent plus ; l'état suit la méta (au téléphone sur sa ligne, au bureau après un « · »), plus
poussé au bord droit.

**Après** : téléphone, cartes de 122 px (143 avec un nom de bibliothèque long), rien de coupé ; bureau, 103 px.

## A1365 — Dans le volet des bibliothèques, une sous-ligne d'une ligne

**Constat H8** : « partagée · 4 brouillons · 2 à revérifier » sur deux lignes dans 160 px ; rangées de 75 à 96 px contre
57 au volet voisin.

**Décision (amende A1022 dans le volet, reprend le mot d'A1146).** Dans `.ctg-v1`, la sous-ligne dit « n à traiter »
(`ctgTraiterTxt`) au lieu du détail ; elle tient sur une ligne (ellipse au besoin) ; gouttière de 8 px.

**Après** : trois rangées de bibliothèque à 57,1 px.

## A1366 — Le vide d'une recherche donne deux gestes ; une correction se lit comme un titre

**Constat H9** : « zzqxw » au téléphone, deux phrases puis 51 % de vide, aucun geste ; crans de type affichés sans
effet possible ; la correction en 13,5 gris sur deux lignes.

**Décision.**
- Sous les deux phrases de `srchVideHtml`, « Effacer la recherche » (`data-srchclear`, le geste de la croix du champ) et
  « Parcourir les bibliothèques » (`data-srchtout` : vide la requête, ouvre « Tout » du catalogue), `.btn` contour, dans
  `.srch-acts`.
- Les crans « Tout · Aides · Protocoles » ne paraissent pas quand ils ne peuvent rien changer (`srchCransUtiles` : rien
  trouvé dans « Tout », aucun document) — au bureau (`srchBarHtml`) comme au téléphone (`syncDockFilt`).
- La correction : « Résultats pour « anaphylaxie » » en 15 encre pleine (`.fix-t`), et dessous, en 13,5 gris,
  « au lieu de « anafilaxie » » (`.fix-s`). Le témoin d'`audit-doctrine` (« v5.6 · tolérance orthographique ») lit la
  nouvelle phrase.

## A1367 — « Par catégorie » quand elle mène ailleurs que l'écran, y compris avec un historique

**Constats H11, H12** : le premier jour, deux tuiles et deux catégories qui mènent aux deux mêmes aides, puis 58 % de
vide ; dès qu'une aide a été ouverte, la section disparaît — 114 éléments, quatre touchers pour une aide ni épinglée ni
récente.

**Décision (amende A1150 : « Dès qu'il y a un historique, les récents reprennent leur place » ; seuil « dès deux
catégories »).** Dans `lanceurBasHtml`, `vus` = tuiles + récents ; « Par catégorie » paraît quand la liste dépasse `vus`
et compte au moins deux catégories, AVEC ou SANS historique, placée SOUS « Ouvertes récemment » ; son compte d'intertitre
se tait (il redisait le total). Tant que tout tient en tuiles, une rangée d'invitation `.hc-inv` (« ＋ Créer une aide »,
« Importer un fichier » — les portes de « Créer ») compose le bas, et « Toutes les aides et protocoles » se tait (il
menait aux mêmes éléments). Pas de bandeau (A908) : une rangée de la page.

**Après** : deux exemples → tuiles, invitation, « Sessions » ; 114 éléments avec historique → tuiles, récents, « Par
catégorie » (quatre colonnes au bureau, deux au téléphone), « Sessions ».

## A1368 — La grammaire appliquée aux écrans de lieu

**Constats G4, G10, G11 (partie lieu).**
- Titre et sous-titre de page sur le bord des cartes : `.pg-ttl{margin:2px 0 12px}`, `.pg-sub{margin:4px 0 0}`.
- Retraits : tuiles d'Accès direct, intertitres de groupe (`.dir-book .dir-l`), touches de catégorie à `--card-pad`.
- Écarts : `.qa-sec`, `.hc-sec`, `.dir-book` à `--gap-section` ; intertitre → groupe `.dir-book .dir-g` 10 → 8
  (`--gap-lie`) ; filtres → liste du catalogue 19,8 → 8 (`.ctg-fs`) ; sous-titre de bibliothèque `--gap-lie` ;
  `.ctg-book` à `--gap-groupe`.
- Hauteurs : `.ctg-row` à `--row-h` ; les volets du catalogue (un sommaire) à `--row-h-menu`.

## A1369 — La réserve du rail A→Z seulement là où le rail peut venir

**Constat G8** : au téléphone, 18 px de marge à gauche et 26 à droite sur Moi, Suivi et le lanceur ; cartes décentrées
de 4 px par rapport à la barre d'onglets, et 8 px plus étroites que sur l'écran d'une aide.

**Décision (amende C53 de `doctrine-css.md`).** `body.home-liste` est posé par `renderHomeList` sur les vues qui peuvent
porter le rail (répertoire hors lanceur, « Tout » et catégorie du catalogue, résultats d'une recherche) ; la réserve
`--home-pr:8px` n'existe que là, et y reste constante rail ou pas — ce que C53 protège. `.pg-top` suit (`--home-pr`).

**Après** : accueil, Moi, Suivi, racine des Bibliothèques : cartes 18 → 372 (centrées sur la barre d'onglets) ; « Tout »
et recherche : 18 → 364 comme avant.

## A1370 — Le segmenté de « Suivi » à sa mesure

**Constat G7** : 720 px au bureau, 236 px par cran pour un mot de 42 px.

**Décision.** `.sv-lieu{max-width:420px}`, calé à gauche sur le titre ; hauteur inchangée (40 px). **Après** : bureau
357,5 → 777,5, pastille de 136 px ; téléphone inchangé (354 px).

## Hors domaine — signalé, non fait ici

- **G7, session** : « n étapes restantes » (`.cont-rest`, 588 px au bureau) à borner à 360 px calé à droite —
  chantier « session ».
- **G7, Moi** : rangées dans une colonne de 560 px — chantier « moi ».
- **G4, Moi** : `.acct-list .mm-row` (12 → 16), `.set-row` (padding-left 18 → 16), notes sous une carte (`.st-hint`,
  `.set-more`, `.dev-note`, `.me-grp>p`) à `--card-pad` — chantier « moi ».
- **G10, Moi et écran d'une aide** : `.acct-card` (10 → 16, `--gap-groupe`), `.acct-zone` (18 → 16), `.set-row`
  (6 / 12 → 8 dans un groupe), `.auth-stats-h`, `.conf-block` (10 → 16, à vérifier sur la hauteur de l'écran d'une aide)
  — chantiers « moi » et « session ».
- **G11, Moi** : rangées de Moi 48 → 52 (`--row-h`), `.set-row` 58 → 52 (le segmenté garde 44), « Thème » et « Taille du
  texte » réunis dans une carte à filet — chantier « moi ». `.mm-row` (menus) reste à 48 : `--row-h-menu` est prêt.
- **G9, matière** : le filet intérieur de `.hc-cat` est retiré pour la mettre au plat des tuiles voisines ; fond, bord et
  ombre des cartes restent au chantier « matière ».
- **Observé, non traité** : dans une rangée de liste dont la pastille de bibliothèque passe à la ligne, le « · » qui la
  précède reste en fin de ligne (« Protocole · Métabolique · » puis la pastille) — antérieur à ce lot, A621 à reprendre.


# Chantier « éditeurs » : la lecture et l'écriture d'un protocole, l'éditeur d'aide, le papier, la marque

**Origine.** Audit design de la v6.47 (constats E2 à E14, I9, D1, D2, D3, D5, D12), mesuré dans l'application réelle à
390 × 844, 820 × 1180 et 1440 × 900, en clair et en sombre. L'auteur a répondu : « OK go pour corriger ABSOLUMENT TOUS
les constats ». Ce mandat vaut aussi pour les constats qui rouvrent une décision : chacune est amendée ici, par écrit.
Numéros réservés au chantier : A1374 à A1393. Ils sont attribués jusqu'à A1391 ; A1392 et A1393 restent libres.

## A1374 — Le texte d'un protocole a une mesure, et l'éditeur écrit à la largeur de la lecture (E2)

> La mesure de 35em est RENVERSÉE par A1524 (lot v6.64.7) ; le reste tient.

**Constat (mesuré).** En lecture, un paragraphe faisait 738 px de large en 15 px, soit environ 110 caractères par ligne à
820 comme à 1440. Dans le document de l'éditeur, au bureau, il faisait 1 018 px (environ 183 caractères). L'auteur
composait donc à une largeur que le lecteur ne verrait jamais.

**Décision.**
- Le texte courant reçoit une mesure de `max-width:35em`, soit 525 px en 15 px. Cela vaut pour les paragraphes, les
  listes de premier niveau et les encadrés (`.md-p`, `.md-ul`, `.md-ol`, `.md-q`), en lecture (`.ref-main .md-body`),
  dans le document de l'éditeur (`.md-doc`) et dans l'aperçu (`.md-preview`).
- Une liste imbriquée n'en reçoit pas une seconde (`max-width:none`).
- Les tableaux, les images, les grilles et le filet du « # » gardent la largeur de la carte.
- Le document de l'éditeur est borné à 738 px et centré (`.md-doc{max-width:738px;margin:4px auto 8px}`).
- Le bloc ouvert d'un texte courant (paragraphe, liste, encadré) porte la même mesure (`.mdb.on.mdb-mes`, posée par
  `mdDocHtml`, et le paragraphe virtuel aussi) : la frappe ne s'élargit pas au focus.

**Mesure après.**
- Paragraphe en lecture : 525 px à 820 et à 1440, 328 px au téléphone (inchangé).
- Document de l'éditeur : 525 px au bureau, 438 px à 820 (colonne de l'éditeur).

**Noms touchés.** `.md-doc`, `.md-p`, `.md-ul`, `.md-ol`, `.md-q`, `.mdb-mes`, `mdDocHtml`.

**Le cadre de sélection (A816, A833).** Le document centré laisse une marge à DROITE dans la carte de l'éditeur. Un
cadre tracé depuis cette marge ne touchait plus aucun bloc (témoin A816 d'`audit-doctrine`, rouge après la mesure). Comme la
marge gauche depuis A833, la marge droite de la carte appartient désormais aux blocs qu'elle longe (`dr`, bord droit de
`.md-ed`, dans `draw()` du cadre). Le témoin A816 est revenu au vert sans être retouché.

**Décisions complétées.**
- A1074 : la piste et son centrage sont gardés.
- A811 : la feuille unique gagne une largeur unique.

## A1375 — Les liens du document de l'éditeur ont la couleur de l'application (E4)

**Constat.** Dans `.md-doc`, un lien prenait le bleu par défaut du navigateur.

**Décision.** `.md-body a`, `.md-preview a` et `.md-doc a` sont en `--act`, soulignés.

**Mesure après.** rgb(23,71,127) en clair, rgb(143,184,232) en sombre, en lecture comme dans l'éditeur.

## A1376 — Le surligné ressort : encre pleine, graisse 600, fond --line (E3)

**Constat.** Le texte `==surligné==` passait en gris (rgb(91,100,114)) sur un fond presque blanc : il ressortait moins
que le texte ordinaire.

**Décision.**
- Le surligneur reste achromatique (registre MÉMO, conventions-de-code « Couleur dans le contenu rédigé »), mais son
  effet s'inverse : `color:var(--ink)`, graisse 600, `background:var(--line)`, `padding:1px 4px`, rayon 3 px.
- `box-decoration-break:clone` fait suivre le fond à chaque retour à la ligne.
- En sombre, `--line` se confond avec la carte (#1c1f25 sur #1e232b), donc le fond passe à `--line-strong`.
- Le bouton « S » de la barre de mise en forme (`.mk-s`) suit le même dessin.

**Noms touchés.** `.md-mk`, `.md-toolbar .md-mkb .mk-s`. Le commentaire du bouton dans le script est mis à jour.

## A1377 — Le nom d'un document joint passe avant son état (E5)

**Constat.** Une rangée `.att-row` qui affiche un état (« △ pas sur cet appareil ») ne laissait que 102 px au nom au
téléphone, et 0 px dans la colonne du bureau.

**Décision.**
- Quand l'état est visible (`.att-row:has(>.att-cloud:not([hidden]))`), la rangée devient une grille
  `auto minmax(0,1fr) auto`.
- Première ligne : la vignette, puis le nom et le poids. Seconde ligne : l'état, sous le nom, avec retour à la ligne.
- Sans état, la rangée reste sur une ligne.
- Les mots et le registre ambre d'A781 ne changent pas.

**Mesure après.** Le nom dispose de 229 px au téléphone (au lieu de 102), et de 115 px dans la colonne du bureau (au lieu
de 0).

## A1378 — Supprimer est neutre au repos et rouge sous le doigt ; la croix d'une ligne a sa cible (E6, I9 ; amende A1294 § 4)

**Constat (E6).** Quatre boutons « Supprimer » des éditeurs restaient rouges en permanence, dans la teinte de
« Critique ». La règle 8 dit pourtant que rien de permanent n'est rouge.

**Constat (I9).** La croix d'une ligne était à 8 px de son champ, sans cible de 44 px au doigt. « Supprimer le bloc »
était à 8 px sous « ＋ Ajouter ».

**Décision (amende A1294 § 4, « le rouge à sa place », pour les éditeurs).**
- `.btn.danger` de `.ed-del`, `.blk-foot` et `.sst-foot` est au repos à l'encre `--ink-2`, bord `--work-line`.
- Il devient rouge (`--crit`, `--critical-line`, `--crit-soft`) au survol, au focus clavier et à l'appui.
- Le geste reste confirmé et réversible (corbeille, ↶), comme avant.
- Dans `.blk-foot`, le bouton n'a plus de fond, de bord ni d'ombre.
- `.blk-foot` est séparé de « ＋ Ajouter » par 24 px au lieu de 8.
- La croix `.ed-ic.del` d'une ligne répond au survol et à l'appui en `--crit-soft`/`--crit`. Au doigt, elle a un halo
  `::after` de 6 px de chaque côté : 44 px de cible pour 32 px visibles (règle 9).

**Choix assumé entre deux propositions.** I9 proposait un texte rouge sans bord, E6 un repos neutre. Le repos neutre
gagne, parce que la règle 8 dit que rien de permanent n'est rouge. Le « sans bord » d'I9 est gardé pour le pied de bloc.

**Mesure après.** Au repos : rgb(91,100,114) en clair et rgb(154,165,179) en sombre. Aucun rouge sur les éditeurs ouverts
(mesuré aux trois largeurs).

## A1379 — Identité : l'intitulé puis la valeur, à partir de 700 px (E8)

**Constat.** À 1440, « Code court » finissait à x = 106 et sa valeur à x = 1 065 : 959 px de vide entre les deux. C'était
une liste de téléphone étirée telle quelle.

**Décision.**
- Hors `html.zw700`, `.ed-ident .id-k` prend une colonne fixe de 132 px, et la valeur est alignée à gauche juste après.
- Sous 700 px de mise en page, rien ne change : la valeur reste calée à droite.
- Le palier est une classe (règle 10), jamais une media query.

**Mesure après.** Intitulé fini à x = 167 et valeur à x = 179 au bureau (12 px d'écart). Au téléphone, inchangé.

## A1380 — La porte « ＋ Ajouter » en matière de page, pleine au toucher (E9 ; amende A446 et A1117 pour la teinte)

**Constat.** Sous 1 000 px, la barre `.ed-door` (354 × 56 px, aplat `--act`) était l'objet le plus fort de l'écran
pendant qu'on écrit. Au bureau, « ＋ Ajouter » était le seul aplat de l'en-tête.

**Décision.**
- Sous 1 000 px, dans le bloc existant, la barre garde sa place, sa hauteur et son opacité. Seule sa couleur change :
  fond `--work`, bord `--line-strong`, texte et « ＋ » en `--act`, bord `--act` au survol.
- Elle redevient pleine (`--act`/`--on-primary`) à l'appui.
- Au bureau, `#hdrAdd` (`.hdr-add`) passe en contour : fond `--work`, filet intérieur de 1,5 px en `--act`. Il prend
  `--primary-soft` au survol et redevient plein à l'appui.
- La forme écartée d'A1117 (flottante et translucide) n'est pas reprise.

**⚠ Ce que cela amende.** A446 était une demande explicite de l'auteur (« mets-le en bleu foncé — il n'est pas assez
visible »). Le constat E9 dit à tort qu'A441 et A446 ne fixent pas la teinte. Le mandat « corriger absolument tous les
constats » couvre cette réouverture.

**À arbitrer par l'auteur.**
- La barre garde un contour bleu plein, donc elle reste visible ; elle n'est simplement plus la seule chose saturée de
  l'écran.
- Si l'auteur préfère A446, revenir sur A1380 est une règle CSS à retirer.

**Témoin.** `audit-k5` (« la porte est REMPLIE --act ») encodait A446. Il est réécrit : au repos, le fond de la porte
vaut `--work` et son texte `--act`.

## A1381 — La première colonne d'un tableau lu est la plus lisible, pas la plus étroite (E10)

**Constat.** Au téléphone, la première colonne, celle qui nomme la ligne, faisait 70 px : « Enfant 6 à 12 ans »
s'écrivait sur trois lignes.

**Décision.**
- Dans un tableau sans largeurs écrites par l'auteur (`:not(:has(>colgroup))`, A786) et hors grille d'images, la
  première colonne a un minimum de 112 px. C'est la largeur de la colonne collée de la grille d'édition (A777).
- Les cellules du corps de cette colonne sont en graisse 600.
- Les en-têtes passent de `--ink-soft` à `--ink`.

**Mesure après.** 112 px au téléphone (au lieu de 70) et 130 px au bureau.

## A1382 — Les sources d'un protocole sont un bloc du document (E11)

**Constat.** Les références étaient le plus petit texte de la page, en gris, hors de la carte.

**Décision.** `.refs` devient une carte de travail, comme le corps :
- texte en 13,5 px à l'encre pleine, interligne 1,45 ;
- rembourrage 14/16 px, bord `--work-line`, rayon `--r-3`, fond `--work` ;
- 6 px entre deux sources.

## A1383 — Un repère facultatif vide n'a pas le dessin d'une dose écrite (E12)

**Constat.** Un champ `.li-note-in` vide avait le même fond ambre et le même bord foncé que la dose remplie juste
au-dessus. Seul le texte indicatif l'en distinguait.

**Décision.**
- Vide (`:placeholder-shown`), le champ est transparent, avec un bord tireté `--line-strong` et une graisse de 500.
- Rempli, il reprend l'ambre.
- Le registre des doses (règle 8) ne colore plus que ce qui est écrit.

## A1384 — La carte « Suivi » des éditeurs a le même air dessus et dessous (E14)

**Constat.** 12 px d'air au-dessus des boutons, 23 px au-dessous.

**Décision.** Quand le titre est seul dans sa tête (`.su-blk>.su-h:only-child`), sa marge basse tombe à 0. La carte est
alors symétrique.

## A1385 — La revue d'une aide écrite par une IA n'a qu'un aplat (E13)

**Constat.** Deux boutons pleins étaient visibles en même temps : « Copier la demande », dans la section facultative, et
« Intégrer en brouillon ». Le premier venait en premier sous l'œil. Par ailleurs, la ligne « n blocs · n étapes » était
écrite deux fois.

**Décision.**
- Dans `#aiRevModal`, le `.btn.primary` des étapes (`.crt-steps`, `.rv-ia`) passe en teinte : fond `--primary-soft`,
  texte `--act`, sans bord ni ombre, bord `--act` au survol.
- « Intégrer en brouillon » reste le seul aplat.
- Dans « Créer › avec une IA », où copier est l'action de l'écran, rien ne change.
- Dans `revueAideHtml`, la tête ne garde que ce que la première ligne ne dit pas : minuteurs et compteurs. Elle disparaît
  s'il n'y en a pas.

## A1386 — L'accueil vide : une carte pleine, détachée, et un seul « ＋ Créer » au téléphone (D12 ; amende la « grammaire des boutons » pour cette carte)

**Constat.**
- La carte `.empty.emp-intro` touchait la rangée « Sessions » (0 px de marge).
- Elle était dessinée en pointillé, le dessin d'une zone de dépôt.
- Deux « ＋ Créer » étaient à l'écran, à 223 px l'un de l'autre.

**Décision.**
- La carte prend le dessin des autres cartes de l'accueil : bord plein `--work-line`, fond `--work`, 16 px de marge
  basse.
- Le pointillé, « créer » dans la grammaire des boutons de gestion (conventions-de-code), est amendé pour cette carte :
  elle porte déjà un bouton plein.
- Le titre de page de l'accueil (`pgHeadHtml('Accueil', {create})`) ne porte plus son « ＋ Créer » tant que la carte vide
  est l'écran, c'est-à-dire sans élément, sans chargement et sans invitation en attente.
- Au bureau, `#hdrNew` de l'en-tête reste. La doctrine de `syncNewBtn` (constance positionnelle du chrome) l'emporte :
  ce point du constat est donc **partiel au bureau**.
- Le contenu fixé par A1148 (titre, « ＋ Créer », « Voir les 2 exemples ») ne change pas.

## A1387 — La marque au premier lancement est le vrai logo et le nom (D3)

**Constat.** La bienvenue montrait un « ✓ » de police dans une tuile bleue de 64 px. Le logo et le nom n'existaient
qu'au bureau. L'écran de chargement était une roue seule.

**Décision.**
- `.wl-mark` porte le glyphe du logo en masque (`.brand-logo`, `logo-glyph.svg`, 40 px, à l'encre) suivi de « Aides
  cognitives » en `--f-title` 21/600 (`.wl-mark-t`).
- La même signature, centrée (`.boot-brand`, `.boot-brand-t`), précède la roue de `.boot-load`.
- La tuile teintée disparaît, comme le voulait déjà la décision « LOGO DE MARQUE ». Aucun actif n'est ajouté :
  `logo-glyph.svg` est déjà dans `ASSETS`.
- `apple-mobile-web-app-title` passe à « Aides », comme `short_name` (A1388).

## A1388 — L'icône prend le bleu de l'application ; l'écran de lancement aussi (D5)

**Constat.** Les huit fichiers d'icône étaient en #1F5FA6, l'ancien `--primary`, alors que `--act` vaut #17477F
(contraste 1,45 entre les deux). Le manifeste lançait l'application installée sur #f4f5f7, ce qui faisait un éclair
blanc en thème sombre. `short_name` était abrégé avec un point (« Aides cog. »).

**Décision.**
- `scripts/build-icons.mjs` pose `BLEU = '#17477F'`. Le script accepte `AC_CHROMIUM` (exécutable de Chromium) et a
  régénéré `favicon.svg`, `favicon.ico`, `favicon-16/32.png`, `icon-192/512` (ordinaires et masquables) et
  `apple-touch-icon.png`. Pixel relu : (23,71,127).
- `logo-glyph.svg` et `icon-monochrome-512.png` ressortent identiques à l'octet, ce qui prouve que la génération est
  reproductible.
- Le manifeste : `background_color` passe à `#17477f` (lancement à la couleur de la marque, dans les deux thèmes) et
  `short_name` à « Aides ».
- `check-colors` relie trois valeurs au token et échoue si l'une dérive (vérifié capable d'échouer sur les deux
  dernières) :
  - `theme_color` = THEME_COLOR clair ;
  - `background_color` = `--act` clair ;
  - `BLEU` de `build-icons.mjs` = `--act` clair.
- `ASSETS` ne change pas : mêmes fichiers, mêmes noms (`check-sw` vert).

**⚠ Publication.**
- Une icône installée ne change sur iOS qu'à la réinstallation de l'application sur l'écran d'accueil.
- Ailleurs, elle change au prochain cache du service worker, ce qui demande de monter la version par `release.sh`
  (non fait dans ce chantier).

## A1389 — Le compte rendu sur le papier de l'application (D2)

**Constat.** Le compte rendu était un document à part :
- police du système ;
- six couleurs hors tokens (#101b28, #5b6570, #d5dbe2, #eff2f6, #f2f5f8, #1f5fa6) ;
- intertitres en capitales espacées ;
- ni cartouche ni pagination ;
- « Vérification (do-verify) » et « ✓✓ », qui ne sont pas les mots de l'écran.

**Décision.**
- Cartouche commun à la Page d'une aide (A344) :
  - sur-titre « Compte rendu de session » ou « Compte rendu d'exercice » (`.csur`) ;
  - titre de l'aide en Source Serif 4 21/600 ;
  - validation à droite (`.cmeta`) ;
  - filet de 2 px à l'encre (`.cart`, `.cid`).
- Polices : Manrope pour le corps en 13,5 et Plex Mono pour les heures de la chronologie et les valeurs (dernière colonne
  des compteurs et minuteurs). Le nom d'un compteur reste en Manrope.
- Les deux polices sont déclarées par `@font-face`, comme la serif. Hors du site, elles se replient sur la pile système.
- Couleurs : les valeurs des tokens clairs, écrites en dur, car un document téléchargé ne lit aucun token. #14181d,
  #5b6472, #e3e6ea, #eceef1 ; #17477f pour le filigrane.
- Intertitres en phrase, 13,5/600 à l'encre (A1291), y compris dans l'aperçu `.report-preview`. L'aperçu masque le
  cartouche (`.report-preview .cart`), qui redit le titre de la fenêtre.
- Pied paginé : `@page` à gauche « titre · compte rendu », à droite « n / N » en mono. La phrase passe par `cssStr()`.
- « Vérification (do-verify) » devient « Vérification ». « n étapes constatées ✓✓ » devient « n étapes constatées à
  voix haute », le geste de l'écran (« Relire à voix haute », « Constaté ✓ »).
- Les lignes du tableau ne se coupent pas, et un intertitre ne finit pas une page.

**Sécurité.** `css` n'est plus entièrement constante : le pied interpole le titre. `cssStr()` borne la chaîne à 160
caractères et remplace par un échappement hexadécimal CSS tout caractère qui pourrait fermer la chaîne, la règle ou la
balise `<style>` : guillemets, barre oblique inverse, chevrons, accolades, point-virgule, fins de ligne. Le commentaire
« SEUL ENDROIT DU FICHIER OÙ UNE CHAÎNE DEVIENT UN DOCUMENT ENTIER » est mis à jour.

**Noms touchés.** `exportSessionReport`, `cssStr`, `.report-preview .cart`, `.report-preview h2`.

## A1390 — Le protocole imprimé a son cartouche ; chaque feuille a un pied paginé (D1, D2)

**Constat.**
- Un protocole imprimé sortait sans son titre : `.read-head` est masqué à l'impression, et la barre aussi (effet de bord
  d'A1161).
- Il gardait la carte d'écran autour du corps et une bande grise.
- Aucune des trois sorties papier ne portait de numéro de page.

**Décision.**
- `protoCartoucheHtml(p)` émet le cartouche de la Page (classes `.sv-cartouche`, `.sv-cid`, `.sv-csur`, `.sv-ctitle`,
  `.sv-cmeta`) :
  - sur-titre « Protocole · catégorie » ;
  - code et validation à droite ;
  - « mis en forme par une IA, à relire » quand il y a lieu, puisque la ligne d'information ne s'imprime plus.
- Il est masqué à l'écran (`.pr-cart`) et remplace sur le papier la tête, la ligne d'information, la ligne de réception
  et le sommaire.
- Le corps quitte sa carte (ni bord, ni fond, ni rayon). `.ref-main` prend les 7 mm de blanc de la feuille.
- L'état du protocole (`.ref-etat`, « Brouillon »…) s'imprime toujours. Une source ne se coupe pas.
- `@page` passe à `margin:10mm 0 16mm`. Le paginateur de la Page (`svPaginate`) mesure donc `297mm - 26mm`.
- Pied, règle fixe : « n / N » en mono à droite, à 7 mm du bord, aux tokens d'encre.
- Pied, phrase de gauche : `#printPied`, une feuille de style posée à `beforeprint` (`printPiedOn`) et retirée à
  `afterprint` (`printPiedOff`). Pour une aide : « titre · code · révision mois année ». Pour un protocole : « titre ·
  code · Validation : MM/AAAA ». La phrase passe par `cssStr()`. Rien n'est posé pour un invité de partage.
- Chromium rend les boîtes de marge, WebKit les ignore sans dommage.

**Rouvre (partiellement) le lot 4 de v5.10.0.** « Le cartouche ne se répète pas » : il ne se répète toujours pas, mais
une page détachée est maintenant identifiable par son pied. Le commentaire de la feuille d'impression le dit.

**Mesure après.** PDF réel (Chromium, `page.pdf`) :
- Protocole, page 1 : le texte commence par « PROTOCOLE · Sédation procédurale aux urgences · PR-012 · Validation :
  03/2026 ».
- Protocole, pied : « Sédation procédurale aux urgences · PR-012 · Validation : 03/2026 … 1 / 2 ».
- Aide : « Anaphylaxie (choc anaphylactique) · ANA · révision décembre 2026 … 1 / 2 ».
- Le thème sombre imprime sur papier blanc (A662).
- `#printPied` est retiré après l'impression.

**Noms touchés.** `protoCartoucheHtml`, `printPiedTxt`, `printPiedOn`, `printPiedOff`, `#printPied`, `.pr-cart`,
`svPaginate`.

## A1391 — Une grille pour la vue d'ensemble de l'éditeur d'aide (E7 ; amende A808 et v5.155.2)

**Constat (mesuré à 1440).**
- Huit bords gauches de texte dans une colonne de 664 px.
- Trois places pour un intertitre : hors carte en gris, dans la carte en 800, dans une carte qui contient une seconde
  carte.
- 20 poignées ⠿ visibles au repos dans la première fenêtre.
- « Contexte local » coupé à sa troisième ligne, sur un fond gris propre à lui.

**Décision.**
- Chaque section est **une** carte. Une section `.ed-card` ne dessine plus sa coquille : c'est son contenu qui la porte.
  - Pour une liste, la carte est `.le-grp`.
  - Pour les complications, minuteurs et compteurs, ce sont les rangées `.tmr` : la première porte le haut et ses coins,
    la dernière le bas, chacune coupe à son rayon. `.tmr-card` perd son `overflow:hidden`.
  - Pour « Voir aussi », c'est le bouton tireté.
- Son intertitre est **toujours au-dessus**, au retrait de 16 px, en 13,5/600 `--ink-2`, avec sa précision en 12. La
  graisse 800 dans la carte (v5.155.2) et le retrait 0 (A808) sont amendés.
- Au pointeur fin, la poignée ⠿ d'une rangée (`.le-grp>.li`, `.tmr`) n'a d'opacité qu'au survol ou au focus de sa
  rangée, ou prise. Elle reste dans le flux : rien ne bouge quand elle paraît. Au doigt, elle reste visible. C'est la
  règle de l'éditeur de protocole (A833-A837).
- « Contexte local » (`#f-localInfo`) :
  - il prend la hauteur de son contenu (`field-sizing:content`, et `taFit` à l'ouverture et à la frappe là où la
    propriété manque, A1136) ;
  - il a le fond des autres sections : carte `--work`, bord `--work-line`, `--r-4` ;
  - son intitulé rentre de 16 px comme les autres.
- Les sous-intitulés de « Quand l'utiliser » (« Critères », « Diagnostics différentiels ») restent en 12/700 : ce sont
  les étages d'une section, pas des sections.

**Mesure après (1440, clair et sombre).**
- Un seul bord pour tous les intertitres de section (x = 353).
- Aucune carte dans une carte.
- 0 poignée visible au repos.
- « Contexte local » à 96 px pour 94 px de contenu (au lieu de 62 px pour 82, coupé).
- Le téléphone (sommaire puis section, A997) suit les mêmes règles sans changement de structure.

**Noms touchés.** `.ed-card`, `.tmr-card>.tmr`, `.le-grp>.li>.grab`, `#f-localInfo`, `.field:has(>#f-localInfo)>.lab-row`.

**Témoins retournés** (`audit-doctrine`).
- A808 « l'intitulé d'une carte au bord de son contenu, une seule graisse (800) » vérifie désormais l'intitulé AU-DESSUS
  de sa carte, au retrait de 16 px du bord de la section, en 600.
- A806 « à 340 px l'aide passe dessous, alignée à gauche » compare l'aide au bord du TEXTE de l'intitulé, et non plus à sa
  boîte : l'intitulé porte maintenant un retrait de 16 px.

**Formes refusées cherchées** (`grep « refusée\|écartée »` sur l'éditeur d'aide, A912, A997, A1117) : aucune ne porte sur
la grille, l'intertitre ou la poignée de cette vue.


# Chantier « moi » : Moi, Suivi, Apprendre, Administration, la voix des messages

**Origine.** Audit d'interface de la v6.47 (territoire « Moi » : Moi, Suivi, Apprendre, Veille et IA, Administration,
fenêtres associées), constats M1-M4, M6-M15 et D11. M5 (la croix « × ») relève du chantier « signes », pas d'ici.
Mesures faites sous Playwright (Chromium) à 390 × 844, 820 × 1 180 et 1 440 × 900, clair et sombre, sondes jetables
`.moi-sonde*.mjs`.

## A1394 — Une séance d'« Apprendre » : la question au corps d'une étape forte, le titre de la page se tait

**Constat M1** (mesuré) : la question d'une séance était le plus petit texte utile de l'écran (13,5 px), sous le titre
« Suivi » et le segmenté ; la question commençait à 235 px du haut au téléphone.

**Décision.** En séance (`_ap.v==='run'`), la page porte `.sv-run` (`apprRunSync`) : le grand titre, le sous-titre et le
segmenté `.sv-lieu` ne se dessinent pas. En tête : « Arrêter » et le compte `i / n` (`.ap-num`, chiffres tabulaires),
une barre de progression en segments (`.ap-prog`, `role="progressbar"`), le nom de l'élément en petit (`.ap-el`), puis la
question à `--t-step-l` (21 px, 700). Le terme d'une question « en face » (`.ap-fq`) reste au corps d'une étape
(`--t-step`) : il tient dans sa demi-colonne. Le champ à 44 px, le bouton seul du pied pleine largeur à 56 px.
**Mesure après** : question à 21 px, haut de la question à 157 / 162 / 181 px (390 / 820 / 1 440).
Amende A866 (dessin de la séance). Noms : `apprRunSync`, `.sv-run`, `.ap-run`, `.ap-top`, `.ap-num`, `.ap-prog`, `.ap-el`.

## A1395 — « Moi » au bureau en deux volets

**Constat M2** (mesuré) : au bureau, « Moi » était la page du téléphone étirée — 441 px entre « Thème » et son
segmenté, et un aller-retour par la racine pour chaque section.

**Décision.** À partir de 1 200 px de mise en page (hors `zw1200`), dans la bibliothèque, hors fenêtre « Moi » d'une
aide et hors appareil temporaire (`meDeux`) : une colonne de 300 px porte la racine (`#meNav`, rangées de `meRootHtml`,
la courante marquée `.me-on` et `aria-current`), l'autre (580 px au plus) la section ouverte, titrée (`.me-h`). La
section par défaut est « Compte » si l'on est connecté, sinon « Affichage » (`meDefaut`). Le retour système ne compte
pas la section comme un niveau (`meNiv`) ; une sous-page de « Veille et IA » en reste un. Sous 1 200 px, le parcours
racine › page d'A880/A886 est INCHANGÉ (téléphone et tablette). Franchir le palier redessine (`syncZoomWidth`).
**Mesure après** : 1 440 — deux volets, page de 912 px, écart libellé → commande 14 px (au lieu de 441) ; 820 — racine
seule, page de 511 px, comme avant.
Amende A880 et A886 (« Moi » en racine et pages partout) pour le bureau seulement. Noms : `meDeux`, `meDefaut`, `meNiv`,
`meNavPaint`, `#meNav`, `.me-2`, `.me-2p`, `.me-l`, `.me-r`, `.me-h`, `.me-on`.

## A1396 — « Affichage et alarmes » en une carte groupée

**Constat M4** : chaque réglage dans sa carte, une note et un « En savoir plus » entre deux.
**Décision.** Thème, Taille du texte et Couleur d'accent dans une seule carte à filets (`.set-grp`), une note dessous
(« La taille s'applique à toute l'application. ») et un seul « En savoir plus » qui réunit les explications ; « Plus de
réglages » aussi en une carte. **Mesure après** : rangée de 56 px, écart libellé → commande 14 px au bureau.
Noms : `.set-grp`, `accountPrefsHtml`.

## A1397 — « Synchroniser entre vos appareils » est un interrupteur

**Constat M7** : un bouton « Non » à pastille, seul réglage oui/non de l'application dessiné autrement.
**Décision.** `swHtml` (`.tg-sw`, `role="switch"`), étiqueté par son libellé (`aria-labelledby`). `.ss-tog` et
`.ss-dot` purgées (zéro émission, vérifié). Témoin : la chaîne de `sessSyncPrefHtml` porte `tg-sw` et plus `ss-tog`.

## A1398 — « À faire » : le type en sur-titre, la tâche en titre

**Constat M6** : type et tâche partageaient le même titre gras, trois lignes à lire.
**Décision.** Dans « À faire » (`o.af`), une tâche qui a un texte : le type en sur-titre (`.su-ty`, 12/700, gris), le
texte en titre sur trois lignes au plus (`.su-l3`) ; type « autre » sans sur-titre. La coche et le crayon s'alignent
sur la première ligne du titre. `suiviTaskTete` tirée de `suiviTaskLabel`. Prolonge A1116.
**Mesure après** : « À revoir » au-dessus, la tâche en trois lignes, rangée de 127 px (390) et 108 px (1 440).

## A1399 — « Veille et IA » dit ce que fait chaque réglage, sans mot d'informaticien

**Constat M11** : MeSH, nom de modèle, consignes « D'origine » en liste, interrupteurs sans effet dit.
**Décision.** Chaque tâche d'IA dit son effet en une ligne (`IA_TASKS[].fait`) ; « termes MeSH » devient « mots-clés de
recherche » ; les consignes deviennent une rangée qui mène à leur page (`_iaPg='cons'`, `iaConsListHtml`, valeur
`iaConsVal`) ; une voie branchée dit « branchée » ou « modèle à choisir », le nom du modèle reste dans l'écran de la clé
(la fenêtre d'envoi nomme toujours le fournisseur, A874). « Vos demandes partent chez… » sous le groupe « Avec votre
IA ». Les libellés d'Administration › IA ne sont pas touchés (PARTIEL).

## A1400 — La rangée d'une parution : « Écarter » se tait

**Constat M10** : « Écarter » seul mot en bleu d'action, trois dessins de commande.
**Décision.** `.vl-acts .linkbtn` à droite, en gris (`--ink-2`), 40 px de haut ; `.vl-acts .btn.sm` sans ombre.
Applique A946 (Lu · À confronter · Écarter).

## A1401 — Les membres d'une bibliothèque en liste groupée

**Constat M8** : cartes bordées avec un menu déroulant du système dans chacune.
**Décision.** `#membersModal .mem-list` en carte à filets, rangée de 52 px, e-mail 15/600 coupé en « … », le rôle en
valeur grise et un chevron dessiné (`.mem-sel::after`) sous un `<select>` transparent (16 px au doigt, règle 9) ; le
badge de lecture seule devient une valeur. Non mesuré à l'écran (compte et bibliothèque partagée requis).

## A1402 — La page « Compte » : une rangée « Synchroniser maintenant », « Se déconnecter » à part

**Constat M12** : deux boutons jumeaux pleine largeur.
**Décision.** La carte d'identité porte une rangée « Synchroniser maintenant » (bleu d'action, l'heure du dernier
passage en valeur, `syncQuand`, `#authSyncT`) ; « Se déconnecter » est une rangée centrée dans sa propre carte, 20 px
plus bas (`.acct-outg`). `.acct-acts` purgée. Prolonge A1293 (rangées). Non mesuré à l'écran (compte requis).

## A1403 — « Supprimer » d'une tâche loin des deux autres, sans cadre

**Constat M13** : bouton cerclé de rouge à 10 px d'« Annuler ».
**Décision.** `#suiviEdFoot>.btn.danger` poussé à gauche (`margin-right:auto`), sans cadre ni fond, texte `--crit` à
13,5 px. **Mesure après** : fond et bord transparents, texte rouge, 13,5 px.

## A1404 — Les fenêtres du territoire à leur largeur

**Constat M15** : 720 px pour presque toutes, la règle `.ai-modal.page .ai-card` l'emportant sur `.dlg-480`.
**Décision.** Au-delà de 780 px : tâche de suivi, réglages de l'IA, membres, corbeille et écran de la clé à
`--dlg-std` (480), corbeille vide à `--dlg-confirm` (420, classe `vide` posée par `renderTrash`) ; la date d'une tâche
à 200 px. **Mesure après** : tâche 480 px, corbeille vide 420 px (1 440) ; pleine largeur au téléphone, inchangé.

## A1405 — Un réglage que le serveur n'a pas encore : dit en mots d'établissement

**Constat M9** : « Rejouez supabase/schema.sql (v5.113) » à la place du réglage.
**Décision.** `admSchema` dessine un état vide (`.adm-emp`) : « Pas encore disponible sur ce serveur », « Il arrive avec
une mise à jour du serveur de l'établissement. La personne qui l'héberge sait la faire. » ; l'instruction technique
derrière « Voir la marche à suivre ». **Mesure après** : 23 mots visibles, aucun chemin de fichier hors du repli.
Amende la présentation d'A494-A495.

## A1406 — « Quotas et corbeille » : cinq nombres, pas un pavé

**Constat M14** : 289 mots à lire pour cinq nombres, champs gris d'aspect désactivé.
**Décision.** Une phrase d'introduction ; une rangée par quota, le libellé et « le plus rempli : n · défaut d »
(`quotaLigne`, pure) à gauche, un champ blanc bordé de 96 px à droite (`.adm-qin`) ; les bornes ne se disent qu'après une
saisie hors limites (`_adm.qtHors`) ; définitions et explications derrière « En savoir plus » ; la corbeille sur le même
dessin. Le repère complet reste en `title` (`quotaRepere`, testée). **Après** : environ 55 mots visibles, compté sur le
gabarit (non mesuré à l'écran : compte administrateur requis). Amende la présentation d'A688.

## A1407 — « Bibliothèques » et « Confirmer » ne se coupent plus

**Constat M3** : « Biblio-thèques » coupé au téléphone, la valeur « Perso et n partagées » prenant 133 px ; « Confirmer »
coupé dans le segmenté des règles au bureau.
**Décision.** La valeur dit « n partagée(s) » ; `.me-v` cède sa largeur (`flex:0 100 auto`) avant le libellé ; au-delà
de 900 px, `.adm-tseg` à sa largeur naturelle et ses boutons sans césure. Complète A1114, A1126.

## A1408 — La voix des messages : le soignant, pas le logiciel

**Constat D11** : près d'un message sur deux en avertissement, et beaucoup parlent du logiciel (« navigateur »,
« stockage saturé », « JSON abîmé », « rejouer schema.sql », « l'app »).
**Décision.** Trois familles : la panne ou la perte garde « ⚠ » ; la consigne de saisie (un plafond, « au plus »,
« d'abord ») n'en porte aucun ; l'accusé est court. Une idée par phrase, deux-points plutôt que tiret long ou
parenthèse. « Stockage saturé » → « Plus de place sur cet appareil » ; « navigateur » → « cet appareil » ; « l'app » →
« l'application » (partout dans le texte affiché) ; « JSON » et « cloud » quittent les messages ; les deux messages
« administrateur : rejouer schema.sql » disent « le serveur de l'établissement doit être mis à jour ». Une quarantaine
de messages réécrits (notifications, bandeau de stockage de secours, alarmes, code à viser, import).
**Garde-fou** : `check-typo` § 4 — mots refusés dans le texte d'un `toast(`, `confirmDlg(` ou `announce(` ; « ⚠ »
refusé sur une consigne ; les messages de plus de 16 mots ne peuvent que diminuer (cliquet `MSG_LONGS` = 51). Vérifié
capable d'échouer (« navigateur » réintroduit → rouge).
**Formes écartées** : limite stricte de 16 mots tout de suite (51 messages à réécrire, dont des refus du serveur qui
portent leur cause : chantier à part, le cliquet le tient).


# Chantier « signes » : pictogrammes tracés, polices aux signes cliniques, croix, ligne d'identité

**Origine.** Audit design v6.48 (constats T1, T9, M5, T10, T12, T13), tous approuvés par l'auteur, y compris la mise à jour
des polices embarquées (règle 13 : décision explicite). Mesures : Chromium headless, 390 × 844, 820 × 1180, 1440 × 900,
clair et sombre, sonde de rendu (nœuds texte et pseudo-éléments, police réelle par CDP `CSS.getPlatformFontsForNode`).

## A1414 — Un pictogramme est un tracé de la table, jamais un caractère

**Constat T1** (mesuré) : 22 pictogrammes écrits en caractères (◎ ! ⇣ △ ? ▤ # des pastilles de section, ⇄ du menu ⋯,
⠿ des poignées, « ＋ » des ajouts et des gestes de la Conduite, « ▲ Exercice », « ● Session », « ▸ », ★ ⏱ ◆ ≡ de
l'éditeur, ⚠ ▶ ✓ ↺ de la Page) ; aucun n'est dans Manrope, IBM Plex Mono ni Source Serif 4 — six polices de repli les
dessinaient (Inter, DejaVu Sans, Liberation, FreeSerif, WenQuanYi…), chacune à sa graisse et à sa taille, à côté
d'icônes tracées. Sonde de rendu, avant : 30 sites hors police sur le tour d'écrans (accueil, Bibliothèques, Suivi, Moi,
fiche ACR, menu ⋯, Tout voir × 3, éditeur, protocole neuf, session) ; après : 0 à 390 px, 0 à 1440 px en sombre (hors
« △ » accolé à un mot, voir plus bas).

**Décision.** Applique A106 (« un glyphe vient de uiIcon, jamais écrit en clair ») et A13 jusqu'au bout.
- La table `uiIcon` gagne 20 tracés au gabarit commun (grille 24, trait 2, bouts ronds ; les formes pleines le disent
  dans leur tracé, comme `play`) : `target` ◎, `excl` !, `tri` △, `quest` ?, `refs` ▤, `route` ⇣, `hash` #, `swap` ⇄,
  `grip` ⠿ (trait 3), `more` ⋯ (trait 3), `x` ✕ ×, `loop` ↺, `dot` ●, `ring` ○, `sq` ■ ▪, `dia` ◆, `diao` ◇, `star` ★,
  `exo` ▲ (plein), `enter` ↵. Les autres signes prennent un tracé existant : ⏱ `stopwatch`, ▶ ▸ `play`, ≡ `book`/`list`,
  ⛶ `expand`, ▣ `img`, ↗ `link`, ↩ `backto`, № `counter`, ▾ ⌄ ⌃ le chevron tourné (`svg.ti.dn`/`.up`).
- `pic(nom, opts)` pose une icône DANS une ligne de texte, à son corps (1 em, classe `ti`) — là où le caractère tenait
  la place d'une lettre (« ● Session », « ⏱ lance … », « ↺ retour à »). Rendus en texte devenus HTML : `statusLbl`,
  l'état d'enregistrement `#hdrSaved`, le sur-titre et l'étiquette d'exercice, `#hdrBadge`, « Essayer ».
- « ＋ » (U+FF0B) : le tracé `plus` dans un bouton ou une rangée, « + » (U+002B, dans Manrope) dans une phrase, une
  option, un `textContent` ou un `content:` CSS (T9, geste 1).
- Le compte des participants du quai n'est plus « ⇄2 » mais `n:2` (`shareGlobTag`), peint derrière le tracé `swap`.
- Trois signes CSS deviennent un dessin CSS : la coche de la Page (`.sv-bx::after`) et du segmenté d'Administration
  sous `zw430`, le △ du minuteur bientôt échu (`clip-path` évidé — un triangle PLEIN est l'exercice).
- Le sommaire d'un protocole (`.rt-sum::before` « ≡ ») devient un élément `.rt-ic` portant `list`.
- **Ce qui reste du texte, et pourquoi.** Un signe ACCOLÉ À UN MOT qui porte son registre (« △ À relire » dans une
  phrase, « ⚠ » d'une notice, « ✓ au journal ») reste un mot marqué : le mot et le registre restent (consigne de
  l'auteur). Les flèches de texte (→ ← ↑ ↓, désormais dans la police, A1415), les touches de clavier (⌘K, ⇧⏎ dans
  `<kbd>`), « × » de multiplication (« ×2 »), les puces reconnues dans un texte COLLÉ (`MD_PASTE_BUL`, `STEP_PUCE_RX`,
  marquées `picto-texte`) sont du texte. Les ↶ ↷ ↻ ⟳ des messages ne sont pas dans le constat.
- **Garde-fou** : `check-icons`, sens 4. (a) liste fermée de 33 points de code interdits hors commentaire (exception
  marquée `picto-texte` sur la ligne) ; (b) la PLACE d'un pictogramme — `aria-hidden="true">X<`, `ic:'X'`, `g:'X'`,
  `content:"X"`, `>×</button>` — ne peut porter un signe hors des polices. `pic` est vérifié contre la table comme
  `uiIcon`. Vérifié capable d'échouer : « ＋ » remis dans un libellé et « ⚠ » dans une place → rouge, fichier restauré →
  vert.

**Harnais et tests mis à jour** (ils encodaient l'ancien rendu approuvé) : `tests.html` (`targetNeufTxt` → « + Nouveau
bloc », `shareGlobTag` → `n:2`), `audit-exercice`, `audit-partage`, `audit-doctrine` (« ● Session », « ● Partagé »…
cherchés sans le caractère) ; ↗ ▾ ⏱ ↺ ＋ △ ≡ ◇ ■ des sections A1203, A1176, A1226, A1229,
A1277, A1285-A1286, A900, A772, A807, A394/A450, P4, Horodater : lus comme tracé ou retirés du motif), `audit-k5`
(la coche de `#hdrSaved`, ▣ de la vignette).

*Précise A106, A13, A345 (le glyphe des étapes de la Page), A1293 § 1 ; aucune n'est renversée.*

## A1415 — Les polices embarquées portent les signes cliniques

**Constat T9** (mesuré, CDP) : ≥ ≤ ≠ ≈ → ← μ Δ α β ᵉ ʳ ₂ ⁴ manquaient aux trois familles (sous-ensemble « latin » de
Google Fonts) : un seuil « Chocs délivrés ≥ 3 » s'écrivait dans une autre police que son texte (Inter, DejaVu Sans
Mono, Liberation Serif selon la famille). Après : tous sortent de la police embarquée, sauf α β en Plex Mono (absents
de la fonte amont) et ↔ (absent de Manrope et Source Serif 4 : retiré de la plage). ⁺ ⁻ (U+207A-207B), proposés
par l'audit, n'existent dans AUCUNE des fontes amont : ils restent hors plage (le repli les dessine, comme avant).

**Décision** (décision explicite de l'auteur sur les actifs, règle 13).
- Les quatre fichiers sont refaits depuis les sources officielles (`google/fonts`, OFL), mêmes graisses et axes
  (Manrope variable `wght` 200-800 ; Plex Mono 600 et 700 ; Source Serif 4 instanciée `wght 600, opsz 14`, le point
  dont Google tirait son « 600 »), par un script reproductible `scripts/fonts-subset.py` (fontTools + brotli, hors
  dépendances du dépôt). Mêmes fonctionnalités OpenType (Manrope garde `tnum`, A1419), sans hinting.
- Plage = l'ancienne (aucun point de code perdu, vérifié) + U+02B3, U+0394, U+03B1-03B2, U+03BC, U+1D49, U+2070,
  U+2074-2079, U+2080-2089, U+2190-2193, U+2206, U+2248, U+2260, U+2264-2265. Glyphes ajoutés seulement où l'amont
  n'a pas le point de code : ᵉ et ʳ dans Manrope et Plex Mono sont un COMPOSITE du e et du r de la fonte, à l'échelle
  de ses chiffres supérieurs (chasse 600 gardée en mono) ; en Plex Mono, μ et Δ pointent le dessin de µ et ∆.
  Manrope perd sa table HVAR (avances lues dans gvar).
- `@font-face` : la même `unicode-range` sur les quatre déclarations. Tailles : 24 448, 10 272, 10 208, 22 552 octets.
- `vendor/fonts/README.txt` dit les sources (version, empreinte), la plage, la procédure, les tailles et les empreintes ;
  **la clé de cache** `STATIC_CACHE` de `sw.js` passe à `aides-cognitives-static-v2` — sans elle, l'installation
  n'écrit « que ce qui manque » et aucun appareil installé ne recevrait les nouvelles polices (le piège de PDFJS_CACHE).
  `check-vendor` relie désormais la clé du README à celle de `sw.js` et compare l'empreinte SHA-256 de chaque police ;
  vérifié capable d'échouer (clé divergente ; un octet ajouté).
- Reste à faire par l'auteur (règle 13) : le test sur un appareil DÉJÀ INSTALLÉ, mode avion.

## A1416 — La croix se dessine, le retour d'une page se lit au-dessus du titre

**Constat M5** (mesuré) : « × » en 17,5 px — 8,7 px de signe dans une cible de 40 px (22 %) ; quatre fenêtres sur sept
avec la croix nue. Dans « Veille et IA › Réglages détaillés », « ‹ Veille et IA » était écrit SOUS le titre.

**Décision.**
- La croix de 52 boutons (les 32 `.ai-x` et 20 croix de rangées, de puces, de bandeaux) devient le tracé `x` (14 px,
  trait 2, bouts ronds). `.ai-x` est un rond `--work` de 40 px (`border-radius:50%`) dans toutes les fenêtres, pages
  comprises ; mesuré : 40 × 40, tracé 14 × 14, aux trois formats. « Terminé » (`.sst-ok`) et « Fermer » de « Tout voir »
  (`.pm-close`) gardent leur forme : ce sont des mots, non des croix.
- Les pages de la fenêtre « Veille et IA » posent leur retour AU-DESSUS du titre (`#iaSetBack`, peint par
  `iaSetTitre`), comme toute tête de feuille (A480) et « ‹ Règles » d'Administration (A494) ; mesuré à 390 px : retour à
  y = 18, titre à y = 54 (avant : sous le titre). `iaPgTete` est purgée (grep : zéro émission). Le focus d'une page qui
  descend va sur ce retour ; d'une page qui remonte, sur la porte d'où l'on vient (inchangé).
- `check-icons` refuse un bouton dont tout le contenu est « × ».

*Amende A896 et A945 (le retour des pages de la fenêtre) ; applique A480 ; ne touche pas A1031 (comportement de la
croix).* **Harnais** : `audit-doctrine` cherche le retour dans `#iaSetBack`.

## A1417 — La ligne d'identité en deux lignes voulues ; le code à sa graisse réelle

**Constat T10** (mesuré à 390 px) : « SMUR · adulte · ACR · Validation : 01/2025 · » puis « à relire · exemple », un
« · » pendu en fin de ligne ; le code « ACR » en Plex Mono déclaré 500 (non embarqué, rendu en 600), son « · » composé
en mono.

**Décision** (précise A1145, amende A1232 et A1023, mots et ordre inchangés).
- La ligne (`.read-meta`, aide et protocole) porte deux groupes `.rm-g` : l'identité (catégorie · discriminant · code ;
  bibliothèque et état « validé » d'abord pour un protocole, dans son ordre), puis la validité (validation · états).
  Chaque groupe passe à la ligne EN ENTIER (éléments flexibles) ; dans un groupe, chaque information aussi.
- Le « · » est posé dans l'interstice (absolu, `left:-10px`) et la ligne rogne son bord gauche (`overflow-x:clip`, le
  rembourrage devenu marge) : un mot qui ouvre une ligne a son point hors du bord — ni « · » pendu, ni en tête (A621).
  Mesuré : 390 et 430 px « SMUR · adulte · ACR » / « Validation : 01/2025 · à relire · exemple » ; 320 px, la validité
  coupe à son tour, sans point en bout ; 820 et 1440 px, une seule ligne comme avant.
- Le code : `.rm-code`, Plex Mono 600 déclaré (sa graisse réelle) ; son point en Manrope. Le style en ligne
  `font-family` est retiré du gabarit.
- `.rm-by` n'a plus de règle propre (son point est le générique) ; gardée comme crochet du témoin A1023 (exemption
  nommée de `check-classes`). Témoin A1023 mis à jour : le point est le `::before` de « modifiée par », rogné en tête.

## A1418 — La coupe des phrases

**Constat T12.** **Décision** : `text-wrap:balance` sur `.empty` ; `text-wrap:pretty` sur `.md-p`, `.md-q`,
`.pos-body`, `.g-note`, `.tk-empty`, `.notice`, `.pre-rn`. Amélioration progressive (un moteur qui l'ignore coupe comme
avant). Mesuré : valeurs calculées `balance`/`pretty` sous Chromium.

## A1419 — Les chiffres d'un compte qui change sont tabulaires

**Constat T13.** **Décision** : `font-variant-numeric:tabular-nums` (fonction `tnum` de Manrope, gardée dans le
sous-ensemble A1415) sur `.ovp-n`, `.tmr-lab`, `.hc-cnt`, `.ctg-n`, `.ctg-en`, `.conf-sub`, `.pf-n`, `.eso-s`, et sur
toute la session (`.ov-block`, `#cbTimers`, `.rt-dock`, `#sessionDock`), sous `:where()` — sans spécificité, une règle
plus précise garde la main. Mesuré : la largeur du chrono de la capsule ne bouge plus d'une seconde à l'autre (74,3 px).


# Chantier « système » : le jeu de styles de la session, les trois familles, l'échelle, et les restes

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
  dégradé d'A510, les mots du quai repassent en 700 ; la base de « Horodater » passe de 5,75 à 5,3 corps (puis 5,15, rectificatif ci-dessous)
  (`calc(5.3 * var(--t-cap) + 2px)`, 65,6 px pour un mot de 59,4) : le nom de la complication garde 66 px pour 62,4.
- `ol.steps:not(.rev)>li>.txt>.stp-mks>.stp-mk{white-space:nowrap}` — un mot de tête est un atome ; il passe entier à
  la ligne vers le haut (A1202) ; `html.zw360 …>.stp-mk{letter-spacing:0}` (0 est sur l'échelle d'A1292) : « DOUBLE
  CONTRÔLE » tient dans sa colonne (157,6 px pour 162).

**Mesuré** : `audit-doctrine` « QUAI · texte agrandi » (8 tailles), « A1202 », « A1259 », « A1103 » : 17/17.

**Rectificatif (CI de la PR)** : à 360 × 130, « Bronchospasme » (94 px) tenait dans 94 px au pixel près — vert ici,
coupé sur le Chromium de la CI, au texte un rien plus large (« A1259 · 360 px, 130 % »). Au même cran, les touches
perdent leur rembourrage de 2 px (`html.zw360 #sessionDock.lbl-fit .sd-key:not(.sd-exo):not(.sd-start){padding:0}`) :
la boîte, donc la cible, ne change pas ; le mot gagne 4 px, « Horodater » aussi. Mesuré : « A1259-A1260 », « A1103 »,
« QUAI · texte agrandi », « constance positionnelle », « le quai nomme ce qu'il cache », « PAYSAGE BAS », « la structure
survit aux ticks » : 60/60.
Sur la CI le mot mesure 98 px (94 ici) : la base de « Horodater » passe aussi de 5,3 à 5,15 corps
(`calc(5.15 * var(--t-cap) + 2px)`, 63,8 px pour 62 sur la CI, 59 ici) — « Bronchospasme » garde 99,5 px.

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


# Chantier « contrat » : un contrat de design, seule source du langage et de ses garde-fous

**Origine.** Demande de l'auteur (lot v6.48, vague 2) : « comment mettre des garde-fous pour que il y ait une unicité du
design et éviter ces écarts au fur et à mesure des mises à jour ? (même si le design change fondamentalement totalement
un jour ; et qu'on revoit tout à 0) comment garder un langage et une implémentation communs ? »

**État de départ** (mesuré sur la base du lot, commit 11c9803). Le langage existait en trois copies qui ne se
parlaient pas : (1) les blocs `:root` et `html[data-theme="dark"]` d'`index.html` ; (2) une quinzaine de constantes
recopiées dans les garde-fous (`PALIERS` de `check-type`, `POIDS`/`INTERL`/`LETTRES`/`TOKENS` de `check-echelles`,
`ECHELLE` de `check-space`, `check-radius`, `check-controls`, `DUR`/`EASE`/`SIGNAUX` de `check-motion`, `PALIERS` de
`check-paliers`, `EXEMPT_RGB` de `check-colors`, `RAMPE` de `check-tokens`) ; (3) la prose de `design/ds/GUIDELINES.md`,
rédigée à la main, dont le README dit lui-même que « rien ne signale sa péremption ». Une valeur changée dans l'une
n'était vue par aucune autre. La recopie du clair pour l'impression depuis le sombre (A662) n'était gardée par rien. Une
matière de composant (fond + bord + rayon + ombre) pouvait se réécrire à la main dans n'importe quelle règle — 58 fois
aujourd'hui, mesuré. Aucune capture de référence n'était liée à une version du langage.

Aucune valeur visuelle ne change dans ce chantier : les douze captures de référence prises avant (6 écrans × 2 thèmes)
et après sont identiques au pixel (`node design/reference.mjs --diff`), `index.html` n'est pas modifié.

## A1450 — Un contrat de design, à trois étages, seule source du langage

**Décision.** `design/contrat.mjs` (module ES, aucune dépendance) déclare en données :
- `REGLES` — ce qui ne se refond pas (registres de la règle 8, plancher 11 px, cibles 44/32, champs à 16 px, zoom,
  matières) ;
- `PRIMITIVES` — les valeurs brutes nommées : gris (rampes jour `j0-j8` et nuit `n0-n8`, A1335), vert, ambre, rouge,
  bleu, service, alpha, accents, les douze catégories (= `PALETTE`), ombres (encre `20,24,29` et cinq niveaux), familles,
  corps, graisses, rayons `r1-r4`, espacements, hauteurs, largeurs, durées, courbes, opacités ;
- `ROLES` — chaque token de `:root` et du sombre : sa famille, ce qu'il DIT, et sa valeur par thème sous forme d'une
  référence de primitive (`'gris.j3'`) ou d'un dérivé nommé et motivé (`D(expr, motif)` : transparence, zone sûre,
  `var()` d'un autre rôle) ;
- `COMPOSANTS` — bouton (`.btn`), puce (`.catchip`, `.scopebtn`), segmenté (`.seg-pill`), rangée de menu (`.mm-row`),
  carte, feuille (`.ai-card`), notice (`.notice`), champ : règle maîtresse, matière (rôles seulement), interactif ou non,
  états attendus, hauteurs, phrase d'usage ;
- `ECHELLES` — toutes les échelles fermées et leurs exemptions motivées (reprises à l'octet des garde-fous).

**Un sens unique de lecture** : une primitive n'est lue que par un rôle ; un rôle ne lit qu'une primitive (ou un dérivé
motivé) ; un composant ne lit que des rôles. La tête du fichier porte la procédure « tout revoir à zéro » (A1456).

**Ce qui change dans les garde-fous existants** : `check-type`, `check-echelles`, `check-space`, `check-radius`,
`check-controls`, `check-motion`, `check-paliers`, `check-colors` et `check-tokens` importent leurs échelles du contrat
(plus aucune constante recopiée ; l'histoire des exemptions de `check-type` reste en commentaire,
`EXEMPTIONS_HISTOIRE`). Ajouter un cran à une échelle se fait dans le contrat, et partout à la fois.

**Formes écartées.**
- Un fichier JSON : pas de commentaires, et les motifs d'exemption sont la moitié de la doctrine.
- Le contrat DANS `index.html` (un bloc `<script type="application/json">`) : servi à chaque utilisateur pour rien,
  et chaque édition exigerait de recalculer les empreintes CSP (règle 3).
- Renommer les tokens selon les trois étages (`--gris-3` → `--line`…) : interdit par le lot (un autre chantier édite
  les règles en parallèle), et inutile — le rôle garde son nom, c'est sa référence qui change. Recommandations de
  renommage : aucune n'est nécessaire au contrat ; les quelques alias historiques (`--sys-*` redéfinis en contexte) sont
  listés dans `LANGAGE.md` sous « dérivés ».

## A1451 — Les blocs de tokens sont VÉRIFIÉS contre le contrat, pas régénérés

**Constat.** `:root` et le sombre portent leur doctrine en commentaire, token par token (C-entrées, renvois A).
Régénérer les deux blocs depuis le contrat effacerait cette doctrine, ou forcerait à la déplacer dans le contrat — où un
lecteur de la feuille ne la trouverait plus.

**Décision.** Le plus robuste est de VÉRIFIER dans les deux sens et d'OUTILLER la réécriture des seules valeurs :
- `scripts/check-contrat.mjs` (point 1) : l'ensemble des tokens de `:root` = l'ensemble des rôles clairs, celui du sombre
  = les rôles qui ont une valeur `sombre`, valeur pour valeur (normalisées : casse, espaces, `#rgb`) ; un token de plus,
  de moins, en double ou d'une autre valeur est rouge et dit la ligne ;
- point 2 : la recopie du clair pour l'impression depuis le sombre (A662, `@media print`) = le clair du contrat ;
- `node design/contrat-sync.mjs` réécrit sur place les VALEURS qui diffèrent (dans `:root`, le sombre et la recopie
  d'impression), sans toucher l'ordre ni les commentaires ; `--voir` montre sans écrire. Il n'ajoute ni ne retire aucun
  token : un rôle neuf s'écrit à la main, à sa place, avec son commentaire.
Pourquoi c'est plus robuste qu'une génération : la projection est garantie exacte par le contrôle (rien ne passe s'il
diverge) ; la doctrine reste à côté de la valeur qu'elle explique ; une refonte reste un seul geste (`contrat-sync`).

## A1452 — Aucune valeur brute hors contrat ; un composant dessiné une fois ; trois étages tenus

**Décision** (`check-contrat`, points 3 à 6 ; `check-composants`, points 1, 2 et 4) :
- **(a) valeurs brutes.** Toute COULEUR écrite dans une déclaration de token, où qu'elle soit (tokens de contexte,
  accents `data-accent`, `--tcol` d'une catégorie, impression), doit être une primitive du contrat (point 3) — la
  règle 7 (`check-colors`) garde déjà qu'aucune couleur ne s'écrit hors d'un token. `PALETTE` du script = les
  catégories du contrat, `ZOOM_W_STEPS` = ses paliers de zoom (point 4). Les durées, courbes, corps, graisses,
  interlignes, espacements, hauteurs de bouton et ombres restent gardés par leurs contrôles, qui lisent désormais le
  contrat. Le rayon, lui, était gardé en VALEUR (`check-radius`) mais pas en ÉCRITURE : un rayon écrit `12px` alors que
  `--r-3` le dit est compté (point 6) — **163 aujourd'hui, CLIQUET** (`design/cliquets.json`) : il ne peut que baisser.
- **(b) un composant dessiné une fois.** La règle maîtresse de chaque composant déclare exactement la matière du
  contrat (point 1, comparaison résolue) ; toute AUTRE règle qui redéclare la matière entière (fond, bord, rayon et
  ombre, résolus aux mêmes valeurs) est une recopie (point 2) — comptée par composant, **CLIQUET** : bouton 6, puce 6,
  segmenté 1, carte 42, notice 1, champ 2, feuille 0. Un composant dont la matière ne dessine rien (rangée de menu)
  n'est pas compté.
- **(d) étages.** Un rôle ne référence qu'une primitive ou un dérivé motivé, jamais une couleur brute ; un `var()` d'un
  dérivé nomme un rôle ; un composant ne lit que `var(--rôle)` et des mots libres (`none`, `solid`, `1px`…) (point 5).

**Dette relevée, pas corrigée ici** (le CSS des règles est le domaine du chantier « systeme ») : les 163 rayons en
chiffres ; les 58 matières recopiées (42 cartes : la carte n'a pas encore de règle maîtresse, `COMPOSANTS.carte.maitre`
est `null`) ; `.ai-card` écrit `border-radius:14px` au lieu de `var(--r-4)` (même valeur).

## A1453 — Un contrôle interactif a ses états, écrits pour lui

**Décision** (`check-composants`, point 3) : chaque classe d'un composant interactif a ses états (`:hover`, `:active`,
`:focus-visible`) dans un sélecteur fait de la SEULE classe et de pseudo-classes (`.btn:hover`,
`:is(.catchip,.scopebtn):not(.on):hover` déplié) — pas un état de variante (`.btn.primary:hover`) ni prêté par un
contexte (`.lv-act .btn:hover`) : retirer le survol maître doit faire rougir même si dix contextes en redessinent un.
Dette nommée : `.catchip` et `.scopebtn` n'ont pas d'état d'appui. Point 4 : une classe qui pose `cursor:pointer` sans
aucun `:hover` nulle part est comptée — **72, CLIQUET**. Le contrôle dynamique reste `audit-survol` (A913-A914), qui
mesure le survol rendu ; ce contrôle statique dit ce qui manque avant toute capture.

## A1454 — Le langage est un document GÉNÉRÉ du contrat, vérifié

**Décision.** `npm run design:build` écrit `design/LANGAGE.md` (et sa copie `design/ds/LANGAGE.md`, poussée avec le
design system) depuis le contrat (`docLangage()` de `design/contrat-lib.mjs`) : les règles, les rôles par famille (ce
qu'ils disent, leurs valeurs claires et sombres), les dérivés et leur motif, les échelles, les primitives, les
composants et la liste des garde-fous. `check-contrat` (point 7) échoue si le fichier diffère de ce que le contrat
produit ; `design-check` le compte parmi les fichiers générés. `design/ds/GUIDELINES.md` reste rédigé à la main pour la
prose d'usage ; sa partie normative a désormais une version qui ne peut pas se périmer.

## A1455 — Des captures de référence liées au contrat

**Décision.** `design/reference.mjs` (Playwright, déjà en dépendance de développement ; aucune dépendance ajoutée)
capture six écrans — accueil, aide (Arrêt cardiaque), session et Moi au téléphone (390 × 844) ; accueil et session au
bureau (1440 × 900) — dans les deux thèmes, mouvement réduit, réseau coupé hors l'origine, rendu stabilisé (deux
captures identiques de suite). `--maj` les écrit dans `design/references/` avec `manifeste.json` (empreinte du contrat,
moteur, liste) ; sans argument, il compare l'app aux références au pixel ; `--dans <dossier>` et `--diff <a> <b>`
servent les comparaisons avant/après. `check-contrat` (point 8) échoue si l'empreinte du contrat (SHA-256 de ses
primitives, rôles, composants et échelles) n'est plus celle du manifeste ou si une capture manque : **changer le contrat
exige de reprendre les références, donc de les regarder.** L'horloge n'est pas figée (`page.clock` bloquait l'amorçage) ;
la stabilisation suffit (deux passes complètes identiques, vérifié).

## A1456 — Les garde-fous éprouvés ; la procédure « tout revoir à zéro »

**Garde-fous.** `check-contrat` et `check-composants` entrent dans `npm run check` (33 → 35). Chacun a été vérifié
CAPABLE D'ÉCHOUER, défaut réintroduit puis fichier restauré (20 cas, tous rouges) : `:root` ≠ contrat ; sombre ≠
contrat ; impression ≠ clair ; couleur brute dans un token de contexte ; `PALETTE` modifiée ; `ZOOM_W_STEPS` modifié ;
composant du contrat qui lit une valeur brute ; un rayon en chiffres de plus que le cliquet ; `LANGAGE.md` édité à la
main ; manifeste d'un autre contrat ; règle maîtresse de `.btn` d'une autre matière ; une matière de bouton recopiée ;
`.btn:hover` retiré ; une classe cliquable sans survol ; et, pour les contrôles refactorés, un cran retiré du contrat
fait rougir `check-radius`, `check-space`, `check-controls`, `check-type` (corps 15 retiré, une règle à 15 px ajoutée)
et `check-tokens` (un gris de la rampe changé). `contrat-sync` a été éprouvé dans les deux sens (une primitive changée →
deux valeurs réécrites, `:root` et impression → `check-contrat` ne réclame plus que la doc et les références).

**Procédure « tout revoir à zéro »** (écrite aussi en tête de `design/contrat.mjs`) :
1. Réécrire les valeurs des PRIMITIVES (et, au besoin, la liste d'une échelle). Les noms des rôles ne changent pas si
   leur sens ne change pas.
2. Un rôle qui naît ou disparaît : l'écrire dans `ROLES`, puis dans `:root`/sombre (`check-contrat` dit lesquels),
   puis dans les règles qui le lisent (`check-tokens` dit les morts et les fantômes).
3. `node design/contrat-sync.mjs` — réécrit les valeurs des deux blocs et de la recopie d'impression.
4. `npm run check` — tout ce qui sort des nouvelles échelles est dit, règle par règle ; les cliquets ne remontent pas.
5. `npm run design:build` — régénère `LANGAGE.md` et `design/ds/`.
6. `node design/reference.mjs --maj` — reprend les références, et on les regarde.

**Un autre chantier ajoute un token** : il l'écrit dans `index.html` ET dans `ROLES` (référence de primitive, primitive
neuve dans la bonne famille, ou `D(expr, motif)`), puis `npm run design:build` et `node design/reference.mjs --maj`.
Un token redéfini dans une règle (contexte) n'entre pas dans `ROLES` : seule sa couleur doit être une primitive.

**Amende** : A1292 (les échelles fermées de graisse, interligne, interlettrage, corps et ombre ne vivent plus dans
`check-echelles` mais dans le contrat), A1087 (durées et courbes), A1088 (hauteurs de bouton), A1335 (rampes de gris) —
mêmes valeurs, autre lieu. Étend la règle 7 (une couleur de token est une primitive du contrat).


# Chantier « vert » : la fusion des huit chantiers, passe d'audit complète

**Origine.** Après la fusion des huit chantiers du lot v6.48 (A1314-A1456), la passe complète d'`audit-doctrine` et
d'`audit-survol` avait des rouges : deux chantiers qui se défont l'un l'autre (régressions de fusion), et des témoins qui
encodaient un dessin que le lot a changé. Ce fichier ne garde que ce qui est tranché de neuf ; le reste est consigné
dans le message de commit.

## A1460 — La nuit, le filet de « Démarrer » est celui de ce qui se vise (amende A1334 pour ce bouton)

**Constat** (`audit-doctrine`, « QUAI · le geste d'entrée se détache de sa barre », planche 18) : la nuit, le filet de
« Démarrer » ne tenait plus que 1,86:1 contre la page (3:1 exigé). Le bouton portait `--work-line`, que A1334 a ramené à
#39414c, filet DÉCORATIF des cartes (1,53:1 sur la carte, 1,86:1 sur la page) — A1334 laisse expressément le 3:1 à
`--ctl-line`, « ce qui se VISE ». Le geste d'entrée de la session, hors session, est posé sans matière sur la page : la
nuit, sans ombre (`--shadow-work: none`), son périmètre est sa seule limite.

**Décision.** `html[data-theme="dark"] .sd-key.sd-start{border-color:var(--ctl-line)}` — 4,05:1 sur la page (`--amb` #0d0f13). Le jour ne
change pas (l'ombre de carte le détache, témoin inchangé) ; « Exercice » garde son contour pointillé.

**Amende** **A1334** (un seul filet de carte la nuit) pour ce seul bouton : un contrôle qu'on vise n'est pas une carte.
