# Journal des modifications

## [6.37.0] — 2026-12-13
Audit d'usage de l'éditeur de protocole, demandé par l'auteur, et ses onze constats mis en œuvre ; le glisser-déposer
refait, à la souris, au clavier et au doigt, pour les blocs, les images et l'éditeur d'aide (A1243-A1250,
`docs/decisions/lot-v6-37.md`). Rien à faire sur le serveur ; aucun changement du modèle.

- **Glisser-déposer, nouveau** : pendant un déplacement, la page ne s'allonge plus. Les zones « Poser ici » entre chaque
  bloc ont disparu ; une ligne bleue montre où l'objet ira et le dit en mots, le bandeau aussi.
  - Souris : glisser la poignée ou l'image, lâcher pose ; lâcher ailleurs ou Échap annule. Objet pris par le menu
    « Déplacer » : la ligne suit le pointeur, un clic pose.
  - Clavier : objet pris, ↑ ↓ mènent la ligne, Entrée pose.
  - Doigt : appui long sur un bloc fermé, une image ou une poignée ; il se soulève, on glisse, relâcher pose. Relâché
    sans bouger, il reste pris : toucher la destination, puis « Poser ici ». « ⋯ › Déplacer » mène au même état.
  - Protocole : blocs, sélection de blocs, images et vidéos (entre les blocs, dans un élément de liste, dans une case).
  - Aide : étapes, lignes des listes, minuteurs et compteurs, blocs. Glisser une étape la range dans le bloc ouvert sans
    déplier les autres ; un toucher sur sa poignée garde le mode à tous les blocs.
- **Au doigt, « ✓ » et « ⋯ » du bloc ouvert répondent** (constat confirmé sur iPhone) ; « ⋯ » ne passe plus sous le fondu
  de la barre. ⌘Z juste après un geste l'annule.
- **Au clavier** : ↑ ↓ passent d'un bloc à l'autre, ⌥↑ ⌥↓ déplacent le bloc, ⌘⇧D le duplique, Entrée referme un bloc neuf
  resté vide ; bloc fermé, Suppr le supprime ; ⌘A et ⌘X sur les blocs.
- **Le focus revient** après ↶ et ↷ (le bloc se rouvre, curseur à l'endroit du geste) et après un changement de mode.
- **Tableau** : quitter la fenêtre avec une grille modifiée demande d'abord (« Abandonner » ou « Revenir au tableau »).
- **Bloc ouvert** : le refermer rend la page où elle était (13 px de dérive par cycle) ; à la souris, le champ a la
  hauteur de son texte.
- **Markdown au téléphone** : la tête sur une rangée, le champ passe de 320 à 506 px sur un écran de 844.
- **Détails** : ⌘K retire un lien resté sans adresse, la relecture le signale ; l'accusé « Bloc supprimé » ne reste plus
  sur la fenêtre « Tableau » ; « ⌘Z » n'est plus cité au téléphone ; dans l'éditeur d'aide, la pastille « undefined »
  d'une étape « un passage sur N » dit « 1 passage sur N ».
- **Renverse** la règle de la v4.75 (« le glisser amorce le mode ») et la forme écartée d'A808 ; les raisons d'alors et
  leurs réponses sont dans la décision A1246.
- **Non vérifié** : WebKit (absent du poste) ; le ressenti de l'appui long sur un iPhone réel (durée, défilement au
  bord), à régler à l'usage.
- Témoins : section `audit-doctrine` « A1243-A1250 » (19 contrôles, vérifiée rouge sur la 6.36.0) ; témoins A561, A839, A793
  et `audit-k5` mis à jour.

## [6.36.0] — 2026-12-13
Signalé par l'auteur : une image dans une liste ne se déplaçait pas par glisser-déposer (« et dans un tableau ? ») ;
à côté de sa largeur, dans le Markdown, la pastille disait un pourcentage faux (A1242, `docs/decisions/lot-v6-36.md`).
Rien à faire sur le serveur ; aucun changement du modèle.

