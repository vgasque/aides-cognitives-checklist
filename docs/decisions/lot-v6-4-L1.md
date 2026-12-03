# Lot v6.4 · L1 — la session : le minuteur prêt, une seule porte d'exercice, la touche ⚡ qui reste, et trois redites en moins (A_L1_1-A_L1_9)

> Fichier normatif. Les jetons `A_L1_n` sont provisoires : ils prennent un numéro A à l'intégration du lot (méthode,
> AGENTS.md étape 6), sans changer de sens. Ne jamais les renuméroter entre eux.

**Origine.** Planches 1, 2 et 3 de la revue v6.4, puis leurs reprises R16 (planches 1 et 2 révisées, « OK ») et R17
(variantes de la planche 3 : B′ retenue, « OK »), et les retraits « session » de la planche 15 (« OK »). Chaque point a
été mesuré avant d'être corrigé ; les mesures sont celles de l'ACR d'exemple, au téléphone (390 × 844 sauf mention).

## A_L1_1 — Dans l'ACR d'exemple, « RCP immédiate » lance « Cycle RCP » (amende A377)

**Le constat.** Cocher « RCP immédiate » ne lançait rien (mesuré) : le minuteur qui rythme toute la réanimation
attendait d'être trouvé dans le volet. A377 l'avait voulu ainsi — « le cycle RCP reste un minuteur de fiche (règle du
prompt) » —, de peur qu'un cycle continu ne devienne un minuteur de BLOC.

