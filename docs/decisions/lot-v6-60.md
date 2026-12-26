# Lot v6.60 — Annoter un PDF, lot 3 (fin) : images, tampons, signature ; la bulle de sélection ; le document remplacé ; « ⋯ » du téléphone

Demandé par l'auteur le 21/12/2026 (« Enchaîne sur le lot 3 »), seconde partie annoncée au lot v6.59. Planches B1, C2
et F de `planches-annotations-pdf`. Le registre RGPD (`docs/deploiement-et-conformite.md` § 3.12) a été réécrit AVANT
le code : l'image posée, le tampon, la signature posée et l'empreinte du fichier partent avec l'annotation.

## A1499 — L'image, le tampon, la signature

**Décision.** Un outil « Image ou tampon » ouvre un choix : « Image de l'appareil… », trois tampons, « Ma signature »
(si elle existe) et « Créer ma signature… ». Le choix fait, un toucher dans la page pose l'objet à cet endroit, gardé
dans la page (`annDans`) ; l'outil repasse en sélection, l'objet choisi.

- **L'image** (`t:'img'`, boîte `r`, `im` : une data-URL png/jpeg/webp) est réduite SUR L'APPAREIL jusqu'à tenir dans
  180 000 caractères (`ANN_IM_MAX`, `annImgPrepare` : 1 200 px d'abord, puis moins). La ligne du serveur porte 256 Ko
  (A1492) : rien à rejouer. Une image qui ne tient pas, même réduite, est refusée et le toast le dit.
- **Le tampon** (`t:'stp'`, `r`, `tx`) prend son mot d'une liste FERMÉE (`annTampon`) : « Vu », « À revoir »,
  « Validé le jj/mm/aaaa » (`annValide`). Un mot libre n'est pas un tampon : `annClean` refuse tout autre texte, si bien
  qu'aucun texte libre ne passe par cette nature.
- **La signature** n'est pas une nature de plus : un trait (`pen`) marqué `sg:1`, noir, tracé une fois dans la fenêtre
  « Ma signature » (`#annSigModal`, au doigt, au stylet, à la souris), ramené à sa boîte (`annSigNorm`) et gardé SUR CET
  APPAREIL seulement (`ac-ann-sig`, dans `WIPE_SPACE_KEYS`). Posée, elle devient un trait de la page (`annSigPs`) et
  part comme toute annotation.
- **Agrandir.** Une image ou un tampon choisi porte une poignée à son coin bas-droit ; la tirer agrandit ou réduit en
  gardant la proportion, jamais sous 12 points de haut (`annRedim`). Un geste, donc une annulation.
- **Écrits dans le PDF.** pdf.js 4.10 écrit l'annotation Stamp (13) : l'image et le tampon y partent, leur bitmap fait
  au moment d'écrire (`annBitmaps` : l'image décodée, ou le tampon peint à 4× par `annTamponPeins`). La signature part
  en Ink, comme tout trait.

**Formes refusées ou limitées.** Un tampon au texte libre (il ferait de la nature `stp` un second canal de texte) ; la
signature synchronisée entre appareils (elle reste là où on l'a tracée ; seule la signature posée voyage) ; une image
non réduite (la ligne du serveur ne la porterait pas, et un PDF de protocole n'a pas besoin d'une photo pleine
définition).

## A1500 — Le texte du PDF se sélectionne : la bulle ; une annotation se touche hors du mode « Annoter »

**Décision.** Chaque page porte le calque de texte de pdf.js (`.pdf-tl`, `lib.TextLayer`, `--scale-factor` posé par
`pdfApplyScale`, exempté de `check-tokens`) : le texte se sélectionne comme dans un lecteur. Une sélection dans une page
ouvre une bulle au-dessus d'elle (au-dessous au doigt, pour ne pas passer sous le pouce et le menu du système) :
quatre couleurs de surligneur, Souligner, Barrer, Note, Copier (`annSelBulle`). Le geste écrit l'annotation d'après la
sélection, ligne par ligne (`annLignes`), avec le passage couvert (`qt`), sans passer en mode « Annoter ». « Note » pose
la note au bord du passage et ouvre son fil ; « Copier » copie le texte, rien ne sort de l'appareil. En mode
« Annoter », le calque de texte est retiré : les outils ont la page.

**Planche C2.** Hors du mode « Annoter », toucher une annotation l'ouvre dans sa pastille (couleurs, « Note »,
portée, Supprimer, selon `annPeut` et `annDroit`) ; un toucher à côté la referme. La pastille gagne « Note »
(`annNoteAcote`) : une note posée à côté de l'annotation.

**Forme refusée.** Une barre d'outils permanente en lecture (la page serait couverte pour la lecture courante).

## A1501 — Le document remplacé

**Décision.** Toute annotation porte l'empreinte du fichier sur lequel elle a été posée (`f`, la première empreinte
de pdf.js, `ANN_FP_RX`). Une annotation dont l'empreinte n'est pas celle du fichier ouvert n'est ni dessinée, ni
listée, ni écrite dans le PDF téléchargé (`annIci`, `annVuesIci`) ; elle reste gardée, et une ligne en tête du
document le dit (`annAncien`, `.pdf-old`) : « n annotations ont été posées sur une version précédente de ce document :
elles restent attachées à l'ancien fichier et ne sont pas montrées sur celui-ci. » Une annotation sans empreinte
(posée avant la v6.60) vaut pour le fichier.

**Limite dite.** Un document remplacé SOUS UN NOUVEL IDENTIFIANT commence sans annotation : les annotations suivent
l'identifiant du document, pas son nom. **Forme refusée :** recoller les anciennes annotations sur la nouvelle version
(une surbrillance tomberait sur un autre texte, une dose sur une autre ligne).

## A1502 — « ⋯ » dans la barre du téléphone (planche B1)

**Décision.** Sous `zw700`, la barre d'outils garde Sélection, Stylo, Marqueur, Surligner, Gomme, Formes, Note, Texte et
« ⋯ » ; Souligner, Barrer, Image ou tampon, l'épaisseur et « Rétablir » passent dans « ⋯ » (`annPlusMenu`, `ANN_PLUS`),
qui se dit choisi quand l'outil courant y est. Cibles de 36 px sous `zw430`, 32 px sous `zw360` : à 320 px la barre
tient (neuf boutons, 296 px), à 390 aussi (366 px).
