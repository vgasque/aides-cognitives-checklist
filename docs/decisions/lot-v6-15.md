# Lot v6.15 — La corbeille : une suppression se reprend pendant 30 jours

**Origine.** Demande de l'auteur (06/12/2026) : « rajoute corbeille quand on supprime protocoles/aides etc avec
suppression automatique au bout de 30j car je pense avoir perdu des protocoles en supprimant des copies après
duplication ». L'avant/après lui a été montré sur planche avant toute publication.

## Ce qui a été vérifié d'abord : supprimer une copie ne touche pas l'original

Relu en entier (copie, suppression, synchro, fichiers) et rejoué sans compte : `dupToPerso` donne à la copie un
identifiant neuf ; les documents, vidéos et images qu'elle partage avec un original du même espace restent tant qu'un
élément vivant les cite (`attPlan`, `attCiteIds`, `vues` de `_syncImages`, `attDelSur`) ; aucune cascade du serveur ne
part d'une ligne d'aide ou de protocole. Avec un compte, cela n'a été vérifié qu'à la lecture du code, pas contre un
vrai serveur.

**Le piège trouvé est à l'écran, pas dans les données.** Après « Dupliquer dans Perso », on RESTAIT sur l'original (SPEC
§ 4), en lecture comme dans l'éditeur ; l'accusé disait « Copie créée », et la question de suppression
(« Supprimer ce protocole définitivement ? ») ne nommait pas l'élément. « Supprimer » juste après une duplication
efface donc l'original. C'est l'explication la plus probable de la perte rapportée, sans preuve directe.

**Ce qui se récupère.** Avec un compte, la ligne supprimée reste sur le serveur avec son texte (`deleted_at` posé,
`data` intact) : elle se reprend dans l'éditeur SQL (`update … set deleted_at = null, updated_at = now() where id = …`),
et, depuis ce lot, d'elle-même par la corbeille si elle a moins de 30 jours. Sans compte, la suppression était dure :
rien à reprendre.

## A1170 — La corbeille

**Constat.** Supprimer posait une tombe (`deletedAt`) que l'appareil effaçait dès qu'elle était envoyée — ou tout de
suite, sans compte. Rien ne se reprenait depuis l'application ; les écrans le disaient (« définitivement »,
« irréversible »).

**Décision.**
- **La tombe reste sur l'appareil pendant 30 jours**, avec son contenu, ses images et ses fichiers : c'est la corbeille.
  Aucun champ ni store nouveau — « dans la corbeille » = `deletedAt` daté de moins de 30 jours (`trashIn`, PURE ;
  durée : `trashDays()`, cf. « La durée se règle »). Sans compte aussi (la tombe n'est alors pas « à envoyer »).
- **Qui garde une tombe** (`trashKeeps`) : celui qui peut modifier l'élément — Perso, ou une bibliothèque où l'on est
  éditeur ou administrateur. Jamais un lecteur, jamais un appareil temporaire (A647 : il ne garde rien ; ce qu'il
  supprime se retrouve dans la corbeille des appareils du compte).
- **Elle suit d'un appareil à l'autre.** Au tirage, une suppression de moins de 30 jours dans un espace où j'écris est
  demandée EN ENTIER (`corb` dans `_pullTable` ; `library_id` joint la page légère pour ne rien rapatrier qu'un lecteur
  ne garderait pas) et rangée en tombe. Le repêchage (`pullMissedIds(rows,byId,corb)`) ramène aussi les suppressions
  que l'appareil n'a jamais vues : **ce qui a été supprimé avant ce lot, depuis moins de 30 jours, remonte de lui-même.**
- **Restaurer** (`trashRestore`) : la tombe repasse par `migrate`/`migrateProtocol` (règle 5), perd sa date de
  suppression et s'enregistre comme toute modification. Sans question (le geste se défait en supprimant de nouveau).
  Une bibliothèque où l'on ne peut plus écrire : l'élément revient dans Perso, et l'accusé le dit.
- **Supprimer définitivement** (`trashErase`, un élément ou « Vider la corbeille… », confirmés) : la tombe est vidée
  de son contenu et datée `TRASH_GONE` (1 ms après l'époque) — hors fenêtre sur chaque appareil et pour toute version
  de l'app ; elle part au serveur comme une suppression ordinaire, qui n'en garde donc plus le texte.
- **Au bout de 30 jours**, chaque appareil retire SA copie (`trashPurge`, au chargement et à chaque synchro) **sans rien
  envoyer** ; le serveur vide lui-même le contenu des lignes supprimées depuis plus de 30 jours (`trash_purge`,
  appelée une fois par lancement). Les fichiers suivent par les ménages existants.
- **Les fichiers d'un élément de la corbeille restent** : documents et vidéos par les règles d'avant (une tombe cite,
  A768) ; les images en fichiers par leurs chemins comptés « vus » dans `_syncImages` (une lecture du disque qui
  échoue : pas de ménage ce passage-ci) ; la garde des suppressions distantes (`gardes`) les compte vivants ; côté
  serveur, `att_cite` tient pour « cité » ce qu'un élément supprimé depuis moins de 30 jours cite (l'administrateur ne
  peut pas supprimer un fichier sous une restauration possible, A771). Rien n'est TÉLÉCHARGÉ pour un élément de la
  corbeille : il reçoit ses fichiers une fois restauré.
- **La note personnelle d'une aide** ne part plus à la suppression mais quand la tombe quitte l'appareil : elle revient
  avec une aide restaurée (chez qui garde la tombe).
- **L'écran.** Moi › Données : « Corbeille · n » (absent d'un appareil temporaire). La fenêtre `#trashModal` reprend le
  dessin des « Versions précédentes » (`.vers-row`, aucun style nouveau) : titre, « Protocole · Perso · supprimé hier ·
  effacé dans 29 jours », « Restaurer », « Supprimer… », et « Vider la corbeille… » au pied.