**Décision.**
- Dans `seed2()` (l'ACR — la planche dit `seed()`, c'est la seconde aide d'exemple), l'étape « RCP immédiate » du bloc
  « Reconnaissance & alerte » porte `starts` = « Cycle RCP » (A377 : la coche lance, rien ne part seul — A330). Le
  minuteur reste un minuteur de FICHE à cycles (A379 tient) : la coche le lance, elle ne l'attache pas à un bloc.
- `AI_PROMPT` suit (la règle qui interdisait d'accrocher un cycle à une étape est réécrite) : un minuteur à cycles
  continu n'est jamais un minuteur de BLOC ; il peut partir à la coche du SEUL geste qui ouvre le cycle, sinon il reste
  à lancer à la main ; jamais sur une étape de relais ou de surveillance.
- Le guide (`GUIDE_ETAPES`) ne décrivait pas ce lien : rien à y changer. Le geste « Lire le chrono et les minuteurs »
  (`GUIDE_GESTES`) dit le minuteur prêt (A_L1_2).

**Amende** A377 (lot-v5-31 : « le cycle RCP reste un minuteur de fiche (règle du prompt) » — il le reste, mais sa coche
d'ouverture le lance).

**Témoins.** `audit-doctrine` (section « A_L1_1-A_L1_2 ») : l'étape porte le lien, le cycle ne tourne pas avant la
coche, il tourne après. `audit-prompt` vert (le prompt garde ses sections).

## A_L1_2 — La capsule propose le minuteur PRÊT, qu'un toucher lance, quand la place le permet (amende A473)

**Le constat.** La capsule (`#cbTimers`) ne montrait qu'un minuteur EN MARCHE : avant le premier lancement, le cycle
RCP n'y avait aucune place, et il fallait ouvrir le volet pour le trouver.

**Décision.**
- Tant qu'AUCUN minuteur de l'aide n'a tourné (ni en marche, ni en pause, ni échu), le premier minuteur déclaré prend une
  tuile « ▸ Nom 02:00 » (`.seg.rdy`, `data-segrdy`) : contour seul, pas de fond — un repère, pas une alerte (règle 8).
  Le TOUCHER de cette tuile le lance et ne fait que cela : ni volet, ni fenêtre, ni défilement (règle 11). Le reste de
  la capsule ouvre toujours le volet. Rien ne part seul (A330).
- **Jamais le minuteur SUIVANT.** Une fois un minuteur lancé, la tuile ne propose pas « prochaine dose » : offrir d'un
  toucher le minuteur d'une étape à venir inviterait à l'anticiper (A379, « ne pas anticiper »).
- **Rang de sacrifice** (boucle d'ajustement `updateRtStrip`, fantôme mesuré, clé de cache `_rtsFitKey` étendue au
  minuteur prêt) : le premier compteur passe toujours devant (A462/A473 : il ne cède jamais) ; le minuteur prêt passe
  devant le SECOND compteur ; il tombe avant tout minuteur en marche. Le rappel « +n » ne compte pas ce qui est montré.
- Le partage : le toucher est refusé sur un lien terminé (`shareFrozen`), comme tout geste ; armer est additif, ouvert à
  tous les rôles comme la tuile du volet.

**Mesures** (ACR, capsule au repos, `zoom` 100/115/130 %) : 430 px — tuile prête aux trois tailles ; 390 px — tuile à
100 et 115 %, pas à 130 % (pas la place : chrono + premier compteur) ; 320 px — jamais (chrono + premier compteur).
Aucun débordement (`scrollWidth ≤ clientWidth`) dans les neuf cas.

**Amende** A473 (« la capsule accueille DEUX compteurs… toujours après les minuteurs ») : le second compteur cède au
minuteur prêt ; il revient dès que le minuteur est lancé (un minuteur en marche passe devant, comme avant).

**Formes écartées.** Proposer tout minuteur non lancé à tout moment (le minuteur de la dose suivante devenait un
bouton). Faire passer la tuile prête devant le premier compteur (A462 : le compte des chocs ne quitte pas la capsule).
Lancer le cycle au démarrage de la session (A330).

**Témoins.** `audit-doctrine` (section « A_L1_1-A_L1_2 ») : neuf mesures de débordement, tuile présente ou absente
selon la place, rien ne part en une seconde, le toucher lance sans volet ni fenêtre, le reste ouvre le volet, et à
430 px le minuteur suivant n'est pas proposé.

## A_L1_3 — Une seule rangée « S'entraîner sur cette aide › » ; la carte « Prendre en main cette aide » (amende A909)

**Le constat.** Le menu ⋯ d'avant la session portait deux rangées sous le même triangle, « Répéter en exercice » et
« Exercice guidé », qu'on lisait comme deux portes vers la même chose ; la carte de l'écran d'entrée disait
« Apprendre avec cette aide », le mot de la révision (Apprendre).

**Décision.**
- **La touche « Exercice » du quai RESTE** (R16).
- Menu ⋯ avant la session : UNE rangée « S'entraîner sur cette aide › » (sous-titre « aucune trace clinique ») plie
  « Exercice libre » (« tout se déroule comme en vrai · dernier : … » — la date d'A909 reste là) et « Exercice guidé »
  (« pas à pas · n gestes · 4 min »).
- Sans guide pour cette aide (seules les aides d'exemple en ont un, `guideFor`), ou pendant un exercice, il n'y a qu'un
  choix : la rangée le fait d'un toucher (sous-titre « exercice libre · dernier : … ») plutôt qu'un pli d'une seule
  rangée.
- La carte de l'écran d'entrée garde sa place (refus v6.3) et s'appelle « Prendre en main cette aide » (le nom de
  Moi › Prendre en main) ; son bouton dit « Exercice guidé », le mot du menu.
- `exoKey` : nom accessible « Exercice libre — rien n'est enregistré comme soin ».

**Amende** A909 (« Répéter en exercice » reste avant la session) : elle reste, sous le nom « Exercice libre », dans le
pli.

**Témoins.** `audit-exercice` (entrée en exercice : une seule rangée d'exercice au premier niveau, le pli porte les deux
choix, « dernier : … » sur « Exercice libre »), `audit-retour` (ordre du menu), `audit-partage` (l'invité n'a pas la
rangée), `audit-guide` (titre de la carte et mot du bouton).

## A_L1_4 — Dans sa complication, la touche ⚡ reste vive et ouvre « ICI · Reprendre » (variante B′ ; amende v5.0.0)

**Le constat.** À une seule complication, entrer faisait DISPARAÎTRE la touche ⚡ du quai (règle v5.0.0 : « on ne
propose pas d'entrer là où l'on est déjà »). Mesuré à 390 px : « Fin » glissait de 36 px et « Tout voir » de 110 px,
sous le pouce qui les avait appris à leur place, au moment précis où l'on entre dans l'urgence. Et la touche partie, le
retour n'existait plus que dans la carte.

**Décision (B′, R17).**
- La touche ne disparaît plus : les quatre touches (Fin · Tout voir · ⚡ · Horodater) gardent leur place toute la
  session. Dans sa complication, la touche n'entre plus (on y est) : elle ouvre la feuille du quai (`#dockSheet`).
- **Une complication** : la feuille a deux rangées — « FV réfractaire (CEE inefficaces) · vous y êtes » marquée
  `ICI` (inerte, `disabled`), puis « ↰ Reprendre · bloc n, titre › » (« le bloc quitté, coches gardées »). Son geste est
  celui du bouton « Reprendre » de la carte (A333 : même visite, mêmes coches), par le même attribut `data-cxback` —
  donc la même garde de partage (`MUTE_SEL`). Le numéro est celui du plan (`flowPlan(f).order`).
- **Plusieurs complications** : l'index d'aujourd'hui ; la rangée courante est marquée `ICI` (pastille en contour, mot
  en capitales), garde « vous y êtes » et reste inerte — et elle est SUIVIE de la même rangée « ↰ Reprendre · bloc n,
  titre › » (décision de l'auteur, 03/12/2026 : « Oui, ajoute Reprendre pour chaque complication »). Une seule fonction
  dessine ce retour dans les deux feuilles (`cxbRow`, dans `renderDockSheet`), donc un dessin et un geste.
- Nom accessible dans la complication : « Complication : … — vous y êtes ; ouvre « Reprendre » » ; `aria-expanded`
  posé dès que la touche ouvre une feuille.

**Amende** la règle v5.0.0 « à UN événement, le bouton disparaît quand on y est » (audit-doctrine, COMPLICATIONS · B, C,
D) : la proposition redevient vraie sans être retirée.

**Formes écartées.** B — la touche éteinte « Vous y êtes » (inerte) : elle garde la place mais retire le retour du
quai (R17). La touche qui disparaît (l'état d'avant, qui déplaçait le quai).

**Témoins.** `audit-doctrine` : section COMPLICATIONS (témoin réécrit : la touche reste, le quai ne bouge pas, la
feuille dit ICI puis « Reprendre · bloc n, … ») et section « A_L1_4-A_L1_5 » (« Reprendre » de la feuille ramène au bloc
quitté et la referme ; le quai n'a pas bougé) ; section « A_L1_4 « Reprendre » sous la complication courante, aussi à
plusieurs » (à deux complications : ICI puis Reprendre, qui ramène au bloc quitté). `audit-complications` vert (l'index à deux, « vous y êtes »).

## A_L1_5 — En « Tout voir », la barre de retour se tait ; elle dit « Revenir au bloc n » (amende A335, P1 v5.7)

**Le constat.** En « Tout voir », deux retours se disaient en même temps : la touche du quai (« Un bloc ») et la barre
flottante « ↰ le bloc en cours ». La barre, elle, n'avait pas de verbe.

**Décision.**
- `syncBlkReturn` se tait tant que la vue est « Tout voir » ouverte depuis le quai (`state.readMode==='static'` et
  `#allBtn` visible, qui dit alors « Un bloc ») : un seul retour.
- Quand elle paraît (en « Un bloc », bloc courant hors de la zone utile), elle dit « Revenir au bloc 1 · titre » (ou
  « Revenir à titre » sans numéro, « Revenir au bloc en cours » sans titre) ; son nom accessible est la même phrase.
  Le numéro vient toujours de la pastille (A335 : jamais « Bloc Bloc 1 ») ; A335 la reprenait telle quelle, sans verbe.

**Témoins.** `audit-doctrine` section « A_L1_4-A_L1_5 » : en « Un bloc », défilé loin, la barre paraît et dit
« Revenir au bloc n » ; en « Tout voir », défilé loin, elle se tait. Section P1 inchangée et verte.

## A_L1_6 — « SESSION » ne se dit plus au sur-titre, la capsule le dit (planche 15 ; amende A519)

**Le constat.** Au téléphone, « ● SESSION » se lisait deux fois l'un sous l'autre : au sur-titre (A519) et dans la
capsule (« ● SESSION 00:02 »).

**Décision.** En session ORDINAIRE, le mot du mode du sur-titre (`.bs-m`) se tait, à toute largeur (la capsule le
dit partout). Les EXCEPTIONS gardent leur mot (« ▲ Exercice », « ▪ Vous suivez », « ■ Aperçu » : le placard d'A14
protège d'une méprise) ; « Avant la session » reste avant le premier geste ; catégorie · code restent.

**Mesure.** Aide sans catégorie ni code : le sur-titre passe de « Avant la session » au silence au démarrage ; l'en-tête
garde 60 px, et le titre la même place (24 px) avec ou sans sur-titre en session.

**Amende** A519 (lot v6.0 § 3 : « Session » au sur-titre).

**Témoins.** `audit-doctrine` (section « A_L1_6-A_L1_8 » ; témoin de crise de K6 réécrit : il lit la capsule),
`audit-exercice` (session réelle : « ● Session » au quai seulement), `audit-partage` (le mode est dit une fois, par la
capsule).

## A_L1_7 — La feuille « Horodater » ne répète pas l'alarme, et ses chips disent l'étape entière

**Le constat.** La feuille de notation répétait le rappel rouge « 1 étape critique en attente » (déjà porté par la
carte du bloc, à l'écran au-dessus), et ses chips coupaient l'étape au troisième mot (`tagShort` : « Vérifier
conscience et »).

**Décision.**
- Plus de `dockSheetWarn()` dans la feuille « Horodater » : une feuille de NOTATION ne répète pas une alarme. La
  feuille ⚡, qui interrompt le parcours, garde le sien (AC 120-71B § 5.5).
- Les chips disent le nom ENTIER de l'étape (`tkChipTxt` : le libellé avant « :: », espaces repliés), sur deux lignes
  au besoin : `#dockSheet .ds-chip` passe à la ligne, garde ses 44 px, aligne à gauche, ne déborde jamais. Le nom
  accessible des chips de compteur suit.
- Le titre « Repère posé » / « Horodater » n'est pas touché (lexique : lot L2).

**Témoins.** `audit-doctrine` section « A_L1_6-A_L1_8 » : pas de rappel, « Vérifier conscience et respiration »
entière, aucune chip qui déborde, ≥ 44 px.

## A_L1_8 — Une seule unité de progression : l'étape (amende A591, A130)

**Le constat** (mesuré sur l'ACR, 390 px). La même aide se comptait de quatre façons : « 4 blocs · 1 décision » sur
l'écran d'entrée (en-tête « Parcours »), « 3/12 étapes » en session (`ovProgTxt`), « 5 blocs · 2 posologies · … » sur
la Page (`svCountsTxt` → `carryParts`, où la décision comptait pour un bloc), et « 0 bloc terminé sur 1 » sur la carte
« Session terminée » de l'accueil (A591). « Dernière session : … · n blocs » (`preLastSessHtml`) comptait encore autre
chose (les blocs passés).

**Décision.**
- UNE source : `stepsDone(f,nav,navSeq,checked,navPos)` — le compte de la session (`minimapData`, dernier passage de
  chaque bloc) ; le dénominateur est le même partout : toutes les étapes de l'aide. `stepsSurTxt(d,t)` écrit
  « 3 étapes cochées sur 12 » (en mots, A591 : jamais une coche sur rien).
- Entrée : « Parcours · 12 étapes · 1 décision » ; session : « 3/12 étapes » (inchangé) ; Page et atelier d'import :
  « 12 étapes · 2 posologies · … » (`carryParts`) ; carte de fin : « … · 3 étapes cochées sur 12 » ; « Dernière
  session : … · 3 étapes cochées sur 12 · durée ». Une aide sans étape ne dit rien.
- Le dépliant « Historique · n blocs » du journal en session n'est pas une unité de progression : il nomme les rangées
  qu'il replie (des blocs). Il reste.
- La carte de fin est en mémoire (`lastEndedSession`) : son champ `passes` devient `steps`, rien n'est stocké.

**Amende** A591 (« 2 blocs terminés sur 3 ») et A130 (l'atelier compte « les BLOCS » : il compte les étapes, ce qui
distingue toujours un algorithme d'une ébauche).

**Formes écartées.** Garder « blocs » à l'entrée (c'est la structure) : la planche demande une seule unité, et
l'entrée disait 4 quand la Page disait 5 pour les mêmes blocs.

**Témoins.** `tests.html` (`carryParts`, `svCountsTxt`, `stepsDone`, `stepsSurTxt` ; témoins réécrits : le décor porte
des étapes), `audit-doctrine` (section « A_L1_6-A_L1_8 » : entrée, session, Page et carte de fin en étapes, même total ;
A591 et A130 réécrits).

## A_L1_9 — Le point regardé de la Page se recale jusqu'au centre (complète A557)

**Constat (mesuré).** Rouge révélé par A_L1_5. Sur la Page de l'aide à 200 % en session, un redimensionnement de
1280 à 900 px faisait passer la vue de 0,511 à 0,448 de la feuille. Le défaut existait déjà :

1. le re-rendu au palier recrée la feuille à son échelle d'origine ;
2. le navigateur ramène alors le défilement à 0 ;
3. la reprise d'A557 recalait le point **une seule fois**, sur « le centre de la part visible du défileur ».

Or, dans `main`, ce défileur est aussi haut que la feuille. Tant que son haut est à l'écran (défilement à 0), son
centre visible est plus bas que celui de la fenêtre. La correction visait donc le mauvais centre.

La réserve de la barre de retour (`body.bkr-on`, 68 px au bas de `main`) gardait la page juste assez haute pour que
le navigateur ne ramène pas le défilement à 0. En taisant la barre dans « Tout voir », A_L1_5 a retiré cette béquille.

**Décision.** `pinchBind` recale en plusieurs passes (`poser` : trois au plus, arrêt sous 1 px). Après la première,
le centre visible est celui de la fenêtre, et la deuxième pose le point. La même fonction sert au redimensionnement
sur place et au défileur neuf d'un re-rendu.

**Forme écartée.** Remettre une réserve en bas de page dans « Tout voir ». Cela ne marchait que par une coïncidence
de hauteur : une feuille plus courte retombait dans le défaut.

**Témoin.** `audit-doctrine` A557 « Page de l'aide à 200 % : le point regardé survit au re-rendu du palier ». Il est
inchangé : rouge sans le correctif, vert avec.
