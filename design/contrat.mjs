/* ═══════════════════════════════════════════════════════════════════════════════════════════════════════════════
   LE CONTRAT DE DESIGN — LA SEULE SOURCE (v6.48, A1450).

   Ce fichier dit, en données, ce qu'est le langage visuel de l'application : ses VALEURS (primitives), ce que chaque
   valeur VEUT DIRE (rôles, c'est-à-dire les tokens CSS `--…`), et comment les objets de l'interface s'en servent
   (composants). Les échelles fermées — gris, ombres, rayons, espacements, durées, corps, graisses, interlignes,
   interlettrages, hauteurs de contrôles, paliers de largeur — sont déclarées ICI et nulle part ailleurs : les
   garde-fous `scripts/check-*.mjs` les lisent dans ce fichier au lieu d'en tenir une copie.

   TROIS ÉTAGES, ET UN SENS UNIQUE DE LECTURE :
     1. PRIMITIVES — des valeurs brutes, nommées (« gris.j3 », « rayon.r4 »). Elles n'existent pas en CSS.
     2. RÔLES — les tokens CSS (`--work`, `--ink-2`, `--warn`…). Un rôle ne lit QU'UNE PRIMITIVE, par thème ; quand il
        doit être calculé (une transparence, une zone sûre du système), il est un DÉRIVÉ nommé et motivé.
     3. COMPOSANTS — bouton, puce, segmenté, rangée de menu, carte, feuille, notice, champ. Un composant ne lit QUE
        des rôles (`var(--…)`), jamais une primitive ni une valeur brute ; il a une règle maîtresse et des états.

   `:root` (thème clair) et `html[data-theme="dark"]` (sombre) d'`index.html` doivent être EXACTEMENT la projection des
   rôles : `scripts/check-contrat.mjs` (dans `npm run check`) le vérifie dans les deux sens — un token de plus, de
   moins ou d'une autre valeur, d'un côté ou de l'autre, est rouge. Le bloc CSS garde ses commentaires (sa doctrine) :
   c'est pourquoi il est VÉRIFIÉ et non réécrit en entier (A1451) ; `node design/contrat-sync.mjs` y réécrit les seules
   VALEURS qui ont changé dans ce fichier, à leur place.

   ─── LA PROCÉDURE « TOUT REVOIR À ZÉRO » ──────────────────────────────────────────────────────────────────────────
   Une refonte totale (autres couleurs, autre typographie, autres rayons…) ne touche ni les garde-fous ni leur
   mécanique ; elle se fait ICI, dans cet ordre :
     1. Réécrire les VALEURS des primitives (et, au besoin, la LISTE : retirer un cran d'échelle, en ajouter un). Les
        noms des rôles ne changent pas si leur sens ne change pas : c'est ce qui permet de tout repeindre sans toucher
        une règle CSS.
     2. Si un rôle disparaît ou naît : l'écrire ici, puis dans `:root`/sombre (le contrôle dit lesquels manquent ou
        sont en trop), puis dans les règles qui le lisent (`check-tokens` dit les morts et les fantômes).
     3. `node design/contrat-sync.mjs` : réécrit les valeurs des deux blocs de tokens d'`index.html` (et la recopie
        d'impression du clair) depuis ce fichier.
     4. `npm run check` : les échelles fermées sont désormais celles d'ici — tout ce qui sort des nouvelles échelles est
        signalé, règle par règle. Corriger jusqu'au vert ; les cliquets (`design/cliquets.json`) ne remontent pas.
     5. `npm run design:build` : régénère la doc de langage (`design/LANGAGE.md`) et le design system (`design/ds/`).
     6. `node design/reference.mjs --maj` : reprend les captures de référence (l'empreinte du contrat a changé :
        `npm run check` l'exige) — et on LES REGARDE : ce sont elles qui montrent ce que la refonte a fait.
   Ce qui ne bouge jamais dans une refonte : les règles (registres de couleur de la règle 8, plancher de 11 px, cibles
   44/32 px, champs à 16 px au toucher, une couleur jamais seule) — elles sont dans `REGLES`, et la doc les redit.

   QUAND UN AUTRE CHANTIER AJOUTE UN TOKEN : il l'ajoute ICI (dans ROLES, avec sa primitive — ou une primitive neuve
   dans la bonne famille ; un calcul est un D(expr, motif)) en même temps que dans `:root` (et le sombre s'il change la
   nuit). Sinon `check-contrat` est rouge et dit lequel. Le contrat ayant changé, suivent `npm run design:build` (la doc)
   et `node design/reference.mjs --maj` (les références, qu'on regarde). Un token redéfini DANS UNE RÈGLE (contexte,
   `--tcol` d'une catégorie…) n'entre pas dans ROLES ; seule sa couleur doit être une primitive (point 3).

   Aucune dépendance : un module ES qui exporte des objets. Les expressions régulières des exemptions sont écrites en
   chaînes (le contrat se sérialise, son empreinte lie les références visuelles).
   ═══════════════════════════════════════════════════════════════════════════════════════════════════════════════ */

/* ═══ 0. LES RÈGLES QUI NE SE REFONDENT PAS ══════════════════════════════════════════════════════════════════════ */
export const REGLES = {
  registres: {
    crit: 'ROUGE — ce qui TUE si on l’oublie, et l’alarme active. Rien de permanent n’est rouge.',
    warn: 'AMBRE — là où l’on risque de SE TROMPER (dose, dilution, seuil), et l’échéance.',
    ok: 'VERT — fait, ou système nominal (le « ● SESSION » de l’ECAM).',
    act: 'BLEU — l’action et le bloc courant.',
    neutre: 'Ce qui tourne normalement et ne demande rien n’a PAS de couleur. Une couleur n’est JAMAIS seule : toujours un glyphe et un mot.',
  },
  plancherTypo: 11,
  ciblesCrise: 44,
  ciblesHorsCrise: 32,
  champTactile: 16,
  zoom: 'Toute hauteur relative à la fenêtre s’écrit calc(100dvh / var(--zf,1)) ; les paliers de largeur passent par html.zw… (ZOOM_W_STEPS), jamais par une media query.',
  matieres: 'Trois matières : SYSTÈME (sombre, capsule et quai), TRAVAIL (blanc, la seule qui projette une ombre), AMBIANCE (gris, le fond). La nuit ne projette pas : elle borde.',
};

/* ═══ 1. PRIMITIVES — les valeurs brutes ═══════════════════════════════════════════════════════════════════════════
   Une primitive n'est jamais lue par une règle CSS : elle est lue par un RÔLE. Les couleurs s'écrivent en hex à six
   chiffres ou en rgba() ; le contrôle compare des valeurs normalisées (casse, espaces, #fff = #ffffff). */
