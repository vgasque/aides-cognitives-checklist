# Version 6.0.0 — le nom de l'ensemble « veille, IA, apprendre » (A902)

> Fichier normatif. Les numéros A sont des adresses : ne jamais renuméroter.

**⚠ Homonymie.** Ce fichier est celui de la VERSION 6.0.0 (02/12/2026). [`lot-v6-0.md`](lot-v6-0.md) est autre
chose : la cible de la refonte « Natif » (A502-A585), décidée sous ce nom et implémentée des v5.58 à v5.66. Partout
dans la doctrine, « lot v6.0 » désigne cette refonte ; « version 6.0.0 » désigne ce qui suit.

## A902 — La version 6.0.0 nomme un ensemble ; elle ne change pas le code

**Décision de l'auteur** (02/12/2026) : publier sous le numéro 6.0.0 l'ensemble construit des v5.171 à v5.193, et le
porter sur `main`.

**Ce que la version contient.** Rien de plus que la v5.193.0 : mêmes écrans, même modèle, même serveur. Seuls
changent le numéro (`APP_VERSION`, `CACHE`, `package.json`) et les notes de version. La cible de cet ensemble est
A850 ; ses décisions vont de A850 à A901.

**Ce que le changement de majeure ne veut PAS dire.** Aucune rupture du modèle de données : la règle 12 n'est pas
engagée, aucun chemin de reprise n'est à écrire, un export de la v5 se lit tel quel. Aucun champ n'est retiré. Le
numéro majeur marque ici un jalon de fonctionnalités, par décision de l'auteur, et non une incompatibilité — à la
différence de la v5.0.0, qui en était une.

**Pour qui met à jour depuis `main` (v5.170.0).** L'app marche sans rien installer ; les fonctions d'IA branchée,
l'état synchronisé, le « Lu » partagé, la veille app fermée et l'IA de l'établissement demandent le serveur :
1. rejouer `supabase/schema.sql`, puis `supabase/rls-tests.sql` (« TOUS LES TESTS RLS PASSENT ») ;
2. déployer la fonction `ia` (`IA_KEY_SECRET` et `APP_ORIGIN` posés une fois) ;
3. facultatif : `supabase/veille-cron.sql`, à la main, une fois.
Détail : `docs/deploiement-et-conformite.md` § 1.

**Archives du journal.** Les entrées 5.x qui quittent `CHANGELOG.md` continuent d'aller en fin de
`docs/changelog/v5.md` ; `docs/changelog/v6.md` naîtra quand une entrée 6.x devra sortir de la fenêtre des vingt.

**Vérifié.** `npm run check`, `npm test` (2 039, Chromium), `npm run test:fn`, `npm run audit` complet. Serveur :
`schema.sql` entier joué deux fois puis `rls-tests.sql` entier dans une base PostgreSQL locale ; et, par l'auteur,
sur son projet Supabase (tests RLS verts, fonction `ia` déployée, `veille-cron.sql` joué, et l'heure de
`veille_tick` qui avance toutes les dix minutes : la tâche atteint la fonction, qui accepte son secret).

**Non vérifié.** WebKit ici (la CI le joue) ; Safari et iPhone ; une vraie réponse d'IA ; le contrôle des valeurs
sur un vrai document de recommandation.
