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

**Pas de lien universel (https).** Il demanderait le domaine de l'installation (fichier `apple-app-site-association`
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
(`#lier`, A643 — l'app n'a pas de poste partagé), appareils connectés, connexion temporaire.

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
