# Lot v6.5 — fragment E : l'éditeur d'aide en sommaire puis section, le protocole qui dit son état une fois, les versions qui disent d'où elles viennent (A997-A1005)

> Fragment normatif du lot v6.5 (planches 6, 16 et 17, variante A). Les numéros A sont des adresses : ne jamais
> renuméroter. Plage attribuée : A997-A1006 ; **A1006 n'est pas attribué**.

**Origine.** La revue d'usage de la v6.4.0, planches 6 (« L'éditeur d'aide »), 16 (« Le protocole ») et 17 (« Versions »).
Mesuré sur l'ACR d'exemple au téléphone (390 × 844) : l'éditeur faisait 5,6 écrans de haut pour 136 commandes, le
bouton flottant « Ajouter » recouvrait de 1 à 4 commandes à 9 positions de défilement sur 10, et le sommaire de
8 pastilles n'en montrait que 3 entières. Sur un protocole en brouillon, « Brouillon » se lisait trois fois (pastille
d'en-tête, pastille sous le titre, bandeau).

## A997 — Au téléphone, l'éditeur d'aide s'ouvre sur un sommaire d'un écran ; une rangée ouvre sa section seule

**Amende A912** (la page longue et son sommaire collant ne valent plus qu'à partir de 1000 px) ; **amende A465**
(le repli de l'Identité n'existe plus sous 1000 px) ; prolonge A938 (la rangée résumée des minuteurs) et A521 (un
bloc s'ouvre sur sa page).

**Décision.**
- Sous 1000 px (`edSomOn()` : `state.view==='edit'` et pas `mqReadWide`), l'éditeur d'aide s'ouvre sur un
  **sommaire** : une rangée résumée par section, dans l'ordre de la lecture — **Identité** (code · catégorie),
  **Quand l'utiliser** (« 3 critères · 2 diagnostics »), **Ne pas oublier** (le compte), **Parcours** (une rangée par
  bloc, numérotée, puis « ＋ Ajouter un bloc »), **À tout moment** (« 1 complication · 1 revue »), **Minuteurs et
  compteurs** (« 2 · 2 »), **Repères, références, contexte** (« 2 · 1 » : repères · références), puis la rangée
  teintée des **remarques** (« 1 remarque » et sa première cible) quand la relecture en a.
- Toucher une rangée ouvre **la section seule** ; « ‹ » (et le retour système, un niveau de `_H_LAYERS`) ramène au
  sommaire, à sa position de défilement ; un second « ‹ » quitte l'éditeur. Une rangée de bloc ouvre la page du bloc
  (A521, inchangé).
- **Ce n'est pas une réécriture, c'est une navigation.** Le DOM reste celui de l'éditeur entier (les rendus de
  section existants) : `edSomTag` pose une zone (`data-edz`) sur chaque enfant direct de `main`, et trois classes sur
  `<body>` — `ed-nav`, `ed-som`, `ed-sec` — masquent le reste, exactement comme `ed-ov` / `ed-focus` depuis A521.
  Conséquence voulue : **aucune saisie ne se perd en changeant de section** (le brouillon, le focus et
  `edRedoKeepFocus` ne voient aucun re-rendu ; changer de section ne rend rien).
- Les résumés sont calculés par une fonction pure, `edSomResume(f)` (testée), et **repeints sur place** au retour au
  sommaire (`edSomPaint`) : ils suivent ce qui vient d'être écrit.
- **Disparaissent sous 1000 px** : les pastilles collantes `.ed-secs` (le sommaire est l'écran), la porte flottante
  « Ajouter » (A998), « Modifier ⌄ » de l'Identité (l'Identité est une section, toujours dépliée), et le compte de
  relecture de l'en-tête tant qu'on est au sommaire (la rangée des remarques le dit déjà).
- Les blocs qu'une complication ouvre et qu'aucune suite du parcours n'atteint (`edHorsParcours`, même calcul que la
  lecture) se rangent dans « À tout moment », avec leur complication, pas dans le Parcours.
- Une aide neuve et sans titre s'ouvre directement sur « Identité » (il faut la nommer d'abord, A465).
- Pendant un déplacement (prendre / poser), la zone du parcours entière se montre : on pose ailleurs.
- « Réordonner » (A808) reste sur le sommaire. Il tient la rangée posée sous le doigt en défilant : le sommaire tenant
  dans un écran, le tri donne de la course à la page (`min-height` d'un écran et demi pendant le tri seulement ;
  mesuré sans : la rangée posée finissait 96 px plus bas que le doigt).
