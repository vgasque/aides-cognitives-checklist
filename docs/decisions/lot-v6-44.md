# Lot v6.44 — Créer un protocole avec l'IA branchée (A1288)

**Origine.** Retour de l'auteur du 15/12/2026 sur la v6.43, captures d'iPhone à l'appui : « Créer avec votre IA » montrait
deux écrans — « Aide » écrivait par l'IA branchée, « Protocole » renvoyait au copier-coller sous un autre titre (« Créer »,
« ‹ Autres méthodes »). Demande : garder le segmenté Aide · Protocole, et « pouvoir créer avec IA les protocoles
directement depuis l'app, comme pour les aides » ; décoller le rond ① et « Sources » du segmenté ; corriger la phrase
« … de l'application : et votre consigne ».

## A1288 — Le protocole s'écrit dans la même feuille « Avec votre IA »

**Décision.** Quand une IA est branchée, le segmenté de la feuille « Avec votre IA » (A1281) change ce que l'IA écrit,
jamais la feuille : « Protocole » garde le titre, les sources (« Ajouter un fichier » : un PDF ou une image, A757), « Ce
que vous voulez », « Arrive dans » et la phrase de ce qui part ; seul « Prendre un protocole de la bibliothèque » s'efface
(un protocole ne s'écrit pas d'après un protocole). Le bouton dit « Écrire le protocole ». Sans IA branchée, rien ne
change : la porte en étapes d'A1276.

- **Une demande, la tâche `proto`** (`protoEcrire`, `protoIaDemande`) : la consigne d'A900 (`AI_PROMPT_PROTO`, recopier
  chaque valeur à l'identique), ce que l'on veut, puis les sources — leur texte lu sur l'appareil, et les fichiers
  entiers chez qui les lit (`aideSrvEnvoi`, comme une aide). La fonction `ia` admet `proto` sous les bornes d'une aide
  (huit fichiers, 10 Mo, 32 000 tokens de sortie, jamais d'office) — à redéployer.
- **Pas de relecture d'office, pas d'écran de revue.** La revue d'un protocole existe déjà, et c'est celle d'A900 : le
  brouillon étiqueté « mis en forme par une IA », et le contrôle des valeurs de l'éditeur contre le texte des PDF joints.
  Une relecture par l'IA ferait une seconde demande pour redire, moins sûrement, ce que ce contrôle mesure.
- **Les PDF sources joints d'office.** La note d'A900 demandait de « joindre ensuite le document source » : l'application
  le fait. Les octets de chaque PDF ajouté (15 Mo au plus, `MAX_PDF_BYTES`) sont gardés EN MÉMOIRE avec la demande
  (`x.pdfs`, jamais dans `ac-ia-atraiter`) et entrent avec le brouillon par le chemin de tout import (`_importLots` sans
  atelier, `importAtts`, identifiants neufs) — donc par `migrateProtocol` (règle 5) et sous le plafond de documents.
  Une image ne se joint pas : un protocole n'a pas de document image.
- **L'attente, en trois étapes** (`crtAttente`, `k:'p'`) : « Sources lues sur l'appareil », « Claude écrit le
  protocole » (1 à 3 minutes), « Le brouillon s'ouvre, vos PDF joints ». Feuille ouverte, le brouillon s'ouvre seul ;
  fermée, il attend dans « Suivi › À faire › À traiter » (« Brouillon · titre », A1283), et s'y ouvre. Après un
  rechargement, ses PDF (qui n'étaient qu'en mémoire) ne suivent plus : il entre sans eux. Un échec se dit et garde « Copier
  la demande » (la consigne d'A900 et celle de l'utilisateur : on finit par copier-coller). Jamais pendant une session.
- **Une réponse sans titre `#`** n'est pas un protocole (l'IA pose sans doute une question) : échec dit, rien n'est écrit.

**L'écart sous le segmenté.** `.ai-card p` (spécificité 0,1,1) écrasait la marge haute de `.crt-lbl` et de `.crt-note`
(0,1,0) : « Sources » et le rond ① étaient collés au segmenté, la note collée à la zone de dépôt. Le segmenté de la feuille
porte 16 px dessous (`#createBody>.seg`), l'intitulé et la note retrouvent leur marge (`.ai-card .crt-lbl`,
`.ai-card p.crt-note`). La taille de la note ne change pas.

**La phrase de ce qui part.** Sans source, elle disait « … de l'application : et votre consigne » ; elle dit « vos sources
et votre consigne », puis l'énumère dès qu'une source est là. Pour un protocole : « l'écriture en fait une ».

**Formes écartées.** Une feuille pour le protocole sous un autre titre (l'état d'avant : deux écrans pour un seul geste,
c'est ce que l'auteur a relevé) ; la revue d'A1278 adaptée aux protocoles (un écran de plus avant le brouillon, quand
l'éditeur fait déjà le contrôle des valeurs) ; garder les PDF dans « À traiter » (le stockage local n'est pas fait pour
des mégaoctets, et un document joint passe par `attPut`).

**Vérifié.** `audit-doctrine` « IA · A1288 » (téléphone et bureau : 16 px sous le segmenté avec et sans IA branchée, la
feuille, une demande `proto` avec le PDF entier, le brouillon ouvert, étiqueté, le PDF joint et stocké) ; `tests.html`
(`protoIaDemande`, `sanitizeAtr` qui garde la nature et jamais les PDF) ; `npm run test:fn` (la tâche `proto` admise
avec ses sources, refusée sans elles ou d'office). Pas vérifié : un vrai fournisseur, WebKit, un iPhone.
