# Lot v6.53 — L'unité, lots 4 et 5 : le texte, les états

## A1471 — Le code d'un protocole sur l'échelle, un intertitre de groupe, les pastilles de section à la puce (audit 5, lot 4)

1. **Le code d'un protocole** (L3). `.md-code code` était à 12 px sous un texte de 15 (il se lisait comme une note) et
   `.md-ci` à `.92em` (13,8 px, hors échelle) ; aucun ne déclarait sa graisse, dans un mono qui n'existe qu'en 600 et
   700. Les deux passent à `--t-body` (13,5) en 600 ; le rayon du code en ligne au cran 1.
2. **Un intertitre de groupe** (M3) : `.field-label` et `.su-fl` étaient en 800, `.mem-section-h` en 600. Tous à
   13,5/600 `--ink-2`.
3. **Les pastilles de section de l'éditeur d'aide** (E11) redessinaient la puce en 700. Elles rejoignent, avec
   `.ctg-f` et `.mdb-chip`, la règle maîtresse de la puce (`COMPOSANTS.puce.maitre`) : matière, hauteur, rayon et
   graisse viennent du contrat ; le cliquet des copies de la puce passe de 3 à 1 (la seule restante, le champ de
   recherche d'Administration `.adm-q`, est un champ en pilule, pas une puce).

**Reportés** : le titre de lieu unique (H04), l'en-tête de recherche (H05), la gouttière du catalogue au bureau
(H06), les styles de méta (H08), la largeur des listes au bureau (H16), la tête du protocole au téléphone (E10),
la Page à trois corps (L12), le chrome de « Tout voir » (L13) et le bord droit du protocole lu (L14) demandent une
maquette ou une décision de mise en page que ce lot n'a pas prise ; les deux systèmes de paliers (H13) — 94 media
queries contre les classes `zw` — sont une migration à part, que `check-paliers` pourra rendre exécutoire.

## A1472 — Les états : un interrupteur désactivé se voit, l'anneau d'ouverture se tait au doigt, le mouvement réduit garde un fondu (audit 5, lot 5)

Le lot 5 (états et mouvement) est publié avec le lot 4 dans la même version : ses trois changements touchent des
états que le banc ne capture pas (désactivé, pointeur grossier, mouvement réduit).

1. **Un interrupteur désactivé** (X4) était identique à un interrupteur actif. `.tg-sw:disabled` et
   `[aria-disabled="true"]` prennent `--op-off` (le désactivé de l'échelle fermée, A1292) et le curseur par défaut.
2. **L'anneau posé à l'ouverture d'une fenêtre** (A237, `.dlg-ring`) faisait croire, au doigt, la première tuile de
   « Créer » déjà choisie (E8). Au pointeur grossier, il ne se montre plus qu'en focus visible (clavier externe, accès
   par contacteur) ; au clavier et au pointeur fin, rien ne change.
3. **« Réduire les animations »** coupait tout, fondus compris : les fenêtres et les feuilles surgissaient (X8). Elles
   apparaissent désormais en fondu `--dur-1` ; seuls le glissement et l'échelle restent coupés.

**Reportés** : l'anneau de focus et ses 19 variantes (A9, X2) et le focus des champs (X3) demandent de reprendre les
151 anneaux par contexte — un lot de focus à part, au clavier, sous WebKit ; les transitions et l'appui par famille
(X5, X6) et les bascules de vue (X11) suivront la refonte du mouvement.