- **Le bureau (≥ 1000 px) garde la page longue à côté de sa structure**, ses pastilles et sa porte : rien n'y change.
- Mesuré après (ACR d'exemple, 390 × 844) : 1,3 écran à l'ouverture, les rangées tenant toutes dans le premier ;
  16 commandes au lieu de 126 à 136. Le schéma (« aperçu automatique ») reste sous les rangées, replié.

**Coût, assumé par la planche.** Un toucher de plus pour corriger une étape (ouvrir son bloc).

**Formes écartées.**
- **Variante B, « modifier en lisant »** (l'écran de lecture passe en mode « Modification », un crayon par carte,
  « Essayer » disparaît) : écartée par l'auteur sur planche — elle revient sur l'existence d'un éditeur séparé.
- Un rendu par section (re-rendre `main` à chaque rangée) : écarté, il aurait perdu le focus et obligé à réécrire
  les écouteurs ; le masquage par classes ne coûte rien et garde la saisie.
- Compter les surveillances avec les repères dans « Repères, références, contexte » (« 5 · 1 » sur l'ACR) : écarté,
  la planche dit « 2 · 1 » ; les surveillances sont dites au nom accessible de la rangée.
- ⚠ Piège payé : la `<nav>` du sommaire s'est d'abord appelée `ed-som`, comme la classe d'état de `<body>` — la règle
  `.ed-som{display:flex}` s'appliquait alors à `<body>` et la page faisait 648 px de large sur un écran de 390. La
  `<nav>` s'appelle `eso-nav` ; la rangée `.eso-row` est une GRILLE à piste `minmax(0,1fr)` (en flex, le résumé ellipsé
  comptait dans la largeur minimale de la page).

## A998 — Chaque section porte son « ＋ Ajouter » ; la porte flottante quitte le téléphone

**Amende A441 et A446** (la porte « Ajouter » unique, collante, ne vaut plus qu'à partir de 1000 px).

**Décision.**
- Sous 1000 px, la porte flottante `#edAddOpen` n'est plus affichée. Chaque section se termine par son
  « ＋ Ajouter » (`edSecAddHtml`, table `ED_SEC_ADD`) : le Parcours ajoute un bloc ou une décision ; « Quand
  l'utiliser » un diagnostic différentiel ; « À tout moment » une complication ou une revue ; « Minuteurs et
  compteurs » un minuteur, un chronomètre ou un compteur ; « Repères, références, contexte » une surveillance, un
  repère, une image, un document ou une référence.
- Un seul type : il s'ajoute d'un toucher. Plusieurs : **la même feuille « Ajouter »**, réduite aux types de la
  section (`edAddOpen(f,seuls)`, `edPaletteHtml(seuls)`) — pas une seconde palette.
- Les listes gardent leur propre invitation (« ＋ Ajouter un critère », A807).
- **Défaut corrigé en passant** : « Ajouter › Bloc d'étapes » ouvrait le DERNIER `.blk` du document, qui peut être une
  revue « à tout moment » ; la cible est désormais `.ed-pec .blk` (`CIBLE` dans `edAdd`). Le titre tapé juste après
  l'ajout allait dans la revue.

- **Second défaut corrigé** : une ligne de liste ajoutée prend le focus AVANT le calcul de sa position (`edListVoir`).
  Au focus, la ligne déplie son détail (A807 : 142 px mesurés sur un repère) ; calculée avant, la position était juste
  puis l'ancrage de défilement du navigateur la décalait d'autant — dans une section ouverte seule, le titre de la
  liste sortait de l'écran (−73 px mesurés).

**Forme écartée.** Garder la porte flottante au téléphone, plus petite : c'est elle qui recouvrait les commandes.

## A999 — « n remarque(s) », plus « Relecture · n »

**Amende A933** (le compte reste neutre, sans △ ; seuls ses mots changent).

**Décision.** Le compte de l'en-tête de l'éditeur d'aide se lit « 1 remarque », « 12 remarques » ; son nom
accessible « n remarque(s) de relecture » commence par le texte vu (WCAG 2.5.3). Le volet de relecture titre de même
« n remarque(s) ». La mesure d'A933 tient (`hdrRevFit` : le mot cède à l'icône quand la rangée ne tient pas) ; elle
est rejouée quand on entre dans une section, où le compte réapparaît.

## A1000 — Un protocole dit son état une fois, sous le titre, avec sa conséquence

**Amende A460** (le brouillon par défaut reste ; ce sont ses trois redites qui partent).

**Décision.** En lecture d'un protocole, l'état non validé se dit **une seule fois**, sous le titre, en texte gris
(A933) : « ○ Brouillon · pas encore validé pour l'usage clinique », ou « △ À relire · signalé à relire avant
validation » (`protoEtatHtml`, pure, testée). Le bandeau et la pastille d'en-tête sont retirés de la lecture ; la
pastille d'état sous le titre ne reste que pour un protocole validé. L'éditeur de protocole garde sa pastille
d'état (c'est là qu'on le change).

**Forme écartée.** Garder le bandeau « pour être sûr » : trois redites ne rendaient pas l'état plus lisible, elles
repoussaient le texte d'un tiers d'écran.

## A1001 — « Modifier » dans l'en-tête d'un protocole

**Décision.** Qui peut modifier un protocole (`canEditFiche`) trouve « Modifier » dans l'en-tête de sa lecture
(`#hdrEdit`, peint par `applyViewChrome`) — hors aperçu d'essai. La rangée « Modifier » quitte alors le menu ⋯ ; pour
un lecteur, le menu garde la rangée inerte « Modifier · lecture seule », qui dit pourquoi.

**Portée.** Les protocoles seulement : le menu ⋯ d'une AIDE appartient à une autre planche du lot.

## A1002 — Le thème quitte l'en-tête d'un protocole : `#hdrTheme` est purgé

**Amende A519** (qui laissait un raccourci de thème dans l'en-tête d'un protocole).

**Décision.** Le bouton `#hdrTheme` n'existait plus que sur un protocole. Il est purgé (règle 14 : le bouton, ses
règles `.hdr-theme`, sa peinture dans `applyTheme`, son écouteur, les commentaires). Le thème se change, comme sur
une aide, par la rangée « Thème : … » du menu ⋯ (`themeMenuRow`), et dans Moi › Affichage.

