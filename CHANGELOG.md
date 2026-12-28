# Journal des modifications

## [6.67.1] — 2026-12-28
Quatre défauts trouvés par la passe d'audit du 28 décembre. Rien à rejouer sur le serveur, rien ne change dans le modèle.

- **Signal avant la fin d'un minuteur** : il sonne de nouveau après une relance. Un minuteur relancé par un geste après
  avoir déjà prévenu arrivait au bout du passage suivant sans signal.
- **Application rouverte, minuteur déjà échu** : la Conduite dit « dernière fois il y a plus de 4:00 ». Elle comptait depuis
  la dernière sauvegarde et annonçait un délai trop court (4 min 05 pour une dose notée 10 minutes plus tôt).
- **Compte rendu** : la chronologie nomme un compteur ajouté pendant la session (« Relais masseur »), au lieu de
  « Compteur n° 1 ».
- **« Comparer » deux versions d'un protocole**, ou un fichier importé avec le vôtre, dit quand des lignes ont changé
  d'ordre. La fenêtre annonçait « Aucune différence de contenu ».
- **Décisions** : A1548 à A1551 (`docs/decisions/lot-v6-67-1.md`).
- **Vérifié** : 2 619 tests (Chromium), 36 garde-fous, audit complet ; WebKit est joué par la CI avant la mise en ligne.

## [6.67.0] — 2026-12-28
Les brouillons : aucun ne se perd, et « Reprendre » montre le dernier. Rien à rejouer sur le serveur, rien ne change dans le modèle.

- **Corrigé : une aide ou un protocole sans titre était effacé** dès qu'on en commençait un autre, ou qu'on modifiait un
  élément existant. Chaque brouillon a maintenant sa place, sans limite de durée. « Créer » propose le dernier et ouvre la
  liste des autres.
- **Corrigé : un PDF joint à une aide sans titre** disparaissait à la relance de l'application.
- **Une note ou une tâche de suivi commencée** est gardée quand la fenêtre se ferme, comme une réponse dans un PDF :
  rouverte, elle dit « Note commencée à 6 h 31 · Repartir de zéro ». Seul « Annuler » l'abandonne.
- **Sur l'accueil, « Reprendre » montre un seul brouillon**, le dernier qu'on écrivait ; « 6 autres brouillons », sur une
  ligne, ouvre leur liste, ceux sans titre en tête. Une lecture ne le chasse pas. La croix le retire de la carte sans rien
  supprimer.
- **Sur l'appareil seulement** (registre § 3.13). Les textes écrits par une IA restent dans Suivi › « À traiter ».
- **Corrigé : l'annotation d'un collègue sur un PDF ouvert** pouvait apparaître sans être annoncée, quand la synchronisation du
  retour dans l'application l'apportait avant la relève du document.
- **Décisions** : A1544 à A1547 (`docs/decisions/lot-v6-67.md`).
- **Vérifié** : 2 616 tests (Chromium), 36 garde-fous, audit complet ; WebKit est joué par la CI.

## [6.66.2] — 2026-12-28
Un minuteur marqué « vital » dans l'app native garde son marquage dans l'app web. Rien à rejouer sur le serveur, rien ne change à l'écran.

- **Minuteur vital** : dans l'app native, un minuteur que l'auteur marque « vital » sonnera même quand l'iPhone est en
  silencieux. L'app web réécrivait chaque minuteur avec ses seuls réglages connus : une aide marquée sur l'iPhone, puis
  ouverte ou synchronisée ici, aurait perdu ce marquage sans un mot. Elle le garde maintenant.
- **Aucun réglage ici** : une page web ne peut pas forcer le son d'un iPhone.
- **Décisions** : A1543 (`docs/decisions/lot-v6-66-2.md`), choix de l'auteur.
- **Vérifié** : 2 608 tests (Chromium), 36 garde-fous ; l'audit complet et WebKit sont joués par la CI avant la mise en ligne.

