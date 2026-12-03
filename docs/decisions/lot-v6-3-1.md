# Lot v6.3.1 — le survol entoure ce qu'il teinte (A913), une famille a un seul survol (A914)

> Fichier normatif. Les numéros A sont des adresses : ne jamais renuméroter.

**Origine.** Signalé par l'auteur le 03/12/2026, et pas pour la première fois : les rangées récentes de Moi
(« Bibliothèques », « Mes collections »…) ont un survol mal posé, « à chaque fois que tu ajoutes des boutons comme ça
il y a des problèmes de hover, partout dans l'app, et je te redemande de corriger après ». La demande est double :
corriger partout, et que cela ne revienne pas.

## A913 — La teinte de survol laisse de l'air autour de son contenu, et un harnais le garde

**Le constat, mesuré.** Une rangée groupée (`.mm-row` dans `.acct-list` ou dans une feuille du bas
`.popmenu.sheet`) était posée à 0 de rembourrage horizontal dans la gouttière de sa carte (12 px) ou de sa feuille
(16 px). Sa teinte de survol commençait donc sur la première lettre et finissait sur le chevron : 0 px d'air de chaque
côté, pour toutes les rangées de la racine de Moi, de « Mes collections », de « Liens et raccourcis », et du menu ⋯
d'une aide en feuille du bas (« Thème », 2 px). La relecture de l'éditeur (`.rev-row`) avait le même défaut : 2 px.
Le défaut ne se voit **qu'au survol**. Aucune capture ne le montre, aucun garde-fou statique ne le voit, et c'est
pourquoi chaque nouvelle liste groupée le rejouait.

**Décision.**
- **La rangée déborde dans la gouttière et la rend en rembourrage** (débord porté à toute la gouttière par A914) : `margin-left/right:-8px`,
  `width:calc(100% + 16px)`, `padding-left/right:8px`, `border-radius:8px`. Le texte ne bouge pas d'un pixel, la
  teinte a 8 px d'air et reste à 4 px du bord de la carte. C'est le dessin du survol d'une rangée de menu ancré.
- **Les filets restent alignés sur le texte.** Ils passent de la bordure au fond : un dégradé d'1 px posé à 8 px, sur
  la largeur moins 16 px. La bordure haute reste, transparente, pour ne rien décaler. Ils se taisent autour de la
  rangée survolée (la rangée elle-même et la suivante), sinon un trait couperait la teinte.
- **Longhands seulement** dans la règle de débord. Le `margin-top` d'une rangée « danger » et la teinte posée par
  `:hover` doivent survivre. Les tuiles (`.mm-tile`) ne débordent pas, et les rangées qui suivent un titre de groupe
  (`.adm-grp+.mm-row`, tête de feuille) perdent le dégradé comme elles perdaient la bordure.
