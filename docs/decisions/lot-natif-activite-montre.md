# L'app native : la session sur l'écran verrouillé et au poignet (A2060-A2069, A2126-A2127, A2144, A2150-A2151)

Demande de l'auteur (30/12/2026) : l'activité en direct et l'app Apple Watch « plus belles, plus informatives, plus intuitives ».
Maquette interactive d'abord ; il a retenu les boutons ＋ sur l'écran verrouillé, le logo qui sert de minuteur (à redessiner
fidèlement), et rappelé l'usage sous stress, avec des gants et un écran mouillé. Amende A2021 (dessin de la montre, gestes).

## A2060 — L'activité en direct : le temps, ce qui arrive au bout, les gestes

- **Une seule lecture, `CoupDOeil`** (noyau) : le minuteur qui mène (la règle du panneau, A2038), ce qui arrive au bout, les gestes
  comptés. L'écran verrouillé, la Dynamic Island, la Smart Stack et la montre la peignent ; aucun ne décide. Elle ne porte que des
  HEURES : le système compte à rebours seul, app endormie.
- **À l'échéance, la carte passe à l'ambre et dit depuis quand**, même app endormie : `staleDate` est l'heure de l'échéance. Un
  cycle qui repart seul le dit encore 15 s. Avant, le temps disparaissait.
- **Un « ＋ » par geste** (deux au plus, l'ordre de l'aide, qui ne change jamais) : `CompterGeste`, un `LiveActivityIntent` exécuté dans l'app, rejoué par
  le chemin de la montre. iPhone verrouillé sans Face ID, le système n'exécute rien.
- **Compter coche l'étape du bloc courant qui compte ce geste** (`noterGeste`, comme la Conduite, A1176), au poignet aussi.
- **Le logo est le minuteur** (`AnneauSession(logo:)`, `AnneauTemps`) : l'arc ouvert de 300° se vide dans le sens du logo ; le
  poussoir et la coche ont leur forme exacte, à l'encre du texte ; le trait épaissit en petit. **Pas de coche à l'échéance** : elle
  dirait « fait ». Dans une activité, seules les jauges du système avancent : la jauge ronde est tournée d'un quart de tour,
  compte 1,2 fois la durée (300° sur 360°), et se découpe à la forme de l'arc.
- 160 pt de haut au plus, sinon le système coupe : avec des gestes, le nom du bloc n'y est pas.

**Forme refusée par l'auteur** : l'anneau fermé surmonté d'un poussoir grossi (« pas très bien fait »).

- **Corrigé le 31/12, après essai : l'îlot déplié** écrivait « 1:… » et rognait « pas encore ». Le temps a une largeur réservée par un
  gabarit invisible (« 00:00 », « 0:00:00 » et un corps plus petit avec des heures), partout dans l'activité ; dans l'îlot déplié il
  est à 30 pt et les gestes ont 58 pt de haut, le compte et l'état sur une même ligne.

## A2061 — L'Apple Watch : trois pages, Temps · Étapes · Gestes

- La montre s'ouvre sur la session de l'iPhone. **Le temps qui mène reste en haut de chaque page.** Temps : l'arc en grand et le bouton du
  moment (« Analyse », « RACS » maintenu 0,8 s, « Nouvel arrêt »). Étapes : le bloc, ou la question et ses réponses. Gestes : compter,
  autres minuteurs, complications, « Noter l'heure ».
- **À l'échéance** : une vibration, la page à l'ambre, « Vu » d'un toucher ou de deux pincements des doigts. Le signal d'avant se
  sent une fois par passage.
- Gestes ajoutés au miroir (`GesteMontre`) : cycle suivant, arrêt et reprise du cycle, complication, retour, heure notée. Chacun porte
  ce qu'il attend ; reçu deux fois, il ne fait rien de plus. Registre § 3.15.
