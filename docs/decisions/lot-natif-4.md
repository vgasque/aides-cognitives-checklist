# Lot natif 4 — l'éditeur d'aide (A1539)

## A1539 — L'éditeur d'aide de l'app native : sommaire, sections, séance d'édition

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
   au milieu coupe la ligne, une liste collée devient une ligne par élément (`stepLignes`).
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

## A1541 — « Comparer » lit aussi la structure ; les jalons de boucle dans l'éditeur

Les jalons de boucle s'écrivent dans la page d'un bloc (`EditeurBloc`, section « Jalons de boucle ») : ce qui compte
(passages du bloc ou un compteur), le seuil, la phrase, le renvoi vers une complication ; trois au plus
(`ajouterJalon`). L'aperçu dit « Si Chocs délivrés ≥ 3 : … » pour un compteur, « À partir du 2ᵉ passage : … » pour un
passage — « Si à partir du 2ᵉ passage » ne se dit pas — et rend le Markdown de la phrase.

« Comparer » une version (`Aide.comparer(avec:)`, port de `diffFicheLines`) ne lisait que les textes, comme la PWA
avant A1540 : un jalon changé, une suite, une réponse ou une complication redirigées donnaient « Aucune différence de
contenu » juste avant de restaurer. `aplatie()` ajoute désormais la structure en lignes : départ, suite et réponse →
bloc, minuteur d'entrée, jalons, réglages d'une étape (★, ×2, lance, compte, revient), complications → bloc. Quand
aucune ligne ne diffère mais que l'ordre ou un autre réglage change, `reste` le dit (« Le contenu est le même, dans un
autre ordre. » / « … d'autres réglages diffèrent. »), au lieu de « Aucune différence ». Même règle que la PWA (A1540).

**Correctif de sûreté (même lot, mode crise)** : « Reprendre » après une complication créait un passage neuf
(`entrer`) — les coches du bloc interrompu disparaissaient (« passage 2 », 1/16 → 0/16) et l'ancien passage restait
derrière, « pas terminé ». `Session.reprendre` suit désormais `cxResume` → `navRestore` (A333) : le passage interrompu
revient au bout du fil, même visite, mêmes coches, aucun minuteur relancé ; un passage neuf seulement s'il est
introuvable. Le générateur `vecteurs-fil.mjs` simulait la reprise par une entrée neuve : il rejoue maintenant
`navRestore`, vecteurs régénérés ; témoin `reprendreGardeLesCoches` (deux complications de suite comprises).
