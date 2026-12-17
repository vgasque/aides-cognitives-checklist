# Journal des modifications

## [6.48.0] — 2026-12-17
Le quatrième audit design corrigé en entier — ses 105 constats, y compris les 17 qui rouvraient une décision écrite — et
un CONTRAT DE DESIGN pour que l'unité du langage tienne d'une version à l'autre (A1314-A1460,
`docs/decisions/lot-v6-48.md`). Rien à faire sur le serveur ; rien ne change dans le modèle.

- **Session** : le registre se lit en mot (CRITIQUE, VIGILANCE) et la case critique a sa forme ; un minuteur qu'un geste
  relance se tait dans la capsule ; plus de césure en plein mot ; quai et feuille du quai opaques, le voile du quai à
  toutes les largeurs ; « Reprendre » en contour tant que la complication n'est pas traitée ; aucun libellé de la
  Conduite ne dépend d'une ellipse ; au téléphone, « Tout voir » sans le fil (+160 px, loupe au bout du segmenté, zoom
  flottant au-dessus du quai — amende A1206 § 5) ; un vocabulaire d'appui sous le doigt et un anneau de focus commun ;
  dix styles de texte au lieu de 26 à 42 par écran ; l'échéance de revérification se voit à l'ouverture.
- **Matière** : une rampe de gris à neuf pas par thème, quatre niveaux d'élévation, un seul dessin de carte (un filet la
  nuit), le verre opaque en session et assumé à 80 % sur les onglets, une feuille du bas qui arrive du bas et une fenêtre
  qui sort, des rayons concentriques, un plancher de survol mesuré, la nuit plus lisible (vert, sélection, catégories).
- **Accueil** : une grammaire de l'espace (`--card-pad`, `--gap-*`, `--row-h`) appliquée à tous les écrans de lieu, des
  tuiles à hauteur égale dont la méta tient une chose par ligne, les collections en tuiles au bureau, les filtres du
  catalogue sur une rangée qui défile, l'état ordinaire qui se tait, un « · » qui ne finit ni ne commence une ligne.
- **Éditeurs et documents** : le texte d'un protocole a une mesure et l'éditeur écrit à la largeur de la lecture ; liens,
  surligné, sources en bloc du document ; « Supprimer » neutre au repos ; le compte rendu et le protocole imprimé sur un
  même papier, à pied paginé ; le vrai logo au premier lancement ; **l'icône prend le bleu de l'application** (sur
  iPhone, elle ne change qu'en réinstallant l'application sur l'écran d'accueil).
- **Moi, Suivi, Administration** : « Moi » en deux volets au bureau, « Affichage et alarmes » en une carte, la
  synchronisation en interrupteur, les membres d'une bibliothèque en liste groupée, « Veille et IA » et Administration ›
  IA sans mot d'informaticien, la voix des messages (le soignant, pas le logiciel), chaque fenêtre à sa largeur.
- **Signes** : tout pictogramme est un tracé, plus jamais un caractère (`check-icons`) ; les polices embarquées portent
  les signes cliniques (re-découpées, nouveau cache) ; la croix dessinée ; les chiffres d'un compte qui change
  tabulaires ; trois familles à emploi gardé (la serif pour la marque et le document, le mono pour les valeurs) ; 11 et
  12 px ne font plus qu'un cran.
- **Le contrat de design** (`design/contrat.mjs`, règle 16 d'`AGENTS.md`) : primitives → rôles → composants, échelles
  fermées déclarées une fois ; `:root` et le sombre vérifiés contre lui (`check-contrat`, `node design/contrat-sync.mjs`) ;
  les garde-fous lisent leurs échelles dans le contrat ; `check-composants` (un composant dessiné une fois, ses états
  écrits, cliquets dans `design/cliquets.json`) ; `design/LANGAGE.md` généré ; douze captures de référence liées à son
  empreinte (`node design/reference.mjs`). Une refonte totale réécrit les valeurs du contrat, les contrôles restent.
  35 garde-fous au lieu de 33.
- **À arbitrer par l'auteur** : le vert de nuit `#6fd596` (A1336) ; la porte « ＋ Ajouter » en matière de page (A1380,
  amende A446) ; le nom du minuteur prêt en capitales qui peut encore s'ellipser (A1314) et la bande de la capsule sur
  tablette (A1323, deux formes à dessiner) ; la sortie animée des menus `.popmenu` non faite (A1342, demande de changer
  leur repérage partout).
- **Vérifications** : `npm run check` (35), `npm test` 2 367/2 367 et passe d'audit complète verte sur Chromium. WebKit
  non joué dans cet environnement. Polices re-découpées : le test hors ligne sur un appareil DÉJÀ installé reste à faire
  (règle 13).

## [6.47.0] — 2026-12-16
Les critères d'entrée au doigt, en lot et au clavier (A1307-A1313, `docs/decisions/lot-v6-47.md`), à la suite de
l'audit d'ergonomie des critères (téléphone, tablette, bureau). Rien à faire sur le serveur ; rien ne change dans le
modèle.

- **Bug corrigé — le premier clic compte** : avec un critère en cours de frappe, « ＋ Ajouter un critère », « ＋ Ajouter
  un groupe « ou » », « Dégrouper » et « Tout dégrouper » perdaient leur premier clic (la rangée refermait ses outils et
  le bouton remontait sous le pointeur).
