# Lot v6.95 — Les touches du bas, comme dans l'app iOS (A1641-A1642)

Demande de l'auteur : en session, la PWA suit l'app iOS — de gauche à droite Complication, Horodater, Vue d'ensemble, et « Terminer » au
menu ⋯. Aucun changement de modèle, rien à rejouer sur le serveur, rien de plus ne sort de l'appareil.

## A1641 — Trois touches, trois places fixes, à toute taille

Le téléphone tenu droit avait déjà ces trois touches (A1634). La tablette, l'ordinateur et le téléphone couché gardaient l'ancien quai :
« Fin », « Vue d'ensemble », la complication, « Horodater ». Il n'y a plus qu'un quai.

- **L'ordre est celui du document** (`#cxKey`, `#tkKey`, `#allBtn`) : le même à l'œil, au clavier et au lecteur d'écran. Les `order` du téléphone sont partis.
- **Une place est une colonne de grille, pas un rang.** Sans complication, la première reste vide : « Horodater » est au même endroit dans toutes
  les aides (A2153 de l'app). Sans algorithme, il reste seul, au milieu. Téléphone couché : les trois mêmes places, l'une sous l'autre.
- **Des largeurs égales**, plus de largeur par touche : neuf règles de base par cran sont parties. Au dernier cran seulement (`lbl-fit`), la première
  place s'élargit (1,4 part) pour un nom de complication long.
- **« Complication »** au singulier quand il y en a plusieurs, comme dans l'app ; le nombre reste en pastille sur l'éclair (A571). Une seule : son nom.
- **« Terminer la session… »** (« l'exercice… ») : dernière rangée du menu ⋯ et bouton au bout de l'algorithme, partout (`finRow`, `.flow-fin`). Jamais chez
  l'invité, qui garde « Quitter le partage… ». La confirmation se maintient toujours 1,2 s. `#endKey`, `.sd-end` et leurs règles sont purgés.
- L'exercice guidé, « Prendre en main » et les témoins suivent.

**Remplace A974** (« Fin » gardé au quai parce que « Terminer » n'y tenait pas : la question disparaît avec la touche), amende A964 (le menu ⋯ en session a une
rangée de plus), A346, A354, A412, A969, A1103 (trois touches), A1634 (qui laissait tablette et téléphone couché à part) et achève A918.

**Corrigé au passage** : téléphone couché, « Bronchospasme » dépassait de 7 px (constat ouvert d'A1634) ; au plus petit corps, la touche n'a plus de marge de côté.

**Gardé, et dit.** « Horodater » reste rempli sur tablette et ordinateur. Dans une complication, la touche ⚡ ouvre toujours la feuille « ICI · Reprendre » (A918) ;
l'app y écrit « Retour bloc n ». À 320 px et 130 %, « Bronchospasme » manque encore de quelques pixels, comme avant (A1259).

**Témoin** : section « A1641 » d'`audit-doctrine` — 390, 820, 1440 px et téléphone couché, avec et sans complication, ordre, places, mots, menu ⋯.

## A1642 — « Travail » prend une mallette

Demande de l'auteur : l'icône de « Travail » est une mallette, comme dans l'app iOS. Le crayon disait « Modifier », et il le dit déjà partout ailleurs
(renommer, modifier, un brouillon) ; une icône, un sens. Deux endroits : la barre d'onglets du téléphone et la colonne. `briefcase` entre au jeu
d'icônes (`uiIcon`), au même trait que les autres. Amende A1602 pour l'icône.
