# Lot v6.88 — « Au protocole » à côté, seulement à la demande

**Origine.** Retour de l'auteur sur la v6.86.0 : « même quand j'annote sans vouloir modifier le protocole, il me surajoute une fenêtre sur la
fenêtre d'annotation pour savoir si je veux l'ajouter au protocole ? Pourquoi pas à côté ? Car pas obligé d'être juste les surlignages, peut être
juste du texte ou si je souligne ». Le même retour vaut pour l'app native. Rien à rejouer sur le serveur ; le modèle ne change pas.

## A1626 — Annoter ne propose rien ; « Au protocole » est au bout des outils
- **Plus rien ne vient de soi-même.** L'offre d'A1607, 1,2 s après un surlignage, une note ou un texte, est purgée (`annOffre`, l'état `'off'` de
  `piedQuoi`, `data-poff`) avec sa surdité de 0,6 s. La rangée ne change que sur un geste.
- **« Au protocole »** (« À l'étape » depuis une aide) est à demeure au bout de la rangée des outils, derrière un trait. Il prend ce qu'on
  vient de poser (`piedDer`), **quel que soit l'outil** : surlignage, soulignement, barré, texte, note, dessin, forme. Le passage simplement choisi
  et l'annotation choisie gardaient déjà le leur.
- **Il montre ce qu'il prend** : l'annotation est choisie dans la page, puis viennent les formes (Titre, Texte, Puce, Attention). « ‹ » et Échap
  rendent les outils, l'outil en main compris (`piedRevient`).
- **Sans rien à prendre**, il est gris, et le toucher dit quoi faire. Une fois la ligne ajoutée, il redevient gris.
- **Un dessin en plusieurs traits part entier** : les traits qui se suivent et se touchent presque (36 points) font une image (`annDessin`).
- **En toutes lettres** dès que la rangée fait 370 px ; en dessous, son dessin seul (`docPlus`), nommé. Les paliers se lisent sur la rangée
  (`@container`), pas sur l'écran : le document tient parfois la moitié d'une tablette. Rien de `fixed` ne vit dans `#pdfPied`.

Amende A1607 (l'offre ; « Un dessin se prend par « Choisir » » n'est plus le seul chemin).

**Formes refusées par l'auteur** : toute proposition qui vient d'elle-même pendant qu'on annote ; une action réservée aux surlignages.

**Limites.** Une image, un tampon, une signature ne partent pas au protocole. Depuis une aide, un dessin ne fait pas une étape : il faut un texte.

**Témoins.** `tests.html` (`annDessin`) ; `audit-doctrine`, section « A1607-A1609 », à 320, 390, 1 024 et 1 280 px : la rangée est la même 1,9 s
après un surlignage ; souligné, barré, texte et note passent par le même bouton. **Non vérifié** : un vrai iPhone, un vrai iPad.
