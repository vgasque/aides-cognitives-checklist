# Lot v6.48 — chantier « contrat » : un contrat de design, seule source du langage et de ses garde-fous

**Origine.** Demande de l'auteur (lot v6.48, vague 2) : « comment mettre des garde-fous pour que il y ait une unicité du
design et éviter ces écarts au fur et à mesure des mises à jour ? (même si le design change fondamentalement totalement
un jour ; et qu'on revoit tout à 0) comment garder un langage et une implémentation communs ? »

**État de départ** (mesuré sur la base du lot, commit 11c9803). Le langage existait en trois copies qui ne se
parlaient pas : (1) les blocs `:root` et `html[data-theme="dark"]` d'`index.html` ; (2) une quinzaine de constantes
recopiées dans les garde-fous (`PALIERS` de `check-type`, `POIDS`/`INTERL`/`LETTRES`/`TOKENS` de `check-echelles`,
`ECHELLE` de `check-space`, `check-radius`, `check-controls`, `DUR`/`EASE`/`SIGNAUX` de `check-motion`, `PALIERS` de
`check-paliers`, `EXEMPT_RGB` de `check-colors`, `RAMPE` de `check-tokens`) ; (3) la prose de `design/ds/GUIDELINES.md`,
rédigée à la main, dont le README dit lui-même que « rien ne signale sa péremption ». Une valeur changée dans l'une
n'était vue par aucune autre. La recopie du clair pour l'impression depuis le sombre (A662) n'était gardée par rien. Une
matière de composant (fond + bord + rayon + ombre) pouvait se réécrire à la main dans n'importe quelle règle — 58 fois
aujourd'hui, mesuré. Aucune capture de référence n'était liée à une version du langage.

Aucune valeur visuelle ne change dans ce chantier : les douze captures de référence prises avant (6 écrans × 2 thèmes)
et après sont identiques au pixel (`node design/reference.mjs --diff`), `index.html` n'est pas modifié.

## A1450 — Un contrat de design, à trois étages, seule source du langage

**Décision.** `design/contrat.mjs` (module ES, aucune dépendance) déclare en données :
- `REGLES` — ce qui ne se refond pas (registres de la règle 8, plancher 11 px, cibles 44/32, champs à 16 px, zoom,
  matières) ;
- `PRIMITIVES` — les valeurs brutes nommées : gris (rampes jour `j0-j8` et nuit `n0-n8`, A1335), vert, ambre, rouge,
  bleu, service, alpha, accents, les douze catégories (= `PALETTE`), ombres (encre `20,24,29` et cinq niveaux), familles,
  corps, graisses, rayons `r1-r4`, espacements, hauteurs, largeurs, durées, courbes, opacités ;
- `ROLES` — chaque token de `:root` et du sombre : sa famille, ce qu'il DIT, et sa valeur par thème sous forme d'une
  référence de primitive (`'gris.j3'`) ou d'un dérivé nommé et motivé (`D(expr, motif)` : transparence, zone sûre,
  `var()` d'un autre rôle) ;
- `COMPOSANTS` — bouton (`.btn`), puce (`.catchip`, `.scopebtn`), segmenté (`.seg-pill`), rangée de menu (`.mm-row`),
  carte, feuille (`.ai-card`), notice (`.notice`), champ : règle maîtresse, matière (rôles seulement), interactif ou non,
  états attendus, hauteurs, phrase d'usage ;
- `ECHELLES` — toutes les échelles fermées et leurs exemptions motivées (reprises à l'octet des garde-fous).

**Un sens unique de lecture** : une primitive n'est lue que par un rôle ; un rôle ne lit qu'une primitive (ou un dérivé
motivé) ; un composant ne lit que des rôles. La tête du fichier porte la procédure « tout revoir à zéro » (A1456).

**Ce qui change dans les garde-fous existants** : `check-type`, `check-echelles`, `check-space`, `check-radius`,
`check-controls`, `check-motion`, `check-paliers`, `check-colors` et `check-tokens` importent leurs échelles du contrat
(plus aucune constante recopiée ; l'histoire des exemptions de `check-type` reste en commentaire,
`EXEMPTIONS_HISTOIRE`). Ajouter un cran à une échelle se fait dans le contrat, et partout à la fois.

**Formes écartées.**
- Un fichier JSON : pas de commentaires, et les motifs d'exemption sont la moitié de la doctrine.
- Le contrat DANS `index.html` (un bloc `<script type="application/json">`) : servi à chaque utilisateur pour rien,
  et chaque édition exigerait de recalculer les empreintes CSP (règle 3).
- Renommer les tokens selon les trois étages (`--gris-3` → `--line`…) : interdit par le lot (un autre chantier édite
  les règles en parallèle), et inutile — le rôle garde son nom, c'est sa référence qui change. Recommandations de
  renommage : aucune n'est nécessaire au contrat ; les quelques alias historiques (`--sys-*` redéfinis en contexte) sont
  listés dans `LANGAGE.md` sous « dérivés ».

## A1451 — Les blocs de tokens sont VÉRIFIÉS contre le contrat, pas régénérés

**Constat.** `:root` et le sombre portent leur doctrine en commentaire, token par token (C-entrées, renvois A).
Régénérer les deux blocs depuis le contrat effacerait cette doctrine, ou forcerait à la déplacer dans le contrat — où un
lecteur de la feuille ne la trouverait plus.

**Décision.** Le plus robuste est de VÉRIFIER dans les deux sens et d'OUTILLER la réécriture des seules valeurs :
- `scripts/check-contrat.mjs` (point 1) : l'ensemble des tokens de `:root` = l'ensemble des rôles clairs, celui du sombre
  = les rôles qui ont une valeur `sombre`, valeur pour valeur (normalisées : casse, espaces, `#rgb`) ; un token de plus,
  de moins, en double ou d'une autre valeur est rouge et dit la ligne ;
- point 2 : la recopie du clair pour l'impression depuis le sombre (A662, `@media print`) = le clair du contrat ;
- `node design/contrat-sync.mjs` réécrit sur place les VALEURS qui diffèrent (dans `:root`, le sombre et la recopie
  d'impression), sans toucher l'ordre ni les commentaires ; `--voir` montre sans écrire. Il n'ajoute ni ne retire aucun
  token : un rôle neuf s'écrit à la main, à sa place, avec son commentaire.
Pourquoi c'est plus robuste qu'une génération : la projection est garantie exacte par le contrôle (rien ne passe s'il
diverge) ; la doctrine reste à côté de la valeur qu'elle explique ; une refonte reste un seul geste (`contrat-sync`).

## A1452 — Aucune valeur brute hors contrat ; un composant dessiné une fois ; trois étages tenus

**Décision** (`check-contrat`, points 3 à 6 ; `check-composants`, points 1, 2 et 4) :
- **(a) valeurs brutes.** Toute COULEUR écrite dans une déclaration de token, où qu'elle soit (tokens de contexte,
  accents `data-accent`, `--tcol` d'une catégorie, impression), doit être une primitive du contrat (point 3) — la
  règle 7 (`check-colors`) garde déjà qu'aucune couleur ne s'écrit hors d'un token. `PALETTE` du script = les
  catégories du contrat, `ZOOM_W_STEPS` = ses paliers de zoom (point 4). Les durées, courbes, corps, graisses,
  interlignes, espacements, hauteurs de bouton et ombres restent gardés par leurs contrôles, qui lisent désormais le
  contrat. Le rayon, lui, était gardé en VALEUR (`check-radius`) mais pas en ÉCRITURE : un rayon écrit `12px` alors que
  `--r-3` le dit est compté (point 6) — **163 aujourd'hui, CLIQUET** (`design/cliquets.json`) : il ne peut que baisser.
- **(b) un composant dessiné une fois.** La règle maîtresse de chaque composant déclare exactement la matière du
  contrat (point 1, comparaison résolue) ; toute AUTRE règle qui redéclare la matière entière (fond, bord, rayon et
  ombre, résolus aux mêmes valeurs) est une recopie (point 2) — comptée par composant, **CLIQUET** : bouton 6, puce 6,
  segmenté 1, carte 42, notice 1, champ 2, feuille 0. Un composant dont la matière ne dessine rien (rangée de menu)
  n'est pas compté.
- **(d) étages.** Un rôle ne référence qu'une primitive ou un dérivé motivé, jamais une couleur brute ; un `var()` d'un
  dérivé nomme un rôle ; un composant ne lit que `var(--rôle)` et des mots libres (`none`, `solid`, `1px`…) (point 5).

**Dette relevée, pas corrigée ici** (le CSS des règles est le domaine du chantier « systeme ») : les 163 rayons en
chiffres ; les 58 matières recopiées (42 cartes : la carte n'a pas encore de règle maîtresse, `COMPOSANTS.carte.maitre`
est `null`) ; `.ai-card` écrit `border-radius:14px` au lieu de `var(--r-4)` (même valeur).

## A1453 — Un contrôle interactif a ses états, écrits pour lui

**Décision** (`check-composants`, point 3) : chaque classe d'un composant interactif a ses états (`:hover`, `:active`,
`:focus-visible`) dans un sélecteur fait de la SEULE classe et de pseudo-classes (`.btn:hover`,
`:is(.catchip,.scopebtn):not(.on):hover` déplié) — pas un état de variante (`.btn.primary:hover`) ni prêté par un
contexte (`.lv-act .btn:hover`) : retirer le survol maître doit faire rougir même si dix contextes en redessinent un.
Dette nommée : `.catchip` et `.scopebtn` n'ont pas d'état d'appui. Point 4 : une classe qui pose `cursor:pointer` sans
aucun `:hover` nulle part est comptée — **72, CLIQUET**. Le contrôle dynamique reste `audit-survol` (A913-A914), qui
mesure le survol rendu ; ce contrôle statique dit ce qui manque avant toute capture.

## A1454 — Le langage est un document GÉNÉRÉ du contrat, vérifié

**Décision.** `npm run design:build` écrit `design/LANGAGE.md` (et sa copie `design/ds/LANGAGE.md`, poussée avec le
design system) depuis le contrat (`docLangage()` de `design/contrat-lib.mjs`) : les règles, les rôles par famille (ce
qu'ils disent, leurs valeurs claires et sombres), les dérivés et leur motif, les échelles, les primitives, les
composants et la liste des garde-fous. `check-contrat` (point 7) échoue si le fichier diffère de ce que le contrat
produit ; `design-check` le compte parmi les fichiers générés. `design/ds/GUIDELINES.md` reste rédigé à la main pour la
prose d'usage ; sa partie normative a désormais une version qui ne peut pas se périmer.

## A1455 — Des captures de référence liées au contrat

**Décision.** `design/reference.mjs` (Playwright, déjà en dépendance de développement ; aucune dépendance ajoutée)
capture six écrans — accueil, aide (Arrêt cardiaque), session et Moi au téléphone (390 × 844) ; accueil et session au
bureau (1440 × 900) — dans les deux thèmes, mouvement réduit, réseau coupé hors l'origine, rendu stabilisé (deux
captures identiques de suite). `--maj` les écrit dans `design/references/` avec `manifeste.json` (empreinte du contrat,
moteur, liste) ; sans argument, il compare l'app aux références au pixel ; `--dans <dossier>` et `--diff <a> <b>`
servent les comparaisons avant/après. `check-contrat` (point 8) échoue si l'empreinte du contrat (SHA-256 de ses
primitives, rôles, composants et échelles) n'est plus celle du manifeste ou si une capture manque : **changer le contrat
exige de reprendre les références, donc de les regarder.** L'horloge n'est pas figée (`page.clock` bloquait l'amorçage) ;
la stabilisation suffit (deux passes complètes identiques, vérifié).

## A1456 — Les garde-fous éprouvés ; la procédure « tout revoir à zéro »

**Garde-fous.** `check-contrat` et `check-composants` entrent dans `npm run check` (33 → 35). Chacun a été vérifié
CAPABLE D'ÉCHOUER, défaut réintroduit puis fichier restauré (20 cas, tous rouges) : `:root` ≠ contrat ; sombre ≠
contrat ; impression ≠ clair ; couleur brute dans un token de contexte ; `PALETTE` modifiée ; `ZOOM_W_STEPS` modifié ;
composant du contrat qui lit une valeur brute ; un rayon en chiffres de plus que le cliquet ; `LANGAGE.md` édité à la
main ; manifeste d'un autre contrat ; règle maîtresse de `.btn` d'une autre matière ; une matière de bouton recopiée ;
`.btn:hover` retiré ; une classe cliquable sans survol ; et, pour les contrôles refactorés, un cran retiré du contrat
fait rougir `check-radius`, `check-space`, `check-controls`, `check-type` (corps 15 retiré, une règle à 15 px ajoutée)
et `check-tokens` (un gris de la rampe changé). `contrat-sync` a été éprouvé dans les deux sens (une primitive changée →
deux valeurs réécrites, `:root` et impression → `check-contrat` ne réclame plus que la doc et les références).

**Procédure « tout revoir à zéro »** (écrite aussi en tête de `design/contrat.mjs`) :
1. Réécrire les valeurs des PRIMITIVES (et, au besoin, la liste d'une échelle). Les noms des rôles ne changent pas si
   leur sens ne change pas.
2. Un rôle qui naît ou disparaît : l'écrire dans `ROLES`, puis dans `:root`/sombre (`check-contrat` dit lesquels),
   puis dans les règles qui le lisent (`check-tokens` dit les morts et les fantômes).
3. `node design/contrat-sync.mjs` — réécrit les valeurs des deux blocs et de la recopie d'impression.
4. `npm run check` — tout ce qui sort des nouvelles échelles est dit, règle par règle ; les cliquets ne remontent pas.
5. `npm run design:build` — régénère `LANGAGE.md` et `design/ds/`.
6. `node design/reference.mjs --maj` — reprend les références, et on les regarde.

**Un autre chantier ajoute un token** : il l'écrit dans `index.html` ET dans `ROLES` (référence de primitive, primitive
neuve dans la bonne famille, ou `D(expr, motif)`), puis `npm run design:build` et `node design/reference.mjs --maj`.
Un token redéfini dans une règle (contexte) n'entre pas dans `ROLES` : seule sa couleur doit être une primitive.

**Amende** : A1292 (les échelles fermées de graisse, interligne, interlettrage, corps et ombre ne vivent plus dans
`check-echelles` mais dans le contrat), A1087 (durées et courbes), A1088 (hauteurs de bouton), A1335 (rampes de gris) —
mêmes valeurs, autre lieu. Étend la règle 7 (une couleur de token est une primitive du contrat).
