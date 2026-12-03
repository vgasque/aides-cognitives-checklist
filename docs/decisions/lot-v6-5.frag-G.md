# Lot v6.5 — fragment G : ce qui attend sur l'accueil, « Gérer la bibliothèque », Administration › Règles, l'aide partagée

Planches 19, 20, 21 et 22 (hors menu ⋯) de l'audit d'interface. Décisions A1015 à A1024.
Rien ne change dans le schéma du serveur, ni dans ce qui sort de l'appareil (registre RGPD inchangé).

## A1015 — Une invitation, une demande de bibliothèque : une carte en tête d'accueil

**Amende A908** (« plus aucun bandeau sur l'accueil ») **et A686** (« Mes invitations, dans Moi ») ; **amende A685**
(le message « à voir dans Moi »).

**Ce qui était mesuré.** À la connexion, un message de 8 s (« Vous êtes invité à rejoindre … — à voir dans Moi »),
affiché seulement quand le nombre d'invitations augmentait, et qui recouvrait « ＋ Créer » au téléphone. Ensuite,
plus rien : l'accueil écrivait « Votre bibliothèque est vide » (110 mots), et le seul signe était « 1 invitation »
dans la rangée « Bibliothèques » de Moi. Même chose pour l'administrateur et une demande de bibliothèque
(« 1 à traiter » dans la rangée « Administration » de Moi). Accepter : 3 touchers.

**Décision.**
- Une invitation est une **carte en tête d'accueil** : le nom de la bibliothèque, « invitation de ‹ce qui précède
  l'arobase› · ‹rôle› », et deux boutons de même largeur, « Refuser » · « Rejoindre » (44 px). Elle reste tant qu'on
  n'a pas répondu. Accepter : 1 toucher. « Refuser » garde sa confirmation (A685).
- Pour l'administrateur de l'instance, une demande de bibliothèque en attente a la **même carte** : « ‹nom› »,
  « demande de bibliothèque · par ‹qui› · n invités · ‹rôle› », « Refuser » · « Créer ». Les deux gestes sont ceux
  d'Administration › À traiter (`decide_library_request`) ; « Refuser » se confirme ici (sur l'accueil, un toucher
  de travers est plus probable que dans Administration). Au-delà de deux demandes, une rangée « n autres demandes de
  bibliothèque · Administration › » y mène.
- Quand une carte attend, l'écran vide se réduit à **une phrase** : « Rien d'autre ici pour l'instant. Rejoignez la
  bibliothèque, ou créez votre première aide. »
