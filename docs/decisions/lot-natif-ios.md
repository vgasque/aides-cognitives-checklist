# L'app native : « une app iOS, votre méthode de soin » (30/12/2026)

> L'auteur, après un mois d'essais : l'app native « ressemble à un portage amateur ». Choix sur carte : **une app iOS, qui
> garde la méthode de soin de la PWA**. Maquettes manipulables faites et reprises avec l'auteur le 30/12, puis : « OK oui
> parfait on intègre tout ». **Amende A1535 et A1536** (« mêmes écrans, couleurs et polices que la PWA ») : ce qui vient de la
> PWA est le contenu médical, les fonctions, l'ordre des gestes et les décisions ; la forme est celle d'iOS.

## A2037 — Le socle : la police du système, des cartes sans bord, une signature discrète

- **Police du système (SF)** : les trois familles de la PWA ne sont plus embarquées. Échelle d'iOS : 34 (titre d'un lieu), 22,
  20, 17, 15, 13, jamais sous 11 ; trois graisses (400, 600, 700) ; aucune capitale.
- **Couleurs et mesures** de `Theme+Contrat.swift` tenues à la main, plus projetées du contrat de la PWA (`theme-swift.mjs` et
  `polices.py` retirés) : les deux apps n'ont plus à se ressembler au pixel. Les REGISTRES restent (règle 8) : rouge ce qui tue,
  ambre là où l'on se trompe, vert fait, bleu l'action ; toujours un mot ou un signe avec la couleur.
- **Matières** : une carte est blanche, rayon 22, sans bord ni ombre, sur un fond gris ; ce qui flotte est en verre du système.
  Boutons en pilule de 52 pt ; un seul bouton plein par vue ; un bouton qui détruit n'est jamais le bouton plein.
- **La signature** vient du logo (un chronomètre traversé d'une coche) : l'anneau du bandeau de session se vide avec le temps
  qui reste, la coche d'une étape se trace en 240 ms, le compte rendu trace l'anneau puis la coche ; le logo à l'encre à côté du
  titre « Accueil ». Sous « Réduire les animations », rien ne se trace. Pas d'écran de lancement.

## A2038 — L'écran de session : un panneau sous le pouce, et tout le reste à sa place

- **Le panneau du bas** (`PanneauSession`) remplace la capsule du haut et le quai : une seule pièce de verre. Replié : ce que
  compte le temps, le temps en grand, ce qui presse (« Adrénaline : maintenant »), la jauge, puis TROIS touches qui ne bougent
  jamais (complication ou « Retour bloc n » en vert · Horodater · Vue d'ensemble). Tiré ou touché, il devient la Conduite SUR
  PLACE ; un voile le replie, sans jamais cocher ce qu'il recouvre. Le bloc ne réserve que la hauteur repliée.
- **Ce qui mène** (`Meneur`) : une alarme pas encore vue, sinon le cycle, sinon le minuteur qui finit le premier.
- **Les boutons du cycle viennent d'office** à l'échéance, dans les 15 dernières secondes, jusqu'à 30 s après
  (A2089), cycle arrêté ou en pause ; ils restent
  sourds 0,6 s à leur apparition (un doigt allait peut-être cocher une étape). « RACS » se maintient toujours (A1181) : le geste
  qui tire le panneau ne couvre pas ces boutons, un doigt qui bouge n'annule pas le maintien.
- **« Terminer » quitte le bas de l'écran** : menu ⋯ et bout de l'algorithme. **« Bloquer les appuis »** (gants, écran mouillé)
  au menu ⋯, levé en maintenant.
- **« Horodater »** note l'heure d'un toucher ; maintenu, il propose Intubation, Voie veineuse, Arrivée du renfort.
- **Le bloc** : titre hors de la carte (la question d'une décision en grand), une seule carte d'étapes à filets, réponses en
  cartes. Dessous, des rangées qui ouvrent une FEUILLE (« Ne pas oublier », « Causes réversibles 0/8 ») : rien ne se déplie dans
  la page. Une revue déjà ouverte par une étape du bloc n'a pas sa rangée.
- **Toute feuille ouverte en session garde le temps qui mène et « Vu »** à son pied (`BandeTemps`, `FeuilleSession`) ; la vue
  d'ensemble est une feuille, fermée par une croix.
- **iPad** : parcours · bloc · Conduite, sous une tête commune ; « Plein écran » (Cartes, Frise, « Lecture seule » qui retire tous
  les boutons), « Côte à côte » pour revenir. Au téléphone, plus de Conduite en plein écran : c'est le panneau. Couché, la même
  Conduite en colonne à droite.
- **Une alarme** passe en tête, en ambre, avec « Vu ». Les fonctions du noyau n'ont pas changé.

**Formes refusées par l'auteur** : « S'exercer » dans le menu ⋯, en second bouton pleine largeur, ou en lien sous « Démarrer » —
il est en haut à droite de l'aide ; une aide ouverte d'office quand on choisit une collection sur iPad ; les bibliothèques dans
la barre latérale de l'iPad (ce sont les collections).

## A2039 — En session : corriger une heure notée, nommer ce qu'on ajoute

Demande de l'auteur (30/12) : pouvoir modifier les heures notées, ajouter des minuteurs et des chronomètres pendant la session.
Les minuteurs et les compteurs ajoutés existaient déjà ; la correction d'une heure (J118 de la PWA) n'avait pas été portée, et
la PWA n'ajoute pas de chronomètre.

- **Toucher une ligne du journal ouvre le repère** (`RepereFeuille`) : « −1, −2, −5 min » d'un toucher (le cas réel est un geste
  noté en retard), l'heure exacte au-dessous, le nom. Une seule porte au lieu de deux. Le journal montre « corrigée » sous une
  heure changée, garde l'heure d'origine (`Evenement.tOrigine`, écrite `origT` comme la PWA) et y revient.
- Autour de minuit, l'heure va au jour le plus proche (A661). **Une heure pas encore passée se refuse** (la PWA l'accepte).
- **Corriger une heure ne bouge aucun minuteur**, comme dans la PWA : le journal se range, « il y a … » suit.
- « Tout le journal · n » : le journal n'en montrait que quatre, un repère plus ancien n'était pas corrigeable.
- **« Ajouter pour cette session »** : Minuteur (la durée ensuite), Compteur. Les durées ouvertes s'amènent entières au-dessus
  du bas du panneau (`DefileurConduite`) ; « Nommer… » est une alerte portée par l'écran de session (`NommerInstruments`), jamais
  par la tuile, que l'horloge redessine deux fois par seconde (elle se refermait seule, iPhone, 31/12).
  Maintenir l'un d'eux : « Nommer… », « Retirer ». Le nom reste sur l'appareil (règle 15).
- **Mis de côté par l'auteur (30/12)** : ajouter un CHRONOMÈTRE pendant la session. Écrit, puis retiré le soir même : la PWA
  n'ajoute que des minuteurs en session et relirait celui de l'iPhone comme un minuteur de 5 min. À reprendre dans les deux
  apps ensemble. Les chronomètres ÉCRITS dans une aide ne changent pas.

Témoins : `nommerUnMinuteurAjoute`, `heureCorrigee`, `heureAutourDeMinuit` (noyau, sous Linux) ; `testNommerUnRepere`,
`testMinuteurEtCompteurDeSession` (iPhone).

## A2040 — La navigation, l'accueil, la recherche et les bibliothèques

Sur maquette, validée par l'auteur le 30/12 (« on intègre tout »). Amende A1537 (la recherche quitte la tête de l'accueil),
A2022 et A2027 (la page « Bibliothèque » en volets).

