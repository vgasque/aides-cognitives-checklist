# Journal des modifications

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

## [6.21.8] — 2026-12-09
L'annulation dans l'éditeur, vérifiée après le signalement de l'auteur (« je ne pouvais revenir en arrière qu'une
fois » — A1193, `docs/decisions/lot-v6-21-8.md`). Rien à faire sur le serveur.

- **Annuler une suppression ne retire plus ce qu'on venait de taper.** Dans une aide pas encore nommée, ou quand on
  supprimait un minuteur ou un compteur dans la demi-seconde qui suivait une frappe, ↶ rendait l'objet supprimé mais
  effaçait aussi l'étape écrite juste avant. Un ↶ rend maintenant un seul geste.
- **↶ dit ce qui reste** : « Geste annulé — encore 4 en mémoire. », puis « plus rien à annuler. ». Le bouton redit aussi
  son compte après chaque retour.
- Mesuré : la pile elle-même tenait (huit retours de suite, ordinateur et téléphone). L'étape qui ne revenait jamais
  était celle du défaut corrigé en 6.21.7 : elle n'avait pas été enregistrée, aucun retour ne pouvait la rendre.
- Non vérifié ici : le moteur de Safari (WebKit n'est pas installé sur la machine de développement) ; la CI le joue.

## [6.21.7] — 2026-12-08
Un défaut grave signalé par l'auteur dans l'éditeur d'aide, et deux autres du même type trouvés en le cherchant
(A1192, `docs/decisions/lot-v6-21-7.md`). Rien à faire sur le serveur.

- **Supprimer un compteur ou un minuteur n'efface plus une étape.** Dans un bloc qu'on venait d'ajouter, la première
  étape tapée n'était pas enregistrée : elle ne se voyait qu'à l'écran, et le premier geste qui redessinait l'éditeur
  (supprimer ou ajouter un minuteur ou un compteur, presser Entrée) la faisait disparaître. Elle est maintenant
  enregistrée à la frappe.
- **Un compteur supprimé emporte ses liens, et le dit.** Les étapes qui attendaient ce compteur (« à partir de
  3 chocs ») restaient « pas encore » jusqu'au prochain lancement de l'application, et son jalon restait affiché.
  Elles redeviennent des étapes ordinaires tout de suite ; la notification dit combien d'étapes ne lui sont plus liées
  et si un jalon a été retiré. ↶ rend tout.
- **Supprimer ou déplacer un repère posologique ne change plus le repère des étapes.** Une étape liée à un repère se
  retrouvait liée au repère voisin. Même correction pour les autres listes du haut de l'aide.
- Vérifié sans défaut : supprimer un chronomètre, une complication ou un bloc, et la corbeille.
- Non vérifié ici : le moteur de Safari (WebKit n'est pas installé sur la machine de développement) ; la CI le joue.

## [6.21.6] — 2026-12-08
Un défaut vu par l'auteur sur son iPhone (A1191, `docs/decisions/lot-v6-21-6.md`). Rien à faire sur le serveur.

- **Sur l'accueil du téléphone, la bannière « Nouvelle version disponible » ne dérange plus la page** : le champ de
  recherche descend avec elle, et remonte quand on la ferme. Il restait à sa place d'avant, sous la rangée de
  « Créer » : le titre « Accueil » était coupé et un vide restait au-dessus de « En cours ». Cela se produisait dès
  que l'accueil dépassait la hauteur de l'écran, avec ou sans session en cours.

## [6.21.5] — 2026-12-08
Les sons de la session et la carte du cycle en pause (A1190, `docs/decisions/lot-v6-21-5.md`). Rien à faire sur le serveur.

- **Le son de fin d'un minuteur reprend le signal d'avant** : ses deux notes brèves, puis une note tenue plus haute.
  Le signal d'avant ne change pas. Cela vaut pour tous les minuteurs.
- **Le signal d'avant et la fin sont plus forts**, au même volume que le métronome.
- **Sur iPhone, ces sons ne dépendent plus de l'interrupteur silencieux**, et ils reviennent après un passage par une
  autre application, comme le métronome. Application quittée ou écran verrouillé, ils ne sonnent pas : l'iPhone
  suspend la page.
- **En pause, « arrêté depuis »** se lit à droite du temps restant, plus collé au bouton « Relancer ».

## [6.21.4] — 2026-12-08
Le métronome, d'après trois retours de l'auteur (A1189, `docs/decisions/lot-v6-21-4.md`). Rien à faire sur le serveur.

- **Le métronome est plus fort** : un son plus net, à un volume plus de trois fois supérieur. Le volume de l'appareil
  reste le maître.
- **Il repart après un passage par une autre application** : au premier toucher qui suit le retour, le son est
  rétabli. Il ne repartait plus, même relancé.
- **Sur iPhone, il ne dépend plus de l'interrupteur silencieux** tant qu'il bat.
- **Page masquée**, il bat sans trou là où le système laisse le son. Sur iPhone, une application quittée ou un écran
  verrouillé peuvent encore le couper : c'est le système qui décide.

## [6.21.3] — 2026-12-08
Un défaut vu par l'auteur sur son iPhone (A1188, `docs/decisions/lot-v6-21-3.md`). Rien à faire sur le serveur.

- **« RACS » ne paraît plus avant « Démarrer »**, ni en pause : il n'est dessiné que pendant que le cycle tourne. Il
  s'affichait sous le bouton, collé à droite. Une fois le cycle lancé, rien ne change.

## [6.21.2] — 2026-12-07
Un défaut vu sur la v6.21.1 (A1187, `docs/decisions/lot-v6-21-2.md`). Rien à faire sur le serveur.

- **« Revenir à l'aide »**, en bas de la Conduite, arrive sur le bloc qu'il nomme. Après « RACS », il fallait encore
  toucher « Revenir au bloc ».

## [6.21.1] — 2026-12-07
Trois retours de l'auteur (A1184 à A1186, `docs/decisions/lot-v6-21-1.md`). Rien à faire sur le serveur.

- **« RACS » mène à un bloc de l'aide, plus à une complication** : celui que désigne déjà le choix « RACS » de la
  réévaluation. Il se choisit dans la feuille du minuteur du cycle (« « RACS » mène au bloc »). « Nouvel arrêt » mène au
  bloc que vous choisissez, à défaut à celui d'où l'on venait. Un lien posé en v6.21.0 vers une complication reste
  valable : il vise le même bloc.
- **Un geste sans seconde ligne** (avant le premier toucher, sans règle de passage) : son nom est centré sur son
  chiffre. La carte garde la même hauteur.
- **Le prompt pour créer une aide avec une IA** réserve l'écran de Conduite à l'urgence vitale absolue : pas de
  compteur ni de cycle pour une simple réévaluation.

## [6.21.0] — 2026-12-07
L'arrêt du cycle fait le lien avec l'aide (A1183, `docs/decisions/lot-v6-21.md`). Rien à faire sur le serveur.

- **« RACS » peut ouvrir une complication de l'aide** (par exemple les soins après RACS) : son bloc devient le bloc en
  cours et la rangée du bas de la Conduite le dit. La Conduite reste ouverte, l'écran ne saute pas.
- **« Nouvel arrêt » ramène au bloc où l'on était**, avec ses coches.
- Le lien se choisit dans la feuille du minuteur du cycle (« « RACS » ouvre la complication »). Sans choix, rien ne
  change. L'aide d'exemple n'a pas encore ce lien.

## [6.20.2] — 2026-12-07
La carte du cycle allégée, d'après un essai accepté par l'auteur (A1182, `docs/decisions/lot-v6-20-2.md`). Rien n'est
retiré de la Conduite. Rien à faire sur le serveur.

- **Le métronome est dans la rangée du bas**, à droite de « ‹ Revenir à l'aide », comme dans la maquette.
- **« RACS » s'écrit seul**, en contour neutre. Il se maintient toujours 0,8 s ; « maintenir » ne s'affiche qu'un
  instant, à la place du mot, après un toucher trop bref.
- **« Pause »** est un rond de 44 px à droite du temps. Le bouton plein n'a plus de seconde ligne « puis cycle n », et
  la barre du cycle est plus fine.

## [6.20.1] — 2026-12-07
Deux retours de l'auteur sur la v6.20.0 (A1181, `docs/decisions/lot-v6-20-1.md`). Rien à faire sur le serveur.

- **« RACS » se maintient** : un appui de 0,8 s, avec une jauge, pour ne pas arrêter le cycle par erreur. Le bouton le
  dit (« maintenir »). « Nouvel arrêt » reste un simple toucher.
- **La ligne d'un geste a une seule taille** (13,5 px), l'heure à l'encre et la règle en gris, comme la maquette, et
  elle est plus courte : « il y a 00:10 · 1 fois sur 2 ».

## [6.20.0] — 2026-12-07
La carte du cycle resserrée, « Revenir à l'aide », RACS puis nouvel arrêt (A1180, `docs/decisions/lot-v6-20.md`), après
le retour de l'auteur sur la v6.19.0. Rien à faire sur le serveur ; deux champs facultatifs de plus sur un minuteur
bouclé (`halt`, `resume`), ignorés par une version antérieure.

- **La carte du cycle prend deux fois moins de hauteur** pour la même information : « Cycle 1 · Analyse du rythme
  dans » sur une ligne, le métronome à côté du temps. Les gestes et les dernières actions remontent d'autant.
- **La rangée du bas dit ce qu'elle fait** : « ‹ Revenir à l'aide · 3 étapes restantes », puis le nom du bloc.
- **« RACS », puis « Nouvel arrêt ».** À côté du bouton bleu, « RACS » note l'heure et arrête le cycle (le signal et le
  métronome se taisent) ; la carte dit « RACS depuis 02:14 ». Le bouton devient « Nouvel arrêt · reprendre la RCP » :
  il note l'heure, le cycle repart de zéro et compte un cycle de plus. Autant de fois qu'il faut ; les comptes de
  chocs et d'adrénaline ne bougent pas, et chaque bascule est datée dans le compte-rendu.
- **Les deux mots sont les vôtres** : dans l'éditeur, sur le minuteur qui se relance, « Ce qui arrête le cycle » et
  « Ce qui le reprend ».
- **« Pause » reste**, en petit bouton rond au bout de la ligne « Cycle n » : elle arrête le cycle sans rien noter,
  et l'aide reste à portée par « Revenir à l'aide ».
- **La ligne d'un geste est plus courte** : « il y a 00:10 · 1 passage sur 2 », sur une ligne.
- **« Retirer »** un « RACS » noté par erreur défait l'arrêt.
- **Pas encore fait** : mener d'office à un bloc « Après RACS » (l'aide d'exemple n'en a pas) ; ces boutons hors du
  téléphone (colonne du bureau) ; « Régler les gestes » ; la disposition tablette et bureau ; les étapes refaites.
