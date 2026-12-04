# Lot v6.5.3 — retours de l'auteur (A1038-A1040)

> Fichier normatif. Les numéros A sont des adresses : ne jamais renuméroter.

## A1038 — Un cas de la semaine n'est écrit qu'une fois : revu, repris, jamais redemandé (amende A895)

**Constat.** L'auteur : « Bug réviser « Cette semaine » : même quand j'ai fini de réviser il me le propose toujours
et pire quand je clique dessus il contacte de nouveau l'IA pour réviser donc consomme des tokens, c'est normal ? »

**Cause.** Deux défauts, tous deux dans la doctrine même d'A895 :
- « ✓ fait cette semaine » ne s'inscrivait qu'au JUGEMENT (« Alors, vous l'aviez ? » → `apprNote`). Qui lisait la
  correction (« Votre texte », la relecture de l'IA) puis touchait « Arrêter », ou ouvrait l'aide, laissait le cas
  « à faire » : la rangée continuait de le proposer. Et la rangée faite gardait la même forme qu'une rangée à faire.
- A895 disait « il reste rejouable : un nouveau cas est alors écrit ». Toucher la rangée appelait donc toujours
  `iaAsk('cas', …)` — fait ou non, commencé ou non : chaque toucher était une demande, donc des tokens. Le texte rendu
  par l'IA n'était gardé nulle part.

**Décision.**
- **Le texte du cas est gardé avec la semaine, par lieu** (`appr.sem.c[lieu] = {id, s, q, ch}` : l'élément, la
  situation, la question, le chapitre s'il y en a un). Il est écrit à la réception de la réponse de l'IA, pour un cas
  de la semaine seulement (le choix libre « Un autre cas clinique » ne change pas). Une semaine nouvelle l'efface,
  comme `appr.sem.f` (`apprSemCur`).
- **Toucher la rangée rejoue ce texte, sans aucune demande** (`apprCas` : `apprSemGarde`, pure) si le cas gardé est
  de cette semaine, de ce lieu ET de cet élément — sinon (élément écarté, liste changée) une demande, comme avant. Le
  chapitre gardé est retrouvé par son titre ; disparu du protocole, le cas est redemandé. Un rejeu ne compte pas comme
  un cas joué (`appr.cas`, `appr.ch` ne bougent pas).
- **La rangée dit ce qu'elle fera** : « ✓ fait cette semaine · revoir le cas » ; « commencé · reprendre le cas » ;
  sinon, inchangé, « cas fictif, écrit par votre IA quand vous le touchez ».
- **Le cas est fait dès que la correction est montrée** (`apprSemFait`, à « Voir le texte » et à « Faire relire par
  l'IA ») — le jugement l'inscrit encore, sans double compte.
- **Seul « Changer de chapitre »**, geste explicite qui demande un autre cas, écrit un nouveau texte (et remplace le
  gardé). Rejouer un cas différent de la même semaine passe par « Un autre cas clinique ».
- **Ce qui est gardé passe par `sanitizeAppr`** : les trois lieux seulement, identifiant sûr (`safeMetaId`,
  `badKey`), situation et question non vides, bornées (1 800 et 240 caractères, les bornes d'`iaCas`), sans caractère
  de contrôle ; trois cas au plus, sur l'appareil (`ac-appr`, déjà dans `WIPE_SPACE_KEYS`), jamais envoyés. L'affichage
  passe par `esc()` comme avant. Rien ne change en session (`apprLive` coupe tout, A856) ni sur le réseau.

**Statut réglementaire (§ 2).** Inchangé : le texte rejoué est celui qui a été contrôlé à sa réception (`iaCas`, aucune
dose) ; rien de nouveau n'est écrit ni déduit.

**Témoins.** `tests.html` : `sanitizeAppr (A1038)` (lieux, identifiant, bornes, caractères de contrôle ; semaine hors
format sans cas) et `apprSemGarde (A1038)` (même semaine, lieu et élément seulement) ; le témoin d'A895 sur l'état vide
porte désormais `c`. `audit-doctrine`, section A855, contrôle « A1038 » : le cas fait se revoit sans ouvrir la fenêtre
de l'IA, avec le même texte ; un cas commencé puis arrêté dit « reprendre le cas » et se rejoue sans demande ; « Voir le
texte » puis « Arrêter » le dit fait ; le texte est dans `ac-appr`. Éprouvés : rejeu et `apprSemFait` neutralisés, les
deux témoins passent au rouge.

**Formes écartées.** Retirer la rangée faite (on veut pouvoir revoir son cas). Redemander un cas neuf au toucher d'une
rangée faite, même avec confirmation (la dépense doit rester un geste qui le dit : « Un autre cas clinique » existe pour
cela). Garder le texte sur le serveur (A895 : le texte est écrit pour chacun, il reste sur l'appareil).
