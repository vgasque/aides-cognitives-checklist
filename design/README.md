# design/ — export du Design System

Dossier **hors app** : rien ici n'est servi par la PWA (absent d'`ASSETS` dans `sw.js`).

1. **`ds/`** alimente le projet « Design System » de claude.ai/design
   (projectId `ded5aff6-1b5c-4813-919d-c9774c5163d1`).
2. **Les icônes** ne vivent plus ici : `design/icons/` a été SUPPRIMÉ avec l'identité de marque
   v1, et les masters vectoriels sont remplacés par **une géométrie unique dans un script**
   (§ 2 ci-dessous).

---

## 0. Le contrat de design — la seule source (A1450-A1456)

- **`contrat.mjs`** — LE contrat : règles, primitives (valeurs brutes), rôles (les tokens de
  l'app, qui ne lisent qu'une primitive), composants (qui ne lisent que des rôles), échelles
  fermées. Tout garde-fou de design le LIT ; aucun ne recopie plus une constante. Sa tête porte la
  procédure « tout revoir à zéro ».
- **`contrat-lib.mjs`** — lecture commune (projection des rôles, blocs de tokens d'`index.html`,
  empreinte du contrat, génération de `LANGAGE.md`).
- **`contrat-sync.mjs`** — réécrit sur place les VALEURS des tokens de `:root`, du sombre et de la
  recopie d'impression d'après le contrat (`--voir` pour regarder d'abord). N'ajoute ni ne retire
  aucun token : un rôle neuf s'écrit à la main, à sa place, avec son commentaire, PUIS dans `ROLES`.
- **`LANGAGE.md`** (et `ds/LANGAGE.md`) — le langage, GÉNÉRÉ par `npm run design:build` ;
  `check-contrat` échoue s'il diffère du contrat. Ne pas l'éditer.
- **`references/`** — douze captures de référence (accueil, aide, session, Moi ; téléphone et
  bureau ; clair et sombre) et `manifeste.json`, liées à l'empreinte du contrat :
  `node design/reference.mjs` compare l'app aux références (pixel à pixel),
  `node design/reference.mjs --maj` les réécrit — obligatoire quand le contrat change.
- **`cliquets.json`** — la dette mesurée (rayons écrits en chiffres, matières recopiées, états
  manquants, cliquables sans survol) : elle ne peut que baisser (`--maj` l'abaisse).

Un autre chantier AJOUTE un token : l'écrire dans `index.html` (`:root` et, s'il change la nuit,
le sombre), puis l'entrée de `ROLES` dans `contrat.mjs` (une référence `famille.nom`, la primitive
ajoutée si sa valeur est neuve, ou `D(expr, motif)` pour un dérivé), puis `npm run design:build`
et `node design/reference.mjs --maj`. `npm run check` dit précisément ce qui manque.

---

## 1. `ds/` — le design system généré

- `build.mjs` — génère `ds/` en **extrayant** tokens, `PALETTE` et CSS réels d'`index.html`
  (source de vérité unique ; **ne jamais éditer les fichiers générés**).
- `capture.mjs` + `captures/` — **le DOM RÉEL des surfaces de crise et de l'accueil** (v5.51.1) :
  les démos écrites à la main avaient divergé du code (rail ①②③, Échelle, glyphes ⚠/△, quai
  d'avant la v5.6 — tous purgés, et publiés comme vivants). `node design/capture.mjs` (Playwright,
  dev seulement) relève l'écran de démarrage, les étapes, « Vérifier », le journal, le parcours, la
  Page, l'accueil, l'en-tête, la capsule, le quai et le menu ⋯ sur l'aide d'exemple ; `build.mjs`
  les intègre (échec bruyant si une capture manque). **À rejouer quand une de ces surfaces change.**
- `ds/` — sortie générée : **21 fiches HTML** (Fondations + Composants ; chaque fiche montre les
  deux thèmes et embarque le CSS complet, ce qui la rend **autonome** — c'est voulu, l'outil
  distant les lit isolément), `tokens/tokens.css`, et `GUIDELINES.md`.
