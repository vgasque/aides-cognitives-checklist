# Lot v6.5 — fragment D : quatre lieux, « Suivi », « Moi » en cinq rangées (A985-A988, A990-A993)

> Fichier normatif. Les numéros A sont des adresses : ne jamais renuméroter. Plage du lot D : A985 à A996
> (A989 et A994 à A996 non attribués).

**Origine.** Planches 4 (« La navigation : les mêmes lieux au téléphone et au bureau », variante A) et 8 (« Moi ») de
l'audit d'interface de la v6.4.0, validées par l'auteur. Mesuré avant : au téléphone, 4 onglets et une loupe
(Accueil, Bibliothèques, Sessions, Moi) ; au bureau, 7 entrées (Accueil, Bibliothèques, À faire, Veille, Apprendre,
Sessions, Moi) ; « À faire » à 1 clic au bureau, à 2 touchers au téléphone sous « Moi » ; « Moi » : 12 rangées à deux
lignes sous 4 intertitres (1,4 écran) ; la version écrite au pied de chaque onglet du téléphone.

## A985 — Quatre lieux, les mêmes au téléphone et au bureau (amende A600-A606, A517, A880, A886)

**Décision.** La barre d'onglets du téléphone et la colonne des écrans larges portent les MÊMES quatre entrées, dans
le même ordre : **Accueil** (soigner), **Bibliothèques** (ranger, écrire), **Suivi** (À faire, Veille, Apprendre),
**Moi** (régler). Bureau : 7 entrées → 4 ; les collections de la colonne restent sous la navigation.

**Mise en œuvre — les vues ne sont pas réécrites.** `state.homeTab` garde ses valeurs (`aides`, `biblio`, `todo`,
`veille`, `appr`, `sessions`, `me`, `admin`) ; `lieuDe(t)` dit à quel lieu chacune appartient (`todo`/`veille`/`appr`
→ `suivi`, `sessions` → `aides`, `admin` → `me`). `homeSideHtml` et `syncTabBar` ne marquent que le lieu
(`aria-current`, pastille). La rangée « Suivi » de la colonne est `[data-navsuivi]`, son compte `[data-suivin]`
(`suiviLieuN` : tâches à faire + parutions à lire, repeint par `suiviLieuPaint`) ; l'onglet du téléphone est
`[data-tab="suivi"]`. Les rangées `[data-sudoor]`, `[data-vldoor]`, `[data-apdoor]` de la colonne et leurs écouteurs
sont purgés (règle 14), comme la pastille « session en cours » de l'ancien onglet (`.tb-tab.live`, `.hs-live`) : la
bande d'une session en cours, en tête de l'accueil, la dit déjà (A590, inchangée).

**Ce qui suit.** Liens d'application (A586) : `#sessions` ouvre la page des sessions, `#chercher` la recherche,
`#bibliotheques` le catalogue — inchangés ; raccourcis du manifeste inchangés (ils passent par ces liens). Retour
système (A430) : un onglet n'est toujours pas un niveau au téléphone ; en large, tout lieu autre que l'Accueil en
est un (inchangé).

**Formes écartées (variantes de la planche).** B, « trois lieux » : pas d'onglet « Suivi », l'accueil ne montre une
rangée que s'il y a quelque chose à faire. C, « deux modes » Soigner / Préparer, sans onglets.

## A986 — « Suivi » : un lieu, trois onglets (amende A628, A852, A853, A880, A886)

**Décision.** « À faire », « Veille » et « Apprendre » sont les trois onglets d'une page « Suivi », au sélecteur
segmenté de l'application (`suiviSegHtml`, `.seg.sv-lieu`, `[data-suivitab]`), à TOUTES les largeurs. Au téléphone,
« À faire » reste à deux touchers (Suivi, puis l'onglet) ; les trois portes quittent « Moi » (le groupe « À
suivre », `suiviDoorHtml`, `veilleDoorHtml`, `apprDoorHtml`, `.su-door`, `.me-doors` : purgés).

