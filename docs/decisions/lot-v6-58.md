# Lot v6.58 — Annoter un PDF (lot 2 : synchronisé, « pour moi » ou « pour la bibliothèque »)

Suite du lot v6.57 (`lot-v6-57.md`, A1487-A1491). Arbitrages de l'auteur avant le code :

- **« Au choix, moi ou la bibliothèque »** (carte de décision, lot 1) : chaque annotation est l'une ou l'autre, comme
  une note du Suivi (A613).
- **« Oui je confirme »** (20/12/2026) l'hypothèse du lot 1 : **un lecteur n'annote que pour lui**, il ne dessine pas
  sur le document de l'équipe.
- Planche F (`/mnt/project-files/planches-annotations-pdf/`, § F) : le choix dans la barre, retenu par document ;
  « chacun modifie et supprime les siennes, l'administrateur de la bibliothèque peut supprimer celles des autres » ;
  hors ligne d'abord ; le plus récent gagne, par annotation ; pendant une session, aucune synchro ne redessine la page.

Le registre RGPD a été écrit **avant** le code : `docs/deploiement-et-conformite.md` § 3.12, et les rubriques
« Catégories de données », « Destinataires », « Durée de conservation », « Droits des personnes » du § 3.

## A1492 — À qui va ce qu'on pose : « Pour la bibliothèque » ou « Pour moi », retenu par document

1. **L'espace du document décide s'il y a un choix.** Un document appartient à un seul espace (A689) : celui de
   l'élément qui l'ouvre (`openPdfViewer(att, entity)`), sinon celui de son enregistrement (`attRecSpace`). Document
   d'une bibliothèque où je suis **éditeur ou administrateur**, compte connecté : la barre porte « Bibliothèque ▾ »
   (icône `users`) ou « Pour moi ▾ » (icône `lock`), entre l'espace libre et « Doigt » — la place de la planche A1.
   Le menu (`openPickMenu`) est titré « Ce que vous posez va » et ses deux rangées redisent la planche F : « Visible par
   les membres de « nom », sur tous leurs appareils » · « Sur mes appareils seulement ».
2. **Par défaut : la bibliothèque.** Le choix « Pour moi » se retient **par document et par appareil** (`st.sc='m'`,
   enregistré avec les annotations, jamais envoyé).
