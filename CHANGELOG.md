# Journal des modifications

## [6.29.0] — 2026-12-13
Les réglages des minuteurs, des chronomètres et des compteurs revus comme ceux d'une étape (A1227,
`docs/decisions/lot-v6-29.md`). Rien à faire sur le serveur, aucun changement du modèle : les aides existantes
s'ouvrent telles quelles.

- **Une feuille plus courte, qui se lit** : en tête, ce que la Conduite montrera en session ; puis une rangée par
  réglage, qui dit sa valeur et s'ouvre sur place, une à la fois. Le cycle RCP passe de 1 417 à 701 px de haut, le
  compteur « Adrénaline » de 887 à 673.
- **Le titre dit ce que c'est** : « Minuteur · repart seul », « Minuteur · sonne une fois », « Chronomètre »,
  « Compteur · un geste ».
- **Des mots plus clairs** : « Quand il sonne, l'alarme dit », « Ce qui le lance », « Bouton de la Conduite »,
  « Ce geste revient », « Étapes qui le comptent », « Chaque ＋ relance le minuteur ». À la sonnerie, deux cartes au
  choix : « Il repart seul » (un cycle après l'autre) ou « Il attend » (jusqu'à ce qu'on le relance).
- **Le rare se pose d'un toucher** : « ＋ Signal avant la fin », « ＋ Métronome », « ＋ Bouton d'arrêt du cycle »,
  « ＋ Nom court » ; ce qui est posé se retire dans sa rangée. Durées et cadences en pastilles (1 à 5 min, 100 à
  120 / min), « Autre… » pour le reste.
- **Un chronomètre devient un minuteur** par « Le faire sonner ».
- **Non vérifié** : un iPhone réel ; la CI joue WebKit.

## [6.28.3] — 2026-12-13
Trois correctifs et un champ (A1223-A1226, `docs/decisions/lot-v6-28-3.md`). Rien à faire sur le serveur, aucun changement du modèle.

- **Toucher la case suivante du fil n'ouvre plus « Tout voir » par erreur** : au téléphone, depuis la 6.28.2, la case
  suivante arrivait à 10 px de la porte « Tout voir » ; un pouce un peu à droite ouvrait « Tout voir » sur sa dernière
  vue (souvent la Page). La porte est désormais à 18 px, derrière un filet.
- **Clavier ouvert, une feuille du bas reste lisible** : en modifiant un compteur, toucher le nom ouvrait le clavier et
  la feuille remontait hors de l'écran, sans défilement possible. Les feuilles du bas (compteur, minuteur, étape,
  « Créer », « Affichage », import) se bornent maintenant à la hauteur visible : la tête reste, le contenu défile.
- **Le compteur de la capsule dit son nom seul** : « CEE », plus « CEE (choc) » ; la précision entre parenthèses reste
  dans le bouton de la Conduite (« ＋ 1 choc »).
- **Un champ « Unité » pour un compteur** : à côté du nom, dans sa feuille ; une phrase dit le bouton tel qu'il sera
  (« ＋ 1 mg »). Plus besoin d'écrire la parenthèse à la main ; les aides existantes s'ouvrent telles quelles.
- **Non vérifié** : un iPhone réel ; la CI joue WebKit.

## [6.28.2] — 2026-12-12
Audit du jour (A1221-A1222, `docs/decisions/lot-v6-28-2.md`). Rien à faire sur le serveur, aucun changement du modèle.

- **Le métronome n'a plus de ligne à lui seul** : au téléphone, il est au bout de la rangée du fil, en haut de la
  Conduite ; la bande collée au-dessus du quai, qui masquait 76 px, est partie (à 320 px et 130 %, la carte du cycle
  tient en entier). Sur tablette, il est dans la tête de la Conduite, dans la colonne comme en plein écran.
- **Le fil montre toujours « ici »** : quand il déborde (320 px et 130 %, long parcours), il se pose sur le bloc en cours
  et ce qui suit, le passé fondu à gauche ; un fil qu'on a fait défiler à la main n'est pas repris.