export const PRIMITIVES = {
  /* A1335 — la rampe des gris : neuf pas par thème, tous sur la teinte 255°. */
  gris: {
    j0: '#ffffff', j1: '#f4f5f7', j2: '#eceef1', j3: '#dfe3e8', j4: '#c3ccd6', j5: '#828c98', j6: '#5b6472', j7: '#1d232b', j8: '#14181d',
    n0: '#0d0f13', n1: '#14181e', n2: '#1e232b', n3: '#2c313a', n4: '#39414c', n5: '#333b47', n6: '#6b7480', n7: '#9aa5b3', n8: '#e6eaf0',
  },
  /* Les gris HORS RAMPE, nommés (exemptions de `check-tokens`) : la matière système éclaircie de la nuit porte ses crans. */
  grisHors: {
    'sys-creux-n': '#3d4653',   // le creux d'une touche ouverte du quai la nuit (#39414c ne s'écarterait que de 1,04:1)
    'sys-bord-n': '#7c879a',    // bord d'une touche et d'un contrôle sur la matière système de nuit (3:1, C2)
    'sys-encre2-volet': '#c0c8d3', // encre secondaire relevée dans le volet de nuit (4,62:1, N1)
  },
  /* Les teintes des quatre registres et de leurs filets, fonds et variantes système. */
  vert: { 'rgb-j': '29,122,56', 'rgb-n': '111,213,150', 'pale-j': '#e8f2ea', 'pale-n': '#12241a', sys: '#6fd596', 'filet-j': '#bfd8c6', 'filet-n': '#1e3a28' },
  ambre: {
    j: '#7a5900', n: '#fbbf24', filet: '#b45309', 'pale-j': '#fbf3dc', 'pale-n': '#2b2005', anneau: '#96690a', 'sys-fond': '#3c2b06',
    'doux-j': '#eddfb6', 'doux-n': '#3a2f12', 'eclair-j': '#f5b800', 'eclair-bord-j': '#8a5200', 'eclair-bord-n': '#f59e0b',
  },
  rouge: { j: '#a32e1f', 'filet-j': '#c43d34', n: '#ff7a70', 'pale-j': '#fbf0ee', 'pale-n': '#211114', sys: '#ff9d94', 'doux-j': '#ecc4bc', 'doux-n': '#3a1f1c' },
  bleu: {
    j: '#17477f', n: '#8fb8e8', 'pale-j': '#e3ecf7', '100-j': '#cddbf0', '200-j': '#b9cde6',
    'pale-n': '#1b3a63', '100-n': '#24497a', '200-n': '#355f92', 'trait-schema-n': '#4e8fd9',
  },
  /* Couleurs de service, sans registre. */
  service: { 'lightbox-legende': '#cfe0dd', noir: '#000000', 'surligne-pdf': 'rgba(255,213,0,.4)', 'surligne-pdf-anneau': 'rgba(199,138,0,.85)' },
  /* Transparences : voiles, creux et filets de la matière système. L'encre des ombres et des voiles est UNE : 20,24,29. */
  alpha: {
    'blanc-07': 'rgba(255,255,255,.07)', 'blanc-10': 'rgba(255,255,255,.1)', 'blanc-12': 'rgba(255,255,255,.12)', 'blanc-14': 'rgba(255,255,255,.14)',
    'blanc-16': 'rgba(255,255,255,.16)', 'blanc-18': 'rgba(255,255,255,.18)', 'blanc-22': 'rgba(255,255,255,.22)',
    'anneau-quai-j': 'rgba(29,35,43,.85)', 'anneau-quai-n': 'rgba(230,234,240,.8)',
    'voile-45': 'rgba(20,24,29,.45)', 'voile-55': 'rgba(20,24,29,.55)', 'voile-92': 'rgba(20,24,29,.92)',
    'voile-n-50': 'rgba(0,0,0,.5)', 'voile-n-62': 'rgba(0,0,0,.62)', 'voile-n-94': 'rgba(0,0,0,.94)',
    'guide-j': 'rgba(244,245,247,.42)', 'guide-n': 'rgba(13,15,19,.42)',
  },
  /* La couleur d'accent choisie par l'utilisateur (v4.5) — jamais vert, ambre ni rouge. Lue par `[data-accent]`. */
  accents: {
    'teal-j': '#0f766e', 'violet-j': '#6d28d9', 'indigo-j': '#4338ca', 'framboise-j': '#be185d', 'ardoise-j': '#475569',
    'teal-n': '#0d9488', 'violet-n': '#8b5cf6', 'indigo-n': '#6366f1', 'framboise-n': '#db2777', 'ardoise-n': '#64748b',
  },
  /* Les teintes de CATÉGORIE (`PALETTE` du script) — hors registres (A408 : jamais plus proches d'un registre que deux
     catégories entre elles). Le contrôle vérifie que le script porte exactement cette liste, dans cet ordre. */
  categories: ['#905a39', '#6f684a', '#4f6727', '#116b4c', '#226a71', '#1f6f96', '#45556b', '#0d5b56', '#5156b6', '#755a96', '#7a2f6b', '#95516c'],
  /* A1338 — l'élévation en quatre niveaux, une seule encre. */
  ombre: {
    encre: '20,24,29',
    pose: '0 1px 2px rgba(20,24,29,.05)',
    flottant: '0 1px 2px rgba(20,24,29,.06),0 6px 16px rgba(20,24,29,.08)',
    menu: '0 8px 28px rgba(20,24,29,.18)',
    fenetre: '0 12px 40px rgba(20,24,29,.26)',
    montante: '0 -12px 32px rgba(20,24,29,.26)',
    courant: '0 12px 32px rgba(20,24,29,.12)',
    aucune: 'none',
  },
  familles: {
    ui: "'Manrope',system-ui,-apple-system,'Segoe UI',Roboto,sans-serif",
    mono: "'IBM Plex Mono',ui-monospace,'SF Mono',Menlo,Consolas,monospace",
    titre: "'Source Serif 4',Georgia,'Times New Roman',serif",
  },
  corps: { c12: '12px', c135: '13.5px', c15: '15px', c175: '17.5px', c21: '21px', c24: '24px' },
  /* A1473 (S13) — l'échelle d'AFFICHAGE : les grands chiffres de la Conduite, un pas de ≈ 1,25 à 1,33. */
  affichage: { d48: '48px', d60: '60px', d72: '72px', d96: '96px', d120: '120px', d160: '160px' },
  graisse: { w500: '500', w600: '600', w700: '700', w800: '800' },
  rayon: { r1: '8px', r2: '10px', r3: '12px', r4: '14px', pilule: '999px' },
  espace: { e8: '8px', e10: '10px', e16: '16px', e20: '20px', e24: '24px' },
  hauteur: { h32: '32px', h40: '40px', h44: '44px', h48: '48px', h52: '52px' },
  /* A1465 — les épaisseurs de trait (filet, bord de champ, anneau de focus). */
  trait: { t1: '1px', t15: '1.5px', t2: '2px' },
  /* A1465 — les STRATES de l'empilement : sept niveaux globaux ; tout z-index global s'écrit `var(--z-…)` ou
     `calc(var(--z-…) + n)` (un décalage DANS sa strate). Les valeurs sont celles qu'avait la feuille (zéro pixel). */
  strate: { collant: '14', chrome: '20', menu: '40', fenetre: '55', feuille: '70', voile: '90', dessus: '100' },
  largeur: { l240: '240px', l250: '250px', l320: '320px', l420: '420px', l480: '480px', l720: '720px' },
  duree: { d120: '120ms', d200: '200ms', d300: '300ms' },
  courbe: { sortie: 'cubic-bezier(.2,.8,.2,1)', rebond: 'cubic-bezier(.3,1.2,.4,1)' },
  opacite: { desactive: '.45' },
  mot: { transparent: 'transparent', aucune: 'none' },
};

/* ═══ 2. LES ÉCHELLES FERMÉES ═══════════════════════════════════════════════════════════════════════════════════════
   Lues par les garde-fous : `check-type` (corps), `check-echelles` (graisse, interligne, interlettrage, corps par token,
   ombres), `check-space` (espacement), `check-radius` (rayons), `check-controls` (hauteur des boutons), `check-motion`
   (durées, courbes), `check-paliers` (media queries), `check-contrat` (ZOOM_W_STEPS, PALETTE), `check-tokens` (rampe).
   Une valeur de plus est une DÉCISION : elle s'écrit ici, avec sa raison, et se cite dans une décision A. */
