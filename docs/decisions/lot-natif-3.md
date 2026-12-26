# Lot natif 3 — « Tout voir », le fil, l'aperçu et l'exercice guidé, en natif

## A1533 — « Tout voir » dans l'app native : le plan, le fil et le Schéma vérifiés contre la PWA ; Liste · Page · Schéma, l'aperçu, le pincer, l'exercice guidé

**Contexte.** Lot 3 du plan natif (`natif/PLAN.md`, A1529) : regarder l'aide entière, avant la session comme pendant
(A977-A981), le fil sous la tête de la session (A1206), l'aperçu d'un bloc (A1207), la touche « Bloc n » (A1208), le
pincer (A1218) ; et l'exercice guidé (`GUIDE_ETAPES`, A467, A963), reporté du lot 2.

**Décision.**

1. **Le plan de l'aide est porté nom pour nom** (`AidesMoteur/Plan.swift` = `flowPlan`, A344) : arêtes de retour
   exclues de la post-dominance, convergence d'une décision au plus proche post-dominateur commun à deux options,
   sorties chaînées après le tronc, complications hors du tronc, « ↺ » ou « → » décidé sur le numéro. Son `ordre`
   est la numérotation commune (Liste, Page, Schéma, fil, quai, aperçu).
2. **Le fil est porté nom pour nom** (`Fil.swift` = `filModel`, `instComplete`, `passInfo`) : pastilles du passé,
   boucles de 2 à 4 blocs répétées et complètes, points au-delà des dernières unités, ICI avec son passage,
   « Reprendre n » d'une complication, suite ou choix. L'invariant R6 tient : un passage incomplet ne se resserre
   jamais. Pour « Reprendre n », la session garde désormais l'ancre d'une complication (`Session.ancres`, le
   `cxBack` de la PWA), relue sans perte des sessions enregistrées avant.
3. **Vérifiés contre la PWA.** `natif/outils/vecteurs-fil.mjs` demande `flowPlan`, `filModel` et les rangées du
   Schéma (relues dans `buildFlowSVG`) à la PWA, sur les deux aides d'exemple et cinq graphes construits pour
   éprouver convergence, boucles, sorties et orphelins, et rejoue quatre scénarios de gestes (coches, réponses,
   complication et reprise, boucle complète) en posant l'état vivant comme la session — la complétude d'un passage
   lit le moment des étapes. Les tests Swift exigent les mêmes entrées, dans le même ordre.
4. **Le Schéma** (`Schema.swift`) : niveaux par parcours en largeur, ordre par barycentre des parents, rangées
   centrées, arêtes vers le bas, de retour ou latérales (`flowPlace`, `flowRoute`), mesure d'un bloc au nombre de
   caractères comme la PWA (`flowMeasure`, `wrapText`). L'interface dessine des blocs SwiftUI aux cadres du noyau
   et les arêtes dans un `Canvas` : à angle droit, pleines vers le bas, pointillées et ambrées en retour ; l'intitulé
   de la réponse en pastille. « DÉPART » et « ⚡ À TOUT MOMENT » en bandeau, la complication en contour rouge, jamais
   la couleur seule. Pincer pour zoomer (25 à 400 %), barre « − · % · + · Largeur » (A1078), ajusté à la largeur à
   l'ouverture (A1075). Le routage fin de la PWA (couloirs, anti-chevauchement) n'est pas porté : un couloir par
   retour à droite des blocs qu'il longe.
5. **« Tout voir »** (`ToutVoirView`) : un segmenté Liste · Page · Schéma, la vue retenue par appareil (A978). La
   Liste est le plan indenté, branches sous leur option, renvois qui sautent à leur rangée, ICI et « Fait » en mots ;
   la Page est le document de l'aide (cartouche, quand l'utiliser, blocs et leurs suites, complications, repères),
   imprimable en PDF A4 (`PDFPapier`, partagé avec le compte rendu). Avant la session, une rangée « Tout voir » de
   l'écran d'entrée ; en session, la touche du quai dit « Bloc n » (A1208), et rapprocher deux doigts sur le bloc
   ouvre « Tout voir », les écarter sur la Liste y revient (A1218).
6. **L'aperçu** (`ApercuView`) : toucher une pastille du fil, une rangée de la Liste ou un bloc du Schéma montre ce
   bloc sans commande — « fait », « pas terminé », « passage p/n », « déjà parcouru », « pas encore atteint », les
   cases cochées à ce passage, la réponse donnée. Deux sorties : « Revenir au bloc n », et pour un bloc jamais
   atteint « Aller à ce bloc » (`Session.allerA`). Toute avancée du parcours sur ce bloc le ferme.
7. **L'exercice guidé** (`Guide.swift`) : « Exercice guidé » à côté d'« Exercice » ; une carte sous le fil dit
   l'étape (Démarrer, Cocher, Lire la capsule, Répondre, Une étape à son moment, Ouvrir la revue, Ouvrir une
   complication, Horodater, Terminer), avec les mots de la PWA. Le guide suit la session : une étape se termine
   quand le geste a été fait pour de vrai, ou qu'on la passe ; une étape sans objet pour l'aide est sautée ; rien
   n'est coché à la place de l'utilisateur.

**Ce qui n'est pas fait dans ce lot.** Le routage fin des arêtes du Schéma, les jalons et les réglages de coche
écrits dans ses blocs (A391), la vignette d'image dans le bloc ; la Page reste un document générique, sans les
colonnes de la feuille de la PWA (`svSheetHtml`). Le noyau est testé sous Linux (74 tests) ; **l'interface de ce
lot n'a pas encore été compilée** par Xcode.
