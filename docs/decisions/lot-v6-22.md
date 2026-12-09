# Lot v6.22 — le rythme d'un geste se règle sur son compteur

Signalé par l'auteur le 09/12/2026, capture de la feuille d'un compteur à l'appui : « c'est un peu compliqué comme
fonctionnement, propose une interface simplifiée et unifiée pour limiter les mini options ». Trois pistes dessinées
sur maquette (téléphone, clair, avant / après) ; la piste A validée par l'auteur le même jour.

## A1194 — une phrase, trois réponses, sur la feuille du compteur

### Ce qui a été mesuré

Les mots de la Conduite sous un geste (« Pas encore », « C'est le moment », « Délai écoulé », A1175-A1176) avaient
**deux sources concurrentes**, réglées à deux endroits et dans deux vocabulaires :

1. sur l'ÉTAPE qui compte le geste : « Puis revient › Un passage sur N » (`repeat:'pass'`, `every`, A1173) ;
2. sur le COMPTEUR : « Le ＋ relance » un minuteur simple (`counter.timerId`, A440), dont l'échéance donne
   « Délai écoulé ».

`gstTag` lit la première, sinon la seconde. Rien à l'écran ne disait laquelle gagnait, ni que les deux répondaient à la
même question. La feuille du compteur portait en outre « Nom court », « Pas » et « Départ » au même niveau, alors
qu'ils ne se touchent presque jamais (A939).

### Ce qui change

**Aucun champ du modèle n'est ajouté, retiré ni converti** : la feuille du compteur devient le seul lieu qui LIT et
ÉCRIT les deux champs existants. La session (`gstTag`, `momentOf`, `momPass`) n'est pas touchée.

- `cnRythme(f,c)` rend `{m:'pass',n}`, `{m:'delai',t}` ou `{m:''}` — le passage d'abord, comme `gstTag`.
  `cnRythmeTxt` l'écrit (« un passage sur 2 », « après 3 min », « quand on veut ») ; `cnResume` le reprend dans la
  rangée résumée du compteur.
- La feuille d'un compteur (`tmSetCnHtml`) écrit **« Ce geste revient »** puis trois réponses en liste à coche
  (`.ry`, `role="radiogroup"`) : **Quand on veut** · **Un passage sur N** (pas-à-pas 2 à 9) · **Après un délai**
  (minutes, secondes, « Annoncer l'échéance »). Dessous, l'aperçu **« En session, la Conduite dira »** (`cnPvHtml`,
  `.tms-pv`) : la rangée du geste telle qu'elle paraîtra, avec ses mots.
- `cnRythmeSet(f,c,m,mem)` écrit le choix :
  - *passage* : `repeat:'pass'` et `every` sur TOUTES les étapes qui comptent ce geste ; refusé s'il n'y en a aucune
    (la réponse est alors grisée et dit pourquoi : « liez d'abord une étape ») ;
  - *délai* : reprend le minuteur simple déjà lié, sinon en crée un (« Délai ‹nom› », 3 min) et le lie ; les étapes
    quittent `pass` ;
  - *quand on veut* : les étapes quittent `pass`, le minuteur simple est délié. **Un minuteur en cycle n'est jamais
    délié par ce choix** (c'est « Le ＋ relance », resté sous « Plus de réglages »).
  - `mem` retient, le temps de la feuille, le N précédent et le lien précédent : revenir à sa réponse d'origine rend
    l'état d'origine (l'ACR d'exemple, qui porte un passage sur 2 ET un minuteur lié, se retrouve à l'identique).
    Un minuteur créé par la feuille et resté sans lanceur est retiré ; **un minuteur de l'auteur n'est jamais
    supprimé**.
- « Nom court », « Pas », « Départ » et « Le ＋ relance » passent sous un repli **« Plus de réglages »**
  (`details.sst-more.tms-plus`, `data-fold="tmsplus"`), fermé au départ, comme celui des réglages d'une étape (A1122).
  « Le ＋ relance » s'efface quand la réponse est « Après un délai » (le délai EST ce lien).
- Feuille d'une ÉTAPE qui compte un geste (`stepSetHtml`) : plus de « Un passage sur » ni de pas-à-pas ; à la place
  une rangée **« Revient un passage sur 2 · réglé sur le compteur « … » »** (`.sst-ry`, `data-sstcn`) qui ouvre la
  feuille du compteur. « Commence » passe au-dessus des liens, en liste. Une étape qui ne compte aucun geste garde sa
  grille « Puis revient » et son « Un passage sur N » (A1173 inchangée pour elle).
- Lier une étape à un compteur lui fait prendre le rythme de ce compteur ; la délier lui fait quitter `pass`.
  Exception : la PREMIÈRE étape à compter un geste encore sans rythme garde son « un passage sur N », qui devient
  celui du geste (sinon un réglage écrit avant le lien se perdait sans un mot).
- Supprimer un compteur depuis la feuille qui venait de lui créer son minuteur « Délai … » emporte ce minuteur s'il
  n'a pas d'autre lanceur (trouvé à la chasse aux bugs du lot : il restait orphelin dans la liste).

### Compatibilité

Une aide écrite avant ce lot s'ouvre et se joue à l'identique. Une aide qui porte les deux réglages se lit « Un
passage sur N » (la règle de `gstTag`), et son minuteur lié reste lié tant que l'auteur ne change pas de réponse.
Rien à faire sur le serveur ; `AI_PROMPT` ne change pas (il décrit le modèle, pas la feuille).

### Écarts avec la maquette, dits

- « Délai écoulé » est **bleu** (`.mo-go`), pas ambre : l'aperçu reprend la couleur de la vraie Conduite (A1175,
  règle 8 : le bleu est l'action).
- « Le ＋ relance » n'a pas disparu : il reste sous « Plus de réglages », parce qu'un compteur peut relancer un
  minuteur en cycle (A440) et que ce lien n'est pas un rythme.
- Le minuteur d'un délai reste une rangée ordinaire de la liste des minuteurs (cf. forme écartée 3).

### Formes écartées

1. **Piste B — le rythme sur l'étape seulement** (maquette) : écartée par l'auteur ; un geste compté par deux étapes
   aurait deux réglages à tenir d'accord.
2. **Piste C — un assistant en phrases** (maquette) : écartée par l'auteur ; une étape de plus pour le même réglage.
3. **Un champ « délai » propre au compteur** (`counter.delay`), le minuteur caché : aurait demandé un champ neuf,
   une conversion dans `migrate`, le prompt IA et une seconde horloge en session — pour un résultat que le lien
   existant donne déjà.
4. **Convertir d'office les aides qui portent les deux réglages** : rien ne l'exige, la lecture « passage d'abord »
   est déjà celle de la session.

### Vérification

- `tests.html`, groupe « A1194 — le rythme d'un geste, réglé sur son compteur » : lecture des trois réponses,
  écriture, refus sans étape, minuteur créé puis retiré, minuteur de l'auteur gardé, cycle jamais délié, aller-retour
  de l'ACR d'exemple à l'identique.
- `audit-doctrine`, section « v6.22 · A1194 » (12 témoins) et section « v5.33 · A383 » adaptée (3 témoins) : la
  feuille à 390 px, le repli fermé, les trois réponses, l'aperçu, la rangée de l'étape, une étape sans geste
  inchangée.
- Sondes jouées à la main avant le commit, à 390 px : ↶ après un changement de réponse rend l'état d'avant à
  l'identique et ↷ le refait ; `migrate` ne perd rien ; en « Essayer », un geste réglé « après un délai » dit « Pas
  encore » dès le premier ＋ et son minuteur tourne ; aucune erreur de page.
- WebKit n'était pas installé sur le poste de développement : `npm test` joué sur Chromium seul, la CI joue les deux.
