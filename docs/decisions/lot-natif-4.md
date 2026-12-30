# Lot natif 4 — l'éditeur d'aide (A2001)

## A2001 — L'éditeur d'aide de l'app native : sommaire, sections, séance d'édition

**Ce qui est décidé.**

1. **Le noyau d'édition est comparé à la PWA.** Les verbes d'`Edition.swift` (lignes retirées, déplacées et réordonnées
   par identité, critères en groupes, lignes collées, étape nue, liens retirés) sont rejoués contre `listDel`, `listMove`,
   `listReorder`, `entrySpan`, `entryMoveSpan`, `entryDegrouper`, `entryVers`, `entryGroupes`, `entryRegleTxt`,
   `stepLignes`, `stepPlate` et `edLiensOk` par `natif/outils/vecteurs-edition.mjs` (`EditionTests`). Tous égaux au
   premier passage.
2. **La séance d'édition** (`EditeurAide`, `AidesBibliotheque`) suit `edTouch`, `edCommit` et `versPoser` :
   le brouillon est une copie ; ce qui est écrit est sa forme normalisée (`publiable`, `edSnapshot`), à la pause de
   frappe (420 ms) ou tout de suite pour un geste de structure ; sans titre rien n'entre et l'état le dit
   (« △ Sans titre : rien n'est enregistré ») ; l'état d'avant la séance est gardé une fois comme version précédente,
   cinq versions par aide (`BACKUP_MAX`), avec leur origine en mots (`versOrigine`) ; ↶ rend un geste à la fois, la
   frappe d'un même champ ne fait qu'un point de reprise tant qu'elle ne s'arrête pas plus de 1,5 s (A1193). Une aide
   supprimée depuis l'éditeur n'est plus jamais réécrite par une frappe en attente (`abandonner`).
3. **Un sommaire, puis une page par section, sur tous les appareils.** Le dessin du téléphone de la PWA (A997) : le
   titre de l'aide sur place, l'état de l'enregistrement, une rangée par section qui dit sa section en mots
   (`edSomResume`) — Identité, Quand l'utiliser, Ne pas oublier, Parcours, À tout moment, Minuteurs et compteurs,
   Repères, références, contexte. La page longue du bureau de la PWA n'est pas reprise : sur iPad et Mac, une pile de
   pages reste plus claire qu'une page de plusieurs écrans, et c'est le geste d'iOS (amende A1535 pour l'éditeur seul).
4. **Les gestes d'iOS pour les listes.** Glisser pour réordonner, balayer pour supprimer, maintenir pour « Déplacer
   vers » un groupe de critères ou « Commencer ici » ; ↶ défait chacun. Entrée en fin de ligne ouvre la ligne suivante,
   au milieu coupe la ligne, une liste collée devient une ligne par élément (`stepLignes`). **La coupe est différée**
   (essais iPhone et iPad : « Posie », « Posne voie », « Posvoie ») : changer de champ pendant une frappe rapide perd
   des lettres que rien ne permet de deviner. Le champ garde son retour à la ligne le temps de la frappe ; la coupe et
   le focus se font d'un coup à la première pause (0,3 s), à la perte du focus, ou avant tout autre geste,
   l'enregistrement, ↶ ↷ et la sortie (`EditeurAide.lignesEnAttente`, `couperEnAttente`, `couperTout`). Étapes,
   critères et listes du chapeau. L'heuristique d'avant (`coupes`, `versees`, `recale`) reste comme filet.
