# Lot v6.4, L6 — « Apprendre » et le cas clinique : ce qu'on obtient se dit, une feuille pour lancer, juger d'un coup d'œil (A_L6_1-A_L6_9)

> Fichier normatif. Les jetons `A_L6_n` sont provisoires : ils reçoivent leur numéro A définitif à l'intégration du
> lot v6.4 (un seul renommage, partout à la fois — code, harnais, `tests.html`, ce fichier). Ne jamais renuméroter
> ensuite.

**Origine.** Les planches 13 (« Apprendre »), 14 (« Un cas clinique ») et R19 (le garde-fou des touchers) de la revue
v6.4, validées par l'auteur : « Planche 13 : OK », « Planche 14 : OK tant qu'on ne régresse pas », « N° 19 : OK
tout ». Le renommage de la carte de l'écran d'une aide (planche 13, dernière ligne) est le lot L1, pas celui-ci ;
la veille et « Veille et IA » sont le lot L5.

## A_L6_1 — Le garde-fou des touchers : chaque départ d'un cas, compté, ne monte jamais (planche R19)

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
- Après le lot : 1 · 3 · **2** · **2** · **3**. Un second témoin (A_L6_3) tient ces gains : un toucher de plus, même
  sous le plafond, est rouge — la feuille aurait perdu ce qui la justifie.

**Formes écartées.** Compter à la main sur la maquette (« 2 touchers au lieu de 3 ») : c'est la mesure qu'on voulait
rendre exécutoire. Un conducteur qui connaît le nouveau dessin : il n'aurait pas pu compter l'ancien.

## A_L6_2 — Le mode dit ce qu'il produit, vient sous « Cette semaine », et le focus va à la révision (amende A866)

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

## A_L6_3 — Une feuille pour lancer un cas : « Où », retenu, puis « Sur » (amende A891, A855)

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

## A_L6_4 — L'étape à deux colonnes se demande au dessin de l'aide (planche 13)

**Le constat.** « « Tamponnade » : quelle réponse attendez-vous ? » était une phrase de formulaire, pas la ligne de
l'aide qu'on révise.

**Décision.** La question d'une étape qui a une réponse attendue (`apprExos`, `id` `r…`) porte `face` (le terme) :
elle se dessine **« Tamponnade → ____ »** — le terme, la flèche, le champ À SA DROITE (`.ap-face`, `.ap-ta-face`,
16 px), puis « Ce que l'aide écrit en face, de mémoire. » ; son libellé accessible dit « Ce que l'aide écrit en face
de « … » ». Le texte de la question (`q`, lu par l'historique et la fin) devient « « X » : qu'écrit l'aide en face ? ».

## A_L6_5 — La relecture tient en une ligne qui ouvre son détail (amende A868, A905)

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

## A_L6_6 — Les rubriques sans remarque se rangent en une ligne (amende A905)

**Le constat.** Un ACR relu : dix rubriques « n lignes » repliées entre les rubriques marquées, environ 3,5 écrans
avant « Alors, vous l'aviez ? ».

**Décision.** Dès qu'une ligne au moins est marquée, les rubriques (titres repliables de premier rang parmi les
muettes) où la relecture n'a rien relevé se cachent (`.ap-mut`) et UNE ligne les remplace au pied du texte :
**« + 10 rubriques sans remarque »** (`[data-aprub]`, 32 px), qui les déplie sur place, dans leur ordre, ouvertes, et
met le focus sur la première. Les rubriques marquées restent ouvertes (forme B d'A905), leurs voisines derrière
« + n autres lignes ». Rien de marqué : le repli d'A905 par rubrique, inchangé.

**Formes écartées.** Le texte entier avec ses marques (forme A, écartée en A905). Ranger aussi les rubriques muettes
quand rien n'est marqué (tout le texte derrière un bouton). Du vert sur les lignes présentes (écarté en A905).

## A_L6_7 — Sous un cas écrit, « Un autre cas sur un chapitre… » dit qu'il en écrit un nouveau (amende A904, A906)

**Décision.** Le lien sous un cas écrit ne se nomme plus « Choisir / Changer de chapitre » (on aurait cru changer
le cas en place) mais **« Un autre cas sur un chapitre… »**, et son menu le redit : « Un nouveau cas sera écrit ·
titre ». Le chapitre se choisit d'abord dans la feuille, avant l'envoi (A_L6_3). Par défaut, tout le protocole, et
le choix retenu par élément (A906) : inchangés.

## A_L6_8 — Juger d'un coup d'œil : la réponse entière, le jugement collé au bas (planche 14 ②)

**Décision.**
- Une fois le texte montré, **la réponse s'affiche en entier** comme un texte (`#apRep`, `.ap-rep`, « Votre
  réponse ») — plus un champ figé qui la coupait à trois lignes ; « Vous n'avez rien écrit. » si vide. La règle
  `.ap-ta[readonly]` part avec le champ figé (règle 14).
- **« Alors, vous l'aviez ? » colle au bas** de la séance dès la correction (`.ap-juge` en `position:sticky`, sur sa
  carte, ombre flottante, zone sûre comprise) : on lit la réponse, la relecture et le texte au-dessus, le jugement
  reste sous le pouce. Hors du mode crise (règle 11 non concernée).

## A_L6_9 — La fin d'un cas dit le cas ; plus de « 1 sur 1 » (amende A855, A853)

**Le constat.** Un cas finissait sur « Révision terminée · 0 sur 1 », « △ Le cas clinique » à revoir et « Ces
points reviendront en premier » : rien de cela n'est vrai d'un cas, qui n'entre pas dans l'historique et ne revient
pas. Au-dessus d'un cas seul, « 1 sur 1 » ne comptait rien.

**Décision.** **« Cas terminé · vous l'aviez / vous l'aviez en partie / vous ne l'aviez pas »**, la remarque dans le
suivi et « Ne plus me le proposer » (A891), puis **« Un autre cas »** (la feuille, si un cas est possible) ·
**« Ouvrir l'aide »** (ou « le protocole ») · **« Terminé »** (principal). L'en-tête d'une séance d'une seule question
ne compte plus (« Arrêter · titre »). La fin d'une révision garde son score et « À revoir ».

## Témoins

`audit-doctrine` : A_L6_1 (touchers, plafond v6.3.1, et les gains de la feuille) ; « A_L6_2 A_L6_4 » (libellés,
place et immobilité du segmenté, focus clavier et doigt, l'étape « → », la réponse entière) ; A855 réécrite (la
feuille, le lieu au-dessus de la liste et retenu, la fin d'un cas, « 1 sur 1 ») ; A904-A905 réécrite (« Un autre cas
sur un chapitre… » et son contexte, la ligne de relecture et « Détail », l'ouverture d'office, la ligne « + 3
rubriques sans remarque » et son dépliage, la réponse entière, le jugement collé au bas) ; A865-A867, A875-A876, A853
relues (le mot du segmenté, la réponse qui n'est plus un champ). Les mesures « aucun bouton sur deux lignes » lisent
un segment à titre et conséquence ligne à ligne. `audit-survol` : écran « Apprendre › Un cas clinique » (quatre
formats, feuille du bas comprise). `tests.html` : la question « → » (`face`), le lieu borné par `sanitizeAppr`.
