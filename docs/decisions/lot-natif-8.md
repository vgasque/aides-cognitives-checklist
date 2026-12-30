# Lot natif 8 — Le compte et la synchro, première passe (A2013)

## A2013 — Connexion par code, synchro des aides et des protocoles au format de la PWA

**Ce qui est décidé.**

1. **Le même serveur, en REST, sans SDK** (règle 13). Un module du noyau, `AidesCompte`, parle à Supabase comme la PWA :
   même adresse, même clé publiable, mêmes tables (`cognitive_aids`, `protocols`), mêmes lignes (`toRow` : l'élément
   entier dans `data`, `updated_at` et `deleted_at` qui font foi). Une aide écrite sur l'iPhone se lit dans la PWA, et
   l'inverse. Le transport est une interface : l'app passe par URLSession, les essais par un faux serveur qui tient la
   sémantique de PostgREST.
2. **La connexion** (`Auth`) : un code à usage unique par e-mail, aucun mot de passe (A648) ; la session est gardée
   dans le TROUSSEAU, jamais dans un fichier ; le jeton se rafraîchit une seule fois à la fois (le jeton de
   rafraîchissement tourne) ; une panne réseau ne déconnecte jamais, seul un refus du serveur (400, 401, 403) le fait ;
   un 401 d'un appel se rattrape une fois ; « Se déconnecter » ne touche qu'à cet appareil (`scope=local`) ; les
   messages d'erreur sont ceux de la PWA (`authErrMsg`).
3. **Ce qui est à envoyer** se tient sans toucher au modèle : `synchro.json` garde, par élément, la date de la copie que
   le serveur a (`envoye`). Un élément dont `modifieLe` diffère, dans un espace où l'on écrit (Perso, ou une
   bibliothèque où l'on est éditeur), part. Une suppression définitive laisse une TOMBE vidée de son contenu, datée
   après la dernière version, qui part puis s'oublie.
4. **Le tirage** (`_pullTable`) : la page légère d'abord (`id,updated_at,deleted_at,library_id`, depuis le curseur moins
   2 s), puis les seules lignes plus récentes, par lots bornés en octets (`syncLot`) ; le curseur s'écrit après chaque
   lot ; puis le repêchage de complétude (`pullMissedIds`). Chaque ligne repasse par la migration (règle 5) ; une image
   sans binaire attend son fichier (`imgSplit`).
