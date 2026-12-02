# Lot v6.2 — par défaut tout le protocole ; la Page et l'élément depuis la correction (A906-A907)

> Fichier normatif. Les numéros A sont des adresses : ne jamais renuméroter.

**Origine.** Après la v6.1, l'auteur : « dans mes protocoles portant sur un seul sujet, j'ai aussi mis des titres # » ;
« sur le mode Page, je peux zoomer aussi avec les deux doigts sur tablette et smartphone, comme sur les vraies
aides ? » ; « je veux pouvoir accéder à l'aide aussi si besoin, avec un bouton ».

## A906 — Par défaut, un cas porte sur tout le protocole ; « un chapitre à la fois » se choisit et se retient (amende A904)

**Pourquoi.** Des titres `#` ne disent pas si les chapitres sont indépendants : l'auteur en met aussi dans ses
protocoles d'un seul sujet. Découper d'office aurait donné des cas sur « Corrections métaboliques » seules.

**Décision.**
- Sans choix retenu, le cas porte sur le protocole ENTIER. L'en-tête le dit (« · tout le protocole ») et, si le
  protocole a des chapitres (A904 : au moins deux `#` de trois lignes), « Choisir un chapitre » est offert.
- Le menu : « Tout le protocole », puis, sous « Un chapitre à la fois », chaque chapitre. Choisir un chapitre fait
  passer CE protocole en « un chapitre à la fois », retenu (`appr.ch[id].t = 'c'`) : les cas suivants tournent sur un
  chapitre pas joué récemment, et le bouton devient « Changer de chapitre ». « Tout le protocole » l'y ramène, retenu
  aussi. Un ancien choix « tout » (v6.1) se lit comme le défaut.

**Formes écartées.** Découper d'office dès deux `#` (la v6.1). Deviner l'indépendance des chapitres d'après leur
texte. Un réglage dans l'éditeur du protocole, vu de tous ses lecteurs : plus juste pour une équipe, mais c'est un
champ du modèle de plus (règle 12, couplages) — à reprendre si le choix par appareil ne suffit pas.

## A907 — Depuis la correction : « Voir sur la Page » (une aide) et « Ouvrir l'aide » / « Ouvrir le protocole »

**La Page se pince déjà.** Depuis A554 (v5.80), la Page d'une aide — en lecture comme dans sa feuille plein écran —
s'agrandit aux deux doigts, sur tablette et téléphone. Rien n'était à faire pour la Page elle-même.

**Décision.**
- **« Voir sur la Page »**, sous la correction d'une AIDE : la feuille de la Page s'ouvre en grand AU-DESSUS de la
  séance (elle est déclarée après « Apprendre », A616), avec son pincer et ses boutons d'échelle. La refermer rend la
  séance telle qu'elle était. La feuille lit l'aide de `state.fiche` : elle lui est PRÊTÉE le temps de l'ouverture
  (`_pmPret`), et rendue par `closePlanSheet`.
- **« Ouvrir l'aide » / « Ouvrir le protocole »**, au même endroit, une fois le texte montré (avant, ce serait
  regarder la réponse) : l'élément s'ouvre en lecture. La séance n'est pas perdue : elle reste où elle était (`_ap`
  n'est remis à zéro que par « Arrêter » ou « Terminé »), un mot le dit (« La séance reste ouverte : vous la retrouvez
  dans "Apprendre" »), et rouvrir « Apprendre » la retrouve à la même question. Amende A905, qui avait retiré ce bouton
  de la correction parce qu'il « fermait la séance » : il la met de côté, sans la perdre.
- Les deux sont des liens de 32 px, en tête de ligne (`.linkbtn` se pousse à droite d'office : ici `margin-left:0`).

**Vérifié.** `audit-doctrine`, section A904 A905 : treize contrôles (le défaut sur tout, « Choisir un chapitre », le
mode retenu et sa rotation, le retour à tout ; la Page au-dessus de la séance, pinçable, l'aide rendue ; « Ouvrir
l'aide » et la reprise de la séance). `npm run check`, `npm test`, `npm run audit` complet. Captures 390 px et 130 %.

**Non vérifié.** Le pincer sur un vrai écran tactile (le contrôle vérifie qu'il est branché sur la feuille).
