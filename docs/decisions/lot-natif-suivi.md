# L'app native : Suivi, Apprendre, Veille et l'IA de la PWA (lot 10, 01/01/2027)

Demande de l'auteur : travailler « Apprendre / Veille / Suivi » pour la prochaine build, en harmonie avec la PWA, avec son
IA par API ; l'IA locale du téléphone est gardée pour plus tard. Dessin : les maquettes acceptées (iPhone, iPad, Mac).
Cinq ajouts y sont nés et sont partis aussi dans la PWA (v6.74.0, A1578-A1581) : mêmes mots, même contenu.

## A2200 — « À faire » : tout ce que la PWA y fait

- **Moi · Équipe · Tout** en tête, seulement quand une bibliothèque partagée existe ; **« Regrouper par élément »** en pied.
- **Les notes s'écrivent** (elles n'étaient que lues). Au pied d'une aide et d'un protocole, le bloc « Suivi » de la PWA :
  ＋ Note, ＋ Tâche, les tâches, celles d'un autre élément qui le visent (A624), les faites repliées, les notes. Sans rien à
  suivre, une ligne. L'auteur d'une tâche ou d'une note neuve est écrit, comme dans la PWA.
- **« Revalider » sur la rangée**, sur iPad et sur le Mac : même question et même règle que la PWA (A1579), l'état d'avant reste
  dans « Versions précédentes ». Au téléphone, on ouvre l'élément pour le relire.
- **Les collections qui ressemblent à une liste de travail** se convertissent en tâches. Écart voulu : une collection dont
  chaque élément a déjà sa tâche n'est plus proposée (la PWA la propose toujours, sans effet).
- Aucun format nouveau : les mêmes lignes `aid_followups`, la même synchro.
- **Pas encore** : les notes repliées pendant une session (`su-crise` de la PWA).
- Noyau : `SuiviPage.swift` (`Suivi.Qui`, `parElement`, `conversion`, `revalider`, `liees`, `notes`), testé.

## A2201 — « Apprendre », sans IA

- **Le même moteur que la PWA**, porté ligne à ligne et comparé (`natif/outils/vecteurs-apprendre.mjs`) : mêmes exercices, mêmes
  identifiants, même tirage, même sujet de la semaine, même comparaison à la lettre, jamais de conversion ni de calcul (§ 2).
- **« Suivi » a trois onglets**, À faire, Veille (A2202) et Apprendre. « Rien à faire » propose la révision de la
  semaine (A1580).
- **La page** : Reprendre, Cette semaine, À revoir, un autre élément, Mes séances (A1581). En large, deux colonnes.
- **La séance** : la question en titre, une action au pied. Remettre dans l'ordre est une vraie liste à poignées, qui se fait aussi
  avec VoiceOver (« Monter », « Descendre »). Après « Vérifier », chaque étape déplacée dit « △ vous : n° 3 ».
- **« Arrêter » interrompt**, chaque geste est gardé ; la séance se reprend depuis « Apprendre » ou l'accueil (A1552).
- **Rien pendant une session** (règle 11) : ni page, ni reprise. **Rien ne quitte l'appareil** : `apprendre.json`, hors synchro,
  comme la PWA.
- Les cas cliniques et les questions écrites par l'IA sont venus avec A2203.

## A2202 — « Veille »

- **Le moteur de la PWA**, porté et comparé (`natif/outils/vecteurs-veille.mjs`) : mêmes requêtes à PubMed, mêmes termes, mêmes
  bornes MeSH, même périmètre d'un protocole, mêmes listes de la HAS et de la revue de la SFMU (A852, A877-A889, A1044, A1304).
- **Éteinte tant qu'on ne l'active pas** (A1025) : la carte dit ce qui partira avant le bouton. Aucune requête pendant une
  session, en pause, ni sur les sujets réglés « Pas de veille ». La recherche part huit secondes après l'ouverture, au retour
  dans l'app, à la fin d'une session, puis deux fois par heure pour ce qui est dû (une semaine par élément).
- **La page** : À lire, En avant, Lues, Écartées ; un élément à la fois ; rangé par importance, essais et études repliés ; Lu,
  À confronter (une tâche dans « À faire »), Écarter, le drapeau. Au téléphone les gestes passent sous le titre ; en large,
  à droite, sur une ligne. Ce qui quitte la liste est dit quelques secondes au pied de la page.
