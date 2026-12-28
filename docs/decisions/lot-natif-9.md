# Lot natif 9 — Le partage de session (A2014)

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

5. **Le client du relais** (`Relais.swift`, `AidesCompte`) parle les fonctions `share_*` comme `Share` dans la PWA :
   la fiche part par la liste blanche du serveur (`SHARE_KEEP`, images de bloc retirées des deux côtés) ; la file pousse
   d'abord, tire ensuite ; un geste part avec l'heure du GESTE, sur l'horloge du serveur mesurée à la Cristian (médiane
   des allers-retours sous 400 ms) ; le curseur rejoint la borne haute sauf lot tronqué ; le miroir se vérifie au COMPTE
   et à l'EMPREINTE du flux (SHA-256 maison, `Hachage`, CryptoKit n'existant pas sous Linux), et un miroir faux se refait
   de zéro ; un geste refusé à l'invité le déclare faux plutôt que muet ; hors ligne, la file attend (amputée dès
   l'entrée), rien ne se perd. Le rôle est choisi parmi neuf intitulés, borné à 24 caractères. Éprouvé contre un faux
   relais qui tient les garanties du schéma (`RelaisTests`).

**Pas encore.** L'écran
d'appariement et d'entrée de l'invité, le quai d'état ; le partage SANS serveur (le direct WebRTC demanderait une
dépendance, à décider par l'auteur ; le QR optique passerait par Vision).