## [6.66.1] — 2026-12-28
Comparer deux versions d'une aide dit aussi ce qui change dans l'algorithme. Rien à rejouer sur le serveur, rien ne change dans le modèle.

- **« Comparer »** (dans « Versions précédentes » et dans l'atelier d'import) montre maintenant une suite redirigée vers un
  autre bloc, une réponse qui mène ailleurs, une complication, un jalon, le bloc de départ ou le réglage d'une étape, d'un
  minuteur ou d'un compteur. Jusqu'ici, la fenêtre disait « Aucune différence de contenu », juste avant de restaurer ou de
  remplacer.
- **Mêmes textes, autre ordre** : quand seuls l'ordre des étapes ou un réglage diffèrent, la fenêtre le dit.
- **Inchangé** : la comparaison des protocoles, et ce qui est donné à lire à une IA.
- **Décisions** : A1542 (`docs/decisions/lot-v6-66-1.md`).
- **Vérifié** : 2 606 tests (Chromium), 36 garde-fous ; l'audit complet et WebKit sont joués par la CI avant la mise en ligne.

## [6.66.0] — 2026-12-27
« Reprendre » : l'accueil ramène à la lecture laissée au milieu. Rien à rejouer sur le serveur, rien ne change dans le modèle.

- **Sur l'accueil**, avant l'Accès direct, une carte dit le titre, l'endroit (« à « Antibiothérapie » », « page 12 sur 48 »)
  et l'heure. Au téléphone la plus récente, puis « n autres » ; au bureau trois côte à côte. Quatre au plus, pendant sept
  jours. La croix retire l'entrée, jamais l'élément.
- **Un protocole** se rouvre à la même ligne, sous « Vous étiez ici hier · Revenir au début ». Ouvert autrement (recherche,
  liste), il reste en haut et propose « Reprendre à « … » ».
- **Un PDF** se rouvre à sa page. Ouvert à une page par une recherche et refermé là, il n'entre pas dans la carte.
- **Si le texte a changé**, la carte le dit et ramène à la section ; si la section n'existe plus, le protocole s'ouvre au
  début et le dit.
- **Elle se tait** pendant une session et sur un appareil connecté temporairement. Une aide n'y entre jamais : elle s'ouvre
  toujours au début.
- **Sur l'appareil seulement** : aucun extrait gardé, rien d'envoyé (registre § 3.13). D'un appareil à l'autre, les
  brouillons et les révisions viendront ensuite.
- **Décisions** : A1539 à A1541 (`docs/decisions/lot-v6-66.md`), dessin validé par l'auteur.

## [6.65.1] — 2026-12-27
Une complication ouverte par son aperçu offre « Reprendre ». Rien à rejouer sur le serveur, rien ne change dans le modèle.

- **« Aller à ce bloc »** depuis l'aperçu d'une complication (dans le fil ou dans « Tout voir ») y entre maintenant comme
  la touche ⚡ : « Reprendre » est là, le retour se fait au bloc interrompu, et l'heure d'entrée est au compte rendu.
  Jusqu'ici, on y entrait sans bouton de retour.
- **Inchangé** : une suite du bloc en cours reste une avancée ordinaire.
- **Décisions** : A1538 (`docs/decisions/lot-v6-65-1.md`), choix de l'auteur.
- **Vérifié** : 2 589 tests (Chromium), 36 garde-fous, audit complet ; les nouveaux témoins sont rouges sans le correctif.
  **Non vérifié** : WebKit (la CI joue les tests).

## [6.65.0] — 2026-12-25
Un tableau de plus de 12 colonnes prévient. Rien à rejouer sur le serveur, rien ne change dans le modèle.

- **Au collage** : un tableau de 14 colonnes le dit avant l'insertion (« seules les 12 premières s'affichent »). Les
  colonnes en trop disparaissaient sans un mot. La limite reste à 12.
