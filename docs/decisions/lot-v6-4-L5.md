# Lot v6.4, L5 — la veille et ses réglages : une fenêtre, une pause, un ordre des issues, des filtres qui ne disent que l'état (A_L5_1-A_L5_5)

> Fichier normatif. Les jetons `A_L5_n` sont des adresses provisoires : l'intégrateur les renumérote (A915…) par
> remplacement, dans ce fichier, dans `index.html` et dans les harnais.

**Origine.** La revue d'usage de la v6.3 (planches 11 « Réglages de l'IA », 12 « Veille » et 15 « À supprimer »),
validées par l'auteur : « Planche 11 : OK » ; « Planche 12 : OK » ; « Planche 15 : OK ». Toutes les largeurs
ci-dessous ont été mesurées dans l'app (sonde Playwright, Chromium, 390 et 360 px, à 100 % et à 130 %), et la mesure
l'emporte sur la planche quand elles divergent.

## A_L5_1 — Une seule fenêtre « Veille et IA », une seule pause pour la veille (amende A852, A859, A865)

**Le constat.** La veille se réglait à deux endroits. Veille › « Réglages » ouvrait la fenêtre « Réglages de
veille » (`#veilleSetModal`), avec sa pause Active · Pause 7 jours · En pause. « Veille et IA » portait aussi un
interrupteur « Recherche des parutions », qui redisait la même pause sous une autre forme. Couper l'un changeait
l'autre, et rien à l'écran ne le disait.

**Décision.**
- **Une seule fenêtre.** `#veilleSetModal` est purgée : déclaration, `bindModalDismiss`, branche de `veilleRepaint`
  (règle 14). Veille › « Réglages » ouvre « Veille et IA » à sa racine. « n éléments à régler » ouvre directement
  la page de la veille (`data-vlset="els"`).
- **Les réglages de veille deviennent une page de cette fenêtre** (`_iaPg='veille'`, `IA_PG.veille` = « Réglages de
  veille », `IA_PG_OK`). On y retrouve « Vérifier maintenant », Où chercher, Sociétés suivies et « ＋ Ajouter », puis
  les Éléments, sous la tête de page commune (`iaPgTete`) et son retour. La page ne porte pas de pause : la pause vit
  à la racine.
- **Une seule pause, à la racine.** La carte de la veille montre son état (« vérifiée le … », « en pause jusqu'au
  … », « recherche en cours… », « pas encore vérifiée »), puis son sélecteur segmenté Active · Pause 7 jours · En
  pause (`apSegHtml`, `data-vlpause`). Dans la même carte, la rangée « Réglages de veille › » (« n sociétés · n
  éléments suivis ») ouvre la page. L'interrupteur « Recherche des parutions » disparaît. « Tout mettre en pause »
  reste et met la veille sur « En pause ».
- **L'ordre de la racine** : la veille, puis « Révision », puis l'intertitre « Avec votre IA » et les cartes de l'IA,
  inchangées (A896). L'intertitre « Sans IA » disparaît : le premier bloc se lit sans lui.
- **Les fenêtres que la page ouvre sont déclarées APRÈS `#iaSetModal`** : la veille d'un élément
  (`#veilleElModal`) et « Ajouter une source ». Sans cela, elles s'ouvraient SOUS la fenêtre qui les appelle, car
  l'empilement suit l'ordre du document (A616, A703, A898).
- **Le segment « Pause 7 jours »** porte 86 px de texte pour un tiers de 95 px à 360 px. La marge native de 6 px le
  passait sur deux lignes, d'où une marge de 2 px dans cette carte (`.vi-vl .seg-btn`). Sous texte agrandi
  (`html.zw360`, règle 10), il prend un libellé court, « 7 jours ». Le libellé long reste son nom accessible :
  `apSegHtml` accepte un troisième élément d'option, `.seg-long`/`.seg-court`.
- **La rangée de navigation s'appelle « Réglages de veille »**, du nom de la page qu'elle ouvre. La planche écrivait
  « Revues, sociétés, éléments suivis », qui passait sur deux lignes à 130 % (mesuré). Ce contenu est passé dans le
  sous-titre.
- **La page tient la règle du survol (A913).** Les éléments (`.su-card>.vl-el`) deviennent des rangées de page d'un
  bord à l'autre de la carte (`--amb-2`, filets en dégradé). Le lien « Site » (`.vl-a`) n'est plus souligné d'office,
  il l'est au survol, comme `.linkbtn` : un lien déjà souligné ne répondait pas. `audit-survol` couvre maintenant
  « Veille et IA › Réglages de veille ».

