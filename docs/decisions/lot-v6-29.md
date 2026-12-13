# Lot v6.29 — Les feuilles des minuteurs, des chronomètres et des compteurs se lisent comme celle de l'étape

**Origine.** Demande de l'auteur (13/12/2026) : « revoir les panneaux de réglage des minuteurs/compteurs/chronomètre de
la même manière qu'on a revu le panneau de réglage des étapes de bloc en aide » (A1199). Audit puis maquettes (piste A
« la feuille de l'étape, appliquée », piste B « régler sur l'aperçu »). Choix de l'auteur : « OK pour A mais revois un
petit peu le libellé, car "il part" ou autre pas toujours clair ».

## A1227 — Une feuille, une rangée par réglage, l'objet tel qu'il paraît en session en tête

**Mesuré avant** (390 px, ACR d'exemple) : la feuille du cycle RCP faisait 1 417 px (1 691 à 320 px et 130 %), celle
d'un minuteur simple 854, celle du compteur « Adrénaline » 887. Tout était ouvert d'office : durée, alarme, signal,
métronome, bouton d'arrêt, reprise, liens, nom court, « Plus de réglages ».

**Après** : 701 px pour le cycle (939 à 320 px et 130 %), 592 pour un minuteur simple, 451 pour un chronomètre, 673 pour
le compteur « Adrénaline ».

- **La tête dit la nature** sur une ligne au-dessus du nom (`.tms-ov`, `.tms-tt` dans `#tmSetTitle`) : « Minuteur ·
  repart seul », « Minuteur · sonne une fois », « Chronomètre », « Compteur · un geste », « Complication ».
- **L'aperçu en tête** (`tmsPvHtml`, `cnPvHtml`) : « En session, la Conduite » montre la carte du cycle, le minuteur
  ou les rangées du geste, puis la touche de la capsule (`.tmp-k`) et ce qu'elle en garde (« tient en entier »,
  « coupé dans sa tuile »). Il suit la frappe sans repeindre la feuille (`tmsLive`).
- **Une rangée par réglage** (`tmsRow`, `[data-tmsrow]`, `.sst-r`, `.sst-rb`, `.sst-pan`) sur le dessin de la feuille
  de l'étape : le libellé, la valeur en bleu (encre quand c'est le défaut, `.def`), une ligne de précision grise
  (`.tms-em`), ouverte sur place, **une seule à la fois** (`_tms.open`). Un objet neuf ouvre « Nom », curseur dedans.
- **Minuteur** : Nom · Durée · « Quand il sonne, l'alarme dit » · « Ce qui le lance » · Métronome · « Bouton d'arrêt
  du cycle ». Durée : pastilles 1 à 5 min (`TM_DUR`) et « Autre… », puis « À la sonnerie » en deux cartes à frise
  (`.tms-cc`, `[data-tmsloop]`) : « Il repart seul — un cycle après l'autre » / « Il attend — jusqu'à ce qu'on le
  relance ».
- **Chronomètre** : Nom · Type (« chronomètre : il compte, il ne sonne pas », « Le faire sonner » en fait un minuteur
  qui attend, `[data-tmssonne]`) · « Ce qui le lance ».
- **Compteur** : Nom (Nom · Unité, A1226, et le nom court) · « Bouton de la Conduite » (pas, départ) · « Ce geste
  revient » (A1194, `tmsRyHtml`) · « Étapes qui le comptent » · « Chaque ＋ relance le minuteur » (seulement quand un
  cycle existe et que le rythme n'est pas « après un délai »).
- **Le rare derrière une pastille tiretée** (`.sst-c.add`, `[data-tmsadd]`) : « ＋ Signal avant la fin » (pose 10 s
  et ouvre l'alarme), « ＋ Métronome » (pose 110 / min, le milieu de la plage de la RCP), « ＋ Bouton d’arrêt du cycle »,
  « ＋ Nom court ». Ce qui est posé se retire dans sa rangée (« Retirer le métronome », « Retirer le bouton d'arrêt »,
  `[data-tmsoff]`).
- **Les mots revus** à la demande de l'auteur : plus de « il part », « il repart » seul, « lancé par » ; chaque rangée
  dit ce qu'elle règle (« Quand il sonne, l'alarme dit », « Ce qui le lance », « Chaque ＋ relance le minuteur »).
- **Aucun champ du modèle ne change** (`label`, `short`, `type`, `seconds`, `autoloop`, `onDue`, `pre`, `metro`,
  `halt`, `resume`, `haltTo`, `resumeTo` ; compteur `label`, `short`, `step`, `start`, `timerId`). Les complications
  gardent leur feuille courte (`tmSetCxHtml`).
- **Purgés** (règle 14) : `tmSetCnHtml` (remplacée par `tmsRyHtml`), le repli « Plus de réglages » de la feuille
  (`.tms-plus`), `.sst-more`, `.sst-tg`.

**Le métronome reste sur le minuteur bouclé** (question de l'auteur) : il bat pendant le cycle, se tait à « Pause » et
à « RACS » (A1179, A1180). Un métronome par aide perdrait ce lien et demanderait sa propre commande en session.

**Formes refusées ou écartées.**
- *Piste B, « régler sur l'aperçu »* (toucher la carte de session pour régler) : maquettée, non retenue par l'auteur.
- Reprises du lot v6.24 (A1199), toujours valables : mode simple / expert, menu ⋯ à sous-menus, panneau latéral au
  bureau, assistant de phrase pas à pas, phrase à trous, page « Quand » séparée, conversion à l'ouverture.
- *Un champ `counter.delay`* (A1194) et *le rythme sur l'étape seulement* (A1197).

**Vérifié.** `audit-doctrine` « v6.29 · A1227 » : rangées et hauteurs, une rangée à la fois, cartes « Il repart seul »
/ « Il attend », pastilles ＋ et retrait, chronomètre qui sonne, compteur, rien ne déborde à 130 %. Harnais mis à jour
(A806, A1185, A1194, A1226, `audit-k5`) : ils ouvrent la rangée avant de lire son champ.