- **Bug corrigé — déplacer au doigt** : pendant un déplacement, toucher le texte d'un critère vise la destination
  (« Poser ici ») ; à la souris, il pose. Le champ ne s'ouvre plus sous le doigt.
- **« Déplacer vers… »** : dans les outils d'un critère, un menu des groupes (« Sans groupe », chaque groupe,
  « Nouveau groupe « ou » »). Le « ⋯ » d'un groupe propose « Dégrouper » et « Supprimer le groupe et ses critères ».
- **Sélection** : « Sélectionner » au pied de la liste (ou Maj-clic, ⌘-clic au bureau) ; une case par critère et par
  groupe ; une barre « Grouper · Déplacer vers… · Supprimer ». ↶ annule chaque action.
- **Clavier** : Entrée crée le critère suivant dans le même groupe, ⌫ retire un critère vide ou le recolle, ↑ ↓
  changent de ligne, ⌥↑ ⌥↓ déplacent (un titre emporte son groupe), ⌘Z défait le geste entier.
- **Messages** : une suppression ou un dégroupage dit ce qui part (le critère, la règle du groupe) et que ↶ annule.
- **Lecture** : des critères hors groupe à côté de groupes sont titrés « Sans groupe » (carte, journal, Page).
- **Finitions** : les outils d'un critère sur une ligne (valeur, **B**, Déplacer…, ✕) ; un groupe neuf ne crée plus
  de critère vide ; le retour d'« Essayer » revient à la même hauteur de l'éditeur, section comprise au téléphone.
- **Témoins** : `tests.html` (`entryLignes`, `entryVers`, `entryNomGrp`) ; `audit-doctrine` : le témoin du vol de clic
  focalise désormais un champ AU-DESSUS du bouton (il restait vert sur le défaut), section « v6.47 · A1307-A1313 » au
  toucher réel. Les deux vus rouges, correctif neutralisé. WebKit non joué dans cet environnement.

## [6.46.1] — 2026-12-16
Les groupes de critères se défont et se déplacent (A1306, `docs/decisions/lot-v6-46-1.md`), d'après les retours sur la
v6.46.0. Rien à faire sur le serveur ; rien ne change dans le modèle.

- **Dégrouper** : au pied de chaque groupe, « Dégrouper » à côté de « ＋ Ajouter un critère ». Le groupe part, ses
  critères restent, rangés « Sans groupe ». « Tout dégrouper » rend la liste à plat. ↶ annule. Le ✕ d'un titre de
  groupe dégroupe aussi : il versait les critères dans le groupe d'avant.
- **Déplacer un groupe** l'emporte avec ses critères ; avant, son titre partait seul et ses critères changeaient de
  groupe. Il se pose entre deux groupes, jamais au milieu d'un autre.
- **Déplacer un critère** : chaque destination dit où il tombe : « Sans groupe », « Dans « … » · en tête », « … · en
  fin ». C'est vrai au toucher comme au glisser.
- **Ajouter un critère dans un groupe** : chaque groupe a son « ＋ Ajouter un critère » ; l'ajout général, qui écrivait
  toujours dans le dernier groupe, s'efface tant qu'il y a des groupes.
- **Marges** : la règle du groupe s'aligne sur son titre, à sa largeur ; « ou » et « Sans groupe » sont entre les
  rangées ; le filet du groupe descend jusqu'à son pied.