**Témoins.** `audit-doctrine`, section A856-A862 réécrite (en tête : pourquoi). Veille › « Réglages » ouvre
`#iaSetModal` à la racine, et `#veilleSetModal` n'existe plus. Une pause à trois choix, sans interrupteur qui la
redise. « Tout mettre en pause » la met sur « En pause ». La page de la veille a un titre et un retour, et pas de
pause. Section A863 : « Ajouter une source » s'ouvre AU-DESSUS de « Veille et IA » (`elementFromPoint`).
Section A852 : réglages et pause par leurs nouvelles portes. Sections A896 et A898 : les rangées `role="radio"` de
l'IA sont lues comme `.vi-row[role="radio"]`, car les boutons du segmenté sont aussi des radios. `audit-survol` :
écran « Veille et IA › Réglages de veille ».

**Formes écartées.**
- Garder les deux portes en les synchronisant. Deux contrôles d'un même état, c'est le défaut constaté.
- Mettre la pause sur la page de la veille. Elle redeviendrait invisible depuis la racine, là où « Tout mettre en
  pause » la change.
- Un interrupteur seul à la place des trois choix. Il perd « Pause 7 jours », la pause qui revient d'elle-même.

## A_L5_2 — Un seul ordre des issues : Lu · À confronter · Écarter (amende A869)

**Le constat.** La rangée d'une parution disait Lu · À confronter · Écarter. La fenêtre de lecture, Écarter ·
À confronter · Lu. Le même geste changeait de place d'un écran à l'autre.

**Décision.** Dans la fenêtre de lecture, le pied suit l'ordre de la rangée : « Lu » (bouton plein, défaut du
dialogue), « À confronter », puis « Écarter », à droite, à l'écart (`.ia-3>.ia-ec`, marge de 16 px). Chaque bouton
reste à la largeur de son mot (A869) : seul l'ordre change. Mesuré : à 360 px sous 130 %, le pied tient sur une
ligne (318 px), et aucun bouton ne passe sur deux lignes.

**Témoins.** `audit-doctrine`, sections A869, A871-A872 et A893 : l'ordre attendu devient « Lu|À confronter|Écarter »
(le titre du témoin le dit).

**Formes écartées.** Trois boutons à parts égales. A869 les avait écartés : « À confronter » passait sur deux lignes
à 360 px.

## A_L5_3 — Une fonction absente du serveur ne s'affiche pas aux utilisateurs : elle se dit dans Administration (amende A897)

**Le constat.** Quand la tâche de la veille app fermée n'était pas installée (`supabase/veille-cron.sql`), « Veille
et IA › Réglages détaillés » montrait à chaque compte « Chaque semaine — Pas installé sur le serveur ». Un membre ne
peut rien y faire.

**Décision.**
- **La section « App fermée » des réglages détaillés ne s'affiche que si elle sert** : compte connecté, veille
  active, et tâche vue par le serveur depuis moins de deux jours (`vjobDispo()`). La rangée « Pas installé » est
  retirée.
- **Administration › Règles** gagne une section « Veille app fermée » (`admVjobHtml`, avant les quotas). La rangée
  « Recherche chaque semaine par le serveur » y dit son état, « Installée » ou « Pas installée ». Installée, elle
  ajoute « Dernier passage le jj/mm. Chaque compte la règle dans « Veille et IA » ». Sinon, elle dit pourquoi les
  comptes ne voient pas le réglage, et le fichier à installer.

**Témoins.** `audit-doctrine`, section A897 réécrite : sans passage du serveur, la section est absente des réglages
détaillés et Administration dit « Pas installée » (avec `supabase/veille-cron.sql`). Témoin neuf : après un
passage, elle dit « Installée ».

