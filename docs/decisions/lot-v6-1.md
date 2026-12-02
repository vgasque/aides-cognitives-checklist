# Lot v6.1 — un cas sur un chapitre ; « Votre texte » dessiné comme en lecture (A904-A905)

> Fichier normatif. Les numéros A sont des adresses : ne jamais renuméroter.

**Origine.** L'auteur, sur une correction de cas clinique : « "Votre texte" : pas de meilleur moyen d'afficher ça ? Ça
fait liste et, quand il y a 50 lignes, c'est illisible » ; puis « pourquoi ne pas réutiliser ce qui existe déjà dans
les aides et les protocoles ? » ; puis, sur un protocole de traumatologie du membre inférieur (hanche, cheville,
genou, pied) : « si je suis interrogé que sur la cheville, peut-être pas nécessaire d'afficher la hanche ». Planche
« Votre texte, après un cas » (trois versions) ; décisions de l'auteur le 02/12/2026.

## A904 — Un cas clinique porte sur un chapitre ; « Tout le protocole » reste au choix, et il est retenu

> **Amendé par A906 (v6.2)** : par défaut, le cas porte sur tout le protocole ; « un chapitre à la fois » se choisit.

**Le défaut que la question a montré.** Un cas était écrit ET relu d'après le texte ENTIER de l'élément. Sur un
protocole fait de chapitres sans lien, un cas sur la cheville était donc relu contre la hanche et le genou : leurs
lignes remontaient en « manque ». Masquer la hanche à l'affichage n'aurait rien réglé.

**Décision.**
- **Un chapitre** est un titre `#` d'un texte rédigé, portant au moins trois lignes ; il faut au moins deux chapitres
  pour qu'un protocole en ait (`apprChapitres`). Un protocole qui ne s'organise qu'en `##`, ou qui n'a qu'un `#`,
  est d'un seul sujet : le cas porte sur tout, et rien ne change. Une aide forme un tout : rien ne change.
- **Le cas porte sur un chapitre** : l'IA ne reçoit que lui (`iaTexteMd`, au format de `iaTexte`, titre « élément —
  chapitre »), la relecture ne compare qu'à lui, « Votre texte » ne montre que lui. L'en-tête le nomme (« Cas fictif
  écrit par une IA · Urgences · Cheville »).
- **L'app propose, on change** (l'auteur : « l'app propose et on peut changer »). Le proposé est le premier chapitre
  pas joué récemment, sinon le plus anciennement joué (`apprChapPropose`, quatre retenus). « Changer de chapitre »,
  tant que le texte n'est pas montré, ouvre un menu : « Tout le protocole », puis chaque chapitre ; choisir écrit un
  nouveau cas (une nouvelle demande, faite par ce geste).
- **« Tout le protocole » est retenu pour cet élément** (l'auteur : « ce n'est pas une règle absolue, un protocole peut
  n'être que sur un seul sujet, dans ce cas il faut questionner sur tout le protocole ») : le cas suivant part sur le
  texte entier sans rien demander, jusqu'à ce qu'on choisisse de nouveau un chapitre. Ce choix et les chapitres joués
  restent sur l'appareil (`appr.ch`, borné, dans `ac-appr`), comme le reste de la révision.

**Formes écartées.** Lire les chapitres sur `##` (un protocole d'un seul sujet s'écrit en `##` : « Mesures
immédiates », « Corrections métaboliques » ne se jouent pas séparément). Demander le chapitre à chaque cas (un toucher
de plus pour le cas de la semaine, qui se lance d'un toucher). Deviner qu'un protocole est d'un seul sujet d'après son
texte. Garder le cas sur le texte entier et ne filtrer qu'à l'affichage.

## A905 — « Votre texte » est le texte de l'élément, dessiné comme en lecture, marqué par la relecture, replié (forme B)

**Décision.**
- **Le rendu de la lecture** (`mdRender`) : titres, puces, encadrés, tableaux. Une aide se rend par ses blocs dans
  l'ordre, avec les mots de la Page (`apprMdDeTexte` : un bloc devient un titre, ses étapes des puces). Les médias en
  sont retirés (`APPR_MEDIA_RX` : on compare des mots ; une vidéo ne se rejoue pas ici), les liens rendus inertes (on
  ne quitte pas la séance), les cases désactivées. Une réponse attendue d'une seule ligne garde sa rangée.
- **Le marquage** (`apprMarquer`) : chaque ligne que la relecture cite porte sa marque au bout — « manque » (neutre),
  « △ diffère » (ambre, ligne sur fond `--warn-soft`), « ≈ en partie » (neutre). Une ligne présente n'en porte aucune :
  retrouvée n'est pas juste, et rien n'est vert (règle 8). La comparaison se fait sans Markdown, guillemets, casse ni
  ponctuation finale (`apprNormCite`) ; une citation est cherchée dans la ligne, ou la ligne dans la citation.
- **Le repli — la forme B choisie par l'auteur** (« A pas trop long ? »). Les rubriques sans marque sont repliées,
  avec leur nombre de lignes (le repli de la lecture, A171, sans mémoire ici) ; une rubrique marquée est ouverte, dit
  son compte (« 2 manquent », « 1 diffère ») et ne montre que ses lignes marquées, les voisines derrière « + n autres
  lignes » (32 px, règle 9), qui les montre sur place. Un encadré reste visible : c'est la mise en garde de l'auteur
  (comme les avertissements des éditeurs, A806).
- **Sans relecture** (« Voir le texte », on se juge seul) : le texte entier, ouvert, sans marque.
- **La relecture se réduit** : un compte en tête (« 2 manquent · 1 diffère : marqués dans votre texte, plus bas ») ;
  la liste « Manque » ne garde que ce que l'app n'a pas retrouvé dans le texte — rien ne se perd. « Présent »,
  « Diffère » (vos mots, puis « Votre texte : … ») et « En partie » restent (amende A868 pour « Manque »).
- **Pas de bouton « Ouvrir le protocole » sous la correction** : il fermait la séance. Il reste à l'écran de fin.

**Formes écartées (planche « Votre texte, après un cas »).** La liste d'aujourd'hui, une ligne par rangée (les titres
de rubrique y ressemblaient aux consignes). Une liste « avec sa forme » inventée pour l'occasion : l'app sait déjà
dessiner ces textes. La forme A, le texte entier montré avec ses marques (le repli aide peu quand presque chaque
rubrique a un manque). Ne montrer que la relecture, le texte derrière un bouton (on perd où se place ce qui manque).
La Page d'une aide en place au téléphone : feuille large, illisible ajustée à la largeur (44 %). Le Schéma : il
dessine des blocs, pas des étapes, et ne peut pas porter une marque par ligne. Un fond vert sur les lignes présentes.

**Vérifié.** `tests.html` : `apprChapitres` (trois cas), `apprChapPropose`, `iaTexteMd`, `apprMdDeTexte`,
`apprNormCite`. `audit-doctrine`, section A904 A905 : onze contrôles (le proposé et ce que reçoit l'IA, le changement
de chapitre, « Tout le protocole » retenu, un protocole d'un seul sujet ; le rendu, les marques, le repli et son
compte, « + n autres lignes », le manque non retrouvé, sans relecture, aucune requête), rouges sur la v6.0.1.
Captures : 390 px, 360 px à 130 %, nuit, bureau. `npm run check`, `npm test`, `npm run audit` complet.

**Non vérifié.** Safari et iPhone. Une vraie relecture par une IA sur un long protocole : une citation qui ne serait
pas mot pour mot dans une seule ligne reste listée au lieu d'être marquée.
