# Lot v6.16 — Une étape revient un passage sur N, et ne retient plus (A1173-A1174)

**Origine.** Signalement de l'auteur après un arrêt cardiaque réel (07/12/2026) : « à chaque réévaluation on me
propose de l'adrénaline […] je ne pouvais pas passer à l'étape suivante avant d'avoir coché adrénaline […] je ne
savais pas si j'étais sur le cycle juste avant l'adré ». Puis ses exigences, mot pour mot : « cocher quand je veux »,
« calé à tous les 2 cycles », « garder la main », « pas d'information superflue ou bloquante ».

**Mesuré sur l'ACR d'exemple (v6.15.2, téléphone).** L'adrénaline y revenait « à l'échéance » d'un minuteur de 4 min
relancé par sa coche (A377, A382). Trois défauts de fond, tous du modèle :

1. **Deux horloges décalées.** Le minuteur de dose repart au geste (A379), donc 20 à 40 s après l'analyse du rythme.
   À l'analyse de la 4ᵉ minute il lui reste ces secondes : l'étape est « en attente », puis devient due AU MILIEU du
   cycle. Si l'équipe a déjà continué, elle n'est redemandée qu'à 6 min — hors de l'intervalle 3–5 min.
2. **« Continuer » retiré sous le doigt.** Quand l'échéance tombe pendant le passage, le bouton disparaît et devient
   « 1 étape restante » (captures `acr-adrenaline/avant-*.png`). Aucune sortie sans cocher.
