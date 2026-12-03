# Lot v6.5 — fragment F : importer plusieurs fichiers, le catalogue d'une seule bibliothèque (A1007-A1012)

> Fichier normatif (fragment du lot v6.5, à réunir par l'intégrateur). Les numéros A sont des adresses : ne jamais
> renuméroter. Plage attribuée à ce fragment : A1007 à A1014 — **A1013 et A1014 ne sont pas attribués**.

**Origine.** Audit d'interface de la v6.4.0 (23 planches, validées en bloc par l'auteur le 03/12/2026), planches
**15 — « Importer plusieurs fichiers »** et **11 — « Bibliothèques, avec une seule bibliothèque »**. Chaque « avant »
est une mesure de l'audit ; les « après » ont été construits puis confrontés au dessin (téléphone 390 × 844, bureau
1280 × 800).

## A1007 — Plusieurs fichiers choisis d'un geste ouvrent UN seul atelier d'import (renverse A225)

**Le constat (planche 15, mesuré).** Trois fichiers choisis ensemble = trois ateliers l'un après l'autre (« fichier
1/3 », « 2/3 », « 3/3 ») et trois fois « Importer cet élément ». Chaque atelier montrait neuf commandes pour une seule
rangée, dont « Tout cocher », « 1 / 1 coché » et « Tout décocher ».

**Ce qui est renversé.** A225 (lot v5.16) : « l'import de données accepte plusieurs fichiers, en FILE, jamais en
parallèle ». Son argument — la destination, la fusion et les doublons se règlent PAR import — ne tient plus depuis que
l'atelier porte une destination PAR RANGÉE (A159-A169, A753) : elle se règle dans une seule liste.

**Décision.**
- `readImportFiles(files)` est la porte des deux gestes (dialogue « Créer », dépôt sur la bibliothèque). Un seul
  fichier : `readImportFile`, le chemin d'avant, au mot près. Plusieurs : tous les fichiers sont **lus d'abord**
  (`_importParse` : rien n'est écrit, rien n'est demandé), puis **un** atelier, puis **une** écriture (`_importLots`).
