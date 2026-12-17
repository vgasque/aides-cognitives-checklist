Fontes vendorisées — sous-ensembles LATIN, format woff2. Trois familles, trois offices.

Fichiers  : source-serif-4-latin-600.woff2 (22 552 octets)   — la MARQUE et le DOCUMENT (Page, compte rendu)
            manrope-latin-var.woff2 (24 448 octets)          — INTERFACE (variable, graisses 500 à 800)
            ibm-plex-mono-latin-600.woff2 (10 272 octets)    — VALEURS mono (chronos, doses, comptes)
            ibm-plex-mono-latin-700.woff2 (10 208 octets)    — idem, graisse forte
Origine   : dépôt google/fonts (branche main, raw.githubusercontent.com), relevé le 17/12/2026 —
            ofl/manrope/Manrope[wght].ttf (Version 4.505)
              sha256 3ae11c49db0455a3cc33e37d380f20fdb8c7f8b41dc07625c177e3d87a9d6ae6
            ofl/ibmplexmono/IBMPlexMono-SemiBold.ttf (Version 2.3)
              sha256 d3c38e55c78f5b0f28009fddba4834ec503278936a5986032424c9bd2d23aa46
            ofl/ibmplexmono/IBMPlexMono-Bold.ttf (Version 2.3)
              sha256 ac27abd6450a64dd94467580a02fe6235156d5b92f2926ebbc8e7489df64e0be
            ofl/sourceserif4/SourceSerif4[opsz,wght].ttf (Version 4.004), instance wght 600 · opsz 14
              sha256 97b2d4da6e3cb494b5a1e66ae176914d852ccabef49e0c02c0df25f3e39aca0b
            Jusqu'à v6.47 : les fichiers « latin » de fonts.gstatic.com (Source Serif 4 v14, Manrope
            v20, IBM Plex Mono v20), sans les signes ci-dessous.
Empreintes, servies sous la clé de cache aides-cognitives-static-v2 (STATIC_CACHE de sw.js) —
            changer une empreinte sans changer cette clé : les appareils installés gardent l'ancienne
            fonte (check-vendor relie les deux) :
            source-serif-4-latin-600.woff2 sha256 760687e5e6de38cbc86a030394d67b3e86505d1789521068a40969f874f26e8a
            manrope-latin-var.woff2 sha256 6058503253da220334d13ee649744a0b483ae3340c62181627d88a3645c4f4ec
            ibm-plex-mono-latin-600.woff2 sha256 f5d6bc4e0ea27888776e0accf32d8a6d3138b3ed3d827f339629f1c807706020
            ibm-plex-mono-latin-700.woff2 sha256 81aeb1e4776db40d465db5a0a74dc247db15cd1d967743b96653b4ef3a47a2e9
Plage     : la plage « latin » de Google (U+0000-00FF, U+0131, U+0152-0153, U+02BB-02BC, U+02C6,
            U+02DA, U+02DC, U+0304, U+0308, U+0329, U+2000-206F, U+20AC, U+2122, U+2191, U+2193,
            U+2212, U+2215, U+FEFF, U+FFFD, plus U+0102, U+0300-0301, U+0303, U+0309, U+0323 que ses
            fichiers portaient) ET, depuis v6.48 (A1415), LES SIGNES D'UN TEXTE CLINIQUE :
            U+02B3 ʳ, U+0394 Δ, U+03B1-03B2 α β, U+03BC μ, U+1D49 ᵉ, U+2070 ⁰, U+2074-2079 ⁴…⁹,
            U+2080-2089 ₀…₉, U+2190-2193 ← ↑ → ↓, U+2206 ∆, U+2248 ≈, U+2260 ≠, U+2264-2265 ≤ ≥
            — la même liste que les `unicode-range` des @font-face d'index.html (les deux bougent
            ensemble, ou le navigateur n'ira jamais chercher le signe dans la fonte). α β n'existent
            pas dans IBM Plex Mono : ils y retombent sur le repli, comme avant.
Licence   : SIL Open Font License 1.1 pour les trois — redistribution autorisée, y compris
            embarquée. Source Serif 4 : https://github.com/adobe-fonts/source-serif/blob/main/LICENSE.md
            Manrope : https://github.com/sharanda/manrope/blob/master/LICENSE
            IBM Plex Mono : https://github.com/IBM/plex/blob/master/LICENSE.txt