5. **Une étape** : le registre à gauche en glyphe et en mot (« ⚠ », « △ », règle 8), le texte sur place, ses marques en
   mots dessous (réponse attendue, ★, ×2, la coche qui lance ou compte, son retour), ses réglages dans la feuille de
   l'étape (A1199) : importance, « Quand la proposer » (`sstPuisTxt` : à chaque passage, une seule fois, au besoin, à
   l'échéance d'un minuteur, un passage sur N ; « Commence » quand un compteur atteint n), la coche (`sstCocheTxt`),
   repère lié, revue, note. Les feuilles du minuteur et du compteur suivent A1227 (durée, cycle, action à l'échéance,
   signal d'avant, métronome, arrêt « RACS » et reprise avec leurs blocs ; pas, départ, minuteur relancé, nom court).
6. **Une décision** : la question, les réponses (libellé et bloc où elles mènent), « ＋ Nouveau bloc « réponse » »
   (A1274) crée un bloc détaché (`ajouterBlocDetache`). Une complication neuve crée aussi son bloc détaché, hors parcours.
7. **Les portes.** « Modifier » en tête du menu ⋯ d'une aide (grisé pendant une session de cette aide : la session
   garde sa copie), « Dupliquer » (`dupToPerso` : la copie en brouillon, ouverte dans l'éditeur), « ＋ Créer » à droite du
   titre de l'accueil et de la Bibliothèque — la catégorie filtrée déjà posée (A725) ; une aide neuve naît en brouillon
   (`status='draft'`), le curseur dans son titre (A1273). L'éditeur s'ouvre en plein écran sur iPhone et iPad, en
   feuille sur Mac.

**Pas encore dans ce lot** (dits, pas cachés) : les images et documents d'une aide, l'effacement au début d'une étape qui recolle la précédente (le champ de texte d'iOS ne
signale pas Effacer sur un champ vide), « Régler comme… », la relecture (remarques) et « Essayer ».

## A2002 — « Comparer » lit aussi la structure ; les jalons de boucle dans l'éditeur

Les jalons de boucle s'écrivent dans la page d'un bloc (`EditeurBloc`, section « Jalons de boucle ») : ce qui compte
(passages du bloc ou un compteur), le seuil, la phrase, le renvoi vers une complication ; trois au plus
(`ajouterJalon`). L'aperçu dit « Si Chocs délivrés ≥ 3 : … » pour un compteur, « À partir du 2ᵉ passage : … » pour un
passage — « Si à partir du 2ᵉ passage » ne se dit pas — et rend le Markdown de la phrase.

« Comparer » une version (`Aide.comparer(avec:)`, port de `diffFicheLines`) ne lisait que les textes, comme la PWA
avant A1542 : un jalon changé, une suite, une réponse ou une complication redirigées donnaient « Aucune différence de
contenu » juste avant de restaurer. `aplatie()` ajoute désormais la structure en lignes : départ, suite et réponse →
bloc, minuteur d'entrée, jalons, réglages d'une étape (★, ×2, lance, compte, revient), complications → bloc. Quand
aucune ligne ne diffère mais que l'ordre ou un autre réglage change, `reste` le dit (« Le contenu est le même, dans un
autre ordre. » / « … d'autres réglages diffèrent. »), au lieu de « Aucune différence ». Même règle que la PWA (A1542).

**Correctif de sûreté (même lot, mode crise)** : « Reprendre » après une complication créait un passage neuf
(`entrer`) — les coches du bloc interrompu disparaissaient (« passage 2 », 1/16 → 0/16) et l'ancien passage restait
derrière, « pas terminé ». `Session.reprendre` suit désormais `cxResume` → `navRestore` (A333) : le passage interrompu
revient au bout du fil, même visite, mêmes coches, aucun minuteur relancé ; un passage neuf seulement s'il est
introuvable. Le générateur `vecteurs-fil.mjs` simulait la reprise par une entrée neuve : il rejoue maintenant
`navRestore`, vecteurs régénérés ; témoin `reprendreGardeLesCoches` (deux complications de suite comprises).

## A2003 — Le minuteur vital sonne même en silencieux (AlarmKit), app pas au premier plan

**Décision de l'auteur (28/12/2026, carte « Faire sonner les échéances vitales même quand l'iPhone est en
silencieux ? ») : « Oui, pour les minuteurs marqués vitaux ».**

