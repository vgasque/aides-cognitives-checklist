# Lot v6.87 — les mots et les boutons, les mêmes sur le web et sur iOS

**Origine.** L'audit « Audit web et iOS » (02/01/2027) a montré à l'auteur ce que les deux applications disaient ou plaçaient autrement ; il a
choisi « Oui, par étapes, le PDF d'abord ». Première étape : le PDF (v6.86). Voici la deuxième. Le web rejoint les maquettes iOS validées.
Rien à rejouer sur le serveur ; le modèle ne change pas.

**Hors de ce lot.** Les repères de la session (touches du quai, capsule, « Fin », « Exercice », la touche « Tout voir ») : dernière étape,
essayée d'abord en exercice. La croix et « Enregistrer » des éditeurs : la règle d'enregistrement d'iOS (la croix demande, et peut rendre
l'élément d'avant) change ce que fait l'éditeur du web, qui garde seul la frappe ; elle se propose à l'auteur à part. Les mots « ▲ Critique »
et « Compte 1 dose », que l'auteur n'a pas vus dans l'audit : à proposer aussi.

## A1621 — « Vue d'ensemble » et « À ne pas oublier » (renverse A977 pour le mot)
L'aide entière s'appelle « Vue d'ensemble » dans l'en-tête avant la session, dans sa feuille, dans Moi › Affichage et dans « Prendre en main ».
Les trois vues (Liste · Page · Schéma) ne changent pas. **La touche du quai garde « Tout voir »** jusqu'à l'étape de la session : le mot y est
appris avec sa place, et le nouveau, plus long, ferait descendre tout le quai d'un cran. Le guide dit les deux. « Ne pas oublier » devient
« À ne pas oublier » partout (écrans, Page, éditeurs, prompt IA) ; l'ancien mot est refusé par `check-lexique`. À 320 px et 130 %, le bouton de
l'en-tête perd son icône pour que « ⋯ » reste à l'écran.

## A1622 — Toujours « Bibliothèques » (renverse A1121)
L'onglet, la colonne et le catalogue disent « Bibliothèques », qu'il y en ait une ou dix. `biblioLbl()` est purgée. Le nom d'un lieu ne change
pas avec son contenu.

## A1623 — La croix à gauche, le titre au centre (renverse A1483 pour le côté, amende A1482 pour le corps)
Toute fenêtre et tout menu en feuille : croix ronde à gauche, titre centré, action ou « Terminé » à droite. La croix vient aussi la première
dans l'ordre du document. Le titre d'une fenêtre est à 17,5 px partout : 24 px au téléphone (A1482) ne tenait pas entre deux marges. La feuille
d'une étape garde son titre à gauche, derrière sa case : c'est le texte de l'étape, pas le nom d'une fenêtre. La feuille de la vue d'ensemble
remplace « Fermer » par la croix. Dans un menu, « ‹ retour » passe sous le titre : la croix garde sa place.

## A1624 — Boutons d'en-tête ronds, onglet pâle, « Modifier » en toutes lettres (amende A1582)
`--hdr-r` (pilule) est le rayon de tout bouton de la rangée d'en-tête : rond, ou en pilule quand il porte un mot. L'onglet choisi du téléphone
est `--primary-soft`, encre `--act` : un aplat plein est réservé à l'action principale de l'écran. Au téléphone, « Modifier » d'un protocole
retrouve son mot : le crayon annote, un mot modifie.

## A1625 — Cartes sans contour (amende A1334)
`--card-bd` est transparent : une carte se voit par sa matière et son ombre. Le contour RESTE là où la matière ne suffit pas, en réécrivant le
seul token : pendant une session (`body.crisis-live`), dans une fenêtre blanche (`.ai-modal:not(.page)`), et en contraste renforcé
(`prefers-contrast:more`). La nuit, une fenêtre-page prend le fond `--amb` comme le jour : elle était de la couleur de ses cartes.