5. **Le dernier écrivain gagne** (LWW, comme la PWA). Une modification locale non envoyée, écrasée par plus récent, est
   gardée dans « Versions » de l'aide et dite dans Moi › Compte (« Modifiées ailleurs »). Une suppression venue
   d'ailleurs garde l'élément dans la corbeille (A1170). Corollaire : **la date d'un geste ne recule jamais**
   (`modifierCommun` prend la plus grande de l'horloge et de la version + 1), sinon une copie reçue d'un appareil en
   avance gagnerait contre lui.
6. **L'envoi** (`_pushTable`) : `merge-duplicates`, par lots bornés (`syncDecoupe`, 4 Mo, 200 lignes) ; un lot refusé
   repasse ligne par ligne pour isoler la fautive ; une ligne de plus de 19 Mo attend (A1091).
7. **Le profil** (`loadProfile`) : `my_status` (compte en attente ou refusé : rien ne part, c'est dit), mes
   bibliothèques et mon rôle, mes invitations ; un rôle qui monte ou une bibliothèque rejointe remet les curseurs à
   zéro pour tout recevoir (A796). La première synchro d'un compte (`_initIfNeeded`) : serveur vide, le Perso part ;
   sinon on adopte le serveur.
8. **Jamais pendant une session** (règle 11) : la synchro passe au lancement, au retour au premier plan, en partant en
   arrière-plan et toutes les minutes, seulement sans session vive ; elle reprend dès la session terminée. En panne,
   elle se retente (5 s, puis le double, jusqu'à 2 min) et le dit dans Moi par les titres de `explainSyncError`.
9. **Moi › Compte** : la rangée en tête de Moi (l'adresse et « ✓ à jour », « △ serveur injoignable »…), la page avec
   la connexion, l'état, la dernière synchro, les bibliothèques et leur rôle, les invitations, « Synchroniser
   maintenant », « Se déconnecter », « Supprimer mon compte… » (`delete_my_account`, confirmé).

10. **Un espace local par compte** (`currentSpace`, `moveLocalDataTo`) : sans compte, le dossier de base ; avec un
    compte, `comptes/<id>` (l'identifiant passe par le garde-fou, jamais un chemin). À la première connexion d'un compte
    sur l'appareil, ce qui avait été fait sans compte devient le sien ; un autre compte ouvre un espace neuf ; se
    déconnecter rouvre l'espace sans compte, les données du compte restent pour la reconnexion. La bascule n'a jamais
    lieu pendant une session vive (elle attend sa fin), et la synchro ne passe que dans l'espace du compte connecté.

11. **Le rangement suit le compte** (`_syncCats`) : un document par espace dans `category_sets` (`personal:<id>`,
    `lib:<id>`) — les catégories de l'espace ; au Perso, Accès direct, collections et usage (fusionné). Le plus récent
    gagne ; une bibliothèque ne s'envoie que si l'on y écrit ; le document reçu est gardé et renvoyé avec ce que l'app
    ne lit pas (thème, taille du texte… de la PWA), jamais amputé.
12. **Corrigé après relecture** (sondes jouées contre le faux serveur, gardées dans `AidesCompteTests`) :
    l'expiration de la corbeille n'envoie RIEN (A1170 : une tombe datée de l'expiration effaçait sur le serveur une
    aide restaurée ailleurs) ; une suppression reçue plus ancienne que la copie d'ici (restaurée ici, `undel`) est
    ignorée, la restauration date l'élément après sa dernière version ; une ligne revenue allégée garde l'image que
    l'appareil a déjà (`imgCarry`) ; la tombe d'une suppression définitive est datée de 1970 (`TRASH_GONE`) et n'entre
    dans aucune corbeille ; un protocole écrasé est gardé comme une aide ; un texte reçu plus long que la borne,
    coupé à la lecture, ne se modifie pas ici et ne repart jamais (`_mdCoupes`) ; l'état d'envoi (`initFait` compris)
    vit dans l'espace du compte, donc un second compte n'adopte rien du premier.
13. **Le suivi suit le compte** (`_syncSuivi`, `aid_followups`) : notes et tâches tirées depuis un curseur (moins une
    minute), la copie d'ici remplacée seulement si elle n'est pas « à envoyer » et plus ancienne (`suiviMerge`) ;
    modifier ou cocher date la tâche après sa dernière version ; une suppression part en `deleted: true` ; ce qui
    appartient à une bibliothèque quittée part de l'appareil. Une panne du suivi n'arrête pas la synchro.
14. **« Reprendre » d'un appareil à l'autre** (`_syncEtat`, `user_state` clé `repr`, A1553) : fusionné par
    `reprMerge` (une lecture finie ou retirée l'est partout), marqué quand l'appareil en sait plus ; au premier passage,
    ce que l'appareil a déjà part. Les clés `veille` et `ia` ne sont ni lues ni écrites (lot 10). Serveur pas à jour
    (404 sur la table, 400 sur la clé) : plus d'essai de la session.
15. **Corrigé après la seconde relecture** (sondes gardées dans `SondesRangement`) : un document de rangement jamais
    reçu ni envoyé n'est pas daté par une écriture locale (ouvrir une aide suffisait à le dater de maintenant : la
    reprise d'une première synchro interrompue, ou une bibliothèque rejointe, aurait écrasé le rangement du compte ou
    d'une équipe) ; tant qu'il n'a pas été vu, le document du serveur est toujours pris ; on n'envoie sans avoir reçu
    que si le serveur a répondu un tableau vide, jamais sur une réponse illisible. `imgCarry` compare l'empreinte
    (`imgFp`, portée et vérifiée sur deux valeurs de la PWA).
16. **Les fichiers suivent le compte** (`_syncAttachments`, documents PDF et vidéos) : ce qui est sur l'appareil et que
    le serveur n'a pas à son chemin (`u/<compte>/…` au Perso, `l/<bibliothèque>/…`) part dans l'espace d'un élément qui
    le cite et où l'on écrit — jamais par un lecteur ; ce qui est cité et manque ici se cherche dans les espaces qui le
    citent, bibliothèques d'abord, et un fichier introuvable partout n'est plus cherché pendant 30 min (A770). Une
    bibliothèque rejointe remet aussi le curseur du suivi à zéro (relecture : ses notes et tâches anciennes ne
    venaient jamais ; la PWA a le même défaut).
17. **Les images en attente arrivent** (`imgHydrate`, A766, A781) : une image reçue en référence seule (écrite dans la
    PWA, son fichier au stockage) se cherche dans l'espace de son élément puis au Perso ; ses octets doivent être une
    image du jeu fermé (`imgKind`, `safeImg`) ; elle passe dans la galerie et le bloc qui la nommait l'affiche
    (`imgResolve`), sans dater l'élément ni le rendre « à envoyer ». Introuvable partout : 30 min de répit.
18. **Les images écrites ici partent en fichiers** (`imgStrip`) : avant sa ligne, chaque image monte à son chemin ; la
    ligne ne l'allège (référence `{id,w,h,caption,scale,mime,size,fp}`, bloc en `imageRef`) qu'une fois le fichier
    confirmé — la carte (`imgCarte`, par chemin et empreinte, A769) le retient. Un envoi qui échoue laisse l'image
    dans la ligne. Une image reçue est inscrite à la carte : elle ne remonte pas.

19. **Une alarme ne déplace plus la page sous le doigt** (essai iPad, vidéo) : la bande en tête des écrans hors
    session réserve sa ligne dès qu'un minuteur tourne (« Session en cours », l'aide, « Revenir ») ; à l'échéance, la
    même ligne, à la même place, passe au rouge (« △ » et son mot, « Reprendre »). Une ligne par session, celles qui
    sonnent à plusieurs le disent (« · n autres »). Elle n'apparaît qu'au lancement d'un minuteur, geste fait dans la
    session. Essais : `testRecherche` termine d'abord les sessions laissées par un autre essai ; l'essai de la bande
    vérifie que l'alarme prend la place réservée.

20. **Passe d'essais iPhone sur f2f005d, trois défauts de l'app corrigés** :
    - *Des lettres se perdaient après Entrée* dans une étape (« Poser une voie » → « Posie ») : l'ancien champ versait
      encore la frappe dans l'étape neuve pendant que le champ neuf, resté sur « Pos », réécrivait « Posi ».
      `EditeurAide.recale` : une frappe du champ neuf partie d'une valeur versée plus courte que l'étape s'y ajoute,
      tant qu'il reste décalé ; un effacement reste un effacement. Essai du noyau sur la suite exacte.
    - *La rangée sous le nom d'un protocole* se coupait sur iPhone (« Sans caté-gorie », « Brouil lon ») et « Validé
      le » rétrécissait : une ligne quand elle tient, sinon deux rangées, à taille normale.
    - *La barre de sélection* passait tout derrière « Actions » depuis « Exporter » : comme la PWA (A599),
      « Collection… » et « Exporter… » sur la ligne, « ⋯ » (« Autres actions ») pour ranger et « Supprimer… » ;
      « Actions » seulement quand même eux ne tiennent pas.
    Essais : chacun part sans les sessions laissées par les autres ; la barre de l'éditeur de protocole défile jusqu'à
    la commande ; « Reprendre une lecture » revient à la liste sur iPhone.

21. **Invitations, note personnelle, annotations** :
    - *Rejoindre · Refuser* une invitation dans Moi › Compte (`answer_invitation`, A685) ; seul « ok » est un succès,
      une invitation retirée entre-temps le dit (A710) ; refuser demande confirmation ; rejoindre relance un passage.
    - *La note personnelle* d'une aide (`aid_notes`) : relue entière à chaque passage, dernier écrivain gagnant, une
      note en cours ici gagne toujours, l'effacement voyage. Lisible et modifiable sur l'entrée de l'aide quand elle
      existe (une note neuve s'écrit par « Suivi », A613-A614) ; pas encore montrée pendant une session.
    - *Les annotations des PDF* (`pdf_annotations`, A1492-A1494) : tirage incrémental, fusion `annFusion` par
      document, celles des bibliothèques quittées retirées, gestes en attente envoyés par `annEnvoi` ; un refus laisse
      le geste sur l'appareil. La portée se choisit depuis A2016 § 5.

## A2016 — L'historique des sessions au format de la PWA, et l'envoi des fichiers relu

1. **Une session ↔ l'enregistrement de la PWA** (`Historique.swift`, `enregistrementPWA`, `init(enregistrementPWA:)`) :
   le format de `snapshotSession`, relu aux bornes de `sanitizeSession` (4 000 coches, 500 compteurs, 200 minuteurs,
   5 000 repères, libellés à 200), comparé à la PWA par `natif/outils/vecteurs-historique.mjs`. Les réponses aux
   décisions et les entrées en complication, que la PWA lit dans le chemin et dans `cxBack`, voyagent sous la clé
   `natif` ; la PWA la garde (sa lecture est une liste grise) et la renvoie, ce que le script vérifie. Écart voulu :
   un repère sans heure est écarté ici (il se dessinerait en 1970), la PWA le garde.
2. **L'historique suit le compte si on le choisit** (`_pullSessions`, `_pushSessions`) : fermé par défaut, le
   RÉGLAGE est celui de la PWA (`prefs.syncSessions` du document de rangement Perso), donc le même partout ; Moi ›
   Compte › « Historique des sessions », avec la confirmation de la PWA. Seules les sessions terminées partent ; la
   trace de vérification et le texte des étapes restent sur l'appareil (`vElsewhere`) et sont gardés quand la même
   session revient ; une suppression laisse une tombe. `updated_at` est l'heure de l'envoi (un historique rattrapé
   doit passer le curseur des autres appareils), jamais celle du soin.
3. **La durée de la corbeille** se lit du serveur (`get_quotas`, A1170) avant le tirage.
4. **L'envoi des fichiers, après relecture** : un chemin que plus aucun élément ne cite (corbeille comprise) est
   oublié — une version restaurée renvoie son image au lieu de la croire là-bas ; ce qui est noté envoyé se vérifie
   une fois par lancement sur la liste du dossier (`_attVu`, A767) ; un fichier refusé (400, 403, 413, 415) n'est
   plus renvoyé de la session et n'empêche plus les images d'arriver ; un document cité aussi dans une bibliothèque
   part à la bibliothèque, une image trouvée au Perso pour un élément de bibliothèque y remonte.
5. **La portée d'une annotation** (A1492, A1522) : connecté, dans un document d'une bibliothèque où l'on écrit, ce
   qu'on pose va à la bibliothèque, sauf « Pour moi » choisi dans la barre (retenu pour ce document, `sc:'m'`) ;
   chaque annotation porte son auteur (`by`), et les droits sont ceux de la PWA (`annDroit` : chacun les siennes,
   l'administrateur supprime celles des autres, un lecteur pour lui). Une annotation change de portée par son menu :
   elle renaît sous un autre identifiant, et une note qui a des réponses prévient qu'elles seront détachées.
6. **La relève du document ouvert** (A1504, A1547 ; `releverDocument`) : tant qu'un PDF est ouvert, app au premier
   plan, ce seul document est relevé à l'ouverture puis toutes les 45 s, depuis le curseur du passage complet puis
   depuis la dernière relève ; nos gestes partent 3 s après le dernier, et ce qui attend part quand on ferme. Ce
   qu'apporte un autre compte se dit en une ligne (« Une nouvelle annotation sur ce document. », `annNeuvesTxt`),
   jamais pendant une session ; ce que le passage complet apporte au document ouvert aussi. Le calque ouvert se relit
   quand la synchro l'a changé (`calquesRecus`), jamais sous un geste en cours, et un geste relit d'abord ce qui est
   arrivé : avant, un trait posé pendant un passage pouvait écraser ce que ce passage venait de fusionner.

**Pas encore (dit ici pour ne pas le croire fait).**

- Aucun fichier ne s'efface du serveur d'ici (file des
  suppressions, `attPlan` « relabel » et « purge ») ; l'envoi ne se compte pas encore à l'écran (A763).
- L'état personnel de la veille et de l'IA (`user_state`, lot 10).
- Un poste partagé qui envoie toujours son historique (A643) : l'app native n'a pas de poste partagé.
- Créer une bibliothèque, inviter : elles se gèrent encore dans la PWA (lot 11 pour Administration).
- La réparation d'un 403 en Perso (id neuf) et la copie dans Perso quand on perd ses droits.
- Aucun vecteur de la PWA joué pour la synchro (les fonctions pures sont relues, pas comparées).
- Comparé à la PWA sur ses vraies réponses : non. Le faux serveur des essais suit `schema.sql`, il n'a pas été joué
  contre un projet Supabase réel.

## A2026 — Une bibliothèque quittée part de l'appareil (`_reconcileTable`, A796)

**Constat (V, 29/12/2026, sur son iPhone)** : l'accès de son compte à une bibliothèque partagée retiré, elle restait dans
l'app native. Le tirage ne demandait que ce qui avait changé, et le repêchage ne faisait que rapatrier ce qui manquait :
rien ne retirait ce que le serveur ne renvoyait plus. La PWA le fait depuis A796 (`_reconcileTable`).

**Décision** : le repêchage lit déjà la liste ENTIÈRE des ids lisibles de chaque table ; quand elle est complète (une
lecture coupée n'efface rien), ce qui n'y est plus part de l'appareil (`Bibliotheque.retirerAbsents`) :
- seulement les éléments d'une bibliothèque — le Perso est à moi et ne part jamais ainsi ;
- jamais une modification pas encore envoyée (elle reste, comme dans la PWA) ;
- jamais l'aide d'une session vive (règle 11 ; la synchro ne passe déjà pas pendant une session) ;
- rien ne part vers le serveur : ni tombe, ni corbeille — l'élément n'est plus à moi.
Les catégories de la bibliothèque quittée partent avec elle quand le profil est relu (`poserBibliotheques`), sans
toucher au document de rangement du Perso. Les fichiers qu'elle seule citait partent au ménage habituel
(`oublierFichiersSansElement`).

**Essai** : `SynchroTests.uneBibliothequeRetireePartDeLAppareil` (rouge sans le correctif, vérifié).

**Une liste qui passe pour complète sans l'être ne retire rien** (relecture du 29/12/2026) :
- un 200 qui n'est pas un tableau (page d'un portail Wi-Fi, d'un proxy d'hôpital, `{}`) arrête la lecture, incomplète ;
  la lecture du profil échoue de même, au lieu de poser « aucune bibliothèque » et d'en retirer les catégories ;
- le compte est retenu au DÉBUT DU PASSAGE (`compteDuPassage`) ; toute lecture qui peut retirer quelque chose (le profil,
  avant `poserBibliotheques` ; la liste entière d'une table) passe par `memeCompte()`, qui arrête le passage si un autre
  compte s'est connecté depuis ;
- une liste vide alors que je suis encore membre d'une bibliothèque (`envoi.rangs`) ne retire rien : ses suppressions
  y laissent des tombes, le vide total n'est pas crédible ;
- la page suivante part de la dernière ligne BRUTE (comme la PWA), pas de la dernière gardée ;
- l'élément à l'écran (`Bibliotheque.aLEcran`, posé par la vue) attend la synchro suivante, comme dans la PWA : une aide
  ne se vide pas sous les yeux de qui la lit.
Essais : `uneListeIllisibleNeRetireRien` (HTML, `{}`), `uneListeVideAlorsQuOnEstMembreNeRetireRien`,
`uneListeLuePendantUnChangementDeCompteNeRetireRien`, `unChangementDeCompteEnCoursDePassageNeRetireRien` (pendant le
profil, pendant la réception des aides), `lElementALEcranAttendLaSynchroSuivante` — tous rouges sans leur
garde (vérifié).
**Pas fait** : la copie dans Perso quand on perd ses droits.

## A2028 — « Gérer la bibliothèque » dans l'app native

**Ce que fait la PWA** (`renderMembers`, A1017-A1021, A718, A720, A899) : sous les catégories d'une bibliothèque partagée,
une fenêtre dans cet ordre : le nom, enregistré sur place ; les membres, puis les invités, chacun avec son rôle ;
l'invitation ; l'IA ; « Quitter » ; la zone sensible.

**Porté tel quel** (`AidesCompte/GestionBibliotheque.swift`, `GererBibliothequeView`), par les mêmes appels :
- `list_members`, `invite_member`, `leave_library` ;
- `PATCH`/`DELETE` sur `libraries` et `memberships`.

Le serveur reste l'autorité :
- un refus `last_admin` ou `last_member` se dit en clair ;
- un nom vide n'est pas enregistré, le nom en vigueur est gardé et dit ;
- « pas de compte » et « compte non validé » ont une seule réponse (A685) ;
- une suppression écartée par la RLS (200 sans ligne) n'est pas annoncée (A720) ;
- un serveur sans la colonne `ai_ok` ne montre pas l'interrupteur de l'IA.

Le seul membre ne quitte pas : on lui dit de supprimer, ou d'inviter d'abord (A718).

**Où on l'ouvre** : la rangée « Gérer la bibliothèque » se trouve sous « Gérer les catégories », sur la page d'une bibliothèque partagée (parcours) et dans la colonne des volets quand elle est ouverte.

**Ce qu'on voit selon le rôle** :
- un lecteur ou un éditeur ne voit que le nom, sans pouvoir le changer, et « Quitter » ;
- les membres ne sont listés qu'à un administrateur, par le serveur.

Quittée ou supprimée, la bibliothèque disparaît : une synchro est lancée (A2026), la page se referme.

**Pas fait** :
- « Convertir en collection » (A477) ;
- la vue d'un administrateur de l'instance qui n'est pas membre (A484) ;
- l'interdiction sur un poste partagé (A643), que l'app native n'a pas encore.

**Essais** :
- `GestionBibliothequeTests`, neuf tests du noyau ;
- `testGererLaBibliotheque` : un éditeur voit « Quitter » et pas la zone sensible.

**Relecture de 813f41b (A2028, rectifié).** Renommer, changer un rôle, retirer un membre et l'interrupteur de l'IA
écrivent en `return=representation` et refusent quand aucune ligne ne revient : une écriture que la RLS écarte (un
administrateur rétrogradé entre-temps) répond 200 sans erreur, et l'app annonçait « ✓ » — pour l'IA, « fermée à l'IA,
pour tous ses membres » alors qu'elle ne l'était pas. Le retour d'un geste s'affiche dans la section du geste ; le nom
ne s'écrit qu'une fois quand « Terminé » ferme un champ focalisé. **La PWA a le même défaut pour l'IA** (`#libIaSw`,
PATCH `ai_ok` en `return=minimal`) : noté, non corrigé ici.
