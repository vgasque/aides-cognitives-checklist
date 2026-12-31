# L'app native : les audits d'usage, de dessin et de fluidité (29/12/2026)

Trois audits de l'app native face à la PWA 6.65.0, sur le commit 2a09309 (usage, design, fluidité ; hors Veille, IA,
Apprendre), rangés en cinq lots. Le détail de chaque défaut (fichier, ligne, ce que fait la PWA, correction proposée)
vit dans les rapports d'audit ; ici, ce qui a été décidé et fait, lot par lot. Les numéros U, P et F sont ceux des
rapports (`ux.md`, `design.md`, `fluidite.md`).

## A2031 — Lot 1 : session et données

- **U1, une bibliothèque en lecture seule ne se change pas sur l'appareil** (`canEditFiche`). Le noyau porte
  `ecritDans`, `ecrit`, `modifiables` ; `modifierCommun` ne touche jamais un élément d'une bibliothèque en lecture seule
  (filet : aucun chemin de synchro n'y passe), `supprimer` n'agit que sur les modifiables. Les menus (aide, protocole,
  rangée, contexte) retirent « Modifier », « Ranger dans » et « Supprimer… » et écrivent « Lecture seule dans « … » » ;
  pas de balayage de suppression ; une sélection agit sur les seuls éléments modifiables et la question dit combien sont
  écartés ; les catégories d'une bibliothèque en lecture seule se lisent sans se changer. Sans compte (aucune
  bibliothèque connue), ce qui est sur l'appareil reste à soi.
- **U4, « Dupliquer » et « Restaurer » replient dans Perso** ce qu'on ne peut plus écrire là (`dupToPerso`,
  `trashRestore`) ; la corbeille le dit (« est revenu dans Perso »).
- **U2, un protocole existant dont on a vidé le titre** : « Terminé » ne ferme plus en silence ; « Le titre est vide »
  propose de reprendre l'ancien titre ou de revenir.
- **U3, l'invité d'un partage n'a pas « Fin »** au quai : il sort par « Quitter le partage ». **U23** : la fin d'un
  essai dit « Rien n'est enregistré : c'est un essai. » (la PWA a la même phrase fausse : notée, non corrigée ici).
- **P1-1, la Liste de « Tout voir » écrit la ligne entière** : le geste, sa précision (la dose) en gris, le mot du
  registre au bout, puis double contrôle, « un passage sur N », « +1 … », « lance … » ; une revue a sa rangée.
- **P1-2** : une étape CRITIQUE ou VIGILANCE cochée passe son mot en gris (`li.done .stp-mk`).
- **P1-3, la bande des repères** : sans boîte, un filet ; l'ambre sur le nom (« △ Adrénaline »), l'état en pastille
  (« à faire » bleu, « fait » vert, « à préparer » gris), la posologie en mono 13,5/600, le compte dans le titre.
- **P2-1 et U25, une décision** : la question en 21/800, le titre du bloc en 17,5/700 sous « Décision · bloc n » en
  ambre ; chaque réponse dit où elle mène (« → bloc 3 · Choquable »), une réponse sans suite reste nette et dit « ■ fin ».
- **U5, l'accueil** : une session en cours a sa rangée, « Reprendre » (la session d'un toucher) et « Terminer… » (la
  question de fin) ; **U6** : un seul état par tuile, « Exercice en cours » en exercice.
- **U9, U20, la question de suppression** dit ce qu'elle emporte : la disparition pour les membres d'une bibliothèque,
  la session en cours terminée, les noms (dix au plus) quand ils sont plusieurs, le bon chemin de la corbeille
  (« Moi › Données › Corbeille »). Les comptes rendus restent (la PWA les efface : sa phrase n'est pas reprise).
- **F4** : « Voir la suivante » entoure l'étape d'un anneau bleu de 3 pt, 1,4 s (`.ck-voir`).
- **F5** : de la Conduite à « Fin » ou à « Tout voir », la suite s'ouvre quand la Conduite a fini de se fermer
  (`onDismiss`), plus après un délai fixe de 450 ms.

## A2032 — Lot 2 : la fluidité de la session

- **Le socle** (`Theme.swift`) : `Mouvement` porte l'échelle de la PWA (120, 200, 300 ms, sortie
  `cubic-bezier(.2,.8,.2,1)`, le rebond `pop`) ; `AppuiPWA` (`.appui(échelle)`) est l'état d'appui des boutons de la
  session : un léger assombrissement et un enfoncement (quai .96, cartes .98) ; `EtatAppui` fait de même pour les
  tuiles de la capsule, qui ne sont pas des boutons (lu sur leur appui long, sans le changer). « Réduire les
  animations » est lu : plus d'enfoncement ni de glissement, un fondu de 120 ms.
