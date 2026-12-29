# Lot natif 1 — La bibliothèque complète, en natif

## A1531 — La bibliothèque de l'app native : les règles de la PWA portées et vérifiées contre elle, l'écran dessiné par le système

**Contexte.** Lot 1 du plan natif (`natif/PLAN.md`, A1529) : catégories, collections, Accès direct, recherche par
pertinence, tris et filtres, sélection multiple, corbeille.

**Décision.**

1. **Les règles vivent dans le noyau, pas dans les écrans.** Un module `AidesBibliotheque` (dans `natif/AidesKit`,
   compilé et testé sous Linux) porte, nom pour nom : `txNorm`/`txNorm1` (`Texte`), `qTerms`, `qStems`, `qHit`,
   `hayMatch`, `hayPlus`, `ficheHaystack` et `ficheSnipPlus`, `qScore`, `spellFix` à deux vocabulaires,
   `searchSnippet` et `markQTerms` (`Recherche`) ; `sanitizeColls`, les épingles et leurs deux refus, `sanitizeUsage`,
   `mergeUsage`, `bumpUsage`, `frecencyScore` (`Rangement`) ; `trashJc`, `trashLeft` et la phrase « supprimé … ·
   effacé dans n jours » (`Corbeille`) ; `staleDate` au calendrier et « À traiter » (`Revision`) ; `homeCmp` et
   `homeScope` (`Catalogue`). Le magasin local (`Bibliotheque`, observable) y est aussi : il tient l'état et l'écrit,
   les règles restent pures.
2. **Vérifié contre la PWA elle-même, pas contre une relecture.** `natif/outils/vecteurs-pwa.mjs` ouvre
   `index.html?__actest` dans Chromium, appelle les fonctions de la PWA sur des entrées choisies (accents, ligatures,
   élisions, fautes de frappe, unités collées, trait d'union, dates de validation, changement d'heure) et écrit leurs
   sorties dans `vecteurs-pwa.json` ; les tests Swift exigent les mêmes à l'octet — meules, scores, corrections,
   extraits, collections, usages, phrase de la corbeille. Un changement de ces règles dans la PWA se reporte en
   régénérant le fichier : un test rouge dit ce qui a divergé.
3. **Quatre lieux, dessinés par le système** : Accueil (sessions, Accès direct, collections gardées en tête, récents —
   un lanceur sans bandeau, A606, A908, A911), Bibliothèque (groupée par catégorie, filtres dits, tri, sélection
   multiple native), Recherche (l'onglet de recherche du système, portées Tout · Aides · Protocoles, la correction
   dite « Aucun résultat pour … · affiché : … ») et Moi (collections, catégories, corbeille). `TabView` en
   `sidebarAdaptable` : barre d'onglets sur iPhone, barre latérale sur iPad et Mac. Les gestes d'un élément sont les
   menus contextuels et les glissements du système, jamais une barre dessinée à la main. Le Suivi arrive avec la
   synchro (lot 8).
4. **Une couleur n'est jamais seule**, comme dans la PWA : la catégorie porte sa teinte ET son nom, l'échéance de
   revérification son △ et « À revérifier » (ambre), la session en cours son point et son mot (vert), « À relire » et
   « Brouillon » restent du texte gris (A933). L'extrait d'une recherche met les termes en relief par la graisse seule.
5. **La corbeille suit A1170 sans compte** : supprimer met une date de suppression (l'élément sort de l'Accès direct,
   des récents et des collections montrées), la question nomme l'élément et dit la durée ; « Restaurer » repasse la
   ligne par la migration (règle 5) ; au lancement, ce qui a passé sa durée part. Avec la synchro, « supprimer
   définitivement » enverra une tombe vide, comme la PWA.
6. **Le type `Collection` de la PWA s'appelle `CollectionPerso` en Swift** : `Collection` est un protocole de la
   bibliothèque standard, et un type du même nom rendrait le nom ambigu dans tout module qui importe les deux.