- **À l'import** : la rangée du protocole le dit avant « Importer ». Une page versée dans un protocole ouvert le dit aussi.
- **Dans l'éditeur** : la relecture garde le point tant que le tableau est trop large, et la fenêtre « Tableau » prévient
  qu'elle retirera les colonnes en trop. Le texte collé, lui, garde maintenant toutes ses colonnes : on peut le partager en
  deux tableaux.
- **Décisions** : A1528 (`docs/decisions/lot-v6-65.md`), choix de l'auteur.
- **Vérifié** : 2 589 tests (Chromium), 36 garde-fous, contrôlé à 1 280 et 390 px. **Non vérifié** : WebKit (la CI joue
  les tests).

## [6.64.8] — 2026-12-25
Chasse aux bugs : le texte rédigé d'un protocole. Rien à rejouer sur le serveur, rien ne change dans le modèle.

- **Coller depuis Google Docs** : titres, listes et tableaux sont gardés. Tout arrivait en un seul paragraphe en gras.
- **Coller un tableau à cases fusionnées** : chaque valeur reste sous son intitulé. Les cases suivantes glissaient d'une
  colonne, une dose pouvait se lire sous « Âge ». Une case couverte par la fusion reste vide.
- **Coller sans rien perdre** : exposants (« 10⁹/L » devenait « 109/L »), texte barré, listes à plus de deux niveaux, liste
  ou paragraphes dans une case, citation sur plusieurs lignes, adresse de lien à parenthèses.
- **Numérotation** : une liste reprise à 3 après un paragraphe affiche 3 ; elle repartait à 1. Vaut aussi à l'import de
  Notion.
- **Lignes très longues** : au-delà de 4 000 caractères d'un seul tenant, la fin ne s'affichait pas. Le texte enregistré
  était entier.
- **Recherche** : sous un protocole trouvé, l'extrait est la ligne qui répond le mieux, sans code d'image.
- **À vérifier de votre côté** : un tableau à cases fusionnées ou des exposants déjà collés avant cette version ne se
  corrigent pas seuls. Relisez ces protocoles face à leur source.
- **Décisions** : A1525-A1527 (`docs/decisions/lot-v6-64-8.md`).
- **Vérifié** : 2 581 tests (Chromium), 36 garde-fous, audit complet vert ; les nouveaux témoins sont rouges sur la v6.64.7. **Non vérifié** :
  WebKit (la CI joue les tests).

## [6.64.7] — 2026-12-24
Le texte d'un protocole prend toute la largeur de son cadre. Rien à rejouer sur le serveur, rien ne change dans le modèle.

- **En lecture** : paragraphes, listes et encadrés vont jusqu'au bord du cadre, comme les titres et les tableaux. Ils
  s'arrêtaient aux deux tiers depuis la v6.48, ce qui laissait un vide à droite.
- **En édition** : la même mise en page qu'en lecture. Le document était 20 px plus étroit que la lecture : tableaux et
  images n'avaient pas la même taille, et la suite se décalait. Vaut à partir de 1 200 px de large ; en dessous, la
  colonne de droite de l'éditeur prend une partie de la place.
- **À savoir** : les lignes sont plus longues, environ 110 caractères au lieu de 78. Rien ne change au téléphone.
- **Décisions** : A1524 (`docs/decisions/lot-v6-64-7.md`), choix de l'auteur ; renverse la mesure d'A1374.
- **Vérifié** : 2 565 tests (Chromium), 36 garde-fous ; un protocole de 26 blocs comparé dans les deux modes sous Firefox 162 :
  mêmes positions, largeurs et retours à la ligne. Audit complet : deux contrôles du partage rouges sous charge, verts
  rejoués seuls. **Non vérifié** : WebKit (la CI joue les tests), un Firefox sous Windows réel.

## [6.64.6] — 2026-12-23
La veille est la même sur tous les appareils d'un compte. Rien à rejouer sur le serveur.