- **Avant** : tirer l'image d'un élément de liste ne faisait rien. La vignette d'une case n'allait que dans un autre
  tableau. Dans le Markdown, la pastille au bout de `![…](img:…){width=60%}` affichait « 100 % » (l'ancienne taille).
- **Liste** : l'image (ou la vidéo) d'un élément se tire. Le « Déplacement » la nomme, et on la pose sous un autre
  élément de la même liste ou d'une autre, entre les blocs (« Poser ici ») ou dans une case. Elle quitte sa place,
  lignes vides comprises ; sa largeur la suit, sauf dans une case. Un ↶ annule.
- **Tableau** : la vignette d'une case va aussi dans une autre case du même tableau, et dans un élément de liste.
- **Markdown** : la pastille ne montre plus que la vignette ; la largeur est celle écrite dans le texte.
- Au doigt, rien ne change (glisser est un geste de la souris).
- Témoins : quatre assertions de `tests.html`, section `audit-doctrine` « A1242 » (4 ✗ sur la 6.35.0).

## [6.35.0] — 2026-12-13
Demandé par l'auteur : qu'une puce puisse continuer à la ligne (« → … » sous « hyperproduction cytosolique… »), et
qu'une ligne d'un bloc juste en dessous rejoigne la liste du dessus sans détour (A1241, `docs/decisions/lot-v6-35.md`).
Rien à faire sur le serveur ; aucun changement du modèle — le texte écrit est du Markdown ordinaire.

- **Avant** : une ligne indentée sous une puce coupait la liste en trois (liste, paragraphe, liste) et la
  numérotation repartait à 1 ; Maj+Entrée dans une puce créait une puce neuve.
- **Lecture** : une ligne de texte indentée juste sous un élément lui appartient et s'affiche à la ligne, dans la même
  puce ; la liste reste une seule liste. Les protocoles importés de Notion qui portaient ces lignes se lisent
  désormais comme dans Notion.
- **Éditeur** : dans une puce, Maj+Entrée et « ↵ À la ligne » (la barre le montre maintenant aussi dans une liste)
  vont à la ligne dans le même élément ; ⇥ au début d'un paragraphe juste sous une liste le rattache à la dernière
  puce ; Effacer au début de ce paragraphe fait rejoindre la puce par sa première ligne, et ses lignes suivantes
  la continuent. ↶ annule chaque geste.
- Limite connue : une suite écrite après une sous-liste s'affiche avant celle-ci.
- Témoins : six assertions de `tests.html`, section `audit-doctrine` « A1241 » (vérifiée rouge sur la 6.34.0).

## [6.34.0] — 2026-12-13
Demandé par l'auteur : glisser une image de la carte « Images du texte » directement dans le texte, sans qu'elle soit
ajoutée une seconde fois (A1240, `docs/decisions/lot-v6-34.md`). Rien à faire sur le serveur ; aucun changement du
modèle.

- **Avant** : tirer une vignette de « Images du texte » ne faisait rien (le dépôt de fichiers la refuse, pour ne pas
  la recopier en double) ; seule sa feuille, « Insérer au curseur », la posait.
- **Maintenant** : au-dessus du texte, la ligne bleue du dépôt suit le pointeur et dit l'endroit (« Ici · après … »,
  un élément de liste, une case) ; lâchée, la vignette y écrit un passage de la MÊME image. Aucune image neuve, aucun
  fichier recopié ; ↶ annule. Une image déjà dans le texte gagne un passage (« ×2 » sur la vignette) ; pour déplacer
  un passage, on tire l'image dans le document.
- La notice de la carte le dit à la souris ; au doigt, rien ne change (« Insérer au curseur »).
- Témoin `audit-doctrine` « A1240 », vérifié rouge sur la 6.33.0.

## [6.33.0] — 2026-12-13
Signalé à l'usage : dans l'éditeur de protocole, le glisser-déposer d'une image ne marchait plus après avoir supprimé
ou remis une image, et une image refusait d'aller dans une liste (A1238-A1239, `docs/decisions/lot-v6-33.md`). Rien à
faire sur le serveur ; aucun changement du modèle.

- **La cause du dépôt refusé** : tirer une image ou une poignée ⠿ dans la page ouvre le « Déplacement », qui redessine
  le document ; le signal « glisser terminé » partait alors vers l'élément disparu et l'application ne l'entendait
  plus. Elle croyait un glisser toujours en cours et refusait, en silence, tout fichier déposé ensuite, jusqu'au
  rechargement. Supprimer une image ou en remettre une du même nom ne jouait pas (vérifié à part).
- **Corrigé** : la fin d'un glisser est écoutée sur l'élément tiré lui-même, un glisser annulé n'est jamais retenu,
  et un nouveau clic efface ce qui resterait.
- **Une image se pose dans une liste** : pendant le « Déplacement » d'une image (glissée, ou ⠿ › Déplacer), chaque
  élément d'une liste est une destination, comme une case de tableau : il s'entoure au survol, le bandeau le nomme,
  un lâcher ou un toucher y pose l'image, sous son texte. Un seul ↶ rend tout.
- **Non vérifié** : WebKit (Safari, iPhone) absent du poste ; la CI le joue. À essayer sur Safari.

## [6.32.1] — 2026-12-13
Signalé à l'usage : en lisant un protocole, la page remontait parfois tout en haut d'elle-même, sur iPhone et sur Safari
du Mac (A1237, `docs/decisions/lot-v6-32-1.md`). Rien à faire sur le serveur ; aucun changement du modèle.

