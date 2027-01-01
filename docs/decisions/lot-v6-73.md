# Lot v6.73 — L'accueil vide, le même que dans l'app native

## A1576 — L'accueil vide est un départ (amende A1148)

**Demandé par l'auteur** (01/01/2027), sur maquettes : le même accueil vide sur iPhone, iPad, Mac et PWA. Le contenu de l'accueil REMPLI ne change pas
ici : c'est l'app native qui a repris le sien (A2124, `lot-natif-ios.md`).

**Décision.** `emptyIntroBothHtml` : un dessin de trois cartes (`empDessin`, `aria-hidden`), « Commencez votre bibliothèque », une phrase, puis trois
portes qui disent ce qu'elles font — « Créer » (`data-emptynew="any"`), « Importer un fichier » (`data-emptyimp`), « Ajouter les 2 exemples »
(`data-emptyseed`, absente si un exemple est déjà là ou dans une bibliothèque partagée) —, et, sans compte, « Vous avez déjà un compte ? »
(`data-emptyauth` → `openAuth(true)`). Côte à côte en large, l'une sous l'autre au téléphone. `.emp-start`, `.emp-p` (matière de la règle maîtresse
de la carte). La bibliothèque vide du téléphone (A1149) et les cartes d'un seul type gardent `.emp-intro`.

**Formes refusées par l'auteur** : la barre latérale de l'app aux couleurs de la PWA ; un accueil différent selon l'appareil.
