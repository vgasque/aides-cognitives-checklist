# Lot natif 9 — Le partage de session (A2014-A2015)

## A2014 — Le noyau du partage, porté et comparé à la PWA

**Ce qui est décidé (première passe : le noyau, sans écran ni réseau).**

1. **Le noyau est celui de la PWA, porté et comparé.** `Partage.swift` (`AidesMoteur`) porte qui peut quoi (`shareCan` :
   `lead`, `scribe`, `viewer`), le pli du journal du fil (`shareFold`), l'état qui voyage d'une session (`shareSnap`),
   l'émission par différence (`shareDiff`), le code d'appariement (alphabet du serveur, deux groupes de quatre, code
   lu dans le FRAGMENT `#j=`, rien deviné) et la liste blanche des charges (`SHARE_PAYLOAD_KEYS`, amputée comme le
   serveur). `natif/outils/vecteurs-partage.mjs` joue ces fonctions dans la PWA, `PartageTests` les rejoue, y compris
   un fil fautif (clés hors grammaire, navigation incohérente, références hors du jeu fermé).
2. **Règle 15, tenue par le format.** Un repère voyage par sa référence et son heure. Ce que le partage ne sait pas
   nommer (un repère libre, une décision, l'entrée d'une complication) part sans référence (`null`) ; son libellé reste
   sur l'appareil qui l'a écrit. Le test de bout en bout vérifie qu'aucun texte libre ne sort.
3. **Le miroir** (`Session.appliquer`) remplace l'état qui voyage et garde ce qui est propre à l'écran : alarme vue,
   libellés donnés ici, minuteurs et compteurs ajoutés ici. Une référence sans équivalent natif (noyau livré, étiquette
   personnelle, repère posologique) devient un repère libre sans texte ; s'il existait ici, il garde son libellé.
   La base d'émission est l'état APRÈS application : ce qu'on vient de recevoir n'est jamais renvoyé (pas d'écho).
4. **Les identifiants fautifs sont remplacés, jamais recopiés** (`safeId`) ; vérifié par propriété, aucun vecteur ne
   pouvant figer le hasard.

## A2015 — Le relais, branché sur la session, et ses écrans

1. **Le client du relais** (`Relais.swift`, `AidesCompte`) parle les fonctions `share_*` comme `Share` dans la PWA :
   la fiche part par la liste blanche du serveur (`SHARE_KEEP`, images de bloc retirées des deux côtés) ; la file pousse
   d'abord, tire ensuite ; un geste part avec l'heure du GESTE, sur l'horloge du serveur mesurée à la Cristian (médiane
   des allers-retours sous 400 ms) ; le curseur rejoint la borne haute sauf lot tronqué ; le miroir se vérifie au COMPTE
   et à l'EMPREINTE du flux (SHA-256 maison, `Hachage`, CryptoKit n'existant pas sous Linux), et un miroir faux se refait
   de zéro ; un geste refusé à l'invité le déclare faux plutôt que muet ; hors ligne, la file attend (amputée dès
   l'entrée), rien ne se perd. Éprouvé contre un faux relais qui tient les garanties du schéma (`RelaisTests`).
2. **Un tour** (`Relais.tour`) : ce que la session a changé part par différence, le fil revient, puis il s'applique —
   chez l'hôte, les gestes des AUTRES seulement (les siens reviennent aussi ; appliqués, un geste fait pendant
   l'aller-retour serait défait par son propre écho) ; chez l'invité, l'état plié entier, et seulement quand le miroir
   est juste. La base d'émission est l'état d'après application : rien de reçu ne repart. La session de l'hôte finie,
   le partage finit. Une boucle à part (`PartageApp.boucle`) enchaîne les tours au rythme de la PWA (2 s, 5 s au calme
   pendant une crise, 15 s en arrière-plan, recul exponentiel jusqu'à 30 s) : aucun écran n'attend le réseau (règle 15).
3. **L'hôte** : « Partager la session… » dans le menu ⋯ (jamais en exercice), une feuille qui demande d'abord un
   compte, puis qui peut tout faire (« Les invités peuvent tout faire », sinon ils cochent, constatent, notent l'heure
   et comptent), puis le code en Plex à dicter, son échéance, « Envoyer le code… », les participants (« Retirer
   l'accès » en balayage), « Inviter quelqu'un d'autre », « Arrêter le partage… ». Dans la tête de session, UN MOT :
   « Partagé · n », « Connexion perdue », « Partage terminé ».
4. **L'invité** : Moi › « Rejoindre une session » — le code, le rôle choisi parmi les neuf intitulés de la PWA (jamais
   un champ), ce qui est enregistré et par qui, dit AVANT tout envoi (la notice de `#joinScreen`, reprise). La session
   suivie vit dans une bibliothèque À PART, jetable, effacée au départ : rien de la session d'un autre n'entre dans la
   sienne. Son menu ⋯ dit « Quitter le partage » au lieu de « Terminer la session ». La fiche reçue passe par la
   migration (règle 5).
5. **Lire le QR** (iPhone et iPad, VisionKit) : « Lire le QR de son écran » sous le code ; le QR de la PWA porte son
   adresse et le code dans le fragment (`shareJoinUrl`), le nôtre le code seul — les deux se lisent, puis on rejoint
   aussitôt ; un autre QR est dit et ignoré. Un lien d'invitation collé dans le champ y laisse son code seul. L'image
   ne quitte pas l'appareil (rien à ajouter au registre, la caméra servait déjà à la PWA, A646).
6. **Passer la main** (« PASSATION DE LA MAIN », A302, A714) : trois temps, aucun écran ne change seul. L'hôte
   PROPOSE (balayage d'un participant, « Passer la main » : `handoff {to}`) ; l'invité voit « Main offerte » dans la
   tête et PREND par le menu ⋯ (« Prendre la main » : `handoff {take}`) ; l'hôte INSCRIT aussitôt, rétrogradant
   d'abord, promouvant ensuite (`accorderMain`). Un `handoff` reçu n'accorde rien : le rôle vient toujours de la
   lecture suivante du serveur. L'hôte écrit toujours après avoir passé la main.

**Rectificatif (relecture de sûreté).** (a) L'invité applique le pli du serveur sans défaire un geste fait pendant
l'aller-retour : juste avant, la différence de la session du moment part, et ce qui attend dans la file (échecs d'envoi
compris) se plie par-dessus le pli reçu ; la base se prend après (sonde `SondesPartage`). (b) Les nombres reçus
deviennent des entiers bornés (`Partage.entier`) : compteurs, cycles, valeur et index d'un repère, ancres, `seq`,
`n_events` — un `1e300` accepté par le serveur arrêtait l'app en pleine session.

**Pas encore.** Le lien `#j=` ouvert par l'app (il ouvre la PWA tant que l'app n'a pas de lien universel), les alarmes des
minuteurs chez l'invité (l'hôte sonne) ; le partage SANS serveur (le direct WebRTC demanderait une
dépendance, à décider par l'auteur ; le QR optique passerait par Vision).
