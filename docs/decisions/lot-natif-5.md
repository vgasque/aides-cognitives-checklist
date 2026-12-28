# Lot natif 5 — les protocoles en lecture (A2009)

## A2009 — Le texte rédigé lu par le parseur de la PWA, rendu par l'app native

**Ce qui est décidé.**

1. **Un seul parseur, porté et comparé.** `mdBlocks` et `mdInline` sont portés dans le noyau (`MiniMarkdown`,
   `AidesModele`) et rejoués sur un corpus de la PWA par `natif/outils/vecteurs-markdown.mjs` (`MiniMarkdownTests` :
   19 cas de blocs, 24 cas en ligne, HTML en ligne identique à l'octet). Toutes les bornes viennent avec : 50 000
   caractères (A754), 8 000 lignes, 6 niveaux de liste, 12 colonnes et 200 rangées (A1528), regex linéaires. Le noyau rend
   des BLOCS et un ARBRE en ligne (gras, italique, barré, surligné, code, lien vers une adresse ou vers un document à sa
   page) ; l'app les dessine, elle ne relit jamais le texte elle-même.
2. **Le dessin de la lecture de la PWA** (`TexteRedigeVue`) : `#` à 21/800 avec le filet de 2 px (sauf en tête), `##`
   à 17,5/800, `###` en rubrique de capitales à 13,5 (A723, A828) ; paragraphes à 15 ; listes imbriquées, reprises à leur
   numéro (A1525), lignes de continuation (A1241) ; listes cochables cochées EN MÉMOIRE seulement, remises à zéro quand le
   texte change (comme `state.protoTasks`) ; encadrés typés avec glyphe ET mot (« Alerte », « Attention »,
   « Information », « Confirmation » — jamais une couleur seule, règle 8), la citation neutre à son trait gris ; code,
   filet ; surligné achromatique. Le texte est sélectionnable et n'est jamais coupé.
3. **Médias.** Une image à sa largeur écrite (`{width=…}`, A785) ou à la taille du modèle, alignée (A819), sa place
   réservée à sa proportion (anti-saut), au plus deux tiers d'écran (A727) ; un toucher l'agrandit. Une vidéo montre sa
   vignette et « Lire la vidéo », puis le lecteur du système (AVKit) ; absente, son réceptacle le dit (A781).
4. **Tableaux.** Défilement horizontal à 440 pt au moins ; alignement par colonne ; en-tête vide = pas d'en-tête et
   `<br>` = retour à la ligne (A609) ; parts des colonnes écrites (A786) ; une image seule dans un segment de case est une
   vignette (A755).
5. **Documents.** Un lien `att:ID#pN` ouvre le PDF à sa page (PDFKit), avec son sommaire (signets, deux niveaux) et la
   recherche plein texte surlignée ; un document pas encore sur l'appareil le dit.
6. **Le sommaire d'un protocole** (`#` et `##`) est un menu de la barre qui mène au titre.

**Pas encore** (lots suivants) : la liste dans une case (A788) et la colonne d'en-tête collée (A786) ; la carte
« Reprendre » à la ligne lue (A1540) ; la grille d'images en lecture (`mdGrille`, A755) au-delà de la vignette ;
l'éditeur (lot 6) et l'annotation des PDF (lot 6 bis).
