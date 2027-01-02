# Lot natif 11 — Moi, Administration, appareils, liens d'application

L'app native numérote à part, à partir de A2001 (cf. `lot-natif-0.md`). Ce lot se fait par passes ; ce fichier dit
ce qui est fait, et ce qui ne l'est pas encore.

## A2017 — Les liens d'application, par le schéma de l'app

**La règle.** Les fragments de la PWA (A464, A586, `deepLinkFromHash`) ouvrent l'app native par son schéma
`aidescognitives://` : `#a=<id>` une aide ou un protocole, `#chercher`, `#sessions`, `#creer`, `#acces-direct`,
`#bibliotheques`, `#bibliotheque=<id>` (« perso » pour son Perso), `#collection=<id>`, et `#j=<code>` (rejoindre une
session : la feuille s'ouvre le code déjà saisi, rejoindre reste un geste — le rôle et la notice d'abord). Un lien
copié dans la PWA se lit en changeant son début ; un raccourci de l'app Raccourcis vise l'un ou l'autre. La lecture
(`LienApp.lire`) est celle de la PWA, cas par cas (`LiensTests`) ; ce qui manque ici se dit en une phrase, celle de la
PWA. « Lien direct… » dans le menu ⋯ d'une aide (`copyDirectLink`) ; Moi › « Liens et raccourcis » partage les
adresses de l'app (`APP_LINK_ROWS`), son Perso, ses bibliothèques et ses collections.

**Ce qu'un lien ne fait jamais.** Il n'écrit rien, et il n'est pas suivi pendant qu'un écran de session est ouvert
(règle 11) — l'exercice compris, écart à la PWA qui le suit en exercice : l'app ne distingue pas encore les deux au
moment du lien.

**Pas de lien universel (https)** — amendé par A2122 pour les seules sessions partagées. Il demanderait le domaine de l'installation (fichier `apple-app-site-association`
servi par elle) : chaque établissement a le sien, l'app n'en connaît aucun. Le schéma suffit à Raccourcis et aux liens
copiés ; un lien `https://…#a=` ouvre la PWA.

## A2018 — Moi › Affichage et alarmes, les préférences du compte

**La règle.** Le thème (Auto · Clair · Sombre) et la taille du texte (M · L · XL) sont des réglages de PERSONNE : ils
vivent dans `data.prefs` du document Perso (`theme`, `zoom`), comme la PWA, donc suivent le compte d'un appareil à
l'autre et d'une app à l'autre ; sans compte, ils restent sur l'appareil. La synchro ne fait que les écrire. La taille
choisie dans le système reste la plus petite : L et XL relèvent le plancher (`dynamicTypeSize(.xLarge...)`,
`.xxxLarge...`), comme le zoom de la PWA s'ajoute à celui du navigateur. Sous « Alarmes » : l'état des notifications
en mots, « Tester l'alarme » (le son de fin), « Autoriser les notifications » tant que la demande est sans réponse.

« Plus de réglages » porte « Ouvrir les aides en » (`readMode`, dans `data.prefs` aussi) : « Tout voir » ouvre la
session sur la vue d'ensemble, une excursion qui ramène au bloc (ni en essai, ni pour l'exercice guidé).

**Rectificatif (relecture de sûreté).** Une préférence posée avant que le document Perso du compte ait été reçu (sans
compte, ou avant la première synchro) ne touche plus ce document : elle attend à part (`prefsAttente`), se fusionne dans
le document du compte à sa réception, puis repart avec lui dans le même passage. La première forme datait un document
local presque vide, qui passait pour plus récent et ÉCRASAIT au serveur les catégories, collections et préférences du
compte (prouvé par une sonde, tenu par deux tests : thème avant la première synchro, thème sans compte puis connexion).

**Pas encore.** « Tableaux larges », la couleur d'accent, le vocabulaire du journal (`prefs.tags`).

**Pas encore.** Le poste partagé et le QR d'un poste
(`#lier`, A643 — l'app n'a pas de poste partagé) ; les appareils connectés sont faits depuis (A2121).

## A2019 — Moi › Administration, première passe

**La règle.** La rangée « Administration » n'apparaît qu'à l'administrateur de l'instance (`is_app_admin`), et le
serveur le redit à chaque geste : l'écran ne suppose jamais un geste fait, il relit tout après chacun et dit le refus
(« ⚠ Changement de statut impossible : … »). Lecture par les RPC de la PWA (`admLoad` : `list_accounts`,
`list_all_libraries`, `list_library_requests`, `get_instance_stats`, `get_approval_required`), bornée et filtrée par
`Administration` (`AidesCompte`) comme toute donnée entrante (règle 5) : un identifiant douteux est écarté.

