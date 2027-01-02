# L'app native : la chasse aux bugs (31/12/2026)

Lecture de l'app entière (noyau, écrans, compte, montre, activité en direct) face à la PWA. Règle de l'auteur : « Mesure
chaque bug […] et corrige seul sauf s'ils te posent problème ». Chaque défaut du noyau a donc un essai, observé en ÉCHEC
sur l'ancien code quand c'est dit. Les vues ne se compilent que sur le Mac : ce qui y reste à voir est dit.

## A2070 — La session

- **« Vu » d'un minuteur** : une échéance déjà vue ne taisait plus la suivante (`remettre` repose `vu`). `cycles` n'est
  jamais remis à zéro, à la différence de la PWA : c'est la clé qui empêche une alarme de sonner deux fois.
- **Annuler un geste décoche l'étape qui l'a compté** ; un compteur ajouté en session puis retiré laisse son nom à ses
  repères, et un compteur neuf prend le premier numéro libre (échec observé).
- **La ligne d'information d'une aide en session**, et une session dont l'aide a disparu, rangée dans l'historique.
- **L'activité en direct** : après une fermeture par le système, une activité sans session restait sur l'écran verrouillé
  jusqu'à 8 h. Au lancement et au déverrouillage, celle d'une session vive est reprise, les autres se ferment — seulement
  si les sessions ont pu être lues (`sessionsLues`). Terminer une session ne ferme plus l'activité de l'autre.

## A2071 — Les données et la synchro

- **Ranger dans une catégorie** posait l'identifiant d'une AUTRE bibliothèque (échec observé) : chaque élément va dans
  la catégorie de même nom de la sienne, sinon il ne change pas (`selCatPlan`, A483) ; les menus ne proposent que les
  catégories des bibliothèques concernées, une fois par nom.
- **Les dates « AAAA-MM-JJ » sont grégoriennes** même sur un appareil réglé sur un autre calendrier (échec observé : 2569).
- Une préférence illisible ne vide plus les autres ; la date d'un élément ne recule jamais ; import, reprise d'envois,
  réponses du serveur, « Quitter le partage », miroir de la montre trop lourd (> 60 000 octets).

## A2072 — Les annotations d'un PDF

- **Page tournée (`/Rotate`)** : texte, tampon, image, signature et passages marqués suivent la page affichée
  (`hautGauche`, `boiteDroite`, `coins`), la copie téléchargée aussi — applique A1517.
- **À l'écran, PDFKit tourne déjà le calque d'une page tournée** (essai iPad : texte couché, tampon en pavé noir). Le
  dessin se fait dans le repère de l'écran, d'après l'angle mesuré entre le calque et la vue (`versEcran`).
- **« Choisir », page plus haute que l'écran** : tirer l'annotation choisie faisait défiler la page (essai iPad, 3 fois
  sur 3). Le doigt posé sur elle ou sur une poignée retient le défilement (`RetientAnnotation`) ; ailleurs, il défile.
- **La copie garde le rognage** : une page rognée (`cropBox`) y était rendue entière, ce que le rognage cachait compris. Elle
  montre maintenant le cadre affiché. Limite : le contenu hors du cadre est masqué, pas effacé — il reste dans le fichier
  pour qui l'ouvre avec un outil d'édition, comme dans le fichier d'origine. L'effacer demanderait d'aplatir la page en
  image, donc de perdre son texte.
- **Un toucher dans le vide quitte l'annotation choisie** avec « Choisir », comme dans la PWA.
- **Une annotation tirée s'arrête au bord de sa page** (`resteLa`) — applique A1519.

## A2073 — La vitesse (mesurée sous Linux, avant → après)

| Geste | Avant | Après |
|---|---|---|
| Recherche, 40 éléments longs | > 45 s | 285 ms, puis 16 ms |
| Ouverture, 400 aides et 300 protocoles | 955 ms | 225 ms |
| Enregistrer une aide parmi 400 | 296 ms | 74 ms |
| Relecture d'un protocole de 48 000 caractères (à chaque frappe) | 320 ms | 60 ms |

Les expressions sont compilées une fois. La dernière ligne est mesurée sans optimisation, les autres avec.

## A2074 — Le papier

- **Un PDF ne coupe plus une ligne en deux** (compte rendu, Page) : `CoupePages` cherche un vide dans le dernier quart de
  la page ; sans vide (grande image), la coupe reste à la hauteur de la page.
- **Chaque feuille dit son aide et son rang** : la Page d'une aide de 30 blocs sortait en 7 feuilles, « Page 1 sur 2 » sur la
  sixième, « page 2 sur 2 » sur la septième, rien sur les autres. Les feuilles se numérotent après la coupe
  (`CoupePages.feuilles`) : le nom de l'aide et la date de validation en tête, « Page n sur m » au pied de toutes. Le compte
  rendu suit, avec l'heure de début de la session (deux soins sur la même aide ne se mélangent pas). À l'écran, la Page
  garde ses deux feuilles. L'app native n'imprime pas les protocoles.
- Les chiffres clés d'un compte rendu : deux compteurs de même nom s'affichent tous les deux.

## A2076 — Une feuille se pose sur la page, jamais sur une `Section`

Dans l'éditeur d'aide, toucher une vignette d'« Images et références » ouvrait la fiche de l'image, puis la refermait avec
l'éditeur entier (iPhone, 3 fois sur 3) : on ne pouvait ni légender, ni remplacer, ni retirer une image. SwiftUI répète sur
chaque rangée un modificateur posé sur une `Section`, un `ForEach` ou un `Group` à plusieurs enfants : la même fiche se
présentait plusieurs fois. Les présentations (fiche, compression, Photos, Fichiers) sont maintenant posées une seule fois sur
la page (`EtatImages`, `PresenterImages`). Toute l'app relue : aucun autre cas. Ce qui était écrit n'était pas perdu,
l'éditeur enregistre à chaque geste et quand il disparaît.

## A2075 — Tout ce qui s'exporte se réimporte (applique A1555)

- **L'app refusait ses propres exports de plus de 256 Mo** (« Fichier illisible ») et en perdait la fin, sans un mot,
  au-delà de 1 000 fichiers (échecs observés : 300 Mo ; 999 documents lus sur 1 100). Les pièces non compressées d'une
  archive sont maintenant des morceaux du fichier, jamais des copies ; les bornes anti-« zip bomb » (A670) restent entières
  pour ce qui se décompresse et pour une archive dans l'archive. 300 Mo se lisent en 0,9 s. Porte : 2 Go.
- **Un export de la PWA en plusieurs fichiers se réunit** (`serie`) : on choisit tous ses fichiers d'un même geste, dans
  n'importe quel ordre. Un fichier manquant est nommé avant toute écriture (« Il manque le fichier 2 sur 3 »).
- **Reste** : l'app native écrit toujours un seul fichier, préparé en mémoire. Un très gros export (plusieurs centaines de
  mégaoctets) peut donc échouer sur un iPhone ; et des fichiers d'exports différents s'importent un par un.

## A2077 — Supprimer une tâche de suivi pose la question

Dans l'app native, une tâche partait au premier toucher, sans question ni retour, pour toute l'équipe quand elle était
partagée. La question de la PWA est reprise : elle nomme la tâche et dit si l'équipe la perd (liste, menu et feuille).

## A2078 — Un refus du serveur n'arrête plus la synchro, et les droits perdus se rattrapent

Second audit. Chaque défaut a d'abord été reproduit devant un faux serveur qui refuse comme le vrai : PostgREST refuse
l'envoi ENTIER pour une seule ligne fautive (`SondesRefus.swift`, rouge avant, vert après).

- **Une aide refusée bloquait tout ce qui suit** (catégories, suivi, notes, annotations, historique, fichiers, images), à
  chaque passage. Le refus se dit maintenant à la fin, comme dans la PWA (`pushErr`) ; un rangement refusé de même.
- **Une ligne refusée retenait les autres de son lot** : tâches, notes, sessions ne partaient plus jamais ; pire, les
  annotations d'un PDF étaient notées « envoyées » alors qu'aucune ne l'était. Le lot refusé repart ligne par ligne
  (`parLots`), huit refus sans une acceptée arrêtent là. **La PWA garde ce défaut** (`_annPush`, `_syncSuivi`).
