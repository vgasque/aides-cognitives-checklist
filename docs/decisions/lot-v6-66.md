# Lot v6.66 — « Reprendre » : l'accueil ramène à la lecture laissée au milieu

**Origine.** Question de l'auteur (27/12/2026) : « comment ferais-tu un “reprendre où on en était” ? ». Quatre planches
dessinées, puis « Ok ». Ce lot est le premier : les **protocoles** et les **PDF**, **sur l'appareil**, sans serveur. Les
brouillons, une révision d'« Apprendre » interrompue et la reprise d'un appareil à l'autre sont des lots suivants.

## A1539 — La carte « Reprendre » de l'accueil
**Ce qu'on avait.** « Ouvertes récemment » dit ce qu'on a ouvert, pas où l'on s'était arrêté : le protocole repartait du
haut, le PDF de sa première page.

- **Une lecture arrêtée au milieu** entre dans la carte. Restée en haut (moins d'un demi-écran) ou allée au bout, elle n'a
  rien à reprendre. Quatre places au plus, sept jours, une entrée par élément.
- **La carte** (`reprHtml`) : le titre, l'endroit (« à « Antibiothérapie » », « page 12 sur 48 »), la nature et l'heure. Au
  téléphone et sur tablette debout, la plus récente, puis « n autres » ; au bureau, trois côte à côte, puis « tout
  voir · 4 ». La croix retire l'entrée, jamais l'élément.
- **Sa place : avant l'Accès direct**, comme sur la planche. L'auteur ne l'a pas tranchée séparément ; elle se change en
  déplaçant un appel dans `renderHomeList`. Un protocole montré dans la carte n'est pas redit dans « Ouvertes récemment »
  (même règle qu'A936).
- **Une aide n'y entre jamais** : devant un patient, on commence par le début. Un PDF joint à une aide, si.
- **Elle se tait** (`reprTait`) dès qu'une session est vive, et sur un appareil temporaire, où rien n'est écrit non plus. Sans
  rien à reprendre, elle n'existe pas.
- **Ce qui est gardé** : `ac-repr`, par espace, dans `WIPE_SPACE_KEYS`, relu par `reprSan` (jeu fermé, bornes, identifiants
  hérités refusés). Identifiant, ligne ou page, titre de la section, heure, empreinte du texte (`protoSig`). Aucun extrait,
  aucun envoi : registre § 3.13.

## A1540 — Un protocole se rouvre à la ligne lue, et le dit
- Relevé (`reprRelever`) au départ de la lecture et quand l'app passe en arrière-plan : la première ligne de source visible
  sous l'en-tête ET sous la carte collée du sommaire (`reprHaut`), et sa hauteur. Le repère est celui d'A1093. Le détour par
  l'éditeur n'est pas un départ : il garde sa place par A1093.
- **Ouvert par la carte** : la même ligne, juste sous « Vous étiez ici hier · Revenir au début ». Le bandeau est posé SUR la
  page : dans le flux, il aurait déplacé le texte en paraissant et en partant. Il s'en va après 160 px de lecture.
- **Ouvert autrement** (recherche, liste, lien) : en haut, comme avant, avec une ligne « Reprendre à « … » ↓ ». Jamais de saut
  non demandé.
- **Le texte a changé** : la carte dit « △ Modifié par … depuis votre lecture » et ramène au titre de la section, retrouvé par
  son nom. Si la section n'y est plus, le protocole s'ouvre au début et le dit.

## A1541 — Un PDF se rouvre à sa page
- Relevé (`reprPdf`) à la fermeture et au passage en arrière-plan : la page au centre de l'écran. La dernière page atteinte
  vaut lecture finie.
- **Consulter n'est pas lire** : ouvert à une page par un résultat de recherche ou un lien, et refermé sans l'avoir quittée,
  un PDF n'entre pas dans la carte.
- Ouvert autrement, il reste à sa première page et propose « Reprendre page 12 sur 48 ↓ » au-dessus d'elle.
- Le zoom n'est pas retenu.

**Formes écartées.** Rouvrir d'office au dernier endroit (un saut que personne n'a demandé) ; une notification ou une relance ;
une reprise pour les aides ; retenir le compte et le nom du lecteur.

**Limite dite.** Chercher une ligne au milieu d'un protocole puis repartir se lit comme une lecture arrêtée : la carte la
propose. À revoir à l'usage.

**Témoins.** `tests.html` (8 contrôles : `reprSan`, `reprQuand`, `reprOu`) ; `audit-doctrine`, section « A1539-A1541 » (53
contrôles, à 1 280 et 390 px, et à 320 px en texte 130 %).
