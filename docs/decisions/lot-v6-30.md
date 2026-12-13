# Lot v6.30 — La liste des éléments suivis par la veille : une page, des sections par état, un réglage en lot

**Origine.** Demande de l'auteur (12/12/2026) : « améliorer la gestion de la liste des aides/protocoles pour la
veille », précisée par « modification en lot, design ». Trois options montrées sur maquettes, capturées dans l'app à
390 px, à 320 px sous 130 % et en sombre (A : un interrupteur par rangée, groupée par bibliothèque ; B : filtres et
sélection ; C : sections par état). Décision sur carte : **« C + sélection »**, avec les deux détails recommandés
(« Pas de veille » partout ; « Suivre » et « Arrêter » sous texte agrandi).

## A1229 — « Éléments suivis » : une page, rangée par état, avec une sélection qui règle en lot (amende A945)

**Le constat.** Les éléments étaient une seule liste alphabétique tout en bas de « Réglages de veille », après les
sociétés (dix rangées et plus). « À régler », « Pas de veille » et « Automatique » avaient le même dessin : la ligne grise
seule disait l'état, et rien ne faisait ressortir ce qui demandait une action. Ni recherche, ni filtre, une coupe à 300
éléments, et un seul élément à la fois : arrêter la veille sur dix protocoles demandait dix fenêtres et dix
« Enregistrer ». À 320 px sous 130 %, « Automatique : à la prochaine recherche » passait sur deux lignes à chaque rangée.

**Décision.**
- **Une page de la fenêtre « Veille et IA »** (`_iaPg='els'`, `IA_PG.els` = « Éléments suivis »), SOUS « Réglages de
  veille » : `iaPgUp` donne la page parente, que disent le retour de la fenêtre (`iaPgTete`), celui de la page de Moi
  (`msB`, `meBack`) et le compte des niveaux du retour système (`_hViewLevels` : deux niveaux). Le focus revient sur la
  porte d'où l'on vient. « Réglages de veille » garde sa place et ses sources ; les éléments y deviennent une rangée,
  « Éléments suivis · n suivis sur N · △ n à régler › » (`veilleElsPorte`). « n éléments à régler », dans la Veille,
  ouvre directement cette page (`data-vlset="els"`).
- **Des sections par état** (`VLE_SECS`, `veilleElSec`) : △ À régler en tête (suivi, mais sans terme qui puisse partir :
  « À la main » sans terme, ou automatique avec une cause, A888), Automatique, À la main, puis Pas de veille, REPLIÉE
  (`details.vle-off`, `foldAttr('vleoff')`). L'état est dit une fois, au titre de section : la rangée ne dit plus que
  les termes, la cause (« PubMed connaît trop peu… ») ou « Aide » / « Protocole » pour un élément sans veille, et la
  bibliothèque quand l'élément en a une (`veilleElSub`). « n à lire » au bout de la rangée (`.vle-n`). Plus de coupe à
  300.
- **Un champ « Chercher un élément »** (`data-vleq`, matière de `.vl-q`) : il filtre par titre et par terme ; seule la
  liste se repeint (`vleRepaint`), le champ garde le focus et le curseur ; les sections vides se taisent.
- **« Sélectionner »** (`data-vlesel`) pose une case ronde devant chaque rangée (`.vle-ck`, le dessin de `.dir-ck` ;
  rangée `role="checkbox"`), « Tout cocher » / « Tout décocher » par section (`data-vleall`, dans le filtre en cours),
  ouvre la section repliée, et fait paraître une barre flottante en bas (`.vle-bar`, la matière de `.ap-juge` ; au-dessus
  de la barre d'onglets dans la page de Moi) : « n cochés · passer en » puis **Automatique** et **Pas de veille**
  (`data-vlelot`), les deux noms du réglage d'un élément. Rien de coché : les deux boutons sont inactifs.
- **Ce que fait le lot** (`veilleElsLot`) : il écrit chaque élément coché comme la fenêtre d'un élément l'écrirait
  (`{m:'off',t:[]}`, ou le réglage retiré pour Automatique), DATE chaque choix un par un (`veille.elu`, A1053 : la
  synchro fusionne élément par élément), ne touche pas un élément déjà dans cet état (un automatique corrigé par sujets,
  `m:'sj'`, reste tel quel sous « Automatique »), referme la sélection, et lance UNE recherche quand des éléments
  reprennent. Un toast compte ce qui a changé ; rien à changer le dit.
- **« À la main » n'existe pas en lot** : les termes sont propres à chaque élément. Un élément réglé à la main, ou
  corrigé par sujets, perd ses termes s'il change de réglage : la barre le dit avant le geste, en le nommant quand il
  est seul (« « Choc hémorragique » perdra ses termes réglés s'il change de réglage. »).
- **Sous texte agrandi** (`html.zw360`, règle 10), les boutons disent « Suivre » et « Arrêter » (`.vle-ll`,
  `.vle-lc`) : « Pas de veille » passait sur deux lignes à 320 px sous 130 % (mesuré). Le nom entier reste le nom
  accessible (`aria-label`), comme « 7 jours » pour la pause (A945).
- **Toucher une rangée hors sélection** ouvre toujours la fenêtre de l'élément (`veilleElOpen`) : elle ne change pas.
- **Un repeint de la fenêtre ne vole plus le focus** (`iaFocusCle`, `iaFocusRend` dans `iaSetPaint`) : quand une
  recherche de veille finit, la fenêtre se repeint ; le contrôle qui avait le focus était détruit, et le clavier
  repartait du haut du document. Vu par la passe complète : le lot « Automatique » relance une recherche, qui finissait
  pendant le retour vers « Réglages de veille ». Le premier attribut `data-*` du contrôle est retenu, puis rendu au
  même contrôle, sans défilement (le champ de recherche compris).

**Purgés (règle 14).** `.vl-el` (sa règle, celle de la carte, son survol, son anneau) et la mention dans le commentaire
de la veille ; la fonction locale `etat` de `veilleSetHtml`.

**Témoins.** `audit-doctrine`, section « A1229 » : la porte et son compte, plus de liste dans « Réglages de veille » ;
titre, retour, sections dans l'ordre, Pas de veille repliée ; la recherche garde le focus ; la sélection ouvre la
section repliée, boutons inactifs à vide, la perte des termes dite ; le lot « Pas de veille » puis « Tout cocher » et
« Automatique », chaque choix daté ; le retour remonte sur la porte, et y reste quand la fenêtre se repeint (témoin vu rouge sans le correctif) ; à 320 px sous 130 %, « Suivre » et « Arrêter »
sur une ligne, les noms entiers lus, rien ne déborde. Section A852 réécrite : l'élément se trouve sur la page
« Éléments suivis ». `audit-survol` : écran « Veille et IA › Éléments suivis ».

**Formes écartées (sur maquette).**
- A, un interrupteur par rangée, groupée par bibliothèque : l'interrupteur confond « suivi » et « trouve quelque chose »
  (un élément « À régler » est allumé), mange la moitié de la largeur à 320 px sous 130 %, et écrit sans
  « Enregistrer », contre la règle de la fenêtre d'un élément.
- B seule, des pastilles de filtre sur une liste unique : chaque rangée doit réécrire le type, la bibliothèque et l'état
  — trois lignes par élément à 320 px sous 130 % — et en « Tous », « À régler » ne ressort que par son △.
- C seule, « Tout arrêter » / « Tout suivre » par section : le lot ne vaut que pour une section entière. Dans la forme
  retenue, la sélection le remplace : un seul geste de lot.
- Un « Annuler » dans le toast : l'app n'a pas de toast à action ; le lot inverse se fait par la même barre.
