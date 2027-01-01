# Lot v6.72 — Annoter les images d'un protocole

**Origine.** Demande de l'auteur (30/12/2026) : annoter les images d'un protocole, « comme elle le permet déjà pour les PDF ». La même
fonction arrive dans l'app native : le format ci-dessous est commun aux deux.

## A1563 — Une image de protocole s'ouvre dans la visionneuse, comme un document d'une page (étend A1487-A1514)
**Un seul moteur.** Toucher une image, dans un protocole qu'on lit, ouvre la visionneuse des PDF (`imgOuvre`, `openImgViewer`) à la place
de la loupe : zoom, pincer, « Annoter », liste, notes et réponses, portée, histoire, stylet et doigt sont les mêmes fonctions. La page est
un `<img>` ; rien n'est rendu au canevas. Une aide, l'aperçu d'un éditeur et un appareil sans base gardent la loupe.

**Le format, commun avec l'app native.**
- Même table (`pdf_annotations`), même clé locale (`ann:‹id›`) ; `att_id` = l'identifiant de l'image dans `images[]` ; `p` = 0 ; pas de `f`.
- Le repère (`imgVp`) : l'image affichée droite fait **600 unités de large**, sa hauteur suit sa proportion, origine en bas à gauche, y vers
  le haut. Il ne dépend pas des pixels : la compresser (A759) ne déplace rien. Épaisseurs et corps de texte gardent leurs valeurs du PDF.
- Une annotation « pour la bibliothèque » ne se montre que dans un protocole de CETTE bibliothèque (une image dupliquée garde son
  identifiant) ; « pour moi » suit l'image partout (`annIci`, empreinte « @‹bibliothèque› »).

**Ce qui n'a pas de sens sur une image est absent** : Surligner, Souligner et Barrer suivent le texte d'un PDF (`ANN_TEXTE`) — le marqueur les
remplace ; la liste et l'histoire ne disent pas « page 1 » ; « Reprendre » (A1539) n'enregistre pas une image. Hors du mode « Annoter »,
toucher à côté de l'image la referme, comme la loupe.

## A1564 — Les annotations se voient sous le texte, et dans la copie téléchargée
`annImgsPose` pose le même dessin (`annNode`) sur l'image dans la page, à chacun de ses passages, calé sur elle (`ResizeObserver`). Il ne
prend jamais le toucher, il ne s'imprime pas, et la synchro le met à jour hors d'une session seulement.
Télécharger propose « Avec » ou « Sans les annotations » : « Avec » dessine une **copie** en JPEG (`annImgExporter`, 1 200 px de large au
moins), les notes et leurs réponses écrites à côté de leur pastille. L'image de l'application ne change jamais.

*Forme écartée* : ne montrer les annotations qu'image ouverte — qui lit le protocole ne saurait pas qu'elles existent.

## A1565 — Une image remplacée a un identifiant neuf (amende A548, A583, A1258)
« Remplacer… » gardait l'identifiant : les annotations de l'ancienne image se seraient posées sur la nouvelle, au mauvais endroit. Les trois
boutons (barre de l'image, bloc ouvert, feuille « Images du texte ») donnent un identifiant neuf (`pImgRempl`) et réécrivent toutes les
références du texte (`pImgRef`) ; légende, largeur et alignement restent. Les annotations restent attachées à l'ancienne image : ↶ ou une
version précédente les rend avec elle. **Seule la compression garde l'identifiant.** Tourner ou rogner une image, le jour où ce sera possible,
devra en donner un neuf.

**Rien à rejouer sur le serveur** : `att_id` n'a pas de clé étrangère. Registre : § 3.12.

**Témoins.** `tests.html`, groupe « annoter une image de protocole » ; `audit-doctrine`, section « A1563-A1565 ».
