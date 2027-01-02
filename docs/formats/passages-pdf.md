# Règle commune : le paragraphe sous le doigt (A1609)

Dans l'écriture d'un protocole à côté d'un PDF, un simple toucher prend **le paragraphe entier**. Cette règle dit où il commence et où il
finit. Elle est la même dans l'application web et dans l'application native, tenue par les mêmes exemples :
[`passages-pdf.json`](passages-pdf.json), liste `bloc`, où `touche` est le rang de la ligne touchée et `garde` les rangs de la première et de
la dernière ligne prises (`null` : rien à prendre).

Elle se trompera parfois (colonnes serrées, tableaux, mises en page libres). C'est admis : on voit ce qui est pris, deux poignées
l'ajustent, et toucher un autre paragraphe remplace le premier. En cas de doute, elle prend **trop peu** plutôt que trop.

## Les lignes
Une ligne : `x0`, `x1` (ses bords), `y` (sa ligne de base, comptée vers le bas), `h` (le corps du texte), `t` (son texte), dans l'ordre de
lecture de la page. Deux morceaux de texte à la même hauteur sont deux lignes s'il y a plus de **2 h** de blanc entre eux : deux colonnes, deux
cases d'un tableau. Une page tournée est d'abord remise droite. Les morceaux vides sont écartés.

**La même colonne** : deux lignes qui se recouvrent en largeur d'au moins la moitié de la plus courte.
**Deux lignes qui se suivent** : deux lignes de rangs consécutifs dans la liste, donc dans l'ordre de lecture. Jamais « la plus proche en
dessous sur la page ». « Voisines », plus bas, a le même sens.
**Le pas** : le plus petit écart de `y` entre deux lignes qui se suivent, toutes deux du corps de la ligne touchée (à 15 % près) et dans la
même colonne l'une que l'autre, sans compter les écarts sous 0,8 h (exposants, h étant le corps de la ligne touchée). Aucun écart de ce
genre : pas de pas, et seule la limite de 1,8 h s'applique.

**L'ordre de lecture est celui du lecteur de PDF**, et la règle en dépend : pdf.js et PDFKit peuvent en rendre un différent. Quand deux
colonnes arrivent alternées (gauche, droite, gauche, droite), chaque ligne reste seule : on prend trop peu, et les poignées étendent. Un
lecteur qui rend deux colonnes en une seule ligne la recoupe d'abord au blanc de plus de 2 h.

## La règle
Depuis la ligne touchée, on monte puis on descend tant que deux lignes voisines sont liées. Elles **ne** le sont **pas** si :
1. l'écart est nul ou négatif, dépasse **1,8 h**, ou dépasse **1,3 fois le pas** ;
2. leurs corps diffèrent de plus de 15 % ;
3. elles ne sont pas dans la même colonne ;
4. la seconde commence par une puce, ou par un numéro (`1.`, `2)`, `1.2`, `a)`) ;
5. la première finit par deux-points ;
6. la première finit par `.` `;` `!` `?` ou `…`, la seconde commence par une majuscule, un chiffre ou un guillemet, et la première s'arrête à
   plus de **3 h** du bord de la colonne ;
7. la seconde commence par une majuscule, un chiffre ou un guillemet, et la première laisse plus du **quart** de la colonne vide.

Le bord de la colonne est le bord droit le plus à droite parmi les lignes de même colonne et de même corps que la première.

## Jamais un mot ni une dose coupés
Un passage choisi en glissant, ou ajusté par ses poignées, prend toujours des mots entiers : un bout posé au milieu de « 0,5 » prend
« 0,5 », « ml/k » donne « ml/kg ». Un mot s'arrête à une espace, rien d'autre. Un bout posé sur une espace n'emporte pas le mot d'à côté, et
deux bouts donnés à l'envers sont remis dans l'ordre. Le texte gardé, le surlignage et la source disent la même chose. Exemples : liste
`mots`, où `de` et `a` donnent le rang de la ligne et la place du caractère, et `texte` ce qui est pris, une ligne de la page par ligne.

**Un surlignage posé avant cette règle** reste tel quel sur le PDF. Quand il part au protocole, son texte est relu dans la page et élargi aux
mots entiers ; s'il ne se relit pas, rien ne part et l'écran le dit. Exemples : liste `relus`, où `de` et `a` sont les bouts du trait, `garde` le
texte gardé, `texte` ce qui part (`null` : rien).

**Un texte gardé peut avoir été coupé** : il s'arrête à 1 200 caractères (A1591), à 300 avant. Un texte d'exactement 300 caractères, ou de 1 200 et
plus, est donc tenu pour coupé (A1639) : sa fin n'est pas comparée, le passage est relu sous ses bandes et part entier. Si les bandes ne le disent
pas, il n'est pas cherché ailleurs dans la page, et rien ne part.
