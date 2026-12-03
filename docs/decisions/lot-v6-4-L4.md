# Lot v6.4 · L4 — l'éditeur des minuteurs, compteurs et complications ; le pied de l'écran d'entrée (A_L4_1-A_L4_7)

> Fichier normatif. Les jetons `A_L4_n` sont provisoires : ils reçoivent leur numéro A à l'intégration du lot v6.4
> (règle « Écrire la décision » d'AGENTS.md). Ne jamais renuméroter un numéro A une fois attribué.

**Origine.** La revue d'usage (planches P09 « éditeur », P10 « écran d'entrée », R16 « mesures », planche 10 révisée)
validée par l'auteur : « Planche 9 : OK » ; planche 10 → R16 : « la pastille reste », « N° 16 : Planche 10 OK » ;
« Planche 15 : OK » (le retrait de la barre). Relus avant le code : A377, A383, A403, A440, A462, A520, A521, A571,
A613-A631, A716, A806, A852, A857, A881, A912.

**Mesures d'ensemble** (ACR d'exemple, 390 × 844, tactile, Chromium ; avant = la base du lot, mesurée sur la même sonde) :

| Ce qu'on mesure | Avant | Après |
|---|---|---|
| Section « Minuteurs & compteurs » de l'éditeur | 1 330 px | 309 px |
| Section « Complications » de l'éditeur | 222 px | 108 px |
| Page de l'éditeur d'aide, entière | 6 025 px | 4 674 px |
| Pied « Suivi » de l'écran d'entrée, 390 px | 212 px | 76 px |
| Pied « Suivi » de l'écran d'entrée, 1 280 px | 188 px | 76 px |

## A_L4_1 — Un minuteur, un compteur, une complication : une rangée résumée, une feuille de réglages

**Le constat, mesuré.** Chaque objet était une carte de champs ouverte (nom, « Nom court », durée, « Cycle »,
échéance, pas, départ, liaison…), l'un sous l'autre : la section des outils de l'ACR d'exemple mesurait 1 330 px au
téléphone, deux écrans de défilement pour quatre objets dont on règle les champs une fois. Lire ce que fait un objet
demandait de lire tous ses champs.

**Décision.**
- **Une rangée par objet** (`tmRowHtml`, `.tmr`) : l'icône de la porte « ＋ » (A912 : une alarme sonne, un
  chronomètre monte, № compte, l'éclair), le nom, et une sous-ligne qui dit l'objet en mots, celle de la planche :
  « 2 min · se relance · lancé par « RCP immédiate » +1 » (`tmResume`), « compteur · compté par « Choc » · relance
  « Cycle RCP » » (`cnResume`), « ouvre le bloc « FV réfractaire » » (`cxResumeTxt`). Un défaut se dit à sa place, en
  △ (« △ sans durée », « △ cible à choisir »). Ces trois fonctions sont PURES et testées.
- **La rangée ouvre SA feuille** (`#tmSetModal`, `tmSetOpen`) : la grammaire de « Réglages de l'étape » (A383),
  feuille du bas au téléphone, « OK » en tête, la suppression en pied (« Supprimer le minuteur »). Les champs y
  vivent ; rien ne change dans le modèle.
- **L'étiquette « CYCLE » part** : « se relance » le dit dans la sous-ligne, et l'interrupteur « Se relance » le règle
  dans la feuille (« repart seul à chaque sonnerie » / « sonne une fois, puis attend »). `.blk-type.tm-kind` est purgé.
- **A716 tient** : chaque champ de la feuille relit l'éditeur derrière elle (`tmSetRedoEd` : `keepAnchor` puis
  `renderEditor`), la feuille n'est pas redessinée sous le doigt et son champ garde le focus. Le mécanisme change de
  lieu — la relecture était faite depuis le champ de la carte —, pas de règle.
- **La porte « ＋ » crée dans la feuille** : l'objet créé (A912, `edAdd`) ouvre sa feuille, le curseur dans le nom ;
  la rangée est ancrée derrière. La poignée ⠿ reste sur la rangée (à partir de deux, A808).
- **A440 est suivi** : « vers le compteur » des Réglages d'une étape ouvre la feuille du compteur
  (`modalHandoffClose` puis `tmSetOpen('n', i)`).
- Purge (règle 14) : `.tmedit`, `.tme-*`, `.cx-edit-row`, `.cx-edit-ic`, `.cx-short`, `.cx-tgt*`, `.cn-uses`,
  `.tme-more`, et les écouteurs de la carte ; vérifié au grep (zéro émission).

