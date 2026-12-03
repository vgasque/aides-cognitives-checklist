# Journal des modifications

## [6.4.0] — 2026-12-03
La revue d'usage validée, en six parties (A915-A958). Rien à faire sur le serveur ; aucun changement du modèle de
données.

**En session**
- Dans l'arrêt cardiaque d'exemple, cocher « RCP immédiate » lance le cycle de 2 minutes. Avant le premier lancement,
  la barre du haut montre le minuteur prêt (« ▸ Cycle 2:00 ») quand la place le permet : un toucher le lance, rien ne
  démarre tout seul.
- Dans une complication, la touche ⚡ reste active et à sa place : elle montre où l'on est (« ICI ») et propose
  « Reprendre » le bloc quitté, qu'il y ait une ou plusieurs complications.
- Dans « Tout voir », la barre verte de retour ne double plus la touche du bas ; ailleurs, elle dit « Revenir au bloc n ».
- « Tout voir » n'a plus qu'une rangée de zoom : Plein écran · Largeur · − 100 % ＋. Sur petit écran, les mots
  s'effacent et les boutons restent. « Ajusté » devient « Largeur », avec une flèche ↔, aussi dans la visionneuse PDF,
  dont la barre tient maintenant sur les plus petits téléphones. Quand la page dépasse l'écran, son bord s'estompe au
  lieu d'afficher un message.
- « Veille coupée / active » devient « Garder l'écran allumé », l'état dit en clair : « Écran toujours allumé » ou
  « L'écran peut s'éteindre ».
- Une heure notée avec « Horodater » s'appelle « heure notée » (« repère » reste réservé aux doses). La feuille
  « Horodater » ne répète plus l'alarme, et ses étiquettes ne sont plus coupées.
- Le mot « SESSION » n'est plus répété en haut de l'écran. La progression se compte partout en étapes (« 3 étapes
  cochées sur 12 »). « Vérifier » dit « lisez l'étape à voix haute ».
- Le menu ⋯ regroupe les entraînements sous « S'entraîner sur cette aide » (exercice libre ou guidé) ; la carte de
  l'écran d'entrée s'appelle « Prendre en main cette aide ».
- Sur la Page d'une aide agrandie, redimensionner la fenêtre garde l'endroit regardé.

**Accueil, recherche, bibliothèques**
- « à relire », « brouillon » et « à compléter » s'écrivent en gris, sans triangle, dans les listes, les catégories et
  les bibliothèques ; le triangle orange est réservé à ce qui doit être revérifié et aux doses. Une aide dont la date de
  vérification est passée le dit, même si elle est aussi « à relire ».
- La recherche fouille toujours toute l'application. Ce qui est dans la collection, la bibliothèque ou la catégorie
  ouverte vient en premier, le reste suit sous « Ailleurs ». Une pastille rappelle où l'on cherche, et sa croix la
  retire. Chercher depuis Bibliothèques ne renvoie plus à l'Accueil. L'écran porte le mot cherché et un seul compte ;
  quand rien n'est trouvé, une phrase le dit et propose un mot proche.
- Avec une seule bibliothèque, l'onglet Bibliothèques l'ouvre directement ; au bureau, la colonne ne répète plus
  « Tout » ni « Accès direct ». « Ouvertes récemment » ne répète plus les aides déjà en tuile.
- Dans Moi, « Sessions et journal » devient « Journal : étiquettes et synchro ».

**Éditeur et écran d'une aide**
- Chaque minuteur, compteur et complication tient sur une ligne qui dit ce qu'il fait (« 2 min · se relance · lancé
  par « RCP immédiate » ») ; un toucher ouvre ses réglages, qui disent aussi ce qui le lance. La section passe de deux
  écrans à un tiers d'écran au téléphone.
- Le « nom court » ne se demande plus que si le nom est trop long pour la capsule ou le quai, avec l'aperçu de la touche.
- Une complication n'apparaît plus deux fois dans l'éditeur ; le bloc qu'elle ouvre est marqué d'un éclair.
- « Condition d'entrée » devient « Quand l'utiliser », « Diagnostics à éliminer » devient « Diagnostics
  différentiels ». Le compteur de remarques s'appelle « Relecture » et n'est plus orange.