- **Les mêmes termes de recherche partout** : chaque appareil trouvait les siens, si bien qu'un appareil neuf pouvait
  chercher autre chose que l'ancien et ne ramener aucune parution en commun. Les termes trouvés suivent maintenant le
  compte ; entre deux appareils qui diffèrent, le plus ancien terme est gardé.
- **Les parutions classées suivent aussi** : lues, à confronter, écartées ou en avant, elles s'affichent sur un nouvel
  appareil même si sa recherche ne les ramène pas. Seule la marque arrivait, pas l'article.
- **La recherche va jusqu'au bout** : elle s'arrêtait à 40 éléments sans le dire. Elle écrit « Recherche en cours…
  12 sur 57 » et reprend où elle en était si l'app est fermée en route.
- **À savoir** : mettre à jour les deux appareils. Au premier passage, l'un des deux peut changer de termes et refaire
  sa recherche. De petits écarts restent possibles : chaque appareil cherche une fois par semaine, à sa propre date.
- **Registre RGPD** : § 3.4 et § 3.8 disent ce qui part de plus vers le serveur de l'application.
- **Décisions** : A1523 (`docs/decisions/lot-v6-64-6.md`).
- **Vérifié** : 2 565 tests (Chromium), 36 garde-fous, audit complet ; deux appareils simulés. **Non vérifié** :
  WebKit (la CI joue les tests), le vrai PubMed, un vrai compte à deux appareils.

## [6.64.5] — 2026-12-23
Une note de PDF qui a des réponses prévient avant de changer de portée. Rien à rejouer sur le serveur, rien ne change
dans le modèle.

- **« Bibliothèque » ou « Pour moi » sur une note qui a des réponses** : l'app annonce combien de réponses seront
  détachées, et l'on confirme ou l'on annule. Avant, elles disparaissaient du document sans un mot. ↶ rend la note et
  ses réponses. Une note sans réponse change comme avant, sans question.
- **Le clavier n'agit plus sous une question** : devant un PDF annoté, Suppr effaçait l'annotation choisie derrière la
  fenêtre, et Échap ne fermait pas celle-ci du premier coup.
- **Décisions** : A1522 (`docs/decisions/lot-v6-64-5.md`), choix de l'auteur.
- **Vérifié** : 2 557 tests (Chromium), 36 garde-fous, audit complet ; quatre témoins nouveaux. **Non vérifié** :
  WebKit (la CI joue les tests), un iPhone ou un iPad réel.

## [6.64.4] — 2026-12-23
Chasse aux bugs : annoter un PDF. Rien à rejouer sur le serveur, rien ne change dans le modèle.

- **Une page tournée ou rognée s'annote comme une autre** : sur une page paysage écrite avec une rotation (courant dans
  les PDF exportés ou scannés), un tampon, une image ou une note ne s'affichaient pas, « Souligner » n'écrivait rien,
  sélectionner une ligne et demie surlignait deux lignes entières, le mot cherché était surligné à côté. Tout tombe
  maintenant à sa place, et le PDF téléchargé porte les textes et les tampons à l'endroit.
- **Un texte posé qu'on rouvre garde sa nouvelle taille et sa nouvelle couleur** : elles étaient perdues en quittant le
  champ.
- **Une annotation tirée s'arrête au bord de sa page** : lâchée plus loin, elle disparaissait sans qu'on puisse la
  reprendre. « Dupliquer » au bord garde aussi la copie dans la page.
- **Une réponse commencée n'est plus perdue** : un toucher à côté de la note la fermait et jetait le texte. Il revient à
  la réouverture, et ne part que sur « Envoyer ».
- **Outillage** : le journal de CI montre en entier la sortie d'un audit rouge.
- **Décisions** : A1517-A1521 (`docs/decisions/lot-v6-64-4.md`).
- **Vérifié** : 2 557 tests (Chromium), 36 garde-fous, audit complet ; neuf témoins nouveaux vus rouges sur la v6.64.3.
  **Non vérifié** : WebKit (la CI joue les tests), un iPhone ou un iPad réel.

