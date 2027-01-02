# Lot v6.77 — Le travail en cours suit le compte

Demande de l'auteur : commencer une mise à jour sur un appareil et la reprendre sur un autre (lève la limite écrite en A1586).
Accord : « Ok poursuis alors pour la synchronisation ».

## A1589 — Une mise à jour commencée ici se reprend là-bas (serveur à rejouer)
Une table à part, `atelier` : une ligne par protocole travaillé, lue et écrite par le compte seul, datée par le serveur, 1 Mo au plus.
Elle porte la place (document, page, ligne) et, pour un protocole publié retravaillé à part, le texte en cours avec ses sources.
- **Pourquoi pas `user_state`** (la clé `atelier` d'A1586 est retirée, rien ne l'écrivait) : sa borne est trop courte pour un protocole entier,
  et une seule ligne pour tous les travaux ferait perdre l'un en écrivant l'autre.
- **Jamais d'écrasement muet.** On n'écrit que sur la ligne qu'on a lue (`updated_at=eq.`). Changé des deux côtés, le texte le plus récent
  reste en place et l'autre va dans « Versions » ; un message le dit. Une page tournée ici ne l'emporte jamais sur un texte écrit là-bas (`c`
  et `t` d'`ac-atl-sync` : la date du texte, distincte de celle de la place ; `atlQui`, pure).
- **« Terminer » et « Repartir de la version enregistrée »** laissent une ligne `fin` (gardée 60 jours) : l'autre appareil range son
  brouillon. S'il a écrit depuis, son travail reste.
- **Un éditeur où l'on écrit n'est jamais remplacé** : la ligne attend (`w`). Laissé ouvert sans y toucher, il reprend ce qui vient d'arriver.
- **Les images et les PDF joints pendant le travail** ne sont dans aucun élément enregistré : ils montent dans l'espace Perso du compte
  (`atlEnts`), et rejoignent la bibliothèque à « Terminer ». La ligne ne porte jamais un binaire ; tant qu'une image neuve n'est pas
  confirmée, rien ne part (`atlDraftOut`).
- **Sans compte, sur un appareil temporaire, pendant une session** : rien. Serveur pas rejoué : tout reste sur l'appareil, et part plus tard.
- **Un texte commencé sans compte** reste gardé à part quand on l'emporte dans un compte (`moveLocalDataTo` ne portait pas `ac-atl`).

## A1590 — Le tableau de travail ne va pas aux lecteurs (serveur prêt, écran à venir)
Un tableau blanc sera un PDF que l'application crée, d'identifiant `tb_…`, joint au protocole. C'est un document de travail : le serveur ne
donne ni ce fichier ni ses annotations à un lecteur (`att_lisible`, `an_membre`). Écrit dans ce lot pour que le serveur ne soit à rejouer
qu'une fois.

**Formes refusées.** Un verrou « en cours de modification par… » : il bloque quand l'autre appareil est éteint. Fusionner deux textes ligne à
ligne : personne n'a relu le résultat.

**Limites.** Le travail est celui du compte : deux collègues qui mettent à jour le même protocole ont chacun le leur, comme avant. Un brouillon
d'aide ou un protocole jamais enregistré reste sur l'appareil.

**Témoins.** `tests.html`, groupe « A1589 » ; `audit-doctrine`, section « A1589 » (deux appareils, faux serveur) ; `supabase/rls-tests.sql`
§ 32 et § 33, joués sur un PostgreSQL 16 local. **Non vérifié** : deux appareils réels sur un vrai projet Supabase.
