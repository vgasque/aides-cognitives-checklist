# Lot v6.4, L3 — l'accueil, la recherche et les bibliothèques (A_L3_1 à A_L3_5)

> Fichier normatif. Les jetons `A_L3_n` sont provisoires : ils prennent leur numéro A définitif à l'intégration du
> lot v6.4 (renuméroter ici, dans le code et dans les harnais qui les citent, en une passe).

**Origine.** La revue d'usage de la v6.3 (planches 6, 7, 8, 15, 16 et 19), validée point par point par l'auteur. Cinq
décisions. Rien sur le serveur. Aucun champ du modèle n'est ajouté ni retiré (règle 12 non engagée).

**Comment on a mesuré.** Une sonde Playwright sur la v6.3.1 (Chromium, 390 × 844 au toucher et 1280 × 860), compte
d'essai monté dans la page : Perso avec les deux aides d'exemple, une bibliothèque partagée « SMUR » (catégorie
« Réanimation », une copie de l'ACR « à relire »), une collection « Garde SMUR » qui contient l'ACR. Le témoin qui en
est tiré (`audit-doctrine`, section « Accueil · lot v6.4 L3 … ») échoue sur la v6.3.1 (28 contrôles sur 30) et passe
sur ce lot (30 sur 30).

## A_L3_1 — « à relire » est du texte gris, sans △, à ses trois niveaux ; « Relecture · n » est neutre

**Amende A347** (les états d'attente en badges à glyphe), **A338** (un seul état par rangée), **A601** (le compte
« △ n à relire » en ambre de la racine du catalogue), **A627** (sa place dans les volets, gardée). **A702 tient.**

**Le constat.** Le même « à relire » se disait de trois façons : un badge gris à fond et à glyphe sur la rangée
(« △ À relire »), un compte en ambre au gras 700 sur une catégorie et une bibliothèque (« △ 1 à relire »), et rien
d'autre que le registre. Or la règle 8 réserve l'ambre à ce qui fait SE TROMPER en soin (dose, dilution, seuil) et à
l'échéance. Un élément « à relire » n'est pas dangereux. C'est une tâche d'auteur, et son ambre faisait concurrence
au seul ambre qui compte sur ces rangées, « △ À revérifier » (A702). Dans l'éditeur, « △ 12 » se lisait comme un
second statut à côté de « △ À relire ».

**Décision.**
- **La rangée** : « SMUR · adulte · à relire ». Le statut prend l'encre et le poids de la sous-ligne, sans fond ni
  glyphe : « brouillon » (« brouillon · avec une IA », A900), « à relire », « à compléter » (toujours touchable,
  A460), « sans date ». Le badge `.dir-st.b` est purgé (règle 14).
- **L'échéance ne se tait plus derrière le statut** (amende A338) : « à relire · △ À revérifier 03/2024 ». Un état
  d'auteur et un état du contenu ne sont pas le même registre : A338 n'en gardait qu'un, et l'échéance, la seule en
  ambre, disparaissait derrière le gris.
- **La catégorie et la bibliothèque** : « 1 à relire », en texte gris (`.ctg-w` au poids 400, encre `--ink-2`), sans
  △. Au téléphone, le compte d'une bibliothèque passe dans sa sous-ligne : « vous seul · 2 éléments · 2 à relire »
  (`warnBas`). En volets, il y était déjà (A627).
- **Le filtre « Tout › À relire » reste.** Ce qu'on retire, c'est la couleur, pas l'accès.
- **L'éditeur** : « Relecture · 12 », neutre (bordure et fond du travail, encre `--ink-2`), même liste au toucher. Le
  nom accessible commence par le texte vu (« Relecture · 12 remarques », WCAG 2.5.3).
- **MESURÉ** : « Relecture · 12 » occupe 102 px contre 52 pour « △ 12 ». Il pousse « ⋯ » hors de l'écran de 43 px à
  320 et de 15 px à 360. À 390, il tient. Quand la rangée ne tient plus, et seulement alors, le mot cède à une icône
  neutre et le compte reste (`hdrRevFit`, classe `.court`). La rangée est MESURÉE (les boîtes des boutons, pas
  `scrollWidth`, que les halos `::after` faussent toujours de 4 px), et rejouée à chaque palier (`syncZoomWidth`) ET
  quand la rangée change sans changer de largeur : « Essayer », ↶ et « Enregistré » apparaissent après le premier
  compte (mesuré par le témoin ECAM : « ⋯ » finissait à 339 px à 320). Un `MutationObserver` sur l'attribut `hidden`
  et le texte des voisins, un `ResizeObserver` sur l'en-tête, une passe par image au plus ; `class` n'est jamais
  observé (`court` est posé là, pas de boucle).

**Formes écartées.**
- *Garder l'ambre sur les comptes des catégories* (A601) : c'est précisément ce que la règle 8 interdit.
- *Resserrer « Relecture » au palier `zw400`* : le mot disparaissait à 390, où il tient (mesuré). La mesure décide.
- *Effacer le sur-titre « ÉDITION » pour faire de la place* : c'est l'indicateur de mode, à plancher (A520).

**Témoin ajusté** : A621 (« · » jamais en tête de ligne) mesurait un renvoi à la ligne que le statut court ne
provoque plus à 390 px ; le nom de bibliothèque de son décor est allongé, la propriété mesurée est la même.

**Hors lot, laissé tel quel et signalé.** Le badge d'en-tête et le sélecteur d'état des éditeurs (`statusLbl` :
« ○ Brouillon », « △ À relire ») sont la zone du lot L4. La même règle s'y appliquerait.

## A_L3_2 — On cherche toujours partout ; le contexte d'où l'on part passe en tête

**Amende A447** (le titre « Résultats — ‹ bibliothèque › », les puces des crans sous les résultats), **A365** (taper
ramène à l'onglet Accueil), **A556** (les crans de type seulement au téléphone), **J88** (« un filtre posé agit aussi
en recherche », v5.6) pour la bibliothèque, la catégorie, la collection et « À relire ». Le type reste un filtre.
**Garde A600** (recherche partout), **A735-A741, A740, A750.**

**Le constat, mesuré sur la v6.3.1.**
- **Depuis une collection** (« Garde SMUR », qui ne contient que l'ACR), « anaphyl » rendait « Résultats — toutes les
  bibliothèques — 0 élément », puis « Aucun résultat · Rien ne correspond à cette recherche. ». L'Anaphylaxie existe,
  ailleurs. Le titre affirmait « toutes les bibliothèques » et le compte, zéro : deux affirmations fausses, sans sortie.
- **Sous une catégorie posée à l'accueil** (Urgences), « adrenaline » ne rendait que l'Anaphylaxie, sous le même titre.
  L'ACR, rangé dans une autre catégorie, avait disparu.
- **Depuis Bibliothèques › SMUR › Réanimation**, ou depuis « Tout » filtré sur SMUR, taper basculait à l'onglet
  Accueil (A365). La catégorie, le filtre et l'onglet étaient perdus.
- **Pendant une recherche**, l'écran restait titré « Aides ▾ », avec « Sélectionner » et « Affichage ». Au bureau, les
  crans Tout · Aides · Protocoles n'existaient pas du tout (ils vivent dans le dock du téléphone).
- **Le vide** disait trois fois la même chose (« 0 élément », « Aucun résultat », « Rien ne correspond ») et ne
  proposait rien.

**Décision.**
- **Le corpus est toujours l'union** (`srchNeutre`). Les crans posés (collection, bibliothèque, catégorie, « À
  relire » à l'accueil ; bibliothèque, catégorie, filtres de « Tout » au catalogue) deviennent le **contexte**
  (`srchCtx`) : « Dans ‹ contexte › · n », puis « Ailleurs · m ». L'ordre de pertinence (A735) est gardé de part et
  d'autre (`srchSplit`). Sans contexte, une liste plate, comme avant.
- **Aucun 0 quand l'élément existe ailleurs.** Un « Dans » vide ne montre pas sa tête : une phrase grise le dit
  (« Rien dans « Garde SMUR » — ailleurs, oui. »), puis « Ailleurs ».
- **Le contexte est une pastille qu'on retire** (« Dans : Garde SMUR × », `data-srchctx`). Le ✕ rend la liste plate
  pour cette requête (`state.qNoCtx`, oublié quand le champ se vide). Il ne retire pas la collection elle-même : on la
  retrouve en vidant le champ.
- **Depuis Bibliothèques, la recherche reste dans le catalogue** : la saisie ne change plus d'onglet, et la loupe de
  la barre d'onglets non plus (`tbSearchOpen`). L'écran garde son « ‹ » et ses volets. Le contenu devient les
  résultats. Depuis Moi, Sessions et les autres onglets, A365 tient.
- **L'écran prend le titre de la requête** (« « anaphyl » »), plus « Aides ▾ » : la liste mêle aides et protocoles.
  Ni « Sélectionner » ni « Affichage » pendant une recherche. Une collection ouverte garde son « ‹ Accueil ».
- **UN compte, à côté des crans Tout · Aides · Protocoles, qui restent** : « 2 résultats » (« n documents » si seuls
  des documents répondent). Au téléphone, dans le dock, à la suite des crans (`syncDockFilt(avail, compte)`). Au
  bureau, dans la page, sous le titre (`.srch-bar`), avec les mêmes crans et le même écouteur.
- **Le vide dit UNE phrase** (« Aucune aide ni protocole ne contient « convulsion ». », au type près, et « aucun
  document joint » quand des documents sont indexés) **et donne sa piste** : la racine d'un mot long qui trouve
  quelque chose (« Essayer « cardiaque » » pour « cardiaquement », `srchVoisin` : jamais sous 5 lettres ni sous
  60 % du mot, proposée seulement si elle rend un résultat), sinon « Essayez un mot plus court ou un autre mot du
  titre. ». Le renvoi vers l'autre type (`crossHitsHtml`) reste une piste quand un type est choisi.
- **Fait autrement que la planche, et pourquoi.** La planche proposait deux pistes : « chercher dans les documents »
  et « une orthographe voisine ». MESURÉ : chaque recherche parcourt déjà les documents joints (index intégral,
  `docHits`), et l'orthographe voisine est déjà tentée d'office (A739, une à trois lettres d'écart : « cardiaquexyz »
  et « anaphylaxiezz » s'y corrigent seuls). Deux boutons qui referaient la même recherche seraient des boutons
  morts. La phrase dit donc que les documents ont été lus, et la piste restante est celle qu'A739 ne couvre pas :
  la racine.
- **Les documents** (« Dans les documents ») restent un groupe à part, après la liste, cherchés dans l'union. Ils ne
  sont pas partagés en « Dans / Ailleurs » : une ligne par fichier, qui nomme son élément.
- **Purgé (règle 14)** : `homeResTitle`, les trois `listTitle` et `countLbl` des configurations.
- **Témoin réécrit** : « v5.6 · un filtre posé agit aussi en recherche » (J88) affirmait que poser une catégorie
  RESTREINT les résultats. Il mesure désormais que la catégorie passe en tête (« Dans … »), que le total ne baisse
  pas, que changer de catégorie change la tête, et que la retirer rend la liste plate.

**Formes écartées.**
- *Chercher dans le contexte seul, avec un lien « Chercher partout »* (le dessin d'A447) : c'est ce qui affichait 0.
- *Basculer à l'Accueil en tapant* (A365) depuis Bibliothèques : le contexte, la seule chose que l'on sait de la
  recherche, était perdu.
- *Le type comme contexte* : c'est un filtre que l'on règle sur les résultats, il reste en crans.
- *Deux boutons « Chercher dans les documents » et « Orthographe voisine »* : voir « fait autrement » ci-dessus.

## A_L3_3 — Une seule bibliothèque : l'onglet ouvre sa liste ; la colonne ne redit ni « Tout » ni « Accès direct »

**Amende A601** (la racine « Tout » puis les bibliothèques), **A606**, **A493** (« Tout » en tête des collections de
la colonne). **Reprend A489** (« une seule bibliothèque : ni Toutes ni Gérer », la rangée seule EST « Toutes »).

**Le constat.** Avec une seule bibliothèque (Perso, sans compte, ou un compte qui n'en a qu'une), la racine de
Bibliothèques rendait « Tout · 2 » puis « Vos bibliothèques › Perso · 2 » : deux portes vers la même liste, et un mot
« Tout » qui ne rassemble rien. Au bureau, la colonne montrait sous Collections « Tout » et « Accès direct ». Le
premier redisait « Accueil », deux rangées plus haut. Le second redisait le groupe « Accès direct » de l'accueil.

**Décision.**
- **Au téléphone, l'onglet ouvre la liste de la bibliothèque, titrée de son nom** (« Bibliothèque · vous seul »,
  « Perso », « 2 éléments · 2 à relire »). C'est la liste de « Tout » (`cnav={tout:true}`) : filtres, tri, sélection.
  Il n'y a pas de filtre Bibliothèque (`ctgFiltresHtml(true)`). Suivent « Gérer les catégories », « Gérer la
  bibliothèque » et « Partager avec une équipe… », selon les droits. Aucun « ‹ » : c'est la racine (`ctgDepth`
  vaut 0 ; une catégorie ouverte y revient en un cran).
- **En volets**, pas de rangée « Tout ». La bibliothèque est la courante (« Votre bibliothèque »), ses catégories sont
  ouvertes dans la colonne, et la liste de droite est la sienne.
- **Dès qu'une deuxième bibliothèque arrive, « Tout » revient** (rangée en volets ; au téléphone, la liste qu'on
  regardait devient « Tout », avec son filtre Bibliothèque). Rien n'est retenu.
- **La colonne du bureau** ne garde sous Collections que les collections créées et « Nouvelle collection ». On sort
  d'une collection par « Accueil », en tête de la colonne (`[data-navaides]`), qui la retire désormais (et la
  catégorie ou la bibliothèque posées) sur place. `HS_RING` et `.hs-ring` sont purgés.