## [6.64.3] — 2026-12-21
Revenir dans l'app et zoomer fort sur un PDF, sans rien perdre. Rien à rejouer sur le serveur, rien ne change dans le
modèle.

- **Au retour dans l'app, plus d'accueil vide** : quand la base de l'appareil tardait à répondre (plus de 1,5 s), l'app
  montrait une bibliothèque vide alors qu'elle était intacte ; elle attend maintenant jusqu'à 8 s.
- **Plus de chargement sans fin** : une lecture restée sans réponse rouvre la base et recommence. Si la base ne répond
  pas du tout, l'app le dit et propose de recharger.
- **Un PDF ouvert ne reste plus figé après une veille** : ses pages sont redessinées au retour ; si son moteur a été
  arrêté par l'appareil, le document se rouvre à la même page, au même zoom, toujours en mode « Annoter ». Un texte ou
  une note en cours d'écriture sont gardés quand on quitte l'app.
- **Pincer pour zoomer ne saute plus** : un doigt ou une paume de trop ne change plus le zoom ; réduire en bas d'un long
  document ne déplace plus la page ; une page d'une autre taille ne pousse plus ce qu'on lit ; quitter l'app au milieu
  du geste ne laisse plus la page agrandie.
- **Moins de mémoire en dézoomant** : jusqu'à treize pages étaient dessinées à l'ancienne échelle, la grande, pendant le
  geste ; plus aucune.
- **Décisions** : A1515-A1516 (`docs/decisions/lot-v6-64-3.md`).
- **Vérifié** : 2 546 tests (Chromium), 36 garde-fous, audit complet ; onze témoins nouveaux, tous vus rouges sur la
  v6.64.2. **Non vérifié** : WebKit (la CI joue les tests), un iPhone ou un iPad réel.

## [6.64.2] — 2026-12-21
Le texte sélectionnable d'un PDF posé sur le texte de la page. Rien à rejouer sur le serveur, rien ne change dans le
modèle.

- **Une page d'une autre taille que la première** (une page paysage dans un document portrait, A4 et Letter mêlés)
  avait un texte sélectionnable 1,4 fois trop grand, en partie hors de la page : sélectionner un mot attrapait autre
  chose. L'échelle de chaque page est désormais écrite à sa lecture.
- **Une page tournée** (`/Rotate`) avait son texte sélectionnable couché, hors de la page : il est tourné avec elle.
- **Le surlignage depuis la sélection suit** : sur ces pages, il tombait à côté du passage choisi. L'outil
  « Surligner » tiré sur la page était juste ; mesuré à 2 px au plus à 100 % (les largeurs viennent d'une police de
  substitution, pas de celle du PDF).
- Mesuré sur Helvetica, Times, Courier, gras, échelle horizontale, espacement des lettres, texte tourné de 30° dans la
  page, zoom 50 % et 250 %, écran 1× et 2× : sur une page ordinaire, le texte sélectionnable était déjà posé sur l'encre
  (2 px à 100 %, l'avance des lettres).
- **Décision** : A1514 (`docs/decisions/lot-v6-64-2.md`).
- **Vérifié** : 2 545 tests (Chromium), 36 garde-fous, audit complet ; deux témoins nouveaux, chacun vu rouge sans
  l'une ou l'autre correction. **Non vérifié** : WebKit (la CI le joue), un iPhone ou un iPad réel.

## [6.64.1] — 2026-12-21
Le redimensionnement des annotations, éprouvé pour des mains maladroites. Rien à rejouer sur le serveur, rien ne change
dans le modèle.

- **Un toucher tremblé sur une poignée ne change plus rien** : le geste ne part qu'au-delà de 6 px au doigt (3 px à la
  souris) ; un toucher qui n'a pas bougé n'ajoute aucune étape à « Annuler » et ne part pas en synchro.
- **La poignée prise à côté ne saute plus sous le doigt** : le coin suit le geste, pas la place du doigt.
- **Un petit tampon ou une petite forme se déplace de nouveau au doigt** : ses quatre coins couvraient tout son
  intérieur, chaque toucher le rétrécissait. Une poignée ne gagne que si le doigt est plus près d'elle que du centre.