- **C'est l'auteur qui marque** un minuteur de cycle « vital » (`vital: true`, absent sinon ; champ commun aux deux
  apps, gardé par la PWA en A1543). Rien ne l'est par défaut, ni dans les aides d'exemple.
- **Une alarme du système seulement quand l'app n'est pas au premier plan** : posée au passage en arrière-plan
  (`AlarmesVitales.poser`, échéance exacte `Alarm.Schedule.fixed`, huit échéances pour un cycle qui boucle), retirée au
  retour. App ouverte, le son de l'app sonne comme avant (catégorie audio « lecture », entendu en silencieux) : aucun
  geste de plus pendant un massage — c'est ce qui rend la chose tenable, une alarme du système se touche pour s'arrêter.
  L'état inactif (centre de contrôle, appel) ne change rien. **Forme écartée** : une alarme du système à chaque cycle,
  app ouverte (un geste par cycle pendant la RCP).
- **Ni double son** : une échéance couverte par une alarme posée n'a plus sa notification (`Alarmes.voulues`), et l'app
  restée vive en arrière-plan (métronome) ne la sonne pas une seconde fois (`Horloge`).
- **Arrêter l'alarme n'arrête pas le cycle** (elle ne touche pas la session). « Terminer », « RACS », « Pause » se font
  dans l'app ; tout changement d'état en arrière-plan repose les alarmes d'après le nouvel état.
- **Autorisation** demandée au lancement si une aide porte un minuteur vital, ou quand l'auteur en marque un — jamais
  au démarrage d'une session (règle 11). Refusée : les notifications habituelles restent, et l'écran de session le dit
  (« △ Alarmes refusées… »).
