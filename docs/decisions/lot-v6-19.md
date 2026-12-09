# Lot v6.19 — la carte du cycle dit ce qui vient, prévient, et bat la cadence

Retour de l'auteur sur la v6.18.0, capture côte à côte avec la maquette : « il reste encore quelques différences par
rapport à la maquette, le fond gris semble plus adapté ? Et code ce qu'il manque. Et en termes de sémantique, "analyse
dans …" semblait bien plus compréhensible, même si je suis d'accord j'aime bien qu'il y ait un compte, et le bouton
bleu dit ce qu'on confirme et ce qu'il va se passer après. Métronome (ex. annoncé ou signal sonore quelques secondes
avant l'analyse ou la fin du minuteur principal ; regarde ce qui est fait ailleurs). »

## A1179 — « Analyse du rythme dans 01:46 », le bouton à deux lignes, le signal d'avant, le métronome

**Ce qui se fait ailleurs** (regardé le 07/12/2026, sur les fiches publiques des produits, sans essai en main) : les
applications de conduite d'un arrêt cardiaque pour soignants offrent un minuteur de cycle de deux minutes et un
métronome ; les défibrillateurs semi-automatiques ont un métronome et une invite à arrêter le massage vers deux
minutes. Deux habitudes en sortent : le métronome est une commande qu'on allume, jamais un son d'office ; la fin du
cycle se PRÉVIENT quelques secondes avant, pour préparer le relais du masseur.

**La décision.**

- **Le fond** de la Conduite est gris (`--cd-bg` : `--amb-2` en clair, `--amb` en sombre), les cartes restent blanches
  (`--work`). Posé en `background` propre : la matière claire du volet est redéclarée par un sélecteur à identifiant
  (`:is(#cbTimers,…,.rt-dock,…)`) qu'un token local ne bat pas.
- **Une seule phrase pour le cycle** : « CYCLE n », puis « Analyse du rythme dans », puis le temps RESTANT à 60 px.
  Le mot vient de l'auteur : c'est le début du `onDue` du minuteur bouclé, avant son tiret (`tmDueMot`, 32 caractères
  au plus) ; rien d'écrit, la carte dit « Fin du cycle dans ». Le nom du minuteur n'est plus répété dans cette carte.
- **Le bouton dit ce qu'on confirme et la suite** (`tmNextHtml`, `.tm-next`) : « ✓ Analyse du rythme », dessous
  « puis cycle n+1 » (`tmNextSub`, repeint au tick, `#tmnx-‹id›`). Sans `onDue`, il reste « Cycle suivant ».
- **« Pause » et « Métronome 110 »** : deux pastilles sur UNE rangée sous le bouton, des commandes et non des seconds
  boutons. Sous le palier `zw360`, l'une sous l'autre, et le libellé du bouton passe sur deux lignes.
- **Le signal d'avant la fin** (`pre`, jeu fermé `TM_PRE` : 5, 10, 15, 20, 30 s) : deux notes brèves et plus graves
  que l'alarme (`bipCourt`), une fois par cycle (`tmPreWatch`, dans `tickAll`), et l'annonce au lecteur d'écran
  « Analyse du rythme dans 10 secondes ». Il ne s'affiche rien de neuf : pas de notification flottante (règle 11).
  Le son coupé le coupe.
- **Le métronome** (`metro`, 60 à 160 par minute, pour un minuteur bouclé seulement) : éteint au départ, un toucher
  l'allume, un second l'éteint (`Runtime.metroOn`). Programmé à l'horloge audio (`metroSync` : pas de 100 ms, fenêtre
  de 300 ms, jamais un `setTimeout` par battement, qui dérive). Il ne bat que si le cycle TOURNE : la pause le tait,
  la reprise le rend. Le point de la pastille bat avec lui (`.tm-beat`, `cdBeat`), immobile si l'utilisateur a réduit
  les animations. Il n'est pas enregistré dans la session : une session reprise le trouve éteint.
- **Le rappel sous un geste à passages** (`gstRappel`, `.gst-r`) : « rappel : 1 passage sur 2 », la règle de l'auteur
  redite en clair sous « dernière fois il y a ».
- **Le compte d'un geste** au sommet de l'échelle (24 px, gras) dans la Conduite. 30 px, essayé, sortait de l'échelle
  A6 pour un gain que la capture ne montrait pas : pas de seconde exemption.

**Le modèle.** Deux champs FACULTATIFS sur un minuteur, bornés à l'entrée par `tmSigField` (appelé par `migrate` et
par la publication de l'éditeur) : `pre` (un des cinq délais, minuteur `interval`), `metro` (60-160, `interval` et
`autoloop`). Ajout libre (règle 12 non engagée) : un client antérieur les ignore. Suivent : le commentaire « MODÈLE DE
DONNÉES », `AI_PROMPT`, `seed()` (ACR : `pre:10`, `metro:110`), la feuille d'un minuteur dans l'éditeur (« Signal avant
la fin », « Métronome »), `tmResume`.

**Réglementaire (§ 2, écrit avant le commit).** Le délai et la cadence sont écrits par l'auteur de l'aide ; l'écran ne
mesure rien du patient ni du massage, ne juge aucune cadence et ne calcule aucun délai. Qualification inchangée.

**Formes écartées.**

- *Le dessin exact de la maquette* : le temps ÉCOULÉ en grand et « analyse dans 0:50 » en petit à droite. Deux temps
  dans une carte, et celui qu'on lit de loin n'était pas celui qui sert ; l'auteur a dit préférer « analyse dans … ».
  Une seule phrase, un seul temps, celui qui reste.
- *Le métronome dans la barre du bas* (maquette). Le quai est celui de l'aide (Fin, Tout voir, la complication,
  Horodater) et ne change pas d'un écran à l'autre ; le métronome appartient au cycle, il vit dans sa carte.
- *Un métronome d'office* dès que le cycle tourne : un son que personne n'a demandé, en soin.
- *Un décompte parlé* (« 5, 4, 3… ») ou une alarme pleine avant la fin : le signal prévient, l'alarme reste à
  l'échéance.

**Écarts qui restent avec la maquette, connus.** « Retirer » n'est pas rouge (règle 8 : le rouge est réservé à ce qui
tue et à l'alarme) ; « Régler les gestes » (le réglage en session, lot à venir) ; « jamais donnée » et « à partir du
3ᵉ choc » sous un geste jamais fait ; la disposition tablette et bureau ; les étapes refaites.

**Témoins.** `tests.html` : cinq tests (`tmSigField`, `migrate`, `tmDueMot`). `audit-doctrine` : section « v6.19 ·
A1179 », dix contrôles (phrase, bouton, fond, rangée, métronome allumé · pause · reprise · éteint, signal une fois par
cycle, relance, rappel, 320 px à 130 %). Non vérifié : WebKit (absent du poste), le son réel sur un téléphone.