- **« Veille et IA »** s'ouvre de Moi et de « Réglages » : la veille et sa seule pause ; où chercher, les sociétés, une source
  ajoutée ; « Éléments suivis » par état, avec le passage de plusieurs à la fois ; la feuille d'un élément (termes
  proposés, recherche MeSH, périmètre). La rangée « Veille » est aussi dans les deux éditeurs.
- **Synchro** : l'état de la veille suit le compte (`user_state`), « Lu » vaut pour une bibliothèque partagée (`veille_lu`) —
  mêmes lignes que la PWA.
- **Écarts voulus** : retirer une source ajoutée se fait par glissement ou menu, comme partout dans l'app ; une source ajoutée
  puis décochée peut être recochée (dans la PWA, non).
- Ce qu'écrit l'IA est venu avec A2203. **Pas encore** : la veille cherchée app fermée par le serveur.
- Essais : `-essaiVeille` pose des parutions inventées et joue PubMed sur place ; aucun essai n'appelle le réseau.

## A2203 — L'IA branchée (par API), celle de la PWA

- **Une seule voie : la fonction `ia` du serveur**, avec la clé du compte ou celle de l'établissement. Le copier-coller n'est
  pas repris : il sert, dans la PWA, à qui n'a ni compte ni clé. L'IA locale du téléphone est gardée pour plus tard (auteur).
- **Mêmes demandes, mêmes contrôles** : les consignes et les contrats sont extraits de la PWA (`natif/outils/vecteurs-ia.mjs`),
  et la lecture des réponses est comparée à la sienne — citation retrouvée mot pour mot, aucune dose écrite par l'IA, repli
  sur les questions du texte quand elle ne rend rien d'utilisable.
- **« Veille et IA »** : Utiliser l'IA, sa clé (jamais remontrée), le niveau d'usage, les réglages détaillés, une consigne par
  usage, la consommation en demandes et en tokens, sans prix. « Tout mettre en pause » arrête la veille et l'IA. « Révision »
  éteinte retire « Apprendre » de Suivi.
- **La demande dit chez qui elle part et ce qu'elle contient** pendant qu'elle est en route ; la quitter l'arrête ; rien n'est
  réessayé seul.
- **Apprendre** : Cette semaine en deux rangées (les questions de votre IA, les exercices du texte), les cas de la semaine, un
  cas au choix (élément, chapitre, sujet libre avec un document, une recommandation de PubMed ou sans source). L'étiquette
  grise « IA » marque ce qui part. La relecture compare et ne note pas : c'est soi qui juge.
- **Veille** : « Lire avec votre IA » sur le résumé, ou sur l'article qu'on joint (lu sur l'appareil) ; Lu, À confronter,
  Écarter au pied de la lecture ; la lecture d'office, éteinte au départ.
- **Rien pendant une session** (règle 11) ; une bibliothèque fermée à l'IA le reste (A899).
- **Écarts voulus** : « Voir sur la Page » sous une correction n'est pas repris (« Ouvrir l'aide » y mène). **Pas encore** :
  la veille lue app fermée, l'IA de l'établissement dans Administration.
- Essais : `-essaiIA` et `-essaiIASansCle` jouent un compte et des réponses inventés dans le simulateur ; rien ne sort.

**Ce qu'une page poussée montre voyage dans le chemin** (02/01/2027, vu sur le Mac : « Lire le résumé » ouvrait une page
blanche). La demande et la lecture étaient gardées dans des états lus seulement par `navigationDestination` : SwiftUI n'en
suivait pas le changement. Elles sont portées par l'étape (`.demande(d)`, `.resultat(l)`) ; la recherche, l'attente et le
refus de « Un cas clinique » sont lus par le corps de la feuille.

## A2204 — « Travail » : l'accueil pour soigner, un lieu pour le reste

Décidé le 1er janvier 2027, pour le build d'après. Amende A2020, A2029, A2040, A2148 (l'accueil) et A2047 (le lieu « Suivi »).

- **L'accueil ne garde que ce qui sert au soin et à la lecture** : les sessions, les lectures à reprendre, l'accès direct, les
  collections, les récents. Ni brouillon, ni révision interrompue, ni « Créer » en large (il reste sur un accueil vide, et ⌘N).
- **« Suivi » devient « Travail »** (crayon), dans les onglets, la barre latérale et le menu « Aller ». Ses trois pages ne
  changent pas : À faire · Veille · Apprendre. La section « Suivi » d'une aide ou d'un protocole garde son nom : là, c'est bien
  le suivi de cet élément.
