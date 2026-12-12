# Lot v6.14 — Le second audit design, mis en œuvre

**Origine.** Demande de l'auteur (05/12/2026) : un audit design complet de la v6.13.1, toutes les fenêtres, au
téléphone, sur tablette et au bureau, en clair et en sombre, avec planches avant/après. L'auteur a relu les planches
et tranché ; ce lot met en œuvre ce qu'il a retenu, chaque écran comparé à sa planche après correction.

**Méthode.** L'inventaire dressé depuis le code (vues de `state.view`, fenêtres `.ai-modal`, `#monMode`,
`#joinScreen`), chaque surface ouverte par son vrai geste dans les états sans compte, hors ligne, connecté et
administrateur ; un constat n'est retenu que mesuré (pixels, nombre de commandes, nombre de mots) sur l'app en marche.

**Formes refusées par l'auteur — à ne pas reproposer.**
- **Une rangée unifiée du catalogue, sans pastille de bibliothèque** (planche 1) : deux protocoles de même nom dans deux
  bibliothèques ne se distingueraient plus. La pastille de provenance reste (A589, A1128), jamais tronquée.
- **Demander l'adresse e-mail avant le choix Temporaire · Permanente** (planche 5) : les deux chemins ne se ressemblent
  pas (un code à viser, ou un e-mail), le choix reste le premier geste (A651). Pas de bloc à part « Créer un compte ».
- **Ouvrir le Schéma à taille lisible plutôt qu'en vue globale** (planche 6) : la vue globale puis le pincer est une
  décision de l'auteur (A1075), maintenue. Seule la vue « Page » est concernée (A1154).
- **Retirer les collections de l'accueil** (déjà refusé au lot v6.13) : les collections vivent sur l'Accueil ; aux
  Bibliothèques, elles ne sont que derrière « Gérer… » (A1147).

**WebKit n'a pas pu être lancé** dans l'environnement de travail : la CI joue `npm test` sous WebKit.

## A1144 — Le bouton du compte se retire quand une aide ou un protocole est ouvert

**Mesuré.** En lecture, en session et dans les éditeurs, `#acctTop` occupait 44 px de la barre à côté de « ⋯ », pour un
geste qui n'appartient pas à l'écran : en session à 390 px, c'est le titre de l'aide qui cédait cette largeur.
**Décision.** `body:is(.view-read,.view-pread,.view-edit,.view-pedit) #acctTop{display:none}`. « Moi » reste à un
retour ; la fenêtre « Moi » d'une aide (A1082) reste ouverte par les gestes qui demandent un compte (`openAuth`).
L'état de la synchro reste dit là où il compte : la pastille de l'avatar à l'accueil, la bande du quai en session.

## A1145 — La ligne d'information d'une aide ne coupe plus une étiquette de sa valeur

**Mesuré.** À 390 px : « SMUR · adulte · ACR · Validation : » puis, à la ligne, « 01/2025 ». **Décision.** La date
(`.card-date`), l'état (`.read-st`) et le discriminant (`.read-disc`) sont insécables dans `.read-meta` ; la ligne
passe entre deux informations, jamais dedans.

## A1146 — Le filtre s'appelle « À traiter »

**Mesuré.** Le filtre « À relire » du catalogue réunissait ce qui est à relire, à revérifier et en brouillon : son
nom n'en disait qu'un tiers, et « à relire » est aussi un état écrit sur une rangée. **Décision.** « À traiter » dans
`CTG_ETATS` et dans la barre des filtres actifs ; l'état d'une rangée garde son mot (A933, A1123).

## A1147 — La racine des Bibliothèques : une rangée « Gérer… » au lieu de quatre portes

**Mesuré.** Au téléphone, sous la liste des bibliothèques : « Gérer les catégories », « Gérer les bibliothèques »,
« Nouvelle bibliothèque », « Mes collections », quatre rangées de gestion à égalité avec les bibliothèques ; et chaque
bibliothèque redisait « n éléments » sous son nom et à droite. **Décision.** Une rangée « Gérer… » (`data-racger`,
`ctgRacineGererBind`) dont la sous-ligne nomme ce qu'elle ouvre, et un menu de choix pour les quatre gestes
(`ctgRacinePortes`). La sous-ligne d'une bibliothèque dit AVEC QUI (`libWho`, « vous seul » pour Perso) ; « Tout » n'en
a pas. Les collections ne sont aux Bibliothèques que derrière ce menu (décision de l'auteur). Bureau inchangé.

## A1148 — L'accueil vide : une carte, deux gestes

**Mesuré.** Sans aucun élément : deux tuiles côte à côte (« Aide », « Protocole ») avec chacune sa définition,
à lire avant le premier geste. **Décision.** `emptyIntroBothHtml` : « Rien ici pour l'instant », « ＋ Créer » (la porte
habituelle, qui demande la nature) et « Voir les 2 exemples » (`data-emptyseed`, absent si un exemple existe déjà ou
dans une bibliothèque partagée). `.emp-duo`, `.emp-nat-t` purgées.

