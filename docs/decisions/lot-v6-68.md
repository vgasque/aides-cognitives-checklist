# Lot v6.68 — « Reprendre » : une séance d'« Apprendre » interrompue

**Origine.** La suite annoncée par le lot v6.66 (« une révision d'« Apprendre » interrompue »), lancée par l'auteur le 28/12/2026
(« Super poursuis »).

## A1548 — Une séance interrompue se reprend à l'exercice en cours
**Ce qu'on avait.** La séance ne vivait qu'en mémoire (`_ap`). L'app relancée — l'iPhone la ferme souvent en arrière-plan —, elle
repartait de zéro ; les questions écrites par une IA étaient perdues, et à redemander.

- **Gardée à chaque geste** (`apprRunGarde`, `ac-appr-run`, par espace, `WIPE_SPACE_KEYS`) : **une** séance, la dernière. Un exercice
  tiré du texte n'est gardé que par son identifiant et refait depuis l'élément ; une question ou un cas écrits par une IA le sont en
  entier ; avec les réponses, frappe en cours comprise, et la relecture reçue. Une nouvelle séance ne prend la place de l'ancienne
  qu'une fois commencée.
- **Proposée à deux endroits** : dans la carte « Reprendre » de l'accueil (« Sepsis, première heure · exercice 3 sur 6 · Révision »),
  à son rang d'heure, et en tête d'« Apprendre ». Elle rouvre le même exercice.
- **« Arrêter » interrompt**, il n'abandonne plus ; la croix abandonne. Les réponses déjà jugées restent dans les résultats dans les
  deux cas, comme avant.
- **Commencée seulement** (`apprRunVaut`) : ouverte sans rien répondre, elle n'a rien à reprendre — sauf ce qu'une IA a écrit. Un cas
  dont la correction est montrée est fini (A1038). Sept jours, comme une lecture. Un cas de la semaine repris depuis sa rangée
  retrouve aussi la réponse commencée ; la semaine passée, il reste à reprendre mais ne coche plus la semaine en cours.
- **Le texte a changé** : la séance n'est plus proposée. La corriger contre un texte périmé serait faux, et les identifiants des
  exercices d'un protocole suivent la place des lignes.
- **Se tait** en session, sur un appareil temporaire (rien n'y est écrit) et quand la révision est éteinte (A865).
- **Relue sans confiance** (`apprRunIn`) : jeux fermés, longueurs bornées ; une correction affichée est refaite, la relecture d'une IA
  est recontrôlée contre le texte (`iaRelire`).

Complète A853, A907 et A1539. Registre § 3.13. Rien n'est envoyé.

**Formes écartées.** Plusieurs séances en attente (une seule suffit, et la carte resterait courte) ; rouvrir d'office la séance en
arrivant sur « Apprendre » après une relance (un saut que personne n'a demandé) ; une notification.

**Témoins.** `tests.html` (7 contrôles : `apprRunOut`, `apprRunIn`, `apprRunVaut`) ; `audit-doctrine`, section « A1548 » (27 contrôles,
avec de vrais rechargements, à 1 280 et 390 px, et à 320 px en texte 130 %).
