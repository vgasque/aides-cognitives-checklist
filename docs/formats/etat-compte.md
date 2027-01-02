# Format commun : ce que l'IA a écrit et la révision suivent le compte (A2220 à A2222)

Le même dans l'application web et dans l'application native, tenu par les mêmes exemples : [`etat-compte.json`](etat-compte.json). La
référence exécutable est [`etat-compte.mjs`](etat-compte.mjs) (`node docs/formats/etat-compte.mjs` la compare aux exemples et éprouve les
règles ; `--maj` les réécrit). Changer une règle, c'est changer ces trois fichiers et les deux applications.

Trois contenus restaient sur l'appareil qui les avait produits. Ils suivent maintenant le compte :

| Contenu | Sur l'appareil | Au serveur |
|---|---|---|
| le texte complet d'une lecture de parution par l'IA | `ac-veille`, champ `lec` | `user_state`, clé `lec` |
| la révision, et les cas cliniques de la semaine | `ac-appr` | `user_state`, clé `appr` |
| ce que l'IA écrit et qui attend (« À traiter ») | `ac-ia-atraiter` | table `ia_textes`, une ligne par texte |

**Ne suit toujours pas** : la séance de révision interrompue (`ac-appr-run`), les PDF et images joints à une demande (ils ne vivent qu'en
mémoire), la clé d'IA.

## Règles communes
- Rien ne part **sans compte**, ni **depuis un appareil temporaire**, ni **pendant une session**. Même passage que `veille`, `ia` et `repr`.
- Ce qui arrive du serveur est une donnée étrangère : il passe par les mêmes contrôles que ce qui vient du stockage local.
- Toutes les heures sont en **millisecondes** depuis 1970, posées par l'appareil. Une heure qui remplace une autre est toujours plus grande
  qu'elle : `max(maintenant, ancienne + 1)`.