## A1149 — Une bibliothèque vide offre de créer

**Mesuré.** 0 élément : trois filtres, « Aucun résultat · Cette bibliothèque est vide », deux rangées de gestion ;
seul le « ＋ » de l'en-tête créait. « Aucun résultat » est le mot d'une recherche. **Décision.** Au téléphone, dans
l'unique bibliothèque vide et sans filtre : une carte « Rien dans la bibliothèque », « ＋ Créer » et « Importer un
fichier » (`data-emptyimp`), sans filtres ni rangées de gestion. Lecture seule : l'ancien état, sans bouton.

*Rectificatif (v6.14.1).* « Sans rangées de gestion » retirait aussi la SEULE porte du téléphone vers les catégories,
« Nouvelle bibliothèque » et les collections (mesuré : trois boutons à l'écran, aucun de gestion). La carte est suivie
de la rangée « Gérer… » d'A1147 (`ctgRacineGestion()`), une seule rangée ; les filtres restent absents. Témoin dans
`audit-doctrine`, section du lanceur.

## A1150 — Sans historique, l'accueil propose ses catégories

**Mesuré.** Sur un appareil neuf (aucune aide ouverte), « Ouvertes récemment » n'existe pas (A936) et le lanceur
n'offrait sous l'Accès direct qu'une rangée « Toutes les aides et protocoles ». **Décision.** Dès deux catégories, une
section « Par catégorie » (`.hc-cats`, `button.hc-cat[data-gocat]`, le compte à droite) ; toucher une catégorie ouvre
« Tout » filtré sur elle (`state.ctf.cat`, `setHomeTab('biblio')`). Dès qu'il y a un historique, les récents reprennent
leur place (A936 inchangé).

## A1151 — En session, un titre qui ne tient pas passe sur deux lignes (amende A971)

**Mesuré.** À 390 px : « Arrêt cardiaque (ACR) — algor… », le discriminant perdu. A971 avait mis le titre sur une
ligne pour rendre de la hauteur. **Décision.** La ligne unique reste la règle ; quand le titre est MESURÉ coupé
(`ttlLongSync` : `scrollWidth > clientWidth`), `header.bar.ttl-long` le laisse passer à la ligne et le discriminant
le suit dans le texte (`.bt-d`, précédé d'une espace insécable : le « · » ne commence jamais une ligne, A621). Pas
sous `zw360` ni `zh500`, où la hauteur manque.

## A1152 — Le minuteur qui sonne garde son nom

**Mesuré.** À 390 px, à l'échéance : « △ ADRÉN. DO… » pendant que le compteur voisin gardait ses deux lignes. Cause :
le segment échu rendait 0,05 px au partage de la largeur, assez pour l'ellipse. **Décision.**
`#cbTimers .seg.due~.seg.cnt{flex:0 9999 auto;min-width:72px}` : le compteur voisin cède avant lui (amende A462 pour
ce seul instant : son libellé peut se resserrer, sa valeur reste).

## A1153 — Le dock à 326 px, la pastille calée sur la barre (amende A1102)

**Signalé par l'auteur** : « ça fait vraiment bizarre, quelque chose cloche, ce n'est pas harmonieux ». **Mesuré** à
390 px : barre de 358 px ; les mots sont à égale distance (37 à 39 px) mais la pastille flotte à 18 px du bord gauche
pour 8 px du haut et du bas, et 35 px de vide suivent « Moi ». **Décision.** La barre fait 326 px au plus, centrée
(`max(16px, 50% − 163px)` de chaque côté : rien ne change à 320 px) ; les deux cales d'une demi-part aux bords sont
purgées ; la pastille REMPLIT son onglet (`tbPillW` rend `offsetWidth`), si bien qu'elle touche la barre à 8 px aux
deux extrémités. Les mots restent à égale distance (33 px à 390). **Formes écartées** : 300 px (mots à 25 px, serrés) ;
les parts égales d'A1034 (déjà refusées : mots à 40 puis 67 px).

## A1154 — Sous 700 px, « Tout voir » n'offre plus la vue « Page » d'une aide à algorithme

> **Amendée par A1215 (v6.27.2, décision de l'auteur)** : la Page est de nouveau offerte au téléphone ; la Liste y reste la vue d'ouverture par défaut, avec son champ.

**Mesuré.** Au téléphone la feuille entière est réduite à 26 % et ne se lit qu'en pinçant ; la Liste et le Schéma
disent la même aide à taille lisible. **Décision.** `pageEtroite()` (palier `zw700`, aide à algorithme) : le sélecteur
n'offre que Liste · Schéma (`allTabs()`), une préférence « Page » se replie sur la Liste sans être réécrite. Inchangés :
une aide sans algorithme (elle n'a que sa Page), l'impression, « Voir sur la Page » d'Apprendre, et le Schéma (vue
globale puis pincer, A1075).

**Ce que la Liste reprend alors de la Page** (sans quoi le téléphone perdait deux fonctions) :
- *Chercher dans l'aide.* Le champ n'existait que sur la Page (A979). Sous `pageEtroite()`, la Liste le porte
  (`.rt-find-liste`, racine de recherche `.all-liste`) ; il **colle** sous la capsule (`--stick-top`, comme la barre
  d'échelle, A575), car la liste se lit à taille réelle et la première occurrence est souvent sous l'écran.
  `pfSousLesYeux` compte le champ collant et le quai de session. Au-dessus de 700 px, rien ne change : la Liste reste
  sans champ.
- *L'ancre de la bascule « Un bloc » ↔ « Tout voir ».* Elle se traduisait vers `[data-svgo]` (cellules de la Page) et
  retombait en haut de page sur la Liste. Les rangées de la Liste (`data-plln`) la traduisent désormais, `boutEl` connaît
  `.all-liste .pf-row.cur`, et un bloc ancré qui arriverait sous le champ collant est dégagé de sa hauteur.

**Témoins.** Ceux qui mesuraient la Page au téléphone la mesurent là où elle vit encore : à 720 ou 820 px, ou dans la
fenêtre « Page » (`openPlanSheet('page')`) pour la barre d'échelle. `audit-a11y` : le halo d'un élément du flux passé
sous une couche collante n'est pas un défaut (même règle que le centre occlus).

## A1155 — Une collection ouverte montre sa liste

**Mesuré.** Huit commandes avant le premier élément (Accueil, Sélectionner, Créer, le chevron du titre, le tri, Tout
afficher, Ajouter, ⋯), et « rien n'a été déplacé » sous trois formes. **Décision.** Au téléphone l'en-tête est une
ligne (`.coll-head.coll-nu`) : le compte, la provenance, « Ajouter » et « ⋯ ». « Tout afficher » en sort (« ‹ Accueil »
le fait, A617) ; « Sélectionner » et « Trier et présenter » passent derrière « ⋯ » (`openCollMenu`, qui existe donc
aussi pour l'Accès direct). La réassurance reste dite au moment du geste (notice d'« Ajouter à une collection », A496)
et à la création. Cinq commandes. Bureau : la carte reste, sans la phrase.

## A1156 — « Se connecter ou créer un compte » (amende A651)

**Mesuré.** 113 mots ; deux tuiles puis un second bloc « Pas encore de compte ? Créer un compte ». **Décision de
l'auteur.** Le titre devient « Se connecter ou créer un compte » ; le choix Temporaire · Permanente reste le premier
geste ; le bloc du pied (`.pp-sc-foot`, `data-authnew`) est purgé — créer un compte EST le chemin « Permanente », la
tuile le dit (« sur votre appareil : vous restez connecté, ou vous créez votre compte ») et le champ le redit (« Pas
encore de compte ? La même adresse le crée. »). L'introduction tient en une phrase.

## A1157 — Éditeur de protocole : un seul repère de section, et « Aperçu » (amende A817, A520)

**Mesuré.** Au bureau, la section en cours était écrite trois fois : le titre de la barre, la ligne du mode
(« ÉDITION — PROTOCOLE · Indications », qui nommait le titre parent) et le bouton « Plan · … » de la carte. Et la barre
portait « ▶ Essayer » alors qu'un protocole n'a ni session ni minuteur. **Décision.** La section n'est écrite que dans
le titre de la barre (qui ouvre le Plan) ; la ligne du mode ne dit que le mode (`.bs-sec` purgé) ; le bouton de la carte
dit « Plan ». Pour un protocole, `#hdrPreview` dit « Aperçu » ; « Essayer » reste le mot d'une aide (glossaire).

**A835 tenu.** Bloc ouvert, la carte écrivait « Plan · section » d'après le curseur ; ce repère passe dans le Plan de
l'en-tête (`_mdCarSec`, lu par le suivi du défilement) : la section où l'on écrit s'y dit, une seule fois.

## A1158 — Éditeur d'aide : le nom de l'aide en grand titre ; un élément neuf demande son titre

**Mesuré.** Le grand titre disait « Modifier l'aide », le nom n'apparaissait qu'en petit dans la barre. Une aide neuve
ouvrait dix champs d'identité avant son premier bloc. **Décision.** `h1.ed-ttl` écrit le nom de l'aide et suit la
saisie du titre. Un élément arrivé sans titre (`state.edIdentNeuf`, décidé à l'entrée) montre titre, discriminant et
catégorie ; bibliothèque, collections, code, validation, revérification, veille et état attendent sous « Plus de
réglages » (`details.ed-plus`, retenu par `_foldOpen`). Un élément déjà titré garde tous ses champs à plat. Vaut pour
le protocole (même générateur, `editorMetaFieldsHtml`).

## A1159 — La veille sans aucune parution est son état (complète A1131)

**Mesuré.** Veille activée, réseau coupé : 15 commandes et 141 mots pour zéro parution, la notice de ce qui sort de
l'appareil passant sous le dock. **Décision.** Sans aucune parution dans aucun onglet, la page montre la carte d'état
et l'état vide (A1131) ; les filtres d'état et le filtre par élément n'apparaissent qu'avec une parution. La notice,
inchangée au mot près (registre § 3.4), se déplie sous « Ce qui sort de l'appareil » (`details.vl-out`) : elle reste
sur la page, à un toucher.

## A1160 — « Veille et IA » en groupes titrés, sans bouton mort (amende A865, A859)

**Mesuré.** Six rangées de quatre natures, dont un bouton grisé « Tout est en pause ». **Décision.** Trois titres
(« Veille », « Apprendre », « Avec votre IA ») coiffent chacun leur carte ; « Tout mettre en pause » n'existe que s'il
y a quelque chose à mettre en pause.

## A1161 — Protocole : la catégorie dite une fois, le tableau qui dit qu'il défile (achève A971)

**Mesuré.** Au téléphone la barre écrivait « ● NEUROLOGIE » et la ligne d'identité le redisait ; le tableau
« Surveillance » (440 px dans 326) coupait sa troisième colonne au milieu d'un mot sans rien annoncer. **Décision.** La
catégorie · code ne monte plus dans la barre d'un protocole (`.bs-cat`, `.bs-cn`, `.bs-sep`, `.cat-sq`, le paramètre
`cat` de `setBarTitle` purgés). Un tableau plus large que l'écran prend le fondu de bord d'A926 (`mdTwFondu`,
`.md-tw.fd-r` / `.fd-l`), relu au rendu, au redimensionnement et quand une section se déplie.

## A1162 — Une seule écriture pour les étiquettes de champ

**Mesuré.** Éditeur d'aide : 13,5 px, 800, bas de casse. Éditeur de protocole : capitales espacées. Même rôle, deux
écrans qui se suivent dans « Créer ». **Décision.** Le bas de casse, dans les deux.

## A1163 — Le sous-menu « Plus » a un retour et un titre

**Mesuré.** Sa première rangée s'appelait « Plus » et servait à revenir. **Décision.** « ‹ Retour », puis « Plus » en
intertitre (`{head}`).

## A1164 — L'anneau de focus de « Mode : automatique » tient dans la feuille

**Mesuré.** Dans « Partager », le bouton touche le bord droit ; son anneau, décalé de 2 px vers l'extérieur, était
coupé. **Décision.** `.sl-lnk:focus-visible{outline-offset:-2px}`.

## A1165 — « Où sont mes données » : deux cartes neutres (règle 8)

**Mesuré.** La carte « Sur cet appareil » avait un fond rosé permanent ; « rien de permanent n'est rouge ».
**Décision.** Cartes neutres ; l'avertissement en ambre avec son glyphe △ (le registre du risque de se tromper).
`.stg-local`, `.stg-cloud` purgées.

## A1166 — « Gérer les catégories » se lit avant de se modifier

**Mesuré.** 39 commandes, 12 champs ouverts d'emblée, 5 catégories livrées à 0 élément. **Décision.** Au repos un nom
se lit : le champ ne se dessine qu'au survol et au focus (il reste un champ, le toucher l'ouvre). Dès deux catégories
vides à côté d'une qui sert, elles se replient sous « Sans élément · n » (`details.cm-vides`) ; une rangée en cours de
geste reste dehors, créer une catégorie ouvre le repli.

## A1167 — En session, la liste s'efface sous le quai

**Mesuré.** À 390 × 844, une bande de la carte suivante restait lisible entre le quai et le bas de l'écran.
**Décision.** `#sessionDock::before` : un voile du fond en dégradé, sans flou, inerte. Téléphone debout seulement ; pas
sous le quai latéral (`zlat`).

## A1168 — Le mot du dock à 12 px

**Mesuré.** 11 px, graisse 600 (800 pour l'onglet courant), sous une icône de 22 px : le plancher typographique de
l'app (règle 9), pas sa taille de navigation. **Décision.** `--t-meta` (12 px). À 13 px la barre était pleine à
320 px avec « Bibliothèques ».

*Numéro.* Cette décision portait le n° A1143 pendant le lot ; la v6.13.2, fusionnée entre-temps, l'a pris (veille d'un
titre à préfixe). Elle est renumérotée A1168, d'où sa place en fin de lot.
