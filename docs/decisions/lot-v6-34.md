# Lot v6.34 — Glisser une vignette d'« Images du texte » dans le texte

**Origine.** Demande de l'auteur (13/12/2026) : « possibilité également de glisser-déposer une image dans « Images du
texte » directement dans le texte sans qu'elle soit remise en doublon ? »

## A1240 — Une vignette d'« Images du texte » se glisse dans le texte, sans copie

**Mesuré (v6.33.0).** Une vignette (`.mi-tile`, A583) est un bouton qui porte une `<img>` : le navigateur la laisse
tirer, mais rien ne la reçoit. A849 classe ce glisser comme `media` (né dans la page) : le dépôt de fichiers (A776) le
refuse — à raison, sans quoi Chromium y joindrait l'image comme un FICHIER et elle entrerait en double ; le Déplacement
(A849) ne l'écoute pas, la vignette n'étant pas dans le document. Le geste ne faisait donc rien. Seul « Insérer au
curseur » de sa feuille posait la vignette.

**Décision.**
- Le glisser d'une vignette de la carte « Images du texte » de l'éditeur de protocole est un glisser à part, `tuile`
  (`_dragIci`, `_dragTuile`) : jamais un fichier, jamais une adresse écrite dans un champ.
- Au-dessus du texte, la ZONE QUI VISE du dépôt de fichiers (A776, `mdDropZone`) le dessine à l'identique — ligne bleue,
  étiquette « Ici · après « … » », élément de liste, case — sans le voile plein écran.
- Lâché, il écrit un PASSAGE `![](img:ID)` de la même image, en une écriture (↶ la rend) : aucune image neuve, aucun
  fichier recopié. Une image déjà dans le texte gagne un passage (la vignette dit « ×2 ») ; pour DÉPLACER un passage,
  on tire l'image dans le document (A849).
- Hors du texte, rien ; la fin du glisser efface la ligne (`dragFin`, A1238).
- La vignette est `draggable` ; la notice de la carte le dit au pointeur fin seulement (`.mi-glis`, masquée sous
  `pointer:coarse` : au doigt, une vignette ne se glisse pas, sa feuille garde « Insérer au curseur »).
- L'éditeur d'aide (« Schémas & captures ») n'est pas concerné : ses images ne sont pas des passages du texte.

**Témoin.** `audit-doctrine` « Éditeur · A1240 glisser une vignette d'« Images du texte » dans le texte » — vérifié
rouge sur la v6.33.0 (2 ✗), vert ensuite.