- **F1** : un bloc neuf entre en glissant de 14 pt (depuis la gauche au retour d'une complication, `cxReturn`), 300 ms ;
  l'ancien part d'un coup — jamais deux blocs l'un sur l'autre ; le haut de page sans animation.
- **F2** : la coche fait le `pop` de la PWA (0,6 → 1,15 → 1, 280 ms), au geste seulement — ni à l'apparition du bloc,
  ni au décochage.
- **F3** : tout ce qui se touche en session s'enfonce sous le doigt (étapes, réponses, « Continuer », quai, Conduite,
  capsule) ; les boutons de la PWA (`BoutonPWA`) animent leur appui.
- **F6** : les horloges battent ensemble : ancrées sur le début de la session, plus sur l'instant où la vue a été faite.
- **F8** : la jauge du cycle descend d'un trait continu (`Jauge`), sa remise à zéro se fait d'un coup.
- **F9** : le compte d'un geste fait le `cnPop` (1 → 1,09 → 1) et un retour haptique au « + n » touché (jamais quand
  le compte change par une étape ou un partage) ; « Horodater » aussi.
- **F10** : « RACS » maintenu se remplit pendant 0,8 s, se vide au relâcher ; un toucher trop bref fait dire
  « maintenir » deux secondes ; un retour haptique de succès.
- **F11** : le point du métronome bat au rythme choisi ; le bord d'une tuile échue bat jusqu'à « Vu » (fixes sous
  « Réduire les animations »).
- **F12** : « Relire à voix haute », « Constaté », « Quitter », le détail d'un repère et l'aperçu « ✓ heure » du quai
  s'ouvrent en 200 ms.
- **Reporté : F7** (la Conduite refaite deux fois par seconde) — il faut sortir le défilement de la `TimelineView` et
  en poser une par carte ; c'est une restructuration de l'écran, à mesurer sur l'appareil avant et après : elle se fera
  quand la série d'essais du Mac pourra la vérifier.

## A2033 — Lot 3 : les protocoles, les PDF, les éditeurs

- **U15, P2-10, P3-4** : une image ou une vidéo d'un protocole prend la largeur réelle de sa colonne (mesurée,
  `CadreMedia`), plus une hauteur calculée pour 700 pt — au téléphone, une image 4:3 réservait 520 pt pour 255
  d'image. La proportion connue réserve toujours la place avant l'arrivée du fichier (anti-saut, A781), plafond de
  520 pt (A727) ; la légende passe à la ligne.
- **U10** : « Annuler » dans la fenêtre « Tableau » demande « Abandonner les modifications du tableau ? » dès qu'elle
  a changé (`mdToolQuit`) ; le balayage est retenu dans ce cas.
- **P2-16** : les outils du tableau sur une ligne qui tient au téléphone : « ＋ Rangée », « ＋ Colonne » et « ⋯ »
  (en-têtes, retraits) ; la ligne entière quand la place le permet (A792). Fond de la page, un filet.
