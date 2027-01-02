# Lot v6.91 — L'iPad : la liste à côté de ce qu'on y ouvre (A1630-A1631)

Troisième étape du rapprochement web et iOS (audit « Audit web et iOS », étape « lecture et iPad »), après A1621-A1629.

## A1630 — Sur tablette, la liste reste à gauche de l'élément ouvert

Sur iPad, l'app native ouvre un élément **à côté** de sa liste (« la liste d'abord », A2040) ; le web la remplaçait : lire trois
protocoles voisins demandait trois allers-retours. Désormais, toucher une rangée d'une bibliothèque, d'une collection ou d'une
recherche garde ses éléments à gauche (300 px, même ordre), l'élément courant marqué ; en toucher un autre remplace celui de droite.

- `state.vol={t,ids}`, posé par `volPrendre()` au toucher d'une rangée, peint par `volSync()` depuis `applyViewChrome`, dans `#vol`.
  La page prend la suite par `html.vol-w` (même patron que l'atelier, A1585) : les paliers `zw…` retranchent `VOL_W`.
- **Quand** : `volOn()` — pointeur grossier, 1000 px de mise en page au moins, lecture d'un protocole ou d'une aide. Jamais pendant une
  session (règle 11 : elle s'efface au démarrage), ni un essai, ni l'atelier. Ouvert par un lien, « Reprendre » ou l'accueil : pas
  de liste. Revenir au catalogue l'oublie ; « Masquer la liste » aussi.
- L'aide s'y lit en une colonne (`svReplie`), « Démarrer » s'arrête au bord de la liste ; le protocole y prend ses sections en
  pastilles (A1628), sa colonne de sommaire laissant la place.
- Au pointeur fin, rien ne change : le catalogue y a déjà ses volets.

Piège payé : `syncZoomWidth` lit `zw1200` à DEUX endroits (A1395, puis le re-rendu de l'accueil). N'en changer qu'un faisait se
rappeler `render()` jusqu'à épuiser la pile, avalé par son `try` : 4 s de démarrage, sans une erreur affichée.

Forme écartée : trois colonnes (liste, texte, sommaire ou colonne d'état) — à 1180 px, le texte n'aurait plus que 540 px.

## A1631 — « Moi » en deux volets dès 1100 px

Amende A1395 (1200 px) : un iPad de 11 pouces couché (1180 à 1194 px) avait la place et gardait la racine puis la page. Palier `zw1100`.
Le sommaire d'un PDF s'ouvrait déjà à gauche dès 1000 px (A418) : rien à changer.

La colonne réserve 300 px par `padding-left` : exemption nommée de `check-space`, limitée à `html.vol-w body` (une largeur de mise en page, pas un espacement).