- **La Frise sans arrêt** n'a plus d'axe vide au-dessus des heures.
- **Non vérifié** : un iPhone réel ; la CI joue WebKit.

## [6.28.1] — 2026-12-12
Finition des gestes livrés aujourd'hui (A1220, `docs/decisions/lot-v6-28-1.md`). Rien à faire sur le serveur, aucun
changement du modèle.

- **Moins d'attente** : de la Conduite à « Tout voir », la page n'est plus rendue deux fois (198 → 140 ms sur un
  téléphone d'entrée de gamme simulé) ; « Tout voir » depuis le bloc passe de 187 à 156 ms. La mesure des mots du quai
  ne se rejoue plus trois fois par geste.
- **Tout répond sous le doigt** : les touches du quai, la capsule, les pastilles du fil et la rangée du fil dans la
  Conduite marquent l'appui avant que la vue change.
- **Le pincer dit quand il va basculer** : passé la moitié du geste, la vue s'estompe d'un cran ; lâcher bascule,
  revenir en deçà annule.
- **Non vérifié** : un iPhone réel ; la CI joue WebKit.

## [6.28.0] — 2026-12-12
La Conduite entre dans le même mouvement que le bloc et « Tout voir » ; le pincer ; la ligne « Parcours » de la Frise
(A1216-A1219, `docs/decisions/lot-v6-28.md`). Rien à faire sur le serveur. Le modèle des sessions **gagne un champ**
(`parc`, l'heure d'entrée dans chaque bloc) : rien à convertir, une session d'avant n'a simplement pas de ligne
« Parcours ».

- **Le fil dans la Conduite du téléphone** : sous la tête « ‹ Aide · nom · durée », un toucher mène droit à « Tout
  voir », sans repasser par le bloc ; la capsule y rouvre la Conduite.
- **La rangée « ‹ Revenir à l'aide · Bloc n » est retirée** : la touche du quai passe au vert dans la Conduite, dit
  « Bloc n » et y ramène — comme « ‹ Aide » et « Côte à côte ». Le métronome reste seul en bas, à droite.
- **Le mode étendu de la tablette** ne se rouvre plus tout seul après un aller-retour par « Tout voir ».
- **Les mouvements de la maquette** : la Conduite naît de la capsule ; de la Conduite vers « Tout voir » ou le bloc,
  un fondu de 200 ms. Mouvement réduit : un fondu court.
- **Le pincer**, en session : rapprocher deux doigts sur le bloc ouvre « Tout voir », les écarter sur la Liste revient
  au bloc. La vue suit les doigts et ne bascule qu'au-delà de la moitié du geste. La Page et le Schéma gardent leur
  zoom. En session, deux doigts n'agrandissent plus la page : la taille du texte reste dans Moi › Affichage.
- **La ligne « Parcours » de la Frise** (plein écran de la tablette) : un segment par passage, numéro du bloc, ⚡ en
  ambre pour une complication, ICI en bleu. Chaque passage est daté sur l'appareil, enregistré avec la session (le
  registre RGPD le dit), jamais transmis dans un partage ; aucune durée ni écart calculé.
- **Non vérifié** : WebKit et un iPhone réel (le pincer surtout) ; la CI joue WebKit.

## [6.27.2] — 2026-12-12
Retours sur la v6.27.0 (A1213-A1215, `docs/decisions/lot-v6-27-2.md`). Rien à faire sur le serveur ; aucun
changement du modèle.

- **Le fil s'intègre sur tablette** : au-dessus de 700 px, il devient une bande à la largeur de la carte en cours,
  avec le fond et le filet d'une carte, et « x/y étapes » sur la même ligne, juste avant le document. Le téléphone
  ne change pas.
- **Les animations de la maquette** : bloc ⇄ « Tout voir » est un zoom (« Tout voir » arrive de 110 %, le bloc de
  88 %, 240 ms, depuis le bloc en cours) au lieu d'un glissement de 16 px ; l'aperçu glisse de 40 px (une suite par
  la droite, un passage fait par la gauche) et le bloc en cours revient du côté opposé. Mouvement réduit : un fondu.
