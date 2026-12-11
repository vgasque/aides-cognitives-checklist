# Lot v6.24 — La feuille de l'étape se lit comme un petit texte

**Origine.** L'auteur a demandé un audit de la clarté de « Réglages de l'étape », avec la permission de repartir de
zéro (ordre, présentation, options), en maquettes avant tout code. Il y a eu six tours de maquettes, sur le canevas
« Réglages de l'étape — audit et maquettes » : pistes A à P, puis Q, la synthèse. L'auteur a mis de côté B, F2 et I,
écarté N (« grande liste un peu imbuvable »), demandé de tester des phrases à remplir (P), puis retenu Q : « Oui
pourquoi pas Q ».

## A1199 — Une rangée par réglage, écrite comme une phrase, ouverte sur place

### Le constat (feuille de la v6.23.1)

1. 1 056 px pour l'Adrénaline de l'ACR d'exemple : plus d'un écran, on ne voit pas d'un coup d'œil ce qui est réglé.
2. Le titre « Réglages de l'étape » est le même pour toutes les étapes ; le nom de l'étape est en petit dessous.
3. « Rappel en mémoire » ne dit pas ce que c'est : c'est la liste « Ne pas oublier ».
4. « Commence : à partir d'un compte », puis un sélecteur et un pas, ne se lit pas comme une phrase.
5. L'encadré ambre « Minuteur cyclique » paraît sur « RCP immédiate », où le cycle est voulu : l'ambre signale un risque
   d'erreur (règle 8), pas un réglage correct.
6. « Lier à une revue ou à un repère » mêle deux choses : la revue change la nature de l'étape, le repère n'est qu'un lien.
7. Hors boucle, ce qui dit pourquoi le moment manque est caché dans ce repli.
8. Une étape ordinaire montre deux grandes listes réglées par défaut et une phrase « Au choix… » de 20 mots.

### La forme retenue (piste Q)

- **L'en-tête est l'étape telle qu'elle paraîtra en session** (pris à F2) : cercle au trait du registre, « △ Vigilance »
  ou « ⚠ Critique » en mots, texte, réponse attendue. Il est peint dans `#stepSetTitle` (`stepSetHeadHtml`), donc lu
  par `aria-labelledby`, précédé de « Réglages de l'étape : » pour les lecteurs d'écran. Il change avec les réglages.
- **Une rangée par réglage, ouverte sur place, une seule à la fois** (pris à B) : `.sst-r`, bouton `.sst-rb`
  `[data-sstrow]` à `aria-expanded`, volet `.sst-pan` ; l'état est `_sst.open`.
- **Chaque rangée se lit comme une phrase** (pris à P) : quelques mots fixes en petit, puis la valeur en gras dessous —
  « Cette étape est · normale », « La cocher · compte ＋1 Adrénaline · relance « … » », « On la propose · quand
  « Chocs délivrés » atteint 3, puis un passage sur 2 », « Elle rappelle · la dose … ». Ce qui est réglé est en bleu,
  le défaut à l'encre (`.sst-r.def`), le registre de l'importance dans sa couleur, avec son mot.
- **« On la propose » ouvert : des choix tout faits et la frise** (pris à I). « D'abord » : « dès le 1ᵉʳ passage » ou
  « à partir d'un compte » (compteur et seuil dessous). « puis » : à chaque passage, un passage sur N (pas de 2 à 9),
  à l'échéance d'un minuteur, une seule fois, au besoin — et, pour une étape qui compte un geste, les deux choix réglés
  sur le compteur (A1194, A1197), suivis de la rangée « Réglé sur le compteur « … » » qui y mène (A1198 tient : le
  compteur revient à l'étape, rangée ouverte comprise). La frise montre les passages 1 à 8 depuis la 1ʳᵉ fois
  (`sstFrise`), et une phrase les dit.
- **L'importance se choisit sur trois petites images de l'étape** (pris à L), avec leur sens en mots de terrain (pris
  à E) : « rien de particulier », « on peut se tromper », « l'oublier peut tuer » (règle 8).
- **Ce qui est rare attend en pastilles « ＋ » en pointillé** (pris à F et P) : « Une dose à rappeler », « À vérifier à
  deux », « Dans « Ne pas oublier » », « Faire une revue » (`[data-sstadd]`). Posé, le réglage devient une rangée qui se
  lit (« Elle figure dans « Ne pas oublier » », « Elle se vérifie à deux », « Elle ouvre la revue ») et se retire
  (`[data-sstoff]`). Une pastille n'est montrée que si elle peut servir (pas de revue sans bloc de revue).
- **« Régler comme « Adrénaline » du bloc « … » »** (pris à M) : quand une étape du MÊME NOM existe ailleurs, réglée, et
  réglée autrement (`sstJumelle`, `sstCfg`), un toucher recopie l'importance, la coche, le moment, la dose et les rappels
  (`SST_CFG`) ; ↶ annule. La réponse attendue n'entre pas dans la comparaison (« 1 mg immédiatement » reste
  l'Adrénaline).
- **Hors boucle**, la rangée fixe « On la propose · une fois : ce bloc ne se répète pas » dit pourquoi il n'y a rien à
  régler (constat 7).
- **Le cycle voulu ne s'affiche plus en ambre** (constat 5) : un minuteur cyclique LANCÉ par la coche se dit en note
  grise ; relancé par un geste via son compteur, il garde l'avertissement d'A379 (`lkWarnHtml`).
- **À 320 px et 130 %** (`html.zw360`), le nom de l'étape prend toute la ligne et « Terminé » passe au-dessus : aucun
  mot coupé (règle 10 : un palier de mise en page, pas une media query).

Mesuré à 390 px : 508 px pour l'Adrénaline repliée (1 056 avant) ; 488 px pour une étape ordinaire.

### Ce qui ne change pas

- **Aucun champ du modèle** : la feuille écrit les champs d'avant (`memory`, `dual`, `starts`, `counts`, `from`,
  `repeat`, `every`, `review`, `poso`, le registre en tête du texte).
- Les pastilles sous l'étape dans l'éditeur (`edStepSum`), le bouton de la rangée (`stepSetBtn`), la feuille d'un
  compteur.
- A383 tient : écrire une étape n'ouvre rien, un toucher ouvre la feuille.

### Purgé

`stepSetLinksHtml` (le repli « Lier à… », A1122), `cnRythmeLbl` (la ligne « Revient » d'A1197), les sélecteurs
`#sstFrSel`, `#sstRpSel` et leurs gestionnaires `[data-ssfromsel]`, `[data-ssrpsel]`, l'interrupteur `[data-sst]`, le
segmenté d'importance de cette feuille, `.sst-step`, `.sst-note.sst-sep`, la phrase « Au choix… » (A1198). Amende
A383 (la forme de la feuille), A1122, A1194 et A1197 (le lieu de la ligne du rythme), A1198 (la phrase et le titre).

### Formes refusées (rappel, toujours valables)

- A383 : un mode simple / expert, un menu ⋯ à sous-menus, un panneau latéral au bureau.
- v6.22 : le rythme sur l'étape seule ; un assistant en phrases (pas à pas).
- v6.23 : une phrase à trous qui se recompose (chaque trou un menu) ; une page « Quand » à part ; convertir à
  l'ouverture. Q n'est pas une phrase à trous : une rangée par réglage, valeur en bout de ligne.
- Tour 4 : N (cocher ce qui est vrai) écartée par l'auteur, « grande liste un peu imbuvable ».
