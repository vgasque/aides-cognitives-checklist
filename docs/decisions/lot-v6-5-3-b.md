# Lot v6.5.3 (b) — Apprendre : un texte à trous montre ce qui le précède (A1039)

## A1039 — Un texte à trous porte son contexte ; un fragment sans rien au-dessus n'est pas tiré (amende A853, A878)

**Constat.** L'auteur (capture, « Intoxication au Paracétamol · 1 sur 3 ») : « Réviser une aide ou un protocole sans
IA : parfois les textes à trous sont dénués de contexte. » L'écran ne montrait que `OU facteur V < ____ ET âge > ____`
puis « Vérifier » — la troisième rangée d'une liste de critères de transplantation, sans le titre de la liste ni les
rangées d'avant. Seul, ce critère ne se comprend pas : on ne sait ni de quoi il est l'alternative, ni à quoi il sert.

**Cause.** `apprExos` découpe le texte d'un protocole en sections (`#`, `##`, `###`) et fait un trou de **chaque
ligne** chiffrée, prise seule. Le seul contexte porté est le chemin de la section (`ctx`, A878) — vide quand la liste
n'est sous aucun titre de ces trois niveaux (un titre `####`, une ligne en gras ou une phrase « Critères … : » qui
l'introduit ne comptent pas comme section). Une rangée de liste, une ligne qui commence par « OU » ou « ET », une
phrase coupée sur deux lignes perdaient donc tout ce qui les rendait lisibles. Pour une aide, une étape « OU … » se
posait de même sans l'étape qu'elle prolonge.

**Décision.**
- **Un texte à trous montre ce qui le précède dans son bloc** (`apprAvant`, champ `avant` de l'exercice) : le bloc est
  la suite de lignes jusqu'à la ligne vide au-dessus. On montre la ligne qui l'**introduit** (la première ligne du bloc
  si ce n'est pas une rangée de liste, ou, juste au-dessus d'une ligne vide, une ligne terminée par « : », une ligne en
  gras seule, un titre `####`) et la **ligne juste avant** ; « … » entre les deux quand des rangées sont sautées. Deux
  lignes au plus, 80 caractères chacune (coupe en « … ») : un rappel, pas une relecture.
- Seulement là où le contexte manque : une **rangée de liste**, une ligne qui commence par un **mot de liaison**
  (`APPR_LIEN_RX` : ou, et, sauf, mais, ni, dont, soit, sinon ; `APPR_COND_RX` : si, puis, avec, sans) ou une **suite
  de phrase** (minuscule hors liste). Une phrase complète hors liste garde l'écran d'avant.
- **Un fragment sans rien au-dessus n'est pas tiré** : une ligne qui commence par « OU », « ET », « sauf »… et dont le
  bloc n'a aucune ligne avant elle ne fait pas d'exercice (`apprAvant` rend `null`). « Si », « puis », « avec »,
  « sans » ouvrent aussi des phrases complètes (« Si PAS < 90 mmHg : remplissage 500 mL ») : leur contexte se montre
  s'il existe, elles ne sont jamais écartées pour autant.
- **Aide** : le contexte reste le titre du bloc (`ctx`) ; une étape qui commence par un mot de liaison montre l'étape
  d'avant (texte et réponse attendue) ; la première étape d'un bloc qui commence ainsi n'est pas tirée.
- **Dessin** : sous le chemin de la section (`.su-s`, inchangé), les lignes d'avant en texte courant gris
  (`.ap-av` : `--t-item`, `--ink-2`), non éditables, puis la ligne à compléter en gras (`.ap-q`, inchangée). Rien
  n'est inventé : chaque ligne montrée est une ligne de l'auteur, passée par `mdStrip` et `esc()`.
- Les identifiants des exercices ne changent pas (`t<section>_<rang de ligne>`) : les résultats gardés (`ac-appr`)
  restent rattachés.

**Limite assumée.** La ligne d'avant peut porter elle-même une valeur qui fait l'objet d'un autre texte à trous de la
séance (« INR > 6,5 ») : c'est le texte de l'auteur, et le critère n'a de sens qu'avec elle.

**Formes écartées.**
- Fusionner la liste entière en un seul exercice à plusieurs trous : deux trous au plus par exercice (A853), et une
  liste de critères en compte souvent davantage.
- Montrer toute la section au-dessus de la ligne : cela devient la question ouverte de la section (« que
  retenez-vous ? »), et la ligne à compléter se perd au bas d'un long texte.
- Écarter toute rangée de liste sans titre : on perdait des repères posologiques complets (« - Adrénaline 1 mg »).

**Témoins.** `tests.html` : cinq tests sur un texte qui reproduit la capture (« Critères de transplantation : », puis
`- lactates > 3 mmol/L…`, `- INR > 6,5`, `- OU facteur V < 30 % ET âge > 30 ans`, un paragraphe « OU créatinine… »
isolé, une phrase « Si PAS… ») : la rangée « OU » porte la section, la ligne qui ouvre la liste, « … » et la rangée
d'avant ; la première rangée porte la ligne d'introduction seule ; « OU … » isolé n'est pas tiré, « Si … » l'est,
sans contexte inventé ; `apprAvant` (titre `####` au-dessus d'une ligne vide, ligne isolée, fragment seul, coupe à
80) ; une aide (étape « OU » qui montre l'étape d'avant, étape « ET » en tête de bloc non tirée). Vérifiés capables
d'échouer (`apprAvant` neutralisé → rouges). Section A853 et voisines d'`audit-doctrine` vertes ; capture à 390 px,
clair et sombre.
