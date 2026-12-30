# Lot v6.71 — Compléter un protocole reprend aussi ses PDF

**Origine.** Point laissé à arbitrer au lot v6.70.2. Décision de l'auteur (30/12/2026) : oui.

## A1562 — Un protocole versé apporte ses PDF (amende A1558, A611, et le tableau d'A689)
**Avant.** « Dans un protocole existant » (A611) ajoutait le texte, les images et les vidéos. Les PDF restaient de côté ;
depuis A1558, c'était dit, et leurs liens devenaient du texte.

**La règle.** `docsVerser(n, d, L)` joint au protocole complété `n` les documents du protocole versé `d`, un par un par
`importAtts` : mêmes contrôles (signature, taille), même id neuf quand le fichier vient d'un autre espace. Les liens
`att:` du texte versé suivent, page comprise. Quatre cas :
- **déjà joint** (même id, ou même document du fichier versé deux fois dans un import) : un seul exemplaire ;
- **au-delà de 10 documents** (`MAX_ATT_PER_ENTITY`) : le surplus n'est ni écrit ni joint, il est compté et dit, comme les images ;
- **absent du fichier, illisible ou trop lourd** : compté avec les autres documents non importés (A660) ;
- **pas sur cet appareil, fichier du même espace** : non repris. Un import ordinaire garde cette référence en attendant la
  synchro ; ici la cible peut vivre dans une autre bibliothèque, où ce fichier n'arriverait jamais (A689).

Un lien dont le document n'a pas suivi devient son texte (`attDelie`, A1558). `persistProtocol` range ensuite chaque
document dans l'espace de la cible (`attClaim`) : si l'original le cite encore ailleurs, la cible reçoit son exemplaire.

*Coût accepté* : le même fichier venu d'un **autre** espace, versé en deux imports, joint deux exemplaires (ids neufs, A669),
comme il ajoute deux fois son texte.

**Sans objet** : une page Notion versée dans l'éditeur (A633) ne porte pas de PDF.

**Témoins.** `audit-doctrine`, section « v6.70.2 » : quatre témoins (PDF joint et lien à la bonne page ; PDF absent ; même
espace versé deux fois ; plafond), qui remplacent celui d'A1558.