- **Corrigé le 31/12, après essai (42 et 46 mm)** : « Démarrer » puis l'écran laissé tranquille ne disait jamais l'échéance, resté à
  « 0:00 · Cycle 1 ». La boucle de `.task` garde la vue de l'ouverture, donc une session où rien ne tournait. Règle : cette boucle ne
  lit ni `session` ni `aide`, seulement ce que `battement` relit (`Bibliotheque.battre`, `MiroirMontre.battre`). Ce qui sonne se
  décide dans le noyau (`Echeancier`, essais `EcheancierTests`), par comparaison à ce que la montre avait vu : une échéance que
  l'iPhone a comptée le premier se sent aussi, « Cycle suivant » n'en est pas une, et l'heure dite est celle de l'échéance.
- **Dans l'anneau, un mot court** (« Cycle 2 », « en pause ») ; les mots de l'auteur sont en entier sur le bouton du cycle, ou sous
  l'anneau. « Analyse du rythme » y débordait sur l'arc.
- **Un nom ne se coupe pas dans un mot** : un geste descend d'un cran de taille (`NomGeste`, `Libelle.deuxLignes`) ; la ligne du
  temps prend le nom entier, sinon le nom court, sinon deux lignes.

## A2062 — Gants, véhicule, eau : mesuré, puis ajusté

Simulation sur la maquette (4 000 appuis par cas, écart type de 3 mm avec des gants, 4,5 mm en véhicule, comme pour l'écran de
session). C'est un calcul de géométrie, pas un essai avec de vrais gants.

| Viser « Adrénaline » | tuiles de 48-54 pt | tuiles de 84 pt | mauvais geste, avant → après |
|---|---|---|---|
| iPhone, gants | 82 % justes | 98 % | 0 → 0 |
| iPhone, véhicule | 62 % | 87 % | < 1 % → < 1 % |
| Montre, gants | 91 % | 97 % | 3 % → < 1 % |
| Montre, véhicule | 73 % | 85 % | 9 % → 2 % |

- **Toute la tuile compte**, 84 pt de haut ; 10 pt (iPhone) et 16 pt (montre) entre deux, où rien ne se compte. « Vu » : 64 pt ; réponses : 64 pt.
- **Deux appuis dans la même seconde n'en font qu'un** (`appliquer`, `unDoubleAppuiNeCompteQuUneFois`). Le compte d'avant ne
  suffisait pas : l'écran s'est redessiné entre les deux.
- **Eau, sang, gel : la taille n'aide pas**, 49 % (iPhone) et 61 % (montre) des contacts au hasard comptent un geste. « Bloquer les
  appuis » : dans l'app de l'iPhone, il ferme aussi l'écran verrouillé (`ContentState.bloque`, un cadenas à la place du ＋) ; sur la
  montre, en bas de Gestes, il se lève **en tournant la couronne**. Le temps et les alarmes continuent.
  Bloqué, l'écran n'est plus qu'une page, sans bouton : dans la pile de pages, la couronne tournait les pages derrière. Le focus se
  demande 300 ms après l'apparition, puis deux fois encore. **Maintenir 3 s débloque aussi, toujours, et c'est écrit** : si la
  couronne ne répond pas, personne ne reste enfermé.
  Débloqué, on revient toujours au Temps, et les autres pages ne reviennent que 1,5 s après : la couronne qui venait de débloquer
  tournait encore et menait aux gestes, loin de « Vu ». Pendant ce temps, les boutons du Temps répondent déjà.

## A2063 — Un petit schéma du parcours, là où il y a la place

Demande de l'auteur : « ce que ça donnerait avec un petit schéma ». Quatre essais sur la maquette ; il a retenu A et D.

- **La montre a une quatrième page, « Parcours »** (`PageParcours`) : le bloc d'avant (✓ s'il est complet, ○ sinon), celui où l'on
  est en bleu, puis chaque suite avec la réponse qui y mène, « ↻ » si l'on y est déjà passé. Un pas de chaque côté, pas l'aide
  entière. Elle vient en dernier : les trois pages qui servent aux gestes ne bougent pas. Elle se lit, elle ne se touche pas. Les titres
  passent à la ligne, jamais coupés. Une aide d'un seul bloc n'a pas cette page.
- **Sur l'écran verrouillé, seulement pour une aide sans geste compté** (`FilActivite`) : la place des « ＋ » est libre. Un point par
  passage fait, le bloc en cours, « Ensuite : … » (« 3 réponses possibles » devant une question). Le titre de l'aide monte à côté du
  temps.
