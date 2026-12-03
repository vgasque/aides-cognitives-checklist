# Lot v6.4 · L2 — « Tout voir » à une rangée d'échelle, et les mots (A_L2_1-A_L2_9)

> Fichier normatif. Les numéros A sont des adresses : ne jamais renuméroter. (Les jetons `A_L2_n` sont provisoires :
> l'intégrateur les remplace par leurs numéros définitifs.)

**Origine.** La revue UX/UI de la v6.3, planches 4 (« Tout voir » en session) et 5 (lexique), reprises en planches 17
(la rangée mesurée), 18 (les mots) et 20 (deux signes distincts). Validations de l'auteur, le 03/12/2026 :
- planche 4 : « OK pour une seule rangée de zoom mais je ne suis pas sûr que ça passe sur toutes les largeurs ?
  Niveau 2 mets de côté » ; planche 17 : « OK. Juste bouton plein écran et ajusté ne peuvent-ils pas être confondus ? » ;
- planche 20 : « OK pour Largeur ; non pour C » ; « l'icône largeur peu visible, flèches très collées » → « Je te
  laisse choisir la meilleure icône pour largeur » ;
- planches 5 et 18 : « N° 18 : OK tout ».

## A_L2_1 — « Tout voir » : une seule rangée d'échelle, trois paliers de mots (amende A575, A582)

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

**Témoin.** `audit-doctrine` « Tout voir · une rangée d'échelle, « Largeur » à plat, le bord se fond (A_L2_1-3) »
(69 contrôles) : une rangée aux quatorze tailles (le filet à 320 × 130 %), plus de « 1:1 » ni d'annonce, les mots
suivent `zw430`/`zw360`, chaque bouton garde nom et bulle.

## A_L2_2 — « Largeur », à plat : un geste, un mot, un signe, partout (amende la doctrine du « ⤢ Ajusté », A133 · A150)

**Le constat** (planche 20). « Plein écran » (icône `expand`) et « ⤢ Ajusté » (le caractère) étaient le **même dessin** :
deux flèches en diagonale. Avec leurs mots côte à côte on s'en sortait ; au palier étroit d'A_L2_1, plus rien ne les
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

**Témoin.** Même section qu'A_L2_1 : le tracé `M2 12h20` dans « Largeur » de la Page, et dans « Largeur » de la
visionneuse (mot, nom et bulle gardés).

## A_L2_3 — Le bord de la feuille se fond ; l'annonce « la feuille dépasse à droite » part (remplace A581, A582)

**Le constat.** L'annonce « la feuille dépasse à droite — défiler, ou « ⤢ Ajusté » » (`.sv-ovf`) pendait sous la barre
en languette (A581 dans la fenêtre, A582 en session). Elle redisait en mots ce que le bord coupé montre, couvrait le
haut de la feuille, et nommait un bouton qui change de nom (A_L2_2).

**Décision.** Un **fondu sur le bord du défileur** (`.sv-scroll`) là où il reste de la feuille à voir : à droite tant
qu'on n'est pas au bout, à gauche dès qu'on a défilé, les deux au milieu, aucun quand la feuille tient (après
« Largeur »). C'est un **masque** (`mask-image`, jeton `--edge-mask`, 32 px), pas un calque posé dessus : rien n'est
inerte au pointeur (A68), la feuille reste touchable jusqu'au bord. Les classes `fd-r`/`fd-l` sont posées sur la
MESURE par `svFondu` (marge de 4 px contre le clignotement de sous-pixel), après chaque écriture d'échelle
(`svApplyZoom`) et à chaque défilement horizontal, groupé par image. `.sv-ovf`, ses trois règles et son déplacement dans
`.pm-tools` sont purgés (règle 14, vérifié au grep : zéro émission).

**Témoin.** Même section : fondu à droite seulement à 100 %, à gauche seulement au bout, des deux côtés au milieu,
aucun après « Largeur ».

## A_L2_4 — L'écran allumé : la question au rail, l'état en clair dans le volet (« Veille coupée / active » part)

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

## A_L2_5 — « Heure notée » : l'objet du journal ; « repère » reste aux doses

**Le constat.** « Repère posé · 00:03 » titrait la feuille « Horodater », sur le même écran que « Repères
posologiques » (les doses). Trois choses (doses, seuils, heures notées), deux mots.

