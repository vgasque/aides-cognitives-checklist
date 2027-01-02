# Langage de design — Aides cognitives

> **FICHIER GÉNÉRÉ** depuis `design/contrat.mjs` par `npm run design:build` — ne pas l’éditer : `npm run check` échoue
> s’il diffère du contrat. Empreinte du contrat : `353d116b44a8a54a`.

Le contrat est la SEULE source du langage visuel. Trois étages, un sens de lecture : **primitives** (valeurs brutes) →
**rôles** (les tokens CSS, qui ne lisent qu’une primitive) → **composants** (qui ne lisent que des rôles).

## Règles qui ne se refondent pas

- **crit** — ROUGE — ce qui TUE si on l’oublie, et l’alarme active. Rien de permanent n’est rouge.
- **warn** — AMBRE — là où l’on risque de SE TROMPER (dose, dilution, seuil), et l’échéance.
- **ok** — VERT — fait, ou système nominal (le « ● SESSION » de l’ECAM).
- **act** — BLEU — l’action et le bloc courant.
- **neutre** — Ce qui tourne normalement et ne demande rien n’a PAS de couleur. Une couleur n’est JAMAIS seule : toujours un glyphe et un mot.
- **Plancher typographique** : 11 px, partout.
- **Cibles tactiles** : ≥ 44 px en mode crise, ≥ 32 px ailleurs ; champs ≥ 16 px au toucher.
- **Zoom et largeurs** : Toute hauteur relative à la fenêtre s’écrit calc(100dvh / var(--zf,1)) ; les paliers de largeur passent par html.zw… (ZOOM_W_STEPS), jamais par une media query.
- **Matières** : Trois matières : SYSTÈME (sombre, capsule et quai), TRAVAIL (blanc, la seule qui projette une ombre), AMBIANCE (gris, le fond). La nuit ne projette pas : elle borde.

## Rôles (tokens CSS)