- **U11** : une réponse commencée dans le fil d'une note de PDF reste pour ce fil quand la feuille se ferme (`_ntEb`,
  A1520) ; une note neuve commencée ne se jette pas : « Poser cette note ? » (Poser · Ne pas la poser · Continuer
  d'écrire), balayage retenu.
- **U12** : l'annotation d'un autre ne montre que ce que `annDroit` permet (A1492) : ni couleur, ni épaisseur, ni
  corps, ni texte, ni suppression quand on ne peut pas ; « D'une autre personne » le dit. Pareil dans le fil d'une note.
- **U13** : un saut du sommaire, de la liste des annotations ou de « Reprendre » est une demande neuve (`SautPDF`) :
  la même entrée remène à sa page autant de fois qu'on la touche.
- **U14** : la recherche dans un PDF n'est refaite que si le terme change (« arret » trouvait « arrêt », les chaînes
  n'étant jamais égales, la page sautait à chaque mise à jour) ; elle dit « n sur m occurrences » ou « Aucun résultat »,
  avec ‹ › (`#pdfHlCount`, `#pdfHlPrev`).
- **U16** : le menu ⋯ d'un protocole a ce que celui d'une aide a : Dupliquer, Accès direct, Collection, Ranger dans,
  Lien direct. `dupliquerProtocole` suit `dupToPerso` : la copie en brouillon, dans Perso quand on n'écrit pas dans la
  bibliothèque d'origine — sauf un protocole qui y porte des PDF ou des vidéos, qui n'est pas copié : un fichier
  appartient à un seul espace (A689) et l'app native ne sait pas encore copier un fichier d'un espace à l'autre ;
  une copie aux liens morts serait pire que pas de copie.
- **U24** : le menu ⋯ de l'éditeur de protocole règle « Revérifier tous les » (`reviewEvery`) et ouvre « Documents
  joints » : renommer, retirer (`attFieldsetHtml`) ; retirer un document que le texte cite le dit avant (le lien ne
  mènera plus nulle part, la relecture le signale), sans réécrire le texte.
- **U18** : dans le gestionnaire de catégories, un nom modifié s'enregistre quand le champ est quitté ou la fenêtre
  fermée, plus seulement à Entrée ; une catégorie tapée sans « Ajouter » est créée par « Terminé ».
- **U31** : dans l'éditeur de protocole, la frappe du titre, du code ou de la date fait un seul pas de ↶ par champ et
  par pause (comme l'éditeur d'aide), plus un par lettre.
- **U33** : le métronome et « Revérifier tous les » gardent une valeur venue d'ailleurs (105 / min, 6 mois) au lieu
  d'un choix vide ; la durée d'un minuteur a ses « Durées courantes », à côté du pas à pas.
- **P3-26** : les numéros de décision ne s'affichent plus sous deux réglages.
- **Relecture des lots 1-2** : « Horodater » ne vibre plus une seconde fois quand l'heure notée s'efface ; un toucher
  lent sur « SESSION » ouvre la Conduite, et la tuile ne s'enfonce pas sans porte (iPad en trois colonnes) ; « RACS »
  reste un seul bouton pour VoiceOver, même quand « maintenir » s'affiche.

## A2034 — Lot 4 : la session, la Conduite et « Tout voir » au dessin de la PWA

Les constats de dessin de la session (design.md P2-2 à P2-9, P3-9, P3-10) et d'usage (ux.md U27, U29, U30, U41),
plus quatre points de la relecture du lot 3.

- **P2-2** : les touches du quai à 13,5/800, icône 17, 50 pt de haut ; sur iPad et Mac une rangée de touches à parts
  égales, 48 pt (`#sessionDock .sd-key`).
- **P2-3** : en largeur régulière, la consigne d'une étape à 21/700, sa réponse attendue à 17,5, l'intitulé du bloc à
  24, la case à 40 pt — comme la PWA à partir de 900 px.
- **P3-9** : la carte du bloc a un filet de 1 pt, bleu tant que le bloc demande, vert du fait (`doneLine`) quand ses
  étapes nécessaires sont cochées.
- **P2-4** : la Conduite sur son fond (`--cd-bg` : `--amb-2` le jour, `--amb` la nuit — `Color.Contrat.cdBg`, une
  valeur composée de deux rôles du contrat, pas une couleur neuve), marges de 14, durée en Plex 17,5/600, « Aide »
  13,5/800, temps du cycle 600 serré (−1,2), piste de la jauge `lineStrong`, bouton d'un geste au rayon 14 et à 13,5,
  heure du journal en gris, « ＋ Minuteur » et « ＋ Compteur » en portes tiretées (`.cd-add`).
- **P2-5** : à l'entrée d'une aide, la ligne d'information à 15/500, le code en Plex 15/600, titre serré à −0,48 ;
  « Exercice » à 13,5/800, rayon 14, tireté d'un point. Le mot « exemple » (`readStateHtml`) n'est pas écrit : le noyau
  ne sait pas qu'une aide installée vient des exemples (elle reçoit une identité neuve) — reste ouvert.
- **P2-6** : « Quand l'utiliser » est rangé par la fonction du noyau (`entryGroupes`) comme `entryHtml` : le hors-groupe
  d'abord, titré « Sans groupe » à côté d'un groupe, puis les groupes séparés par « ou », leurs critères en retrait
  derrière un trait de 2 pt, la règle dans une pastille bordée `lineStrong` et dite avec son « parmi m » ; la valeur
  d'un critère à droite en 15/700 (`.ev`), sous le texte quand elle ne tient pas.
- **P2-7** : dans la Liste, le numéro d'un bloc est un carré arrondi gris foncé à chiffre clair (`.pf-n`), bleu pour le
  bloc où l'on est ; l'éclair d'une complication en encre du système, plus en rouge (rien de permanent n'est rouge) ;
  titre 17,5/800 ; le bloc où l'on est sur le bleu doux, une décision sur l'ambre doux.
