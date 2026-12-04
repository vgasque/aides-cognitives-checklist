# Lot v6.5.1 — retours de l'auteur sur la v6.5.0 (A1033-A1035)

Trois retours de l'auteur, faits sur l'application déployée (captures du téléphone, thème sombre).

## A1033 — « Veille et IA » est une page de Moi, comme ses voisines

**Constat de l'auteur** : « Tu n'as pas adapté la fenêtre Veille et IA dans les réglages : elle est différente de
l'affichage des autres sous-catégories, type Affichage. » Depuis A990, la racine de « Moi » tient cinq rangées ; quatre
ouvraient une PAGE (« ‹ Moi », grand titre, cartes pleine largeur), la cinquième une FENÊTRE (feuille avec ×, titre en
barre). Deux dessins pour un même geste.

**Décision** : `ME_SECS.ia` (« Veille et IA »). La rangée de la racine porte `data-mesec="ia"` ; `renderHomeTab` rend
la page dans `#meIaPage` avec `iaSetHtml()` — le même contenu que la fenêtre, une seule source. Ses pages (Réglages
détaillés, Consommation, Réglages de veille) sont des pages de la page : la tête prend leur nom (`IA_PG`) et
« ‹ Veille et IA » ; la rangée de retour propre à la fenêtre (`iaPgTete`) ne s'écrit pas (`iaEnPage`). Une page de
« Veille et IA » est un niveau de retour de plus (`_hViewLevels`, `meBack` revient d'abord à sa racine). Ce qui est
branché se relit une fois à l'entrée (`_iaPageLu`), comme à l'ouverture de la fenêtre ; `iaPgNorm` applique les gardes
d'`iaSetHtml` AVANT d'écrire la tête. `iaSetPaint` repeint la page quand la fenêtre n'est pas ouverte.

Sur la page, les cartes prennent le bord des réglages (`--work-line`) et les notes la taille d'une note (`--t-meta`).
Le bouton de retour d'une page de Moi ne passe plus à la ligne.

**Ce qui reste une fenêtre** : les autres portes — Suivi › Veille › « Réglages » (`data-vlset`), la page longue d'une
aide (`data-iaset`, A859). Un poste partagé n'a toujours pas de « Veille et IA ».

**Témoins** : `tests.html` (« Veille et IA » est une page de Moi), `audit-doctrine` (section A990 : page, sous-page,
niveau de retour, retour système, « ‹ Moi »).

## A1034 — Les onglets du téléphone à parts égales

**Constat de l'auteur** : « l'espacement des boutons Accueil / Bibliothèques / Suivi / Moi sur la barre flottante semble
bizarre ». Mesuré à 390 px : chaque onglet partait de la largeur de SON mot (`flex:1 1 auto`, lot v5.100) et recevait
le même reste — centres espacés de 103, 97 puis 71 px, « Suivi » et « Moi » serrés à droite.

**Décision** : `.tb-tab{flex:1 1 0;min-width:max-content}` — les onglets se partagent la barre à parts égales ; seul
celui dont le mot ne tient pas dans sa part (« Bibliothèques ») garde sa largeur, les autres se partagent le reste
(centres à 88, 88, 86 px). En compact (A715), l'onglet dont le mot est caché retombe à `min-width:0`. `tbFit` détecte
désormais aussi le débordement de la BARRE (un onglet à sa mesure ne déborde plus lui-même). Amende le lot v5.100
(« chacun part de la largeur de son mot »), dont la raison (« Bibliothèques » coupé dans un quart) reste tenue.

## A1035 — En sombre, le sélecteur de « Suivi » se détache de la page

**Constat de l'auteur** : « on a du mal à voir que c'est la structure principale qu'on change par ces boutons… en mode
clair aucun problème, en mode sombre un peu moins visible (peut-être parce que les autres boutons de ce type, dans les
réglages, ont un fond clair en dessous d'eux) ». Exact : le rail du sélecteur est `--amb-2` (#101318) posé sur la page
`--amb` (#0d0f13) — invisible ; dans les réglages le même sélecteur vit sur une carte `--work`.

**Décision** : en sombre seulement, `.sv-lieu` prend la matière d'une carte (`--work`) et un bord (`--line-strong`), sa
pastille la matière système plus claire (`--sys-hi`, bord `--work-line`). Le clair est inchangé. Le sélecteur reste le
même composant (A986) : seule sa matière change, là où il est posé à nu sur la page.