POURQUOI EMBARQUÉES ET NON APPELÉES. L'application fonctionne HORS LIGNE par construction (SMUR,
sous-sol, mode avion) : une police appelée sur un CDN ne s'afficherait pas là où elle sert. Elles
sont donc servies depuis le dépôt, précachées par sw.js (entrées dans ASSETS) — et la CSP
n'autorise aucune origine externe pour les polices (font-src 'self').

POURQUOI LE SEUL SOUS-ENSEMBLE LATIN. Chaque sous-ensemble (latin-ext, grec, cyrillique) est du
poids embarqué pour rien : l'app est en français.

POURQUOI MANROPE EN FONTE VARIABLE, ET PLEX MONO EN DEUX STATIQUES. L'interface emploie QUATRE
graisses de l'échelle (500 · 600 · 700 · 800) : quatre fichiers statiques auraient pesé plus qu'un
seul variable de 24 Ko, et une graisse manquante aurait été SYNTHÉTISÉE par le moteur (plus lourde,
moins nette). Le mono n'en emploie que deux, où deux statiques sont plus légères qu'un variable.

CE QUE CE POIDS ACHÈTE (refonte v5.6, « verre clinique »). Les trois familles portent trois
natures et ne se croisent jamais. RÈGLE D'EMPLOI (v6.48, A1425 — l'ancienne phrase « le serif ne sort
que sur un titre de fiche » ne disait plus vrai depuis le lot v5.30, qui a passé le titre de lecture en
sans) :
  · le SERIF SIGNE : la marque (« Aides cognitives » : colonne, en-tête, bienvenue, chargement, écran
    « Rejoindre une session ») et ce qui est un DOCUMENT (cartouche de la Page et du protocole imprimé,
    titre du compte rendu). Jamais dans le contenu clinique, jamais en session. Lecteurs nommés :
    `SERIF_OK` de scripts/check-fonts.mjs ;
  · le MONO MESURE : temps, durées, comptes d'un instrument, codes (d'aide, de session), dates de
    validation, version — en 600 ou 700, les deux seules graisses embarquées (check-echelles). Un mot
    (« SI », « ICI ») n'est pas une valeur : il est en Manrope, au dessin des mots d'état ; un compte de
    liste non plus (A1291) ;
  · MANROPE tient tout le reste.
45 Ko au total, précachés une fois.

POURQUOI LES SIGNES (v6.48, A1415). Le sous-ensemble « latin » de Google ne porte ni ≥ ≤ ≠ ≈ ni
→ ← ni μ Δ ₂ ᵉ ʳ : un seuil (« Chocs délivrés ≥ 3 »), une dose (« 5 μg/kg »), « 1ʳᵉ intention »
s'écrivaient avec un signe tiré d'une police de repli — Inter, DejaVu, Apple Symbols selon
l'appareil —, d'un autre dessin et d'une autre graisse que le texte qu'il qualifie. Coût mesuré :
+1,3 Ko pour les quatre fichiers. Trois signes N'EXISTENT PAS dans l'amont et sont COMPOSÉS par le
script, jamais dessinés : « ᵉ » et « ʳ » (Manrope, Plex Mono) = le « e » et le « r » de la fonte à
l'échelle et à la hauteur de ses propres chiffres supérieurs ; « μ » et « Δ » de Plex Mono pointent
ses glyphes « µ » et « ∆ ». Manrope perd sa table HVAR (avances variables relues dans gvar).

PROCÉDURE (reproductible : deux passes donnent les mêmes octets).
  1. Récupérer les quatre fontes amont ci-dessus dans un dossier à part, vérifier leurs sha256.
  2. python3 -m venv /tmp/ftv && /tmp/ftv/bin/pip install fonttools brotli
  3. /tmp/ftv/bin/python -I scripts/fonts-subset.py <dossier-des-sources> vendor/fonts
  4. Mettre à jour les tailles ci-dessus, et `STATIC_CACHE` dans sw.js (clé `-vN` suivante) :
     sans cela, un appareil DÉJÀ INSTALLÉ garde les anciens fichiers indéfiniment (AGENTS.md,
     « Mettre à jour un actif vendorisé »).
  5. Si la plage change : les `unicode-range` des quatre @font-face d'index.html.
  6. `npm run check` (check-vendor compare les octets annoncés à ceux du disque ; check-sw vérifie
     que chaque fichier existe et figure dans ASSETS).

MISE À JOUR = décision explicite (comme pdf.js) : re-télécharger, re-mesurer le poids, mettre ce
fichier à jour, rejouer `npm run check`.