- Le message de 8 s est **retiré** : la carte le remplace.
- **Jamais pendant une session** (règle 11) : la carte ne se pose pas tant qu'une session est vive sur l'appareil.
  Ni en sélection, ni sous un filtre ou une recherche, ni sur un appareil connecté temporairement (on n'y répond pas
  à une invitation, A685 ; pas d'Administration, A643).
- Les rangées de Moi › Bibliothèques (A685) et « À traiter » d'Administration **restent**.

A908 retirait des bandeaux d'information permanents ; cette carte demande une réponse et disparaît avec elle.

**Code.** `attenteHtml()` (UNE fonction) et UN point d'appel dans `renderHomeList` (`topH`) ; `attenteListe`,
`attenteN`, `attenteVideHtml`, `attReqAnswer`, `attenteRepaint`, `attReqsNorm`, `attAvant` ; `myAdmReqs` (lu par
`Sync.loadProfile` : `list_library_requests`, pour l'administrateur seulement) ; un écouteur délégué sur `main`
(`[data-attinv]`, `[data-attreq]`, `[data-attadm]`) ; CSS `.att-sec`, `.att-card`, `.att-t`, `.att-s`, `.att-act`,
`.att-more`, `.att-vide`.

**Formes écartées** (variantes de la planche) : B — une pastille chiffrée sur l'onglet « Moi » et dans la rangée
(toujours 3 touchers) ; C — le message d'aujourd'hui, qui resterait avec un bouton « Voir » (il recouvre toujours le
bas de l'écran).

## A1016 — Administration › Règles : six rangées qui disent l'état en vigueur, chacune ouvre sa page

**Amende A494** (« Administration devient une page à sections ») pour cette seule section ; amende A947 (le texte de
la veille app fermée).

**Ce qui était mesuré.** Téléphone : 5,1 écrans, 725 mots, 39 commandes ; six sujets sans lien sur une page. Une
rangée affichait un chemin de fichier (« supabase/veille-cron.sql »).

**Décision.**
- « Règles » est une liste de **six rangées** : Nouveaux comptes · Création de bibliothèques · Connexion temporaire ·
  IA de l'établissement · Veille app fermée · Quotas. Chacune écrit **l'état en vigueur** en sous-ligne (« approuvés
  dès l'e-mail vérifié », « personnes autorisées · 0 », « modifier : verrou 15 min · 28 h au plus », « aucune clé ·
  niveau Soutenu », « pas installée », « 2 000 aides · 2 000 protocoles ») et ouvre **sa page**. C'est le dessin de
  « Moi » (A880) et de « Veille et IA » (A896).
- Au téléphone (et en vue étroite) : la liste, puis une page — un niveau du retour (`admDepth` = 2), le titre de la
  fenêtre est la règle, le retour dit « Règles ». En vue large (≥ 900 px) : la liste à gauche de la page ouverte
  (« Nouveaux comptes » par défaut), la rangée courante marquée.
- **Aucune règle ne change de valeur ni de comportement** : le contenu de chaque page est celui de l'ancienne
  section, à l'octet près, confirmations sur place comprises (A661, A704). Le titre « Règles de l'instance » devient
  « Règles ».
- Le chemin de fichier **quitte l'écran** : « la tâche n'est pas installée, ou elle s'est arrêtée. Elle est à
  installer par la personne qui gère le serveur. » Le chemin reste dans `docs/deploiement-et-conformite.md`.

**Code.** `ADM_RG`, `_adm.rg`, `admRg(k)`, `admRgCur()`, `admRgPage()`, `admRgEtat(k)` ; `admReglesHtml` découpe son
contenu en pages (`cut`) ; `openAdmin(sec, rg)` ouvre directement une page ; `[data-admrg]` ; CSS `.adm-split.rg`.

**Forme écartée** (variante B) : la page entière gardée, les phrases d'explication repliées derrière un « ? » par
section — moins de mots, toujours une longue page.

## A1017 — Un seul nom : « Gérer la bibliothèque »

Le bouton s'appelait « Gérer la bibliothèque », la fenêtre « Modifier la bibliothèque », et le crayon d'un intertitre
ou la rangée de Moi disaient « Modifier la bibliothèque ». Le titre de la fenêtre **est** celui du bouton, partout
(titre, `aria-label`, infobulle).

## A1018 — Un seul régime dans « Gérer la bibliothèque » : le nom s'enregistre sur place

**Renverse** le gabarit « Nom → Annuler · Enregistrer » de la fenêtre (SPEC gestion § 3) et sa garde « Abandonner les
modifications ? ».

Le nom avait ses boutons « Annuler · Enregistrer », au-dessus de rôles et de retraits qui « s'appliquent
immédiatement » : deux régimes dans la même fenêtre. Désormais **tout s'applique sur place** : le nom s'enregistre en
quittant le champ ou sur Entrée (`libNameSave`), la ligne sous le champ le dit (« Enregistré en quittant le champ. »
puis « ✓ Nom enregistré. »). Un nom vide ne s'enregistre pas : le champ reprend le nom en vigueur et le dit. Fermer la
fenêtre enregistre un nom en cours de saisie — plus aucune confirmation d'abandon.

## A1019 — Les membres d'abord, les invités à part, avec leur compte

« MEMBRES · 3 » comptait deux invités en attente, et plus bas « Vous êtes le seul membre de cette bibliothèque ».
- « **Membres · n** » ne compte que ceux qui ont accepté ; « **Invités · n · en attente de leur réponse** » est un
  groupe à part, suivi de la rangée d'invitation (adresse, rôle, bouton « Inviter » en toutes lettres — le « ＋ »
  pointillé `.btn-add` est purgé).
- La phrase « Vous êtes le seul membre » lit **le même chiffre** que le titre « Membres » ; quand des invités
  attendent, elle le dit (« 2 invités n'ont pas encore répondu »).
- L'ordre : Nom → Membres → Invités / Inviter → IA → note de partage → Quitter → Zone sensible.
- Les messages disent que l'invitation s'accepte « sur son accueil » (A1015), plus « dans Moi ».
- L'adresse e-mail entière reste écrite ici (A1023 l'abrège ailleurs).

## A1020 — Moi › Bibliothèques : « Quitter « ‹nom› »… » est une rangée

**Amende A721 dans sa forme, pas dans son intention.** Pour un lecteur ou un éditeur, la rangée de la bibliothèque
portait un chevron « › » et ouvrait « Quitter « … » ? » : un chevron annonce une page, pas un départ. La rangée de la
bibliothèque redevient une rangée qui informe (nom, rôle, compte), suivie d'une rangée « Quitter « ‹nom› »… »
(registre `danger` des menus), qui ouvre la même confirmation (`libLeaveAsk`).

## A1021 — La phrase sous « L'IA peut lire cette bibliothèque » décrit la position où il est

**Amende A899** (le texte seulement). Allumé, la phrase commençait par « Éteint : aucun élément… ». Désormais, pour
l'administrateur : « Allumé : ses éléments peuvent partir vers l'IA de chaque membre, selon ses propres réglages. » /
« Éteint : aucun élément de cette bibliothèque n'est envoyé à une IA, quel que soit le réglage de ses membres. »
Ce que fermer veut dire reste dit par la confirmation (A899).

## A1022 — Dans le catalogue, le compte d'une bibliothèque emploie les mots de ses rangées

**Amende A933** (le libellé du compte). Une bibliothèque écrivait « 1 à relire » au-dessus de rangées « brouillon »,
« à compléter », « sans date » : aucune n'écrivait « à relire ». Le compte (bibliothèque, catégorie, sous-titre) est
dit **par état, avec les mots de `dirStateHtml`** : « 1 brouillon · 2 à relire · 1 à revérifier » (`ctgRelTxt`). C'est
le même ensemble que le filtre « À relire » (`ctgRelire`), qui ne change pas.

## A1023 — L'en-tête d'un élément partagé : « modifiée par ‹ce qui précède l'arobase› »

L'en-tête écrivait l'adresse entière (« · dernière modification par audit-admin@example.com ») : quatre lignes au
téléphone, dont une commençant par « · » (contraire à A621). Il écrit « modifiée par audit-admin » (« modifié par »
pour un protocole), placé juste après la bibliothèque ; son « · » est l'`::after` de l'élément précédent, jamais en
tête de ligne. L'adresse entière reste au survol (`title`) et dans la fenêtre des membres (A1019).

## A1024 — Le type de tâche « À compléter » s'affiche « À enrichir »

« À compléter » est déjà le mot du statut d'une aide (ses mentions « à compléter », `completionSpots`) : deux choses
sous un mot. Le type de tâche `completer` s'affiche **« À enrichir »**. La clé interne ne change pas : les tâches déjà
stockées et synchronisées gardent leur type — aucune migration, règle 12 non engagée.
Forme écartée : changer le mot du statut de l'aide (c'est l'objet de la planche 10, autre lot).

## Notes de version

- Une invitation à rejoindre une bibliothèque est une carte en tête de l'accueil, avec « Refuser » et « Rejoindre » :
  elle reste tant qu'on n'a pas répondu. Le message de 8 secondes « à voir dans Moi » est retiré. Pour
  l'administrateur, une demande de bibliothèque en attente a la même carte (« Refuser » · « Créer »). Jamais pendant
  une session.
- « Gérer la bibliothèque » : la fenêtre porte le nom de son bouton ; le nom s'enregistre en quittant le champ
  (« Annuler · Enregistrer » sont partis) ; les invités en attente sont listés à part des membres ; la phrase sous
  « L'IA peut lire cette bibliothèque » décrit la position de l'interrupteur.
- Moi › Bibliothèques : pour un lecteur ou un éditeur, « Quitter « nom »… » est une rangée, au lieu d'un chevron.
- Administration › Règles : six rangées qui disent la règle en vigueur ; chacune ouvre sa page. Aucune règle ne change.
  Le chemin du fichier de la veille app fermée n'est plus affiché.
- Catalogue : le compte d'une bibliothèque dit « brouillon », « à relire », « à revérifier », comme ses rangées.
- En-tête d'une aide ou d'un protocole partagé : « modifiée par audit-admin » au lieu de l'adresse entière.
- Suivi : le type de tâche « À compléter » s'appelle « À enrichir » (les tâches existantes sont gardées).
- Rien à rejouer sur le serveur.

## Carte par sujet

- **Accueil, colonne gauche, sélection, filtres, collections** : A1015 (une invitation ou une demande de bibliothèque
  est une carte en tête d'accueil : `attenteHtml`, `attenteListe`, `attenteVideHtml`, `myAdmReqs`, `attReqsNorm`,
  `[data-attinv]`, `[data-attreq]`, `.att-card` ; jamais pendant une session — amende A908, A686, A685), A1022 (le
  compte d'une bibliothèque du catalogue avec les mots de ses rangées : `ctgRelTxt` — amende A933).
- **Bibliothèques, comptes, Moi, Administration** : A1015 (`attReqAnswer`, `decide_library_request` depuis l'accueil),
  A1016 (Administration › Règles en six rangées et six pages : `ADM_RG`, `_adm.rg`, `admRg`, `admRgCur`, `admRgPage`,
  `admRgEtat`, `openAdmin(sec, rg)`, `[data-admrg]`, `.adm-split.rg` ; le chemin de `veille-cron.sql` hors de l'écran —
  amende A494, A947), A1017 (un seul nom, « Gérer la bibliothèque »), A1018 (le nom s'enregistre sur place :
  `libNameSave` ; `#libSave`, `#libCancel` purgés), A1019 (« Membres · n » puis « Invités · n · en attente de leur
  réponse » ; « Inviter » ; `.btn-add` purgé), A1020 (Moi : « Quitter « nom »… » en rangée — amende A721), A1021 (la
  phrase de l'interrupteur de l'IA suit sa position — amende A899), A1024 (type de tâche `completer` affiché
  « À enrichir »).
- **Écran d'entrée d'une aide** / **Consultation, références** : A1023 (« modifiée par ‹avant l'arobase› », `.rm-by`,
  `attAvant` ; le « · » en `::after` du précédent, A621).
- **Chrono, fenêtres, retour système** : A1016 (la page d'une règle est un niveau du retour : `admDepth`, `admBack`).
- **Outillage, garde-fous, audits** : section « MOI · A1015-A1024 » d'`audit-doctrine` (compte simulé par routes) ;
  `audit-a11y` : « administration · règles (liste, A1016) ».
