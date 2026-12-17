# Lot v6.48 — chantier « signes » : pictogrammes tracés, polices aux signes cliniques, croix, ligne d'identité

**Origine.** Audit design v6.48 (constats T1, T9, M5, T10, T12, T13), tous approuvés par l'auteur, y compris la mise à jour
des polices embarquées (règle 13 : décision explicite). Mesures : Chromium headless, 390 × 844, 820 × 1180, 1440 × 900,
clair et sombre, sonde de rendu (nœuds texte et pseudo-éléments, police réelle par CDP `CSS.getPlatformFontsForNode`).

## A1414 — Un pictogramme est un tracé de la table, jamais un caractère

**Constat T1** (mesuré) : 22 pictogrammes écrits en caractères (◎ ! ⇣ △ ? ▤ # des pastilles de section, ⇄ du menu ⋯,
⠿ des poignées, « ＋ » des ajouts et des gestes de la Conduite, « ▲ Exercice », « ● Session », « ▸ », ★ ⏱ ◆ ≡ de
l'éditeur, ⚠ ▶ ✓ ↺ de la Page) ; aucun n'est dans Manrope, IBM Plex Mono ni Source Serif 4 — six polices de repli les
dessinaient (Inter, DejaVu Sans, Liberation, FreeSerif, WenQuanYi…), chacune à sa graisse et à sa taille, à côté
d'icônes tracées. Sonde de rendu, avant : 30 sites hors police sur le tour d'écrans (accueil, Bibliothèques, Suivi, Moi,
fiche ACR, menu ⋯, Tout voir × 3, éditeur, protocole neuf, session) ; après : 0 à 390 px, 0 à 1440 px en sombre (hors
« △ » accolé à un mot, voir plus bas).

**Décision.** Applique A106 (« un glyphe vient de uiIcon, jamais écrit en clair ») et A13 jusqu'au bout.
- La table `uiIcon` gagne 20 tracés au gabarit commun (grille 24, trait 2, bouts ronds ; les formes pleines le disent
  dans leur tracé, comme `play`) : `target` ◎, `excl` !, `tri` △, `quest` ?, `refs` ▤, `route` ⇣, `hash` #, `swap` ⇄,
  `grip` ⠿ (trait 3), `more` ⋯ (trait 3), `x` ✕ ×, `loop` ↺, `dot` ●, `ring` ○, `sq` ■ ▪, `dia` ◆, `diao` ◇, `star` ★,
  `exo` ▲ (plein), `enter` ↵. Les autres signes prennent un tracé existant : ⏱ `stopwatch`, ▶ ▸ `play`, ≡ `book`/`list`,
  ⛶ `expand`, ▣ `img`, ↗ `link`, ↩ `backto`, № `counter`, ▾ ⌄ ⌃ le chevron tourné (`svg.ti.dn`/`.up`).
- `pic(nom, opts)` pose une icône DANS une ligne de texte, à son corps (1 em, classe `ti`) — là où le caractère tenait
  la place d'une lettre (« ● Session », « ⏱ lance … », « ↺ retour à »). Rendus en texte devenus HTML : `statusLbl`,
  l'état d'enregistrement `#hdrSaved`, le sur-titre et l'étiquette d'exercice, `#hdrBadge`, « Essayer ».
- « ＋ » (U+FF0B) : le tracé `plus` dans un bouton ou une rangée, « + » (U+002B, dans Manrope) dans une phrase, une
  option, un `textContent` ou un `content:` CSS (T9, geste 1).
- Le compte des participants du quai n'est plus « ⇄2 » mais `n:2` (`shareGlobTag`), peint derrière le tracé `swap`.
- Trois signes CSS deviennent un dessin CSS : la coche de la Page (`.sv-bx::after`) et du segmenté d'Administration
  sous `zw430`, le △ du minuteur bientôt échu (`clip-path` évidé — un triangle PLEIN est l'exercice).
- Le sommaire d'un protocole (`.rt-sum::before` « ≡ ») devient un élément `.rt-ic` portant `list`.
- **Ce qui reste du texte, et pourquoi.** Un signe ACCOLÉ À UN MOT qui porte son registre (« △ À relire » dans une
  phrase, « ⚠ » d'une notice, « ✓ au journal ») reste un mot marqué : le mot et le registre restent (consigne de
  l'auteur). Les flèches de texte (→ ← ↑ ↓, désormais dans la police, A1415), les touches de clavier (⌘K, ⇧⏎ dans
  `<kbd>`), « × » de multiplication (« ×2 »), les puces reconnues dans un texte COLLÉ (`MD_PASTE_BUL`, `STEP_PUCE_RX`,
  marquées `picto-texte`) sont du texte. Les ↶ ↷ ↻ ⟳ des messages ne sont pas dans le constat.
- **Garde-fou** : `check-icons`, sens 4. (a) liste fermée de 33 points de code interdits hors commentaire (exception
  marquée `picto-texte` sur la ligne) ; (b) la PLACE d'un pictogramme — `aria-hidden="true">X<`, `ic:'X'`, `g:'X'`,
  `content:"X"`, `>×</button>` — ne peut porter un signe hors des polices. `pic` est vérifié contre la table comme
  `uiIcon`. Vérifié capable d'échouer : « ＋ » remis dans un libellé et « ⚠ » dans une place → rouge, fichier restauré →
  vert.

**Harnais et tests mis à jour** (ils encodaient l'ancien rendu approuvé) : `tests.html` (`targetNeufTxt` → « + Nouveau
bloc », `shareGlobTag` → `n:2`), `audit-exercice`, `audit-partage`, `audit-doctrine` (« ● Session », « ● Partagé »…
cherchés sans le caractère) ; ↗ ▾ ⏱ ↺ ＋ △ ≡ ◇ ■ des sections A1203, A1176, A1226, A1229,
A1277, A1285-A1286, A900, A772, A807, A394/A450, P4, Horodater : lus comme tracé ou retirés du motif), `audit-k5`
(la coche de `#hdrSaved`, ▣ de la vignette).

*Précise A106, A13, A345 (le glyphe des étapes de la Page), A1293 § 1 ; aucune n'est renversée.*

## A1415 — Les polices embarquées portent les signes cliniques

**Constat T9** (mesuré, CDP) : ≥ ≤ ≠ ≈ → ← μ Δ α β ᵉ ʳ ₂ ⁴ manquaient aux trois familles (sous-ensemble « latin » de
Google Fonts) : un seuil « Chocs délivrés ≥ 3 » s'écrivait dans une autre police que son texte (Inter, DejaVu Sans
Mono, Liberation Serif selon la famille). Après : tous sortent de la police embarquée, sauf α β en Plex Mono (absents
de la fonte amont) et ↔ (absent de Manrope et Source Serif 4 : retiré de la plage). ⁺ ⁻ (U+207A-207B), proposés
par l'audit, n'existent dans AUCUNE des fontes amont : ils restent hors plage (le repli les dessine, comme avant).

