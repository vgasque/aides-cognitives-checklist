# Lot v6.37 — L'audit de l'éditeur de protocole, et le glisser qui pose sur une ligne

**Origine.** Audit d'usage demandé par l'auteur (13/12/2026) : modifier un protocole en mode direct et en mode Markdown
(déplacer, supprimer, mettre en forme, passer d'un bloc à l'autre, enchaîner au clavier). Onze constats, mesurés sous
Chromium au bureau (1280 px) et au téléphone émulé (390 px). Le constat 1 a été confirmé par l'auteur sur iPhone ;
« OK pour tout le reste », avec deux demandes : le glisser-déposer adapté aussi aux images et à l'éditeur d'aide, et
un vrai glisser au doigt (planches validées avant le code).

## A1243 — Au doigt, « ✓ » et « ⋯ » du bloc ouvert répondent ; la barre du téléphone les garde hors du défilement

**Constat** (confirmé sur iPhone). Bloc ouvert, clavier levé : toucher « ✓ » ou « ⋯ » dans la barre ne faisait rien une
fois sur deux. Le toucher retirait d'abord le focus du champ, la barre se reposait, et le clic tombait à côté.
`tapKeepsFocus` protégeait les outils (`[data-mdtool]`, `[data-mdmenu]`) mais pas les actions du bloc
(`[data-mdbact]`). Au téléphone, « ⋯ » était en plus dans la partie qui défile (`.mdt-scr`), sous le fondu de droite.

**Décision.**
- `tapKeepsFocus` couvre aussi `[data-mdbact]` : le champ garde le focus pendant le toucher.
- « ⋯ » (`.mdt-blk`) sort de `.mdt-scr` : avec « ＋ » et « ✓ », il tient au bout de la barre, 40 px de large au moins ;
  la partie qui défile se termine 24 px avant le fondu.
- ⌘Z juste après un geste (moins de 420 ms) : le point de reprise en attente est soldé AVANT de regarder si l'anneau
  est vide (`edUndoSolde` en tête du gestionnaire global). Le premier geste d'une session d'édition s'annule.

## A1244 — Au clavier, d'un bloc à l'autre

**Constat.** Le curseur butait au bord du bloc ouvert ; changer de bloc demandait Échap, Tab, Entrée. Rien ne
déplaçait un bloc au clavier. ⌘A et ⌘X ne répondaient pas sur une sélection de blocs. Entrée dans un bloc neuf resté
vide ne faisait rien.

