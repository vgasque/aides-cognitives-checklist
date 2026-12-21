# Lot v6.61 — La relève du document ouvert, et la deuxième passe d'audit des annotations

Demandé par l'auteur le 21/12/2026. À la question « annotations en temps réel, oui ou non ? », l'avis donné fut : pas
de vrai direct (un trait qui apparaît chez l'autre pendant qu'il le dessine), mais une relève du document ouvert ; réponse
de l'auteur : « Oui très bien on fait ça ». Puis : « refais une 2ᵉ passe d'audit pour vérifier la robustesse […] en
utilisation courante intensive sur tous les appareils, si ça survit à des zooms intempestifs, claviers, etc., et que tu
n'as pas fait de régression, notamment de design ».

## A1504 — La relève du document ouvert

**Le constat.** Les annotations ne voyageaient qu'au passage complet de la synchronisation : à l'ouverture de l'app, au
retour au premier plan, après la modification d'une aide ou d'un protocole. Un trait posé ne déclenchait aucun envoi ;
un PDF lu pendant qu'un collègue l'annotait ne recevait rien tant qu'on ne quittait pas l'app.

**La règle.** Tant qu'un document est ouvert :
- il est **relevé** à l'ouverture, puis toutes les `ANN_RELEVE_MS` (45 s), **app au premier plan seulement** (une page
  masquée ne demande rien ; au retour, le passage complet repart de lui-même) ; la demande est filtrée sur ce seul
  document (`Sync._annDoc`), à partir de ce que le passage complet a déjà tiré (son curseur), puis de la dernière relève ;
- un geste fait ici (trait, annuler, rétablir…) **part `ANN_PART_MS` (3 s) après le dernier** (`annPartSoon`) : une
  rafale de trente traits fait un seul envoi ; fermer le document avant le départ envoie ce qui attend ;
- ce qui arrive passe par la même fusion que le passage complet (`annFusion`, `annAppliquer`) : jamais sous un geste en
  cours, jamais pendant une session (règle 11) ;
- une annotation ou une réponse **d'un autre compte, inconnue jusque-là**, se dit en une ligne de fond (`annNeuves`,
  `annNeuvesTxt` : « Une nouvelle annotation sur ce document. », « 2 nouvelles réponses… », « … et une réponse… ») ;
  une modification, une suppression, ou ce qui vient de mes autres appareils se montre sans un mot ;
- une seule relève à la fois (`pa.rel`) ; hors ligne, sans compte, serveur pas à jour : rien.

L'envoi de la partie commune a été sorti du passage complet (`Sync._annPush`), sans changement de comportement.

**Pourquoi pas le direct.** On annote un protocole pour l'équipe et on le relit plus tard ; personne ne co-annote la
même page à la même seconde, et jamais en session. Le direct aurait demandé une connexion tenue (batterie, charge du
serveur), la gestion des conflits pendant un tracé, une seconde voie vers le serveur à maintenir à côté de la synchro, et
une ligne de plus au registre — pour un gain presque jamais visible. **Forme écartée** (par l'auteur, sur cet avis) :
le canal temps réel de Supabase.

**Registre.** § 3.12 de `docs/deploiement-et-conformite.md`, écrit avant le code : mêmes lignes, mêmes destinataires,
seule la fréquence change ; rien en arrière-plan, aucune trace des lectures. Rien à rejouer sur le serveur.

## A1505 — La deuxième passe d'audit : ce qu'elle a trouvé, et ce qui a tenu

**Mesuré et tenu** (sonde jetable, Chromium, compte simulé, réseau bouchonné) : une relève pendant un trait (le trait
continue, l'arrivée est dessinée au lever) ; trente traits rapides (un envoi, tout soldé) ; réseau lent de 3 s et dix
relèves demandées (une seule part) ; erreur 500 du serveur (rien ne casse, aucun mot, la relève reste armée) ; hors ligne
(rien n'est demandé, de retour la suivante reçoit et le dit) ; une relève au milieu de douze zooms (l'arrivée posée à sa
place, écart < 0,01 px) ; clavier ouvert (fenêtre ramenée à 430 px de haut) pendant qu'une réponse arrive (le champ
reste visible, focalisé, son texte gardé) ; annuler part comme un geste ; vingt ouvertures-fermetures (une seule relève
armée). Les sections d'audit des lots précédents (A1487-A1503 : zooms en rafale, 500 annuler/rétablir, images, notes,
synchro) passent toutes.

**Trouvé et corrigé :**
1. **Une réponse qui arrive pendant qu'on écrit la sienne fermait le clavier.** Le fil d'une note était réécrit en
   entier, le champ « Répondre… » compris : recréé puis refocalisé par programme, ce qu'iOS ne fait pas hors d'un geste
   — le clavier se fermait au milieu d'une phrase, et le curseur revenait à la fin. Avec la relève, c'est précisément le
   cas d'usage (deux collègues qui se répondent). Le champ qui a le focus **reste en place** ; seuls la tête et le fil
   sont refaits autour de lui (`annNotePeins`, `reste`).
2. **Une réponse perdue sans un mot.** Une note supprimée par son autrice pendant qu'on y répondait se fermait, et le
   texte tapé disparaissait. Le fil se ferme toujours (on ne répond pas à une note qui n'existe plus), mais la perte est
   dite : « Cette note a été supprimée : votre réponse n'est pas partie. » (`annRepaint`).

**Design.** Aucune règle de style n'a changé dans ce lot : la ligne d'arrivée est la notification existante (`toast`,
qui ne prend pas le pointeur : elle ne gêne pas un trait sous elle). Garde-fous et références visuelles inchangés.

**Non vérifié ici.** Safari et un vrai iPhone ou iPad (le clavier gardé au point 1 se vérifie sur l'appareil), le
stylet. Témoins : sections A1504 et A1505 d'`audit-doctrine`, toutes deux vérifiées capables d'échouer ; tests
`annNeuves`, `annNeuvesTxt`.