**Décision** (décision explicite de l'auteur sur les actifs, règle 13).
- Les quatre fichiers sont refaits depuis les sources officielles (`google/fonts`, OFL), mêmes graisses et axes
  (Manrope variable `wght` 200-800 ; Plex Mono 600 et 700 ; Source Serif 4 instanciée `wght 600, opsz 14`, le point
  dont Google tirait son « 600 »), par un script reproductible `scripts/fonts-subset.py` (fontTools + brotli, hors
  dépendances du dépôt). Mêmes fonctionnalités OpenType (Manrope garde `tnum`, A1419), sans hinting.
- Plage = l'ancienne (aucun point de code perdu, vérifié) + U+02B3, U+0394, U+03B1-03B2, U+03BC, U+1D49, U+2070,
  U+2074-2079, U+2080-2089, U+2190-2193, U+2206, U+2248, U+2260, U+2264-2265. Glyphes ajoutés seulement où l'amont
  n'a pas le point de code : ᵉ et ʳ dans Manrope et Plex Mono sont un COMPOSITE du e et du r de la fonte, à l'échelle
  de ses chiffres supérieurs (chasse 600 gardée en mono) ; en Plex Mono, μ et Δ pointent le dessin de µ et ∆.
  Manrope perd sa table HVAR (avances lues dans gvar).
- `@font-face` : la même `unicode-range` sur les quatre déclarations. Tailles : 24 448, 10 272, 10 208, 22 552 octets.
- `vendor/fonts/README.txt` dit les sources (version, empreinte), la plage, la procédure, les tailles et les empreintes ;
  **la clé de cache** `STATIC_CACHE` de `sw.js` passe à `aides-cognitives-static-v2` — sans elle, l'installation
  n'écrit « que ce qui manque » et aucun appareil installé ne recevrait les nouvelles polices (le piège de PDFJS_CACHE).
  `check-vendor` relie désormais la clé du README à celle de `sw.js` et compare l'empreinte SHA-256 de chaque police ;
  vérifié capable d'échouer (clé divergente ; un octet ajouté).
- Reste à faire par l'auteur (règle 13) : le test sur un appareil DÉJÀ INSTALLÉ, mode avion.

## A1416 — La croix se dessine, le retour d'une page se lit au-dessus du titre

**Constat M5** (mesuré) : « × » en 17,5 px — 8,7 px de signe dans une cible de 40 px (22 %) ; quatre fenêtres sur sept
avec la croix nue. Dans « Veille et IA › Réglages détaillés », « ‹ Veille et IA » était écrit SOUS le titre.

**Décision.**
- La croix de 52 boutons (les 32 `.ai-x` et 20 croix de rangées, de puces, de bandeaux) devient le tracé `x` (14 px,
  trait 2, bouts ronds). `.ai-x` est un rond `--work` de 40 px (`border-radius:50%`) dans toutes les fenêtres, pages
  comprises ; mesuré : 40 × 40, tracé 14 × 14, aux trois formats. « Terminé » (`.sst-ok`) et « Fermer » de « Tout voir »
  (`.pm-close`) gardent leur forme : ce sont des mots, non des croix.
- Les pages de la fenêtre « Veille et IA » posent leur retour AU-DESSUS du titre (`#iaSetBack`, peint par
  `iaSetTitre`), comme toute tête de feuille (A480) et « ‹ Règles » d'Administration (A494) ; mesuré à 390 px : retour à
  y = 18, titre à y = 54 (avant : sous le titre). `iaPgTete` est purgée (grep : zéro émission). Le focus d'une page qui
  descend va sur ce retour ; d'une page qui remonte, sur la porte d'où l'on vient (inchangé).
- `check-icons` refuse un bouton dont tout le contenu est « × ».

*Amende A896 et A945 (le retour des pages de la fenêtre) ; applique A480 ; ne touche pas A1031 (comportement de la
croix).* **Harnais** : `audit-doctrine` cherche le retour dans `#iaSetBack`.

## A1417 — La ligne d'identité en deux lignes voulues ; le code à sa graisse réelle

**Constat T10** (mesuré à 390 px) : « SMUR · adulte · ACR · Validation : 01/2025 · » puis « à relire · exemple », un
« · » pendu en fin de ligne ; le code « ACR » en Plex Mono déclaré 500 (non embarqué, rendu en 600), son « · » composé
en mono.

**Décision** (précise A1145, amende A1232 et A1023, mots et ordre inchangés).
- La ligne (`.read-meta`, aide et protocole) porte deux groupes `.rm-g` : l'identité (catégorie · discriminant · code ;
  bibliothèque et état « validé » d'abord pour un protocole, dans son ordre), puis la validité (validation · états).
  Chaque groupe passe à la ligne EN ENTIER (éléments flexibles) ; dans un groupe, chaque information aussi.
- Le « · » est posé dans l'interstice (absolu, `left:-10px`) et la ligne rogne son bord gauche (`overflow-x:clip`, le
  rembourrage devenu marge) : un mot qui ouvre une ligne a son point hors du bord — ni « · » pendu, ni en tête (A621).
  Mesuré : 390 et 430 px « SMUR · adulte · ACR » / « Validation : 01/2025 · à relire · exemple » ; 320 px, la validité
  coupe à son tour, sans point en bout ; 820 et 1440 px, une seule ligne comme avant.