| Token | Famille | Ce qu’il veut dire | Clair | Sombre |
|---|---|---|---|---|
| `--amb` | matière | AMBIANCE — le fond, ce qui attend | `#f4f5f7` (`gris.j1`) | `#0d0f13` (`gris.n0`) |
| `--amb-2` | matière | ambiance creusée — pistes, champs, fonds neutres | `#eceef1` (`gris.j2`) | `#14181e` (`gris.n1`) |
| `--work` | matière | TRAVAIL — carte, feuille, éditeur ; seule matière qui projette | `#ffffff` (`gris.j0`) | `#1e232b` (`gris.n2`) |
| `--work-line` | filet | le bord d’une carte, opaque (A1334) | `#dfe3e8` (`gris.j3`) | `#39414c` (`gris.n4`) |
| `--glass` | matière | verre des barres d’onglets qui flottent hors session (A1337) | `color-mix(in srgb,var(--work) 80%,transparent)` | idem (fixe) |
| `--sys` | matière | SYSTÈME — capsule et quai, sombres dans les deux thèmes | `#1d232b` (`gris.j7`) | `#333b47` (`gris.n5`) |
| `--sys-hi` | matière | creux, survol sur la matière système | `#2c313a` (`gris.n3`) | `#3d4653` (`grisHors.sys-creux-n`) |
| `--sys-2` | matière | fond discret sur la matière système | `rgba(255,255,255,.07)` (`alpha.blanc-07`) | `rgba(255,255,255,.12)` (`alpha.blanc-12`) |
| `--sys-line` | filet | séparateur sur la matière système (ne se vise pas) | `rgba(255,255,255,.18)` (`alpha.blanc-18`) | `rgba(255,255,255,.16)` (`alpha.blanc-16`) |
| `--sys-ink` | encre | texte sur la matière système | `#e6eaf0` (`gris.n8`) | idem (fixe) |
| `--sys-ink-2` | encre | texte secondaire sur la matière système | `#9aa5b3` (`gris.n7`) | idem (fixe) |
| `--sys-edge` | filet | périmètre de la matière système : invisible le jour, la nuit borde | `transparent` (`mot.transparent`) | `#7c879a` (`grisHors.sys-bord-n`) |
| `--sys-key` | matière | creux d’une touche du quai | `rgba(255,255,255,.1)` (`alpha.blanc-10`) | `rgba(255,255,255,.14)` (`alpha.blanc-14`) |
| `--sys-key-hi` | matière | creux d’une touche du quai, survolée | `rgba(255,255,255,.18)` (`alpha.blanc-18`) | `rgba(255,255,255,.22)` (`alpha.blanc-22`) |
| `--dock-ring` | filet | anneau d’arrivée du quai (A331) — un signal, pas un registre | `rgba(29,35,43,.85)` (`alpha.anneau-quai-j`) | `rgba(230,234,240,.8)` (`alpha.anneau-quai-n`) |
| `--line` | filet | filet doux, séparateur interne | `#dfe3e8` (`gris.j3`) | `#2c313a` (`gris.n3`) |
| `--line-strong` | filet | filet qui DESSINE (≥ 3:1 en clair) | `#c3ccd6` (`gris.j4`) | `#2c313a` (`gris.n3`) |
| `--ctl-line` | filet | bord d’un CONTRÔLE, qui se VISE (3:1, WCAG 1.4.11, C2) | `#828c98` (`gris.j5`) | `#6b7480` (`gris.n6`) |
| `--ctl-sys` | filet | bord d’un contrôle posé sur la matière système (3:1) | `#6b7480` (`gris.n6`) | `#7c879a` (`grisHors.sys-bord-n`) |
| `--ink` | encre | texte | `#14181d` (`gris.j8`) | `#e6eaf0` (`gris.n8`) |
| `--ink-2` | encre | texte secondaire (le seul) | `#5b6472` (`gris.j6`) | `#9aa5b3` (`gris.n7`) |
| `--ink-3` | encre | DÉCORATIF seul — chevrons, puces ; jamais du texte | `#828c98` (`gris.j5`) | `#6b7480` (`gris.n6`) |
| `--ok-rgb` | registre · ok | triplet du vert, pour les transparences | `29,122,56` (`vert.rgb-j`) | `111,213,150` (`vert.rgb-n`) |
| `--ok` | registre · ok | FAIT, système nominal | `rgb(var(--ok-rgb))` | `rgb(var(--ok-rgb))` |
| `--ok-soft` | registre · ok | fond vert | `#e8f2ea` (`vert.pale-j`) | `#12241a` (`vert.pale-n`) |
| `--ok-sys` | registre · ok | vert sur la matière système (fixe) | `#6fd596` (`vert.sys`) | idem (fixe) |
| `--done-line` | registre · ok | bord d’une étape cochée | `#bfd8c6` (`vert.filet-j`) | `#1e3a28` (`vert.filet-n`) |
| `--warn` | registre · warn | SE TROMPER — dose, seuil, échéance (texte) | `#7a5900` (`ambre.j`) | `#fbbf24` (`ambre.n`) |
| `--warn-line` | registre · warn | bord ambre | `#b45309` (`ambre.filet`) | `#b45309` (`ambre.filet`) |
| `--warn-soft` | registre · warn | fond ambre | `#fbf3dc` (`ambre.pale-j`) | `#2b2005` (`ambre.pale-n`) |
| `--warn-ring` | registre · warn | anneau d’une case VIGILANCE (A1316) | `#96690a` (`ambre.anneau`) | `var(--warn)` |
| `--verify-line` | registre · warn | bord doux ambre | `#eddfb6` (`ambre.doux-j`) | `#3a2f12` (`ambre.doux-n`) |
| `--warn-sys` | registre · warn | ambre sur la matière système (fixe) | `#fbbf24` (`ambre.n`) | idem (fixe) |
| `--warn-sys-bg` | registre · warn | fond ambre sur la matière système (fixe) | `#3c2b06` (`ambre.sys-fond`) | idem (fixe) |
| `--alarm-bd` | registre · warn | filet de l’alarme sur la capsule | `var(--warn-line)` | `var(--warn-sys)` |
| `--bolt` | registre · warn | éclair de complication (A335) | `#f5b800` (`ambre.eclair-j`) | `#fbbf24` (`ambre.n`) |
| `--bolt-edge` | registre · warn | contour de l’éclair | `#8a5200` (`ambre.eclair-bord-j`) | `#f59e0b` (`ambre.eclair-bord-n`) |
| `--crit` | registre · crit | TUE si oublié, alarme active (texte) | `#a32e1f` (`rouge.j`) | `#ff7a70` (`rouge.n`) |
| `--crit-line` | registre · crit | bord rouge, aplat de confirmation destructive | `#c43d34` (`rouge.filet-j`) | `#ff7a70` (`rouge.n`) |
| `--crit-soft` | registre · crit | fond rouge | `#fbf0ee` (`rouge.pale-j`) | `#211114` (`rouge.pale-n`) |
| `--critical-line` | registre · crit | bord doux rouge | `#ecc4bc` (`rouge.doux-j`) | `#3a1f1c` (`rouge.doux-n`) |
| `--crit-sys` | registre · crit | rouge sur la matière système (fixe, 4,5:1) | `#ff9d94` (`rouge.sys`) | idem (fixe) |
| `--act` | registre · act | L’ACTION et le bloc courant | `#17477f` (`bleu.j`) | `#8fb8e8` (`bleu.n`) |
| `--primary-soft` | registre · act | fond bleu, notice système, sélection | `#e3ecf7` (`bleu.pale-j`) | `#1b3a63` (`bleu.pale-n`) |
| `--primary-100` | registre · act | survol sur fond bleu, halo de focus des champs | `#cddbf0` (`bleu.100-j`) | `#24497a` (`bleu.100-n`) |
| `--primary-200` | registre · act | bord des notices | `#b9cde6` (`bleu.200-j`) | `#355f92` (`bleu.200-n`) |
| `--on-primary` | encre | texte sur un aplat bleu | `var(--work)` | `#0d0f13` (`gris.n0`) |
| `--on-sys-fill` | encre | encre d’un aplat CLAIR posé sur la matière système (fixe) | `#0d0f13` (`gris.n0`) | idem (fixe) |
| `--paper` | service | le PAPIER blanc des deux thèmes (SVG, PDF, impression, QR) — jamais un alias de --work | `#ffffff` (`gris.j0`) | idem (fixe) |
| `--lb-cap` | service | légende de la visionneuse d’images (fond noir constant) | `#cfe0dd` (`service.lightbox-legende`) | idem (fixe) |
| `--lb-ink` | service | encre de la visionneuse d’images | `#ffffff` (`gris.j0`) | idem (fixe) |
| `--qr-ink` | service | encre d’un QR (fixe) | `#14181d` (`gris.j8`) | idem (fixe) |
| `--pdf-hl` | service | surlignage d’un mot trouvé dans un PDF | `rgba(255,213,0,.4)` (`service.surligne-pdf`) | idem (fixe) |
| `--pdf-hl-ring` | service | anneau du surlignage courant | `rgba(199,138,0,.85)` (`service.surligne-pdf-anneau`) | idem (fixe) |
| `--edge-mask` | service | masque du bord doux (seul son alpha compte, A423) | `#000000` (`service.noir`) | idem (fixe) |
| `--hover-dk` | matière | survol du thème sombre (A1340) | — | `#2c313a` (`gris.n3`) |
| `--flow-hl-dk` | service | trait du schéma, choisi pour rendre juste APRÈS la contre-inversion sombre | — | `#4e8fd9` (`bleu.trait-schema-n`) |
| `--scrim-soft` | voile | voile léger | `rgba(20,24,29,.45)` (`alpha.voile-45`) | `rgba(0,0,0,.5)` (`alpha.voile-n-50`) |
| `--scrim` | voile | voile des fenêtres | `rgba(20,24,29,.55)` (`alpha.voile-55`) | `rgba(0,0,0,.62)` (`alpha.voile-n-62`) |
| `--scrim-full` | voile | voile plein écran | `rgba(20,24,29,.92)` (`alpha.voile-92`) | `rgba(0,0,0,.94)` (`alpha.voile-n-94`) |
| `--gd-veil` | voile | voile du guide : il ÉCLAIRCIT vers l’ambiance (A467) | `rgba(244,245,247,.42)` (`alpha.guide-j`) | `rgba(13,15,19,.42)` (`alpha.guide-n`) |
| `--shadow-work` | ombre | niveau 1, posé — une carte | `0 1px 2px rgba(20,24,29,.05)` (`ombre.pose`) | `none` (`ombre.aucune`) |
| `--shadow-float` | ombre | niveau 2, flottant — quai, capsule, onglets, boutons ronds | `0 1px 2px rgba(20,24,29,.06),0 6px 16px rgba(20,24,29,.08)` (`ombre.flottant`) | `none` (`ombre.aucune`) |
| `--shadow-menu` | ombre | niveau 3 — menu, déroulant, toast ; la nuit, pas d’ombre (le filet sépare, A1468) | `0 8px 28px rgba(20,24,29,.18)` (`ombre.menu`) | `none` (`ombre.aucune`) |
| `--shadow-dlg` | ombre | niveau 4 — fenêtre posée sur le voile ; la nuit, pas d’ombre (le voile sépare, A1468) | `0 12px 40px rgba(20,24,29,.26)` (`ombre.fenetre`) | `none` (`ombre.aucune`) |
| `--shadow-up` | ombre | niveau 4 — feuille ancrée en bas (ombre montante, C3) | `0 -12px 32px rgba(20,24,29,.26)` (`ombre.montante`) | `none` (`ombre.aucune`) |
| `--shadow-cur` | ombre | hors niveau, nommé — le bloc COURANT de la session | `0 12px 32px rgba(20,24,29,.12)` (`ombre.courant`) | `none` (`ombre.aucune`) |
| `--shadow-bar` | ombre | ombre d’une barre — aucune | `none` (`mot.aucune`) | idem (fixe) |
| `--shadow-primary-sm` | ombre | ombre d’un bouton plein — aucune | `none` (`mot.aucune`) | idem (fixe) |
| `--f-ui` | typo | police de l’interface (Manrope 500-800) | `'Manrope',system-ui,-apple-system,'Segoe UI',Roboto,sans-serif` (`familles.ui`) | idem (fixe) |
| `--f-mono` | typo | police des VALEURS — temps, comptes, codes (IBM Plex Mono 600-700) | `'IBM Plex Mono',ui-monospace,'SF Mono',Menlo,Consolas,monospace` (`familles.mono`) | idem (fixe) |
| `--f-title` | typo | police des titres de marque et du document imprimable (Source Serif 4, 600) | `'Source Serif 4',Georgia,'Times New Roman',serif` (`familles.titre`) | idem (fixe) |
| `--t-cap` | typo | corps 12 — étiquettes, mots d’état (fusionné avec la méta, A1426 ; le plancher de 11 px reste la règle 9) | `12px` (`corps.c12`) | idem (fixe) |
| `--t-meta` | typo | corps 12 — méta, notes | `12px` (`corps.c12`) | idem (fixe) |
| `--t-body` | typo | corps 13,5 — information, commandes | `13.5px` (`corps.c135`) | idem (fixe) |
| `--t-item` | typo | corps 15 — rangées, boutons, texte rédigé | `15px` (`corps.c15`) | idem (fixe) |
| `--t-step` | typo | corps 17,5 — l’étape (le grand corps appartient à l’ACTE) | `17.5px` (`corps.c175`) | idem (fixe) |
| `--t-step-l` | typo | corps 21 — étape critique, titre de bloc | `21px` (`corps.c21`) | idem (fixe) |
| `--t-val` | typo | corps 24 — les valeurs, titres de lecture | `24px` (`corps.c24`) | idem (fixe) |
| `--t-d1` | typo | affichage 48 — le compte d’un geste dans la Conduite | `48px` (`affichage.d48`) | idem (fixe) |
| `--t-d2` | typo | affichage 60 — le temps du cycle au téléphone | `60px` (`affichage.d60`) | idem (fixe) |
| `--t-d3` | typo | affichage 72 — le compte d’un geste, Conduite plein écran | `72px` (`affichage.d72`) | idem (fixe) |
| `--t-d4` | typo | affichage 96 — le temps du cycle en Cartes sous 900 px | `96px` (`affichage.d96`) | idem (fixe) |
| `--t-d5` | typo | affichage 120 — le temps du cycle, Conduite plein écran | `120px` (`affichage.d120`) | idem (fixe) |
| `--t-d6` | typo | affichage 160 — le temps du cycle en Lecture seule | `160px` (`affichage.d160`) | idem (fixe) |
| `--g-cmd` | typo | glyphe de commande (‹ ⋯ ✕) dans une touche de 44 px (A13) | `17.5px` (`corps.c175`) | idem (fixe) |
| `--w-ui` | typo | graisse de l’interface | `600` (`graisse.w600`) | idem (fixe) |
| `--w-strong` | typo | graisse appuyée | `700` (`graisse.w700`) | idem (fixe) |
| `--op-off` | état | un contrôle désactivé, partout | `.45` (`opacite.desactive`) | idem (fixe) |
| `--r-1` | forme | rayon 8 — petits contrôles, rangées de menu | `8px` (`rayon.r1`) | idem (fixe) |
| `--r-2` | forme | rayon 10 — champs, segments | `10px` (`rayon.r2`) | idem (fixe) |
| `--r-3` | forme | rayon 12 — boutons, segmentés | `12px` (`rayon.r3`) | idem (fixe) |
| `--r-4` | forme | rayon 14 — cartes, feuilles, notices | `14px` (`rayon.r4`) | idem (fixe) |
| `--card-pad` | espace | retrait du texte dans une carte | `16px` (`espace.e16`) | idem (fixe) |
| `--gap-lie` | espace | ce qui est lié : intertitre et son groupe | `8px` (`espace.e8`) | idem (fixe) |
| `--gap-groupe` | espace | deux cartes, deux groupes | `16px` (`espace.e16`) | idem (fixe) |
| `--gap-section` | espace | avant un intertitre de section | `24px` (`espace.e24`) | idem (fixe) |
| `--row-h` | espace | hauteur d’une rangée de lieu ou de réglage (A1293) | `52px` (`hauteur.h52`) | idem (fixe) |
| `--row-h-menu` | espace | hauteur d’une rangée de menu, de sommaire (A1088) | `48px` (`hauteur.h48`) | idem (fixe) |
| `--hit` | espace | cible tactile de crise (A8) | `44px` (`hauteur.h44`) | idem (fixe) |
| `--side-w` | gabarit | colonne gauche de l’accueil (planche large) | `250px` (`largeur.l250`) | idem (fixe) |
| `--col-orient` | gabarit | colonne d’orientation | `240px` (`largeur.l240`) | idem (fixe) |
| `--col-state` | gabarit | colonne d’état (A310) | `320px` (`largeur.l320`) | idem (fixe) |
| `--col-gap` | gabarit | gouttière de la grille | `20px` (`espace.e20`) | idem (fixe) |
| `--dlg-confirm` | gabarit | fenêtre de confirmation | `420px` (`largeur.l420`) | idem (fixe) |
| `--dlg-std` | gabarit | fenêtre de dialogue | `480px` (`largeur.l480`) | idem (fixe) |
| `--dlg-atelier` | gabarit | fenêtre d’atelier | `720px` (`largeur.l720`) | idem (fixe) |
| `--ease-out` | mouvement | courbe de sortie — tout ce qui apparaît, se pose | `cubic-bezier(.2,.8,.2,1)` (`courbe.sortie`) | idem (fixe) |
| `--ease-pop` | mouvement | courbe qui dépasse un peu — la pastille qui glisse | `cubic-bezier(.3,1.2,.4,1)` (`courbe.rebond`) | idem (fixe) |
| `--dur-1` | mouvement | 120 ms — pastilles, surlignage, survol | `120ms` (`duree.d120`) | idem (fixe) |
| `--dur-2` | mouvement | 200 ms — menus, capsule, coche, toast | `200ms` (`duree.d200`) | idem (fixe) |
| `--dur-3` | mouvement | 300 ms — feuilles, bascules de vue | `300ms` (`duree.d300`) | idem (fixe) |
| `--btn-r` | composant | rayon d’un bouton | `var(--r-3)` | idem (fixe) |
| `--btn-bg` | composant | fond d’un bouton secondaire | `var(--work)` | idem (fixe) |
| `--btn-bd` | composant | bord d’un bouton secondaire | `var(--work-line)` | idem (fixe) |
| `--btn-sh` | composant | ombre d’un bouton secondaire | `var(--shadow-work)` | idem (fixe) |
| `--btn-fw` | composant | graisse d’un libellé de bouton | `700` (`graisse.w700`) | idem (fixe) |
| `--btn-h` | composant | hauteur d’un bouton L (44, cible de crise) | `44px` (`hauteur.h44`) | idem (fixe) |
| `--btn-h-s` | composant | hauteur d’un bouton M (`.btn.sm`, 40) | `40px` (`hauteur.h40`) | idem (fixe) |
| `--btn-px` | composant | retrait latéral du libellé | `16px` (`espace.e16`) | idem (fixe) |
| `--ic-stroke` | composant | trait RENDU d’une icône, à toute taille (A1469) | `1.75px` | idem (fixe) |
| `--tag-r` | composant | rayon d’une étiquette d’état (A1469) | `var(--r-1)` | idem (fixe) |
| `--tag-fw` | composant | graisse d’une étiquette | `700` (`graisse.w700`) | idem (fixe) |
| `--tag-px` | composant | marge latérale d’une étiquette | `8px` (`espace.e8`) | idem (fixe) |
| `--chip-r` | composant | rayon d’une puce de filtre (la pilule) | `999px` (`rayon.pilule`) | idem (fixe) |
| `--chip-bg` | composant | fond d’une puce | `var(--work)` | idem (fixe) |
| `--chip-bd` | composant | bord d’une puce | `var(--ctl-line)` | idem (fixe) |
| `--chip-h` | composant | hauteur d’une puce (A1293) | `32px` (`hauteur.h32`) | idem (fixe) |
| `--chip-fw` | composant | graisse d’une puce | `600` (`graisse.w600`) | idem (fixe) |
| `--seg-r` | composant | rayon de la piste d’un segmenté | `var(--r-3)` | idem (fixe) |
| `--seg-pill-bg` | composant | fond de la pastille choisie (A1470, M10) | `var(--work)` | `var(--sys-hi)` |
| `--seg-pill-r` | composant | rayon de sa pastille (concentrique : piste − 4, A1346) | `var(--r-1)` | idem (fixe) |
| `--menu-row-r` | composant | rayon du survol d’une rangée de menu | `8px` (`rayon.r1`) | idem (fixe) |
| `--row-ic` | composant | taille de l’icône en tête d’une rangée (A1482) | `18px` | idem (fixe) |
| `--row-ic-w` | composant | case de l’icône : le texte de toutes les rangées part du même bord (A1482) | `24px` | idem (fixe) |
| `--row-chev` | composant | taille du chevron d’une rangée (A1482) | `14px` | idem (fixe) |
| `--row-chev-c` | composant | encre du chevron : décorative (A1482) | `var(--ink-3)` | idem (fixe) |
| `--hdr-r` | composant | rayon d’un bouton de la rangée d’en-tête : rond, ou en pilule quand il porte un mot (A1624) | `999px` (`rayon.pilule`) | idem (fixe) |
| `--card-r` | composant | rayon d’une carte | `var(--r-4)` | idem (fixe) |
| `--card-bg` | composant | matière d’une carte | `var(--work)` | idem (fixe) |
| `--card-bd` | composant | bord d’une carte : aucun (A1625) ; le filet --work-line pendant une session | `transparent` (`mot.transparent`) | idem (fixe) |
| `--card-sh` | composant | ombre d’une carte | `var(--shadow-work)` | idem (fixe) |
| `--sheet-r` | composant | rayon d’une fenêtre posée sur le voile | `14px` (`rayon.r4`) | idem (fixe) |
| `--sheet-bg` | composant | matière d’une fenêtre | `var(--work)` | idem (fixe) |
| `--sheet-sh` | composant | ombre d’une fenêtre | `var(--shadow-dlg)` | idem (fixe) |
| `--sheet-pad` | composant | retrait du contenu d’une fenêtre | `20px` (`espace.e20`) | idem (fixe) |
| `--notice-r` | composant | rayon d’une notice | `var(--r-4)` | idem (fixe) |
| `--field-r` | composant | rayon d’un champ | `var(--r-3)` | idem (fixe) |
| `--field-bg` | composant | fond d’un champ | `var(--amb-2)` | idem (fixe) |
| `--field-bd` | composant | bord d’un champ (il se vise, 3:1) | `var(--ctl-line)` | idem (fixe) |
| `--field-bd-w` | composant | épaisseur du bord d’un champ | `1.5px` (`trait.t15`) | idem (fixe) |
| `--focus-w` | composant | épaisseur de l’anneau de focus (A1332) | `2px` (`trait.t2`) | idem (fixe) |
| `--focus-off` | composant | écart de l’anneau de focus à son objet | `2px` (`trait.t2`) | idem (fixe) |
| `--focus-c` | composant | encre de l’anneau de focus | `var(--act)` | idem (fixe) |
| `--z-collant` | empilement | rangées et barres collantes dans la page (14 à 19) | `14` (`strate.collant`) | idem (fixe) |
| `--z-chrome` | empilement | en-tête, onglets, barres de sélection (20 à 30) | `20` (`strate.chrome`) | idem (fixe) |
| `--z-menu` | empilement | déroulants posés dans la page (40 à 45) | `40` (`strate.menu`) | idem (fixe) |
| `--z-fenetre` | empilement | fenêtres `.ai-modal` et ce qui vit avec elles (55 à 69) | `55` (`strate.fenetre`) | idem (fixe) |
| `--z-feuille` | empilement | feuilles de menu du téléphone (70) | `70` (`strate.feuille`) | idem (fixe) |
| `--z-voile` | empilement | surfaces plein écran, fenêtres hautes, alertes (90 à 99) | `90` (`strate.voile`) | idem (fixe) |
| `--z-dessus` | empilement | visionneuse, toast, lien d’évitement (100 et plus) | `100` (`strate.dessus`) | idem (fixe) |
| `--sab` | système | marge basse du matériel, exposée au JS | `env(safe-area-inset-bottom,0px)` | idem (fixe) |
| `--tb-bot` | système | bas des barres flottantes du téléphone (A543) | `max(12px, calc(var(--sab) - 10px))` | idem (fixe) |
| `--sal` | système | zone sûre gauche (A511) | `env(safe-area-inset-left,0px)` | idem (fixe) |
| `--sar` | système | zone sûre droite (A511) | `env(safe-area-inset-right,0px)` | idem (fixe) |
| `--ios27-top` | système | contournement iOS 27, réversible en une ligne (A373) | `min(env(safe-area-inset-top,0px),16px)` | idem (fixe) |
| `--sat` | système | haut sûr : inset + contournement (A373) | `calc(env(safe-area-inset-top,0px) + var(--ios27-top))` | idem (fixe) |

