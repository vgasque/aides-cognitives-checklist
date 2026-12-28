# Lot v6.67 — Les brouillons : aucun ne se perd, un seul dans « Reprendre »

**Origine.** La suite du lot v6.66 (28/12/2026). À « y retrouver les brouillons », l'auteur : « Tous les brouillons ? », puis, sur
une règle de sept jours, « 7 jours, ça peut faire beaucoup de brouillons ». Retenu (« OK go ») : corriger d'abord ce qui se
perdait, puis **un seul** brouillon dans la carte, les autres sur une ligne.

## A1544 — Un brouillon gardé par élément, plus un par type
**Mesuré avant.** Le parc (`draftpark`) n'avait que deux places, une aide et un protocole. Une aide sans titre n'est rangée nulle
part ailleurs : en commencer une seconde, ou seulement **modifier une aide existante** plus de 2,5 s, effaçait la première sans un
mot. Autre perte, trouvée au passage : le ménage du lancement (`gcAttachments`) ne lisait pas le parc, donc **un PDF joint à une
aide sans titre était effacé** à la relance de l'app. Le déménagement « hors compte → compte » oubliait aussi le parc.

- Un enregistrement par élément : clés `dp:<id>` du store `meta` (pas de store neuf) ; en repli KV, une table dans
  `draftpark_v1`. L'ancien enregistrement est converti à la première lecture (`parkVieux`), écrit avant d'être retiré.
- `_parks` : le résumé en mémoire (nature, heure, premiers mots, fichiers cités), jamais les images. `parkRefs()` entre dans les
  trois ménages de fichiers (lancement, synchro, abandon d'un brouillon) ; parc illisible, pas de ménage.
- **Sans limite de nombre ni de durée** : c'est la seule copie. Un brouillon rouvert puis vidé est retiré, comme un vierge.
- « Créer » propose le dernier, puis « n autres brouillons sans titre ».

## A1545 — Une note, une tâche, une réponse commencée sont gardées
**Avant.** La croix, Échap, le retour système ou un toucher à côté jetaient la note de suivi en cours ; une réponse commencée dans
un PDF (A1520) ne vivait qu'en mémoire.

- `ac-eb` (par espace, `WIPE_SPACE_KEYS`, relu par `ebSan` : jeu fermé, vingt au plus) garde le texte à chaque frappe. La note
  rouverte dit « Note commencée à 6 h 31 · Repartir de zéro » ; modifiée, « Revenir au texte enregistré ».
- **« Annuler » abandonne** : c'est le seul geste qui jette. Rien n'entre dans le suivi ni dans le fil avant « Ajouter » ou « Envoyer ».
- Appareil connecté temporairement : en mémoire seulement. Registre § 3.13 mis à jour.

## A1546 — Un seul brouillon dans « Reprendre »
- **Le dernier qu'on écrivait** (`broCourant`), quelle que soit sa nature : aide ou protocole, titré ou non, note, tâche, réponse.
  Pas de règle de durée. Titré et validé, il s'en va et le précédent prend la place.
- **« 6 autres brouillons »**, une ligne sous lui, ouvre leur liste : sans titre d'abord (dits par leurs premiers mots), puis les
  textes commencés, puis ceux de la bibliothèque — les miens : Perso, écrits sur cet appareil, ou modifiés par moi en dernier.
- **Une lecture ne le chasse pas** : la limite de quatre (A1539) ne vaut que pour les lectures ; au bureau il est toujours parmi les
  trois montrés ; au téléphone la carte repliée montre l'entrée la plus récente, comme avant. Un même élément n'y est pas deux fois.
- **La croix tait** le brouillon et tous les plus anciens, jusqu'à la prochaine écriture. Elle ne supprime rien.
- Le toucher rouvre l'éditeur ; un protocole titré, à la ligne où l'on écrivait (ancre d'A1093).
- `ac-bro` retient lesquels ont été écrits ici et quand ; jamais envoyé. Écrit seulement si le contenu a changé.

**Formes écartées.** Tous les brouillons des sept derniers jours dans la carte (auteur) ; les textes écrits par l'IA, qui ont leur
place dans Suivi › « À traiter » ; un brouillon de session ; une confirmation à la fermeture d'une note (une question de plus, quand
garder suffit).

**Limites dites.** Un brouillon sans titre reste sur son appareil. Une note NEUVE posée dans un PDF s'enregistre à la fermeture du
document (A1497), pas si l'app est tuée pendant la frappe.

## A1547 — Le passage complet dit aussi ce qu'il apporte au document ouvert
Une annotation d'un collègue se dit « Une nouvelle annotation sur ce document. » (A1504) quand la relève de 45 s l'apporte. Mais au
retour au premier plan, c'est souvent le passage complet (`Sync._syncAnn`) qui l'apporte le premier : elle se dessinait sans un mot,
et la relève suivante ne la trouvait plus neuve. Le passage complet la compte de la même façon (`annNeuves`), pour le seul document
ouvert ; elle n'est dite qu'une fois. Trouvé par la CI : le croisement, au démarrage, rendait le contrôle d'A1504 rouge par
intermittence. Témoin : section A1504 d'`audit-doctrine`, rouge avant la correction. Complète A1504.

**Témoins.** `tests.html` (8 contrôles : `parkVieux`, `broTexte`, `broSan`, `ebSan`) ; `audit-doctrine`, section « A1544-A1546 »
(41 contrôles, à 1 280 et 390 px, et à 320 px en texte 130 %).