- **À égalité parfaite, la version du compte reste.** C'est ce qui empêche deux appareils de se renvoyer leurs versions sans fin.
- Une fusion rend la valeur `v`, `change` (l'appareil doit l'adopter) et `pousse` (le compte n'a pas tout) ; les exemples donnent aussi
  `envoi`, ce qui partirait. Pour `pousse`, on
  compare ce que l'on **enverrait** à ce que le compte a : l'ordre des clés ne compte pas, et ce qui ne tient pas dans l'envoi non plus.
- Un document de `user_state` s'arrête à **370 000** caractères, mesurés comme pour la veille (A1523) : la longueur du JSON, plus une par
  « , » et par « : ». La base refuse à 400 000. Quand une liste est coupée à l'envoi, chaque paire compte pour la longueur de sa clé, plus celle
  de sa valeur, plus 4 ; on part de la longueur du document avec cette liste vide.
- Les nombres maximums s'appliquent **après** la fusion, du plus récent au plus ancien, puis par clé croissante. Jamais « les n premiers » dans
  l'ordre reçu : la base ne garde pas l'ordre des clés, et deux appareils couperaient différemment.
- Les clés se comparent par unités UTF-16 (`<` de JavaScript ; en Swift, comparer `utf16`).
- `lec` et `appr` partent **chacun dans leur propre envoi**, comme `repr` : un serveur pas encore à jour refuse la clé (400) et ne doit pas
  emporter la veille avec elle. Refusé : plus d'essai jusqu'au prochain lancement, la marque « à envoyer » reste.
- **À la première ouverture après la mise à jour**, le curseur de `user_state` est remis à zéro une fois : un appareil d'avant l'a fait
  passer sur des lignes qu'il ne savait pas lire. Ensuite seulement, ce que l'appareil avait déjà est envoyé.

## 1. Les lectures : clé `lec`
`{ "L": { "pm:123": { e, at, t, ref, r, m } } }`, **40 au plus**.

- `e`, `at`, `t`, `ref`, `r` : ceux de `veilleLecOk`, sans changement. Une lecture par parution.
- `m` (nouveau) : `"d"` si l'utilisateur l'a demandée, absent si elle a été faite d'office. Dans `r`, `art: true` et `pdf: true` si elle
  s'appuyait sur l'article joint ou sur son PDF (mêmes noms qu'aujourd'hui). L'article, lui, n'est gardé nulle part.
- La clé est une parution au format de la veille (`pm:…`, `fx:has:…`, `fx:afmu:…`).

**Une lecture demandée à l'IA branchée se garde donc aussi** : avant, seule une lecture d'office l'était, et rouvrir l'autre la repayait.
Elle pose la même marque dans la veille (`st[clé].ia = {e, v, at}`), pour qu'aucun appareil ne la refasse d'office. L'écran dit « Lu par
votre IA » quand `m` vaut `"d"`, « Lu d'office par votre IA » sinon. Une lecture faite par copier-coller n'est pas gardée ici (note de suivi).

**Fusion.** Parution par parution : le plus grand `at` gagne. Puis on garde les 40 plus récentes (`at` décroissant, puis clé croissante).
**Envoi.** Les plus récentes d'abord, en s'arrêtant à la première qui ne tient plus sous le plafond.

## 2. La révision : clé `appr`
Le document est celui de `ac-appr`, daté. L'appareil garde la même forme que celle qu'il envoie.

| Champ | Forme | Fusion |
|---|---|---|
| `cu`, `mode`, `lieu`, `src` | les réglages et leur date, un seul bloc | le plus grand `cu` gagne |
| `res` | `{ "élément\|exercice": { r, at } }`, 4 000 | exercice par exercice, le plus grand `at` |
| `his` | `[ { el, at, n, ok } ]`, 30 | réunion ; une séance est la même si `el` et `at` sont les mêmes |
| `non`, `nou` | `non: { élément: 1 }` (écarté des propositions), `nou: { élément: date }` | voir ci-dessous, 500 |
| `cas` | `[ { v: élément, at } ]`, 6 | les derniers cas joués : réunion, une fois chacun, à sa dernière date |
| `lib` | `[ { v: sujet, at } ]`, 12 | idem, les sujets des cas libres |
| `pm` | `[ { v: numéro PubMed, at } ]`, 20 | idem, les recommandations jouées |
| `ch` | `{ élément: { t, j, u } }`, 300 | élément par élément, le plus grand `u` |
| `hl` | `{ "élément\|lieu": 1 }`, 500 | réunion (une fois dit, cela ne se retire pas) |
| `sem` | `{ w, f, c }` | voir ci-dessous |

- **`non` et `nou`.** `nou` date le dernier geste, dans un sens ou dans l'autre. Un élément daté d'un seul côté : ce côté gagne. Daté des
  deux : le plus récent, absence comprise (« proposer de nouveau »). Daté nulle part : on garde ce qui est écarté d'un côté ou de l'autre.
  C'est la règle d'A1053.
- **Les listes `cas`, `lib`, `pm`** sont triées de la plus ancienne à la plus récente, puis par valeur. Une valeur d'avant ce format, sans
  date (une simple chaîne), prend pour date son rang dans la liste (1, 2, 3…) : l'ordre reste, et toute vraie date passe devant.
- **`sem`, la semaine.** `w` est la semaine ISO (`2027-1`). La semaine la plus récente l'emporte en entier ; une semaine plus d'un cran après
  la semaine en cours n'est pas lue (horloge déréglée). Dans la même semaine :
  - `f[lieu]` (le cas est fait) : réunion ; si les deux diffèrent, celui du compte ;
  - `c[lieu]` (le texte du cas, tel que l'IA l'a écrit) reçoit deux champs : `at`, l'heure où il a été écrit, et `n`, le nombre de fois où
    l'utilisateur a demandé d'en écrire un autre (absent : 0). Le plus grand `n` gagne ; à `n` égal, **le premier écrit** (`at` le plus
    petit, absent : 0), pour qu'un cas commencé ne change pas sous les yeux. « Changer de chapitre » ajoute 1 à `n`.
    Plus généralement, `n` monte de 1 chaque fois qu'un cas **déjà écrit cette semaine pour ce lieu** est remplacé (autre chapitre,
    autre élément) ; il vaut 0 s'il n'y en avait pas. À l'écran, un cas écrit sur un autre appareil se dit « déjà écrit · jouer le
    cas » ; « commencé · reprendre le cas » n'est dit que si la séance est en cours sur cet appareil-ci.

**Envoi.** Tout, sauf `res` qui vient en dernier : les résultats les plus récents d'abord (puis la clé), en s'arrêtant au premier qui ne
tient plus. Les plus anciens restent sur l'appareil.

Ce document appartient à une personne : aucun écran ne le montre à un autre compte, à une bibliothèque ou à un administrateur, et rien ne
s'y additionne entre personnes.

## 3. Ce que l'IA écrit : table `ia_textes`
Une ligne par texte : `user_id`, `id`, `data` (1 000 000 de caractères au plus), `updated_at` (posé par le serveur). Retirer le caractère nul
(U+0000) avant d'envoyer : la base refuserait la ligne entière.

- **Vivant** : `data = { v: 1, m, x }`. `m` est la date du dernier changement, `x` l'entrée telle que `sanitizeAtr` la garde, **sans `dem`**
  (la demande à recopier : elle se refabrique avec `cons`, `k` et `src`, et répéterait les sources) ni rien de local.
- **Fini** : `data = { v: 1, m, fin: 1 }`, sans aucun contenu. Écrit à l'intégration, et à « Retirer » ou « Jeter ». **Définitif** : un
  identifiant ne resert jamais. Le serveur l'efface 60 jours plus tard.

`x.at` reste le début de la demande. Tout changement (état, réponses tapées, consigne, relecture reçue) avance `m`. Les réponses aux questions
partent après une pause de frappe, pas à chaque lettre.

