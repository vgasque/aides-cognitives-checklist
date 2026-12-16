# Journal des modifications

## [6.45.5] — 2026-12-16
L'audit du langage design, quatrième lot : toutes les vues que le premier passage n'avait pas vues — fenêtres,
sous-réglages, Administration, éditeurs, session, Suivi, Apprendre, textes et prompts (A1294,
`docs/decisions/lot-v6-45-5.md`). Rien à faire sur le serveur.

- **Panne corrigée** : dans Moi › Veille et IA, affiché en page, aucun interrupteur ni « Consigne » ne répondait (chaque
  clic ré-affichait la page). Ils répondent ; un témoin le garde.
- **Typographie française partout** : espace insécable dans les guillemets « » (608 endroits), entre un nombre et son
  unité (« 64 % », « 2,4 Mo », « 30 s »), devant un « ? » assemblé ; `check-typo` le garde.
- **Les messages disent quoi** : une erreur nomme l'action (« ⚠ Invitation impossible : … ») ; une suppression nomme
  ce qu'elle supprime (session, compteur, minuteur, compte, membre, note, tâche) ; « la reprendre » pour une aide.
- **Un nom par chose** : « Perso », « compte rendu », « Rechercher », « Séparateur » ; « … » sur les actions qui ouvrent
  une suite ; noms accessibles alignés sur le libellé visible (« Fin », « Moi »).
- **Prompts** : `AI_PROMPT` nomme le vrai champ des complications et écrit « Aide générée par IA » ; une section
  « Sources » d'un protocole compte comme sources citées (la relecture ne dit plus « Aucune source citée »).
- **Intertitres et comptes** : Suivi, Veille, Administration, menus de choix, Connexions temporaires, images d'un
  protocole à 13,5 px demi-gras gris, le compte en nombre nu à droite ; un sur-titre de page ; une étiquette de champ ;
  les notes de groupe en 12 px gris (Suivi, Versions précédentes, fenêtres) ; « Collection vide » ; « Versions
  précédentes » en liste groupée.
- **Contrôles** : une vingtaine de sélecteurs, poignées, onglets de la grille et segments ramenés à 32 · 40 · 44 · 56 px ;
  champs d'Administration à 16 px au doigt ; aucune graisse au-delà de 800.
- **Le rouge à sa place** : plus sur le compte de « Ne pas oublier », l'intertitre « Zone sensible », l'outil
  « Encadré ▾ » ni les lignes retirées d'un diff ; « ≈ Nuance » dans la lecture d'une parution.
- **Débordements** : le temps de la Conduite en Lecture seule tient dans sa carte sur tablette ; la capsule ne rogne plus
  les accents ; « ＋ 1 choc » et « ‹ Bloc CHU » sur une ligne ; menus et rangées d'Administration à la ligne.
- **Atelier d'import** : l'état d'une rangée avec les mots des listes, « △ 1 remarque » en clair ; la demande par
  copier-coller reprend les étapes numérotées de « Créer › avec une IA ».
- **Non vérifié** : WebKit (absent du poste) ; la CI le joue.

## [6.45.4] — 2026-12-15
L'audit du langage design, troisième lot : les formes retardataires (A1293, `docs/decisions/lot-v6-45-4.md`). Rien à
faire sur le serveur.

- **Un chevron pour tout dépliant sans mot** : le sommaire d'un protocole, « En savoir plus », « Plus de réglages »,
  « Pourquoi créer un compte ? », la relecture de l'éditeur, l'aide de la syntaxe et la notice de l'invité écrivaient
  « ▾ », « ▴ » ou « ▸ » en texte, à trois tailles ; ils prennent un chevron dessiné qui tourne à l'ouverture.
- **Une puce de filtre** : 32 px, 13,5 px, pilule, dans la recherche comme dans les Bibliothèques ; la catégorie des
  éditeurs prend la pilule.