- **Une seule lecture, `Parcours`** (noyau) : le chemin de la session et les suites écrites par l'auteur, dans son ordre. Aucune suite
  n'est mise en avant ni conseillée. « Reprendre » n'y paraît que là où le bouton existe.

**Formes écartées** (sur maquette) : une ligne de parcours, ou une frise des cinq dernières minutes, au-dessus des « ＋ » de l'iPhone.
Les tuiles passeraient de 84 à 52 pt : 85 % d'appuis justes avec des gants au lieu de 98 %, 65 % en véhicule au lieu de 87 %.

**À vérifier sur appareil** : la jauge découpée à la forme de l'arc, la course de la couronne, le maintien de 3 s sous un gant mouillé.

## A2064 — Un cycle relancé se voit sur l'écran verrouillé ; « Vu » depuis la carte

Retour de V, sur son iPhone : « lorsque minuteur cyclique arrêté depuis le système minuteur la live activity pense encore qu'il est échu ».
« Arrêter » acquittait la session d'une app endormie sans l'avancer, sans mettre la carte ni la montre à jour, et rendait la main avant
la fin des envois. La carte, elle, comptait depuis l'ancienne échéance (`staleDate`), même pour un cycle qui repart seul.

- **La carte sait que le cycle est reparti** (`CoupDOeil.rattrape`, même calcul que `Session.avancer`) : « △ Cycle 4 depuis 14:32 · Analyse
  du rythme », en ambre, avec le temps du NOUVEAU cycle. Le compte « depuis » reste au minuteur simple, qui, lui, est vraiment arrêté.
- **Tout geste fait hors de l'app passe par `ActiviteEnDirect.suite`** : la session avance d'abord (`vuADistance`), puis la montre, les
  alarmes et la carte suivent, et l'intention attend que la carte soit partie.
- **« ✓ Vu » à la place de l'anneau, à l'échéance** : tout le haut de la carte se touche (et la zone de gauche de l'îlot déplié). Il tait
  l'alarme du système de ce minuteur, pas celle d'un autre. Il porte l'heure affichée : une échéance venue depuis ne se tait pas.

**Limite** : app endormie, le système ne redessine la carte qu'une fois. Après deux cycles sans aucun toucher, elle reste à 0:00, en ambre.

## A2065 — « RACS » sur l'écran verrouillé, en deux touchers

Demande de V. Rien ne se maintient de façon sûre sur une carte du système : le maintien de 0,8 s de l'app (A1181) y devient une demande.

- **Une case à droite des gestes** porte le mot écrit par l'auteur (`halt`), seulement quand le cycle tourne. Touchée, la rangée devient
  « Confirmer : RACS » et « Annuler ». « Annuler » est sous le doigt, là où était « RACS » : un double appui n'arrête rien.
- **Moins d'une seconde après la demande, « Confirmer » et « Annuler » ne répondent pas ; la demande s'efface au bout de 8 s**
  (`DemandeArret` ; ce que vaut un toucher tardif : A2067). Après chacun de ces changements de boutons, la carte est sourde une seconde : un appui de trop ne compte pas une dose.
- **« Nouvel arrêt »** (`resume`, sinon « Reprise ») prend la même case une fois le cycle arrêté, d'un seul toucher.
- Appuis bloqués (A2062) : aucun de ces boutons, et l'app les refuse aussi.

**Formes écartées** : « RACS » dans l'îlot déplié (pas la place d'une cible de 60 pt) ; un appui long (non documenté pour une activité) ;
rendre l'état d'avant (le journal ne s'efface pas : le repère se retire dans l'app).

## A2066 — La montre demande, et dit ce qu'elle sait