- **La Page revient au téléphone** dans « Tout voir » (Liste · Page · Schéma) ; la Liste reste la vue d'ouverture
  sous 700 px, et un choix « Page » est retenu (amende A1154).
- **Non vérifié** : WebKit (absent du poste) ; la CI le joue.

## [6.27.1] — 2026-12-12
La Conduite sur une tablette debout, et « Démarrer » / « Relancer » à leur taille (A1211-A1212,
`docs/decisions/lot-v6-27-1.md`). Rien à faire sur le serveur ; aucun changement du modèle.

- **En Frise, « Analyse du rythme » ne couvre plus le temps** : sous 1 200 px de large, les deux boutons du cycle
  passent sur une rangée sous le temps, « RACS » au bout.
- **Les heures de la frise ne se chevauchent plus** : l'écart entre deux heures se mesure sur la largeur réelle de
  la frise ; le choc le plus récent garde toujours la sienne, et l'axe espace ses graduations de la même façon.
- **En Cartes**, sous 900 px, le temps du cycle passe à 96 px : la pause ne mord plus sur le dernier chiffre.
- **« Démarrer » / « Relancer » ne répondent plus que sur eux-mêmes** : dans la colonne de la Conduite, le bouton
  répondait sur toute la hauteur de la colonne ; au téléphone, toucher le temps lançait le cycle. Les tuiles des
  autres minuteurs se lancent toujours d'un toucher n'importe où sur elles.
- **Non vérifié** : WebKit (absent du poste) ; la CI le joue.

## [6.27.0] — 2026-12-12
Du bloc à « Tout voir », et retour — premier des quatre lots décidés sur maquettes (A1206-A1210,
`docs/decisions/lot-v6-27.md`). Rien à faire sur le serveur ; aucun changement du modèle.

- **Le fil, sous la capsule** (téléphone et tablette) : le parcours sur une ligne — les blocs faits (✓), « ICI » en
  bleu, puis les suites possibles (« 3 ou 4 », « ↺2 » pour un bloc déjà parcouru, « Reprendre n » dans une
  complication). Une boucle se resserre en « ↻ 2→3 ×2 », le passé lointain en points ; un bloc pas terminé n'est
  jamais resserré. Il prend la place de la ligne « Historique », dont il déplie la même carte. Au bureau, la colonne
  de gauche montre déjà le parcours : pas de fil en « Un bloc ».
- **L'aperçu d'un bloc** : toucher une pastille montre le bloc sans y aller — « APERÇU », bord tireté, aucune case.
  « Revenir au bloc n » ramène au bloc en cours ; « Aller à ce bloc » pour un bloc jamais atteint. Toute avancée du
  parcours, Échap et le retour système le ferment. La carte en cours reste en place : la Conduite coche toujours.
- **La touche du quai dit « Bloc n »** (« ↩ Bloc 3 ») dans « Tout voir » et pendant un aperçu, en vert quand on est
  loin de son bloc ; elle disait « Un bloc ».
- **Dans « Tout voir », un toucher montre** : une cellule de la Page ou un nœud du Schéma ouvre l'aperçu ; il ne fait
  plus avancer le parcours. La Liste ne change pas.
- **« ■ Essai »** remplace « ■ Aperçu » quand on essaie une aide depuis l'éditeur.
- **Non vérifié** : WebKit (absent du poste) ; la CI le joue.

## [6.26.1] — 2026-12-12
Correctif de la Conduite en « Plein écran » (A1205, `docs/decisions/lot-v6-26-1.md`). Rien à faire sur le serveur ;
aucun changement du modèle.

- **La Frise ne fige plus la page** : une fois « Frise » choisie, « Cartes », « Lecture seule » et « Côte à côte » ne
  répondaient plus (un halo invisible, emprunté par erreur aux boutons de zoom, couvrait la tête). Ils répondent.
- **Les gestes se notent en Frise** : le « ＋ » de chaque geste au bout de sa ligne, à la même place qu'en Cartes ;
  masqué en « Lecture seule ».
