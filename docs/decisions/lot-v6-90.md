# Lot v6.90 — lire un protocole, et « Moi », comme sur iOS

**Origine.** Troisième étape de l'audit « Audit web et iOS », acceptée par l'auteur (« Oui, par étapes, le PDF d'abord »). Rien à rejouer
sur le serveur ; le modèle ne change pas. L'iPad (liste et détail côte à côte) fait l'objet du lot suivant.

## A1628 — Un protocole : le texte d'abord, les sections en pastilles (amende A728, J92)
**Constat.** À 390 px, la carte « Sommaire » puis la liste des documents passaient avant le texte : on lisait une phrase avant le milieu de
l'écran.

**Décision, sous 1000 px** (au-dessus, la colonne de gauche ne change pas) :
- **Une pastille par section** (`#` et `##`, dès deux titres), en une rangée qui défile, collée sous l'en-tête : 40 px au lieu de 54. On voit
  de quoi parle le protocole, et l'on y va d'un toucher.
- **Où l'on est** (l'intention d'A728) : la rangée une fois collée, la pastille de la section lue est teintée (`aria-current`) et amenée en vue.
  Seule la rangée glisse, jamais la page. À sa place d'origine, rien n'est marqué : on n'a pas commencé à lire.
- **La loupe**, à gauche, ouvre le même dépliant qu'avant : la recherche dans le texte, le sommaire entier, « Tout replier ». Sans titre à
  lister, elle porte son mot, « Rechercher ».
- **Le texte à plat** sur la page, sans carte, comme sur iOS.
- **Les documents après le texte**, à toutes les largeurs. Ils restent à un toucher par le trombone de l'en-tête (A1582), et par la colonne de
  gauche en large.
- **Corrigé** : une section visée par le sommaire se posait derrière la rangée collée ; elle se pose dessous (`scroll-margin-top`).

**Écart avec iOS, dit.** L'app iOS montre encore les documents avant le texte (sa décision A2138, prise avant que son trombone n'existe).

**Formes écartées** : garder le titre de l'en-tête comme seul sommaire (sur iOS il l'ouvre aussi) — à 390 px, « Modifier », le trombone et ⋯ ne
lui laissent que 120 px ; une pastille courante pleine, qui se lisait comme un bouton d'action.

## A1629 — « Moi » : le compte seul en tête, une icône par rangée (amende A990, A883)
- Le compte a sa propre carte, avatar rond de 44 px. Sans compte : « Se connecter ou créer un compte », « Facultatif : tout marche sans compte ».
- Connecter un appareil, Connexions temporaires et Bibliothèques suivent dans la leur, puis les réglages, puis « Prendre en main ».
- Chaque rangée a son icône. Sous 360 px de mise en page, les icônes s'effacent : le libellé d'abord (A1114).

**Témoins** : `audit-doctrine`, sections « A1628-A1629 » (390 et 820 px, 320 px à 130 %) et « A728 ». **Non vérifié** : un vrai iPhone, un vrai
iPad.