### Dérivés (exceptions nommées à « un rôle ne lit qu’une primitive »)

- `--glass` (clair) = `color-mix(in srgb,var(--work) 80%,transparent)` — un verre : la matière de travail à 80 %, qui suit son thème
- `--ok` (clair) = `rgb(var(--ok-rgb))` — le vert se lit aussi en transparence : un triplet, une couleur
- `--ok` (sombre) = `rgb(var(--ok-rgb))` — idem
- `--warn-ring` (sombre) = `var(--warn)` — la nuit, l’anneau prend la teinte du mot
- `--alarm-bd` (clair) = `var(--warn-line)` — le filet suit la matière : le filet ambre le jour
- `--alarm-bd` (sombre) = `var(--warn-sys)` — l’ambre système la nuit (6,8:1)
- `--on-primary` (clair) = `var(--work)` — le blanc de la matière de travail
- `--btn-r` (clair) = `var(--r-3)` — le cran 3 ; une plateforme en fait une capsule sans toucher les cartes
- `--btn-bg` (clair) = `var(--work)` — la matière de travail
- `--btn-bd` (clair) = `var(--work-line)` — le filet de carte
- `--btn-sh` (clair) = `var(--shadow-work)` — niveau 1, posé
- `--ic-stroke` (clair) = `1.75px` — le trait optique de SF Symbols et de Material Symbols à 16-20 px
- `--tag-r` (clair) = `var(--r-1)` — le cran 1 : une étiquette n’est pas une puce
- `--chip-bg` (clair) = `var(--work)` — la matière de travail
- `--chip-bd` (clair) = `var(--ctl-line)` — une puce se vise : le filet de contrôle, 3:1 (A1350, A1469)
- `--seg-r` (clair) = `var(--r-3)` — le cran 3
- `--seg-pill-bg` (clair) = `var(--work)` — la matière de travail
- `--seg-pill-bg` (sombre) = `var(--sys-hi)` — la nuit, la carte et la pastille avaient la même couleur (1,13:1) ; le gris levé du système
- `--seg-pill-r` (clair) = `var(--r-1)` — le cran 1
- `--row-ic` (clair) = `18px` — la taille médiane mesurée (14, 16, 18, 20 avant A1482)
- `--row-ic-w` (clair) = `24px` — la case de la rangée de menu
- `--row-chev` (clair) = `14px` — celle de l’accueil et des Bibliothèques
- `--row-chev-c` (clair) = `var(--ink-3)` — --ink-3 : chevrons et puces, jamais du texte
- `--card-r` (clair) = `var(--r-4)` — le cran 4
- `--card-bg` (clair) = `var(--work)` — la matière de travail
- `--card-sh` (clair) = `var(--shadow-work)` — niveau 1, posé
- `--sheet-bg` (clair) = `var(--work)` — la matière de travail
- `--sheet-sh` (clair) = `var(--shadow-dlg)` — niveau 4
- `--notice-r` (clair) = `var(--r-4)` — le cran 4
- `--field-r` (clair) = `var(--r-3)` — le cran 3
- `--field-bg` (clair) = `var(--amb-2)` — l’ambiance creusée
- `--field-bd` (clair) = `var(--ctl-line)` — le bord d’un contrôle
- `--focus-c` (clair) = `var(--act)` — le bleu de l’action
- `--sab` (clair) = `env(safe-area-inset-bottom,0px)` — zone sûre du système
- `--tb-bot` (clair) = `max(12px, calc(var(--sab) - 10px))` — descend dans la zone de la barre d’accueil, 12 px sans zone
- `--sal` (clair) = `env(safe-area-inset-left,0px)` — zone sûre du système
- `--sar` (clair) = `env(safe-area-inset-right,0px)` — zone sûre du système
- `--ios27-top` (clair) = `min(env(safe-area-inset-top,0px),16px)` — bande délavée d’iOS 27
- `--sat` (clair) = `calc(env(safe-area-inset-top,0px) + var(--ios27-top))` — zone sûre du système

