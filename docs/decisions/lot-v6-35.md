# Lot v6.35 — Une puce qui continue à la ligne

**Origine.** Demande de l'auteur (13/12/2026), capture à l'appui (une puce « hyperproduction cytosolique de NADH, H+ »
suivie de lignes « → … ») : « comment avoir ce style ? » et « je veux ajouter à une liste juste au-dessus une ligne
d'un bloc juste en dessous — ce n'est pas fluide ». Diagnostic posé au lot v6.33 : le format n'avait PAS de ligne de
continuation d'un élément ; une ligne indentée sous une puce coupait la liste en trois blocs (liste, paragraphe,
liste). Lot à part choisi par l'auteur sur la carte de décision.

## A1241 — Un élément de liste continue à la ligne

**Décision.**
- **Lecture (`mdBlocks`).** Une ligne de TEXTE indentée, juste sous un élément (sans ligne vide entre deux), appartient
  au dernier élément dont le retrait est inférieur au sien — la même règle que l'image d'un élément (A642). Elle
  s'ajoute à son texte après un `\n`, rendu `<br>` (`mdLiInline`). La liste reste un bloc, la numérotation continue.
  Une ligne non indentée, ou après une ligne vide, reste un paragraphe (inchangé). C'est la forme que lisent les
  autres Markdown (CommonMark : « lazy continuation » indentée) et qu'écrit Notion pour un retour à la ligne dans une
  puce. Une suite écrite après une sous-liste est rendue avant celle-ci (le texte d'un élément précède ses
  sous-éléments) : cas rare, gardé plutôt que de couper la liste.
- **Repérage (`mdListItemAt`, `mdListLvl`).** Une ligne de continuation appartient à son élément comme ses médias :
  un média s'insère après elle, ⇤ ⇥ la déplacent avec son élément.
- **Éditeur, bloc ouvert.**
  - **Maj+Entrée** dans un élément de liste va à la ligne DANS l'élément, au retrait de son texte (`mdBrSeg`) ; avant,
    elle créait une puce neuve comme Entrée. « ↵ À la ligne » de la barre se montre aussi dans un élément de liste
    (`in-lbr`, mesuré par `brFit` comme dans un paragraphe) et fait de même.
  - **⇥ au début d'un paragraphe juste sous une liste** : il passe sous la dernière puce, à la ligne
    (`mdLiveAttach`) ; la liste s'ouvre, le curseur au début du texte rattaché ; un ↶ le défait.
  - **Effacer au début de ce paragraphe** garde la jonction stricte d'A832 (la première ligne rejoint la puce) ; ses
    lignes suivantes CONTINUENT la puce au lieu de redevenir un paragraphe (`mdLiveMerge`).
- **Modèle.** Aucun champ ne change ; le texte écrit est du Markdown ordinaire.

**Écarté.** Une ligne de continuation NON indentée (« lazy » au sens strict) : elle aurait rattaché à une liste tout
paragraphe collé dessous, dans les protocoles existants. Un `<br>` écrit dans le texte : illisible dans le
Markdown, et ce n'est pas ce qu'écrivent les autres éditeurs.

**Témoins.** `tests.html` (six assertions A1241) ; `audit-doctrine` « Éditeur · A1241 une puce qui continue à la
ligne » — vérifié rouge sur la v6.34.0 (4 ✗), vert ensuite. Planche : `glisser-deposer/puce-a-la-ligne-6.35.png`.