- **« En cours »** : une seule liste, la plus récente d'abord — révision interrompue (glisser ou menu : « Abandonner la
  séance »), brouillons (d'une aide ou d'un protocole, neuf ou déjà en bibliothèque), tâches et notes commencées. Cinq lignes,
  puis « Tout afficher · n ». En large, deux colonnes : ce qu'on écrit à gauche, les tâches à droite. Rien à cet endroit tant
  qu'une session est ouverte (règle 11).
- **« Commencer », aux mots et à l'ordre de la PWA** : en large, des cartes en tête d'« À faire » ; au téléphone, un bouton en
  haut à droite. Une seule porte aujourd'hui, « Créer sans source » (« Une aide, un protocole, un fichier ») ; le bouton du
  téléphone y mène donc d'un toucher.
- **« ＋ Tâche »** est au bout du titre « À faire ». « Créer » reste dans la bibliothèque.
- La pastille de l'onglet ne compte toujours que ce qui a dépassé sa date : un brouillon n'est pas un retard.
- **En attente** : « Partir d'un PDF » et « Partir d'un tableau blanc » passeront devant « Créer sans source » quand l'atelier
  existera dans l'app. Une porte ne s'ouvre pas sur rien.
- Accordé avec la PWA (v6.84.0, A1602-A1604) : « Commencer » en intertitre, « Replier », et « Rien à faire » qui propose la
  révision et la veille sous « Apprendre et Veille » (A1580). Écart : tant que l'atelier n'est pas dans l'app, « Commencer » mène à « Créer ».
- **Une mise à jour de protocole commencée puis quittée** (gardée à part, A2210) est dans « En cours » : « Mise à jour en cours », un
  toucher la reprend. Oubli relevé par un essai le 02/01/2027, corrigé le même jour (`Bibliotheque.misesAJour`).

## A2205 — Écrire une aide ou un protocole avec l'IA branchée

Demandé par l'auteur le 2 janvier 2027. Porte A1276-A1290 de la PWA ; complète A2203, qui l'avait laissé dehors.

- **Mêmes demandes, mêmes contrôles** : les contrats sont extraits de la PWA (`natif/outils/contrats-ia.mjs`,
  `ContratsEcriture.swift`) ; la demande, la lecture d'une réponse (aide, questions, JSON abîmé), les valeurs absentes des
  sources et la relecture sont comparées aux siennes (`vecteurs-ecriture.mjs`). `EcrireIA.swift` est pur, `EcritureIA.swift`
  tient la file, `EcrivainIA.swift` mène un tour.
- **Une feuille, « Avec votre IA »** : les sources (un protocole entier ou un chapitre, des PDF, des images, une photo), la
  consigne, où cela arrive. Chez qui cela part, le compte du jour et une estimation des tokens y sont écrits, jamais un prix.
- **Fermer n'arrête rien** : ce qui s'écrit, demande ou a échoué attend dans Travail, « À traiter », avant « En cours ». L'écran
  reste allumé tant que la feuille montre l'attente ; un iPhone verrouillé suspend l'app, l'échec le dit et se relance avec
  les mêmes sources. Les fichiers ne vont pas dans la file : après une fermeture de l'app, leur texte seul repart.
- **Rien n'entre sans revue** : doutes de l'IA, valeurs introuvables dans les sources, structure, relecture par l'IA, puis
  « Intégrer en brouillon » ou « Corriger dans l'éditeur ». Seule l'absence est dite ; aucune valeur n'est proposée.
- **« Écrite d'après »** : l'aide garde son protocole (`srcP`). Quand il change, l'aide le dit en ambre sous son titre, hors
  session, et « Revoir l'aide… » cherche ses valeurs dans la nouvelle version ; « Marquer comme revue » la remet à jour.
  L'éditeur d'aide a « Faire relire par l'IA… ».
- **Portes** : « Créer », « Commencer » dans Travail, le menu ⋯ d'un protocole. Absentes sans IA branchée, et en session.
- La pastille de « Travail » compte aussi ce que l'IA a rendu ou demande (amende A2204).
- **Écarts voulus** : pas de copier-coller (A2203). **Pas encore** : le contrôle des valeurs dans l'éditeur d'un protocole
  contre ses PDF joints (A900), la veille lue app fermée, l'IA de l'établissement dans Administration.