- **P2-8** : la Page porte « Ne pas oublier » (★) en tête, titrée en rouge ; titre en Source Serif 21 ; sur-titre en
  capitales 12/700 avec la catégorie (A1109) ; chaque bloc dans un cadre ; « Quand l'utiliser » et les diagnostics
  différentiels côte à côte quand la largeur le permet ; filets du contrat, fond de travail. La catégorie est passée à
  la vue : le PDF se rend hors de l'environnement de l'app.
- **P2-9** : le Schéma écrit en Manrope à corps fixe (`Font.uiFixe`) — sa géométrie est calculée à la taille écrite ;
  boîtes et étiquettes sur le fond de travail.
- **P3-10** : sur le fil, une décision est un losange de 26 pt ; le badge « ×n » à 11.
- **U27** : la Frise montre de l'avenir — au moins 4 min (ou 20 % du temps écoulé) après maintenant, 30 s après la
  prochaine fois projetée.
- **U29** : en lecture seule, le fil et le métronome de la Conduite ne répondent plus.
- **U30** : une pastille du fil, dans la Conduite, ouvre « Tout voir » au lieu de seulement fermer.
- **U41** : 44 pt touchables pour ‹ et ⋯ de la session, « Tout voir » à l'entrée, « Quitter le guide » et « Plein
  écran » de la colonne de crise (le dessin garde sa taille).
- **Relecture du lot 3** : une aide d'une bibliothèque en lecture seule qui porte des documents ne se duplique plus
  dans Perso (`peutDupliquer`, comme le protocole) ; un message de note qu'on modifiait est gardé si la feuille se ferme ;
  un commentaire remis au-dessus de la fonction qu'il décrit.
- **Rectificatif, relecture du lot 4** : à 13,5/800 le quai coupait des mots (« Bronchospasme » sur 393 pt,
  « Horodater · 3 » sur iPad). Des crans comme `lbl-fit` : la complication garde son mot le plus long entier (13,5,
  puis 12, puis deux lignes à 12, puis 11, le plancher) ; au téléphone elle passe la première et les autres touches
  cèdent en passant sur deux lignes, jamais au milieu d'un mot. **Seconde passe** : le cran se choisit pour la
  rangée entière (`ViewThatFits` sur cinq rangées, `Quai.Cran`), sans `layoutPriority` — avec `maxWidth: .infinity`,
  la priorité donnait le minimum de 44 pt aux autres touches (complication illisible sur iPad, « Tout voir » toujours
  sur deux lignes au téléphone). Coupure à l'espace qui équilibre les deux lignes (`deuxLignes`). Sur la Page, les deux colonnes jugées sur une largeur idéale de 300 ;
  un critère qui porte une valeur garde son registre et son double contrôle.

## A2035 — Lot 5 : l'accueil, la Bibliothèque, Moi et les communs

- **P2-12** (seul dans son commit, il touche tous les boutons) : `BoutonPWA` prend la forme du `.btn` du contrat —
  rayon 12 (`btnR`), 44 pt (`btnH`), 15/700, marge 16 (`btnPx`), bord `--btn-bd` ; petit, 40 pt (`btnHS`) à 13,5.
  Les pilules ne restent qu'en haut d'une page : `.pwaPage` (`.pg-btn`, 40 pt, 15/600), d'abord « Sélectionner » de
  la Bibliothèque.
