# Lot v6.4 — la revue d'usage validée par l'auteur, en six parties (A915-A958)

> Fichier normatif. Les numéros A sont des adresses : ne jamais renuméroter.

**Origine.** La revue UX/UI de la v6.3 (planches 1 à 15, reprises R16 à R20), validée planche par planche par
l'auteur le 03/12/2026 (« OK pour tout ce que j'ai validé de l'audit ; implémente, si besoin en lots parallèles »).
Six parties implémentées en parallèle puis intégrées ; chacune garde sa doctrine telle qu'écrite. Ce qui n'était pas
validé n'est pas fait (niveau 2 du zoom mis de côté, forme C refusée).

## Partie 1 — la session : le minuteur prêt, une seule porte d'exercice, la touche ⚡ qui reste, et trois redites en moins (A915-A923)

> Fichier normatif. Les jetons `A_L1_n` sont provisoires : ils prennent un numéro A à l'intégration du lot (méthode,
> AGENTS.md étape 6), sans changer de sens. Ne jamais les renuméroter entre eux.

**Origine.** Planches 1, 2 et 3 de la revue v6.4, puis leurs reprises R16 (planches 1 et 2 révisées, « OK ») et R17
(variantes de la planche 3 : B′ retenue, « OK »), et les retraits « session » de la planche 15 (« OK »). Chaque point a
été mesuré avant d'être corrigé ; les mesures sont celles de l'ACR d'exemple, au téléphone (390 × 844 sauf mention).

### A915 — Dans l'ACR d'exemple, « RCP immédiate » lance « Cycle RCP » (amende A377)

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
  (`GUIDE_GESTES`) dit le minuteur prêt (A916).