- **Non vérifié** : WebKit (absent du poste) ; la CI le joue.

## [6.26.0] — 2026-12-12
Une seule Conduite (A1204, `docs/decisions/lot-v6-26.md`) : le mode Moniteur et la Conduite fusionnent, au choix de
l'auteur. Rien à faire sur le serveur ; aucun changement du modèle.

- **Au téléphone, la Conduite au dessin v4** : les gestes en cartes (une par rangée à 320 px et 130 %), chacune avec
  son compte et une seule ligne d'état, « Pas encore » ou « C'est le moment » et « il y a mm:ss ». Le **Journal**
  (ex-« Dernières actions ») donne l'heure et le T+ de chaque repère ; la tête dit « Nouvel arrêt à … ».
- **La capsule, mini-Conduite** : le cycle, puis le geste dont l'échéance réglée par l'auteur est la plus proche
  (« Adrénaline dans 01:06 »). L'échéance n'est que la règle de l'aide appliquée à l'horloge (« un passage sur N »,
  « après un délai ») : aucune suggestion.
- **Sur tablette et au bureau**, une aide qui compte un geste a la Conduite compacte dans la colonne, et **« Plein
  écran »** : Cartes (deux colonnes) ou **Frise** (l'axe de la session, une ligne pour le cycle et par geste,
  l'arrêt et la reprise en bandes, les autres minuteurs en barres), et un cadenas **« Lecture seule »** pour l'écran
  posé à distance. Le retour système ou « Côte à côte » le referme.
- **Plusieurs minuteurs** : le cycle est le premier minuteur bouclé ; le minuteur qu'un geste relance vit dans la
  carte du geste et ne revient dans la liste que s'il est échu ou en pause ; les autres par échéance.
- **Le mode Moniteur est retiré**, avec sa rangée du menu ⋯ (trois rangées en session) : la Conduite en plein écran
  le remplace.
- **Non vérifié** : WebKit (absent du poste) ; la CI le joue. Reste à purger au lot suivant : la carte de compteur
  du rail (`counterCard`, `.cncard`), qui n'est plus affichée.

## [6.25.0] — 2026-12-12
« Compter et relancer » se voit dans la feuille de l'étape, d'après le retour de l'auteur (A1203,
`docs/decisions/lot-v6-25.md`). Rien à faire sur le serveur ; aucun changement du modèle.

- **Une coche qui compte dit le minuteur que son compteur relance**, aussi quand ce minuteur est le délai du rythme
  (« compte ＋1 Adrénaline et relance « Délai Adrénaline » ») ; la liste l'écrit sur l'option
  (« ＋1 Adrénaline et relance ⏱ … »).
- **Qui choisit le minuteur est orienté** : si un compteur le relance déjà, « Pour qu'elle compte aussi » et un bouton
  « Compter et relancer » ; sinon, où faire relancer ce minuteur par un compteur. Qui choisit un compteur qui ne relance
  rien apprend où régler « Le ＋ relance », avec le bouton « Compteur ».
- **Non vérifié** : WebKit (absent du poste) ; la CI le joue.

## [6.24.3] — 2026-12-11
Chasse aux bugs du 11/12/2026 (A1202, `docs/decisions/lot-v6-24-3.md`) : deux défauts d'affichage à 130 %, reproduits
et mesurés avant correction. Rien à faire sur le serveur ; aucun changement du modèle.

- **« Terminé » reste dans l'écran** : la feuille d'une complication au nom long (« Bronchospasme réfractaire ») le
  poussait à 332 px dans un écran de 320 à 130 % ; le titre se coupe désormais à la syllabe.
- **En session, « Critique · Double contrôle » ne couvre plus le libellé de l'étape** : à 130 %, de 320 à 390 px, la
  tête coupait « CRI-TIQUE » et descendait sur le texte ; elle monte maintenant d'une ligne, mot entier, dans la place
  réservée au-dessus. À 100 %, rien ne bouge.
