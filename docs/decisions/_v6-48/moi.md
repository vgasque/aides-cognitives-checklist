# Lot v6.48 — chantier « moi » : Moi, Suivi, Apprendre, Administration, la voix des messages

**Origine.** Audit d'interface de la v6.47 (territoire « Moi » : Moi, Suivi, Apprendre, Veille et IA, Administration,
fenêtres associées), constats M1-M4, M6-M15 et D11. M5 (la croix « × ») relève du chantier « signes », pas d'ici.
Mesures faites sous Playwright (Chromium) à 390 × 844, 820 × 1 180 et 1 440 × 900, clair et sombre, sondes jetables
`.moi-sonde*.mjs`.

## A1394 — Une séance d'« Apprendre » : la question au corps d'une étape forte, le titre de la page se tait

**Constat M1** (mesuré) : la question d'une séance était le plus petit texte utile de l'écran (13,5 px), sous le titre
« Suivi » et le segmenté ; la question commençait à 235 px du haut au téléphone.

**Décision.** En séance (`_ap.v==='run'`), la page porte `.sv-run` (`apprRunSync`) : le grand titre, le sous-titre et le
segmenté `.sv-lieu` ne se dessinent pas. En tête : « Arrêter » et le compte `i / n` (`.ap-num`, chiffres tabulaires),
une barre de progression en segments (`.ap-prog`, `role="progressbar"`), le nom de l'élément en petit (`.ap-el`), puis la
question à `--t-step-l` (21 px, 700). Le terme d'une question « en face » (`.ap-fq`) reste au corps d'une étape
(`--t-step`) : il tient dans sa demi-colonne. Le champ à 44 px, le bouton seul du pied pleine largeur à 56 px.
**Mesure après** : question à 21 px, haut de la question à 157 / 162 / 181 px (390 / 820 / 1 440).
Amende A866 (dessin de la séance). Noms : `apprRunSync`, `.sv-run`, `.ap-run`, `.ap-top`, `.ap-num`, `.ap-prog`, `.ap-el`.

## A1395 — « Moi » au bureau en deux volets

**Constat M2** (mesuré) : au bureau, « Moi » était la page du téléphone étirée — 441 px entre « Thème » et son
segmenté, et un aller-retour par la racine pour chaque section.

**Décision.** À partir de 1 200 px de mise en page (hors `zw1200`), dans la bibliothèque, hors fenêtre « Moi » d'une
aide et hors appareil temporaire (`meDeux`) : une colonne de 300 px porte la racine (`#meNav`, rangées de `meRootHtml`,
la courante marquée `.me-on` et `aria-current`), l'autre (580 px au plus) la section ouverte, titrée (`.me-h`). La
section par défaut est « Compte » si l'on est connecté, sinon « Affichage » (`meDefaut`). Le retour système ne compte
pas la section comme un niveau (`meNiv`) ; une sous-page de « Veille et IA » en reste un. Sous 1 200 px, le parcours
racine › page d'A880/A886 est INCHANGÉ (téléphone et tablette). Franchir le palier redessine (`syncZoomWidth`).
**Mesure après** : 1 440 — deux volets, page de 912 px, écart libellé → commande 14 px (au lieu de 441) ; 820 — racine
seule, page de 511 px, comme avant.
Amende A880 et A886 (« Moi » en racine et pages partout) pour le bureau seulement. Noms : `meDeux`, `meDefaut`, `meNiv`,
`meNavPaint`, `#meNav`, `.me-2`, `.me-2p`, `.me-l`, `.me-r`, `.me-h`, `.me-on`.

## A1396 — « Affichage et alarmes » en une carte groupée

**Constat M4** : chaque réglage dans sa carte, une note et un « En savoir plus » entre deux.
**Décision.** Thème, Taille du texte et Couleur d'accent dans une seule carte à filets (`.set-grp`), une note dessous
(« La taille s'applique à toute l'application. ») et un seul « En savoir plus » qui réunit les explications ; « Plus de
réglages » aussi en une carte. **Mesure après** : rangée de 56 px, écart libellé → commande 14 px au bureau.
Noms : `.set-grp`, `accountPrefsHtml`.