- Essais : `-essaiIA` répond par une question, puis par une aide inventée qui porte une valeur absente de la source.

## A2206 — Une lecture d'office ne se paie pas deux fois quand deux appareils sont ouverts

**Constat (question de l'auteur, 02/01/2027).** La marque d'une lecture d'office suit le compte (A893), mais elle ne partait
qu'au passage suivant de la synchro : une parution lue sur un appareil pouvait l'être de nouveau sur l'autre, donc se payer
deux fois.

**Décision.** Avant CHAQUE lecture d'office, l'app relit l'état du compte ; une parution lue, écartée ou une lecture éteinte
ailleurs n'est plus demandée. Aussitôt après, la marque part (`Synchronisation.releverEtat`, `ServiceIA.relever`). Compte
illisible : rien n'est demandé. Aucun changement du serveur ni de ce qui est envoyé.

**Ce qui reste.** Deux appareils qui demandent dans la même poignée de secondes peuvent encore payer deux fois : le fermer
demande une réservation au serveur. Restent sur l'appareil, des deux côtés : le texte entier d'une lecture d'office, les progrès
et les cas de la semaine d'« Apprendre », une écriture « À traiter ». La PWA a le même trou, à corriger de son côté.

## A2207 — Les lectures, la révision et les textes de l'IA suivent le compte (lot commun avec la PWA)

**Demande de l'auteur (02/01/2027)** : « le suivi avec IA etc il sera bien synchronisé entre PWA et iOS et rien ne sera refait
en double ? », puis « Oui » à l'enregistrement de ces contenus sur son serveur.

**Décision.** Le format commun fait foi : `docs/formats/etat-compte.md` ; ses exemples (`etat-compte.json`) sont rejoués par
`EtatCompteTests`.
- **Deux clés de plus dans l'état personnel** : `lec` (les 40 dernières lectures de parutions, d'office ou demandées) et `appr`
  (résultats, façons de réviser, cas de la semaine). La séance en cours reste sur l'appareil. Chaque clé part à part : un serveur
  d'avant refuse les deux neuves sans bloquer les autres (`EtatEnvoi.clesEtat`).
- **Une lecture demandée est gardée** comme une lecture d'office : la rouvrir ne la repaie pas, et aucun appareil ne la refait
  d'office. Elle ne compte pas dans le plafond d'office (`lectureRecue(…, demandee:)`).
- **« À traiter »** : une ligne par texte (`ia_textes`). Un texte en cours ailleurs le dit et ne se redemande pas ; après quinze
  minutes sans changement, « L'écriture s'est arrêtée » et « Réessayer ». Intégré ou retiré sur un appareil, il part des autres ;
  la fin n'est envoyée qu'une fois l'aide ou le protocole arrivé au compte. Douze textes au plus : au-delà on refuse d'en commencer
  un, rien ne s'efface en silence.
- **La réservation** (`cle`) : le serveur la prend avant de payer ; tenue ailleurs, il répond « deja ». Une lecture d'office passe à
  la suivante ; un geste voulu (relire, changer de chapitre) part sans clé.
- **Un cas écrit sur un autre appareil** se joue sans nouvel envoi : « déjà écrit · jouer le cas ».

**Ce qui reste.** Une réponse perdue en route est payée et perdue : le serveur n'en garde aucune. Les PDF et images joints à une
écriture ne quittent l'appareil que pour le fournisseur choisi : « Réessayer » depuis un autre appareil n'envoie que leur texte, et
le dit. Le registre (§ 3) et le schéma du serveur sont du lot commun ; sans eux, tout reste comme avant sur l'appareil.

## A2208 — « Travail » prend la mallette

**V : « je n'aime pas trop l'icône travail dans le dock, on peut mieux faire? »**, puis « Mallette » choisie sur quatre dessins
montrés dans la vraie barre. Le crayon (`pencil`) était un trait fin, à moitié caché par la pastille du nombre de tâches.
L'onglet porte `briefcase` ; le système la remplit dans la barre de l'iPhone, comme ses voisines. Le crayon reste à « Modifier » et
« Nommer… », des gestes et non un lieu. La PWA a le même crayon dans sa colonne de gauche (`uiIcon('pen')`) : à changer aussi.

**Formes écartées** : le bac de réception, la liste cochée (elle fait penser à une aide), la feuille et le crayon.
