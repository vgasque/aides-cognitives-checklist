# Lot v6.49 — L'unité, lot 0 : les fondations invisibles

> Cinquième passe d'audit design (« l'unité », 113 constats, artefact « Audit design, cinquième passe : l'unité »,
> 19/12/2026). L'auteur a validé les huit lots (« go pour tout ») ; ce lot est le premier. Il ne change **aucun pixel** :
> il pose les étages qui manquaient pour que les lots suivants corrigent une famille en une règle, et pour que le
> prochain langage d'Apple ou de Google se suive en un bloc. Constats traités : A6, A7 (en partie), A8 (en partie),
> A10, A12 ; nouveautés N1, N2, N3, N4 de l'audit.

## A1465 — Quatre étages : le contrat gagne les tokens de composant, les strates d'empilement et les thèmes de plateforme

**Constat.** Le contrat (A1450) a fermé les VALEURS, pas les FAMILLES. Les tokens disaient une valeur (`--r-3`) ou un
registre (`--act`), jamais un composant : `--r-3` servait à la fois aux boutons, aux champs, aux encarts et aux
segmentés, si bien qu'on ne pouvait pas mettre les boutons en capsule (iOS 26, Material 3 Expressive) sans arrondir tout
le reste (A6). Mesuré : un changement de langage visuel coûtait ≈ 460 déclarations (Liquid Glass) à ≈ 1 340 (Material 3)
à reprendre une à une (A12). L'empilement avait 41 valeurs de `z-index`, de −1 à 200, toutes écrites en chiffres (A10).

**Décision.** Le contrat passe de trois à quatre étages :

1. **Primitives** (inchangées ; ajouts : `rayon.pilule`, `espace.e10`, `hauteur.h32`/`h40`, `trait.t1`/`t15`/`t2`,
   `strate.*`).
2. **Rôles** (inchangés ; registres de la règle 8 intouchables).
3. **Tokens de composant**, nouveaux : `--btn-*`, `--chip-*`, `--seg-*`, `--menu-row-r`, `--card-*`, `--sheet-*`,
   `--notice-r`, `--field-*`, `--focus-*` (34 tokens, `famille: 'composant'` dans `ROLES`). Chaque règle maîtresse lit
   SES tokens ; ils valent aujourd'hui exactement les rôles qu'elle lisait. Les 42 copies de la matière de carte et les
   151 anneaux de focus recopiés lisent désormais `--card-*` et `--focus-*`. Un CONTEXTE qui veut un autre bouton pose
   un token (`.ma-carte{--btn-sh:none}`), il ne redessine plus le bouton (voir A1466).
4. **Thèmes de plateforme** : `html[data-platform="apple-2026"]` et `html[data-platform="material-3"]`, un bloc chacun
   (`PLATEFORMES` au contrat), qui ne réécrit QUE l'étage 3. `check-contrat` (point 9) tient chaque bloc égal au
   contrat, refuse qu'il touche un rôle hors de l'étage 3 ou écrive une couleur, et garde les règles qui ne se refondent
   pas (bouton ≥ 44 px, puce ≥ 32 px, bord de champ lu dans un rôle). **Aucun n'est actif** : l'attribut n'est posé que
   par la galerie. En adopter un est une décision de l'auteur, et une ligne.
   **Amendé par A1467 (lot v6.50)** : les deux blocs et leurs entrées de `PLATEFORMES` sont RETIRÉS ; le mécanisme
   (étage 3, point 9 de `check-contrat`) reste.

L'empilement a **sept strates** (`--z-collant` 14, `--z-chrome` 20, `--z-menu` 40, `--z-fenetre` 55, `--z-feuille` 70,
`--z-voile` 90, `--z-dessus` 100) ; les 47 `z-index` globaux s'écrivent `var(--z-…)` ou `calc(var(--z-…) + n)`, un
décalage DANS sa strate. Les z-index locaux (−1 à 9, à l'intérieur d'un composant) restent des chiffres.

Le contrat gagne aussi **quatorze styles de texte nommés** (`TEXTES` : titre de lieu, titre de lecture, titre de
fenêtre, titre de bloc, étape, étape critique, rangée, texte, commande, info, intertitre, méta, mot d'état, valeur),
contrôlés sur les échelles et publiés dans `design/LANGAGE.md`. Ils sont la cible du lot 4 ; ce lot ne les applique pas.

**Exception à A416 (« aucun alias pur »), nommée.** Un token de composant VAUT un rôle : c'est un alias, voulu — il existe
pour être réécrit par un contexte ou une plateforme. `check-tokens` exempte les seuls noms déclarés
`famille: 'composant'` au contrat.

**Preuve.** Le banc (A1466) : 312 captures (39 surfaces × 4 tailles × 2 thèmes) avant et après, identiques au pixel hors
horloges masquées. `npm run check`, `npm test`, passe complète de l'audit.

**Formes écartées.** (a) Une échelle d'empilement neuve (0, 10, 20…) : elle aurait changé l'ordre relatif de surfaces
que le code règle finement (le toast au-dessus du quai, le flash d'alarme au-dessus de tout) — la strate garde la
valeur, le décalage dit la nuance. (b) Les styles de texte en raccourci `font:` : le raccourci remet à zéro
`font-variant-numeric` et les chiffres tabulaires des valeurs — ils restent des corps, graisses et interlignes séparés.
(c) Activer un thème de plateforme par défaut : hors du mandat du lot 0, qui ne change rien.

## A1466 — Le banc de non-régression, la galerie des familles et `check-familles`

**Banc** (`design/banc.mjs`). `design/reference.mjs` tient douze captures liées au contrat ; il ne voit ni les fenêtres,
ni les éditeurs, ni la Conduite, ni 320 px à 130 %. Le banc photographie, sur la machine courante, 39 surfaces (lieux,
pages de « Moi », lecture d'une aide et d'un protocole, les deux éditeurs, la session, la Conduite, « Tout voir », et
22 fenêtres ouvertes par leur point d'entrée) à quatre tailles (320 × 130 %, 390, 820, 1 440) et deux thèmes, puis
compare deux séries au pixel. Rien n'est gardé dans le dépôt : on photographie avant, après, on compare. Un lot de
fondation se prouve par un `--diff` vide ; un lot de famille se lit par la LISTE des captures qui bougent.

**Galerie** (`design/galerie.mjs`). Chaque famille du contrat rendue avec les vraies règles de l'application, en
variantes et en états, pour l'actuel et chaque thème de plateforme, clair et sombre (`.galerie/`, ignoré par git).

**`check-familles`** (N3 de l'audit, 36ᵉ garde-fou de `npm run check`). Compte, par composant du contrat, les règles qui
redessinent la famille selon son CONTEXTE (`.x .btn{border-radius:…}`) — fond, bord, rayon, ombre, hauteur, rembourrage,
corps ou graisse ; une variante (`.btn.primary`) et un token posé par le contexte (`--btn-…`) ne comptent pas. Cliquet
descendant dans `design/cliquets.json` (`familles`) : bouton 70, puce 2, segmenté 18, rangée de menu 18, feuille 16,
notice 3, champ 1 à l'entrée en vigueur. Vérifié capable d'échouer.