**Le piège, payé pendant le lot.** La fonction de la sous-ligne d'une complication s'est d'abord appelée
`cxResume`, nom déjà pris par la REPRISE d'une complication en session (`cxResume(f,id)`). Une seconde déclaration de
même nom écrase la première sans erreur ; « Reprendre » ne marchait plus en session, et `check-fns` ne voit pas les
doublons. `audit-complications` l'a attrapé. Renommée `cxResumeTxt`.

**Témoins.** `tests.html` (groupe « A_L4 ») : sous-lignes d'un minuteur, d'un minuteur sans relance lancé par un bloc, d'un
compteur, d'une complication, cible absente. `audit-k5` : la porte crée l'objet dans sa feuille (rangée à l'écran,
feuille ouverte, focus dans `#tmsNom`) ; la rangée d'un compteur garde sa poignée sur sa ligne ; chrono, « Se
relance », cible et champs numériques réglés dans la feuille. `audit-doctrine` (ancrage de la porte, A641 ; Q1 : le minuteur créé par une proposition de relecture s'ouvre dans sa
feuille ; A808 : l'intitulé d'une carte borde l'ICÔNE d'une rangée, la rangée allant d'un bord à l'autre — témoin
réécrit, la propriété reste ; « la porte ＋ amène sur ce qu'elle crée » : la section des outils, raccourcie, arrive
près du bas de l'éditeur — à 844 px le compteur créé bute à 154 px au lieu de 109-133, la page ne pouvant défiler plus ;
à la butée, le témoin exige la rangée sous les couches collantes et au-dessus de sa feuille).
`audit-complications` : la cible se choisit dans la feuille, qui reste ouverte, et la rangée dit « ouvre … ».
`audit-a11y` : trois écrans de plus (réglages d'un minuteur, d'un compteur, d'une complication). `audit-survol` :
trois écrans de plus ; il a trouvé « OK » sans réponse au survol (`.ai-x.sst-ok`, corrigé pour les trois feuilles de
réglages : `#stepSetModal`, `#miModal`, `#tmSetModal`).

**Formes écartées.**
- Garder les champs ouverts et seulement les resserrer : la section restait au-delà d'un écran.
- Une rangée « ＋ Ajouter un minuteur » dans la section : la porte « ＋ » de l'éditeur est la seule (A912), une
  seconde porte ferait deux chemins pour le même geste.
- Une feuille par TYPE de réglage (durée, liaison…) : un objet, une feuille.

## A_L4_2 — Le nom court n'est demandé que s'il sert, avec l'aperçu de la touche (amende A403, A806)

**Le constat.** Chaque minuteur, compteur ou complication portait un champ « Nom court », toujours affiché, rempli
dans la plupart des cas d'un nom qui tenait déjà. Le nom court n'existe que pour la capsule et le quai (A403).

**Décision.**
- La feuille montre **la touche telle qu'elle paraîtra** (`tmQHtml`, `#tmsQ`) : « Dans la capsule » (minuteur,
  compteur) ou « Sur le quai » (complication, avec l'éclair), la touche, et son état en mots : « tient en entier »,
  « abrégé d'office », « coupé dans sa tuile » (un compteur ne s'abrège pas, sa tuile coupe la troisième ligne, A462)
  ou « nom court ». L'aperçu suit la frappe du nom.
- **Le champ « Nom court » ne paraît que si le nom ne tient pas, ou si un nom court est déjà écrit.** Le budget est
  celui que l'affichage applique déjà : 14 caractères pour un minuteur (`SHORT_TM`, précision entre parenthèses
  retirée : `nomBase`, `tmTient`), 20 pour une complication (`SHORT_CX`, `cxTient`) ; un compteur tient si ses mots
  se rangent en deux lignes de 63 px (`CN_LIGNE_PX`, mesuré à 390 px avec quatre tuiles : 63,4 px, « Adrénaline »
  en prend 62,9 ; `cnTient`, mesure au canevas `cnMesure`).
- **A806 tient** — rien ne paraît au fil de la frappe : allonger le nom fait paraître un bouton « Nom court… » sur la
  ligne de l'aperçu, de hauteur fixe, et c'est ce geste qui ouvre le champ, le curseur dedans. L'état du champ est
  décidé à l'ouverture de la feuille (`_tms.court`), jamais pendant la saisie. **Mesuré, puis corrigé** : sur une
  seule ligne, l'état et « Nom court… » passaient à la ligne dès que le nom s'allongeait (aperçu 44 → 76 px à 390 px,
  pris par le témoin) ; ils ont désormais TOUJOURS leur ligne (`.tms-qe`, 32 px) et la touche d'un compteur toujours
  ses deux lignes : l'aperçu mesure 76 px à 390 comme à 1 280, avant et après la frappe.
