# Lot v6.40 — L'éditeur d'aide, audit d'usage (A1269-A1275)

**Origine.** Demande de l'auteur, 15/12/2026 : « un audit utilisateur indépendant qui modifierait/créerait une aide
(ergonomie, facilité d'utilisation, déplacer des blocs, supprimer des blocs, mise en forme, allers-retours rapides,
enchaîner les modifications au clavier… l'expérience entière) ». L'audit a été joué sous Chromium, au bureau (1280 px)
et au téléphone (390 px), avec de vraies touches et de vrais clics, sur une aide créée par « Créer › Écrire à la main »
puis sur l'ACR d'exemple. Il a relevé douze constats, montrés en quatre planches (artefact « Audit de l'éditeur d'aide »).
L'auteur a tout validé (« OK go pour tout »), y compris le constat 4 (un bloc neuf se relie au bloc ouvert).

Le témoin durable est dans `audit-doctrine`, section « Éditeur d'aide · A1269-A1275 ». Les fonctions pures ont leurs
tests dans `tests.html` (`stepLignes`, `stepPlate`, `targetNeufTxt`, `edAUneEtape`). Aucun champ du modèle ne change ;
rien à faire sur le serveur.

## A1269 — Les étapes au clavier, et une liste collée devient une étape par ligne

**Constats (mesurés).** (1) Coller une liste de cinq lignes dans une étape donnait UNE étape de cinq lignes, puces
comprises (planche 1) : l'auteur qui reprend un protocole existant devait la recouper à la main. (5) Les étapes n'avaient
qu'une touche, Entrée en fin de ligne ; pas de retour arrière sur une étape vide, pas de ↑ ↓ d'une étape à l'autre, pas
de déplacement au clavier, et Entrée au milieu du texte ajoutait une étape vide au lieu de couper.

**Décision.** La grammaire du contenu rédigé (A1244, A829, A832) vaut pour les étapes :
- Entrée COUPE au curseur (le reste part dans une étape neuve, juste dessous) ;
- ⌫ au début d'une étape : l'étape vide d'au-dessus part ; sinon l'étape rejoint la précédente, si elle n'a aucun
  réglage (`stepPlate` : ni réponse attendue, ni rappel, ni double contrôle, ni note, niveau 1, aucun lien) — une étape
  réglée ne fusionne jamais, ses réglages seraient perdus ; ⌫ sur une étape vide la retire (sauf la dernière) ;
- ↑ en tête et ↓ en fin passent à l'étape voisine ; ⌥↑ ⌥↓ déplacent l'étape, le curseur reste ;
- un collage de deux lignes ou plus (`stepLignes` : puces, numéros, cases `[ ]` et lignes vides retirés, 60 au plus)
  écrit la première ligne au curseur et une étape neuve par ligne suivante ; le reste du texte d'origine finit la
  dernière. Un toast le dit, « ↶ pour annuler ». Même règle pour les listes de l'aide (critères, rappels, « À vérifier »,
  repères…), une ligne par ligne.

Chacun de ces gestes est STRUCTUREL : il passe par l'anneau d'annulation (un ⌘Z, un geste), et ⌘Z juste après, tant que
le champ n'a pas été retouché, le défait d'un coup au lieu de laisser le navigateur défaire la frappe (le même marqueur
qu'A829) ; ⌘⇧Z le rétablit de même.

## A1270 — Le premier clic après un champ de bloc n'est plus perdu ; « titre, puis ⏎ » tient sa promesse

**Constats (mesurés).** (2) Taper le titre d'un bloc puis cliquer dans une étape : le `change` du titre re-rendait
l'éditeur, le champ cliqué était remplacé, la frappe suivante ne s'écrivait nulle part. (3) La porte « Ajouter » dit
« titre, puis ⏎ », mais Entrée dans le titre d'un bloc neuf ne faisait rien. (12, première moitié) La colonne de
structure ne suivait pas la frappe : le nom et le compte d'étapes restaient ceux d'avant jusqu'au rendu suivant.

**Décision.** Le rendu né d'un champ quitté retrouve le champ qui a pris le focus (par son id, sinon par son rang dans son
bloc) et y remet le curseur (`edRendreGarde`, `edFocusCle`, `edFocusRend`). Entrée dans le titre d'un bloc passe à la
question (une décision), à la première réponse (depuis la question), ou à l'étape 1. Le nom et le compte de la colonne
et de la liste de structure se repeignent à la frappe, sans rendu (`edStructMaj`).

## A1271 — Un bloc neuf se pose après le bloc ouvert, et s'y relie

**Constat (mesuré).** (4) « Ajouter › Bloc d'étapes » posait le bloc en fin d'aide, et rien n'y menait : pour chaque
bloc, un aller-retour au bloc d'avant pour choisir « Étape suivante » (planche 2).

