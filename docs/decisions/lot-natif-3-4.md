# Lot natif 3.4 — l'onglet « Suivi » et la recherche en tête de l'accueil

## A1537 — L'app native a les quatre lieux de la PWA : Accueil, Bibliothèque, Suivi, Moi

**Constat.** L'app native avait un onglet « Recherche » (rôle `.search` d'iOS) à la place de « Suivi ». La PWA a
quatre lieux (A985) et sa recherche est un vrai champ en tête de l'accueil (A988). La direction A (A1535) demande les
écrans de la PWA, avec iOS seulement pour les menus, les gestes et les réglages.

**Décision.**
- L'onglet « Recherche » est retiré, et `RechercheView` purgée. La recherche se fait dans le champ en tête de
  l'accueil, qui existait déjà, avec les mêmes règles (A735, A739).
- L'onglet « Suivi » (`SuiviView`) dessine « À faire » comme la PWA (A851). En tête, « △ En retard ou échu » réunit
  les tâches dont l'échéance est passée et les éléments validés à revalider (`Bibliotheque.aRevalider`, avec
  `Revision.aReverifier`, A698, A1111). Suivent « D’abord » et « Ensuite », puis « Plus tard » et « Fait », repliés
  (le titre du groupe est le bouton, « Afficher » ou « Masquer »).
  Le texte d'une rangée ouvre l'élément. La case coche la tâche. Le crayon ouvre sa feuille. Un appui long propose
  de la supprimer.
- Le modèle est celui de la PWA (`aid_followups`, `sanitizeSuiviItem`) : `ElementSuivi` garde
  `{id, ent, k, lib, body, author, at, t:{type, ref, refTxt, prio, due, done, by}}`. Il est relu par `Suivi.lire`
  (clés interdites écartées, doublons retirés, priorité bornée de 1 à 3, échéance « AAAA-MM-JJ » ou vide) et rangé
  par `Suivi.ordre` (`suiviOrd`). Il est gardé localement dans `suivi.json`. Une tâche ne s'ajoute qu'à un élément
  qui existe. Celle d'un élément supprimé ne s'affiche plus.
- « Ajouter une tâche… » se trouve dans le menu ⋯ d'une aide et d'un protocole. Sa feuille (`FeuilleTache`) demande
  le type, le texte (avec « Avec quoi ? » pour une fusion ou une confrontation), la priorité et l'échéance.

**Ce qui reste.** Les notes, la portée « pour l'équipe » et le partage passent par la synchro (lot 8). La Veille et
« Apprendre » viendront au lot 10. L'onglet Suivi n'a donc pas encore de segmenté.

**Vérifié.** Les tests `SuiviTests` passent : la forme et ses garde-fous, l'ordre « À faire » et l'aller-retour
disque. La syntaxe SwiftUI a été vérifiée. La compilation et les captures se font sur le Mac.