- Ce qui amende : A403 disait le nom court « surchargeable » partout ; il l'est toujours, mais seulement là où il sert.
  A806 décrivait l'aide du nom court « au focus seulement » : il n'y a plus de phrase d'aide, l'aperçu la remplace.

**Témoins.** `tests.html` : `tmTient`, `nomBase`, `cxTient`, `cnTient` (mesure factice). `audit-doctrine`, section
A806 réécrite : absent quand le nom tient ; nom allongé → « Nom court… » paraît sans faire sauter l'aperçu (hauteur
égale au pixel) ; le geste ouvre le champ, focus dedans.

**Forme écartée.** Le champ « Nom court » toujours visible, grisé quand inutile : il demandait encore une décision à
chaque objet.

## A_L4_3 — « Lancé par » : le lien d'A377 se lit depuis le minuteur

**Le constat.** La coche d'une étape lance un minuteur (A377), un bloc le minute à son entrée, le ＋ d'un compteur le
relance (A440). Tout se réglait du côté de l'étape ou du compteur ; le minuteur ne disait pas qui le lançait.

**Décision.**
- La feuille d'un minuteur porte **« Lancé par »** (`tmLanceurs`, PURE) : chaque étape (« Bloc 1 · RCP »), le bloc
  (« à chaque entrée dans le bloc »), le compteur (« son ＋ le relance »). Une étape ouvre ses Réglages, un compteur
  sa feuille, un bloc mène au bloc. Rien ne le lance : « il part à la main, depuis sa tuile ».
- **« ＋ Lier une étape… »** choisit une étape (`openPickMenu`) et écrit `item.starts` — le même champ que « Ce que fait
  la coche » des Réglages (A383) : un lien par étape, il remplace celui qu'elle avait (et `counts`), la liste le dit.
- Un minuteur qui se relance ET que quelque chose relance garde l'avertissement de boucle (`lkWarnHtml`), dont le mot
  suit : « éteignez « Se relance » dans les réglages du minuteur ».
- La sous-ligne de la rangée le résume (« lancé par « RCP immédiate » +1 »). Le compteur a le pendant, « Compté par »
  (`cnComptes`), et « Le ＋ relance » en sélecteur.

**Témoins.** `tests.html` : `tmLanceurs` (étape, bloc, compteur), `cnComptes`. `audit-k5` : la feuille du compteur.

## A_L4_4 — Les notes de doctrine quittent l'écran pour le glossaire (amende A806)

**Décision.** « Chaque bouton de plus dilue les autres » (sous la section des complications) et « posée dans un bloc
par les Réglages d'une étape » (sous les revues) étaient des définitions, répétées à chaque ouverture de l'éditeur.
Elles vont au glossaire de « Prendre en main » (`GLOSSAIRE`) : « Complication » gagne « Une à trois par aide : chaque
touche de plus dilue les autres », « Revue » gagne « Elle se pose dans un bloc par les Réglages d'une étape ». Le
glossaire gagne aussi « Nom court » (A_L4_2) et « Suivi » (A_L4_6). La phrase sous les revues se réduit à ce que
l'auteur voit : « une liste cochable pendant la session, dans sa boîte ».

**Témoins.** `check-guide` et `audit-guide` (le glossaire reste cohérent avec l'app).

## A_L4_5 — Une complication est listée en un seul lieu (amende A521)

**Le constat.** Une complication paraissait deux fois dans l'éditeur : dans la Structure (rangée « À tout moment ·
hors numérotation », `.eds-row.exc`, `.esl-row.exc`, intertitre `.eds-hors`) et dans sa section, qui seule la règle.

**Décision.** La Structure liste les BLOCS, une rangée chacun. Le bloc qu'une complication ouvre (`edCxCibles`) porte
l'éclair et « À tout moment · » dans sa sous-ligne (liste du téléphone) ou l'éclair dans son compte (colonne du
bureau). La complication n'a sa rangée que dans sa section. `.eds-hors`, `.eds-row.exc`, `.esl-row.exc` sont purgés.

