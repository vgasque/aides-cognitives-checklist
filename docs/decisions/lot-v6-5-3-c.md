## A1040 — Le plafond des images se dit comme un TOTAL, et l'exemple montré est la plus lourde des plus touchées

*Précise A759 (lot v5.135) : le plafond, son calcul et l'échelle de compression ne changent pas.*

**Constat (l'auteur, à l'import d'un export Notion).** « Taille des images marquées > 10 Mo mais chaque image
séparément ne fait pas 10 Mo. Et pour l'exemple il me donne une image de 205 Ko alors qu'il existe des images plus
lourdes. »

**Ce qui a été vérifié — le calcul est juste.** Reproduction dans Chromium (sonde jetable) : une page Notion `.md` et
ses images (PNG bruités, dans un `.zip` construit par `zipBuild`), lue par le vrai chemin (`readImportFile` →
`notionRefs` → atelier). Trois cas : 6 images (2,2 Mo une fois réduites), 12 images (6,2 Mo), 24 images de 165 à
670 Ko (11,4 Mo). Dans les trois, `imgsOctets` de la rangée est exactement la somme des octets de SES images
(`imgOctets`, base64 décompté — pas l'inflation d'un tiers), chaque image comptée une fois (une image citée deux fois
dans la page n'est lue qu'une fois, `notionImgPaths`), aucune image d'une autre page de l'export. Seul le 3ᵉ cas
porte la bande. Pas de défaut de calcul : il y a bien plus de 10 Mo d'images **au total** dans l'élément.

**Cause 1 — les mots.** La tête de la bande disait « △ Images au-delà de 10 Mo · 11,4 Mo », la feuille « Les images
dépasseraient 10 Mo » : cela se lit « des images de plus de 10 Mo ». L'auteur cherchait l'image fautive, qui n'existe
pas — c'est la somme qui dépasse, par aide ou par protocole.

**Cause 2 — l'exemple.** Les trois images du « détail à 100 % » (`imgPlanDit`, `top`) étaient classées par marche la
plus forte, puis par **gain relatif**. À marche égale, une capture légère (205 Ko, qui gagne 20 %) passait devant une
photo de 2 Mo (qui gagne 12 %) : l'exemple n'était pas l'image que l'auteur sait lourde. Mesuré sur le 3ᵉ cas :
exemples 620, 643, 596 Ko alors que la plus lourde touchée pesait 670 Ko.

**Décision.**
- La tête de la rangée de l'atelier : « △ 24 images · 11,4 Mo au total — 10 Mo au plus par protocole » (« par aide »
  pour une aide ; versée dans un protocole existant, c'est le protocole qui compte) — `imgTeteTxt`, `z.n`. Le segmenté
  s'annonce « Images : 10 Mo au plus au total ».
- La feuille « Compresser les images ? » : titre « Les images dépasseraient 10 Mo au total » ; la ligne de contexte
  « titre · n images · x Mo au total » (`imgTotTxt`) ; la limite « Limite : 10 Mo d'images au total par protocole,
  toutes images confondues. » (`imgLimTxt`).
- L'exemple : marche la plus forte d'abord (une image réduite reste devant, c'est elle qui peut perdre en netteté),
  puis **la plus lourde avant compression**, puis l'octet gagné. Le gain relatif ne départage plus.
- Le compteur de la carte (`imgJauge`, « △ 12,4 / 10 Mo d'images ») ne change pas : sur la carte, le poids est lu
  à côté du nombre d'images, il n'a pas été mal compris.

*Formes écartées.* Montrer la seule plus lourde, quelle que soit la marche (une image réduite à 860 px est celle qu'il
faut comparer d'abord) ; un plafond par image (la limite d'A759 est ce qui part au serveur pour un élément, la somme).

**Témoins.** `tests.html` A1040 : à marche égale l'exemple est la plus lourde (2 100 · 1 200 · 207 Ko), une image
réduite passe devant ; les phrases de la tête et de la limite ; une page Notion compte ses images une fois chacune,
sans celles d'une autre page. Vérifié capable d'échouer (ancien tri rétabli → 1 rouge). `audit-doctrine` « A759 »
(atelier) : la tête dit le nombre et le total, et l'exemple de « Comparer » est la plus lourde de la marche la plus
forte.