- **Les mots de la suppression.** La question NOMME l'élément (« Supprimer « Intubation (copie) » ? ») et annonce la
  corbeille ; « définitivement » et « irréversible » ne se disent plus que pour ce qui l'est (la corbeille elle-même).
  L'accusé dit « Supprimé — dans la corbeille pour 30 jours (Moi › Données) ». La suppression en lot garde sa liste et sa case
  « J'ai lu cette liste » (décision antérieure de l'auteur).

- **« Dupliquer dans Perso » mène à la copie** (demande de l'auteur, sur l'avant/après : « quand on duplique amène
  directement sur la copie dupliquée » — renverse SPEC § 4 sur ce point). Depuis la lecture, la copie s'ouvre en
  lecture ; depuis un éditeur, la frappe en cours de l'original est écrite (`edFlush`), puis la copie s'ouvre dans
  l'éditeur. L'accusé dit « ✓ Vous êtes sur la copie, dans « Perso » (Brouillon) ». Une exception, règle 11 : pendant
  une session sur l'aide, on reste sur l'original, et l'accusé le dit.
- **La durée se règle** (demande de l'auteur) : Administration › Règles › « Quotas et corbeille » (la sixième rangée
  d'A1016, renommée ; elle dit « · corbeille 30 j »), de 1 à 365 jours, 30 par défaut, pour toute l'application. Même
  geste que les quotas (la saisie demande, « Confirmer » applique) ; la demande dit ce que raccourcir efface. Côté
  serveur, une cinquième clé `trash` dans `app_settings.quotas`, écrite par `set_quotas` (bornes propres), lue par
  `trash_days()` — la source de `att_cite` et de `trash_purge`. Côté app, `trashDaysFetch` la lit par `get_quotas` à
  chaque synchro, avant le tirage, et la garde par espace (`ac-trash-days`, dans `WIPE_SPACE_KEYS`) ;
  `trashDaysNorm` (PURE) rend 30 pour toute valeur absente ou hors bornes — sans compte, ou devant un serveur
  d'avant ce lot, la corbeille dure 30 jours. Tous les textes disent la durée en vigueur (`trashJ`). Un appareil qui
  n'a pas encore lu la nouvelle durée applique l'ancienne jusqu'à sa prochaine synchro : s'il garde plus longtemps
  que le serveur, « Restaurer » renvoie l'élément entier.

**Trois règles de synchro, chacune née d'un cas mesuré** (`audit-doctrine`, section « Corbeille », deux appareils
devant un faux serveur) :
1. **Une tombe locale déjà envoyée n'a rien à dire** : la ligne VIVANTE du serveur gagne toujours sur elle, quelle que
   soit l'horloge (`_pullTable`, `pullMissedIds`). Sans cela, un appareil à l'horloge en avance n'aurait jamais vu une
   restauration faite ailleurs.
