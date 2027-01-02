# Lot v6.93 — Le panneau du bas aux vraies sessions (A1634)

L'auteur, après l'essai en exercice (A1632) : « Oui, aux vraies sessions ». Aucun changement de modèle, rien à rejouer sur le serveur,
rien de plus ne sort de l'appareil (§ 3 du registre inchangé) ; le panneau ne déduit rien, il montre ce que l'auteur de l'aide a réglé.

## A1634 — Au téléphone tenu droit, toute session a le même écran

`panOn()` : une session est ouverte, moins de 780 px, pas de quai latéral. Réelle, partagée (hôte ou invité), exercice libre ou guidé, « Essayer » :
une seule disposition, celle de l'app native. **La tablette, l'ordinateur et le téléphone couché gardent la capsule et le quai à quatre touches.**
La classe de page `pan-ex` devient `pan-on`.

**Ce que l'exercice ne montrait pas, et qui a dû trouver sa place**

- **Le placard, sous le titre** (`panPlacard`, `PAN_TAG`) : « ● Session · 12:04 » en vert, « Partagé · ⇄ 2 », « Vous suivez », « Vous avez la main »,
  « Session · lien figé », « Partage coupé », « ▲ Exercice », « Essai ». Un seul, jamais deux ; il ne change pas la hauteur de l'en-tête.
- **Deux alarmes à la fois** (`panCs`) : la tête porte la plus pressante, la seconde s'écrit à côté (« △ échu : nom »), avant tout geste. Une valeur
  n'est jamais coupée (le nom cède), et ce qui n'entre pas est compté (« et 2 autres »).
- **Une aide sans minuteur** : la tête dit « Depuis le début » et la durée ; elle reste la porte de la Conduite.
- **« Terminer la session… »** : dernière rangée du menu ⋯ (amende A974), et bouton à la fin de l'algorithme (`.flow-fin`).
- **« Lien perdu » et ses gestes** (A324) restent à l'écran, sous l'en-tête. Le premier jet les cachait avec la capsule : l'hôte et l'invité
  n'avaient plus « Recevoir » ni « Renvoyer ». Trouvé par l'audit, pas à l'œil.
- **Lecture seule d'un partage** : les boutons du panneau suivent `shareFrozen()`, et un partage coupé les estompe.
- **Le guide** montre le panneau (« Lire le chrono et les minuteurs ») puis le menu ⋯ pour terminer.

**La place.** Le chrome permanent tient sous les seuils d'`audit-budget` (32 % de la hauteur, 39 % texte agrandi), sans les relâcher. Sous 700 px de
mise en page (`html.zh700`, posé par `syncZoomWidth`) la tête passe sur deux lignes, le temps à gauche ; les touches gardent 44 px.

**Un seul mot** : la touche dit « Vue d'ensemble » partout, tablette comprise (achève A1621, qui gardait « Tout voir » en session).

**La carte du bloc en cours** perd son contour bleu le jour (le fond gris suffit) ; elle le garde la nuit, sans ombre pour la détacher, et le vert
du bloc complet reste sur ses quatre côtés.

Amende A1632 (« le reste garde son écran »), A920 et A959 (le sur-titre se tait : vrai avant la session, et sur tablette), A974, A1204 pour le téléphone
debout (l'échéance chiffrée est dans la tête du panneau).

**Les témoins.** Ceux de la capsule (A345, A462, A473, A915-A916, A1225, volet de la v5.6) mesuraient un téléphone debout : ils se jouent désormais là
où la capsule vit, tablette ou texte agrandi à 130 %. Ceux du quai attendent trois touches au téléphone. Le panneau a les siens dans `audit-exercice`.

Constats hors de ce lot, antérieurs et laissés ouverts, sur un téléphone **couché** : la capsule est si étroite (667 px de large) qu'un minuteur
échu n'y est dit que par « +1 » (l'écran se teinte et le signal sonne, comme ailleurs) ; le quai latéral dépasse de 7 px quand une touche porte
« Bronchospasme ».