- **Des rangées dans Moi** : « Données » (Exporter mes données, Corbeille, Un problème ?) et « Alarmes » (Tester
  l'alarme, Autoriser les notifications) quittent les boutons empilés pour des rangées à icône, comme le reste de Moi.
- **Rangées** du catalogue et de l'Affichage à 15 px demi-gras, 52 px de haut.
- **« Relire à voix haute »** a un seul dessin, la capsule grise du pied de bloc, aussi dans une complication.
- **« Me connecter »** revient à 56 px ; « Aucune étiquette pour l'instant. » et « Personne pour l'instant. » prennent
  la ligne d'état vide commune.
- **Laissé, parce que la doctrine l'a tranché** : deux façons de fermer une fenêtre (deux matières), deux formes d'état
  vide, le pointillé de l'Exercice, le pied « Voir n résultats » des filtres.
- **Non vérifié** : WebKit (absent du poste) ; la CI le joue.

## [6.45.3] — 2026-12-15
L'audit du langage design, deuxième lot : les échelles fermées (A1292, `docs/decisions/lot-v6-45-3.md`). Rien à faire sur
le serveur, aucune forme ne change : les écarts de rendu sont d'une demi-graisse ou de quelques centièmes d'interligne.

- **Graisse** : 500 · 600 · 700 · 800, les seules que la police embarquée possède (il y en avait 13 ; un 400 s'affichait
  déjà en 500, un 560 ou un 620 était arrondi différemment selon la plateforme).
- **Interligne** : six valeurs, 1 · 1,1 · 1,2 · 1,3 · 1,45 · 1,55 (il y en avait 24).
- **Interlettrage** : 0 pour le texte en phrase, .07 em pour les capitales, −.01 et −.02 em pour les grands titres (il y
  en avait 23) ; les codes à saisir, la capsule et la pastille d'importance serrée gardent le leur, mesuré.
- **Corps** : 434 tailles écrites en chiffres (12 px, 13,5 px…) passent par leur token (`--t-meta`, `--t-body`…).
- **Un seul gris pour un contrôle désactivé** (`--op-off`, il y en avait six) et deux ombres nommées (`--shadow-dlg`,
  `--shadow-menu`).
- **A1261 écrit 500 au lieu de 400** pour le Markdown entier : Manrope commence à 500, le rendu est identique.
- **Garde-fou** `check-echelles` ; `npm run check` en compte 33.
- **Non vérifié** : WebKit (absent du poste) ; la CI le joue.

## [6.45.2] — 2026-12-15
L'audit du langage design, premier lot : les règles déjà écrites, appliquées partout (A1291,
`docs/decisions/lot-v6-45-2.md`). Rien à faire sur le serveur.

- **Les intertitres en phrase, partout** (A516, A531) : « Cette semaine », « Veille », « Apprendre », « À faire, dans
  l'ordre », « Participants », « Repères de ce bloc », « Sommaire », « Minuteurs », « Compteurs », « Journal », les
  intertitres d'Administration, des feuilles d'une étape et d'un minuteur, de la revue et de « Créer » avec l'IA : une
  trentaine de capitales espacées reviennent à 13,5 px, graisse 600, gris. Les étiquettes de champ prennent le bas de
  casse partout. Dans une recherche, « Protocole » s'écrit dans la ligne à points.
- **Un dessin par mot d'état** : « Critique », « Vigilance », « En cours », « Ici » au même interlettrage partout.
- **La ligne sous le titre d'un protocole** se lit comme celle d'une aide : code · validation · état, d'un trait, au bord
  du titre (plus de pastilles mono décalées).
- **Les notes sous un groupe** à 12 px, grises, au bord du groupe : « Les résultats restent sur cet appareil. »
  (Apprendre), la note de la veille éteinte et celle du compte ne sont plus centrées.
- **Les comptes d'intertitre** : le nombre nu, calé à droite (« Vocabulaire du journal   0 »).
- **La corbeille vide** dit sa durée en tête, plus au bas de l'écran.
- **Typographie** : apostrophes courbes et « ? » derrière une espace insécable dans tout le texte affiché (une centaine de
  chaînes chacun) — le « ? » ne part plus seul à la ligne.
- **Deux garde-fous** : `check-caps` (les capitales réservées à 60 sélecteurs nommés : mots d'état, eyebrows, Page,
  cockpit) et `check-typo` ; `npm run check` en compte 32.
- **Non vérifié** : WebKit (absent du poste) ; la CI le joue.

## [6.45.1] — 2026-12-15
Les écrans de l'IA ramenés aux maquettes validées (A1290, `docs/decisions/lot-v6-45-1.md`), après leur comparaison côte à
côte (planches 8 à 10 du canevas). Rien à faire sur le serveur.

- **« Écrire l'aide » reste visible** au pied de la feuille « Avec votre IA », sans défiler, même quand la note et
  l'estimation des tokens s'allongent.
