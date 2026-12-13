# Lot v6.32 — le bouton gris d'avant « Continuer » revient, et il montre l'étape suivante

Retour de l'auteur du 13/12/2026 : « Je préférais avant quand il y avait un bouton grisé qui attendait que tout soit
coché pour se dégriser en mettant xx étapes restantes… pour qu'on sache où se situe le bouton et ce qu'on doit faire
pour passer à l'étape suivante ». Planches (état actuel, état d'avant, cinq pistes) puis planche interactive montrées ;
l'auteur a retenu la piste D et « bouton juste sous les étapes ».

## A1236 — Un bouton gris « n étapes restantes · Voir la suivante ↓ » à la place de « Continuer », juste sous les étapes

**Le constat.** Depuis A972 (v6.5), tant qu'il reste des étapes, la place de « Continuer » ne porte qu'un texte gris
« n étapes restantes ». Rien ne dit qu'un bouton viendra là, ni ce qu'il faut faire pour passer à la suite. Et le pied
du bloc vivait APRÈS « Repères de ce bloc » : la dernière étape cochée, il fallait encore défiler les repères pour
trouver le bouton.

**Décision.**
1. **Le texte redevient un bouton**, gris (`--amb-2`, filet `--line-strong`), à la même place et à la même hauteur
   (48 px) que « Continuer », en capsule comme lui, sur deux lignes : « 4 étapes restantes » (`.cr-n`, l'unité
   d'A922) puis « Voir la suivante ↓ » (`.cr-s`, bleu d'action). `contCtlHtml` l'émet, `[data-ovrest]` est gardé ;
   `ovAfterCheck` ne réécrit plus que `.cr-n`.
2. **Il répond** : un toucher appelle `ovVoirSuivante`, qui amène au centre de l'écran la PREMIÈRE étape non cochée
   du bloc (même compte qu'`ovAfterCheck` : une étape « au besoin » non cochée et les hypothèses d'une revue ne
   comptent pas) et l'entoure 1,4 s (`li.ck-voir`, anneau bleu de 3 px). Rien n'est coché, rien n'avance. Défilement
   doux, sauf mouvement réduit. C'est un geste VOULU : la règle 11 interdit le défilement automatique, pas celui qu'on
   demande.
3. **« Continuer » ne change pas** : caché tant qu'il reste des étapes (`hidden`, `aria-disabled`), il prend la place
   du bouton gris à la dernière coche, sans re-rendu.
4. **Le pied passe juste sous les étapes**, AVANT la bande « Repères de ce bloc » (`posBandHtml`, A397) : le gabarit
   compose `listeH`, `ctl`, puis `bandeH`.
5. Au téléphone (< 560 px effectifs), « Relire à voix haute » passe sur deux lignes dès que le bouton gris OU
   « Continuer » est à côté (la règle d'A973 étendue au bouton gris).

**Mesuré** (Chromium, Anaphylaxie d'exemple) : bouton gris 48 px à 390 et 1024 px, 58 px à 320 px (« 4 étapes
restantes » sur deux lignes) ; l'étape montrée arrive entière à l'écran aux trois largeurs. Témoin : section
« A1236 » d'`audit-doctrine`.

**Amende** A972 : elle avait écarté « garder le bouton et n'en changer que le dessin : il resterait une cible qui ne
répond pas ». Ce bouton-ci répond — il montre la suite —, ce qui lève l'objection ; l'état fermé `.btn.cont.idle` et
« Cochez les n restantes » (A534 § 2) restent purgés. **Amende** A397 pour la place de la bande des repères (sous le
pied), et A973 pour la règle des deux lignes.

**Formes écartées** (planches du 13/12/2026) :
- A, le bouton grisé sans effet au toucher : la cible morte qu'A972 refusait ;
- B, le bouton en contour qui se remplit à chaque coche : il a l'air actif avant de l'être, et redit « k/n étapes » ;
- C, une barre flottante au-dessus du quai : 60 px de contenu masqués en permanence, en plus du quai et de la capsule ;
- E, une place réservée en pointillés : trop discrète en urgence.
