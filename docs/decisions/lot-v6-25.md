# Lot v6.25 — « Compter et relancer » se voit dans la feuille de l'étape

**Origine.** Retour de l'auteur sur la rangée « La cocher » (capture iPhone, 12/12/2026) : « La coche compte ＋1
Adrénaline. Si le compteur relance le minuteur aussi, peut-être le mentionner ? Comme ça on ne se demande pas comment
cocher les deux. Et si on se demande comment cocher les deux, peut-être orienter ? »

## A1203 — Le compteur qui relance un minuteur le dit ; qui veut les deux est orienté vers lui

Une coche fait UNE chose (`it.starts` OU `it.counts`, A377) ; « compter et lancer » passe par le compteur, qui peut
relancer un minuteur (`counter.timerId`, A440). Ce lien était réglé ailleurs et se taisait dans la feuille de l'étape
quand le minuteur était le délai du rythme (« après un délai », A1194) : la valeur disait « compte ＋1 Adrénaline », la
liste « ＋1 Adrénaline », et l'auteur cherchait comment cocher aussi « Délai Adrénaline ».

1. **La valeur dit toujours le minuteur relancé** (`sstCocheTxt`) : « compte ＋1 Adrénaline et relance « … » », délai du
   rythme compris (la condition `ry.m!=='delai'` d'A1199 est levée).
2. **La liste l'écrit sur l'option du compteur** (`edLinkSel`) : « ＋1 Adrénaline et relance ⏱ … ». C'est là qu'on se
   demande comment cocher les deux : la réponse est sous le doigt.
3. **La carte du minuteur relancé paraît toujours sous la liste** (`stepSetChainHtml`, plus masquée quand le compteur a
   un rythme) ; elle ne redit plus « et relance » (déjà dans la valeur et l'option) : le nom du minuteur, sa durée, et
   où se règle le lien — « le délai de son rythme : il se règle sur le compteur » ou « relancé par le compteur : le lien
   se règle sur lui » —, avec « Compteur ».
4. **Orienter** (`stepSetBothHtml`), une note grise à la place du choix :
   - minuteur choisi, et un compteur le relance déjà : « Pour qu'elle compte aussi : choisissez « ＋1 … », qui relance
     déjà « … ». » et le bouton **« Compter et relancer »** (`[data-sstboth]`), qui pose ce compteur en un toucher ;
   - minuteur choisi, non cyclique, aucun compteur ne le relance : « Une coche lance un minuteur ou compte, pas les deux.
     Pour les deux, choisissez un compteur, puis faites-lui relancer « … » (sur le compteur, « Plus de réglages »). » —
     jamais pour un minuteur cyclique, qu'un geste ne doit pas relancer (A379, `lkWarnHtml`) ;
   - compteur choisi qui ne relance rien, l'aide ayant un minuteur simple : « Pour qu'elle lance aussi un minuteur : sur
     le compteur, « Plus de réglages › Le ＋ relance ». » et « Compteur ».

**Formes écartées.** Une troisième famille « compte et lance » dans la liste (deux réglages derrière un choix : le
modèle n'en a qu'un, ce serait mentir sur ce que fait « Le ＋ relance » ailleurs) ; une case « lancer aussi » sous la
liste (même raison).

**Témoin.** `audit-doctrine`, section « v6.24 · A1199 » : deux contrôles A1203, rouges sur la v6.24.3, verts ensuite.
