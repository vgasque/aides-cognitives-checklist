# Lot v6.5.3 — retours de l'auteur (A1038-A1040)

> Fichier normatif. Les numéros A sont des adresses : ne jamais renuméroter.

## A1038 — Un cas de la semaine n'est écrit qu'une fois : revu, repris, jamais redemandé (amende A895)

**Constat.** L'auteur : « Bug réviser « Cette semaine » : même quand j'ai fini de réviser il me le propose toujours
et pire quand je clique dessus il contacte de nouveau l'IA pour réviser donc consomme des tokens, c'est normal ? »

**Cause.** Deux défauts, tous deux dans la doctrine même d'A895 :
- « ✓ fait cette semaine » ne s'inscrivait qu'au JUGEMENT (« Alors, vous l'aviez ? » → `apprNote`). Qui lisait la
  correction (« Votre texte », la relecture de l'IA) puis touchait « Arrêter », ou ouvrait l'aide, laissait le cas
  « à faire » : la rangée continuait de le proposer. Et la rangée faite gardait la même forme qu'une rangée à faire.
- A895 disait « il reste rejouable : un nouveau cas est alors écrit ». Toucher la rangée appelait donc toujours
  `iaAsk('cas', …)` — fait ou non, commencé ou non : chaque toucher était une demande, donc des tokens. Le texte rendu
  par l'IA n'était gardé nulle part.

**Décision.**
- **Le texte du cas est gardé avec la semaine, par lieu** (`appr.sem.c[lieu] = {id, s, q, ch}` : l'élément, la
  situation, la question, le chapitre s'il y en a un). Il est écrit à la réception de la réponse de l'IA, pour un cas
  de la semaine seulement (le choix libre « Un autre cas clinique » ne change pas). Une semaine nouvelle l'efface,
  comme `appr.sem.f` (`apprSemCur`).
- **Toucher la rangée rejoue ce texte, sans aucune demande** (`apprCas` : `apprSemGarde`, pure) si le cas gardé est
  de cette semaine, de ce lieu ET de cet élément — sinon (élément écarté, liste changée) une demande, comme avant. Le
  chapitre gardé est retrouvé par son titre ; disparu du protocole, le cas est redemandé. Un rejeu ne compte pas comme
  un cas joué (`appr.cas`, `appr.ch` ne bougent pas).
- **La rangée dit ce qu'elle fera** : « ✓ fait cette semaine · revoir le cas » ; « commencé · reprendre le cas » ;
  sinon, inchangé, « cas fictif, écrit par votre IA quand vous le touchez ».
- **Le cas est fait dès que la correction est montrée** (`apprSemFait`, à « Voir le texte » et à « Faire relire par
  l'IA ») — le jugement l'inscrit encore, sans double compte.
- **Seul « Changer de chapitre »**, geste explicite qui demande un autre cas, écrit un nouveau texte (et remplace le
  gardé). Rejouer un cas différent de la même semaine passe par « Un autre cas clinique ».
- **Ce qui est gardé passe par `sanitizeAppr`** : les trois lieux seulement, identifiant sûr (`safeMetaId`,
  `badKey`), situation et question non vides, bornées (1 800 et 240 caractères, les bornes d'`iaCas`), sans caractère
  de contrôle ; trois cas au plus, sur l'appareil (`ac-appr`, déjà dans `WIPE_SPACE_KEYS`), jamais envoyés. L'affichage
  passe par `esc()` comme avant. Rien ne change en session (`apprLive` coupe tout, A856) ni sur le réseau.

**Statut réglementaire (§ 2).** Inchangé : le texte rejoué est celui qui a été contrôlé à sa réception (`iaCas`, aucune
dose) ; rien de nouveau n'est écrit ni déduit.

**Témoins.** `tests.html` : `sanitizeAppr (A1038)` (lieux, identifiant, bornes, caractères de contrôle ; semaine hors
format sans cas) et `apprSemGarde (A1038)` (même semaine, lieu et élément seulement) ; le témoin d'A895 sur l'état vide
porte désormais `c`. `audit-doctrine`, section A855, contrôle « A1038 » : le cas fait se revoit sans ouvrir la fenêtre
de l'IA, avec le même texte ; un cas commencé puis arrêté dit « reprendre le cas » et se rejoue sans demande ; « Voir le
texte » puis « Arrêter » le dit fait ; le texte est dans `ac-appr`. Éprouvés : rejeu et `apprSemFait` neutralisés, les
deux témoins passent au rouge.

**Formes écartées.** Retirer la rangée faite (on veut pouvoir revoir son cas). Redemander un cas neuf au toucher d'une
rangée faite, même avec confirmation (la dépense doit rester un geste qui le dit : « Un autre cas clinique » existe pour
cela). Garder le texte sur le serveur (A895 : le texte est écrit pour chacun, il reste sur l'appareil).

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

## A1040 — Le plafond des images se dit comme un TOTAL, et l'exemple montré est la plus lourde des plus touchées

*Précise A759 (lot v5.135) : le plafond, son calcul et l'échelle de compression ne changent pas.*

**Constat (l'auteur, à l'import d'un export Notion).** « Taille des images marquées > 10 Mo mais chaque image
séparément ne fait pas 10 Mo. Et pour l'exemple il me donne une image de 205 Ko alors qu'il existe des images plus
lourdes. »

**Ce qui a été vérifié — le calcul est juste.** Reproduction dans Chromium (sonde jetable) : une page Notion `.md` et
ses images (PNG bruités, dans un `.zip` construit par `zipBuild`), lue par le vrai chemin (`readImportFile` →
`notionRefs` → atelier). Trois cas : 6 images (2,2 Mo une fois réduites), 12 images (6,2 Mo), 24 images de 165 à
670 Ko (11,4 Mo). Dans les trois, `imgsOctets` de la rangée est exactement la somme des octets de SES images
(`imgOctets`, base64 décompté — pas l'inflation d'un tiers), chaque image comptée une fois (une image citée deux fois
dans la page n'est lue qu'une fois, `notionImgPaths`), aucune image d'une autre page de l'export. Seul le 3ᵉ cas
porte la bande. Pas de défaut de calcul : il y a bien plus de 10 Mo d'images **au total** dans l'élément.

**Cause 1 — les mots.** La tête de la bande disait « △ Images au-delà de 10 Mo · 11,4 Mo », la feuille « Les images
dépasseraient 10 Mo » : cela se lit « des images de plus de 10 Mo ». L'auteur cherchait l'image fautive, qui n'existe
pas — c'est la somme qui dépasse, par aide ou par protocole.

**Cause 2 — l'exemple.** Les trois images du « détail à 100 % » (`imgPlanDit`, `top`) étaient classées par marche la
plus forte, puis par **gain relatif**. À marche égale, une capture légère (205 Ko, qui gagne 20 %) passait devant une
photo de 2 Mo (qui gagne 12 %) : l'exemple n'était pas l'image que l'auteur sait lourde. Mesuré sur le 3ᵉ cas :
exemples 620, 643, 596 Ko alors que la plus lourde touchée pesait 670 Ko.

**Décision.**
- La tête de la rangée de l'atelier : « △ 24 images · 11,4 Mo au total — 10 Mo au plus par protocole » (« par aide »
  pour une aide ; versée dans un protocole existant, c'est le protocole qui compte) — `imgTeteTxt`, `z.n`. Le segmenté
  s'annonce « Images : 10 Mo au plus au total ».
- La feuille « Compresser les images ? » : titre « Les images dépasseraient 10 Mo au total » ; la ligne de contexte
  « titre · n images · x Mo au total » (`imgTotTxt`) ; la limite « Limite : 10 Mo d'images au total par protocole,
  toutes images confondues. » (`imgLimTxt`).
- L'exemple : marche la plus forte d'abord (une image réduite reste devant, c'est elle qui peut perdre en netteté),
  puis **la plus lourde avant compression**, puis l'octet gagné. Le gain relatif ne départage plus.
- Le compteur de la carte (`imgJauge`, « △ 12,4 / 10 Mo d'images ») ne change pas : sur la carte, le poids est lu
  à côté du nombre d'images, il n'a pas été mal compris.

*Formes écartées.* Montrer la seule plus lourde, quelle que soit la marche (une image réduite à 860 px est celle qu'il
faut comparer d'abord) ; un plafond par image (la limite d'A759 est ce qui part au serveur pour un élément, la somme).

**Témoins.** `tests.html` A1040 : à marche égale l'exemple est la plus lourde (2 100 · 1 200 · 207 Ko), une image
réduite passe devant ; les phrases de la tête et de la limite ; une page Notion compte ses images une fois chacune,
sans celles d'une autre page. Vérifié capable d'échouer (ancien tri rétabli → 1 rouge). `audit-doctrine` « A759 »
(atelier) : la tête dit le nombre et le total, et l'exemple de « Comparer » est la plus lourde de la marche la plus
forte.

**Rectificatif à la fusion (A1040)** : la feuille de compression disait « n images réencodées à qualité 70 % » quand
une partie l'était à 78 % — `imgPlanDit` rend aussi la borne haute (`qMax`), et la phrase dit la plage
(« qualité 70 à 78 % ») quand elles diffèrent.
