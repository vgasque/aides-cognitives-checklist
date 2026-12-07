# Journal des modifications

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

## [6.15.2] — 2026-12-07
Chasse aux bugs du 07/12/2026 (A1172, `docs/decisions/lot-v6-15-2.md`). Rien à faire sur le serveur ; aucun changement
du modèle.

- **La corbeille compte ses jours au calendrier.** Un élément supprimé la veille à 23 h se disait, le lendemain matin,
  « supprimé aujourd'hui · effacé dans 30 jours » : les jours se comptaient en tranches de 24 h. Il se dit maintenant
  « supprimé hier · effacé dans 29 jours », comme l'historique des sessions dit « Hier ». Le moment où l'élément est
  effacé ne change pas.
- **Regardé sans défaut trouvé** : les gestes de la corbeille, quatorze écrans à cinq tailles et deux zooms, 7 000
  touchers au hasard dans l'app et 2 000 dans l'éditeur de protocole.
- **Non vérifié** : WebKit (absent du poste).

## [6.15.1] — 2026-12-06
Éditeur de protocole : un bloc vide ouvert ne prend plus la place du bloc qu'on touche (A1171,
`docs/decisions/lot-v6-15-1.md`). Rien à faire sur le serveur ; aucun changement du modèle.

- **Le défaut signalé.** Après Entrée, un paragraphe vide s'ouvre. Toucher alors un autre bloc pour le modifier
  n'ouvrait pas ce bloc : le paragraphe vide venait se placer devant lui. Le bloc touché s'ouvre maintenant, et le
  paragraphe vide disparaît sans rien écrire.
- **Un bloc qu'on vient de vider.** Tant qu'il restait ouvert, les blocs qui le suivent étaient décalés d'un rang :
  toucher l'un d'eux ouvrait le suivant, sa poignée ⠿ agissait sur le suivant, et « ⋯ › Supprimer » sur le bloc vidé
  supprimait le bloc d'après. Les rangs sont justes ; sur un bloc vidé, « Supprimer », « Dupliquer », « Déplacer » et
  « Sélectionner » le referment simplement, et le vide est retiré.
- **Non vérifié** : WebKit (absent du poste).

## [6.15.0] — 2026-12-06
La corbeille : une aide ou un protocole supprimé se reprend pendant 30 jours (A1170, `docs/decisions/lot-v6-15.md`).
**Serveur à rejouer** (`supabase/schema.sql`) — ⚠ reprendre d'abord, dans l'éditeur SQL, ce qui a été supprimé depuis
plus de 30 jours et qu'on veut garder : au premier passage, le serveur vide le contenu de ces lignes. Aucun changement
du modèle.

- **Corbeille (Moi › Données).** Supprimer une aide ou un protocole ne l'efface plus : il reste 30 jours dans la
  corbeille, avec ses images et ses documents. « Restaurer » le rend tel quel ; « Supprimer… » et « Vider la
  corbeille… » l'effacent pour de bon. Elle existe sans compte, et suit d'un appareil à l'autre avec un compte. Seuls
  ceux qui peuvent modifier l'élément la voient ; un appareil temporaire n'en a pas.
- **Ce qui a été supprimé avant cette version**, depuis moins de 30 jours et avec un compte, remonte de lui-même dans
  la corbeille à la première synchronisation.
- **Les mots de la suppression.** La question nomme l'élément (« Supprimer « Intubation (copie) » ? ») et annonce la
  corbeille ; « définitivement » ne se dit plus que pour la corbeille elle-même.
- **« Dupliquer dans Perso » mène à la copie.** On restait sur l'original, que l'on pouvait prendre pour la copie et
  supprimer. La copie s'ouvre maintenant — en lecture, ou dans l'éditeur si l'on dupliquait depuis l'éditeur — et
  l'écran le dit. Pendant une session, on reste sur l'aide en cours.
- **Durée de la corbeille (Administration › Règles › « Quotas et corbeille »).** De 1 à 365 jours, 30 par défaut, pour
  toute l'application. Raccourcir la durée efface ce qui a été supprimé depuis plus longtemps : l'écran le dit avant
  d'enregistrer.