- **La cause** : chaque fois que l'application redessinait l'écran, elle traitait la lecture d'un protocole comme une
  arrivée et remontait en haut. Ce qui redessine pendant qu'on lit : une synchro qui ramène une modification (de
  n'importe quel élément, faite sur un autre appareil ou par un collègue ; elle part aussi au retour sur l'app), une
  image reçue en fond qui ne peut pas se poser à sa place (relancé jusqu'à une fois par minute), une fenêtre du Mac
  redimensionnée au-delà de 1000, 1200 ou 1440 px.
- **Corrigé** : quand c'est le même protocole qui est redessiné, la ligne lue reste exactement à la même hauteur.
  Ouvrir un protocole, ou passer à un autre, arrive toujours en haut.
- **Relevé, non corrigé ici** : les éditeurs (aide et protocole) remontent aussi en haut quand une synchro applique un
  changement pendant qu'on écrit ; la réponse est différente (le champ actif est aussi redessiné), à décider à part.
- **Non vérifié** : WebKit (absent du poste) ; la CI le joue.

## [6.32.0] — 2026-12-13
Le bouton d'avant « Continuer » revient, à la demande de l'auteur (A1236, `docs/decisions/lot-v6-32.md`). Planches
puis planche interactive validées avant le code (piste D, « bouton juste sous les étapes »). Rien à faire sur le
serveur ; aucun changement du modèle.

- **Un bouton gris tant qu'il reste des étapes** : à la place de « Continuer », même taille, « 4 étapes restantes »
  puis « Voir la suivante ↓ ». Il devient « Continuer — … → » à la dernière coche, au même endroit.
- **Il montre la suite** : un toucher amène à l'écran la première étape non cochée du bloc et l'entoure un instant.
  Il ne coche rien et n'avance pas.
- **Le bouton suit les étapes** : il passe juste sous la dernière étape, avant « Repères de ce bloc ».
- **Non vérifié** : WebKit (absent du poste) ; la CI le joue.

## [6.31.0] — 2026-12-13
Retours de l'auteur sur la Conduite et la feuille d'un compteur (A1233-A1235, `docs/decisions/lot-v6-31.md`). Planches
avant / après validées avant le code. Rien à faire sur le serveur ; un champ de session ajouté (`timers[id].deb`),
rien de retiré.

- **Le métronome sur Safari du Mac** (le point battait sans son) : la session audio « lecture » est déclarée avant de
  créer le son, plus après ; un son qui reste muet cinq battements, ou dont l'horloge s'arrête, est refait au toucher
  suivant ; le bouton du métronome le refait aussitôt. Non vérifié sur un Mac : à essayer.
- **La Frise montre ce qui s'est passé** : chaque cycle a désormais son heure de début, enregistrée avec la session ;
  les cycles passés sont dessinés en gris avant le cycle en cours. Un arrêt « RACS » garde sa bande hachurée.
- **La ligne « Parcours » quitte la Frise** (le temps passé sur chaque bloc). Les heures de passage restent
  enregistrées.
- **La feuille d'un compteur dit son minuteur** : « Ce geste revient » écrit « et chaque ＋ relance « Adrénaline —
  prochaine dose » (4 min) » ; « Quand on veut » ne dit plus « le bouton compte, c'est tout » quand ce n'est pas vrai.
- **Supprimer un minuteur dit ce que ça change** : « « Adrénaline » ne relance plus de minuteur », ou « « Chocs »
  revient désormais quand on veut ».
- **Non vérifié** : WebKit (absent du poste) ; la CI le joue.

## [6.30.2] — 2026-12-13
Audit de réactivité, mesuré avant et après (A1232, `docs/decisions/lot-v6-30-2.md`). Rien à faire sur le serveur ;
aucun changement du modèle.

- **Démarrer une session est plus rapide** : une règle de style des fenêtres (`:has()` sur le parent) faisait
  recalculer le style de toute la page à chaque mise à jour de la capsule et du quai. Réécrite à l'identique par la
  fratrie. Mesuré sur un processeur ralenti 4 × (médianes de plusieurs séries) : démarrer 406-440 → 303-316 ms, cocher
  une étape 38 → 27-30 ms ; en session au repos, le style coûte deux fois moins. « Tout voir » : non concluant.
- **La ligne d'information d'une aide passe à la ligne** : elle ne coupait jamais et sortait de l'écran — « à
  relire » jusqu'à 390 px, et « exemple », qui se touche, sur tous les téléphones. Le « · » finit la ligne coupée,
  la suivante commence au mot, au bord du titre.
- **Non corrigé, à décider** : `index.html` pèse 1,23 Mo compressé à chaque mise à jour, dont la moitié de
  commentaires ; les retirer demande une étape de construction que la doctrine refuse.
- **Non vérifié** : WebKit (absent du poste) ; la CI le joue.

## [6.30.1] — 2026-12-13
Le minuteur qu'on arme entre toujours en fondu dans la capsule (A1231, `docs/decisions/lot-v6-30-1.md`). Rien à faire
sur le serveur ; aucun changement du modèle.

- **Le fondu d'entrée survit à une réécriture de la capsule** : quand deux peintures se suivaient avant la première
  image, le segment du minuteur armé apparaissait sans son entrée de 140 ms. Le drapeau d'entrée tombe désormais quand
  l'animation démarre, plus quand la classe est posée ; en mouvement réduit, rien ne change.
- **Témoin** : la section « le minuteur armé rejoint la capsule » d'`audit-doctrine` joue cette course à chaque passe
  (rouge sur la v6.30.0, vert ici). Elle avait rougi une fois en CI sur la v6.28.3.

## [6.30.0] — 2026-12-13
La liste des éléments suivis par la veille : une page, rangée par état, avec un réglage en lot (A1229,
`docs/decisions/lot-v6-30.md`). Forme « C + sélection » choisie sur maquettes. Rien à faire sur le serveur ; aucun
changement du modèle.

- **« Éléments suivis » a sa page** : dans « Réglages de veille », la longue liste en bas de page devient une rangée
  « Éléments suivis · n suivis sur N · △ n à régler › ». « n éléments à régler », dans la Veille, y mène directement.
- **Rangée par état** : △ À régler en tête, puis Automatique, À la main, et Pas de veille, repliée. La rangée ne
  redit plus l'état : elle donne les termes, la cause d'un « À régler », la bibliothèque, et « n à lire ». Plus de
  coupe à 300 éléments.
- **Chercher un élément** : un champ filtre par titre et par terme, sans perdre le curseur.
- **Modifier en lot** : « Sélectionner », cocher (ou « Tout cocher » une section), puis « Automatique » ou « Pas de
  veille ». Chaque élément est écrit et daté comme depuis sa fenêtre, une seule recherche est relancée. La barre dit
  avant le geste quand un élément réglé à la main perdra ses termes. À 320 px sous 130 %, les boutons disent
  « Suivre » et « Arrêter ».
- Toucher une rangée ouvre toujours la fenêtre de l'élément, inchangée.
- **« Veille et IA » ne perd plus le focus** quand une recherche finit et repeint la fenêtre.
- **Non vérifié** : WebKit (absent du poste) ; la CI le joue.

## [6.29.2] — 2026-12-13
Le RACS a sa place dans l'aide d'exemple de l'arrêt cardiaque (A1230, `docs/decisions/lot-v6-29-2.md`). Rien à faire
sur le serveur, aucun changement du modèle. Les exemples déjà ajoutés sur un appareil ne changent pas.

- **« RACS — pouls repris »**, troisième réponse de l'analyse du rythme, mène au bloc « RACS — soins
  post-réanimation » ; le bouton « RACS » du cycle RCP (maintenu) y mène aussi. L'aide compte 16 étapes.
- **La Page dit comment on arrive à un bloc** que seul le bouton d'arrêt d'un minuteur atteint : « SUR RACS · Cycle
  RCP » au lieu d'« Autre entrée ».
- **Trois réponses ou plus s'affichent une par ligne** en session (la troisième ne reste plus seule, les mots ne se
  coupent plus en syllabes au téléphone).