- **Témoin durable** : section « v6.24.3 · A1202 » d'`audit-doctrine`, rouge sur la v6.24.2.
- **Non vérifié** : WebKit (absent du poste) ; la CI le joue.

## [6.24.2] — 2026-12-11
La feuille « Réglages de l'étape » revue sur ses captures, d'après le retour de l'auteur (A1201,
`docs/decisions/lot-v6-24-2.md`). Rien à faire sur le serveur ; aucun changement du modèle.

- **L'importance choisie se voit par une teinte et un ✓**, plus par un anneau bleu qui se lisait comme un second
  contour emboîté dans la rangée ouverte.
- **À 320 px et 130 %** : l'image d'importance réduite à son rond et son glyphe, le mot et son sens à côté ; la frise
  des passages en pastilles rondes au lieu de gélules étroites.
- **Coupures** : « puis » détaché du compteur au-dessus ; guillemets, deux-points et tiret d'une dose insécables.
- **« Supprimer l'étape »** sans le rectangle gris de son ombre rognée ; le groupe des rangées sur la matière de carte.
- **Non vérifié** : WebKit (absent du poste) ; la CI le joue.


## [6.24.1] — 2026-12-11
La feuille « Réglages de l'étape » comparée aux maquettes retenues, puis éprouvée geste par geste (A1200,
`docs/decisions/lot-v6-24-1.md`). Rien à faire sur le serveur ; aucun changement du modèle.

- **Aux maquettes** : la rangée d'importance dit son sens (« critique : l'oublier peut tuer ») ; « Ne pas oublier »
  et « à deux » se lisent sur deux lignes comme les autres rangées ; les pastilles « ＋ » ont un seul trait tireté ;
  « Régler comme… » prend la teinte bleue d'un geste proposé.
- **Hors boucle, « On la propose » ne se ferme plus sous le doigt** quand on revient à « à chaque passage » : la
  rangée reste ouverte, le focus aussi, et elle dit « une fois : ce bloc ne se répète pas ».
- **À 320 px et 130 %, les trois images d'importance tiennent dans la carte** : l'une sous l'autre, sans mot coupé.
- **L'anneau du clavier sur la première rangée se voit en entier** (il était rogné, seul un trait bleu restait).
- **Non vérifié** : WebKit (absent du poste) ; la CI le joue.


## [6.24.0] — 2026-12-11
La feuille « Réglages de l'étape » est redessinée après un audit de sa clarté et six tours de maquettes : piste Q,
retenue par l'auteur (A1199, `docs/decisions/lot-v6-24.md`). Rien à faire sur le serveur ; aucun champ du modèle ne
change.

- **En tête, l'étape telle qu'elle paraîtra en session** : son nom, sa réponse attendue, et « △ Vigilance » ou
  « ⚠ Critique » s'il y a lieu. Elle change avec les réglages.
- **Une rangée par réglage, qui se lit comme une phrase** : « Cette étape est normale », « La cocher compte ＋1
  Adrénaline », « On la propose quand « Chocs délivrés » atteint 3, puis un passage sur 2 », « Elle rappelle la dose
  … ». Toucher une rangée l'ouvre sur place, une seule à la fois. Ce qui est réglé est en bleu.