- **L'interrupteur restait caché** (`AlarmesVitales.marquageVisible = false`) tant que la version web qui garde le champ
  n'était pas en ligne : une synchro passée par une PWA plus ancienne l'aurait effacé sans un mot. **Montré depuis le
  29/12/2026** : la PWA le garde depuis la v6.66.2 (A1543, en ligne en v6.70.1), et V l'a cherché sur son iPhone pour
  l'éprouver. Il est dans la feuille du minuteur (compte à rebours seulement), section « Sons » ; la PWA ne
  l'affiche pas (A1543), elle le garde.
  Refusée par iOS, l'interrupteur le dit sous lui, en ambre (« △ Alarmes refusées par iOS… ») : il ne laisse pas croire à
  une alarme qui ne sonnera pas. Essais : `testMarquerUnMinuteurVital` (marquer, relancer, le marquage reste),
  `testVitalAlarmesAcceptees` (aucun avertissement) et `testVitalAlarmesRefusees` (l'avertissement dit). La réponse
  d'iOS est simulée (`-alarmesAcceptees`, `-alarmesRefusees`, simulateur seulement) : le simulateur d'iOS 27.3 ne sait
  pas montrer la question d'AlarmKit et refuse seul (journal : « Denial … to use AlarmKit », vu sur le Mac le 29/12/2026).
  **L'acceptation réelle et la sonnerie en silencieux ou en Sommeil ne se prouvent que sur un vrai iPhone**, à la main.

## A2004 — Les défauts de la PWA v6.67.1, vérifiés dans l'app native
Chaque correction de la chasse aux bugs du 28/12/2026 (A1548-A1551) cherchée dans l'app native avant tout autre travail.
- **Signal d'avant après une relance (A1548)** : le même défaut. La clé du signal portait le numéro du cycle, qu'une
  relance ne change pas. Hors de sa fenêtre, la clé est retirée : une fois par passage (`Horloge`).
- **Minuteur échu, arrêt mal daté (A1549)** : pas de rechargement ici (la session garde ses dates), mais un cousin : un
  minuteur simple constaté échu par un pas tardif (app suspendue) se datait de ce pas. Il se date désormais de son
  échéance (`Session.avancer`), et « arrêté depuis » dit le vrai temps.
- **Compteur ajouté en session au compte rendu (A1550)** : le même défaut, en pire — absent des tableaux, « Compteur »
  dans la chronologie, et sur l'écran d'entrée d'une aide le compte rendu recevait l'aide nue. `CompteRendu` augmente
  désormais l'aide lui-même ; `Aide.avec` est rendu idempotent.
- **Protocole réordonné (A1551)** : sans objet, l'app native n'a pas encore de protocoles ; « Comparer » d'une aide
  compare déjà la suite (A2002).

Témoins : `echuDateDeSonEcheance`, `compteRenduNommeLeCompteurAdHoc` (noyau, sous Linux).

## A2005 — Les images d'une aide dans l'app native
L'app native n'affichait aucune image : ni celle d'un bloc en session, ni la galerie, ni rien dans l'éditeur. Portées de
la PWA, sans changer le modèle (`images`, `b.image`, `imgAttente` sont déjà lus par `Migration`).
- **Noyau** (`AidesModele/Images.swift`, testé sous Linux) : `imgOctets`, `imgsOctets` (une image affichée dans un bloc
  compte deux fois), `imgJauge` (ambre à 80 %, plein au-delà de 10 Mo), 200 images au plus ; les gestes de la feuille de
  la PWA — ajouter, légender, « Affichée dans » (`galDetach` puis pose, un bloc à la fois), « Remplacer… » (le bloc suit),
  « Retirer de l'aide » ; la réconciliation `b.image` → galerie faite à l'ouverture de l'éditeur, écrite avec le premier
  vrai geste.
- **Lecture** : l'image du bloc en tête de son corps (`.node-img` : pleine largeur, rayon 8, filet), la galerie
  « Schémas & captures » (vignettes 4:3 de 120 pt au moins, légende dessous) sur l'écran d'une aide et dans la carte
  « … · Références » sous le bloc en session, avec les sources (A354). Un toucher agrandit (`openLightbox` : pincer,
  double toucher, légende, croix) — un geste demandé, la règle 11 tient. Une image pas encore sur l'appareil ou
  illisible garde sa place, avec un glyphe et des mots (A781).
- **Éditeur** : la carte « Schémas & captures » de la section des références — Photos ou Fichiers, l'image réduite sur
  l'appareil comme `downscale` (1180 px, qualité 0,78, WebP sinon JPEG, orientation appliquée), la feuille d'une image,
  le poids dit en mots (« Images : 3,4 Mo sur 10,0 Mo »), un ajout refusé dit pourquoi.
- **Pas encore** : ~~la compression proposée au-delà de 10 Mo~~ (faite en A2008), les images dans la Page et le Schéma de
  « Tout voir », la réception des images en fichiers (avec la synchro).

Témoins : `ImagesTests` (noyau). Les vues se vérifient à la compilation et sur les captures de la CI.

## A2006 — Recoller une étape, « Régler comme… », la relecture et « Essayer » dans l'app native
Les quatre gestes de l'éditeur d'aide qui manquaient encore, portés de la PWA sans changer le modèle.
- **Effacer au début d'une étape la recolle à la précédente (A1269)** : le verbe du noyau (`recollerEtape`, déjà comparé
  à la PWA) branché sur la touche ⌫ quand le curseur est au début du champ. Limite connue : le clavier à l'écran d'iOS ne
  signale pas ⌫ dans un champ déjà au début ; le geste vaut donc au clavier matériel (iPad, Mac), comme ⌥↑ ⌥↓.
- **« Régler comme « … » du bloc « … » » (A1199, `sstJumelle`, `sstCfg`)** : dans la feuille d'une étape, quand une
  étape du même nom (espaces resserrés, casse ignorée) dans un autre bloc « faire » hors revue porte d'autres réglages ;
  la rangée dit ces réglages en mots et « ↶ pour revenir ». Le geste copie l'importance, le double contrôle, la mémoire,
  ce que l'étape lance et compte, son moment et son repère — jamais le texte ni la réponse attendue
  (`Aide.reglerComme`, noyau `ReglerComme.swift`).
