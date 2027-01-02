# L'app native : annoter un PDF et compléter le protocole

La PWA sait écrire un protocole à côté de son PDF (A1583 à A1588). L'auteur, après l'avoir essayée : « Manque de logique et de
intuitivité », « c’est confondant avec le mode annoter ». Et l'idée : « je le lis je le surligne je l’annote et si je veux je rajoute dans le
protocole c’est une continuité de l’annotation je ne veux pas un mode annotation lite pour faire mon protocole ».

## A2210 — Le noyau : un passage devient une ligne, et la ligne garde sa source

`Atelier.swift`, `SeanceAtelier.swift`, `SuiviDesLignes.swift`, `PassagesPDF.swift`, comparés à la PWA (`vecteurs-atelier.mjs`).

- **Un passage** devient un titre, un texte, une puce ou un encadré « Attention », posé sous la ligne où l'on en est ; ou il remplace, ou
  complète, la ligne choisie. Sa source le suit : le fichier, la page, la place de chaque ligne, le texte mot pour mot.
- **Les sources suivent le texte** pendant qu'on écrit ; une ligne trop changée perd la sienne, une ligne reformulée le dit.
- **Un protocole publié se travaille à part** : rien de ce que lisent les autres ne change avant « Terminer ». ✕ ne demande rien, la mise à
  jour attend sur l'appareil ; « Reprendre » la rend, avec le document et la page. Une écriture par geste (`ateliers.json`).
- **Le paragraphe sous le doigt** (`PassagesPDF.bloc`) : même colonne, même corps, même pas de ligne ; règle commune avec la PWA (A1609).
- **Jamais un mot ni une dose coupés** (`PassagesPDF.entiers`, `enMotsEntiers`) : un passage choisi ou un surlignage s'élargit aux mots
  entiers, « 0, » devient « 0,5 », « ml/k » « ml/kg ». Le texte gardé, le surlignage et la source disent la même chose ; la sélection
  s'élargit à l'écran au moment du geste. Mêmes exemples que la PWA (`docs/formats/passages-pdf.json`, liste `mots`).
  Un surlignage d'avant reste tel quel sur le document ; envoyé au protocole, son texte est relu dans la page et élargi de même. Il doit dire ce
  qui était gardé, au premier et au dernier mot près (`PassagesPDF.relu`, liste `relus`) : sinon il est cherché dans la page, et deux
  endroits qui ne disent pas la même chose ne décident pas. S'il ne se relit pas, rien ne part, et c'est dit. Le texte gardé avec un
  surlignage va jusqu'à 1 200 caractères, comme dans la PWA (A1591) ; l'app le coupait à 300, même venu d'un autre appareil.

## A2211 — Les écrans : une seule rangée au pied, « Au protocole » est la suite de l'annotation

Amende A2045 (la palette et ses deux rangées) et la barre du texte choisi.

- **Un seul outillage**, `PiedDocument`, dans le lecteur comme à côté du protocole : pas de mode réduit pour écrire. Sa hauteur ne change
  jamais, la page ne bouge donc ni sous le doigt ni sous la pointe.
- **La rangée** : Choisir, Surligner, Stylo, Note, Annuler, « ⋯ ». L'outil pris dans « ⋯ » la rejoint. Retoucher l'outil en main ouvre ses
  couleurs et son épaisseur au-dessus. On arrive avec « Surligner » en main ; sur une image, avec le stylo.
- **Le texte choisi** prend la même place : Surligner, Note, Copier, Au protocole. Le menu du système, qui s'ouvrait par-dessus et ailleurs,
  ne paraît plus. Avec « Choisir », un toucher prend le paragraphe ; un second le rend.
- **Annoter n'ouvre rien.** « Protocole » (« Au protocole » pour VoiceOver) est un bouton à part, à droite des outils, toujours là et
  toujours à la même place. Touché, il prend le texte choisi, l'annotation choisie, sinon ce qu'on vient d'annoter : surlignage,
  soulignement, texte, note ou dessin (les traits voisins d'un même dessin ensemble, `aPrendre`, `retenir`). Le passage est cité avant d'être posé.
  Absent si le document n'est pas à un protocole qu'on peut écrire.
- **« Au protocole »** dit d'abord où le passage ira, puis ce qu'il devient. Depuis le lecteur, l'éditeur s'ouvre à côté sans glissement, le
  document à la même page et l'outil gardé.
- **Un dessin part en image, avec son trait** (`dessinEnImage`, `prendreImage`) : pris par « Choisir », la zone qu'il entoure, la page et lui
  seul. Il reste sur le document ; l'image est citée à sa place, avec sa page, et un seul « Annuler » rend le tout.
- **Ce qu'on a pris se voit** : PDFKit ne teinte pas une sélection posée par le programme. Le paragraphe pris au toucher est teinté par
  `highlightedSelections` (`LienPDF.teinter`), à côté des occurrences de la recherche ; la teinte tombe dès que la sélection change.
- **À côté du document, la barre n'a pas de titre** : en son milieu, il tombait sur la poignée, à cheval sur les deux volets.
- **Au téléphone**, « Document · Protocole » en tête, l'un ou l'autre à sa place ; un passage posé se dit juste au-dessus
  de la rangée, et s'annule de là (en haut, l'avis cachait le titre du PDF). « Annuler le dernier geste » est dans la barre du bas. Sur un grand
  écran couché, les deux côte à côte.
- **Le crochet d'un passage déjà pris** est au début de sa LIGNE : pris au milieu, il se posait sur le mot d'avant.
- **Un mot seul part seul** : l'app ne propose pas la phrase entière. On peut vouloir un nom ou une dose ; « Choisir » prend le paragraphe.
- **Une rangée qui vient d'arriver sous le doigt** n'écoute pas pendant 0,6 s : le toucher visait la précédente.
- **Le stylet** : l'outil, puis le mode, puis le trait ; la recherche se ferme une fois la pointe levée (amende A2140).
- **Jamais pendant une session** (règle 11) : on lit et on copie ; le temps qui mène se pose au-dessus de la rangée. **Aucune source ne part** dans un partage ni sur la montre (règle 15).
- À côté d'un protocole, ⌘Z et ⌘C sont au texte qu'on écrit.

**Parcours validé par l'auteur** sur les films de l'app (02/01/2027, iPhone et iPad) : surligner sans que rien ne s'ouvre, « Protocole » à la demande,
la ligne avec sa page, retour au document. À garder.

**Gardé à la demande de l'auteur** : le bouton bleu « Annoter », en bas à gauche, et « Terminé » en haut à droite.

**Formes écartées** : proposer la suite 1,2 s après chaque surlignage (« même quand j'annote sans vouloir modifier le protocole il me
surajoute une fenêtre […] pourquoi pas à côté ? ») ; un crayon en tête à la place du bouton « Annoter » (« J’aimais bien le bouton annoter ») ; des gestes flottants près du
texte choisi, qui s'ouvraient au mauvais endroit ; une palette réduite à côté du protocole ; une carte au pied de chaque volet pour passer de
l'un à l'autre.

**Pas dans ce lot** : la synchro du travail à part, un document scanné sans texte.
