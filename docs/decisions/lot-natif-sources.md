# L'app native : les sources des lignes ne se perdent pas

La PWA note d'où vient une ligne depuis ses lots A1583 à A1588 (`lines` d'un protocole, `src` d'une étape, d'un bloc, d'un minuteur, d'un
compteur). Le format et ses exemples de contrôle sont communs : `docs/formats/sources-lignes.md` et `.json`, copiés à l'octet de `main`.

## A2152 — L'app native lit, garde et réécrit les sources, sans les montrer

L'app ne connaissait pas ces clés : elle les ôtait à chaque écriture. Le serveur les remettait (sa garde, A1588) en avançant la date d'une
milliseconde, et l'élément revenait comme s'il avait changé ailleurs.

**La règle de présence**, la même des deux côtés : clé absente ou `null`, « je ne sais pas » ; liste vide, « retirées exprès ». Dans le
modèle, `nil` et `[]`. Une liste vide reçue repart vide ; l'app native n'en écrit jamais d'elle-même, rien n'y permet de retirer une source.
Une source illisible est laissée de côté, l'élément ne l'est jamais. Les bornes sont celles du format (`Provenance`, `LigneSourcee`).

**Ce qui suit** : un élément écrit sans connaître ses sources les reprend de la copie en place (`completerProvenances`). À l'import et à la
copie dans une autre bibliothèque, une source suit l'élément et le document qui changent d'identifiant, et perd le document qui n'est pas
venu. Une étape qui porte une source ne se recolle pas à la précédente (`stepPlate`).

**Ce qui ne part pas** : ni l'invité d'un partage ni la montre ne reçoivent de source (règle 15) ; un nom de document ou une citation est un
texte libre.

**Une relecture après la mise à jour** (`relireProvenances`) : les éléments reçus par la version d'avant ont la même date des deux côtés et ne
seraient jamais revenus. Après la réception et avant tout envoi, une fois par appareil, l'app demande au serveur les seules listes qui portent
une source. Rien n'est à renvoyer, aucune date ne bouge, une seule écriture à la fin de chaque page. L'aide d'une session vive ne change pas
sous elle (règle 11) : la relecture se refera. Un refus du serveur n'arrête pas la synchro ; trois essais par lancement au plus.

**Le texte remplacé se compare, pas sa date** (complète A2096, A2149). Éditeur ouvert, la synchro rend notre propre texte avec une autre date :
l'app le prenait pour celui d'un autre, en gardait une copie de trop dans « Versions », et « ✕ » ne rendait plus l'état d'ouverture. Aucun
texte ne se perdait. `corps(_:)` compare le contenu sans la date, l'ordre, l'auteur, ni les sources : une source ajoutée ailleurs ne fait pas
de version, le texte d'un collègue en fait toujours une. Une réponse du serveur perdue, suivie d'une frappe, peut encore en laisser une.

**Pas dans ce lot** : l'app ne montre pas les sources, et les fonctions `retrouver` et `suivre` du format ne sont pas portées. Une ligne
réécrite dans l'app native garde la source de son ancien texte, que la PWA retrouve par ressemblance ; trop changée, elle la perd.

Essais : `ProvenancesTests` (les exemples communs), `ProvenancesSynchroTests` (un faux serveur qui remet ce qui manque ; le défaut de
l'éditeur y est rouge sur la comparaison d'avant). Le vrai serveur n'a pas été interrogé.
