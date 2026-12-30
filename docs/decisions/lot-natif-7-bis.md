# Lot natif 7 bis — « Reprendre » une lecture (A2012)

## A2012 — La lecture arrêtée au milieu, portée et comparée ; la carte de l'accueil, le protocole, le PDF

**Ce qui est décidé.**

1. **Le noyau est celui de la PWA, porté et comparé.** `Reprendre.swift` (`AidesBibliotheque`) porte la lecture bornée
   d'une entrée (`reprSan` : quatre places, sept jours, la plus récente d'abord, champs bornés), les retraits datés
   (`reprXSan`), poser et retirer (`reprPut`, `reprOte`), la fusion de deux appareils (`reprMerge`, prête pour le lot 8),
   les mots (`reprQuand` au calendrier, `reprOu`) et l'empreinte d'un texte (`protoSig`). `natif/outils/vecteurs-reprendre.mjs`
   joue ces fonctions dans la PWA, heure de Paris, `ReprendreTests` les rejoue.
2. **Rangé sur l'appareil** : `reprendre.json`, au format `{L, x}` de la PWA (`ac-repr`, `ac-repr-x`).
3. **Muet en session, jamais une aide** (`reprTait`) : rien ne se relève ni ne se montre tant qu'une session est vive.
4. **Le protocole** (A1540) : relevé au départ et quand l'app passe en arrière-plan — allé au bout, retiré ; resté dans
   la première demi-page, rien ; au milieu, la ligne lue, la section (`#`, `##`) et sa place. Ouvert par la carte, il
   revient à la ligne lue et dit « Vous étiez ici … · Revenir au début » (la bande s'en va au premier défilement) ;
   texte modifié, la section retrouvée par son nom, sinon « △ Modifié depuis votre lecture : la section « … » n'y est
   plus. Vous êtes au début. » Ouvert autrement, il reste en haut et propose « Reprendre à « … » ».
5. **Le PDF** (A1541) : la page à l'écran, relevée au départ ; la dernière page retire, la première aussi quand la
   lecture était reprise ; ouvert à une page par un lien et refermé sans la quitter, il a été consulté, pas lu. Ouvert à
   son début alors qu'une page attend : « Reprendre page p sur n ». Un document ouvert depuis l'éditeur n'est pas retenu.
6. **L'accueil** : le groupe « Reprendre » avant l'Accès direct ; au téléphone une lecture et « n autres », en large
   trois ; chaque rangée dit le titre, l'endroit, « Protocole · hier » ou « △ Modifié depuis votre lecture », et se
   retire d'une croix (« Retirer « … » de Reprendre »).

**Pas encore (dit ici pour ne pas le croire fait).**

- Le protocole revient au HAUT de la ligne lue, pas à sa hauteur exacte dans l'écran (`y`, relevé mais pas rejoué).
- Les brouillons dans « Reprendre » (A1544-A1546) ; la séance d'« Apprendre » (A1552) arrive avec le lot 10.
- D'un appareil à l'autre (`user_state` clé `repr`, A1553) : au lot 8, avec les comptes ; « par X » dans « Modifié »
  ne dit que ce que l'élément porte déjà.
- L'essai de l'interface (`testReprendreUneLecture`) ne tourne que sur un Mac : non joué à l'écriture de ce lot.