**Amende** A377 (lot-v5-31 : « le cycle RCP reste un minuteur de fiche (règle du prompt) » — il le reste, mais sa coche
d'ouverture le lance).

**Témoins.** `audit-doctrine` (section « A915-A916 ») : l'étape porte le lien, le cycle ne tourne pas avant la
coche, il tourne après. `audit-prompt` vert (le prompt garde ses sections).

### A916 — La capsule propose le minuteur PRÊT, qu'un toucher lance, quand la place le permet (amende A473)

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

**Témoins.** `audit-doctrine` (section « A915-A916 ») : neuf mesures de débordement, tuile présente ou absente
selon la place, rien ne part en une seconde, le toucher lance sans volet ni fenêtre, le reste ouvre le volet, et à
430 px le minuteur suivant n'est pas proposé.

### A917 — Une seule rangée « S'entraîner sur cette aide › » ; la carte « Prendre en main cette aide » (amende A909)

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

### A918 — Dans sa complication, la touche ⚡ reste vive et ouvre « ICI · Reprendre » (variante B′ ; amende v5.0.0)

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
feuille dit ICI puis « Reprendre · bloc n, … ») et section « A918-A919 » (« Reprendre » de la feuille ramène au bloc
quitté et la referme ; le quai n'a pas bougé) ; section « A918 « Reprendre » sous la complication courante, aussi à
plusieurs » (à deux complications : ICI puis Reprendre, qui ramène au bloc quitté). `audit-complications` vert (l'index à deux, « vous y êtes »).

### A919 — En « Tout voir », la barre de retour se tait ; elle dit « Revenir au bloc n » (amende A335, P1 v5.7)

**Le constat.** En « Tout voir », deux retours se disaient en même temps : la touche du quai (« Un bloc ») et la barre
flottante « ↰ le bloc en cours ». La barre, elle, n'avait pas de verbe.

**Décision.**
- `syncBlkReturn` se tait tant que la vue est « Tout voir » ouverte depuis le quai (`state.readMode==='static'` et
  `#allBtn` visible, qui dit alors « Un bloc ») : un seul retour.
- Quand elle paraît (en « Un bloc », bloc courant hors de la zone utile), elle dit « Revenir au bloc 1 · titre » (ou
  « Revenir à titre » sans numéro, « Revenir au bloc en cours » sans titre) ; son nom accessible est la même phrase.
  Le numéro vient toujours de la pastille (A335 : jamais « Bloc Bloc 1 ») ; A335 la reprenait telle quelle, sans verbe.

**Témoins.** `audit-doctrine` section « A918-A919 » : en « Un bloc », défilé loin, la barre paraît et dit
« Revenir au bloc n » ; en « Tout voir », défilé loin, elle se tait. Section P1 inchangée et verte.

### A920 — « SESSION » ne se dit plus au sur-titre, la capsule le dit (planche 15 ; amende A519)

**Le constat.** Au téléphone, « ● SESSION » se lisait deux fois l'un sous l'autre : au sur-titre (A519) et dans la
capsule (« ● SESSION 00:02 »).

**Décision.** En session ORDINAIRE, le mot du mode du sur-titre (`.bs-m`) se tait, à toute largeur (la capsule le
dit partout). Les EXCEPTIONS gardent leur mot (« ▲ Exercice », « ▪ Vous suivez », « ■ Aperçu » : le placard d'A14
protège d'une méprise) ; « Avant la session » reste avant le premier geste ; catégorie · code restent.

**Mesure.** Aide sans catégorie ni code : le sur-titre passe de « Avant la session » au silence au démarrage ; l'en-tête
garde 60 px, et le titre la même place (24 px) avec ou sans sur-titre en session.

**Amende** A519 (lot v6.0 § 3 : « Session » au sur-titre).

**Témoins.** `audit-doctrine` (section « A920-A922 » ; témoin de crise de K6 réécrit : il lit la capsule),
`audit-exercice` (session réelle : « ● Session » au quai seulement), `audit-partage` (le mode est dit une fois, par la
capsule).

### A921 — La feuille « Horodater » ne répète pas l'alarme, et ses chips disent l'étape entière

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

**Témoins.** `audit-doctrine` section « A920-A922 » : pas de rappel, « Vérifier conscience et respiration »
entière, aucune chip qui déborde, ≥ 44 px.

### A922 — Une seule unité de progression : l'étape (amende A591, A130)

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
des étapes), `audit-doctrine` (section « A920-A922 » : entrée, session, Page et carte de fin en étapes, même total ;
A591 et A130 réécrits).

### A923 — Le point regardé de la Page se recale jusqu'au centre (complète A557)

**Constat (mesuré).** Rouge révélé par A919. Sur la Page de l'aide à 200 % en session, un redimensionnement de
1280 à 900 px faisait passer la vue de 0,511 à 0,448 de la feuille. Le défaut existait déjà :

1. le re-rendu au palier recrée la feuille à son échelle d'origine ;
2. le navigateur ramène alors le défilement à 0 ;
3. la reprise d'A557 recalait le point **une seule fois**, sur « le centre de la part visible du défileur ».

Or, dans `main`, ce défileur est aussi haut que la feuille. Tant que son haut est à l'écran (défilement à 0), son
centre visible est plus bas que celui de la fenêtre. La correction visait donc le mauvais centre.

La réserve de la barre de retour (`body.bkr-on`, 68 px au bas de `main`) gardait la page juste assez haute pour que
le navigateur ne ramène pas le défilement à 0. En taisant la barre dans « Tout voir », A919 a retiré cette béquille.

**Décision.** `pinchBind` recale en plusieurs passes (`poser` : trois au plus, arrêt sous 1 px). Après la première,
le centre visible est celui de la fenêtre, et la deuxième pose le point. La même fonction sert au redimensionnement
sur place et au défileur neuf d'un re-rendu.

**Forme écartée.** Remettre une réserve en bas de page dans « Tout voir ». Cela ne marchait que par une coïncidence
de hauteur : une feuille plus courte retombait dans le défaut.

**Témoin.** `audit-doctrine` A557 « Page de l'aide à 200 % : le point regardé survit au re-rendu du palier ». Il est
inchangé : rouge sans le correctif, vert avec.


## Partie 2 — « Tout voir » à une rangée d'échelle, et les mots (A924-A932)

> Fichier normatif. Les numéros A sont des adresses : ne jamais renuméroter. (Les jetons `A_L2_n` sont provisoires :
> l'intégrateur les remplace par leurs numéros définitifs.)

**Origine.** La revue UX/UI de la v6.3, planches 4 (« Tout voir » en session) et 5 (lexique), reprises en planches 17
(la rangée mesurée), 18 (les mots) et 20 (deux signes distincts). Validations de l'auteur, le 03/12/2026 :
- planche 4 : « OK pour une seule rangée de zoom mais je ne suis pas sûr que ça passe sur toutes les largeurs ?
  Niveau 2 mets de côté » ; planche 17 : « OK. Juste bouton plein écran et ajusté ne peuvent-ils pas être confondus ? » ;
- planche 20 : « OK pour Largeur ; non pour C » ; « l'icône largeur peu visible, flèches très collées » → « Je te
  laisse choisir la meilleure icône pour largeur » ;
- planches 5 et 18 : « N° 18 : OK tout ».

### A924 — « Tout voir » : une seule rangée d'échelle, trois paliers de mots (amende A575, A582)

**Le constat, mesuré.** Dans « Tout voir » › Page en session, la barre d'échelle portait six commandes : Plein écran ·
⤢ Ajusté · − · 100 % · ＋ · 1:1. Elle prenait deux à trois rangées partout au téléphone : 98 px sous la capsule à 100 %,
127 px à 130 %, 187 px à 320 px et 130 % (planche 17). « 1:1 » et « 100 % » disaient la même chose.

**Décision.**
- **Cinq éléments, une rangée** : `[expand] Plein écran · [↔] Largeur · − 100 % ＋`. « 1:1 » part (`data-svzoom="reset"`
  n'est plus émis ; `svZoomStep` garde sa branche par défaut, la taille d'auteur).
- **Les mots partent par paliers de largeur de MISE EN PAGE** (`html.zw*`, posés par `syncZoomWidth`, jamais une media
  query, règle 10) : sous `zw430`, « Plein écran » perd son mot ; sous `zw360`, « Largeur » aussi. Le mot est un
  `<span class="sv-zw">` masqué ; le bouton garde son nom (`aria-label` : « Plein écran », « Largeur ») et sa bulle
  (`title`). La règle est bornée à `main` : la fenêtre « Tableau » (`.pm-tools`, sans « Plein écran ») a sa propre ligne
  et garde ses mots.
- **Le retour à la ligne reste en filet** (`flex-wrap`) : 320 px à 130 % est le seul cas qui passe sur deux rangées.

**Mesuré** (Chromium, émulation tactile, « Tout voir » en session sur l'ACR d'exemple ; la barre a 36 px de gouttières).
Largeurs naturelles : 375 px (les deux mots), 296 (« Largeur » seul), 240 (icônes). Hauteur de la barre : **52 px aux
quatorze tailles** (320/360/375/390/430 × 100/115/130 %), **98 px à 320 × 130 %** (mise en page 246 px, 210 de place
pour 240). Paliers effectifs : les deux mots à 430 × 100 % ; « Largeur » seul à 360-390 × 100 % et 430 × 115 % ; les
icônes ailleurs. Les paliers choisis sont ceux qui existent : un « Plein écran » en toutes lettres tiendrait dès 411 px
de mise en page, et « Largeur » dès 332 ; aucun palier n'existe entre (`ZOOM_W_STEPS`), et en ajouter un pour quinze
pixels n'est pas demandé.

**Formes écartées.**
- *Niveau 2 — « Tout voir » s'ouvre sur « Plan » au téléphone* : mis de côté par l'auteur. Rien ici n'en dépend ; s'il
  revenait, la rangée vivrait sous l'onglet « Page » du segmenté (A910), sans rien défaire.
- *Forme C — « Plein écran » hors de la rangée* (à droite du segmenté) : **refusée par l'auteur** (planche 20).
- *Garder « Largeur » en toutes lettres à tous les paliers* (variante B de la planche 17) : deux rangées à 320 × 115 % et
  de 320 à 390 px à 130 %.

**Témoin.** `audit-doctrine` « Tout voir · une rangée d'échelle, « Largeur » à plat, le bord se fond (A924-3) »
(69 contrôles) : une rangée aux quatorze tailles (le filet à 320 × 130 %), plus de « 1:1 » ni d'annonce, les mots
suivent `zw430`/`zw360`, chaque bouton garde nom et bulle.

### A925 — « Largeur », à plat : un geste, un mot, un signe, partout (amende la doctrine du « ⤢ Ajusté », A133 · A150)

**Le constat** (planche 20). « Plein écran » (icône `expand`) et « ⤢ Ajusté » (le caractère) étaient le **même dessin** :
deux flèches en diagonale. Avec leurs mots côte à côte on s'en sortait ; au palier étroit d'A924, plus rien ne les
distinguait. Le ⤢ est la grammaire des ouvertures plein écran (« même glyphe ⤢ » de Se repérer et Consulter, E6 de la
table `uiIcon`) ; « Ajusté » l'empruntait pour un geste d'échelle. Et la visionneuse PDF fait le même geste
(`data-pz="fit"`) sous un autre mot, « Largeur ».

**Décision.**
- « ⤢ Ajusté » devient **« Largeur »**, le mot de la visionneuse. « Plein écran » garde `expand`, son seul usage.
- **Une icône neuve, `fitw`** dans la table `uiIcon` : une seule flèche horizontale à deux pointes, en trois traits
  (`M2 12h20`, `M6 8l-4 4 4 4`, `M18 8l4 4-4 4`). Vue à 15 px (capture) : la flèche prend toute la largeur de l'icône,
  les pointes se lisent. Sans les mots, les deux signes se séparent par leur seule orientation (en diagonale :
  agrandir la fenêtre ; à plat : ajuster l'échelle).
- **La visionneuse PDF prend le même signe** devant son « Largeur ». Il est posé au démarrage depuis `uiIcon` (la coque
  statique n'appelle pas de fonction ; recopier le tracé dans le HTML en ferait deux sources), avec le même palier que
  la Page : sous `zw360`, le mot part (`.fz-w`), le nom et la bulle restent.
- **Filet de la barre PDF** (hors du strict périmètre, mesuré en passant) : sous ~340 px de mise en page, la barre
  d'outils PDF ne passait pas à la ligne et « ⤓ Télécharger » sortait de l'écran (dernier bouton à 348 px pour une
  fenêtre de 320, avant ce lot). `.pdf-tools` prend `flex-wrap` et, sous `zw360`, un écart de 4 px : les six commandes
  tiennent sur une ligne à 320 px (291 px pour 298), et passent à la ligne, sans rien perdre, en dessous.

**Formes écartées (planche 20, essais à 15 px).** Deux bords verticaux et deux pointes (une tache) ; bords écartés
(encore serré) ; sans pointes (on lit une cote). Garder « Ajusté » avec la flèche à plat (variante B : l'écart de mots
avec la visionneuse restait).

**Témoin.** Même section qu'A924 : le tracé `M2 12h20` dans « Largeur » de la Page, et dans « Largeur » de la
visionneuse (mot, nom et bulle gardés).

### A926 — Le bord de la feuille se fond ; l'annonce « la feuille dépasse à droite » part (remplace A581, A582)

**Le constat.** L'annonce « la feuille dépasse à droite — défiler, ou « ⤢ Ajusté » » (`.sv-ovf`) pendait sous la barre
en languette (A581 dans la fenêtre, A582 en session). Elle redisait en mots ce que le bord coupé montre, couvrait le
haut de la feuille, et nommait un bouton qui change de nom (A925).

**Décision.** Un **fondu sur le bord du défileur** (`.sv-scroll`) là où il reste de la feuille à voir : à droite tant
qu'on n'est pas au bout, à gauche dès qu'on a défilé, les deux au milieu, aucun quand la feuille tient (après
« Largeur »). C'est un **masque** (`mask-image`, jeton `--edge-mask`, 32 px), pas un calque posé dessus : rien n'est
inerte au pointeur (A68), la feuille reste touchable jusqu'au bord. Les classes `fd-r`/`fd-l` sont posées sur la
MESURE par `svFondu` (marge de 4 px contre le clignotement de sous-pixel), après chaque écriture d'échelle
(`svApplyZoom`) et à chaque défilement horizontal, groupé par image. `.sv-ovf`, ses trois règles et son déplacement dans
`.pm-tools` sont purgés (règle 14, vérifié au grep : zéro émission).

**Témoin.** Même section : fondu à droite seulement à 100 %, à gauche seulement au bout, des deux côtés au milieu,
aucun après « Largeur ».

### A927 — L'écran allumé : la question au rail, l'état en clair dans le volet (« Veille coupée / active » part)

**Le constat** (planches 5 et 18). « Veille coupée / Veille active » datait de la v5.6 ; depuis la v5.172, « Veille »
est un onglet entier (les parutions), dans la même colonne, quelques centimètres plus haut. Un mot, deux choses.

**Décision** (option A de la planche 18, « Garder l'écran allumé »). Le seul contrôle est `#wakeToggle`, rendu à deux
endroits, et chacun prend le dessin qui lui convient :
- **au rail du bureau**, c'est une rangée à interrupteur sous l'intertitre « Pendant la session » : elle pose la
  question, **« Garder l'écran allumé »**, et dit l'état en clair dessous, en gris : **« Écran toujours allumé »** ou
  **« L'écran peut s'éteindre »** (`.rt-sl`, `.rt-ss`). Le « pendant la session » de la planche est l'intertitre de la
  liste : il n'est pas redit sous la rangée ;
- **dans le volet (téléphone, tablette)**, c'est une pastille à bascule, comme sa voisine « Son activé / Son coupé » :
  elle dit l'état en clair (« Écran toujours allumé » / « L'écran peut s'éteindre »), et la question est sa bulle
  (« Garder l'écran allumé pendant la session — oui ; appuyer pour… »).
Une source pour les mots (`wakeEtat`, `wakeTitle`, `wakeLblHtml`), lue par le rendu et par `syncWakeBtn`.

**Fait autrement que le brief, et pourquoi.** Le brief disait l'interrupteur « Garder l'écran allumé » et, au rail,
« l'état en clair ». Les deux sont au rail (la question en titre, l'état dessous). Dans le volet, une pastille au
libellé FIXE (« Garder l'écran allumé ») ne dirait son état que par sa couleur (ambre quand l'écran peut s'éteindre) :
la règle 8 l'interdit (« une couleur n'est jamais seule »). Elle dit donc l'état, comme le son.

**Le prix, mesuré.** « L'écran peut s'éteindre » est plus long que « Veille active » : au téléphone (390 px), quand
« silencieux ? » est affiché, la rangée des réglages du volet passe sur deux lignes (57 → 109 px). Les deux
interrupteurs restent ensemble et l'avertissement part en premier, comme J115 le veut.

**Forme écartée (planche 18).** B, « Écran allumé · Écran en veille auto » (deux libellés à apprendre) ; C,
« Anti-veille » (garde « veille »). Et « Écran maintenu / normal » (première proposition : « maintenu » ne dit pas quoi).

### A928 — « Heure notée » : l'objet du journal ; « repère » reste aux doses

**Le constat.** « Repère posé · 00:03 » titrait la feuille « Horodater », sur le même écran que « Repères
posologiques » (les doses). Trois choses (doses, seuils, heures notées), deux mots.

**Décision.** L'objet que « Horodater » crée s'appelle **« heure notée »** : la feuille (« ⏱ Heure notée · 00:03 », son
champ « Nommer cette heure », la pastille d'un compteur « … et nommer cette heure »), le compte rendu (couloir
« Heures notées » de la frise, « Aucune heure notée. »), le moniteur (« Heure notée » quand elle n'a pas de nom,
« + 2 heures notées avant »), la ligne « où en est » d'une session vive (« dernière heure notée 14h47 »), les annonces
au lecteur d'écran (« Heure nommée : … », « Compteur incrémenté : … — heure notée »), le GLOSSAIRE (« Horodater ») et le
prompt IA (« les heures notées du JOURNAL DES ACTIONS »). « Repère » reste aux doses. Le partage (« renvoyer vos
repères », miroir optique) n'est pas touché : hors lot.

### A929 — « Quand l'utiliser », partout

L'auteur remplissait « Condition d'entrée » ; l'équipe lisait « Quand l'utiliser », et le sommaire collant d'A912 reprend
les mots de l'éditeur. L'intitulé de l'éditeur (`.ed-entry`) et sa pastille du sommaire (`ED_SECS`) deviennent
**« Quand l'utiliser »** ; le sous-titre de l'éditeur reste « quand déclencher cette procédure ». La Page (« Reconnaître —
critères d'entrée ») n'est pas renommée : ses cellules portent un verbe chacune (« Reconnaître », « Éliminer »,
« Ne pas oublier »), c'est un autre dessin ; la question est laissée à l'auteur.

### A930 — « Diagnostics différentiels », partout

Trois noms pour une section : « Diagnostics différentiels » (lecture), « 2 diagnostics à éliminer » (le lien de la même
page) et « Diagnostics à éliminer » (éditeur). L'auteur garde « différentiels ». L'éditeur et le lien changent :
**« Le tableau ne colle pas ? → 2 diagnostics différentiels ▸ »** ; le lien mène à une section qui porte son nom.
*Écartées (planche 18)* : B, « Diagnostics à éliminer » partout (deux lignes là où une suffit, et le sommaire ne prend
que le titre) ; C, « Différentiels à éliminer » (se lit mal hors contexte).

### A931 — « lisez l'étape à voix haute » ; « À vérifier » gardé

La feuille « Vérifier » disait « lisez le challenge, constatez l'état réel » : un anglicisme de pilote que personne ne
dit au déchocage. Elle dit **« lisez l'étape à voix haute, constatez l'état réel »**. La section « À vérifier » est
gardée telle quelle (option A de la planche 18 : elle couvre surveillances ET pièges, ce que « À surveiller » ne dit
pas ; « Points de vigilance » est écarté, « VIGILANCE » étant le mot d'état d'une étape, A345). Le bouton « Vérifier »
du bloc reste (gardé en v6.3). Le vocabulaire « challenge » de l'éditeur (« challenge très long ») et du prompt IA n'est
pas visé.

### A932 — Les mots retirés ne reviennent pas : `check-lexique` les refuse

`check-lexique` (A461) refuse désormais aussi, dans le texte affiché (commentaires, styles et prompt IA exclus) :
« Veille coupée/active », « Repère posé », « Condition d'entrée », « diagnostic(s) à éliminer », « lisez le challenge » et
« ⤢ Ajusté ». **Vérifié capable d'échouer** : deux mots réintroduits (une pastille, la feuille « Vérifier ») → rouge,
avec la ligne et le mot qui remplace ; fichier restauré → vert.

**Témoin des mots présents.** `audit-doctrine` « Les mots de la v6.4 … (A927-8) » (7 contrôles), par les vrais
gestes : le lien du tableau atypique, la rangée du rail (les deux états), le volet du téléphone (état et bulle), la
feuille « Vérifier », la feuille « Horodater », l'éditeur (pastille, intitulé, « Diagnostics différentiels », aucun
ancien intitulé). `audit-k5`, `tests.html` (`liveWhereText`, `sessFrise`, `monBandData`) et deux sections
d'`audit-doctrine` (veille, moniteur) suivent les nouveaux mots.

**Non vérifié.** Un iPhone réel (le masque du fondu sous Safari iOS, la lisibilité de `fitw` à la densité d'un écran
Retina, le volet en vrai) ; le verrou d'écran réel (les harnais le simulent).


## Partie 3 — l'accueil, la recherche et les bibliothèques (A933-A937)

> Fichier normatif. Les jetons `A_L3_n` sont provisoires : ils prennent leur numéro A définitif à l'intégration du
> lot v6.4 (renuméroter ici, dans le code et dans les harnais qui les citent, en une passe).

**Origine.** La revue d'usage de la v6.3 (planches 6, 7, 8, 15, 16 et 19), validée point par point par l'auteur. Cinq
décisions. Rien sur le serveur. Aucun champ du modèle n'est ajouté ni retiré (règle 12 non engagée).

**Comment on a mesuré.** Une sonde Playwright sur la v6.3.1 (Chromium, 390 × 844 au toucher et 1280 × 860), compte
d'essai monté dans la page : Perso avec les deux aides d'exemple, une bibliothèque partagée « SMUR » (catégorie
« Réanimation », une copie de l'ACR « à relire »), une collection « Garde SMUR » qui contient l'ACR. Le témoin qui en
est tiré (`audit-doctrine`, section « Accueil · lot v6.4 L3 … ») échoue sur la v6.3.1 (28 contrôles sur 30) et passe
sur ce lot (30 sur 30).

### A933 — « à relire » est du texte gris, sans △, à ses trois niveaux ; « Relecture · n » est neutre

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

### A934 — On cherche toujours partout ; le contexte d'où l'on part passe en tête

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

### A935 — Une seule bibliothèque : l'onglet ouvre sa liste ; la colonne ne redit ni « Tout » ni « Accès direct »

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

### A936 — « Ouvertes récemment » ne redit pas l'Accès direct

**Amende A606** (le bas du lanceur).

**Le constat** (planche 15, « à taire »). Après une session, l'ACR paraissait deux fois sur l'accueil : en tuile
d'Accès direct et dans « Ouvertes récemment », juste dessous.

**Décision.** Un élément déjà en tuile n'entre pas dans « Ouvertes récemment » (`lanceurBasHtml(…, enTuile)`). Les
cinq places vont aux suivants. Une session vive n'y était déjà pas (« En cours », A523).

### A937 — Moi › « Journal : étiquettes et synchro »

**Amende A880** (le nom de la section « Sessions et journal »).

**Le constat** (planche 16). La rangée « Sessions et journal » de Moi se lisait comme une seconde porte vers l'onglet
Sessions. Elle règle en fait le journal des sessions : les étiquettes (le vocabulaire des repères) et la
synchronisation de l'historique.

**Décision.** La rangée et sa page s'appellent « Journal : étiquettes et synchro » (`ME_SECS.sess`, racine de Moi).
L'onglet Sessions ne change pas. Aucun lien d'application (`#…`) ni aucune étape du guide ne citait l'ancien nom.

**Forme écartée.** *Fusionner la section avec l'onglet Sessions* : refusée par l'auteur.


## Partie 4 — l'éditeur des minuteurs, compteurs et complications ; le pied de l'écran d'entrée (A938-A944)

> Fichier normatif. Les jetons `A_L4_n` sont provisoires : ils reçoivent leur numéro A à l'intégration du lot v6.4
> (règle « Écrire la décision » d'AGENTS.md). Ne jamais renuméroter un numéro A une fois attribué.

**Origine.** La revue d'usage (planches P09 « éditeur », P10 « écran d'entrée », R16 « mesures », planche 10 révisée)
validée par l'auteur : « Planche 9 : OK » ; planche 10 → R16 : « la pastille reste », « N° 16 : Planche 10 OK » ;
« Planche 15 : OK » (le retrait de la barre). Relus avant le code : A377, A383, A403, A440, A462, A520, A521, A571,
A613-A631, A716, A806, A852, A857, A881, A912.

**Mesures d'ensemble** (ACR d'exemple, 390 × 844, tactile, Chromium ; avant = la base du lot, mesurée sur la même sonde) :

| Ce qu'on mesure | Avant | Après |
|---|---|---|
| Section « Minuteurs & compteurs » de l'éditeur | 1 330 px | 309 px |
| Section « Complications » de l'éditeur | 222 px | 108 px |
| Page de l'éditeur d'aide, entière | 6 025 px | 4 674 px |
| Pied « Suivi » de l'écran d'entrée, 390 px | 212 px | 76 px |
| Pied « Suivi » de l'écran d'entrée, 1 280 px | 188 px | 76 px |

### A938 — Un minuteur, un compteur, une complication : une rangée résumée, une feuille de réglages

**Le constat, mesuré.** Chaque objet était une carte de champs ouverte (nom, « Nom court », durée, « Cycle »,
échéance, pas, départ, liaison…), l'un sous l'autre : la section des outils de l'ACR d'exemple mesurait 1 330 px au
téléphone, deux écrans de défilement pour quatre objets dont on règle les champs une fois. Lire ce que fait un objet
demandait de lire tous ses champs.

**Décision.**
- **Une rangée par objet** (`tmRowHtml`, `.tmr`) : l'icône de la porte « ＋ » (A912 : une alarme sonne, un
  chronomètre monte, № compte, l'éclair), le nom, et une sous-ligne qui dit l'objet en mots, celle de la planche :
  « 2 min · se relance · lancé par « RCP immédiate » +1 » (`tmResume`), « compteur · compté par « Choc » · relance
  « Cycle RCP » » (`cnResume`), « ouvre le bloc « FV réfractaire » » (`cxResumeTxt`). Un défaut se dit à sa place, en
  △ (« △ sans durée », « △ cible à choisir »). Ces trois fonctions sont PURES et testées.
- **La rangée ouvre SA feuille** (`#tmSetModal`, `tmSetOpen`) : la grammaire de « Réglages de l'étape » (A383),
  feuille du bas au téléphone, « OK » en tête, la suppression en pied (« Supprimer le minuteur »). Les champs y
  vivent ; rien ne change dans le modèle.
- **L'étiquette « CYCLE » part** : « se relance » le dit dans la sous-ligne, et l'interrupteur « Se relance » le règle
  dans la feuille (« repart seul à chaque sonnerie » / « sonne une fois, puis attend »). `.blk-type.tm-kind` est purgé.
- **A716 tient** : chaque champ de la feuille relit l'éditeur derrière elle (`tmSetRedoEd` : `keepAnchor` puis
  `renderEditor`), la feuille n'est pas redessinée sous le doigt et son champ garde le focus. Le mécanisme change de
  lieu — la relecture était faite depuis le champ de la carte —, pas de règle.
- **La porte « ＋ » crée dans la feuille** : l'objet créé (A912, `edAdd`) ouvre sa feuille, le curseur dans le nom ;
  la rangée est ancrée derrière. La poignée ⠿ reste sur la rangée (à partir de deux, A808).
- **A440 est suivi** : « vers le compteur » des Réglages d'une étape ouvre la feuille du compteur
  (`modalHandoffClose` puis `tmSetOpen('n', i)`).
- Purge (règle 14) : `.tmedit`, `.tme-*`, `.cx-edit-row`, `.cx-edit-ic`, `.cx-short`, `.cx-tgt*`, `.cn-uses`,
  `.tme-more`, et les écouteurs de la carte ; vérifié au grep (zéro émission).

**Le piège, payé pendant le lot.** La fonction de la sous-ligne d'une complication s'est d'abord appelée
`cxResume`, nom déjà pris par la REPRISE d'une complication en session (`cxResume(f,id)`). Une seconde déclaration de
même nom écrase la première sans erreur ; « Reprendre » ne marchait plus en session, et `check-fns` ne voit pas les
doublons. `audit-complications` l'a attrapé. Renommée `cxResumeTxt`.

**Témoins.** `tests.html` (groupe « A_L4 ») : sous-lignes d'un minuteur, d'un minuteur sans relance lancé par un bloc, d'un
compteur, d'une complication, cible absente. `audit-k5` : la porte crée l'objet dans sa feuille (rangée à l'écran,
feuille ouverte, focus dans `#tmsNom`) ; la rangée d'un compteur garde sa poignée sur sa ligne ; chrono, « Se
relance », cible et champs numériques réglés dans la feuille. `audit-doctrine` (ancrage de la porte, A641 ; Q1 : le minuteur créé par une proposition de relecture s'ouvre dans sa
feuille ; A808 : l'intitulé d'une carte borde l'ICÔNE d'une rangée, la rangée allant d'un bord à l'autre — témoin
réécrit, la propriété reste ; « la porte ＋ amène sur ce qu'elle crée » : la section des outils, raccourcie, arrive
près du bas de l'éditeur — à 844 px le compteur créé bute à 154 px au lieu de 109-133, la page ne pouvant défiler plus ;
à la butée, le témoin exige la rangée sous les couches collantes et au-dessus de sa feuille).
`audit-complications` : la cible se choisit dans la feuille, qui reste ouverte, et la rangée dit « ouvre … ».
`audit-a11y` : trois écrans de plus (réglages d'un minuteur, d'un compteur, d'une complication). `audit-survol` :
trois écrans de plus ; il a trouvé « OK » sans réponse au survol (`.ai-x.sst-ok`, corrigé pour les trois feuilles de
réglages : `#stepSetModal`, `#miModal`, `#tmSetModal`).

**Formes écartées.**
- Garder les champs ouverts et seulement les resserrer : la section restait au-delà d'un écran.
- Une rangée « ＋ Ajouter un minuteur » dans la section : la porte « ＋ » de l'éditeur est la seule (A912), une
  seconde porte ferait deux chemins pour le même geste.
- Une feuille par TYPE de réglage (durée, liaison…) : un objet, une feuille.

### A939 — Le nom court n'est demandé que s'il sert, avec l'aperçu de la touche (amende A403, A806)

**Le constat.** Chaque minuteur, compteur ou complication portait un champ « Nom court », toujours affiché, rempli
dans la plupart des cas d'un nom qui tenait déjà. Le nom court n'existe que pour la capsule et le quai (A403).

**Décision.**
- La feuille montre **la touche telle qu'elle paraîtra** (`tmQHtml`, `#tmsQ`) : « Dans la capsule » (minuteur,
  compteur) ou « Sur le quai » (complication, avec l'éclair), la touche, et son état en mots : « tient en entier »,
  « abrégé d'office », « coupé dans sa tuile » (un compteur ne s'abrège pas, sa tuile coupe la troisième ligne, A462)
  ou « nom court ». L'aperçu suit la frappe du nom.
- **Le champ « Nom court » ne paraît que si le nom ne tient pas, ou si un nom court est déjà écrit.** Le budget est
  celui que l'affichage applique déjà : 14 caractères pour un minuteur (`SHORT_TM`, précision entre parenthèses
  retirée : `nomBase`, `tmTient`), 20 pour une complication (`SHORT_CX`, `cxTient`) ; un compteur tient si ses mots
  se rangent en deux lignes de 63 px (`CN_LIGNE_PX`, mesuré à 390 px avec quatre tuiles : 63,4 px, « Adrénaline »
  en prend 62,9 ; `cnTient`, mesure au canevas `cnMesure`).
- **A806 tient** — rien ne paraît au fil de la frappe : allonger le nom fait paraître un bouton « Nom court… » sur la
  ligne de l'aperçu, de hauteur fixe, et c'est ce geste qui ouvre le champ, le curseur dedans. L'état du champ est
  décidé à l'ouverture de la feuille (`_tms.court`), jamais pendant la saisie. **Mesuré, puis corrigé** : sur une
  seule ligne, l'état et « Nom court… » passaient à la ligne dès que le nom s'allongeait (aperçu 44 → 76 px à 390 px,
  pris par le témoin) ; ils ont désormais TOUJOURS leur ligne (`.tms-qe`, 32 px) et la touche d'un compteur toujours
  ses deux lignes : l'aperçu mesure 76 px à 390 comme à 1 280, avant et après la frappe.
- Ce qui amende : A403 disait le nom court « surchargeable » partout ; il l'est toujours, mais seulement là où il sert.
  A806 décrivait l'aide du nom court « au focus seulement » : il n'y a plus de phrase d'aide, l'aperçu la remplace.

**Témoins.** `tests.html` : `tmTient`, `nomBase`, `cxTient`, `cnTient` (mesure factice). `audit-doctrine`, section
A806 réécrite : absent quand le nom tient ; nom allongé → « Nom court… » paraît sans faire sauter l'aperçu (hauteur
égale au pixel) ; le geste ouvre le champ, focus dedans.

**Forme écartée.** Le champ « Nom court » toujours visible, grisé quand inutile : il demandait encore une décision à
chaque objet.

### A940 — « Lancé par » : le lien d'A377 se lit depuis le minuteur

**Le constat.** La coche d'une étape lance un minuteur (A377), un bloc le minute à son entrée, le ＋ d'un compteur le
relance (A440). Tout se réglait du côté de l'étape ou du compteur ; le minuteur ne disait pas qui le lançait.

**Décision.**
- La feuille d'un minuteur porte **« Lancé par »** (`tmLanceurs`, PURE) : chaque étape (« Bloc 1 · RCP »), le bloc
  (« à chaque entrée dans le bloc »), le compteur (« son ＋ le relance »). Une étape ouvre ses Réglages, un compteur
  sa feuille, un bloc mène au bloc. Rien ne le lance : « il part à la main, depuis sa tuile ».
- **« ＋ Lier une étape… »** choisit une étape (`openPickMenu`) et écrit `item.starts` — le même champ que « Ce que fait
  la coche » des Réglages (A383) : un lien par étape, il remplace celui qu'elle avait (et `counts`), la liste le dit.
- Un minuteur qui se relance ET que quelque chose relance garde l'avertissement de boucle (`lkWarnHtml`), dont le mot
  suit : « éteignez « Se relance » dans les réglages du minuteur ».
- La sous-ligne de la rangée le résume (« lancé par « RCP immédiate » +1 »). Le compteur a le pendant, « Compté par »
  (`cnComptes`), et « Le ＋ relance » en sélecteur.

**Témoins.** `tests.html` : `tmLanceurs` (étape, bloc, compteur), `cnComptes`. `audit-k5` : la feuille du compteur.

### A941 — Les notes de doctrine quittent l'écran pour le glossaire (amende A806)

**Décision.** « Chaque bouton de plus dilue les autres » (sous la section des complications) et « posée dans un bloc
par les Réglages d'une étape » (sous les revues) étaient des définitions, répétées à chaque ouverture de l'éditeur.
Elles vont au glossaire de « Prendre en main » (`GLOSSAIRE`) : « Complication » gagne « Une à trois par aide : chaque
touche de plus dilue les autres », « Revue » gagne « Elle se pose dans un bloc par les Réglages d'une étape ». Le
glossaire gagne aussi « Nom court » (A939) et « Suivi » (A943). La phrase sous les revues se réduit à ce que
l'auteur voit : « une liste cochable pendant la session, dans sa boîte ».

**Témoins.** `check-guide` et `audit-guide` (le glossaire reste cohérent avec l'app).

### A942 — Une complication est listée en un seul lieu (amende A521)

**Le constat.** Une complication paraissait deux fois dans l'éditeur : dans la Structure (rangée « À tout moment ·
hors numérotation », `.eds-row.exc`, `.esl-row.exc`, intertitre `.eds-hors`) et dans sa section, qui seule la règle.

**Décision.** La Structure liste les BLOCS, une rangée chacun. Le bloc qu'une complication ouvre (`edCxCibles`) porte
l'éclair et « À tout moment · » dans sa sous-ligne (liste du téléphone) ou l'éclair dans son compte (colonne du
bureau). La complication n'a sa rangée que dans sa section. `.eds-hors`, `.eds-row.exc`, `.esl-row.exc` sont purgés.

**Témoins.** `tests.html` : `edCxCibles` (une cible absente n'y est pas). `audit-doctrine`, section « A_L4 · la
complication en un seul lieu… », à 390 et 1 280 px : autant de rangées que de blocs, chacune vers un bloc ; le bloc
ciblé porte l'éclair ; la section compte une rangée par complication. Vérifié capable d'échouer sur la base du lot.

### A943 — Le pied « Suivi » en une ligne ; la ligne de veille rejoint l'Identité de l'éditeur (amende A852, A857)

**Le constat, mesuré.** Le pied « Suivi » de l'écran d'entrée mesurait 212 px au téléphone, 188 au bureau, pour un
élément sans suivi : l'intitulé et ses deux boutons, la ligne de veille (« Veille : à régler · Régler », A852) et une
phrase qui définissait le suivi. L'auteur demandait si le suivi n'était pas « caché si loin » ; R16 a répondu : la
pastille sous le titre reste (A615, option B), le pied se resserre.

**Décision.**
- **Le pied tient en une ligne** : « Suivi · ＋ Note · ＋ Tâche » (76 px aux deux largeurs). Les tâches, les liées et
  les notes s'y ajoutent dessous quand il y en a, comme avant (A613-A631 inchangés).
- **La phrase d'aide part** : sa définition est au glossaire (« Suivi », A941).
- **La ligne de veille quitte le pied** : elle redisait un réglage de l'élément. Elle reste dans l'Identité de
  l'éditeur (A881, `veilleEdHtml`), qui reprend « n à lire » (`[data-vlvoir]`, élément validé et veille non en
  pause) ; `veilleLineHtml` et `.vl-line` sont purgés. La cause d'un « À régler » (A888) se lit là.
- **La pastille « ◯ n tâches » sous le titre reste** (A615) : c'est la porte vers le suivi depuis le haut de l'écran.

**Témoins.** `audit-doctrine`, section « A_L4 · … » : à 390 et 1 280 px, les deux boutons sur la ligne de
l'intitulé, aucune phrase, aucune veille, hauteur ≤ 90 px. Sections A888 et A857 : la ligne de veille lue dans
`veilleEdHtml`. Sections A613-A616 inchangées et vertes.

**Formes écartées.**
- Porter le suivi dans le menu ⋯ : la pastille d'A615 est déjà la porte du haut, et l'auteur l'a gardée (R16).
- Retirer le pied tout entier : on y écrit une note sans ouvrir une feuille, sous l'aide qu'on vient de lire.

### A944 — Au bureau aussi, la barre d'avant la session ne porte que le nom de l'aide (étend A520)

**Le constat.** Au bureau, avant la session, la barre disait « SMUR · ACR · AVANT LA SESSION / Arrêt cardiaque (ACR) —
algorithme · adulte », et la ligne d'identité (`.read-meta`) redisait « SMUR · adulte · ACR » 40 px plus bas. A520
retirait déjà la catégorie de la barre au téléphone.

**Décision.**
- Avant la session (`#brandSur.pre`), **à toutes les largeurs**, la barre ne porte plus ni catégorie ni code
  (`.bs-cat`), ni discriminant (`#brandDisc`, et sa copie `.bt-d` d'A571, que la barre de lecture `.crisis` montrait
  aussi avant la session). Elle garde le mot du mode (« Avant la session ») et le nom de l'aide. La ligne d'identité,
  sous le titre, est seule à dire catégorie, discriminant et code ; elle tient sur une ligne au bureau (24 px).
- En session, rien ne change : catégorie, code et discriminant reviennent dans la barre (K6, A571).

**Fait autrement que la planche.** La planche disait « le nom court de l'aide » : une aide n'a pas de champ « nom
court » (A403 ne vaut que pour minuteurs, compteurs et complications). La barre porte son titre, qui s'ellipse comme
avant. Ajouter un nom court d'aide serait un champ de modèle (règle 12), hors de ce lot.

**Témoins.** `audit-doctrine`, section « A_L4 · … » : à 390 et 1 280 px, le texte RENDU de la barre (`innerText`) ne
contient ni la catégorie, ni le code hors du titre, ni le discriminant ; la ligne d'identité les contient. Vérifié
capable d'échouer sur la base du lot à 1 280 px (à 390, A520 le tenait déjà pour la catégorie).

### Non vérifié

Un iPhone physique (feuille du bas, clavier logiciel réellement ouvert sur `#tmsNom`) ; la mesure `cnMesure` sous
une police système autre que celle du banc.


## Partie 5 — la veille et ses réglages : une fenêtre, une pause, un ordre des issues, des filtres qui ne disent que l'état (A945-A949)

> Fichier normatif. Les jetons `A_L5_n` sont des adresses provisoires : l'intégrateur les renumérote (A915…) par
> remplacement, dans ce fichier, dans `index.html` et dans les harnais.

**Origine.** La revue d'usage de la v6.3 (planches 11 « Réglages de l'IA », 12 « Veille » et 15 « À supprimer »),
validées par l'auteur : « Planche 11 : OK » ; « Planche 12 : OK » ; « Planche 15 : OK ». Toutes les largeurs
ci-dessous ont été mesurées dans l'app (sonde Playwright, Chromium, 390 et 360 px, à 100 % et à 130 %), et la mesure
l'emporte sur la planche quand elles divergent.

### A945 — Une seule fenêtre « Veille et IA », une seule pause pour la veille (amende A852, A859, A865)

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

### A946 — Un seul ordre des issues : Lu · À confronter · Écarter (amende A869)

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

### A947 — Une fonction absente du serveur ne s'affiche pas aux utilisateurs : elle se dit dans Administration (amende A897)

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

### A948 — Les filtres ne disent que l'état ; la source s'écrit sur la parution ; la HAS et la SFMU dans la liste (amende A889, A890)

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

### A949 — La carte « Veille » quitte « À faire » (amende A852)

**Le constat.** La porte « Veille » apparaissait deux fois de suite : dans Moi › À suivre, puis en tête de la page
« À faire », juste en dessous.

**Décision.** « À faire » ne porte plus de porte « Veille » (`suiviViewHtml` sans `veilleDoorHtml`). Moi › À suivre
garde la sienne, avec son compte.

**Témoins.** `audit-doctrine`, section A856-A862 : « À faire » n'a plus de porte « Veille », ni dans son HTML ni dans
le DOM, et Moi › À suivre l'a toujours (`.me-doors [data-vldoor]`).

**Formes écartées.** La garder dans « À faire » et la retirer de Moi. Moi › À suivre est le point d'entrée commun de
la veille, d'« Apprendre » et d'« À faire ».


## Partie 6 — « Apprendre » et le cas clinique : ce qu'on obtient se dit, une feuille pour lancer, juger d'un coup d'œil (A950-A958)

> Fichier normatif. Les jetons `A_L6_n` sont provisoires : ils reçoivent leur numéro A définitif à l'intégration du
> lot v6.4 (un seul renommage, partout à la fois — code, harnais, `tests.html`, ce fichier). Ne jamais renuméroter
> ensuite.

**Origine.** Les planches 13 (« Apprendre »), 14 (« Un cas clinique ») et R19 (le garde-fou des touchers) de la revue
v6.4, validées par l'auteur : « Planche 13 : OK », « Planche 14 : OK tant qu'on ne régresse pas », « N° 19 : OK
tout ». Le renommage de la carte de l'écran d'une aide (planche 13, dernière ligne) est le lot L1, pas celui-ci ;
la veille et « Veille et IA » sont le lot L5.

### A950 — Le garde-fou des touchers : chaque départ d'un cas, compté, ne monte jamais (planche R19)

**Le constat.** « OK tant qu'on ne régresse pas » ne se vérifie pas à l'œil : une feuille qui « simplifie » peut
ajouter un toucher à un départ qu'on n'a pas regardé.

**Décision.** Une section d'`audit-doctrine`, ÉCRITE ET COMMITÉE AVANT TOUT CHANGEMENT DE CODE (commit e8117ec, sur la
v6.3.1), compte en vrais touchers chaque façon de lancer un cas, de la page « Apprendre » jusqu'à la demande prête à
partir (la fenêtre de l'IA ouverte sur CE lieu, CET élément, CE chapitre) : le cas de la semaine, un autre cas à un
autre lieu, un autre cas au même lieu, au hasard, sur un chapitre. Le conducteur ne connaît pas le dessin : à chaque
pas il lit l'écran et touche ce qui rapproche du but — il a donc compté l'avant et compte l'après avec les mêmes
règles. Un cas écrit pour rien compte (« Lire la réponse »), puisque c'était le prix du chapitre.

- Mesuré sur la v6.3.1 : semaine 1 · autre lieu 3 · même lieu 3 · au hasard 3 · un chapitre 6. C'est le `PLAFOND` :
  aucun départ ne peut le dépasser.
- Après le lot : 1 · 3 · **2** · **2** · **3**. Un second témoin (A952) tient ces gains : un toucher de plus, même
  sous le plafond, est rouge — la feuille aurait perdu ce qui la justifie.

**Formes écartées.** Compter à la main sur la maquette (« 2 touchers au lieu de 3 ») : c'est la mesure qu'on voulait
rendre exécutoire. Un conducteur qui connaît le nouveau dessin : il n'aurait pas pu compter l'ancien.

### A951 — Le mode dit ce qu'il produit, vient sous « Cette semaine », et le focus va à la révision (amende A866)

**Le constat.** « Revue par l'IA · Sans IA » décrivait le MOYEN. Depuis A878 le mode change d'abord les QUESTIONS
(tirées du texte et corrigées à la lettre, ou ouvertes et relues par l'IA). Le segmenté était la première chose de la
page : à l'ouverture au clavier, le focus tombait sur un segment, pas sur ce qu'on vient faire.

**Décision.**
- Le segmenté, sous l'intertitre « Les questions », porte deux lignes par segment : **« Tirées du texte » ·
  « corrigées à la lettre »** et **« Ouvertes » · « relues par votre IA »** (`apSegHtml` accepte un sous-libellé :
  `.seg-l`, `.seg-sub` ; classe `.ap-mseg`, 52 px).
- Il vient **sous « Cette semaine »** et **au-dessus** des cas de la semaine et de la carte : ce qu'il fait paraître
  (les cas, en « Ouvertes ») vient dessous, il ne bouge donc pas sous le doigt quand on le bascule (mesuré à ±1 px).
  La maquette le pose sous la carte de navigation ; plus bas, il se déplaçait à chaque bascule (les cas paraissent
  au-dessus de lui) — écart gardé et dit.
- **Le focus d'ouverture va à la première révision** (`data-dlgfocus` sur « Révision · … » ; sur « Réviser une aide
  ou un protocole » quand il n'y a pas de sujet). Au doigt, A492 reste : la fenêtre qu'on parcourt prend le focus sur
  son titre.
- Les deux mentions du mode dans le registre (`docs/deploiement-et-conformite.md`, § « Les questions » et la ligne de
  la tâche `quiz`) suivent ; la ligne « Où » de la tâche `quiz` dans « Veille et IA » dit « questions « Ouvertes » »
  (zone du lot L5, une chaîne : signalé dans le rapport).

**Formes écartées.** Garder « Revue par l'IA » en ajoutant une phrase dessous (deux phrases pour un réglage). Mettre
le segmenté en tête de page (le focus et l'œil y tombent avant la révision).

### A952 — Une feuille pour lancer un cas : « Où », retenu, puis « Sur » (amende A891, A855)

**Le constat.** Lancer un autre cas demandait deux menus, l'élément puis le lieu, et le lieu se redemandait à
chaque fois. Le chapitre ne se choisissait qu'APRÈS un premier cas écrit sur tout le protocole (6 touchers).

**Décision.**
- **Une seule feuille** (`apprCasFeuille`, ouverte par `[data-apcasm]` : la carte, et « Un autre cas » de la fin) :
  titre « Un autre cas clinique » (« Un cas clinique » sans cas de la semaine) ; **« Où »** en segmenté à trois lieux
  (`[data-apcasl]`, `.ap-lseg`), **retenu sur l'appareil** (`appr.lieu`, borné par `sanitizeAppr` aux trois lieux,
  Urgences par défaut) et peint sur place — toucher un lieu ne lance rien ; puis **« Sur »** : le proposé en tête
  (« Proposé », et « Écrire le cas » en bleu d'action), « Au hasard » (s'il y a plus d'un élément proposable), la
  liste. Toucher un élément envoie, au lieu affiché.
- **Un protocole à chapitres porte un second bouton sous sa rangée** (`.mm-after`, `[data-apcasch]`) : « Tout le
  protocole ▾ · ou un chapitre » (« Un chapitre à la fois ▾ · ou tout le protocole » quand c'est le choix retenu,
  A906). Il ouvre « Sur quel chapitre ? » — retour vers la feuille, contexte « titre · lieu » —, et le choix ENVOIE :
  le chapitre se choisit AVANT l'envoi (6 touchers → 3).
- `openPickMenu` gagne deux options de rangée : `tail` (un mot en bout de rangée) et `after` (un bouton posé après la
  rangée, qui la suit dans le filtre, le défilement clavier et le masquage des intertitres).
- Ce qui ne change pas : le cas de la semaine en un toucher (A895) ; « Ne plus me le proposer » et « plus proposé »
  (A891) ; le filtre au-delà de huit rangées ; la fenêtre de l'IA qui dit ce qui part et à qui AVANT l'envoi (A874) ;
  aucune dose écrite par l'IA (A855).

**Formes écartées.** Redemander le lieu à chaque cas. Demander le chapitre à chaque cas (déjà écartée en A904). Un
troisième écran pour le chapitre avant la liste (un toucher de plus pour tous les protocoles, même sans chapitre).

### A953 — L'étape à deux colonnes se demande au dessin de l'aide (planche 13)

**Le constat.** « « Tamponnade » : quelle réponse attendez-vous ? » était une phrase de formulaire, pas la ligne de
l'aide qu'on révise.

**Décision.** La question d'une étape qui a une réponse attendue (`apprExos`, `id` `r…`) porte `face` (le terme) :
elle se dessine **« Tamponnade → ____ »** — le terme, la flèche, le champ À SA DROITE (`.ap-face`, `.ap-ta-face`,
16 px), puis « Ce que l'aide écrit en face, de mémoire. » ; son libellé accessible dit « Ce que l'aide écrit en face
de « … » ». Le texte de la question (`q`, lu par l'historique et la fin) devient « « X » : qu'écrit l'aide en face ? ».

### A954 — La relecture tient en une ligne qui ouvre son détail (amende A868, A905)

**Le constat.** La relecture (Présent, En partie, Diffère, Manque, Hors) passait AVANT le texte, en entier, puis un
compte « 2 manquent · 1 diffère : marqués dans votre texte » : deux fois la même chose avant d'arriver au texte.

**Décision.** **« Relu par une IA · 2 manquent · 1 diffère · 1 en partie »** sur une ligne (`.ap-rl`), et
**« Détail »** (`[data-aprdet]`, `aria-expanded`) qui ouvre la carte entière sur place (`#apRd`) ; ouverte, elle le
reste d'un redessin à l'autre (`_ap.st.det`). Elle **s'ouvre d'elle-même** dès qu'une remarque n'a pas pu être posée
dans le texte (`apprMarquer` : `perdu`) — sans quoi elle ne serait plus nulle part à l'écran. Rien à exploiter : la
ligne le dit, sans « Détail ». « Hors de votre texte, non jugé » et les remarques écartées (`iaEcartes`) restent.
La classe `.ia-tot` part avec l'ancien compte (règle 14).

**Formes écartées.** Montrer la seule relecture, le texte derrière un bouton (écartée en A905). Replier le détail
même quand une remarque n'est posée nulle part (elle disparaîtrait).

### A955 — Les rubriques sans remarque se rangent en une ligne (amende A905)

**Le constat.** Un ACR relu : dix rubriques « n lignes » repliées entre les rubriques marquées, environ 3,5 écrans
avant « Alors, vous l'aviez ? ».

**Décision.** Dès qu'une ligne au moins est marquée, les rubriques (titres repliables de premier rang parmi les
muettes) où la relecture n'a rien relevé se cachent (`.ap-mut`) et UNE ligne les remplace au pied du texte :
**« + 10 rubriques sans remarque »** (`[data-aprub]`, 32 px), qui les déplie sur place, dans leur ordre, ouvertes, et
met le focus sur la première. Les rubriques marquées restent ouvertes (forme B d'A905), leurs voisines derrière
« + n autres lignes ». Rien de marqué : le repli d'A905 par rubrique, inchangé.

**Formes écartées.** Le texte entier avec ses marques (forme A, écartée en A905). Ranger aussi les rubriques muettes
quand rien n'est marqué (tout le texte derrière un bouton). Du vert sur les lignes présentes (écarté en A905).

### A956 — Sous un cas écrit, « Un autre cas sur un chapitre… » dit qu'il en écrit un nouveau (amende A904, A906)

**Décision.** Le lien sous un cas écrit ne se nomme plus « Choisir / Changer de chapitre » (on aurait cru changer
le cas en place) mais **« Un autre cas sur un chapitre… »**, et son menu le redit : « Un nouveau cas sera écrit ·
titre ». Le chapitre se choisit d'abord dans la feuille, avant l'envoi (A952). Par défaut, tout le protocole, et
le choix retenu par élément (A906) : inchangés.

### A957 — Juger d'un coup d'œil : la réponse entière, le jugement collé au bas (planche 14 ②)

**Décision.**
- Une fois le texte montré, **la réponse s'affiche en entier** comme un texte (`#apRep`, `.ap-rep`, « Votre
  réponse ») — plus un champ figé qui la coupait à trois lignes ; « Vous n'avez rien écrit. » si vide. La règle
  `.ap-ta[readonly]` part avec le champ figé (règle 14).
- **« Alors, vous l'aviez ? » colle au bas** de la séance dès la correction (`.ap-juge` en `position:sticky`, sur sa
  carte, ombre flottante, zone sûre comprise) : on lit la réponse, la relecture et le texte au-dessus, le jugement
  reste sous le pouce. Hors du mode crise (règle 11 non concernée).

### A958 — La fin d'un cas dit le cas ; plus de « 1 sur 1 » (amende A855, A853)

**Le constat.** Un cas finissait sur « Révision terminée · 0 sur 1 », « △ Le cas clinique » à revoir et « Ces
points reviendront en premier » : rien de cela n'est vrai d'un cas, qui n'entre pas dans l'historique et ne revient
pas. Au-dessus d'un cas seul, « 1 sur 1 » ne comptait rien.

**Décision.** **« Cas terminé · vous l'aviez / vous l'aviez en partie / vous ne l'aviez pas »**, la remarque dans le
suivi et « Ne plus me le proposer » (A891), puis **« Un autre cas »** (la feuille, si un cas est possible) ·
**« Ouvrir l'aide »** (ou « le protocole ») · **« Terminé »** (principal). L'en-tête d'une séance d'une seule question
ne compte plus (« Arrêter · titre »). La fin d'une révision garde son score et « À revoir ».

### Témoins

`audit-doctrine` : A950 (touchers, plafond v6.3.1, et les gains de la feuille) ; « A951 A953 » (libellés,
place et immobilité du segmenté, focus clavier et doigt, l'étape « → », la réponse entière) ; A855 réécrite (la
feuille, le lieu au-dessus de la liste et retenu, la fin d'un cas, « 1 sur 1 ») ; A904-A905 réécrite (« Un autre cas
sur un chapitre… » et son contexte, la ligne de relecture et « Détail », l'ouverture d'office, la ligne « + 3
rubriques sans remarque » et son dépliage, la réponse entière, le jugement collé au bas) ; A865-A867, A875-A876, A853
relues (le mot du segmenté, la réponse qui n'est plus un champ). Les mesures « aucun bouton sur deux lignes » lisent
un segment à titre et conséquence ligne à ligne. `audit-survol` : écran « Apprendre › Un cas clinique » (quatre
formats, feuille du bas comprise). `tests.html` : la question « → » (`face`), le lieu borné par `sanitizeAppr`.
