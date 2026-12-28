# Lot natif 7 — l'import et l'export (A2007)

## A2007 — Le fichier de la PWA, lu et écrit par l'app native ; l'atelier d'import

**Ce qui est décidé.**

1. **Un seul fichier pour les deux apps.** L'app native écrit l'enveloppe de la PWA (`{version: 3, origin, categories,
   fiches}`, contenu au modèle v4), seule en `.json` ou dans le `.zip` « avec documents » (`donnees.json` +
   `documents/<id>.pdf`). Une aide exportée d'une app s'importe dans l'autre ; rien ne change au format (règle 12 non
   engagée).
2. **Les règles sont comparées à la PWA.** `exportLeger`, `normalizeImport`, `stripJsonFences`, `spaceTag` et `catSlug`
   sont rejoués par `natif/outils/vecteurs-echange.mjs` (`EchangeTests`) ; `zipBuild` produit les MÊMES octets que la
   PWA (`ZipTests`, vecteur de la PWA). La lecture d'archive garde toutes les bornes de `zipParse` (1 000 entrées,
   64 Mo par entrée, 256 Mo cumulés et partagés, en-tête local consommé une fois, CRC vérifié) et lit le DEFLATE d'un
   `.zip` refait à la main par un décodeur en Swift pur (`Inflate`, sans dépendance, testé sous Linux).
3. **L'espace de l'app native est celui de la PWA sans compte** (`spaceTag('')`) jusqu'au compte (lot 8) : un fichier
   venu d'ailleurs reçoit des identifiants neufs (J191) ; un fichier du même espace garde les siens, et le doublon se
   dit (A709).
4. **Export.** « Exporter… » dans le menu ⋯ d'une aide (A964), dans la barre de sélection des Bibliothèques (A392, les aides cochées) et « Exporter mes données » dans Moi › Données (A990). Dès
   qu'il y a une image ou un document, la question « Avec · Sans les fichiers joints » compte ce qu'il y a (A751) ;
   « Sans » allège vraiment. Le fichier part par le panneau d'enregistrement du système ; il est nommé au jour LOCAL
   (A1105). Un document pas encore sur l'appareil est compté et dit.
5. **Import.** « ＋ Créer › Importer un fichier… » (A1012) et Moi › Données. Le fichier est LU sans rien écrire
   (`Echange.lire` : refus nommés « illisible · pas un export de l'application · ni aide ni protocole », IMP_ERR), puis
   l'ATELIER (A129) : une rangée par aide, cochée d'office, son état et sa catégorie, « △ Déjà sur l'appareil » pour un
   doublon ; la catégorie se change par rangée (« Celle du fichier », une catégorie de l'appareil, aucune — A159 réduit
   à l'appareil). « Garder les deux · Remplacer les existantes » se choisit dans l'atelier, avant l'écriture.
   « Fusionner · Remplacer votre bibliothèque » n'est demandé que pour plusieurs éléments vers une bibliothèque qui
   n'est pas vide (A1106) ; « Remplacer » met les aides à la corbeille (A1170 : elles s'y reprennent). L'état entrant est
   gardé (A129), un fichier n'apporte jamais de suppression (A669), la catégorie du fichier est retrouvée par son NOM
   (J199). Le compte rendu dit ce qui n'est pas entré (A660).
6. **Les documents PDF d'un .zip** sont gardés sur l'appareil (`documents/<id>.pdf`, ≤ 15 Mo, signature `%PDF-`) en
   attendant la visionneuse (lot 5), sous un identifiant neuf quand le fichier vient d'ailleurs (`importAtts`).

**Pas encore.** Les protocoles (les lots 5 et 6 les apportent : un fichier qui en porte le dit dans l'atelier, ils ne
sont pas écrits), l'import Notion (protocoles seulement), plusieurs fichiers dans un même atelier (A1007), la compression
proposée au-delà de 10 Mo d'images (A759), « Créer › avec une IA » (lot 10).

Témoins : `ZipTests`, `EchangeTests` (noyau, sous Linux, contre la PWA).