- **Quatre lieux et la recherche** : Accueil, Bibliothèque(s), Suivi, Moi, et le bouton rond de recherche du système. Sur iPad,
  la barre latérale montre en plus les **collections** (jamais les bibliothèques, choix de l'auteur). Elle reste visible quand
  on lit une aide : la masquer faisait sauter la page et coupait la suite.
- **Le bandeau de session** (`BandeauSession`) remplace la bande du haut : au-dessus des onglets sur iPhone, au pied de la
  fenêtre sur iPad et Mac. L'anneau du logo s'y vide ; à l'échéance, la même ligne passe à l'ambre, sans que rien ne bouge.
  Une page qui prend la place des onglets (aide, protocole, sélection) le porte à son pied (`pageSansOnglets`).
- **L'accueil** : le titre et le logo, « Reprendre », « Accès direct », « Collections », « Récents », « Sessions passées ». Plus
  de « Créer » ici : on crée dans la bibliothèque, là où cela se range (une bibliothèque vide propose toujours « Créer »).
- **Une bibliothèque** : Tout · Aides · Protocoles, un seul bouton « Filtrer et trier » ; un filtre actif est dit en puce, qui
  le retire. Les catégories sont des groupes qui se replient. Une seule bibliothèque : l'onglet l'ouvre directement.
- **Sur iPad, la liste d'abord** : elle prend toute la largeur ; toucher un élément l'ouvre à côté, une croix le referme. Jamais
  une aide ouverte d'office (refusé par l'auteur).
- **La recherche** cherche partout ; venue d'une bibliothèque, elle la met en tête et le dit, d'une puce qui se retire.
- **Une rangée** : le nom entier, puis catégorie, ce qui le distingue, bibliothèque, état. L'étoile ne se montre que sur ce qui
  est en accès direct. Balayer vers la gauche : « Accès direct », « Collection » ; **« Supprimer… » n'est plus au balayage**.

## A2041 — L'entrée d'une aide

- **Le titre dans la page**, repris en petit par la barre quand il passe dessous (`titreEnBarre`) ; dessous, une seule ligne : ce
  qui la distingue, sa catégorie, sa validité.
- **« Démarrer » au pouce, en bas**, seul bouton plein, sur un fondu. **« S'exercer » en haut à droite**, jamais pendant une session
  (quatre autres places refusées, A2038).
- **Rien de replié de ce qui sert à décider** : « Quand l'utiliser », « Vue d'ensemble · n blocs », « À vérifier », « À ne pas
  oublier ». Repliés : repères posologiques, diagnostics différentiels, « À tout moment ». Puis contexte local, images,
  **documents et « Voir aussi »** (ils n'étaient pas montrés), dernière session.
- **iPad et Mac** : l'aide à gauche, son schéma réduit à droite (`SchemaReduit`, un toucher ouvre la vue d'ensemble),
  « Démarrer » à côté du titre. Les colonnes « Parcours » et « Prêts pour la session » quittent l'entrée : elles sont dans la
  session.

Témoins : `testFiltresEtTri`, `testSelection`, `testBalayerVersLAccesDirect`, `testRecherche`,
`testLaBibliothequeParBibliotheque`, `testLAlarmeSAnnonceHorsDeLaSession`, `testMenuDeLAide`, `testExercice` (iPhone, iPad).

## A2042 — La Page est une feuille A4 qu'on parcourt, le Schéma une planche qu'on agrandit

Demandé par V : « Mode page doit être navigable type A4 avec zoom dezoom », en reprenant le travail fait sur la Page de
la PWA (A344, A391, A395, A1230), « pareil schéma ». La Page native était une colonne d'encadrés qui défilait.

- **La feuille** (`PageAide.swift`, `FeuillesAide`) : 820 points de large, 1 160 de haut. Cartouche ; « Quand
  l'utiliser », « Diagnostics différentiels », « ▲ À ne pas oublier » côte à côte ; l'algorithme, deux branches en
  colonnes, les suivantes en pleine largeur ; points de conduite entre le geste et sa valeur, qui descend entière à la
  ligne quand elle n'y tient pas ; à vérifier, instruments, complications, revue, posologies. Si tout ne tient pas, ce
  dernier groupe passe sur une seconde feuille (`MiseEnFeuilles`).
- **Les tracés** (`ArbrePage`, `TracesPage`) se calculent sur les places réelles des numéros et des pastilles, jamais sur
  des hauteurs estimées. Suites en traits pleins gris, boucles en tirets bleus par la gauche, avec leur pastille
  « Revenir à 2 · toutes les 2 min ». La cadence n'est écrite que si un seul minuteur la porte ; sinon le nom du bloc.
- **La planche** (`PlancheZoom.swift`, `Planche`) est commune : défileur du système, le point sous les doigts reste en
  place, double toucher pour approcher puis rendre la feuille, barre « − · 46 % · + · Mon bloc ». Toucher l'échelle
  ajuste à la largeur. En session, la Page s'ouvre sur le bloc en cours, à taille de lecture.
- **Toucher regarde, sans avancer** : un renvoi mène au bloc visé, qui se signale ; un bloc ouvre son aperçu (Page en
  session, Schéma toujours). Un toucher simple attend de savoir s'il est double : il se résout en un seul endroit.
- **Le texte ne suit pas la taille réglée** dans ces deux vues : c'est une feuille, on l'approche. La Liste, elle, la suit.
- **Le PDF** imprime la même feuille, sans la session. Trop longue, elle est réduite jusqu'à 85 %, puis coupée entre deux
  blocs, jamais dans une ligne.
- **Schéma** : traits gris, le chemin déjà parcouru à l'encre et plus épais, boucles en tirets. L'ambre des boucles est
  parti : il dit une dose ou un seuil (règle 8).

Limites : les images d'un bloc ne sont pas sur la Page ; la netteté au-delà de 200 % est à vérifier sur appareil.