- **« Toutes les aides et protocoles »** reste en pied de l'accueil.
- **Une catégorie ouverte depuis la liste unique** garde la bibliothèque : sous le « Tout » implicite (`cnav.lib`
  absent), la porte d'une catégorie prend la clé de la bibliothèque unique (témoin A800 : la catégorie choisie en bas
  de la colonne ne s'ouvrait plus).
- **Témoins réécrits** : A490-A493 (la colonne sans « Tout »), A586 (les liens #bibliotheques et #bibliotheque=perso
  se mesurent avec deux bibliothèques, seule configuration où la racine existe), `audit-flottants` (idem).
- **Fait autrement que la planche** : les catégories en pastilles de la maquette sont le filtre « Catégorie » de la
  liste (le même menu que « Tout »). Une rangée de pastilles aurait été une seconde porte au même endroit.

**Formes écartées.**
- *Garder « Tout » au-dessus d'une seule bibliothèque* : deux portes, une liste.
- *Ouvrir la bibliothèque sur ses catégories, au téléphone* : c'est un écran de plus avant le premier élément.

## A_L3_4 — « Ouvertes récemment » ne redit pas l'Accès direct

**Amende A606** (le bas du lanceur).

**Le constat** (planche 15, « à taire »). Après une session, l'ACR paraissait deux fois sur l'accueil : en tuile
d'Accès direct et dans « Ouvertes récemment », juste dessous.

**Décision.** Un élément déjà en tuile n'entre pas dans « Ouvertes récemment » (`lanceurBasHtml(…, enTuile)`). Les
cinq places vont aux suivants. Une session vive n'y était déjà pas (« En cours », A523).

## A_L3_5 — Moi › « Journal : étiquettes et synchro »

**Amende A880** (le nom de la section « Sessions et journal »).

**Le constat** (planche 16). La rangée « Sessions et journal » de Moi se lisait comme une seconde porte vers l'onglet
Sessions. Elle règle en fait le journal des sessions : les étiquettes (le vocabulaire des repères) et la
synchronisation de l'historique.

**Décision.** La rangée et sa page s'appellent « Journal : étiquettes et synchro » (`ME_SECS.sess`, racine de Moi).
L'onglet Sessions ne change pas. Aucun lien d'application (`#…`) ni aucune étape du guide ne citait l'ancien nom.

**Forme écartée.** *Fusionner la section avec l'onglet Sessions* : refusée par l'auteur.