- `.rev-row` (relecture de l'éditeur) prend le même dessin : débord de 8 px dans la gouttière du volet (12 px),
  filet en dégradé.
- **Le témoin : `scripts/audit-survol.mjs`**, dans `HARNAIS`. Il couvre l'accueil, Bibliothèques, Sessions, la racine
  de Moi et ses sept pages, Veille, Apprendre, À faire, Veille et IA, Créer, Prendre en main, l'écran d'une aide, son
  menu ⋯ et l'éditeur. Trois formats au pointeur fin (bureau clair, bureau sombre, tablette), plus une fenêtre de
  390 px à la souris, où les menus sont des feuilles du bas. Il survole chaque commande visible (deux par dessin :
  même balise, mêmes classes, même parent). Si le fond change, il mesure l'air entre le bord de la teinte et le
  contenu (texte par Range, icônes) ; moins de 4 px d'un côté est rouge. Un texte coupé (« … ») se mesure à la boîte
  qui le coupe. Seule une commande réellement atteinte par le pointeur (`elementFromPoint`) est mesurée.
- **Vérifié capable d'échouer** : sur la v6.3.0, 15 écrans rouges sur 64 ; après correction, 64 sur 64.

**La règle pour la suite.** Toute nouvelle liste de commandes qui prend une teinte au survol passe `audit-survol`.
Si son écran n'est pas dans la liste du harnais, on l'y ajoute dans le même lot. Une teinte qui touche son texte n'est
pas un détail de finition : c'est le défaut que l'auteur a dû signaler plusieurs fois.

**Formes écartées.**
- *Donner un rembourrage à la rangée sans débord.* Le texte se décalerait de 8 px par rapport aux titres de groupe
  et aux autres cartes : l'alignement de la colonne casserait.
- *Une teinte en `::before` décalée.* Plus de surface (un pseudo-élément par rangée, à composer avec ceux qui
  existent) pour le même résultat que le débord.
- *Un garde-fou statique* (« toute règle `:hover` a un `padding` »). Il est faux dans les deux sens : un rembourrage
  hérité ou un débord comme celui-ci échappent au motif. Seule la mesure au survol voit ce que voit l'utilisateur.

## A914 — Tout ce qui se clique répond au survol, et une famille n'a qu'une teinte

**Origine.** Après A913, l'auteur demande : « tu as vérifié que le hover était bien le même parmi tous les boutons de
ce type ? Et je ne le vois pas présent dans les onglets Veille et Apprendre ». Ni l'un ni l'autre n'était vérifié :
A913 ne mesurait que l'air d'une teinte qui existe, pas l'existence de la teinte ni sa couleur.

**Le constat, mesuré** (`audit-survol`, deux témoins ajoutés, 71 rouges sur la v6.3.1 avant correction). Vingt-cinq
dessins de contrôle ne répondaient pas du tout au survol, contre A530 (« tout ce qui se clique répond au survol, selon
sa famille ») :
- Apprendre et Veille et IA : les rangées `.vi-card>.vi-nav` (« Réviser une aide ou un protocole », « Réglages
  détaillés »…), les interrupteurs `.tg-sw` ;
- Veille : les pastilles `.mdb-chip` (« À lire · 2 », « Sociétés », « Tous les éléments ▾ ») et le drapeau
  « Mettre en avant » `.vl-flag` ;
- À faire et l'écran d'une aide : les portes `.su-door` (aussi à la racine de Moi), les tâches `.su-tx`, leurs cases
  rondes `.su-ck`, la pastille « Suivi » `.su-pill` ;
- Moi : « ‹ Moi » `.adm-back`, les segments `.seg-btn` (Thème, Taille du texte), les tuiles « Temporaire ·
  Permanente » `.pp-tile` ; au téléphone à la souris, les onglets `.tb-tab` et la loupe `.tb-srch` ;
- l'accueil et Bibliothèques : le titre repliable d'un groupe `.dir-lt`, « △ À compléter » `.dir-st[data-todo]`, les
  filtres `.ctg-f` ;
- Prendre en main : les rangées dépliables `.gd-row>summary` ;
- l'éditeur : le sommaire `.ed-secs`, « Modifier ▾ » `.id-tgl`, le volet de relecture `.rev-panel>summary`, le titre du
  schéma `.fp-tgl`, les blocs du schéma `.fnode`, les choix de reprise `.cn-use`, la cible d'une complication
  `.btn.cx-tgt` (fond de repos déjà `--amb-2`).

Et deux familles ne prenaient pas leur teinte : les rangées de Moi (`.acct-list .mm-row`) prenaient le **bleu d'un
menu** quand toute autre liste de page (catalogue, Bibliothèques, Sessions, relecture) prend `--amb-2` ; « ＋ Ajouter
une hypothèse » `.add-line` prenait `--primary-soft`, la teinte d'une **sélection** (A417 : un survol ne se lit pas
comme une sélection).

**Décision.** La grammaire d'A530, appliquée sans exception, en un seul bloc CSS (« A914 », après celui d'A530) :
- **une rangée dans une carte ou une feuille du bas se teinte D'UN BORD À L'AUTRE** (demande de l'auteur, sur le
  dessin d'A913 : « pourquoi ne pas hover le bouton en entier jusqu'aux bordures ? ») — c'est le dessin de
  `.ctg-row` et des listes groupées du catalogue. La rangée déborde de TOUTE la gouttière (12 px dans `.acct-list`,
  14 px dans `.vi-card`, `.su-card`, `.su-blk`, le volet de relecture, 16 px dans une feuille du bas) et la rend en
  rembourrage : le texte ne bouge pas. La première et la dernière rangée d'une carte rattrapent aussi son rembourrage
  vertical. La carte coupe la teinte à son rayon (`overflow:hidden`) ; l'anneau de focus passe donc à l'intérieur
  (`outline-offset:-2px`). Les filets restent alignés sur le texte (dégradé d'A913, posé au rembourrage) ;
  les retraits du Plan (A840) suivent : `16px + 28px`, `16px + 48px`, et leur trait aussi ;
- **rangée de page → `--amb-2`**. Rangées d'`Apprendre` et de `Veille et IA`, portes de Moi, tâches (la teinte est
  celle de la RANGÉE `.su-row` quand on survole son texte, `:has`), rangées de Moi. Une rangée posée sur une surface
  nue, entre d'autres contenus (choix de reprise `.cn-use`, titre du schéma, titre de groupe du catalogue, rangées de
  « Prendre en main »), garde la teinte arrondie à 8 px d'air d'A913 : elle n'a pas de bord à atteindre ;