## A1003 — « Document (PDF) » ouvre le sélecteur de fichier tant qu'il n'y a aucun PDF à proposer

**Précise A845-A846** (inchangées dès qu'un PDF existe).

**Décision.** `attAddMenu` : si `pdfCatalog(entity)` est vide — aucun PDF dans l'élément ni dans les espaces
lisibles —, « Ajouter › Document (PDF) » ouvre directement le sélecteur de fichier, sans le menu intermédiaire dont
la seule ligne était « Joindre un PDF… ». Vaut pour les deux éditeurs. Dès qu'un PDF existe, le choix d'A845-A846
revient, intact.

## A1004 — « Versions précédentes » : chaque ligne dit d'où elle vient

**Amende A661** (la fenêtre des versions) ; le libellé « Ma version écrasée » du menu d'un protocole et de l'éditeur
d'aide devient « Versions ».

**Décision.**
- **Un titre**, « Versions précédentes », partagée ou non : « Récupérer ma version écrasée » a vécu.
- Chaque ligne porte sa date (« 3 déc. · 21:41 », l'année seulement quand elle diffère) et, dessous, **son
  origine** : « avant modification », « remplacée par un autre appareil » (dans une bibliothèque : « remplacée par un
  coéquipier ou un autre appareil »), « avant restauration ».
- L'origine est **écrite avec la version** : le champ `src` de l'enregistrement du store `backups` (`'edit'`,
  `'sync'`, `'rest'`). Ce n'est pas un champ du modèle d'une aide : rien à migrer, rien ne voyage. Une version
  d'avant ce lot n'a pas de `src` : sa ligne ne dit que sa date — on n'invente pas une origine.
- La phrase du bas dit **les deux cas** : « Une version est gardée avant chaque séance de modification, et quand un
  autre appareil remplace la vôtre. Elles restent sur cet appareil. » ; dans une bibliothèque, elle ajoute que ce
  n'est pas l'historique partagé de l'équipe.
- Fonctions pures, testées : `versOrigine`, `versDate`, `versNoteTxt`.

**Hors portée.** Le menu ⋯ de la LECTURE d'une aide garde son libellé (« Ma version écrasée » pour une aide de
bibliothèque) : ce menu appartient à une autre planche du lot — à aligner à la fusion.

## A1005 — Le point de version est retenu à l'ouverture, écrit à la première modification ; le protocole a le même

**Amende A660** (le point de version posé à l'ouverture de l'éditeur d'aide) et A661.

**Décision.**
- Ouvrir l'éditeur **retient** l'état d'avant (`versRetenir`) sans rien écrire. Le point est écrit par `versPoser`,
  dans `edCommit`, au **premier enregistrement qui change quelque chose** (le brouillon diffère de `draftBase`), avec
  `src:'edit'`. Ouvrir puis repartir sans rien changer ne laisse donc plus une version identique à l'actuelle.
- Un point par séance ; et pas de doublon si la dernière version gardée est déjà identique (`versSig`, qui ignore
  `dirty`).
- **Le protocole reçoit le même point** à l'ouverture de son éditeur (`openProtocolEdit`), sous la clé
  `versKey(id,'p')` : il n'avait jusque-là que les versions remplacées par la synchro.

**Forme écartée.** Écrire à l'ouverture puis supprimer à la sortie si rien n'a changé : deux écritures et une
suppression pour le cas le plus fréquent, et une fenêtre où la version inutile existe (fermeture brutale).

## Notes de version

- Au téléphone et sur tablette en portrait, l'éditeur d'aide s'ouvre sur un sommaire d'un écran : une rangée par
  section (Identité, Quand l'utiliser, Ne pas oublier, le Parcours bloc par bloc, À tout moment, Minuteurs et
  compteurs, Repères, références, contexte) et la rangée des remarques. Toucher une rangée ouvre la section seule ;
  « ‹ » ramène au sommaire. Aucune saisie ne se perd en changeant de section. Au bureau, la page longue reste.
- Au téléphone, le bouton flottant « Ajouter » disparaît : chaque section porte son « ＋ Ajouter ». Les pastilles
  collantes et « Modifier ⌄ » de l'Identité disparaissent aussi.
- Dans l'éditeur d'aide, « Relecture · n » se lit « n remarque(s) ».
- Corrigé : « Ajouter › Bloc d'étapes » pouvait ouvrir une revue « à tout moment » au lieu du bloc ajouté.
- Protocole en lecture : « Brouillon » se dit une fois, sous le titre, avec sa conséquence (« pas encore validé pour
  l'usage clinique ») ; le bandeau et la pastille d'en-tête sont retirés.
- Protocole : « Modifier » dans l'en-tête pour qui peut modifier ; le bouton de thème quitte l'en-tête (il est dans
  le menu ⋯ et dans Moi › Affichage).
- Éditeurs : « Document (PDF) » ouvre directement le sélecteur de fichier tant qu'aucun PDF n'existe à proposer.
- « Versions précédentes » : chaque version dit d'où elle vient (« avant modification », « remplacée par un autre
  appareil ») ; « Ma version écrasée » devient « Versions ».
- Un protocole garde désormais une version avant chaque séance de modification, comme une aide. Ouvrir un éditeur
  puis le quitter sans rien changer ne crée plus de version.
- Rien à faire sur le serveur. Aucun changement du modèle des aides ni des protocoles.

## Carte par sujet

- **Éditeurs (aide et référence)** : A997 (au téléphone, sommaire puis section : `edSomOn`, `edSecOn`, `edSecSet`,
  `edSomResume`, `edSomHtml`, `edSomParcoursHtml`, `edSomTag`, `edSomPaint`, `edZoneDe`, `edHorsParcours`, `ED_ZONES`,
  `state.edSec`, `data-edz`, `data-edsg`, `body.ed-nav` / `ed-som` / `ed-sec`, `.eso-nav`, `.eso-row`, `.eso-rev` —
  amende A912, A465), A998 (« ＋ Ajouter » par section : `ED_SEC_ADD`, `edSecAddHtml`, `data-edsadd`,
  `edAddOpen(f,seuls)` ; `CIBLE` d'`edAdd` visant `.ed-pec .blk` — amende A441, A446), A999 (« n remarque(s) » —
  amende A933), A1003 (`attAddMenu` : sélecteur de fichier direct sans PDF à proposer — précise A845-A846), A1005 (point
  de version retenu puis écrit : `versRetenir`, `versPoser`, `versSig` ; le protocole aussi — amende A660).
- **Consultation, références, PDF** : A1000 (l'état d'un protocole dit une fois : `protoEtatHtml`, `.ref-etat` —
  amende A460), A1001 (« Modifier » dans l'en-tête d'un protocole : `#hdrEdit`).
- **Chrome, fenêtres, clavier, zoom, iOS, retour système** : A997 (une section de l'éditeur est un niveau du retour :
  `_H_LAYERS`, `bindEditorExit`), A1002 (`#hdrTheme` et `.hdr-theme` purgés ; le thème par `themeMenuRow` — amende
  A519).
- **Données, stockage, synchro, sécurité** : A1004 (`backups[].src` : `'edit'`, `'sync'`, `'rest'` ; `versOrigine`,
  `versDate`, `versNoteTxt` — amende A661), A1005 (une version de protocole avant modification, clé `versKey(id,'p')`).
- **Outillage, garde-fous, audits** : A997 (harnais : `ouvrirBloc` revient d'abord au sommaire ; sortir de l'éditeur
  du téléphone demande jusqu'à deux « ‹ » ; `audit-survol` ouvre la section avant la feuille d'un minuteur — `SEC`).
