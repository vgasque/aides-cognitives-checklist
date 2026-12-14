# Lot v6.39 — L'éditeur de protocole, deuxième audit (A1261-A1268)

**Origine.** Demande de l'auteur, 14/12/2026 : « un audit utilisateur indépendant qui modifierait un protocole en mode
direct et en mode markdown (ergonomie, déplacer, supprimer, mise en forme, aller-retour d'un bloc à l'autre, enchaîner au
clavier…) ». L'audit a été mené sans relire celui du lot v6.37 (A1243-A1250). Il a été joué sous Chromium, avec de vraies
touches et de vrais clics. Il a relevé neuf constats, montrés en planches (artefact « Audit de l'éditeur de protocole,
deuxième passage »). L'auteur a validé les constats 2 à 9. Le constat 1 (⌘Z défait une lettre à la fois pendant la frappe)
reste une question : il n'est pas traité ici.

Le témoin durable est dans `audit-doctrine`, section « Éditeur · A1261-A1268 ». Les fonctions pures ont leurs tests dans
`tests.html` (`mdLineMove`).

## A1261 — Le Markdown entier se lit en graisse normale, dans la police de l'interface

**Constat (mesuré).** Le champ du Markdown (`#p-body`) et son calque demandaient IBM Plex Mono en graisse 400. La police
n'est embarquée qu'en 600 et 700 (`vendor/fonts/README.txt`), donc tout le texte s'affichait en demi-gras, et le gras
écrit et les titres s'y noyaient.

**Décision.** Le champ et son calque passent dans la police de l'interface (`--f-ui`), à `--t-item`, en graisse 400,
comme le bloc ouvert (A550). C'est la variante A des planches : aucun fichier de police n'est ajouté. Dans le calque, le
titre et le gras (`.hl-h`, `.hl-b`) se noircissent d'un trait (`-webkit-text-stroke:.45px`), jamais d'une graisse. En
police proportionnelle, une graisse élargit les glyphes et le curseur ne tomberait plus sous la lettre (même raison
qu'A814). Le code en ligne et les blocs de code gardent `--f-mono`.

**Forme écartée.** Variante B : embarquer Plex Mono en 400 (un cinquième fichier de police, 20 Ko environ). Une police à
chasse fixe ne sert pas un texte de prose. Elle demanderait aussi une décision explicite au sens de la règle 13.

## A1262 — Tab hors d'une liste termine le bloc et passe au suivant

**Constat (mesuré).** Dans un paragraphe ou un titre ouvert, Tab envoyait le focus à la poignée invisible du bloc
(`.mdb-grab`), et le bloc restait ouvert.

**Décision.** Hors d'une liste, Tab fait « Terminé » : le bloc se referme et le crayon du bloc suivant prend le focus.
⇧Tab fait de même vers le crayon du bloc précédent. Entrée sur un crayon ouvre son bloc (A1244). Dans une liste, Tab
garde son rôle (changer de niveau, A809). Sur un paragraphe qui suit une liste, Tab rattache le paragraphe sous la liste
(A1241). Le nouveau geste n'agit que si aucun de ces deux rôles n'a pris la touche (`defaultPrevented`).

## A1263 — ↑ ↓ franchissent le bord du bloc depuis la ligne vue, colonne gardée (amende A1244)

**Constat (mesuré).** Depuis le milieu de la première ligne d'un bloc ouvert, il fallait deux appuis sur ↑ pour passer
au bloc d'au-dessus. Le premier menait au début du bloc, et seul le second franchissait le bord. ↓ se comportait de même
sur la dernière ligne.

**Décision.** Le bord est la ligne affichée, pas le caractère. ↑ sur la première ligne vue du bloc (repli compris)
franchit le bord d'un seul appui, ↓ de même sur la dernière. Le curseur garde sa colonne : dans le bloc voisin, il se
pose sur le caractère de la ligne d'arrivée le plus proche de son abscisse. La colonne VISÉE survit aux franchissements successifs (`hopX`) : ↓ puis ↑ ramènent le curseur exactement où il était, même quand le bloc voisin, plus court ou d'autres glyphes, l'a posé un caractère à côté (*rectificatif* : la CI, dont le rendu des polices diffère, ramenait « Un|. » au lieu de « Un.| »). La mesure est faite par `mdCaretPts` : un
double du champ, un `<span>` par caractère, en une seule passe. Au-delà de 6 000 caractères, la mesure est sautée et la
règle d'A1244 s'applique (au tout début, à la toute fin). Les tableaux et les médias seuls restent sautés (A1258).

## A1264 — Le type d'un bloc au clavier ; « Texte » dans « Titre ▾ »

**Constat.** Aucune touche ne changeait le type d'un bloc. « Titre ▾ » n'offrait aucun moyen de rendre un titre au
texte : il fallait effacer les dièses à la main.

**Décision.** Les raccourcis de Google Docs et de Notion, dans le bloc ouvert comme dans le Markdown entier :

| Raccourci | Effet |
|---|---|
| ⌘⌥0 | texte |
| ⌘⌥1, ⌘⌥2, ⌘⌥3 | les trois titres |
| ⌘⇧8 | liste à puces |
| ⌘⇧7 | liste numérotée |

- **Conversion (`mdBlkType`).** Les marques de bloc tombent (titre, puce, numéro, case, citation), puis la nouvelle se
  pose : on n'obtient jamais « - ## titre ». Une liste reposée sur la même liste se défait (bascule). Le retrait d'une
  sous-liste est gardé.
- **Lecture de la touche.** Elle se lit sur `code`, parce qu'un clavier AZERTY tape les chiffres avec ⇧. Hors Mac,
  Ctrl+Alt est AltGr sur bien des claviers : le raccourci n'agit que si la touche rend le chiffre lui-même, jamais
  « @ » ou « } ».
