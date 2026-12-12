# Lot v6.27 — Du bloc à « Tout voir », et retour

**Origine.** Demande de l'auteur (12/12/2026) : « Comment passer de façon plus intuitive et seamless entre mode
bloc (vision 1 bloc) et tout voir ? […] back and forth seamlessly and easily, en situation de crise c'est l'enjeu »,
puis « et tes propositions fonctionnent avec des chemins complexes, multiples branches et sous-branches, boucles ? ».
Maquettes sur canevas (planches « Branches », « Aperçu », « 1-2-3-4 », « Continuum »), plan écrit et relu par une
revue indépendante avant le code. Décisions de l'auteur : le nom « Aperçu » est gardé (le bouton d'une aide dit déjà
« Essayer ») ; un toucher dans la Page ou le Schéma **montre** le bloc et l'aperçu porte « Aller à ce bloc » (« OK
go » sur la recommandation). Ce lot est le premier de quatre : 2 — le continuum avec la Conduite (la rangée « ‹ Revenir
à l'aide » retirée) ; 3 — le zoom et le pincement ; 4 — la ligne « Parcours » de la Frise.

## A1206 — Le fil : le parcours résumé sur une ligne, sous la capsule

1. **Ce qu'il dit.** Le chemin fait, **ICI**, les suites possibles — rien d'autre. Une pastille par passage, au numéro
   du plan (`flowPlan`), losange pour une décision, éclair pour un bloc hors tronc. Registres (règle 8) : ICI plein
   bleu (`--act`) ; fait = ✓ vert en médaillon ; pas terminé = bord plein gris ; suite = **tireté** ; complication =
   ambre. Le badge « ×3 » dit le passage d'un bloc qui boucle. Le nom accessible de chaque pastille dit tout en mots
   (« Bloc 2, fait — voir l'aperçu »), jamais la couleur seule.
2. **Les chemins longs.** Une suite de 2 à 4 blocs répétée au moins deux fois, **tous complets**, se resserre en
   « ↻ 2→3 ×2 » ; au-delà des dernières unités (3, 2 sous `zw430`, 0 sous `zw360`), le passé complet se resserre en
   points verts (trois au plus, puis le nombre). ⚠ **Invariant R6 (A369) gardé** : un passage incomplet ne se resserre
   jamais, il reste une pastille. La ligne défile à l'horizontale plutôt que de rogner une pastille.
3. **Les suites.** Une décision ouvre une fourche (« 3 ou 4 », cadre tireté) ; plus de trois cibles → « n suites › »,
   qui ouvre « Tout voir ». Une cible déjà parcourue s'écrit « ↺2 ». Dans une complication, la suite est « Reprendre
   n » (le même geste que le bouton de la carte, qu'il actionne).
4. **Pur et testé.** `filModel(f, nav, navSeq, checked, cxBack, keep)` n'invente rien : `flowPlan`, `passInfo`,
   `instComplete`, `blkSucc`, l'ancre `cxBack`. Témoins dans `tests.html` (boucle, points, R6, fourche, reprise).
   `filHtml` dessine sans calculer.
5. **Où.** En « Un bloc », sur la ligne « Historique · x/y étapes », à la place de la bulle d'historique — le compte
   passe dessous, à droite. **La bulle ne disparaît pas** : ses points et sa boucle déplient la même carte d'historique
   (« Diagnostic confirmé » compris, A369) ; sans points en tête, une pastille d'historique (icône seule) la précède.
   En « Tout voir », au-dessus du sélecteur Liste · Page · Schéma. Pas collant (un fil collant déplacerait tous les
   calculs d'arrivée : `stickBase`, `keepAnchor`, la recherche de la Liste). La touche « Tout voir » (icône `doc`,
   comme au quai) au bout, en « Un bloc ».
6. **Un seul dessin du parcours à l'écran (amende A376 § 8).** Le fil est absent là où la colonne de gauche montre
   déjà le parcours : au cockpit (≥ 1200 px), en « Un bloc ». ⚠ Ce n'est **pas** `railOn()` : sous 1200 px la colonne
   est la Conduite (A1204) et l'Échelle y est repliée tout en bas — la tablette n'a alors aucun parcours sous les
   yeux, elle reçoit le fil comme le téléphone.

**Amende** A369 (la bulle cède sa place au fil, sa carte reste), A376 § 8, A571 (la ligne « Parcours »).

## A1207 — L'aperçu d'un bloc : regarder sans quitter le sien

1. **Une couche, pas un remplacement.** `state.peek = {id, idx, y}` (local, `SHARE_LOCAL`). L'aperçu se pose au-dessus
   du journal (ou du corps de « Tout voir »), qui reste dans la page, **masqué**. La carte en cours y reste donc : la
   Conduite (`gstLi`), les jalons, la reprise, l'exercice guidé, tout ce qui cherche `.ov-block.cur` la trouve encore —
   un geste compté pendant un aperçu coche toujours son étape. La couche n'emploie aucune de leurs marques
   (`.ov-block`, `data-ovi`, `data-ovb`, `.cur`).
2. **Un dessin sans aucune commande** (`peekCardHtml`) : « APERÇU » écrit, bord **tireté** (la carte en cours a un
   bord plein bleu et « EN COURS »), la raison (« pas encore atteint », « déjà parcouru », « fait · passage 2/3 »), les
   étapes avec leurs marques Critique · Vigilance, sans case, sans compte, sans « C'est le moment ». Pour un passage
   fait, les étapes cochées portent ✓, la réponse donnée à une décision aussi. Pas d'`inert` : il n'y a rien à
   neutraliser, et la lecture d'écran lit la carte. « Regarder ne coche rien et ne change pas le parcours. »
3. **Deux sorties.** « Revenir au bloc n » (plein bleu, l'action) pose la carte en cours sous les couches collantes —
   celle du passage EN COURS (`boutEl`), jamais le premier passage d'un bloc qui boucle. « Aller à ce bloc », pour un
   bloc **jamais atteint** et pour qui conduit (un invité qui suit ne l'a pas), fait ce que `svJump` faisait au
   premier toucher.
4. **Il se ferme aussi** par la touche verte du quai (A1208), Échap et le retour système (un niveau de `_H_LAYERS`,
   sous le mode étendu de la Conduite ; ces deux-là rendent la position d'avant), un changement de vue de « Tout
   voir », le changement d'aide, la fin de session — et **par toute avancée du parcours** : `navBout()`, appelée par
   les cinq chemins qui le changent (`navAdvance`, `navRestore`, `ovNavPush`, `restartCourse`, `shareNavState` pour la
   session locale). Sans elle, une décision prise pendant un aperçu le laisserait ouvert sur un bloc devenu faux.
5. **La barre verte de retour (A919, A335) se tait pendant un aperçu** : la carte en cours est masquée, et la touche
   du quai dit déjà où l'on revient.
6. À l'ouverture, le fil (ou, sans fil, la carte) est posé sous les couches collantes : une navigation demandée d'un
   toucher (règle 11 respectée).

## A1208 — La touche du quai dit où elle ramène : « Bloc n »

1. `allBtnSync()` (sortie d'`applyViewChrome`, rappelée par les re-rendus ciblés) : dès qu'on n'a plus son bloc sous
   les yeux — dans « Tout voir », ou pendant un aperçu — la touche dit « Bloc 3 » (« 3 » sous `zw360`, l'éclair pour un
   bloc hors tronc ; le nom accessible « Revenir au bloc 3 » ou « Revenir à ‹ titre › »). Elle disait « Un bloc ».
2. **Le vert garde son seul sens** (v5.10.5) : « loin de chez soi ». Un aperçu en est, quel que soit le format
   d'ouverture. Qui lit d'ordinaire en « Tout voir » voit « Bloc 3 » neutre au repos, et vert pendant un aperçu.
3. Pendant un aperçu, un toucher ramène au bloc en cours : il ferme l'aperçu et, si l'on était venu du bloc, « Tout
   voir » avec (l'ancre `allFrom` repose ce qu'on regardait, J150 inchangé). Les flèches du clavier restent.

**Amende** A919 (le mot de la touche).

## A1209 — Dans « Tout voir », un toucher montre ; il ne fait jamais avancer

En session, toucher une cellule de la Page ou un nœud du Schéma d'un autre bloc ouvre son aperçu (`svJump`) ; c'est
l'aperçu qui porte « Aller à ce bloc ». Avant : un bloc jamais atteint **entrait** dans le parcours au premier
toucher. En crise, un toucher qui montre est plus sûr qu'un toucher qui avance. Le bloc en cours s'acquitte d'un
éclair, comme avant ; hors session, rien ne change. **La Liste ne change pas** : elle montre déjà chaque bloc en
entier, ses titres se plient et ses renvois défilent dans la liste.

**Amende** A979 (qui avait écarté une porte « Aller à… »), J168 (`svJump`).

## A1210 — « ■ Essai » remplace « ■ Aperçu » sur le sur-titre d'un essai

Le sur-titre d'une aide qu'on essaie depuis l'éditeur disait « ■ Aperçu ». Pendant un essai, un aperçu de bloc aurait
montré le même mot pour deux choses. Le bouton dit « Essayer » (A520) ; le sur-titre dit maintenant « ■ Essai ». Les
« Aperçu » de l'éditeur de protocole (A1157) et du contenu rédigé restent : ce n'est pas la session.

## Guide et glossaire

`GUIDE_GESTES` gagne « Le fil et l'aperçu » ; `GLOSSAIRE` gagne « Fil » et « Aperçu » (`check-guide`).

## Formes écartées

- **L'aperçu à la place de la carte en cours** (plan initial) : il cassait `gstLi`, les jalons et l'exercice guidé, qui
  cherchent la carte dans la page (revue indépendante).
- **`inert` sur l'aperçu** : la carte disparaissait de la lecture d'écran ; sans commande, il n'y a rien à neutraliser.
- **Un fil collant** : il déplaçait tous les calculs d'arrivée et mangeait la zone haute de l'iPhone SE.
- **Les complications au bout du fil** (planche d'origine) : la touche à l'éclair du quai les porte déjà ; sur 320 px,
  la ligne n'avait plus la place d'ICI et des suites. Le fil ne montre une complication que lorsqu'on y est.
- **L'icône `expand` pour « Tout voir »** : réservée au seul « Plein écran » (A461) ; le fil prend `doc`, comme le quai.
