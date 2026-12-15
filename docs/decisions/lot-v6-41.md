# Lot v6.41 — Créer une aide avec l'IA, par copier-coller, et la revoir avant de l'intégrer (A1276-A1280)

**Origine.** Demande de l'auteur, 15/12/2026 : « maintenant que l'IA est intégrée dans l'appli, pourquoi ne pas
l'utiliser pour créer des aides avec le prompt IA directement depuis l'appli (l'app gère tout, on met simplement les
fichiers) ; créer des aides à partir de protocoles ; et ces aides créées, on peut en faire une revue, voir ce qu'il ne
va pas avant de l'intégrer ; évidemment si IA non connectée on fournit les prompts et les instructions ». Cinq planches
(artefact « Créer des aides avec l'IA : planches ») ; la planche 4 refaite « en mode étapes à faire, pareil pour les
protocoles » à la demande de l'auteur ; les quatre questions tranchées par lui (écran de revue à part, relecture
d'office quand l'IA est branchée, PDF envoyés entiers, protocole source suivi). Trois lots : celui-ci (sans serveur),
v6.42 (IA branchée : écrire puis relire d'office, PDF entiers), v6.43 (protocole source suivi, relire une aide
existante).

Le § 2 du document de conformité a été écrit AVANT le code (« Le cas de la création d'une aide avec l'IA, et de sa
revue avant intégration »). Les fonctions pures ont leurs tests dans `tests.html` (`aideIaDemande`, `aideIaProtoMd`,
`aideTexte`, `aideValeurs`, `revueDemande`, `revueParse`, `aideIaLire`) ; le harnais de la porte « Protocole » d'A900
suit les nouveaux sélecteurs (`[data-crtcopy]`, `[data-crtgo]`). Rien à faire sur le serveur dans ce lot.

## A1276 — La porte « avec une IA » en étapes ; la réponse se colle

**Constat.** La porte « Rédiger avec l'IA » montrait la consigne entière (600 lignes) dans la fenêtre, un bouton
« Copier », puis une zone de dépôt : l'utilisateur devait enregistrer la réponse de son IA dans un fichier `.json`
avant de le déposer — une manipulation de fichier que personne ne fait sur un téléphone. Rien ne disait où l'on en était.

**Décision.** Une liste d'ÉTAPES numérotées, une seule chose à faire par étape (`crtStepsHtml`, `crtStepsSync`,
`crtStepsBind`) : l'étape faite passe au vert, la courante est en bleu d'action, les suivantes en gris à filet (règle 8 :
vert = fait, bleu = l'action ; la couleur n'est jamais seule — « ✓ Copiée », et « — fait » pour un lecteur d'écran).
Pour une aide : « Dites ce que vous voulez » (facultatif, 600 caractères au plus, ajouté APRÈS les règles de la
consigne, qui priment), « Copiez la demande », « Ouvrez votre IA, collez la demande et joignez vos fichiers », « Copiez sa
réponse en entier », « Collez-la ici » puis « Passer en revue » (ou « ou importer un fichier », par la porte commune
`pickFile`). La demande ne s'affiche plus : « Voir » la déplie, et c'est le texte qui sera copié (`[data-crtprompt]`).
La porte « Protocole » d'A900 prend le même dessin, en quatre étapes (« Créer le brouillon » garde son chemin par
l'atelier).

La réponse collée est lue par `aideIaLire` : le seul objet JSON du texte, phrase d'introduction et clôture de code
retirées ; une aide rendue SANS l'enveloppe demandée (`{"version":4,"fiches":[…]}`) y est remise ; un texte sans JSON
est une question de l'IA, et le message dit de lui répondre là-bas.

**Purgé (règle 14).** `.crt-step`, `.crt-copy`, et les identifiants `#crtCopy`, `#crtPrompt`, `#crtPasteGo`.

## A1277 — Une aide d'après un protocole : la demande porte son texte, rien à joindre

**Décision.** Le menu ⋯ d'un protocole gagne « Faire une aide avec l'IA… » après « Exporter… » (A1120), à trois
conditions (`aideIaProtoPeut`) : pas sur un poste partagé (A647), la bibliothèque du protocole ouverte à l'IA (A899), un
texte non vide. Il ouvre « Créer » sur un écran à lui, « Aide depuis un protocole » (planche 4) : la carte du protocole
(« Tout le protocole · n caractères »), le choix « Tout le protocole · Un chapitre » quand il a des chapitres (titres
« # », la règle d'A904), puis quatre étapes : « Copiez la demande » (elle contient déjà le texte), « Ouvrez votre IA et
collez la demande — rien à joindre », « Copiez sa réponse en entier », « Collez-la ici ».

La demande (`aideIaDemande({proto})`) ajoute à la consigne d'`AI_PROMPT` le protocole, présenté comme « le document à
transformer, et lui seul » et comme des DONNÉES, pas des instructions ; ses images et ses vidéos en sont retirées
(`aideIaProtoMd`), 60 000 caractères au plus. L'aide arrive dans la bibliothèque et la catégorie du protocole, et la
revue cherche ses valeurs dans le texte du protocole.

**Écart à la planche, dit.** La planche 2 (IA branchée) montre « Ce que l'aide doit faire » et « Arrive dans » : ils
viennent avec la feuille de l'IA branchée, au lot v6.42. Par copier-coller, l'écran suit la planche 4 (quatre étapes).

## A1278 — La revue avant intégration : un écran à part, rien n'est écrit avant

**Décision.** Entre la réponse et la bibliothèque, une fenêtre « Revue · nom de l'aide » (`#aiRevModal`, déclarée avant
`#impModal`) : une page à deux colonnes au bureau (carte de 760 px et plus, mesurée — `revueLarge`), une feuille du bas
au téléphone. Sous le titre : « Écrite par une IA · d'après … · arrivera dans « bibliothèque » · catégorie ».
- **L'aide écrite**, résumée (`revueAideHtml`) : le compte (blocs, étapes, minuteurs, compteurs), « Avant le parcours »
  puis les blocs numérotés avec leur nombre d'étapes ; sous chacun, en ambre (△), les lignes dont une valeur est
  absente des sources.
- **Valeurs** : le contrôle d'A900 à l'identique, appliqué aux lignes de l'aide (`aideValeurs` : `valExtrait`,
  `valDans` ; ni le titre, ni la validation, ni les minuteurs, dont la durée est écrite par l'application) — seule
  l'absence est dite, jamais une valeur proposée, et « une valeur retrouvée n'est pas validée pour autant ». Quand les
  sources ne sont pas dans l'application (l'utilisateur les a jointes à son IA), « Ajouter les sources… » prend des PDF
  par la porte commune, lus sur l'appareil (`artPdf`) ; rien ne part.