- `ds/GUIDELINES.md` — **rédigé à la main**, seul fichier de `ds/` à éditer (sa partie
  normative — tokens, échelles, composants — a désormais sa version générée et vérifiée,
  `LANGAGE.md`, A1454 ; GUIDELINES ne garde que la prose d'usage). ⚠ **Aucun script
  ne le régénère, donc rien ne signale sa péremption** : il est resté à la v4.34 pendant vingt et
  une versions, puis à la v4.55 pendant tout le chantier v5, décrivant trois surfaces supprimées.
  À relire à chaque lot qui touche une surface — c'est sa seule protection. Il RESTE dans `ds/` :
  la synchro pousse `design/ds/` *tel quel*, le déplacer d'un niveau le sortirait du périmètre
  envoyé au projet distant. `scripts/design-check.mjs` l'exclut donc explicitement de sa
  vérification de dérive (il n'est pas produit par `build.mjs`).

### Resynchroniser après une évolution du design

1. `node design/capture.mjs` si une surface capturée a changé, puis `node design/build.mjs`
2. Demander à Claude Code : « resynchronise le design system » (outil DesignSync, composant par
   composant — jamais de remplacement en bloc).

`npm run design:check` échoue si `ds/` a dérivé du CSS d'`index.html` ; `release.sh` régénère
automatiquement. Attention à sa mécanique en mode `--strict` : il régénère, compare, **puis
restaure** — un arbre propre après un échec ne veut donc pas dire qu'il n'y a pas de dérive.

> **Poids dans l’historique git.** Ces 21 fiches de **~815 Ko chacune** (le CSS embarqué a
> triplé depuis le « ~275 Ko » d'origine — chiffre corrigé à l'audit v5.19.5) sont réécrites en
> bloc à chaque `design:build`. Elles sont quasi identiques entre elles et d'une version à
> l'autre, donc elles se delta-compressent très bien : `git gc` a ramené `.git` de 151 Mo à
> 6,2 Mo (v4.34.0), puis de 154 à 18 Mo (v5.19.3) — à rejouer quand `.git` regonfle. Ce n'est
> pas un défaut de structure — et il ne faut PAS dé-dupliquer leur CSS, qui est le prix de leur
> autonomie.

---

## 2. Les icônes — UNE géométrie, un script, dix cadrages

**`design/icons/` n'existe plus.** Il gardait une douzaine de masters SVG d'une identité
abandonnée (un cerveau associé à une croix médicale) ; l'identité de marque v1 les a tous
remplacés par **`scripts/build-icons.mjs`**, qui régénère **toutes** les icônes servies à
partir d'une seule géométrie déclarée en tête du fichier.

**La marque** : un **chronomètre coché à onglet** — un chronomètre dont la coupure de l'anneau
laisse sortir une coche, surmonté d'un onglet d'intercalaire. Le temps, la validation et le
protocole dans un seul signe, d'un trait d'épaisseur constante et à bouts coupés (SF Symbols
et Material 3 arrondissent ; l'arrondi date sa décennie).

**Pourquoi un script et non des fichiers binaires** : dix rasters dessinés à la main
divergent — c'est la leçon des listes tenues en double de ce dépôt. La marque n'existe qu'à un
seul endroit (`GLYPHE`), et chaque sortie n'est qu'un **cadrage** : couleur de fond, coins,
échelle.

```bash
node scripts/build-icons.mjs
```

> ⚠ **CHANGER CES OCTETS NE CHANGE PAS CE QUI EST INSTALLÉ.** `sw.js` range les icônes dans un
> cache versionné par `APP_VERSION` : sans `./release.sh X.Y.Z`, un appareil déjà installé garde
> les ANCIENNES icônes, indéfiniment et sans un mot — exactement le piège de pdf.js.

### Ce qui est servi (racine du dépôt)

Tous sont générés par `build-icons.mjs`, tous sont listés dans `ASSETS` (`sw.js`), donc
disponibles hors ligne dès l'installation.

| Fichier | Rôle |
|---|---|
| `favicon.ico` (16+32+48), `favicon.svg`, `favicon-16.png`, `favicon-32.png` | onglet |
| `icon-192.png`, `icon-512.png` | manifest, cadrage `any` |
| `icon-192-maskable.png`, `icon-512-maskable.png` | manifest, cadrage `maskable` |
| `icon-monochrome-512.png` | icône thématisée Android 13+ |
| `apple-touch-icon.png` | écran d'accueil iOS |
| `logo-glyph.svg` | la marque DANS l'app (accueil), posée en **masque CSS** sur `currentColor` |

### Règles d'export — ce qui ne se devine pas

- **L'échelle la plus contraignante n'est pas Apple mais Material 3** : l'icône adaptative ne
  garantit qu'un disque de 66 dp sur 108, soit **61 % du canevas**. Le cadrage `maskable` s'y
  tient ; les autres, que personne ne masque, respirent davantage.
- **DEUX FORMES, volontairement divergentes** (ne pas « harmoniser ») : les icônes
  d'**application** sont un **carré plein** — iOS et Android appliquent leur propre masque, et
  pré-arrondir produit un double arrondi qui rogne le glyphe ; le **favicon** est à **coins
  arrondis**, car personne ne le masque et il se pose dans un conteneur déjà arrondi.
- **Deux réglages de taille de glyphe** (leçon v4.22.5) : iOS pose l'icône PLEIN BORD, macOS
  (Safari « Ajouter au Dock », Chrome installé) la place dans une tuile à ~80 % du canevas — un
  glyphe calibré pour iOS y paraîtrait perdu. On compense sur le cadrage `any` ; ne PAS
  agrandir `apple-touch-icon`, l'iPhone est déjà à la bonne taille.
- **Ordre des `<link rel="icon">`** : WebKit exploite `sizes` moins finement que Blink et peut
  retenir la dernière déclaration comprise — terminer par le **32 px**, et ne JAMAIS y déclarer
  une grande taille (le 192 y provoquait un liseré).
- **Servir la taille NATIVE de l'emplacement** : un favicon de 192 px dans un onglet de 16 px
  force une réduction ×12, dont le filtre laisse une arête semi-transparente lue comme un
  **liseré blanc**. Vérification d'un export : aucun pixel du contour ne doit avoir un alpha
  < 255.
- Le bleu de marque ne circule pas dans le CSS de l'app : les couleurs d'interface restent les
  tokens `:root` d'`index.html`.

> **Un seul script, et c'est récent.** `scripts/build-favicons.mjs` et
> `scripts/build-app-icons.mjs` ont été SUPPRIMÉS : ils lisaient encore
> `design/icons/icon-rounded-preview.svg` et `design/icons/icon-master-white-glyph.svg`, partis
> avec le dossier — ils **échouaient donc si on les lançait**, et ils dessinaient l'ancienne
> marque. `build-icons.mjs` produit toutes leurs sorties (vérifié fichier par fichier), plus
> `icon-monochrome-512.png` et `logo-glyph.svg` : aucune capacité perdue. N'ayant jamais eu de
> point d'entrée `npm`, rien n'avait signalé qu'ils étaient morts — c'est le corollaire de la
> règle 14 : une suppression de dossier emporte ce qui le LIT, pas seulement ce qui le cite.
