# Lot natif 7 — l'import et l'export (A2007)

## A2007 — Le fichier de la PWA, lu et écrit par l'app native ; l'atelier d'import

**Ce qui est décidé.**

1. **Un seul fichier pour les deux apps.** L'app native écrit l'enveloppe de la PWA (`{version: 3, origin, categories,
   fiches, protocols}`, contenu au modèle v4), seule en `.json` ou dans le `.zip` « avec documents » (`donnees.json` +
   `documents/<id>.pdf` + `videos/<id>.<ext>`). Les aides ET les protocoles (leur texte, leurs images, leurs PDF et
   leurs vidéos) : la lecture complète d'un protocole vient au lot 5, mais rien de ce qu'il porte ne se perd en route. Une aide exportée d'une app s'importe dans l'autre ; rien ne change au format (règle 12 non
   engagée).
2. **Les règles sont comparées à la PWA.** `exportLeger`, `normalizeImport`, `stripJsonFences`, `spaceTag` et `catSlug`
   sont rejoués par `natif/outils/vecteurs-echange.mjs` (`EchangeTests`) ; `zipBuild` produit les MÊMES octets que la
   PWA (`ZipTests`, vecteur de la PWA). La lecture d'archive garde toutes les bornes de `zipParse` (1 000 entrées,
   64 Mo par entrée, 256 Mo cumulés et partagés, en-tête local consommé une fois, CRC vérifié) et lit le DEFLATE d'un
   `.zip` refait à la main par un décodeur en Swift pur (`Inflate`, sans dépendance, testé sous Linux).
3. **L'espace de l'app native est celui de la PWA sans compte** (`spaceTag('')`) jusqu'au compte (lot 8) : un fichier
   venu d'ailleurs reçoit des identifiants neufs (J191) ; un fichier du même espace garde les siens, et le doublon se
   dit (A709).
4. **Export.** « Exporter… » dans le menu ⋯ d'une aide (A964) et d'un protocole (A1120), dans la barre de sélection des Bibliothèques (A392, les éléments cochés) et « Exporter mes données » dans Moi › Données (A990). Dès
   qu'il y a une image ou un document, la question « Avec · Sans les fichiers joints » compte ce qu'il y a (A751) ;
   « Sans » allège vraiment (images, documents, vidéos, et dans le texte les lignes d'image ou de vidéo et les liens vers
   un PDF — `texteLeger`, comparé à la PWA). Le fichier part par le panneau d'enregistrement du système ; il est nommé au jour LOCAL
   (A1105). Un document pas encore sur l'appareil est compté et dit.
5. **Import.** « ＋ Créer › Importer un fichier… » (A1012) et Moi › Données. Le fichier est LU sans rien écrire
   (`Echange.lire` : refus nommés « illisible · pas un export de l'application · ni aide ni protocole », IMP_ERR), puis
   l'ATELIER (A129) : une rangée par aide puis par protocole, cochée d'office, son état et sa catégorie, « △ Déjà sur l'appareil » pour un
   doublon ; la catégorie se change par rangée (« Celle du fichier », une catégorie de l'appareil, aucune — A159 réduit
   à l'appareil). « Garder les deux · Remplacer les existantes » se choisit dans l'atelier, avant l'écriture.
   « Fusionner · Remplacer votre bibliothèque » n'est demandé que pour plusieurs éléments vers une bibliothèque qui
   n'est pas vide (A1106) ; « Remplacer » met les aides à la corbeille (A1170 : elles s'y reprennent). L'état entrant est
   gardé (A129), un fichier n'apporte jamais de suppression (A669), la catégorie du fichier est retrouvée par son NOM
   (J199). Le compte rendu dit ce qui n'est pas entré (A660).
6. **Les documents PDF et les vidéos d'un .zip** sont gardés sur l'appareil (`documents/<id>.pdf`, ≤ 15 Mo, signature
   `%PDF-` ; `videos/<id>`, ≤ 30 Mo, nature lue aux octets, `vidKind`) en attendant la visionneuse et le lecteur (lot 5),
   sous un identifiant neuf quand le fichier vient d'ailleurs, et les liens du texte suivent (`importAtts`, `importVids`,
   `attRelink`) ; une vidéo qui n'entre pas laisse « *[Vidéo absente du fichier]* » à sa place (`vidRetire`).

**Pas encore.** L'import Notion (avec l'éditeur de protocole, lot 6), verser un protocole importé dans un protocole
existant (A611), plusieurs fichiers dans un même atelier (A1007), la compression
proposée au-delà de 10 Mo d'images (A759), « Créer › avec une IA » (lot 10).

Témoins : `ZipTests`, `EchangeTests` (noyau, sous Linux, contre la PWA).