- **« Faire une aide avec l'IA… » depuis un protocole** retrouve sa feuille : le protocole en « Source » avec
  « Changer », « Quelle partie » juste dessous, « Ce que l'aide doit faire », et la phrase « Le protocole est la seule
  source ».
- **Les doutes de l'IA sont ouverts en tête de la revue**, chacun titré (« △ Population », « △ Illisible »…). Ce qu'il
  cite est retrouvé à la lettre : « Voir dans l'aide », ou « La source dit « … » ».
- **Quand l'aide est trop longue** : l'étape dit que l'IA s'est arrêtée en cours d'écriture, l'alerte est en ambre, et
  « Essayer plutôt » propose « Une partie des sources » (la feuille rouverte sur un chapitre, vos sources gardées) ou
  « Préciser la consigne ». Le pied « Finir par copier-coller · Retirer » est gris.
- **Finitions** : le rond « ? » des questions en ambre, les questions en gras ; la revue titrée par le nom de l'aide,
  avec son nombre de blocs et d'étapes ; « Écrite d'après » en carte neutre, le changement du protocole dans un encadré
  ambre.

## [6.45.0] — 2026-12-15
Un dialogue avec l'IA, plus un cul-de-sac (A1289, `docs/decisions/lot-v6-45.md`), d'après un échec réel de l'auteur
(« Claude n'a pas rendu une aide ») et les planches 6-7 validées. Rien à faire sur le serveur.

- **L'IA peut poser ses questions, et vous y répondez dans l'app.** Quand la source est ambiguë, Claude (ou une autre IA
  branchée) les rend rangées, chacune avec ce qu'il propose : « ✓ OK », ou « Autre… » et votre réponse. « Répondre et
  écrire l'aide » renvoie la demande avec vos réponses ; « OK pour tout » accepte ses propositions ; « Plus tard » garde
  tout dans « À traiter ». Plusieurs allers-retours possibles. Une réponse en phrases est montrée telle quelle, avec un
  champ pour répondre.
- **Ce qu'il n'a pas pu trancher** arrive en tête de la revue : « △ Doutes de Claude ».
- **Une consigne commune** au copier-coller et à l'IA branchée ; l'app y ajoute seulement un addendum qui dit la forme de
  la réponse attendue. Modifier `AI_PROMPT` ou `AI_PROMPT_PROTO` suffit pour les deux chemins.
- **Une barre d'avancement** sous l'étape en cours, avec le temps écoulé (une estimation au temps : aucun fournisseur ne
  dit où il en est).
- **Chaque échec a son titre et sa sortie.** Réseau ou IA muette : relancé une fois tout seul. Hors ligne, plafond, IA
  plus branchée : dit avant d'envoyer. JSON abîmé : remis en forme d'abord. Puis « Réessayer », la consigne à préciser,
  « Finir par copier-coller » (la demande et vos échanges), « Voir sa réponse ». Une erreur imprévue est attrapée ; une
  écriture coupée par la fermeture de l'app revient « interrompue », relançable.
- **Ce que coûte une demande**, avant d'envoyer : « Environ N tokens envoyés par demande, plus la réponse », sans prix ;
  et « faire par copier-coller, avec votre abonnement de chat ».
- **Non vérifié** : un vrai fournisseur d'IA, WebKit (la CI le joue), un iPhone.

## [6.44.0] — 2026-12-15
Créer un protocole avec l'IA branchée, dans la même feuille que les aides (A1288, `docs/decisions/lot-v6-44.md`), d'après
le retour de l'auteur sur iPhone : « Protocole » renvoyait au copier-coller sous un autre titre.

- **« Avec votre IA » écrit aussi un protocole.** Le segmenté Aide · Protocole change ce que l'IA écrit, plus la feuille :
  mêmes sources (PDF ou images), même consigne, même destination. « Écrire le protocole » fait une demande ; le
  protocole arrive en ○ Brouillon, étiqueté « mis en forme par une IA », et s'ouvre — vos PDF déjà joints, pour que
  l'éditeur y cherche chaque valeur (A900). Fermer la feuille le laisse dans « Suivi › À faire › À traiter ».
- **L'écart sous le segmenté.** « Sources » et le rond ① n'y sont plus collés (16 px) ; la note sous la zone de dépôt
  retrouve sa marge.
- **La phrase de ce qui part** ne dit plus « … de l'application : et votre consigne » sans source : « vos sources et
  votre consigne ».
- **Serveur** : la fonction `ia` admet la tâche `proto` (mêmes bornes qu'une aide) — **à redéployer**. Aucun schéma à
  rejouer.
- **Non vérifié** : un vrai fournisseur d'IA, WebKit (la CI le joue), un iPhone.

## [6.43.0] — 2026-12-15
Créer une aide avec l'IA, troisième et dernier lot : le protocole source suivi, et la revue d'une aide qui existe
(A1285-A1287, `docs/decisions/lot-v6-43.md`), d'après la planche 2 ③ validée par l'auteur. Rien à faire sur le serveur.
Le modèle gagne un champ facultatif sur une aide (`srcP`) : un ajout, qu'une version antérieure ignore (règle 12 non
engagée).

- **Une aide écrite d'après un protocole le garde** : son identifiant, une empreinte de son texte et sa date. Le protocole
  entre aussi dans « Voir aussi ».
- **« Écrite d'après »** : dans l'écran de l'aide, avant la session, une carte nomme le protocole (un toucher l'ouvre) et
  sa version.