- **Droits perdus** (`_reclaimBlocked`, absent de l'app native) : une modification faite ici dans une bibliothèque où l'on
  n'écrit plus restait bloquée sans un mot. Elle va au Perso, la version de l'équipe revient, Moi › Compte le dit
  (« Non publiées ») ; une suppression est annulée.
- **Identifiant d'un autre compte** (`reassignFicheId`, absent aussi) : une aide reçue d'un collègue par export était
  refusée à vie. Elle prend une identité neuve ; note, suivi, épingle, collections, versions et historique suivent.
  Seulement si ce compte écrit bien au Perso ; jamais pendant sa session ni sous les yeux de qui la lit.
- **Réseau mort** : trente aides en attente faisaient trente et un délais de deux minutes. Une question brève
  (`reseauMort`) distingue un réseau mort d'un envoi trop lourd, et arrête tout de suite dans le premier cas.
- **Bornes de la table** : une tâche modifiée (2 000) ou une note (10 000) se comptait en caractères affichés ; des accents
  décomposés ou des emojis la dépassaient, et le serveur la refusait à vie. Même compte que la PWA maintenant.

## A2079 — Les écrans d'une session partagée disent la même chose, et une note écrite deux fois se garde

Second audit, sondes de convergence à graine fixe (`SondesConvergence.swift`) : trois écrans d'une session partagée, puis
deux appareils d'un même compte, agissent au hasard sur un réseau qui perd des réponses ; au calme, ils doivent se dire la
même chose. Avant correction, 118 parties de session partagée sur 300 finissaient sur des écrans différents, pour de bon ;
après, aucune.

- **Un geste de l'hôte fait pendant l'aller-retour ne partait jamais** : il entrait dans la base d'émission sans avoir été
  envoyé. Même chose quand l'aller-retour échouait. Chaque tour émet maintenant ce qui s'est passé entre-temps.
- **L'hôte sautait ses propres évènements** : quand deux gestes se croisaient, la valeur la plus ancienne restait chez lui
  seul, et un miroir refait de zéro lui rendait d'anciennes valeurs (A706, jamais porté). L'ordre du fil départage tout le
  monde ; ce qui attend dans la file se plie par-dessus.
- **L'ancre d'un minuteur voyage en heure du serveur** (A659, jamais porté) : une horloge en avance de 30 s montrait le
  cycle de RCP à 90 s au lieu de 60. Un minuteur déjà juste n'est pas touché, pour ne pas reposer ses alarmes à chaque tour.
- **Une note personnelle écrite hors ligne effaçait celle, plus récente, d'un autre appareil**, sans un mot. Les deux
  textes se gardent, l'un sous l'autre. La PWA garde ce défaut (la note en attente gagne).
- **Un rangement renvoyé juste après une réception partait avec une date plus ancienne** que celle du serveur.
- **Vérifié sans défaut** : aides, protocoles, corbeille, tâches, accès direct et collections convergent, et aucun titre
  écrit n'a disparu sans laisser de version.
- **Reste, comme dans la PWA** : deux personnes qui comptent la même dose au même instant n'en comptent qu'une ; les deux
  heures sont au journal. La PWA saute aussi ses propres évènements hors d'un rejeu (`onEvents`).

## A2080 — Le second audit : l'app jouée au hasard, et les corrections de la PWA jamais reprises
Chaque défaut ci-dessous a été **mesuré avant** d'être corrigé, puis remesuré par le même essai.

- **Un geste de la montre reçu en retard faussait le minuteur du cycle.** « RACS » ou « Pause » fait hors de portée et
  reçu cinq minutes après écrivait un temps écoulé de −300 s : jusqu'à sept minutes sans alarme à la reprise. « Cycle
  suivant » touché une demi-seconde avant la fin et reçu une seconde après comptait deux cycles. `revenirAuCycle` rend la
  phase du cycle où le geste a été fait ; le journal se range dans l'ordre des heures (`rangerSiEnRetard`). Un numéro de
  cycle déjà sonné ne revient jamais (il dédoublonne les alarmes).
- **Retirer un geste faisait vibrer la montre** : le minuteur échu était reposé, donc de nouveau senti.
- **L'heure du serveur, dans une session partagée, se mesurait depuis l'envoi qui précédait la lecture** : 90 ms à côté pour
  un trajet de 180 ms, portés dans l'ancre des minuteurs. Elle se mesure sur son propre trajet. La PWA garde l'écart.
- **Importés ensemble d'un autre espace, les éléments perdaient leurs liens entre eux** (A1557, jamais porté) : « Voir
  aussi », complication qui ouvre une autre aide, protocole source.
- **Un export fait avant qu'une image soit reçue ne le disait pas** (A1559, jamais porté) ; la question « Avec ou sans les
  fichiers joints » ne se posait même pas. Les vidéos absentes étaient dites « document PDF ».
- **Une copie faite dans Perso avant d'avoir reçu ses images ne les recevait jamais** (A1560, jamais porté). L'app cherche
  aussi dans les bibliothèques qu'on lit, sans rien noter de plus, puis remonte l'image au chemin de la copie.
- **La recherche lisait les étoiles et les barres autrement que la lecture** : « ** » isolé, ligne à une seule « | ».
- **La première recherche d'une grosse bibliothèque durait plusieurs secondes** (400 aides et 300 longs protocoles, mesuré
  sur la machine d'essai) : 6,4 s à la première lettre, 160 à 320 ms aux suivantes. Le texte est préparé en fond deux
  secondes après l'ouverture (jamais pendant une session), en 2,8 s ; l'extrait ne se calcule que pour les rangées
  dessinées (56 à 157 ms par lettre) ; le vocabulaire de la correction est gardé (350 → 5 ms). Mêmes résultats que la PWA.

**Vérifié sans défaut** (`SondesSession`, `SondesMontre`, `SondesImport`, `natif/outils/hasard.mjs`) : session relue, app
suspendue, défaire, plan d'alarmes, 6 250 archives abîmées, 150 exports au contenu abîmé, aller-retour complet, et plus de
60 000 cas comparés à la PWA (blocs, Markdown, éditeur, tableaux, recherche, migration, annotations). Les écarts restants
sont ceux d'un contenu déjà illisible (un bloc qui est une liste, un titre qui vaut `false`).

**Reste, sans effet mesuré** : une app suspendue dans le quart de seconde qui suit un départ ne rattrape pas les débuts de
cycle de la Frise.

## A2081 — Un bloc vide touché un peu trop bas reste ouvert ; les essais se répartissent
- **Un bloc de texte neuf disparaissait quand on le touchait** (essai iPad, vu deux fois sur le Mac). Le fond de la page
  referme le bloc ouvert, et un bloc vide refermé est retiré : une ligne haute de 20 pt se perdait pour un toucher à
  côté. `toucherLeVide` garde ouvert un bloc touché, ou un bloc VIDE touché à moins de 24 pt ; plus loin, le vide referme
  comme avant. La règle est essayée dans le noyau ; que ce toucher soit bien celui de l'iPad reste à confirmer sur le Mac.
- **Le texte d'une annotation qu'on n'a pas le droit de modifier ne s'ouvre plus en modification** (outils Choisir et
  Écrire). Constat de lecture, non reproduit : il faut un compte et une bibliothèque partagée.
- **Les 72 essais de l'écran sont rangés en neuf classes** (`Essais*.swift`, outils dans `EssaisCommuns`) : Xcode ne
  répartit que des classes entre simulateurs. Aucun essai retiré ni renommé. Deux plans dans le schéma « Essais » :
  `Tout` par défaut, `Surete` (23 essais : session, alarmes, minuteurs).
- **`TEST_RUNNER_ESSAIS_RAPIDES=1`** étend la lecture rapide à tous les essais et remplace les pauses fixes par l'attente
  de l'effet, bornée par la même durée. Éteinte tant qu'une même série, avec et sans, n'a pas donné les mêmes résultats.

## A2082 — Suite du second audit : compte gardé derrière un filtre, premier geste d'un invité, métronome après un casque
Mesurés avant et après par le même essai du noyau :
- **La page de blocage d'un réseau d'hôpital déconnectait le compte.** Rendue en 400, 401 ou 403 au moment où le jeton se
  renouvelle, elle passait pour un refus du serveur : l'espace changeait et les aides du compte quittaient l'écran. Seul un
  refus écrit dans le format du service d'identité déconnecte (`refusDuServeur`). La PWA se déconnecte encore.
- **Ce qu'un invité cochait pendant son tout premier échange disparaissait** de son écran et n'arrivait jamais à l'hôte
  (jusqu'à 25 s sur un réseau lent). Sa session neuve sert de point de départ dès l'entrée dans le partage.
- **Lire une vidéo la recopiait en mémoire puis au dossier temporaire**, sur le fil principal (57 ms pour 64 Mo sur la
  machine d'essai, plus la mémoire) ; une copie interrompue restait tronquée pour toujours. Un second nom pointe
  maintenant les mêmes octets (0,3 ms).
- **App arrêtée pendant un partage suivi en invité, un essai ou une copie : le dossier restait** au dossier temporaire
  jusqu'à ce que le système le vide. L'app efface ses propres restes à chaque lancement (`Temporaires`).

Corrigés d'après le code et le comportement du système, à confirmer sur l'appareil :
- **Le métronome ne repartait ni après un appel ni après un casque connecté ou coupé** : le relancer AU DÉBUT de l'appel
  échouait et faisait oublier qu'il battait ; un changement de sortie arrête le moteur, et rien ne l'écoutait. Il se tait
  pendant l'appel, repart après, et au retour au premier plan. L'alarme rejouée sur un moteur arrêté le relance aussi.
  Mesuré sur le Mac (changement de sortie simulé) : muet avant, il bat après, dans les deux cas. Un vrai appel et un vrai
  casque restent à essayer sur un iPhone.
- **« Affichage et alarmes » disait encore « refusées »** au retour des réglages du système.
- Le plan `Surete` compte 23 essais.

## A2083 — Troisième audit : ce que l'éditeur accepte est ce que l'app garde
Trouvés en jouant les éditeurs au hasard (suites de gestes à graine fixe) ; chacun rouge avant, vert après.
- **L'éditeur d'aide laissait écrire ce que la relecture coupe.** Une étape de plus de 500 caractères s'affichait entière,
  puis perdait sa fin au lancement suivant, sans un mot. De même une réponse (200), une note (500), une complication
  au-delà de la huitième, un lien vers un bloc supprimé. L'éditeur applique désormais les bornes de `Migration` en
  écrivant (`Aide.borner`, `publiable`), et dit sous le champ que la longueur maximale est atteinte. Même règle pour un
  texte d'annotation, une tâche de suivi et une note.
- **L'app se fermait** dans un protocole importé : un encadré écrit sur une seule ligne (`> [!warn] texte`), ouvert, puis
  « À la ligne » sans avoir rien tapé. La position était comptée dans le texte montré et appliquée au texte écrit.
- **Une réponse commencée sous une note de PDF** se perdait quand iOS fermait l'app : elle est gardée sur l'appareil.
- **Écrire juste après une annulation** n'avait pas de point de reprise : l'annulation suivante remontait trop loin.

Pourquoi cela avait échappé : les essais n'écrivaient que des textes courts, sur des contenus que l'éditeur produit
lui-même. Les sondes `SondesEdition` et `SondesBlocs` jouent des suites longues, sur des contenus importés aussi.

**Non mesuré, probable dans la PWA** : `edSnapshot` ne borne pas une étape, `migrate` la coupe à 500.

## A2084 — Audit systématique : ce qui se passe pendant une attente, et ce qui arrive en retard
Demande de l'auteur : « à chaque passe tu trouves des bugs ; donc il doit y avoir des éléments que tu rates ; sois
systématique ». Au lieu de relire, on épuise des listes : chaque requête du réseau × chaque panne, chaque écriture × l'app
tuée, chaque geste × chaque attente, des sessions tirées au hasard jouées par les deux apps. Chaque défaut ci-dessous a été
reproduit avant d'être corrigé, puis rejoué.

**Perte de données, usage quotidien**
- **Ouvrir une aide défaisait les collections, épingles et catégories rangées sur un autre appareil** (12 essais sur 12). Le
  rangement se compare par une empreinte ; un dictionnaire s'écrit dans un ordre tiré au hasard, elle changeait donc toute
  seule : l'appareil se croyait modifié et renvoyait sa version ancienne. L'empreinte est triée (`sigRangement`), comparée par
  contenu (`rangementEgal`), et l'usage d'une aide ne la relit plus (`enregistrerPreferences(range:)`).
- **Une tâche ou une annotation écrite hors ligne n'arrivait jamais aux autres appareils** si elle partait plus de 60 s après
  avoir été écrite : elle portait l'heure de l'écriture, déjà dépassée par leur curseur. Elle porte l'heure de l'ENVOI. Pour
  ce qu'une version d'avant ou la PWA a déjà envoyé en retard : une relève entière par jour (`releverEnEntierSiDu`), et une
  à la première ouverture d'un document. **La PWA a le même défaut** (`_syncSuivi`, `_syncAnn`), non corrigé ici.
- **Un geste fait pendant un envoi se perdait** : élément effacé ou tâche supprimée qui revenaient, épingle ou collection
  oubliée. L'empreinte se prend avant l'envoi (`rangementEnvoye`), l'effacement laisse sa tombe (`marquerEnvoyes`).
- **Première connexion d'un appareil déjà utilisé** : ce qui était rangé ici était remplacé par le rangement du compte. Les
  deux s'ajoutent (`garderCeQuiEtaitIci`) ; les exemples modifiés ne sont plus retirés.
- **Une page de l'hôpital (portail) rendue à la place d'une réponse** passait pour une réponse vide : les suppressions et les
  fichiers en dépendaient. Une réponse illisible est une panne (`Compte.lisible`).
- **App tuée entre deux écritures** : session perdue en la terminant, élément rangé dans une catégorie disparue, import à
  moitié rangé. L'ordre des écritures laisse toujours l'ancien ou le nouveau, jamais rien.
- **Éditeurs** : l'app quittée ou mise en arrière-plan dans la seconde qui suit la frappe écrit d'abord (`enPartant`). Écrit
  d'après le code, à essayer sur le Mac.

**Session**
- **Un minuteur relancé par une coche s'arrêtait en quittant la boucle** ; la PWA le laisse tourner. Le geste du soignant
  l'emporte sur la règle de la boucle (`Grace.arme`).

**Confidentialité** (non reproduit sous Linux, à mesurer sur le Mac)
- `URLSession.shared` peut garder sur le disque des réponses et leurs demandes, jeton compris, après la déconnexion. L'app
  parle au serveur sans cache ni cookie, et vide l'ancien cache au premier envoi.
- Le PDF d'une page d'aide échappait au ménage du dossier temporaire ; il est rangé dans un dossier reconnu.

**Vérifié sans défaut** : 28 fonctions du serveur et leurs paramètres face au schéma ; 142 000 états de session identiques à
ceux de la PWA. Deux écarts gardés, où l'app native est plus juste : la × du journal rend aussi le minuteur au-delà de dix
secondes ; « Reprendre » après une complication ouverte sur un bloc déjà visité revient au passage interrompu.

**Pourquoi cela avait échappé** : les essais jouaient chaque geste une fois l'attente finie, sur un réseau qui répond, avec un
seul appareil modifié à la fois, et une horloge d'essai placée dans le futur qui cachait les retards. Une empreinte instable
se voyait encore moins : elle ne perd que ce que l'AUTRE appareil a fait.

**Reste connu** : `changerIdentite` interrompue peut détacher une note ou une épingle ; un import « tout remplacer »
interrompu laisse l'ancien contenu à la corbeille, d'où il se reprend.

Outils gardés : `SondesReseau` (`SONDES=1` pour la série entière), `SondesDisque`, `SondesTransport` (`SONDE_HTTP=1`),
`natif/outils/hasard-session.mjs` avec `SondesSessionPWA`.

## A2085 — L'app devant le vrai schéma, et les écrans d'un compte connecté
Demande de l'auteur : couvrir ce que l'audit d'A2084 n'avait pas pu jouer. `natif/outils/serveur/` est un Supabase de poche :
le vrai `supabase/schema.sql` dans un Postgres local (PGlite, installé hors du dépôt), et devant lui ce que l'app appelle.
Il ne touche ni à la production, ni à un compte réel. `SondesServeur` y joue le noyau, `EssaisCompteConnecte` les écrans
(simulateur seulement, `-essaiServeur` : `ServeurEssai` n'est pas compilé dans l'app livrée).

**Reproduits, puis corrigés**
- **Un document encore en route manquait trente minutes.** L'élément part avant son fichier ; un collègue qui se synchronisait
  entre les deux notait le fichier introuvable et ne le redemandait plus d'une demi-heure (A770), même à la main. Le répit
  part de 50 s et double jusqu'à 30 min (`absent`) ; « Synchroniser maintenant » et tirer la liste l'oublient
  (`passerSansRepit`). La PWA a la même construction (`attAbsentRecent`), non mesurée.
- **Espace plein** : l'app montrait le JSON du serveur sous « Erreur inattendue ». Elle dit le quota, comme la PWA (A688).
- **Un document refusé par le serveur ne se disait pas** : on le croyait chez ses collègues. Il se dit à chaque passage tant
  qu'il est cité ; le vrai statut d'un refus du stockage est dans son corps (`statusCode`), sous un 400.
- **Deux demandes d'alarme qui se croisent** pouvaient laisser une alarme non reposée, sans un mot (course jouée sur un modèle) :
  l'autorisation est lue dans la passe, `apres` est synchrone ; une alarme non posée se retente toutes les 30 s, et l'en-tête
  de session le dit.
- **Un lecteur ouvert avant l'arrivée du document** attendait sans fin : il relit toutes les 2 s.
- **Un brouillon repris** rouvrait le clavier sur le titre à chaque fois ; une fois par brouillon, comme la PWA (`TitreDejaVise`).
- **À l'import, un texte trop long** (étape de plus de 500 caractères, protocole de plus de 50 000) était coupé sans le dire : sa
  rangée l'annonce (`Migration.coupera`). La PWA ne le dit pas d'une étape.
- **Le PDF d'une aide** portait son code (« acr ») ; il porte son titre, comme la PWA (A393 ; `Echange.nomDuPapier`).
- **Une session vive disparaissait si le compte changeait pendant elle** (session de compte refusée par le serveur, ou connexion
  dans Moi) **puis que l'app était fermée** : la relance ouvrait l'espace du nouveau compte, la session restait dans l'autre. Le
  dernier espace ouvert, s'il garde une session vive, se rouvre ; l'app bascule à sa fin (`Espaces.aOuvrir`). Prouvé avant et après.
- **Une activité en direct sans session**, si iOS relance l'app en fond : elle ne se fermait que depuis un écran (`.task`). Elle se
  ferme aussi depuis `init`. Lu dans le code ; à mesurer sur le Mac.
- **Les essais d'écran** : un élément à cheval sur le bord de la page n'est plus « visible » (`pageDuTelephone`, `entierDansLaPage`),
  et `lancer` relance une fois l'app que iOS avait rouverte sans nos arguments (cause de `testAnnoterUneImage`).

**Vérifié sans défaut** : trois appareils et deux comptes au hasard, avec coupures, erreurs et pages de portail ; un compte en
attente, refusé, supprimé ; le dernier administrateur ; une bibliothèque supprimée pendant une session (la session tient) ;
un jeton expiré ; les dates de Postgres. Le même parcours passe devant un vrai projet Supabase de test (`SondesServeurReel`,
adresse et comptes par l'environnement, jamais dans le dépôt) : aide, PDF, image, note, tâche, session, conflit, corbeille,
bibliothèque à deux avec annotations et brouillon, session partagée, suppression des comptes.

**Voulu (décision de l'auteur, 31/12/2026)** : quand « Valider chaque nouveau compte » est désactivé, « Suspendre » un compte ne
bloque pas l'accès à son Perso (`my_status`, `is_approved`), dans l'app comme dans la PWA. L'app est hors ligne avant tout, la
synchronisation est optionnelle. Ne plus le relever comme un défaut.

**Reste connu** : `changerIdentite` interrompue (une réparation rare, une fraction de seconde) ; l'export en un seul fichier.

## A2086 — L'échéance d'un cycle se voit, et l'app ne parle plus d'« app fermée »

Deux retours de l'auteur sur son iPhone, le 31/12/2026.

- **Un cycle qui repart seul ne montrait rien** session à l'écran : un son et une vibration seulement. Il n'est jamais « échu », donc
  rien ne passait à l'ambre. La PWA, elle, éclaire tout l'écran (`flashScreen`). L'app fait de même à toute échéance (`EclatAlarme` :
  l'ambre s'efface en 2 s, une fois, sur chaque écran d'une session, « Réduire les animations » compris). La ligne du temps
  dit pendant 15 s ce qui vient de sonner, comme l'activité en direct (`Horloge.vientDeSonner`). VoiceOver l'entend aussi
  session à l'écran.
- **« L'app pense qu'elle a été fermée »** : l'avis « △ App fermée : alarmes jusqu'à… » parlait de l'avenir et se lisait au passé.
  Il paraissait dès qu'un minuteur partait ; avec deux cycles qui bouclent, plus de 40 min avant l'heure en cause, alors que chaque cycle
  repousse cette heure. Il ne paraît plus qu'à moins de 5 min (`PlanAlarmes.aDire`), et tous ces avis disent « si vous quittez
  l'app ». Aucune coche, aucun temps n'était perdu. Confirmé par
  sa capture (cycle réglé à 20 s, 60 notifications, donc 20 min). Le bandeau poussait aussi la page de 33 points, et « Continuer » passait
  derrière le panneau ; il n'est plus sur la page.

## A2087 — Une échéance se date d'elle-même, jamais du réveil de l'app

Mesuré deux fois sur iPhone, le 31/12/2026 : « Arrêter » sur l'alarme d'un cycle de 2 min, app rouverte 98 s plus tard ; l'accueil, le
bandeau et la ligne du temps disaient encore « △ Analyse du rythme ». Un avis périmé fait refaire l'analyse au mauvais moment.

- **Deux causes.** L'horloge datait l'échéance de l'heure où elle la constatait : au réveil, une échéance vieille de 98 s passait pour neuve.
  Et l'annonce hors de la session (`Horloge.annonces`) n'avait pas de fin : elle restait tout le cycle suivant.
- **L'heure de l'échéance elle-même** (`Session.derniereEcheance`), et quinze secondes à partir d'elle (`AnnonceCycle`), partout.
  Un cycle qui boucle, constaté plus tard, ne sonne pas, n'éclaire pas l'écran et ne s'annonce pas : le système a prévenu à l'heure.
  Au poignet aussi.
- **« Arrêter » et « Vu » hors de l'app** retirent l'annonce tout de suite (`Horloge.vueHorsDeLApp`).
- **Un minuteur simple ne change pas** : échu, il se dit jusqu'à « Vu », et il sonne même constaté tard.

## A2088 — Un minuteur jamais lancé le dit au compte rendu

« Cycle RCP (2 min) 00:00 · 0 cycle » se lisait comme un minuteur lancé puis arrêté aussitôt. Le compte rendu écrit « Pas lancé ». La ligne
reste, comme un compteur à zéro : ne pas l'avoir lancé est une information. Remis à zéro après avoir tourné, il garde ses chiffres.
Écart assumé avec la PWA, qui écrit encore « 00:00 · 0 cycle ».

## A2089 — Les boutons du cycle restent après l'échéance

Filmé sur 9456ec4, panneau fermé : à l'échéance, « △ Analyse du rythme » paraissait et, dans la même image, « ✓ Analyse du rythme »
et « RACS » partaient, pour 1 min 45 sur un cycle de 2 min. C'est à ce moment qu'on analyse et qu'un pouls peut être repris.

- **Ils restent un quart du cycle, trente secondes au plus** (`Session.analyseAttendue`) : quinze ne couvraient pas une analyse suivie
  d'un choc. Ils partent dès que l'analyse est dite.
- **« ✓ Analyse » touché là ne compte pas un second cycle** (`Session.analyseFaite`) : l'échéance a déjà compté le sien. Le temps
  repart du toucher, l'annonce s'arrête, le numéro ne bouge pas. Même règle depuis la montre. Avant l'échéance ou plus de trente
  secondes après, le toucher compte un cycle, comme avant. Écart assumé avec la PWA, qui en compte deux.
- **Ils partent d'un coup, sans fondu** : les trois touches prennent leur place dans la même image, et ce qui s'effaçait encore se
  voyait derrière elles, même coupé.
- Témoins : `lAnalyseDiteApresLEcheanceNeComptePasDeux` (noyau), `testLesBoutonsDuCycleRestentApresLEcheance` (écran, dans `Surete`).

## A2090 — Trois débordements en très grand texte

Vus sur le Mac, en taille d'accessibilité. « Enregistrer… » du compte rendu couvrait le contenu : il plafonne comme « Démarrer », et
l'appui long l'agrandit. « Vue d'ensemble », au bas de la session, passait sur deux lignes : une seule. Une rangée de liste dont le titre
passe sur deux lignes (« Sessions passées ») touchait le bord de sa carte : 8 pt au-dessus et au-dessous, sans effet sur une ligne.
L'essai `testAccesGrandTexte` ne voyait pas les entrées de menu de plus de 120 pt : sa borne passe à 320 pt en grand texte.

## A2091 — Se connecter synchronise tout de suite

Mesuré sur 075eff0, iPhone et iPad, serveur local : après la connexion, aucune requête pendant au moins 30 s, « Pas encore
synchronisé ». La boucle de synchro partait avant que l'espace du compte soit ouvert ; la garde qui interdit d'envoyer l'espace d'un
autre rendait la main, et la boucle dormait 60 s. L'ouverture de l'espace (`basculer`) lance maintenant la synchro elle-même : à la
connexion, en passant d'un compte à un autre, et à la fin d'une session vive qui retenait la bascule. À la déconnexion, rien ne part.

## A2092 — Une action destructrice est rouge en entier, icône comprise

Vu par l'auteur sur iPhone (075eff0) : dans les menus, « Supprimer… » avait son texte en rouge et son icône en bleu. La teinte de l'app,
posée à la racine, l'emporte sur le rôle pour l'icône seulement. Les 18 boutons destructeurs à icône (menus, menus d'appui long, listes)
écrivent leur teinte, `.tint(Color.Contrat.crit)` ; `natif/outils/commandes.py` refuse le prochain qui l'oublierait. Témoin d'écran :
`testSupprimerPuisRestaurer` compte les points rouges et bleus de l'entrée.

## A2093 — Le compte connecté, joué contre un vrai serveur d'essai

Les 15 essais du compte ont tourné sur le Mac (iPhone et iPad, serveur Supabase local, 4accd46) : aucune donnée perdue, doublée ni
écrasée, première synchro en 7 s au plus. Neuf étaient rouges par leur propre faute, corrigés ici (`EssaisCompteConnecte`,
`EssaisCommuns`, le coffre d'essai de `ServeurEssai`). Trois défauts de l'app :

- **« Bibliothèque « … » créée. » restait affiché** après la suppression de cette bibliothèque : le message part dès qu'on ouvre
  « Gérer la bibliothèque » ou « Nouvelle bibliothèque ».
- **Sur iPad, la page restée ouverte ne disait pas la réponse d'un administrateur** : tant qu'une demande attend et que l'app est au premier
  plan, la page la relit toutes les dix secondes ; aucune requête sinon.
- **Dix champs ne disaient que leur exemple à VoiceOver** (« Facultatif », « XXXX-XXXX ») : ils portent leur nom.

Et le refus « touchez « Créer la bibliothèque » » nommait un bouton qui s'appelle « Créer ».

## A2094 — Une image a son fichier, elle n'est plus réécrite avec tous les protocoles

Mesuré sur un compte de 161 protocoles et 274 images (70 Mo), iPhone simulé, serveur local : 40 s de réception, 13,8 Go écrits, le fil
principal pris 37 s. Chaque image reçue réécrivait `protocoles.json` en entier, toutes les images en base64 dedans ; modifier un seul
protocole aussi. Reproduit au noyau (Linux, « release ») : 37,2 s, 300 ms au pire par image, 13,3 Go. Après : 0,7 s, 13 ms, 97 Mo ;
un protocole modifié, 300 ms → 11 ms.

- **`MagasinImages`** : dans `aides.json`, `protocoles.json`, `versions.json` et `brouillons.json`, une image de plus de 4 Ko a son fichier
  (`images/<uuid>.txt`, la data-URL à l'octet près) ; le JSON la porte dans `imgAttente`, avec le nom du fichier en plus. Le modèle en mémoire, l'export et la synchro ne changent pas.
- **Rien ne se perd** : l'image s'écrit avant le JSON qui la nomme ; refusée par le disque, elle reste dans le JSON ; un fichier d'avant se lit tel
  quel et se convertit à son prochain enregistrement ; tuée au milieu, l'app retrouve l'ancien fichier intact. Une image présente mais
  illisible fait attendre son fichier (`bloques`, A2052) ; absente ou tronquée, elle redevient une image en attente du serveur.
- **Le ménage se fait au lancement**, jamais si un fichier est bloqué, retenu ou mis de côté : il nomme peut-être l'image.
- **Des images reçues à la suite** s'enregistrent toutes les deux secondes (`ecrireSerie`), puis à la fin.
- **Revenir à un ancien build ne vide plus le serveur.** Le premier format écrit ici mettait un renvoi à la place des octets : l'ancienne app
  n'y lisait aucune image et envoyait le protocole sans elles (38 images perdues au serveur, mesuré sur le Mac). En attente, elles se
  redemandent, et la ligne envoyée les nomme toujours. Limite : une image jamais encore envoyée ne se retrouve pas ainsi.
- **La ligne envoyée porte toujours les images en attente dans `images`**, comme la PWA ; avant, seulement si une autre s'allégeait.

## A2095 — Une image se lit en octets, et chaque geste a son poids

Aucune passe n'avait croisé la taille du compte avec les gestes : les essais n'avaient que quelques éléments, sans image. `SondesPoids` joue
vingt-cinq gestes et trois synchros sur un gros compte, et refuse celui qui réécrirait les images. Mesuré en « release » sous Linux :

| | Avant | Après |
|---|---|---|
| Décoder une image de 250 Ko (à son affichage, en session aussi) | 27 ms | 0,1 ms |
| Peser une image (galerie de l'éditeur) | 0,36 ms | 0,002 ms |
| Ouvrir l'app, 161 protocoles et 274 images | 300 ms | 126 ms |
| Enregistrer un protocole | 300 ms | 10 ms |

La cause des trois premières lignes est la même : la data-URL se parcourait caractère par caractère, et non octet par octet.

## A2096 — Écrire pendant qu'une synchro arrive

L'éditeur tient sa copie, la bibliothèque bouge dessous. Aucune passe n'avait croisé les deux ; c'est pourtant le premier jour d'un gros
compte. Cinq défauts, chacun reproduit au noyau avant d'être corrigé (`SondesEditionSynchro`) :

- **Une image reçue pendant qu'on écrivait repartait** : l'enregistrement remettait la copie de l'ouverture, où elle attendait encore ; elle se
  retéléchargeait. `Bibliotheque.enregistrer` reprend maintenant les images déjà là (`porterImages`), pour l'aide et le protocole.
- **La version d'un collègue, reçue pendant qu'on écrivait, disparaissait sans trace**, pour l'aide et le protocole : elle est gardée dans
  « Versions » avant de céder (`garderCeQuiEstArrive`). La dernière écriture gagne toujours.
- **✕ « Ne pas garder » remettait l'état de l'ouverture par-dessus elle** : elle reste en place.
- **L'image d'un bloc disparaissait de l'aide dès qu'un collègue modifiait celle-ci.** La ligne revient avec ses images en référence ; la galerie
  les retrouvait, le bloc non (`imgResolve` de la PWA, jamais porté). `resoudreImages`, aussi à l'ouverture : une aide déjà touchée se répare.

Et A781 (`rxPrio`), jamais porté : les images de l'élément ouvert, ou en session, arrivent avant les autres.

## A2097 — Le premier chargement d'un compte se dit, et va jusqu'au bout

A653, A733, A734, A761, A764 et A887 de la PWA n'avaient jamais été portés : le premier jour d'un compte n'avait été joué par aucune passe.

- **L'accueil disait « Votre bibliothèque est vide » pendant que le compte arrivait**, et une bibliothèque ouverte « Rien ici ». Il dit « Chargement de
  votre compte… », ce qui arrive et combien, que la liste n'est pas encore complète, ou que le chargement s'est interrompu
  (`LigneReception`, `Synchronisation.arrive`, `Progres`). La réception d'images d'un gros compte se compte aussi, là et dans « Compte ».
- **L'iPhone se verrouillait au milieu et la réception s'arrêtait** : l'écran reste allumé pendant une grosse réception, trente minutes au plus, si
  « Garder l'écran allumé » l'est (`EcranAllume`, seul propriétaire de la veille, partagé avec la session).
- **Ce qu'on venait d'écrire pouvait ne pas partir si l'on quittait l'app aussitôt** : la synchro du départ demande au système le temps de finir.

Une interruption ne promet jamais que les données sont gardées (A762) : elle dit la reprise.

**Relevé aussi, en cherchant tout ce qui peut arrêter l'app** (indices, conversions, dépliages forcés, dictionnaires à clés uniques, 230 endroits
relus) : « dans 2:10 », sur la carte de l'écran verrouillé et sur la montre, lisait l'heure deux fois. Dessiné à l'instant même de l'échéance, son
intervalle pouvait s'inverser, et le système arrête alors la vue. L'heure se borne à l'échéance. Non reproduit : la fenêtre est de l'ordre de la
microseconde. Les autres endroits sont gardés.

## A2098 — Les restes d'images, et « En réception »

Trois restes mesurés au Mac sur une mise à jour, un retour à la version d'avant, puis une nouvelle mise à jour :

- **Une image jamais envoyée se perdait.** Ajoutée, app tuée avant l'envoi, version antérieure réinstallée, puis celle-ci : le JSON réécrit ne
  nommait plus son fichier, et `ranger` l'effaçait. Avant tout ménage, un fichier oublié dont l'empreinte est celle d'une image attendue lui est
  rendu (galerie, bloc, versions, brouillons), et l'élément repart (`retrouver`, `rendreImages`). Rien ne se lit quand rien n'attend.
- **Une app tuée pendant une écriture laissait la copie de travail du système** (« ….sb-… »), jamais effacée : balayée au lancement, à dix
  minutes d'âge (`balayer`).
- **Un protocole ouvert avant ses images disait « △ Pas sur cet appareil » alors qu'elles arrivaient** : « ↓ En réception » tant qu'une synchro
  tourne et ne les a pas cherchées en vain (`enReception`, le `rxEtat` d'A781) ; image, vidéo et document.

Et la sonde du premier jour d'un compte de l'app web (`SondesPremiereConnexion`, 800 éléments, éditeur et lecteur) : aucune ligne réécrite à la
connexion, et un titre changé partout laisse tout le reste identique.

## A2099 — Un doigt pressé touche deux fois, et glisse

Aucune passe n'avait joué un double appui ni un doigt qui bouge ; en mode crise, c'est l'ordinaire.

- **« ✓ Analyse du rythme » touché deux fois comptait deux cycles, et trois en venant de « Démarrer »**, qui est à la même place (mesuré au
  noyau : 3 au lieu de 1). Moins d'une seconde après un départ, c'est le second appui : rien ne change (`secondAppui`), dans l'app et au poignet.
- **Ce qui change le bloc met autre chose sous le doigt.** Le second appui refermait une complication à peine ouverte, répondait à la décision
  suivante, cochait une étape pas encore lue, disait « Constaté » de la suivante, ou mettait en pause au poignet le minuteur qu'on lançait.
  Une demi-seconde de silence après un tel geste (`Appui.change`) ; une case ou un minuteur ne bascule pas deux fois de suite (`Appui.surPlace`).
  Les boutons du cycle redeviennent sourds après chaque appui, et quand un autre minuteur prend leur place.
- **« RACS » et « Terminer » se lâchaient dès que le doigt glissait de dix points**, la limite par défaut du système : 44 points, 30 au poignet.

« ＋ 1 » garde ses appuis rapprochés dans l'app : on rattrape ainsi un compte, et le journal le montre.

Mesuré ensuite au Mac (0a080111, un essai par écart) : la coche qui suit un changement de bloc se perdait jusqu'à 0,46 s et comptait dès 0,51 s ; deux
gestes différents comptent toujours, même à 0,07 s ; « Analyse » touchée deux fois compte un cycle jusqu'à 1,01 s. Le silence passe de 0,5 à 0,4 s : un
double appui tient dessous, une coche visée exprès n'y tombe pas. Forme écartée : ne se taire qu'à l'endroit du premier appui (le doigt glisse d'une
rangée à l'autre, et c'est le cas qu'on veut couvrir).

## A2100 — L'app se fermait à chaque lancement (jamais proposé en build)

La veille d'écran d'une grosse réception (A2096-A2097) était un fond posé APRÈS les `.environment(…)` de la racine : une vue posée au-dessus d'un
`.environment` ne reçoit pas l'objet, et la lire ferme l'app. Mesuré au Mac par le fil Xcode : installée neuve, deux lancements, deux fermetures en
moins de cinq secondes. Le fond passe avant. Ici, sous Linux, l'app ne s'ouvre pas et rien ne pouvait le voir : `outils/commandes.py` cherche
désormais toute vue posée après le `.environment` qu'elle lit (rouge sur l'ancienne ligne, vert ensuite ; aucune autre dans l'app ni la montre).

## A2101 — Exporter et importer un gros compte

Jamais joués à la taille d'un vrai compte (160 protocoles, 82 Mo d'images, 40 PDF de 4 Mo : 270 Mo), mesurés sous Linux en Release.

- **« Exporter mes données » figeait l'écran 0,96 s et montait de 535 Mo** : chaque PDF et chaque vidéo tenus en mémoire, puis recopiés dans
  l'archive. `preparerExport` décide sur l'écran (6 ms), `ExportPret.ecrire` écrit le fichier en fond, une pièce à la fois (+217 Mo, le JSON des
  images). Le panneau du système reçoit un fichier déjà écrit ; « Préparation de l'export… » passé 0,4 s.
- **« Importer un fichier… » figeait 3,3 s pour 110 Mo** : tout le texte relu deux fois à la recherche de clôtures Markdown (réponse d'une IA). Un
  fichier bien formé se lit tel quel (`JSON.lireNet`) : 0,67 s pour 270 Mo, et en fond, ouverture du fichier comprise.

## A2102 — La première connexion interrompue ne laisse rien derrière

À la première connexion, ce qui était fait sans compte passe dans le dossier du compte. L'app tuée au milieu, ce dossier existait déjà : ce qui
n'était pas passé restait dans l'espace sans compte pour toujours. Le passage se fait sous un nom provisoire (`.en-cours`), reprend au lancement
suivant, et ne prend le nom du compte qu'à la fin (`Espaces.preparer`). Fenêtre de quelques millisecondes : jamais observé, rejoué au noyau.

## A2103 — Des gestes au hasard dans l'app entière

Pourquoi chaque passe trouvait encore des bugs : les essais suivent des chemins écrits par qui a écrit l'app. Le noyau avait ses suites au hasard
(session, éditeurs, blocs), l'écran non. `EssaisAuHasard` : une graine, l'écran lu, un geste parmi ce qui est touchable (toucher, deux fois,
maintenir, glisser, écrire, tourner, quitter et revenir) ; un départ sur trois en session, un sur trois au très grand texte. L'app doit rester
ouverte, répondre, et se rouvrir sur ce que le hasard a écrit. À la demande (`TEST_RUNNER_HASARD=1-6`). Ne touche rien qui parle à un serveur.

## A2104 — « Pause », « Relancer », « Analyse du rythme » : le cycle n'était pas compté

Vu au Mac deux fois sur deux par le fil Xcode : cycle 2, « Pause », « Relancer », « Analyse du rythme » dans les trente premières secondes ; le temps
repartait à deux minutes, l'écran restait sur « Cycle 2 ». Présent depuis A2089. L'app devait reconnaître un tour reparti SEUL (l'analyse s'y dit sans
compter un second cycle) et le déduisait d'un temps écoulé non nul au départ, qu'une pause laisse aussi. Le noyau a rejoué le défaut dans l'app, au
poignet et chez l'invité d'un partage, à tous les cycles. Désormais `avancer` l'écrit (`EtatMinuteur.toursSeuls`, facultatif, local), toute relance
l'efface, une pause le garde ; il ne voyage pas (règle 15), l'invité le lit au numéro qui avance. Une pause posée juste après une échéance garde donc
l'analyse à dire, sans la compter deux fois.

## A2105 — Le partage survit à l'arrêt de l'app

La PWA le faisait (« Hôte silencieux », A323 ; reprise après rechargement, A332) ; l'app native ne l'avait jamais porté. L'app de l'hôte tuée par iOS
pendant un soin : l'hôte ne partageait plus et n'en savait rien, l'invité restait devant un écran figé qui se disait relié. Désormais :

- l'invité lit « Hôte silencieux » (ambre) après 45 s sans nouvelles, un participant est « Absent » après trois minutes et ne compte plus ;
- au lancement, l'app reprend le partage de son billet (hôte : réglages de l'appareil ; invité : dossier temporaire) en relisant le fil ; ce qui a
  été fait entre-temps est appliqué une fois. L'invité ne reprend pas au-delà de deux minutes, ni par-dessus une session à soi ;
- héberger ou rejoindre pendant un partage vivant est refusé (le premier était remplacé sans un mot) ; un partage fini laisse la place ;
- « Annuler » pendant la connexion quitte aussi le partage qui arriverait ensuite ; ce qu'un invité a reçu s'efface au lancement suivant.

Rejoué au noyau devant un faux serveur (`RelaisTests`) ; pas encore entre deux appareils.

## A2106 — Au poignet, sortir d'une complication à plusieurs blocs

Sur l'iPhone, la touche verte ramène au bloc interrompu à tout moment. La montre n'offrait « Reprendre » qu'au dernier bloc : une complication à
plusieurs blocs ouverte par erreur demandait d'en cocher les étapes. La page des complications commence maintenant par « Reprendre » et le bloc où l'on
revient. Lu dans le code, compilé ; pas mesuré au poignet.

## A2107 — Au poignet, une complication ouverte montre ses étapes

Depuis la page des gestes, « FV réfractaire » ou « Reprendre » changeait de bloc sans changer de page : il fallait remonter soi-même pour lire quoi
faire (vu par le fil Xcode, à trois entrées et une sortie). Tout geste du porteur qui change de bloc mène à la page des étapes. Un changement venu de
l'iPhone ne déplace jamais la page : on lit peut-être le temps.

## A2108 — Remplacer à l'import n'écrit les versions qu'une fois

Import « Remplacer » de 169 éléments : écran figé 1,2 s (mesuré au Mac). Le fichier des versions était réécrit en entier à chaque élément remplacé.
Il l'est une fois, avant les éléments : tuée entre les deux, l'app garde l'ancien et sa version. 160 protocoles sous Linux en Release : 702 → 84 ms.

## A2109 — Deux personnes modifient le même élément : aucune version ne disparaît sans un mot

Vu au Mac par le fil Xcode, sur un vrai serveur : un collègue ajoute une ligne à un protocole partagé ; ici on ajoute la sienne juste après, sans avoir
reçu la première. La copie d'ici, plus récente, partait et la ligne du collègue n'existait plus nulle part. La PWA fait de même (`applyRow` ne garde et ne
dit que si la version distante est la plus récente).

Qui gagne ne change pas (le plus récent). L'appareil retient la date AU SERVEUR de la dernière version connue (`vu`) ; juste avant d'envoyer, il relit la
date des lignes qu'il va écraser. Une autre date : la ligne est téléchargée, gardée dans « Versions précédentes » et dite dans « Modifiées ailleurs ». Sans
cette lecture, rien ne part. Nos propres envois ne comptent pas : réponse perdue (`partis`), date corrigée par le serveur (rendue par l'envoi,
`return=representation`). Rejoué à deux appareils, aide et protocole, avant et pendant la synchro. Pourquoi les sondes ne l'avaient pas vu : elles
tenaient pour sauvé tout titre passé par le serveur, même écrasé avant que personne ne l'ait lu.

Reste voulu : une suppression d'un collègue, plus ancienne que la copie d'ici, cède sans être dite (rien n'est perdu) ; « Effacer définitivement » efface
aussi ce qu'un collègue venait d'écrire.

## A2111 — Un réseau coupé pendant les images s'arrête et se dit ; un compte qui arrive, aussi dans les Bibliothèques

**Mesuré** (fil Xcode, iPhone simulé, compte à la taille de celui de l'auteur, réseau coupé pendant les images) : le compteur
montait à « 273 / 274 images » puis disparaissait, 139 manquaient, l'accueil se taisait 37 s. Rejoué dans le noyau
(`SondesImagesCoupees`, 12 images, coupure après la quatrième) : 8 requêtes lancées dans le vide, état « à jour ». **Cause** :
`images(_:)` comptait une image en échec comme faite et ne regardait pas si le réseau était mort ; `fichiers(_:)`, si.

- La réception des images s'arrête sur une coupure, comme celle des documents ; une panne d'un seul fichier laisse passer les
  autres et se dit à la fin. Seul le reçu compte ; ce qui n'est nulle part sort du total.
- `Synchronisation.coupee` : une grosse réception arrêtée en route. L'accueil dit « Réception des images interrompue · n à
  recevoir. Nouvelle tentative automatique. » jusqu'à la reprise.
- Pendant le premier chargement, la page Bibliothèques et ses listes portent la même ligne que l'accueil : « Tout · 41 » se
  lisait comme un nombre définitif.
- Au très grand texte, un nom rapetissé pour garder ses mots entiers (`motsEntiers`) passait sous la taille de ses
  sous-lignes, restées à la taille choisie : le réglage vaut maintenant pour la rangée entière (listes, tuiles, réglages).

## A2110 — iPad : créer depuis une collection de la barre latérale figeait l'app

**Mesuré** : graine 4 des gestes au hasard, puis rejoué à coup sûr, avec et sans session (`testCreerDepuisUneCollection…`). La
feuille « Créer » se ferme, l'éditeur ne paraît jamais, l'horloge s'arrête, jusqu'à ce qu'on tue l'app. Le journal des
redessins (`-essaiTrace`) montre la boucle, 1 089 tours : `RacineView` (pour `Aiguillage.couvert`) → les onglets des
collections, faits par un `ForEach` → l'éditeur qu'ils présentent, recréé → il se recompte dans `couvert` → `RacineView`.

- Ce qui dépend de « la fenêtre est couverte » ou « une session est à l'écran » (menus, import glissé) est lu dans
  `PorteOrdres`, plus dans la racine : ouvrir un écran ne redessine plus les onglets.
- Le gel parti, l'essai a montré l'autre moitié du défaut : TOUT redessin des onglets recrée l'écran présenté depuis un onglet
  de collection. L'enregistrement de la première frappe changeait les aides, donc les nombres de la barre latérale, et
  l'éditeur repartait de zéro ; une session s'y recréait deux fois en s'ouvrant. Les onglets sont maintenant une vue à part
  (`OngletsRacine`), nourrie d'un résumé comparé (`ResumeRacine`) qui ne bouge pas tant qu'un écran les couvre ; le bandeau de
  session lit lui-même la bibliothèque (`PiedDeSession`).
- **Règle** : `OngletsRacine` ne lit ni la bibliothèque ni ce qu'un écran présenté modifie.
- `testSessionDepuisUneCollectionIPad` : la même porte avec une session.
- Pourquoi les passes d'avant ne l'avaient pas vu : tous les essais créaient depuis l'accueil ou la bibliothèque.

## A2112 — L'envoi part à la condition que personne n'ait écrit entre-temps

**Mesuré** (fil Xcode, vrai serveur, une fois ; rejoué dans le noyau, aide et protocole) : le collègue écrit entre la relecture
d'A2109 et l'envoi, un aller-retour. Son texte disparaissait sans un mot. Jusqu'à huit éléments modifiés, chacun part par un
`PATCH` qui exige la date lue au serveur ; rien n'est pris : la ligne est relue, gardée, dite, et l'on recommence (quatre fois
au plus). Ligne pas bougée mais refusée (droits) : l'envoi ordinaire suit et dit le refus. Au-delà de huit (retour d'une longue
absence), l'envoi groupé d'A2109 reste : sa fenêtre est celle d'un aller-retour.

## A2113 — Les images d'un compte ne s'accumulent plus en mémoire ; ce qui est ouvert se reçoit d'abord

**Mesuré** (iPhone simulé, version de publication, compte de 274 images) : quatre protocoles illustrés puis deux petits, 91 Mo
au départ, 687 Mo à la fin, et toujours 687 vingt secondes après le retour à l'accueil ; un gel de 0,89 s. La réserve
(`ImagesDecodees`, 96 Mo) comptait le poids du FICHIER : les 274 images font 67 Mo en fichiers, elle n'était jamais pleine.

- La réserve compte des pixels (64 Mo) et se vide quand l'app passe en fond.
- `VueImage` ne décode que près de l'écran, hors du fil principal, et rend l'image dès qu'elle s'éloigne. Sa place ne bouge
  pas : la proportion se lit dans l'en-tête du fichier.
- Entre deux documents, les images de ce qui est à l'écran ou en session passent devant, et les documents d'un élément ouvert
  avant les autres (`Synchronisation.fichiers`). À 1 Mo/s, elles attendaient les 69 Mo de PDF du compte.
- Le nom de la section, dans la barre d'un protocole, a une largeur : un long nom passait sous « ‹ » et sous « Modifier ».

**Pourquoi c'était resté** : les passes d'avant ouvraient un protocole à la fois, avec une image ou deux, sur un réseau rapide.

## A2114 — iPad et Mac : « Démarrer » revient au pied quand il est sorti de l'écran

Mesuré par le fil Xcode (iPad debout, page défilée de 700 points) : il fallait remonter pour lancer la session. Sa place sous le
titre ne change pas (A2041) ; dès qu'il passe sous la barre, le même bouton se montre au pied, comme au téléphone.

## A2115 — L'envoi conditionné vaut pour tout ce que le serveur connaît

Mesuré (fil Xcode, vrai serveur, 2 sur 2) : au-delà de huit modifications, l'envoi groupé d'A2112 perdait encore le texte du
collègue, sans un mot. Le nombre ne compte plus : tout élément déjà connu du serveur part par son `PATCH` conditionné, quatre à
la fois ; seuls les éléments neufs partent groupés, donc le premier envoi d'un appareil plein garde sa durée. Amende A2112.

## A2116 — Un envoi qui échoue sans réponse nette ne repart jamais sans condition

Mesuré (fil Xcode, vrai serveur, 6 sur 6, un seul élément modifié) : réponse perdue, connexion coupée ou erreur 500, l'envoi
conditionné d'A2112 cédait la place à l'envoi ordinaire, qui écrasait le collègue sans un mot. Désormais la ligne est relue et l'on
recommence sous condition ; une seconde panne laisse l'élément « à envoyer » et se dit ; huit pannes arrêtent le passage. L'envoi
ordinaire ne sert plus qu'aux éléments neufs et aux vrais refus. Une ligne revenue identique à la date près (notre envoi, redaté par le
serveur) n'est ni un conflit, ni une version de plus.

**Pourquoi c'était resté** : les sondes de panne vérifiaient qu'un seul appareil ne perdait rien, celles à deux personnes que le réseau
allait bien. Le défaut est au croisement : `unEnvoiRateNEcrasePersonne` joue les trois pannes, avec et sans collègue, aide et protocole.

## A2117 — iPad debout : les trois touches de session gardent leurs mots entiers

Vu par le fil Xcode (taille normale) : « Horoda- / ter » et « Vue d'en… ». Le signe se mettait à côté du mot dès que l'écran était
large, alors que le quai suit la colonne du milieu. La place de chaque touche est mesurée : 180 points, sinon le signe passe dessus.

## A2118 — Remis à zéro, un minuteur n'est plus « en pause »

Mesuré (fil Xcode, « Tout » sur 9d149073, iPhone et iPad) : après « Remettre à zéro », l'écran disait « Cycle 1 · en pause » et
« Relancer ». La PWA lit le temps écoulé (`timerStarted`), nous lisions l'heure du premier lancement, qui reste pour le compte
rendu. `EtatMinuteur.entame` (arrêté avec du temps écoulé) décide partout : Conduite, carte de l'écran verrouillé, montre.

Même lot : une complication d'un seul mot (« Bronchospasme ») tient sur une ligne dans sa touche, resserrée au besoin, au lieu
d'être coupée en deux. Deux essais se trompaient (« Suite : Bloc 2 » jugée cachée par le bord de la page ; un glisser qui
passait par-dessus « Relire à voix haute ») : corrigés dans `EssaisCommuns`, l'app n'y était pour rien.

## A2119 — La recherche ne fige plus l'écran une seconde

Mesuré (fil Xcode, 9d149073, iPhone simulé, 47 images, 3 passages) : 0,99 s au pire, de la première lettre à l'ouverture. Chaque
rangée porte la question « Avec ou sans les fichiers joints ? » ; son texte se calculait à chaque dessin, même question fermée, et
compter les images relit leurs octets (0,47 s). Le compte se fait maintenant quand on exporte, une fois ; le nom du fichier aussi.
La préparation en fond de la recherche se termine par une recherche à blanc : ce que Swift prépare à son premier usage ne tombe
plus sur la première lettre. À remesurer au Mac.

En très grand texte, le titre d'une tuile de l'accueil n'est plus coupé à trois lignes.

## A2123 — Très grand texte : la fin de session grossit, le champ du code se voit

Mesuré (fil Xcode, f1e8b4a2, iPhone simulé, sombre, plus grande taille). « Terminer la session ? » gardait petits la durée, la
phrase et les boutons : la phrase grossit sans borne et défile, sous ce qui reste ouvert ; les boutons montent jusqu'à
« accessibilité 2 » ; « maintenir 1,2 s » prend la taille du corps. Connexion : le code envoyé, la raison d'un compte s'efface, et le
champ du code remonte. Nouvelle bibliothèque : titre resserré au lieu de coupé, invite « E-mails ». « Changer d'adresse » centré.

Recherche à 507 éléments : 273 Mo au plus haut, contre 126. L'index gardé ne l'explique pas (le texte, trois fois) ; la préparation en
fond vide maintenant ses chaînes de passage à chaque élément. Cause supposée, à remesurer.

Contrôle d'accessibilité d'Apple, même jour : « Ouvrir / Replier la Conduite » avait une zone de 18 points, elle en a 44 ; les deux
groupes du panneau (touches, gestes et journal) portent un nom. La Conduite et le panneau gardent leur plafond de taille, voulu.

## A2125 — « Continuer : … » centré, sur une ou plusieurs lignes

Capture de V (iPhone, 01/01) : « Continuer : Accès & voies aériennes » sur deux lignes, collé à gauche, la droite vide.
`motsEntiers` donne au texte toute la largeur en l'alignant à gauche ; dans un bouton, ses lignes étaient centrées entre elles mais le
bloc restait à gauche. Paramètre `centre`, et le signe de « Reprendre » et de « Terminer l'algorithme » passe dans le texte. Les autres
emplois de `motsEntiers` sont des titres et des rangées, à gauche, voulus. Les boutons du style commun centrent aussi leurs lignes.

## A2128 — Cocher puis décocher ne laisse plus de trace dans ce que l'app annonce

Question de V (01/01) : une étape cochée avant son échéance, décochée, puis annoncée « déjà faite » à l'échéance. Reproduit (essais
`DecocherTests`), trois défauts, présents aussi dans la PWA (reproduits sur la 6.72.3, rien n'y est changé) :

1. Cochée à un passage ANTÉRIEUR du bloc, l'étape se disait encore à venir, puis « Déjà faite » au moment d'agir. `Moment.de` lisait le
   seuil avant la coche : l'ordre est inversé. « Déjà faite » se corrige sur place : « Refaire · Pas faite » (`pasFaite`).
2. « ✓ Chocs délivrés ≥ 3 », « ✓ À l'échéance » sur une étape À FAIRE se lisaient « faite ». La coche est réservée à ce qui est fait
   (registre `.faite`) ; le reste est bleu, l'échéance dit « C'est le moment ». Renverse le dessin d'A570 dans l'app native.
3. Un geste compté puis décoché après 10 s laissait tourner le minuteur qu'il avait relancé. Il revient au geste qui reste, ou s'arrête
   (`recaler`, comme au journal, A1196) ; relancé ou arrêté à la main depuis, il n'est pas touché. Renverse A377 et A440 pour ce seul cas.

Une étape en attente demande avant de se cocher (« Prévue dans 2 chocs délivrés. » Cocher · Annuler), sur place, comme la PWA (A570 § 9) :
le guide le promettait, l'app ne le faisait pas. La montre dit maintenant le moment d'une étape ; elle ne demande pas.
Vérifiés sans défaut : revue, « au besoin », compteurs et minuteurs du panneau, journal. Gardé : un minuteur lancé DIRECTEMENT par une
étape continue si on la décoche après 10 s (A377), faute de geste à qui le rendre.

## A2129 — « Algorithme terminé » prend la place de « Continuer »

Demande de V (01/01), capture annotée : l'état passait sous le haut-parleur et laissait un vide à sa droite. Il est maintenant à côté,
sur deux lignes, « Surveillance en cours » plus petit. Un état, pas un bouton : vert pâle, aucune action. Sur un autre bloc que le
dernier, où « Continuer » a sa place, il reste dessous.

## A2130 — Rangé sur deux appareils entre deux synchros, rien ne se perd plus

Suite de la PR 315 de la PWA (A1571), cherchée dans l'app native. Reproduit sur 9d149073 avec deux postes et un serveur simulé : deux
appareils rangent avant de s'être synchronisés ; une collection créée disparaissait, ou une collection supprimée revenait, selon
l'ordre. Le document personnel partait, ou se recevait, en entier. Sans défaut : un appareil neuf qui se connecte, une aide ouverte
pendant la synchro (A2084), le repos.

`rangementJoint` joint les deux élément par élément (`Rangement.joindre`), d'après le dernier document accordé (`catsDoc`) : ajouté,
changé ou retiré d'un côté vaut pour les deux ; changé des deux, ici l'emporte, sauf les éléments d'une collection, joints à leur tour ;
retiré d'un côté et changé de l'autre, gardé. Une équipe aussi, pour ses catégories. Plus fin que la PWA, qui choisit par partie. Les
préférences réglées ici attendent à part (`prefsAttente`) jusqu'à leur envoi : `catsDoc` reste une base juste.

## A2131 — Les exemples d'un appareil ne vident plus l'Accès direct d'un autre ; une réception coupée se dit après une relance

Mesuré (fil Xcode, f1e8b4a2). **Accès direct** : les deux exemples d'un appareil ne partent pas vers un compte qui a déjà des aides, mais
leurs épingles partaient ; l'autre appareil recevait deux épingles mortes à la place des siennes. Ce qui désigne un exemple resté ici
(`exemplesDIci`) ne voyage plus et n'est plus effacé par le document reçu. Un compte déjà rangé n'a jamais rien perdu : un appareil neuf
prend son Accès direct tel quel.

**Réception coupée** : « 176 à recevoir » n'était gardé qu'en mémoire ; relancée sans réseau, l'app ne disait plus rien. Gardé avec l'état
d'envoi (`noterCoupure`), effacé au passage suivant qui atteint les fichiers.

Laissé tel quel : l'image d'un bloc est à pleine largeur, sans borne de hauteur, comme dans la PWA (`.node-img`) ; une image en hauteur
repousse donc les étapes sous le premier écran.

## A2132 — La question d'une étape touchée en bas de l'écran ne naît plus sous le panneau

Vu sur la capture d'un essai iPhone (52752f42) : « Amiodarone, 150 mg », dernière étape du bloc, touchée avant son moment ; la phrase
« Prévue dans 5 chocs délivrés » se voyait, ses deux boutons étaient sous le panneau de la Conduite. La page défile maintenant du strict
nécessaire pour les montrer, et de rien s'ils se voient déjà. C'est la réponse à un toucher, pas un défilement automatique (règle 11).
En très grand texte, les deux boutons se mettent l'un sous l'autre, à la largeur de la carte : « Cocher » se coupait en trois lignes.

## A2133 — Décocher une dose dont l'heure a été corrigée arrête aussi son minuteur

Comparaison avec la PWA (PR 316, A1577). Son défaut de la « seconde dose » (retirée au journal, puis décochée : deux doses en moins)
n'existe pas ici : la case suit le repère retiré, et un repère déjà barré ne rend rien (trois cas mesurés, gardés par un essai). Deux cas
d'A2128 manquaient : l'heure du repère corrigée avant de décocher, et un minuteur échu dont l'heure d'arrêt est perdue. Le minuteur
continuait depuis un geste qui n'a pas eu lieu. Il se rattache maintenant à l'heure d'ORIGINE du repère.

## A2134 — Le minuteur d'une dose dont l'heure a été corrigée, suite : ses deux heures sont les siennes

Cas signalé par le fil PWA, reproduit ici : A cochée, son heure corrigée, B donnée puis retirée ; le minuteur revient à A, à son heure
CORRIGÉE, et décocher A ne l'arrêtait plus. Voisin, trouvé en l'écrivant : retirer au JOURNAL une dose corrigée avant une autre laissait le
minuteur courir depuis elle. `courtDepuis` reconnaît l'heure d'origine et l'heure corrigée, à la coche comme au journal. Corriger une heure
ne déplace toujours pas, à soi seul, un minuteur qui court.

## A2135 — Le suivi : trois écarts avec la PWA, sans choix de présentation

Relevés en comparant « Suivi » écran par écran. Une tâche d'équipe se posait sur un élément d'une autre bibliothèque (A673 l'écarte) ;
cocher une tâche n'écrivait pas qui l'avait faite, et la PWA de l'équipe disait « Fait » sans nom ; un lecteur voyait « À revalider » des
aides qu'il ne peut pas revalider, comptées dans la pastille de l'onglet. « Fait par » ne se lit pas encore dans l'app.

## A2137 — Trier la bibliothèque ne coûte plus plusieurs images à chaque dessin

V, sur iPad, 01/01 : « la sélection/désélection des protocoles lag et saccade, en fait toute l'application ». Mesuré sur le noyau compilé
en release (Linux), 507 éléments, 80 catégories : une lecture de la liste triée coûtait **17,8 ms**, et la page d'une bibliothèque la lit
deux fois par dessin ; une image dure 8 ms à 120 Hz. L'ordre des noms déjà comparés se garde (`OrdreDesNoms`), les clés se lisent une
fois et l'on trie des rangs, pas des éléments entiers ; les échéances de revérification se gardent aussi (`Echeances`). Après : liste
**0,6 ms** (une bibliothèque 4,1 → 0,3), « à traiter » 3,0 → 0,2, groupes 1,1 → 0,5. L'ordre est celui de `Texte.compare`, vérifié par
paires au hasard, quel que soit l'ordre d'arrivée des noms. Ce n'est qu'une part : les écrans (`motsEntiers`, lecture) sont au fil iPad.

## A2146 — Une boucle de rangées n'a pas de condition à l'intérieur

Mesuré par le fil Xcode à 507 éléments : la première lettre d'une recherche figeait l'écran 0,4 à 0,6 s, les suivantes 70 ms au plus. Le
classement n'y est presque pour rien (11 à 20 ms) : les 507 rangées étaient fabriquées d'un coup, extrait compris. Un `if` DANS un
`ForEach` laisse le nombre de vues par élément inconnu, et la liste doit toutes les construire pour les compter. Le choix entre les deux
formes se fait avant la boucle, et l'extrait se calcule dans le corps de la rangée (`RangeeResultat`), donc seulement à l'écran.
Pour trouver d'autres cas : lancer l'app avec `-LogForEachSlowPath YES`, le système les nomme.

## A2143 — Un appareil neuf n'ajoute plus ses deux exemples à ceux du compte

Mesuré par le fil Xcode sur trois appareils d'essai, reproduit ici : le deuxième et le troisième montraient quatre aides d'exemple pour
deux sur le serveur. `premiereSynchro` notait les exemples locaux « envoyés » pour ne pas polluer le compte, mais les laissait à l'écran ;
la PWA n'a pas le cas, elle ne pose un exemple qu'à la demande. Dès que la liste du serveur est lue en entier et qu'elle n'est pas vide,
ils quittent l'appareil. Restent ceux qui ont servi (à l'écran, session, compte rendu, note, suivi, collection, brouillon) et tout exemple
modifié, qui est une aide de l'utilisateur. Un appareil qui les a déjà en double se répare au passage suivant.

## A2142 — Ce qui est ouvert le reste : quitter l'app, la retrouver, tourner l'iPad

Signalé par V (01/01) : un PDF ouvert se referme quand on passe à une autre app. Cause, lue dans le code : la bibliothèque et « Moi »
passent d'une à deux colonnes à 840 points, les onglets se refont selon la classe de taille, et la page remplacée emporte tout ce qu'elle
présentait : un PDF, mais aussi **la session de crise** et un éditeur. Un iPad de 11 pouces franchit ce seuil en tournant ; un grand iPhone
couché change de classe ; et le système redimensionne l'app dans les deux sens, pour ses images, au passage en fond. Les audits tournaient
sur un iPad de 13 pouces et un iPhone moyen, qui ne franchissent rien.

Une mesure dont dépend la STRUCTURE d'une page attend donc que l'app soit de retour et que ce qui la couvre soit refermé
(`MesureTenue`, `ClasseTenue`, `\.etroitTenu`) ; la dernière mesure est alors prise. `CouvreLaFenetre` se décompte à la vraie fermeture. Les
éditeurs et la session suivent la rotation, sauf sous une feuille ouverte depuis une de leurs pages (`FeuillesOuvertes`, `tientLaPage`).
« Moi » garde la page ouverte d'une forme à l'autre. L'adresse et l'heure d'un code demandé sont gardées une heure : aller lire son
e-mail ne ramène plus à « Recevoir un code ».

Règle : aucune vue qui présente un écran ne choisit entre deux structures d'après une mesure non tenue. Essais `…AuRetour`.
Quand le système a fermé l'app entre-temps : A2145.

## A2145 — L'app fermée par le système se rouvre là où l'on était

Choix de V (01/01) : « Tout rouvrir là où tu étais ». Le système ferme une app en fond quand il manque de mémoire ; elle repartait de
l'accueil, à charge de retrouver la session dans le bandeau ou la lecture dans « Reprendre ». En partant, l'app note l'écran
(`EcranLaisse`, `.seRouvre`) ; au lancement suivant, s'il a moins d'une heure, elle rouvre la session vive, l'aide, le protocole à la ligne
lue (A2012) ou le PDF à sa page, avec la page dessous, sans animation. « ‹ » mène à l'accueil.

Bornes : des identifiants seulement, sur l'appareil, pour l'espace du compte ouvert ; jamais une session finie, un élément supprimé, un essai
ni la session d'un autre (A2105 s'en charge) ; un lien, Spotlight ou un raccourci passe devant ; la note s'efface à la lecture, un écran qui
ferait tomber l'app ne se rouvre pas en boucle. Un éditeur ne se rouvre pas : sa page revient, et un élément neuf est dans « Reprendre ».
Balayer l'app pour la fermer compte comme une fermeture du système : l'app ne peut pas les distinguer de façon sûre. Pas sur le Mac.
Essais `…SeRouvreAppFermeeAuRetour`.

## A2149 — Un lot reçu n'écrit les versions remplacées qu'une fois

Mesuré sur le Mac de V (509 éléments, protocole ouvert qui défile) : quarante protocoles changés ailleurs et reçus dans la même
synchro arrêtaient l'écran jusqu'à 2,8 s, trente secondes en tout. Chaque ligne reçue garde la copie d'ici dans « Versions précédentes »,
et réécrivait `versions.json` en entier (13,5 Mo) : quarante fois. Le lot l'écrit maintenant une seule fois, **avant** les éléments : une
app tuée entre les deux garde l'ancien élément, ou le nouveau avec sa copie, jamais un remplacement sans copie.

Règle : dans une boucle de la synchro, rien ne s'écrit par ligne ; ce qui sauve s'écrit avant ce qui remplace. Essais `LotRemplace`.

## A2153 — L'échéance se regarde quel que soit le statut ; « Recommencer le parcours » ; « Horodater » ne bouge plus

Trois écarts avec la PWA, relevés écran contre écran (audit de cohérence du 01/01/2027) puis vérifiés dans le code.

- **Échéance.** Une aide « à relire » dont la validation date de janvier 2025 disait seulement « à relire », et Suivi « Rien à faire » : l'app
  exigeait le statut « validée ». `Revision.echue` est désormais la seule règle (`reviewDue`, A933), pour Suivi, la ligne d'une aide et un
  protocole ; une rangée dit un seul état, et un brouillon reste « brouillon » (`Revision.rangeeEchue`, A1123).
- **« Recommencer le parcours… »**, dans le menu ⋯ de la session, avec confirmation (`restartCourse`) : le chemin s'efface ; l'heure, les
  compteurs, les minuteurs et le journal restent. Les numéros de visite continuent : aucune coche d'avant ne revient sur un passage neuf.
  Chez un invité, la rangée n'existe pas : recommencer est à l'hôte.
- **Le quai.** Sans complication, sa place reste vide : « Horodater » est au même endroit dans toutes les aides.

Essais `recommencerGardeToutSaufLeChemin`, `suiviBibliotheque`.

## A2154 — Une page à côté d'une liste ne passe plus sous les onglets

Mesuré sur iPad Pro 11 couché, barre latérale masquée, un protocole ouvert à côté de la liste : « Fermer » (x = 375-411) et « Masquer la
liste » (x = 427-466) étaient derrière les onglets qui flottent en haut (x = 378-831, même hauteur, y = 36). Toucher l'un répondait
« Accueil ». Même chose sur iPad 13 debout.

Le système descend lui-même la page (y = 100) quand on masque la barre latérale page ouverte, et toujours dans « Moi » ; il ne le fait pas
quand la page s'ouvre barre déjà masquée. Une première version descendait la page dans tous les cas : 58 points de vide en trop quand le
système l'avait déjà fait. `SousLesOnglets` regarde donc où commence la page et n'ajoute sa rangée que si la barre est à la hauteur des
onglets ; « Moi » n'y touche pas. Liste masquée ou barre latérale ouverte, rien ne change.

Écarté : mettre ces boutons à droite (cinq commandes dans 340 points, le système en cacherait) ; les mettre dans la liste (le retour d'une
page poussée resterait caché). Essai `testPageACoteSousLesOngletsIPad`.

## A2155 — Un JSON trop imbriqué est refusé, il n'arrête plus l'app

Mesuré sur Mac, version optimisée, fil secondaire : 510 listes l'une dans l'autre arrêtaient le programme, pile pleine. Le lecteur de l'app
s'arrêtait à 500 niveaux puis confiait le texte au décodeur du système, qui descend sans borne. La borne passe à 100 (les données de l'app en
ont une dizaine), et un texte qui la dépasse est refusé avant tout décodeur (`LecteurJSON.tropProfond`, compté sans récursion). Il fallait un
fichier fabriqué exprès. Essai `unTexteTropImbriqueEstRefuse`.

## A2156 — Un geste de la Conduite se lit d'un seul tenant

Mesuré par l'audit d'accessibilité du système : dans chaque carte de geste, trois textes de 18 points de haut et des lignes vides de 4
points (gardées pour que la carte ne change pas de hauteur) se présentaient un par un à VoiceOver. La partie gauche de la carte est un
seul élément : le nom, puis le compte, l'état et le temps écoulé ; « Retirer » y est une action. Rien ne change à l'écran ni au toucher.
L'audit en grand texte perdait son réglage dès qu'une session s'ouvrait (`demarrer` relance l'app) : il le garde (`reglagesTenus`).

## A2157 — La synchro ne revérifie plus chaque image à chaque lot

Mesuré sur un iPhone simulé, version optimisée : 40 protocoles changés sur 483 arrivent en six lots, et chaque lot bloquait l'écran
environ 0,1 s (440 à 580 ms en tout). 61 % de l'écriture passait à demander au disque, une par une, si les 1 660 images déjà rangées
(protocoles et versions) y étaient encore. Le dossier se lit maintenant d'un coup, une fois par enregistrement (`Disque.nomsDans`) : un fichier
disparu se réécrit toujours, et l'ordre des écritures (A2149) ne change pas.

Écarté : n'écrire qu'une fois par synchro (une app coupée au milieu perdrait ce qu'elle a reçu) ; retenir les images vérifiées d'un
enregistrement à l'autre (un fichier disparu ne serait plus réécrit).

## A2158 — Le plus grand texte : la consigne reste la plus grosse, aucun mot coupé

Mesuré par l'audit d'accessibilité, au réglage de texte le plus grand :
- la précision d'une étape finissait PLUS GROSSE que sa consigne (56 points par ligne contre 51) : chacune cherchait seule la taille où
  ses mots tiennent entiers. La précision se mesure désormais avec la consigne, à la police de la consigne ;
- « Rechercher les causes réversibles » n'avait que 149 points de large sur 621 de haut : le compte et le chevron passent sous le nom,
  dans le bloc comme sous lui (`SousBloc`, avec « Diagnostics différentiels » et ses voisines), et les hypothèses d'une revue se lisent sur
  une colonne ; dans « Moi », « Se connecter ou créer un compte » garde ses mots entiers ;
- sur iPad, la barre latérale coupait « Biblio-thèque » et « Recher-che » : sa largeur est fixe, son texte s'arrête au premier cran
  d'accessibilité ; les pages gardent la taille choisie ;
- le triangle de « Démarrer » grandit avec son mot.
L'audit « sombre » vérifie la clarté de la capture avant de mesurer : le réglage du simulateur ne prend pas toujours.

## A2159 — Aucune ligne ne commence par « : » ; contrastes de nuit calculés, garde du bandeau gardée

- En très grand texte, « Facultatif » et « : tout marche sans compte » se séparaient : les notes, les sous-titres de rangée et les cartes
  vides passent par `Markdown.typo`, qui colle « : », « ; », « ? », « ! » et les guillemets à leur mot.
- L'audit d'Apple signalait 18 contrastes de nuit. Calculés depuis les couleurs (`Color.Contrat`), tous les textes de nuit tiennent 4,5:1
  ou plus sur chaque fond opaque ; le plus bas est le gris des chevrons sur une piste (4,5:1). Rien à corriger la nuit. De jour, « Ligne n »
  de la relecture d'un protocole était à 4,1:1 au pire : il passe au gris du texte second (5,6:1).
- Le bandeau de session ignore les appuis 0,6 s après sa PREMIÈRE apparition. Écarté : remettre ce compte à zéro à chaque session rangée.
  Mesuré : iOS ne remet aucun appui pendant le glissement (39 sur 39) ; recompter après lui n'ajouterait que des appuis voulus perdus.

## A2160 — Le titre d'une alarme ne se coupe plus au milieu d'un mot

Une alarme pouvait titrer « Analyse du rythme (relais du ma… » : le mot d'échéance se coupait à 32 caractères, comme dans la PWA. Au-delà,
les alarmes, le bandeau et la Conduite gardent ce qui précède la parenthèse ou la virgule (« Analyse du rythme », `Conduite.motCourt`) ;
la montre, elle, montre le texte entier (A2151).

## A2161 — La liste des alarmes du système ne se lit plus sur le fil principal au lancement

Vu sur une version de l'app convertie pour Mac : l'app restait figée au lancement dans `AlarmesVitales.retirer()`, sur la lecture
synchrone de `AlarmManager.shared.alarms`. Pas vu sur un iPhone, mais l'appel est le même. La lecture et le retrait partent maintenant
hors du fil principal, tout de suite ; la pose suivante les attend, donc un retrait tardif n'emporte pas une alarme neuve, et l'app reste
éveillée pendant cette attente. Si le système ne répond jamais, aucune alarme ne couvre l'échéance : les notifications la couvrent.

Écarté : sauter la lecture quand l'app n'a posé aucune alarme. Une app tuée oublie ce qu'elle a posé ; l'alarme orpheline sonnerait.

## A2162 — Un texte de l'IA fini sur un autre appareil ne se perd plus

Trois défauts de la synchro des textes de l'IA (A2207), chacun reproduit entre deux appareils simulés (`SondesTextesIA`) :

- **L'app fermée pendant l'écriture, le texte repris et fini ailleurs** : à la réouverture, « interrompu » prenait l'heure du moment, donc
  passait pour plus récent et remplaçait partout le texte fini, déjà payé. « Interrompu » avance d'un cran (`m + 1`) ; un échec tardif
  aussi, quand l'app n'était que suspendue. Sans reprise ailleurs, les deux se disent comme avant.
- **Un autre compte connecté pendant la relève** : l'état personnel et les textes vérifient le compte après chaque lecture (`memeCompte`).
- **La feuille « Avec votre IA »** relisait tout le protocole à chaque lettre de la consigne (40 ms mesurés ici pour 55 000 caractères) :
  une fois par choix de protocole ou de chapitre.

Une demande déjà tenue par le serveur pour ce même texte dit de réessayer dans quelques minutes : aucun résultat n'arrive « tout seul » si
la réponse s'est perdue. La PWA a la même règle d'heure à l'ouverture, à regarder de son côté.