**Témoins.** `tests.html` : `edCxCibles` (une cible absente n'y est pas). `audit-doctrine`, section « A_L4 · la
complication en un seul lieu… », à 390 et 1 280 px : autant de rangées que de blocs, chacune vers un bloc ; le bloc
ciblé porte l'éclair ; la section compte une rangée par complication. Vérifié capable d'échouer sur la base du lot.

## A_L4_6 — Le pied « Suivi » en une ligne ; la ligne de veille rejoint l'Identité de l'éditeur (amende A852, A857)

**Le constat, mesuré.** Le pied « Suivi » de l'écran d'entrée mesurait 212 px au téléphone, 188 au bureau, pour un
élément sans suivi : l'intitulé et ses deux boutons, la ligne de veille (« Veille : à régler · Régler », A852) et une
phrase qui définissait le suivi. L'auteur demandait si le suivi n'était pas « caché si loin » ; R16 a répondu : la
pastille sous le titre reste (A615, option B), le pied se resserre.

**Décision.**
- **Le pied tient en une ligne** : « Suivi · ＋ Note · ＋ Tâche » (76 px aux deux largeurs). Les tâches, les liées et
  les notes s'y ajoutent dessous quand il y en a, comme avant (A613-A631 inchangés).
- **La phrase d'aide part** : sa définition est au glossaire (« Suivi », A_L4_4).
- **La ligne de veille quitte le pied** : elle redisait un réglage de l'élément. Elle reste dans l'Identité de
  l'éditeur (A881, `veilleEdHtml`), qui reprend « n à lire » (`[data-vlvoir]`, élément validé et veille non en
  pause) ; `veilleLineHtml` et `.vl-line` sont purgés. La cause d'un « À régler » (A888) se lit là.
- **La pastille « ◯ n tâches » sous le titre reste** (A615) : c'est la porte vers le suivi depuis le haut de l'écran.

**Témoins.** `audit-doctrine`, section « A_L4 · … » : à 390 et 1 280 px, les deux boutons sur la ligne de
l'intitulé, aucune phrase, aucune veille, hauteur ≤ 90 px. Sections A888 et A857 : la ligne de veille lue dans
`veilleEdHtml`. Sections A613-A616 inchangées et vertes.

**Formes écartées.**
- Porter le suivi dans le menu ⋯ : la pastille d'A615 est déjà la porte du haut, et l'auteur l'a gardée (R16).
- Retirer le pied tout entier : on y écrit une note sans ouvrir une feuille, sous l'aide qu'on vient de lire.

## A_L4_7 — Au bureau aussi, la barre d'avant la session ne porte que le nom de l'aide (étend A520)

**Le constat.** Au bureau, avant la session, la barre disait « SMUR · ACR · AVANT LA SESSION / Arrêt cardiaque (ACR) —
algorithme · adulte », et la ligne d'identité (`.read-meta`) redisait « SMUR · adulte · ACR » 40 px plus bas. A520
retirait déjà la catégorie de la barre au téléphone.

**Décision.**
- Avant la session (`#brandSur.pre`), **à toutes les largeurs**, la barre ne porte plus ni catégorie ni code
  (`.bs-cat`), ni discriminant (`#brandDisc`, et sa copie `.bt-d` d'A571, que la barre de lecture `.crisis` montrait
  aussi avant la session). Elle garde le mot du mode (« Avant la session ») et le nom de l'aide. La ligne d'identité,
  sous le titre, est seule à dire catégorie, discriminant et code ; elle tient sur une ligne au bureau (24 px).
- En session, rien ne change : catégorie, code et discriminant reviennent dans la barre (K6, A571).

**Fait autrement que la planche.** La planche disait « le nom court de l'aide » : une aide n'a pas de champ « nom
court » (A403 ne vaut que pour minuteurs, compteurs et complications). La barre porte son titre, qui s'ellipse comme
avant. Ajouter un nom court d'aide serait un champ de modèle (règle 12), hors de ce lot.

**Témoins.** `audit-doctrine`, section « A_L4 · … » : à 390 et 1 280 px, le texte RENDU de la barre (`innerText`) ne
contient ni la catégorie, ni le code hors du titre, ni le discriminant ; la ligne d'identité les contient. Vérifié
capable d'échouer sur la base du lot à 1 280 px (à 390, A520 le tenait déjà pour la catégorie).

## Non vérifié

Un iPhone physique (feuille du bas, clavier logiciel réellement ouvert sur `#tmsNom`) ; la mesure `cnMesure` sous
une police système autre que celle du banc.
