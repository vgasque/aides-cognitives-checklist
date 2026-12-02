# Lot v6.3 — la revue d'usage : une bienvenue sans bandeau, des menus courts, un seul accueil, l'éditeur dans l'ordre de la lecture (A908-A912)

> Fichier normatif. Les numéros A sont des adresses : ne jamais renuméroter.

**Origine.** Une revue d'usage de la v6.2.0 (02/12/2026), repartie de l'idée de base — « la bonne information, au
bon endroit, au bon moment, pendant une urgence vitale » —, relue trois fois par l'auteur. Douze constats ; cinq
retenus et construits ici. Les autres sont retirés ou mis de côté, et ils sont listés en fin de fichier : ce sont
autant de formes écartées.

## A908 — Une bienvenue à trois portes, et plus aucun bandeau sur l'accueil

**Le constat.** Au premier lancement, la responsabilité du contenu se disait quatre fois dans la première minute :
la bienvenue, la notice d'auteur de l'accueil (« Vous êtes l'auteur et le responsable du contenu… »), l'invitation
« Besoin d'exemples ? » (« à relire et adapter avant tout usage clinique »), puis le bandeau système « 2 aides
d'exemple ajoutées… vous êtes responsable du contenu clinique ».

**Décision.**
- **La bienvenue garde seule la phrase de responsabilité**, inchangée (§ 2). Ses portes : « Découvrir avec 2
  exemples » (principale), **« Me connecter »** en second bouton, sous-titré « facultatif · retrouver mes aides et mon
  équipe », puis en liens **« Partir de zéro »** (ferme, comme ×) · « Rejoindre une session ». « Créer une aide… »
  quitte la bienvenue : l'accueil vide porte « ＋ Créer », et le dialogue y explique les deux natures.
- « facultatif » est la condition de la décision : un bouton plein « Me connecter » sans ce mot laisserait croire
  qu'un compte est exigé, juste sous « Sans compte, rien ne quitte cet appareil ». Le gain va à qui arrive avec un
  compte (nouvel appareil, équipe qui l'invite), qui n'avait qu'un petit lien.
- **L'accueil n'a plus de bandeau.** La notice d'auteur et l'invitation aux exemples sont retirées, avec leurs
  écouteurs (`#noticeX`, `#seedAdd`, `#seedX`), leurs lecteurs (`noticeHidden`, `seedsHidden`, `sysBannerOn`) et le
  crochet `notices` de la configuration de l'accueil (règle 14). Après l'ajout des exemples, plus de message : chaque
  exemple arrive « △ À relire » sur sa rangée (A460). Les clés `ac-notice-hidden` et `ac-seeds-hidden` restent dans
  les listes d'effacement : des appareils les portent encore.
- Les exemples restent atteignables sans bandeau : Moi › « Revoir l'accueil » rouvre la bienvenue et sa porte
  (A460 § 10). « Me connecter » s'y efface une fois connecté, comme avant.

**Témoins.** `audit-doctrine` (section T13) : trois portes, « Me connecter » facultatif, les deux liens ; après
l'ajout, ni bandeau, ni snackbar, ni notice, et « À relire » sur les aides. Section « un geste de chrome ne change pas
de vue » : la bibliothèque vide n'a ni notice ni croix de bandeau, et l'invite « ＋ Créer » est là. `harness.mjs` :
l'amorçage, hors premier lancement, rouvre la bienvenue (`openWelcome`) au lieu du bandeau disparu.

**Formes écartées.** Garder la notice d'auteur seule, sans l'invitation aux exemples (elle redit la bienvenue). Un
bandeau « exemples ajoutés » fermable (c'était l'état d'avant, et une troisième formulation de la même chose).

## A909 — Le menu ⋯ : plus de « Complication » avant la session, la gestion repliée sous « L'aide › » (amende A337)

**Décision.**
- **« Complication » quitte le menu d'avant la session** (et celui de l'essai, A390 : l'essai est fidèle). Elle y
  entrait dans la complication sans session démarrée. Dès le démarrage, un toucher, la touche ⚡ du quai la porte à
  position constante : c'est sa seule porte. `cxOpenFromMenu`, qui n'avait plus d'appelant, est purgée.
- **La gestion de l'aide se replie AUSSI avant la session** sous la rangée « L'aide › » (sous-titre « modifier,
  versions, collection, lien, export ») : sept rangées à plat faisaient un menu de quatorze lignes. Le même geste
  vaut des deux côtés. Amende A337, qui la laissait à plat avant la session (« c'est là qu'on l'édite ») : elle reste
  à un toucher de plus, jamais absente.
- **« Répéter en exercice »** disparaît en session réelle, où elle n'était qu'une ligne grisée (« session en
  cours »). Elle RESTE avant la session (et pendant un exercice) : elle porte la date du dernier exercice
  (« dernier : … », décision v4.29.0), que le bouton « Exercice » du quai ne dit pas.
- Restent, à la demande de l'auteur : les boutons Moniteur · Se repérer · Schéma, et « Thème » des deux côtés (on
  change de thème en session quand la lumière change).
- Le « trait » entre les boutons de vue et le thème, relevé sur la maquette de la revue, n'existait que dans la
  maquette : l'app n'en a pas.

**Témoins.** `audit-retour` : avant la session, ni ⚡ ni « Modifier » à plat ; Se repérer < Répéter en exercice <
« L'aide › ». `audit-pdfsearch`, `audit-doctrine` (collections) et `audit-partage` passent par « L'aide › ».

## A910 — « Tout voir » : Page · Schéma au sélecteur segmenté ; rien ne s'ajoute sous la vue d'ensemble

**Décision.**
- Les onglets Page · Schéma de « Tout voir » prennent le **sélecteur segmenté de l'app** (`.seg`, piste `--amb-2`,
  pastille `--work`) au lieu de l'onglet souligné, seule manette dessinée ainsi. Largeur bornée (300 px) : deux
  mots, pas une barre. `.all-tabs` et `.at-b` restent les poignées des témoins ; `--hover-dk-hi`, dont le survol de
  l'onglet était le seul lecteur, est purgé.
- **Sous la Page et sous le Schéma, plus de contexte local ni de liste des repères posologiques** : ils rallongeaient
  la vue d'ensemble d'une seconde lecture. Ils restent en « Un bloc », sur l'écran d'entrée et dans le rail. La
  feuille de la Page garde sa bande « Repères posologiques » en pied : c'est elle qui rend la sortie papier
  utilisable sans l'app (A344). La retirer aussi est une question posée à l'auteur, pas une décision.

**Forme écartée.** Un troisième onglet « Parcours » dans « Tout voir » (proposé pendant la revue) : il avait déjà
vécu et été retiré (A389 : il redisait « Se repérer »), et l'auteur garde les trois boutons du menu.

## A911 — Un seul accueil : le lanceur dès le premier élément, les exemples épinglés (amende A606 § 2)

**Le constat de l'auteur.** « Je trouve ça perturbant qu'il y ait deux pages d'accueil différentes en fonction du
nombre d'éléments, et j'aime bien le lanceur. »

**Décision.**
- `LANCEUR_SEUIL` vaut **0** : l'accueil est le lanceur dès qu'il y a un élément. La bibliothèque vide garde son état
  vide (« ＋ Créer »). La liste complète, avec sa feuille « Affichage », vit dans « Tout » du catalogue, à toutes les
  tailles : la feuille de l'accueil-répertoire (dix-huit réglages pour deux aides) disparaît du premier contact.
- L'objection d'A606 § 2 (« un premier lancement ne montrerait qu'une porte ») est levée à la source :
  **« Découvrir avec 2 exemples » épingle les deux aides à l'Accès direct** (« À relire » n'est pas un brouillon,
  K5) ; une épingle déjà posée n'est pas touchée.
- **Un Accès direct vide se dit** sur le lanceur, en note grise (registre MÉMO, A804) avec l'étoile des rangées :
  « Épinglez une aide ou un protocole pour l'ouvrir d'ici, en un toucher ». Rien à fermer.
- Le prix, assumé : une aide ni épinglée ni ouverte récemment se trouve par « Toutes les aides et protocoles » ou la
  recherche, un toucher de plus qu'avant sous 21 éléments.

**Témoins.** Les sections qui mesurent le RÉPERTOIRE relevaient déjà le seuil (`LANCEUR_SEUIL=1e9`, A606) ; les
amorçages ouvrent les exemples par leurs tuiles d'Accès direct (`.card-open`).

## A912 — L'éditeur d'aide dans l'ordre de la lecture, et un sommaire collant

**Le constat, mesuré.** La règle de la v4.4.1 (« on rédige dans l'ordre où l'équipe lira ») tenait pour l'écran de
l'époque ; l'écran « Avant la session » a changé depuis (v5.25), pas l'éditeur. Sur l'ACR d'exemple au téléphone
(5 956 px, neuf écrans de 664), « À vérifier », 4ᵉ à l'écran, était au 8ᵉ écran de l'éditeur ; relire toute l'aide
dans l'ordre de l'écran coûtait l'équivalent de 21 écrans de défilement, contre 13 dans l'ordre rétabli.

**Décision.**
- **Les mêmes composants, déplacés** dans l'ordre de la lecture : condition d'entrée (critères et diagnostics, qui
  restent ensemble, B4), « Ne pas oublier », structure et prise en charge, complications, revues, « À vérifier »,
  repères, images · documents · références · voir aussi, contexte local ; puis les **outils de session** (minuteurs
  et compteurs), qui n'ont pas de place dans la lecture ; puis note, suivi, la porte « Ajouter », relecture,
  suppression. Rien n'est redessiné.
- **Le sommaire collant** (`edSecsHtml`, `.ed-secs`) : une rangée de pastilles sous l'en-tête, une par section
  présente (une section vide est masquée dans l'éditeur), aux mots des intitulés de l'éditeur. Toucher une pastille
  amène sa section juste sous la rangée (`edSecsOff` : le bas de l'en-tête plus la hauteur de la rangée UNE FOIS
  COLLÉE ; mesuré, la position du moment posait la section 300 px trop bas). La pastille de la section à l'écran
  s'allume AU FIL DU DÉFILEMENT (`edSecsSpy`), la dernière au bas de la page ; la rangée défile de côté par
  `scrollLeft` seulement, jamais `scrollIntoView` (qui ferait bouger la page).
- **Le clavier** : aucune pastille ne prend le focus d'un champ ; clavier ouvert, la rangée redevient du flux
  (`html.kbd .ed-secs{position:static}`, règle C11) — elle ne poursuit pas le viewport visuel et rien ne saute, son
  emplacement dans le flux n'ayant jamais changé. Clavier fermé, chaque CHAMP de l'éditeur porte la hauteur de la
  rangée en marge de défilement (`scroll-margin-top:48px`) : un champ qui prend le focus au Tab ne se loge pas dessous
  (mesuré : champ à 372 px, rangée à 309 px). Pastilles de 32 px (règle 9, hors crise).
  **Forme écartée, mesurée : `scroll-padding-top` agrandi sur `html`.** C'était la première version ; sous Chromium,
  la page défilait de 141 px APRÈS chaque `focus({preventScroll:true})` de la porte « ＋ » (tactile ou non), et le
  titre de la section sortait de l'écran (la CI l'a pris à 667 px : ligne à 229 px). Retirée, le défilement est
  calculé à la main : `edVoirHaut` (objet à titre posé sous la pile, rangée comprise quand elle est affichée,
  `edSousPile`) et `edListVoir` (ligne d'une liste).

- **Le titre d'une section reste à l'écran** quand la porte « ＋ » y ajoute une ligne (`edListVoir`). La page se pose
  pour que le titre de la section passe SOUS les couches collantes, dont le sommaire fait désormais partie, sans
  faire sortir la ligne par le bas (la porte collante y occupe ~64 px) ; quand la section est plus haute que l'écran,
  la ligne où l'on écrit l'emporte, centrée (J186). Mesuré au banc (390 × 667 et 844, tactile) : ligne à 330 px,
  titre à 117 px, rangée à 109 px ; section allongée de quatre repères : ligne à 199 px, centrée.

**Témoins.** `tests.html` : `edSecsHtml` sur une aide vide (les sections toujours présentes, dans l'ordre) et pleine
(chaque section présente a sa pastille, les outils en dernier, la première allumée). Mesuré au banc (Chromium,
iPhone 13 et 1366 px) : saut juste sous la rangée (117 px), suivi au défilement, focus visible. **Non vérifié** :
WebKit et un iPhone physique, clavier logiciel réellement ouvert.

**Ce n'est pas le dépliant d'A390.** Un sommaire collant a déjà vécu dans l'éditeur (A390, `edTocHtml`, `.ed-toc*`) :
c'était la STRUCTURE (les blocs) en dépliant, remplacée par la liste dans le fil et purgée en A521. Le sommaire d'A912
liste les SECTIONS de l'aide, pas ses blocs, et la Structure reste la liste d'A521 ; il porte donc un autre nom
(`edSecsHtml`, `.ed-secs`), et le témoin d'A521 (« pas de `.ed-toc` ») reste juste.

**Forme écartée.** L'éditeur en trois onglets (Contenu · Parcours · Outils), proposé au premier tour de la revue : il
cachait des sections et ajoutait un mot à apprendre ; le sommaire fait le même travail sans rien cacher.

## Ce que la revue a proposé et que l'auteur a écarté

- **Veille, Apprendre et À faire en « modules » activables dans Moi** : ce sont des onglets de navigation, pas des
  réglages. L'erreur « PubMed n'a pas répondu » relevée au premier jour venait du banc de la revue, sans accès à
  PubMed : la veille interroge PubMed, la HAS et Crossref directement depuis l'appareil, sans compte (A852, A889).
- **Déplacer la carte « Apprendre avec cette aide »** : elle ne paraît qu'à la première utilisation (`guideCardHtml` :
  aide d'exemple, avant la session, tant que le guide n'a été ni fait ni refusé).
- **Le pied de bloc** (« Relire à deux », une ligne « Ensuite → » au-dessus des boutons) : mesuré, « Relire à deux »
  casse la règle « une ligne » d'A571 (70 px sur trois lignes à 390 px), et la ligne ajoutée complique un écran de
  crise. Le pied reste tel quel ; « Continuer — X → » garde le titre du bloc suivant.
- **Les étiquettes du journal créées en session** : elles s'éditent à froid (v4.52) ; taper un mot en pleine crise
  irait contre la règle 11. Moi reste tel quel.
- **Un transport de partage automatique** : il l'est déjà (« Automatique » par défaut, « Changer manuellement le
  mode » toujours offert, `slModeSheet`).
- **Simplifier l'IA** : l'écran est déjà en entonnoir (A896) ; sans compte, il s'arrête au copier-coller.
- **Un budget de complexité** (`docs/perimetre.md`, `check-perimetre`) : accepté dans son principe, non construit dans
  ce lot.
