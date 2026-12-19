# Lot v6.55 — L'unité, lot 7 : le premier regard et la copie

## A1474 — Un nom par objet, la bannière au corps de l'information, la carte d'attente au dessin des cartes, des mots pour un soignant (audit 5, lot 7)

1. **« Collections », sans possessif** (H14). Le même objet s'appelait « Vos collections » (accueil, feuille
   « Affichage »), « Mes collections » (colonne, menu, Bibliothèques) et « Collections », avec « pour vous » trois
   fois. Il s'appelle « Collections » partout ; « à vous seul » est dit une fois, dans la note grise du menu
   (« Les collections sont à vous seul. », A804). `check-lexique` refuse désormais « Mes collections » et « Vos
   collections » dans le texte affiché (`RETIRES`) ; `.vs-hs`, qui ne portait que « pour vous », est purgée.
2. **La bannière système au corps de l'information** (H12) : 13,5 au lieu de 12, retrait de carte à gauche ; la mise
   à jour dit « Nouvelle version prête. » (la version reste dans Moi) — une ligne au téléphone au lieu de trois.
3. **La carte d'attente** (invitation, demande de bibliothèque, H11) suit les cartes : retrait `--card-pad`, titre
   15/700, méta 13,5, bord de 1 px. **Un seul bouton plein à l'écran** : celui de la première carte ; les suivantes
   le portent en contour bleu (`.btn.att-oui`, qui pose le token `--btn-bd`). Au bureau, les cartes se rangent dans
   la grille de l'accueil (`minmax(min(100%,320px),1fr)`) au lieu d'une colonne de 560 px.
4. **Bienvenue à 320 px et 130 %** (H15) : les deux liens l'un sous l'autre, sans « · » pendu en fin de ligne.
5. **Des mots pour un soignant** (M13) : « instance » devient « l'établissement » (« Règles de l'établissement »,
   « administrateur de l'établissement ») ou « le serveur » (« État du serveur ») ; « Passez par la console
   d'administration (garde-fou) » devient « Il se supprime auprès de la personne qui héberge l'application. » ;
   « Si le navigateur fait du ménage » devient « Si cet appareil fait de la place ».

**Non retenus, et pourquoi** :
- **H17** (fond de lancement gris clair au lieu du bleu) renverserait **A1388**, décidée au lot v6.48 pour une raison
  que le constat ne pèse pas : un écran de lancement clair éblouit au lancement en thème sombre, et le manifeste n'a
  qu'une couleur. A1388 reste ; `check-colors` la garde.
- **H01** (tuiles d'Accès direct à 176 px au moins, donc une colonne au téléphone) renverserait **A537** — deux tuiles
  côte à côte au téléphone, décision de l'auteur que `audit-doctrine` garde ; essayé, la passe complète l'a refusé
  (deux sections rouges à 390 et 402 px). Le titre coupé se traite dans la tuile (césure), pas en retirant la
  seconde colonne : à reprendre avec l'auteur.
- **M13, la mention de Supabase** (« hébergée sur Supabase ») reste : c'est une information sur le lieu des données,
  que la notice et le registre RGPD doivent dire de la même façon (règle 15) ; la remplacer par « hébergée par votre
  établissement » serait inexact quand l'établissement passe par un sous-traitant. « Veille app fermée » garde son
  nom tant que la page d'Administration et ses témoins ne sont pas revus ensemble.
- **H09** (carte de résultat, extrait rendu comme en session), **H10** (collection ouverte au bureau) et **M14**
  (un seul compte de la veille, `veilleCompte()`) changent un rendu ou une fonction, pas un style : un lot à part.