export const ECHELLES = {
  /* A6, A350, A1426 — six corps, aucun entre deux crans (11 et 12 fusionnés à 12 px, v6.48). Le token de chaque cran est son rôle (--t-cap … --t-val). */
  corps: [24, 21, 17.5, 15, 13.5, 12],
  /* Les corps HORS ÉCHELLE, chacun nommé par son sélecteur (expression régulière) et motivé. */
  /* A1473 (S13) : les grands chiffres de la Conduite ne sont plus des exemptions — ils lisent l'échelle d'affichage (--t-d1 à --t-d6). */
  corpsExemptions: [
    { rx: 'input|textarea|select|\\.auth-field|\\.tg-row|\\.join-sel|coarse', flags: 'i', val: 16, motif: 'plancher de 16 px des champs sur écran tactile (règle 9)' },
    { rx: '\\.wl-t', val: 28, motif: 'titre de la bienvenue, comme dans l’app iOS (A1569)' },
    { rx: '\\.pg-ttl', val: 34, motif: 'grand titre de page, téléphone (A505)' },
    { rx: '\\.pg-ttl', val: 28, motif: 'grand titre de page, large et titre d’aide (A505)' },
    { rx: '\\.hv-title', val: 28, motif: 'titre d’un lieu au bureau, comme celui de l’accueil (A1482)' },
  ],
  /* Le cliquet du plancher (v5.0.0, A5-1) : déclarations à 11 px, ne peut que descendre. */
  plancherMax: 177,
  /* A1292 — graisses (Manrope n'existe que de 500 à 800). */
  graisses: [500, 600, 700, 800],
  interlignes: ['1', '1.1', '1.2', '1.3', '1.45', '1.55'],
  interlignesExemptions: ['.md-syn>.hint'],
  interlettrages: ['0', '.07em', '-.01em', '-.02em'],
  /* Un code à recopier se lit chiffre à chiffre ; capsule et pastille d'importance mesurées dans leur boîte (A970, A1201). */
  interlettragesExemptions: ['.auth-code', '.sh-code', '.join-code', '#cbTimers .seg-l', '.sst-mv .sst-rg'],
  /* v5.0.0 — espacement fermé (padding, margin, gap). */
  espacements: [0, 1, 2, 4, 6, 8, 10, 12, 14, 16, 18, 20, 24, 28, 32, 40, 48, 56, 64, 72, 96],
  /* Refonte v5.6 — quatre crans (8 · 10 · 12 · 14), le filet de 3 px (carrelage, barres) et la pilule (puces, jetons). */
  rayons: [3, 8, 10, 12, 14, 999],
  /* A375, A1088 — hauteurs d'un bouton (.btn) : S 32 · M 40 · L 44 · XL 56. Les rangées (48, 52) ne sont pas des contrôles. */
  controles: [32, 40, 44, 56],
  rangees: [48, 52],
  /* A1087, A1343 — trois durées, deux courbes : les rôles qui les portent. */
  durees: ['--dur-1', '--dur-2', '--dur-3'],
  courbes: ['--ease-out', '--ease-pop'],
  /* Les animations qui suivent une HORLOGE ou qui SIGNALENT : leur durée est leur sens (A1343). */
  animationsLibres: ['alarmPulse', 'sd-ring', 'spin', 'accSpin', 'accPulse', 'bootLate', 'cdBeat', 'tLife', 'holdfill',
    'sldot', 'pulse', 'toastPulse', 'fl', 'sf', 'foldSpot', 'revFl', 'moOpen', 'wtOk', 'ovBump', 'grabWake'],
  /* A1338 — l'élévation : les seuls tokens d'ombre portée, une encre (PRIMITIVES.ombre.encre). */
  ombres: ['--shadow-work', '--shadow-float', '--shadow-menu', '--shadow-dlg', '--shadow-up', '--shadow-cur'],
  ombresExemptions: ['.alert-toast', 'alertPulse', '0%,100%', '50%'],
  /* Littéraux de couleur admis HORS token (check-colors) : noir et blanc purs, et l'alarme ambrée. */
  rgbLibres: ['0,0,0', '255,255,255', '50,35,0', '242,176,28'],
  /* Paliers des media queries (check-paliers) — et les paliers de largeur de MISE EN PAGE (classes html.zw…, A1108). */
  paliersMedia: [360, 400, 430, 480, 560, 640, 780, 1000, 1200, 1440],
  paliersZoom: [1200, 1100, 900, 700, 640, 560, 480, 430, 400, 360, 300],
};

/* ═══ 3. RÔLES — les tokens CSS ═════════════════════════════════════════════════════════════════════════════════════
   `clair` : la valeur de `:root` ; `sombre` : celle de `html[data-theme="dark"]` (absent = non redéclaré la nuit :
   le rôle est FIXE des deux thèmes ; `clair: null` = rôle de nuit seulement). Une valeur est le NOM d'une primitive
   (« famille.nom ») ou un DÉRIVÉ `{ expr, motif }` — une expression CSS qui ne lit que des rôles (var(--…)) ou le
   système (env()). `dit` est ce que le rôle veut dire, repris par la doc. */
