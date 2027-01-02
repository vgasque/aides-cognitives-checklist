# Lot v6.88 — sortir d'un éditeur, comme sur iOS

**Origine.** L'audit « Audit web et iOS » laissait ce point à l'auteur : l'éditeur du web gardait seul la frappe et n'avait qu'un « ‹ Retour » ;
celui de l'app iOS a une croix et « Enregistrer » (A2044, A2046 de sa branche). Le 02/01/2027, l'auteur a choisi **« Comme sur iOS »**. Rien à
rejouer sur le serveur ; le modèle ne change pas.

## A1626 — Une croix et « Enregistrer » ; la croix demande, et sait rendre la version d'avant (amende K5, A709, A1005, A1586)
**Ce qui ne change pas.** La frappe s'écrit toujours à la pause (K5) : une page fermée, un téléphone qui s'éteint ne perdent rien.

**Ce qui change.** Au premier niveau d'un éditeur, le bouton de gauche est une croix, et « Enregistrer » est l'unique bouton plein ; ⌘S ou Ctrl+S
le déclenche. « Enregistrer » écrit et ferme. Dans un bloc ou une section, « ‹ » reste : on revient à l'ensemble, on ne sort pas. Dans
l'atelier, le même bouton dit « Terminer », et la croix ne demande rien : tout y est gardé à part.

| En fermant par la croix | Ce que l'écran demande |
|---|---|
| rien n'a changé | rien ; et rien ne s'écrit (l'élément reprenait une date neuve à chaque ouverture) |
| changé | « Quitter sans enregistrer ? » : Enregistrer et quitter · Ne pas garder les changements · Continuer d'écrire |
| neuf, sans titre | « Cette aide n'a pas de titre » : Garder en brouillon · Quitter sans la garder · Lui donner un titre |
| titre vidé | « Le titre est vide » : Reprendre « X » · Ne pas garder les changements · Revenir |
| neuf, vierge | rien ; le brouillon vide s'efface |

**Ne pas garder** (`edRendre`) rend l'élément de l'ouverture (`_edOrig`, pris au premier rendu, gardé pendant l'aperçu et l'essai) :
- la pause l'a déjà remplacé : la version d'avant est réécrite, et ses fichiers retirés entre-temps repartent ;
- une version est arrivée d'ailleurs AVANT notre première écriture : c'est elle qu'on rend ; APRÈS : on n'y touche pas, et on le dit ;
- né dans la séance et déjà dans la bibliothèque : il part à la corbeille, la question le dit avant ;
- un brouillon repris à l'ouverture redevient ce brouillon.

Une écriture en route est attendue (`_edVol`). Un enregistrement refusé par l'appareil ne ferme plus l'éditeur : on y perdait la frappe.

**Ce que « Ne pas garder » ne défait pas** : la note personnelle, le suivi, le rangement en collection. Ils ne sont pas dans le brouillon et
s'écrivent par leurs propres gestes.

**Au téléphone**, la rangée tient la croix, ↶, « Enregistrer » et ⋯ : « Essayer » et « Aperçu » deviennent la première rangée du menu ⋯ (amende
A1086 pour la place, le mot reste), « ✓ 17:28 » se tait quand tout est gardé ; un échec et « sans titre » restent dits. Sous 360 px, ↷ cède ;
sous 300 px, le titre et la pastille des remarques aussi (le volet de relecture reste au pied).

`confirmDlg` gagne `alt`, une troisième issue destructrice : trois boutons empilés, l'action d'abord, la destructrice en contour.

**Formes écartées.** « Enregistrer » qui laisse l'éditeur ouvert : l'app ferme, et l'écriture à la pause sert déjà à continuer. Une question à
chaque sortie : sans changement, il n'y a rien à demander.