**Mise en œuvre.** `renderHomeTab` pose le chapeau commun — le titre « Suivi » et le sélecteur — puis le conteneur que
chaque vue remplissait déjà (`#suiviPage`, `#veillePage`, `#apprPage`) : `suiviViewHtml`, `veilleViewHtml` et
`apprViewHtml` sont inchangées, leurs repeints aussi. `suiviOpenView`, `veilleOpenView` et `apprOpenView` mènent à
l'onglet dès qu'on est sur l'accueil, quelle que soit la largeur ; les fenêtres `#suiviModal`, `#veilleModal` et
`#apprModal` ne servent plus qu'ouvertes hors de l'accueil (depuis une aide, un éditeur). `syncHomeTabs` ne bascule
plus ces vues en fenêtre au téléphone. « Suivi » se rouvre sur le dernier onglet vu pendant le lancement
(`state.suiviTab`, `suiviGo`), sinon « À faire ». Les onglets suivent les interrupteurs existants (`suiviTabs`) :
pas de « Veille » ni d'« Apprendre » sur un poste partagé, pas d'« Apprendre » si la révision est coupée (A865) ; avec
un seul onglet, pas de sélecteur.

**Ce qui se perd, et dit.** La porte « Veille » de Moi écrivait « n à lire, dont n recommandations » : l'onglet
« Veille » ne porte plus que le nombre (« Veille 4 ») — le détail par type se lit dans la page, à un toucher. La porte
« Apprendre » n'avait pas de compte : l'onglet non plus.

**Le mot « Suivi ».** Il existe déjà dans les éditeurs (les notes et tâches d'un élément, A613). Le glossaire le dit
dans ses deux emplois, et les relie : les tâches écrites dans le « Suivi » d'un élément paraissent dans « À faire ».

## A987 — « Sessions » est une rangée de l'accueil (amende A517, A606 ; A590 inchangée)

**Constat.** Sur une installation neuve, l'onglet « Sessions » portait une rangée (« Rejoindre une session en
cours ») et une phrase (« Aucune session archivée. »).

**Décision.** Plus d'onglet ni d'entrée de colonne. Le lanceur porte, sous « Toutes les aides et protocoles », une
rangée **« Sessions · historique, rejoindre › »** (`homeSessRowHtml`, `.hc-sess`, `[data-sesshist]`) ; une
bibliothèque vide la porte aussi, sous son état vide. Elle ouvre la page des sessions (la vue `sessions`, inchangée),
coiffée de « ‹ Accueil » (`[data-sessback]`, `pgHeadHtml(…,{sessback})` au téléphone, `.adm-back` en large). La page
est un niveau du retour système au téléphone (`_hViewLevels`) ; retoucher « Accueil » la referme. La bande d'une
session en cours reste en tête de l'accueil.

**Limite dite.** Pendant une recherche, dans une collection ouverte ou en sélection, l'accueil n'est pas le lanceur :
la rangée n'y est pas (on revient à l'accueil au repos).

## A988 — Au téléphone, la recherche est un champ en tête de l'accueil (renverse A524 ; amende A517, A510 § 3, A538, A544, A934)

**Décision (planche 4).** Le bouton rond de la barre d'onglets (`#tbSrch`, `.tb-srch`) est purgé. Sous le grand
titre de l'accueil — et des Bibliothèques, qui gardent leur recherche (A934) — le champ « Rechercher une aide, un
protocole… ». C'est le VRAI champ (`#q`), et il y reste pendant la saisie : on tape là où l'on a touché, les
résultats viennent dessous, les crans de type (Tout · Aides · Protocoles) passent sous le champ.

**Ce que A524 avait refusé, et ce qui est construit.** A524 avait écarté un champ-leurre en tête de page qui ouvrait
le champ du bas (« deux barres de recherche, dont une totalement inutilisable — celle du haut renvoie à celle du
bas ») et gardé le rond. La forme alors écartée faute de demande — « garder le champ du haut en vrai champ et retirer
le rond » — est celle que la planche demande aujourd'hui : c'est elle qui est construite. Il n'y a donc PAS de leurre,
et plus qu'un seul lieu de recherche au téléphone.

