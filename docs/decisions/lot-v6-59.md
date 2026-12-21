# Lot v6.59 — Annoter un PDF, lot 3 (première partie) : formes, redressement, notes et réponses, la liste

Demandé par l'auteur le 21/12/2026 (« Enchaîne sur le lot 3 », puis « que le surlignage soit auto aligné/droit si
besoin, comme dans les apps de markup PDF (Apple…) »). Planches A, D et E de `planches-annotations-pdf`. Le lot 3 est
coupé en deux : cette version porte les formes, le redressement, les notes et leurs fils, la liste et leur écriture
dans le PDF ; la v6.60 portera images, tampons, signature, la bulle de sélection native et la ligne « PDF remplacé ».

## A1496 — Les formes, et le trait qui se redresse

**Décision.** Un outil « Formes » (planche D) : rectangle, ellipse, ligne, flèche (`t` = `rect`, `ell`, `line`,
`arr`), une boîte `g` de quatre nombres en points PDF. Maj (au clavier) contraint : carré, cercle, ligne à 45° près
(`annContrainte`). La sélection prend un rectangle ou une ellipse par l'intérieur, la gomme ne passe que sur le trait
(`annHit(…, plein)`).

**Redresser, comme l'outil de marquage d'Apple.** Le MARQUEUR tracé à peu près droit se redresse au lever du trait :
un segment, horizontal (ou vertical) s'il l'était à 8° près, à la hauteur moyenne du tracé (`annDroite`) — c'est le
« surligneur à main levée » qui devient une bande droite ; l'outil « Surligner » suit déjà les lignes du texte (A1487).
Tenir le trait IMMOBILE à sa fin (550 ms, `ANN_TENU`, `annTenu`) redresse tout de suite : au marqueur, en segment ; au
stylo, en ligne, en rectangle ou en ellipse (`annForme`), sinon rien — le geste d'Apple, que le Pencil connaît.
Le stylo n'est jamais redressé sans ce maintien : une écriture à main levée reste ce qu'elle est.

**Écrites dans le PDF.** pdf.js 4.10 n'écrit ni Square, ni Circle, ni Line : une forme part en traits (Ink) — même
dessin, lisible dans tout lecteur ; l'ellipse en 48 segments, la flèche avec les deux branches de sa pointe.

**Formes refusées.** Redresser le stylo d'office (une écriture deviendrait des segments) ; une « ligne » au surligneur
« Surligner » (il suit le texte, il n'a rien à redresser).

## A1497 — Les notes et leurs réponses ; un lecteur répond (serveur à rejouer)

**Décision.** Un outil « Note » (planche A) : une pastille posée sur la page (`t:'note'`, `r` de 18 pt, `tx`), son
fil ouvert DANS la page à côté d'elle (`.pdf-annote`), jamais en fenêtre. Une note pour la bibliothèque reçoit des
réponses (`t:'rep'`, `pa` = la note, `tx`) ; un fil = la note puis ses réponses vivantes dans l'ordre (`annFil`). Une
note supprimée n'a plus de fil. Hors du mode « Annoter », un toucher sur une pastille ouvre son fil ; un toucher à
côté le referme (une note commencée est gardée). La pastille dit le nombre de messages.

**Un lecteur répond (décision de l'auteur, 20/12/2026 : « Oui je confirme »).** Il n'annote que pour lui (A1492), mais
répond aux notes de la bibliothèque : `annEcrit` admet une réponse de tout membre. Chacun modifie et supprime SES
messages ; l'administrateur supprime ceux des autres (A1492). Le serveur le tient : politiques `an_shared_rep_ins` /
`an_shared_rep_upd` (une ligne `rep` d'un membre), et le garde `pdf_annotations_guard` exige à l'insertion une note
vivante de la même bibliothèque et du même document, fige la nature d'une ligne et le `pa` d'une réponse.
`supabase/rls-tests.sql` § 8.4quater. **Serveur à rejouer** (`schema.sql`, puis `rls-tests.sql`).

**Écrites dans le PDF.** pdf.js n'écrit pas de note (Text) : la pastille part en trait, le fil en texte (FreeText)
à droite d'elle, chaque message précédé de son auteur (« vous » n'a pas de sens dans un fichier envoyé : l'adresse
avant l'arobase). Une note « pour moi » est un mémo : son seul texte.

**Registre RGPD** : § 3.12 mis à jour AVANT le code (notes et réponses, le lecteur qui répond, le passage couvert).

## A1498 — La liste des annotations

**Décision.** Un bouton dans la barre du document, à son compte (`#pdfLstB`) ; la liste à droite de la page au bureau
(336 px, la page se resserre, rien n'est couvert), en feuille du bas au téléphone (planche E). Filtres « Toutes ·
Les miennes · Équipe » (le dernier sur un document de bibliothèque seulement) ; rangée par page puis du haut vers le
bas ; une note dit son nombre de réponses ; seul « pour moi » se dit sur un document d'équipe. Une rangée mène à son
annotation (`annVoir`). Un surlignage, un soulignement ou un texte barré gardent le passage couvert (`qt`, 300
caractères, `annTexte`) : la liste le cite.

**Au téléphone** (sous 430 px), la rangée d'outils du document tient sur une ligne : écarts et marges resserrés, le
compte en pastille sur le bouton.

**Forme refusée.** Une page de notes à part (« Non pour la page de notes à part », l'auteur, 20/12/2026).

**Témoins.** `tests.html` : groupes « A1496 », « A1497 », « A1498 » ; `audit-doctrine`, section « A1496-A1498 » (au
vrai pointeur : formes, marqueur redressé, rond tenu, note ; un lecteur répond et sa réponse part ; la liste) — vue
rouge le redressement et la réponse du lecteur retirés.
