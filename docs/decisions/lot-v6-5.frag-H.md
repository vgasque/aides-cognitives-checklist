# Lot v6.5 — fragment H : ce qui sort de l'appareil au premier lancement, et six petits écrans

Planches 1 et 12 de l'audit d'interface de la v6.4.0 (variante A). Plage A1025-A1032.

## A1025 — La veille est éteinte tant qu'on ne l'a pas activée

**Amende A852** (« la veille est un calcul, rien à tenir ») **et A877** (« la veille part du titre quand aucune
source ne cite d'article ») : le calcul et la recherche par le titre restent, mais **rien ne part avant un geste**.

**Constat (mesuré, planche 1).** Installation neuve, sans compte, « Découvrir avec 2 exemples », puis rien : à 7,9 s
l'app appelait `has-sante.fr` et `eutils.ncbi.nlm.nih.gov`, à 8,2 s `api.crossref.org`, et la requête PubMed portait
les mots du titre des aides. La bienvenue écrit pourtant « Sans compte, rien ne quitte cet appareil ». C'était la seule
contradiction de l'app entre ce qu'elle écrit et ce qu'elle fait.

**Décision.**
- Le modèle de la veille (`ac-veille`, `sanitizeVeille`) porte un champ **`on`** (booléen). `veilleOn()` continue de
  dire que la veille EXISTE sur cet appareil (jamais sur un appareil temporaire, A647) ; **`veilleActive()`** dit
  qu'elle a été ACTIVÉE. Tout ce qui envoie une requête ou compte des parutions passe par `veilleActive()` :
  `veilleRun`, `veilleFlux`, `veilleN`, la porte `veilleDoorHtml`.
- **Un seul geste l'active** : « Activer la veille » (`[data-vlact]` → `veilleActiver()`), sur la page qui écrit ce
  qui partira. La première recherche part alors aussitôt.
- **La veille app fermée (A897) et la lecture d'office (A893) suivent** : `vjobTier` vaut 0 et `iaAutoOn` est faux tant
  que la veille n'est pas activée — l'app n'écrit aucune demande préparée, le serveur ne cherche rien.
- **Les installations existantes ne sont pas coupées en silence.** `on` absent = un état d'AVANT ce champ :
  `veilleAvantOn(x)` (pure, testée) le lit « active » si la veille y a déjà servi — une recherche faite (`at`), un
  réglage daté (`cu`), une recherche gardée (`ca`), une parution reçue, lue ou écartée (`pub`, `st`), un élément réglé
  (`els`), une liste reçue (`fx.at`), une pause, la portée « tout PubMed », une revue ajoutée. Rien de cela : éteinte.
  Écrit par cette version, `on` fait foi dans les deux sens (`on:false` avec un historique reste éteint).
- **Avec un compte, l'activation suit le compte** (A875) : `on` entre dans les réglages (`veilleCfg`, donc `cu`) et
  dans ce qui voyage (`etatOut`). Dans `etatMerge`, « activée » est un OU : activée sur un appareil, la veille l'est sur
  les autres ; l'état d'un compte écrit par un appareil d'avant (sans `on`) vaut « active » par la même lecture
  (`veilleAvantOn` sur le document reçu) ; et **la synchro n'éteint jamais** — un appareil actif que le serveur dit
  éteint garde son état et renvoie le sien. Un appareil d'avant qui relit ce document ignore `on` et continue : il
  tournait déjà. Un appareil mis à jour dont la veille était active l'écrit et l'apprend au compte à sa
  première synchro (`_veilleAvant`, dans `Sync._syncEtat`) — même s'il n'avait jamais touché un réglage.
- **On l'arrête par la pause** (« En pause », qui voyage) : aucun second interrupteur « éteindre » n'est ajouté.
- Le schéma du serveur ne change pas (`user_state.data` est un document) : rien à rejouer.

**Formes écartées (planche 1).**
- **Variante B** — garder l'envoi d'office et corriger la phrase de la bienvenue (« Sans compte, vos aides restent sur
  cet appareil. La veille envoie les mots de leurs titres à PubMed ; elle se coupe dans Moi. ») : zéro code, mais la
  bienvenue passe de 81 à une centaine de mots et l'envoi précède toujours le choix.
- **Variante C** — attendre la première aide validée par l'utilisateur (les exemples et les « à relire » non suivis) :
  aucun écran en plus, mais l'envoi part toujours sans geste.
- Un interrupteur « Éteindre » distinct de la pause : deux commandes pour le même effet.

## A1026 — Éteinte, la page « Veille » est une carte ; les autres surfaces le disent

**Amende A857-A858, A948** (la page Veille : bande d'état, onglets d'état, filtre par élément, encadrés vides, « n
élément à régler », paragraphe du bas) pour le seul état « pas activée ».

- `veilleViewHtml` rend **une carte** (`veilleOffHtml`, `.vl-off`) : « Suivre ce qui paraît sur vos aides », la phrase
  de ce qui part (« L'app interroge PubMed avec les mots du titre de chaque aide, et lit les listes de la HAS et de la
  revue de la SFMU. Le contenu de vos aides ne part pas. »), le bouton « Activer la veille », et « Rien n'est envoyé
  tant que vous n'activez pas. ». Ni les quatre onglets d'état, ni les deux encadrés vides (« Rien à lire », « Pas
  encore reçues »), ni le lien « 1 élément à régler », ni le paragraphe du bas. Une fois activée, la page est celle
  d'avant, sans changement.
- **Veille et IA** : la carte de la veille devient une rangée « Veille des parutions · éteinte · rien n'est envoyé ·
  Activer… » qui mène à la page (elle n'active pas elle-même : le geste se fait là où ce qui part est écrit) ; la page
  « Réglages de veille », « Lire d'office » et « App fermée » n'existent pas dans cet état.
- **Moi** : « veille éteinte » à la place de « recherche active » ; **Données et dépannage** : « Veille des
  parutions : éteinte ».
- **Identité des éditeurs** (A881) : « Veille éteinte · Activer… » à la place du réglage par élément — rien à régler
  tant qu'elle n'est pas activée, et aucun réglage ne peut donc dater le bloc avant l'activation.
- La bienvenue n'est pas réécrite : « Sans compte, rien ne quitte cet appareil » redevient vraie.
- Le guide (`GUIDE_ETAPES`, `GUIDE_GESTES`, `GLOSSAIRE`) ne cite pas la veille : rien à y faire suivre.
- **Registre RGPD** (`docs/deploiement-et-conformite.md`) : § 3.4 ouvre sur « Éteinte tant qu'elle n'est pas
  activée » (ce que dit la carte, la règle des installations d'avant, l'arrêt par la pause) ; § 3.8 ajoute « le fait
  qu'elle est activée » à ce qui suit le compte ; § 3.10 dit « jamais tant que la veille n'est pas activée ».

## A1027 — « Partager cette session » se dessine tout de suite ; seul le code attend

**Constat (planche 12).** En direct, la feuille s'ouvrait avec son titre et rien d'autre, puis se remplissait : elle
attendait la fin du rassemblement réseau (`slGatherDone`, bornée à 5 s) avant de peindre quoi que ce soit.

**Décision.** `slOffer` peint la feuille « offer » AVANT d'attendre (`SL.payload` vide) : les trois étapes et le
cadre du code (`.sl-wait`, à la boîte exacte du code — rien ne bouge quand il arrive, « le code arrive ici… ») sont là
dès l'ouverture ; « Scanner la réponse » est désactivé jusqu'au code. Si le partage est arrêté pendant l'attente,
l'offre en vol est jetée (`SL!==S`) au lieu d'écrire sur un partage qui n'existe plus.

**Règle 15 : rien d'autre ne change.** Ni ce qui voyage, ni la négociation, ni la borne de 5 s, ni les mots des
étapes (ceux de la feuille — « Faites scanner ce code », « Scannez la réponse », « C'est tout » —, pas ceux du dessin).
Quand « par l'écran » est déjà choisi (`slSb.optic`), rien n'est pré-dessiné : la feuille d'arrivée n'est pas celle-là.

## A1028 — Un minuteur garde l'heure de son premier lancement (`firstAt`)

**Constat.** Le « Cycle RCP » lancé pendant une session de 4 s s'écrivait « 00:00 · 0 cycle(s) » au compte-rendu : la
ligne ne disait pas qu'il avait tourné. Le modèle ne datait que l'arrêt (`stoppedAt`).

**Décision.** Champ AJOUTÉ (règle 12 : libre) : `Runtime.timers[id].firstAt`, posé une fois au premier lancement
(`toggleTimer`, `tmRestart` — donc l'étape liée —, minuteur ajouté en session, lancement reçu d'un participant), gardé
par la remise à zéro, écrit dans l'instantané de session (`snapshotSession`) seulement quand il existe, relu par
`buildRuntime` (`tmFirstFrom`) et gardé par `sanitizeSession`. Le compte-rendu écrit « · lancé à HH:MM:SS » après la
valeur du minuteur. **Une session d'avant ce champ n'a pas l'heure : rien n'est tracé** (A700 : ce que le modèle ne
date pas n'est pas tracé — jamais d'heure déduite). Le format du partage ne change pas (règle 15) : l'heure est posée
localement, elle n'est pas un champ transmis. Avec l'historique de sessions synchronisé, l'heure monte avec la session,
comme les heures notées et `stoppedAt`.

## A1029 — Compte-rendu : pas de section vide, un seul bouton « Enregistrer… »

**Amende la tête de `#reportModal`** (v5.2.0, « SORTIE PDF UNIFIÉE » : deux boutons, « Fichier .html » et
« Enregistrer en PDF »).

- « Chronologie des actions » n'est écrite que s'il y a une heure notée (plus de tableau à quatre en-têtes pour
  « Aucune heure notée. ») — dans l'aperçu comme dans le document enregistré.
- « Étapes réalisées » porte son compte (« · 1 »). Sans étape cochée, la ligne « Aucune étape cochée. » RESTE : c'est
  une information de débriefing, pas un tableau vide.
- Les deux boutons deviennent **un**, « Enregistrer… » (`#reportSave`), qui propose « En PDF » ou « Fichier .html »
  par `openPickMenu` (feuille au téléphone, déroulant au bureau). Les deux sorties sont inchangées (`printReportDoc`,
  `downloadReportDoc`) ; `#reportPrint` et `#reportDownload` sont purgés.

## A1030 — La note de « Créer » sur l'état des fichiers importés descend dans l'atelier d'import

La note finale de deux lignes du dialogue « Créer » (« Un import garde l'état de son fichier ; rédigé avec l'IA, un
fichier sans état entre en ○ Brouillon. ») quitte l'écran des quatre portes et s'écrit en tête de l'atelier d'import
(`#impEtat`, sous la phrase d'introduction), là où elle s'applique. Les quatre portes restent, sous leurs noms.
Ajout localisé : le lot F refond l'atelier et peut déplacer ou reformuler cette ligne.

## A1031 — Bienvenue : « Partir de zéro » reste, le ✕ part

**Amende A908** (« Partir de zéro » ferme, comme ✕). Les deux faisaient la même chose : le **bouton** reste, il dit ce
qu'il fait. Le ✕ servait aussi de crochet à Échap, au retour système et au tirer-vers-le-bas (tous cliquaient
`.ai-x`) : `modalX(m)` rend désormais le ✕ d'une fenêtre ou, à défaut, le bouton qu'elle désigne par `data-aix` — la
bienvenue se ferme donc toujours au clavier, au retour et au geste. Rouverte depuis Moi › « Revoir l'accueil » avec des
éléments déjà là, le bouton s'écrit « Fermer » (« Partir de zéro » n'y aurait pas de sens).

**Forme écartée** : garder le ✕ et retirer « Partir de zéro » — une croix sans mot sur le premier écran, alors que les
trois autres sorties sont des boutons nommés.

## A1032 — Le témoin « rien ne sort d'une installation neuve », et l'amorçage des harnais

- Témoin neuf (`audit-doctrine`, section A1025) : installation neuve, bienvenue, « Découvrir avec 2 exemples », 15 s
  d'attente — **zéro requête hors de l'origine** ; la page « Veille » est la carte ; « Activer la veille » fait partir
  la première recherche, écrit `on` et le garde au rechargement ; un état d'avant où la veille a servi reste actif.
- `amorce()` (`scripts/harness.mjs`) ACTIVE la veille, comme elle relève déjà le seuil du lanceur (A911) : les
  témoins écrits contre la veille la mesurent une fois activée, et gardent leur objet. L'état par défaut a son témoin
  propre, hors `amorce()`.

## Notes de version

- **La veille est éteinte à l'installation.** Aucune requête ne part vers PubMed, la HAS ou Crossref avant que vous
  ayez touché « Activer la veille », sur la page « Veille », qui écrit d'abord ce qui partira. « Sans compte, rien ne
  quitte cet appareil » est de nouveau vrai sans réserve. Là où la veille avait déjà servi, elle reste active ; avec un
  compte, l'activation suit vos appareils. La veille app fermée et la lecture d'office ne font rien sans activation.
- Tant qu'elle n'est pas activée, la page « Veille » est une seule carte ; « Veille et IA », « Moi » et l'identité des
  éditeurs écrivent « éteinte ».
- **Partager cette session** (en direct) : la feuille dessine tout de suite ses trois étapes et le cadre du code ;
  seul le code attend.
- **Compte-rendu** : plus de « Chronologie des actions » vide ; un minuteur écrit l'heure de son lancement (pour les
  sessions faites depuis cette version) ; un seul bouton, « Enregistrer… », qui propose le PDF ou le fichier.
- **Créer** : la note sur l'état des fichiers importés est dans l'atelier d'import.
- **Bienvenue** : plus de ✕ en double de « Partir de zéro ».
- Registre RGPD mis à jour (`docs/deploiement-et-conformite.md` § 3.4, 3.8, 3.10). Rien à rejouer sur le serveur.

## Carte par sujet

- **Bibliothèques, comptes, Moi, Administration** : A1025 (veille éteinte tant qu'elle n'est pas activée : `veille.on`,
  `veilleAvantOn`, `veilleActive`, `veilleActiver`, `[data-vlact]` ; `vjobTier` et `iaAutoOn` suivent — amende A852,
  A877), A1026 (éteinte, la page « Veille » est une carte : `veilleOffHtml`, `.vl-off` ; « Veille et IA » :
  `[data-vioff]` ; « veille éteinte » dans Moi ; `veilleEdHtml` dit « Veille éteinte · Activer… » — amende A857-A858,
  A948, A881)
- **Données, stockage, synchro, sécurité** : A1025 (`on` dans `veilleCfg` et `etatOut` ; `etatMerge` : « activée » est
  un OU, la synchro n'éteint jamais ; registre § 3.4, 3.8, 3.10), A1028 (`timers[id].firstAt`, `tmFirstFrom`,
  `snapshotSession`, `sanitizeSession`)
- **Partage de session** : A1027 (la feuille « offer » peinte avant `slGatherDone` : `.sl-wait`, `SL.payload` vide,
  offre en vol jetée si le partage s'arrête)
- **Mode crise : session, quai, capsule, volet** / **Minuteurs et compteurs liés** : A1028 (l'heure du premier
  lancement d'un minuteur)
- **Consultation, références, PDF** (compte-rendu) : A1029 (pas de « Chronologie des actions » vide, « · lancé à »,
  un bouton `#reportSave` « Enregistrer… » — amende « SORTIE PDF UNIFIÉE »)
- **Import, export, entrées de fichier** : A1030 (`#impEtat` : la note de « Créer » dans l'atelier)
- **Chrome, fenêtres, clavier, zoom, iOS, retour système** : A1031 (bienvenue sans ✕ ; `modalX`, `data-aix` : Échap, le
  retour système et le tirer-vers-le-bas passent par le bouton désigné — amende A908)
- **Outillage, garde-fous, audits** : A1032 (témoin « installation neuve, 15 s, zéro requête hors de l'origine » ;
  `amorce()` active la veille, l'état par défaut a son témoin hors `amorce()`)