**Mécanisme.** `#q` ne quitte pas l'en-tête (statique : son focus survit aux re-rendus, v4.56.0). La page lui laisse
une réserve sous son titre (`.hm-slot`, posée par `hmSrchPlace` depuis `bindPgHead`) et `hmSrchSync` y pose le dock
(`#homeDock` en `absolute`, place écrite en `--hm-top`/`--hm-left`/`--hm-w`, mesures divisées par `zoomF()` ; un
`ResizeObserver` la suit quand une bande ou les crans changent la hauteur). Le champ défile donc avec la page, comme
s'il y était, et ne doit plus rien au viewport visuel : les règles du dock collé au clavier (`html.kbd`, A192-A197,
C15) ne s'appliquent plus sous `html.tabnav` — elles restent pour le téléphone couché, qui n'a pas la barre d'onglets.
La bascule « champ ↔ barre d'onglets » est purgée (`_tbSrch`, `tbSearchMaybeClose`, A517/A544) : la barre d'onglets
reste pendant une recherche et ne s'efface que le temps de la frappe (`html.q-foc`), pour ne pas monter sur le
clavier. La hauteur de 62 px du champ (A538) n'a plus d'objet : 44 px. Pas de champ sur une bibliothèque vide ni en
sélection — sauf requête en cours, qu'il faut pouvoir effacer (A708).

**Non vérifié sur un appareil.** Le harnais ne pilote pas le clavier d'iOS : la tenue du champ au focus (pas de
panoramique, le champ est en haut de page) est à éprouver sur iPhone avant publication.