3. **Aucun « un passage sur deux ».** Sans « à l'échéance », l'étape revient à chaque passage, soit toutes les 2 min ;
   et « à l'échéance » d'un minuteur à cycles ne peut pas marcher (`timerDue` l'exclut, A379).

## A1173 — « Un passage sur N » : compté sur la boucle, jamais retenu

**Le modèle.** `item.repeat='pass'` avec `item.every` (2 à 9, défaut 2 ; `v4SanItem` le borne, absent hors de `pass`).
Champs AJOUTÉS : règle 12 non engagée. Un client antérieur lit l'étape « à chaque passage ».

**Le compte (`momPass`, pure).** Passages par un bloc du GROUPE depuis la dernière coche du groupe. Le groupe
(`momGroup`) réunit les étapes dont la coche fait la même chose — même minuteur lancé (`starts`), même compteur
(`counts`) : l'adrénaline du bloc choquable et celle du bloc non choquable sont un seul geste. Sans lien, l'étape est
seule. Le compte ne lit que `nav`, `navSeq` et les coches : un passage ancien garde son état, et rien ne change en
cours de passage (plus d'horloge dans la règle). Une coche du passage courant ne modifie pas l'état de ce passage.

**Le moment (`momentOf`, 6ᵉ paramètre `ps`).** Jamais faite : rien à dire (`first`), sauf un seuil `from` non atteint,
qui garde son attente d'A382. Déjà faite : `wait` tant que le compte est sous N, `due` ensuite — et le seuil `from` ne
parle plus (le geste a commencé, fût-ce dans l'autre branche). **Aucun de ces états ne porte `req`** : l'étape ne
retient jamais « Continuer ». Non faite à son tour, elle reste due au passage suivant.

**Le rendu (`stepsListHtml`).** Hors de son tour : une case ORDINAIRE, cochable d'un toucher, estompée (`mo-soft`),
sans son mot CRITIQUE / VIGILANCE (A398), l'étiquette « 1 passage sur N » et la jauge d'A474. À son tour : la case
pleine, l'étiquette en vert. Cochée : l'étiquette reste. Ni « armer » ni question : l'auteur veut cocher quand il veut.

**Éditeur.** « Puis revient » gagne « Un passage sur… » et son pas (2 à 9) ; la note dit l'intervalle obtenu quand
l'aide n'a qu'un minuteur à cycles (« environ toutes les 4 min »), et que les étapes de même lien sont comptées
ensemble. `stepQualTxt` : « un passage sur 2 ».

**Exemple ACR et consigne IA.** Les deux adrénalines passent de `due` à `pass` (2) ; le minuteur « prochaine dose »
reste lancé par la coche, comme horloge depuis la dernière dose. `AI_PROMPT` : `"pass"` / `"every"`, et la règle
« une dose toutes les n min dans une boucle à cycle fixe s'écrit en passages ». L'Anaphylaxie garde `due` (un délai
depuis l'injection, sans cycle).

**Ce qui ne change pas.** `due`, `once`, `need` et `from` : `due` retient toujours à l'échéance. Une aide existante
n'est pas convertie : son auteur règle l'étape dans l'éditeur.

**Formes écartées.** Un bouton « Reporter » sur l'étape revenue (codé puis retiré le jour même : superflu dès que
l'étape ne retient plus — décision de l'auteur) ; l'étape hors de son tour à armer puis confirmer, comme A570 § 9
(deux touchers pour un geste que l'auteur veut libre) ; régler N en cours de session (renvoyé à l'écran de conduite
séparé, en maquette — non construit).

## A1174 — Sur la décision de la boucle : « Adrénaline au prochain passage », et rien d'autre

**Décision.** Au pied de la décision courante (`momNextHtml`, avant les jalons), une ligne par geste « un passage sur
N » déjà commencé dont le PROCHAIN passage est le tour : le nom de l'étape en gras, « au prochain passage ». Quand ce
n'est pas le prochain, pas de ligne (« pas d'information superflue »). Session démarrée seulement, carte courante
seulement.

**Amende A379** sur ce point : « l'application ne prédit pas la dose suivante » — elle lit ici la règle de passage de
l'auteur ; aucune heure, aucun retard. § 2 écrit avant le code (`docs/deploiement-et-conformite.md`, « Un passage sur
N »).

## A1175 — L'état en mots : « Pas encore », « C'est le moment », « dernière fois il y a mm:ss »

**Constat (auteur, le jour même).** « 1 passage sur 2 » écrit sur l'étape n'est pas lisible en situation : c'est la
règle, pas l'état. Demande : « pas encore, dernière il y a… » / « c'est le moment ».

**Décision.** L'étiquette de tête d'une étape « un passage sur N » déjà commencée dit son ÉTAT : « Pas encore » (gris)
hors de son tour, « C'est le moment » (bleu de l'action, `.mo-go` — jamais le vert du fait, règle 8) à son tour. La
jauge de passages part (`momPassPips`, `momPassLbl` purgés). Sous le libellé, à la place de ce que fera la coche, une
légende vivante « dernière fois il y a 02:55 » (genre `p|idMinuteur` de `wtModelFor`, `momSince`) : le temps lu sur le
minuteur que la coche lance — écoulé s'il court, durée + temps depuis la fin s'il est échu (`endAt`, posé par le
tick, non persisté), « plus de 04:00 » quand seule la borne est connue (session reprise). Sans minuteur lié, les mots
seuls. Cochée, l'étape n'a plus d'étiquette : la case le dit. La règle « un passage sur N » ne s'écrit plus que dans
l'éditeur, le parcours et la Page.

**§ 2.** Rien n'est calculé de plus : un chronomètre déjà affiché, redit sur l'étape ; aucune heure de prochaine dose.

**Forme écartée.** « dans mm:ss » (le reste du minuteur) : il contredirait le compte des passages quand cycle et
minuteur se décalent — le défaut d'origine.

**Témoins.** `momSince` (quatre cas). `tests.html` : `momentOf` (six cas), `momPass` (sept cas), bornes de `every`. `audit-doctrine`, section
« v6.16 · A1173-A1174 ». Vérifié rouge en retirant la branche `pass` de `momentOf`.

**Non vérifié** : WebKit (absent du poste).