2. **L'expiration n'envoie rien.** Si chaque appareil poussait une tombe vidée à 30 jours, un appareil qui n'a pas vu
   une restauration (règle 1 en défaut, horloge fausse) effacerait pour tous ce qu'un autre vient de reprendre. Seul un
   GESTE (« Supprimer définitivement ») envoie.
3. **Un élément restauré ici ne se fait pas re-supprimer par la suppression même qu'il annule** : la ligne supprimée
   repasse au tirage, qui précède l'envoi. Le drapeau LOCAL `undel` (la date de la suppression annulée, retiré de la
   ligne envoyée comme `dirty`) la reconnaît. Vu capable d'échouer : garde retirée → deux contrôles rouges.

**Ce que ce lot ne fait pas.**
- **Les comptes rendus de session d'une aide supprimée partent avec elle, sans corbeille** (inchangé : A660, et la
  doctrine de `selDelete` — un historique ne renvoie pas à une aide absente). La question et la fenêtre le disent.
- **Supprimer une bibliothèque entière** (`lib_delete`, A720) reste définitif : le serveur efface les lignes en cascade.
- Catégories, collections, notes de suivi et sessions n'ont pas de corbeille.
- Chez un LECTEUR d'une bibliothèque, la note personnelle attachée à une aide supprimée est effacée comme avant (il ne
  garde pas la tombe) ; elle ne revient pas si un éditeur restaure l'aide.

**Formes écartées.**
- *Un store « corbeille » séparé* : il aurait fallu y déplacer l'élément, ses versions et ses références de fichiers,
  et inventer sa synchro. La tombe existait déjà, avec son contenu, sur l'appareil comme sur le serveur.
- *Pousser l'expiration depuis chaque appareil* : voir la règle 2.
- *Garder la tombe chez un lecteur* : il ne peut pas restaurer.
- *Un bouton « Annuler » dans l'accusé de suppression* : les notifications ne portent pas de bouton (aucune ne le
  fait) ; la corbeille est à deux touchers.
- *Rester sur l'original après « Dupliquer », en le disant dans l'accusé* (première forme de ce lot) : refusée par
  l'auteur sur l'avant/après.
- *Une durée par bibliothèque, ou par appareil* : le serveur vide ses lignes à UNE échéance ; deux durées feraient
  promettre à un écran ce que le serveur a déjà effacé.

**Serveur à rejouer** (`supabase/schema.sql`) : `trash_days()` et `trash_purge()` (nouvelles), `att_cite` (fenêtre de
la corbeille), `quotas()` et `set_quotas` (clé `trash`). Sans lui, tout fonctionne à 30 jours ; le vidage des lignes
n'a pas lieu (l'appel échoue en silence) et Administration dit de rejouer le schéma pour régler la durée.
⚠ **Au premier appel, tout ce qui a été supprimé AVANT ce lot depuis plus de 30 jours perd son contenu** : reprendre
d'abord, dans l'éditeur SQL, ce qu'on veut garder. Non vérifié sur un projet Supabase (syntaxe gardée par `check-sql`,
témoin `rls-tests.sql` 22.5 écrit, non exécuté ici).

**Registre RGPD** (`docs/deploiement-et-conformite.md` § 3, « Durée de conservation ») : une aide ou un protocole
supprimé est conservé le temps de la corbeille — 30 jours par défaut, réglable de 1 à 365 — (appareils qui peuvent le modifier, et serveur), puis son contenu est effacé ; avant ce
lot, la ligne supprimée gardait son contenu sur le serveur sans limite de durée.

**Garde-fous.** `tests.html` (`trashIn`, `trashRowIn`, `trashLeft`, `trashQuand`, `pullMissedIds` à trois arguments) ;
`trashDaysNorm` ; `audit-doctrine` section « Corbeille · A1170 » (14 contrôles : sans compte, « Dupliquer » qui mène à
la copie, puis deux appareils, puis un serveur qui dit 3 jours) ; `audit-a11y`
(« corbeille ») ; `rls-tests.sql` 22.5. WebKit n'était pas installé sur le poste de ce lot : tests et audits joués sur
Chromium seulement.
