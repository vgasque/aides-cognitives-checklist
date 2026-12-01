# Instructions projet — Aides cognitives

> Fichier d'instructions **canonique**, destiné à tout contributeur, humain ou IA
> (Claude, Codex, Cursor, Gemini…). `CLAUDE.md` ne fait que l'importer.

PWA médicale **monofichier** (`index.html`), JavaScript vanille, **aucune dépendance runtime**.
Stockage local-first (IndexedDB) ; synchro cloud Supabase optionnelle (RLS). Utilisée en urgence
vitale, sous stress : clarté et robustesse priment.

> **Exceptions à la règle zéro-dépendance : pdf.js** (visionneuse des documents PDF) **et,
> depuis v5.14, jsQR** (décodeur des QR d'appariement et de synchro optique du partage sans
> serveur — même régime : vendorisé dans `vendor/jsqr/`, version notée dans son `README.txt`,
> chargé paresseusement au premier scan, cache séparé `JSQR_CACHE` gardé par `check-vendor`,
> témoin encodeur-maison→décodeur dans `tests.html` ; décision explicite de l'auteur,
> 17/08/2026).
> pdf.js est vendorisé dans `vendor/pdfjs/` (version figée, notée dans `vendor/pdfjs/README.txt`), chargé
> **paresseusement** (`import()` au premier document ouvert — jamais au démarrage), **précaché
> par `sw.js`** (hors ligne dès l'installation).
> **LA VIGNETTE D'UN DOCUMENT COMPTE COMME UNE OUVERTURE** et suit donc la même règle (v4.36.0) :
> `bindAttList` appelait `hydrateAttThumbs` inconditionnellement, si bien qu'ouvrir une FICHE
> portant un PDF chargeait 1 773 Ko de pdf.js — pour 0 rangée à l'écran, les documents ayant
> déménagé dans la feuille « Consulter » en v4.23.0 (feuille elle-même purgée en v5.30, A367). Ne générer une vignette que si une rangée est
> réellement dans le flux : `if(main.querySelector('[data-thumb]'))`. Mettre à jour pdf.js = décision explicite +
> test hors-ligne complet (mode avion, PDF 50+ pages, iPhone). **Aucune autre dépendance runtime
> n'est autorisée** ; tout nouveau fichier servi doit être ajouté à `ASSETS` (`sw.js`).

### Mettre à jour un actif vendorisé (pdf.js, jsQR, polices) — la marche à suivre

**⚠ CHANGER LES FICHIERS NE SUFFIT PAS À CHANGER CE QUI TOURNE (v5.0.0, audit).** Le service
worker range pdf.js dans un cache versionné par pdf.js lui-même (`PDFJS_CACHE`), et son
installation n'écrit **que ce qui manque** (`if (await c.match(a)) continue;`). Remplacer
`vendor/pdfjs/` sans toucher `PDFJS_CACHE` laisse donc la clé inchangée, les entrées déjà
présentes, et **rien n'est re-téléchargé** : chaque appareil déjà installé garde l'ANCIENNE
bibliothèque, indéfiniment et sans un mot. Pour une bibliothèque qui analyse du contenu non
maîtrisé — les PDF joints par l'utilisateur — c'est le pire mode de défaillance : la mise à jour
de sécurité qui n'atteint personne. `scripts/check-vendor.mjs` relie désormais les deux sources et
échoue si elles divergent (vérifié capable d'échouer sur les deux).

1. Vérifier l'amont **et les avis de sécurité**, qui ne se déduisent pas du numéro de version :
   `npm view pdfjs-dist version` et les *security advisories* de `mozilla/pdf.js`. Un avis dit
   toujours sa **plage affectée** ET sa version de correction : lire les deux, une version plus
   ancienne que la plage n'est pas concernée.
2. Remplacer les fichiers (`legacy/build/pdf.min.mjs` → `pdf.min.js`, idem worker), **mettre à
   jour `vendor/pdfjs/README.txt`** (c'est la seule trace de ce qui est réellement sur le disque)
   **et `PDFJS_CACHE` dans `sw.js`**.
3. `npm run check` (`check-vendor` + `check-sw`), puis le **test hors-ligne complet** : mode
   avion, PDF de 50+ pages, iPhone — et sur un appareil **DÉJÀ INSTALLÉ**, seul cas où le piège
   du cache se manifeste.

Même discipline pour jsQR (`vendor/jsqr/README.txt` + `JSQR_CACHE`) et pour les polices
(`vendor/fonts/README.txt` annonce leur taille en octets ; `check-vendor` la compare aux fichiers). **`playwright` ne suit pas cette règle** : c'est une
dépendance de DÉVELOPPEMENT, elle n'est ni servie, ni précachée, ni exécutée chez un utilisateur —
`npm outdated` et `npm audit` suffisent, et la CI installe le lock à l'identique (`npm ci`).

## Si vous ne lisez qu'une chose

Quinze règles qui ne se négocient pas. Le reste de ce fichier les explique et les étend ; **aucune
ne s'apprend en lisant le code** — elles viennent d'incidents mesurés, et plusieurs ont déjà été
« corrigées » par erreur faute d'être lues.

1. **Publier** = `./release.sh X.Y.Z`, puis rédiger le `CHANGELOG`, puis committer avec de vraies
   notes et taguer. Ne JAMAIS éditer les numéros de version à la main (un décalage entre
   `APP_VERSION` et `CACHE` casse la mise à jour du service worker). **Jamais de `git push` sans
   demande explicite.**
2. **Avant chaque commit** : `npm run check` (les 28 garde-fous statiques du script `check` de
   `package.json` — syntaxe JS **et CSS**, couleurs, classes émises **et stylées**, échelles, service
   worker, actifs vendorisés, entrées de fichier, SQL, ids, exports de test, lexique, guide, tokens,
   fonctions, hashs CSP…) et `npm test` (Chromium **et** WebKit). Si le CSS a changé : `npm run design:build`.
   **La passe d'audit qui vaut avant un commit est la COMPLÈTE** (`npm run audit` sans argument) ;
   `npm run audit -- <noms>` n'est qu'un accélérateur d'itération et s'annonce « PARTIELLE ».
3. **Toute édition du script inline exige `node scripts/csp-hashes.mjs`.** Sans cela, la CSP par
   hashs bloque le seul script de l'application et **elle ne démarre plus**. Le piège s'est produit
   trois fois ; `npm run check` le détecte désormais.
4. **`esc()` sur toute donnée affichée.** C'est la SEULE barrière anti-XSS (la CSP monofichier
   impose `'unsafe-inline'` pour les styles). Ne jamais interpoler une valeur externe brute dans un
   attribut ou un `style=` : couleur → `safeColor()`, image → `safeImg()`, identifiant → `esc()`.
   Depuis v4.44.0 elle échappe aussi **l'apostrophe** (`&#39;`) : elle ne pouvait pas rester
   suspendue à l'invariant non vérifié « aucun attribut n'est délimité par une apostrophe ». Le
   **backtick reste intact**, et c'est une décision mesurée, pas un oubli — l'échapper tuait le
   code en ligne du mini-Markdown (`mdInline` échappe d'abord, reconnaît ensuite : 3 tests rouges)
   pour zéro sûreté, le backtick n'étant pas un métacaractère HTML.
5. **Toute donnée entrante passe par `migrate()` / `sanitizeCats()`** — chargement, import, ZIP,
   duplication ET pull cloud. N'ajoutez jamais un chemin qui contourne ces points d'entrée.
   **`migrate()` NE LIT PLUS QU'UN SEUL FORMAT (v5.0.0, étape D)** : le v4 à pool. Il normalise, il
   borne, il convertit EN PLACE les renommages internes du chantier v5 — mais il ne sait plus lire
   un fichier v3, et c'est délibéré : un convertisseur embarqué serait du code mort dès la
   migration finie, et du code mort dans un logiciel d'urgence vitale est une dette qu'on finit par
   payer. La reprise d'un export v3 vit **hors** de l'application (`docs/conversion-v3-vers-v4.md`).
6. **Tout identifiant servant de CLÉ d'objet passe par `safeId()`** (`__proto__` banni) et les
   tables temporaires par `Object.create(null)` : sinon, pollution de prototype.
7. **Aucune couleur littérale hors déclaration de token** (`--…`). Vérifié par
   `scripts/check-colors.mjs`.
8. **Les registres ne se mélangent pas** (tokens `--crit`, `--warn`, `--ok`, `--act` ; réécrite en
   v5.38, A407) : **rouge** = ce qui TUE si on l'oublie, et l'alarme active — rien de permanent n'est
   rouge ; **ambre** = là où l'on risque de SE TROMPER (dose, dilution, seuil), et l'échéance ;
   **vert** = fait, ou système nominal (le « ● SESSION » de l'ECAM) ; **bleu** = l'action et le bloc
   courant. Ce qui tourne normalement et ne demande rien n'a PAS de couleur (poste de pilotage sombre).
   Une catégorie n'est jamais plus proche d'un registre que deux catégories entre elles (A408). Une
   couleur n'est JAMAIS seule : toujours un glyphe et un mot.
9. **Plancher typographique 11 px, partout.** Cibles tactiles ≥ 44 px dans le mode crise (halo
   `::after` admis pour ne pas épaissir la zone haute), ≥ 32 px ailleurs. Champs ≥ 16 px sur écran
   tactile (sous 16 px, Safari iOS zoome au focus et les taps se perdent).
10. **Toute hauteur relative à la fenêtre s'écrit `calc(100dvh / var(--zf,1))`.** Le réglage de
    taille du texte est un `zoom` sur `<html>` : un `vh` nu se fait agrandir par lui et le bas de
    l'écran devient inatteignable. Idem pour toute mesure JS réinjectée : diviser par `zoomF()`.
    **ET LES SEUILS DE LARGEUR NE SONT PAS DES MEDIA QUERIES (v4.73.1)** : sous zoom, la mise en
    page dispose de `largeur ÷ zoom` (331 px sur un écran de 430 à 130 %) alors qu'une media query
    mesure la fenêtre du PÉRIPHÉRIQUE et répond 430 — un palier de compression ne se déclenche donc
    jamais quand on en a le plus besoin. Les paliers de la rangée de commandes passent par les
    classes `html.zw560/430/400/360` posées par `syncZoomWidth()` ; à zoom 1 elles sont l'équivalent
    exact des `max-width` qu'elles remplacent. `@container` est ÉCARTÉ : `container-type` implique
    `contain:layout`, donc casserait tout descendant `fixed`.
11. **Le mode crise n'est jamais interrompu** : aucune modale, aucune synchro intrusive, aucun
    défilement automatique, aucune notification flottante. Une alarme s'annonce sur place.
12. **~~Ne jamais supprimer un champ du modèle~~ — RÈGLE LEVÉE EN v5.0.0, par décision explicite
    de l'auteur, et remplacée par celle-ci** : *un changement de modèle qui casse les clients
    antérieurs exige un CHEMIN DE REPRISE écrit AVANT le changement, et hors de l'application.*
    La règle d'origine — « un export v3 doit rester lisible par un client antérieur » — a tenu
    tant que le modèle s'AJOUTAIT. Elle est devenue le principal obstacle au modèle v4, où six
    champs devaient DISPARAÎTRE : la respecter aurait exigé un miroir par champ renommé, donc de
    doubler la surface du modèle pour toujours.
    **CE QUI LA REMPLACE N'EST PAS « on casse quand on veut »** : (a) le chemin de reprise existe
    et il est écrit d'abord (`docs/conversion-v3-vers-v4.md`) ; (b) les données LOCALES ne sont
    jamais cassées par une mise à jour que l'utilisateur n'a pas choisie — les renommages internes
    se convertissent EN PLACE dans `migrate` ; (c) la rupture est annoncée dans les notes de
    version. Ajouter un champ reste libre ; en retirer un engage ces trois obligations.
13. **Aucune dépendance runtime**, aux exceptions vendorisées près : pdf.js et, depuis v5.14,
    jsQR (chacune chargée paresseusement, précachée dans son cache versionné, gardée par
    `check-vendor`). Tout fichier servi doit entrer dans `ASSETS` (`sw.js`). **Des POLICES
    embarquées** (`vendor/fonts/` : Source Serif 4 depuis v4.61.0, puis Manrope et IBM Plex Mono
    depuis v5.6 — trois familles, quatre fichiers woff2, SIL OFL, tailles en octets dans
    `vendor/fonts/README.txt`) : ce n'est pas une dépendance runtime — aucun code, aucun appel
    réseau — mais des ACTIFS SERVIS, donc soumis à la même règle (entrée dans `ASSETS`,
    `font-src 'self'`, trois tokens de famille gardés par `check-fonts`, mise à jour = décision
    explicite comme pdf.js).
14. **Une suppression de composant se VÉRIFIE au grep** (zéro émission hors CSS) et emporte son CSS,
    ses commentaires et la doc qui le cite. Une purge à moitié faite est pire qu'aucune purge : la
    doctrine affirme alors un nettoyage qui n'a pas eu lieu — c'est arrivé en v4.25.0, et le CSS
    d'une classe encore ÉMISE (`.pl-stp`) est parti avec, faisant disparaître le registre ⚠ d'une
    étape vitale pendant six versions.
15. **Le partage de session est un miroir ADDITIF, jamais une dépendance.** Aucun chemin
    d'interface n'attend jamais un appel réseau du partage — ni au tap, ni au rendu, ni à la fin de
    session ; couper le réseau ne doit changer, chez l'hôte, **qu'un mot dans le quai d'état**. Et
    **aucun texte libre ne traverse le réseau** : ce n'est pas un filtrage mais une propriété du
    format transmis (`shareSnap`/`shareDiff` ne portent que des références et des heures — le
    libellé d'un repère reste sur l'appareil qui l'a écrit). Une seule chaîne saisie voyage, et ce
    n'est pas un texte libre dans l'application : le **rôle** du participant, choisi dans un
    `<select>` de neuf intitulés — le serveur le borne à 24 caractères sans imposer la liste, donc
    ne jamais transformer ce `<select>` en champ. Les deux moitiés de cette règle sont
    la promesse faite aux utilisateurs dans la notice de l'écran d'entrée et au registre RGPD
    (`docs/deploiement-et-conformite.md` § 3.1) : les changer, c'est changer un document opposable.

## Avant toute modification — la méthode pour tout prendre en compte

**POURQUOI CETTE SECTION (audit des instructions, 31/10/2026).** La doctrine compte plus de 500
décisions numérotées, réparties sur une cinquantaine de fichiers, et **beaucoup s'amendent ou se
renversent** (« amende A383 », « renverse A126 »). Une demande qui ne lit que le code, ou que la
première entrée trouvée, défait une décision récente sans le savoir. Ce fichier ne peut pas tout
contenir (il a déjà été tronqué en silence à 797 Ko) ; il dit donc **comment chercher**, et c'est
non négociable :

1. **Lire la doctrine que le code cite.** Autour de chaque ligne touchée, les commentaires
   renvoient à leur source : `A‹n›` (décisions, `docs/decisions/lot-*.md`), `doctrine-js.md J‹n›`,
   `doctrine-css.md C‹n›`. Ouvrir ces entrées **avant** d'éditer — un commentaire resserré n'est
   qu'un renvoi, le détail (et le piège) est dans le fichier cité.
2. **Chercher par NOM, pas seulement par sujet** : chaque fonction, classe, `#id`, clé de stockage
   ou libellé affiché qu'on touche se cherche dans la doctrine —
   `grep -rn "nomDeFonction\|.classe\|libellé" docs/decisions/` — puis la **carte par sujet**
   ci-dessous donne les lots à relire.
3. **La dernière décision gagne.** Pour toute entrée trouvée, chercher ses amendements :
   `grep -rn "A383\b" docs/decisions/` — une entrée plus récente peut l'amender, la renverser ou la
   clore. Le numéro le plus élevé fait foi.
4. **Ne jamais reproposer une forme refusée.** La plupart des lots de design se terminent par
   des « formes refusées / écartées » (par l'auteur, sur maquette) :
   `grep -rln "refusée\|écartée" docs/decisions/` sur le sujet avant de proposer un dessin.
5. **Suivre les couplages** — une fonctionnalité n'est finie que si ce qui la RÉPÈTE suit
   (garde-fou entre parenthèses quand il existe) :
   - modèle de données : `migrate()`/`sanitizeCats()`/`migrateProtocol()` (règle 5), le commentaire
     « MODÈLE DE DONNÉES » en tête d'`index.html`, le prompt IA `AI_PROMPT` (`audit-prompt`), les
     deux aides d'exemple `seed()`/`seed2()`, et `docs/conversion-v3-vers-v4.md` si un champ part
     (règle 12) ;
   - un geste ou un libellé de session : `GUIDE_ETAPES`/`GUIDE_GESTES`/`GLOSSAIRE`
     (`check-guide`, `audit-guide`) ; tout mot affiché : lexique fermé aide · protocole · données
     (`check-lexique`, A461 ; « référence » au sens du type refusé depuis A623) ;
   - ce qui sort de l'appareil : registre RGPD `docs/deploiement-et-conformite.md` § 3-3.2 ET
     notice de `#joinScreen` (règle 15) ; toute sortie individualisée : § 2 réglementaire **avant**
     le code ;
   - schéma serveur : `supabase/schema.sql` (à rejouer : le dire dans les notes de version) et
     `supabase/rls-tests.sql` (syntaxe des deux : `check-sql`) ;
   - une clé locale : `WIPE_SPACE_KEYS` (A290) ; un fichier servi : `ASSETS` de `sw.js`
     (`check-sw`) ; une fonction exportée au test : `__ac_test__` (`check-actest`) ;
   - une surface capturée (crise, accueil, quai, menu ⋯) : `node design/capture.mjs` puis
     `npm run design:build` ; une surface décrite : `design/ds/GUIDELINES.md` (rédigé à la main,
     rien ne signale sa péremption).
6. **Écrire la décision.** Toute décision nouvelle prend le numéro A suivant (A512 au lot v5.57, A502-A510 et A513-A585 au lot v6.0, A586 au lot v5.94, A587-A589 au lot v5.95, A590-A592 au lot v5.96, A593 au lot v5.97, A594-A598 au lot v5.98, A599-A606 au lot v5.100, A607-A612 au lot v5.104, A613-A642 au lot v5.107, A643-A650 au lot v5.111, A651-A653 au lot v5.112, A654 au lot v5.113, A655-A656 au lot v5.114, A657-A658 au lot v5.114.1, A659-A663 au lot v5.115, A664-A675 au lot v5.115.1, A676-A684 au lot v5.115.2, A685-A688 au lot v5.116, A689-A693 et A695-A697 au lot v5.116.1, A698-A699 au lot v5.117, A700 au lot v5.118, A701-A702 au lot v5.119, A703 au lot v5.119.2, A704 au lot v5.119.3, A706-A715 au lot v5.119.4, A716-A722 au lot v5.119.5, A723-A724 au lot v5.120, A725 au lot v5.121, A726-A727 au lot v5.122, A728 au lot v5.123, A729 au lot v5.123.1, A730 au lot v5.124, A731 au lot v5.124.1, A732 au lot v5.124.2, A733 au lot v5.124.3, A734 au lot v5.124.4, A735-A738 au lot v5.125, A739 au lot v5.126, A740 au lot v5.126.1, A741-A742 au lot v5.126.2, A743 au lot v5.126.3, A744 au lot v5.126.4, A745 au lot v5.126.5, A746-A747 au lot v5.126.6, A748 au lot v5.127, A749 au lot v5.127.1, A750 au lot v5.127.2, A751 au lot v5.128, A752 au lot v5.129, A753 au lot v5.130, A754 au lot v5.131, A755 au lot v5.132, A756 au lot v5.133, A757 au lot v5.134, A758 au lot v5.134.1, A759 au lot v5.135, A760-A761 au lot v5.135.1, A762-A763 au lot v5.135.2, A764-A765 au lot v5.136, A766 au lot v5.137, A767 au lot v5.137.1, A768 au lot v5.137.2, A769 au lot v5.137.3, A770 au lot v5.137.4, A771 au lot v5.138, A772-A776 au lot v5.139, A777-A779 au lot v5.139.1, A780 au lot v5.139.2, A781 au lot v5.140, A782-A783 au lot v5.141, A784 au lot v5.142, A785 au lot v5.143, A786 au lot v5.144, A787 au lot v5.145, A788 au lot v5.146, A789 au lot v5.146.1, A790-A791 au lot v5.147, A792 au lot v5.148, A793 au lot v5.148.1, A794 au lot v5.148.2, A795 au lot v5.148.3, A796 au lot v5.149, A797-A799 au lot v5.150, A800-A801 au lot v5.150.1, A802 au lot v5.150.2, A803 au lot v5.151, A804 au lot v5.152, A805 au lot v5.153, A806-A807 au lot v5.154, A808 au lot v5.155, A809-A810 au lot v5.156, A811-A818 au lot v5.157, A819-A825 au lot v5.158, A826-A827 au lot v5.158.1, A828 au lot v5.159, A829-A830 au lot v5.160, A831 au lot v5.161, A832 au lot v5.162, A833-A835 au lot v5.163, A836 au lot v5.163.1, A837-A839 au lot v5.164, A840 au lot v5.164.1, A841-A843 au lot v5.165, A844 au lot v5.166, A845 au lot v5.167, A846 au lot v5.168, A847 au lot v5.169, A848-A849 au lot v5.170, A850-A851 au lot v5.171, A852 au lot v5.172, A853 au lot v5.173, A854 au lot v5.174, A855 au lot v5.175, A856-A862 au lot v5.176, A863-A869 au lot v5.177, A870 au lot v5.177.1, A871-A873 au lot v5.178, A874 au lot v5.178.1, A875-A876 au lot v5.179, A877-A879 au lot v5.180, A880-A882 au lot v5.181, A883 au lot v5.181.1, A884-A885 au lot v5.181.2, A886 au lot v5.182, A887-A889 au lot v5.183, A890 au lot v5.183.1, A891 au lot v5.184, A892 au lot v5.185, A893 au lot v5.186, A894 au lot v5.187, A895 au lot v5.188, A896 au lot v5.189, A897 au lot v5.190 — A705 non attribué ;
   le plus haut : `grep -rhoE '^#+ A[0-9]+' docs/decisions | grep -oE '[0-9]+' | sort -n | tail -1`)
   dans le fichier de SON lot (`docs/decisions/lot-vX-Y.md`, créé au besoin), avec ses
   formes refusées s'il y en a ; puis une ligne dans la carte ci-dessous ET dans
   `docs/README.md`, et l'entrée `CHANGELOG.md`. Jamais de doctrine détaillée dans CE fichier.

## Où trouver quoi

**LA DOCTRINE DÉTAILLÉE VIT DANS `docs/decisions/`** (depuis la v5.10.3 : ce fichier avait
atteint 797 Ko et était tronqué EN SILENCE par tout outil IA). Ces fichiers sont **normatifs** ;
on les consulte À LA DEMANDE avant de toucher leur sujet (méthode ci-dessus). Le numéro A est
l'adresse (« cf. A140 ») : le classement est CHRONOLOGIQUE, par lot, jamais par thème.
**L'index fin — une ligne par décision, A1 → A897 — est `docs/README.md`.** Ci-dessous : la liste
des fichiers, puis la carte par sujet.

### Les fichiers

| Fichier | Plage | Sujet |
|---|---|---|
| [`conventions-de-code.md`](docs/decisions/conventions-de-code.md) | — | Doctrine PAR COMPOSANT (antérieure à v5.10.3, amendée depuis) : chercher par intitulé, cf. carte par sujet |
| [`doctrine-css.md`](docs/decisions/doctrine-css.md) / [`doctrine-js.md`](docs/decisions/doctrine-js.md) | C1-C135 / J1-J239 | Les commentaires longs du `<style>` et du script, repris à l'octet : un renvoi « C‹n› » / « J‹n› » dans le code se résout ici |
| [`garde-fous-et-audits.md`](docs/decisions/garde-fous-et-audits.md) | — | L'histoire et la raison de chaque garde-fou `check-*` et de chaque piège de harnais (ex-« Avant chaque commit ») |
| [`refonte-v5-6.md`](docs/decisions/refonte-v5-6.md) | A1-A112 | Refonte « verre clinique, mat » : capsule, quai, volets, trois matières |
| [`lots-v5-7-a-v5-9.md`](docs/decisions/lots-v5-7-a-v5-9.md) | A113-A132 | Retour au bloc, tri vivant, atelier d'import |
| [`lot-v5-10.md`](docs/decisions/lot-v5-10.md) · [`-10-1`](docs/decisions/lot-v5-10-1.md) · [`-10-2`](docs/decisions/lot-v5-10-2.md) | A133-A158 | La Page devient un document ; audits design et code externes |
| [`lot-v5-11.md`](docs/decisions/lot-v5-11.md) | A159-A169 | L'atelier d'import dit où ça va (destination par rangée) |
| [`lot-v5-12.md`](docs/decisions/lot-v5-12.md) | A170-A197 | Sélection multiple, titres repliables ; 2ᵉ chapitre = lot v5.13 (clavier ouvert, A192-A197) |
| [`lot-v5-14.md`](docs/decisions/lot-v5-14.md) | A198-A221 | Partage SANS serveur (direct, QR, par l'écran), modèle de menace |
| [`lot-v5-15.md`](docs/decisions/lot-v5-15.md) · [`-16`](docs/decisions/lot-v5-16.md) | A222-A226 | Barres flottantes lisibles ; multi-import, QR agrandis |
| [`lot-v5-17.md`](docs/decisions/lot-v5-17.md) | A227-A237 | Barre de sélection sur une ligne, moniteur multi-minuteurs, écrans véridiques, anneau de focus posé à la main |
| [`lot-v5-18.md`](docs/decisions/lot-v5-18.md) | A238-A268 | L'accueil sans mécanisme : union des bibliothèques, colonne gauche qui filtre |
| [`lot-v5-19.md`](docs/decisions/lot-v5-19.md) | A269-A285 | Colonne à trois étages, halo vérifié en capture, garde-fous tokens/ids/fonctions |
| [`lot-v5-20.md`](docs/decisions/lot-v5-20.md) | A286-A296 | Rail A→Z sous ce qui coiffe, défileurs gardés, assainissement mesuré, `WIPE_SPACE_KEYS` |
| [`lot-v5-21.md`](docs/decisions/lot-v5-21.md) | A297-A307 | `state.scope` → `homeScope()`, gestionnaire de catégories par bibliothèque, passation de la main |
| [`lot-v5-22.md`](docs/decisions/lot-v5-22.md) | A308-A316 | Gestionnaire de catégories en liste, curseur de teinte OKLCH, rail 280 px |
| [`lot-v5-23.md`](docs/decisions/lot-v5-23.md) · [`-24`](docs/decisions/lot-v5-24.md) | A317-A329 | Partage « seamless » : panne détectée, retour seul, « Connexion perdue », feuille qui dit quoi faire |
| [`lot-v5-25.md`](docs/decisions/lot-v5-25.md) · [`-26`](docs/decisions/lot-v5-26.md) | A330-A332 | Écran de démarrage d'une aide ; arrivée sur une aide (anneaux du quai) ; la panne et les gestes |
| [`lot-v5-27.md`](docs/decisions/lot-v5-27.md) | A333-A335 | « Reprendre » après une complication (renverse A126), barre « ↩ Bloc », éclair `bolt` |
| [`lot-v5-28.md`](docs/decisions/lot-v5-28.md) | A336-A343 | Terminer la session, menu ⋯, méta d'accueil, retrait du parcours, moniteur, dernier repère |
| [`lot-v5-29.md`](docs/decisions/lot-v5-29.md) | A344 | La Page : l'arbre est le fil (voies, impression) |
| [`lot-v5-30.md`](docs/decisions/lot-v5-30.md) | A345-A376 | LA REFONTE v5 — échelle typo A6 NORMATIVE, étapes CRITIQUE/VIGILANCE en mots, quai, accueil en cartes, deux matières de fenêtre, échelle des contrôles, un seul dessin du parcours |
| [`lot-v5-31.md`](docs/decisions/lot-v5-31.md) · [`-32`](docs/decisions/lot-v5-32.md) | A377-A382 | La coche lance / compte / le bloc minute ; ne pas anticiper ; le MOMENT d'une étape (`from`, `repeat`) |
| [`lot-v5-33.md`](docs/decisions/lot-v5-33.md) | A383-A387 | Éditeur : « Réglages » par étape ; partage : invité figé, hôte qui consulte une autre aide |
| [`lot-v5-34.md`](docs/decisions/lot-v5-34.md) · [`-35`](docs/decisions/lot-v5-35.md) | A388-A391 | Parcours : un dessin, trois lieux ; accueil en une colonne ; « Essayer » fidèle ; Page (voies) |
| [`lot-v5-36.md`](docs/decisions/lot-v5-36.md) | A392-A395 | Impression de la Page, export d'une sélection, « Branche », jalon en ligne « SI » |
| [`lot-v5-37.md`](docs/decisions/lot-v5-37.md) | A396-A399 | La revue « à tout moment » (bloc `review`), la bande des repères (`item.poso`) |
| [`lot-v5-38.md`](docs/decisions/lot-v5-38.md) | A400-A417 | Audit UX : registres réécrits (règle 8), nom court, pliables, alias de tokens purgés |
| [`lot-v5-39.md`](docs/decisions/lot-v5-39.md) | A418-A439 | Sommaire des PDF, filtre par nom, feuille « Affichage », retour système en pile réelle (A430), Administration, charge |
| [`lot-v5-40.md`](docs/decisions/lot-v5-40.md) · [`-41`](docs/decisions/lot-v5-41.md) | A440-A448 | Compteur qui relance un minuteur ; porte « Ajouter » de l'éditeur, recherche |
| [`lot-v5-42.md`](docs/decisions/lot-v5-42.md) · [`-43`](docs/decisions/lot-v5-43.md) | A449-A451 | La revue se dessine (jauge) ; le parcours suit l'arbre (deux crans) ; case maîtresse, rendu Linux |
| [`lot-v5-44.md`](docs/decisions/lot-v5-44.md) | A452-A459 | L'éditeur Markdown des références (liens PDF, tableaux, collage, relecture `mdLint`) |
| [`lot-v5-45.md`](docs/decisions/lot-v5-45.md) · [`-46`](docs/decisions/lot-v5-46.md) · [`-47`](docs/decisions/lot-v5-47.md) | A460-A466 | Apprentissage : lexique fermé (A461), un nom par vue, brouillon par défaut, lien direct `#a=`, « Prendre en main » |
| [`lot-v5-48.md`](docs/decisions/lot-v5-48.md) | A467-A472 | L'exercice guidé (le guide suit l'app) ; barre Markdown au-dessus du clavier iOS |
| [`lot-v5-49.md`](docs/decisions/lot-v5-49.md) | A473-A474 | Déconnexion d'un seul appareil, deux compteurs dans la capsule ; jauge du seuil dans l'étiquette |
| [`lot-v5-50.md`](docs/decisions/lot-v5-50.md) | A475-A477 | Les COLLECTIONS (rangement personnel), barre de sélection en tiroir, « Avec qui ? » |
| [`lot-v5-51.md`](docs/decisions/lot-v5-51.md) · [`-52`](docs/decisions/lot-v5-52.md) | A478-A484 | Qui crée une bibliothèque, demandes, l'administrateur voit tout ; tête de feuille ; design system relevé |
| [`lot-v5-53.md`](docs/decisions/lot-v5-53.md) · [`-54`](docs/decisions/lot-v5-54.md) | A485-A493 | La colonne dit « avec qui » ; bibliothèques vides ; l'anneau d'ouverture suit la modalité |
| [`lot-v5-55.md`](docs/decisions/lot-v5-55.md) | A494-A495 | Administration devient une page à sections |
| [`lot-v5-56.md`](docs/decisions/lot-v5-56.md) | A496-A498 | La collection se choisit à la création ; le voile d'une feuille absorbe le tap ; tête du menu des catégories |
| [`lot-v5-57.md`](docs/decisions/lot-v5-57.md) | A499-A501, A511-A512 | « Tout est prêt » ; pastille du compte sur l'avatar « Moi » ; colonne gauche sous la barre d'état iPad ; A511 : paysage bas, quai à mots entiers, correctifs de mesure ; A512 : zones sûres latérales |
| [`lot-v6-0.md`](docs/decisions/lot-v6-0.md) | A502-A510, A513-A585 | REFONTE « Natif » (cible décidée ; implémentée par lots, v5.58 à v5.66) : verre clair, onglets au téléphone, grand titre, listes groupées, cases rondes, feuilles du bas, moniteur ; arbitrages après mesure (A510) |
| [`lot-v5-94.md`](docs/decisions/lot-v5-94.md) | A586 | Liens d'application (`#creer`, `#acces-direct`, `#bibliotheques`…), Moi › « Liens et raccourcis », raccourcis du manifeste, limite d'iOS |
| [`lot-v5-95.md`](docs/decisions/lot-v5-95.md) | A587-A589 | Accueil à l'échelle (v5.95.0) : vos collections en tête, répertoire « Tout » qui se plie, réglage « comme avant », provenance sur la tuile |
| [`lot-v5-96.md`](docs/decisions/lot-v5-96.md) | A590-A592 | La rangée « En cours » redevient la bande de session : sans étoile, Reprendre et Terminer… de retour, contour vert en sombre ; la carte « Session terminée » suit (sans liseré, avant « En cours ») |
| [`lot-v5-97.md`](docs/decisions/lot-v5-97.md) | A593 | L'établi de l'éditeur de référence : texte et aperçu alignés en deux cartes, liés dans les deux sens, poignée de largeur (amende A546) |
| [`lot-v5-98.md`](docs/decisions/lot-v5-98.md) | A594-A598 | La poignée suit le doigt ; l'accueil du téléphone dit ses bibliothèques (titre, liste dans « Afficher ») ; des dizaines de collections (les 5 récentes, « Toutes les collections », « Garder en tête ») |
| [`lot-v5-100.md`](docs/decisions/lot-v5-100.md) | A599-A606 | La barre de sélection en matière système ; L'ARCHITECTURE CIBLE « lanceur + catalogue » (par lots) ; lot 1 : le catalogue ajouté, le dock glissé ; retour système et volets ; la pastille du dock glisse ; lots 2-3 : l'accueil lanceur, la colonne ne filtre plus |
| [`lot-v5-104.md`](docs/decisions/lot-v5-104.md) | A607-A612 | Le Markdown de Notion (emphase imbriquée, barré, listes sur 6 niveaux) ; image « Pleine », Plan en arbre, pastille de provenance, sélection sans voile ; tableau (grille rouverte, en-têtes, `<br>`) ; blocs (« ＋ », sélection multiple, déplacer plusieurs blocs, bloc vidé) ; import (renommer, verser dans une référence) |
| [`lot-v5-107.md`](docs/decisions/lot-v5-107.md) | A613-A642 | Le suivi : notes et tâches, pour moi ou pour l'équipe ; « À faire » (par priorité, par élément) ; table `aid_followups` ; volet « Suivi » des éditeurs ; pastille sous le titre ; « ‹ Accueil » d'une collection ; barre de sélection en bas en large ; sélection sur place depuis l'accueil ; rangée sans catégorie alignée ; « · » jamais en tête de ligne ; renommer à l'import en touchant le titre ; cases natives rondes, « protocole » partout ; tâche liée visible des deux côtés ; échéance passée ; recherche dans tout choix d'aide ; « À faire » en page ; menus ancrés au bureau ; « Créer » aux Bibliothèques ; page Notion dans l'éditeur ; sélection de blocs au cadre ; « Modifier » sans attente ; suivi de l'éditeur stable ; déroulants flottants au bureau ; ****gras**** ; plus aucune fenêtre centrée de choix ; image dans un élément de liste |
| [`lot-v5-111.md`](docs/decisions/lot-v5-111.md) | A643-A650 | Le POSTE PARTAGÉ se connecte par le téléphone (QR, nombre de contrôle, deux secrets, session propre au poste créée et liée par la fonction `link-claim`, revue de sécurité) ; ce qu'un poste partagé ne fait pas (A647) ; aucun mot de passe, jeton de 900 s (A648) ; notification au-dessus de la barre d'onglets, filtres de « Tout » ancrés, poste qui se déclare terminé (A649) ; heures de fin de garde ; effacement jamais pendant une session ni avant le dépôt des sessions ; sauvegarde en ligne d'une session en cours ; verrou après réouverture ; « Appareils connectés » ; `camera=(self)` |
| [`lot-v5-112.md`](docs/decisions/lot-v5-112.md) | A651-A653 | Se connecter : Temporaire ou Permanente (rien d'office), le code à viser dans la page, la connexion temporaire par e-mail (`link_self`), « un appareil connecté » au lieu du téléphone, carte du poste à une sortie, bande neutre ; l'accueil « Chargement de votre compte… » au premier tirage (A653) |
| [`lot-v5-113.md`](docs/decisions/lot-v5-113.md) | A654 | Les règles de la connexion temporaire réglables dans Administration › Règles (pour toute l'application), appliquées par le serveur (`temp_rules`, RLS restrictives, durée max) ; Administration et suppression du compte toujours interdites |
| [`lot-v5-114.md`](docs/decisions/lot-v5-114.md) | A655-A658 | L'appareil déconnecté à distance s'arrête aussitôt, et le serveur lui ferme les tables (`link_dead`) ; « Connecter un appareil » refait : liste dans Moi, viseur titré, une étape à la fois, « gérer » ; A657 : le filet d'un parcours d'historique ne veille que le sien ; A658 : déconnecté pendant une synchro |
| [`lot-v5-115.md`](docs/decisions/lot-v5-115.md) | A659-A663 | Les corrections de l'audit complet : filets de session qui ne se déclenchaient pas (rappel critique, compte d'étapes, ancre des minuteurs, « Continuer seul » sans attente), Moi › Alarmes, éditeur et import (bloc supprimé, fichier d'IA sans état en Brouillon — amende A129), synchro sans re-rendu en soin, versions des protocoles, œ/æ repliés (`txNormMap`), impression depuis le sombre, message si l'app ne démarre pas ; A663 : serveur à rejouer, `link-claim` exige `APP_ORIGIN` (amende A650) |
| [`lot-v5-115-1.md`](docs/decisions/lot-v5-115-1.md) | A664-A675 | Les corrections de l'audit de sécurité (client et outillage) : ids hérités d'`Object.prototype` refusés (`badKey`), partage (chemin vivant nettoyé, un canal = un participant, signalisation de l'hôte seul, SDP validé), `migrate` borné, import (documents sous id neuf, pas de suppression importée, regex bornées), effacement complet, connexion temporaire interrompue fermée, note d'équipe liée à sa bibliothèque, garde anti-iframe ; constats serveur listés, en attente de décision |
| [`lot-v5-115-2.md`](docs/decisions/lot-v5-115-2.md) | A676-A684 | Audit de sécurité, suite : le SERVEUR (à rejouer) — session de poste qui ne survit plus (`link_end`, `link_purge`), `updated_at` non antidatable, plafond de `link_open`, listes d'administration fermées au poste (`admin_reads`), `share_push` typé (`share_val_ok`), auteur d'une note posé par le serveur, forme des identifiants ; `?__actest` réservé au test, empreintes des actifs vendorisés ; A684 : régression de la v5.115.1 corrigée (canal direct fermé à tort) ; reste ouvert : invitation avec acceptation, quotas |
| [`lot-v5-116.md`](docs/decisions/lot-v5-116.md) | A685-A688 | Invitation avec acceptation (`memberships.pending`, `my_invitations`, `answer_invitation` ; Moi › Bibliothèques : Refuser · Rejoindre) ; quotas par espace réglables dans Administration › Règles, avec leur guide (`app_settings.quotas`, `quota_check`, `set_quotas`, `quota_usage`) — serveur à rejouer |
| [`lot-v5-116-1.md`](docs/decisions/lot-v5-116-1.md) | A689-A693, A695-A697 | Les sept points restés ouverts de l'audit de sécurité : un document PDF appartient à un seul espace (`attClaim`, `attPlan`, réparation `attRepairShared`) ; `link-claim` borné (à redéployer) ; appareil temporaire — règles étendues et confirmation appliquée par le serveur (`link_touch`, `poste_locked`) ; `migrate` borne les champs inconnus (`borneInconnus`) ; CI épinglée par empreinte ; indexation des PDF bornée — serveur à rejouer |
| [`lot-v5-117.md`](docs/decisions/lot-v5-117.md) | A698-A699 | Le délai de revérification se règle par élément (`reviewEvery`, `reviewDue`, section calculée dans « À faire ») ; le volet des minuteurs et compteurs du téléphone en tuiles |
| [`lot-v5-118.md`](docs/decisions/lot-v5-118.md) | A700 | La frise du compte-rendu : repères, compteurs et complications dessinés sur un axe de temps (`sessFrise`) ; ce que le modèle ne date pas n'est pas tracé |
| [`lot-v5-119.md`](docs/decisions/lot-v5-119.md) | A701-A702 | Le volet des minuteurs du téléphone au dessin de la maquette : tuiles pleines, maintenir la tuile (amende A460 pour ce volet), le volet s'arrête après ses instruments ; « △ À revérifier » retrouve son glyphe (amende A347) |
| [`lot-v5-119-2.md`](docs/decisions/lot-v5-119-2.md) | A703 | La fenêtre d'une bibliothèque s'ouvre au-dessus d'Administration (ordre du document = ordre d'empilement des fenêtres, A616) |
| [`lot-v5-119-3.md`](docs/decisions/lot-v5-119-3.md) | A704 | Les règles de la connexion temporaire au sélecteur segmenté de l'app : la pastille glisse au tap et au doigt, peinte sur place |
| [`lot-v5-119-4.md`](docs/decisions/lot-v5-119-4.md) | A706-A715 | Les corrections de l'audit de bugs : partage (celui qui poursuit seul, reprises sans régression, hub direct, `cxb`), sessions (une vive par aide, texte archivé, enregistrements automatiques), accueil et catalogue, éditeurs et import, compte et synchro (réconciliation paginée, deux onglets, 401), mode crise, affichage — serveur à rejouer ; A713 : « Créer » reste aux Bibliothèques, cibles à 32 px gardées par `audit-a11y` ; A714 : l'hôte écrit toujours, même après avoir donné la main (amende A302) ; A715 : onglets du téléphone, seul le courant garde son mot quand ils ne tiennent plus ; A705 non attribué |
| [`lot-v5-119-5.md`](docs/decisions/lot-v5-119-5.md) | A716-A722 | Le compte de « Horodater » suit tout repère (`paintTkKey`) ; un minuteur ou un compteur renommé se relit dans tout l'éditeur, focus gardé (`edRedoKeepFocus`) ; A717 : la barre d'onglets se recale à chaque largeur (`ResizeObserver`, `tb-still`), un seul trait sous les collections ; A718 : une bibliothèque ne reste jamais sans membre (`last_member`, serveur à rejouer) ; A719 : « Gérer la bibliothèque » dans les filtres de « Tout » ; A720 : l'administrateur d'une bibliothèque peut la supprimer (`lib_delete`, serveur à rejouer) ; A721 : un lecteur ou un éditeur quitte une bibliothèque depuis Moi (amende A364) ; A722 : une suite de blocs sélectionnés en un seul cadre |
| [`lot-v5-120.md`](docs/decisions/lot-v5-120.md) | A723-A724 | Les titres du texte rédigé à trois crans (`#` 21 + filet, `##` 17,5, `###` 15), en lecture et dans l'éditeur de protocole ; corps de l'éditeur à 15 (amende la ligne « Protocole » du lot v5.30) ; A724 : « Ajouter un bloc » en pied ouvre un déroulant flottant au bureau |
| [`lot-v5-121.md`](docs/decisions/lot-v5-121.md) | A725 | Aux Bibliothèques, ce qu'on crée ou importe (aide, protocole, `.md`/`.zip` Notion, export) arrive dans la bibliothèque ET la catégorie ouvertes ; dans « Tout », les filtres valent contexte (étend A632) |
| [`lot-v5-122.md`](docs/decisions/lot-v5-122.md) | A726-A727 | Une liste dans un encadré se rend en liste (`qBody`) ; en lecture, une image seule tient dans les deux tiers de la fenêtre (`mdFigAr`, `fh1..6` — amende A608 en lecture seulement) |
| [`lot-v5-123.md`](docs/decisions/lot-v5-123.md) | A728 | Le sommaire d'un protocole dit où l'on est : la carte collante du téléphone écrit la section courante, le lien courant est marqué (`refTocSpy`) |
| [`lot-v5-123-1.md`](docs/decisions/lot-v5-123-1.md) | A729 | Coller le Markdown d'un autre protocole emporte ses images (`pImgAdopt`, même identifiant ; à l'ouverture de l'éditeur et à la saisie, jamais en lecture) |
| [`lot-v5-124.md`](docs/decisions/lot-v5-124.md) | A730 | Une bibliothèque ouverte se gère sous ses catégories (« Gérer la bibliothèque », `ctgMgrRows`) ; la colonne 1 retire alors ses portes générales (étend A719, amende A606) |
| [`lot-v5-124-1.md`](docs/decisions/lot-v5-124-1.md) | A731 | Import Notion : un chemin d'image à parenthèses (`NOTION_IMG`, groupe équilibré, reste linéaire) |
| [`lot-v5-124-2.md`](docs/decisions/lot-v5-124-2.md) | A732 | Import Notion : une rangée de tableau écrite sur plusieurs lignes se recolle (`notionRows`, `<br>`) |
| [`lot-v5-124-3.md`](docs/decisions/lot-v5-124-3.md) | A733 | Le premier chargement d'un compte tient jusqu'à la fin du tirage : pas de liste partielle « Aides » (`accFreshInit`, amende A653) |
| [`lot-v5-124-4.md`](docs/decisions/lot-v5-124-4.md) | A734 | Un premier chargement interrompu se reprend et se dit (`ac-sync-first-pending`, bannière « interrompu », « pas encore complète » au-delà de 20 s) |
| [`lot-v5-125.md`](docs/decisions/lot-v5-125.md) | A735-A738 | La recherche classe par pertinence (`qScore` : titre et code d'abord, mot entier avant fragment ; épingle et usage départagent) ; requête nettoyée (`qTerms` : ponctuation, article élidé, mots vides) ; extrait sur la meilleure ligne ; pluriel, trait d'union, unité collée ; champs d'une aide ajoutés à l'index (`ficheSnipPlus`) ; reste à décider : terme court en début de mot seulement |
| [`lot-v5-126.md`](docs/decisions/lot-v5-126.md) | A739 | La tolérance orthographique lit aussi le contenu (`libVocabCorps`, `spellFix` à deux vocabulaires : titre prioritaire, budget strict pour le contenu) ; l'extrait suit la requête montrée (`_qEff`) |
| [`lot-v5-126-1.md`](docs/decisions/lot-v5-126-1.md) | A740 | Les résultats d'une recherche en cartes séparées, 8 px entre deux, à toutes les largeurs (`.dir-grid.flat`) ; le répertoire garde ses listes groupées |
| [`lot-v5-126-2.md`](docs/decisions/lot-v5-126-2.md) | A741-A742 | Une recherche n'est lue comme un code de session que si elle en a la forme (`qJoinCode` : 8 d'un tenant ou 4 + 4, sans accent) — « ACR réfrac » n'en est plus un (amende J89) ; A742 : dans un PDF, surlignage et liens reviennent après un zoom aller-retour (mécanisme remplacé par A744) |
| [`lot-v5-126-3.md`](docs/decisions/lot-v5-126-3.md) | A743 | Dans un PDF, surlignage et liens se reposent à la nouvelle échelle dès le zoom (`pdfApplyScale`), sans attendre un rendu qui peut tarder ou échouer (complète A742, amende A554 ; mécanisme remplacé par A744) |
| [`lot-v5-126-4.md`](docs/decisions/lot-v5-126-4.md) | A744 | Les calques d'une page PDF (surlignage, liens) sont attachés à la page : en pourcentage, posés une fois (`pdfPaintOv`, `pdfPct`), jamais retirés ni recalculés — remplace le mécanisme d'A742-A743 |
| [`lot-v5-126-5.md`](docs/decisions/lot-v5-126-5.md) | A745 | Dans un PDF, les boutons de zoom et le redimensionnement gardent au centre la page qu'on regardait (`pdfRescale`) — sur un long document la vue changeait de page ; rectificatif : éprouver un témoin exige de recalculer les empreintes CSP |
| [`lot-v5-126-6.md`](docs/decisions/lot-v5-126-6.md) | A746-A747 | PDF : la place d'un mot surligné est mesurée au canevas (`pdfHlFrac`, `pdfNormMap`), plus estimée au nombre de lettres ; après un pincer la page sous les doigts est redessinée (`after`, filet au défilement posé) ; reste à décider : la netteté à fort zoom (vignette de détail, faite en A748) |
| [`lot-v5-127.md`](docs/decisions/lot-v5-127.md) | A748 | PDF net à tout zoom : au-delà du plafond de canevas, la zone visible est redessinée à pleine définition (`pdfDetail`, `pdfTileDensity`, `PDF_TILE_PX`) — jamais pendant un geste, annulable, mémoire bornée, rien à zoom ordinaire |
| [`lot-v5-127-1.md`](docs/decisions/lot-v5-127-1.md) | A749 | En sélection, la rangée « Annuler · Tout cocher » prend le verre quand la liste passe dessous (témoin `.pg-sent` observé faute de grand titre ; complète A540) |
| [`lot-v5-127-2.md`](docs/decisions/lot-v5-127-2.md) | A750 | Sur écran large, « Dans les documents » s'aligne sur la liste des résultats (`.doc-hits` : marge basse seule, le centrage de la colonne n'est plus écrasé) |
| [`lot-v5-128.md`](docs/decisions/lot-v5-128.md) | A751 | Exporter une aide ou un protocole : « Avec » ou « Sans les fichiers joints », toujours demandé dès qu'il y a une image ou un document ; « Sans » retire images, documents et leurs liens (`exportLeger`) ; le .zip prêt avant la question (feuille de partage d'iPhone) |
| [`lot-v5-129.md`](docs/decisions/lot-v5-129.md) | A752 | Une catégorie se crée DANS le sélecteur (éditeur, atelier d'import, « Ranger ») et y est choisie (`openPickMenu` `create`, `catCreerPour`) ; planches de l'atelier d'import à arbitrer |
| [`lot-v5-130.md`](docs/decisions/lot-v5-130.md) | A753 | L'atelier d'import en liste groupée au téléphone (feuille du bas) et en colonnes au bureau (`.imp-cols`, en-tête = bandeau) ; « Dans » : Nouveau ou Verser, puis la recherche |
| [`lot-v5-131.md`](docs/decisions/lot-v5-131.md) | A754 | Le texte d'un protocole : plafond mesuré (50 000 caractères), compteur dans l'éditeur, coupe dite à l'import et à la synchro ; 60 images gardées, mesurées |
| [`lot-v5-132.md`](docs/decisions/lot-v5-132.md) | A755 | La grille d'images : une image seule dans une case est une vignette ; « Mettre en grille » (`mdGrille`), colonnes choisies par l'auteur |
| [`lot-v5-133.md`](docs/decisions/lot-v5-133.md) | A756 | Import de l'export HTML de Notion (`notionHtml`) : les colonnes deviennent une grille |
| [`lot-v5-134.md`](docs/decisions/lot-v5-134.md) | A757 | Les vidéos dans un protocole (quatrième nature : MP4, MOV, WebM), stockées et synchronisées comme les PDF — serveur à rejouer |
| [`lot-v5-134-1.md`](docs/decisions/lot-v5-134-1.md) | A758 | Import HTML de Notion : nom d'image écrit autrement que l'archive (`notionLoose`), « illisible » ≠ « absente », image https en lien, repli sous une puce gardé dans la liste (`sousLi`) ; vidéo d'élément (étend A642) |
| [`lot-v5-135.md`](docs/decisions/lot-v5-135.md) | A759 | Images : 10 Mo par aide ou par protocole (`MAX_IMG_TOTAL`), compteur de la carte ; au-delà, la compression la plus douce qui suffit proposée (`imgPlan`, feuille `#imgzModal`, détail à 100 %) ; à l'import, le choix par rangée (`impImgFit`) — amende A754 |
| [`lot-v5-135-1.md`](docs/decisions/lot-v5-135-1.md) | A760-A761 | La synchro tire en deux temps et par lots bornés en octets (`restRows`, `syncLot`), écrit son curseur après chaque lot, envoie par lots (`syncDecoupe`) ; A761 : elle dit où elle en est (pastille qui compte, bandeau neutre et sa barre, arrêt dit) |
| [`lot-v5-135-2.md`](docs/decisions/lot-v5-135-2.md) | A762-A763 | Le bandeau de progression ne promet que la reprise, jamais une conservation (amende A761) ; A763 : les fichiers montent avec un délai à leur taille (`fileTimeout`) et se comptent |
| [`lot-v5-136.md`](docs/decisions/lot-v5-136.md) | A764-A765 | L'écran reste allumé pendant un gros rattrapage (`syncWakeVeut`, 30 min au plus) ; la réception des fichiers se compte ; régression v5.135.2 corrigée (`attFetchOne`) ; A765 : l'erreur de synchro dit son étape et le message du serveur, lots plus prudents |
| [`lot-v5-137.md`](docs/decisions/lot-v5-137.md) | A766 | Les images voyagent en fichiers : lignes allégées seulement à fichier confirmé (`imgStrip`, `ac-img-up`), réception en fond (`imgAttente`, `imgCarry`, `Sync.imgHydrate`), migrateur unique (`_imgMigrer`), fichiers envoyés même si la réception échoue — versions antérieures non supportées, serveur à rejouer |
| [`lot-v5-137-1.md`](docs/decisions/lot-v5-137-1.md) | A767 | Une vidéo suit l'espace de son protocole (`attClaim`, `attCopyDocs`) ; ce qui est « envoyé » se vérifie une fois par lancement et ce qui manque repart (`Sync._attVu`) ; une vidéo introuvable sur le serveur le dit (`attIntrouvable`) |
| [`lot-v5-137-2.md`](docs/decisions/lot-v5-137-2.md) | A768 | Une vidéo survit au démarrage : une seule liste de ce qui est cité pour tout ménage qui efface (`attCiteIds`) ; une suppression distante se revérifie au départ (`attDelSur`) ; récupération depuis mon Perso du serveur |
| [`lot-v5-137-3.md`](docs/decisions/lot-v5-137-3.md) | A769 | La carte des images se tient par chemin (`imgCarteNorm`) : plus de va-et-vient entre deux espaces ; une image refusée ne se renvoie pas de la session ; message d'une vidéo introuvable |
| [`lot-v5-137-4.md`](docs/decisions/lot-v5-137-4.md) | A770 | Un fichier introuvable partout n'est plus recherché à chaque synchro (30 min de répit, `attAbsentRecent`) |
| [`lot-v5-138.md`](docs/decisions/lot-v5-138.md) | A771 | Administration › Stockage : les fichiers sans élément listés et supprimés (`att_cite`, `att_orphan_del`, 7 jours, revérifié par le serveur) — serveur à rejouer |
| [`lot-v5-139.md`](docs/decisions/lot-v5-139.md) | A772-A776 | L'éditeur de protocole rattrape l'import : image ou vidéo DANS l'élément de liste (`mdListMediaIns`), la grille porte ses outils (onglets, bandes « ＋ », barre au pouce au téléphone, média dans une case), toucher un tableau ouvre la grille, la taille d'une vidéo (`p.videos[].scale`), le dépôt qui vise (`mdDropZone`) |
| [`lot-v5-139-1.md`](docs/decisions/lot-v5-139-1.md) | A777-A779 | La grille du tableau fluide sur iPhone (`mdTblFit` en trois passes) ; 1ʳᵉ colonne collée à 112 px, coupée aux syllabes ; A778 : clavier ouvert, plus de second ascenseur, tête collée, « ⋯ » dans la barre, ‹ › sans clavier ; A779 : d'après l'iPhone, bord de la colonne collée, colonnes de texte long élargies, libellé en « … » |
| [`lot-v5-139-2.md`](docs/decisions/lot-v5-139-2.md) | A780 | La grille au téléphone, clavier ouvert : un seul défileur (le corps), la carte à la hauteur visible (`--vvh`), la case active au-dessus de la barre (`mdTblVoir`) ; vérifié sous WebKit |
| [`lot-v5-140.md`](docs/decisions/lot-v5-140.md) | A781 | Ce qui n'est pas encore sur l'appareil se dit, à sa place : réceptacle d'une image à sa boîte exacte (`imgAttBox`), pose sur place dès la réception, en session aussi (`imgPose` — amende A766) ; ligne sous le titre de l'élément ouvert (`rxLigneHtml`) ; l'élément ouvert passe devant dans les files (`rxPrio`) ; mêmes mots et mêmes états pour l'image, la vidéo et le document |
| [`lot-v5-141.md`](docs/decisions/lot-v5-141.md) | A782-A783 | La dernière carte d'une recherche garde son bord bas ; une vidéo a ses dimensions (`p.videos[].w`/`h`, mesurées à l'ajout, rattrapées pour les vidéos d'avant), son réceptacle sa proportion |
| [`lot-v5-142.md`](docs/decisions/lot-v5-142.md) | A784 | La mise en page vit avec l'emplacement, dans le texte (`{width=…}`, `{widths="…"}`, amende A775) ; lot 0 : lus et ignorés ; découpage en cinq lots |
| [`lot-v5-143.md`](docs/decisions/lot-v5-143.md) | A785 | Glisser la largeur d'une image ou d'une vidéo partout : rendu `MD_MW` (texte, liste, case), le média se sélectionne sur le document, sa poignée écrit `{width=NN%}` ; Même largeur · Même hauteur |
| [`lot-v5-144.md`](docs/decisions/lot-v5-144.md) | A786 | La largeur des colonnes de tout tableau (`{widths="…"}`, barre des parts de la grille), les filets gardés hors d'une grille d'images, la colonne d'en-tête collée et son réglage (Moi › Affichage) |
| [`lot-v5-145.md`](docs/decisions/lot-v5-145.md) | A787 | La taille du modèle devient une largeur écrite à l'ouverture de l'éditeur ; la feuille de l'image écrit à tous ses passages ; l'import HTML de Notion garde ses largeurs |
| [`lot-v5-146.md`](docs/decisions/lot-v5-146.md) | A788 | Une liste dans une case de tableau est une liste (étend A726 aux cases) |
| [`lot-v5-146-1.md`](docs/decisions/lot-v5-146-1.md) | A789 | Un seul réglage de largeur (le bloc ouvert sans crans), barre du média visible en thème sombre, aucun texte sélectionné en tirant ; compatibilité vérifiée |
| [`lot-v5-147.md`](docs/decisions/lot-v5-147.md) | A790-A791 | La règle des colonnes au-dessus des colonnes, la grille d'édition aux parts de la lecture ; la vignette et la durée d'une vidéo |
| [`lot-v5-148.md`](docs/decisions/lot-v5-148.md) | A792 | La fenêtre « Tableau » : les outils du tableau en haut (ligne d'outils au bureau, ligne d'état au téléphone), le média par le « ＋ » de la case active, rien en double |
| [`lot-v5-148-1.md`](docs/decisions/lot-v5-148-1.md) | A793 | La grille d'édition : la 1ʳᵉ colonne collée seulement si elle est en-tête ; menus d'actions sans « Filtrer » ; au doigt, aucun clavier d'office |
| [`lot-v5-148-2.md`](docs/decisions/lot-v5-148-2.md) | A794 | Les vignettes des vidéos : une vraie image partout (vidéo posée dans la page, lancée en muet, vers 1 s), un essai par version, jamais en session, prise à la lecture |
| [`lot-v5-148-3.md`](docs/decisions/lot-v5-148-3.md) | A795 | Les vidéos d'un document : une copie, chargées à l'approche, gardées d'un redessin à l'autre, une seule qui joue (celles d'un tableau ensemble) |
| [`lot-v5-149.md`](docs/decisions/lot-v5-149.md) | A796 | Les brouillons ne vont pas aux lecteurs : le serveur les garde avec leurs fichiers (`att_lisible`) ; retrait reporté en session ; tirage complet quand une bibliothèque est rejointe ou qu'un rôle monte — serveur à rejouer |
| [`lot-v5-150.md`](docs/decisions/lot-v5-150.md) | A797-A799 | Le dock ne descend plus (verre permanent de la rangée collée, recalage au calme, `tbRecale`) ; trois niveaux de titre dans « Ajouter un bloc », niveau changé sur place ; « Modifier le Markdown » garde la saisie, « Revenir à la grille » |
| [`lot-v5-150-1.md`](docs/decisions/lot-v5-150-1.md) | A800-A801 | Tablette : la colonne des catégories du catalogue défile seule ; « Ajouter un bloc » sans filtre, et au doigt aucun menu ne focalise son filtre (`filtreAuToucher` devient la règle) |
| [`lot-v5-150-2.md`](docs/decisions/lot-v5-150-2.md) | A802 | Au réveil d'une veille, l'en-tête revient : un clavier n'existe que pour un champ actif (`champActif`, `html.kbd`, garde d'`unpan`) |
| [`lot-v5-151.md`](docs/decisions/lot-v5-151.md) | A803 | Un déroulant ne redit pas son bouton (le titre se tait quand le bouton touché le dit) ; la tête qui reste est posée, avec un filet ; feuilles du téléphone inchangées |
| [`lot-v5-152.md`](docs/decisions/lot-v5-152.md) | A804 | Dans un menu, une définition est une note grise (registre MÉMO, `.notice.mm-memo`) ; la conséquence d'un geste garde sa notice bleue |
| [`lot-v5-153.md`](docs/decisions/lot-v5-153.md) | A805 | Contenu rédigé : vide, une invitation pleine largeur et « Coller du Markdown… », l'interrupteur attend le premier bloc ; la tête sur une ligne |
| [`lot-v5-154.md`](docs/decisions/lot-v5-154.md) | A806-A807 | Éditeur d'aide au téléphone : l'aide d'un intitulé sur une ligne, la phrase complète au focus ; une liste vide invite, schéma à partir de deux blocs, « Lier » sur une ligne, détail d'un repère sous sa ligne |
| [`lot-v5-155.md`](docs/decisions/lot-v5-155.md) | A808 | « Réordonner » les blocs dans la structure (liste et colonne) : une ligne par bloc, toucher prend, « Poser ici » entre les rangées ; la poignée du bloc ouvert reste |
| [`lot-v5-156.md`](docs/decisions/lot-v5-156.md) | A809-A810 | Listes du contenu rédigé : remonter et descendre d'un niveau entier (Entrée sur une sous-puce vide, Effacer après le marqueur, ⇤ ⇥ dans la barre à la place d'« Encadré »), 4 espaces par niveau ; coller une image (dans la puce du curseur) |
| [`lot-v5-157.md`](docs/decisions/lot-v5-157.md) | A811-A818 | Lire la structure : une seule feuille pour la lecture et l'éditeur, le titre colle à son contenu, `###` à filet, traits des sous-listes ; le bloc ouvert sur place et son calque ; la ligne en gras proposée comme titre ; le cadre de sélection qui fait défiler ; le plan dans l'en-tête ; changer de mode garde la place |
| [`lot-v5-158.md`](docs/decisions/lot-v5-158.md) | A819-A825 | Aligner une image ou une vidéo (`align=`, sans lot 0 par décision de l'auteur) et écrire sa légende depuis le média ; rectificatifs de la v5.157 : bloc ouvert sans marge de compensation (A820), niveau du titre converti selon la section (A821), écarts identiques lecture/direct (A822), trait parti de la puce parente (A823) ; « Tout … » dans la relecture d'un protocole (A824, amende A459) ; porte « Ajouter » effacée sous un bloc ouvert (A825) |
| [`lot-v5-158-1.md`](docs/decisions/lot-v5-158-1.md) | A826-A827 | Dans un éditeur, la barre relaie le titre dès qu'il passe dessous (mesuré, plus le seuil fixe de 110 px) ; `html.kbd` se relit au focus |
| [`lot-v5-159.md`](docs/decisions/lot-v5-159.md) | A828 | « ### » devient une rubrique en capitales, sans filet ; le filet n'appartient qu'au « # » (amende A811) |
| [`lot-v5-160.md`](docs/decisions/lot-v5-160.md) | A829-A830 | Entrée termine le bloc et ouvre le suivant (option A ; « ↵ À la ligne », touches sans hauteur) ; un média inséré depuis un bloc ouvert ne coupe jamais une ligne |
| [`lot-v5-161.md`](docs/decisions/lot-v5-161.md) | A831 | Le trait des sous-listes reste dans l'éditeur, quitte la lecture (essai) ; une seule ligne vide après une image collée en fin de paragraphe |
| [`lot-v5-162.md`](docs/decisions/lot-v5-162.md) | A832 | Effacer au début d'un bloc ouvert : bloc vide retiré, titre → paragraphe, paragraphe qui rejoint le précédent ; jamais devant un bloc non textuel ; la touche maintenue ne franchit jamais |
| [`lot-v5-163.md`](docs/decisions/lot-v5-163.md) | A833-A835 | Modifier sans que ça saute : « ＋ » et « ⠿ » dans la marge du bloc survolé (amende A610), la rangée du bloc ouvert sur une ligne (« ⋯ »), la barre sur une ligne même au-dessus du clavier ; le Plan suit le bloc ouvert |
| [`lot-v5-163-1.md`](docs/decisions/lot-v5-163-1.md) | A836 | Une seule poignée ⠿, centrée sur la 1ʳᵉ ligne du bloc ; son menu commence par « Ajouter dessous » (dix types en pastilles), glisser déplace (amende A833) |
| [`lot-v5-164.md`](docs/decisions/lot-v5-164.md) | A837-A839 | La marge montre la poignée ; le cadre part du vide d'une ligne (amende A634) ; la tête du contenu rédigé en rangée à deux états, une seule taille, le Plan dans l'en-tête bloc ouvert (H3 prototypée, écartée) |
| [`lot-v5-164-1.md`](docs/decisions/lot-v5-164-1.md) | A840 | Le Plan de l'en-tête : déroulant sous son bouton au bureau ; les filets de l'arbre ne coupent plus les niveaux au téléphone |
| [`lot-v5-165.md`](docs/decisions/lot-v5-165.md) | A841-A843 | Écrire sans que le bloc saute : la sélection de texte reste ; plus de rangée sous le bloc ouvert (« ⋯ », « ✓ » dans la barre qui défile au téléphone) ; le champ à la taille de son titre |
| [`lot-v5-166.md`](docs/decisions/lot-v5-166.md) | A844 | Rien sous le bloc ouvert : pastilles du titre, de la liste et de l'encadré retirées ; « Titre ▾ » et « Encadré ▾ » cochent l'état en cours, « Encadré ▾ » remplace le registre ; « Sortir les images » dans « ⋯ » |
| [`lot-v5-167.md`](docs/decisions/lot-v5-167.md) | A845 | Lier un document existant : un seul menu (protocole, bibliothèque, « Joindre un PDF… »), le lien à la sélection du bloc ouvert, « Ajouter › Document (PDF) » propose l'existant |
| [`lot-v5-168.md`](docs/decisions/lot-v5-168.md) | A846 | Lier un PDF parmi des centaines : recherche (nom, élément, texte et page), récents, « Parcourir » par espace, « Joindre » en tête ; un PDF d'un autre espace est copié |
| [`lot-v5-169.md`](docs/decisions/lot-v5-169.md) | A847 | Une image du texte dans une case : « ＋ Image » déplace, une case est une destination en « Déplacement », « Mettre dans un tableau… » et « Choisir la case » |
| [`lot-v5-170.md`](docs/decisions/lot-v5-170.md) | A848-A849 | Une image sort d'une case : le ✕ propose « Sortir sous le tableau », « Sortir les images du tableau » (⠿, « ⋯ » au téléphone), glisser une vignette hors du tableau ; A849 : une image tirée dans la page se déplace, jamais recopiée |
| [`lot-v5-171.md`](docs/decisions/lot-v5-171.md) | A850-A851 | La cible « veille, IA, apprendre » (décidée ; implémentée par lots : veille par date de validation, tableau de bord par importance, IA au choix par le serveur Supabase, réponse libre relue par l'IA, cas hebdomadaires, garde-fous) ; « À faire » par urgence (le retard et l'échu en tête, une rangée mène à son élément, un crayon modifie) |
| [`lot-v5-172.md`](docs/decisions/lot-v5-172.md) | A852 | La veille sans IA : ce qui est paru depuis la validation (PubMed), rangé par type de publication ; lu, à confronter, écarter, « ↑ » ; réglage par élément, sociétés suivies, pause ; par appareil (`ac-veille`) |
| [`lot-v5-173.md`](docs/decisions/lot-v5-173.md) | A853 | Apprendre : la révision sans IA, tirée du texte (texte à trous comparé à la lettre, ordre des étapes, question ouverte jugée par soi) ; le manqué revient en premier ; résultats par appareil (`ac-appr`), rien en session |
| [`lot-v5-174.md`](docs/decisions/lot-v5-174.md) | A854 | L'IA par copier-coller : l'app n'appelle aucune IA, elle rédige une demande et contrôle la réponse collée (format fermé, citation mot pour mot, aucune valeur chiffrée) ; « Faire relire », « Lire avec une IA » ; réglages : éteinte au départ, consigne modifiable, règles non modifiables |
| [`lot-v5-175.md`](docs/decisions/lot-v5-175.md) | A855 | Le cas clinique fictif par copier-coller : écrit d'après le texte de l'élément de la semaine (Urgences, Régulation, SMUR), refusé en entier s'il porte une dose (`iaCas`), joué comme une question ouverte ; le débriefing est le texte de l'utilisateur |
| [`lot-v5-176.md`](docs/decisions/lot-v5-176.md) | A856-A862 | Les écarts avec les maquettes, corrigés ou gardés et dits ; douze défauts de la relecture indépendante ; la porte de veille qui compte, « Réglages » en tête, filtre par élément, « Tout marquer lu », archives par mois ; « Veille et IA » en une fenêtre à interrupteurs ; « Apprendre » : menu de choix, ordre juste, séances ; relecture « Présent · Manque · Diffère · hors » ; la lecture gardée en note |
| [`lot-v5-177.md`](docs/decisions/lot-v5-177.md) | A863-A869 | La reprise d'après les retours de l'auteur (amende A857-A862) : « ＋ Ajouter » une revue ; rangée d'une parution à deux boutons, « ↑ » purgé ; « Veille et IA » en rangées à interrupteur, consignes à part ; « Apprendre » au dessin de la maquette, « Dans l'ordre » à la poignée, correction en une liste ; « Alors, vous l'aviez ? » en action ; relecture en une carte ; lecture d'une parution avec le grade et trois issues |
| [`lot-v5-177-1.md`](docs/decisions/lot-v5-177-1.md) | A870 | « Mettre en avant » redevient un bouton rond, à drapeau (c'était la flèche qui gênait, pas le bouton — amende A864) ; la rangée retrouve « Écarter » |
| [`lot-v5-178.md`](docs/decisions/lot-v5-178.md) | A871-A873 | L'IA branchée : la fonction `ia` (clé chiffrée, jamais relue par un appareil ; Claude, Mistral, Gemini, ChatGPT ; 60 envois par jour), la lecture d'une parution sur le résumé de PubMed avec la phrase retrouvée, l'écran « Votre IA » et la demande qui part seule ; le copier-coller reste — serveur à rejouer, fonction à déployer |
| [`lot-v5-178-1.md`](docs/decisions/lot-v5-178-1.md) | A874 | L'IA branchée après la relecture indépendante : rien ne part chez un fournisseur que l'écran ne nomme pas (`ia_take(p_provider, p_model)`, `change`), vérifications de clé comptées (`ia_tick`), « Annuler » coupe l'appel, clé masquée sans champ « mot de passe », refus qui disent vrai ; points laissés ouverts — serveur à rejouer, fonction à redéployer |
| [`lot-v5-179.md`](docs/decisions/lot-v5-179.md) | A875-A876 | L'état personnel synchronisé (`user_state`) : réglages de veille, lectures et réglages d'IA suivent le compte — fusion dans l'app, rien sans compte ni sur un appareil temporaire, résultats de révision jamais envoyés ; en mode « Revue par l'IA », « Faire relire par l'IA » est le bouton principal — serveur à rejouer |
| [`lot-v5-180.md`](docs/decisions/lot-v5-180.md) | A877-A879 | La veille part du titre quand aucune source ne cite d'article (`veilleAuto`, `[tt]`) ; « Apprendre » : question de protocole avec sa section parente, cas clinique seulement en « Revue par l'IA », questions écrites par l'IA et contrôlées (`iaQuiz`), repli sur le texte ; la relecture juge le sens, « En partie » — fonction `ia` à redéployer |
| [`lot-v5-181.md`](docs/decisions/lot-v5-181.md) | A880-A882 | « Moi » au téléphone : le compte, « À suivre », puis des rangées groupées qui ouvrent leur page (`meRootHtml`, `meSecCur`, `data-ms`) — bureau inchangé ; une rangée « Veille » dans l'Identité des éditeurs ; les recommandations cherchées à part dans tout PubMed, une coupe à 25 dite |
| [`lot-v5-181-1.md`](docs/decisions/lot-v5-181-1.md) | A883 | À la racine de « Moi », « Connecter un appareil » ouvre le viseur en un toucher ; « Connexions temporaires » dit les fins de garde et mène à leur page (amende A880) |
| [`lot-v5-181-2.md`](docs/decisions/lot-v5-181-2.md) | A884-A885 | La pastille choisie se voit de nouveau (`.mdb-chip.on`, purgée à tort en v5.166) et `check-classes` garde qu'un état émis a sa règle ; un titre ne donne un terme de veille que s'il est sûr (60 % des articles), table des sigles d'urgence (`VEILLE_SIGLES`), recommandations au sujet seulement — rectifie A877, amende A882 |
| [`lot-v5-182.md`](docs/decisions/lot-v5-182.md) | A886 | « Moi » en racine et en pages sur tablette et au bureau aussi (`meOn`) — sans « À suivre », qui est dans la colonne ; la fenêtre « Moi » d'une aide garde la page longue (étend A880, amende A365) |
| [`lot-v5-183.md`](docs/decisions/lot-v5-183.md) | A887-A889 | L'accueil se montre dès que les aides et les protocoles sont arrivés (`_accArrive`, amende A733) ; un élément « À régler » dit pourquoi (`veilleCause`, `c.r`) ; la HAS (flux) et la revue de la SFMU (Crossref) dans la veille, lues par l'app sans serveur : adresses fixes, rapprochement sur l'appareil, onglet « Sociétés », liens reconstruits — la SFAR hors lot |
| [`lot-v5-183-1.md`](docs/decisions/lot-v5-183-1.md) | A890 | Les deux sources vérifiées sur leurs vraies réponses : le chemin d'une parution de la HAS est facultatif (adresse reconstruite de l'identifiant) ; « Sociétés » montre d'abord ce qui rejoint un élément, le reste replié sous « Autres sujets » — rectifie A889 |
| [`lot-v5-184.md`](docs/decisions/lot-v5-184.md) | A891 | « Un cas sur quel élément ? » : le proposé (mesuré sur le texte, jamais l'un des deux derniers joués), « Au hasard », ou la liste ; « Ne plus me le proposer » écarte un élément des propositions, réversible — amende A855, A853 |
| [`lot-v5-185.md`](docs/decisions/lot-v5-185.md) | A892 | « Lu » partagé avec la bibliothèque : l'état d'une parution (lu, à confronter, écartée, remise à lire) vaut pour ses éditeurs, le geste le plus récent gagne ; la table `veille_lu` ne dit jamais qui ; « Perso » non couvert — serveur à rejouer |
| [`lot-v5-186.md`](docs/decisions/lot-v5-186.md) | A893 | La lecture d'office par l'IA branchée : éteinte au départ, plafond par jour (3, 5, 10, 20), recommandations puis méta-analyses puis essais, jamais deux fois, une erreur arrête la série, et elle ne décide rien — une ligne étiquetée sous la parution, « Voir la lecture » |
| [`lot-v5-187.md`](docs/decisions/lot-v5-187.md) | A894 | Le plafond de la lecture d'office compté par le serveur, tous appareils confondus (`ai_usage.a`, `ia_take(…, p_auto)`, `plafond_auto`) ; l'app retient le plus grand des deux comptes — schéma à rejouer PUIS fonction `ia` à redéployer ; non vérifié sur un projet Supabase |
| [`lot-v5-188.md`](docs/decisions/lot-v5-188.md) | A895 | Les cas de la semaine : un par lieu (Urgences, Régulation, SMUR) sur trois éléments différents, sans répétition, un toucher pour lancer, rien d'écrit d'avance, « ✓ fait cette semaine » ; « Un autre cas clinique » reste |
| [`lot-v5-189.md`](docs/decisions/lot-v5-189.md) | A896 | Le niveau d'usage de l'IA, en entonnoir : « Utiliser l'IA », Limité · Normal · Soutenu (« Personnalisé » quand il sert), « Réglages détaillés », « Consommation » (demandes, tokens du fournisseur, aucun prix) ; le plafond du jour choisi (15, 30, 60), tenu par le serveur et par l'app — schéma à rejouer PUIS fonction `ia` à redéployer |
| [`lot-v5-190.md`](docs/decisions/lot-v5-190.md) | A897 | La veille app fermée : chaque semaine le serveur cherche et, si on l'a choisi, fait lire par l'IA du compte (quatre paliers, part du niveau) ; il exécute la demande préparée par l'app, l'app contrôle le résultat à l'ouverture ; bornes de la lecture d'office ; s'arrête après 60 jours sans appareil ; rien sans la tâche — schéma, fonction `ia`, puis `supabase/veille-cron.sql` |

### Carte par sujet

Point d'entrée de lecture, pas une liste exhaustive : compléter TOUJOURS par le `grep` de la
méthode (étapes 2-3). Les intitulés de `conventions-de-code.md` sont à chercher tels quels ; les
plages A renvoient au tableau ci-dessus.

| Sujet | `conventions-de-code.md` (intitulés) | Lots postérieurs (A) |
|---|---|---|
| **Couleur, registres, accents, catégories** | Design tokens · Taxonomie des notices · Couleur dans le contenu rédigé · Saillance & registres · Couleur d'accent · Code couleur des catégories | A222-A224, A308-A316, A400, A406-A408, A416-A417, A435, A485, A503, A506, A574, A804 (dans un menu, une définition est une note grise ; la conséquence d'un geste reste une notice bleue), A884 (`.mdb-chip.on` : la pastille choisie en bleu d'action) |
| **Typographie, espacement, contrôles** | Largeurs & échelles fermées | A345 (échelle A6 normative), A350, A374-A375, A403-A404, A505-A506, A531, A579, A723 (titres du texte rédigé à trois crans), A811 (une seule feuille du texte rédigé, interligne 1,55), A828 (`###` en rubrique de capitales, filet du seul `#`) |
| **Étapes, statuts, contenu clinique** | Statuts, code, étapes critiques · Liseré gauche 4 px · Taille des images · Listes cochables · Marqueur d'étape hors du champ · Liens « Voir aussi » | A345, A381, A388, A401-A402, A411, A463, A515, A519, A569-A570, A698 (délai de revérification), A702 (« △ À revérifier ») |
| **Mode crise : session, quai, capsule, volet** | Mode statique · Challenge-response · Alarme de minuteur · Dialogue « Terminer la session ? » · ZONE HAUTE DE CRISE | A1-A112, A331, A336-A337, A346, A349, A354-A357, A363, A403, A409-A415, A462, A473, A503, A507-A509, A518, A568, A577-A578, A659 (rappel critique, compte d'étapes, alarmes au calme), A707 (une session vive par aide, texte archivé, `persistLive` auto), A711 (« Constaté ✓ » puis décocher, barre de retour, Échap), A716 (compte de « Horodater » au dock), A781 (l'image d'un bloc arrive dans son réceptacle, sur place, sans ligne ni notification) |
| **Minuteurs et compteurs liés, moment d'une étape, moniteur** | JALONS DE BOUCLE | A231-A232, A341-A342, A377-A382, A440, A474, A518, A535, A569-A571, A573, A576, A699 et A701 (volet du téléphone en tuiles ; maintenir la tuile) |
| **Parcours, Se repérer, Page, Schéma** | Parcours de soin · Journal de parcours · Plan de l'aide · PLAN = UNE SEULE VUE | A133-A138, A339, A343-A344, A376, A388-A395, A448, A450, A522, A529, A534, A554, A558-A559, A580-A582 |
| **Complications, revue « à tout moment », bande des repères** | COMPLICATIONS · PORTÉE D'UNE ACTION DE REPRISE · REPÈRES POSOLOGIQUES | A333-A335, A396-A399, A449 |
| **Écran d'entrée d'une aide, exercice, guide** | MODE EXERCICE | A330, A347, A358, A366, A460, A463-A467, A520, A577 |
| **Accueil, colonne gauche, sélection, filtres, collections** | ACCUEIL « POSTE ACCÈS DIRECT » (historique) | A170-A191, A227-A230, A238-A307, A338, A347-A353, A365, A389, A419-A431, A443, A447, A451, A475-A477, A485-A493, A496-A500, A504, A506, A515-A517, A523-A524, A527-A528, A537-A539, A544, A545, A556, A586, A587-A592, A595-A603, A617-A621, A708 (catalogue sans le filtre de l’accueil, recherche du téléphone, plafond de l’Accès direct), A719 (« Gérer la bibliothèque » dans les filtres de « Tout »), A725 (créer ou importer depuis le catalogue pré-remplit bibliothèque et catégorie), A730 (« Gérer la bibliothèque » sous la bibliothèque ouverte, colonne 1 sans doublon), A733 (premier chargement d'un compte : « Chargement… » jusqu'à la fin du tirage, amende A653), A887 (l'accueil se montre dès l'arrivée des aides et des protocoles, sans attendre la fin du passage : `_accArrive`), A734 (premier chargement interrompu : repris, dit, jamais masqué), A735-A738 (recherche : classement par pertinence, requête nettoyée, extrait, replis, champs indexés), A739 (tolérance orthographique étendue aux mots du contenu), A740 (résultats de recherche en cartes séparées), A741 (une recherche de deux mots n'est plus prise pour un code de session), A750 (« Dans les documents » aligné sur la liste en écran large), A782 (la dernière carte d'une recherche garde son bord bas), A800 (la colonne des catégories du catalogue défile seule) |
| **Bibliothèques, comptes, Moi, Administration** | — | A364-A365, A389, A438, A473, A477-A484, A489, A494-A495, A499, A522, A586, A613-A631 (suivi : notes et tâches), A643-A644, A647 (poste partagé, connexion par le téléphone, ce qu'il ne fait pas), A651-A652 (se connecter : temporaire ou permanente), A654 (règles de la connexion temporaire), A655-A656 (appareil déconnecté, « Connecter un appareil »), A685-A686 (invitation avec acceptation), A687-A688 (quotas par espace, Administration › Règles), A692-A693 (appareil temporaire : règles étendues, confirmation par le serveur), A703 (la fenêtre d'une bibliothèque au-dessus d'Administration), A704 (règles de la connexion temporaire au segmenté à pastille), A718 (le dernier membre ne quitte pas, `last_member`), A720 (l'administrateur d'une bibliothèque la supprime), A721 (Moi : « Quitter » pour un lecteur ou un éditeur), A771 (Administration › Stockage : fichiers sans élément), A796 (un lecteur ne reçoit ni les brouillons ni leurs fichiers ; une bibliothèque rejointe arrive en entier), A850 (la cible « veille, IA, apprendre », par lots), A851 (« À faire » par urgence : retard et échu en tête, la rangée mène à l'élément, `suiviDoorN`), A852 (la veille : `veilleRun`, `veilleQuery`, `sanitizeVeille`, `VEILLE_SOCS`, `ac-veille` dans `WIPE_SPACE_KEYS`, CSP ouverte à PubMed au chemin de son API), A853 (Apprendre : `apprExos`, `apprMatch` sans conversion, `apprPick`, `sanitizeAppr`, `ac-appr` dans `WIPE_SPACE_KEYS`), A854 (IA par copier-coller : `iaAsk`, `iaParse`, `iaCite`, `iaRelire`, `iaLire`, `iaPrompt`, `sanitizeIa`, `ac-ia` dans `WIPE_SPACE_KEYS` ; aucune requête, aucune clé), A855 (cas clinique fictif : `iaCas`, `IA_DOSE_RX`, `APPR_LIEUX` ; aucune dose écrite par l'IA), A856 (relecture : `APPR_N`, état `re`, `_foldOpen`, `apprExosDe`, veille jamais en session vive), A857-A858 (veille : `veilleDoorHtml` qui compte, `veilleFiltre`, `veilleListHtml`, « Tout marquer lu »), A859 (« Veille et IA » : `iaSetHtml` à interrupteurs, `iaSetPaint`, « Tout mettre en pause »), A860 (Apprendre : menu de choix, « Voir l'ordre de l'aide »), A861 (`iaRelire` : `hors`), A862 (`iaLireNote`, `iaGarde` : la lecture en note du suivi), A863 (« ＋ Ajouter » : `veille.socx`, `veilleSocs`, `VEILLE_URL_RX`), A864 (`veilleRowHtml` à deux boutons, `.vl-up` purgé), A870 (« Mettre en avant » : bouton rond à drapeau, `.vl-flag`, icône `flag`), A871 (IA branchée : `iaSrvOn`, `iaSrvSync`, `iaSrvCall`, `iaSend`, `iaTake`, `iaErrMsg`, `ia.srv` ; jamais sur un appareil temporaire), A872 (`IA_CONTRAT_SRV`, `iaLire` avec le résumé : `src`, grade écrit dans le résumé), A873 (« Votre IA » : `iaCleRender`, `iaCleSave`, `IA_FOURN`, `.ia-in`), A874 (la demande porte le fournisseur et le modèle AFFICHÉS : `change`, `iaCopierColler` ; `.ia-secret` ; `_iaSrvEtat` à trois refus), A875 (ce qui suit le compte : `etatOut`, `etatMerge`, `etatApply`, `etatDirty` ; la veille et « Apprendre » sans compte et sur un appareil temporaire), A876 (« Faire relire par l'IA » bouton plein en mode « Revue par l'IA », `data-aprelire`), A877 (veille d'après le titre : `veilleMotsTitre`, `veilleAutoCle`, `veilleAuto`, `VEILLE_TT_STOP` ; des mots du titre partent vers PubMed — registre § 3.4), A878 (`apprExos` : section parente, deux lignes ou 60 caractères ; `apprQuizIa`, `apprStart` / `apprStartTexte`, tâche `quiz`, `iaQuiz`, `repli` ; cas clinique en « Revue par l'IA » seulement ; `html.zw360 .ap-j3`), A879 (`IA_CONTRAT.relire` : juger le sens ; `partiel` dans `iaRelire`, « ≈ En partie »), A880 (« Moi » au téléphone : `ME_SECS`, `meSecCur`, `meGo`, `meBack`, `meApply`, `meRootHtml`, `renderAuth0` ; sections nommées par `data-ms`, `.ms` en `display:contents` ; porte d'Administration dans `#meAdmSlot` ; une connexion en cours est la page « Compte » — amende A613, A520, A859), A881 (rangée « Veille » dans Identité : `veilleEdHtml`, `#edVeille`, brouillon compris), A882 (`veilleRecoQuery`, `VEILLE_RECO`, `veilleCle`, `c.n` : recommandations à part, coupe dite — amende A852), A883 (racine de « Moi » : `data-mescan` ouvre le viseur, `meLinkTxt` / `meLinkN` pour « Connexions temporaires » — amende A880), A885 (veille d'après le titre, rectifiée : `VEILLE_SIGLES`, `veilleSigles`, `veilleTitreTermes`, clé `t2:` ; `veilleRecoQuery` au sujet — rectifie A877, amende A882), A886 (« Moi » en racine et en pages en large aussi : `meOn`, `openAuth(true)` pour qui vient se connecter), A888 (la cause d'un « À régler » : `veilleCause`, `VEILLE_CAUSES`, `c.r` — mots, rare, flou), A889 (sources hors PubMed : `VEILLE_FX`, `veilleFlux`, `veilleFluxDu`, `veilleFxHas`, `veilleFxCrossref`, `veilleFxItems`, `veilleFxPour`, `veilleFrMots`, `veilleFxMatchFr`, `veilleFxMatchEn`, `veilleLien`, `veilleSocHtml` ; `veille.fx`, clés `fx:has:` et `fx:afmu:` ; CSP ouverte à `has-sante.fr/feed/` et `api.crossref.org/journals/` ; rien de l'utilisateur ne part), A890 (`veilleFxHas` : chemin facultatif ; `veilleSocHtml` : rapprochées d'abord, repli « Autres sujets », `foldAttr('vlfx'+src)`), A891 (cas clinique : `apprCasScore`, `apprCasEls`, `apprCasChoix`, `apprCasSujet`, `apprCasHasard`, `apprCas(l,en)` ; `appr.non`, `appr.cas`, `apprNon` ; `apprSujet` saute ce qu'on a écarté ; icône `shuffle`), A897 (veille app fermée : `ia.bg`, `IA_BG`, `iaBgNorm`, `iaNivSans` ; `vjob` (`ac-vjob`), `sanitizeVjob`, `vjobDispo`, `vjobPalier`, `vjobTier`, `vjobPlanDe`, `vjobPlan`, `vjobMerge`, `vjobSync`, `vjobLigneHtml`, `VJOB_ARRET`, `[data-iabg]` ; jamais en session, sur un appareil temporaire ni sans la tâche), A896 (niveau d'usage : `IA_NIV`, `IA_CAPS`, `iaNiveau` — calculé, jamais gardé —, `iaNivPose`, `ia.cap`, `iaCapAtteint`, `iaUsed` ; « Veille et IA » en racine et pages : `_iaPg`, `IA_PG`, `iaSetOpen(pg)`, `iaDetHtml`, `iaConsoHtml`, `iaSetTitre`, `[data-iaon]`, `[data-ianiv]`, `[data-iapg]`, `[data-iacap]` — amende A859, A865), A895 (cas de la semaine : `apprCasSemaine`, `apprCasListe`, `apprCasHebdo`, `appr.sem`, `[data-apsem]`, `apprCas(l,en,hebdo)`), A892 (« Lu » partagé : `veilleEff`, `vluLibs`, `vluAgg`, `vluPart`, `sanitizeVlu`, `ac-vlu` ; où, jamais qui), A893 (lecture d'office : `ia.auto`, `ia.aj`, `IA_AUTO_N`, `iaAuto`, `iaAutoOn`, `iaAutoFile`, `iaVerdict`, `iaLireD`, `iaAutoLineHtml`, `st[k].ia`, `veille.lec`, `veilleLecOk`, `[data-iaauto]`, `[data-ialec]` ; jamais en session, toute erreur arrête la série), A865 (`iaSetHtml` en rangées, `ia.rev`, consignes à part), A866 (`appr.mode`, `apprTirage`, poignée `data-aphand`), A867-A868 (jugement en action, relecture en une carte), A869 (`iaGrade`, `iaOu`, trois issues) |
| **Éditeurs (aide et référence)** | Indicateur de mode des éditeurs | A383-A384, A390, A441-A446, A452-A459, A468-A472, A496, A520-A521, A546-A553, A560-A561, A583-A585, A593-A594, A604, A607-A612, A614, A633-A637, A641-A642, A660, A709 (brouillon sans titre gardé, `mdBlkDel`, `edKeepCx`), A716 (minuteur ou compteur renommé relu partout), A722 (une suite de blocs sélectionnés en un seul cadre), A723 (titres de l'éditeur de protocole comme en lecture), A724 (« Ajouter un bloc » en déroulant flottant), A729 (coller le Markdown d'un autre protocole emporte ses images), A752 (catégorie créée dans le menu Catégorie), A754 (plafond du texte mesuré, compteur), A755 (« Mettre en grille »), A759 (10 Mo d'images, compteur, compression proposée), A772 (image ou vidéo dans l'élément de liste), A773 (la grille porte ses outils, média dans une case, barre au pouce), A774 (toucher un tableau ouvre la grille), A775 (taille d'une vidéo), A776 (dépôt qui vise : ligne et étiquette), A777 (grille fluide sur iPhone, 1ʳᵉ colonne à 112 px), A778 (clavier ouvert : plus de second ascenseur, « ⋯ » dans la barre, ‹ › sans clavier), A779 (colonnes de texte long élargies, bord de la colonne collée), A780 (grille au téléphone : un seul défileur, carte à la hauteur visible), A784 (la largeur d'un média et celle des colonnes s'écrivent dans le texte, lues partout), A785 (la largeur d'un média se tire sur le document et se rend partout, au téléphone aussi), A786 (largeur des colonnes de tout tableau, filets gardés, colonne d'en-tête collée), A787 (taille du modèle convertie à l'ouverture de l'éditeur ; Notion HTML garde les largeurs), A789 (un seul réglage de largeur, barre bordée la nuit, aucun texte sélectionné en tirant), A790 (règle des colonnes sur les colonnes, grille aux parts), A791 (vignette d'une vidéo dans la grille), A792 (fenêtre « Tableau » : outils en haut, « ＋ » de la case active, rien sous la grille ni en double), A793 (grille : colonne collée si en-tête ; au doigt, aucun clavier d'office), A795 (modifier un bloc garde les vidéos posées, rien n'est relu), A798 (trois niveaux de titre dans « Ajouter un bloc », niveau changé sur place), A799 (« Modifier le Markdown » garde la saisie, « Revenir à la grille »), A801 (« Ajouter un bloc » sans filtre), A805 (contenu rédigé vide : une invitation, pas de réglage ; tête sur une ligne), A806 (éditeur d'aide : l'aide d'un intitulé sur une ligne, la phrase complète au focus), A807 (une liste vide invite, « ＋ Ajouter un critère » ; schéma à partir de deux blocs ; « Lier » sur une ligne ; détail d'un repère sous sa ligne), A808 (« Réordonner » les blocs dans la structure, la poignée du bloc ouvert reste), A809 (remonter et descendre d'un niveau entier : Entrée sur une sous-puce vide, Effacer après le marqueur, ⇤ ⇥ à la place d'« Encadré » ; 4 espaces par niveau — amende A454, A607), A810 (coller une image : dans la puce du curseur, sinon en bloc), A813 (le bloc ouvert s'ouvre sur place, curseur là où l'on touche), A814 (le calque dans le bloc ouvert), A815 (« En faire un titre » pour une ligne en gras seule), A816 (le cadre de sélection fait défiler — rectifie A634), A817 (le plan dans l'en-tête suit le défilement), A818 (changer de mode garde la place), A819 (aligner un média, `align=` dans l'attribut ; « Légende » depuis la barre du média ; deux poignées au centre), A820 (bloc ouvert : jamais une marge de compensation, défilement borné), A821 (« Titre ## » / « Sous-titre ### », niveau selon la section), A824 (« Tout convertir en titres », « Tout corriger » les doses — protocole seulement, amende A459), A825 (porte « Ajouter » effacée sous un bloc ouvert), A829 (Entrée termine le bloc et ouvre le suivant ; « ↵ À la ligne » ; touches « Échap », « ⇧⏎ » au pointeur fin, sans hauteur — amende A547), A830 (un média inséré depuis un bloc ouvert va après le paragraphe), A832 (Effacer au début d'un bloc ouvert : retour au bloc précédent, fusion des seuls blocs de texte, touche maintenue arrêtée à la frontière), A833 (« ＋ » au-dessus de « ⠿ », dans une colonne de 24 px à gauche du bloc survolé, ⌥ « ＋ » dessus, rien sur le texte — amende A610), A834 (la rangée du bloc ouvert sur une ligne, « ⋯ » ; rien ne saute au premier caractère), A835 (barre sur une ligne même au-dessus du clavier ; le Plan suit le bloc ouvert), A836 (une seule poignée ⠿ centrée sur la 1ʳᵉ ligne ; son menu : « Ajouter dessous » en pastilles, puis le bloc — amende A833), A837 (la marge montre la poignée), A838 (le cadre part du vide d'une ligne — amende A634), A839 (tête en rangée à deux états, une taille, 0 px de saut ; le Plan dans l'en-tête bloc ouvert), A840 (le Plan de l'en-tête sous son bouton ; l'arbre lisible au téléphone), A841 (glisser depuis un mot : la sélection reste), A842 (plus de rangée sous le bloc ouvert ; « ⋯ » et « ✓ » dans la barre, qui défile au téléphone — amende A834), A843 (le champ à la taille de son titre, en tapant « ## »), A844 (rien sous le titre, la liste, l'encadré ouverts : « Titre ▾ » et « Encadré ▾ » cochent l'état en cours ; « Encadré ▾ » remplace le registre — amende A548, A642, A772, A798), A845 (lier un document de la bibliothèque, « Joindre un PDF… » toujours, le lien à la sélection du bloc ouvert ; « Ajouter › Document (PDF) » propose l'existant), A846 (le choix d'un document parmi des centaines : recherche, récents, parcourir, copie d'un autre espace), A847 (une image du texte dans une case : « ＋ Image » déplace, case destination, « Mettre dans un tableau… » — amende A549, A755, A773), A848 (une image sort d'une case : ✕ « Sortir sous le tableau », tout sortir, glisser — amende A642, A773), A849 (une image tirée dans la page se déplace, jamais recopiée — un glisser de la page n'est pas un dépôt de fichier) |
| **Consultation, références, PDF** | FEUILLE « CONSULTER » (purgée A367) · SORTIE PDF UNIFIÉE · LE COMPTE-RENDU S'ENREGISTRE EN PDF · Documents PDF · CHERCHER DANS LES DOCUMENTS PDF | A367, A392-A393, A418, A452-A459, A554-A555, A557, A689-A690 (un document appartient à un seul espace), A697 (indexation bornée), A738 (pluriel replié dans l'index des PDF), A742-A744 (surlignage et liens d'un PDF au zoom ; A744 fait foi : calques en pourcentage de la page, jamais retirés), A745 (un zoom aux boutons garde la page regardée au centre), A746 (surlignage mesuré, aligné sur le mot), A747 (page redessinée après un pincer), A748 (vignette de détail : net à tout zoom, mémoire bornée), A700 (frise du compte-rendu), A723 (titres d'un protocole à trois crans), A726 (liste dans un encadré), A727 (image plafonnée en lecture), A728 (le sommaire dit où l'on est), A755 (images côte à côte dans un tableau), A757 (vidéos dans un protocole), A781 (image, vidéo, document pas encore sur l'appareil : réceptacle, ligne sous le titre, mêmes mots — « ↓ en réception », « △ pas sur cet appareil »), A783 (les dimensions d'une vidéo : réceptacle à sa proportion, `vidDims`, `vidDimRattraper`), A784 (la largeur d'un média et celle des colonnes s'écrivent dans le texte, lues partout), A785 (la largeur d'un média se tire sur le document et se rend partout, au téléphone aussi), A786 (largeur des colonnes de tout tableau, filets gardés, colonne d'en-tête collée), A788 (une liste dans une case de tableau), A791 (la vignette d'une vidéo dans son réceptacle, poster natif), A794 (la vignette prise sur une vidéo posée dans la page vers 1 s ; un essai par version ; prise à la lecture), A795 (vidéos : une copie, chargées à l'approche, une seule qui joue, celles d'un tableau ensemble), A811 (lecture et éditeur : un seul dessin, le titre colle à son contenu), A812 (le trait des sous-listes), A815 (la ligne en gras devient un vrai titre), A819 (média centré ou à droite, légende alignée), A822 (écarts autour des titres identiques en lecture et en direct, boîte de 32 px du titre), A823 (puce dessinée, trait des sous-listes à l'abscisse de la puce parente), A831 (le trait des sous-listes seulement dans l'éditeur, pas en lecture) |
| **Import, export, entrées de fichier** | Export/import « avec documents » · TOUTE ENTRÉE DE FICHIER · LE DÉPÔT HORS ZONE | A113-A132, A159-A169, A225, A392, A562, A611, A622, A633, A638, A660 (fichier d'IA sans état en Brouillon), A669-A670 (document sous id neuf, pas de suppression importée, regex et archives bornées), A709 (doublons du même espace seulement, entrées non-objets écartées), A725 (destination pré-remplie depuis le catalogue), A731 (chemin d'image Notion à parenthèses), A732 (rangée de tableau Notion sur plusieurs lignes), A751 (export avec ou sans les fichiers joints, `exportLeger`), A752 (catégorie créée dans le menu de l'atelier), A753 (atelier en liste groupée au téléphone, en colonnes au bureau), A754 (texte trop long dit à l'import et à la synchro), A756 (export HTML de Notion, colonnes → grille), A757 (vidéos : quatrième nature, archive et Notion), A758 (import HTML de Notion : nom écrit autrement, « illisible » ≠ « absente », repli sous une puce), A759 (images au-delà de 10 Mo : le choix par rangée dans l'atelier), A776 (le dépôt dans l'éditeur de protocole vise : ligne d'insertion, vidéos déposables), A787 (taille du modèle convertie à l'ouverture de l'éditeur ; Notion HTML garde les largeurs), A809 (Notion HTML et collage de Word écrivent 4 espaces par niveau), A810 (une image collée passe par la porte `upTake`) |
| **Partage de session** | PARTAGE DE SESSION · CE QUI VOYAGE · RÔLES ET CAPACITÉS · L'INVITÉ NE DÉPOSE RIEN · CONTINUER SEUL · TROIS RÉGIMES D'APPLICATION · JOURNAL RÉFÉRENTIEL · BILLET DE REPRISE · PASSATION DE LA MAIN · HISTORIQUE DE SESSIONS SYNCHRONISÉ | A198-A221, A302, A317-A329, A332, A385, A387, A659 (ancre en heure serveur, détachement sans attente), A661 (hub local), A664-A667 (chemin vivant nettoyé, un canal = un participant, signalisation de l'hôte seul, SDP validé), A680 (`share_push` : la valeur a le type de sa clé), A706 (celui qui poursuit seul, `rehost`, rejeu avec ses propres évènements, hub direct, `cxb`), A714 (l'hôte écrit toujours — amende A302) |
| **Chrome, fenêtres, clavier, zoom, iOS, retour système** | ON ANIME LA COMPOSITION · En-têtes V5 · DEUX RANGÉES COLLANTES · RAIL DE LECTURE · ANCRAGE ET DÉFILEMENT · DÉFILEMENT PRÉSERVÉ · RÉENTRÉE · HAUTEURS RELATIVES À LA FENÊTRE · PILE DE RETOUR · RETOUR SYSTÈME · Sélecteur segmenté · LOGO DE MARQUE · Pieds de page · Interactif | A192-A197, A237, A284, A313, A335, A340, A352, A361, A368-A373, A386, A405, A427, A430, A480, A492, A497, A501, A502-A504, A508, A511-A512, A517, A525-A526, A536, A540-A543, A563, A575, A649 (notification au-dessus de la barre d'onglets, menus de filtres flottants), A657 (le filet d'un retour ne veille que le sien), A662 (impression depuis le sombre, repli si l'app ne démarre pas), A674 (garde anti-iframe aux gestes réels), A712 (toast sous zoom, champs à 16 px, titre borné en session), A713 (cibles tactiles à 32 px hors session), A715 (barre d'onglets compacte quand les mots ne tiennent plus), A717 (barre d'onglets recalée au redimensionnement, un seul trait sous les collections), A749 (la rangée de sélection prend le verre au défilement), A797 (le verre de la rangée collée permanent, le dock recalé au calme), A801 (au doigt, aucun menu ne focalise son filtre ; le déroulant flottant ne se ferme pas sur le défilement du clavier), A802 (au réveil, `html.kbd` exige un champ actif : l'en-tête revient), A803 (tête des déroulants : pas de titre qui redit le bouton, tête posée et filet), A804 (la définition d'un menu en note grise), A817 (le titre de l'en-tête devient le plan de l'éditeur de protocole ; 0 px, rien clavier ouvert), A826 (dans un éditeur, la barre relaie le titre dès qu'il passe dessous, mesuré), A827 (`html.kbd` se relit au focus pris ou perdu), A880 (une page de « Moi » est un niveau du retour au téléphone : `_hViewLevels`, `meBack` ; tête de page `pgHeadHtml(…,{meback})`) |
| **Données, stockage, synchro, sécurité** | Nommage SQL (et règles 4 à 6) | A290, A305, A475, A478-A479, A483, A613 (`aid_followups`), A643 (`device_links`, `link-claim`, droit de dépôt), A645 (sauvegarde d'une session en cours), A646 (`camera=(self)`), A648 (aucun mot de passe : `forbid_passwords`), A649 (`link_end`), A650 (`APP_ORIGIN` en liste), A651 (`link_self`), A654 (`temp_rules`, `set_temp_rules`, politiques restrictives `*_temp_*`), A655 (`link_dead`, politiques `*_link_dead`), A658 (une synchro en vol s'arrête à la déconnexion), A661 (versions des protocoles, synchro sans re-rendu en soin, `txNormMap`), A663 (serveur : `purge_user_data`, partage non inscriptible, `leave_library`, `APP_ORIGIN` obligatoire), A664 (`badKey` : aucun id hérité d'`Object.prototype`), A668 (pool d'items borné), A671-A673 (effacement, connexion temporaire interrompue, note d'équipe et sa bibliothèque), A676-A682 (serveur : session de poste, `updated_at` non antidatable, `link_open`, `admin_reads`, `share_val_ok`, auteur des notes, forme des ids), A685 (`memberships.pending`, `answer_invitation`), A687 (`quota_check`, `set_quotas`, `quota_usage`), A689-A693 (documents par espace, `link-claim`, appareil temporaire : règles et confirmation par le serveur), A695 (`borneInconnus`), A710 (`_reconcileTable` paginée, `_adoptDisk`, 401 rattrapé), A757 (bucket `attachments` ouvert aux vidéos, `list_orphan_attachments` corrigée), A760 (tirage et envoi par lots bornés en octets, curseur écrit après chaque lot), A761 (progression de la synchro : pastille, bandeau, arrêt dit), A762 (un message de synchro ne promet jamais de conservation), A763 (fichiers : délai à la taille, envoi compté), A764 (écran maintenu pendant un rattrapage, réception des fichiers comptée), A765 (l'erreur de synchro dit son étape et le message du serveur), A766 (images en fichiers, lignes allégées, migrateur), A767 (une vidéo suit son protocole ; ce qui est envoyé se vérifie), A768 (les ménages comptent les vidéos, `attCiteIds` ; suppression distante revérifiée, `attDelSur`), A769 (carte des images par chemin, `imgCarteNorm` ; image refusée non renvoyée de la session), A770 (fichier introuvable : 30 min de répit), A771 (`att_cite`, `att_orphan_del` : suppression des fichiers sans élément par l'administrateur), A781 (réception : l'élément ouvert passe devant, `rxPrio` ; image posée sur place, `imgPose` ; image introuvable : 30 min de répit), A786 (`ac-tbl-col` dans `WIPE_SPACE_KEYS`), A794 (`ac-vpo-ko` : une vignette impossible ici, notée une fois par version), A796 (`fiches_shared_read`/`prot_shared_read` sans brouillon pour un lecteur, `att_lisible`, `ac-lib-roles`, retrait reporté en session), A846 (`ac-pdf-rec` dans `WIPE_SPACE_KEYS`), A871 (`ai_keys`, `ai_usage` sans politique ni grant client ; `ia_me`, `ia_use`, `ia_forget`, `ia_take`, `ia_key_put_srv` ; fonction `ia` : `IA_KEY_SECRET`, `APP_ORIGIN`, AES-GCM lié au compte et au fournisseur), A874 (`ia_take(p_provider, p_model)` : `change` avant de compter ; `ia_tick` : 30 vérifications de clé par jour ; `ia_lock` ; `req.signal`, `redirect: 'error'`), A875 (`user_state`, `etat_ok`, `etat_touch` ; `Sync._syncEtat` isolée ; `veille.cu`, `st[k].u`, `ia.cu`, `etatTic` ; `ac-etat-dirty`, `ac-etat-cursor` dans `WIPE_SPACE_KEYS` ; `moveLocalDataTo` emporte la veille et les réglages d'IA), A892 (`veille_lu` : quatre colonnes, aucune ne porte un compte ; `veille_lu_ok`, `veille_lu_touch` ; `Sync._syncVlu` isolée, curseur remis à zéro quand les bibliothèques où l'on écrit changent ; `ac-vlu` dans `WIPE_SPACE_KEYS`), A897 (`veille_jobs`, `veille_tick` sans politique ni grant ; `veille_job_put`, `veille_job_off`, `veille_job_me`, `veille_prep` pour le compte ; `veille_due_srv`, `veille_save_srv`, `ia_take_srv` au rôle de service ; `ia_take_core` ; fonction `ia` : `veille.ts`, en-tête `x-veille-secret`, `VEILLE_SECRET` ; `supabase/veille-cron.sql` à part ; `ac-vjob` dans `WIPE_SPACE_KEYS`), A896 (`ai_usage.ti`/`tw`, `ia_take(…, p_cap)` : jeu fermé 15·30·60 sous `ia_max()`, `ia_tok_srv` au rôle de service, `ia_me` rend `days` ; fonction `ia` : `cap`, `CAP`, tokens comptés après la réponse ; client : `_iaSrv.days`, plafond tenu aussi par l'app), A894 (`ai_usage.a`, `ia_take(p_provider, p_model, p_auto)` : jeu fermé 3·5·10·20, `plafond_auto` avant tout fournisseur ; `ia_me` rend `auto` ; fonction `ia` : `auto`, `AUTO` ; client : `iaAutoSrv`, `iaAutoFait` = le plus grand des deux comptes ; schéma d'abord, fonction ensuite) |
| **Outillage, garde-fous, audits** | Collision de noms de classe · Hygiène de suppression | A154-A158, A278-A283, A289, A292-A293, A329, A420, A439, A451, A482, A514, A563-A567, A572 ; `garde-fous-et-audits.md`, A675 (serveurs de test en boucle locale, jeton de CI en lecture), A683 (empreintes SHA-256 dans `check-vendor`, `?__actest` réservé au test), A896-A897 (`npm run test:fn` : la fonction `ia` et la veille app fermée exécutées sous Node devant une fausse base et un faux fournisseur — `scripts/fn/`), A696 (actions de la CI épinglées par empreinte), A745 (éprouver un témoin : recalculer les empreintes CSP après avoir neutralisé un correctif), A810 (`check-upload` : quatre sites lisent `.files`, le collage compris), A884 (`check-classes`, troisième contrôle : un état conditionnel émis — `on`, `sel`, `open` — a une règle qui le vise ; `ETAT_EXEMPT`) |

## Règle de publication (IMPÉRATIF)
Publier une version = trois étapes, dans cet ordre :

1. `./release.sh X.Y.Z` — synchronise `APP_VERSION` (`index.html`), `CACHE` (`sw.js`),
   `package.json` et `package-lock.json`, recalcule les hashs CSP, régénère `design/ds/`, ébauche
   l'entrée `CHANGELOG.md`, vérifie syntaxe et tests. **Ne jamais éditer ces numéros à la main**
   (un décalage casse la mise à jour du service worker). Le script **ne committe pas**.
2. Rédiger l'entrée `CHANGELOG.md` (contenu réel, pas de « à compléter » laissé en place).
3. Committer avec de **vraies notes de version** — format des messages du dépôt :
   `vX.Y.Z : <résumé en français des changements>` — puis taguer `vX.Y.Z`.

Les étapes 2 et 3 sont le travail de l'IA (ou de l'humain), jamais du script.
**Le CHANGELOG garde les 20 dernières versions** ; au-delà, déplacer les plus anciennes dans
**`docs/changelog/vN.md`, un fichier par VERSION MAJEURE** — telles quelles, sans réécriture, EN
FIN d'archive. `release.sh` insère sans jamais élaguer : `scripts/check-changelog.mjs` rend la
règle exécutoire (≤ 20 entrées, aucune en double avec une archive). Historique de la règle :
`docs/decisions/garde-fous-et-audits.md` et `docs/changelog/v5.md` (v5.0.0, v5.19.3).
Versionnage sémantique : correctif → patch (Z), nouvelle fonctionnalité → mineure (Y). Un commit
de documentation seule (rien de servi ne change de comportement) peut se faire sans version, au
format `doc : …` (précédents dans l'historique).
Ne jamais pousser (`git push`) sans demande explicite de l'utilisateur.

## Avant chaque commit

La procédure. **L'histoire et la raison de chaque garde-fou, et le détail de chaque piège, vivent
dans [`docs/decisions/garde-fous-et-audits.md`](docs/decisions/garde-fous-et-audits.md)** (repris
à l'octet) ; chaque script dit aussi en tête ce qu'il garde et pourquoi.

1. **Script inline édité → `node scripts/csp-hashes.mjs`** (règle 3). Aucun attribut `on*=` dans
   `index.html` : sous la CSP à hashs, c'est du code mort et silencieux.
2. **`npm run check`** — les **28 garde-fous statiques**, sans dépendance (liste exacte : script
   `check` de `package.json`) : syntaxe des scripts ET de la feuille de style, couleurs, classes
   émises et stylées, animations, échelles (typo, polices, espacement, rayons, paliers), service
   worker, actifs vendorisés, entrées de fichier, SQL, stores, icônes, `data-*` lus, ids (lus,
   stylés, émis), exports de test, harnais, pauses des harnais, collant, anneau, CHANGELOG, lexique, guide, tokens,
   fonctions, hashs CSP. ⚠ Ils travaillent AU MOTIF : après une édition CSS, un commentaire mal
   fermé AVALE la règle suivante sans que `check-colors`/`check-type` ne le voient — c'est
   `check-syntax` qui le garde, ne pas le contourner. Un garde-fou nouveau se vérifie **capable
   d'échouer** (défaut réintroduit → rouge → fichier restauré).
3. **`npm test`** — `tests.html` en headless sur **Chromium ET WebKit** (WebKit absent =
   avertissement : `npx playwright install webkit`). Sans npm : `tests.html` **servi en http**,
   jamais en `file://`. ⚠ `tests.html` se lit en octets : toujours `grep -a`.
4. **CSS changé → `npm run design:build` → `git add design/ds`**, et seulement ensuite (facultatif)
   `npm run design:check`. ⚠ Il porte `--strict`, qui fait `git checkout -- design/ds` : joué entre
   le build et le `git add`, il efface la régénération. Vérifier au `git status` que `design/ds` est
   STAGÉ.
5. **`npm run audit`, passe COMPLÈTE** — les **27 harnais** Playwright (liste : `HARNAIS` dans
   `scripts/audit-run.mjs`), en parallèle, rapport agrégé, cache vert par harnais. Pour itérer :
   `npm run audit -- <noms>` (annoncée PARTIELLE), `--grep <motif>` (sections de doctrine et
   partage), `--rouges` (rejoue les seules sections rouges), `--force` (ignore le cache) ;
   `AC_ENGINE=webkit`, `AC_JOBS=n` (défaut : 2 × cœurs, 8 au plus, borné par la mémoire DISPONIBLE ; une ligne « △ pool n au lieu de m » dit quand la mémoire le bride, A572). Flux : une passe complète de découverte, des sections ciblées
   pendant la correction, UNE passe complète finale — c'est elle qui vaut.

**Écrire ou modifier un harnais** — pièges payés, à ne pas rejouer :
- tout `scripts/audit-*.mjs` figure dans `HARNAIS` (`check-harnais`) ; l'amorçage passe par
  `amorce()`/`ouvrirFiche()`/`demarrerSession()` de `harness.mjs` — une exception se marque sur
  place « PAS `amorce()` ici » avec sa raison ;
- une sonde ouvre par le **vrai point d'entrée** (`openRead(id)`…), elle ne reconstruit jamais
  l'état à la main ; `prep` est une **fonction** (la CSP interdit `eval`) ;
- sur WebKit, le défilement induit par un `focus()` programmatique est asynchrone : **attendre**
  avant de lire une géométrie ; le focus visible se mesure sous de vraies touches Tab ;
- une pause de **rendu** s'écrit `__acCalme(N)` dans la page, `calme(page, N)` côté Node (rend la
  main quand l'écran est posé, au plus N ms) ; une pause d'**horloge** (garde, tick, échéance) reste
  une durée, et l'attente qui précède un témoin négatif aussi (A564, gardé par `audit-calme`) ; une
  pause courte dont la DURÉE est le témoin porte `// horloge : <raison>` sur sa ligne — le nombre
  de pauses fixes courtes d'un harnais ne peut que baisser (`check-pauses`, cliquet A567 ;
  `--maj` après en avoir retiré) ; en fin de passe complète, `△ poids à re-mesurer` ou
  `△ à découper` se corrigent par une ligne de `HARNAIS` (A567) ;
- un témoin **mesure** (une géométrie, un défilement), il ne compare pas un **mot-clé calculé** : `getComputedStyle`
  ne rend pas le même mot d'un moteur à l'autre (`align-items:flex-end` → « flow-end », `overflow-y:clip` gardé ou
  rendu « hidden ») — trois contrôles sont restés rouges des dizaines de versions sur une application saine ;
- une action **gardée par un verrou** (`veilleRun` rend la main si une recherche tourne déjà, et celle du démarrage
  part à 8 s) s'attend avant d'être forcée, sinon la section échoue une fois sur quatre sous charge ;
- une manœuvre = une section (une propriété nouvelle sur un décor déjà dressé rejoint sa section ;
  autre largeur : `setViewportSize`, pas de rechargement) ;
- sondes jetables à la racine en `.nom.mjs` (gitignorées) ; seuls les harnais qui restent vivent
  dans `scripts/` ;
- patch scripté de SQL : `String.replace()` interprète `$$` dans la chaîne de remplacement —
  passer une **fonction** de remplacement, ou `split().join()`.

**Intégration continue** (`.github/workflows/ci.yml`, chaque push sur `main` et chaque PR) :
`npm run check`, `design-check --strict`, `npm ci`, `npm test` (deux moteurs) ; EN PARALLÈLE, l'audit en
**trois lots** sur trois runners (`--lot k/3`) puis un **bilan** (`--bilan`) qui exige que leur union soit la passe
complète (A566) — **non bloquant** (un rouge d'audit demande un arbitrage humain, pas un blocage).

## Périmètre réglementaire
L'app est un **support de contenu** rédigé et validé par l'utilisateur, sans calcul ni
recommandation individualisée : voir `docs/deploiement-et-conformite.md` (§ 2, statut
non-dispositif-médical). Toute fonctionnalité qui produirait une sortie individualisée
(ex. calcul de doses) doit être évaluée au regard de ce statut **avant** développement.

**Le partage de session a été passé à la grille explicitement** (§ 2, sous-section dédiée) : il ne
calcule rien, il **recopie** un état d'un écran à l'autre — qualification MDCG 2019-11
« communiquer ». La ligne à ne pas franchir est nommée : le jour où le partage **déduirait** quelque
chose de l'état partagé (score d'adhérence, alerte « étape non cochée depuis n minutes », suggestion
de reprise), la qualification serait à rouvrir. Et **ne jamais présenter le partage comme un outil
de supervision ou de contrôle de qualité** : ce vocabulaire suggère une évaluation par le logiciel.

**Le registre RGPD est un document opposable, et il est à jour** : `docs/deploiement-et-conformite.md`
§ 3 et surtout **§ 3.1**, qui énumère ce qui sort de l'appareil (les 14 champs de fiche, les
références, l'identifiant opaque + le rôle déclaré), les durées mesurées (fenêtre 120 s, partage 3 h
par défaut borné à 12 h, purge 30 min après expiration) et ce qui ne sort jamais. **Il doit rester
cohérent avec la notice affichée à l'invité** (`#joinScreen`) : les deux évoluent ensemble, ou
aucun.

## Se repérer dans `index.html` (monofichier, ~37 900 lignes à la v5.115)
Le fichier s'ouvre sur un **grand commentaire d'architecture** (objectif, règles de conception,
modèle de données, règles de sécurité) : le lire en premier. Ensuite, dans l'ordre.

> **Le tableau ci-dessous est un RÉSUMÉ, pas un index** : il décrit une vingtaine de sections sur
> les **79** bannières `/* ===== … ===== */` du fichier, et volontairement sans numéros de ligne —
> ils seraient périmés au commit suivant. Pour l'index EXACT et à jour, une commande :
>
> ```bash
> grep -n '^/\* ===== \|^  /\* ===== ' index.html
> ```
>
> Découpage global (v5.57 — les chiffres glissent à chaque lot, la commande fait foi) : grand
> commentaire d'architecture ≈ lignes 2-276, CSS ≈ 361-8605, coque HTML statique ≈ 8606-9178 (dont
> **~26 fenêtres modales** déclarées en dur — `grep -c 'class="ai-modal' index.html`, auditées par
> `audit-a11y.mjs` —, plus deux surfaces plein écran qui n'en sont pas : `#monMode` et
> `#joinScreen`), JavaScript ≈ 9179 à la fin.

| Section (bannières `/* ===== … ===== */`) | Contenu |
|---|---|
| `<style>` | Tout le CSS (variables dans `:root`, thème sombre via `html[data-theme="dark"]`) |
| Backends | `KV` / `IDB` / `MEM` : trois stockages locaux interchangeables derrière `Data` ; **un espace local par compte** (`currentSpace`/`dbNameFor`/`spaceKey`, bascule par reload à la connexion d'un autre compte, jamais de mélange entre comptes) ; base IndexedDB version 6 (`openSpaceDb`), stores `fiches`, `meta`, `sessions`, `backups`, `attachments` (ArrayBuffer PDF), `protocols`, `attidx` (index de recherche dans les PDF) — un store neuf exige une montée de version, et tout store LU doit exister (`check-stores`) |
| State & Runtime | `state` (quoi afficher ; la bibliothèque affichée est `state.homeLib`, lue par la SOURCE UNIQUE `homeScope()` — `state.scope` est un champ MORT depuis v5.18, cf. A297-A304) ; collections personnelles `colls`/`sanitizeColls` (A475) ; `Runtime` (état vivant du mode crise) ; garde-fous `safeId`/`safeColor`/`safeImg`/`safeAttachment`/`sstr`/`sarr` |
| Modèle | `blankFiche`, `migrate` (point d'entrée sécurité/compat — SEUL lecteur de format, le v4 à pool), pool d'items (`bItems`/`bItemAdd`/`bItemDel`/`bItemMove`), `seed`/`seed2` (les deux aides d'exemple, seul matériel pédagogique livré), catégories |
| Load | `chooseBackend`, `load()` (démarrage), `persist`, `softDelete` |
| Runtime | minuteurs/compteurs/audio (`tickAll`, `beep`), sessions vives (`liveSessions`) |
| Sessions | auto-enregistrement (`persistLive`), reprise, compte-rendu |
| Render | `render()` → `applyViewChrome` (chrome d'en-tête) puis `renderLibrary` (accueil : `renderHomeList` sur la liste UNIE aides + protocoles, le type est un filtre `state.section` — `renderFiches`/`renderProtocols` n'en sont que des enveloppes ; vues Sessions/Moi/Administration de la colonne par `renderHomeTab`) / `renderRead` / `renderEditor` / `renderProtocolRead` / `renderProtocolEdit` (template strings + écouteurs) ; en lecture d'une aide, `overviewSection` (JOURNAL de parcours) et re-rendus ciblés `renderOvOnly`/`renderSvOnly`/`renderTkOnly` (la vue guidée `navSection`/`renderNavOnly` est PURGÉE depuis v5.20.9) |
| Flow SVG | `buildFlowSVG(f,cache)` : organigramme auto — géométrie PURE sans état (v4.7.0) ; l'état de session est PEINT par classes après insertion (`flowPaintState` : `fn-cur`/`fn-ok`/`fn-off`, halo et badge ✓ bakés masqués) et les nœuds sont NAVIGABLES en lecture (`bindSvgNav` → `jumpToBlock` — jamais de cochage dans le SVG, jamais de démarrage de session ; inerte dans l'éditeur) |
| Visionneuse PDF | `pdfLib` (chargement paresseux de `vendor/pdfjs`), `openPdfViewer` (rendu virtualisé par IntersectionObserver ; zoom d'OUVERTURE = « page entière » calculé d'après le ratio du document et la fenêtre, `pdfFitPageZ`, bornes 25–400 %, boutons « Page »/« Largeur », bouton ⤓ Télécharger v4.19.0 : relecture FRAÎCHE du binaire en IndexedDB via `attDlName` — JAMAIS le buffer déjà passé à pdf.js, `getDocument` le TRANSFÈRE à son worker et le laisse détaché, un blob resservi serait vide ; en PWA INSTALLÉE le téléchargement passe par la FEUILLE DE PARTAGE native — v4.19.1, `dlBlob` : en standalone, WebKit ignore `download` et NAVIGUE vers l'URL blob:, plein écran sans retour), fenêtre `#pdfModal` ; miniatures de la 1ʳᵉ page dans les listes « Documents » (`attThumbHtml`/`genAttThumb` : paresseuses, une à la fois, cache mémoire de session — jamais de chargement de pdf.js au démarrage) ; badge « △ à télécharger » si le binaire n'est pas encore sur l'appareil (`hydrateAttThumbs`/`refreshAttRow` — état décidé sur la lecture IndexedDB, rafraîchi en direct par le téléchargement de fond de la synchro) |
| Mini-Markdown | `mdBlocks`/`mdInline`/`mdRender`/`mdStrip`/`mdCells`/`mdCallout`/`mdTask` : parseur maison XSS-safe (esc() d'abord) du contenu rédigé des protocoles — titres, listes, citation, code, image, TABLEAUX (v4.4.2), ENCADRÉS TYPÉS et `==surligné==` (v4.4.3), LISTES COCHABLES `- [ ]` (v4.5.4). Registre et alignement viennent toujours d'un jeu FERMÉ posé en CLASSE, jamais d'un attribut piloté par l'utilisateur |
| Protocoles (« références » à l'écran) | `blankProtocol`/`migrateProtocol` (point d'entrée sécurité/compat), `renderProtocolRead`/`renderProtocolEdit` (éditeur Markdown, A452-A459) ; plus de sélecteur de section dans l'en-tête — la bibliothèque est UNIQUE depuis v5.0.0 (bannière « R4 ») |
| Export / Import | JSON (enveloppe `version: 3` — numéro de l'ENVELOPPE, le contenu est le modèle v4) + conteneur `.zip` « avec documents » (`zipBuild`/`zipParse` maison, `importAtts`) ; règles de rétrocompatibilité documentées sur place |
| Compte & synchro | `Auth` (OTP e-mail), `Sync` (pull/push local-first), fenêtres associées |
| Partage de session | `Share` (sondage REST, cadence adaptative, file hors-ligne, horloge de Cristian), noyau PUR `shareSnap`/`shareDiff`/`shareFold`/`shareCan`, application chirurgicale `SHARE_APPLY`/`sharePaintLive`, décision de démarrage `shareBootDecide` + écran `#joinScreen`, fenêtre d'appariement `#shareModal` et encodeur QR maison ; partage SANS serveur (v5.14) : noyau pur `sl*` (signalisation compacte, trame RPC, `slHub` — l'hôte tient la sémantique serveur), transports en direct (WebRTC) et « par l'écran » (QR optiques, jsQR), état unique du lien `slLink`, porte de parole `slSay`. Le serveur (`supabase/schema.sql`, section « partage de session ») est l'autorité : liste blanche des champs, secret par participant, code consommé, append-only, purge |
| Accessibilité | gestion centralisée des modales (focus, Échap, Tab ; v4.21.0 : verrou du défilement de fond `_bgLock`/`_bgUnlock` + `overscroll-behavior:contain` sur `.ai-modal`, position restaurée au pixel à la dernière fermeture ; **TECHNIQUE CHANGÉE v4.29.9** : le verrou est `overflow:hidden` sur `html` ET `body` (classes posées sur LES DEUX éléments), plus JAMAIS `body{position:fixed;top:-scrollY}` — sur iPhone, un body fixé RÉTRÉCISSAIT le rendu des fenêtres fixées de ~60 px en bas [« bande morte », dossier v4.29.x prouvé à la règle visuelle : accueil sain, fenêtre coupée dès le verrou] sans qu'AUCUNE mesure web ne le voie, et la bande était MASQUÉE depuis v4.23.3 par le fond peint sur html ; ne pas réintroduire de position:fixed sur body). **v4.23.0** : une fenêtre marquée `.sheet-full` (OPAQUE et plein écran, ex. feuille Plan) verrouille le fond à **TOUS les pointeurs** (`body.modal-full`) — la restriction au toucher n'existe que parce que figer `body` au pointeur fin décale le fond visible AUTOUR d'un petit dialogue ; une feuille opaque ne laisse rien voir du fond, et sans verrou la page continue de défiler derrière (constaté sur ordinateur) |
| Prompt IA · Créer | `AI_PROMPT` (le contrat donné à une IA pour produire une aide importable — à faire suivre à TOUT changement de modèle, gardé par `audit-prompt`), dialogue « Créer » (`renderCreateDlg`) |
| Compte · Moi · Administration | `renderAuth*` (fenêtre/vue Moi), `renderAdm` (page Administration, A494), `renderMembers`, `renderNewLib` (« Avec qui ? », demandes de bibliothèque A477-A479) |
| Guide · Prendre en main | `GUIDE_GESTES`, `GLOSSAIRE`, `GUIDE_ETAPES` (exercice guidé, A467) — gardés par `check-guide` et `audit-guide` |
| Retour système | pile réelle d'historique (`_H_LAYERS`, `_histSync`, A430), lien direct `#a=<id>` (`deepLinkFromHash`, A463) |
| Mode test | hook `?__actest` : expose les fonctions pures pour `tests.html` (`__ac_test__`, gardé par `check-actest`) |
