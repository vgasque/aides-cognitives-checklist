# Lot v6.64 — Redimensionner une annotation

Demandé par l'auteur le 21/12/2026 : « Pas de possibilité de resize les objets annotés ? Montre-moi comment tu ferais. »
Planche « Redimensionner une annotation » (six natures, un encadré « Au doigt »), validée telle quelle : « Ok go tout
d'un coup ».

## A1512 — Chaque nature d'annotation a les poignées qui ont un sens pour elle

**Le constat.** Seules l'image et le tampon s'agrandissaient, par leur seul coin bas-droit (A1499), et seulement avec
l'outil « Sélectionner ». Une forme, un trait, un texte ou un surlignage posés trop petits ou trop grands se refaisaient.

**La règle.** Une annotation choisie — outil « Sélectionner », ou toucher en lecture (A1500) — porte ses poignées :

| Nature | Poignées | Le geste |
|---|---|---|
| Rectangle, ellipse | 4 coins + 4 côtés | libre ; un côté ne change qu'une dimension ; Maj tient la proportion par un coin ; jamais retourné (4 points au moins) |
| Ligne, flèche | un bout à chaque extrémité, sans cadre | le bout tiré bouge, l'autre reste ; Maj aligne à 45° près (`annContrainte`) |
| Stylo, marqueur, signature | 4 coins | à proportion, ancré au coin opposé ; l'épaisseur du trait ne change pas |
| Image, tampon | 4 coins | à proportion (jamais moins de 12 points de haut, A1499) |
| Texte | 4 coins | le CORPS change, au cran de `ANN_PT` le plus proche (A1508) ; même réglage que « A− · 14 pt · A+ » |
| Surligner, souligner, barrer | début et fin, au dessin d'une sélection de texte | le bout tiré suit le texte de la page, au bord du mot ; le passage (`qt`) suit |
| Note | aucune | sa pastille garde sa taille (elle suit le zoom) |

- **À proportion, le facteur est la projection** du point sur la diagonale ancre → coin tiré, pas le plus grand des
  deux axes : un texte de 9 px de haut sautait de 14 à 40 pt pour 20 px de geste vertical.
- **Les côtés** d'un rectangle ou d'une ellipse ne paraissent que si la boîte fait 56 px de côté à l'écran ; sinon les
  huit poignées se chevauchent, les quatre coins restent.
- **Pendant le geste**, une étiquette dit le corps d'un texte (« 22 pt »), la mesure d'une forme ou d'un trait droit en
  millimètres, sinon la proportion (« 125 % »). Un surlignage n'en a pas : le passage se voit.
- **Au doigt** : poignées dessinées à 14 px, touchées à 22 px autour (44 px de zone), 12 px à la souris ; la plus proche
  gagne. Une poignée se tire au doigt même quand le doigt fait défiler (mode stylet) et en lecture : le geste commence
  sur la poignée, pas sur la page, et la page ne défile pas.
- **En lecture**, tirer une poignée ne sélectionne pas le texte dessous (`selectstart` retenu pendant le geste) et le
  clic qui termine le geste ne change pas l'annotation choisie.
- **Un geste = une étape d'« Annuler »**, envoyé comme un déplacement (une annotation modifiée). Seul ce qu'on a le droit
  de modifier a des poignées (`annDroitDe(x).mod`).
- **Sur une page sans texte** (scan), un surlignage n'a pas de poignée : ses bouts ne se retrouvent pas (`annBouts`).

Code : `annPoigneeSorte`, `annBoite`, `annPoignees`, `annRedimX` (`annRedim` d'A1499 en devient un cas), `annMot`,
`annBouts`, `annEtendre`, `annRzMot`, `annCotes`, `annPoigneesIci`, `annPoigneeSur`, `annPoigneesPeins`, `annRz`,
geste `rz` de `annDown`/`annMv`/`annUp`, `_pa.rzT` ; classes `.ann-rzl`, `.ann-rzt`, `.ann-rzm`. `annTaille` et la
poignée unique d'A1499 sont retirées. Le cadre pointillé (`.ann-selb`) n'est plus dessiné autour d'une ligne, d'une
flèche ni d'un passage.

**Écarts à la planche, dits.**
- La planche proposait « deux doigts écartés » pour tenir la proportion d'un rectangle au téléphone : écarté, deux
  doigts restent le zoom de la page (A1489). Au doigt, un coin de rectangle est libre.
- La planche montrait l'ancien contour en fantôme pendant le geste : non fait, l'annotation tirée est redessinée en
  direct (comme un déplacement), l'étiquette dit la mesure.

**Formes écartées.** Changer la LARGEUR d'un texte par ses côtés (retour à la ligne) : un texte d'annotation n'a pas de
largeur, ses lignes sont celles qu'on a tapées (A1487) ; le coin qui change le corps est le geste attendu.