**Décision.** Le bloc neuf suit le bloc ouvert (sinon le dernier bloc du parcours, hors blocs « à tout moment »). Si ce
bloc n'est pas une décision, le neuf s'INTERCALE : le bloc d'avant y mène, le neuf mène où menait le bloc d'avant. Une
décision n'est jamais modifiée — ses réponses sont à l'auteur (A1274 lui donne son propre geste). Un toast le dit, et un
seul ↶ défait l'ajout et le lien. Validé par l'auteur, qui l'avait vu sur planche.

## A1272 — La colonne de structure mène hors des blocs, et se parcourt au clavier

**Constats (mesurés).** (6) Au bureau, un bloc ouvert ne laissait aucun chemin vers la vue d'ensemble (identité,
sections) sinon « ‹ Retour » ; Échap ne faisait rien, et ↓ dans la colonne faisait défiler la page. (7) La pastille
« Structure » du sommaire collant visait la liste `.ed-slist`, masquée à 1200 px et plus : elle ne faisait rien.

**Décision.** En tête de colonne, une rangée « ≡ Vue d'ensemble · identité et sections » (`[data-edov]`), allumée quand
aucun bloc n'est ouvert, puis un filet. ↑ ↓ passent d'une rangée à l'autre, Entrée ouvre (le clic du bouton). Échap,
hors d'un champ, d'un menu et d'une fenêtre, referme le bloc ouvert et pose le focus sur sa rangée. Au pied, au pointeur
fin seulement, une ligne grise le dit : « ↑ ↓ d'un bloc à l'autre · Échap revient à la vue d'ensemble » (planche 3). La
pastille « Structure », quand sa liste est masquée, met le focus sur la première rangée de bloc de la colonne, qui
clignote une fois.

## A1273 — Une aide neuve s'ouvre le curseur dans son titre ; au téléphone, l'Identité dit la suite

**Constats (mesurés).** (8) Une aide neuve s'ouvrait sans focus : le premier geste, écrire le titre, demandait de viser.
(9) Au téléphone, la section Identité d'une aide neuve finissait sur « Plus de réglages » : rien ne disait où écrire les
étapes, il fallait revenir au sommaire et trouver « Prise en charge » dans le Parcours.

**Décision.** Une aide neuve sans titre met le curseur dans son titre, une fois par brouillon, jamais sous une fenêtre
ouverte ni dans un champ masqué. Au téléphone, tant que l'aide n'a aucune étape, l'Identité finit sur « Ensuite ·
Écrire les étapes › » (le nom du premier bloc à droite, `[data-edfirst]`), qui ouvre ce bloc le curseur dans l'étape 1,
et une ligne grise « ‹ revient au sommaire des sections » (planche 4). La rangée part dès qu'une étape existe
(`edAUneEtape`) : elle n'a plus rien à dire.

## A1274 — La suite d'une réponse se crée depuis la décision

**Constat (mesuré).** (10) Une décision « Oui / Non » demandait, pour chaque réponse, de sortir de la décision, d'ajouter
un bloc (en fin d'aide), de le nommer, de revenir à la décision et de le choisir dans la liste. Entrée dans le libellé
d'une réponse ne faisait rien.

**Décision.** La liste « bloc cible » d'une réponse finit sur « ＋ Nouveau bloc « réponse » » (`targetNeufTxt`, qui suit
la frappe du libellé). Le choisir crée un bloc d'étapes nommé par la réponse, juste après la décision, et le prend pour
cible ; un toast le dit, « ↶ pour annuler ». Entrée dans le libellé d'une réponse passe à la suivante ; dans la dernière,
en ajoute une (le geste de « + Ajouter une réponse »).

## A1275 — Déplacer au clavier garde le focus ; une rangée de la colonne se tire sans « Réordonner »

**Constats (mesurés).** (11) Après une pose au clavier (flèches puis Entrée, A1246), le rendu laissait le focus sur
`<body>` : le geste suivant repartait du haut de la page. Le bandeau disait « touchez une destination » à la souris.
(12, seconde moitié) Une rangée de la colonne ne se tirait pas : il fallait d'abord « Réordonner ».

**Décision.** Prendre et poser gardent le focus sur la poignée de l'objet (rangée de la colonne, poignée du bloc ou de
l'étape posée, `edPoseFocus`), sans défilement — la pose a déjà ancré. Comme la poignée prise garde le focus, Entrée y
POSE (le moteur commun ne laissait la main à un bouton focalisé que hors de l'objet pris). Au pointeur fin, le bandeau
dit « choisissez une destination ». Une rangée de la colonne est `draggable` : le glisser entre dans le mode
« Réordonner » (mêmes rangées et mêmes repères qu'A808, même moteur qu'A1246) ; « Terminé » en sort comme avant.