- Le code : `.rm-code`, Plex Mono 600 déclaré (sa graisse réelle) ; son point en Manrope. Le style en ligne
  `font-family` est retiré du gabarit.
- `.rm-by` n'a plus de règle propre (son point est le générique) ; gardée comme crochet du témoin A1023 (exemption
  nommée de `check-classes`). Témoin A1023 mis à jour : le point est le `::before` de « modifiée par », rogné en tête.

## A1418 — La coupe des phrases

**Constat T12.** **Décision** : `text-wrap:balance` sur `.empty` ; `text-wrap:pretty` sur `.md-p`, `.md-q`,
`.pos-body`, `.g-note`, `.tk-empty`, `.notice`, `.pre-rn`. Amélioration progressive (un moteur qui l'ignore coupe comme
avant). Mesuré : valeurs calculées `balance`/`pretty` sous Chromium.

## A1419 — Les chiffres d'un compte qui change sont tabulaires

**Constat T13.** **Décision** : `font-variant-numeric:tabular-nums` (fonction `tnum` de Manrope, gardée dans le
sous-ensemble A1415) sur `.ovp-n`, `.tmr-lab`, `.hc-cnt`, `.ctg-n`, `.ctg-en`, `.conf-sub`, `.pf-n`, `.eso-s`, et sur
toute la session (`.ov-block`, `#cbTimers`, `.rt-dock`, `#sessionDock`), sous `:where()` — sans spécificité, une règle
plus précise garde la main. Mesuré : la largeur du chrono de la capsule ne bouge plus d'une seconde à l'autre (74,3 px).
