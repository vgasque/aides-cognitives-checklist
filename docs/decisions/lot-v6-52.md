# Lot v6.52 — L'unité, lot 3 : les surfaces

## A1470 — La carte a sa règle maîtresse ; la pastille d'un segmenté se voit la nuit ; une rangée de réglage respire (audit 5, lot 3)

1. **LA CARTE A UNE RÈGLE MAÎTRESSE** (A4, H02, M2). Le contrat disait « un seul dessin de carte » (A1334) sans
   règle pour le porter : la matière de travail (`--card-bg`, filet `--card-bd`, `--card-r`, `--card-sh`) était
   RECOPIÉE dans 40 règles. Elle vit désormais dans une règle qui NOMME ses porteurs (`.eso-grp`, `.coll-head`,
   `.sel-bar`, `.ctg-book`, `.blk`, `.ed-card`, `.le-grp`, `.acct-card`, `.set-grp`, `.stg-card`, `.imp-grp`…) ;
   chacun ne garde que sa géométrie. `COMPOSANTS.carte.maitre` est ce sélecteur, le cliquet des copies passe de 42 à
   1. La règle maîtresse est posée AVANT la première de ses anciennes copies : toute règle plus loin qui retouchait
   une carte (ombre éteinte dans un volet, fond d'un état) garde la main — posée après, elle les écrasait (essayé,
   mesuré au banc : la rangée « Sessions » de l'accueil reprenait un filet et une ombre). Seule exception, nommée sur
   place : la tuile du métronome de la Conduite (`:is(.cd-foot,.cdv-met) .tm-metro`), qui doit passer devant la tuile
   `.tm-metro` déclarée plus loin. **Une carte neuve s'ajoute à la liste** ; la recopier fait rougir
   `check-composants`.
2. **La pastille d'un segmenté, la nuit** (M10) : elle avait la couleur de la carte (1,13:1 contre la piste). Nouveau
   réglage de composant `--seg-pill-bg` : `--work` le jour, `--sys-hi` la nuit (le gris levé qu'A1035 donnait déjà au
   segmenté de « Suivi »).
3. **Une rangée de réglage** (`.set-row`, M9) : retrait symétrique `--card-pad` des deux côtés et 6 px d'air en haut
   et en bas ; le segmenté collait au bord droit de la carte (9 px contre 17 à gauche) et presque au filet.

**Reportés** : les variantes nommées de groupe (`.grp.plat`, `.grp.alerte`), l'intertitre et la note de groupe uniques
(M3, M4), le dépliant (M5), les états vides (M6), la racine de « Moi » (M8), les champs de « Gérer la bibliothèque »
(M11), la rangée d'action (M12) et l'état en valeur de rangée (M15) au lot 4 (texte et pages de lieu), qui reprend ces
pages ; la grille de l'éditeur de protocole (E2), la colonne de texte d'une carte de liste (E4) et les variantes de
champ (E13) au lot 4 aussi, avec la famille « ajout ».

**Forme écartée** : donner la classe `.card` aux quarante porteurs dans le balisage et le script — juste, mais une
réécriture de quarante gabarits sans changement visible ; la liste dans la règle maîtresse donne le même contrat
(une matière, un lieu) et se lit d'un coup d'œil.