**Décision.**
- Bloc ouvert : ↑ au tout début et ↓ à la toute fin passent au bloc voisin, curseur au bord franchi (`hop` ; un
  tableau, qui s'ouvre dans sa grille, est sauté). ⌥↑ et ⌥↓ déplacent le bloc d'un cran, curseur gardé (`nudge`).
  ⌘⇧D duplique. Entrée dans le paragraphe neuf resté vide le referme.
- Bloc fermé, focus sur son crayon (`[data-mdbopen]`) : ↑ ↓ passent d'un bloc à l'autre, ⌥↑ ⌥↓ déplacent le bloc,
  Suppr ou Retour arrière le supprime (accusé « ↶ pour annuler »).
- ⌘A sélectionne tous les blocs (focus dans le document, aucun champ ouvert) ; ⌘X coupe la sélection.
- Rien de cela n'agit pendant un déplacement, sous un menu ou une fenêtre ouverte.

## A1245 — Le focus revient après ↶, ↷ et le changement de mode

**Constat.** Après une coupe ou une fusion annulée, le focus était perdu (`body`) : il fallait la souris. Même chose en
passant de Markdown au mode direct.

**Décision.** `edUndoDo` et `edRedoDo` relèvent le texte et le bloc ouvert avant, et appellent `_mdDocFocus` après le
rendu : la première ligne qui diffère dit le bloc ; il se rouvre avec le curseur à cet endroit si un bloc était ouvert,
sinon son crayon prend le focus. Passer en Markdown pose le curseur du champ à la même place ; revenir au mode direct
pose le focus sur le crayon du bloc qui portait le curseur.

## A1246 — Le glisser pose sur une ligne : souris, clavier et doigt, dans les deux éditeurs

*Renverse la règle de la v4.75 (« le glisser amorce le mode, il n'est pas le mécanisme ») et la forme écartée d'A808
(un glisser au doigt). Amende A549, A561, A808, A847, A848, A1239, A1242 pour la façon de viser ; les destinations et
ce qu'un dépôt écrit ne changent pas. Le dessin est celui d'A776 (ligne et étiquette du dépôt de fichier).*

**Constat** (mesuré). Prendre un bloc d'un protocole intercalait une zone « Poser ici » de 44 px entre chaque bloc :
la page passait de 1 391 à 2 107 px et la cible sortait de l'écran. Dans l'éditeur d'aide, tirer la poignée d'une
étape dépliait les 7 blocs de l'aide d'exemple : 33 zones, une page de 9 989 px. Au doigt, il n'y avait pas de
glisser du tout : « ⋯ », « Déplacer », puis toucher une zone.

**Décision.**
- **Les zones ne se dessinent plus.** Chaque `.ed-drop` reste dans la page comme un repère sans hauteur (le dépôt
  reste le sien : `data-mdbdrop`, `data-drop`, `data-ldrop`). Un moteur commun (`Gl`, `glAim`, `glShow`, `glPose`,
  `glCancel`) cale UNE ligne bleue (`#glLine`, `.mdd-line.gl-line`) sur le repère le plus proche du pointeur, avec son
  étiquette (« Ici · après « … » », « En tête », « En fin », « △ … » quand le dépôt avertit). Le bandeau « Déplacement »
  écrit la même destination.
- **Souris** : glisser la poignée (ou une image) déplace la ligne, lâcher pose, lâcher hors de la zone ou Échap annule.
  Objet pris sans glisser (clic sur la poignée, menu « Déplacer ») : la ligne suit le survol, un clic pose.
- **Clavier** : objet pris, ↑ ↓ déplacent la ligne d'un repère à l'autre, Entrée ou Espace pose.
- **Doigt** : appui long immobile (450 ms) sur un bloc fermé, une image, une poignée : l'objet se soulève
  (`html.gl-lift`), une étiquette le suit au-dessus du doigt (`.gl-chip`), la ligne suit, relâcher pose. Relâcher sans
  avoir bougé laisse l'objet pris : un toucher vise (la ligne s'y cale avec un bouton « Poser ici », `.gl-pose`,
  44 px), le bouton confirme. Relâcher sur le bandeau annule. « ⋯ › Déplacer » mène au même état.
- **Protocole** : blocs, sélection de blocs, images et vidéos (bloc, élément de liste, vignette d'une case). L'hôte
  annonce les cibles « dedans » par `_glInto` (case de tableau, élément de liste) ; la page ne s'allonge que du bandeau,
  et le bloc pris garde sa hauteur à l'écran (`tient`).
- **Aide** : étapes, lignes des listes du chapeau, minuteurs et compteurs, blocs de la structure. Glisser une étape
  depuis le bloc ouvert range DANS ce bloc sans déplier les autres (`edGrab.loc`) ; un toucher simple sur la poignée
  garde le mode à tous les blocs, pour changer de bloc.
- Seul un clic réel (`isTrusted`) vise ou pose par le moteur ; un clic programmatique sur un repère garde l'ancienne
  voie (harnais, lecteurs d'écran).

**Les raisons qui avaient écarté le glisser au doigt, et la réponse.**
- *La page défile sous le même doigt.* Le glisser ne commence qu'après l'appui long ; avant, le doigt fait défiler.
  Un mouvement de plus de 10 px pendant l'attente rend la main au défilement. Objet soulevé, la page est tenue et ne
  défile que près du bord haut ou bas, seule (`glAuto`).
- *Un geste caché.* « ⋯ › Déplacer » et les poignées restent les entrées visibles ; le bandeau dit quoi faire.
- *Gants, une main, appareil qui bouge.* Personne n'est obligé de tenir le glisser : relâcher sans bouger garde l'objet
  pris, on touche la destination, « Poser ici » confirme.
- *Lâcher par erreur.* Un lâcher pose toujours sur une ligne visible ; un ↶ le rend ; lâcher sur le bandeau annule.
- *Le doigt cache la cible.* Étiquette au-dessus du doigt, ligne de toute la largeur, destination écrite au bandeau.
- *Un document long.* Défilement aux bords ; pour aller loin, relâcher, faire défiler, toucher.
- *La sélection de texte.* L'appui long ne vaut que sur un bloc fermé (`user-select:none` au pointeur grossier) ; dans
  un champ ouvert il garde son rôle du système.

**Écarté.** Garder les zones « Poser ici » au doigt et ne changer que la souris (proposé d'abord, refusé par
l'auteur : « un vrai glisser au doigt, en répondant aux raisons d'hier »). Un glisser au doigt sans appui long (il
volerait le défilement). Purger les `.ed-drop` (ils portent le dépôt, et la voie programmatique).

**Limites.** Réglé sous Chromium, tactile émulé (CDP) ; WebKit n'est pas installé dans l'environnement de ce lot. La
durée de l'appui et la vitesse du défilement au bord sont à régler sur un iPhone réel.

## A1247 — Quitter « Tableau » avec une grille modifiée demande d'abord

**Constat.** Échap, ✕, le voile ou « Annuler » fermaient la fenêtre et jetaient la saisie sans un mot.

**Décision.** Quand la grille a changé (`mdTblSnap(w)!==w.snap0`), `mdToolQuit` demande « Abandonner les modifications
du tableau ? » : « Abandonner » (registre danger) ou « Revenir au tableau », qui est la réponse d'Échap. Une grille
intacte se ferme comme avant. « Mettre à jour » reste dans la fenêtre, un seul endroit pour écrire.

**Écarté.** Proposer « Mettre à jour » dans la question : Échap y aurait valu soit écrire, soit jeter.

## A1248 — Refermer un bloc rend la page où elle était ; à la souris, le champ a la hauteur de son texte

**Constat** (mesuré). Chaque cycle ouvrir puis fermer laissait le bloc 13 px plus haut (425, 412, 399 px) : la tête
« Contenu rédigé » revenait à la place de la barre sans que le défilement suive. Un paragraphe d'une ligne passait de
23 à 44 px en s'ouvrant.

**Décision.** `close()` relève le haut du texte du champ et, après le rendu, remet le bloc à cette hauteur par un
défilement (jamais une marge : A820 tient) ; rien si le bloc a disparu ou n'était pas à l'écran. Au pointeur fin, le
champ du bloc n'a plus de hauteur minimale (37 px pour une ligne) ; au doigt il garde 44 px.

**Reste.** L'ouverture pousse encore la suite de 14 px (le cadre du champ, dessiné dehors) : c'est le prix d'A813.

## A1249 — Au téléphone, le mode Markdown tient sa tête sur une rangée

**Constat.** Trois rangées précédaient le champ, qui faisait 320 px sur 844. L'intitulé disait « aperçu à côté » alors
que l'aperçu y est un onglet.

**Décision.** Sous `zw560`, hors mode direct : « ≡ ⌄ » (Plan), « Écrire | Aperçu » et l'interrupteur sur une rangée ;
l'intitulé se réduit à « Contenu rédigé ». Sous 780 px, le champ a 60 % de la hauteur de la fenêtre au moins (506 px
sur 844). L'intitulé ne dit plus « aperçu à côté ».

## A1250 — Petits accrocs

- ⌘K pose et retire : le curseur dans un lien encore sans adresse (`[texte](https://)`) rend le texte nu. La relecture
  signale « Lien sans adresse ».
- L'accusé « Bloc supprimé » est un accusé de geste (`direct`) ; ouvrir la fenêtre d'outil le retire.
- « ⌘Z » n'est cité que là où il y a un clavier (`clavierFin`) : dans le Plan du téléphone, « ↶ pour annuler ».
- Éditeur d'aide : une étape réglée « un passage sur N » affichait une pastille « undefined » (`edStepSum` ignorait
  `repeat:'pass'`, A1173) ; elle dit « 1 passage sur N ».

**Témoins.** `audit-doctrine`, section « Éditeur · A1243-A1250 ».
