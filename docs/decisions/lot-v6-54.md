# Lot v6.54 — L'unité, lot 6 : le mode crise

## A1473 — En session, les noms entiers à 320 px, une complication dite une fois, le quai au très grand écran, le papier sans fenêtre, les grands chiffres sur une échelle (audit 5, lot 6)

Tout ce lot touche le mode crise : chaque changement a été regardé au banc de captures (avant et après, clair et
sombre) et sur des captures dédiées (complication en cours, compte rendu, quai à 1 920 et 2 560 px). Aucune
fenêtre, aucun défilement, aucune notification n'est ajouté (règle 11).

1. **À 320 px et 130 %, la session ne coupe plus ses noms** (S4, X10).
   - Sous `zw360`, en session, le discriminant de l'en-tête (`#brandDisc`, « · adulte ») cède avant le nom : il est
     dit sous le titre avant la session. Le nom passe de « Arrêt c… » à « Arrêt cardiaqu… ».
   - Dans le bloc en cours, « 0/4 » et le chevron montent sur la ligne de « Bloc n » (position absolue, `.ov-curl`
     réserve 64 px) ; le titre prend toute la largeur : « Reconnaissance & alerte » au lieu de « Reconnaissa / nce ».
     Même règle pour une complication en cours, dont la tuile ⚡ cède alors sa place au mot (avec son glyphe).
   - Dans la capsule, le libellé déclaré (« 2 minuteurs ») se dit par son seul compte (« +2 ») ; s'il ne tient pas,
     rien — jamais « 2. ». Le libellé entier reste lu par l'assistance vocale (`.cbt-lg`, masqué à l'œil seulement).
2. **Une complication se dit une fois** (S8). Son en-tête empilait « EN COURS », la tuile ⚡ et la pastille
   « ⚡ COMPLICATION » (102 px). La pastille du titre est retirée ; « Complication » est un mot ambre (13,5/800,
   `--warn`) sur la ligne « En cours », la tuile ⚡ reste le numéro du bloc et marque seule une carte repliée
   (les témoins d'`audit-complications` et d'`audit-doctrine` lisent désormais `.ov-n .bolt` sur la carte repliée).
3. **Au-delà de 1 440 px, le quai suit la colonne centrale** (X9). `main` est centré à 1 440 px ; le quai et son
   voile ne l'étaient pas et couvraient la colonne d'état. `--dk-x` (`(100vw ÷ zoom − 1 440) ÷ 2`, jamais négatif)
   s'ajoute aux marges du quai et du voile : mesuré à 1 920 px, quai 520-1 320 pour une carte 518-1 322 ; à 2 560 px,
   840-1 640 pour 838-1 642 (2 px, comme à 1 440).
4. **Imprimer depuis une fenêtre n'imprime plus la fenêtre** (L1). « Tout voir › Imprimer ou PDF » mettait sur le
   papier la feuille ouverte (« Fermer », la bande grise) puis la Page une seconde fois. Sous `@media print`, toute
   `.ai-modal` est masquée et le verrou du défilement levé : le document est la page, que `beforeprint` rend déjà en
   Page ; le compte rendu s'imprime par son propre document (iframe) et n'est pas concerné.
5. **La Conduite plein écran** (S5) : la piste du segmenté « Cartes | Frise » se dessinait gris sur le gris de la
   Conduite — un filet `--line-strong` la borde ; le nom de l'aide passe sur deux lignes avant toute ellipse ; dans
   la colonne, « Conduite » ne se coupe plus (`flex:none`, comme « Parcours », A1323).
6. **Le compte rendu** (S12, L15) : l'aperçu prend la marge d'une carte (`--card-pad` ; `.ai-body` le ramenait à
   4 px) ; le bilan devient une rangée de chiffres clés au même dessin — la durée en première tuile, valeur 24 en
   Plex Mono, étiquette 12/600 en phrase (« Durée totale »), filets entre les tuiles, plus de carte blanche dans la
   bande grise ; les tableaux « Compteurs » et « Minuteurs » alignent leurs valeurs à droite, en chiffres tabulaires
   (`table.num`). Même dessin dans le document téléchargé.
7. **Les grands chiffres de la Conduite sur une échelle** (S13). Six corps écrits en dur (48, 60, 72, 96, 120,
   160 px) étaient autant d'exemptions de `check-type`. Ils deviennent l'échelle d'affichage du contrat
   (`PRIMITIVES.affichage`, `--t-d1` à `--t-d6`) ; les sept exemptions sont retirées : un corps de plus de 24 px
   écrit en dur dans la Conduite fait de nouveau échouer `check-type`. Aucun pixel ne change.

**Reportés, et pourquoi** : le geste compté à un seul dessin (S1), le journal unique de la Conduite (S2), les
réglages de session en un groupe (S3), le voile du quai sous la Conduite plein écran (S6), le retour à un seul
bouton (S14), les variantes nommées « touche » et « bouton » (S10) et le registre CRITIQUE/VIGILANCE à une seule
écriture (S11) redessinent des composants du soin en cours : ils demandent une maquette relue par l'auteur avant
le code, pas une correction de lot. S10 et S14 se contredisent d'ailleurs sur le retour de la Conduite (pilule
contre bouton à rayon 12). La capsule à une rangée sur tablette (S7) est une piste à arbitrer (avec les deux
d'A1323). La barre de zoom unique de « Tout voir » (S9) touche la Page et le Schéma ensemble et sera un lot à part.
