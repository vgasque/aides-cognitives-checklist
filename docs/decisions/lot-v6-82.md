# Lot v6.82 — Les étapes d'une aide disent d'où elles viennent

Demande de l'auteur : « un suivi d'où vient chaque ligne du protocole ou de l'aide », et « mettre à jour un protocole / une aide ». Planches
validées : « Mettre à jour une aide », « D'où vient une étape ». § 2 de la conformité complété avant le code. Serveur : rien à rejouer.

## A1597 — D'où vient une étape
Feuille d'une étape (éditeur) › « ＋ D'où elle vient ». Deux origines :
- **Un passage d'un PDF** joint à l'aide : le document s'ouvre, on sélectionne. « Remplacer l'étape », « Compléter », « Nouvelle étape »
  (le document reste ouvert pour la suivante), ou « Noter la source seulement ».
- **Une ligne d'un protocole** : les protocoles que l'aide cite d'abord. Mêmes choix. La chaîne se lit d'un coup : l'étape, la ligne du
  protocole, le passage du document (`etLigne`).
- **Prendre n'écrit que les mots** (`etPose`) : importance, double contrôle, minuteur, compteur, rythme ne bougent pas.
- **En lecture, avant la session** : menu ⋯ › « Sources », une liste par bloc. Rien sur l'écran de l'aide, rien pendant une session, rien dans une
  session partagée (règle 15).
- **Un appareil resté sur une version d'avant la 6.75.1** relit une fois les sources (`_srcRelireF`, `ac-src-relu-f`), comme les protocoles (A1588).

## A1598 — Une aide se remet à jour
Deux rangées du menu ⋯ de l'éditeur, qui ne paraissent que quand elles servent, et ouvrent la revue d'A1596 (`revPorte` lit et écrit les étapes) :
- **« Un document a une nouvelle version… »** : comme pour un protocole.
- **« Le protocole a changé… »** : les étapes prises dans une ligne qui n'est plus la même. Une ligne sourcée se suit par son identifiant, même
  récrite ; une autre par son texte, puis par ressemblance. « Garder mon étape » d'une ligne partie en fait une note (`k:'note'`).

**Formes refusées.** Une pastille de source sur les étapes en lecture : l'écran de soin ne porte que le soin.

**Écart avec la planche.** Le PDF s'ouvre en plein écran au-dessus de l'éditeur, pas à côté. Une aide publiée s'enregistre au fil de l'eau comme
avant : « Terminer » (A1586) n'existe que pour les protocoles.

**Limites.** Les blocs, minuteurs et compteurs gardent une source (format A1583), rien ne permet encore de l'écrire.

**Témoins.** `tests.html`, groupe de l'atelier ; `audit-doctrine`, section « A1597-A1598 » (1 180 et 390 px). **Non vérifié** : la relecture
unique contre un vrai serveur.
