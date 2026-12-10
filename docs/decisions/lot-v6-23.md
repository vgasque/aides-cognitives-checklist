# Lot v6.23 — « Quand la proposer » : l'étape suit le rythme de son compteur

**Origine.** Question de l'auteur sur la feuille d'une étape (« Adrénaline » de l'ACR) : quelle différence entre
« Puis revient » et « Revient après 4 min » ? La feuille posait deux réglages pour une seule question. Le compteur
disait « après 4 min » (A1194) ; la grille de quatre cases « Puis revient » de l'étape disait « À l'échéance de Délai
Adrénaline ». Les deux étaient lus par la session, et pouvaient se contredire. Trois pistes ont été maquettées
(canevas « Quand une étape revient — maquettes »), et l'auteur a retenu la **piste A**.

## A1197 — Un seul titre, deux lignes ; l'étape qui compte un geste suit le rythme de son compteur

### 1. La feuille d'une étape

**Décidé.** Le moment d'une étape se règle sous un seul titre, **« Quand la proposer »**, placé après « Ce que fait la
coche » et avant « Lier à… ». Il a deux lignes :

- **Commence** : une liste (`#sstFrSel`) pour toute étape. Le sélecteur segmenté d'avant est retiré. « À partir d'un
  compte » est grisé quand l'aide n'a aucun compteur. Le compteur et son seuil gardent leurs contrôles.
- **Revient** :
  - pour une étape qui **compte un geste réglé** (« un passage sur N » ou « après un délai », A1194), une rangée qui
    lit ce rythme (« Un passage sur 2 », « Après 4 min ») et mène à la feuille du compteur (`#sstRv`, `.sst-ry`,
    texte par `cnRythmeLbl`). Il n'y a plus de grille ni de pas en double ;
  - sinon, une liste (`#sstRpSel`, `[data-ssrpsel]`) : « À chaque passage », « À l'échéance de … » (seulement quand
    un minuteur est lié), « Une seule fois », « À la demande ». Pour une étape qui compte un geste sans rythme, deux
    entrées en plus règlent le compteur depuis l'étape : « Un passage sur… (sur le compteur) », « Après un délai… (sur
    le compteur) » (`cn:pass`, `cn:delai`, par `cnRythmeSet`).

La grille de quatre cases (`.sst-grid`, `[data-ssrp]`, `[data-ssfrom]`) est purgée, avec son CSS.

### 2. L'étape suit son compteur

**Décidé.** Régler le compteur « après un délai » pose `repeat:'due'` sur toutes les étapes qui comptent le geste.
Elles reviennent donc à l'échéance du minuteur que le geste relance, ce qu'annonce la rangée. En A1194, elles
perdaient au contraire leur rythme, ce qui donnait l'écart constaté. « Quand on veut » rend à ces étapes le rythme
qu'elles avaient avant (« une fois », « à la demande »), gardé dans la mémoire de la feuille. Sinon, il retire le
rythme. Lier une étape à un compteur réglé « après un délai » lui pose aussi « à l'échéance ». La délier ne garde
« à l'échéance » que si elle relance elle-même un minuteur.

**Aucun champ du modèle ne change, et rien n'est converti à la lecture.** Une aide d'avant dont une étape contredit son
compteur (« une fois » sous un compteur « un passage sur 2 ») garde son comportement en session. La feuille le dit
(« △ Dans le bloc, cette étape revient encore « … » ») et propose **« Suivre le compteur »** (`[data-sstalign]`), qui
répare d'un toucher. Ce cas est un écart dit, jamais une conversion silencieuse : la règle 12 n'est pas engagée.

**Amende** A1194 (« les étapes rendent leur rythme » sous « après un délai »), A383 (la section « Moment » de la
feuille), A1122 (réglages d'une étape allégés).

### Formes écartées

- **Piste B, une phrase à trous** (« Proposer cette étape à partir de … puis … ») : plus compacte, mais chaque trou est
  un menu et la phrase se recompose mal à 320 px et 130 %.
- **Piste C, une page « Quand » séparée** : un niveau de plus pour deux réglages.
- **Convertir à l'ouverture** les étapes en écart avec leur compteur : changerait le comportement d'une aide en session
  sans que l'auteur l'ait vu. C'est remplacé par la note et le bouton.

### Témoins

`tests.html`, groupe « A1197 ». `audit-doctrine`, section « v6.23 · A1197 », et sections A383 et A1194 remises au
nouveau dessin.