Retour de V, sur sa montre : session en cours sur l'iPhone, « pas de session en cours » au poignet. La montre attendait un envoi, sans jamais rien
demander, et l'app relancée en fond n'écoutait pas (le pont se branchait avec l'écran).

- **À l'ouverture, au retour à l'écran, et quand l'iPhone redevient joignable, la montre demande** ; le message réveille l'app de l'iPhone,
  branchée dès son lancement (`AidesCognitivesApp.init`), qui répond son miroir. Sans réponse, elle redemande toutes les 4 s.
- **« Aucune session » ne s'affiche que si l'iPhone l'a dit.** Sinon : recherche, injoignable, versions différentes, iPhone pas encore
  déverrouillé, session trop longue.
- **Une longue aide part comprimée** (`Envoi`, clé `z`) au lieu de partir vide. Trop longue même ainsi, la montre dit « Session trop longue », même
  ouverte d'avance : l'iPhone compare l'envoi entier, pas ses seuls octets (ceux d'un miroir sans session).
- **Un exercice va au poignet, et s'y nomme « Exercice »** (amende A2021) : la carte de l'écran verrouillé le montrait déjà.

## A2067 — Ce que la carte montre est vrai, et un refus se dit (amende A2065)

Essai du 31/12 au simulateur, app fermée : « Confirmer : RACS » restait affiché 17 s après la fin de sa jauge, et touché alors, il ne
faisait rien, sans un mot. L'heure à laquelle iOS redessine une carte ne se garantit pas.

- **Tant que « Confirmer » se voit, il confirme** (`DemandeArret.reponse`) ; seuls le gardent la première seconde et une demande déjà
  annulée ou confirmée.
- **Un toucher non pris le dit** cinq secondes, à la place du bloc : « △ Non noté », puis « Adrénaline : touchez de nouveau », ou
  « Ouvrez l'app pour le noter » quand la session n'est pas lisible. Un « Confirmer » effacé
  sous le doigt dit « RACS : touchez de nouveau », jamais le geste qui a pris sa place. « Annuler » reste affiché deux à trois
  secondes par-dessus les « ＋ » (mesuré, app fermée) : touché encore après une seconde, il dit « Touchez le geste de nouveau ». Seul un double appui se tait : le geste, lui, est noté.
- **La carte part la première**, avant la montre et les alarmes : « Confirmer » arrivait avec trois secondes de jauge en moins.
- Le nom d'un geste prend toute la largeur de sa tuile, le « ＋ » à côté du compte : « Chocs délivrés » se coupait près de « RACS ».

**À vérifier sur appareil** : les boutons de la carte, iPhone verrouillé (la documentation d'Apple se contredit sur le déverrouillage
demandé) ; la demande de la montre, app de l'iPhone fermée par le système.

## A2068 — Le premier cycle se lance depuis la carte (complète A2065)

Question de V, sur son iPhone (31/12) : impossible de lancer le cycle au tout début depuis l'écran verrouillé. C'était un oubli : la case du cycle
n'avait été dessinée que pour « RACS » et « Nouvel arrêt », et la montre savait déjà démarrer.

- **« Démarrer » dans la même case, en bleu**, tant que le minuteur qui mène n'a jamais été lancé (`CoupDOeil.peutDemarrer`), d'un seul
  toucher : partir trop tôt se rattrape, partir trop tard ne se rattrape pas.
- **Touché deux fois, il ne fait rien de plus** : le minuteur tourne déjà, et la carte est sourde une seconde, le temps que « RACS » prenne la place.
- Un minuteur en pause n'a pas ce bouton : la reprise se fait dans l'app ou au poignet.
- **La carte tient en 154 pt** (mesurée à 160,0 pt cycle lancé au simulateur, soit la limite exacte du système) : tête fixe de 52 pt, rangée du
  bas à 80 pt au lieu de 84 (A2062), 8 pt en haut. Un nom sur deux lignes passe de 16 à 15 pt et peut se resserrer ; il ne pousse plus la carte.

## A2069 — L'annonce d'avant l'échéance dit « bientôt »

Retour de V, même capture : la notification « Analyse du rythme dans 10 s » sous une carte à 0:01. Son texte est écrit à la pose et ne bouge plus.

- **« Analyse du rythme bientôt »** (`PlanAlarmes`) : le temps exact est sur la carte, la notification apporte la vibration. Proposition faite à V, pas encore commentée.
- **Forme écartée** : l'alerte portée par la carte elle-même (`AlertConfiguration`). Elle part avec une mise à jour, donc seulement si l'app
  tourne ; aucun moyen de la programmer app endormie n'a été trouvé, hors serveur.