- **La relecture (A933, A999, `reviewNotes`)** : « n remarques » dans la barre de l'éditeur, neutre et absent quand il
  n'y a rien à dire ; la feuille liste les remarques dans l'ordre de la PWA et mène à leur section ou à leur bloc ; une
  remarque d'étape se lit aussi sous l'étape qui a le focus (ambre, glyphe △ et mots, jamais rouge). Les textes sont ceux
  de la PWA, vérifiés par un vecteur (`relecture` de `vecteurs-edition.mjs`, `RelectureTests`) ; aucune n'empêche
  d'enregistrer.
- **« Essayer » (A390, A520, A1086)** : le brouillon tel qu'il est, déroulé comme une aide — son entrée, « Démarrer
  l'essai », le mode crise, la Conduite, « Tout voir » — sans rien écrire. La PWA tient un runtime à part ; l'app native
  ouvre une bibliothèque JETABLE (`Bibliotheque.essai`, dossier temporaire effacé à la fermeture, `effacerEssai` gardé par
  le nom et l'emplacement) et une horloge à elle (`Horloge(essai:)`) qui sonne mais ne pose ni notification, ni alarme
  vitale, ni activité en direct : un `Alarmes.reconcilier` sur la bibliothèque de l'essai aurait retiré les notifications
  des vraies sessions. Pas de menu ⋯ ni d'« Exercice » dans l'essai ; « Fin » ramène à l'entrée, d'où l'on rejoue, sans
  compte rendu ni historique ; un bandeau gris « Essai · rien n'est enregistré ».

Témoins : `ReglerCommeTests`, `RelectureTests` (contre les vecteurs de la PWA), `EssaiTests` (noyau, sous Linux).

## A2008 — La compression des images au-delà de 10 Mo dans l'app native

**Ce qui change.** La carte « Schémas & captures » propose « Compresser les images… » quand le poids atteint 10 Mo, ou
quand une image vient d'être refusée pour son poids. La feuille porte `imgPlan` (A759) tel quel :

- **la plus douce qui suffit** : les images les plus lourdes d'abord (une image affichée dans un bloc compte deux
  fois), palier par palier — qualité 78, 70, 62 % à 1 180 px, puis 1 000 px à 60 %, 860 px à 55 % —, en s'arrêtant
  dès que le total tient ; un recodage qui ne gagne pas 3 % est ignoré, chaque palier repart de l'image d'origine ;
- **dite avant d'être posée** : « Avant », « Après », puis ce qui change en mots (« 2 images réencodées à taille
  gardée (qualité 70 à 78 %) », « 1 image réduite (jusqu'à 1000 px de côté) », « 3 inchangées ») ; « △ » quand
  même le palier le plus fort ne suffit pas, ou quand rien ne gagne assez ;
- **posée d'un geste** : « Compresser » change la galerie ET les images de bloc qui partagent la même donnée
  (`Aide.appliquer`), par une seule modification du brouillon — ↶ la défait ;
- **l'image refusée attend** : réduite et gardée, la compression vise 10 Mo moins son poids, puis l'ajoute.

Le recodage passe par la même réduction que l'ajout (ImageIO, WebP sinon JPEG), hors du fil principal. Le noyau ne
dépend d'aucun encodeur : `Images.plan` reçoit le sien.

**Pas encore** : le choix par rangée dans l'atelier d'import (`impImgFit`), le plafond de 20 Mo des protocoles
(A1091, avec le lot 6).

Témoins : `CompressionTests` (noyau, encodeur factice : palier le plus doux, image doublée laissée intacte, poids
après application égal au plan).