- **« On la propose » en choix tout faits** : « D'abord » (dès le 1ᵉʳ passage, à partir d'un compte), puis « puis »
  (à chaque passage, un passage sur 2 à 9, à l'échéance, une seule fois, au besoin). Une frise montre les passages 1
  à 8 où l'étape revient. Pour une étape qui compte un geste, le rythme reste réglé sur le compteur, et une rangée y
  mène.
- **L'importance se choisit sur trois petites images** de l'étape, avec ce qu'elle veut dire : « rien de
  particulier », « on peut se tromper », « l'oublier peut tuer ».
- **Ce qui est rare attend en pastilles « ＋ »** : une dose à rappeler, à vérifier à deux, dans « Ne pas oublier »,
  faire une revue. Posé, il devient une rangée qui se retire.
- **« Régler comme « Adrénaline » du bloc … »** quand une étape du même nom existe ailleurs, réglée autrement : un
  toucher recopie ses réglages ; ↶ annule.
- **Moins d'ambre** : un minuteur cyclique lancé par la coche (le cycle RCP) n'est plus signalé en ambre ; relancé
  par un geste, il garde son avertissement.
- **Plus court** : 508 px pour l'Adrénaline de l'ACR d'exemple, contre 1 056.
- **Non vérifié** : WebKit (absent du poste) ; la CI le joue.

## [6.23.1] — 2026-12-10
Retour de l'auteur sur la v6.23.0 : « Terminé » sur le compteur ouvert depuis « Revient » fermait toutes les
fenêtres. Le même défaut a été cherché dans toute l'app (A1198, `docs/decisions/lot-v6-23-1.md`). Rien à faire sur le
serveur ; aucun changement du modèle.

- **Une fenêtre ouverte depuis une autre y revient.** Depuis la feuille d'une étape, « Revient » ouvre le compteur ;
  « Terminé », ✕ ou Échap ramènent à l'étape. Même chose dans l'autre sens, du compteur vers l'étape (« compté
  par »). Le retour ne remonte que d'une fenêtre.
- **Deux autres cas du même type corrigés.** « Écrire une remarque dans son suivi », à la fin d'une séance
  d'« Apprendre », s'ouvre au-dessus de la séance au lieu de la remettre à zéro. « Gérer les catégories », ouvert
  depuis la feuille « Affichage », y revient.
- **Ce qui ne change pas** : quatre fenêtres mènent à un autre lieu et ne sont pas des sous-fenêtres. Ce sont la page
  Veille depuis « Veille et IA », « Se connecter » depuis « Où sont mes données », « Rejoindre une session » et
  « Revoir l'accueil ».
- **La feuille d'une étape suit les maquettes de la piste A** sur trois points :
  - la rangée « Revient » dit « pour les 2 étapes qui le comptent » ;
  - le titre « Quand la proposer » ne porte plus « · le bloc se répète » ;
  - une phrase sous la liste « Revient » rappelle les choix possibles.
- **Non vérifié** : WebKit (absent du poste) ; la CI le joue.

## [6.23.0] — 2026-12-10
Le moment d'une étape se règle sous un seul titre, après la question de l'auteur (« C'est quoi la différence entre
"Puis revient" et "revient après 4 min" ? ») : piste A retenue sur maquette (A1197, `docs/decisions/lot-v6-23.md`).
Rien à faire sur le serveur ; aucun champ du modèle ne change.

- **« Quand la proposer »** : sur la feuille d'une étape, deux lignes, **Commence** puis **Revient**, après « Ce que
  fait la coche ». Commence est une liste pour toutes les étapes. La grille de quatre cases « Puis revient » disparaît.
- **Une étape qui compte un geste suit le rythme de son compteur.** Revient y est une rangée qui le dit (« Après
  4 min », « Un passage sur 2 ») et mène au compteur : il n'y a plus deux réglages qui peuvent se contredire. Régler le
  compteur « après un délai » fait revenir ces étapes à l'échéance de son minuteur (avant, elles perdaient leur
  rythme). « Quand on veut » leur rend le rythme qu'elles avaient (« une fois », « à la demande »).
- **Les autres étapes** gardent une liste : à chaque passage, à l'échéance d'un minuteur lié, une seule fois, à la
  demande. Si l'étape compte un geste sans rythme, la liste peut régler le compteur sans quitter la feuille.
- **Une aide d'avant n'est pas modifiée en douce.** Si une étape dit autre chose que son compteur, la feuille l'écrit
  et propose « Suivre le compteur ». En session, rien ne change tant qu'on n'a pas touché ce bouton.
- **Non vérifié** : WebKit (absent du poste) ; la CI le joue.

## [6.22.2] — 2026-12-09
Chasse aux bugs du 09/12/2026 (A1196, `docs/decisions/lot-v6-22-2.md`). Rien à faire sur le serveur ; aucun changement
du modèle.

