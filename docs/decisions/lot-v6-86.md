# Lot v6.86 — annoter un PDF et compléter le protocole, d'un même geste

**Origine.** Retours de l'auteur sur la v6.83.0 : « c'est confondant avec le mode annoter », « je le lis, je le surligne, je l'annote et si je
veux je rajoute dans le protocole, c'est une continuité de l'annotation », « pas un mode annotation lite », « la nouvelle barre prend beaucoup
de hauteur sur iPhone », « il ne faut pas qu'elle s'affiche non invitée lorsqu'on consulte ». Dessin commun avec l'app native, accepté par
l'auteur (« Oui, par étapes, le PDF d'abord ») ; l'entrée « Annoter » en bas à gauche, « le même partout ». Première étape : le PDF.
Rien à rejouer sur le serveur ; le modèle ne change pas.

## A1607 — Un seul travail sur le document : une rangée en bas, et « Au protocole » y est une action de plus
**Mesuré avant** : 93 px d'outils au téléphone, 246 px avec l'offre de mise au protocole ; deux barres, deux vocabulaires, et un passage pris
par l'atelier ne pouvait pas être surligné. **Après** : 53 px, et rien en consultation.
- **Consulter** ne montre aucune barre. « Annoter », en bas à gauche, appelle les outils ; la croix, à gauche de la rangée, les range. Ouvert
  depuis l'éditeur du protocole, le document arrive avec ses outils : on y vient travailler. Un stylet posé dessine, comme avant.
- **Une rangée, toujours la même place** (`#pdfPied`, `piedQuoi`, `piedSync`) : les outils (Choisir, Surligner, Stylo, Note, annuler, « ⋯ ») ;
  le passage choisi ; l'annotation choisie ; ce qu'on vient d'ajouter ; une zone. Plus aucune bulle dans la page. Les outils s'effacent quand
  on descend dans la page, au doigt, et reviennent quand on remonte ; un passage choisi reste proposé.
- **« Au protocole »** (`data-ppro`) est sur le passage, le surlignage, la note, le texte et le dessin. Il demande la forme (Titre, Texte, Puce,
  Attention ; remplacer ou compléter derrière « ⋯ »), puis dit où la ligne est allée, change de forme d'un toucher et s'annule (`ajMet`).
- *(Retirée en v6.88.0, A1626 : plus rien ne vient de soi-même.)* **L'offre** vient 1,2 s après un surlignage, une note ou un texte, sur la même rangée, sourde 0,6 s : un doigt déjà parti ne l'active pas.
  Jamais après un trait : on dessine en plusieurs fois. Un dessin se prend par « Choisir ».
- **Un dessin part en image, avec son trait** : la zone qu'il entoure, telle qu'on la voit. Il reste sur le document.
- **En haut, une rangée** : retour, nom et page, « ⋯ » (page, largeur, sommaire, annotations, zone, télécharger). Au téléphone, le travail
  ouvert, « Document · Protocole » prend la place du nom, des deux côtés ; au large, « Protocole » ouvre le côté droit.
- **Le bandeau de session** (A1620) se pose au-dessus de la rangée, ou au-dessus d'« Annoter » et de « Sommaire ».
- **Inchangé** : ni outils ni rangée dans une session ; un lecteur annote pour lui, sans « Au protocole » ; un protocole publié ne change pas
  avant « Terminer » ; rien n'est corrigé, converti ni confirmé (§ 2).
- **Défauts trouvés en route** : « Document » perdait la ligne touchée, donc « Remplacer » ; Échap pendant le tracé d'une zone fermait le
  document entier au téléphone ; une image à annoter s'ouvrait sur un outil absent de la rangée.

Amende A1487-A1502 (barre, bulles, liste derrière « ⋯ »), A1584-A1587 et A1591-A1599 (la bulle de l'atelier et sa barre disparaissent), A1605
(la bulle qu'on recadrait n'existe plus). Purgés : `atlBulleHtml`, `etBulleHtml`, `tbPrendre`, `atlBas`, `annPopCale`, `#pdfZone`, `#pdfDl`.

**Formes refusées par l'auteur** : un mode à part pour prendre un passage ; une barre allégée ; deux rangées ; une barre qui vient d'elle-même en
consultation. **Écartée** : le crayon dans l'en-tête, pour garder le bouton de l'app native.

## A1608 — Ce qui n'est pas encore dans le protocole se dit sous son texte
Sous le contenu rédigé : « 2 surlignages pas encore dans le protocole » et « Les placer », qui ouvre la feuille d'A1591. Le document ne porte
plus de rangée pour le dire ; il ne garde que « à revoir » (A1596).

## A1609 — Un toucher prend le paragraphe entier, jamais un mot coupé
« Choisir » en main, toucher une ligne choisit son paragraphe ; deux poignées l'ajustent, toucher ailleurs le remplace. La règle est **commune
avec l'app native** et tenue par les mêmes exemples : [`docs/formats/passages-pdf.md`](../formats/passages-pdf.md) et `.json`. Elle prend trop peu
plutôt que trop. Un passage pris en glissant ou surligné s'élargit aux mots entiers : « 0,5 » ne devient jamais « 0 ». Un nombre et son unité
restent deux mots : un surlignage arrêté sur « 20 » dit « 20 », la ligne et le crochet le montrent.

**Un surlignage posé avant cette règle** peut finir à « 0, ». Il reste tel quel sur le PDF ; quand il part au protocole, son texte est relu dans la
page en mots entiers (`annRelu`, `annRelit`), un par un comme dans la feuille d'A1591. Ce que la page ne dit pas à un mot près ne part pas, et
l'écran le dit : le vieux texte n'est jamais un repli. Une sélection à la souris s'élargit de même. Exemples communs : liste `relus`.

**Trouvé par la CI, sans lien avec le PDF** : sur un téléphone couché, chaque rendu redescend la capsule puis la remonte dans l'en-tête ; elle
gardait jusqu'au tick suivant le contenu mesuré pour l'autre boîte (72 px au lieu de 58 à 667 × 375 et 130 %). `placeCrisisChrome` la remesure
aussitôt.

**Limites.** Deux colonnes serrées, un tableau, une page en colonnes alternées : le paragraphe peut être trop court. Une page scannée n'a pas
de texte : on y prend une zone, en image. La recherche dans le document ouvert n'existe pas.

**Témoins.** `tests.html`, groupe « A1609 » (exemples communs). `audit-doctrine`, section « A1607-A1609 » (320, 390, 1 024 et 1 280 px, au doigt et
à la souris) ; les sections des annotations et de l'atelier rejouées sur la nouvelle rangée. **Non vérifié** : un vrai iPhone, un vrai iPad, un
vrai Apple Pencil.