- **Une ligne ou une flèche ne devient jamais nulle** (un bout lâché sur l'autre en laisse 12 points), et **une
  annotation ne se tire plus hors de sa page**.
- **Un second doigt pendant le geste**, c'est un pincer : le redimensionnement s'annule, en lecture aussi. **Échap**
  l'annule ; Suppr et « Annuler » n'agissent pas au milieu d'un geste ; une annotation supprimée pendant le geste (par la
  relève) ne revient pas ; un relâcher perdu ne laisse plus la page incapable de défiler.
- **L'étiquette de taille se pose au coin opposé à la poignée** : sous le doigt, on ne la lisait pas.
- **Prise sans être choisie, une annotation ne saute plus** quand la barre d'outils change de hauteur sous le doigt
  (constaté sur un tampon : 48 points de décalage vertical).
- **Décision** : A1513 (`docs/decisions/lot-v6-64-1.md`).
- **Vérifié** : 2 545 tests (Chromium), 36 garde-fous, audit complet ; sept témoins nouveaux, chacun vu rouge sans son
  correctif ; toucher simulé (Chromium). **Non vérifié** : WebKit (la CI le joue), un iPhone ou un iPad réel.

## [6.64.0] — 2026-12-21
Redimensionner une annotation d'un PDF. Rien à rejouer sur le serveur, rien ne change dans le modèle.

- **Chaque annotation choisie a ses poignées**, avec l'outil « Sélectionner » ou d'un toucher en lecture :
  rectangle et ellipse par leurs 4 coins et leurs 4 côtés (Maj tient la proportion) ; ligne et flèche par leurs deux
  bouts (Maj aligne à 45°) ; trait, marqueur, signature, image et tampon par leurs 4 coins, à proportion ; un texte par
  ses coins, qui changent sa taille en points ; un surlignage, un souligné ou un barré par son début et sa fin, comme une
  sélection de texte, mot par mot. Une note garde sa taille.
- **Pendant le geste**, une étiquette dit la taille du texte (« 22 pt »), la mesure d'une forme en millimètres ou la
  proportion d'un dessin (« 125 % »).
- **Au doigt**, les poignées se touchent sur 44 px et se tirent même en lecture, sans faire défiler la page ni
  sélectionner le texte dessous. Un geste s'annule en une fois et se synchronise.
- **Décision** : A1512 (`docs/decisions/lot-v6-64.md`).
- **Vérifié** : 2 543 tests (Chromium), 36 garde-fous, audit complet ; un geste au toucher simulé (Chromium) en lecture.
  **Non vérifié** : WebKit (la CI le joue), un iPhone ou un iPad réel.

## [6.63.2] — 2026-12-21
« Ma signature » au téléphone. Rien à rejouer sur le serveur.

- **Tracer sa signature de haut en bas ne déplace plus la fenêtre** : le cadre de signature garde le doigt, seule la tête
  de la feuille la tire vers le bas.
- **La croix ferme « Ma signature »**, comme Échap et le retour système, sans rien enregistrer : c'était la seule fenêtre
  de l'application dont la croix n'était reliée à rien. Un contrôle de l'audit vérifie désormais que toute croix de
  fenêtre l'est.
- **Décision** : A1511 (`docs/decisions/lot-v6-63-2.md`).
- **Vérifié** : 2 527 tests (Chromium), 36 garde-fous, audit complet ; simulation iPhone 390 px au toucher.
  **Non vérifié** : WebKit (la CI le joue), un iPhone réel.

## [6.63.1] — 2026-12-21
L'étiquette « IA » d'« Apprendre » porte l'étoile de l'IA, celle des portes « Créer avec votre IA » et « Faire relire
par l'IA » (A1510, `docs/decisions/lot-v6-63-1.md`). Rien à faire sur le serveur, rien ne change dans le modèle.