- **rangée de menu → bleu de l'action à 8 %**, inchangé ; destructive → rouge à 8 %, inchangé ;
- **pastille, tuile, bouton rond, bouton gris → `--amb-2` et le bord d'un cran** (`--ctl-line`), comme `.btn` :
  `.mdb-chip`, `.vl-flag`, `.ctg-f`, sommaire de l'éditeur, `.pp-tile`, `.add-line` ; la pastille bleue « Suivi »
  prend le bleu à 8 % sur son fond ;
- **lien ou retour bleu → souligné** : « ‹ Moi », « Modifier ▾ » ;
- **segment, onglet → l'encre** (segment) ou `--amb-2` (onglet, dont l'encre est déjà pleine) ;
- **interrupteur éteint, case ronde → un cran plus sombre** ; bloc du schéma → bord à 2 px (jamais le bleu de
  `.fn-cur`, qui dit « vous êtes ici ») ;
- **ce qui est choisi (`.on`, `aria-checked`, `aria-current`…) ne bouge pas** : il dit déjà son état.

Les règles de survol vivent sous `@media (hover:hover) and (pointer:fine)` ; les règles de géométrie (débord,
filets) valent à tous les pointeurs, pour que le texte soit au même pixel au doigt et à la souris.

**Le témoin.** `audit-survol` porte désormais trois contrôles par écran : (1) l'air d'A913 ; (2) **chaque contrôle
répond** — l'empreinte de l'élément, de ses trente premiers descendants (et leur `::before`), de la rangée qui le
porte, change au survol (fond, image de fond, bord, couleur, soulignement, ombre, filtre, opacité, transformation,
trait d'un SVG) ; (3) **une famille, une teinte** — une rangée (≥ 220 px et ≥ 60 % de son parent, ni bouton ni
pastille) prend `--amb-2` dans la page, le bleu à 8 % dans un `.popmenu`. Écrans ajoutés : Veille › Sociétés,
Apprendre › Réviser (son menu), Veille et IA › Réglages détaillés ; des parutions et deux tâches sont semées, sans
quoi Veille et « À faire » n'ont rien à survoler. Les transitions sont coupées dans la page du harnais : la teinte se
lit dès le mouvement du pointeur, sans pause d'horloge (le harnais passe de quatre minutes à un peu plus d'une).
**Vérifié capable d'échouer** : 71 rouges avant le bloc A914, 0 après.

**La règle pour la suite.** Un contrôle nouveau naît avec son survol, choisi dans la grammaire ci-dessus, jamais
inventé ; son écran entre dans la liste d'`audit-survol` dans le même lot. Une rangée de page qui prend le bleu d'un
menu, ou une teinte de sélection au survol, est un défaut, pas une variante.

**Formes écartées.**
- *La teinte arrondie à 4 px du bord de la carte* (A913, première version). Elle laissait la carte autour de la
  rangée survolée ; l'auteur a demandé la rangée entière, jusqu'aux bordures, comme les listes du catalogue.
- *Le bleu de menu pour toutes les rangées, Moi compris.* Il aurait fallu repeindre le catalogue, Bibliothèques,
  Sessions et la relecture : la grande majorité des rangées de page sont déjà en `--amb-2`, et le bleu reste ce qui
  distingue un menu ouvert de la page dessous.
- *Une teinte sur le seul bouton `.su-tx` d'une tâche.* Elle aurait coupé la rangée en deux (la case et le crayon
  hors teinte) : c'est la rangée qui se teinte, la case et le crayon gardent leur propre réponse.
- *Garder la teinte `--primary-soft` du bouton « ＋ Ajouter ».* C'est la couleur d'une sélection (A417).
