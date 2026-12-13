# Lot v6.36 — L'image d'une liste ou d'un tableau se déplace

**Origine.** Signalé par l'auteur (13/12/2026), après la v6.35 : « une image dans une liste ne peut pas être déplacée
par glisser-déposer (et dans un tableau ?) », puis « sa largeur s'affiche mal dans le texte Markdown (l'icône juste à
côté avec le %) ».

## A1242 — Le média d'un élément de liste se déplace ; une case vers une autre du même tableau ; la pastille sans taille

**Constat.** A849 laissait se glisser une image seule dans son bloc et la vignette d'une case (A848), mais refusait
exprès tout autre média tiré (« jamais de copie ») : l'image d'un élément de liste ne bougeait pas. La vignette d'une
case n'allait que dans un AUTRE tableau. Dans le Markdown, la pastille posée au bout d'une ligne d'image (A546)
écrivait `im.scale`, l'ancien modèle de taille, à côté de la vraie largeur écrite dans le texte (`{width=60%}`,
A784) : « 100 % » contre « 60 % ».

**Décision.**
- **Glisser l'image (ou la vidéo) d'un élément de liste** ouvre le « Déplacement » avec elle (`celSrc` portant `li`,
  la même mécanique que la vignette d'une case, A848). Destinations : « Poser ici » entre les blocs (elle redevient un
  bloc, sa largeur gardée), un élément de liste — de la même liste ou d'une autre, sous son texte, largeur gardée
  (`celLi`) —, une case d'un tableau (sans largeur, comme toute image posée dans une case, A847). Le passage est
  repéré par la lecture même (`mdListMedLn` : l'élément dans l'ordre des `<li>`, puis le o-ième passage de son
  identifiant) et retiré avec les lignes vides qui l'entourent (`mdListMedOte` : la forme de Notion, sans quoi la
  liste se couperait). Une écriture, un seul ↶. Jamais de copie : A849 tient.
- **La vignette d'une case va dans une autre case du MÊME tableau** (`celVers` sans la garde « autre tableau ») et dans
  un élément de liste. La liste ou le tableau d'où vient une vignette n'est plus « tenu » pendant le Déplacement : ses
  puces et ses cases restent des destinations (un clic dessus ne l'annule plus ; ✕ et Échap l'annulent).
- **La pastille du calque n'écrit plus de taille** : la vignette seule. La largeur est dans le texte, juste à côté.
- Au doigt, rien ne change (le glisser est un geste du pointeur fin, comme A848).

**Écarté.** Faire dire à la pastille la largeur lue dans le texte : elle redirait, juste à côté, ce que la ligne
écrit déjà.

**Témoins.** `tests.html` (quatre assertions A1242, et le témoin A546 du calque sans taille) ; `audit-doctrine`
« Éditeur · A1242 » — 4 ✗ sur la v6.35.0, 4 ✓ ensuite.