## A1397 — « Synchroniser entre vos appareils » est un interrupteur

**Constat M7** : un bouton « Non » à pastille, seul réglage oui/non de l'application dessiné autrement.
**Décision.** `swHtml` (`.tg-sw`, `role="switch"`), étiqueté par son libellé (`aria-labelledby`). `.ss-tog` et
`.ss-dot` purgées (zéro émission, vérifié). Témoin : la chaîne de `sessSyncPrefHtml` porte `tg-sw` et plus `ss-tog`.

## A1398 — « À faire » : le type en sur-titre, la tâche en titre

**Constat M6** : type et tâche partageaient le même titre gras, trois lignes à lire.
**Décision.** Dans « À faire » (`o.af`), une tâche qui a un texte : le type en sur-titre (`.su-ty`, 12/700, gris), le
texte en titre sur trois lignes au plus (`.su-l3`) ; type « autre » sans sur-titre. La coche et le crayon s'alignent
sur la première ligne du titre. `suiviTaskTete` tirée de `suiviTaskLabel`. Prolonge A1116.
**Mesure après** : « À revoir » au-dessus, la tâche en trois lignes, rangée de 127 px (390) et 108 px (1 440).

## A1399 — « Veille et IA » dit ce que fait chaque réglage, sans mot d'informaticien

**Constat M11** : MeSH, nom de modèle, consignes « D'origine » en liste, interrupteurs sans effet dit.
**Décision.** Chaque tâche d'IA dit son effet en une ligne (`IA_TASKS[].fait`) ; « termes MeSH » devient « mots-clés de
recherche » ; les consignes deviennent une rangée qui mène à leur page (`_iaPg='cons'`, `iaConsListHtml`, valeur
`iaConsVal`) ; une voie branchée dit « branchée » ou « modèle à choisir », le nom du modèle reste dans l'écran de la clé
(la fenêtre d'envoi nomme toujours le fournisseur, A874). « Vos demandes partent chez… » sous le groupe « Avec votre
IA ». Les libellés d'Administration › IA ne sont pas touchés (PARTIEL).

## A1400 — La rangée d'une parution : « Écarter » se tait

**Constat M10** : « Écarter » seul mot en bleu d'action, trois dessins de commande.
**Décision.** `.vl-acts .linkbtn` à droite, en gris (`--ink-2`), 40 px de haut ; `.vl-acts .btn.sm` sans ombre.
Applique A946 (Lu · À confronter · Écarter).

## A1401 — Les membres d'une bibliothèque en liste groupée

**Constat M8** : cartes bordées avec un menu déroulant du système dans chacune.
**Décision.** `#membersModal .mem-list` en carte à filets, rangée de 52 px, e-mail 15/600 coupé en « … », le rôle en
valeur grise et un chevron dessiné (`.mem-sel::after`) sous un `<select>` transparent (16 px au doigt, règle 9) ; le
badge de lecture seule devient une valeur. Non mesuré à l'écran (compte et bibliothèque partagée requis).

## A1402 — La page « Compte » : une rangée « Synchroniser maintenant », « Se déconnecter » à part

**Constat M12** : deux boutons jumeaux pleine largeur.
**Décision.** La carte d'identité porte une rangée « Synchroniser maintenant » (bleu d'action, l'heure du dernier
passage en valeur, `syncQuand`, `#authSyncT`) ; « Se déconnecter » est une rangée centrée dans sa propre carte, 20 px
plus bas (`.acct-outg`). `.acct-acts` purgée. Prolonge A1293 (rangées). Non mesuré à l'écran (compte requis).

## A1403 — « Supprimer » d'une tâche loin des deux autres, sans cadre

**Constat M13** : bouton cerclé de rouge à 10 px d'« Annuler ».
**Décision.** `#suiviEdFoot>.btn.danger` poussé à gauche (`margin-right:auto`), sans cadre ni fond, texte `--crit` à
13,5 px. **Mesure après** : fond et bord transparents, texte rouge, 13,5 px.

## A1404 — Les fenêtres du territoire à leur largeur

