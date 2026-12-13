# Lot v6.33 — Le glisser dans l'éditeur de protocole : la fin d'un glisser, et la liste comme destination

**Origine.** Signalé à l'usage (fil « Corriger le glisser-déposer d'images en édition », 13/12/2026) : « en modif
protocole, le glisser-déposer ne fonctionne plus si on a supprimé une image ? ou supprimé puis rajouté une image du même
numéro ? » ; puis : « j'ai peut-être essayé de la glisser avant ; elle n'a pas voulu se glisser à l'intérieur d'une
liste, alors qu'avec l'import Notion ça fonctionne ».

## A1238 — Un glisser né dans la page se termine, même quand sa source a quitté la page

**Mesuré.** A849 retient qu'un glisser est parti de la page (`_dragIci`) pour que le dépôt de fichiers (A776) ne
l'admette pas comme une image neuve ; `dragend`, écouté sur le DOCUMENT, l'effaçait. Or le « Déplacement » (A549, A849)
REDESSINE le document dès le `dragstart` (`take` → `paint`) : l'image ou la poignée ⠿ tirée n'y est plus. Le navigateur
envoie `dragend` à la source, détachée, et l'événement ne remonte plus au document (règle du DOM, constatée sous
Chromium avec la souris réelle : aucun `dragend` n'atteint le document). Même effet quand un `dragstart` est ANNULÉ
(image d'un élément de liste, A849 ; poignée de l'éditeur d'aide) : aucun `dragend` ne suit. `_dragIci` restait posé
jusqu'au rechargement, et `upHasFiles` refusait tout fichier déposé ensuite — en silence.

Écarté, rejoué sur la v6.32.1 sans aucun glisser avant (1 puis 2 fichiers, sur un paragraphe, une image, la fin, une
puce, une case, le champ Markdown ; bureau et téléphone) : supprimer l'image (⠿ › Supprimer), supprimer puis ↶,
supprimer puis remettre une image du même nom (bouton ou dépôt), vider son bloc, la retirer d'une case, supprimer les
deux, en Markdown brut. Le nom du fichier ne joue pas : chaque image reçoit un identifiant neuf (`uid('i')`).
Non vérifié : Safari et iPhone (WebKit indisponible dans l'environnement de travail) ; le mécanisme est celui du DOM,
commun aux moteurs — et sur iPhone et iPad un appui long sur une image lance déjà un glisser.

**Décidé.** La fin d'un glisser s'écoute SUR SA SOURCE (`dragFin`, posé au `dragstart`, une fois) en plus du
document ; un `dragstart` annulé n'est jamais retenu (relu au tour suivant, `defaultPrevented`) ; un `pointerdown`
— impossible pendant un glisser — efface ce qui resterait. Rien ne change pendant le glisser : A849 tient.

Témoin : `audit-doctrine` « A1238 » (déplacer une image, glisser la poignée, glisser annulé, puis un fichier déposé :
admis et posé), rouge sur la v6.32.1. Le témoin d'A849 envoyait déjà `dragend` à la source détachée, sans vérifier
la suite : c'est ce qui laissait passer le défaut.

## A1239 — Un média se pose dans un élément de liste

**Constat.** Le « Déplacement » d'un bloc qui n'est qu'un média (A849, ⠿, « Déplacer ») n'offrait que « Poser ici »
entre les blocs et les cases d'un tableau (A847) : une liste est UN bloc, aucune cible ne menait dedans. La forme
existe pourtant — l'import Notion l'écrit, le dépôt d'un fichier sur une puce aussi (A772, `mdListMediaIns`).

**Décidé (étend A847, A849).** Pendant le Déplacement d'un ou plusieurs blocs-médias, les éléments d'une liste sont des
cibles, comme les cases : survol et glisser les cadrent (`li.li-on`, le dessin de `.cel-on`), le bandeau dit « ou un
élément de liste » puis « → Dans l'élément n », un clic, un toucher ou un lâcher pose. Le média va SOUS le texte de
l'élément, avant ses sous-listes, à son retrait (`mdListMediaIns`) ; les blocs déplacés sont retirés — une écriture,
un seul ↶ (`versListe`, `liCible`, `liPose`, `liVise`). Une puce d'encadré n'est pas une cible (le bloc doit commencer
par une puce), ni une liste dans une case (la case reste la cible). La vignette d'une case (`celSrc`, A848) ne va pas
dans une liste : inchangé. `grabOutBind` laisse passer le toucher d'un élément de liste, comme celui d'une case.

Reste comme avant (A849) : une image déjà DANS une liste ne se tire pas ; elle se déplace par le texte ou « Sortir les
images de la liste ».

Témoin : `audit-doctrine` « A1239 » (bureau : glisser, cadre, bandeau, puce d'encadré refusée, texte écrit, un ↶ ;
téléphone : « Déplacer » puis toucher), rouge sur la v6.32.1.