const D = (expr, motif) => ({ expr, motif });
export const ROLES = {
  /* ─── Matières ─── */
  '--amb': { famille: 'matière', dit: 'AMBIANCE — le fond, ce qui attend', clair: 'gris.j1', sombre: 'gris.n0' },
  '--amb-2': { famille: 'matière', dit: 'ambiance creusée — pistes, champs, fonds neutres', clair: 'gris.j2', sombre: 'gris.n1' },
  '--work': { famille: 'matière', dit: 'TRAVAIL — carte, feuille, éditeur ; seule matière qui projette', clair: 'gris.j0', sombre: 'gris.n2' },
  '--work-line': { famille: 'filet', dit: 'le bord d’une carte, opaque (A1334)', clair: 'gris.j3', sombre: 'gris.n4' },
  '--glass': { famille: 'matière', dit: 'verre des barres d’onglets qui flottent hors session (A1337)', clair: D('color-mix(in srgb,var(--work) 80%,transparent)', 'un verre : la matière de travail à 80 %, qui suit son thème') },
  '--sys': { famille: 'matière', dit: 'SYSTÈME — capsule et quai, sombres dans les deux thèmes', clair: 'gris.j7', sombre: 'gris.n5' },
  '--sys-hi': { famille: 'matière', dit: 'creux, survol sur la matière système', clair: 'gris.n3', sombre: 'grisHors.sys-creux-n' },
  '--sys-2': { famille: 'matière', dit: 'fond discret sur la matière système', clair: 'alpha.blanc-07', sombre: 'alpha.blanc-12' },
  '--sys-line': { famille: 'filet', dit: 'séparateur sur la matière système (ne se vise pas)', clair: 'alpha.blanc-18', sombre: 'alpha.blanc-16' },
  '--sys-ink': { famille: 'encre', dit: 'texte sur la matière système', clair: 'gris.n8' },
  '--sys-ink-2': { famille: 'encre', dit: 'texte secondaire sur la matière système', clair: 'gris.n7' },
  '--sys-edge': { famille: 'filet', dit: 'périmètre de la matière système : invisible le jour, la nuit borde', clair: 'mot.transparent', sombre: 'grisHors.sys-bord-n' },
  '--sys-key': { famille: 'matière', dit: 'creux d’une touche du quai', clair: 'alpha.blanc-10', sombre: 'alpha.blanc-14' },
  '--sys-key-hi': { famille: 'matière', dit: 'creux d’une touche du quai, survolée', clair: 'alpha.blanc-18', sombre: 'alpha.blanc-22' },
  '--dock-ring': { famille: 'filet', dit: 'anneau d’arrivée du quai (A331) — un signal, pas un registre', clair: 'alpha.anneau-quai-j', sombre: 'alpha.anneau-quai-n' },
  /* ─── Filets ─── */
  '--line': { famille: 'filet', dit: 'filet doux, séparateur interne', clair: 'gris.j3', sombre: 'gris.n3' },
  '--line-strong': { famille: 'filet', dit: 'filet qui DESSINE (≥ 3:1 en clair)', clair: 'gris.j4', sombre: 'gris.n3' },
  '--ctl-line': { famille: 'filet', dit: 'bord d’un CONTRÔLE, qui se VISE (3:1, WCAG 1.4.11, C2)', clair: 'gris.j5', sombre: 'gris.n6' },
  '--ctl-sys': { famille: 'filet', dit: 'bord d’un contrôle posé sur la matière système (3:1)', clair: 'gris.n6', sombre: 'grisHors.sys-bord-n' },
  /* ─── Encres ─── */
  '--ink': { famille: 'encre', dit: 'texte', clair: 'gris.j8', sombre: 'gris.n8' },
  '--ink-2': { famille: 'encre', dit: 'texte secondaire (le seul)', clair: 'gris.j6', sombre: 'gris.n7' },
  '--ink-3': { famille: 'encre', dit: 'DÉCORATIF seul — chevrons, puces ; jamais du texte', clair: 'gris.j5', sombre: 'gris.n6' },
  /* ─── Registres (règle 8) ─── */
  '--ok-rgb': { famille: 'registre', registre: 'ok', dit: 'triplet du vert, pour les transparences', clair: 'vert.rgb-j', sombre: 'vert.rgb-n' },
  '--ok': { famille: 'registre', registre: 'ok', dit: 'FAIT, système nominal', clair: D('rgb(var(--ok-rgb))', 'le vert se lit aussi en transparence : un triplet, une couleur'), sombre: D('rgb(var(--ok-rgb))', 'idem') },
  '--ok-soft': { famille: 'registre', registre: 'ok', dit: 'fond vert', clair: 'vert.pale-j', sombre: 'vert.pale-n' },
  '--ok-sys': { famille: 'registre', registre: 'ok', dit: 'vert sur la matière système (fixe)', clair: 'vert.sys' },
  '--done-line': { famille: 'registre', registre: 'ok', dit: 'bord d’une étape cochée', clair: 'vert.filet-j', sombre: 'vert.filet-n' },
  '--warn': { famille: 'registre', registre: 'warn', dit: 'SE TROMPER — dose, seuil, échéance (texte)', clair: 'ambre.j', sombre: 'ambre.n' },
  '--warn-line': { famille: 'registre', registre: 'warn', dit: 'bord ambre', clair: 'ambre.filet', sombre: 'ambre.filet' },
  '--warn-soft': { famille: 'registre', registre: 'warn', dit: 'fond ambre', clair: 'ambre.pale-j', sombre: 'ambre.pale-n' },
  '--warn-ring': { famille: 'registre', registre: 'warn', dit: 'anneau d’une case VIGILANCE (A1316)', clair: 'ambre.anneau', sombre: D('var(--warn)', 'la nuit, l’anneau prend la teinte du mot') },
  '--verify-line': { famille: 'registre', registre: 'warn', dit: 'bord doux ambre', clair: 'ambre.doux-j', sombre: 'ambre.doux-n' },
  '--warn-sys': { famille: 'registre', registre: 'warn', dit: 'ambre sur la matière système (fixe)', clair: 'ambre.n' },
  '--warn-sys-bg': { famille: 'registre', registre: 'warn', dit: 'fond ambre sur la matière système (fixe)', clair: 'ambre.sys-fond' },
  '--alarm-bd': { famille: 'registre', registre: 'warn', dit: 'filet de l’alarme sur la capsule', clair: D('var(--warn-line)', 'le filet suit la matière : le filet ambre le jour'), sombre: D('var(--warn-sys)', 'l’ambre système la nuit (6,8:1)') },
  '--bolt': { famille: 'registre', registre: 'warn', dit: 'éclair de complication (A335)', clair: 'ambre.eclair-j', sombre: 'ambre.n' },
  '--bolt-edge': { famille: 'registre', registre: 'warn', dit: 'contour de l’éclair', clair: 'ambre.eclair-bord-j', sombre: 'ambre.eclair-bord-n' },
  '--crit': { famille: 'registre', registre: 'crit', dit: 'TUE si oublié, alarme active (texte)', clair: 'rouge.j', sombre: 'rouge.n' },
  '--crit-line': { famille: 'registre', registre: 'crit', dit: 'bord rouge, aplat de confirmation destructive', clair: 'rouge.filet-j', sombre: 'rouge.n' },
  '--crit-soft': { famille: 'registre', registre: 'crit', dit: 'fond rouge', clair: 'rouge.pale-j', sombre: 'rouge.pale-n' },
  '--critical-line': { famille: 'registre', registre: 'crit', dit: 'bord doux rouge', clair: 'rouge.doux-j', sombre: 'rouge.doux-n' },
  '--crit-sys': { famille: 'registre', registre: 'crit', dit: 'rouge sur la matière système (fixe, 4,5:1)', clair: 'rouge.sys' },
  '--act': { famille: 'registre', registre: 'act', dit: 'L’ACTION et le bloc courant', clair: 'bleu.j', sombre: 'bleu.n' },
  '--primary-soft': { famille: 'registre', registre: 'act', dit: 'fond bleu, notice système, sélection', clair: 'bleu.pale-j', sombre: 'bleu.pale-n' },
  '--primary-100': { famille: 'registre', registre: 'act', dit: 'survol sur fond bleu, halo de focus des champs', clair: 'bleu.100-j', sombre: 'bleu.100-n' },
  '--primary-200': { famille: 'registre', registre: 'act', dit: 'bord des notices', clair: 'bleu.200-j', sombre: 'bleu.200-n' },
  '--on-primary': { famille: 'encre', dit: 'texte sur un aplat bleu', clair: D('var(--work)', 'le blanc de la matière de travail'), sombre: 'gris.n0' },
  '--on-sys-fill': { famille: 'encre', dit: 'encre d’un aplat CLAIR posé sur la matière système (fixe)', clair: 'gris.n0' },
  /* ─── Service ─── */
  '--paper': { famille: 'service', dit: 'le PAPIER blanc des deux thèmes (SVG, PDF, impression, QR) — jamais un alias de --work', clair: 'gris.j0' },
  '--lb-cap': { famille: 'service', dit: 'légende de la visionneuse d’images (fond noir constant)', clair: 'service.lightbox-legende' },
  '--lb-ink': { famille: 'service', dit: 'encre de la visionneuse d’images', clair: 'gris.j0' },
  '--qr-ink': { famille: 'service', dit: 'encre d’un QR (fixe)', clair: 'gris.j8' },
  '--pdf-hl': { famille: 'service', dit: 'surlignage d’un mot trouvé dans un PDF', clair: 'service.surligne-pdf' },
  '--pdf-hl-ring': { famille: 'service', dit: 'anneau du surlignage courant', clair: 'service.surligne-pdf-anneau' },
  '--edge-mask': { famille: 'service', dit: 'masque du bord doux (seul son alpha compte, A423)', clair: 'service.noir' },
  '--hover-dk': { famille: 'matière', dit: 'survol du thème sombre (A1340)', clair: null, sombre: 'gris.n3' },
  '--flow-hl-dk': { famille: 'service', dit: 'trait du schéma, choisi pour rendre juste APRÈS la contre-inversion sombre', clair: null, sombre: 'bleu.trait-schema-n' },
  /* ─── Voiles ─── */
  '--scrim-soft': { famille: 'voile', dit: 'voile léger', clair: 'alpha.voile-45', sombre: 'alpha.voile-n-50' },
  '--scrim': { famille: 'voile', dit: 'voile des fenêtres', clair: 'alpha.voile-55', sombre: 'alpha.voile-n-62' },
  '--scrim-full': { famille: 'voile', dit: 'voile plein écran', clair: 'alpha.voile-92', sombre: 'alpha.voile-n-94' },
  '--gd-veil': { famille: 'voile', dit: 'voile du guide : il ÉCLAIRCIT vers l’ambiance (A467)', clair: 'alpha.guide-j', sombre: 'alpha.guide-n' },
  /* ─── Élévation (A1338) ─── */
  '--shadow-work': { famille: 'ombre', dit: 'niveau 1, posé — une carte', clair: 'ombre.pose', sombre: 'ombre.aucune' },
  '--shadow-float': { famille: 'ombre', dit: 'niveau 2, flottant — quai, capsule, onglets, boutons ronds', clair: 'ombre.flottant', sombre: 'ombre.aucune' },
  '--shadow-menu': { famille: 'ombre', dit: 'niveau 3 — menu, déroulant, toast ; la nuit, pas d’ombre (le filet sépare, A1468)', clair: 'ombre.menu', sombre: 'ombre.aucune' },
  '--shadow-dlg': { famille: 'ombre', dit: 'niveau 4 — fenêtre posée sur le voile ; la nuit, pas d’ombre (le voile sépare, A1468)', clair: 'ombre.fenetre', sombre: 'ombre.aucune' },
  '--shadow-up': { famille: 'ombre', dit: 'niveau 4 — feuille ancrée en bas (ombre montante, C3)', clair: 'ombre.montante', sombre: 'ombre.aucune' },
  '--shadow-cur': { famille: 'ombre', dit: 'hors niveau, nommé — le bloc COURANT de la session', clair: 'ombre.courant', sombre: 'ombre.aucune' },
  '--shadow-bar': { famille: 'ombre', dit: 'ombre d’une barre — aucune', clair: 'mot.aucune' },
  '--shadow-primary-sm': { famille: 'ombre', dit: 'ombre d’un bouton plein — aucune', clair: 'mot.aucune' },
  /* ─── Typographie ─── */
  '--f-ui': { famille: 'typo', dit: 'police de l’interface (Manrope 500-800)', clair: 'familles.ui' },
  '--f-mono': { famille: 'typo', dit: 'police des VALEURS — temps, comptes, codes (IBM Plex Mono 600-700)', clair: 'familles.mono' },
  '--f-title': { famille: 'typo', dit: 'police des titres de marque et du document imprimable (Source Serif 4, 600)', clair: 'familles.titre' },
  '--t-cap': { famille: 'typo', dit: 'corps 12 — étiquettes, mots d’état (fusionné avec la méta, A1426 ; le plancher de 11 px reste la règle 9)', clair: 'corps.c12' },
  '--t-meta': { famille: 'typo', dit: 'corps 12 — méta, notes', clair: 'corps.c12' },
  '--t-body': { famille: 'typo', dit: 'corps 13,5 — information, commandes', clair: 'corps.c135' },
  '--t-item': { famille: 'typo', dit: 'corps 15 — rangées, boutons, texte rédigé', clair: 'corps.c15' },
  '--t-step': { famille: 'typo', dit: 'corps 17,5 — l’étape (le grand corps appartient à l’ACTE)', clair: 'corps.c175' },
  '--t-step-l': { famille: 'typo', dit: 'corps 21 — étape critique, titre de bloc', clair: 'corps.c21' },
  '--t-val': { famille: 'typo', dit: 'corps 24 — les valeurs, titres de lecture', clair: 'corps.c24' },
  '--t-d1': { famille: 'typo', dit: 'affichage 48 — le compte d’un geste dans la Conduite', clair: 'affichage.d48' },
  '--t-d2': { famille: 'typo', dit: 'affichage 60 — le temps du cycle au téléphone', clair: 'affichage.d60' },
  '--t-d3': { famille: 'typo', dit: 'affichage 72 — le compte d’un geste, Conduite plein écran', clair: 'affichage.d72' },
  '--t-d4': { famille: 'typo', dit: 'affichage 96 — le temps du cycle en Cartes sous 900 px', clair: 'affichage.d96' },
  '--t-d5': { famille: 'typo', dit: 'affichage 120 — le temps du cycle, Conduite plein écran', clair: 'affichage.d120' },
  '--t-d6': { famille: 'typo', dit: 'affichage 160 — le temps du cycle en Lecture seule', clair: 'affichage.d160' },
  '--g-cmd': { famille: 'typo', dit: 'glyphe de commande (‹ ⋯ ✕) dans une touche de 44 px (A13)', clair: 'corps.c175' },
  '--w-ui': { famille: 'typo', dit: 'graisse de l’interface', clair: 'graisse.w600' },
  '--w-strong': { famille: 'typo', dit: 'graisse appuyée', clair: 'graisse.w700' },
  '--op-off': { famille: 'état', dit: 'un contrôle désactivé, partout', clair: 'opacite.desactive' },
  /* ─── Forme ─── */
  '--r-1': { famille: 'forme', dit: 'rayon 8 — petits contrôles, rangées de menu', clair: 'rayon.r1' },
  '--r-2': { famille: 'forme', dit: 'rayon 10 — champs, segments', clair: 'rayon.r2' },
  '--r-3': { famille: 'forme', dit: 'rayon 12 — boutons, segmentés', clair: 'rayon.r3' },
  '--r-4': { famille: 'forme', dit: 'rayon 14 — cartes, feuilles, notices', clair: 'rayon.r4' },
  /* ─── Espace (A1355) ─── */
  '--card-pad': { famille: 'espace', dit: 'retrait du texte dans une carte', clair: 'espace.e16' },
  '--gap-lie': { famille: 'espace', dit: 'ce qui est lié : intertitre et son groupe', clair: 'espace.e8' },
  '--gap-groupe': { famille: 'espace', dit: 'deux cartes, deux groupes', clair: 'espace.e16' },
  '--gap-section': { famille: 'espace', dit: 'avant un intertitre de section', clair: 'espace.e24' },
  '--row-h': { famille: 'espace', dit: 'hauteur d’une rangée de lieu ou de réglage (A1293)', clair: 'hauteur.h52' },
  '--row-h-menu': { famille: 'espace', dit: 'hauteur d’une rangée de menu, de sommaire (A1088)', clair: 'hauteur.h48' },
  '--hit': { famille: 'espace', dit: 'cible tactile de crise (A8)', clair: 'hauteur.h44' },
  /* ─── Gabarits (A25, 7b) ─── */
  '--side-w': { famille: 'gabarit', dit: 'colonne gauche de l’accueil (planche large)', clair: 'largeur.l250' },
  '--col-orient': { famille: 'gabarit', dit: 'colonne d’orientation', clair: 'largeur.l240' },
  '--col-state': { famille: 'gabarit', dit: 'colonne d’état (A310)', clair: 'largeur.l320' },
  '--col-gap': { famille: 'gabarit', dit: 'gouttière de la grille', clair: 'espace.e20' },
  '--dlg-confirm': { famille: 'gabarit', dit: 'fenêtre de confirmation', clair: 'largeur.l420' },
  '--dlg-std': { famille: 'gabarit', dit: 'fenêtre de dialogue', clair: 'largeur.l480' },
  '--dlg-atelier': { famille: 'gabarit', dit: 'fenêtre d’atelier', clair: 'largeur.l720' },
  /* ─── Mouvement (A1087) ─── */
  '--ease-out': { famille: 'mouvement', dit: 'courbe de sortie — tout ce qui apparaît, se pose', clair: 'courbe.sortie' },
  '--ease-pop': { famille: 'mouvement', dit: 'courbe qui dépasse un peu — la pastille qui glisse', clair: 'courbe.rebond' },
  '--dur-1': { famille: 'mouvement', dit: '120 ms — pastilles, surlignage, survol', clair: 'duree.d120' },
  '--dur-2': { famille: 'mouvement', dit: '200 ms — menus, capsule, coche, toast', clair: 'duree.d200' },
  '--dur-3': { famille: 'mouvement', dit: '300 ms — feuilles, bascules de vue', clair: 'duree.d300' },
  /* ─── ÉTAGE 3 : LES TOKENS DE COMPOSANT (v6.49, A1465) ───────────────────────────────────────────────────────────
     Un composant ne lit plus les rôles en direct : sa règle maîtresse lit SES tokens (`--btn-*`, `--chip-*`…), qui
     valent aujourd'hui exactement les rôles qu'elle lisait. Ils existent pour être RÉÉCRITS — par un contexte (une
     carte qui éteint l'ombre de ses boutons : `--btn-sh:none`) ou par un thème de plateforme (étage 4, PLATEFORMES
     ci-dessous) — sans toucher une règle. Ce sont donc des alias VOULUS : `check-tokens` les exempte de la règle
     « aucun alias pur » (A416), et eux seuls. */
  '--btn-r': { famille: 'composant', composant: 'bouton', dit: 'rayon d’un bouton', clair: D('var(--r-3)', 'le cran 3 ; une plateforme en fait une capsule sans toucher les cartes') },
  '--btn-bg': { famille: 'composant', composant: 'bouton', dit: 'fond d’un bouton secondaire', clair: D('var(--work)', 'la matière de travail') },
  '--btn-bd': { famille: 'composant', composant: 'bouton', dit: 'bord d’un bouton secondaire', clair: D('var(--work-line)', 'le filet de carte') },
  '--btn-sh': { famille: 'composant', composant: 'bouton', dit: 'ombre d’un bouton secondaire', clair: D('var(--shadow-work)', 'niveau 1, posé') },
  '--btn-fw': { famille: 'composant', composant: 'bouton', dit: 'graisse d’un libellé de bouton', clair: 'graisse.w700' },
  '--btn-h': { famille: 'composant', composant: 'bouton', dit: 'hauteur d’un bouton L (44, cible de crise)', clair: 'hauteur.h44' },
  '--btn-h-s': { famille: 'composant', composant: 'bouton', dit: 'hauteur d’un bouton M (`.btn.sm`, 40)', clair: 'hauteur.h40' },
  '--btn-px': { famille: 'composant', composant: 'bouton', dit: 'retrait latéral du libellé', clair: 'espace.e16' },
  '--ic-stroke': { famille: 'composant', composant: 'icone', dit: 'trait RENDU d’une icône, à toute taille (A1469)', clair: D('1.75px', 'le trait optique de SF Symbols et de Material Symbols à 16-20 px') },
  '--tag-r': { famille: 'composant', composant: 'etiquette', dit: 'rayon d’une étiquette d’état (A1469)', clair: D('var(--r-1)', 'le cran 1 : une étiquette n’est pas une puce') },
  '--tag-fw': { famille: 'composant', composant: 'etiquette', dit: 'graisse d’une étiquette', clair: 'graisse.w700' },
  '--tag-px': { famille: 'composant', composant: 'etiquette', dit: 'marge latérale d’une étiquette', clair: 'espace.e8' },
  '--chip-r': { famille: 'composant', composant: 'puce', dit: 'rayon d’une puce de filtre (la pilule)', clair: 'rayon.pilule' },
  '--chip-bg': { famille: 'composant', composant: 'puce', dit: 'fond d’une puce', clair: D('var(--work)', 'la matière de travail') },
  '--chip-bd': { famille: 'composant', composant: 'puce', dit: 'bord d’une puce', clair: D('var(--ctl-line)', 'une puce se vise : le filet de contrôle, 3:1 (A1350, A1469)') },
  '--chip-h': { famille: 'composant', composant: 'puce', dit: 'hauteur d’une puce (A1293)', clair: 'hauteur.h32' },
  '--chip-fw': { famille: 'composant', composant: 'puce', dit: 'graisse d’une puce', clair: 'graisse.w600' },
  '--seg-r': { famille: 'composant', composant: 'segmente', dit: 'rayon de la piste d’un segmenté', clair: D('var(--r-3)', 'le cran 3') },
  '--seg-pill-bg': { famille: 'composant', composant: 'segmente', dit: 'fond de la pastille choisie (A1470, M10)', clair: D('var(--work)', 'la matière de travail'), sombre: D('var(--sys-hi)', 'la nuit, la carte et la pastille avaient la même couleur (1,13:1) ; le gris levé du système') },
  '--seg-pill-r': { famille: 'composant', composant: 'segmente', dit: 'rayon de sa pastille (concentrique : piste − 4, A1346)', clair: D('var(--r-1)', 'le cran 1') },
  '--menu-row-r': { famille: 'composant', composant: 'rangee-menu', dit: 'rayon du survol d’une rangée de menu', clair: 'rayon.r1' },
  '--row-ic': { famille: 'composant', composant: 'rangee-liste', dit: 'taille de l’icône en tête d’une rangée (A1482)', clair: D('18px', 'la taille médiane mesurée (14, 16, 18, 20 avant A1482)') },
  '--row-ic-w': { famille: 'composant', composant: 'rangee-liste', dit: 'case de l’icône : le texte de toutes les rangées part du même bord (A1482)', clair: D('24px', 'la case de la rangée de menu') },
  '--row-chev': { famille: 'composant', composant: 'rangee-liste', dit: 'taille du chevron d’une rangée (A1482)', clair: D('14px', 'celle de l’accueil et des Bibliothèques') },
  '--row-chev-c': { famille: 'composant', composant: 'rangee-liste', dit: 'encre du chevron : décorative (A1482)', clair: D('var(--ink-3)', '--ink-3 : chevrons et puces, jamais du texte') },
  '--hdr-r': { famille: 'composant', composant: 'bouton', dit: 'rayon d’un bouton de la rangée d’en-tête : rond, ou en pilule quand il porte un mot (A1624)', clair: 'rayon.pilule' },
  '--card-r': { famille: 'composant', composant: 'carte', dit: 'rayon d’une carte', clair: D('var(--r-4)', 'le cran 4') },
  '--card-bg': { famille: 'composant', composant: 'carte', dit: 'matière d’une carte', clair: D('var(--work)', 'la matière de travail') },
  '--card-bd': { famille: 'composant', composant: 'carte', dit: 'bord d’une carte : aucun (A1625) ; le filet --work-line pendant une session', clair: 'mot.transparent' },
  '--card-sh': { famille: 'composant', composant: 'carte', dit: 'ombre d’une carte', clair: D('var(--shadow-work)', 'niveau 1, posé') },
  '--sheet-r': { famille: 'composant', composant: 'feuille', dit: 'rayon d’une fenêtre posée sur le voile', clair: 'rayon.r4' },
  '--sheet-bg': { famille: 'composant', composant: 'feuille', dit: 'matière d’une fenêtre', clair: D('var(--work)', 'la matière de travail') },
  '--sheet-sh': { famille: 'composant', composant: 'feuille', dit: 'ombre d’une fenêtre', clair: D('var(--shadow-dlg)', 'niveau 4') },
  '--sheet-pad': { famille: 'composant', composant: 'feuille', dit: 'retrait du contenu d’une fenêtre', clair: 'espace.e20' },
  '--notice-r': { famille: 'composant', composant: 'notice', dit: 'rayon d’une notice', clair: D('var(--r-4)', 'le cran 4') },
  '--field-r': { famille: 'composant', composant: 'champ', dit: 'rayon d’un champ', clair: D('var(--r-3)', 'le cran 3') },
  '--field-bg': { famille: 'composant', composant: 'champ', dit: 'fond d’un champ', clair: D('var(--amb-2)', 'l’ambiance creusée') },
  '--field-bd': { famille: 'composant', composant: 'champ', dit: 'bord d’un champ (il se vise, 3:1)', clair: D('var(--ctl-line)', 'le bord d’un contrôle') },
  '--field-bd-w': { famille: 'composant', composant: 'champ', dit: 'épaisseur du bord d’un champ', clair: 'trait.t15' },
  '--focus-w': { famille: 'composant', composant: 'anneau', dit: 'épaisseur de l’anneau de focus (A1332)', clair: 'trait.t2' },
  '--focus-off': { famille: 'composant', composant: 'anneau', dit: 'écart de l’anneau de focus à son objet', clair: 'trait.t2' },
  '--focus-c': { famille: 'composant', composant: 'anneau', dit: 'encre de l’anneau de focus', clair: D('var(--act)', 'le bleu de l’action') },
  /* ─── Empilement (A1465) — sept strates globales, lues par `var(--z-…)` ou `calc(var(--z-…) + n)` ─── */
  '--z-collant': { famille: 'empilement', dit: 'rangées et barres collantes dans la page (14 à 19)', clair: 'strate.collant' },
  '--z-chrome': { famille: 'empilement', dit: 'en-tête, onglets, barres de sélection (20 à 30)', clair: 'strate.chrome' },
  '--z-menu': { famille: 'empilement', dit: 'déroulants posés dans la page (40 à 45)', clair: 'strate.menu' },
  '--z-fenetre': { famille: 'empilement', dit: 'fenêtres `.ai-modal` et ce qui vit avec elles (55 à 69)', clair: 'strate.fenetre' },
  '--z-feuille': { famille: 'empilement', dit: 'feuilles de menu du téléphone (70)', clair: 'strate.feuille' },
  '--z-voile': { famille: 'empilement', dit: 'surfaces plein écran, fenêtres hautes, alertes (90 à 99)', clair: 'strate.voile' },
  '--z-dessus': { famille: 'empilement', dit: 'visionneuse, toast, lien d’évitement (100 et plus)', clair: 'strate.dessus' },
  /* ─── Système (zones sûres) — des DÉRIVÉS : la valeur vient du matériel, pas de nous. ─── */
  '--sab': { famille: 'système', dit: 'marge basse du matériel, exposée au JS', clair: D('env(safe-area-inset-bottom,0px)', 'zone sûre du système') },
  '--tb-bot': { famille: 'système', dit: 'bas des barres flottantes du téléphone (A543)', clair: D('max(12px, calc(var(--sab) - 10px))', 'descend dans la zone de la barre d’accueil, 12 px sans zone') },
  '--sal': { famille: 'système', dit: 'zone sûre gauche (A511)', clair: D('env(safe-area-inset-left,0px)', 'zone sûre du système') },
  '--sar': { famille: 'système', dit: 'zone sûre droite (A511)', clair: D('env(safe-area-inset-right,0px)', 'zone sûre du système') },
  '--ios27-top': { famille: 'système', dit: 'contournement iOS 27, réversible en une ligne (A373)', clair: D('min(env(safe-area-inset-top,0px),16px)', 'bande délavée d’iOS 27') },
  '--sat': { famille: 'système', dit: 'haut sûr : inset + contournement (A373)', clair: D('calc(env(safe-area-inset-top,0px) + var(--ios27-top))', 'zone sûre du système') },
};

