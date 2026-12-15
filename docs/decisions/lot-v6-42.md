# Lot v6.42 — Créer une aide avec l'IA branchée : écrire, puis relire d'office (A1281-A1284)

**Origine.** Deuxième des trois lots de la demande de l'auteur du 15/12/2026 (lot v6.41, origine). Planches 1 et 3 de
l'artefact « Créer des aides avec l'IA : planches » ; décisions de l'auteur sur la planche 5 : la revue sur un écran à
part, la relecture **d'office** quand l'IA est branchée, les PDF envoyés **entiers**. Le copier-coller du lot v6.41 reste
la voie sans IA branchée, et le repli de toute panne.

**Serveur.** Aucun schéma à rejouer. La fonction `ia` est **à redéployer** : elle gagne les tâches `aide` et `revue`
(A1284). Ses témoins sont dans `scripts/fn/ia.test.mjs` (`npm run test:fn`).

## A1281 — La feuille « Avec votre IA » : des sources, une consigne, une destination

**Décision.** Quand l'IA est branchée (`iaSrvOn()`), « Créer » montre en tête « Créer avec votre IA » (`.crt-iaon`, le
nom du fournisseur et « branchée »). La feuille (`crtSrvHtml`, écran `iasrv` de `renderCreateDlg`) porte, dans l'ordre
de la planche 1 :

- « Ce que l'IA écrit » : Aide · Protocole (le segment « Protocole » mène au copier-coller d'A900, inchangé) ;
- les **sources**, en liste groupée : un protocole de la bibliothèque (`[data-crtpp]`, seulement un protocole que l'IA
  peut lire, `aideIaProtoPeut`), tout entier ou un chapitre ; et jusqu'à huit fichiers (`AIDE_FICS_MAX`) ;
- « Ce que vous voulez », facultatif (la même consigne bornée qu'au lot v6.41) ;
- « Arrive dans » : la bibliothèque puis la catégorie (`crtSrvDest`) ;
- ce qui part, vers qui, et le compte du jour (« l'écriture et la relecture en font deux »).

« Écrire l'aide » attend une source : l'IA n'écrit que d'après elles.

**« Ajouter un fichier » : un PDF ou une image, par leurs deux natures.** Un menu demande lequel, puis le sélecteur de
fichiers s'ouvre sur `pickFile('pdf')` ou `pickFile('image')`. Une nature `source` (PDF OU image) avait été écrite :
elle est **refusée**, A757 ayant fixé quatre natures « pas une de plus » par décision de l'auteur ; deux portes valent
mieux qu'une cinquième nature. Un PDF est lu **sur l'appareil** (`artPdf`) : son texte part toujours, et le fichier
entier aussi (`artB64`, 10 Mo au plus) chez un fournisseur qui le lit (`IA_PDF_OK` : Claude, Gemini, ChatGPT). Une image
part entière (PNG, JPEG, WebP ; HEIC et GIF dits « non lus par les IA »). Chez Mistral, seul le texte part
(`aideSrvEnvoi` : aucun fichier, et rien sans 200 caractères de texte), et la feuille le dit sous l'image.

**Fonctions pures, testées.** `aideSrcTexte` (chaque source sous son nom, 120 000 caractères au plus : `AIDE_SRC_MAX`),
`aideSrcLbl` (« « a » et « b » », « … et n autres »), `aideSrvEnvoi`.

## A1282 — Écrire, puis relire d'office ; l'attente en étapes

**Décision.** « Écrire l'aide » (`aideEcrire`) envoie la tâche `aide` (la consigne du lot v6.41, les sources), contrôle
la réponse comme une réponse collée (`aideIaLire`, `_importParse`, `migrate`), puis envoie **d'office** la tâche `revue`
(`IA_CONTRAT_REVUE` et le texte de l'aide écrite, avec les MÊMES sources). La relecture passe par `revueParse` : une
remarque qui porte un chiffre, ou dont la citation ne se retrouve ni dans l'aide ni dans la source, est écartée — le
compte des écartées est gardé (`remEc`). Une relecture qui échoue ne bloque pas : la revue dit pourquoi (`remErr`) et
propose le copier-coller.

La feuille montre l'attente en quatre étapes (`crtAttente`, planche 1 ③) : sources lues sur l'appareil · « Claude
écrit l'aide » · contrôle des valeurs, sur l'appareil · relecture. Elle ne bloque rien : « Vous pouvez aller ailleurs
dans l'application ». La feuille encore ouverte, la revue s'ouvre seule ; fermée, un message dit où l'aide attend
(jamais pendant une session : règle 11). Un échec se dit dans la feuille (`role="alert"`, le message d'`iaErrMsg`) avec
« Copier la demande » — la demande entière du copier-coller, sources comprises — et « Retirer ».

**La revue** (A1278) gagne : « Écrite par Claude » au sous-titre, « Relecture par Claude » pour le groupe, et le message
d'une relecture qui n'a pas abouti.

## A1283 — « À traiter » : où attend une aide écrite ; toujours en brouillon

**Décision.** Une aide écrite (ou en échec) attend dans **Suivi › À faire**, sous « À traiter · n », en tête
(`atrHtml`, `atrRowHtml`) ; la porte de « Suivi » la compte (`suiviDoorN`). Une rangée prête rouvre sa revue avec sa
relecture (`atrOuvrir`) ; la revue venue de là porte « ‹ À traiter » (`#aiRevBack`) et sa fermeture (✕, Échap) la
LAISSE dans la file — seuls « Intégrer » et « Jeter » l'en retirent (`atrRetirer`). Une rangée en échec porte
« Copier la demande » et « Retirer ».

La file est gardée **sur l'appareil**, par espace (`ac-ia-atraiter`, dans `WIPE_SPACE_KEYS`), six au plus (`ATR_MAX`) ;
`sanitizeAtr` (testée) ne garde que des aides prêtes avec leur texte ou en échec : une écriture en cours n'y survit pas à
un rechargement (sa réponse arriverait à une page qui n'existe plus). Elle ne suit pas le compte : une aide écrite
n'est pas encore une donnée de l'application.

**Toujours en brouillon.** Une aide écrite par une IA (branchée ou collée) arrive en ○ Brouillon quel que soit l'état
qu'elle se donne : `revueOuvrir` pose `status='draft'` (constaté au harnais : une aide d'exemple recopiée par l'IA
arrivait « à relire »).

## A1284 — La fonction `ia` : les tâches `aide` et `revue`

**Décision.** Deux tâches de plus, pour l'IA personnelle comme pour celle de l'établissement, jamais en lecture
d'office (`auto`) : elles exigent `doc:{t, f?:[{m,b}]}` — le texte des sources (120 000 caractères au plus) et au plus
huit fichiers (PDF, PNG, JPEG, WebP ; 10 Mo en base 64 au total). Il faut 200 caractères de texte ou un fichier ; un
fournisseur qui ne lit pas les fichiers, sans texte, est refusé (`lecture`). Le serveur présente les sources comme des
DONNÉES (« jointes par l'utilisateur, texte lu sur son appareil »), accorde 150 s et 32 000 tokens de sortie, et ne
garde rien. Une bibliothèque fermée à l'IA (A899) l'est aussi ici : le protocole source porte sa bibliothèque.