- `_importRead` est scindée en `_importParse(buf, ia)` — qui rend un **lot** `{imp, zipAtts, zipVids, notion,
  sameSpace, avis}` ou `{err}` — et `_importLots(lots, lbl, multi)`. Chaque élément garde **son lot** tout au long du
  parcours (`srcF`/`srcP`, puis `F.lot`/`P.lot`, filtrés dans le même passage que la destination — même raison
  qu'A159) : c'est le lot qui dit si les identifiants sont conservés (même espace, A709), comment le fichier nomme ses
  catégories (`L.cats`, table `catMap` indexée par bibliothèque, FICHIER et id source), et d'où viennent les documents
  PDF (`L.zipAtts`, `L.remap` — A669 par fichier) et les vidéos (`L.zipVids`).
- Toute donnée entrante passe toujours par `migrate()` / `migrateProtocol()` / `sanitizeCats()` (règle 5) : les points
  d'entrée n'ont pas bougé, seul leur appelant est partagé.
- **L'atelier** : titre « Importer · n fichiers » ; une rangée par élément, **le fichier d'origine en petit** en fin
  de sous-ligne (`.imp-src`) ; destination et catégorie par rangée, inchangées ; **un** bouton « Importer n éléments »
  (« Importer cet élément » pour un seul ; l'article de « Importer les n éléments » est retiré, comme sur le dessin).
- **« Tout cocher » et le compte n'apparaissent qu'à partir de deux rangées** : à une seule, la case maîtresse, « 1 / 1
  coché » et le bandeau « Ranger … dans » (qui redisait les deux pastilles de la rangée) sont retirés (`#impModal.imp-une`).
  Dans un groupe (« Aides », « Protocoles »), le compte « · k sur n » et le lien « Tout cocher / décocher » n'existent
  de même qu'à partir de deux rangées dans le groupe : l'en-tête d'un groupe d'une rangée dit « Aide » ou « Protocole ».
- **Ce qui n'a pas pu être lu se dit DANS l'atelier** (« Non lu : « x.json » (illisible) »), pas dans une notification
  que l'atelier recouvre ; un fichier illisible n'arrête pas les autres. Si aucun fichier n'est lisible, une seule
  notification les nomme tous. Les avis d'un export Notion (images introuvables, texte tronqué…) sont réunis en une
  notification, chaque avis précédé du nom de son fichier.

**Les cas que la file protégeait — ce qu'ils deviennent.**

| Cas | Dans la liste unique |
|---|---|
| Doublon d'un élément déjà présent (A130, A709) | Inchangé, mais décidé **par élément selon son fichier** : « ⟳ déjà présent » ne paraît que pour un fichier de ce même espace ; la question « Doublons » compte les éléments de tous les fichiers (`heurts`) ; « Remplacer » ne s'applique jamais à un élément venu d'un autre espace, même si son identifiant coïncide. |
| Le même élément dans deux fichiers (deux exports de la même bibliothèque) | A1008. |
| « Remplacer une bibliothèque » | **Gardé pour le fichier SEUL** : à plusieurs fichiers, on ajoute toujours (fusion), et l'atelier le dit dès qu'un des fichiers porte plus d'un élément (« pour remplacer une bibliothèque, importez son export seul »). « Remplacer le contenu d'une bibliothèque par ce que j'ai coché dans trois fichiers » n'est le geste de personne ; la file ne le proposait d'ailleurs jamais pour des fichiers d'un élément. C'est le seul cas renvoyé au fichier unique. |
| Archive .zip « avec documents », vidéos | Par lot : chaque élément retrouve les binaires de SON archive ; un document cité par plusieurs éléments du même fichier entre une fois (A669). |
| Images au-delà de 10 Mo (A759) | Par rangée, inchangé (`_impImgz` est indexé par rangée). |
| Notion (.md, .html, .zip) | Par lot ; « Dans : nouveau protocole / verser » reste par rangée (A611). |
| Fichier d'IA sans état (A660) | Inchangé : le drapeau est lu une fois à l'entrée et vaut pour les fichiers du geste. |
| Ouvrir l'élément importé (méthode IA) | Le dernier élément écrit, comme avant. |

**Formes écartées.** Aucune variante dessinée sur la planche. Écartées en construisant : un atelier par NATURE de
fichier (exports d'un côté, pages Notion de l'autre — deux « Importer » pour un geste) ; garder la file dès qu'un des
fichiers est une archive (la liste par lot suffit) ; proposer « Remplacer » sur l'union de plusieurs fichiers.

**Témoins.** `tests.html` (groupe A1008) ; `audit-doctrine`, section « A1007-A1008 » (trois fichiers par le vrai
`readImportFiles` : un atelier, le titre, le fichier d'origine sur chaque rangée, un seul « Importer 3 éléments »,
catégories de deux fichiers réconciliées ; un fichier seul : ni case maîtresse ni compte ; deux exports du même espace ;
un fichier illisible nommé) ; la section A753 suit (« Protocole » sans compte à une rangée), la section A638 aussi
(deux fichiers, puisque le bandeau ne paraît plus à une rangée).

**Trouvé en faisant suivre A638, et corrigé.** Le déroulant « Dans » est posé et borné sur sa hauteur « Nouveau » ; la
liste ne naît qu'au toucher de « Verser ». Dans une fenêtre basse (1280 × 600), sa tête COLLANTE — titre, deux cartes,
champ de recherche — occupait alors toute la hauteur bornée : la liste défilait dessous et aucune rangée ne pouvait se
voir. Le défaut dormait (l'ancienne hauteur de l'atelier faisait ouvrir le déroulant au-dessus, où il tenait de 5 px) ;
la nouvelle géométrie l'a montré. Quand la tête ne laisse pas la place d'une rangée, elle cesse de coller
(`.popmenu.tete-libre`) et la première rangée est amenée — le reste des déroulants n'est pas touché.

## A1008 — Le même élément dans deux fichiers choisis ensemble : les deux rangées se nomment, la plus récente seule part cochée

**Le constat.** La planche le dit elle-même : « ce que je n'ai pas vérifié : le cas des doublons et celui de deux
exports de bibliothèques entières, que la file protège aujourd'hui ». Dans la file, le second export rencontrait le
premier « déjà présent ». Dans une seule liste, les deux versions d'un même élément sont là ensemble, et rien ne les
reliait.

**Décision.** `impJumeaux(rows)` (pure, exportée au test) : pour deux rangées de même nature et de même identifiant
venues de **deux fichiers de ce même espace**, chacune nomme l'autre fichier — « ⟳ aussi dans « export-mardi.json » ·
plus ancien ici » (`.imp-twin`) — et **une seule part cochée : la plus récente** (`updatedAt` lu avant `migrate`, comme
A131 ; à horodatage égal ou absent, la première, et la rangée ne prétend alors rien sur l'âge). Cocher les deux reste
possible : la question « Doublons » (A130) les compte alors et décide — « Remplacer les existants » (la dernière
écrite l'emporte) ou « Garder les deux ».

Ne vaut pas pour des fichiers venus d'un autre espace (leurs identifiants sont régénérés : rien ne s'écrase, deux
copies entrent, et les deux rangées se voient avec leur fichier), ni pour deux fois le même identifiant dans UN
fichier (comportement d'avant).

**Formes écartées.** Décocher sans le dire ; refuser d'importer deux exports ensemble ; trancher en silence à
l'écriture.

## A1009 — Catalogue au bureau, une seule bibliothèque : la colonne des bibliothèques disparaît (amende A935, A730, A602)

**Le constat (planche 11, mesuré).** Au bureau, trois colonnes pour deux aides ; « Perso » écrit trois fois (colonne
« Votre bibliothèque », titre de la colonne des catégories, titre de la liste) ; 24 commandes à l'écran.

**Décision.** En volets (`renderCatalogueVolets`), quand il n'y a qu'une bibliothèque :
- le volet 1 n'est plus rendu ; il reste **deux volets** (`.ctg-volets.une`, 240 px + la liste), à toute largeur de la
  colonne gauche — sous 1200 px effectifs les catégories n'ont plus de bibliothèque sous laquelle se déplier, le volet
  reste (`html.zw1200 .ctg-volets.une .ctg-v2`) ;
- le volet des catégories est titré du nom de la bibliothèque, **écrit là, une fois**, puis « vous seul · 2 »
  (`.ctg-v2s`) ; sa carte porte « Tout · n » en tête (la seule façon de revenir d'une catégorie maintenant que la
  rangée de la bibliothèque n'existe plus), les catégories, puis **« Gérer… »** (`ctgGererRow`) ;
- « Gérer… » ouvre ce qu'il y a à gérer : les catégories (toujours le cas de « Perso »), ou la bibliothèque ; les deux
  (bibliothèque partagée dont on est administrateur) : un déroulant sous la rangée (`data-ctgger`). Mêmes portes, aux
  mêmes personnes qu'A730 ; le nom accessible dit ce qui s'ouvre ;
- « Partager avec une équipe… » (`ctgRacineGestion`) suit la carte, puisque le volet qui la portait a disparu ;
- la liste n'a **plus de titre visible** (un `h2` reste dans le plan du document) : ses filtres et « Sélectionner »
  tiennent la rangée de tête (`.ctg-th1`). Dans une catégorie, le titre est le nom de la catégorie et la sous-ligne ne
  redit plus la bibliothèque.

Dès qu'une deuxième bibliothèque arrive, les trois volets reviennent — rien n'est retenu. Le téléphone n'est pas
touché par cette décision (sa liste était déjà celle d'A935).

**Amende** A935 (qui gardait la colonne en la réduisant à une rangée), A730 (les portes de gestion sous les catégories :
elles y restent, en une rangée « Gérer… » dans la carte), A602 (trois volets ≥ 1200 px).

**Les catégories vides.** Le troisième point de la planche (« les catégories vides ne sont pas listées tant qu'on ne
les utilise pas ; elles restent proposées à la création ») était **déjà tenu** dans le catalogue (`ctgCatRows` ne rend
qu'une catégorie qui a des éléments, ou la courante — A606) et dans le filtre « Catégorie » (construit sur les éléments
visibles) ; elles restent proposées à la création, à l'import et dans « Gérer les catégories » (la capture « 8
catégories, 6 vides » de la planche est cette fenêtre de gestion, hors de ce fragment). Vérifié, rien à changer.

**Écart avec le dessin, voulu.** Les rangées de catégorie gardent « n à relire » sous le nom (A933) et « Tout » porte
l'icône de liste (alignement avec les pastilles) ; le dessin, schématique, ne les montre pas.

**Témoins.** `audit-doctrine` : sections A935 et A489 mises à jour (deux volets, « Perso » une fois en tête de la
colonne des catégories, « Tout » en tête de la carte, plus de filtre « Catégorie » en volets), section « A1009-A1011 ».

## A1010 — En volets avec une seule bibliothèque, le filtre « Catégorie » disparaît : la colonne le fait

**Le constat (mesuré).** Au bureau, la colonne des catégories et le filtre « Catégorie ⌄ » étaient visibles ensemble.

**Décision.** `ctgFiltresHtml(sansLib, sansCat)` : en volets et avec une seule bibliothèque, la pastille « Catégorie »
n'est pas rendue ; `state.ctf.cat` y est vidé (une valeur posée au téléphone ne filtre pas en silence une fois l'écran
élargi). Au téléphone, où il n'y a pas de colonne, le filtre reste. Avec plusieurs bibliothèques, « Tout » garde son
filtre « Catégorie » : il porte sur toutes les bibliothèques à la fois, ce que la colonne (les catégories d'UNE
bibliothèque) ne fait pas.

## A1011 — « À relire » et « Avec des tâches » quittent « Type » : deux états cochables (amende A601, A613)

**Le constat (mesuré).** Le filtre « Type » proposait Tout, Aides, Protocoles, À relire, Avec des tâches : deux natures
(un type, un état) dans une liste à choix unique — on ne pouvait pas demander « les protocoles à relire ».

**Décision.**
- `CTG_TYPES` ne porte plus que les types : « Aides et protocoles », « Aides », « Protocoles ». La pastille **dit ce
  qu'elle montre** (« Aides et protocoles ⌄ » au lieu de « Type ⌄ », comme sur le dessin) ; elle ne prend le bleu que
  lorsqu'elle restreint.
- `CTG_ETATS` : « À relire » et « Avec des tâches » sont des **pastilles cochables** (`.ctg-e`, `aria-pressed`,
  `state.ctf.rev` / `.todo`), cumulables entre elles et avec le type. Cochée : une coche et le bleu d'action (jamais la
  couleur seule, règle 8) ; chacune porte son compte. Une pastille d'état **ne paraît que si elle a des éléments** dans
  ce qu'on regarde, ou si elle est cochée (on doit pouvoir la décocher).
- « Tout effacer » les décoche ; un état coché vaut contexte de recherche comme avant (`srchCtx`, clé `e:`).
- Vaut partout où ces filtres existent : « Tout » (plusieurs bibliothèques), la liste de la bibliothèque unique,
  téléphone et bureau.

**Écart avec le dessin, dit.** Le dessin ne montre que deux pastilles (« Aides et protocoles ⌄ », « A → Z ⌄ ») ; le
texte de la planche demande des « états cochables » sans les dessiner. Sur une installation neuve, les deux aides
d'exemple sont « à relire » : la pastille « À relire 2 » paraît donc à côté du tri. « Avec des tâches » ne paraît
qu'à la première tâche.

**Formes écartées.** Les états comme cases DANS le menu du type (un menu à choix unique et à cases mêlés ; deux
touchers pour cocher) ; une troisième pastille « État ⌄ » ouvrant un menu de deux cases ; des pastilles d'état toujours
présentes (« Avec des tâches 0 » sur chaque écran).

## A1012 — La porte du dialogue « Créer » dit ce qu'elle accepte : « Importer un fichier »

**Le constat (mesuré).** La porte s'appelait « Importer un fichier (.json ou .zip) » ; l'écran suivant accepte
« .json · .zip · .md · .html (Notion) », et un `.md` s'importe bien.

**Décision.** La porte s'appelle « Importer un fichier ». La liste des formats vit à UN endroit, la zone de dépôt de
l'écran suivant (`UP_KINDS.data`, la même table que la signature vérifiée) ; la note de cet écran dit aussi les pages
Markdown et les exports Notion, et que plusieurs fichiers s'ouvrent dans une seule liste. `README.md` suit. La note
finale de l'écran des méthodes du dialogue « Créer » n'est pas touchée (autre fragment du lot).

## Notes de version

- **Importer plusieurs fichiers d'un geste ouvre un seul atelier** : une rangée par élément, avec son fichier
  d'origine en petit, sa bibliothèque et sa catégorie ; un seul « Importer n éléments ». Avant : un atelier par
  fichier, l'un après l'autre.
- Un fichier illisible parmi plusieurs n'arrête pas les autres : il est nommé dans l'atelier.
- Le même élément présent dans deux fichiers choisis ensemble (deux exports de la même bibliothèque) : les deux
  rangées se nomment, seule la plus récente part cochée.
- « Remplacer une bibliothèque » n'est proposé que pour un fichier importé seul ; à plusieurs fichiers, les éléments
  s'ajoutent toujours, et l'atelier le dit.
- Avec une seule rangée, l'atelier n'affiche plus « Tout cocher », le compte ni le bandeau « Ranger dans ».
- Dans « Créer », la porte s'appelle « Importer un fichier » (elle acceptait déjà les pages Markdown et les exports
  Notion).
- **Bibliothèques, avec une seule bibliothèque, sur tablette en paysage et ordinateur** : deux colonnes au lieu de
  trois ; le nom de la bibliothèque est écrit une fois, en tête de ses catégories ; « Tout » en tête de la liste des
  catégories ; « Gérer… » en bas.
- Le filtre « Catégorie » disparaît là où la colonne des catégories est à l'écran.
- « À relire » et « Avec des tâches » ne sont plus des « types » : ce sont deux pastilles à cocher, qui se combinent
  avec « Aides » ou « Protocoles ». La pastille du type dit ce qu'elle montre (« Aides et protocoles »).
- Rien à faire sur le serveur ; aucune donnée ne change de forme.

## Carte par sujet

Lignes à ajouter à la carte d'`AGENTS.md` :

- **Import, export, entrées de fichier** : A1007 (plusieurs fichiers = un atelier, renverse A225 : `readImportFiles`,
  `_importParse`, `_importLots`, lot par élément `srcF`/`srcP`/`F.lot`, `L.cats`, `L.remap`, `heurts`, `IMP_ERR`,
  `.imp-src`, `#impModal.imp-une` ; « Remplacer » pour un fichier seul), A1008 (`impJumeaux`, `IMP_TWIN`, `r.twin`,
  `r.off`, `.imp-twin`), A1012 (porte « Importer un fichier »).
- **Accueil, colonne gauche, sélection, filtres, collections** : A1009 (une seule bibliothèque en volets : deux
  colonnes, `.ctg-volets.une`, `.ctg-v2s`, `.ctg-th1`, `ctgGererRow`, `data-ctgger` — amende A935, A730, A602), A1010
  (`ctgFiltresHtml(sansLib, sansCat)`), A1011 (`CTG_TYPES` à trois types, `CTG_ETATS`, `ctgEtatOn`, `ctgEtatsHtml`,
  `state.ctf.rev` / `.todo`, `data-ctge`, `.ctg-e`, `.ctg-en` — amende A601, A613).
- **Outillage, garde-fous, audits** : A1007 (`tests.html` : `impJumeaux` ; `audit-doctrine` : sections
  « A1007-A1008 » et « A1009-A1011 »).
