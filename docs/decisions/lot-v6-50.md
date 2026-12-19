# Lot v6.50 — L'unité, lot 1 : les fenêtres

## A1467 — Aucun thème de plateforme : la structure seule (amende A1465)

**Décision de l'auteur (19/12/2026)** : « je ne veux pas implémenter Apple ou Material Design pour le moment, je ne
veux que la structure unifiée pour que ça puisse être modifié si gros changement de design. »

Les blocs `html[data-platform="apple-2026"]` et `html[data-platform="material-3"]` d'`index.html` sont retirés, et
`PLATEFORMES` du contrat est vide. Ce qui RESTE, et qui est la structure demandée :

- l'étage 3 (tokens de composant `--btn-*`, `--chip-*`, `--card-*`, `--sheet-*`, `--field-*`, `--focus-*`…), lu par
  chaque règle maîtresse ; c'est lui qui permet une refonte en réécrivant des tokens, pas des règles ;
- le point 9 de `check-contrat` : un bloc `data-platform` qui apparaîtrait sans entrée au contrat est refusé, et un
  thème ajouté plus tard ne pourra toucher que l'étage 3, sans couleur écrite, bouton ≥ 44 px, puce ≥ 32 px ;
- la galerie (`design/galerie.mjs`), qui montre les familles du design actuel, clair et sombre.

**Forme écartée** : garder les deux prototypes inactifs « pour essayer ». Ils n'apportaient rien à l'application et
engageaient une direction que l'auteur ne veut pas prendre maintenant.

## A1468 — Les fenêtres : une feuille du bas, une croix, une confirmation qui pose sa question (audit 5, lot 1)

Constats de l'audit design de la cinquième passe (F1-F11, A5, L4, L9, M7, X7) traités dans ce lot :

1. **UNE feuille du bas, `.ai-modal.bas`** (F2, F3, F4). Elle était recopiée par identifiant à quatre endroits
   (`#stepSetModal,#miModal,#tmSetModal` ; `#createModal,#viewSheet` ; `#aiRevModal` ; `#impModal`), avec deux
   hauteurs (92 et 94 % de la fenêtre), deux marges basses (12 et 16 px) et, pour trois d'entre elles, une poignée
   écrite en balisage (`.sst-hd`, purgée). Sous 780 px, toute fenêtre `.bas` est ancrée en bas : rayon de feuille
   (`--sheet-r`) en haut, `--shadow-up`, une poignée dessinée 40 × 4, bornée à `min(92dvh, --vvh)` (A1224), et elle
   ARRIVE DU BAS (`sheetIn`, A1342) — les feuilles centrées au bureau (`.dlg-center`) jouaient jusque-là `riseIn` au
   téléphone. Une feuille `.page` (atelier d'import, revue de l'IA) garde son défileur intérieur. La chaîne du plein
   écran (`:not(.pdf-modal):not(.dlg-confirm):not(.dlg-center)…`) exclut la CLASSE `.bas` (C117 : on exclut une
   classe, jamais des fenêtres nommées). La poignée du menu en feuille (`.popmenu.sheet`) passe aux mêmes 40 × 4.
2. **La croix** (F5, F6). Son rond était `--work`, la couleur même de la carte blanche : une croix sans bouton. Il
   est `--amb-2` sur une carte blanche, `--work` sur une page (sans filet ni ombre), et la tête de fenêtre est
   centrée (`align-items:center`, marge négative ramenée à 8 px, titre à interligne 1,2). Survol : un filet intérieur
   `--line-strong`, celui des pastilles (A914). Nouveau composant `fermer` au contrat.
3. **« Terminé »** d'une feuille de réglages devient une action en texte à l'accent (F7) : c'était le seul bouton
   plein d'une tête de fenêtre, et une feuille de réglages s'enregistre à chaque geste.
4. **La nuit, ni `--shadow-menu` ni `--shadow-dlg`** (F10) : le voile et le filet séparent ; une ombre noire sur un
   fond noir ne se voit pas et salit le bord. Écrit au contrat (`sombre: 'ombre.aucune'`).
5. **La confirmation pose sa question en titre** (F8). `confirmDlg` sans `title` titrait « Confirmer » au-dessus
   d'une question en corps 15 écrite en style en ligne. La première phrase du message, quand elle finit par « ? »
   et tient en 110 signes, devient le titre ; sinon le titre dit l'action (« Supprimer ? »). Le corps passe en classe
   (`.conf-msg`), le pied aussi (`.win-foot`, le pied d'action de toute fenêtre courte).

**Reportés, et pourquoi** : la sortie animée des menus (X7) — un menu fermé doit disparaître du DOM au même instant
(les témoins et `_pickClose` le lisent), une image inerte de sortie demande son propre lot ; la mesure des fenêtres
presque vides (F9), la page-fenêtre des documents blancs (F1), la tête de la visionneuse PDF (L9) et le retour
d'Administration (M7) rejoignent le lot 3 (surfaces), où se reprend la matière des pages.

**Formes écartées** : une croix sans rond (texte seul) — la cible de 44 px ne se voit plus ; un « Terminé » en
bouton contour — il redevient un deuxième bouton dans une tête qui n'en porte qu'un.