- **Rétablir un geste relance son minuteur.** Dans la Conduite, « Retirer » un geste (par exemple « Adrénaline IM »)
  remet à l'arrêt le minuteur qu'il avait relancé. Le rétablir depuis le journal rendait le compte, mais le minuteur
  restait arrêté : « Pas encore », puis « Délai écoulé », ne s'affichaient plus jusqu'au geste suivant. Le minuteur
  repart maintenant de l'heure du geste rétabli.
- **À 320 px et 130 %, les interrupteurs « Son » et « Écran toujours allumé » restent dans l'écran.** En bas de la
  Conduite, le second sortait de l'écran et toute la Conduite pouvait glisser de côté. Les mots passent à la ligne
  dans chaque bouton, et les deux restent côte à côte. Rien ne change quand ils tiennent sur une ligne.
- **Regardé sans défaut trouvé** : 2 000 touchers au hasard dans la Conduite des deux aides d'exemple, avec contrôle
  à chaque toucher que chaque compte égale ses gestes vivants ; la Conduite à 320, 390 et 768 px, 100 et 130 %, dans
  les deux thèmes.
- **Non vérifié** : WebKit (absent du poste) ; la CI le joue.

## [6.22.1] — 2026-12-09
L'espace vide au-dessus du quai dans la Conduite, vu par l'auteur sur son iPhone (A1195,
`docs/decisions/lot-v6-22-1.md`). Rien à faire sur le serveur.

- **Conduite, application installée sur iPhone** : la rangée du bas (« Revenir à l'aide », métronome) est à 16 px du
  quai, au lieu de 50. La marge basse de l'iPhone (34 px) était comptée deux fois : une fois dans la hauteur mesurée
  du quai, une fois de plus dans la place que la Conduite lui réserve. La liste au-dessus gagne ces 34 px (le minuteur
  « Délai Adrénaline » était coupé d'autant).
- Rien ne change en navigateur, ni sur Android : la marge basse y vaut 0, ce qui a caché le défaut depuis la v6.18.
- Vérifié à 390 px avec une marge simulée de 34 px, sous Chromium. Non vérifié ici : le moteur de Safari (WebKit n'est
  pas installé sur la machine de développement) ; la CI le joue.

## [6.22.0] — 2026-12-09
Le rythme d'un geste se règle à un seul endroit, après le signalement de l'auteur (« un peu compliqué… une interface
simplifiée et unifiée pour limiter les mini options » — piste A validée sur maquette, A1194,
`docs/decisions/lot-v6-22.md`). Rien à faire sur le serveur.

- **« Ce geste revient »** : la feuille d'un compteur propose trois réponses, **Quand on
  veut**, **Un passage sur N**, **Après un délai** (minutes, secondes, ce que dit l'alarme). Avant, il fallait régler
  « Un passage sur N » sur l'étape, ou lier un minuteur par « Le ＋ relance » sur le compteur, sans rien qui dise que
  les deux répondaient à la même question.
- **« En session, la Conduite dira »** : sous le choix, la rangée du geste telle qu'elle paraîtra, avec ses mots
  (« Pas encore », « C'est le moment », « Délai écoulé »).
- **« Plus de réglages »** replie « Nom court », « Pas », « Départ » et « Le ＋ relance » (qui reste pour relancer un
  minuteur en cycle).
- **La feuille d'une étape qui compte un geste** ne règle plus le rythme : elle dit « Revient un passage sur 2 · réglé
  sur le compteur « … » » et y mène. Une étape qui ne compte aucun geste garde « Puis revient » comme avant.
- **Rien ne change dans les aides existantes ni en session** : aucun champ n'est ajouté, retiré ni converti. Une aide
  qui portait les deux réglages (l'ACR d'exemple) se lit « Un passage sur N », comme la session le faisait déjà.
- Écarts avec la maquette : « Délai écoulé » est bleu comme dans la vraie Conduite ; le minuteur d'un délai reste
  visible dans la liste des minuteurs (« Délai ‹nom› »).
- Non vérifié ici : le moteur de Safari (WebKit n'est pas installé sur la machine de développement) ; la CI le joue.