**Décision.** L'objet que « Horodater » crée s'appelle **« heure notée »** : la feuille (« ⏱ Heure notée · 00:03 », son
champ « Nommer cette heure », la pastille d'un compteur « … et nommer cette heure »), le compte rendu (couloir
« Heures notées » de la frise, « Aucune heure notée. »), le moniteur (« Heure notée » quand elle n'a pas de nom,
« + 2 heures notées avant »), la ligne « où en est » d'une session vive (« dernière heure notée 14h47 »), les annonces
au lecteur d'écran (« Heure nommée : … », « Compteur incrémenté : … — heure notée »), le GLOSSAIRE (« Horodater ») et le
prompt IA (« les heures notées du JOURNAL DES ACTIONS »). « Repère » reste aux doses. Le partage (« renvoyer vos
repères », miroir optique) n'est pas touché : hors lot.

## A_L2_6 — « Quand l'utiliser », partout

L'auteur remplissait « Condition d'entrée » ; l'équipe lisait « Quand l'utiliser », et le sommaire collant d'A912 reprend
les mots de l'éditeur. L'intitulé de l'éditeur (`.ed-entry`) et sa pastille du sommaire (`ED_SECS`) deviennent
**« Quand l'utiliser »** ; le sous-titre de l'éditeur reste « quand déclencher cette procédure ». La Page (« Reconnaître —
critères d'entrée ») n'est pas renommée : ses cellules portent un verbe chacune (« Reconnaître », « Éliminer »,
« Ne pas oublier »), c'est un autre dessin ; la question est laissée à l'auteur.

## A_L2_7 — « Diagnostics différentiels », partout

Trois noms pour une section : « Diagnostics différentiels » (lecture), « 2 diagnostics à éliminer » (le lien de la même
page) et « Diagnostics à éliminer » (éditeur). L'auteur garde « différentiels ». L'éditeur et le lien changent :
**« Le tableau ne colle pas ? → 2 diagnostics différentiels ▸ »** ; le lien mène à une section qui porte son nom.
*Écartées (planche 18)* : B, « Diagnostics à éliminer » partout (deux lignes là où une suffit, et le sommaire ne prend
que le titre) ; C, « Différentiels à éliminer » (se lit mal hors contexte).

## A_L2_8 — « lisez l'étape à voix haute » ; « À vérifier » gardé

La feuille « Vérifier » disait « lisez le challenge, constatez l'état réel » : un anglicisme de pilote que personne ne
dit au déchocage. Elle dit **« lisez l'étape à voix haute, constatez l'état réel »**. La section « À vérifier » est
gardée telle quelle (option A de la planche 18 : elle couvre surveillances ET pièges, ce que « À surveiller » ne dit
pas ; « Points de vigilance » est écarté, « VIGILANCE » étant le mot d'état d'une étape, A345). Le bouton « Vérifier »
du bloc reste (gardé en v6.3). Le vocabulaire « challenge » de l'éditeur (« challenge très long ») et du prompt IA n'est
pas visé.

## A_L2_9 — Les mots retirés ne reviennent pas : `check-lexique` les refuse

`check-lexique` (A461) refuse désormais aussi, dans le texte affiché (commentaires, styles et prompt IA exclus) :
« Veille coupée/active », « Repère posé », « Condition d'entrée », « diagnostic(s) à éliminer », « lisez le challenge » et
« ⤢ Ajusté ». **Vérifié capable d'échouer** : deux mots réintroduits (une pastille, la feuille « Vérifier ») → rouge,
avec la ligne et le mot qui remplace ; fichier restauré → vert.

**Témoin des mots présents.** `audit-doctrine` « Les mots de la v6.4 … (A_L2_4-8) » (7 contrôles), par les vrais
gestes : le lien du tableau atypique, la rangée du rail (les deux états), le volet du téléphone (état et bulle), la
feuille « Vérifier », la feuille « Horodater », l'éditeur (pastille, intitulé, « Diagnostics différentiels », aucun
ancien intitulé). `audit-k5`, `tests.html` (`liveWhereText`, `sessFrise`, `monBandData`) et deux sections
d'`audit-doctrine` (veille, moniteur) suivent les nouveaux mots.

**Non vérifié.** Un iPhone réel (le masque du fondu sous Safari iOS, la lisibilité de `fitw` à la densité d'un écran
Retina, le volet en vrai) ; le verrou d'écran réel (les harnais le simulent).
