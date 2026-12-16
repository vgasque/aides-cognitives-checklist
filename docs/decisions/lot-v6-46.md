# Lot v6.46 — Les critères d'entrée d'une aide : groupes et valeurs

**Origine.** Question de l'auteur : « Revois les critères d'entrée pour les aides : faut-il les garder en uniligne ? (ex
tableau, multilignes ?) ». Puis : « fais un audit sur ce genre d'aide cognitive car des fois ce sont des scores, des
tableaux, des listes ». L'audit (maquettes à l'appui) a relevé six formes réelles de condition d'entrée — faisceau,
tous requis, n parmi m, alternatives « ou », seuils par tranche, score à points — et cinq défauts de l'app : le
compte de « Quand l'utiliser » comptait les intertitres, la Page imprimait une case devant « ET » ou « OU », la logique
ne se voyait pas, les valeurs n'avaient pas de colonne, le prompt de l'IA se contredisait (« un critère cochable par
ligne » / « pas de case »). Trois options : A (rien qu'un intertitre), B (groupes et valeurs), rien. **L'auteur a
choisi B** le 16/12/2026 : « OK bon go pour B, garde toi le calcul de score dans un coin de ta tête ».

## A1305 — Les critères d'entrée se rangent en groupes, à règle dite en mots, et portent une valeur

**Décision.**
- **Le critère reste une ligne.** La règle « un critère, une ligne » tient : une ligne longue passe à la ligne, elle
  ne devient ni tableau ni texte libre.
- **Une valeur à droite.** Un critère peut porter une valeur (seuil, points) : c'est son `expect`, écrit après « :: »
  comme pour une étape (`stepCR`). En lecture elle s'aligne à droite en gras chiffré (`.ev`) ; dans l'éditeur, elle se
  lit à droite au repos (`.li-vr`) et se modifie dans un champ pleine largeur au focus (`input.li-val`, `data-lval`).
- **Des groupes, un seul niveau.** Un item `role:'entry'` qui porte `grp:{r, n?, s?}` est l'EN-TÊTE d'un groupe ; son
  titre est son `do` (facultatif). Les critères qui suivent lui appartiennent jusqu'à l'en-tête suivant. Deux groupes
  à la suite se lisent « ou ». Pas de sous-groupe.
- **La règle dans un jeu fermé** (`ENTRY_REGLES`) : `tous` « Tous », `un` « Un seul suffit », `n` « Au moins n parmi
  m » (n de 1 à 20, m compté), `tranche` « Selon la tranche », `score` « Score · ‹seuil écrit par l'auteur› » (60
  caractères). `entryGrpSan` ramène tout le reste à rien : un `grp` illisible ne fait pas un en-tête.
- **L'app RECOPIE, elle ne calcule rien.** Les critères d'entrée ne se cochent pas ; aucun total, aucun « rempli »,
  aucune tranche déduite. § 2 réglementaire écrit avant le code.
- **Le compte** de « Quand l'utiliser », du journal et du sommaire de l'éditeur ne compte que les critères, jamais les
  en-têtes (`entryGroupes().n`, `confNb`).
- **La Page** : un en-tête est une ligne sans case (titre, « · règle »), « ou » entre deux groupes ; seuls les
  critères ont une case, la valeur à droite.
- **L'éditeur** : « ＋ Grouper les critères » (le premier groupe, règle « Tous », prend les critères déjà écrits), puis
  « ＋ Ajouter un groupe « ou » » ; l'en-tête porte son titre, le sélecteur de règle, « au moins n » ou le seuil du
  score ; un critère du groupe est en retrait, filet à gauche. À l'enregistrement, un groupe sans critère part.
- **L'import et l'IA** : dans `confirmation`, un objet `{"groupe":"…","regle":"tous|un|n|tranche|score","n":2,
  "seuil":"…"}` ouvre un groupe (`migrate`, voie v3/IA) ; `AI_PROMPT` le décrit et dit que l'app n'additionne rien ;
  les en-têtes ne comptent pas dans la limite de 7 critères, et un score se recopie en entier.
- **L'aide d'exemple** « Anaphylaxie » prend les critères de la WAO 2020 : « Critère 1 · début aigu (minutes à heures) » (Tous), « ou », « Critère 2 »
  (Un seul suffit), « Hypotension » portant « PAS < 90 mmHg ou −30 % ».
- **Aucun champ ne part** (règle 12 non engagée) : `grp` s'ajoute, un client antérieur lit l'en-tête comme un critère.

**Formes refusées.** Un tableau libre dans la carte « Quand l'utiliser » (illisible au téléphone, sans structure pour
la Page ni pour l'IA). Plusieurs niveaux de groupes (« (A et B) ou (C et D) » s'écrit déjà en deux groupes). Cocher
les critères d'entrée.

**Mis de côté par l'auteur : le score calculé.** Cocher ou saisir des critères pour obtenir un total, une tranche ou
une conclusion (« score ≥ 3 : difficile ») ferait de l'application un dispositif médical : règle 11 du règlement
2017/745 et manuel des cas limites MDCG — un calculateur de score clinique est qualifié dispositif, classe IIa au
moins, et la responsabilité du médecin ne change pas cette qualification. Seule voie relevée sans marquage CE :
l'exemption de l'article 5.5 (dispositif fabriqué et utilisé dans un même établissement de santé, avec système
qualité, justification et déclaration publique). Comme A901 : rien n'est construit ; l'évaluation réglementaire
dédiée (§ 2, « Ce qui ferait basculer ») vient AVANT tout code. Le modèle de B ne l'empêche pas : la règle `score`,
son seuil et les valeurs des critères sont déjà là, en texte.

**L'écran d'entrée au téléphone.** À 390 × 844, les critères de l'exemple tiennent avant les gestes à retenir,
qui restent au-dessus du bouton « Démarrer » du quai (section « CHAPEAU » d'`audit-doctrine`) : « début aigu »
est donc dans le titre du groupe 1, pas une ligne de plus.

**Témoins.** `tests.html` : `entryGrpSan`, `entryGroupes`, `entryOf` (critères hors groupe, groupes, compte, valeur),
`entryRegleTxt`, `entryLignes`, aller-retour par `migrate` (`grp` sur une entrée seulement) ; `audit-prompt` : le
prompt décrit les groupes et sa forme passe `migrate`.