**31/12.** Dans la planche, le geste qui ferme la feuille attend le pincer (`garderLePincer`) : planche tout en haut, il
prenait les doigts (iPad, la Page restait à 111 %, cause déduite du code, à confirmer à l'essai). Un doigt qui déplace la
planche ne ferme donc plus la vue d'ensemble ; la croix, si.

## A2043 — Un protocole en lecture

- **La tête** : le nom en grand, puis une ligne grise (catégorie, bibliothèque, code, « validé en … », accordé au masculin).
  L'état ne se dit que s'il change la confiance : « △ À relire » ou « △ À revérifier » en ambre, « ○ Brouillon » en gris
  (A933), avec « Pourquoi ? » qui l'explique et mène à l'éditeur. « Modifier » passe du menu à la barre (A1001).
- **Les sections en puces** sous la tête : on voit de quoi parle le protocole, on y va d'un toucher. La page défilée, **le
  titre de la barre dit la section lue et ouvre le sommaire** (A728) ; l'icône « Sommaire » part de la barre (elle reste sur Mac).
- **Le texte** : corps 17 normal, le gras seul est gras ; titres 24, 20 et 17, séparés par de l'air, sans filet ; puces
  grises, creuses dans une sous-liste ; cases rondes ; encadré en carte teintée, glyphe et mot, sans trait à gauche ;
  tableau et code en cartes. L'aperçu de l'éditeur a le même rendu.
- **Ce qui manquait** : les documents joints qui ne sont pas liés dans le texte, « Voir aussi », « Références », et
  « Protocole vide ». Un protocole fait d'un seul PDF s'ouvrait sur une page blanche.
- **Fluidité** : la place de la page n'est plus un état. Chaque image du défilement relisait tout le Markdown.

« Reprendre » ne change pas (A1539-A1540). Témoins : `testImporterPuisLireUnProtocole` (puce), `testReprendreUneLecture` (barre défilée) ;
captures `protocole`, `protocole-suite` (`-essaiProtocole`).

## A2044 — Écrire un protocole, bloc par bloc

Renverse l'écran d'A2010 (une barre d'outils, un champ Markdown, un aperçu à part). La page est celle de la lecture : on
touche un passage, on l'écrit sur place, au même dessin. Le Markdown reste la source ; « Modifier en Markdown » (dans le plan) le
montre en entier.

- **Une seule barre, au pouce.** Rien d'ouvert : « Ajouter » et « Plan ». Un bloc ouvert : ajouter dessous, « Aa », gras et liste
  (dans une liste : ses deux niveaux), lier, « ⋯ », « Terminé ». Une image choisie : son alignement, sa largeur à la poignée, sa
  légende, une autre image. Un tableau ouvre sa grille (A774). Un média ne s'ouvre jamais en texte (A1258).
- **« Aa »** montre ce qui est en place : titres, styles, listes, encadrés nommés (Alerte, Attention, Information, Confirmation).
- **Le clavier suit la PWA** : Entrée termine et ouvre le suivant (A829), Effacer en tête rejoint le précédent (A832), Tab change
  de niveau, « / » dans un bloc vide ouvre les types (A1267), ⌘B ⌘I ⌘K, ⌘⌥0 à 3, ⇧⌘7 et ⇧⌘8 (A1264).
- **Glisser** : un appui long prend un bloc, une puce, une image (dans une puce ou une case) ou un tableau ; une ligne dit où il va
  et ce que la pose écrira (A1246, A1257, A848, A1242). Une liste n'est jamais coupée. Sans glisser, pour des gants ou VoiceOver :
  « Déplacer… », puis « Poser ici ». Le plan se réordonne aussi, à sa poignée.
- **Tout s'enregistre seul** à la pause de frappe (A2001) : un arrêt de l'app ne perd rien. « ‹ » écrit et ferme (A2240, qui renverse
  « ✕ et « Enregistrer » »).
- **Ce qui n'est pas du texte** (catégorie, code, état, validation, documents, versions, suppression) est derrière la ligne sous le
  titre, dans « Réglages du protocole ».
- **iPad et Mac** : le plan reste à gauche.

Les règles sont dans le noyau, testées sous Linux : `EcritureBloc.swift` (habit d'un bloc, marques, touches, dépôts),
`SeanceBlocs.swift` (ouvrir, écrire, déplacer, ↶), `EditeurProtocole.swift`. L'app ne porte que le champ (`ChampBloc`), le geste
(`GlisserBlocs`), la page (`PageBlocs`) et la barre (`BarreBlocs`).

Forme écartée : l'appui long qui prend toute la liste (« Toute la liste » se demande dans le bandeau, A1257). Témoins :
`SeanceBlocsTests`, `EcritureBlocTests`, `testCreerUnProtocole`, `testAnnoterUnPDF`.

## A2045 — Lire et annoter : un seul écran pour les PDF et les images

Demande de V (30/12) : « ni l'affichage et l'annotation des PDF et images », « ajoute l'annotation aux images », « annulable même si
on ferme puis rouvre l'image ». Amende le dessin d'A2011 ; le calque, ses droits et sa synchro ne changent pas.

- **Lire d'abord.** La page occupe l'écran. Au pied, sous le pouce : « Annoter », puis en verre Sommaire et pages, Chercher et la
  liste des annotations avec leur nombre. En tête : fermer, partager une copie, « ⋯ ». « Page 2 sur 14 » suit le défilement.
- **Annoter.** La tête ne garde que « Pour l'équipe / Pour moi », ↶, ↷ et « Terminé ». La palette tient sur deux rangées qui ne
  défilent pas : les réglages en haut (ou l'annotation choisie, ou ce qu'il faut faire), les outils en bas (Choisir, Marquer le
  texte, Dessiner, Écrire, Note, Ajouter, Gomme). Sa hauteur ne change pas d'un outil à l'autre.
- **Marquer le texte se cale sur les mots**, jamais sur le trait du doigt. Hors du mode, un passage choisi au doigt long se
  surligne, se souligne ou se barre d'un toucher (A1500).
- **Ajouter** : forme, photo, signature (tracée une fois, gardée sur l'appareil seulement), tampon. Ce qui ne se tire pas se pose au
  milieu de ce qu'on regarde, choisi, prêt à déplacer.
- **Un doigt annote, deux doigts déplacent la page** ; sur iPad, dès qu'un Apple Pencil touche la page, il dessine et le doigt défile (amendé par A2140). « Annoter au doigt » le rallume.
- **Une image est une page de 600 points de large**, le repère de la PWA (A1563) : ce qu'on annote ici se lit là-bas, et l'inverse.
  Seules les images d'un protocole s'annotent, celles d'une aide se regardent. Les annotations se voient sur l'image dans le
  protocole. L'équipe ne voit les siennes que dans la bibliothèque de l'élément. Pas de « Marquer le texte », pas de page, pas de
  « Reprendre ». La copie annotée est un JPEG où chaque note est écrite à côté de sa pastille (A1564).
- **↶ et ↷ survivent à la fermeture** : l'histoire est gardée avec le calque, pour une image comme pour un PDF.
- **En session, on lit seulement** (A1491), et le temps qui mène reste au pied du document et de ses feuilles (A2038).
- **iPad et Mac** : le sommaire et les pages sont une colonne à gauche, qui se replie ; « − » et « + » s'ajoutent au pied.
- Une feuille de travail se ferme par ✕ à gauche ; une note neuve commencée demande avant de se perdre (U11).

Même lot : les boutons du cycle, sourds 0,6 s à leur apparition, l'étaient par `allowsHitTesting`. L'accessibilité les disait non
touchables bien après ; le geste est maintenant ignoré, le bouton reste vu.

Formes écartées : la barre d'outils qui défile de côté (essai iPhone : ↶, ↷ et la liste hors de l'écran) ; la recherche dans la barre du
système, loin du pouce. Témoins : `testAnnoterUnPDF`, `testAnnoterUneImage`, `AnnotationsTests`.

**L'échange avec la PWA est prouvé dans les deux sens** (30/12, `vecteurs-annotations-croisees.mjs`, PWA 6.72) : toutes les natures, sur un
PDF et sur une image, posées par l'une et lues par l'autre, à la même place, avec texte, couleur, réponses, suppressions et histoire ;
un aller-retour ne change rien. Témoin : `AnnotationsCroiseesTests`. Le trajet par un vrai serveur reste à essayer à la main.

## A2046 — L'éditeur d'aide : un sommaire, une page par section, une étape écrite en phrases

Suite de la maquette validée le 30/12. Amende le dessin du lot natif 4 (A2001, A2002) ; le modèle, les gestes d'édition et la feuille d'une étape de la
PWA (A1199 à A1203) ne changent pas.

- **Le sommaire est l'éditeur.** Le titre s'écrit en tête ; dessous, les sections, puis le parcours, un bloc par rangée, numéroté.
  La page « Parcours » n'existe plus : un bloc s'ouvre d'un toucher. « Ajouter un bloc » demande lequel, puis l'ouvre.
- **« Réordonner »** montre les poignées, « Fini » les range. « Commencer ici » et la corbeille restent des gestes choisis.
- **Plus de menu « … »** dans l'éditeur : Essayer, Relecture, Versions précédentes, Dupliquer, Mettre à la corbeille sont en
  toutes lettres au pied du sommaire.
- **Tout s'enregistre seul** à la pause de frappe (A2001), comme pour un protocole ; « ‹ » écrit et ferme (A2240, qui renverse
  « ✕ et « Enregistrer » »).
- **Une étape** dit son registre en mot au-dessus d'elle (« ▲ Critique », « △ Vigilance »), son texte, sa réponse attendue, puis ce
  qu'elle fait en une ligne. Ses réglages sont un seul bouton de 44 points.
- **La feuille de l'étape se lit** : « Cette étape est … », « La cocher … », « On la propose … ». Une phrase ouvre ses choix sous
  elle, choisir la referme. Le rare est en pastilles « ＋ » ; posé, il devient une rangée qui se retire.
- **La feuille d'un minuteur** commence par ce que la session montrera.
- **Grande fenêtre (980 points et plus)** : le sommaire à gauche, la page à droite.

- **Le curseur ne se pose sur le nom qu'une fois**, à l'arrivée sur une aide ou un protocole neuf ; ouvrir une page depuis le
  sommaire rend le clavier. Sur iPad, le nom gardait le curseur et recevait la frappe de l'étape (essai du 31/12).

Défaut corrigé au passage : un brouillon sans titre rouvert puis refermé sans changement était effacé (protocole) ; il reste.

Formes écartées : le registre choisi dans un menu à gauche de chaque étape (une cible de plus par ligne, touchée par erreur).
« L'éditeur sans « Enregistrer » », écarté ici, est choisi par l'auteur en A2240. Témoins : `testCreerUneAide`, `testQuitterUneAideSansTitre`.

## A2047 — Suivi : ce qui est en retard d'abord, et une tâche s'ajoute d'ici

Suite de la maquette. Amende le dessin d'A1537 ; l'ordre d'A851 et le format des tâches ne changent pas.

- **Le retard et l'échu ensemble, en tête** (« △ En retard ou échu ») : tâches dépassées et éléments à revalider. Puis « D'abord »,
  « Ensuite » ; « Plus tard » et « Fait » repliés.
- **Une rangée** : le rond coche, le texte ouvre l'élément, le crayon modifie. L'échéance se lit en mots (« À faire avant le
  12 janvier », « △ En retard depuis le … »).
- **« Ajouter une tâche »** depuis Suivi : l'élément d'abord, avec une recherche, puis la tâche. Elle peut viser un autre élément,
  et s'adresser à moi ou à l'équipe de la bibliothèque. La feuille rappelle de n'inscrire aucune information sur un patient.

Même lot, l'écran de session d'après les captures : la feuille d'une heure notée montre l'heure et le nom d'emblée ; l'avis « App fermée »
tient en une ligne, la phrase entière au toucher (un refus des alarmes garde sa phrase) ; « 1 fois sur 2 » sans point orphelin ;
« Ici » en encre claire sur bleu plein. Témoins : `testSuivi`, `testNommerUnRepere`, `suiviTeteCible`.

Captures du 30/12 au soir : une heure corrigée avant le début s'écrit « −04:45 » au compte rendu (elle disait « +00:00 ») ; la Frise garde
les cycles passés, même après « RACS » (l'heure de début de chaque cycle est notée, comme A1234 : `EtatMinuteur.debuts`) ; le nom d'un
minuteur prend toute la largeur de sa tuile. En très grand texte, les mots du temps qui mène et le titre du bloc plafonnent, l'étape
suit la taille choisie, et toutes les étapes d'un bloc ont la même. Témoins : `lesCyclesPasses`, `avantLeDebut`.

## A2048 — Moi, le compte et les bibliothèques : le dessin des Réglages d'iOS

Suite de la maquette. Amende le dessin d'A1537, A2013, A2018, A2028.

- **Une page de réglages n'est pas une page de contenu** : listes groupées, intitulés en graisse normale, intertitres petits et gris,
  une phrase sous un groupe quand elle apprend quelque chose (`Reglages.swift`). Le gras y est rare.
- **Moi** : le compte en tête, puis Affichage et alarmes, Bibliothèques, Données, Liens et raccourcis, « Rejoindre une session »,
  Administration pour qui l'est, Prendre en main. Une rangée dit son état à droite.
- **Bibliothèques** a sa page : l'invitation reçue, celles qu'on partage et à quel titre, la vôtre, les demandes en attente.
- **« Nouvelle bibliothèque »** : son nom, avec qui, à quel titre. Sans le droit de créer, la même feuille envoie une demande (A479).
  Sans invité, une question : une collection suffit peut-être (A1081). Noyau : `CreationBibliotheque`.
- **Gérer une bibliothèque** : un membre est une rangée entière qui ouvre son rôle ; les catégories s'y rangent ; quitter et supprimer
  en bas, en toutes lettres. Un lecteur ne voit que le nom et « Quitter ».
- **« Se déconnecter »** demande avant.

Retirés : `BandeauExercice`, `ColonnePrets`, `PastilleCategorie`, vues que plus rien n'appelait. Témoins : `testLesPagesDeMoi`,
`testCompteSansServeur`, `testGererLaBibliotheque`, `CreationBibliothequeTests`.

## A2049 — Administration : une décision, une carte ; un geste sensible, une phrase

Amende le dessin d'A2019 et d'A2022 ; aucune règle du serveur ne change.

- **« À traiter » en tête**, une carte par demande, ses deux réponses dessous, aucune mise en avant.
- **Annuaire, Règles, Serveur** : une rangée dit l'état en cours et mène à sa page.
- **Un compte a sa page** : son état, son droit de créer, « Suspendre l'accès… », « Réapprouver », « Supprimer le compte… ». Ces gestes
  étaient cachés sous un balayage ou un appui long. La liste se filtre (Tous, En attente, Approuvés, Refusés).
- **Un quota se choisit** dans ses valeurs courantes, ou « Autre valeur… » ; la question dit l'effet avant de l'appliquer.
- **Stockage** : le total, une barre par nature, chaque part nommée et chiffrée ; puis les fichiers qui ne servent plus.
- Une réussite se lit dans la page ; seul un refus arrête sur une alerte.

Les règles des appareils temporaires, de l'IA et de la veille restent dans la PWA ; la page le dit.

## A2050 — Partager la session : l'état du lien, le code, qui est là

Amende le dessin d'A2015 ; le relais et ce qui voyage ne changent pas (règle 15).

- **Avant** : une phrase dit ce que l'autre voit, un bouton partage.
- **Pendant** : « Partagée, en ligne » ou « Connexion perdue », avec la même assurance : votre session continue seule. Le code à viser,
  puis à dicter, toujours noir sur blanc. Périmé, il s'efface devant « Donner un nouveau code ».
- **Un participant** est une rangée qui ouvre « Donner la main » et « Couper » ; couper demande avant.
- **Le temps qui mène** reste au pied de la feuille (A2038).
- **Rejoindre** : le code d'abord, le rôle, le bouton ; ce qui est enregistré et par qui se déplie avant de rejoindre.

## A2051 — Créer et importer : ce que c'est, où cela va, ce qui remplace

Amende A2006, A2007.

- **« Créer » ouvre une feuille** qui dit ce qu'est une aide et ce qu'est un protocole, et dans quelle bibliothèque cela se range. Le menu
  donnait deux mots nus.
- **L'atelier d'import** : la bibliothèque de destination en tête ; une rangée par élément, qui ouvre son sort (Ajouter, Remplacer,
  Ignorer) et sa catégorie ; le bouton du pied dit combien entrent. Un élément déjà là s'ajoute d'office en copie.
- **Remplacer** garde l'ancienne version dans « Versions précédentes », et l'élément reste dans SA bibliothèque.

Deux défauts corrigés dans le noyau (`Bibliotheque.importer`, `remplacer`, `espace`) : remplacer une aide partagée la faisait passer dans la
bibliothèque personnelle ; « Remplacer votre bibliothèque » mettait aussi à la corbeille les éléments des bibliothèques partagées.

Forme écartée : la question « Fusionner ou Remplacer » à chaque import de plusieurs éléments ; « Remplacer toute la bibliothèque… » est un geste à
part, en bas, qui demande. Témoins : `testImporterPuisLireUnProtocole`, `remplacerRangeeParRangeeEtImporterDansUneBibliotheque`.

## A2053 — Les écrans comparés un à un aux maquettes

Les captures de l'app, prises sur simulateur, ont été posées à côté des maquettes validées (`natif/maquettes/`, `GRILLE.md`). La maquette
fait foi, sauf raison de sûreté.

- **Le Schéma se recompose** (`PoseSchema`, `SchemaVue.swift`) : deux blocs de front au plus, la réponse qui remonte écrite DANS le bloc, les
  boucles dans un couloir de côté. Il tient dans la largeur d'un iPhone, lisible sans zoomer. Tracé en `Shape` : un `Canvas` de cette taille,
  agrandi, ne se dessinait plus sur iPhone.
- **La Liste est une carte par bloc** : le numéro ou la coche, le nom, « Fait » ou « Vous êtes ici » ; toucher ouvre l'aperçu, avant la session aussi.
- **« Imprimer ou enregistrer… »** est dans la barre du haut de la Page, plus dans la feuille.
- **Session** : nom et durée sur une ligne, « Chocs délivrés 3 sur 5 » en toutes lettres, un fond plein sous le panneau et sous les touches (le
  texte de la page transparaissait).
- **Conduite plein écran (iPad)** : la colonne de droite porte le Journal, ce qui reste à venir et le métronome ; les trois touches n'y sont plus.
- **La recherche** retrouve son bouton rond à part sur iPhone : iOS 27 range l'onglet de recherche parmi les autres si
  `tabViewSearchActivation(.searchTabSelection)` ne lui est pas demandé. Un toucher met aussitôt le curseur dans le champ.
- **Barres du haut** : « ＋ » et « ⋯ » sont deux boutons séparés ; « S'exercer » porte son mot (les éditeurs n'ont plus d'« Enregistrer », A2240).
- **iPad** : les listes et l'accueil vont au bord de la page, comme leur titre et leur champ (plus de colonne centrée à 820) ; l'entrée d'une aide
  tient en une colonne, « Démarrer » sur toute la largeur sous le titre, le schéma au bas ; « Moi » garde sa liste à gauche et ouvre ses pages à
  droite, la rangée choisie teintée.
- **Très grand texte en session** : ce qui fait avancer a sa ligne entière, et le fond est plein derrière le panneau : aucun mot ne s'y lit plus.
- **Bandeau de session (iPad, Mac)** : au pied de la page, à côté de la barre latérale ; sous toute la fenêtre, il la coupait.
- **Pincer la planche** : deux doigts coupent les gestes de déplacement des vues qui la portent (`DeuxDoigts`). Forme écartée : faire attendre la
  feuille que le pincer échoue ; sur iPad, plus aucun des deux ne répondait. Le schéma s'ouvre entier quand il y tient presque.
- **Une place qui ne change rien ne s'offre pas** quand on déplace un bloc de protocole (la PWA l'offre dans cet éditeur, pas dans celui d'une aide).

Gardé malgré la maquette, par sûreté : un minuteur lancé reste visible en plein écran ; dans la vue d'ensemble, la barre du temps ne paraît que
quand un minuteur sonne, avec « Vu » ; la colonne du parcours garde son compte d'étapes.

Gardé aussi : « à relire » sur une tuile de l'accueil (l'état change la confiance qu'on lui donne) ; « Recherche » dans la barre latérale de
l'iPad ; « Dans… » de « Créer » seulement quand il y a plusieurs bibliothèques.

Défaut corrigé au passage : sur une tuile en lecture seule, VoiceOver proposait encore « Remettre à zéro ».

## A2054 — Le titre d'un lieu sur la ligne de ses boutons

Demande de l'auteur (31/12) : trop de vide au-dessus du titre d'Accueil, Bibliothèques, Suivi et Moi.

**D'où il venait.** De la barre de navigation : elle gardait sa ligne au-dessus du titre, vide (Accueil, Moi) ou avec ses seuls
boutons (Bibliothèques, Suivi).

- `titreDeLieu` (Theme.swift) : le grand titre du système dans la barre même (`toolbarTitleDisplayMode(.inlineLarge)`), à gauche, les
  boutons à droite. Le logo de l'accueil (iPhone) y passe aussi, sans verre : ce n'est pas un bouton. Le titre n'est plus écrit deux fois.
- Aux tailles de texte d'accessibilité, le titre reprend sa ligne sous les boutons : à côté d'eux, il n'y tiendrait pas entier.
- iPad : les quatre lieux font comme Bibliothèques le faisait déjà. Mac : rien ne change.
- Les pages ouvertes depuis un lieu gardent leur titre sous la barre : le bouton de retour en occupe la gauche.
- Après mesure (iPhone, iPad) : une seule bibliothèque est elle aussi un lieu, sans « Vous seul » sous son titre ; une liste commence
  à 8 pt sous le titre (`hautDeLieu`), le système en laissait 47 ; sur iPad, la page ouverte à côté de « Moi » a son titre sur la même ligne.

## A2055 — Le compte rendu de session se lit

Demande de l'auteur (31/12) : « pas assez lisible », en s'inspirant de la PWA. Maquette validée le même jour (arrêt cardiaque fictif).

**À l'écran** (`PageCompteRendu`)
- Le bilan d'abord : la durée en grand, « de … à … », puis les compteurs (quatre au plus, zéro compris).
- « En un coup d'œil » : la frise d'A700, que l'app native n'avait pas. Un couloir par compteur, les heures notées, les complications (carré
  ambre), et en gris la période qui va de l'arrêt du cycle à sa reprise, sous le mot de l'auteur (« RACS »). Graduations rondes, à leur place vraie.
- La chronologie en deux colonnes au lieu de quatre : l'heure et le temps depuis le début, puis l'action. L'écart devient une phrase (« 2:04 après
  le précédent », « 4:14 après « RACS » »). Une complication y est à son heure ; sa section à part disparaît.
- Les étapes par bloc, la réponse attendue dessous. Les compteurs que le bilan dit déjà ne sont pas redits.
- « Enregistrer… » au pouce sur iPhone, dans la barre en large ; deux colonnes à partir de 900 pt.

**Sur papier** (`PapierCompteRendu`) : corps fixes, tableau à quatre colonnes (« Depuis le début », « Depuis le précédent »), étapes par deux
blocs de front.

**Ce qui ne change pas** : les heures, leur ordre, les libellés entiers des compteurs, les repères annulés (barrés, avec l'heure). A700 tient : la frise
recopie, aucune cible, aucune moyenne, aucun écart coloré. `chronologie` porte désormais les complications (`complication`, `pendant`).

**Corrigé après le premier essai sur iPhone (31/12/2026).** `motsEntiers` MESURE une police, il ne la pose pas : il faut
`.font(…)` devant, sinon le corps par défaut s'affiche. Papier : la durée garde sa largeur, les comptes se partagent le reste ;
la colonne de l'heure se mesure sur l'heure en gras ; un filet d'un demi-point se dessine dans un cadre d'un point
(`FiletPapier`), sinon l'arrondi l'efface ; un titre reste avec son contenu (`tenuAuSuivant`, attaches dessinées dans la seule
image qui choisit les coupes). « RACS » et « Nouvel arrêt » qui se suivent font une seule bande.

## A2056 — Dans une grande fenêtre, un lieu garde une colonne

Audit de mise en page Mac et iPad (31/12/2026), 24 défauts ; corrections approuvées par l'auteur le même jour, pour le build suivant.

**Ce qui n'allait pas.** L'app installée sur le Mac est celle de l'iPad. Au-delà d'un iPad 13 pouces couché (page de 1 096 pt), les cartes
d'un lieu s'étiraient sur 1 550 pt ; celles de l'accueil restaient à 1 100, à 241 pt de leur titre ; les pages de « Moi » faisaient 1 190 pt.

- `colonneDeLieu` (Theme.swift) : 1 100 pt au plus, centrés, pour Accueil, Bibliothèques, Suivi et la recherche. Posé AUTOUR de la
  `NavigationStack` : le titre, les boutons et le champ suivent les cartes. Un vrai cadre : la marge de zone sûre
  essayée d'abord n'atteignait ni la barre ni les listes (vu en capture). Un élément ouvert à côté de la liste reprend toute la largeur.
- « Moi » : la liste reste à gauche (360), la page à sa droite fait 880 pt au plus.
- « Tout · Aides · Protocoles » : 480 pt au plus, le filtre à côté.
- iPad debout : les onglets en haut au lancement, la barre latérale à un toucher (elle recouvrait la page). Couché et sur un Mac, elle reste
  ouverte d'office, avec les collections.
- « Les listes et l'accueil vont au bord de la page » (plus haut) tient sur tous les iPad : aucune page n'y dépasse 1 100 pt.
- **Moi** : la valeur de « Données » est un nombre seul (« 14 éléments » était tronqué).
- **Éditeurs** : un seul bord gauche par colonne ; une étape nue est centrée sur sa rangée ; le sommaire et le plan s'effacent en bas (`finFondue`)
  au lieu de couper une ligne ; en large, « Ajouter » prend la largeur du texte (bouton plein ; en contour quand « Terminer » est en haut, A2240).
- **Conduite plein écran** : dans la colonne de 1 100 pt ; le temps du cycle à 76 pt, le compte d'un geste à 38, des cartes basses dont le bouton
  (44 pt au moins) est à droite du compte, à sa largeur ; les boutons du cycle font 360 pt au plus. **Forme refusée par l'auteur** (« beaucoup trop
  gros les boutons etc ») : cartes étirées jusqu'en bas, compte à 132 pt, boutons de 88. « Ajouter pour cette session » (Minuteur, Compteur) y est
  aussi, sur une ligne de 48 pt sous les minuteurs, sauf en lecture seule : il n'existait que dans le panneau (demande de l'auteur, 01/01/2027).
- **Rejoindre** : la feuille s'arrête à son contenu. **Accueil** : l'état suit la catégorie sur sa ligne, marge de 20 en large.
- **Tableau d'un protocole** : la carte prend la largeur du tableau. **Bandeau de session** : verre teinté, la page s'efface dessous. En large, il est
  SOUS la page et non par-dessus : il couvrait « Démarrer » sur un iPad debout.

**Version macOS** (défauts lus dans le code) : la session, les éditeurs et la vue d'ensemble s'ouvrent à la taille de la fenêtre
(`fenetreEntiere`), la Conduite sur place comme sur iPad ; fenêtre de 900 × 640 au moins ; une échelle de bureau pour les textes courants, les rangées
et les boutons (`Mesure`), l'étape et le titre d'un bloc gardés à 20 et 22 ; un seul titre d'Accueil ; la marque et « Nouvelle collection » dans la
barre latérale.

**Le voile de la barre** (iPad et Mac, `Voile`, `BordDeBarre`) : dès que la page défile, un voile translucide et son filet vont de la barre
latérale au bord droit de la fenêtre ; les cartes restent dans leur colonne. Celui d'iOS s'arrêtait à la colonne de 1 100 pt, en plein milieu
de la page. **Formes refusées par l'auteur** (01/01/2027) : le voile à la largeur de la colonne ; plus de voile du tout.

**L'app de l'iPad ouverte sur un Mac** (`SurMac`, retours de l'auteur, 01/01/2027) : « △ S'exercer » est écrit en entier (la barre n'y gardait que le
triangle) ; la taille du texte de l'app agit, par un facteur (`EchelleTexte`), car macOS ignore les crans d'iOS ; la changer ne referme plus la page
Affichage. **Non corrigé** : le bouton du système qui change la barre latérale en onglets, et la ramène à moitié dessinée un instant ; rien de
documenté ne le retire d'un `TabView` adaptable. Vérifié sur un iPad où ce mode est simulé, pas sur un Mac.

**Une seule pile de navigation dans une fenêtre du Mac** : « Moi » et les bibliothèques y ouvrent leur page sur place, plus à côté de la liste. À deux
piles, l'app se figeait en ouvrant Moi › Données (reproduit à 1 100 et à 1 440 pt). L'iPad, et l'app de l'iPad sur un Mac, gardent leurs deux colonnes.

**Gardé** : la largeur de lecture d'une aide (820) et d'un protocole (738) dans une grande fenêtre.

## A2120 — La première ouverture : ce que fait l'app et pour qui, puis pourquoi elle demande à sonner

L'app s'ouvrait sur un accueil déjà rempli, et la question du système tombait aussitôt dessus, sans explication. Deux écrans, sur un appareil neuf
seulement (`Bibliotheque.premierLancement`), une seule fois ; ce qui reste à montrer survit à l'app fermée (`PremiereOuverture`).

1. **Bienvenue et rôle** : l'usage en une phrase, puis quatre faits — outil pour professionnels de santé, l'utilisateur maître du contenu, jamais de
   données patient, hors ligne d'abord. Les choix sont DANS la page, sous les rappels : en grand texte on passe devant eux avant de choisir.
   « Découvrir avec 2 exemples », « Me connecter » (facultatif), « Partir de zéro » (retire les exemples intacts, jamais une aide touchée), « Rejoindre
   une session » (le code tout de suite ; les autorisations viennent quand la session suivie se referme).
2. **Les autorisations** : la raison, un seul bouton « Continuer », puis les deux demandes du système (notifications, alarmes). Elles ne se posent plus
   au lancement sur un appareil neuf ; un appareil déjà installé ne change pas. Sur Mac, les notifications seules, et l'app n'attend pas la réponse
   (c'est une bannière, qu'on peut laisser).

Une invitation touchée sur un appareil neuf mène au code ; un autre lien attend l'accueil. App réinstallée, compte resté au trousseau : les
autorisations seules. Une bibliothèque vide propose « Ajouter les 2 exemples ». Le rôle se relit en entier dans Moi, « Rôle et limites », avec « Ni
diagnostic, ni calcul de dose » : un seul texte (`RoleApp`).

Formes refusées ou écartées par l'auteur, sur maquette : trois écrans ; « demandez un avis médical » (c'est un outil de professionnel : « l'avis d'un
confrère ») ; « tout reste sur cet appareil » sans dire « sauf si vous vous connectez ». Écartés par les règles d'Apple : « Plus tard » ou
« Autoriser » sur la page qui précède une demande. Essais : `EssaisPremiereOuverture` (`-essaiBienvenue`) ; les autres passent la bienvenue.

## A2138 — Les PDF d'un protocole avant son texte

V : « sur un très long protocole devoir scroller tout en bas c'est galère ». Les documents joints, ajoutés par A2043 avec « Voir aussi » et
« Références », s'étaient rangés avec eux, en fin de page : aucune décision ne le voulait, et la PWA les montre avant le texte. Ils y sont
maintenant aussi (`documentsJoints`, après les puces de section). « Voir aussi » et « Références » restent à la fin, comme dans la PWA.
Témoin : `testDocumentsAvantLeTexte`.

## A2139 — Un PDF se réduit sous la largeur de la page

V : « le bouton moins ne dézoome pas plus que largeur de page ». `LienPDF.zoomer` prenait la largeur ajustée pour plancher. Le zoom va
maintenant de 25 à 400 % de la largeur, comme dans la PWA (`pdfZoom`, `pinchBind`, déjà à 25 %), aux boutons et au pincement : la page
entière, puis plusieurs à la suite. Les bornes suivent la largeur de la vue et la part choisie est gardée quand elle change
(`VuePDFZoom`). Une image, déjà entière à l'écran, garde son plancher. Témoin : `testDocumentsAvantLeTexte` (`temoinZoom`).

## A2141 — Les documents à tout moment, avec leur aperçu

V : « il faut pouvoir y accéder à tout moment et avoir un endroit où les trouver unifié entre pwa et iOS », puis « l'avantage de la pwa, on
avait un petit aperçu du pdf ».

- **L'aperçu** : la rangée d'un document montre sa première page (40 × 52, le haut de la page), son nom, son poids, comme `attListHtml` ; un
  fichier absent le dit, et sa vignette se pose quand il arrive (`RangeePDF`). Elle est dessinée une fois par lancement, hors du fil principal,
  au format affiché (`VignettesPDF`) : rien n'est refait au défilement. Mêmes rangées pour un protocole et pour une aide.
- **Le trombone** : dans la barre d'un protocole, à gauche de « ⋯ », avec le nombre de documents (`BoutonDocuments`). Un seul document s'ouvre
  tout de suite ; plusieurs ouvrent la liste, avec les mêmes aperçus. Sans document, pas de trombone. Au téléphone, « Modifier » est un crayon.
- **Une aide** : « Documents » dans son menu ⋯, avant la session et pendant (`MenuDocuments`). En session, rien ne s'ajoute à l'écran ; l'app
  n'offrait alors aucun chemin vers les documents.

Forme écartée sur maquette : un bouton « Documents » flottant en bas à droite, qui couvre un coin du texte. Témoin : `testDocumentsATousMoments`.

## A2124 — L'accueil : un même contenu sur iPhone, iPad, Mac et PWA (amende A2040, A2056)

V trouvait l'accueil de l'app « triste » à côté de celui de la PWA, et a demandé le même contenu partout, en gardant la barre latérale translucide du
système. Maquettes validées le 01/01/2027.

1. **L'ordre, partout** : Reprendre, Accès direct (avec son nombre), Collections, Ouvertes récemment, Par catégorie, Sessions. « Récents » et « Sessions
   passées » prennent les mots de la PWA ; la rangée « À faire » part (son nombre est à côté de « Suivi »).
2. **En large** : une recherche et « ＋ Créer » en tête (le champ est une porte vers la recherche, curseur dedans) ; « Reprendre » en cartes côte à côte,
   brouillon compris ; les collections et les éléments récents sur une même ligne. Les colonnes suivent la largeur de la PAGE, pas l'appareil.
3. **Par catégorie** : par NOM, toutes bibliothèques réunies, et seulement si l'écran ne montre pas déjà tout (A1150, A1367) —
   `Catalogue.categoriesParNom`, `elements(categorieNommee:)`, `ListeCategorie`.
4. **Une tuile** porte son étoile, sa catégorie et sa date de validation (« Validée 09/2026 ») ; au téléphone, pas d'étoile : elle coupait le titre ; une carte de l'accueil a un bord fin (`workLine`).
5. **Rien encore** : un dessin, « Commencez votre bibliothèque », trois portes (Créer, Importer un fichier, Ajouter les 2 exemples), puis « Vous avez déjà
   un compte ? ». « Sessions » ferme la page, là aussi : on peut rejoindre un collègue sans rien avoir. Deux éléments au plus et aucune collection : les portes restent, sous « Faites-en votre bibliothèque ».

La nuit, la sélection de la barre latérale prend `actColonne` (#3F78BE) : le texte blanc du système y est à 4,5:1, contre 2,1:1 sur
`act` ; les pages gardent `act`.

Formes écartées : une barre latérale opaque aux couleurs de la PWA ; la sélection bleu pâle dans la barre translucide (essayée de trois façons le
01/01/2027 : le système garde le texte sélectionné en blanc, illisible) ; les collections en tuiles (elles doublaient l'Accès direct).

## A2136 — La page d'un protocole se pose par tranches ; la liste de gauche se masque

V, sur iPad Pro 11 pouces et sur iPhone : « ça saccade à la lecture du protocole », « les animations d'affichage masquages barre latérale
lag », « pourquoi on ne peut pas masquer la barre à gauche ? ».

- **La lecture** : le texte était posé d'un coup, et l'app s'arrêtait à l'ouverture. Il se pose par tranches de six blocs
  (`ReperesLecture.Pose`) : de quoi remplir l'écran, puis la suite pendant qu'on lit ; une tranche posée n'est pas refaite
  (`TexteRedigeVue: Equatable`). Aller à une section pose d'abord jusqu'à elle. Le texte est découpé une fois (`BlocsLus`).
- **La barre** : la largeur de la page, le nom passé dessous et la section lue sont dans `EtatBarre`, lu par le seul titre et le sommaire.
  Dans l'état de la page, chaque image de l'ouverture de la barre latérale refaisait tout le texte.
- **Un média** calcule sa hauteur à la pose (`CadreMedia` en `Layout`), sans mesure gardée.
- **« Masquer la liste »** : un bouton à côté de la croix ; la lecture prend toute la page, comme dans la PWA. La liste garde sa place et ses
  filtres, elle revient quand l'élément se ferme, et le choix est retenu sur l'appareil (`listeMasquee`).
- **Une rangée de liste est UNE vue** (`RangeeDeListe`) : un `if` directement dans un `ForEach` fait fabriquer toutes les rangées pour les compter
  (même cause qu'A2146). Le choix entre ses formes se fait dedans ; en sélection, ni menu, ni balayage, ni glisser.
- **L'accessoire de la barre d'onglets** n'existe plus que sur iPhone (`AccessoireDuTelephone`).

Forme écartée, mesurée : une pile paresseuse (`LazyVStack`), qui ne garde que les blocs proches de l'écran. La hauteur de la page y est estimée
et change en défilant : 1,4 s de retard sur 5 s de défilement, contre aucun quand tout est posé (iPad Pro 11 simulé).

## A2147 — Un passage de la synchro sans rien de neuf ne redessine rien et n'écrit rien

V : la saccade diminue en mode avion. Toutes les 60 secondes, un passage réécrivait une dizaine de fois l'état de la synchro (`envoi`), que la
liste, la page et la barre latérale lisaient toutes : chaque écriture les redessinait, sur le fil principal.

- **Ce que les vues lisent est à part** : `partagees` et `reflet` (`Bibliotheque`), changés seulement quand leur valeur change. `envoi` n'est
  plus observé. Une vue ne lit jamais `envoi` ; un champ dont une vue a besoin s'ajoute au `Reflet`.
- **`synchro.json`** n'est réécrit que si son contenu a changé depuis la dernière écriture RÉUSSIE (`envoiEcrit`) ; une écriture ratée se refait.
  Rien n'est retardé : les aides et les protocoles sont toujours écrits avant le curseur.
- **Les dates du serveur** se lisent et s'écrivent par le calcul (`Horodatage`), sans `DateFormatter` : un passage en lisait une par élément.

Témoin : `SynchroCalmeTests`.

## A2148 — Les cartes « Reprendre » au dessin de la PWA (amende A2124, A2040)

V trouvait celles de la PWA mieux dessinées. Maquette validée le 01/01/2027 (« Oui, les trois changements »).

1. **Accueil, au téléphone** : une seule entrée, la plus récente, brouillon compris, puis « n autres » (« n lectures » sous un brouillon). Repliée, un
   chevron ; la croix paraît dépliée, ou sur une entrée seule. Icône de 40 pt, tout au milieu de la rangée. En large, les cartes côte à côte restent.
2. **En tête d'un protocole** : la ligne « Reprendre à « … » » est sur bleu doux. Sur un PDF elle flotte et garde le verre.
3. **Sessions en cours** (plusieurs) : la carte sombre d'A590 — durée, bloc en cours, alarme, « Reprendre » plein clair, « Terminer… » en contour ;
   couleurs `sess…`, bord vert la nuit. Une seule session reste portée par le bandeau du bas (A2040).
4. **Relever une lecture** : tant que le texte se pose encore (A2136), le bas de la page n'est pas la fin du texte ; un protocole quitté vite
   n'est plus tenu pour lu jusqu'au bout (`Pose.entiere`).
5. **Un protocole ne se dit qu'une fois** : lu alors qu'il est le brouillon montré, sa lecture s'efface devant lui, comme dans `reprAccueil`.
6. **« Vous étiez ici » reste à l'arrivée** : la bande part après 160 points de lecture, comptés depuis la page arrivée et posée, plus 400 ms après l'ordre de défiler ; sur un appareil lent, le saut d'arrivée la faisait partir aussitôt.

## A2230 — La barre latérale de l'app iPad sur un Mac n'a plus qu'une teinte (rectifie A2056)

Sur le Mac de l'auteur, l'app ouverte est celle de l'iPad. Sa barre latérale gardait en tête une bande plus claire et un filet : le bord de
défilement du système. `scrollEdgeEffectHidden`, posé sur le `TabView` en A2056, n'atteint pas la liste de la barre : il est purgé, et le bord
est retiré sur la liste elle-même (`TeteColonneSansBord`, `UIScrollView.topEdgeEffect`). Vu en capture sur un Mac, avant et après, l'app iPad
y étant convertie en app Mac (Catalyst).

**Non corrigé : la fermeture, dans l'app iPad seulement.** D'après le film de l'auteur, le système change la barre en onglets : ils restent coupés
au bord gauche un instant, puis sautent au centre ; à l'ouverture, un bloc gris vide s'arrête à mi-hauteur. Ce passage n'existe pas dans la
version Mac native, dont la barre glisse sans saut ni bande (filmé sur un Mac). Aucun réglage documenté ne le retire. **Remède** : installer
la version Mac native ; dans TestFlight, c'est le réglage du groupe « Test iPhone and iPad Apps on Apple Silicon Macs » qui propose celle de l'iPad.

## A2240 — Les éditeurs n'ont plus de bouton « Enregistrer » (renverse A2044 et A2046 sur ce point)

L'auteur, le 02/01/2027 : « OK pour le bouton enregistrer ». Une aide et un protocole s'écrivent seuls à la pause de frappe ; le bouton laissait
croire le contraire, et la PWA n'en a pas. Même règle partout.

1. **« ‹ » écrit ce qui attend, puis ferme**, sans question (`BoutonFermerEditeur`, toujours nommé « Fermer »). Il remplace la croix, qui
   demandait « Quitter sans enregistrer ? ». ⌘S part avec le bouton.
2. **Ce qui demande encore** : un titre manquant. Neuf, l'élément se garde en brouillon ou s'oublie ; existant, on revient écrire un titre ou on
   reprend l'ancien (proposé aussi pour une aide, qui n'avait que « Revenir »).
3. **Revenir à l'état d'avant** : ↶ dans la séance, puis « Versions précédentes… », qui garde l'état d'avant chaque séance de modification et
   aussi celui qu'on remplace. « Ne pas garder les changements » est purgé (`rendreOrigine`, aide et protocole).
4. **La page dit où elle en est** : « ✓ Enregistré sur cet appareil » sous le titre, dans les deux éditeurs (le protocole n'avait rien). La ligne
   est toujours là : rien ne bouge à la première frappe.
5. **Défaut corrigé** : fermer un protocole ramené par ↶ à son texte d'ouverture, avant la pause, annulait cette dernière écriture ; le texte
   défait restait enregistré.

**Gardent leur bouton, parce que rien ne s'y enregistre seul** : « Terminer » d'un protocole déjà publié, travaillé à côté de son PDF (lui seul publie,
A2210) ; la note et le texte d'une annotation, l'heure d'un repère, le nom d'une session, une tâche, la veille d'un élément, la clé d'IA ; le compte
rendu, où « Enregistrer… » fait un PDF.

Témoins : `testFermerGardeEtUneVersionRendLEtatDAvant`, `testCreerUnProtocole` (fin du parcours), `lEtatDAvantSeRestaureDUneVersion`,
`lAideDAvantSeRestaureDUneVersion`. Noyau compilé et testé sous Linux (688 tests) ; les vues et les parcours sont
relus seulement, à jouer au build d'après.
