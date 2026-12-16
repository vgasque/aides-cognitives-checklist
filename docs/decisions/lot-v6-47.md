# Lot v6.47 — Les critères d'entrée au doigt, en lot et au clavier

**Origine.** Audit d'ergonomie de la création, de la modification et de la suppression des critères d'entrée (téléphone
390 px, tablette 820 px, bureau 1 280 px), demandé par l'auteur le 16/12/2026, avec un bug signalé à l'usage : « quand
j'étais sélectionné un critère cliquer sur ajouter désélectionne puis je dois cliquer de nouveau ». Puis : « OK corrige
tout ». Le rapport : huit constats (trois bloquants), six recommandations ; tous sont traités ici.

## A1307 — Le premier clic compte ; pendant un déplacement ou une sélection, le texte ne s'ouvre pas

**Constat** (mesuré, réel) : avec un critère en cours de frappe, « ＋ Ajouter un critère », « ＋ Ajouter un groupe
« ou » », « Dégrouper », « Tout dégrouper » perdaient leur premier clic (5 cas sur 6, aux trois largeurs). C'est le vol
de clic de la v5.6 : le champ perd le focus au `mousedown`, sa rangée referme ses outils (`:focus-within`), la page
remonte de 86 à 98 px et le bouton n'est plus sous le pointeur au `mouseup`. La liste des boutons protégés datait d'avant
les groupes (v6.46). Le témoin de la v5.6 restait vert : il focalisait le DERNIER champ, sous le bouton, où rien ne bouge.

Pendant un déplacement, toucher le TEXTE d'un critère ne faisait rien au doigt ni à la souris étroite : Chromium,
quand le `pointerdown` d'un champ est annulé, n'émet ni `mousedown` ni `click` (mesuré : `pointerup` seul) ; et sans
annulation, le champ s'ouvrait (50 à 98 px) et le geste tombait à côté.

**Décision.**
- Les boutons des groupes (`[data-egcrit]`, `[data-egadd]`, `[data-egoff]`, `[data-egtout]`, `[data-egmenu]`,
  `[data-crsel]`) rejoignent la liste d'annulation du `pointerdown` de `main`.
- Pendant un déplacement (`state.edGrab`) ou une sélection (`state.crSel`), un champ de critère ne prend pas le focus
  (`pointerdown` annulé) et le geste est rendu À LA RELÂCHE (`_crChamp`, écouteur `pointerup` de `main`) : un
  déplacement vise (« Poser ici » au doigt) ou pose (souris) par `glAim`/`glPose` ; une sélection coche la rangée. Un
  glisser de plus de 10 px n'est pas un toucher. Le clic de la rangée en sélection ignore les champs (pas de double coche
  là où un moteur émettrait le `click`).
- Le témoin de la v5.6 focalise, pour les critères, le PREMIER critère et clique le DERNIER « ＋ » (au-dessus du bouton) ;
  vérifié capable d'échouer.

## A1308 — « Déplacer vers… » : un menu des groupes ; « ⋯ » d'un groupe

**Constat** : au doigt, changer un critère de groupe demandait de prendre la poignée puis de viser une ligne de pose
invisible jusqu'au toucher ; supprimer un groupe ET ses critères demandait autant de ✕ que de critères.

**Décision.**
- Dans les outils d'un critère (au focus), « Déplacer… » ouvre un menu : « Sans groupe », chaque groupe (titre et règle),
  « Nouveau groupe « ou » » (`entryVersMenu`, `entryVers`, `entryNomGrp`). Le glisser et « prendre / poser » restent.
- L'en-tête d'un groupe porte « ⋯ » (`[data-egmenu]`) : « Dégrouper » (les critères restent, « Sans groupe ») et
  « Supprimer le groupe et ses n critères » (rouge, une notification, ↶ annule).
- Chaque déplacement le dit : « 2 critères déplacés dans « … » — ↶ pour annuler. »

## A1309 — Les messages qui disent ce qui est perdu ; « Sans groupe » en lecture

**Constat** : un ✕ sur un critère le retirait sans un mot ; « Dégrouper » perdait la règle (« Au moins 2 parmi 4 »)
sans la nommer ; en lecture, des critères placés avant le premier groupe se lisaient comme une règle implicite.

