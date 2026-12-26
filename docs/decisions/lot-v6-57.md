# Lot v6.57 — Annoter un PDF (lot 1 : sur l'appareil, et dans le PDF téléchargé)

Demande de l'auteur : « annoter les fichiers PDF sur mon app, synchronisé entre les comptes, et lorsque je les exporte
les annotations restent sur le PDF téléchargé seul. Je veux toutes les fonctionnalités d'annotation comme une app de
PDF. » Planches A-I montrées avant le code (`/mnt/project-files/planches-annotations-pdf/`), puis trois arbitrages :

- **Partage entre comptes : « au choix, moi ou la bibliothèque »** — chaque annotation est « pour moi » ou « pour la
  bibliothèque », comme une note du Suivi (A613). C'est le **lot 2** (serveur, registre RGPD d'abord) : rien de ce lot
  ne quitte l'appareil.
- **Recommandations 1 et 3 acceptées** (téléchargement : écrire de vraies annotations PDF, lisibles par tout lecteur ;
  découpage en trois lots). **Refusée par l'auteur : la page de notes ajoutée à la fin du PDF téléchargé.**
- **« Très important : non destructif — si j'annote je veux pouvoir annuler lorsque je reviens plus tard sur le
  PDF. »** et **« que ça fonctionne bien avec un stylet type Apple Pencil »** — A1488, A1489.

Découpage : **lot 1** (ce lot) annoter sur l'appareil et télécharger annoté ; **lot 2** synchro « pour moi / pour la
bibliothèque » ; **lot 3** notes et fils de réponses, liste des annotations, formes, tampons et images.

## A1487 — Les annotations sont un calque À CÔTÉ du fichier, jamais dans le fichier

**Décision.** Le PDF joint n'est jamais réécrit. Les annotations d'un document vivent dans le store `meta` de l'espace,
clé `'ann:'+idDuDocument` (`IDB.getAnn`/`IDB.setAnn`/`IDB.getAnnAll` — aucune montée de version de la base), et
déménagent avec l'espace (`moveLocalDataTo`). Elles sont en **coordonnées de la page PDF** (points, origine en bas à
gauche, viewport à l'échelle 1) : un calque SVG par page (`.pdf-ann`, `viewBox` de la page) les dessine, attaché à la
page comme les calques d'A744 — il suit tout zoom sans être recalculé, et ne prend jamais le pointeur
(`pointer-events:none`, `check-anim` PE_MAX 32) : les gestes sont lus sur la page en dessous.

Outils (`ANN_OUTILS`) : Sélection, Surligner, Souligner, Barrer, Stylo, Feutre, Texte, Gomme. Six couleurs fermées
(`ANN_COUL` : jaune, vert, bleu, rose, rouge, noir — palette JS, nommée en mots dans les titres), trois épaisseurs. Le
surlignage, le soulignement et le barré suivent **le texte du document** (`getTextContent`, places des lettres mesurées
au canevas comme A746 : `annRunAt`, `annCharAt`, `annQuads`) ; sur une page scannée sans texte, le surlignage se tire
en rectangle. Une annotation touchée en Sélection se déplace, change de couleur, se modifie (texte) ou se supprime
depuis une bulle posée dans la page (`.pdf-anpop`, bornée aux bords). Toute donnée relue passe par `annNorm`/`annClean`
(types, couleurs et épaisseurs en jeux fermés, coordonnées et dates bornées, `safeId`, tables en
`Object.create(null)` — règles 5 et 6). Les préférences d'outil sont de l'appareil (`ac-pdf-ann`, dans
`WIPE_SPACE_KEYS`).

**Lecture d'un document** : sans « Annoter », la visionneuse montre les annotations telles quelles ; l'œil de la barre
les masque le temps de lire.

## A1488 — Annuler ne détruit rien, et l'histoire se garde avec le document

**Décision.** Chaque geste est une opération `{t, c:[{id, b, x}]}` (l'avant et l'après de chaque annotation touchée).
Annuler pose les « avant », rétablir les « après ». **Une suppression n'efface pas : elle pose une tombe** (`del`,
date) ; l'annotation reste dans le fichier de l'appareil tant qu'une opération de l'histoire la cite (`annOut`). L'histoire
(400 gestes au plus, `ANN_HIST`) et sa pile « rétablir » sont **enregistrées avec les annotations** : en revenant sur le
PDF un autre jour, ↶ et ↷ reprennent là où on les avait laissés. La barre dit ce qu'elle annulera (« Annuler :
surlignage · p. 3 »), le toast dit ce qui a été annulé, et la vue va à l'annotation rendue (`annVoir`). Clavier :
⌘/Ctrl+Z, ⇧⌘Z ou Ctrl+Y, Suppr sur la sélection, Échap.