## Échelles fermées

- **Corps** (px) : 24 · 21 · 17.5 · 15 · 13.5 · 12 — tokens `--t-cap` … `--t-val` ; un corps s’écrit par son token.
  - hors échelle, 16 px : plancher de 16 px des champs sur écran tactile (règle 9)
  - hors échelle, 28 px : titre de la bienvenue, comme dans l’app iOS (A1569)
  - hors échelle, 34 px : grand titre de page, téléphone (A505)
  - hors échelle, 28 px : grand titre de page, large et titre d’aide (A505)
  - hors échelle, 28 px : titre d’un lieu au bureau, comme celui de l’accueil (A1482)
  - cliquet du plancher : au plus 177 déclarations à 11 px.
- **Graisses** : 500 · 600 · 700 · 800
- **Interlignes** : 1 · 1.1 · 1.2 · 1.3 · 1.45 · 1.55 (ou une hauteur en px pour une boîte fixe)
- **Interlettrages** : 0 · .07em · -.01em · -.02em (exemptions : .auth-code, .sh-code, .join-code, #cbTimers .seg-l, .sst-mv .sst-rg)
- **Espacements** (px) : 0 · 1 · 2 · 4 · 6 · 8 · 10 · 12 · 14 · 16 · 18 · 20 · 24 · 28 · 32 · 40 · 48 · 56 · 64 · 72 · 96
- **Rayons** (px) : 3 · 8 · 10 · 12 · 14 · 999 — tokens `--r-1` … `--r-4` ; 3 = filet, 999 = pilule des puces et jetons
- **Hauteurs de bouton** (px) : 32 · 40 · 44 · 56 ; rangées 48 · 52 (pas des contrôles)
- **Durées** : --dur-1 · --dur-2 · --dur-3 ; **courbes** : --ease-out · --ease-pop ; animations libres (horloge, signal) : alarmPulse, sd-ring, spin, accSpin, accPulse, bootLate, cdBeat, tLife, holdfill, sldot, pulse, toastPulse, fl, sf, foldSpot, revFl, moOpen, wtOk, ovBump, grabWake
- **Ombres** (élévation, une encre `rgba(20,24,29,…)`) : --shadow-work · --shadow-float · --shadow-menu · --shadow-dlg · --shadow-up · --shadow-cur
- **Paliers de media query** (px) : 360 · 400 · 430 · 480 · 560 · 640 · 780 · 1000 · 1200 · 1440
- **Paliers de mise en page** (`html.zw…`, ZOOM_W_STEPS) : 1200 · 1100 · 900 · 700 · 640 · 560 · 480 · 430 · 400 · 360 · 300

## Primitives

- **gris** : j0 `#ffffff` · j1 `#f4f5f7` · j2 `#eceef1` · j3 `#dfe3e8` · j4 `#c3ccd6` · j5 `#828c98` · j6 `#5b6472` · j7 `#1d232b` · j8 `#14181d` · n0 `#0d0f13` · n1 `#14181e` · n2 `#1e232b` · n3 `#2c313a` · n4 `#39414c` · n5 `#333b47` · n6 `#6b7480` · n7 `#9aa5b3` · n8 `#e6eaf0`
- **grisHors** : sys-creux-n `#3d4653` · sys-bord-n `#7c879a` · sys-encre2-volet `#c0c8d3`
- **vert** : rgb-j `29,122,56` · rgb-n `111,213,150` · pale-j `#e8f2ea` · pale-n `#12241a` · sys `#6fd596` · filet-j `#bfd8c6` · filet-n `#1e3a28`
- **ambre** : j `#7a5900` · n `#fbbf24` · filet `#b45309` · pale-j `#fbf3dc` · pale-n `#2b2005` · anneau `#96690a` · sys-fond `#3c2b06` · doux-j `#eddfb6` · doux-n `#3a2f12` · eclair-j `#f5b800` · eclair-bord-j `#8a5200` · eclair-bord-n `#f59e0b`
- **rouge** : j `#a32e1f` · filet-j `#c43d34` · n `#ff7a70` · pale-j `#fbf0ee` · pale-n `#211114` · sys `#ff9d94` · doux-j `#ecc4bc` · doux-n `#3a1f1c`
- **bleu** : j `#17477f` · n `#8fb8e8` · pale-j `#e3ecf7` · 100-j `#cddbf0` · 200-j `#b9cde6` · pale-n `#1b3a63` · 100-n `#24497a` · 200-n `#355f92` · trait-schema-n `#4e8fd9`
- **service** : lightbox-legende `#cfe0dd` · noir `#000000` · surligne-pdf `rgba(255,213,0,.4)` · surligne-pdf-anneau `rgba(199,138,0,.85)`
- **alpha** : blanc-07 `rgba(255,255,255,.07)` · blanc-10 `rgba(255,255,255,.1)` · blanc-12 `rgba(255,255,255,.12)` · blanc-14 `rgba(255,255,255,.14)` · blanc-16 `rgba(255,255,255,.16)` · blanc-18 `rgba(255,255,255,.18)` · blanc-22 `rgba(255,255,255,.22)` · anneau-quai-j `rgba(29,35,43,.85)` · anneau-quai-n `rgba(230,234,240,.8)` · voile-45 `rgba(20,24,29,.45)` · voile-55 `rgba(20,24,29,.55)` · voile-92 `rgba(20,24,29,.92)` · voile-n-50 `rgba(0,0,0,.5)` · voile-n-62 `rgba(0,0,0,.62)` · voile-n-94 `rgba(0,0,0,.94)` · guide-j `rgba(244,245,247,.42)` · guide-n `rgba(13,15,19,.42)`
- **accents** : teal-j `#0f766e` · violet-j `#6d28d9` · indigo-j `#4338ca` · framboise-j `#be185d` · ardoise-j `#475569` · teal-n `#0d9488` · violet-n `#8b5cf6` · indigo-n `#6366f1` · framboise-n `#db2777` · ardoise-n `#64748b`
- **categories** : `#905a39` `#6f684a` `#4f6727` `#116b4c` `#226a71` `#1f6f96` `#45556b` `#0d5b56` `#5156b6` `#755a96` `#7a2f6b` `#95516c`
- **ombre** : encre `20,24,29` · pose `0 1px 2px rgba(20,24,29,.05)` · flottant `0 1px 2px rgba(20,24,29,.06),0 6px 16px rgba(20,24,29,.08)` · menu `0 8px 28px rgba(20,24,29,.18)` · fenetre `0 12px 40px rgba(20,24,29,.26)` · montante `0 -12px 32px rgba(20,24,29,.26)` · courant `0 12px 32px rgba(20,24,29,.12)` · aucune `none`
- **familles** : ui `'Manrope',system-ui,-apple-system,'Segoe UI',Roboto,sans-serif` · mono `'IBM Plex Mono',ui-monospace,'SF Mono',Menlo,Consolas,monospace` · titre `'Source Serif 4',Georgia,'Times New Roman',serif`
- **corps** : c12 `12px` · c135 `13.5px` · c15 `15px` · c175 `17.5px` · c21 `21px` · c24 `24px`
- **affichage** : d48 `48px` · d60 `60px` · d72 `72px` · d96 `96px` · d120 `120px` · d160 `160px`
- **graisse** : w500 `500` · w600 `600` · w700 `700` · w800 `800`
- **rayon** : r1 `8px` · r2 `10px` · r3 `12px` · r4 `14px` · pilule `999px`
- **espace** : e8 `8px` · e10 `10px` · e16 `16px` · e20 `20px` · e24 `24px`
- **hauteur** : h32 `32px` · h40 `40px` · h44 `44px` · h48 `48px` · h52 `52px`
- **trait** : t1 `1px` · t15 `1.5px` · t2 `2px`
- **strate** : collant `14` · chrome `20` · menu `40` · fenetre `55` · feuille `70` · voile `90` · dessus `100`
- **largeur** : l240 `240px` · l250 `250px` · l320 `320px` · l420 `420px` · l480 `480px` · l720 `720px`
- **duree** : d120 `120ms` · d200 `200ms` · d300 `300ms`
- **courbe** : sortie `cubic-bezier(.2,.8,.2,1)` · rebond `cubic-bezier(.3,1.2,.4,1)`
- **opacite** : desactive `.45`
- **mot** : transparent `transparent` · aucune `none`

## Composants

### bouton

- Règle maîtresse : `.btn`
- Matière : `background:var(--btn-bg)` ; `border:1px solid var(--btn-bd)` ; `border-radius:var(--btn-r)` ; `box-shadow:var(--btn-sh)`
- États exigés : survol, appui, focus
- Hauteurs : échelle « controles » (32 · 40 · 44 · 56 px)
- UN SEUL bouton plein (--act) par écran ; S 32 · M 40 · L 44 · XL 56 ; contour = secondaire ; .danger = liseré rouge, aplat rouge seulement dans la confirmation finale.

### puce

- Règle maîtresse : `.catchip,.scopebtn,.ctg-f,.mdb-chip,.ed-secs [data-edsecs]`
- Matière : `background:var(--chip-bg)` ; `border:1px solid var(--chip-bd)` ; `border-radius:var(--chip-r)`
- États exigés : survol, appui, focus
- Puce de filtre : 32 px, 13,5/600, pilule (A1293). La sélection est le bleu système, jamais la couleur d’une catégorie.

### segmente

- Règle maîtresse : `.seg-pill`
- Matière : `background:var(--work)` ; `border:1px solid var(--work-line)` ; `border-radius:var(--seg-pill-r)` ; `box-shadow:var(--shadow-work)`
- États exigés : survol, appui, focus
- Deux tailles : M (40) pour changer de vue, L (44) pour un réglage et en crise (A1293). La pastille glisse (--ease-pop), la graisse ne change pas.

### rangee-menu

- Règle maîtresse : `.mm-row`
- Matière : `background:none` ; `border:0` ; `border-radius:var(--menu-row-r)`
- États exigés : survol, appui, focus
- Hauteurs : échelle « rangees » (48 · 52 px)
- Rangée de menu : 48 px au moins (son contenu peut l’agrandir), 15/600 ; la conséquence d’un geste est une notice bleue, une définition une note grise (A804).

### rangee-liste

- Règle maîtresse : `:is(.hc-row,.ctg-row,.vi-nav)`
- Matière : 
- Hauteurs : échelle « rangees » (48 · 52 px)
- Rangée de liste : 52 px au moins, libellé au style « rangee » (15/600), sous-titre au style « meta » (12/500), compte nu à droite ; icône --row-ic dans sa case --row-ic-w (le texte part du même bord partout), chevron --row-chev à l’encre --ink-3, retrait --card-pad des deux côtés ; dans une carte, filets du texte au retrait (A1347).

### carte

- Règle maîtresse : `.eso-grp,.att-more,.coll-head,.sel-bar,.dir-book .dir-grid,.ctg-book,.hdr-hist,body.view-home #hdrNew,.conf-block.fold-card,.pre-flow,.ref-tocwrap>.ref-toc,.ref-main .md-body,.ed-ident,.esl-grp,.opt,body.view-read .read-side .rt-gl,.sess-join,.sess-row,.sess-grp,.last-sess,.blk,.ed-forget,.ed-card,.le-grp,.ov-block,.pre-rows,.acct-card,.su-card,.vi-card,.emp-p,.set-row,.set-grp,.adm-kpi,.stg-card,.ai-modal.page .cm-list,.rv-gs,.imp-grp,.imp-dcard,.etab-lh,.etab-l,body.view-pedit .md-ed.etab .md-ppane,.mi-acts,:is(.rt-dock.cd,.cdv) :is(.tmcard,.gst)`
- Matière : `background:var(--card-bg)` ; `border:1px solid var(--card-bd)` ; `border-radius:var(--card-r)` ; `box-shadow:var(--card-sh)`
- La matière de TRAVAIL : blanc, sans contour (A1625 ; le filet reste pendant une session et en contraste renforcé), rayon 14, ombre posée (niveau 1) ; la nuit, pas d’ombre. Le texte à --card-pad du bord.

### feuille

- Règle maîtresse : `.ai-card`
- Matière : `background:var(--sheet-bg)` ; `border-radius:var(--sheet-r)` ; `box-shadow:var(--sheet-sh)`
- Fenêtre posée sur le voile : niveau 4. Gabarits --dlg-confirm (420), --dlg-std (480), --dlg-atelier (720) ; au téléphone, feuille du bas.

### fermer

- Règle maîtresse : `.ai-card .ai-x,.popmenu.sheet .pm-x`
- Matière : `background:var(--amb-2)`
- Toute feuille du bas a sa croix, fenêtre ou menu (A1483). La croix d’une fenêtre (A1468) : un rond de 40 px (cible 44 par halo), --amb-2 sur la carte blanche, --work sur une page ; à gauche, le titre au centre (A1623). Une feuille de réglages la remplace par « Terminé », à droite, action en texte à l’accent.

### notice

- Règle maîtresse : `.notice`
- Matière : `background:var(--primary-soft)` ; `border:1px solid var(--primary-200)` ; `border-radius:var(--notice-r)`
- Information bleue (la conséquence d’un geste) ; ambre ou rouge seulement pour leur registre.

### champ

- Règle maîtresse : `.field input[type=text],.field textarea,.field select`
- Matière : `border:var(--field-bd-w) solid var(--field-bd)` ; `border-radius:var(--field-r)` ; `background:var(--field-bg)`
- Bord --ctl-line (3:1, il se vise) ; focus = anneau 2 px --act ; 16 px au toucher (règle 9).

## Étage 3 — tokens de composant (A1465)

Une règle maîtresse lit SES tokens ; ils valent les rôles qu’elle lisait. Un contexte ou une plateforme les réécrit
sans toucher une règle.

| Composant | Tokens |
|---|---|
| bouton | `--btn-r` `--btn-bg` `--btn-bd` `--btn-sh` `--btn-fw` `--btn-h` `--btn-h-s` `--btn-px` `--hdr-r` |
| icone | `--ic-stroke` |
| etiquette | `--tag-r` `--tag-fw` `--tag-px` |
| puce | `--chip-r` `--chip-bg` `--chip-bd` `--chip-h` `--chip-fw` |
| segmente | `--seg-r` `--seg-pill-bg` `--seg-pill-r` |
| rangee-menu | `--menu-row-r` |
| rangee-liste | `--row-ic` `--row-ic-w` `--row-chev` `--row-chev-c` |
| carte | `--card-r` `--card-bg` `--card-bd` `--card-sh` |
| feuille | `--sheet-r` `--sheet-bg` `--sheet-sh` `--sheet-pad` |
| notice | `--notice-r` |
| champ | `--field-r` `--field-bg` `--field-bd` `--field-bd-w` |
| anneau | `--focus-w` `--focus-off` `--focus-c` |

## Étage 4 — thèmes de plateforme (A1465)

Un bloc `html[data-platform="…"]` ne réécrirait que l’étage 3. Aucun n’est défini (A1467) : la structure est prête,
en ajouter un est une décision de l’auteur, gardée par `check-contrat` (point 9).

## Styles de texte nommés (A1465)

| Style | Corps | Graisse | Interligne | Famille | Usage |
|---|---|---|---|---|---|
| titre-lieu | `--t-val` | 800 | 1.2 | `--f-ui` | grand titre d’un lieu (34 au téléphone, 28 au bureau : exemptions nommées) |
| titre-lecture | `--t-val` | 800 | 1.2 | `--f-ui` | titre d’une aide ou d’un protocole lu |
| titre-fenetre | `--t-step` | 800 | 1.3 | `--f-ui` | titre d’une fenêtre, d’une feuille |
| titre-bloc | `--t-step-l` | 800 | 1.2 | `--f-ui` | titre d’un bloc d’aide |
| etape | `--t-step` | 600 | 1.3 | `--f-ui` | une étape à faire (le grand corps appartient à l’acte) |
| etape-critique | `--t-step-l` | 700 | 1.3 | `--f-ui` | une étape CRITIQUE |
| rangee | `--t-item` | 600 | 1.3 | `--f-ui` | libellé d’une rangée, d’une carte de liste |
| texte | `--t-item` | 500 | 1.55 | `--f-ui` | texte rédigé (protocole, note) |
| commande | `--t-item` | 700 | 1.2 | `--f-ui` | libellé d’un bouton |
| info | `--t-body` | 500 | 1.45 | `--f-ui` | phrase d’information, sous-titre d’une rangée de MENU (`.mm-sub`) |
| intertitre | `--t-body` | 600 | 1.3 | `--f-ui` | intertitre d’un groupe (A1294) |
| meta | `--t-meta` | 500 | 1.45 | `--f-ui` | méta, note sous un groupe, sous-titre d’une rangée de LISTE (`.ctg-s`, `.su-s` — A1482) |
| mot-etat | `--t-cap` | 700 | 1.2 | `--f-ui` | mot d’état d’une étiquette (CRITIQUE, Brouillon…) |
| valeur | `--t-val` | 600 | 1 | `--f-mono` | temps, compte, dose — les valeurs |

## Garde-fous qui lisent ce contrat

- `check-contrat` : `:root` et le thème sombre = la projection des rôles (deux sens) ; la recopie d’impression = le clair ;
  toute couleur d’une déclaration de token est une primitive ; `PALETTE` et `ZOOM_W_STEPS` du script = le contrat ;
  un rôle ne lit qu’une primitive (ou un dérivé nommé), un composant que des rôles ; rayons écrits en chiffres (cliquet) ;
  cette doc à jour ; les références visuelles liées à l’empreinte du contrat.
- `check-composants` : la règle maîtresse de chaque composant porte sa matière ; une matière recopiée hors de sa règle
  maîtresse est comptée (cliquet) ; un composant interactif a son survol, son appui et son focus ; une règle qui pose
  `cursor:pointer` sans aucun survol est comptée (cliquet ; le reste au survol réel, `audit-survol`).
- `check-type`, `check-echelles`, `check-space`, `check-radius`, `check-controls`, `check-motion`, `check-paliers`,
  `check-colors`, `check-tokens` : leurs échelles viennent d’ici.
