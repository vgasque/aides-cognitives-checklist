# Lot natif 6 bis — annoter un PDF (A2011)

## A2011 — Le calque de la PWA, porté et comparé ; PDFKit pour la page, rien pendant une session

**Ce qui est décidé.**

1. **Le calque est celui de la PWA, porté dans le noyau et comparé.** `Annotations.swift` (`AidesModele`) porte la
   lecture bornée d'une annotation (`annClean`, A1487-A1508 : couleurs, épaisseurs, corps en points `ANN_PT`, tampons
   d'une liste fermée, image de 180 000 caractères au plus, empreinte `f`), l'état d'un document (`annNorm`/`annOut` :
   tombes, histoire de 400 gestes gardée avec le document, image écrite une fois — A1503), ↶ ↷ qui ne détruisent rien,
   la fusion et l'envoi par annotation (`annSale`, `annFusion`, `annEnvoi`, A1493), les droits (`annDroit`,
   `annRepondable` — une note « pour moi » se répond, A1509), la géométrie (boîte, toucher, déplacer, redresser une
   ligne de marqueur, contraindre une forme, poignées et redimensionnement par nature, A1512-A1513), le texte du
   document (quads d'un passage, bord du mot) et l'empreinte du fichier (celle de pdf.js : l'identifiant du PDF, sinon
   le MD5 de son premier kilo-octet, A1502). `natif/outils/vecteurs-annotations.mjs` joue ces fonctions dans la PWA,
   `AnnotationsTests` les rejoue (le calcul de JavaScript compris : `NaN` propagé par `Math.min`, arrondis).
2. **Rangé à côté du fichier, sur l'appareil** : `annotations/<id>.json` (l'équivalent de `'ann:'+id`), au format de
   la PWA, pour que le lot 8 le synchronise sans conversion.
3. **L'écran.** La visionneuse (PDFKit) porte « Annoter » ; le calque est une vue par page (`PDFPageOverlayViewProvider`)
   qui dessine en coordonnées de la page. Outils : Sélectionner, Stylo, Marqueur, Formes (rectangle, ellipse, ligne,
   flèche), Texte, Note (et son fil), Image ou tampon (Vu, À revoir, Validé le…, une image réduite), Gomme ; couleur,
   épaisseur, taille du texte ; ↶ ↷ ; « Liste des annotations » (Toutes · Les miennes · Équipe, « autre version » dite).
   Le texte sélectionné du PDF se surligne, se souligne ou se barre. Un trait prend un doigt, deux doigts défilent.
4. **Jamais pendant une session** (A1491) : « Annoter » n'existe pas tant qu'une session est vive.
5. **« Enregistrer une copie » : sans ou avec les annotations.**

**Pas encore (dit ici pour ne pas le croire fait).**

- La copie « avec les annotations » est APLATIE (les annotations dessinées dans la page), pas des objets Ink,
  Highlight, FreeText et Stamp comme la PWA ; une page tournée est dessinée sans sa rotation.
- La signature (A1500), et le trait tenu qui devient une forme (A1496 : seul le marqueur se redresse).
- La portée « pour la bibliothèque » et la synchro (`pdf_annotations`) : au lot 8, avec les comptes.
- Les essais de l'interface (`testAnnoterUnPDF`) ne tournent que sur un Mac : non joués à l'écriture de ce lot.