- Sous une aide, « Suivi · ＋ Note · ＋ Tâche » tient sur une ligne ; la veille se règle dans l'éditeur. Avant la
  session, la barre du haut ne répète plus la catégorie, le code ni le public.

**Veille**
- Tous les réglages de la veille sont réunis dans « Veille et IA ». Elle n'a plus qu'une pause : Active, Pause 7 jours
  ou En pause.
- Les trois issues d'une parution sont dans le même ordre partout : Lu, À confronter, Écarter.
- Les filtres ne disent que l'état d'une parution (À lire, En avant, Lues, Écartées) et chaque parution dit d'où elle
  vient. La HAS et la SFMU sont rangées dans « À lire » avec les autres ; ce qui ne rejoint aucun élément est replié en
  bas, par source. L'onglet « Sociétés » disparaît.
- La recherche hebdomadaire app fermée n'est plus montrée si le serveur ne l'a pas ; l'administrateur voit dans
  Administration › Règles si elle est installée. « À faire » n'affiche plus la porte « Veille » (elle est dans Moi).

**Apprendre**
- Le mode dit ce qu'il donnera : questions « tirées du texte, corrigées à la lettre » ou « ouvertes, relues par votre
  IA ». Une étape d'aide se révise comme elle s'écrit : « Appeler → ____ ».
- Lancer un cas clinique se fait dans une seule fenêtre : où (retenu), puis sur quoi ; pour un protocole, le chapitre
  avant que le cas soit écrit. Un toucher de moins, trois de moins pour un chapitre.
- Pour se juger : la réponse entière, la relecture en une ligne avec son « Détail », les parties sans remarque rangées
  en une ligne, « Alors, vous l'aviez ? » au bas de l'écran. Un cas se termine par « Cas terminé · vous l'aviez en
  partie », puis Un autre cas · Ouvrir l'aide · Terminé.

**Outillage**
- `check-lexique` refuse les mots retirés ; un garde-fou compte les touchers de chaque départ d'un cas clinique ;
  nouveaux témoins dans `audit-doctrine`, `audit-survol` et les harnais touchés.

## [6.3.1] — 2026-12-03
Le survol, partout et de la même façon (A913-A914). Rien à faire sur le serveur ; aucun changement du modèle.
- Une rangée dans une carte ou une feuille du bas se teinte au survol d'un bord à l'autre, sans toucher son texte :
  Moi et ses pages, Apprendre, Veille et IA, les tâches d'« À faire » et du suivi d'une aide, la relecture de
  l'éditeur, les menus en feuille du bas. Avant, la teinte commençait sur la première lettre et finissait sur le
  chevron. Les filets restent alignés sur le texte et se taisent autour de la rangée survolée.
- Tout ce qui se clique répond maintenant au survol. Vingt-cinq dessins de contrôle ne bougeaient pas, entre autres
  les rangées d'Apprendre et de Veille et IA, les pastilles et le drapeau de Veille, les portes, tâches et cases
  d'« À faire », la pastille « Suivi », les segments et les interrupteurs, « ‹ Moi », les tuiles de connexion,
  « Prendre en main », les filtres du catalogue, le sommaire et le schéma de l'éditeur.