**Formes écartées.** Garder la rangée grisée pour tout le monde (c'était l'état d'avant). La cacher aussi dans
Administration, où plus personne ne saurait qu'elle manque.

## A_L5_4 — Les filtres ne disent que l'état ; la source s'écrit sur la parution ; la HAS et la SFMU dans la liste (amende A889, A890)

**Le constat.** Les filtres de la veille mêlaient des ÉTATS (À lire, En avant, Lues, Écartées) et une SOURCE
(« Sociétés »). Une parution de la HAS rapprochée d'un élément apparaissait à la fois dans « À lire » et dans
« Sociétés ». « Tout marquer lu » de l'onglet « Sociétés » marquait aussi des parutions jamais montrées. « Lues »
ne voulait donc plus dire seulement « marquée Lu ».

**Décision.**
- **Quatre filtres, des états seulement** : « À lire · n », « En avant (· n) », « Lues », « Écartées »
  (`.vl-tabs`), sur une ligne. L'onglet « Sociétés » part, avec `veilleSocHtml` et son compte.
- **La source s'écrit sur la parution**, en surtitre de capitales (`.vl-src`, `veilleSrc`). Pour une parution de la
  HAS ou de la SFMU, c'est le nom court de la source (`VEILLE_FX[…].c`). Pour un article PubMed, c'est la société
  dont la revue est suivie (« Resuscitation » → ERC), à défaut « PubMed ». La revue reste sur la ligne de date si
  elle ne redit pas la source. **Fait autrement que la planche** : celle-ci écrivait « Recommandations · ERC » sur
  une carte seule. Dans la liste, le type est déjà l'intertitre du groupe, et il n'est pas redit sur chaque rangée.
- **La HAS et la SFMU rejoignent la liste comme les autres.** Ce qui rejoint un élément est dans « À lire », rangé par
  importance avec PubMed, rapproché d'abord (A890). Le reste suit au bas de « À lire », replié par source (« HAS,
  autres sujets · n », `details[data-fold="vlfx…"]`, `veilleFxResteHtml`). Le rapprochement ne cache donc rien, et
  la pastille de la porte ne compte toujours que le rapproché. **« Tout marquer lu » est dans le repli**, à partir de
  trois parutions : on ne marque pas lu ce qu'on n'a pas vu. Le message dit où les retrouver (« Vous les retrouvez
  dans « Lues » »).
- **« Pas encore reçues »** quand la HAS ou la SFMU sont suivies mais n'ont pas encore été interrogées : une ligne
  vide qui dit quand elles arrivent (une fois par jour, à la prochaine recherche). Ce n'est pas un repli vide.
- **Un seul sens pour « lues »** : marquée par le geste « Lu », par moi ou par l'équipe (A892). Plus rien n'entre dans
  « Lues » sans ce geste à l'écran.
- **Mesuré.** À 12 px de marge, les quatre filtres demandaient 346 px pour 328 disponibles à 360 px (deux lignes).
  À 8 px sous `html.zw400`, ils prennent 314 px avec des comptes à deux chiffres : une ligne de 430 à 360 px, à
  100 %. **Limite dite** : sous 130 % à 390 px ou moins, il reste 245 à 268 px, et les filtres passent sur deux
  lignes sans rien perdre. Aucune marge ni taille admise (plancher de 11 px, cibles de 32 px) ne les fait tenir.

**Témoins.** `audit-doctrine`, section A888-A889 réécrite (en tête : pourquoi). Les onglets sont « À lire · 3|En
avant|Lues|Écartées ». Les surtitres sont « HAS|ERC|SFMU », et la ligne de date de la HAS est « 11/2026 » seule.
Les replis « HAS, autres sujets · 4 » et « SFMU, autres sujets · 1 » viennent APRÈS la liste. « Pas encore
reçues » avant toute lecture des deux sources. Une seule ligne d'onglets à 390 px. Le reste est compté dans les
replis.

**Formes écartées.**
- Un sélecteur segmenté pour les quatre filtres. A869 l'avait écarté au-delà de trois choix : les mots ne tiennent
  pas.
- Un onglet caché derrière un défilement horizontal (A889).
- Garder « Sociétés » comme cinquième filtre : c'est le mélange constaté.
- Un « Tout marquer lu » hors du repli : il marquerait ce qui n'est pas montré.

## A_L5_5 — La carte « Veille » quitte « À faire » (amende A852)

**Le constat.** La porte « Veille » apparaissait deux fois de suite : dans Moi › À suivre, puis en tête de la page
« À faire », juste en dessous.

**Décision.** « À faire » ne porte plus de porte « Veille » (`suiviViewHtml` sans `veilleDoorHtml`). Moi › À suivre
garde la sienne, avec son compte.

**Témoins.** `audit-doctrine`, section A856-A862 : « À faire » n'a plus de porte « Veille », ni dans son HTML ni dans
le DOM, et Moi › À suivre l'a toujours (`.me-doors [data-vldoor]`).

**Formes écartées.** La garder dans « À faire » et la retirer de Moi. Moi › À suivre est le point d'entrée commun de
la veille, d'« Apprendre » et d'« À faire ».
