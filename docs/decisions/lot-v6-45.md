# Lot v6.45 — Un dialogue avec l'IA, plus un cul-de-sac (A1289)

**Origine.** Échec réel de l'auteur, le 15/12/2026, capture d'iPhone à l'appui : « Claude n'a pas rendu une aide (elle pose
peut-être une question). Copiez la demande pour lui répondre. » Recopiée à la main, la même demande a obtenu neuf
questions, chacune avec un choix proposé (« Une fiche ou trois ? », « Propofol : “diminuer dose de 80 %” — laquelle ? »,
« Anaphylaxie absente de la source »…). Demandes de l'auteur : rendre le flux « plus fluide, intuitif, résilient » ; « être
adaptatif en fonction de ce que répond l'IA, en lien avec l'utilisateur, et pas juste s'efforcer à pondre bêtement quelque
chose » ; une barre de progression ; « un prompt commun au copier-coller et à l'IA dans l'app, addendum si c'est l'app qui
gère » ; gérer toute erreur (réseau, quota, inattendue) avec possibilité de relancer ; estimer ce que ça coûte, « pas de
prix ». Planches 6 et 7 de https://claude.ai/artifact/V9EKtsuXQyMo28YvLvcSro, validées (« on fait comme ça »), avec les
trois options proposées.

**La cause.** La consigne `AI_PROMPT` dit « questionne-moi d'abord si une information manque, si le document se
contredit… ». Avec l'IA branchée, l'application attendait une aide, jetait la réponse (on ne voyait même pas la question)
et affichait le même message pour un JSON simplement abîmé. L'étape 2 restait grise.

## A1289 — L'IA a le droit de demander ; l'application lui donne la parole

**Décision.**

- **Une consigne commune, un addendum** (`iaDemandeEcrire`, `iaAddendumApp`, `iaEchangesTxt`). La demande à copier-coller
  est la consigne de toujours (`AI_PROMPT`, `AI_PROMPT_PROTO`) ; l'application y ajoute seulement la FORME de ce qui lui
  revient : ses questions rangées `{"questions":[{"q","propose"}]}` (douze au plus), sinon l'élément ; pour une aide, ce
  qui reste incertain dans `"doutes"`. Puis nos échanges, puis la phrase des sources. Modifier la consigne = modifier
  `AI_PROMPT` ou `AI_PROMPT_PROTO` : les deux chemins suivent. `protoIaDemande` perd son `srv`.
- **Le dialogue dans la feuille** (planche 6 A, `crtAttente` à l'état `questions`). L'étape 2 dit « Claude pose n
  questions » (« ? ») ; les questions une par rangée, « Proposé : … », « ✓ OK » choisi d'office ou « Autre… » qui ouvre un
  champ ; trois montrées, « + n autres questions ». « Répondre et écrire l'aide » renvoie la demande, ses questions et vos
  réponses (« OK » = sa proposition ; une question sans proposition laissée vide = « fais au plus prudent, et dis-le ») ;
  « OK pour tout » accepte tout et interdit une nouvelle question ; « Plus tard » laisse l'entrée dans « À traiter »,
  réponses en cours comprises. Plusieurs allers-retours possibles (huit échanges gardés). Une réponse en phrases (ni
  aide, ni questions rangées) est montrée telle quelle (`.crt-say`), avec un champ pour répondre : on voit toujours ce
  que l'IA a dit.
- **Les doutes en tête de la revue** (planche 6 B, groupe `d`, « △ Doutes de Claude ») : en ambre, nommés comme venant de
  l'IA, jamais mêlés aux remarques de la relecture (option 1 de la planche 7).
- **Un tour d'écriture, rejoué** (`iaEcrireTour`, `iaTour`, `iaRepondre`, `iaReessayer`, `_atrMem`). Les deux portes
  préparent l'entrée, puis le même tour sert à écrire, à répondre, à réessayer. Les sources restent en mémoire (fichiers
  compris) tant que l'application est ouverte ; après une relance, leur texte gardé suffit si la source en a.
- **Résilience** (planche 6 C, planche 7 § 4-5). Le tour ne lève jamais vers l'interface : tout devient un état. Réseau
  ou fournisseur muet : relancé une fois de lui-même après 3 s. Appareil hors ligne, IA plus branchée, session en cours,
  plafond : dit avant d'envoyer. JSON presque juste : lu tel quel (virgule finale, `jsonSouple`) ; abîmé : une demande de
  remise en forme, le JSON joint comme DONNÉE (`IA_REPARER`). Chaque échec a son titre (`IA_TITRE_KO` : « Pas de
  réponse », « Plafond du jour atteint », « L'aide est trop longue pour une réponse »…), l'étape qui a échoué porte « ! »
  en ambre, « Voir sa réponse » quand elle est illisible, la consigne à préciser et « Réessayer » sauf quand réessayer
  ne peut rien (clé, règle, plafond : `iaRelancable`), « Finir par copier-coller » qui copie la demande ET nos échanges
  (`atrDemande`). Une erreur imprévue est attrapée (« Erreur inattendue »). Une écriture coupée par la fermeture de
  l'application revient « interrompue », relançable (`sanitizeAtr` ; avant, elle était perdue).
- **La barre d'avancement** (`crtPct`, `[data-crtprog]`, `role="progressbar"`) : une ESTIMATION au temps — aucun
  fournisseur ne dit où il en est —, qui approche 95 % sans l'atteindre (constante de 55 s pour une aide, 75 s pour un
  protocole, 20 s pour la relecture), et le temps écoulé dessous ; le texte dit « une estimation ».
- **Ce que coûte une demande, avant d'envoyer** (`iaEstimTok`, `crtSrvEstim`, `[data-crtestim]`) : « Environ N tokens
  envoyés par demande, plus la réponse (une estimation) », au millier, à 3,5 caractères par token et 1 600 tokens par page
  ou image lue en image. Jamais de prix (A896, confirmé par l'auteur). « Moins cher : faire par copier-coller, avec votre
  abonnement de chat » (`[data-crtcc]`).
- « À traiter » compte les questions en attente (`atrN`) ; une rangée en cours, en questions ou en échec rouvre la feuille
  (`atrVoir`, `[data-atrv]`).

**Formes écartées.** Supprimer l'exception « questionne-moi d'abord » pour l'IA branchée (forcer l'écriture) : refusé par
l'auteur (« pas juste s'efforcer à pondre bêtement quelque chose »). Un prix en euros : refusé (A896, et l'auteur). Un
compte exact des tokens par l'API de comptage de Claude ou Gemini : proposé, « pas la peine ». Une barre qui prétend
mesurer l'avancement réel : aucune source ne le permet.

**Vérifié.** `tests.html` (`iaDemandeEcrire`, `aideIaLire`, `protoRepLire`, `crtPct`, `iaEstimTok`, `sanitizeAtr`) ;
`audit-doctrine`, section « IA · A1289 » au téléphone et au bureau : estimation sans prix, barre et temps écoulé, cinq
questions (trois montrées, « + 2 autres »), « Autre… » focalisé, nos échanges dans la demande suivante, doutes en tête de la
revue, échec réseau relancé une fois puis « Réessayer » avec consigne précisée, réponse en phrases montrée, écriture
interrompue relançable, aucune requête hors de l'origine. Rien à faire sur le serveur : la fonction `ia` est inchangée.