**Reste hors de ce lot** : le mini-Markdown complet d'un protocole (lot 5 ; la lecture montre ici le texte sans
balises, le gras gardé), la catégorie par bibliothèque partagée et ses droits (lot 8), la recherche dans les PDF
(lot 6).

**Vérifié** : le noyau, magasin compris, sous Linux (55 tests verts) ; l'interface **compilée** par Xcode 27 sur un Mac
de GitHub (archives non signées iPhone · iPad · Watch et Mac, sans erreur, PR 297, 26/12/2026). **Non vérifié** :
l'app n'a encore été lancée sur aucun appareil.

## A2027 — L'onglet Bibliothèque, bibliothèque par bibliothèque (29/12/2026)
Signalé par V sur iPhone (TestFlight) : l'onglet montrait une seule liste à plat, là où la PWA montre ses bibliothèques
(`renderCatalogue`, `renderCatalogueVolets`). Repris de la PWA :
- **Une seule bibliothèque** (aucun compte, ou aucune bibliothèque partagée) : sa liste, titrée « Bibliothèque », comme
  avant (A935, A1121).
- **Plusieurs, au téléphone et sous 900 pt de large** (A1072) : un parcours. La racine « Bibliothèques » donne « Tout »,
  puis « Vos bibliothèques » (Perso, puis chaque bibliothèque partagée par nom, vides comprises, avec « vous seul » ou
  « partagée · rôle », le compte et « n à traiter »). Une bibliothèque montre ses catégories (`ctgCatRows` : une
  catégorie vide n'y est pas, « Sans catégorie » à la fin), « Tous ses éléments », puis « Gérer les catégories » si l'on y
  écrit. Une catégorie mène à sa liste. Le retour est celui du système.
- **Au-delà de 900 pt** (iPad couché, iPad 13 pouces debout, Mac) : des volets (A602). La colonne des bibliothèques, la
  bibliothèque choisie dépliée sur ses catégories, la liste à côté ; une seule bibliothèque, la colonne de ses
  catégories, titrée de son nom, « Tout » en tête (A1009).
- « Tout » de plusieurs bibliothèques a la puce « Bibliothèque » (`ctgFiltresHtml`) ; dans une bibliothèque, la puce
  « Catégorie » ne propose que les siennes. « Créer » range dans la bibliothèque ouverte si l'on peut y écrire (A725) ;
  « Gérer les catégories » gère celles de la bibliothèque ouverte, et en crée dans la bibliothèque.
- Noyau : `Filtre.bibliotheque` ("" = Perso), `Catalogue.groupes(partagees:)` (`bibGroups`), `Catalogue.categories(de:)`
  (`ctgCatRows`) ; « Sans catégorie » d'une bibliothèque compte aussi un élément rangé dans une catégorie d'un autre
  espace, et le filtre le montre (la rangée et la liste disent le même nombre).

**Essais** : `parBibliotheque` (noyau) ; `testLaBibliothequeParBibliotheque` (interface, bibliothèque partagée posée sans
serveur par `-essaiPartagee`, simulateur seulement). **Pas fait** : « Gérer la bibliothèque » (membres, invitations,
lot 11) ; la file des éléments d'une bibliothèque qu'on ne connaît plus (`bibGroups`, « Bibliothèque partagée »). Elle
part de l'appareil (A2026), sauf une modification jamais envoyée ou une session vive : celle-là reste, et ne paraît que
dans « Tout », sans groupe ni mot sur ce qu'elle est — à dire sur sa rangée dans un lot suivant.

**Relecture de faf0387** : « Créer » est caché dans une bibliothèque en lecture seule (comme sa page), et la catégorie du
lieu n'est passée que si elle est de l'espace où l'on crée (`Bibliotheque.categoriePourCreer`, essai
`laCategorieDUnElementCreeEstDeSonEspace`) — un lecteur créait dans Perso avec une catégorie de la bibliothèque. Un iPad
tourné sous ou au-dessus de 900 pt garde l'endroit où l'on était : les lieux du parcours sont tenus dans une pile
(`pile`, ouverte par `allerLieu`), recopiée dans le lieu des volets et inversement ; un élément ouvert par-dessus reste
ouvert tel quel.
