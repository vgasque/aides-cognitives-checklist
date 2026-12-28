# Lot v6.69 — « Reprendre » suit le compte

**Origine.** Le dernier point annoncé par le lot v6.66 (« la reprise d'un appareil à l'autre »), lancé par l'auteur le 28/12/2026
(« Super poursuis »).

## A1553 — Une lecture laissée au téléphone se reprend à l'ordinateur
**Ce qu'on avait.** Les lectures à reprendre (A1539) ne vivaient que sur l'appareil où l'on avait lu.

- **Ce qui voyage** : les quatre lectures au plus, un document par compte dans `user_state` (clé `repr`, à côté de `veille` et `ia`,
  A875) — l'élément, l'endroit, le titre de la section, l'heure, l'empreinte du texte. Aucun extrait. Le compte seul le lit.
- **Ce qui a été retiré voyage aussi** (`ac-repr-x`) : sans cela, une lecture finie ou retirée d'un côté serait revenue de l'autre.
  Chaque élément pour lui-même, le geste le plus récent gagne (`reprMerge`, pure ; le même accord dans les deux sens).
- **L'app quittée, la place part tout de suite**, sans attendre la synchro suivante : c'est là qu'on change d'appareil.
- **Restent sur l'appareil** : les brouillons sans titre et les textes commencés (A1544-A1545), la séance d'« Apprendre » (A1552 : elle
  porte des réponses et des résultats, qui ne voyagent pas, A850).
- **Rien sans compte, en session ni depuis un appareil temporaire**, comme le reste de l'état personnel.
- **Le schéma est à rejouer** (`supabase/schema.sql`) : la table n'acceptait que deux clés. Tant qu'il ne l'est pas, le serveur refuse
  celle-ci ; elle part donc à part, pour ne pas retenir la veille ni l'IA, et l'app n'insiste pas de la session.
- Un appareil relit tout une fois après la mise à jour : sa version d'avant avait pu passer le curseur sur des reprises qu'elle ne
  savait pas lire.

Amende A1539 (« sur l'appareil seulement ») et étend A875. Registre § 3.8 et § 3.13.

**Limite dite.** Deux appareils dont l'horloge diffère : c'est l'heure de chacun qui départage. Sur iPhone, l'envoi au moment de
quitter l'app dépend du temps que le système lui laisse ; sinon il part à la prochaine ouverture.

**Forme écartée.** Dire sur la carte de quel appareil vient la lecture : il faudrait nommer et retenir les appareils.

**Témoins.** `tests.html` (5 contrôles : `reprMerge`, `reprXSan`) ; `audit-doctrine`, section « A1553 » (8 contrôles, deux
navigateurs et un serveur simulé commun) ; `supabase/rls-tests.sql` 25.1 (non joué ici).

**Numéros.** Écrites sous A1548 et A1549, les décisions des lots v6.68 et v6.69 ont été renumérotées A1552 et A1553 à la fusion : le lot
v6.67.1, publié entre-temps sur `main`, avait pris A1548-A1551.