**Décision.**
- ✕ d'un critère : « « … » supprimé — ↶ pour annuler. » ; « Dégrouper » nomme la règle perdue ; « Tout dégrouper »
  dit que titres et règles sont partis.
- `entryLignes` ajoute `{hg:1}` en tête quand des groupes ET des critères hors groupe coexistent : la carte, le journal
  (`confCritsHtml`), la Page (`svBandTopHtml`) et la lecture (`entryHtml`, `.crg-hg`) écrivent « Sans groupe ». Une
  liste sans groupe n'a pas ce titre.

## A1310 — La sélection : cocher, puis Grouper, Déplacer vers…, Supprimer

**Constat** : aucune action en lot ; ranger six critères dans un groupe neuf demandait six déplacements.

**Décision.**
- « Sélectionner » au pied de la liste (dès deux critères) ouvre le mode : une case par critère, une par groupe (tout le
  groupe, état mixte dit par `aria-checked="mixed"`). Toucher la rangée (texte compris, A1307) coche ; Maj étend une
  plage. Au pointeur fin, Maj-clic ou ⌘-clic sur un critère ouvre la sélection directement (`crSelClic`).
- Une barre collée en bas (`.crs-bar`) : le compte, « Terminé », « Grouper » (un groupe neuf « Tous » à la fin),
  « Déplacer vers… » (le menu d'A1308), « Supprimer » (rouge). Chaque action se défait par ↶ et referme la sélection.
- Échap ou « Terminé » sortent ; ouvrir l'éditeur ou « Essayer » remet `state.crSel` à `null`. Rien n'est gardé.

## A1311 — Les outils d'un critère sur une ligne ; aucune ligne vide créée d'office

**Constat** : la valeur à droite (A1305) vivait sous le critère, en plus de ses outils (deux lignes au focus) ; « ＋
Ajouter un groupe « ou » » créait aussi un critère vide, qui restait si l'on partait ailleurs.

**Décision.** Au focus d'un critère, une seule ligne d'outils : la valeur (`input.li-val`, bordée), **B**,
« Déplacer… » (s'il existe un groupe), ✕. L'en-tête n'a plus de ligne d'outils (son « ⋯ » est dans sa rangée). Un groupe
neuf naît sans critère vide : son pied « ＋ Ajouter un critère » est là.

## A1312 — Le clavier dans la liste des critères

**Décision** (comme les étapes, A1269) :
- Entrée au bout d'un critère en crée un dans le même groupe, au milieu coupe la ligne ; Entrée dans le titre d'un
  groupe passe à son premier critère (le crée au besoin) ;
- ⌫ au début : un critère vide part, sinon il rejoint le précédent ;
- ↑ ↓ aux bords passent d'une rangée à l'autre ; ⌥↑ ⌥↓ déplacent un critère d'un cran (un en-tête emporte son
  groupe, `entryMoveSpan`) ;
- ⌘Z défait le geste en entier (`edUndoMarque`).

## A1313 — Le retour d'« Essayer » revient à sa place

**Constat** : revenir d'« Essayer » remontait l'éditeur en haut (449 → 0 px au bureau) et, au téléphone, le retour
système sautait la section ouverte.

**Décision.** `openDraftPreview` retient la hauteur (`state._pvY`) et la profondeur de l'éditeur (`state._pvNiv` :
section, bloc) quand on part de l'éditeur ; `bindPreviewBack` rend la hauteur ; `_hViewLevels` compte la profondeur
retenue. Un essai fini qui rouvre l'aperçu (A390) ne réécrit rien.

## Témoins

- `tests.html` : `entryLignes` avec et sans « Sans groupe », `entryVers` (trois cas), `entryNomGrp`.
- `audit-doctrine` : « v5.6 · ＋ Ajouter depuis un champ focalisé » (champ au-dessus du bouton) ; section « v6.47 ·
  A1307-A1313 » (toucher réel au téléphone : viser et poser par le texte, cocher par le texte, « Déplacer vers… ›
  Sans groupe », titre « Sans groupe » en lecture, Entrée et ⌫, retour d'« Essayer » à la même hauteur). Les deux
  premiers contrôles ont été vus rouges, correctif neutralisé.