- **Quand le protocole a changé**, la carte passe à l'ambre : « △ Le protocole a changé depuis (le …). Les valeurs de
  l'aide n'ont pas été recherchées dans la nouvelle version. » L'empreinte ne bouge qu'avec le texte : enregistrer sans
  rien changer ne déclenche rien.
- **« Revoir l'aide »** ouvre la revue de l'aide (jamais une réécriture) contre la version actuelle, relue d'office par
  l'IA branchée. « Marquer comme revue » fait suivre à l'aide la nouvelle version ; « Modifier dans l'éditeur » y mène.
- **« Faire relire par l'IA »** dans le menu ⋯ de l'éditeur d'aide : la même revue sur le brouillon, contre son
  protocole source, ses protocoles liés ou ses PDF. Par l'IA branchée d'office, sinon par copier-coller.
- **Dans la revue, « Faire relire par Claude »** relit d'un geste quand l'IA est branchée et que des sources sont là ; le
  copier-coller reste dessous.
- **Non vérifié** : WebKit, absent du poste, que la CI joue ; un iPhone réel ; un vrai fournisseur (IA simulée).

## [6.42.0] — 2026-12-15
Créer une aide avec l'IA, deuxième lot : avec l'IA branchée (A1281-A1284, `docs/decisions/lot-v6-42.md`), d'après les
planches 1 et 3 validées par l'auteur. **Aucun schéma à rejouer ; la fonction `ia` est à redéployer** (tâches `aide` et
`revue`). Aucun champ du modèle ne change.

- **« Créer avec votre IA »**, en tête de « Créer » quand une IA est branchée : les sources (un protocole de la
  bibliothèque, entier ou un chapitre ; des PDF ou des images, huit au plus), « Ce que vous voulez », « Arrive dans »
  (bibliothèque puis catégorie). La feuille dit ce qui part, vers qui, et le compte du jour.
- **Les PDF partent entiers** chez Claude, Gemini et ChatGPT, avec leur texte lu sur l'appareil ; Mistral reçoit le
  texte seul, et la feuille le dit.
- **Écrire, puis relire d'office** : deux demandes. L'aide écrite est contrôlée comme une réponse collée, puis relue
  par la même IA sur les mêmes sources. La revue s'ouvre seule avec « Relecture par Claude » ; une remarque qui porte un
  chiffre ou une citation introuvable est écartée.
- **L'attente en quatre étapes**, qui ne bloque rien : on peut aller ailleurs. Un échec (plafond atteint, réseau) se
  dit sur place, avec « Copier la demande » pour finir par copier-coller.
- **« À traiter »**, en tête de Suivi › À faire : une aide écrite y attend sa revue, et la porte de Suivi la compte.
  Fermer la revue l'y laisse ; « Intégrer » ou « Jeter » l'en retire. Gardée sur l'appareil seulement (six au plus).
- **Une aide écrite par une IA arrive toujours en ○ Brouillon**, même si elle se donne un autre état (corrigé aussi
  pour le copier-coller).
- **Écart aux planches** : « Ajouter un fichier » demande d'abord « Un PDF » ou « Une image », A757 ayant fixé les
  natures de fichier à quatre.