- **Non vérifié** : WebKit (absent du poste), un vrai téléphone, une session partagée à deux appareils.

## [6.19.0] — 2026-12-07
La carte du cycle dit ce qui vient, prévient avant la fin, et bat la cadence (A1179, `docs/decisions/lot-v6-19.md`),
après le retour de l'auteur sur la v6.18.0. Rien à faire sur le serveur ; deux champs facultatifs de plus sur un
minuteur (`pre`, `metro`), ignorés par une version antérieure.

- **Fond gris, cartes blanches**, comme sur la maquette.
- **« Analyse du rythme dans 01:46 ».** La carte du cycle dit en une phrase ce qui vient et dans combien de temps : le
  mot est le début du texte d'échéance écrit sur le minuteur, avant son tiret. Sans texte : « Fin du cycle dans ».
- **Le bouton dit ce qu'on confirme et la suite** : « ✓ Analyse du rythme », dessous « puis cycle 2 ».
- **Un signal avant la fin.** Deux notes brèves, 10 secondes avant la fin du cycle dans l'ACR d'exemple, pour préparer
  le relais. Le délai (5 à 30 s) se règle par minuteur dans l'éditeur : « Signal avant la fin ». Le son coupé le coupe.
- **Un métronome.** « Métronome 110 » dans la carte du cycle : éteint au départ, un toucher l'allume, un autre
  l'éteint ; il se tait quand le cycle est en pause. La cadence (60 à 160) se règle dans l'éditeur, sur le minuteur
  bouclé.