3. **Pas de choix** — tout est « pour moi », le bouton n'est pas dessiné : document de Perso, compte non connecté,
   **lecteur** de la bibliothèque (décision de l'auteur).
4. **Le modèle.** Une annotation de bibliothèque porte `s` (l'identifiant de la bibliothèque) et, arrivée du serveur,
   `au` (l'adresse de son auteur) ; `by` est le compte qui l'a posée (posé par le serveur à l'arrivée). Absente, `s` dit
   « pour moi ». `annClean` les borne (`SAFE_ID`, `badKey`, 160 caractères) ; `au` ne se lit que sur une annotation de
   bibliothèque.
5. **Les droits (`annDroit`, PURE).** « Pour moi » : tout. « Pour la bibliothèque » : la mienne si j'y suis éditeur ;
   l'administrateur de la bibliothèque **supprime** celle d'un autre, **sans la modifier**. Ce qu'on ne peut pas faire
   ne se propose pas : la sélection choisit l'annotation d'un autre mais ne la déplace pas, la gomme la traverse, la
   barre et la bulle n'offrent ni couleur, ni épaisseur, ni « Modifier ».
6. **La bulle dit à qui, et de qui.** Sur un document de bibliothèque : la mienne porte « Bibliothèque ▾ » / « Pour
   moi ▾ » — la changer est un geste (l'annotation part d'un espace et naît dans l'autre, sous un identifiant neuf :
   une ligne du serveur ne change jamais d'espace, et ↶ la ramène) ; celle d'un autre dit, en gris, « Bibliothèque · de
   ‹avant l'arobase› » (comme A1023). Sur un document de Perso, la bulle ne change pas.
7. **La suppression par l'administrateur ne se défait pas** : elle n'entre pas dans l'histoire (`annCommit(c, true)`)
   et l'accusé le dit (« Annotation de ‹qui› supprimée pour la bibliothèque. ») — le serveur n'en garde que la marque.

## A1493 — La synchro : une annotation est un objet, le plus récent gagne, un geste d'ici en attente n'est jamais écrasé

1. **Ce qui attend d'être envoyé** : `st.d[id]` = l'heure du geste qui l'a touchée (`annSale`, appelée par tout
   geste — poser, modifier, supprimer, **annuler et rétablir** compris). Enregistré avec le document ; une suppression
   pas encore envoyée garde sa tombe (`annOut`).
2. **Ce qui arrive ne passe jamais par l'histoire** (`annFusion`, PURE) : on n'annule que ce qu'on a fait. Le plus
   récent gagne, par annotation ; une ligne plus ancienne qu'un geste d'ici en attente est laissée (le geste part juste
   après). Une ligne illisible est écartée sans lever.
3. **Ce qui part** (`annEnvoi`, PURE) : « pour moi » toujours (celles posées avant de se connecter comprises) ; « pour
   la bibliothèque » si j'y suis éditeur et qu'elle est à moi — et la suppression par l'administrateur. Le texte de la
   ligne (`data`) n'emporte ni la portée, ni l'auteur, ni l'identifiant : le serveur les tient. Une ligne de plus de
   250 000 caractères ne part pas (le serveur la refuserait à 256 Ko).
4. **Une seule porte** (`annAppliquer`) : document ouvert, son état en mémoire (sinon le prochain geste réécrirait
   l'ancien), redessiné — **jamais pendant une session** (règle 11, planche H), ni sous un geste en cours ; fermé, lu,
   changé, écrit.
5. **`Sync._syncAnn`**, avec les annexes (A1486), isolée (son échec ne prive rien d'autre) : tirage par pages de 500,
   60 s de recouvrement sur le curseur ; **le curseur suit la liste de mes bibliothèques** (`ac-ann-sync`, dans
   `WIPE_SPACE_KEYS`) : une rejointe ou une quittée, tout est relu (comme A796, A892) ; une annotation d'une
   bibliothèque quittée quitte l'appareil ; envoi par lots de 100 ; un refus (400, 403, 409) solde le geste sans le
   renvoyer ; serveur pas à jour (404) : on n'y revient pas de la session, tout reste sur l'appareil ; appareil
   temporaire : la règle « créer, modifier » retient l'envoi (A692-A693).

## A1494 — Le serveur : `pdf_annotations`, une ligne par annotation (serveur à rejouer)

1. Colonnes : `id`, `owner` (posé par le serveur), `library_id` (NULL = pour moi ; cascade à la suppression de la
   bibliothèque), `att_id`, `data` (objet, 256 Ko au plus), `author` (adresse posée par le serveur à la création d'une
   annotation de bibliothèque), `deleted`, `updated_at` (`clamp_updated_at`, A677).
2. Politiques : `an_perso` (son auteur approuvé), `an_shared_read` (tout membre), `an_shared_ins` (éditeur,
   administrateur), `an_shared_upd` (la sienne en éditeur, ou administrateur). **Aucun `delete` accordé** : la
   suppression est un drapeau.
3. **`pdf_annotations_guard`** : à la création, `owner` et `author` viennent du jeton ; à la modification, ni l'un ni
   l'autre ni le document ne changent ; un autre que l'auteur (l'administrateur) ne peut que supprimer — `data` et la
   portée restent, et sa suppression ne se défait pas ; une ligne supprimée ne garde que sa marque (nature, page,
   date).
4. Branchée partout où une table de contenu doit l'être : `purge_user_data` (« pour moi »), `temp_guard_row`, les
   politiques `_link_dead` (A655).
5. `rls-tests.sql` § 8.4ter : lecture par un lecteur, refus d'écrire pour la bibliothèque, « pour moi » d'un lecteur,
   invisible d'un non-membre, auteur non usurpable, pas de suppression réelle, l'administrateur qui supprime sans
   réécrire. **Rejoués sur une base locale** (schéma deux fois, puis les tests entiers, devant un faux Supabase
   minimal) ; vérifiés capables d'échouer (garde neutralisée → rouge).

## Formes écartées

- **Changer la portée d'une ligne sur place** (UPDATE de `library_id`) : les membres qui l'ont déjà ne l'apprendraient
  jamais (elle ne leur est plus lisible, aucun tirage ne la leur rend). Une annotation qui change d'espace part et naît.
- **« Tous les éditeurs modifient toutes les annotations »** (la règle du Suivi, A613) : la planche F, retenue, dit
  « chacun les siennes » — une annotation est un geste de lecture personnel, signé.
- **L'histoire des gestes synchronisée** : annuler ce qu'un autre appareil a fait, des jours après, sans le voir.
  L'histoire reste où les gestes ont été faits.

## Limites connues

- Une annotation reprise par ↶ après qu'un autre appareil l'a changée revient à l'état d'avant le geste annulé (le
  plus récent gagne).
- « Si le PDF est remplacé, une ligne le dit » (planche F) : un PDF remplacé prend un identifiant neuf, ses
  anciennes annotations restent à l'ancien ; la ligne qui le dit est reportée au lot 3.
- Lot 3 inchangé : notes et fils (un lecteur y répondra), liste des annotations, formes, tampons et images.
