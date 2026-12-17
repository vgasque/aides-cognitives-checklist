# Lot v6.48 — chantier « éditeurs » : la lecture et l'écriture d'un protocole, l'éditeur d'aide, le papier, la marque

**Origine.** Audit design de la v6.47 (constats E2 à E14, I9, D1, D2, D3, D5, D12), mesuré dans l'application réelle à
390 × 844, 820 × 1180 et 1440 × 900, en clair et en sombre. L'auteur a répondu : « OK go pour corriger ABSOLUMENT TOUS
les constats ». Ce mandat vaut aussi pour les constats qui rouvrent une décision : chacune est amendée ici, par écrit.
Numéros réservés au chantier : A1374 à A1393. Ils sont attribués jusqu'à A1391 ; A1392 et A1393 restent libres.

## A1374 — Le texte d'un protocole a une mesure, et l'éditeur écrit à la largeur de la lecture (E2)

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