- Une famille, une teinte : les rangées de Moi prennent le gris des autres listes de page (elles prenaient le bleu
  d'un menu) ; « ＋ Ajouter » ne prend plus au survol la teinte d'une sélection.
- Le Plan d'un protocole dans une feuille du bas garde ses retraits par niveau.
- Outillage : nouveau harnais `audit-survol`, dans la passe complète. Il survole chaque contrôle de vingt-quatre
  écrans, en quatre formats, et vérifie qu'il répond, que sa famille a sa teinte, et qu'il reste 4 px d'air entre
  la teinte et son contenu.

## [6.3.0] — 2026-12-02
Après une revue d'usage : une bienvenue sans bandeau, des menus plus courts, un seul accueil, l'éditeur dans l'ordre
de la lecture (A908-A912). Rien à faire sur le serveur ; aucun changement du modèle.
- La bienvenue propose « Découvrir avec 2 exemples », puis « Me connecter » (facultatif), puis en liens « Partir de
  zéro » et « Rejoindre une session ». La responsabilité du contenu y est dite une fois.
- L'accueil n'affiche plus de bandeau : ni « Vous êtes l'auteur… », ni « Besoin d'exemples ? », ni « 2 aides
  d'exemple ajoutées ». Une aide à valider le dit sur sa rangée (« △ À relire »). Les exemples restent dans Moi ›
  « Revoir l'accueil ».
- Un seul accueil, le lanceur, dès la première aide : Accès direct, collections, ouvertes récemment et « Toutes les
  aides et protocoles ». Les deux exemples arrivent épinglés à l'Accès direct ; un Accès direct vide dit comment le
  remplir. Le tri et les filtres sont dans « Toutes les aides et protocoles ».
- Menu ⋯ d'une aide : « Complication » n'y est plus avant la session (elle est au quai dès le démarrage) ; modifier,
  versions, collection, lien et export sont sous « L'aide › », avant comme pendant la session ; « Répéter en
  exercice » ne s'affiche plus, grisée, pendant une session réelle.
- « Tout voir » : Page et Schéma au sélecteur de l'app ; le contexte local et la liste des repères ne s'ajoutent plus
  sous la vue d'ensemble (ils restent en « Un bloc »). La bande des repères en pied de la Page reste, pour le papier.
- L'éditeur d'une aide suit l'ordre de l'écran de lecture : condition d'entrée, « Ne pas oublier », structure,
  complications, revues, « À vérifier », repères, références, contexte local, puis minuteurs et compteurs. Une rangée
  de pastilles, collée sous l'en-tête, amène à chaque section et suit le défilement ; clavier ouvert, elle défile
  avec la page.

## [6.2.0] — 2026-12-02
Par défaut tout le protocole ; la Page et l'élément depuis la correction (A906-A907). Rien à faire sur le serveur.
- Un cas porte de nouveau sur tout le protocole par défaut, même titré en « # ». « Choisir un chapitre » le fait
  passer, pour ce protocole et retenu, en « un chapitre à la fois » ; « Tout le protocole » l'y ramène.
- Sous la correction d'une aide : « Voir sur la Page » ouvre la Page en grand, au-dessus de la séance, et elle se
  zoome aux deux doigts comme en lecture.
- « Ouvrir l'aide » ou « Ouvrir le protocole », une fois le texte montré : l'élément s'ouvre en lecture, et la séance
  vous attend dans « Apprendre », à la même question.

## [6.1.0] — 2026-12-02
Un cas sur un chapitre ; « Votre texte » dessiné comme en lecture (A904-A905). Rien à faire sur le serveur.
- Un protocole fait de chapitres (titres « # ») donne un cas sur un seul chapitre. L'IA ne reçoit que lui, la
  relecture ne compare qu'à lui. Avant, un cas sur la cheville comptait la hanche en « manque ».
- L'app propose un chapitre pas joué récemment ; « Changer de chapitre » permet d'en choisir un autre, ou « Tout le
  protocole ». Ce dernier choix est retenu pour ce protocole.
- Un protocole d'un seul sujet (titres « ## » seulement) et les aides : rien ne change, le cas porte sur tout.
- « Votre texte » se dessine comme en lecture : titres, puces, encadrés. Chaque ligne citée par la relecture porte
  « manque », « △ diffère » ou « ≈ en partie ».
- Les rubriques sans marque sont repliées avec leur nombre de lignes. Dans une rubrique marquée, seules les lignes
  marquées se voient ; « + n autres lignes » montre les autres.
- La relecture commence par un compte (« 2 manquent · 1 diffère ») ; la liste « Manque » ne garde que ce que l'app
  n'a pas retrouvé dans le texte.

## [6.0.1] — 2026-12-02
Un appareil neuf sait d'emblée que l'IA est branchée (A903).
- Corrigé : au premier lancement sur un appareil, un cas clinique partait en copier-coller alors que la clé était
  branchée. L'app demande désormais au serveur, au lancement, ce qui est branché ; un geste fait avant la réponse
  l'attend.
- Corrigé : ce même appareil pouvait rabattre ou éteindre la veille app fermée réglée sur un autre appareil. Il attend
  maintenant de connaître les réglages du compte avant de la modifier.
- Rien à faire sur le serveur.

## [6.0.0] — 2026-12-02
La version 6.0 (A902). Aucun changement par rapport à la 5.193.0 : ce numéro nomme l'ensemble livré depuis la
5.171. Aucune rupture du modèle ; un export de la v5 se lit tel quel.
- « À faire » rangée par urgence.
- La veille : ce qui est paru depuis la validation d'un élément (PubMed, HAS, revue de la SFMU), lu, écarté ou à
  confronter ; l'état « lu » partagé avec la bibliothèque.
- Apprendre : révision tirée du texte, cas cliniques fictifs, cas de la semaine.
- L'IA, éteinte au départ : par copier-coller, ou branchée avec la clé du compte ou celle de l'établissement ;
  niveau d'usage, plafond du jour, consommation ; lecture d'office et veille app fermée, sur choix.
- Une bibliothèque peut être fermée à l'IA par son administrateur.
- Créer un protocole avec une IA ; chercher ses valeurs dans le document joint.
- « Moi » en racine et en pages.
- Serveur, pour qui vient d'une version antérieure à la 5.193 : rejouer `supabase/schema.sql`, déployer la fonction
  `ia` ; `supabase/veille-cron.sql` est facultatif.

## [5.193.0] — 2026-12-02
Créer un protocole avec une IA, et chercher ses valeurs dans le document joint (A900). Rien à faire sur le serveur.
- Créer › avec une IA : « Aide » ou « Protocole ». Pour un protocole : copier la consigne, la donner à une IA avec
  son document, coller le texte rendu. L'application n'envoie rien elle-même.
- Le texte devient un brouillon, étiqueté « mis en forme par une IA, à relire » jusqu'à sa validation.
- Éditeur de protocole : « Chercher les valeurs dans le document joint ». Chaque nombre avec son unité est cherché
  dans le texte des PDF joints, tel qu'il est écrit.
- Seules les valeurs absentes du document sont listées, avec leur ligne. Une valeur retrouvée n'est pas marquée :
  retrouvée ne veut pas dire juste.
- Aucun calcul, aucune conversion : « 1 mg » et « 1000 µg » sont deux écritures. Aucune valeur n'est proposée ni
  corrigée.
- Le contrôle vaut pour tout protocole qui a un PDF joint. Il n'existe que dans l'éditeur, jamais en session.
- Limite : un PDF numérisé, sans texte, ne peut pas être lu ; l'écran le dit.

## [5.192.0] — 2026-12-01
« L'IA peut lire cette bibliothèque » (A899). **Serveur à rejouer (`supabase/schema.sql`), PUIS fonction `ia` à
redéployer.**
- Modifier la bibliothèque : un bloc « IA ». Son administrateur peut la fermer à l'IA ; fermer se confirme, rouvrir
  non. Les autres membres lisent l'état.
- Fermée : aucun de ses éléments n'est envoyé à une IA, quel que soit le réglage de ses membres — ni lecture d'une
  parution, ni lecture d'office, ni relecture, ni cas clinique, ni veille app fermée, ni copier-coller.
- Ces éléments restent cherchés dans PubMed, lus et révisés sans IA.
- Le serveur refuse aussi une demande pour une bibliothèque fermée, avant de la compter.
- Ouverte par défaut : rien ne change pour les bibliothèques existantes.
- Limite : un autre appareil l'apprend à sa synchronisation suivante.

## [5.191.0] — 2026-12-01
L'IA de l'établissement (A898). **Serveur à rejouer (`supabase/schema.sql`), PUIS fonction `ia` à redéployer.**
- Administration › Règles : « IA de l'établissement ». Une clé pour tous les comptes approuvés ; le niveau le plus
  haut, les demandes par jour et par compte, le droit de brancher sa propre clé et les fournisseurs admis ; une
  consigne par usage ; la consommation en totaux, sans nom.
- Un membre n'a rien à saisir : « Utiliser l'IA — Fournie par votre établissement ». Le niveau que l'établissement
  n'ouvre pas est grisé, avec sa raison.
- « Utiliser ma propre clé » n'apparaît que si l'établissement le permet. Sa propre clé sert alors avant celle de
  l'établissement.
- Les limites valent pour tous les comptes, quelle que soit leur clé. Elles sont tenues par le serveur.
- La consigne de l'établissement est ajoutée par le serveur à chaque demande. Chacun peut la lire ; personne ne peut
  la retirer.
- Corrigé : au téléphone, une fenêtre de l'IA ouverte depuis Administration s'ouvrait derrière elle.
- Corrigé : dans Administration › Règles, un menu de choix se refermait dans le geste qui l'ouvrait.
- Serveur : les fonctions appelées par la fonction `ia` sont accordées explicitement au rôle de service — celles
  des versions 5.189 et 5.190 ne l'étaient que par les réglages par défaut du projet.
- Non vérifié sur un projet Supabase ni avec une vraie clé d'établissement.

## [5.190.0] — 2026-12-01
La veille app fermée (A897). **Serveur à rejouer (`supabase/schema.sql`), PUIS fonction `ia` à redéployer. Pour avoir
la tâche, jouer ensuite `supabase/veille-cron.sql` à la main, une fois** (ses trois étapes sont écrites en tête).
Sans cette dernière étape, tout marche comme en 5.189.
- Réglages détaillés : une section « App fermée ». Chaque semaine, le serveur peut ne rien faire, chercher les
  parutions (sans IA), chercher et lire les recommandations, ou chercher et lire tout ce qui compte.
- « Normal » lit les recommandations app fermée, « Soutenu » tout ce qui compte. « Limité » ne fait rien.
- À l'ouverture, la liste est déjà là. La page de veille dit « Préparée par le serveur le … ».
- Les lectures du serveur comptent dans vos lectures d'office du jour, sous vos plafonds. L'app contrôle chaque
  réponse en la relisant, comme toute lecture ; rien n'est marqué « lu ».
- Ce que le serveur garde pour cela : vos mots de recherche et, pour lire, le texte de chaque élément suivi et les
  réponses de votre IA (quarante au plus). « Ne rien faire » ou « Tout mettre en pause » efface tout.
- La tâche s'arrête si aucun de vos appareils n'ouvre l'app pendant 60 jours.
- Si la tâche n'est pas installée sur le serveur, la rangée le dit et rien ne part.
- Qui avait choisi « Normal » ou « Soutenu » en 5.189 garde son niveau, donc la lecture app fermée dès que la tâche
  est installée.
- Non vérifié sur un projet Supabase, planification comprise : le serveur est éprouvé ici par un banc d'essai et
  une base locale. Pas de notification dans ce lot.

## [5.189.0] — 2026-12-01
Le niveau d'usage de l'IA (A896). **Serveur à rejouer (`supabase/schema.sql`), PUIS fonction `ia` à redéployer — dans
cet ordre.** En attendant, tout marche : le plafond est tenu par l'app, seule la semaine de « Consommation » manque.
- Veille et IA : un interrupteur « Utiliser l'IA », puis un niveau d'usage — Limité, Normal ou Soutenu. Une phrase
  dit ce que le niveau fait. Rien d'autre à régler.
- Limité : 15 demandes par jour, seulement quand vous le demandez. Normal : 30, et l'app lit d'elle-même les
  nouvelles recommandations (5 par jour). Soutenu : 60, et 20 lectures par jour.
- « Réglages détaillés » garde chaque usage, la lecture d'office, la limite du jour et les consignes. En changer un
  fait passer le niveau à « Personnalisé ».
- « Consommation » : les demandes du jour, les sept derniers jours, et le texte envoyé et reçu en tokens, comme
  votre fournisseur les compte. L'app ne calcule pas de prix.
- Le plafond du jour est le vôtre : au-delà, rien ne part, et le message dit qu'un niveau plus haut le relève.
- Qui n'a jamais allumé l'IA commence au niveau « Limité ». Qui l'utilisait garde ses réglages (60 demandes).
- Le refus au plafond dit « demandes » (plus « envois »).
- Non vérifié sur un projet Supabase ni avec une vraie réponse d'IA : le compte des tokens lit les champs que
  chaque fournisseur documente ; s'il en manquait un, la réponse arriverait quand même.

## [5.188.0] — 2026-12-01
Les cas de la semaine (A895). Ni schéma ni fonction à redéployer.
- Apprendre : une carte « Cas de la semaine » propose jusqu'à trois cas fictifs — Urgences, Régulation, SMUR — sur
  trois éléments différents. Un toucher lance le cas.
- D'une semaine à l'autre les éléments changent ; aucun ne revient avant que tous y soient passés.
- Un cas n'est écrit par votre IA que lorsque vous le touchez : rien n'est dépensé d'avance.
- « ✓ fait cette semaine » marque le cas joué jusqu'au bout.
- « Un autre cas clinique » garde le choix libre de l'élément.

## [5.187.0] — 2026-12-01
Le plafond de la lecture d'office est compté par le serveur, tous appareils confondus (A894). **Serveur à rejouer
(`supabase/schema.sql`), PUIS fonction `ia` à redéployer — dans cet ordre.**
- Lecture d'office : le nombre de lectures du jour est tenu par le serveur pour votre compte. Deux appareils allumés
  ne dépassent plus le plafond que vous avez réglé.
- Veille et IA : « N lectures aujourd'hui, tous appareils confondus ».
- Au plafond, le serveur refuse avant d'appeler votre IA : rien n'est dépensé.
- Tant que le serveur n'est pas mis à jour, le compte reste par appareil, comme en 5.186. Si la fonction est
  redéployée avant le schéma, la lecture d'office s'arrête (sans rien dépenser) jusqu'au rejeu du schéma.
- Le jour du serveur est en temps universel : le compte repart vers 1 h ou 2 h du matin en France.
- Non vérifié sur un projet Supabase : le schéma, ses tests et la fonction sont à jouer par vous ; le nouveau SQL a
  été éprouvé dans une base locale.

## [5.186.0] — 2026-12-01
La lecture d'office par votre IA, éteinte au départ (A893). Ni schéma ni fonction à redéployer (la fonction `ia`
de la v5.178 suffit).
- Veille et IA : un réglage « Lire d'office les nouvelles parutions », sous « Sans que vous le demandiez ». Il est
  éteint tant que vous ne l'allumez pas, et n'existe que si votre IA est branchée.
- Un plafond par jour : 3, 5, 10 ou 20 lectures. Chaque lecture est une demande comptée sur votre clé.
- Seules les recommandations, méta-analyses et essais « à lire » sont lus, dans cet ordre. Une publication n'est
  jamais lue deux fois, même depuis un autre appareil.
- L'IA ne décide rien : elle ne marque rien « lu », n'écarte rien, ne crée aucune tâche. Elle ajoute une ligne
  sous la publication (« Lu d'office par votre IA · … ») et « Voir la lecture ».
- Une erreur arrête la série ; rien ne tourne pendant une session.
- Le libellé de « Écrire un cas clinique » dit « sur l'élément que vous choisissez ».
- Non vérifié : avec une vraie clé chez un vrai fournisseur.

## [5.185.0] — 2026-12-01
« Lu » partagé avec la bibliothèque (A892). **Serveur à rejouer** (`supabase/schema.sql`) ; sans cela rien ne
casse, chaque « Lu » reste personnel.
- Veille : pour un élément d'une bibliothèque partagée, « Lu », « À confronter », « Écarter » et « Remettre »
  valent pour tous ses éditeurs. Une publication lue par un collègue quitte votre « À lire ».
- « Lues » et « Écartées » disent où la décision a été prise (« lue dans « SMUR 49 » le 30/11 »), jamais par qui :
  le serveur n'enregistre pas qui a lu.
- Le geste le plus récent l'emporte, le vôtre ou celui de l'équipe. La mise en avant (le drapeau) reste personnelle.
- Une publication qui concerne aussi un élément de « Perso » reste à lire pour vous.
- Les lecteurs d'une bibliothèque et les appareils connectés temporairement n'y ont pas accès.
- Non vérifié : deux appareils réels en production (le serveur y est à rejouer), Safari.

## [5.184.0] — 2026-12-01
Un cas clinique sur l'élément de votre choix (A891). Ni schéma ni fonction à redéployer.
- Apprendre, « Un cas clinique » : vous choisissez l'élément — celui que l'app propose, « Au hasard », ou un autre
  dans la liste — puis le lieu.
- L'élément proposé est pris parmi les plus riches (une aide à étapes et à embranchements d'abord) et n'est jamais
  l'un des deux derniers cas joués. Un texte trop court n'est pas proposé pour un cas.
- En fin de séance, « Ne plus me le proposer » écarte un élément des propositions (sujet de la semaine, cas proposé,
  hasard). Il reste dans les listes et se remet au même endroit.
- « Réviser une aide ou un protocole » offre aussi « Au hasard ».
- Ces choix restent sur l'appareil, comme les résultats de révision.

## [5.183.1] — 2026-12-01
Les deux nouvelles sources de la veille, vérifiées sur leurs vraies réponses (A890).
- Veille, HAS : une publication dont l'adresse sort du format habituel n'est plus écartée (une sur cinquante le
  1er décembre).
- Veille, onglet « Sociétés » : les publications qui rejoignent un de vos éléments sont en tête de chaque source ;
  les autres sont repliées sous « Autres sujets ».
- Non vérifié : la lecture depuis Safari.

## [5.183.0] — 2026-12-01
La HAS et la revue de la SFMU dans la veille ; la cause d'un « À régler » ; l'accueil plus tôt (A887-A889).
Ni schéma ni fonction à redéployer.
- Veille : les recommandations et guides de la HAS, et les articles des Annales françaises de médecine d'urgence
  (revue de la SFMU), sont lus une fois par jour. L'app demande la même liste pour tous : rien de vos éléments ne part.
- Veille : une publication dont le titre rejoint un de vos éléments arrive dans « À lire ». Un nouvel onglet
  « Sociétés » les montre toutes, par source.
- Veille : « Lu », « À confronter », « Écarter » et le drapeau valent pour ces publications. « Lire avec une IA »
  n'y est pas proposé (pas de résumé PubMed).
- Le site de la SFMU refuse les lecteurs automatiques : il reste un lien. Le site de la SFAR n'est pas lu (il
  faudrait un serveur) ; sa revue est suivie par PubMed, comme avant.
- Veille : un élément « À régler » dit pourquoi — titre sans mot à chercher, trop peu d'articles, ou articles de
  sujets différents — dans les réglages, dans son bloc « Suivi » et dans l'éditeur.
- Premier chargement d'un compte : l'accueil s'affiche dès que les aides et les protocoles sont arrivés, sans
  attendre la fin de la synchronisation.
- Non vérifié : les deux nouvelles sources depuis un vrai navigateur, et Safari.

## [5.182.0] — 2026-12-01
« Moi » rangé sur tablette et au bureau, comme au téléphone (A886).
- Tablette et bureau : « Moi » montre le compte, « Connecter un appareil », puis des rangées groupées (Rangement,
  Réglages, Cet appareil). Chaque rangée ouvre sa page, avec « ‹ Moi » pour revenir.
- À faire, Veille et Apprendre restent dans la colonne de gauche ; ils ne sont pas répétés dans la page.
- Sans compte, la connexion s'ouvre par « Se connecter », en tête de « Moi ».
- La fenêtre « Moi » ouverte depuis une aide ne change pas.