- Dans la colonne, la ligne de réponses repliée ne rogne plus la cible d'un renvoi quand elle passe sur deux lignes.
- **L'exercice guidé** : quand la question ne tient pas au-dessus de la carte, la carte se resserre (titre et boutons).
- **Non vérifié** : un iPhone réel ; la CI joue WebKit.

## [6.29.1] — 2026-12-13
Les deux aides d'exemple à jour des dernières nouveautés (A1228, `docs/decisions/lot-v6-29-1.md`). Rien à faire sur le
serveur, aucun changement du modèle. Les exemples déjà ajoutés sur un appareil ne changent pas : seuls ceux qu'on
ajoute à partir de cette version en profitent.

- **Les compteurs disent leur unité** : « ＋ 1 dose » pour l'adrénaline IM de l'anaphylaxie, « ＋ 1 choc » pour les
  chocs de l'arrêt cardiaque (l'adrénaline IV disait déjà « ＋ 1 mg »).
- **Un seuil se lit sans l'unité** : « Chocs délivrés ≥ 3 ».
- Déjà à jour et vérifié : signal 10 s avant la fin et métronome du cycle RCP, adrénaline un passage sur deux,
  réévaluation de l'anaphylaxie après 5 min.
- **Non vérifié** : un iPhone réel ; la CI joue WebKit.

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