- **Structure** : les remarques de `reviewNotes`, les mêmes que dans l'éditeur.
- **Relecture par une IA** (A1279).
- « Voir dans l'aide » marque le bloc concerné.

Au téléphone, Valeurs, Structure et « Voir l'aide » sont des rangées résumées qui ouvrent leur liste (comme le
sommaire de l'éditeur, A997) ; au bureau, des sections à plat sous leur intitulé en capitales.

Trois issues : « Intégrer en brouillon » (l'atelier n'est pas rejoué : `_importLots(…, pre)` reçoit la sélection et la
destination déjà décidées, puis `migrate`, règle 5), « Corriger dans l'éditeur » (la même écriture, puis l'éditeur),
« Jeter » (demandé ; ✕ et Échap passent par lui). L'aide écrite porte `ai:true`, qui se lit dans son état
(« brouillon · mis en forme par une IA ») — le même indicateur que le protocole d'A900, gardé par `migrate` seulement
s'il vaut `true`.

« ‹ À traiter » vient au lot v6.42, avec la file des aides écrites par l'IA branchée. « Voir l'aide entière » : A1280.

## A1279 — La relecture par une IA, par copier-coller

**Décision.** Facultative, en trois étapes sous « Faire relire par une IA · facultatif » : « Copiez la demande de
relecture » (l'aide et, s'il y en a, le texte des sources y sont déjà), « Collez-la dans votre IA, rien à joindre »,
« Collez sa réponse ici ». Le contrat (`IA_CONTRAT_REVUE`, `revueDemande`) : quatre sortes de remarques (« Manque »,
« Diffère », « Ordre », « Sous stress ») ; chacune CITE l'aide ou la source mot pour mot ; son texte ne porte AUCUN
nombre ; aucune valeur, aucune correction, jamais « l'aide est juste ». `revueParse` écarte une remarque dont la
citation n'est retrouvée ni dans l'aide ni dans la source (`iaCite`), ou dont le texte porte un chiffre, et dit combien
ont été écartées ; 12 au plus. « Ignorer » retire une remarque ; « Refaire » rouvre les étapes. Sans source, la demande
le dit et l'IA ne relit que l'ordre et la longueur.

**Formes écartées.** Une relecture qui corrige l'aide elle-même (une réécriture n'est plus une relecture, et ses
valeurs ne seraient plus celles que l'utilisateur a demandées) ; un « score » de l'aide (une évaluation par le
logiciel, § 2).

## A1280 — « Voir l'aide entière (Liste · Page · Schéma) » depuis la revue

**Origine.** Remarque de l'auteur sur la PR de ce lot, qui disait l'écart : « il faut pouvoir avoir la vue
liste/page/schéma ».

**Décision.** Sous le résumé de l'aide (au bureau, en bas de la colonne ; au téléphone, dans « Voir l'aide »), « Voir
l'aide entière (Liste · Page · Schéma) › » ouvre la feuille de « Tout voir » (`openPlanSheet('tout')`) sur l'aide de la
revue, qui n'est pas encore enregistrée : elle y est PRÊTÉE comme l'aide d'« Apprendre » (A907, `_pmPret`) et rendue à
la fermeture. La feuille, déclarée après la revue, s'ouvre au-dessus d'elle (A616) ; la fermer ramène à la revue. Une
aide sans algorithme n'a que sa Page (« Voir l'aide entière (Page) »). Rien n'est écrit.
