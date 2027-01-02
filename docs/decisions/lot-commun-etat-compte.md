# Lot commun (web et natif) : ce que l'IA a écrit et la révision suivent le compte (A2220 à A2223)

02/01/2027. Demande de l'auteur : « Oui », à la question « Veux-tu que tout le reste se synchronise aussi ? […] Ces contenus
seraient alors enregistrés sur ton serveur, et il faudrait compléter le registre RGPD ». Ce lot écrit le format, le serveur et le
registre ; chaque application fait ensuite sa partie. **Rien n'est appliqué au serveur de production sans l'accord de l'auteur.**

Le détail fait foi dans [`docs/formats/etat-compte.md`](../formats/etat-compte.md), ses exemples et sa référence exécutable.

### A2220 — Les lectures complètes et la révision rejoignent l'état du compte
Deux clés de plus dans `user_state` : `lec` et `appr`. Entrée par entrée, la plus récente gagne ; à égalité, celle du compte, ce qui
empêche deux appareils de se renvoyer leurs versions. Une lecture **demandée** à l'IA branchée se garde désormais aussi : la rouvrir
la repayait.

**Amende A850 (garde-fou 6), A853 et A875** pour « résultats sur l'appareil seulement ». Ce qui ne bouge pas : une revue, jamais une note ;
aucun score d'équipe ; personne d'autre que le compte ne les lit.

### A2221 — « À traiter » suit le compte : la table `ia_textes`
Une ligne par texte plutôt qu'un document : un texte fait jusqu'à un million de caractères, et deux appareils en écrivent souvent deux
différents. Repris ou jeté, il devient `fin`, sans contenu, et rien ne le défait : un texte déjà intégré ne revient pas d'un appareil
resté hors ligne. Le serveur tient la règle lui-même (une écriture pas plus récente est ignorée). L'appareil qui écrit garde la
main ; les autres voient qu'un texte s'écrit ailleurs, sans pouvoir le payer une seconde fois.
**Précisé le 02/01/2027** (défaut trouvé dans l'app native, A2162) : un arrêt que personne n'a demandé avance `m` de 1 seulement, jamais
jusqu'à l'heure ; sinon, un appareil rouvert plus tard remplaçait par sa panne un texte payé et fini ailleurs.

### A2222 — La réservation : la même demande ne se paie pas deux fois
Une clé facultative (`p_cle`) prise avant le compte du jour et avant tout fournisseur. Refus `deja`, jamais compté. Dix minutes, rendue
tout de suite en cas d'échec. Une lecture d'office regarde aussi la marque `ia` de la veille du compte. La tâche de veille du serveur suit
la même règle. Un serveur ou une application d'avant s'en passent, sans rien perdre.

### A2223 — Supprimer un compte qui avait annoté un document de bibliothèque
Trouvé en essayant le lot sur une base jetable : la garde des annotations remettait l'auteur que la base venait de détacher, et la
suppression du compte **échouait en entier** (v6.58 à ce jour). Corrigé dans `supabase/schema.sql`, avec son témoin. L'annotation
reste à la bibliothèque, comme le registre le dit.

### Formes écartées
- **Tout dans un seul document `user_state`** : un texte « À traiter » ne tient pas dans les 400 000 caractères, et réécrire tous les
  textes pour une réponse tapée coûterait à chaque fois.
- **Le serveur garde la réponse de l'IA** pour la rendre au second appareil : contraire au registre (§ 3.7).
- **Empêcher toute relecture d'une parution** : « Relire quand même » reste un geste permis, sans réservation.
- **Synchroniser la séance interrompue** : elle porte les réponses tapées et vaut pour l'appareil où l'on révisait.

### Essais
Base jetable PostgreSQL 16 : schéma de la v6.89 puis celui-ci, deux fois de suite, puis `supabase/rls-tests.sql` en entier (§ 34 et 35
nouveaux). Huit demandes simultanées : une prise, sept refusées, un seul envoi compté. Cinq défenses ôtées une à une : quatre rougissent ;
la cinquième (`ia_textes_link_dead`) double une autre garde, comme pour l'atelier. `npm run test:fn`, fonction `ia` et tâche de veille. Non
essayé : un vrai projet Supabase, Deno.

### À faire, dans l'ordre
1. L'accord de l'auteur, puis `supabase/schema.sql` à rejouer, puis la fonction `ia` à redéployer.
2. Chaque application : la fusion contre les exemples, la remise à zéro du curseur une fois, la clé de réservation, les écrans. L'ordre
   entre le serveur et les applications est libre : chacun supporte l'autre en retard.

Le serveur de l'auteur a été mis à jour par lui le 02/01/2027 (schéma rejoué, fonction `ia` redéployée ; une lecture par l'IA répond).
Au registre, le numéro 3.15 est réservé à l'app native et à l'Apple Watch, sur la branche de l'app native.