- Muette en mode silencieux, et c'est attendu (notification « sensible au temps ») : seule l'échéance d'un minuteur « Vital » y sonne (A2003).

## A2126 — La notification d'un minuteur ordinaire ne se perd plus

Retour de V (01/01), iPhone verrouillé, en silencieux : un minuteur non « Vital » se termine, aucune notification. Elle est pourtant posée chez
le système dès le départ du minuteur, carte affichée ou non. **La cause sur son appareil n'est pas prouvée** ; quatre pertes possibles sont fermées :

- **App réveillée à l'instant de l'échéance** (la montre demande, un bouton de la carte, une synchro) : l'échéance venait de quitter le plan,
  et la passe retirait sa notification avant qu'elle paraisse. Elle est laissée (`PlanAlarmes.part`, de 1 s avant à 10 s après).
- **App fermée par le système, relancée en arrière-plan** : elle effaçait les notifications déjà affichées. Seulement à l'écran, désormais.
- **App inactive, l'écran qui se verrouille** : le système la dit encore au premier plan, et l'app taisait la notification. Elle la montre.
- **Montre au poignet, notre app ouverte dessus** : iPhone verrouillé, l'alerte va à la montre, qui demande à l'app si elle la montre. L'app ne
  répondait pas. Elle répond oui, sauf pour la session affichée, qui dit l'échéance en plein écran et vibre (`NotificationsMontre`).

L'iPhone reste éteint quand l'alerte va à la montre : c'est le choix du système. En silencieux, seul un minuteur « Vital » sonne (A2003).

## A2127 — Toucher l'activité en direct au poignet ouvre la session (amende A2061)

Retour de V (01/01) : la montre s'ouvrait parfois sur la liste des aides. Elle n'ouvrait chaque session qu'UNE fois : revenu à la liste, ou une
autre aide ouverte, et l'app encore en mémoire, le toucher la montrait telle quelle.

- **Le toucher est écouté** (`NSUserActivityTypeLiveActivity`) et ouvre la session, quoi que la montre montrait ; l'iPhone n'a pas encore
  répondu, elle s'ouvre dès qu'il répond. Plusieurs sessions : la dernière démarrée.
- **Au retour à l'écran**, après que l'app l'a quitté, la liste ou une session finie cède aussi la place à la session en cours. Une aide
  ouverte sur la montre reste. Revenir à la liste sans quitter l'app y laisse, comme avant.

## A2144 — Une session démarrée sur la montre prévient sans l'écran de la session (complète A2126)

Mesuré par l'essai sur simulateur (01/01) : arrêt cardiaque démarré sur la montre seule, revenu à la liste, la fin du cycle ne se disait
nulle part. L'échéance n'était surveillée que par l'écran de la session, et la montre ne posait aucune notification : d'après le code,
poignet baissé ou app quittée, rien ne prévenait non plus.

