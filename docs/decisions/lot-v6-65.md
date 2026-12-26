# Lot v6.65 — Un tableau de plus de 12 colonnes prévient

**Origine.** Point laissé à arbitrer par la chasse aux bugs du 25/12/2026 (`lot-v6-64-8.md`) : un tableau de plus de
12 colonnes perdait les suivantes sans le dire (14 écrites, 12 lues). L'auteur, à qui l'on proposait d'avertir au collage et
à l'import plutôt que de relever la borne : « Oui ». Rien ne change dans le modèle ni sur le serveur.

## A1528 — Les colonnes au-delà de 12 se disent, partout où elles se perdaient

**Décision.** `MD_MAX_TCOLS` reste à 12. Une phrase unique (`mdTblLargeTxt`) : « △ tableau de 14 colonnes : seules les
12 premières s'affichent », en ambre (règle 8 : on risque de se tromper).
- **Collage** : une pastille dans « Texte collé », avant tout choix ; un message quand du Markdown est collé tel quel, sans
  fenêtre.
- **Import** : sur la rangée de l'atelier, comme le texte trop long (A754) ; dans le message d'une page versée dans le
  protocole ouvert (`notionVerse`).
- **Relecture** : un point « Tableau de 14 colonnes » (`k:'tcol'`), qui reste tant que le tableau est trop large. Il compte
  donc aussi les protocoles déjà écrits.
- **Grille** : elle ne tient que 12 colonnes, et « Mettre à jour » retire les autres du texte ; elle le dit en tête.

**Le texte garde tout.** Le collage d'un tableau HTML coupait à 12 dès l'insertion : rien ne restait à partager en deux. Il
écrit maintenant toutes les colonnes remplies. Une case fusionnée sur plus de 12 colonnes compte sa vraie largeur (100 au
plus) : bornée à 12, elle décalait la suite de la ligne, le défaut d'A1527.

**Ce qui compte.** Les colonnes jusqu'à la dernière REMPLIE : un tableur ajoute des colonnes vides, elles ne déclenchent
rien. Un bloc de code n'est pas un tableau.

**Forme écartée.** Relever la borne (choix de l'auteur).

**Reste connu.** Déplacer une image dans une case, ou l'en sortir, sans ouvrir la grille (`mdTblPlace`, `mdTblCellAdd`,
`mdTblCellOte`, `mdTblSortir`) réécrit le tableau à 12 colonnes sans nouvel avertissement ; la relecture l'a dit avant.

**Noms touchés.** `mdCellsAll`, `mdCells`, `mdTblLarges`, `mdTblLargeTxt`, `mdLint`, `mdFromHtml` (`grille`),
`mdPasteOpen`, `mdTblOpen` (`_mdTw.large`), `notionVerse`, atelier (`r.tcol`).

**Témoins.** `tests.html`, groupe « A1528 » (8 contrôles) ; `audit-doctrine`, section « A1528 » (7 contrôles, à 1 280 et
390 px : vrai collage, relecture, grille, Markdown collé, page versée, rangée de l'atelier).
