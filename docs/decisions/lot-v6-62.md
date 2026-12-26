# Lot v6.62 — La taille du texte d'une annotation, en points

Demandé par l'auteur le 21/12/2026 : « Comment je change la taille du texte que j'ajoute aux PDF ? » La réponse fut que
la taille suivait l'épaisseur (Fin, Moyen, Épais = 10, 14, 20 pt) ; deux propositions — le mot « Taille » à la place
d'« Épaisseur » pour le texte, et une quatrième taille. Réponse : « Oui pour les deux », puis « Ou même avoir plus de
granularité sur la taille ? Ce serait peut-être mieux ? ».

## A1508 — Le texte a une taille en points

**Le constat.** Une annotation « Texte » n'avait que trois tailles, empruntées au réglage d'épaisseur des traits
(`w` 0, 1, 2 → `ANN_FS` 10, 14, 20 pt). Pas de titre lisible sur une page entière, pas de petite note dans une marge
étroite, et un mot (« épaisseur ») qui ne dit pas ce qu'il règle.

**La règle.**
- Le texte porte une taille en points, `pt`, prise dans une liste fermée : `ANN_PT` = 8, 10, 12, 14, 16, 18, 20, 24, 28,
  32, 40, 48. `annNorm` ne garde `pt` que sur une annotation `txt` et que s'il est dans la liste ; toute autre valeur est
  tue et le texte retombe sur son cran (`annFs(x) = x.pt || ANN_FS[x.w]`).
- **`w` reste écrit**, au cran le plus proche (`annPtW` : ≤ 11 → 0, ≤ 17 → 1, sinon 2). Un appareil resté sur une version
  antérieure lit donc le texte au plus proche de ses trois anciennes tailles : rien n'est cassé, rien n'est perdu, et
  `pt` revient intact quand il se met à jour (règle 12 non engagée : un champ AJOUTÉ).
- Au bureau, quand l'outil « Texte » est pris ou qu'un texte est sélectionné, la barre remplace les trois boutons
  d'épaisseur par « A− · 14 pt · A+ » (`[data-anpg]`) : A− et A+ passent d'une taille de la liste à la voisine, se grisent
  aux bornes ; toucher la valeur ouvre la liste entière (`annCorpsMenu`).
- Au téléphone (sous `zw700`), **la barre ne grandit pas** : en mode Texte (outil pris ou texte touché), les six couleurs
  se replient en une pastille (`.pan-cc`, `[data-ancc]`, la couleur en cours) et « A− · 24 pt · A+ » prend leur place sur
  la rangée du haut (`.pdf-anb.tx-on`) ; toucher la pastille déplie les couleurs à la place de la taille (`.tx-coul`,
  `_pa.ccOuv`), choisir une couleur les replie. Toucher « 24 pt » ouvre la liste entière pour un grand saut. Hauteur
  mesurée à 390 px : 93 px avec le stylo, avec le texte, et couleurs dépliées. Le menu « ⋯ » ne parle plus de taille,
  et son épaisseur ne concerne que le stylo, le marqueur et les formes.
- Sur un texte sélectionné, le changement est un geste comme un autre (`annCommit` : annulable, synchronisé, sa boîte
  recalculée par `annTxtRect`) ; sans sélection, il règle la taille des prochains textes, retenue par appareil
  (`_pa.pt` dans `ac-pdf-ann`, 14 par défaut), séparément de l'épaisseur des traits.
- Le PDF téléchargé « avec les annotations » écrit la même taille (`fontSize` de la FreeText).
- Rien à rejouer sur le serveur : `pdf_annotations` ne contrôle pas le contenu d'une annotation au-delà de sa forme.

**Formes écartées.**
- *« ⋯ › Taille du texte » au téléphone, ouvrant la liste en feuille du bas* : livrée d'abord, refusée par l'auteur sur
  planche — « pas joli, pas de vision directe sur la taille, et pour changer de taille plusieurs fois pas pratique »
  (trois touchers par changement, la taille cachée derrière un menu).
- *Une rangée de plus au téléphone* (« Taille A− 24 pt A+ », planche A ; ou un nuancier de douze « Aa », planche B,
  d'abord choisie) : l'auteur : « ça rajouterait une ligne à la barre du bas, déjà haute ? ». D'où les couleurs repliées.
- *Le nuancier à la place des couleurs repliées* : codé et montré ; avec « Doigt » à gauche, trois tailles et demie
  visibles à la fois, le reste à faire défiler. L'auteur : « peut-être dans ce cas tester avec l'autre barre, la taille
  avec les + / − » — retenu.
- *Une quatrième taille sur le réglage d'épaisseur* (« Très grand », `w` = 3) : implémentée d'abord, retirée à la
  demande de l'auteur, qui voulait plus de finesse ; un `w` = 3 aurait aussi été tu par un client antérieur.
- *Un curseur continu* : une taille arbitraire (13,7 pt) ne se relit pas, ne se compare pas d'un texte à l'autre et ne se
  touche pas au doigt ; la liste fermée suit l'échelle habituelle d'un traitement de texte.