/* ═══ 4. COMPOSANTS — ne lisent que des rôles ═══════════════════════════════════════════════════════════════════════
   `maitre` : le sélecteur EXACT de la règle maîtresse (celle qui dessine la matière) ; `null` quand aucune n'existe
   encore — la matière est alors recopiée, et le cliquet `design/cliquets.json` en compte les copies (A1452).
   `matiere` : les déclarations qui DESSINENT l'objet (fond, bord, rayon, ombre), écrites en rôles.
   `classes` : les classes du composant ; `etats` : les états exigés d'un composant interactif (A1453) ; `hauteurs` :
   l'échelle à laquelle ses hauteurs appartiennent ; `regle` : ce que la doc en dit. */
export const COMPOSANTS = {
  bouton: {
    maitre: '.btn', classes: ['btn'], interactif: true, etats: ['survol', 'appui', 'focus'], hauteurs: 'controles',
    matiere: { background: 'var(--btn-bg)', border: '1px solid var(--btn-bd)', 'border-radius': 'var(--btn-r)', 'box-shadow': 'var(--btn-sh)' },
    regle: 'UN SEUL bouton plein (--act) par écran ; S 32 · M 40 · L 44 · XL 56 ; contour = secondaire ; .danger = liseré rouge, aplat rouge seulement dans la confirmation finale.',
  },
  puce: {
    maitre: '.catchip,.scopebtn,.ctg-f,.mdb-chip,.ed-secs [data-edsecs]', classes: ['catchip', 'scopebtn'], interactif: true, etats: ['survol', 'appui', 'focus'],
    matiere: { background: 'var(--chip-bg)', border: '1px solid var(--chip-bd)', 'border-radius': 'var(--chip-r)' },
    regle: 'Puce de filtre : 32 px, 13,5/600, pilule (A1293). La sélection est le bleu système, jamais la couleur d’une catégorie.',
  },
  segmente: {
    maitre: '.seg-pill', classes: ['seg-btn'], interactif: true, etats: ['survol', 'appui', 'focus'],
    matiere: { background: 'var(--work)', border: '1px solid var(--work-line)', 'border-radius': 'var(--seg-pill-r)', 'box-shadow': 'var(--shadow-work)' },
    regle: 'Deux tailles : M (40) pour changer de vue, L (44) pour un réglage et en crise (A1293). La pastille glisse (--ease-pop), la graisse ne change pas.',
  },
  'rangee-menu': {
    maitre: '.mm-row', classes: ['mm-row'], interactif: true, etats: ['survol', 'appui', 'focus'], hauteurs: 'rangees',
    matiere: { background: 'none', border: '0', 'border-radius': 'var(--menu-row-r)' },
    regle: 'Rangée de menu : 48 px au moins (son contenu peut l’agrandir), 15/600 ; la conséquence d’un geste est une notice bleue, une définition une note grise (A804).',
  },
  'rangee-liste': {
    // A1482 : la rangée d'une liste groupée — accueil, Bibliothèques, Suivi, Moi. Ses états vivent dans chaque famille (`.hc-row:hover`…), mesurés par audit-survol.
    maitre: ':is(.hc-row,.ctg-row,.vi-nav)', classes: ['hc-row', 'ctg-row', 'vi-nav'], interactif: false, hauteurs: 'rangees',
    matiere: {},
    regle: 'Rangée de liste : 52 px au moins, libellé au style « rangee » (15/600), sous-titre au style « meta » (12/500), compte nu à droite ; icône --row-ic dans sa case --row-ic-w (le texte part du même bord partout), chevron --row-chev à l’encre --ink-3, retrait --card-pad des deux côtés ; dans une carte, filets du texte au retrait (A1347).',
  },
  carte: {
    // A1470 : la règle maîtresse NOMME ses porteurs (une carte neuve s'ajoute à la liste, elle ne recopie pas la matière)
    maitre: '.eso-grp,.att-more,.coll-head,.sel-bar,.dir-book .dir-grid,.ctg-book,.hdr-hist,body.view-home #hdrNew,.conf-block.fold-card,.pre-flow,.ref-tocwrap>.ref-toc,.ref-main .md-body,.ed-ident,.esl-grp,.opt,body.view-read .read-side .rt-gl,.sess-join,.sess-row,.sess-grp,.last-sess,.blk,.ed-forget,.ed-card,.le-grp,.ov-block,.pre-rows,.acct-card,.su-card,.vi-card,.emp-p,.set-row,.set-grp,.adm-kpi,.stg-card,.ai-modal.page .cm-list,.rv-gs,.imp-grp,.imp-dcard,.etab-lh,.etab-l,body.view-pedit .md-ed.etab .md-ppane,.mi-acts,:is(.rt-dock.cd,.cdv) :is(.tmcard,.gst)', classes: [], interactif: false,
    matiere: { background: 'var(--card-bg)', border: '1px solid var(--card-bd)', 'border-radius': 'var(--card-r)', 'box-shadow': 'var(--card-sh)' },
    regle: 'La matière de TRAVAIL : blanc, sans contour (A1625 ; le filet reste pendant une session et en contraste renforcé), rayon 14, ombre posée (niveau 1) ; la nuit, pas d’ombre. Le texte à --card-pad du bord.',
  },
  feuille: {
    maitre: '.ai-card', classes: ['ai-card'], interactif: false,
    matiere: { background: 'var(--sheet-bg)', 'border-radius': 'var(--sheet-r)', 'box-shadow': 'var(--sheet-sh)' },
    regle: 'Fenêtre posée sur le voile : niveau 4. Gabarits --dlg-confirm (420), --dlg-std (480), --dlg-atelier (720) ; au téléphone, feuille du bas.',
  },
  fermer: {
    maitre: '.ai-card .ai-x,.popmenu.sheet .pm-x', classes: ['ai-x', 'pm-x'], interactif: false,   // ses états sont ceux de la fenêtre (`.ai-card .ai-x:hover`), mesurés par audit-survol
    matiere: { background: 'var(--amb-2)' },
    regle: 'Toute feuille du bas a sa croix, fenêtre ou menu (A1483). La croix d’une fenêtre (A1468) : un rond de 40 px (cible 44 par halo), --amb-2 sur la carte blanche, --work sur une page ; à gauche, le titre au centre (A1623). Une feuille de réglages la remplace par « Terminé », à droite, action en texte à l’accent.',
  },
  notice: {
    maitre: '.notice', classes: ['notice'], interactif: false,
    matiere: { background: 'var(--primary-soft)', border: '1px solid var(--primary-200)', 'border-radius': 'var(--notice-r)' },
    regle: 'Information bleue (la conséquence d’un geste) ; ambre ou rouge seulement pour leur registre.',
  },
  champ: {
    maitre: '.field input[type=text],.field textarea,.field select', classes: ['field'], interactif: false,
    matiere: { border: 'var(--field-bd-w) solid var(--field-bd)', 'border-radius': 'var(--field-r)', background: 'var(--field-bg)' },
    regle: 'Bord --ctl-line (3:1, il se vise) ; focus = anneau 2 px --act ; 16 px au toucher (règle 9).',
  },
};