- **L'étoile** (`sparkles`, 12 px) devant « IA » sur la rangée « Questions de votre IA », chaque cas de la semaine et
  « Un autre cas clinique ». L'étiquette reste grise.
- **Témoin** (`audit-doctrine`) : l'étiquette porte son étoile.

## [6.63.0] — 2026-12-21
Retours sur les annotations des PDF, à l'usage sur iPhone. **Serveur à rejouer** (`supabase/schema.sql`) pour que les
réponses à ses propres notes « pour moi » se synchronisent ; sans cela elles restent sur l'appareil.

- **Changer la taille ou la couleur d'un texte pendant qu'on l'écrit** : la barre montre « A− · 14 pt · A+ » et la
  couleur du texte en cours ; les toucher change le texte sur place, sans le terminer ni fermer le clavier. La liste des
  tailles, ouverte pendant la frappe, rend le clavier une fois le choix fait.
- **Se répondre à soi-même** : une note « pour moi » a son fil, comme une note de la bibliothèque ; la réponse reste pour
  soi. Le serveur ne l'accepte que de l'auteur de la note, sur le même document.
- **Les feuilles du bas ne font plus défiler la page** en s'ouvrant (« Poser dans la page », « Outils », les tailles, et
  toute feuille de menu de l'application) : la rangée cochée prenait le focus avant que la feuille soit montée, et Safari
  faisait défiler tout le contenu pour la montrer.
- **La feuille des tailles** : douze rangées, sans champ « Filtrer… » ni pastilles grises vides.
- **Dupliquer** une annotation (texte, forme, trait, image, tampon, note) : « Dupliquer » dans sa bulle, ⌘D au clavier.
  La copie se pose juste en bas à droite, choisie, prête à être déplacée ; ↶ la retire.
- **La bulle d'une annotation tient dans la page** : au téléphone elle débordait de l'écran (ses couleurs sont déjà dans
  la barre du bas, elle ne les redit plus) ; ailleurs elle passe à la ligne au lieu de sortir.
- **Décision** : A1509 (`docs/decisions/lot-v6-63.md`), qui amende A1497 (une note « pour moi » n'avait pas de fil).
- **Vérifié** : 2 527 tests (Chromium), 36 garde-fous, audit complet ; simulation iPhone 390 px au toucher.
  **Non vérifié** : WebKit (la CI le joue), un iPhone réel.

## [6.62.0] — 2026-12-21
La taille du texte d'une annotation se règle en points. Rien à rejouer sur le serveur ; rien ne casse pour un appareil
resté sur une version antérieure.

- **Douze tailles, de 8 à 48 pt**, au lieu des trois de l'épaisseur (Fin, Moyen, Épais). Le champ ajouté `pt` est
  accompagné de l'ancien cran le plus proche : une version antérieure montre le texte à la taille la plus voisine.
- **Au bureau**, avec l'outil Texte ou un texte sélectionné, la barre montre « A− · 14 pt · A+ » à la place des trois
  épaisseurs ; toucher la valeur ouvre la liste entière.
- **Au téléphone, la barre ne grandit pas** : en mode Texte, les six couleurs se replient en une pastille et
  « A− · 24 pt · A+ » prend leur place ; toucher la pastille déplie les couleurs, choisir une couleur les replie
  (93 px de haut dans les trois cas, mesurés). Le menu « ⋯ » ne parle plus de taille.
- **Sur un texte déjà posé** : le changement est annulable (↶), synchronisé, et le PDF téléchargé écrit la même taille.
  La taille des prochains textes se retient par appareil, à part de l'épaisseur des traits.
- **Décision** : A1508 (`docs/decisions/lot-v6-62.md`), avec les formes montrées et écartées sur planche.
- **Vérifié** : 2 522 tests (Chromium), 36 garde-fous, audit complet 40/40 ; captures à 390 et 320 px.
  **Non vérifié** : WebKit (la CI le joue), un iPhone réel.