En tête, « À traiter » (`admTodo`) : les comptes en attente, les plus anciens d'abord, puis les demandes de
bibliothèque — « Refuser » demande confirmation (un compte approuvé qui est refusé perd ses bibliothèques), « Créer »
dit les invités non ajoutés. Puis la règle « Valider chaque nouveau compte » (`set_approval_required`, demandée avant
d'être appliquée, A661) ; sans validation, un compte en attente compte parmi les approuvés (`admCat`). Puis « Comptes »
groupés comme la PWA (À examiner · Approuvés · Administrateurs · Refusés), avec la recherche, l'approbation, le refus,
la suppression d'un compte refusé et le droit de créer des bibliothèques ; « Bibliothèques » en lecture (membres,
« △ sans administrateur », contenu) ; « Stockage » détaille le bucket comme A1169 (les PDF sont le reste).

**Pas encore.** Les membres d'un compte et d'une bibliothèque (`list_user_memberships`, ajouter, retirer), le choix
de qui crée les bibliothèques (`set_library_creation`), la connexion temporaire, les quotas et la corbeille, les
fichiers sans élément ; l'IA et la veille de l'établissement attendent le lot 10.

## A2022 — Administration, deuxième passe : qui crée, quotas, corbeille, fichiers sans élément

**La règle.** Quatre réglages de la PWA rejoignent l'app, mêmes RPC, mêmes bornes, mêmes mots, et chacun est
DEMANDÉ avant d'être appliqué (A661, A688) ; l'écran relit tout après le geste et dit l'issue dans la page où on l'a
fait (une page poussée ne voit pas l'alerte de la liste).

- **Règles › Création de bibliothèques** (`LIB_MODES`, `get_library_creation`, `set_library_creation`) : trois
  choix (Administrateurs seulement · Personnes autorisées · Tout compte approuvé), leur phrase sous chacun, la
  question dit l'effet (`LIB_EFFET`). Les « personnes autorisées » se nomment dans Comptes, comme avant.
- **Règles › Quotas et corbeille** (`get_quotas`, `quota_usage`, `set_quotas`, `trash_days` ; A688, A1170) : une
  rangée par limite avec l'usage de l'espace le plus rempli et le défaut ; la saisie se borne comme `quotaClamp`
  (10 à 1 000 000, arrondie ; une clé absente vaut son défaut). Sous l'usage, la rangée le dit en ambre et la
  question précise que rien n'est effacé. La corbeille va de 1 à 365 jours ; la RACCOURCIR est le seul sens qui
  efface, et la question le dit (« effacé pour de bon dès la prochaine synchronisation, sans retour possible »).
- **Stockage › Fichiers sans élément** (`list_orphan_attachments`, A771) : nature et espace, jamais l'identifiant
  brut (`admOrphDit`) ; un fichier de moins de 7 jours se montre mais ne se supprime pas (un appareil peut encore
  envoyer l'élément qui le cite) ; « Supprimer » par rangée ou « Tout supprimer », chacun confirmé avec la taille ;
  seuls les chemins au format de l'app (`ATT_PATH_RX`) sont lus, et le serveur revérifie chacun.

**Aucun nombre lu n'arrête l'app** (relecture de fc5bec6) : toute conversion d'un nombre reçu en `Int` passe par
`GardeFous.entierSur` (borné à ±10¹⁵, 0 si non fini) — quotas, usage, corbeille, taille d'un fichier, et la même
famille ailleurs dans le noyau (historique, suivi, rangs, préférence de taille, date d'une source). Chaque question
passe sa valeur à son bouton (`presenting:`) : « Confirmer » ne dépend pas de l'ordre entre la fermeture et l'action.

Un serveur d'une version antérieure (RPC absente) donne « indisponible » à la rangée, sans geste. Essayé par le
noyau (`ReglesAdministrationTests`) ; les écrans demandent un compte administrateur, que l'essai n'a pas.

**Toujours pas.** Les membres d'un compte et d'une bibliothèque, la connexion temporaire ; l'IA et la veille de
l'établissement attendent le lot 10.

## A2121 — Connecter un ordinateur du service, le temps d'une garde

**Le manque.** V : « Et où est l'écran pour connecter une session temporaire ? Et le lien ? Comme sur la PWA ». L'app
native n'avait rien : un iPhone connecté ne pouvait pas ouvrir ses aides sur l'ordinateur du service.

**La règle.** Moi, connecté : « Connecter un appareil » ouvre le viseur d'un toucher (A883) ; « Connexions
temporaires » liste ce qui est connecté. Une feuille, une étape à la fois (A656) : le code visé, le NOMBRE affiché par
l'écran, puis l'heure de fin. L'accord passe par les fonctions de la PWA (`link_peek`, `link_approve`, `link_list`,
`link_extend`, `link_revoke`, `get_temp_rules`) : rien à rejouer sur le serveur. Un appareil qui redemande l'accord
(« Déverrouiller ») se confirme de même, sans heure. Une fois connecté, « Rien ne s'ouvre devant vous ? » le retire d'un
geste. Un appareil de la liste se prolonge (une heure, ou la prochaine fin de garde) ou se déconnecte. « Mes fins de
garde » suivent le compte (`prefs.linkFins`), comme dans la PWA.

**Le calcul.** Nombre de contrôle, leurres et heures proposées sont comparés à la PWA (`outils/vecteurs-lien.mjs`, 210
cas, changements d'heure compris) : un nombre différent entre les deux écrans interdirait toute connexion.

**Un lien n'est pas un écran.** `#lier=` ne s'ouvre pas dans l'app, et n'approuve jamais rien hors du viseur (A656).

**La caméra.** Son accord se demande dans le viseur, au moment de viser. `DataScannerViewController.isAvailable` est faux
tant qu'il n'a pas été donné : « Lire le QR de son écran » (rejoindre une session) en dépendait pour s'afficher, et
pouvait donc rester caché sur un iPhone neuf. Il ne dépend plus que de l'appareil (`isSupported`).

**Pas encore.** L'iPhone ou l'iPad du service connecté lui-même temporairement (`link_self`, effacement à l'heure de
fin, verrou après inactivité) : il reste à faire dans la PWA. Sur le Mac, la liste se lit et se règle, sans viseur.

## A2122 — Le lien d'une session partagée ouvre l'app (amende A2017)

**Demandé par l'auteur (01/01/2027).** L'app n'envoyait qu'un code, et un lien reçu s'ouvrait toujours dans la PWA.

- **Envoyer.** « Envoyer le lien… » donne `https://<domaine>/#j=<code>`, l'adresse même de la PWA (`shareJoinUrl`), et le code en
  toutes lettres dans le message. Le QR porte ce lien : l'appareil photo du système suffit. Sans domaine réglé, le code seul.
- **Recevoir.** Le domaine est associé à l'app (`applinks:`) : le lien ouvre l'app où elle est installée, la PWA sinon. Il
  n'entre dans rien : « Rejoindre une session » s'ouvre, le code saisi ; le rôle, la notice et le geste restent.
- **Seul `#j=` est associé**, par le fichier `.well-known/apple-app-site-association` du site (motif sur le fragment). `#a=`,
  `#creer`… restent à la PWA, et surtout `#lier=` : approuver un poste exige d'avoir visé son écran (A656).
- **La fenêtre est prise** (session, éditeur, feuille) : rien ne se pose dessus (règle 11). L'invitation attend, 120 s au plus
  (la vie du code), et s'ouvre quand on en sort. « Rejoindre une session » déjà ouverte : le code du lien y prend place.
- **Les adresses ne sont pas dans le dépôt**, qui est public (demande de l'auteur). Elles vivent dans la variable secrète
  `SITE_DOMAINES` du workflow Xcode Cloud ; `natif/ci_scripts/ci_post_clone.sh` les inscrit dans les droits de l'app et dans son
  `Info.plist` avant la signature. Plusieurs adresses ouvrent l'app ; la première est celle des liens envoyés. En changer demande
  une nouvelle build, pas une modification du code. Variable absente : le code seul, et aucun droit à signer. Jamais d'adresse
  réelle dans un journal GitHub, un commit ou une PR. Ce n'est pas un secret fort : elle se lit dans l'app installée.
- **Rien de plus ne sort de l'appareil** : le code, dans le fragment, qu'aucun serveur ne reçoit ; c'est l'utilisateur qui l'envoie.

**Préalables**, dans cet ordre : « Associated Domains » coché sur l'App ID, puis la variable posée (l'inverse fait échouer la
signature de l'archive), et le fichier publié sur chaque site. Apple le relit par son propre relais : compter jusqu'à un jour.

## A2240 — Une session rejointe s'ouvre, et se retrouve

**Signalé par l'auteur (02/01/2027), sur son iPhone.** Le QR visé dans l'app : l'hôte voyait l'invité, mais l'invité ne voyait
rien ; rejoindre de nouveau disait « déjà » ; l'app quittée puis rouverte montrait la session. Et, sorti de la session sans
la quitter, on ne la retrouvait plus.

- **Cause du premier.** L'écran de la session était demandé pendant que le viseur et la feuille « Rejoindre » se refermaient :
  iOS ne pose qu'un écran à la fois, et le perdait. On rejoint maintenant une fois le viseur refermé, et l'écran s'ouvre une
  fois la feuille partie (`PartageApp.montree`, distinct de `invitee` ; `aLaFermeture`).
- **Cause du second.** Le chevron « Ranger la session » d'un invité quittait le partage, alors qu'il promet « vous la retrouvez
  en bas de l'écran ». Il range : on reste participant, le bandeau dit « Partagée » et ramène (`ranger`, `rangee`). Avec une
  session à soi en cours, la sienne garde la ligne du bandeau, l'autre a son bouton à côté. « Quitter le partage » quitte.
- **« Rejoindre une session », déjà participant**, propose « Revenir à la session » au lieu d'un refus.
- **Le partage fini** pendant que la session est rangée se dit au bandeau ; le toucher mène à l'écran qui le ferme.

## A2241 — Un code de session tapé dans la recherche

**Signalé par l'auteur (02/01/2027).** La PWA le reconnaît (A741), l'app non. « Rejoindre XXXX-XXXX » paraît en tête des résultats, sans
les remplacer, et ouvre « Rejoindre une session », le code saisi. Mêmes formes que la PWA (`Partage.codeCherche`) : 8 signes, ou
4 + 4 avec un tiret ou une espace ; un lien d'invitation collé aussi.