/* ═══ 5. ÉTAGE 4 — LES THÈMES DE PLATEFORME (A1465, amendé A1467) ═══════════════════════════════════════════════
   Un thème de plateforme serait UN bloc `html[data-platform="…"]{…}` d'index.html qui ne réécrit QUE des tokens de
   composant (étage 3) : la façon de suivre un prochain langage d'Apple ou de Google en un bloc relu, au lieu de
   règle par règle. AUCUN n'est défini : les prototypes `apple-2026` et `material-3` de la v6.49 ont été retirés par
   l'auteur (A1467), qui ne veut que la structure. Le mécanisme reste : `check-contrat` (point 9) refuse tout bloc
   `data-platform` absent d'ici, et exige d'un thème ajouté qu'il ne touche que l'étage 3, n'écrive aucune couleur
   et tienne bouton ≥ 44 px, puce ≥ 32 px, bord de champ lu dans un rôle. En ajouter un est une décision de l'auteur. */
export const PLATEFORMES = {};

/* ═══ 6. LES STYLES DE TEXTE NOMMÉS (v6.49, A1465 — N4 de l'audit) ═══════════════════════════════════════════════════
   Le contrat avait des ÉCHELLES (corps, graisse, interligne) mais pas de STYLES : chaque règle recomposait sa
   combinaison, et l'audit en a compté 36 au téléphone, 44 au bureau. Quatorze styles composites, chacun avec son usage.
   Une règle de texte nouvelle prend l'un d'eux ; le relevé `design/banc.mjs` les compte. */