- **« Pause » et le métronome** sur une rangée sous le bouton ; l'une sous l'autre sur un écran très étroit.
- **« rappel : 1 passage sur 2 »** sous un geste qui revient un passage sur N.
- **Écarts gardés avec la maquette** : le temps affiché en grand est celui qui RESTE (un seul temps dans la carte) ; le
  métronome est dans la carte du cycle, la barre du bas reste celle de l'aide ; « Retirer » n'est pas rouge.
- **Pas encore fait** (maquette) : « Régler les gestes », la disposition tablette et bureau, les étapes refaites.
- **Non vérifié** : WebKit (absent du poste), le son réel sur un téléphone.

## [6.18.0] — 2026-12-07
Au téléphone, la Conduite prend l'écran, au dessin de la maquette (A1178, `docs/decisions/lot-v6-18.md`), après le
retour de l'auteur sur la v6.17.0. Rien à faire sur le serveur ; aucun changement du modèle.

- **Un écran, plus un volet.** Quand l'aide compte un geste, toucher la capsule ouvre la Conduite sur tout l'écran :
  « ‹ Aide » pour revenir, le nom de l'aide, la durée. La capsule n'est plus redite au-dessus, et les trois dernières
  actions se voient sans défiler.
- **Le cycle en très grand.** Le temps du cycle passe à 60 px, « Cycle n » dit le cycle en cours, « Cycle suivant » est
  le bouton plein de l'écran, « Pause » une pastille à côté du temps.
