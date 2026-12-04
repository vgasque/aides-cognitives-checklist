# Lot v6.6 — la veille trouve ses termes, une lecture porte l'article (A1041-A1043)

> Fichier normatif. Les numéros A sont des adresses : ne jamais renuméroter.

Demande de l'auteur (04/12/2026), après proposition : « Chantier 1 et 2 avec envoi pdf aux IA et mets note pour que
l'utilisateur vérifie lui-même s'il a le droit d'envoyer le pdf à l'IA ou non, petite note ». Le chantier 1 répond à
« pour la veille des fois le titre ne dit pas tout (ex : traumatisme du membre inférieur) […] pourquoi ne pas intégrer
des MeSH terms automatiquement trouvés ? » ; le chantier 2 à « pas de possibilité pour la veille d'intégrer le PDF de
l'article pour la lecture ? ou convertir le PDF en texte avec l'outil de Microsoft ».

## A1041 — Quand le titre ne suffit pas, l'app propose des termes (complète A885, A888)

**Constat.** Beaucoup d'éléments restent « À régler » : leur titre, en français, donne peu d'articles (`rare`) ou des
articles aux sujets dispersés (`flou`, aucun descripteur porté par 60 % d'entre eux). Un protocole fait d'un seul PDF
n'a que son titre (A877 : le contenu ne part jamais). Pour `flou`, la recherche avait pourtant les bons descripteurs
sous la main — elle les jetait.

**Décision.**
- `veilleMesh(…, false)` rend, avec le terme sûr, les **cinq descripteurs les plus fréquents** portés par deux articles
  au moins, et leur compte (`veilleSugg`). Ils sont gardés avec le cache de l'élément (`veille.ca[id].s`, `.sn`,
  nettoyés par `veilleSuggOk`).
- Ils ne sont **pas adoptés d'office** : la règle d'A885 tient (un terme n'est pris sans geste que s'il est sûr). Ils
  sont **proposés** dans le réglage de l'élément, en pastilles « ＋ Leg Injuries · 6 sur 14 » ; un toucher en choisit
  un et l'élément passe « À la main » avec ce terme ; en « À la main », les autres restent proposés.
- Rien de plus ne part : ces descripteurs viennent de la recherche déjà faite. Un élément `flou` d'avant la v6.6 (sans
  propositions) se recalcule une fois, à sa prochaine recherche.

**Formes écartées.** Adopter d'office le plus fréquent (renverserait A885 : « Humans » ou un sujet voisin seraient
pris) ; une table français → MeSH embarquée (un lexique à tenir, la forme refusée d'A877 ; seuls les sigles ont la
leur, A885 § 4) ; proposer aussi pour `rare` (moins de trois articles : des comptes qui ne disent rien).

## A1042 — Chercher un terme MeSH, « À la main »

**Décision.** Dans le réglage « À la main », un champ « Chercher un terme MeSH (en anglais) » et « Chercher dans
MeSH » : l'app demande à PubMed (`db=mesh`, `esearch` puis `esummary`, 350 ms entre les deux) les descripteurs qui
répondent au mot écrit, et les montre en pastilles ; un toucher ajoute le terme (six au plus). Seuls les descripteurs
reviennent (`veilleMeshNoms` : identifiant `D…`, pas les concepts supplémentaires `C…`).
- **Un geste, jamais à chaque lettre** : « Chercher » ou Entrée. Entrée dans ce champ cherche et n'enregistre pas la
  fenêtre (`stopImmediatePropagation` : la recherche redessine la fenêtre, le focus quittait le champ et la touche
  Entrée du dialogue enregistrait — mesuré).
- **Ce qui part** : le mot écrit, rien d'autre. Registre § 3.4 et la phrase de la page « Veille » le disent.

**Non vérifié.** La forme de la réponse `esummary` de la base MeSH (`ds_meshui`, `ds_meshterms`) est celle de la
documentation des E-utilities ; ce bac à sable n'atteint pas PubMed. Le témoin la simule ; à confirmer sur un appareil.

## A1043 — Une lecture peut porter l'article : son texte toujours, le PDF chez qui le lit (amende A872)

**Constat.** La lecture par l'IA branchée ne voit que le résumé de PubMed (A872) : ni tableaux, ni méthodes, ni
résultats détaillés. Une parution de la HAS ou de la revue de la SFMU n'avait pas de lecture du tout (pas de résumé).

**Sur l'outil de Microsoft (MarkItDown).** Écarté pour l'application : c'est un programme Python, il ne tourne ni dans
la PWA ni dans la fonction `ia`. Pour un PDF, son convertisseur intégré extrait le texte ; une structure fiable des
tableaux passe par des services payants dans le cloud (Azure), et il n'extrait pas les images d'un PDF. Il reste
**utilisable par l'utilisateur, sur son ordinateur** : « Coller le texte… » accepte ce qu'il produit (tableaux en
Markdown compris).