- **Menu « Titre ▾ ».** Il gagne « Texte » en tête, coché sur un paragraphe (`mdMenuVal`).
- **Affichage des raccourcis.** « Titre ▾ » et « Liste ▾ » écrivent le raccourci au bout de chaque ligne, seulement là
  où il y a un clavier (`clavierFin`, comme A1250), en ⌘ sur Mac et en Ctrl+Alt ou Ctrl+Maj ailleurs (`kbdMod`).

## A1265 — Maj-clic ou ⌘-clic, un bloc étant ouvert : la sélection part du bloc ouvert

**Constat (mesuré).** Un bloc étant ouvert, Maj-clic sur un autre bloc ne sélectionnait que le bloc cliqué.

**Décision.** Le bloc ouvert se referme et entre dans la sélection. Maj-clic prend la plage qui va de lui au bloc cliqué,
comme depuis un curseur dans un traitement de texte. ⌘-clic prend les deux blocs. Refermer peut retirer un paragraphe
vide ou découper un collage, donc les blocs sont retrouvés par leur première ligne. Un paragraphe neuf encore vide
n'entre pas dans la sélection.

## A1266 — ⌥↑ ⌥↓ dans le Markdown entier

**Constat.** ⌥↑ et ⌥↓ déplacent le bloc ouvert en mise en forme en direct (A1244). Dans le Markdown entier, ils ne
faisaient rien.

**Décision.** Les lignes du curseur, ou de la sélection, changent de place avec leur voisine, comme dans les éditeurs de
code (`mdLineMove`, pure).

- Une puce part avec ses suites et ses sous-puces (`mdLiSpan`).
- Elle passe sa sœur, jamais sa mère ni une cousine. Au bord de sa liste, rien ne bouge : sortir une puce de sa liste est
  le geste du glisser (A1257).
- Les listes numérotées touchées se renumérotent (`mdOlFix`) et gardent leur premier numéro.
- L'écriture passe par `mdSplice`, sur la seule plage changée : ⌘Z natif la défait en un coup.

## A1267 — « / » au début d'un bloc vide : la grille des types, sous le bloc

**Constat.** Pour donner un type à un paragraphe neuf, il fallait passer par la poignée ou par les menus de la barre.

**Décision.** Le geste de Notion et de Craft :

- **Ouverture.** Taper « / » dans un bloc vide (le paragraphe d'Entrée compris) ouvre, dans le bloc et sous le champ, la
  grille des dix types de la poignée (A836), titrée « Changer ce bloc en… ». Elle ne s'ouvre qu'au début d'un bloc vide :
  « mg/kg » et « 1/2 » ne l'ouvrent jamais.
- **Clavier.** Ce qu'on tape après la barre filtre la grille (« ti » donne les deux titres ; « # », « ## » et « ### »
  visent un niveau). Entrée prend la pastille marquée, la première par défaut. ↑ ↓ ← → déplacent la marque. Échap ferme
  la grille et garde le texte tapé.
- **Choix.** Le bloc prend le modèle du type, et son mot à remplacer est sélectionné, comme pour « Ajouter dessous ».
  « Tableau » ouvre la grille du tableau. « Filet » se pose et referme le bloc. « Image » retire le bloc vide et ouvre le
  choix de fichier.
- **Tablette et téléphone.** La grille est toujours dans le bloc, jamais une feuille du bas : au téléphone, le clavier
  reste ouvert et le filtre marche. Toucher une pastille ne prend pas le focus. La grille passe à quatre colonnes sous
  `zw430`. Le « ＋ » de la barre du clavier reste le chemin le plus court au doigt (« / » demande deux touchers sur un
  clavier logiciel).

## A1268 — Dans l'aperçu d'un éditeur, le titre ramène au texte ; le chevron seul replie

**Constat (mesuré).** L'aperçu du Markdown promet « toucher un passage ramène au texte ». Toucher un titre repliait
pourtant sa section, et le texte ne bougeait pas.

**Décision.** Dans `#mdPreview`, un titre repliable devient deux boutons frères, jamais l'un dans l'autre :

- **Le titre (`.md-fgo`).** Il pose le curseur sur sa ligne (`mdGoLine`). Au survol, il se teinte du bleu d'action et
  dit « ↵ Aller au texte » (au pointeur fin seulement).
- **Le chevron (`.md-fchb`).** C'est un bouton de 32 px (règle 9), qui seul replie et porte `aria-expanded`.

En lecture, rien ne change : on tape le titre, sans viser un chevron.

## Témoins amendés

Deux témoins anciens d'`audit-doctrine` suivent les décisions qui les amendent :

- **A1244.** ↓ en fin de bloc arrivait « curseur au début » du bloc suivant. Avec A1263, la colonne est gardée : de
  « Un.| », ↓ mène à « Deu|x. », et ↑ ramène à « Un.| ».
- **A798 · A844.** « Titre ▾ » coche maintenant `p,h1,h2,h3`, avec « Texte » en tête (A1264).