- **Des cartes blanches** pour le cycle, chaque geste et les dernières actions, comme sur la maquette.
- **On ne perd pas l'aide.** La barre du bas reste (Fin, Tout voir, la complication, Horodater), et une rangée
  au-dessus dit le bloc en cours et ce qui reste à cocher : la toucher y ramène.
- **Ce qui garde le volet d'avant** : une aide sans compteur, l'exercice guidé, le téléphone couché.
- **Pas encore fait** (maquette) : le métronome (prévu dans la carte du cycle), « Régler les gestes », la disposition
  tablette et bureau, les étapes refaites.
- **Non vérifié** : WebKit (absent du poste), un vrai téléphone.

## [6.17.0] — 2026-12-07
La conduite, première version, au téléphone (A1176-A1177, `docs/decisions/lot-v6-17.md`), d'après la maquette validée
par l'auteur. Rien à faire sur le serveur ; aucun changement du modèle.

- **Le volet de la capsule se nomme « Conduite »**, dans cet ordre : le cycle, les gestes, les dernières actions, les
  autres minuteurs.
- **Le cycle.** Un minuteur bouclé est une carte pleine largeur ; dès qu'il tourne, « Cycle suivant » le fait repartir
  maintenant et compte un cycle de plus.
- **Un geste par rangée.** Chaque compteur montre son compte, « C'est le moment » ou « Pas encore », « dernière fois il
  y a 03:50 », et un seul bouton (« ＋ 1 mg »). Quand le bloc en cours porte l'étape qui compte ce geste, le bouton la
  coche : une seule trace. « − » et « Remettre à zéro » quittent ce volet (ils restent dans la colonne du bureau).
- **« Dernières actions ».** Les trois plus récentes, chacune avec « Retirer » : le compte revient, la case se décoche,
  le minuteur lié repart du geste qui reste. Rien n'est effacé : le repère est barré dans le journal, où on peut le
  rétablir. Le × du journal rend maintenant lui aussi le compte.
- **L'ACR d'exemple** : la dose d'adrénaline cochée compte « Adrénaline (mg) », qui relance « prochaine dose ». **Une
  aide que vous avez déjà n'est pas modifiée.**
- **La consigne donnée à une IA** connaît l'écran : un geste répété et compté s'écrit avec un compteur (`counts`,
  `timerId`), son unité entre parenthèses (« Adrénaline (mg) » donne « ＋ 1 mg »), un seul minuteur bouclé pour le cycle.
  L'Anaphylaxie d'exemple était déjà écrite ainsi : son bouton dit « Pas encore » puis « Délai écoulé », d'après le
  minuteur de réévaluation.
- **Pas encore fait** (maquette) : la disposition tablette et bureau, les étapes refaites, « Régler les gestes ».
- **Non vérifié** : WebKit (absent du poste).

## [6.16.0] — 2026-12-07
Une étape revient « un passage sur N » et ne retient plus « Continuer » (A1173-A1175, `docs/decisions/lot-v6-16.md`),
après un arrêt cardiaque réel. Rien à faire sur le serveur ; le modèle gagne un champ (`every`), aucun n'est retiré.

- **Le défaut signalé.** Dans l'ACR, l'adrénaline revenait à l'échéance d'un minuteur de 4 min relancé par sa coche,
  donc décalé du cycle de 2 min : elle devenait due au milieu d'un cycle, « Continuer » disparaissait sous le doigt,
  et rien ne disait si le passage suivant était le sien.
- **« Puis revient : un passage sur… »** (éditeur, réglages de l'étape, de 2 à 9). Le compte part de la dernière coche
  et réunit les étapes dont la coche lance le même minuteur ou compte sur le même compteur : l'adrénaline du bloc
  choquable et celle du bloc non choquable sont comptées ensemble.
- **Elle ne bloque jamais.** Hors de son tour, l'étape est estompée, « Pas encore » écrit au-dessus, et se coche
  d'un toucher. À son tour elle revient pleine, « C'est le moment » en bleu. Dessous, « dernière fois il y a 02:55 »,
  lu sur le minuteur que sa coche lance. Dans les deux cas « Continuer » ne l'attend pas ; non faite, elle
  reste due au passage suivant.
- **Sur « Analyse du rythme »**, une ligne « Adrénaline au prochain passage », seulement quand c'est le prochain.
- **L'ACR d'exemple** passe à un passage sur deux. **Une aide que vous avez déjà n'est pas modifiée** : ouvrez l'étape
  dans l'éditeur, « Puis revient », « Un passage sur… ». La consigne donnée à une IA connaît le nouveau réglage.
- **Inchangé** : « à l'échéance » (il retient toujours à l'échéance), « une seule fois », « au besoin ».
- **Non vérifié** : WebKit (absent du poste).