**Décision.**
- « Lire avec une IA » (geste de l'utilisateur, `choix:true`) s'ouvre sur **le choix de ce que l'IA lit** — « Lire le
  résumé » (comme avant), ou l'article, sous « L'article, si vous l'avez » : **« Joindre le PDF… »** (lu SUR
  L'APPAREIL par pdf.js, `artPdf` ; 400 pages lues au plus) ou **« Coller le texte… »** (`#iaArtTa`). Rien ne part
  avant « Lire ». La lecture d'office (A893) et la veille app fermée (A897) ne passent pas par là : elles lisent le
  résumé, jamais un article.
- **Le texte part toujours** (`doc.t`, `artTexte` : 90 000 caractères au plus, la coupe dite) : c'est sur lui que
  chaque « src » est retrouvée à la lettre (`iaLire(o, texte, art.t, true)`) — l'accès est « texte », connu. Un PDF
  sans texte (pages scannées) est refusé : rien sur quoi vérifier.
- **Le PDF part EN PLUS** (`doc.pdf`, base64) chez **Claude, Gemini et ChatGPT** (`IA_PDF_OK`, côté serveur `PDF_OK`)
  — « Joindre aussi le PDF », coché d'office, décochable : l'IA voit tableaux et figures. 10 Mo et 100 pages au plus,
  sinon le texte seul, et l'écran le dit. **Mistral ne reçoit jamais le PDF** (texte seul, dit). Le PDF éclaire l'IA,
  il ne fonde rien : le contrat (`IA_CONTRAT_ART`) exige une phrase du TEXTE de l'article, jamais une cellule ou une
  figure redite.
- **Une note, pas une barrière** (demande de l'auteur) : sous le choix, « Vérifiez que vous avez le droit de
  transmettre cet article à une IA : sa licence (accès libre, CC-BY…) ou l'abonnement de votre établissement le dit.
  Il part chez ‹ fournisseur › ; l'application ne le garde pas. »
- **Le serveur** (`supabase/functions/ia`, à **redéployer**) : `doc` n'est admis que pour `lire`, jamais avec `auto` ;
  texte de 200 à 90 000 caractères ; PDF qui commence par `%PDF-`, en base64, 10 Mo au plus ; corps de 14,5 Mo au plus
  pour cette seule forme (200 Kio sinon). Avec un article, aucun résumé n'est demandé à PubMed et aucun numéro n'est
  exigé ; l'article est ajouté à la demande sous `=== ARTICLE (joint par l’utilisateur) ===` ; la réponse dit `art` et
  si le PDF est parti (`pdf`). Rien n'est gardé.
- **Un serveur pas encore redéployé** ignore `doc` et lirait le résumé (numéro PubMed présent) : l'app exige `art:true`
  dans la réponse, sinon elle refuse et le dit (`iaErrMsg('art')` : « Le serveur de l'application ne sait pas encore
  lire un article joint… ») — jamais une lecture du résumé présentée comme celle de l'article.
- **Copier-coller** : la demande copiée porte le texte de l'article (le serveur ne peut pas l'ajouter) ; la réponse
  collée passe le même contrôle sur ce texte.
- **Les parutions de la HAS et de la SFMU** se lisent désormais : sans numéro PubMed, sur l'article joint (« Lire le
  résumé » n'est pas proposé ; « Par copier-coller » reste). `iaLireD` ne fabrique plus de numéro pour elles.
- **Après une lecture d'office**, « Voir la lecture » propose « Lui faire lire l'article… » (le même choix).
- Registre RGPD § 3.7 (une ligne au tableau, un paragraphe) et § 2 (grille repassée) : écrits avant le code.

**Non vérifié sur un projet Supabase.** La limite de taille de requête d'une fonction Edge n'est pas documentée
au-delà de la mémoire : un PDF de 10 Mo (13,4 Mo en base64) est à éprouver sur le projet de test avant d'ouvrir la
fonction. Le banc `npm run test:fn` exécute le chemin (texte, PDF chez Claude, Gemini, ChatGPT ; jamais chez
Mistral ; refus des formes fausses) ; la forme exacte attendue par chaque fournisseur est celle de leur documentation.

**Formes écartées.** Convertir le PDF sur le serveur (une bibliothèque de plus, et le PDF y transiterait même pour
Mistral) ; envoyer le PDF SEUL, sans texte (aucune citation vérifiable) ; garder l'article pour une relecture (il
n'est pas à nous) ; une case « J'ai le droit » à cocher (une barrière de façade : l'app ne peut pas le vérifier,
l'auteur a demandé une note).
