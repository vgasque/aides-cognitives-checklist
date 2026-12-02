# Lot v6.0.1 — un appareil neuf lit ce qui est branché avant de choisir la voie (A903)

> Fichier normatif. Les numéros A sont des adresses : ne jamais renuméroter.

**Origine.** Signalé par l'auteur, au premier lancement sur un appareil neuf : dans Apprendre, un cas clinique partait
en copier-coller alors que « Moi › IA » montrait la clé branchée ; après être passé par « Moi › IA », le cas partait
par l'IA.

## A903 — Ce qui est branché se lit une fois par lancement, et avant tout choix de la voie

**La cause.** `ia.srv` (le fournisseur et le modèle qui servent) est gardé PAR APPAREIL et ne voyage pas avec l'état du
compte : c'est le serveur qui le dit (A875, `ia_me`). Sur un appareil neuf il est vide tant que rien n'a lu `ia_me` —
et seuls l'ouverture de « Veille et IA », un envoi déjà parti et Administration le lisaient. `iaSrvOn()` répondait donc
« rien de branché » à toute décision prise avant.

**Le second défaut, trouvé en cherchant le premier.** La tâche de la veille app fermée (A897) est réécrite par
l'appareil d'après le palier voulu, lequel dépend de ce qui est branché ET des réglages du compte (`ia.bg`, qui arrivent
avec l'état personnel). Huit secondes après le lancement, un appareil neuf calculait « recherche seule » (rien de
branché, à ses yeux) ou « rien » (réglages pas encore arrivés) : il rabattait, ou éteignait, la veille que le compte
avait réglée ailleurs. Non signalé, mais du même mécanisme.

**Décision.**
- La synchro lit `ia_me` une fois par lancement, après l'état personnel, sans attendre un geste ; ce qui en dépend se
  redessine s'il a changé (porte d'Apprendre, veille). Jamais pendant une session.
- Une demande à l'IA (`iaAsk`) et le démarrage d'une révision à questions écrites par l'IA (`apprStart`) qui arrivent
  AVANT cette lecture l'attendent, puis choisissent la voie. Sans réponse du serveur, le copier-coller reste, comme
  avant.
- `vjobSync` ne réécrit la tâche du compte (`veille_job_put`, `veille_job_off`) qu'une fois connus ce qui est branché
  (`_iaSrvEtat==='ok'`) et les réglages du compte (`Sync._etatLu`) ; il lit en attendant ce que le serveur a préparé,
  et la synchro le relance dès que les deux sont connus (`_vjAttend`).

**Formes écartées.** Faire voyager `ia.srv` avec l'état du compte : c'est précisément ce qu'A874-A875 refusent (le
serveur dit ce qui sert ; un autre appareil a pu le changer). Lire `ia_me` à CHAQUE passage de synchro : un appel de
plus pour rien, les gestes qui comptent le relisent déjà. Un message « Recherche de votre IA… » pendant l'attente : la
lecture se fait au lancement, l'attente au geste est rare et courte.

**Vérifié.** `audit-doctrine`, section A903 : quatre contrôles (la synchro lit sans qu'on ouvre « Veille et IA » ; un cas
clinique lancé avant la réponse d'un serveur lent l'attend et part par la clé ; la tâche réglée ailleurs n'est ni
rabattue ni éteinte tant que l'appareil ignore l'un des deux ; une fois les deux connus, le réglage du compte
s'applique). Rouges sur la v6.0.0, verts ici. `npm run check`, `npm test`, `npm run audit` complet.

**Non vérifié.** Sur l'iPhone de l'auteur et sur son projet.