- **P2-11** : plus de boutons du système à côté de ceux de la PWA pour le même rôle — « Refuser · Approuver »,
  « Refuser · Créer » d'Administration en `.pwaContour` / `.pwaPlein` petits, « Fermer » d'un partage retiré, les outils
  du tableau, « Corriger » de la relecture, la barre du texte sélectionné d'un PDF (sur `work`, un filet) ; les cases
  de la grille d'un tableau en champs de la PWA (`champPWA` : `fieldBg`, `fieldBd`, `fieldR`).
- **P2-13** : « ＋ Créer » en pilule blanche bordée de 40 pt, 15/600, à droite de « Sélectionner ».
- **P2-14** : Moi range ses pages dans une carte à filets, sans icône (« Données » n'est plus décalée) ; « Affichage
  et alarmes » dit sa valeur (« auto · 100 % ») ; la valeur d'une rangée de liste en 13,5/600.
- **P2-15** : une matière pour toutes les listes et tous les formulaires — `listePWA()` (fond `amb`) et
  `rangeePWA()` (rangées sur `work`) ; les éditeurs gardent leur forme de liste, voulue, et prennent la matière.
- **P2-17** : toutes les pages sous Moi titrées en petit (`.inline`), comme leur page mère.
- **Rectificatif du quai** : une touche qui s'étire n'a pas de largeur minimale écrite, son minimum est son mot (sur
  iPad debout, des parts égales de 128 laissaient déborder « Bronchospasme ») ; les autres ont la largeur ferme de leur mot.
- **P2-15, suite** : les listes des éditeurs et le gestionnaire de catégories posent aussi `rangeePWA()` (leur forme
  ne change pas) ; une liste à paramètre (`List(libs) { l in … }`) porte le `Group` dans sa fermeture.
- **U7** : une session terminée par erreur se rouvre depuis son compte rendu (« Rouvrir la session »,
  `Bibliotheque.rouvrir`, comme `resumeSession`) — refusé quand l'aide n'existe plus ou qu'une session y vit ; elle
  quitte l'historique sans tombe et y revient sous le même identifiant. Pas depuis l'écran de fin de la session même.
- **U8, U34, U35** : supprimer un compte rendu se confirme en nommant l'aide, le jour et l'heure (« sans corbeille ») ;
  supprimer une collection se confirme ; « Restaurer » est visible sur chaque rangée de la corbeille, et la question
  de suppression s'accorde au nombre.
- **U21** : les dates de validation lisibles (« validée le 12/03/2025 », « validée en 03/2025 »), jamais « 2025-01 ».
- **U28** : « Récents » compte ce qu'il montre (six au plus).
- **U36 à U39** : douze teintes nommées pour VoiceOver ; « ＋ Créer » se dit « Créer » ; une recherche sans filtre dit
  « Aucun élément ne correspond à cette recherche » et propose « Effacer la recherche » ; « bibliothèques partagées »
  accordé, « Versions précédentes », apostrophes courbes.
- **U40** : un export qui échoue le dit, un PDF (compte rendu, Page) qui ne s'écrit pas le dit au lieu d'un sablier ;
  le nom de fichier de la Page passe par `Echange.nomDeFichier` (un « / » dans le code faisait échouer l'écriture).
- **U17** : dans la sélection, une collection où tous les éléments cochés sont déjà se lit « Retirer de « … » », coche
  devant ; le sous-menu s'appelle « Collection ».
- **U19** : le lien « Rechercher » met le curseur dans le champ ; `#bibliotheque=<id>` ouvre cette bibliothèque sur
  ses catégories (`Aiguillage.bibliothequeOuverte`).
- **U22** : « Donner la main » et « Couper » visibles sous chaque participant, avec la phrase qui les explique ; plus
  de balayage qui coupe un accès sans le dire.
- **Relecture de la 3ᵉ partie** : une ligne du serveur ne remet jamais dans l'historique une session rouverte
  (`historiqueRecu` passe l'identifiant d'une session vive — elle aurait été à la fois en cours et terminée) ;
  « Rouvrir » reste actif et dit pourquoi il refuse ; un balayage qui demande confirmation n'a plus le rôle
  destructeur (iOS faisait partir la rangée avant la réponse), la teinte `crit` le marque.
- **P3-1, P3-2** : plus de polices du système — le compte rendu (et son PDF) en Source Serif et Plex Mono, le code du
  texte rédigé et le code court d'un élément en Plex Mono 600, les annotations en Manrope.
- **P3-5** : les matières translucides d'iOS deviennent la matière de travail (`flottantPWA` : `work`, bord, ombre) ;
  le viseur de la caméra garde la sienne.
- **P3-6, P3-7, P3-8** : l'accent `act` à la place d'un `accentColor` non défini ; ⚠ et ⚡ avec leur sélecteur de texte ;
  une collection est un signet partout ; les erreurs de partage disent « △ », « Version illisible » passe à l'ambre.
- **P3-11** : rayons et corps ramenés à l'échelle. **P3-12** : une invitation et une rangée à segmenté passent sous leur
  titre quand elles ne tiennent pas (la barre de l'éditeur d'aide reste à faire). **P3-13** : un seul état vide,
  `CarteVide` (filet tireté `lineStrong`), à la place des `ContentUnavailableView`.
- **F14** : le journal de la Conduite et ses minuteurs glissent quand une ligne part ou arrive.
- **Relevé de fluidité (vidéos de 2a09309)** : `Activity.request` part après la montée de l'écran de session
  (« Démarrer » figeait 0,6 à 0,8 s — cause supposée, à mesurer) ; la carte du cycle garde sa hauteur à « RACS » et
  « Nouvel arrêt » (les deux états superposés, « Reprise » à la place du bouton du cycle) ; « Revenir au bloc n » d'un
  aperçu ouvert depuis « Tout voir » referme aussi « Tout voir » ; « Terminer » maintenu se remplit sous le doigt ;
  le PDF du compte rendu nommé au jour local (A1105), plus en temps universel.

## A2036 — L'alarme vitale en boucle : une heure couverte, et dit quand ce n'est pas le cas

Essai sur iPhone (30/12) : le minuteur vital sonne en silencieux, mais en boucle il « bugue un peu ». Lu dans
`Alarmes.swift` : huit échéances au plus par minuteur, puis silence total (alarmes et notifications), sans un mot ;
deux poses pouvaient se croiser pendant les `await` et une pose tardive sonner par-dessus l'app revenue ; aucune tâche
d'arrière-plan ; « Arrêter » ne faisait rien dans la session.

- **Le plan vit dans le noyau** (`PlanAlarmes`, éprouvé : une heure couverte, deux sessions, limite atteinte, pause,
  relance) : les échéances des cycles en marche jusqu'à 3 h, chacune sous une clé stable « session|minuteur|cycle » ;
  les vitales aux alarmes du système (60 au plus, ou la limite apprise d'un refus `maximumLimitReached`), le reste aux
  notifications (60, le système en garde 64), les plus proches d'abord, toutes sessions confondues ; un signal d'avant
  seulement si son échéance est posée.
- **L'app ne se tait jamais sans prévenir** : la dernière échéance couverte d'un cycle qui boucle porte « Dernière
  alarme programmée : rouvrez l'app » ; l'écran de session dit « les alarmes sont programmées jusqu'à HH:MM » seulement
  si l'heure visée n'est pas couverte.
- **Une pose à la fois** : chaîne et jeton de génération, relu après chaque `await` ; une alarme posée par une pose
  dépassée est retirée aussitôt. Chaque pose a sa tâche d'arrière-plan. Les alarmes sont tenues par échéance (`posees`) :
  une relance repose la seule échéance qui a changé, sans tout retirer.
- **« Arrêter »** (`ArreterAlarmeVitale`, `LiveActivityIntent`, sans ouvrir l'app) : l'échéance est marquée « Vu »
  (`acquitter`), toute autre alarme qui sonnerait se tait, la réserve est complétée. Le système ne lance pas toujours
  l'intention (alarme écartée d'un glissement, signalé sur les forums d'Apple) : la réserve d'une heure ne dépend pas d'elle.
- **Une seule sonne à la fois** : quand l'échéance suivante du même minuteur arrive, l'alarme précédente encore posée
  est retirée — à chaque pose, et à chaque échéance quand l'app tourne en arrière-plan (métronome). App suspendue,
  AlarmKit n'offre pas d'arrêt automatique d'une alarme `.alarm` : elle sonne jusqu'à « Arrêter », et la suivante
  arrive par-dessus.
- Gardé : l'alarme à heure fixe (le mode minuteur d'AlarmKit exige « Répéter » à chaque cycle). Aucune demande
  d'alertes critiques à Apple.

## A2052 — La protection au repos : un iPhone verrouillé ne perd plus rien

Lu dans le code par le fil Xcode (30/12, non reproduit : le simulateur n'a pas la protection des fichiers). Tout
s'écrivait en `completeFileProtection` (classe A) avec `try?` : verrouillé, rien ne se lisait ni ne s'écrivait. Un geste
fait sur l'écran verrouillé (« Arrêter » d'une alarme vitale) n'était pas enregistré, sans un mot ; une app relancée
verrouillée partait d'une bibliothèque vide (aides « illisibles », sessions vides) et la première écriture après le
déverrouillage écrasait les vrais fichiers. `sessions.json`, `historique.json` et les préférences n'avaient même pas
le filet de la mise de côté.

- **Classe C partout** (`completeFileProtectionUntilFirstUserAuthentication`) : chiffré tant que l'appareil n'a pas été
  déverrouillé une fois depuis son démarrage, lisible ensuite, verrouillé compris. Une seule porte, `Disque`
  (`DisqueFichiers`) : aides, protocoles, sessions, historique, préférences, annotations, documents et vidéos. La classe
  est remise au lancement sur les fichiers déjà là (`proteger`).
- **Un fichier présent mais illisible n'est jamais réécrit tant qu'il n'a pas été relu** (`bloques`) : ni exemples
  réinstallés, ni réglages par défaut, ni calque d'annotations vide par-dessus. « Bloqué » n'est pas « illisible » :
  rien n'est mis de côté. `relire()` le relit au déverrouillage (`protectedDataDidBecomeAvailable`) et au retour au
  premier plan ; ce qui a été fait pendant le blocage n'est pas perdu (sessions et historique fusionnés, la mémoire gagne
  pour une même aide).
- **Une écriture qui échoue se retient** (`ecrituresRetenues`, le dernier état de chaque fichier), se rejoue au
  `relire()` et se dit une fois par épisode (`alerteEcriture`, puis `alerteVue()`) : l'app la montre hors session, sans
  fenêtre (règle 11).
- **Le trousseau verrouillé n'est pas une déconnexion** (`LectureCoffre.verrouille`, `coffreVerrouille`) : l'app
  n'ouvre pas l'espace sans compte à la place de celui du compte, n'efface pas la session gardée, et `relireCoffre()` la
  retrouve au déverrouillage ; l'espace du compte s'ouvre alors (l'espace d'attente n'écrit rien de ce qu'il retenait).
  La classe du trousseau reste `AfterFirstUnlockThisDeviceOnly`.
- Écarté : `UIApplication.isProtectedDataAvailable` comme garde. Il suit la classe A (faux à chaque verrouillage) et
  retiendrait des écritures que la classe C permet ; c'est l'échec de la lecture ou de l'écriture qui décide.
- **Affiché** (à la fusion avec le dessin d'iOS) : sur l'accueil, hors session, là où se dit un fichier illisible — « Déverrouillez
  l'appareil pour retrouver vos aides » au lieu d'une bibliothèque vide (et dans la bibliothèque), les écritures retenues avec une croix
  pour les masquer. Tant que les aides ou les protocoles ne sont pas relus, rien ne s'y crée, ne s'y importe ni ne s'y duplique
  (`aidesFermees`, `protocolesFermes`, `DisqueFerme`), la synchro attend (`attendLeDisque` : son curseur avancerait sur des lignes
  non écrites), et l'éditeur d'aide ne dit « Enregistré » que si l'écriture a eu lieu (`aidesEcrites`) — une aide créée pendant le
  blocage disparaissait sans un mot, rejoué au simulateur le 31/12. Au `relire()`, ce qui a été créé
  pendant l'attente (note, tâche, collection, épingle, catégorie, texte commencé, brouillon) s'ajoute à ce que le disque gardait,
  jamais par-dessus ; une note écrite des deux côtés garde ses deux textes. Un fichier absent au `relire()` n'est plus bloqué : au
  premier lancement avant déverrouillage, plus rien ne s'écrivait jusqu'à la fermeture de l'app. Une session reste toujours possible. « Ma signature » passe par `Disque` comme le reste (`laSignatureParLaMemePorte`).
