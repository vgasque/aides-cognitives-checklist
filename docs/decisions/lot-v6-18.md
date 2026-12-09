# Lot v6.18 — la Conduite en plein écran, au dessin de la maquette

Retour de l'auteur sur la v6.17.0 : « on est loin de la maquette » ; puis, sur l'emplacement : « pas une mauvaise idée
de l'avoir mis à cet endroit mais on perd les contrôles ; et on s'éloigne de la fenêtre initiale ». Le temps du cycle en
très grand a été accepté par l'auteur (« Oui ») quitte à sortir de l'échelle typographique.

## A1178 — au téléphone, la Conduite prend l'écran ; le quai reste

**Le défaut.** La v6.17 logeait la Conduite dans le volet de la capsule : coupée à 80 % de la hauteur (une seule
dernière action visible), sur la matière grise du chrome, sous une capsule qui redisait le cycle et les chocs, avec le
temps du cycle à 24 px. Mise côte à côte avec la maquette, ce n'était pas le même écran.

**La décision.** La porte ne change pas (la capsule, `#cbTimers`). Dès que l'aide compte un geste (`cdOn` : un compteur
au moins, hors colonne d'état, hors exercice guidé, hors téléphone couché), le volet s'ouvre en PLEIN ÉCRAN
(`.rt-dock.cd`, `body.cd-on`) :

- **La tête d'un écran** (`.cd-top`) : « ‹ Aide » (`#rtClose`, `.cd-back`) qui ramène au bloc, le nom de l'aide
  (jusqu'au « — »), la durée de la session (`#cdDur`, repeinte au tick par `paintCnAgo`). La capsule est couverte : rien
  n'est dit deux fois.
- **Des cartes de travail** sur le fond de page (`--sys` et `--sys-2` reposés sur `--amb` et `--work` dans ce seul
  écran) : ce sont des commandes qu'on touche, plus un étage du chrome.
- **Le cycle** : le nom à gauche, « Cycle n » à droite (n = le cycle en cours, `cycles + 1`), le temps à **60 px**, la
  barre en bleu d'action, « Cycle suivant » en bouton PLEIN sur toute la largeur, « Pause » en pastille à droite du
  temps (sous le bouton quand la mise en page fait 360 px au plus, palier `zw360`). À l'arrêt, « Lancer » prend la place
  du bouton plein.
- **Les gestes** : une carte chacun, sans l'intertitre « Compteurs », le bouton au contour bleu de 2 px.
- **Les dernières actions** : en une carte, « Retirer » en bouton bordé.
- **Le bloc en cours** (`#cdBloc`, `cdSync`) : une rangée collée au-dessus du quai, « Bloc 3 · Choquable (FV / TVsp) »
  et « n étapes restantes » ; la toucher ramène au bloc.
- **Le quai reste** (`body.cd-on #sessionDock{z-index:22}`) : Fin, Tout voir, la complication, Horodater.

**Un seul bouton plein.** « Continuer » n'est pas à l'écran quand la Conduite l'occupe : « Cycle suivant » plein ne
fait pas un second bouton plein (la masse tonale de la v6.17 répondait à un volet posé AU-DESSUS du bloc).

**L'exemption typographique.** 60 px est hors de l'échelle A6 (sommet : 24 px). Exemption NOMMÉE dans `check-type`
(`.tmcard.tm-big .tm-val`, 60), décision de l'auteur sur maquette : ce temps se lit à deux mètres, mains prises. Aucun
autre sélecteur ne peut s'en servir (vérifié capable d'échouer : 58 px → rouge).

**Ce qui est amendé.** A1176 (le volet « Conduite » : sa forme au téléphone, la masse tonale de « Cycle suivant ») ;
la règle du volet « la capsule reste en vue, rien ne la recouvre » (V2, doctrine-css C62) ne vaut plus pour cet écran,
qui n'est plus un étage de la capsule ; A701 (« le volet s'arrête après ses instruments » : `dockFold` ne plie pas un
plein écran). Le volet accroché à la capsule reste la forme d'une aide SANS compteur, de l'exercice guidé et du
téléphone couché (quai latéral, A1139).

**§ 2.** Rien n'est calculé ni déduit de plus : la durée de la session et le nom du bloc étaient déjà affichés.

**Écarts avec la maquette qui restent, dits** : pas de métronome (il n'existe pas ; place prévue dans la carte du
cycle, à côté de « Pause » — version à part, cadence réglée par l'auteur de l'aide) ; la barre du bas est le quai de
l'application, pas « Fin · Aide · Métronome » ; « Retirer » n'est pas rouge (règle 8 : rien de permanent n'est rouge) ;
le compte d'un geste reste à 24 px (la maquette : 30) ; « analyse dans m:ss » n'est pas redit (le temps affiché EST le
temps restant) ; « rappel : 1 cycle sur 2 » et « Régler les gestes » ne sont pas faits ; « Cycle suivant » garde son
mot (« Analyse faite » viendra de l'auteur de l'aide).

**Formes écartées.** Le volet agrandi sous la capsule (il gardait le doublon de la capsule et la coupe) ; le métronome
dans la barre du bas (elle reste le quai).

**Témoins.** `audit-doctrine`, section « v6.17 · A1176-A1177 » : tête d'écran, plein écran du haut au bas, capsule
couverte, quai touchable, un seul bouton plein, temps à 60 px dans sa carte, rangée du bloc qui ramène, tenue à 320 px
et 130 %. Les cinq sections qui mesurent le volet accroché à la capsule le gardent par `voletCapsule(page)`
(`harness.mjs`).

**Non vérifié** : WebKit (absent du poste) ; un vrai téléphone.
