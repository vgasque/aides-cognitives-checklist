# L'app native — l'Apple Pencil dans un PDF ou une image (A2140)

## A2140 — Le stylet dessine, le doigt fait défiler, sans rien régler

V, 01/01/2027 : « annotation sur iPad pas de détection de stylet contrairement à la pwa ce qui est très pratique dans la pwa on peut
dessiner avec stylet et scroller avec doigt ». Le réglage « Annoter au doigt » existait (A2011), rangé dans ⋯ et jamais éteint de lui-même :
le doigt dessinait toujours, et le stylet n'entrait pas dans le mode.

La règle d'A1489, sur un PDF comme sur l'image d'un protocole :

- **Première pointe sur cet appareil** : « Apple Pencil reconnu : il dessine, le doigt fait défiler ». Le doigt cesse d'annoter ; c'est
  retenu sur l'appareil, app fermée comprise. « Annoter au doigt » (⋯, iPad) le rallume, et l'app n'y revient plus d'elle-même.
- **En lecture, le stylet dessine aussitôt**, sans toucher « Annoter » ; avec « Choisir » ou la gomme, il reprend le stylo. La palette
  n'apparaît qu'au lever : la page ne bouge pas sous la pointe (écart voulu avec la PWA, qui l'ouvre au contact).
- **Le stylet ne fait jamais défiler** un document qu'on peut annoter. En session et sur l'image d'une aide, on n'annote pas (A1491) : il défile.
- **La paume** : pendant un trait, le défilement et le zoom sont coupés, et un doigt déjà posé perd ce qu'il traçait. Au-delà, c'est le
  rejet de paume d'iPadOS.
- **Deux doigts** déplacent et zooment dans les deux cas ; un second doigt abandonne le trait du premier, au lieu de laisser un point.
- Sans stylet, et sur iPhone, rien ne change : un doigt annote, deux déplacent.

`GesteStylet` est posé sur toute la vue PDFKit, pas sur le calque : en lecture, le calque laisse passer le toucher, et l'évènement ne dit pas
encore, au moment du `hitTest`, si c'est un stylet.

**Limite dite** : le simulateur n'a pas d'Apple Pencil. `testAnnoterAuStylet` fait toucher la moitié gauche de la page comme un stylet
(`-essaiStylet`) ; le vrai crayon et la vraie paume sont à essayer sur un iPad.