**Formes écartées.** Une histoire en mémoire seulement (perdue à la fermeture : contraire à la demande) ; des
suppressions réelles avec copie de secours (deux vérités à tenir).

## A1489 — Le stylet dessine, le doigt défile, deux doigts déplacent

**Décision.** `pointerType==='pen'` est reconnu au premier contact : **le stylet entre seul dans le mode Annoter**
(sans toucher le bouton), et à partir de là le doigt fait défiler la page au lieu de dessiner (`doigt=false`,
`stylet=true`, retenus sur l'appareil, toast une seule fois). Un doigt posé pendant un trait au stylet est ignoré (la
paume). Sous Safari, un `touchstart` de type `stylus` est retenu (`preventDefault`, écouteur non passif) pour que le
crayon ne fasse jamais défiler. Les points intermédiaires sont lus (`getCoalescedEvents`) et le trait est lissé puis
simplifié (`annSimplifie`). Le bouton « Doigt » de la barre rend au doigt le dessin quand on n'a pas de stylet
(`touch-action:none` sur la page) ; **deux doigts** déplacent alors la page : `pinchBind` gagne l'option `pan`, un
pincer sans changement d'échelle fait défiler.

**Limites dites.** Le comportement de l'Apple Pencil n'a pas pu être essayé ici (WebKit absent de l'environnement de
développement de ce lot) : la vérification sur iPad est due. Sur Android, un stylet qui se signale en `touch` se
comporte comme un doigt — « Doigt » doit alors être allumé.

## A1490 — Télécharger « Avec les annotations » écrit de vraies annotations PDF dans une copie

**Décision.** Le bouton de téléchargement demande, quand le document porte des annotations visibles : « Avec les
annotations » ou « Sans les annotations ». « Avec » écrit dans une **copie** par pdf.js lui-même
(`annotationStorage` puis `saveDocument`, `annExporter`, `annPdfjs`) : Ink pour le stylo et le feutre, Highlight
pour le surlignage, FreeText pour le texte — des annotations que tout lecteur de PDF montre, modifie ou retire.
pdf.js 4.10 n'écrit ni Underline ni StrikeOut : soulignement et barré partent en traits (Ink) à la place exacte. Le
nom du fichier dit « (annoté AAAA-MM-JJ) ». Un échec d'écriture rend le PDF d'origine, avec un message.

**Forme refusée par l'auteur.** Une page de notes ajoutée à la fin du PDF téléchargé.

## A1491 — Pas d'annotation pendant une session

**Décision.** En mode crise (`crisisOnScreen()`), un document ouvert montre ses annotations mais le bouton « Annoter »
n'existe pas, et ni le stylet ni le clavier n'ouvrent le mode (règle 11 : rien ne détourne pendant une urgence).

## Concordance avec les planches (relue à la demande de l'auteur)

- **A (bureau)** : une seconde rangée sous la barre du document — outils, couleurs, épaisseurs, puis à droite masquer,
  annuler, rétablir ; l'outil choisi en bleu d'action. « Annoter » devient « Terminé », **bouton plein**.
- **B1 (téléphone)** : la barre au pouce, en bas — annuler en haut, couleurs au milieu, **outils sur la rangée du bas**
  (`.pan-ac`, `.pan-tl`, ordre posé sous `zw700`). Trois rangées au lieu de deux : l'épaisseur et « Doigt » restent
  visibles plutôt que derrière un « ⋯ ».
- **Écarts dits, prévus aux lots 2 et 3** : formes, note, image et tampon (A), compteur et liste des annotations (E),
  « Pour la bibliothèque » (F), bulle de la sélection de texte native (C). B2 (barre courte en lecture) : la barre du
  document garde ses boutons, « Largeur » et « Annoter » réduits à leur signe sous 430 px.

## Ce qui reste (lots 2 et 3)

- **Lot 2** : synchro « pour moi / pour la bibliothèque » (table et RLS, registre RGPD § 3.1 avant le code). Hypothèse
  de travail, à confirmer par l'auteur : un lecteur d'une bibliothèque annote « pour moi » et répond aux notes de la
  bibliothèque, il ne dessine pas sur le document de l'équipe.
- **Lot 3** : notes et fils, liste des annotations, formes, tampons et images ; la bulle de sélection de texte native.
- Une annotation d'un document supprimé reste dans `meta` (quelques octets) ; un document importé sous un id neuf
  (A669) n'emporte pas les annotations — le lot 2 les portera par le serveur.

> **Lot 2 fait en v6.58** (`lot-v6-58.md`, A1492-A1494) : l'hypothèse du lecteur confirmée par l'auteur le 20/12/2026.