- **Ce que la corbeille ne couvre pas.** Les comptes rendus de session d'une aide supprimée partent avec elle ;
  supprimer une bibliothèque entière reste définitif.
- **Serveur.** `trash_days`, `trash_purge` (le contenu des lignes supprimées est vidé après la durée de la corbeille —
  il restait jusqu'ici sans limite), `att_cite` (un fichier d'un élément de la corbeille n'est pas « sans élément »),
  `set_quotas` (clé `trash`). Sans le schéma rejoué, la corbeille marche à 30 jours ; la durée ne se règle pas.
- Non vérifié : WebKit (absent du poste de ce lot), et le schéma sur un vrai projet Supabase.

## [6.14.2] — 2026-12-06
Administration › Stockage dit ses images et ses vidéos (A1169, `docs/decisions/lot-v6-14-2.md`). **Serveur à
rejouer** (`supabase/schema.sql`) ; aucun changement du modèle.

- **Stockage (A1169).** La ligne « Documents PDF » affichait le poids de tous les fichiers du serveur : les PDF, mais
  aussi les images (depuis la v5.137) et les vidéos (depuis la v5.134). La carte a maintenant quatre lignes — Données
  (aides, sessions), Documents PDF, Images, Vidéos — et une part de barre pour chacune. Le total ne change pas.
- **Serveur.** `get_instance_stats` rend deux chiffres de plus, `images_bytes` et `videos_bytes`. Tant que le schéma
  n'est pas rejoué, « Documents PDF » porte encore le total, et Images et Vidéos affichent 0 o.

## [6.14.1] — 2026-12-05
Un correctif de la v6.14.0 (rectificatif d'A1149, `docs/decisions/lot-v6-14.md`). Rien à faire sur le serveur.

- **Bibliothèques, au téléphone.** Avec une seule bibliothèque, vide, la carte « Rien dans la bibliothèque » avait
  fait disparaître la rangée « Gérer… » : plus aucune porte vers les catégories, « Nouvelle bibliothèque » ni les
  collections. La rangée revient sous la carte.

## [6.14.0] — 2026-12-05
Le second audit design mis en œuvre, chaque écran comparé à sa planche après correction (A1144-A1168,
`docs/decisions/lot-v6-14.md`). Rien à faire sur le serveur ; aucun changement du modèle.

- **Le dock du téléphone (A1153, A1168).** La barre fait 326 px, centrée ; la pastille remplit son onglet et s'arrête
  à 8 px du bord ; les mots restent à égale distance, à 12 px. Rien ne change à 320 px.
- **Accueil et Bibliothèques.** L'accueil vide tient en une carte, « Créer » ou « Voir les 2 exemples » (A1148) ; une
  bibliothèque vide propose de créer ou d'importer (A1149) ; sans historique, l'accueil montre « Par catégorie »
  (A1150). Aux Bibliothèques, une seule porte « Gérer… », qui mène aussi aux collections (A1147). Le filtre s'appelle
  « À traiter » (A1146). Une collection ouverte tient sa tête en une ligne, « Sélectionner » et « Trier » dans son
  menu ⋯ (A1155).
- **En session.** Un titre long passe sur deux lignes au lieu d'être coupé (A1151) ; un minuteur échu garde son nom,
  le compteur voisin cède sa place (A1152) ; la liste s'efface sous le quai (A1167). Une aide ou un protocole ouvert
  n'a plus le bouton du compte dans l'en-tête (A1144) ; les valeurs de la ligne d'information ne se coupent plus
  (A1145).
- **« Tout voir » au téléphone (A1154).** Sous 700 px, une aide à algorithme n'offre plus la vue « Page », réduite à
  26 % : restent Liste et Schéma. La Liste reprend ce que portait la Page : « Chercher dans l'aide », avec un champ
  qui reste en haut, et le retour sur le bloc en cours quand on passe de « Un bloc » à « Tout voir ». Sur tablette et
  au bureau, rien ne change.
- **Compte (A1156).** La fenêtre s'intitule « Se connecter ou créer un compte » ; le choix Temporaire · Permanente
  reste le premier geste, et « Permanente » dit que la même adresse crée le compte.
- **Éditeurs.** La section en cours ne se dit plus qu'une fois, dans la barre ; le bouton s'appelle « Aperçu » dans
  l'éditeur de protocole (A1157). Le grand titre est le nom de l'aide ; un élément neuf ne montre que titre et
  catégorie, le reste sous « Plus de réglages » (A1158). Les étiquettes de champ ont une seule écriture (A1162).
- **Veille.** Sans parution, la page montre son état seul, « Ce qui sort de l'appareil » replié (A1159) ; « Veille
  et IA » range ses rangées en groupes titrés, sans bouton inactif (A1160).
- **Protocole.** La catégorie ne se dit plus dans la barre ; un tableau plus large que l'écran a le bord fondu du côté
  où il défile (A1161).
- **Finitions.** Le sous-menu « Plus » a un retour et un titre (A1163) ; l'anneau de focus de « Mode : … » tient dans
  la feuille (A1164) ; « Où sont mes données » en deux cartes neutres, l'avertissement en ambre (A1165) ; « Gérer les
  catégories » se lit d'abord, les catégories sans élément repliées (A1166).
- Formes refusées par l'auteur, notées pour ne pas être reproposées : la rangée unifiée du catalogue sans pastille de
  bibliothèque, l'e-mail avant le choix Temporaire · Permanente, le Schéma ouvert à taille lisible.
- Non vérifié ici : le moteur de Safari (WebKit n'est pas installé sur la machine de développement) ; la CI le joue.

## [6.13.2] — 2026-12-05
La veille d'un titre à préfixe (A1143, `docs/decisions/lot-v6-13-2.md`). Rien à faire sur le serveur ; aucun
changement du modèle.

- **Un titre comme « POS URGENCES ANGERS - Tachycardie ventriculaire » trouve sa veille (A1143).** Il restait
  « À régler : trop peu d'articles » : l'app cherchait les quatre premiers mots du titre, ceux du préfixe, et PubMed
  n'en connaît aucun article. Quand le titre entier ne trouve rien, ses parties séparées par « - », « : » ou « — »
  sont cherchées à leur tour, la dernière d'abord. Une partie toute en capitales (« SAMU 49 ») n'est jamais cherchée
  seule.
- Les termes tirés d'un titre se recalculent une fois à la prochaine recherche de veille ; les réglages « À la main »
  ne changent pas.
- Non vérifié ici : le moteur de Safari (WebKit n'est pas installé sur la machine de développement) ; la CI le joue.

## [6.13.1] — 2026-12-05
Quatrième chasse aux bugs, juste après la refonte design : sept défauts, chacun reproduit et mesuré avant d'être
corrigé, puis remesuré (A1136-A1142, `docs/decisions/lot-v6-13-1.md`). Trois venaient de la v6.13.0. Rien à faire sur
le serveur ; aucun changement du modèle.

- **Téléphone couché : le menu ⋯ ne passe plus sous le quai (A1138).** Depuis que le quai est sur le côté, le menu
  d'une session s'ouvrait dessous, ses rangées coupées de 100 à 130 px. Il s'ouvre à sa gauche.
- **Téléphone couché, texte à 130 % : le volet des minuteurs se montre en entier (A1139).** « Démarrer » était coupé
  de 13 px.
- **Protocole : « Ajouter › Référence » pose de nouveau le curseur dans la rangée (A1140)**, et la crée si la liste
  est vide. Depuis la v6.13.0 le curseur restait sur la page.
- **Éditeur sur un Safari d'avant la 26.2 : les champs gardent la hauteur de leur texte (A1136).** Au téléphone,
  ouvrir un bloc ou une section écrasait chaque champ à une ligne : 18 px pour 58 px de texte.
- **Recherche : le compte des résultats n'est plus coupé (A1137)** sur un écran étroit ou avec le texte agrandi ; la
  rangée des filtres passe à la ligne.
- **Recherche : une carte sans catégorie s'aligne sur les autres (A1141).**
- **Le retour système ferme d'abord un menu ouvert (A1142).** Avec le menu « Catégorie » ouvert dans l'éditeur, le
  retour quittait l'éditeur en laissant le menu sur l'écran suivant ; y toucher provoquait une erreur.
- Non vérifié ici : le moteur de Safari (WebKit n'est pas installé sur la machine de développement) ; la CI le joue.

## [6.13.0] — 2026-12-05
L'audit design mis en œuvre : chaque proposition comparée à sa planche (A1115-A1135, `docs/decisions/lot-v6-13.md`).
Une seule n'est pas faite, par décision de l'auteur : retirer la rangée des récents de l'accueil. Rien à faire sur le
serveur ; aucun changement du modèle.

- **Téléphone couché : le quai passe sur le côté (A1135).** Sur un petit téléphone tenu couché, les barres du haut et
  du bas prenaient jusqu'aux deux tiers de l'écran avec le texte à 130 %. Le quai devient une colonne à droite, la barre
  d'échelle de « Tout voir » monte dans l'en-tête : il reste environ quatre cinquièmes de la hauteur pour les étapes.
- **En session, ce qu'on consulte une fois tient en une carte (A1134).** Sous le bloc, les cartes repliées (critères,
  diagnostics différentiels, notes locales…) se regroupent en une seule, qui se déplie en rubriques.
- **« Modifier » ouvre l'éditeur sur le bloc qu'on lisait (A1133)**, au lieu du haut de l'aide.
- **Éditeur.** « ＋ Ajouter » ne couvre plus ce qu'on remplit : il est dans l'en-tête au bureau, en barre au bas de
  l'écran au téléphone (A1117). Une ligne de liste s'écrit sur plusieurs lignes au lieu d'être coupée (A1118). Les
  réglages d'une étape sont allégés, « Lier » se replie (A1122). En section, les remarques se réduisent à leur icône
  (A1119).
- **Listes et accueil.** Une rangée ne porte plus qu'un état, le plus utile (A1123). Les tuiles d'accès direct écrivent
  toujours leur ligne dans le même ordre, catégorie puis état, et la bibliothèque seulement si elle est partagée
  (A1128). L'écran de recherche s'intitule « Recherche » (A1132). « Bibliothèque » s'écrit au singulier quand il n'y
  en a qu'une (A1121), et créer une bibliothèque porte le même nom partout (A1124).
- **Session.** Un jalon de minuteur s'écrit en entier dans la colonne d'état (A1115). « Terminer la session ? » tient
  en une phrase (A1129).
- **Suivi et veille.** Dans « À faire », une revalidation est titrée par le nom de l'élément (A1116). La veille n'a plus
  qu'un état vide, qui dit pourquoi (A1131).
- **Moi et Administration.** Le menu ⋯ d'un protocole suit celui d'une aide (A1120). Deux réglages rares passent sous
  « Plus de réglages » (A1130). Administration part du même bord que les autres pages (A1125) ; au téléphone, un choix
  à cinq crans devient une liste à coche (A1126). « Gérer » les collections est plus facile à toucher (A1127). « Où
  sont enregistrées vos données ? » décrit les chemins actuels (A1124).
- Non vérifié ici : le moteur de Safari (WebKit n'est pas installé sur la machine de développement) ; la CI le joue.

## [6.12.9] — 2026-12-04
Troisième chasse aux bugs, par d'autres angles que les deux premières : clavier, lecteur d'écran, données mal formées,
contenus extrêmes, rotation, serveur dégradé, rechargement en session, impression, dates (demandée par l'auteur ; chaque
défaut reproduit et mesuré dans l'app en marche, A1109-A1114). Rien à faire sur le serveur ; aucun changement du modèle.

- **La Page imprimée nomme la catégorie (A1109).** « Tout voir › Page » et sa feuille imprimée écrivaient l'identifiant
  de la catégorie en sur-titre (« AIDE COGNITIVE · C-URGENCES », ou une suite de lettres pour une catégorie créée). Elles
  écrivent son nom.
- **Échap referme « Terminer la session ? » (A1110).** Au clavier, la touche ne faisait rien dans ce dialogue, le seul de
  l'application dans ce cas. Elle vaut maintenant « Poursuivre », comme toucher hors de la carte.
- **Une ligne mal formée ne bloque plus la synchro (A1113).** Une aide dont un champ avait une forme inattendue arrêtait
  la réception de tous les appareils qui la voyaient (« Serveur injoignable », à chaque essai) — dans une bibliothèque
  partagée, celle de tous ses membres. La même forme interrompait un import. L'application la neutralise à l'entrée.
- **« À revérifier » s'allume le bon jour (A1111).** Le signal apparaissait la veille de la date annoncée quand un
  29 février tombait dans le délai. Il suit maintenant le calendrier.
- Une aide d'une seule étape écrit « 0/1 étape » (A1112). Sur un téléphone de 320 px avec le texte à 130 %,
  « Affichage et alarmes » ne s'écrit plus « Affich… » dans Moi (A1114).
- Relevé pour arbitrage, non modifié : sur un petit téléphone couché avec le texte à 130 %, la tête de « Tout voir »
  occupe les deux tiers de l'écran (`docs/decisions/lot-v6-12-9.md`).

## [6.12.8] — 2026-12-04
Sur une tablette tenue debout avec le texte à 130 %, la session retrouve toute sa largeur (A1108, décision de l'auteur
sur planche). Rien à faire sur le serveur ; aucun changement du modèle.

- **La colonne des minuteurs et des compteurs se replie quand la place manque (A1108).** Sur un iPad debout, texte à
  130 %, elle gardait 280 px et ne laissait que 295 px aux étapes — la largeur d'un téléphone. Sous 700 px de place
  réelle, la lecture d'une aide est maintenant celle du téléphone : les étapes prennent toute la largeur (591 px), le
  minuteur prêt et les compteurs sont dans la capsule du haut, le reste à un toucher.
- Rien ne change à 100 et 115 %, en paysage, ni sur un iPad de 1 024 px. Changer la taille du texte ou tourner la
  tablette en pleine session replie ou rend la colonne sans rien perdre.

## [6.12.7] — 2026-12-04
Le dock du téléphone redessiné (demandé par l'auteur, sur capture d'iPhone ; A1102). Rien à faire sur le serveur ; aucun
changement du modèle.

- **Les mots du dock à égale distance.** « Accueil », « Bibliothèques », « Suivi » et « Moi » étaient dans des cases
  égales, si bien que les vides entre les mots variaient avec leur longueur (33, 40 puis 67 px à 402 px de large). Le
  même vide sépare désormais deux mots voisins, et le bord du premier et du dernier (40 · 43 · 43 · 43 · 40 px).
- **La pastille de l'onglet courant épouse son mot**, au lieu de couvrir toute sa case : elle ne vient plus toucher le
  mot voisin. Le glissé du doigt garde la même largeur.
- **Les onglets inactifs en gris, l'onglet courant en gras** : la barre se lit d'un coup d'œil, la pastille reste le
  seul aplat (piste choisie par l'auteur parmi trois aperçus).

## [6.12.6] — 2026-12-04
Deuxième chasse aux bugs, indépendante de la première (demandée par l'auteur ; chaque défaut reproduit et mesuré dans
l'app en marche, A1103-A1107). Rien à faire sur le serveur ; aucun changement du modèle.

- **Le quai de session ne coupe plus le nom d'une complication (A1103).** Sur tablette debout (iPad, 800 à 820 px) et
  au bureau à 1 200 px, avec le texte à 130 %, « Bronchospasme » s'affichait « Bronchospasm » : « Horodater » gardait
  une place taillée pour le grand texte alors que le quai avait réduit ses mots. Les touches se partagent maintenant la
  place au corps réel ; « Tout voir » revient sur une ligne.
- **Éditeurs : le champ « Date de validation » est à la hauteur du champ « Code » (A1104)** — il descendait de 21 à
  53 px quand son étiquette passait à la ligne.
- **Un export fait juste après minuit porte la bonne date (A1105)** — il prenait celle de la veille entre minuit et 1 h
  (2 h l'été).
- **Restaurer un export sur un appareil neuf ne demande plus « Fusionner ou REMPLACER » une bibliothèque vide
  (A1106).** L'import s'écrit directement ; la question reste quand la bibliothèque contient déjà quelque chose.
- **Veille : les deux cartes vides ne sont plus collées (A1107)** — « Rien à lire » et « Pas encore reçues » se
  touchaient.
- Passés au crible sans autre défaut : dix tailles d'écran en clair et en sombre, texte à 100, 115 et 130 % ; chaque
  contrôle de 18 écrans et des menus qu'ils ouvrent ; 50 parcours aléatoires de 40 gestes ; une session complète ;
  la rotation d'une tablette en session ; un export réimporté sur un appareil neuf, identique champ par champ.

## [6.12.4] — 2026-12-04
Chasse aux bugs (demandée par l'auteur ; chaque défaut reproduit et mesuré dans l'app en marche, A1099-A1101). Rien à
faire sur le serveur ; aucun changement du modèle.

- **« Apprendre » : la semaine commence le lundi (A1100).** Les cas de la semaine, leur « ✓ fait cette semaine » et le
  sujet de révision changeaient le samedi à minuit, et trois fois autour du Nouvel An (le 1ᵉʳ janvier formait une
  semaine d'un jour). La semaine suit désormais le calendrier (ISO 8601), changement d'heure compris.
- **Au téléphone, le champ de recherche garde toute sa largeur sous une catégorie (A1101).** Choisie par le titre
  « Afficher ▾ », une catégorie rétrécissait le champ (290 px au lieu de 346, texte coupé) et le glissait entre
  « 1 élément » et « Tout afficher ».
- **Les replis de la Veille répondent au survol (A1099)** — « Essais », « Autres études », « HAS, autres sujets »,
  « SFMU, autres sujets », « Voir la demande » : « Afficher » se souligne, comme tout ce qui se clique.
- Outillage : le banc du survol coupe le réseau et sème ses parutions — la section Veille était rouge une passe sur
  deux en CI, selon ce que PubMed et la HAS renvoyaient.

## [6.12.3] — 2026-12-04
Audit de sécurité (demandé par l'auteur, failles reproduites sur banc local) : deux prises de contrôle durables d'un
compte fermées, l'inscription réparée, la connexion durcie au tableau de bord (A1096-A1098). **Serveur à rejouer**
(`supabase/schema.sql`) ; aucun changement d'`index.html` (l'app ne change jamais d'adresse, de numéro ni de mot de
passe).
- Changement d'identité gelé en base (`forbid_identity_change`, déclencheur sur `auth.users`) : `PUT /auth/v1/user`
  ne peut plus changer l'adresse e-mail ni le numéro d'un compte. Fermait une prise de contrôle permanente — y compris
  depuis un poste partagé, qui porte un vrai jeton du compte — quand « Confirm email » est désactivé.
- Inscription réparée (`forbid_passwords`) : au signup par code, GoTrue pose un mot de passe provisoire aléatoire que
  le garde-fou rejetait, bloquant toute création de compte ; il est désormais vidé à l'inscription, et seule la pose
  d'un mot de passe par une session reste refusée.
- Déploiement (doc opposable + modèle d'e-mail) : code de connexion à 8 chiffres valable 10 minutes (au lieu de 6 et
  1 h), débit de vérification à abaisser, CAPTCHA conseillé ; sur une instance réelle, activer la validation des
  comptes ou fermer l'inscription publique (sinon un compte auto-inscrit atteint la clé IA de l'établissement).
- Vérifié sain, inchangé : isolation RLS (suite `rls-tests.sql` au vert), fonctions Edge, CSP, service worker,
  mini-Markdown, épinglage CI, aucun secret dans l'historique git.