**Constat M15** : 720 px pour presque toutes, la règle `.ai-modal.page .ai-card` l'emportant sur `.dlg-480`.
**Décision.** Au-delà de 780 px : tâche de suivi, réglages de l'IA, membres, corbeille et écran de la clé à
`--dlg-std` (480), corbeille vide à `--dlg-confirm` (420, classe `vide` posée par `renderTrash`) ; la date d'une tâche
à 200 px. **Mesure après** : tâche 480 px, corbeille vide 420 px (1 440) ; pleine largeur au téléphone, inchangé.

## A1405 — Un réglage que le serveur n'a pas encore : dit en mots d'établissement

**Constat M9** : « Rejouez supabase/schema.sql (v5.113) » à la place du réglage.
**Décision.** `admSchema` dessine un état vide (`.adm-emp`) : « Pas encore disponible sur ce serveur », « Il arrive avec
une mise à jour du serveur de l'établissement. La personne qui l'héberge sait la faire. » ; l'instruction technique
derrière « Voir la marche à suivre ». **Mesure après** : 23 mots visibles, aucun chemin de fichier hors du repli.
Amende la présentation d'A494-A495.

## A1406 — « Quotas et corbeille » : cinq nombres, pas un pavé

**Constat M14** : 289 mots à lire pour cinq nombres, champs gris d'aspect désactivé.
**Décision.** Une phrase d'introduction ; une rangée par quota, le libellé et « le plus rempli : n · défaut d »
(`quotaLigne`, pure) à gauche, un champ blanc bordé de 96 px à droite (`.adm-qin`) ; les bornes ne se disent qu'après une
saisie hors limites (`_adm.qtHors`) ; définitions et explications derrière « En savoir plus » ; la corbeille sur le même
dessin. Le repère complet reste en `title` (`quotaRepere`, testée). **Après** : environ 55 mots visibles, compté sur le
gabarit (non mesuré à l'écran : compte administrateur requis). Amende la présentation d'A688.

## A1407 — « Bibliothèques » et « Confirmer » ne se coupent plus

**Constat M3** : « Biblio-thèques » coupé au téléphone, la valeur « Perso et n partagées » prenant 133 px ; « Confirmer »
coupé dans le segmenté des règles au bureau.
**Décision.** La valeur dit « n partagée(s) » ; `.me-v` cède sa largeur (`flex:0 100 auto`) avant le libellé ; au-delà
de 900 px, `.adm-tseg` à sa largeur naturelle et ses boutons sans césure. Complète A1114, A1126.

## A1408 — La voix des messages : le soignant, pas le logiciel

**Constat D11** : près d'un message sur deux en avertissement, et beaucoup parlent du logiciel (« navigateur »,
« stockage saturé », « JSON abîmé », « rejouer schema.sql », « l'app »).
**Décision.** Trois familles : la panne ou la perte garde « ⚠ » ; la consigne de saisie (un plafond, « au plus »,
« d'abord ») n'en porte aucun ; l'accusé est court. Une idée par phrase, deux-points plutôt que tiret long ou
parenthèse. « Stockage saturé » → « Plus de place sur cet appareil » ; « navigateur » → « cet appareil » ; « l'app » →
« l'application » (partout dans le texte affiché) ; « JSON » et « cloud » quittent les messages ; les deux messages
« administrateur : rejouer schema.sql » disent « le serveur de l'établissement doit être mis à jour ». Une quarantaine
de messages réécrits (notifications, bandeau de stockage de secours, alarmes, code à viser, import).
**Garde-fou** : `check-typo` § 4 — mots refusés dans le texte d'un `toast(`, `confirmDlg(` ou `announce(` ; « ⚠ »
refusé sur une consigne ; les messages de plus de 16 mots ne peuvent que diminuer (cliquet `MSG_LONGS` = 51). Vérifié
capable d'échouer (« navigateur » réintroduit → rouge).
**Formes écartées** : limite stricte de 16 mots tout de suite (51 messages à réécrire, dont des refus du serveur qui
portent leur cause : chantier à part, le cliquet le tient).
