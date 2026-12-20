# Lot v6.56 — « Apprendre » sans sélecteur : la façon de réviser se choisit sur la révision

## A1484 — Plus de segmenté « Les questions » sur la page ; la façon se choisit sur ce qu'elle change (amende A951, A866, A878)

**Constat (demande de l'auteur, 20/12/2026, capture iPhone : « pourquoi le sélecteur tirées du texte / ouvertes est
en dessous de cette semaine alors qu'en fonction il utilise aussi l'IA » ; puis « est-ce qu'il y a vraiment besoin d'un
sélecteur de ce style »).** Audit planches à l'appui (`audit-selecteur-questions/` dans les fichiers du projet) :
1. Le segmenté était un **mode de toute la page**, posé au milieu : il changeait la révision AU-DESSUS de lui (en
   « Ouvertes », IA branchée, l'IA écrit aussi les questions, A878) et faisait paraître ou disparaître tout ce qui est
   DESSOUS (cas de la semaine, « Un autre cas clinique », A878 § 2).
2. Son libellé disait moins que le geste : « relues par votre IA » taisait que l'IA écrit les questions, et que le
   geste fait paraître trois cas et une rangée.
3. C'était une **seconde porte de l'IA** : Moi › Veille et IA tient déjà un interrupteur par tâche (« Relire ma
   réponse », « Écrire les questions », « Écrire un cas clinique ») ; le segmenté y ajoutait un verrou figé
   d'une séance à l'autre (`appr.mode`).
4. ~90 px (intertitre et segmenté à deux lignes de 52 px) au milieu de l'écran pour un choix rare.

Les deux raisons d'A951 restent justes — la révision d'abord, et rien qui bouge sous le doigt — mais aucune n'exigeait
cette place ni ce contrôle.

**Décision (option C de l'audit, choisie par l'auteur : « Ok pour C »).**
- **Plus de segmenté sur la page.** « Cette semaine » devient « Cette semaine · ‹titre› » et porte **deux rangées
  fixes**, l'IA d'abord : « Questions de votre IA · réponse libre, relue par votre IA » (IA branchée et tâche
  `quiz` permise ; sinon « Questions ouvertes · n questions, réponse relue par votre IA ») puis « Exercices du texte ·
  n exercices, corrigés à la lettre ». Chaque rangée lance la révision dans sa façon et la **retient** (`appr.mode`,
  `data-apm`). Les rangées ne bougent jamais (mesuré à ±1 px quand la façon retenue change).
- Une seule rangée, « Révision · ‹titre› · n exercices », comme avant, quand la relecture par l'IA est coupée, que
  l'élément est d'une bibliothèque fermée à l'IA (A899), ou qu'il n'a ni question ouverte ni IA qui en écrive.
- **« Réviser quel élément ? »** porte la façon en tête de feuille, comme « Où » dans la feuille d'un cas (A952) :
  « Les questions » · « Sans IA · Avec votre IA » (`data-apqm`, `.ap-lseg`), retenue ; basculer réécrit sur place le
  compte de chaque rangée (`apprPickSub`) et la feuille reste ouverte. Absent sans relecture par l'IA.
- **Les cas cliniques ne dépendent plus d'un mode** (amende A878 § 2) : `apprCasOn` ne lit que leur interrupteur
  « Écrire un cas clinique ». La garantie « rien ne passe par une IA » est celle des interrupteurs de Veille et IA, et
  chaque rangée qui passe par l'IA le dit dans ses mots. La note au pied ajoute « Votre IA se règle dans Moi › Veille
  et IA. » dès qu'une tâche d'IA d'« Apprendre » est permise.
- Le focus d'ouverture va à la première rangée de « Cette semaine » (A951 tient).
- **Purgés** : `[data-apmode]`, `.ap-mode`, `.ap-mseg`, la seconde ligne des segmentés (`.seg-sub`, la règle sans
  portée `.seg-l` ; `#cbTimers .seg-l` est une autre classe et reste) et sa place dans `apSegHtml` (la troisième
  case d'une option est désormais vide).
- La ligne « Où » de la tâche `quiz` dans Veille et IA dit « « Questions de votre IA » » ; le registre (§ « Les
  questions », § 3.6) suit.

**Données.** `appr.mode` garde ses deux valeurs et sa clé : il devient « la façon retenue » au lieu d'un mode de
page. Rien à convertir, rien à faire sur le serveur.

**Formes écartées.** A — le segmenté en tête de page, renommé « Sans IA · Avec votre IA » (deux segmentés empilés ;
déjà écarté par A951). B — une rangée-interrupteur « Réviser avec votre IA » en pied (elle descend quand les cas
paraissent, et reste un second verrou figé).

**Vérifié.** `audit-doctrine` : la section A951-A953 réécrite (A1484 : pas de segmenté, deux rangées fixes dans
l'ordre, cas présents en façon « sans IA », feuille « Sans IA · Avec votre IA » qui réécrit ses comptes et reste
ouverte, focus) ; A878, A866, A891 mis au niveau (les cas ne disparaissent plus avec la façon).

## A1485 — L'étiquette « IA » sur ce qui passe par votre IA

**Constat (retour de l'auteur, 20/12/2026).** La planche C de l'audit portait une étiquette « IA » au bout du nom de
chaque rangée qui passe par l'IA ; la v6.56.0 l'avait laissée de côté, les mots seuls (« de votre IA ») devant
suffire. Ils ne suffisent pas d'un coup d'œil : l'étiquette se repère avant de se lire, et c'est elle qui tient la
garantie promise par A1484 (« chaque rangée qui passe par l'IA le dit »).

**Décision.** `apprIaTag` (`.ap-ia`, « IA ») au bout du nom de la rangée « Questions de votre IA » / « Questions
ouvertes », de chaque cas de la semaine et de « Un (autre) cas clinique » ; jamais sur « Exercices du texte » ni sur la
rangée unique « Révision · … ». **Grise** (`--amb-2`, `--ink-2`), pas bleue comme sur la planche : c'est une
provenance, pas une action (règle 8). Le lecteur d'écran entend « passe par votre IA ».

**IA non branchée.** Rien de neuf : sans IA permise (Veille et IA éteinte, ou « Relire ma réponse » et « Cas clinique »
coupés), la page n'a ni la seconde rangée, ni les cas, ni l'étiquette — l'écran « Révision · titre » d'avant. Avec
l'IA par copier-coller (rien de branché), « Questions ouvertes » et les cas restent, étiquetés, l'IA y passant par le
presse-papiers.

**Vérifié.** `audit-doctrine`, section A951-A953-A1484 : l'étiquette sur la rangée « ia » et sur chaque cas, absente
de « Exercices du texte ».