export const TEXTES = {
  'titre-lieu': { corps: '--t-val', graisse: 800, interligne: '1.2', famille: '--f-ui', usage: 'grand titre d’un lieu (34 au téléphone, 28 au bureau : exemptions nommées)' },
  'titre-lecture': { corps: '--t-val', graisse: 800, interligne: '1.2', famille: '--f-ui', usage: 'titre d’une aide ou d’un protocole lu' },
  'titre-fenetre': { corps: '--t-step', graisse: 800, interligne: '1.3', famille: '--f-ui', usage: 'titre d’une fenêtre, d’une feuille' },
  'titre-bloc': { corps: '--t-step-l', graisse: 800, interligne: '1.2', famille: '--f-ui', usage: 'titre d’un bloc d’aide' },
  'etape': { corps: '--t-step', graisse: 600, interligne: '1.3', famille: '--f-ui', usage: 'une étape à faire (le grand corps appartient à l’acte)' },
  'etape-critique': { corps: '--t-step-l', graisse: 700, interligne: '1.3', famille: '--f-ui', usage: 'une étape CRITIQUE' },
  'rangee': { corps: '--t-item', graisse: 600, interligne: '1.3', famille: '--f-ui', usage: 'libellé d’une rangée, d’une carte de liste' },
  'texte': { corps: '--t-item', graisse: 500, interligne: '1.55', famille: '--f-ui', usage: 'texte rédigé (protocole, note)' },
  'commande': { corps: '--t-item', graisse: 700, interligne: '1.2', famille: '--f-ui', usage: 'libellé d’un bouton' },
  'info': { corps: '--t-body', graisse: 500, interligne: '1.45', famille: '--f-ui', usage: 'phrase d’information, sous-titre d’une rangée de MENU (`.mm-sub`)' },
  'intertitre': { corps: '--t-body', graisse: 600, interligne: '1.3', famille: '--f-ui', usage: 'intertitre d’un groupe (A1294)' },
  'meta': { corps: '--t-meta', graisse: 500, interligne: '1.45', famille: '--f-ui', usage: 'méta, note sous un groupe, sous-titre d’une rangée de LISTE (`.ctg-s`, `.su-s` — A1482)' },
  'mot-etat': { corps: '--t-cap', graisse: 700, interligne: '1.2', famille: '--f-ui', usage: 'mot d’état d’une étiquette (CRITIQUE, Brouillon…)' },
  'valeur': { corps: '--t-val', graisse: 600, interligne: '1', famille: '--f-mono', usage: 'temps, compte, dose — les valeurs' },
};
