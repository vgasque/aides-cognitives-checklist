# Lot natif 6 — l'éditeur de protocole, première passe (A2010)

## A2010 — Le Markdown de la PWA, ses gestes portés et comparés, l'aperçu de la lecture

**Ce qui est décidé.**

1. **Les gestes sont ceux de la PWA, portés dans le noyau et comparés.** `EditionMarkdown` (`AidesModele`) porte les
   fonctions pures de l'éditeur de protocole : `mdWrapSel` (entourer), `mdBlkType` (A1264, le type des lignes du
   curseur), `mdPrefixLines` (liste cochable, citation), `mdCalloutLines` (A844, l'encadré typé à la forme de GitHub),
   `mdListCont` et `mdListEnter` (A809, Entrée dans une liste ou un encadré, la sous-puce vide qui remonte), `mdListLvl`
   (⇤ ⇥, A809), `mdLineMove` et `mdOlFix` (⌥↑ ⌥↓, A1266), `mdTableAt` et `mdTableMd` (la grille d'un tableau, ses parts
   A786, sa colonne d'en-tête), `mdTblCw`, `mdTblLarges` et `mdTblLargeTxt` (A1528), `mdGrille` et `mdGrilleN` (A755),
   `mdLint`, `mdGrasSeul`, `mdTitreNiv` et `mdLintAll` (A459, A815, A821, A824), `mdLenTxt` (A754). Tout se compte en
   unités UTF-16 et suit `slice`, `lastIndexOf` et `split` de JavaScript, quirks compris. `natif/outils/vecteurs-md-edition.mjs`
   joue les poseurs dans un vrai `<textarea>` de la PWA (texte ET sélection d'après) et les fonctions pures directement ;
   `EditionMarkdownTests` les rejoue tous (42 gestes de champ, 27 niveaux et déplacements, 12 tableaux, 13 relectures…).
2. **L'éditeur natif écrit le Markdown, l'aperçu le rend au dessin de la lecture.** La barre de la PWA (A452) : B I S,
   surligné, puis « Titre », « Liste », ⇤ ⇥, « Encadré » (les quatre registres et leurs mots, A407), « Insérer » (image,
   vidéo, tableau, mise en grille, filet, lien vers un document, lien web), ⌥↑ ⌥↓ ; les raccourcis de la PWA au clavier
   (⌘B, ⌘I, ⌘⌥0-3, ⌘⇧8, ⌘⇧7). L'aperçu est `TexteRedigeVue`, la vue même de la lecture (A2009) : côte à côte quand la place
   le permet (l'établi d'A593), « Texte · Aperçu » au téléphone.
3. **Enregistrer comme l'éditeur d'aide (A2001)** : à la pause de frappe, rien sans titre ; « Terminé » écrit ; quitter un
   protocole neuf sans titre le demande. ↶ ↷ par points de reprise (un par geste, un par pause de frappe). Chaque
   écriture repasse par `migrateProtocol` (règle 5) — le texte est donc toujours borné à 50 000 caractères.
4. **Le pied dit le plafond et la relecture** : le compte paraît à 80 % du plafond, en ambre avec △ et des mots à 95 %, et
   au-delà dit combien de caractères ne seront pas enregistrés (A754) ; un tableau de plus de 12 colonnes le dit (A1528) ;
   « n remarques » ouvre la relecture — « Corriger » pose le correctif affiché, « Tout convertir en titres » et « Tout
   corriger l'écriture des doses » dès deux points (A824, protocole seulement). Jamais le contenu clinique (§ 2).
5. **Les médias.** Une image est réduite sur l'appareil comme dans l'éditeur d'aide (`Reduction`, A2005) et comptée au
   plafond du protocole, 20 Mo (`MAX_IMG_PROTO`, A1091) ; une vidéo (MP4, MOV, WebM, 30 Mo, 20 par protocole, A757) et un
   PDF (15 Mo, 10 par protocole) sont reconnus à leurs octets et gardés sur l'appareil (`joindreVideo`,
   `joindreDocument`). Le texte les cite (`img:`, `vid:`, `att:`) ; les images qu'il ne cite plus sont proposées au
   retrait dans le menu ⋯, jamais retirées d'office.
6. **Ouvrir, créer, supprimer.** « Modifier » en tête du menu ⋯ d'un protocole (A1001, A1120), « ＋ Créer › Protocole »
   (en brouillon, dans la catégorie ouverte, A725), « Supprimer… » à la corbeille (A1170), depuis la lecture et depuis
   l'éditeur.

**Écart assumé, à revoir avec l'auteur** : la PWA édite par défaut « en direct », bloc par bloc (le bloc ouvert, A813 à
A844, la poignée ⠿, la palette « / », A1267) ; cette première passe native n'offre que le Markdown entier avec son
aperçu — le mode que la PWA garde aussi. Le direct par blocs demande son propre lot, sur maquette.

**Pas encore** : la mise en forme en direct par blocs et le glisser-déposer (A1246, A1257) ; le collage de Word, Google
Docs ou d'une page web (`mdFromHtml`, A1527) et l'import Notion (A756, A758) ; largeur, alignement et légende d'un média
tirés sur l'aperçu (A785, A819) ; les versions précédentes d'un protocole (A1005) ; le Plan dans l'en-tête (A817) ; ⌘K.

**Écart voulu avec la PWA (31/12/2026, complète A2010).** Retirer l'italique d'un mot en gras et italique rend le gras :
`***mot***` devient `**mot**`. La PWA (`mdWrapSel`) ajoute un quatrième astérisque, et sur `**mot**` sélectionné avec ses
marques elle retire la moitié du gras ; elle n'a pas été modifiée. Témoin : `grasEtItaliqueSeRetirentChacun`.