**De combien `m` avance.** Un geste de l'utilisateur, un texte ou une relecture reçus : `m = max(maintenant, m + 1)`. Un **arrêt que
personne n'a demandé** (« interrompu » à la réouverture, échec d'un envoi) : `m = m + 1`, **jamais l'heure**. Sinon, un appareil rouvert
le lendemain daterait sa panne d'aujourd'hui et remplacerait partout un texte payé, repris et fini ailleurs pendant la nuit. Avec
`m + 1`, l'arrêt arrive quand même aux autres si personne n'a repris le texte, et cède devant toute reprise.

**Fusion, ligne par ligne** (exemples `textes`) :
1. le compte dit `fin` : le texte part d'ici ; une écriture en cours ici est arrêtée ;
2. ici, le texte est fini et le compte ne le sait pas : on envoie `fin`, quel que soit `m` ;
3. cet appareil est **en train de l'écrire** : il garde le sien ;
4. sinon le plus grand `m` gagne ; à égalité, celui du compte.

Le serveur tient les mêmes règles : il ignore sans erreur un `m` qui n'est pas plus grand, et tout ce qui suit un `fin`. La
réponse est alors **vide** (avec `Prefer: return=representation`) : l'appareil relit la ligne. Une seule requête suffit donc pour envoyer :
`POST ia_textes?on_conflict=user_id,id` avec `Prefer: resolution=merge-duplicates,return=representation`. Un envoi d'ici ne remplace
jamais un texte plus récent écrit entre-temps.

**« En train d'écrire ».** `etat: "ecrit"` dit qu'un appareil écrit, sans dire lequel. Chaque appareil retient **chez lui** lesquels sont les
siens ; cette marque n'est jamais envoyée. Seul celui-là peut dire « interrompu », à sa réouverture. Une ligne reçue du compte
en `ecrit` garde donc cet état : dans le web, `sanitizeAtr` la changerait aujourd'hui en « interrompu » à la lecture. Ailleurs, la rangée dit que le texte
s'écrit sur un autre appareil et ne propose pas de le demander ; après **15 minutes** sans changement, elle dit que l'écriture s'est arrêtée et
propose « Réessayer ». L'état n'est réécrit que si l'on touche ce bouton. Les PDF et images joints n'étant pas gardés, un autre appareil ne
renvoie que leur texte : il le dit avant.

**L'intégration.** L'aide ou le protocole créé s'enregistre et **part d'abord** ; `fin` ne part que dans un passage où cet envoi a réussi.
Un appareil perdu entre les deux ne fait donc pas disparaître un texte payé.

**Le nombre.** 12 textes vivants par appareil (6 avant). Au-delà, on refuse d'en commencer un autre, avec un mot : on n'efface plus le plus
ancien en silence. Le serveur en garde 40 par compte, finis compris, les finis cédant leur place.

## 4. La réservation : ne pas payer deux fois
Une demande peut porter une clé de réservation (`cle` dans l'appel de la fonction `ia`, `p_cle` dans `ia_take`) :

| Demande | Clé |
|---|---|
| lire une parution, d'office ou demandée | `lire:` et la clé de la parution (`lire:pm:123`) |
| écrire le cas de la semaine | `cas:` la semaine, `:urg`, `:reg` ou `:smur` (`cas:2027-1:smur`) |
| écrire une aide ou un protocole | `ecrire:` et l'identifiant du texte |

Le serveur prend la clé **avant** de compter l'envoi et avant tout fournisseur. Si un autre appareil la tient, il répond **`deja`** (409) :
rien n'est compté, rien n'est payé. Ce n'est **ni une panne ni un plafond** : la lecture d'office passe à la parution suivante ; un cas ou une
lecture demandée dit qu'un autre appareil est en train de le faire, puis relit l'état du compte.

- Une clé tient **10 minutes**. Elle est rendue tout de suite si la demande échoue. Après une réussite, `lire` et `cas` la gardent jusqu'au
  bout, le temps que le résultat arrive au compte ; `ecrire` la rend, parce qu'un texte peut demander un second tour.
- Pour une lecture **d'office**, le serveur regarde aussi si la veille du compte porte déjà la marque `ia` de cette parution : il répond alors
  `deja` avec `fait: true`, même des jours plus tard.
- « Relire quand même » et « Changer de chapitre » sont des gestes voulus : ils partent **sans clé**.
- L'appareil envoie la marque et le texte au compte **dès que la réponse est reçue**, sans attendre le passage suivant.
- Un serveur d'avant ne connaît pas la clé : la demande part sans elle, comme aujourd'hui.

**Ce que cela ne ferme pas.** Une réponse perdue en route (réseau coupé après le travail du fournisseur) est payée et perdue : le serveur ne
garde aucune réponse, c'est écrit au registre. Deux appareils hors ligne n'envoient rien, donc ne paient rien.

## Un appareil ancien
Il ignore les deux clés de `user_state` et la table : il ne perd ni n'écrase rien. Il continue de garder chez lui ses lectures, sa révision et
ses textes, et peut encore refaire d'office une lecture avant d'avoir reçu la marque, mais seulement jusqu'à ce que le serveur la voie.