## [6.46.0] — 2026-12-16
Les critères d'entrée d'une aide se rangent en groupes, à règle dite en mots, et portent une valeur (A1305,
`docs/decisions/lot-v6-46.md`), à la suite de l'audit des critères d'entrée (scores, tableaux, listes). Rien à faire
sur le serveur ; aucun champ ne part (un champ `grp` s'ajoute).

- **Groupes** : dans l'éditeur, « ＋ Grouper les critères », puis « ＋ Ajouter un groupe « ou » ». Chaque groupe a un
  titre facultatif et une règle choisie dans une liste fermée : « Tous », « Un seul suffit », « Au moins n parmi m »,
  « Selon la tranche », « Score » (avec le seuil écrit par l'auteur). Deux groupes à la suite se lisent « ou ». Un seul
  niveau.
- **Une valeur à droite** : un critère peut porter un seuil ou des points (« PAS < 90 mmHg ou −30 % »), alignés à
  droite en lecture, sur la Page et dans l'éditeur.
- **L'app recopie, elle ne calcule rien** : les critères ne se cochent pas, aucun total, aucun « rempli ». Paragraphe
  ajouté au § 2 réglementaire (`docs/deploiement-et-conformite.md`), écrit avant le code.
- **Bugs corrigés** : le compte de « Quand l'utiliser » (et du journal, et du sommaire de l'éditeur) comptait les
  intertitres comme des critères ; la Page imprimait une case devant un intertitre (« ET », « OU »).
- **L'IA** : le prompt décrit les groupes (`{"groupe", "regle", "n", "seuil"}` dans `confirmation`) et ne se contredit
  plus (« un critère cochable par ligne » alors qu'on ne coche pas) ; l'import les lit par `migrate`.
- **L'aide d'exemple « Anaphylaxie »** prend les critères WAO 2020 : deux groupes, « ou », la valeur d'hypotension.
- **Mis de côté, à la demande de l'auteur : le score calculé** (cocher des critères pour obtenir un total). Il ferait
  de l'app un dispositif médical (règle 11 du MDR, classe IIa au moins) ; la piste de l'article 5.5 (fabrication en
  interne) est notée, à évaluer avant tout code.
- **Témoins** : `tests.html` (`entryGrpSan`, `entryGroupes`, `entryOf`, `entryRegleTxt`, `entryLignes`, aller-retour
  par `migrate`) ; `audit-prompt` (le prompt décrit les groupes, sa forme passe `migrate`) ; section « CHAPEAU »
  d'`audit-doctrine` tenue (les gestes à retenir restent au-dessus de « Démarrer » à 390 × 844).
- **Non vérifié** : WebKit (absent du poste), un vrai iPhone ; la CI joue WebKit.
## [6.45.10] — 2026-12-16
La veille ne perd plus de parutions quand on ajoute un protocole ou une aide (A1304,
`docs/decisions/lot-v6-45-10.md`). Rien à faire sur le serveur ; aucun champ du modèle ne change.

- **Bug corrigé** : ajouter un élément à une bibliothèque pouvait faire disparaître les parutions d'un protocole
  qu'on n'avait pas touché. Quand deux éléments trouvaient le même terme MeSH, la borne « voisin » le retirait aux
  DEUX : aucun ne le suivait plus, et la recherche du protocole existant changeait.
- **Désormais** : un même terme reste à l'élément qui le suit depuis le plus longtemps ; le nouveau dit « déjà suivi
  par … ». Un terme plus large que celui d'un voisin s'efface toujours (découpage d'A1044 inchangé). Les éléments
  déjà touchés retrouvent leur terme à la prochaine lecture de la veille.
- **Bug corrigé** : une parution lue, à confronter, écartée ou mise en avant ne disparaît plus quand la recherche de
  son élément change ; elle reste citée (20 au plus), comme celles de la HAS et de la SFMU.

## [6.45.9] — 2026-12-16
Prendre un bloc pour le déplacer ne fait plus bouger la page (A1305, `docs/decisions/lot-v6-45-9.md`). Rien à faire sur
le serveur ; aucun champ du modèle ne change.

- **Bug corrigé** : au bureau et sur tablette, en déplaçant un bloc d'un protocole ou d'une aide, le bandeau bleu
  « Déplacement » poussait le contenu vers le bas (64 px) tant que le haut de la page était à l'écran — il n'était
  collant qu'une fois la page défilée. Il **flotte** désormais toujours : il ne prend aucune place, se pose sur la
  rangée qui le précède (inerte pendant le déplacement) et reste à 6 px sous l'en-tête quand on défile. Une ombre dit
  qu'il flotte.
- **La marque « ⠿ en déplacement »** se pose sur l'anneau du bloc pris, comme une légende : elle ne pousse plus ce qui
  suit (21 px, 50 px sous un titre).
- **En bas de page**, la page ne raccourcit plus au moment de prendre (la place d'« Ajouter un bloc » est gardée) : le
  contenu ne descend plus de 32 px.
- **Le premier titre d'un protocole** garde sa marge haute en déplacement comme au repos : le document ne monte plus
  de 28 px au moment de prendre.
- **Témoin** : section `audit-doctrine` « A1303 · prendre un bloc ne déplace rien » (protocole en haut, au milieu, en
  bas ; aide en haut de page ; 1280 et 1024 px) — rouge sur la 6.45.8, vert sur la 6.45.9.
- **Non vérifié** : WebKit (absent du poste) et un vrai iPad ; la CI joue WebKit.

## [6.45.8] — 2026-12-16
« Avec votre IA » au téléphone : la feuille défile au lieu de se fermer, et l'aide a le temps de s'écrire après les
questions de l'IA, sans tours de questions sans fin (A1299-A1302, `docs/decisions/lot-v6-45-8.md`). **Serveur à rejouer (`supabase/schema.sql`), PUIS fonction `ia` à
redéployer** (`supabase functions deploy ia`) ; aucun champ du modèle ne change.

- **Bug corrigé** : au téléphone, « Avec votre IA » (et toute feuille du bas dont le contenu défile : « Créer »,
  « Affichage ») se fermait quand on faisait glisser le texte vers le bas pour le remonter, par exemple en répondant aux
  questions de l'IA. Le contrôle « le contenu est en haut » lisait la carte, qui ne défile plus depuis que son corps
  défile seul : il répondait toujours « oui ».
- **Désormais** : une feuille qui défile, ou dont un champ a le focus (clavier ouvert), se tire vers le bas par sa
  tête seule (poignée, titre) ; un glissé dans le contenu fait défiler le contenu. Une feuille courte se tire encore
  de partout ; ✕, le voile, Échap et le retour système ne changent pas.
- **Bug corrigé : « Annulée » après avoir répondu aux questions de l'IA.** Personne n'annulait : l'appareil abandonnait
  au bout de 150 s, et écrire l'aide après les questions prend souvent plus. La fonction `ia` répond désormais tout de
  suite pour une aide, une revue ou un protocole et garde la ligne vivante (un espace toutes les 15 s) ; Claude a
  jusqu'à 380 s, l'appareil attend 400 s. Si le temps est dépassé, la feuille dit « Pas de réponse à temps » et propose
  de raccourcir (une partie des sources, une consigne plus étroite) avant « Réessayer » ; elle ne dit plus « Annulée ».
- **Les questions de l'IA ne tournent plus sans fin** : au 2ᵉ échange, la demande dit d'écrire sans nouvelle question
  et de choisir au plus prudent ce qui reste ouvert (« OK pour tout » le dit toujours dès le 1ᵉʳ). Avant, seul le
  plafond du jour arrêtait une IA qui questionnait encore (A1301).
- **Le nombre de tours se règle** : Administration › Règles › IA de l'établissement › « Tours de questions avant
  d'écrire », de 1 à 5 (2 par défaut), pour tous les comptes. La rangée paraît une fois le schéma rejoué (A1302).
- **Moins de tokens d'un tour à l'autre** : chaque tour renvoie forcément les sources (le fournisseur n'a pas de
  mémoire) ; elles passent désormais en tête de la demande. Chez Claude elles sont marquées pour le cache de prompt —
  un tour dans les 5 minutes les relit au dixième du prix et commence plus vite ; ChatGPT et Gemini mettent ce début
  identique en cache d'eux-mêmes ; Mistral n'annonce pas de cache (A1301).
- **Limite** : la durée d'une fonction Supabase dépend de l'offre — 150 s sur l'offre gratuite, 400 s au-delà. Sur
  l'offre gratuite, une aide qui demande plus de 150 s d'écriture reste hors d'atteinte de l'IA branchée.
- **Témoins** : section `audit-doctrine` « A1299 · feuille du bas qui défile » (rouge sur la 6.45.7, vert sur la
  6.45.8) ; étape 6 de la section A1289 (« Pas de réponse à temps ») ; `npm run test:fn` (la réponse d'une aide part
  avant celle du fournisseur ; sources marquées pour le cache) ; `tests.html` (`iaErrMsg('delai')`, `iaEchangesTxt`,
  `iaEtabNorm`) ; section A898 d'`audit-doctrine` (la rangée des tours).
- **Non vérifié** : WebKit (absent du poste), un vrai iPhone, et la fonction redéployée sur un vrai projet Supabase
  avec un vrai fournisseur ; la CI joue WebKit.

## [6.45.7] — 2026-12-16
Chasse aux bugs du 16/12/2026 : trois défauts reproduits et mesurés avant correction (A1296-A1298,
`docs/decisions/lot-v6-45-7.md`). Rien à faire sur le serveur ; aucun champ du modèle ne change.

- **Une étape gardait ses réglages sans son texte** : dans l'éditeur d'aide, Entrée au tout début d'une étape vidait
  l'étape (qui gardait sa réponse attendue, son niveau, son registre et ses liens) et envoyait son texte, nu, dans une
  étape neuve. L'étape vide naît désormais au-dessus et l'étape reste entière (A1297).
- **Un repère posologique prenait la dose collée** : coller une liste de plusieurs lignes dans une liste de l'aide
  donnait aux lignes collées l'identité des lignes suivantes ; une étape liée au repère de l'amiodarone rappelait
  « DOBUTAMINE : 5 µg/kg/min ». Les lignes collées sont désormais de nouvelles lignes, insérées par identité (A1298).
- **L'historique des sessions au changement d'heure** : le lendemain d'un passage à l'heure d'été ou d'hiver, une
  session de l'avant-veille à 23 h 30 se rangeait sous « Hier », une de la veille à 0 h 30 sous « Cette semaine ». Les
  groupes suivent désormais le calendrier, comme la corbeille (A1296).
- **Témoin** : section `audit-doctrine` « v6.45.7 · A1296-A1298 », 7 contrôles, rouge sur la 6.45.6 (5 échecs), vert
  sur la 6.45.7.
- **Non vérifié** : WebKit (absent du poste) ; la CI le joue.

## [6.45.6] — 2026-12-16
L'alarme d'un minuteur notifie à l'heure quand l'application est en arrière-plan (A1295,
`docs/decisions/lot-v6-45-6.md`). Rien à faire sur le serveur.

- **Bug corrigé** : la notification d'un minuteur échu ne paraissait qu'à la réouverture de l'application, et se
  posait alors sur l'app qu'on venait de rouvrir. Elle naissait du tick de la page, que le navigateur ralentit ou fige
  en arrière-plan.
- **Le service worker tient l'heure** : en passant en arrière-plan, l'app lui confie les échéances à venir (30 min,
  24 au plus) ; il les montre à l'heure, jamais par-dessus une fenêtre visible. Le retour au premier plan les annule.
  Rien ne quitte l'appareil.
- **La page s'arme un réveil unique** sur la prochaine échéance, qui échappe au ralentissement des minuteurs du
  navigateur ; une échéance constatée au réveil d'une page figée ne notifie plus (la capsule et la banderole la
  portent). Une même échéance n'est jamais notifiée deux fois.
- **Limite** : une PWA d'iPhone en arrière-plan est suspendue, worker compris ; seule une notification poussée par un
  serveur (Web Push) la réveillerait — non construit, décision de l'auteur.
- **Non vérifié** : WebKit (absent du poste) ; la CI le joue. Comportement réel en arrière-plan vérifié par sondes
  (visibilité simulée), pas sur un téléphone.

## [6.45.5] — 2026-12-16
L'audit du langage design, quatrième lot : toutes les vues que le premier passage n'avait pas vues — fenêtres,
sous-réglages, Administration, éditeurs, session, Suivi, Apprendre, textes et prompts (A1294,
`docs/decisions/lot-v6-45-5.md`). Rien à faire sur le serveur.

- **Panne corrigée** : dans Moi › Veille et IA, affiché en page, aucun interrupteur ni « Consigne » ne répondait (chaque
  clic ré-affichait la page). Ils répondent ; un témoin le garde.
- **Typographie française partout** : espace insécable dans les guillemets « » (608 endroits), entre un nombre et son
  unité (« 64 % », « 2,4 Mo », « 30 s »), devant un « ? » assemblé ; `check-typo` le garde.
- **Les messages disent quoi** : une erreur nomme l'action (« ⚠ Invitation impossible : … ») ; une suppression nomme
  ce qu'elle supprime (session, compteur, minuteur, compte, membre, note, tâche) ; « la reprendre » pour une aide.
- **Un nom par chose** : « Perso », « compte rendu », « Rechercher », « Séparateur » ; « … » sur les actions qui ouvrent
  une suite ; noms accessibles alignés sur le libellé visible (« Fin », « Moi »).
- **Prompts** : `AI_PROMPT` nomme le vrai champ des complications et écrit « Aide générée par IA » ; une section
  « Sources » d'un protocole compte comme sources citées (la relecture ne dit plus « Aucune source citée »).
- **Intertitres et comptes** : Suivi, Veille, Administration, menus de choix, Connexions temporaires, images d'un
  protocole à 13,5 px demi-gras gris, le compte en nombre nu à droite ; un sur-titre de page ; une étiquette de champ ;
  les notes de groupe en 12 px gris (Suivi, Versions précédentes, fenêtres) ; « Collection vide » ; « Versions
  précédentes » en liste groupée.
- **Contrôles** : une vingtaine de sélecteurs, poignées, onglets de la grille et segments ramenés à 32 · 40 · 44 · 56 px ;
  champs d'Administration à 16 px au doigt ; aucune graisse au-delà de 800.
- **Le rouge à sa place** : plus sur le compte de « Ne pas oublier », l'intertitre « Zone sensible », l'outil
  « Encadré ▾ » ni les lignes retirées d'un diff ; « ≈ Nuance » dans la lecture d'une parution.
- **Débordements** : le temps de la Conduite en Lecture seule tient dans sa carte sur tablette ; la capsule ne rogne plus
  les accents ; « ＋ 1 choc » et « ‹ Bloc CHU » sur une ligne ; menus et rangées d'Administration à la ligne.
- **Atelier d'import** : l'état d'une rangée avec les mots des listes, « △ 1 remarque » en clair ; la demande par
  copier-coller reprend les étapes numérotées de « Créer › avec une IA ».
- **Non vérifié** : WebKit (absent du poste) ; la CI le joue.

## [6.45.4] — 2026-12-15
L'audit du langage design, troisième lot : les formes retardataires (A1293, `docs/decisions/lot-v6-45-4.md`). Rien à
faire sur le serveur.

- **Un chevron pour tout dépliant sans mot** : le sommaire d'un protocole, « En savoir plus », « Plus de réglages »,
  « Pourquoi créer un compte ? », la relecture de l'éditeur, l'aide de la syntaxe et la notice de l'invité écrivaient
  « ▾ », « ▴ » ou « ▸ » en texte, à trois tailles ; ils prennent un chevron dessiné qui tourne à l'ouverture.
- **Une puce de filtre** : 32 px, 13,5 px, pilule, dans la recherche comme dans les Bibliothèques ; la catégorie des
  éditeurs prend la pilule.
- **Des rangées dans Moi** : « Données » (Exporter mes données, Corbeille, Un problème ?) et « Alarmes » (Tester
  l'alarme, Autoriser les notifications) quittent les boutons empilés pour des rangées à icône, comme le reste de Moi.
- **Rangées** du catalogue et de l'Affichage à 15 px demi-gras, 52 px de haut.
- **« Relire à voix haute »** a un seul dessin, la capsule grise du pied de bloc, aussi dans une complication.
- **« Me connecter »** revient à 56 px ; « Aucune étiquette pour l'instant. » et « Personne pour l'instant. » prennent
  la ligne d'état vide commune.
- **Laissé, parce que la doctrine l'a tranché** : deux façons de fermer une fenêtre (deux matières), deux formes d'état
  vide, le pointillé de l'Exercice, le pied « Voir n résultats » des filtres.
- **Non vérifié** : WebKit (absent du poste) ; la CI le joue.

## [6.45.3] — 2026-12-15
L'audit du langage design, deuxième lot : les échelles fermées (A1292, `docs/decisions/lot-v6-45-3.md`). Rien à faire sur
le serveur, aucune forme ne change : les écarts de rendu sont d'une demi-graisse ou de quelques centièmes d'interligne.

- **Graisse** : 500 · 600 · 700 · 800, les seules que la police embarquée possède (il y en avait 13 ; un 400 s'affichait
  déjà en 500, un 560 ou un 620 était arrondi différemment selon la plateforme).
- **Interligne** : six valeurs, 1 · 1,1 · 1,2 · 1,3 · 1,45 · 1,55 (il y en avait 24).
- **Interlettrage** : 0 pour le texte en phrase, .07 em pour les capitales, −.01 et −.02 em pour les grands titres (il y
  en avait 23) ; les codes à saisir, la capsule et la pastille d'importance serrée gardent le leur, mesuré.
- **Corps** : 434 tailles écrites en chiffres (12 px, 13,5 px…) passent par leur token (`--t-meta`, `--t-body`…).
- **Un seul gris pour un contrôle désactivé** (`--op-off`, il y en avait six) et deux ombres nommées (`--shadow-dlg`,
  `--shadow-menu`).
- **A1261 écrit 500 au lieu de 400** pour le Markdown entier : Manrope commence à 500, le rendu est identique.
- **Garde-fou** `check-echelles` ; `npm run check` en compte 33.
- **Non vérifié** : WebKit (absent du poste) ; la CI le joue.

## [6.45.2] — 2026-12-15
L'audit du langage design, premier lot : les règles déjà écrites, appliquées partout (A1291,
`docs/decisions/lot-v6-45-2.md`). Rien à faire sur le serveur.

- **Les intertitres en phrase, partout** (A516, A531) : « Cette semaine », « Veille », « Apprendre », « À faire, dans
  l'ordre », « Participants », « Repères de ce bloc », « Sommaire », « Minuteurs », « Compteurs », « Journal », les
  intertitres d'Administration, des feuilles d'une étape et d'un minuteur, de la revue et de « Créer » avec l'IA : une
  trentaine de capitales espacées reviennent à 13,5 px, graisse 600, gris. Les étiquettes de champ prennent le bas de
  casse partout. Dans une recherche, « Protocole » s'écrit dans la ligne à points.
- **Un dessin par mot d'état** : « Critique », « Vigilance », « En cours », « Ici » au même interlettrage partout.
- **La ligne sous le titre d'un protocole** se lit comme celle d'une aide : code · validation · état, d'un trait, au bord
  du titre (plus de pastilles mono décalées).
- **Les notes sous un groupe** à 12 px, grises, au bord du groupe : « Les résultats restent sur cet appareil. »
  (Apprendre), la note de la veille éteinte et celle du compte ne sont plus centrées.
- **Les comptes d'intertitre** : le nombre nu, calé à droite (« Vocabulaire du journal   0 »).
- **La corbeille vide** dit sa durée en tête, plus au bas de l'écran.
- **Typographie** : apostrophes courbes et « ? » derrière une espace insécable dans tout le texte affiché (une centaine de
  chaînes chacun) — le « ? » ne part plus seul à la ligne.
- **Deux garde-fous** : `check-caps` (les capitales réservées à 60 sélecteurs nommés : mots d'état, eyebrows, Page,
  cockpit) et `check-typo` ; `npm run check` en compte 32.
- **Non vérifié** : WebKit (absent du poste) ; la CI le joue.

## [6.45.1] — 2026-12-15
Les écrans de l'IA ramenés aux maquettes validées (A1290, `docs/decisions/lot-v6-45-1.md`), après leur comparaison côte à
côte (planches 8 à 10 du canevas). Rien à faire sur le serveur.

- **« Écrire l'aide » reste visible** au pied de la feuille « Avec votre IA », sans défiler, même quand la note et
  l'estimation des tokens s'allongent.
- **« Faire une aide avec l'IA… » depuis un protocole** retrouve sa feuille : le protocole en « Source » avec
  « Changer », « Quelle partie » juste dessous, « Ce que l'aide doit faire », et la phrase « Le protocole est la seule
  source ».
- **Les doutes de l'IA sont ouverts en tête de la revue**, chacun titré (« △ Population », « △ Illisible »…). Ce qu'il
  cite est retrouvé à la lettre : « Voir dans l'aide », ou « La source dit « … » ».
- **Quand l'aide est trop longue** : l'étape dit que l'IA s'est arrêtée en cours d'écriture, l'alerte est en ambre, et
  « Essayer plutôt » propose « Une partie des sources » (la feuille rouverte sur un chapitre, vos sources gardées) ou
  « Préciser la consigne ». Le pied « Finir par copier-coller · Retirer » est gris.
- **Finitions** : le rond « ? » des questions en ambre, les questions en gras ; la revue titrée par le nom de l'aide,
  avec son nombre de blocs et d'étapes ; « Écrite d'après » en carte neutre, le changement du protocole dans un encadré
  ambre.

## [6.45.0] — 2026-12-15
Un dialogue avec l'IA, plus un cul-de-sac (A1289, `docs/decisions/lot-v6-45.md`), d'après un échec réel de l'auteur
(« Claude n'a pas rendu une aide ») et les planches 6-7 validées. Rien à faire sur le serveur.

- **L'IA peut poser ses questions, et vous y répondez dans l'app.** Quand la source est ambiguë, Claude (ou une autre IA
  branchée) les rend rangées, chacune avec ce qu'il propose : « ✓ OK », ou « Autre… » et votre réponse. « Répondre et
  écrire l'aide » renvoie la demande avec vos réponses ; « OK pour tout » accepte ses propositions ; « Plus tard » garde
  tout dans « À traiter ». Plusieurs allers-retours possibles. Une réponse en phrases est montrée telle quelle, avec un
  champ pour répondre.
- **Ce qu'il n'a pas pu trancher** arrive en tête de la revue : « △ Doutes de Claude ».
- **Une consigne commune** au copier-coller et à l'IA branchée ; l'app y ajoute seulement un addendum qui dit la forme de
  la réponse attendue. Modifier `AI_PROMPT` ou `AI_PROMPT_PROTO` suffit pour les deux chemins.
- **Une barre d'avancement** sous l'étape en cours, avec le temps écoulé (une estimation au temps : aucun fournisseur ne
  dit où il en est).
- **Chaque échec a son titre et sa sortie.** Réseau ou IA muette : relancé une fois tout seul. Hors ligne, plafond, IA
  plus branchée : dit avant d'envoyer. JSON abîmé : remis en forme d'abord. Puis « Réessayer », la consigne à préciser,
  « Finir par copier-coller » (la demande et vos échanges), « Voir sa réponse ». Une erreur imprévue est attrapée ; une
  écriture coupée par la fermeture de l'app revient « interrompue », relançable.
- **Ce que coûte une demande**, avant d'envoyer : « Environ N tokens envoyés par demande, plus la réponse », sans prix ;
  et « faire par copier-coller, avec votre abonnement de chat ».
- **Non vérifié** : un vrai fournisseur d'IA, WebKit (la CI le joue), un iPhone.

## [6.44.0] — 2026-12-15
Créer un protocole avec l'IA branchée, dans la même feuille que les aides (A1288, `docs/decisions/lot-v6-44.md`), d'après
le retour de l'auteur sur iPhone : « Protocole » renvoyait au copier-coller sous un autre titre.

- **« Avec votre IA » écrit aussi un protocole.** Le segmenté Aide · Protocole change ce que l'IA écrit, plus la feuille :
  mêmes sources (PDF ou images), même consigne, même destination. « Écrire le protocole » fait une demande ; le
  protocole arrive en ○ Brouillon, étiqueté « mis en forme par une IA », et s'ouvre — vos PDF déjà joints, pour que
  l'éditeur y cherche chaque valeur (A900). Fermer la feuille le laisse dans « Suivi › À faire › À traiter ».
- **L'écart sous le segmenté.** « Sources » et le rond ① n'y sont plus collés (16 px) ; la note sous la zone de dépôt
  retrouve sa marge.
- **La phrase de ce qui part** ne dit plus « … de l'application : et votre consigne » sans source : « vos sources et
  votre consigne ».
- **Serveur** : la fonction `ia` admet la tâche `proto` (mêmes bornes qu'une aide) — **à redéployer**. Aucun schéma à
  rejouer.
- **Non vérifié** : un vrai fournisseur d'IA, WebKit (la CI le joue), un iPhone.

## [6.43.0] — 2026-12-15
Créer une aide avec l'IA, troisième et dernier lot : le protocole source suivi, et la revue d'une aide qui existe
(A1285-A1287, `docs/decisions/lot-v6-43.md`), d'après la planche 2 ③ validée par l'auteur. Rien à faire sur le serveur.
Le modèle gagne un champ facultatif sur une aide (`srcP`) : un ajout, qu'une version antérieure ignore (règle 12 non
engagée).

- **Une aide écrite d'après un protocole le garde** : son identifiant, une empreinte de son texte et sa date. Le protocole
  entre aussi dans « Voir aussi ».
- **« Écrite d'après »** : dans l'écran de l'aide, avant la session, une carte nomme le protocole (un toucher l'ouvre) et
  sa version.
- **Quand le protocole a changé**, la carte passe à l'ambre : « △ Le protocole a changé depuis (le …). Les valeurs de
  l'aide n'ont pas été recherchées dans la nouvelle version. » L'empreinte ne bouge qu'avec le texte : enregistrer sans
  rien changer ne déclenche rien.
- **« Revoir l'aide »** ouvre la revue de l'aide (jamais une réécriture) contre la version actuelle, relue d'office par
  l'IA branchée. « Marquer comme revue » fait suivre à l'aide la nouvelle version ; « Modifier dans l'éditeur » y mène.
- **« Faire relire par l'IA »** dans le menu ⋯ de l'éditeur d'aide : la même revue sur le brouillon, contre son
  protocole source, ses protocoles liés ou ses PDF. Par l'IA branchée d'office, sinon par copier-coller.
- **Dans la revue, « Faire relire par Claude »** relit d'un geste quand l'IA est branchée et que des sources sont là ; le
  copier-coller reste dessous.
- **Non vérifié** : WebKit, absent du poste, que la CI joue ; un iPhone réel ; un vrai fournisseur (IA simulée).

## [6.42.0] — 2026-12-15
Créer une aide avec l'IA, deuxième lot : avec l'IA branchée (A1281-A1284, `docs/decisions/lot-v6-42.md`), d'après les
planches 1 et 3 validées par l'auteur. **Aucun schéma à rejouer ; la fonction `ia` est à redéployer** (tâches `aide` et
`revue`). Aucun champ du modèle ne change.

- **« Créer avec votre IA »**, en tête de « Créer » quand une IA est branchée : les sources (un protocole de la
  bibliothèque, entier ou un chapitre ; des PDF ou des images, huit au plus), « Ce que vous voulez », « Arrive dans »
  (bibliothèque puis catégorie). La feuille dit ce qui part, vers qui, et le compte du jour.
- **Les PDF partent entiers** chez Claude, Gemini et ChatGPT, avec leur texte lu sur l'appareil ; Mistral reçoit le
  texte seul, et la feuille le dit.
- **Écrire, puis relire d'office** : deux demandes. L'aide écrite est contrôlée comme une réponse collée, puis relue
  par la même IA sur les mêmes sources. La revue s'ouvre seule avec « Relecture par Claude » ; une remarque qui porte un
  chiffre ou une citation introuvable est écartée.
- **L'attente en quatre étapes**, qui ne bloque rien : on peut aller ailleurs. Un échec (plafond atteint, réseau) se
  dit sur place, avec « Copier la demande » pour finir par copier-coller.
- **« À traiter »**, en tête de Suivi › À faire : une aide écrite y attend sa revue, et la porte de Suivi la compte.
  Fermer la revue l'y laisse ; « Intégrer » ou « Jeter » l'en retire. Gardée sur l'appareil seulement (six au plus).
- **Une aide écrite par une IA arrive toujours en ○ Brouillon**, même si elle se donne un autre état (corrigé aussi
  pour le copier-coller).
- **Écart aux planches** : « Ajouter un fichier » demande d'abord « Un PDF » ou « Une image », A757 ayant fixé les
  natures de fichier à quatre.
- **Non vérifié** : WebKit, absent du poste, que la CI joue ; un iPhone réel ; un vrai fournisseur (la fonction `ia` a
  ses tests sous Node, l'app a été éprouvée avec une IA simulée).

## [6.41.0] — 2026-12-15
Créer une aide avec l'IA, premier lot : par copier-coller (A1276-A1280, `docs/decisions/lot-v6-41.md`), d'après les
planches validées par l'auteur. Rien à faire sur le serveur. Le modèle gagne un indicateur facultatif sur une aide
(`ai`, vrai ou absent), comme le protocole depuis la v5.193 : aucun champ ne part (règle 12 non engagée).

- **« Créer › avec une IA » se fait en étapes numérotées** : une chose à faire par étape, l'étape faite en vert, la
  courante en bleu. La consigne ne remplit plus l'écran (« Voir » la montre).
- **La réponse se colle** : plus besoin d'enregistrer un fichier .json. La phrase d'introduction et la clôture de code
  sont retirées ; si l'IA pose une question, l'application dit de lui répondre là-bas.
- **Une aide d'après un protocole** : « Faire une aide avec l'IA… » dans le menu ⋯ d'un protocole. La demande contient
  déjà le texte du protocole (en entier ou un chapitre) : rien à joindre. L'aide arrive dans la bibliothèque et la
  catégorie du protocole. L'entrée n'apparaît pas sur un poste partagé ni dans une bibliothèque fermée à l'IA.
- **Une revue avant d'intégrer**, sur un écran à part : l'aide résumée bloc par bloc ; les valeurs introuvables dans les
  sources (en ambre, seule l'absence est dite) ; les remarques de structure ; une relecture par une IA, facultative, en
  trois étapes. Chaque remarque de la relecture cite l'aide ou la source mot pour mot et ne porte aucun nombre, sinon
  elle est écartée. Rien n'est écrit avant « Intégrer en brouillon » ou « Corriger dans l'éditeur » ; « Jeter » ne
  laisse rien.
- **L'aide écrite arrive en ○ Brouillon**, marquée « mis en forme par une IA ».
- La porte « Protocole » de « Créer › avec une IA » prend le même dessin en étapes.
- **« Voir l'aide entière (Liste · Page · Schéma) »** depuis la revue, avant d'intégrer : la feuille de « Tout voir »
  s'ouvre au-dessus de la revue, et la fermer y ramène.
- **Écarts aux planches, dits** : « Ce que l'aide doit faire », « Arrive dans » et « ‹ À traiter » viennent avec l'IA
  branchée (v6.42).
- **Non vérifié** : WebKit, absent du poste, que la CI joue ; un iPhone réel.

## [6.40.0] — 2026-12-15
L'éditeur d'aide, audit d'usage (A1269-A1275, `docs/decisions/lot-v6-40.md`). Douze constats, tous validés par
l'auteur sur planches. Rien à faire sur le serveur ; aucun changement du modèle.

- **Une liste collée dans une étape donne une étape par ligne** (puces et numéros retirés). Même chose dans les listes de
  l'aide (critères, rappels, « À vérifier »…). ⌘Z défait le collage d'un coup.
- **Les étapes au clavier** : Entrée coupe l'étape au curseur, ⌫ au début la recolle à la précédente (si elle n'a aucun
  réglage) ou retire une étape vide, ↑ ↓ passent d'une étape à l'autre, ⌥↑ ⌥↓ la déplacent.
- **Le premier clic après le titre d'un bloc n'est plus perdu**, et Entrée dans ce titre passe à la première étape
  (« titre, puis ⏎ »). La colonne de structure suit la frappe (nom, nombre d'étapes).
- **Un bloc ajouté se pose après le bloc ouvert et s'y relie** : le bloc d'avant y mène, le neuf mène où menait le bloc
  d'avant. Une décision n'est jamais modifiée. ↶ défait l'ajout et le lien.
- **Au bureau, la colonne mène à la « Vue d'ensemble »** (identité et sections) ; ↑ ↓ et Entrée la parcourent, Échap
  referme le bloc ouvert. La pastille « Structure » mène à la colonne.
- **Une aide neuve s'ouvre le curseur dans son titre.** Au téléphone, tant qu'elle n'a pas d'étape, l'Identité finit sur
  « Ensuite · Écrire les étapes › ».
- **Une réponse de décision crée sa suite** : « ＋ Nouveau bloc « Oui » » en bas de la liste des cibles. Entrée dans la
  dernière réponse en ajoute une.
- **Déplacer au clavier garde le focus** sur l'objet posé ; à la souris le bandeau dit « choisissez une destination ».
  Une rangée de la colonne se tire sans passer par « Réordonner ».
- **Non vérifié** : WebKit, absent du poste, que la CI joue ; un iPhone ou un iPad réels.
