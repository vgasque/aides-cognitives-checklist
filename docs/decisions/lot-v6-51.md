# Lot v6.51 — L'unité, lot 2 : les commandes

## A1469 — Une commande se lit dans ses réglages : en-tête, puce, étiquette, trait d'icône (audit 5, lot 2)

Constats de l'audit design de la cinquième passe traités dans ce lot :

1. **L'en-tête d'un éditeur** (E3, E6). Ses cinq boutons avaient quatre corps et graisses (15/700, 12/700 gris,
   13,5/800, 13,5/700, 13,33/400 du navigateur) et un rayon de 14 que n'a aucun autre bouton. Tous lisent
   désormais `--btn-r` (12) ; « ‹ Retour » à 13,5/700 ; « ＋ Ajouter » à 13,5/700 (800 retiré) ; « 1 remarque » à
   13,5/700 À L'ENCRE (12 gris se lisait comme une légende) ; « ⋯ » hérite de la police de l'application. Le retour et
   « ⋯ » de la barre ne portent plus d'ombre : un bouton de barre ne flotte pas au-dessus de la barre qui le porte
   (forme qui évite aussi une copie de la matière du bouton, cliquet de `check-composants` tenu). `.mdb-add` passe
   au rayon du bouton (il était à 10).
2. **Une puce de filtre** (A3). `.ctg-f` et `.mdb-chip` lisent les réglages de la puce (`--chip-h`, `--chip-r`,
   `--chip-bd`, `--chip-bg`, `--chip-fw`), `.su-pill` sa hauteur et son rayon. Le bord d'une puce devient
   `--ctl-line` (3:1) : une puce SE VISE (A1350) — `.catchip` portait `--line-strong` (1,6:1), `.ctg-f` déjà
   `--ctl-line`. Une puce CHOISIE est pleine partout (`--act`, texte blanc) : `.ctg-f.on` et `.mdb-chip.on` étaient
   teintées, `.catchip.on` pleine. Le survol d'une puce est le même pour les quatre classes.
3. **Une étiquette d'état** (A2). Nouveau composant au contrat, `etiquette` : `--tag-r` (cran 1, 8 px), `--tag-fw`
   (700), `--tag-px` (8). `.tag` (rayon 14, 600), `.status-tag`, `.ro-badge` (600), `.hdr-badge`, `.vl-tag` (800),
   `.li-chip`, `.pk-tag` (800), `.sync-chip` (pilule, 600) et `.mdw-chip` les lisent : seul le TON change.
4. **Un trait d'icône** (L5). Le trait était écrit appel par appel (2 à 3,6 sur 24) et rendu de 0,6 à 2,2 px selon
   la taille. Il est RENDU à `--ic-stroke` (1,75 px) à toute taille (`vector-effect:non-scaling-stroke`) ; une icône
   faite de points (⋯, ⠿ — reconnue à `h.01` dans son tracé, classe `tic-pt`) garde son trait, qui est sa taille.

**Reportés** : la famille « ajout » (E1) et les contrôles de fin de rangée (E12) au lot 4 (éditeurs, texte) ; les deux
barres de zoom (S9, L8), les boutons de la session (S10) et son retour (S14) au lot 6 (mode crise) ; les caractères
qui servent d'icônes (L6) et le composant « retour » (L7) au lot 7, avec la copie des écrans qu'ils touchent ; la
famille entière du bouton en quatre tailles et trois tons (A1) avance lot par lot, au cliquet de `check-composants`.

**Formes écartées** : la puce choisie teintée partout (au lieu de pleine) — elle se confondait avec le survol et avec
les étiquettes bleues ; un trait de 2 px — il épaississait les petites icônes de méta (12-14 px) au-delà du texte
qu'elles accompagnent.
