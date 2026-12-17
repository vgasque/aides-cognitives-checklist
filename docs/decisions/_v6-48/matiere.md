# Lot v6.48 — chantier « matière » : les échelles de la matière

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