- **La montre pose ses notifications**, pour ses propres sessions seulement (`AlarmesMontre`, le plan de l'iPhone : `PlanAlarmes`, sans
  alarme du système, AlarmKit n'existant pas au poignet). Pause, « Vu », relance, arrêt, fin : la file suit. Les sessions de l'iPhone
  restent annoncées par lui seul.
- **Une horloge pour tous les écrans** : une session qui n'est pas affichée avance et se sent aussi. Dans la liste, sa ligne dit le temps
  restant, puis « △ C'est l'heure ». Liste à l'écran, la vibration de l'app et celle de la bannière peuvent se suivre : gardé, une
  vibration de trop vaut mieux qu'une échéance perdue si les alertes sont refusées.
- **Poignet baissé, la session à l'écran sonne aussi** : l'app est encore « au premier plan » pour le système, et taisait la notification.
- **Toucher la notification ouvre sa session.** La première version fermait l'app, 3 fois sur 3 au simulateur : la méthode `async` du
  délégué rendait sa réponse sur un fil secondaire, et UIKit arrête alors l'app. Les deux méthodes répondent par `completionHandler`,
  sur le fil principal ; ne pas revenir aux variantes `async`. Elle s'ouvre sur la page du temps, même laissée sur une autre page
  (une fois sur cinq, elle restait sur les étapes).
- **Pas de « bientôt » en notification sur la montre** : au simulateur, iPhone muet, elle attend 14 s avant chaque notification et les
  traite une par une ; l'échéance paraissait 18 s en retard, derrière « bientôt ». Le signal d'avant se sent encore app ouverte. Le retard
  restant tient au système ; sur une vraie montre sans iPhone, pas mesuré.
- **La permission** se demande au calme (aucune session, ni ici ni sur l'iPhone ; un iPhone muet dix secondes ne la retient plus). Refusée ou pas encore donnée : dit dans la liste et sous
  le temps, « △ Poignet levé seulement ».
- **« Terminer », maintenu, en bas de la page des gestes** : une session de la montre ne pouvait pas se finir au poignet ; elle aurait
  vibré sans fin. Et une session que personne n'a ouverte depuis trois heures ne prévient plus (`PlanAlarmes.suivie`), sa ligne le dit.

**Écarté : une session d'exécution prolongée** (`WKExtendedRuntimeSession` ; revu en A2150). Apple les réserve à des usages nommés (méditation,
rééducation, réveil, soin de soi), une heure au plus. Un mode Concentration peut retenir ces notifications : les passer demande de cocher
« Time Sensitive Notifications » sur l'App ID de la montre, pas fait.

## A2150 — L'alerte de la montre part quinze secondes avant l'heure, et la dit (amende A2144)

V (01/01) : « 14 s de retard, ça semble dangereux ». Le retard n'est pas propre au simulateur : des développeurs le rapportent sur de vraies
montres, 13 s, dès qu'une app de montre a son app iPhone ([fil 765669](https://developer.apple.com/forums/thread/765669),
[fil 696280](https://developer.apple.com/forums/thread/696280)). Le système attend de savoir si l'iPhone annonce la même chose. Apple ne
l'écrit pas dans sa documentation. Poser la même notification sur l'iPhone ne règle rien : doublons et même retard rapportés.

- **Posée 15 s avant** (`PlanAlarmes.avanceMontre`), pour les sessions de la montre seulement. Elle arrive entre 15 s avant et l'heure.
  Son titre dit l'heure exacte, « Analyse du rythme à 18:42:10 » (`heureExacte`) : arrivée tôt, elle ne trompe pas.
- **Jamais deux fois** : déjà partie, elle ne se repose pas dans les secondes qui restent (`posees`). Reprise à moins de 15 s, ou minuteur
  plus court : elle part tout de suite.
- **Poignet levé, rien ne change** : la session à l'écran vibre à la seconde juste. L'alerte tue parce qu'on la regardait est redite si le
  poignet se baisse avant l'heure (`tues`, `poignetBaisse`).
- **Pause, arrêt ou relance pendant ces quinze secondes** : l'alerte en attente est retirée ; celle que le système retenait déjà est tue
  (`perimee`) tant que l'app est en vie pour répondre. Déjà affichée, elle est retirée aussi.
- **Ce qui reste** : poignet baissé dans les quinze dernières secondes, l'alerte peut encore suivre l'heure de 14 s. Deux sessions qui
  échoient ensemble font attendre la seconde. Une mesure sur sept a dépassé 20 s.

**Ce qui tiendrait la seconde, poignet baissé** : que l'app reste éveillée et vibre elle-même. Apple ne le permet qu'à quatre sessions
prolongées, à choisir « d'après l'usage de l'app, pas d'après ce que la session permet » : soin de soi (10 min, app au premier plan),
méditation (1 h, app au premier plan), rééducation (1 h, en arrière-plan), réveil (30 min). Aucune ne décrit une aide d'urgence ; une séance
de sport (`HKWorkoutSession`) s'écrirait dans Santé. AlarmKit n'existe pas sur la montre. Choix laissé à V.

## A2151 — La montre suit les sessions de l'iPhone, elle n'en démarre plus (amende A2021, A2144, A2150)

Choix de V (01/01) : plutôt qu'une alerte posée en avance ou une session prolongée, un seul appareil tient le temps, l'iPhone.

- **Plus d'aides à démarrer au poignet.** À leur place, une phrase demandée par V : « Démarrez sur l'iPhone : seule, la montre peut sonner
  en retard. » Tout le reste demeure : suivre, cocher, compter, « ✓ Analyse », « RACS », « Vu », parcours, blocage des appuis.
- **Une session déjà démarrée sur la montre ne se perd pas** : elle reste sous « Démarrée sur la montre », avec ses alertes (A2150), jusqu'à
  « Terminer ». La montre ne demande plus d'elle-même la permission de notifier : elle ne sert qu'à ces sessions-là. L'alerte d'une
  session de l'iPhone suit la permission de l'iPhone.
- **iPhone hors de portée** : « iPhone loin · pas à jour », en ambre, sur chaque page et dans la liste (avant : sur la page du temps seule). Essai sur 40 mm : la mention
  entière, sous l’anneau, le rétrécissait jusqu’à un temps de 10 points, et sur les autres pages elle masquait les étapes. Pendant la
  session elle est donc plus courte : le signe seul dans l’anneau, au-dessus du temps, et à l’échéance à côté de « depuis » (les mots
  n’y tiennent pas) ; « iPhone loin » à droite du temps dans la bande des autres pages, qui perd alors son petit anneau. À
  l’échéance, « C’est l’heure » et « Vu » passent avant tout : en très grand texte, la taille se borne à la place qui
  reste, sans retirer un mot de l’auteur. Un long libellé se coupait pourtant à deux lignes, sur 46 mm aussi : la pile
  partageait la hauteur avec les vides ; il est maintenant servi avant eux (la précision entre parenthèses reste). Le bouton
  du cycle, lui, prend le nom court quand le libellé ne tient pas (« Rééva-luation… »).
  La vraie coupe était en amont : `motEcheance` s’arrête à 32 caractères, comme la PWA. Il ne change pas ; la montre reçoit
  `motEcheanceEntier`, et l’activité en direct, le bandeau et le bouton du cycle lisent `motBref` (ce qui précède la parenthèse
  ou la virgule d’un libellé trop long).
  La mention entière reste dans la liste et pour VoiceOver.
  Le temps continue au poignet, les gestes partent au retour.

**Ce que ce choix laisse** : iPhone hors de portée, l'alerte sonne sur lui seul ; poignet baissé, la montre ne dit rien. iPhone déverrouillé
et utilisé, le système garde l'alerte sur l'iPhone. **Pas mesuré** : l'heure à laquelle l'alerte de l'iPhone arrive à la montre, poignet baissé.
L'attente de 13 s (A2150) tient, d'après les développeurs qui la rapportent, à ce que la montre guette l'alerte de l'iPhone ; ici il la
donne à l'heure, elle ne devrait donc pas jouer. C'est une déduction.

**Écarté** : la session prolongée de type rééducation (A2150), une heure au plus et un usage qu'Apple ne reconnaîtrait pas.

**Essai de V (02/01/2027), vraie montre** : l'alerte de l'iPhone arrive au poignet, minuteur vital comme ordinaire (« ça fonctionne ») ;
retard non chiffré.

## A2170 — App endormie, la carte dit les échéances d'après

Retour de V, minuteur ordinaire qui boucle : « au bout de 2 cycles la live activity reste à 0 ». C'est la limite dite en A2064 : le
système redessine une fois la carte d'une app endormie, et un temps qui descend s'arrête à 0:00. Un minuteur vital y échappe quand son
alarme est arrêtée : ce toucher réveille l'app, comme « Vu », « ＋ » ou un geste au poignet.

- **Sous l'action, les trois heures d'après** (« Puis 14:36, 14:38, 14:40 »), seulement sur la carte que le système a redessinée seul :
  quand le temps s'arrête, elles restent justes. Rien sous une minute de cycle, ni sur la petite carte de la montre, faute de place.
- **Le 0:00 demeure** tant que rien n'est touché. Seul un envoi par un serveur d'Apple le lèverait : du réseau, une clé, et les heures
  de la session qui sortent de l'appareil. Choix laissé à V.

**Écarté** : garder l'app éveillée par un son muet (Apple le refuse) ; une activité programmée par cycle (les anciennes resteraient).