**Formes écartées.** Le champ-leurre qui ouvre le dock du bas (A524, refusé par l'auteur) ; le dock fixé en haut de
l'écran pendant la saisie (il recouvrait la rangée collée du titre).

## A990 — « Moi » : cinq rangées, une ligne chacune, sans intertitre (amende A880, A883, A886, A937)

**Décision (planche 8).** La racine de « Moi » : **le compte** (« Se connecter · facultatif », ou le compte
connecté), puis **Affichage et alarmes** (« auto · 100 % »), **Veille et IA** (« éteintes », « veille active », « IA
active », « actives »), **Données** (« 2 aides »), puis **Prendre en main**. 12 rangées → 5, 4 intertitres → 0, plus
de sous-ligne : la valeur est à droite (`.me-v`).

- **Affichage et alarmes** : les pages « Affichage » et « Alarmes » fondues (`ME_SECS.aff`) ; « Alarmes » suit sous
  son intertitre (`.me-al`). Une page pour un bouton disparaît.
- **Données** (`ME_SECS.dev`) : ce que l'appareil garde, « Exporter mes données » (avec ou sans compte — le bouton
  « Exporter » quitte la carte du compte), « Un problème ? », et le journal des sessions (étiquettes ; avec un compte,
  la synchronisation de l'historique) — la page « Journal : étiquettes et synchro » d'A937 est fondue ici.
- **Avec un compte — le choix, au plus simple** : ses rangées restent EN TÊTE, dans la carte du compte, une ligne
  chacune : l'adresse et l'état de synchro (la seule rangée à deux lignes : c'est l'identité), « Connecter un
  appareil » (qui ouvre toujours le viseur en un toucher, A883), « Connexions temporaires » (« n en cours » ; les
  fins de garde se lisent dans la page), « Bibliothèques » (invitations, ou « Perso et n partagées »), puis la porte
  d'Administration (inchangée, `#meAdmSlot`). Les ranger sous la page du compte aurait mis le viseur à trois touchers.
- La fenêtre « Moi » ouverte depuis une aide (`#authBody`) garde la page longue, dans le nouvel ordre.

**Non fait, et dit.** Le double réglage de pause de « Veille et IA » (A945 : le segmenté à trois états et « Tout
mettre en pause ») est relevé par la planche dans ses mesures, mais son « après » ne dessine pas cette fenêtre : elle
est laissée telle quelle (« Tout mettre en pause » arrête aussi la tâche du serveur, A897).

## A991 — « Mes collections » vont aux Bibliothèques (amende A475, A880)

**Décision.** La zone « Mes collections » de Moi est purgée (`acctCollsHtml`, `#acctColls`). Au bureau, la colonne
les liste déjà : son « Gérer » ouvre le menu des collections. Au téléphone, la racine du catalogue (et la liste d'une
bibliothèque unique) porte une rangée **« Mes collections · n »** (`ctgRacineGestion`, `[data-collmgr]`). Les deux
ouvrent `openCollsMenu` : la liste des collections (toucher ouvre la collection sur l'accueil) et « ＋ Nouvelle
collection… ». L'Accès direct n'y est plus compté comme une collection (relevé : « 1 collection » sur une
installation neuve, page qui n'en listait aucune).

## A992 — « Liens et raccourcis » disparaît comme page (amende A586)

**Décision.** La zone de Moi est purgée (`acctLinksHtml`, `#acctLinks`). Les cinq adresses d'application (Accès
direct, Chercher une aide, Créer une aide, Bibliothèques, Sessions) sont dans « Prendre en main », sous le glossaire
(`appLinksHtml`, `#guideLinks`) : toucher une rangée donne le lien, comme avant, avec la même note sur l'app
Raccourcis et la limite d'iOS. Le lien d'une aide reste dans son menu. Les liens d'une bibliothèque ou d'une
collection (`#bibliotheque=`, `#collection=`) restent LUS (`deepLinkFromHash`), mais n'ont plus de rangée qui les
donne — dit ici pour qu'on ne les croie pas purgés.

## A993 — La version s'écrit une fois, au pied de « Moi » (amende A373)

**Décision.** « v6.x » s'écrit sous la racine de « Moi » (`.me-ver`), à toutes les largeurs. Elle quitte le pied du
téléphone (`.foot-min`, `#footVer` : purgés — il s'affichait sous l'Accueil, les Bibliothèques, les Sessions et chaque
page de « Moi »), la rangée « Tout est prêt » de la colonne (`.foot-v`) et le cachet `#count`. Le compte rendu
imprimé et les messages de mise à jour gardent le numéro.

## Notes de version

- **Navigation : les mêmes quatre lieux au téléphone et au bureau** — Accueil, Bibliothèques, Suivi, Moi. Le bureau
  passe de 7 entrées à 4.
- **« Suivi », un lieu neuf** : À faire, Veille et Apprendre y sont trois onglets, au téléphone comme au bureau. Ils
  quittent « Moi » (téléphone) et la colonne (bureau).
- **« Sessions » devient une rangée de l'accueil** (« historique, rejoindre ») ; la bande d'une session en cours
  reste en tête de l'accueil.
- **Au téléphone, la recherche est un champ en tête de l'accueil et des Bibliothèques**, à la place du bouton rond
  de la barre d'onglets.
- **« Moi » en cinq rangées d'une ligne** : le compte, « Affichage et alarmes », « Veille et IA », « Données »,
  « Prendre en main ». « Exporter mes données », « Un problème ? » et les étiquettes du journal sont dans
  « Données ».
- **« Mes collections » se gèrent aux Bibliothèques** (téléphone) et dans la colonne (bureau).
- **La page « Liens et raccourcis » disparaît** : les cinq adresses de l'application sont dans « Prendre en main ».
- **La version s'écrit une seule fois**, au pied de « Moi ».

## Carte par sujet

- **Accueil, colonne gauche, sélection, filtres, collections** : A985 (quatre lieux, `lieuDe`, `[data-navsuivi]`,
  `[data-suivin]`), A987 (rangée « Sessions » du lanceur : `homeSessRowHtml`, `.hc-sess`, `[data-sessback]`), A988
  (vrai champ de recherche en tête au téléphone : `hmSrchPlace`, `hmSrchSync`, `.hm-slot`, `html.q-foc` ; `#tbSrch`,
  `_tbSrch`, `tbSearchMaybeClose` purgés — renverse A524), A991 (`openCollsMenu`,
  « Mes collections » dans `ctgRacineGestion`).
- **Bibliothèques, comptes, Moi, Administration** : A986 (« Suivi » : `SUIVI_TABS`, `suiviTabs`, `suiviGo`,
  `suiviSegHtml`, `.sv-lieu`, `state.suiviTab` ; portes de Moi purgées), A990 (racine de « Moi » en cinq rangées :
  `ME_SECS` à cinq clés, `meRootHtml`, `.me-v`, `.me-al` ; « Exporter » dans « Données »), A992 (`appLinksHtml`,
  `#guideLinks`), A993 (`.me-ver`).
- **Chrome, fenêtres, clavier, zoom, iOS, retour système** : A985 (barre d'onglets à quatre lieux, `syncTabBar`),
  A987 (la page des sessions est un niveau du retour au téléphone), A993 (pied : `#footVer`, `.foot-min`, `.foot-v`,
  `#count` purgés).
- **Écran d'entrée d'une aide, exercice, guide** : A986 (glossaire : « Suivi » dans ses deux emplois), A992 (les
  adresses de l'application dans « Prendre en main »).
