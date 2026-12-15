# Lot v6.43 — Le protocole source suivi ; revoir une aide qui existe (A1285-A1287)

**Origine.** Troisième et dernier lot de la demande de l'auteur du 15/12/2026 (lot v6.41, origine) : planche 2 ③ de
l'artefact « Créer des aides avec l'IA : planches », et la question 4 tranchée par l'auteur sur la planche 5 (« oui,
suivre le protocole source ») ; la planche 3 annonce « Faire relire par l'IA » dans le menu de l'éditeur. Rien à faire
sur le serveur : la tâche `revue` de la fonction `ia` (A1284) sert telle quelle.

## A1285 — Une aide garde le protocole d'après lequel une IA l'a écrite

**Décision.** Un champ facultatif `srcP:{id, h, at}` sur une aide (commentaire « MODÈLE DE DONNÉES ») : l'identifiant du
protocole, l'**empreinte** de son texte au moment de l'écriture (`protoSig` : FNV-1a 32 bits en base 36, un repère de
changement, pas un secret) et sa date d'alors (`updatedAt`). Il est posé par la revue (`revueOuvrir`, `o.srcP` ;
`protoSrcDe`) quand l'aide vient d'un protocole — par copier-coller (A1277) comme par l'IA branchée (A1281, gardé dans
« À traiter » par `sanitizeAtr`) — et le protocole entre dans « Voir aussi » (« le lien reste », planche 2). `migrate`
le borne (id sûr, empreinte de 1 à 16 caractères `[0-9a-z]`, date entière) ou le retire. Ajouter un champ ne casse
aucun client (règle 12 non engagée) : une version antérieure l'ignore.

**Pourquoi une empreinte, et non la date.** `updatedAt` change à chaque enregistrement, même sans un mot changé (une
image, un renommage, une synchro) : l'aide aurait dit « a changé » pour rien. L'empreinte ne bouge qu'avec le texte, et
c'est le texte que la revue compare. Une aide écrite d'après UN CHAPITRE suit le protocole entier : un changement
ailleurs le signale aussi — une alerte de trop vaut mieux qu'une de moins.

## A1286 — « Écrite d'après », et en ambre quand le protocole a changé

**Décision.** Dans l'écran d'une aide, avant la session seulement (règle 11), sous la ligne d'état et la notice de
brouillon, une carte (`aideSrcCarteHtml`, `.src-card`) : « Écrite d'après ≡ *protocole* › · version du jj/mm/aaaa ».
Le nom ouvre le protocole. Quand son texte a changé (`aideSrcEtat`), la carte passe à l'**ambre** (règle 8 : là où l'on
risque de se tromper — une valeur de l'aide peut ne plus être celle du protocole), glyphe et mots : « △ Le protocole a
changé depuis (le …). Les valeurs de l'aide n'ont pas été recherchées dans la nouvelle version. », et, pour qui peut
modifier l'aide, « Revoir l'aide › ». Un protocole supprimé ou absent de l'appareil : pas de carte (le lien de « Voir
aussi » dit le reste).

« Revoir l'aide » ouvre la **revue** (A1278) de l'aide qui existe, contre la version actuelle du protocole — jamais une
réécriture (planche 2). Valeurs absentes, structure, relecture : la même lecture. Le pied change : ni « Jeter » ni
« Intégrer », mais « Modifier dans l'éditeur » et « **Marquer comme revue** », qui fait suivre à l'aide la version
actuelle (`revueExFin` : `srcP` réécrit, enregistré) — la carte revient au neutre. Fermer la revue ne change rien.

## A1287 — « Faire relire par l'IA » sur une aide qui existe

**Décision.** Le menu ⋯ de l'éditeur d'aide porte « Faire relire par l'IA » (« par Claude, contre ses sources » quand une
IA est branchée, « contre ses sources, par copier-coller » sinon ; jamais sur un poste partagé). Il ouvre la même revue
(`revueExistante(f,'ed')`) sur le BROUILLON tel qu'à l'écran ; « Fermer » rend l'éditeur. Les sources, dans l'ordre :
le protocole source (A1285), sinon les protocoles de « Voir aussi » (trois au plus), sinon les documents PDF de l'aide
(quatre au plus, texte lu sur l'appareil, `artPdf`). Sans aucune, la revue le dit et propose « Ajouter les sources… ».

**La relecture d'office (A1282) vaut ici aussi** : IA branchée et sources présentes (200 caractères au moins), la tâche
`revue` part à l'ouverture (`revueIaRelire`) — décision 2 de l'auteur. Sinon le groupe de relecture porte « Faire relire
par Claude » (d'un geste) au-dessus du copier-coller, qui reste pour une autre IA. La lecture d'une réponse est commune
aux deux usages (`revueRemDe`). Bibliothèque fermée à l'IA (A899) : rien ne part, la revue sans relecture reste.
