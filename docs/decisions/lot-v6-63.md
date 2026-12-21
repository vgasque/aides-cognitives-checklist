# Lot v6.63 — Retours sur les annotations : régler ce qu'on écrit, se répondre, dupliquer

Signalé par l'auteur le 21/12/2026, à l'usage sur iPhone, au lendemain de la v6.62 : « Pas de possibilité de changer la
taille du texte en cours de modif, il faut ressortir, changer d'outil, recliquer dessus », « Pas possible de répondre à
ses propres commentaires », « Feuille flottante de sélection de la taille du texte : bug », « Pas de possibilité de
dupliquer un élément (texte, forme, etc.) », puis « Pareil pour la feuille image : s'ouvre sous la page et décale tout
le contenu ».

## A1509 — Le texte qu'on écrit se règle ; on se répond ; une feuille ne fait pas défiler la page ; dupliquer

**Le constat.** Quatre manques et un défaut, mesurés en simulation iPhone (390 × 664, toucher) :
1. Pendant la frappe d'un texte (le champ `.pdf-antx` ouvert), la barre ne montrait plus « A− · 14 pt · A+ »
   (`annTxtCtx` ne connaissait que l'outil et la sélection), et toucher la barre faisait perdre le focus au champ : le
   texte se terminait (`blur` → `annEdFin`). Il fallait sortir, sélectionner le texte, changer sa taille.
2. Une note « pour moi » n'avait pas de fil (A1497 : « c'est un mémo ») : on ne pouvait pas se répondre.
3. La feuille des tailles portait un champ « Filtrer… » (douze rangées dépassaient le seuil de 8) et douze pastilles
   grises vides (`dot` par défaut d'`openPickMenu`).
4. Les feuilles du bas ouvertes sans champ de filtre (« Poser dans la page », « Outils », et désormais les tailles)
   focalisaient leur rangée cochée par `focus()` SANS `preventScroll`, au moment où la feuille entre par le bas
   (`sheetIn`, `translateY(100%)`) : la rangée était encore sous l'écran, Safari d'iPhone faisait défiler la page pour
   la montrer — « s'ouvre sous la page et décale tout le contenu ». Le chemin avec filtre (A801) avait déjà
   `preventScroll` ; celui sans filtre, non.
5. Aucune annotation ne se dupliquait.

**La règle.**
- **Ce qui règle le texte qu'on écrit ne le termine pas.** Champ ouvert, la barre montre la taille et la couleur du texte
  en cours (`annTxtCtx` vrai si `_pa.ed`, `annBarSync` lit `ed.w` et `ed.c`) ; A− A+, la valeur, la pastille et les
  couleurs ne prennent pas le focus (`pointerdown`/`mousedown` empêchés sur `[data-anpt],[data-anptm],[data-anc],
  [data-ancc]`, `ed.tient`) et le champ change sur place (`annEdPeins` : échelle et couleur) ; `annCorps` et
  `annCouleur` écrivent dans `_pa.ed` quand il existe. La feuille des tailles ouverte pendant la frappe garde le champ
  (`keep`), ne le termine pas (`tient`) et lui rend le clavier à sa fermeture. Le reste de la barre (un autre outil,
  ↶) termine le texte, comme avant.
- **La feuille des tailles** : `seuilFiltre:99`, `dot:false` — douze rangées, rien d'autre.
- **Une feuille ne se fait pas défiler par son focus** : dans `openPickMenu`, la rangée focalisée à l'ouverture d'une
  feuille l'est avec `preventScroll`, et c'est la feuille seule qui défile jusqu'à elle (`menu.scrollTop`). Vaut pour
  toutes les feuilles de menu de l'application, pas seulement celles du PDF. Le menu ancré garde son `focus()`.
- **On se répond à soi-même** : une note « pour moi » a son fil (amende A1497) ; `annRepondable` accepte une note sans
  portée, la réponse reste « pour moi » (sans `s`) et n'exige pas de compte. Le serveur l'admet : `pdf_annotations_guard`
  accepte une réponse sans bibliothèque si elle répond à une note « pour moi » vivante du MÊME propriétaire et du même
  document (test 8.4quinquies de `rls-tests.sql`) — **serveur à rejouer**. Une note de bibliothèque est inchangée.
- **Dupliquer** : « Dupliquer » dans la bulle de toute annotation (sauf une réponse), et ⌘D (Ctrl+D) au clavier. La copie
  (`annDupDe`, PURE, testée) a un id neuf, se pose 12 points de la page en bas à droite de l'original, est choisie, à moi
  (`by`, sans `au`) ; elle va où va ce que je pose, sauf si l'original est déjà pour la bibliothèque et que j'y écris.
  Une note se copie sans ses réponses. Un seul geste, qui se défait (↶).
- **La bulle tient dans la page** : elle passe à la ligne entre ses boutons (`max-width:100%`, `flex-wrap`), et au
  téléphone (`zw700`) elle ne redit plus les couleurs, que la barre du bas porte pour l'annotation choisie — avec
  « Dupliquer », elle mesurait 539 px pour un écran de 390.

**Formes écartées.**
- Garder le clavier ouvert sous la feuille des tailles en toute circonstance : le clavier d'iPhone et une feuille de
  douze rangées ne tiennent pas ensemble ; la feuille garde le champ (`keep`) et le clavier revient au choix.
- Une note « pour moi » qui se répondrait pour la bibliothèque : une réponse a la portée de sa note.
- « Dupliquer » dans le menu « ⋯ » de la barre : il agit sur l'outil, pas sur l'annotation touchée ; la bulle est le lieu
  de ce qu'on fait d'une annotation.