- **Non vérifié** : WebKit, absent du poste, que la CI joue ; un iPhone réel ; un vrai fournisseur (la fonction `ia` a
  ses tests sous Node, l'app a été éprouvée avec une IA simulée).

## [6.41.0] — 2026-12-15
Créer une aide avec l'IA, premier lot : par copier-coller (A1276-A1280, `docs/decisions/lot-v6-41.md`), d'après les
planches validées par l'auteur. Rien à faire sur le serveur. Le modèle gagne un indicateur facultatif sur une aide
(`ai`, vrai ou absent), comme le protocole depuis la v5.193 : aucun champ ne part (règle 12 non engagée).

- **« Créer › avec une IA » se fait en étapes numérotées** : une chose à faire par étape, l'étape faite en vert, la
  courante en bleu. La consigne ne remplit plus l'écran (« Voir » la montre).
- **La réponse se colle** : plus besoin d'enregistrer un fichier .json. La phrase d'introduction et la clôture de code
  sont retirées ; si l'IA pose une question, l'application dit de lui répondre là-bas.
- **Une aide d'après un protocole** : « Faire une aide avec l'IA… » dans le menu ⋯ d'un protocole. La demande contient
  déjà le texte du protocole (en entier ou un chapitre) : rien à joindre. L'aide arrive dans la bibliothèque et la
  catégorie du protocole. L'entrée n'apparaît pas sur un poste partagé ni dans une bibliothèque fermée à l'IA.
- **Une revue avant d'intégrer**, sur un écran à part : l'aide résumée bloc par bloc ; les valeurs introuvables dans les
  sources (en ambre, seule l'absence est dite) ; les remarques de structure ; une relecture par une IA, facultative, en
  trois étapes. Chaque remarque de la relecture cite l'aide ou la source mot pour mot et ne porte aucun nombre, sinon
  elle est écartée. Rien n'est écrit avant « Intégrer en brouillon » ou « Corriger dans l'éditeur » ; « Jeter » ne
  laisse rien.
- **L'aide écrite arrive en ○ Brouillon**, marquée « mis en forme par une IA ».
- La porte « Protocole » de « Créer › avec une IA » prend le même dessin en étapes.
- **« Voir l'aide entière (Liste · Page · Schéma) »** depuis la revue, avant d'intégrer : la feuille de « Tout voir »
  s'ouvre au-dessus de la revue, et la fermer y ramène.
- **Écarts aux planches, dits** : « Ce que l'aide doit faire », « Arrive dans » et « ‹ À traiter » viennent avec l'IA
  branchée (v6.42).
- **Non vérifié** : WebKit, absent du poste, que la CI joue ; un iPhone réel.

## [6.40.0] — 2026-12-15
L'éditeur d'aide, audit d'usage (A1269-A1275, `docs/decisions/lot-v6-40.md`). Douze constats, tous validés par
l'auteur sur planches. Rien à faire sur le serveur ; aucun changement du modèle.

- **Une liste collée dans une étape donne une étape par ligne** (puces et numéros retirés). Même chose dans les listes de
  l'aide (critères, rappels, « À vérifier »…). ⌘Z défait le collage d'un coup.
- **Les étapes au clavier** : Entrée coupe l'étape au curseur, ⌫ au début la recolle à la précédente (si elle n'a aucun
  réglage) ou retire une étape vide, ↑ ↓ passent d'une étape à l'autre, ⌥↑ ⌥↓ la déplacent.
- **Le premier clic après le titre d'un bloc n'est plus perdu**, et Entrée dans ce titre passe à la première étape
  (« titre, puis ⏎ »). La colonne de structure suit la frappe (nom, nombre d'étapes).
- **Un bloc ajouté se pose après le bloc ouvert et s'y relie** : le bloc d'avant y mène, le neuf mène où menait le bloc
  d'avant. Une décision n'est jamais modifiée. ↶ défait l'ajout et le lien.
- **Au bureau, la colonne mène à la « Vue d'ensemble »** (identité et sections) ; ↑ ↓ et Entrée la parcourent, Échap
  referme le bloc ouvert. La pastille « Structure » mène à la colonne.
- **Une aide neuve s'ouvre le curseur dans son titre.** Au téléphone, tant qu'elle n'a pas d'étape, l'Identité finit sur
  « Ensuite · Écrire les étapes › ».
- **Une réponse de décision crée sa suite** : « ＋ Nouveau bloc « Oui » » en bas de la liste des cibles. Entrée dans la
  dernière réponse en ajoute une.
- **Déplacer au clavier garde le focus** sur l'objet posé ; à la souris le bandeau dit « choisissez une destination ».
  Une rangée de la colonne se tire sans passer par « Réordonner ».
- **Non vérifié** : WebKit, absent du poste, que la CI joue ; un iPhone ou un iPad réels.

## [6.39.0] — 2026-12-14
L'éditeur de protocole, deuxième audit d'usage (A1261-A1268, `docs/decisions/lot-v6-39.md`). Huit constats sur neuf,
validés par l'auteur sur planches. Rien à faire sur le serveur ; aucun changement du modèle.

- **Le Markdown se lit en graisse normale.** Le texte du mode Markdown était tout en demi-gras : sa police n'existe
  qu'en 600 et 700. Il passe dans la police de l'interface, et le gras et les titres ressortent de nouveau.
- **Dans l'aperçu, toucher un titre ramène au texte.** Le chevron, à droite, replie la section. En lecture, rien ne
  change.
- **Tab termine le bloc et passe au suivant** (⇧Tab : au précédent) ; Entrée l'ouvre. Dans une liste, Tab change
  toujours de niveau.
- **↑ et ↓ changent de bloc en un seul appui** depuis la première ou la dernière ligne affichée, et le curseur garde sa
  colonne.
- **Le type d'un bloc au clavier** : ⌘⌥0 texte, ⌘⌥1 à 3 les titres, ⌘⇧8 puces, ⌘⇧7 numéros. « Titre ▾ » propose
  « Texte » en tête, et les menus montrent les raccourcis quand il y a un clavier.
- **« / » dans un bloc vide** ouvre « Changer ce bloc en… », sous le bloc. La frappe filtre, Entrée choisit, Échap garde
  le texte. Au téléphone, la grille reste dans le bloc et le clavier reste ouvert. « mg/kg » ne l'ouvre jamais.
- **Maj-clic ou ⌘-clic avec un bloc ouvert** : la sélection part du bloc ouvert.
- **⌥↑ ⌥↓ en mode Markdown** déplacent la ligne, ou la puce avec ses sous-puces ; une liste numérotée se renumérote.
- **En question** : ⌘Z défait encore une lettre à la fois pendant la frappe (constat 1), en attente de l'avis de
  l'auteur.
- **Non vérifié** : WebKit, absent du poste, que la CI joue ; un iPhone ou un iPad réels.

## [6.38.2] — 2026-12-14
Chasse aux bugs du 14/12/2026 (A1259-A1260, `docs/decisions/lot-v6-38-2.md`). Deux défauts reproduits et mesurés,
puis corrigés ; rien à faire sur le serveur ; aucun changement du modèle.

- **Le nom d'une complication n'est plus coupé dans le quai** des téléphones à texte agrandi : « Bronchospasme »
  (Anaphylaxie d'exemple) perdait ses dernières lettres à 360 et 375 px et 130 %, et à 320 px et 115 %. Au dernier
  cran, « Horodater » garde la largeur de son mot et le nom prend le reste.
- **« ＋ Créer » ne sort plus de l'écran** à 320 px et 130 %, quand l'accueil est filtré sur « Aides » : les deux
  boutons de la rangée du haut se resserrent, sans perdre de hauteur.
- **Reste à arbitrer** : à 320 px et 130 %, « Bronchospasme » reste coupé — les quatre mots du quai demandent 13 px de
  plus qu'il n'y en a ; aucune correction ne tient sans revenir sur une décision (césure, mot de « Tout voir », cible
  de 44 px, ou nom court de l'exemple).
- **Non vérifié** : WebKit, absent du poste, que la CI joue ; un iPhone réel.

## [6.38.1] — 2026-12-14
Une remarque de l'auteur (A1258, `docs/decisions/lot-v6-38-1.md`). Rien à faire sur le serveur ; aucun changement du
modèle.

- **Une image ou une vidéo seule sur sa ligne ne s'ouvre plus en texte**, dans l'éditeur de protocole. Le crayon du
  bloc, le double clic et Entrée sélectionnent le média : sa barre règle la largeur, l'alignement et la légende.
- **« Remplacer… » passe dans cette barre**, à la place de « Modifier… ». Une image remplacée l'est à tous ses
  passages ; une vidéo garde sa taille.
- Les flèches ↑ ↓ qui passent d'un bloc ouvert au suivant sautent le média seul.
- **Ce qui ne change pas** : l'image d'une puce ou d'une case garde « Modifier… » ; un emplacement dont l'image est
  introuvable s'ouvre encore en texte ; le mode Markdown montre toujours la ligne.
- **Non vérifié** : WebKit, absent du poste, que la CI joue ; un iPhone réel.

## [6.38.0] — 2026-12-14
Une demande de l'auteur, d'après les planches « Déplacer une puce » (A1257, `docs/decisions/lot-v6-38.md`). Rien à
faire sur le serveur ; aucun changement du modèle.

- **Une puce se déplace seule**, dans l'éditeur de protocole. À la souris, la puce survolée devient une poignée ⠿ :
  cliquer la prend, glisser la déplace. Au doigt, un appui long sur une puce la prend ; « Toute la liste », dans le
  bandeau, prend la liste entière. La puce part avec ses sous-puces, ses lignes de suite et ses images.
- **Des lignes de pose entre les puces**, dans toutes les listes et à tous les niveaux. La ligne se dessine au retrait
  de la puce, et son étiquette dit ce qui sera écrit : « en puce », « en sous-puce », « nouvelle liste ». À la fin
  d'une sous-liste, viser à gauche ou à droite choisit le niveau.
- **Un texte entre dans une liste en devenant une puce.** Un paragraphe posé entre deux puces devient une puce, sur
  une ligne de niveau 2 une sous-puce. Il prend les points ou les numéros de la liste, qui se renumérote.
- **Une puce sortie de sa liste reste une puce** : entre deux paragraphes elle ouvre une liste d'un élément, contre une
  liste elle la rejoint. Une liste n'est jamais coupée.
- **Plusieurs blocs à la fois** restent ensemble et dans leur ordre : trois paragraphes donnent trois puces, une liste
  prise avec eux garde ses sous-puces. Si la sélection porte un titre, un tableau ou un encadré, elle ne se pose
  qu'entre les blocs et le bandeau le dit.
- Un seul ↶ rend tout.
- **Limites** : on prend une puce ou la liste, pas plusieurs puces d'une même liste ; pas de puce d'encadré ni de
  liste dans une case de tableau ; au clavier seul, on ne peut pas encore prendre une puce.
- **Non vérifié** : WebKit, absent du poste, que la CI joue ; un iPhone réel.

## [6.37.4] — 2026-12-14
Un retour de l'auteur (A1256, `docs/decisions/lot-v6-37-4.md`). Rien à faire sur le serveur ; aucun changement du
modèle.

- **« Poser ici » ne reste plus à l'écran après un déplacement abandonné** : quitter par la croix du bandeau ou par
  un toucher hors des blocs retire aussi la ligne de pose et son bouton. L'éditeur d'aide suit.
- **Non vérifié** : WebKit, absent du poste, que la CI joue.

## [6.37.3] — 2026-12-13
Un retour de l'auteur après la 6.37.0 (A1255, `docs/decisions/lot-v6-37-3.md`). Rien à faire sur le serveur ; aucun
changement du modèle.

- **Pendant un déplacement, les blocs ne s'écartent plus** : dans l'éditeur de protocole, l'espace entre deux blocs
  reste celui du document au repos (24 px devenaient 32 autour d'un titre). Les repères de pose, invisibles, étaient
  restés dans la mise en page et empêchaient les marges de fusionner ; ils en sont sortis. L'éditeur d'aide suit.
- **Non vérifié** : WebKit, absent du poste, que la CI joue.

## [6.37.2] — 2026-12-13
Deux retours de l'auteur sur iPhone après la 6.37.1 (A1253-A1254, `docs/decisions/lot-v6-37-2.md`). Rien à faire sur
le serveur ; aucun changement du modèle.

- **Pendant qu'on modifie une aide ou un protocole, une synchronisation ne redessine plus l'éditeur** : la page ne
  remonte plus en haut, le bloc ouvert reste ouvert, le clavier reste. Ce qui est reçu est déjà en mémoire et paraît en
  quittant l'éditeur. Une catégorie reçue pendant la saisie n'entre dans le sélecteur qu'ensuite.
- **« Poser ici » et la ligne de pose passent sous la bande d'en-tête** en défilant, au lieu de la recouvrir.
- **Non vérifié** : une vraie synchronisation contre un serveur (la cause est lue dans le code, le rendu reproduit à
  la main) ; WebKit, absent du poste, que la CI joue.

## [6.37.1] — 2026-12-13
Deux retours de l'auteur sur iPhone et tablette après la 6.37.0 (A1251-A1252, `docs/decisions/lot-v6-37-1.md`). Rien à
faire sur le serveur ; aucun changement du modèle.

- **La ligne de pose ne saute plus au défilement** : elle est posée dans la page, plus sur la fenêtre. Elle défile
  avec le contenu, « Poser ici » aussi, au lieu d'être recalée une image en retard. D'une destination à la suivante,
  elle glisse.
- **Défilement automatique d'un glisser au doigt plus régulier** : la vitesse monte en douceur quand le doigt
  approche du bord, et elle est la même sur un écran à 120 Hz (elle y doublait).
- **Éditeur de protocole, bloc ouvert** : toucher le vide du document (entre deux blocs, sous le dernier) referme le
  bloc et le remet en forme. Le clavier partait, le bloc restait en texte brut.
- **Non vérifié** : WebKit (absent du poste), la CI le joue ; le ressenti sur un vrai iPhone.

## [6.37.0] — 2026-12-13
Audit d'usage de l'éditeur de protocole, demandé par l'auteur, et ses onze constats mis en œuvre ; le glisser-déposer
refait, à la souris, au clavier et au doigt, pour les blocs, les images et l'éditeur d'aide (A1243-A1250,
`docs/decisions/lot-v6-37.md`). Rien à faire sur le serveur ; aucun changement du modèle.

- **Glisser-déposer, nouveau** : pendant un déplacement, la page ne s'allonge plus. Les zones « Poser ici » entre chaque
  bloc ont disparu ; une ligne bleue montre où l'objet ira et le dit en mots, le bandeau aussi.
  - Souris : glisser la poignée ou l'image, lâcher pose ; lâcher ailleurs ou Échap annule. Objet pris par le menu
    « Déplacer » : la ligne suit le pointeur, un clic pose.
  - Clavier : objet pris, ↑ ↓ mènent la ligne, Entrée pose.
  - Doigt : appui long sur un bloc fermé, une image ou une poignée ; il se soulève, on glisse, relâcher pose. Relâché
    sans bouger, il reste pris : toucher la destination, puis « Poser ici ». « ⋯ › Déplacer » mène au même état.
  - Protocole : blocs, sélection de blocs, images et vidéos (entre les blocs, dans un élément de liste, dans une case).
  - Aide : étapes, lignes des listes, minuteurs et compteurs, blocs. Glisser une étape la range dans le bloc ouvert sans
    déplier les autres ; un toucher sur sa poignée garde le mode à tous les blocs.
- **Au doigt, « ✓ » et « ⋯ » du bloc ouvert répondent** (constat confirmé sur iPhone) ; « ⋯ » ne passe plus sous le fondu
  de la barre. ⌘Z juste après un geste l'annule.
- **Au clavier** : ↑ ↓ passent d'un bloc à l'autre, ⌥↑ ⌥↓ déplacent le bloc, ⌘⇧D le duplique, Entrée referme un bloc neuf
  resté vide ; bloc fermé, Suppr le supprime ; ⌘A et ⌘X sur les blocs.
- **Le focus revient** après ↶ et ↷ (le bloc se rouvre, curseur à l'endroit du geste) et après un changement de mode.
- **Tableau** : quitter la fenêtre avec une grille modifiée demande d'abord (« Abandonner » ou « Revenir au tableau »).
- **Bloc ouvert** : le refermer rend la page où elle était (13 px de dérive par cycle) ; à la souris, le champ a la
  hauteur de son texte.
- **Markdown au téléphone** : la tête sur une rangée, le champ passe de 320 à 506 px sur un écran de 844.
- **Détails** : ⌘K retire un lien resté sans adresse, la relecture le signale ; l'accusé « Bloc supprimé » ne reste plus
  sur la fenêtre « Tableau » ; « ⌘Z » n'est plus cité au téléphone ; dans l'éditeur d'aide, la pastille « undefined »
  d'une étape « un passage sur N » dit « 1 passage sur N ».
- **Renverse** la règle de la v4.75 (« le glisser amorce le mode ») et la forme écartée d'A808 ; les raisons d'alors et
  leurs réponses sont dans la décision A1246.
- **Non vérifié** : WebKit (absent du poste) ; le ressenti de l'appui long sur un iPhone réel (durée, défilement au
  bord), à régler à l'usage.
- Témoins : section `audit-doctrine` « A1243-A1250 » (19 contrôles, vérifiée rouge sur la 6.36.0) ; témoins A561, A839, A793
  et `audit-k5` mis à jour.
