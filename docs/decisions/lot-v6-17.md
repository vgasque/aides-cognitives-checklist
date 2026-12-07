# Lot v6.17 — La conduite : un geste par rangée, les dernières actions qui se retirent

Suite du lot v6.16, après le même arrêt cardiaque réel. L'auteur : « on dissocie : minuteurs, cycles d'un côté, cases
de l'autre… un écran clair pour gérer ma réa et revenir sur les aides » ; « annuler le dernier geste : peu clair, on ne
sait pas ce qu'on annule ; peut-on annuler autre chose que la dernière action ? ». Maquette validée par l'auteur
(canevas « Écran de conduite et refonte des étapes »). Ce lot en construit la PREMIÈRE version, au téléphone ; la
disposition large, les étapes refaites et « Régler » en session sont des lots suivants.

## A1176 — Le volet du téléphone devient « Conduite » : un compteur y est un geste

**Constat.** Le volet des minuteurs (A699, A701) montrait un compteur en tuile « − n ＋ 1 » : rien ne disait si c'était
le moment, « − » corrigeait le compte sans dire quelle action il défaisait, et le journal (une ligne par repère, avec
son ×) était sous le pli.

**Décision.** En étroit (volet de la capsule, `runtimePanel`), la tête du volet se nomme « Conduite », et l'ordre est
celui de la maquette : le CYCLE, les gestes, les dernières actions, puis les autres minuteurs (deux grilles : `tmReflow`
trie par conteneur). Sans compteur, rien ne change d'ordre.

- **Le cycle** : un minuteur BOUCLÉ est une carte pleine largeur (`timerCard(t,true)`, `.tm-big`) avec, dès qu'il
  tourne, « Cycle suivant » (`[data-tmnext]`) : le cycle repart maintenant, un cycle de plus au compte. En masse tonale
  — jamais un second bouton plein sous « Continuer » (doctrine « Saillance »). Le maintien de la carte reste.
- **Un geste** : chaque compteur est une RANGÉE (`gestRow`, `.gst`) — le compte, le nom (sa précision entre parenthèses
  passe dans le bouton : « ＋ 1 mg »), l'état en mots de A1175 en pastille — « C'est le moment » (bleu de l'action) /
  « Pas encore » (gris) (`gstTag`) —, « dernière fois il y a mm:ss » (`cnLogTxt` court), et UN bouton de 84 × 56 px en
  contour. « − » et « Remettre à zéro » quittent le volet (ils restent dans la colonne du bureau).
- **D'où vient l'état** (`gstTag`) : d'abord de l'étape « un passage sur N » qui COMPTE ce compteur (`gstStep`,
  `momPass` — le même calcul que l'étiquette de l'étape dans le bloc, A1173) ; sinon du minuteur non bouclé que le
  compteur relance (en marche = « Pas encore », échu = « Délai écoulé » — les mots du minuteur, pas un ordre : l'échéance
  d'une réévaluation n'est pas celle d'une dose) ; sinon rien. Repeint au tick
  (`paintCnAgo`).
- **Un geste, une trace** : quand le bloc courant porte, encore à cocher, l'étape qui compte ce compteur, le bouton du
  geste la COCHE (`gstLi`, par le vrai clic de la case) — la coche compte, horodate, relance. Sinon il compte seul
  (`cnBump`), comme avant.
- **Un seul bouton plein par écran** (doctrine « Saillance ») : les boutons de geste sont en contour ; celui dont c'est
  le moment prend le bleu de l'action au trait et au mot, jamais en aplat.

## A1177 — « Dernières actions » : chaque ligne se retire

**Décision.** Sous les gestes, les trois repères vivants les plus récents, le plus récent en tête (`lastActsHtml`,
`#lastActs`, repeint sur place par `renderTkOnly`) : heure, libellé, « Retirer ». Le journal complet reste dessous,
avec son ×. Pas de bouton « Annuler » : on voit ce qu'on retire, et ce n'est pas forcément le dernier.

**Retirer** (`evRetire`, aussi derrière le × du journal — amende J125 sur ce point) : le repère n'est jamais effacé
(`voidAt`, rétablissable depuis le journal). Celui d'un compteur REND son compte ; le minuteur que ce geste avait
relancé repart du geste qui reste (posé échu sans sonner si son temps est passé), ou revient à l'arrêt s'il n'en reste
aucun. Le repère d'une COCHE décoche sa case quand elle est à l'écran (sinon l'étiquette dirait encore « Pas
encore ») ; décoche refusée (invité qui n'a pas la main) ou case absente : le repère seul. `[data-evret]` rejoint
`MUTE_SEL` (lien mort).

**L'ACR d'exemple** : la dose d'adrénaline cochée COMPTE « Adrénaline (mg) » (`counts`, au lieu de lancer le minuteur),
et ce compteur relance « prochaine dose » (`timerId`) — la case et le bouton du geste laissent la même trace. Vaut pour
une installation neuve ; une aide déjà sur l'appareil n'est pas touchée.

**Le prompt IA et les deux exemples** (demande de l'auteur) : `AI_PROMPT` dit qu'un compteur est un bouton de geste,
préfère `counts` (+ `timerId`) à `starts` pour un geste répété et compté, écrit l'unité entre parenthèses en fin de
`label` (« ＋ 1 mg ») et réserve un seul minuteur bouclé à la carte du cycle (`audit-prompt` : 27/27). L'Anaphylaxie
d'exemple portait déjà ce lien (`counts` sur « Adrénaline IM », `timerId` vers la réévaluation) : elle n'est pas
modifiée, son bouton suit le minuteur. Une aide d'exemple DÉJÀ sur un appareil n'est jamais réécrite (règle 12 b) : la
supprimer puis « Voir les 2 exemples » donne la nouvelle.

**§ 2.** Écrit avant le code (« La conduite »). Rien n'est calculé de plus qu'en A1175 : l'état de l'étape redit sur la
rangée du geste.

**Écarts avec la maquette, dits** : le temps du cycle reste au corps des valeurs (24 px, sommet de l'échelle A6 — la
maquette le dessinait à 64) et la carte dit « Cycles : n », pas « Cycle n » ; le bouton dit « Cycle suivant » (« Analyse
faite » est un mot de l'ACR : il viendra de l'auteur, lot « étapes refaites ») ; la barre du bas reste le quai de
l'application (pas de métronome : il n'existe pas) ; le volet garde la matière système du quai, pas des cartes
blanches ; « Régler les gestes » n'existe pas encore ; « rappel : 1 cycle sur 2 » n'est pas redit sur la rangée.

**Témoins.** `audit-doctrine`, section « v6.17 · A1176-A1177 ».

**Non vérifié** : WebKit (absent du poste).
