# Lot v6.20 — la carte du cycle resserrée, « Revenir à l'aide », RACS puis nouvel arrêt

Retour de l'auteur sur la v6.19.0 : « Super mais on a perdu en hauteur, c'est plus haut pour autant d'infos ? Et le bloc
du dessous, pas clair que c'est la proposition de retour au bloc de l'aide cognitive. Et peut-être mettre un bouton
RACS puis ACR (si le patient alterne entre RACS et de nouveau ACR, puis RACS, etc.) — ou alors comment le ferais-tu ? »

## A1180 — la carte du cycle en trois rangées ; la rangée du bas dit « Revenir à l'aide » ; l'arrêt du cycle et sa reprise

**La hauteur.** La carte du cycle de la v6.19 faisait 420 px au téléphone (390 px de large) : « Cycle », la phrase, le
temps, la barre, le bouton, puis une rangée « Pause · Métronome ». Elle tient maintenant en moins de 215 px, sans rien
retirer :

- « CYCLE 1 · Analyse du rythme dans » sur UNE ligne (`.tm-cyc` puis `.tm-avant`, coupée par « … » si elle déborde) ;
- le temps à 60 px, et À SA DROITE le métronome en pastille à deux lignes (« Métronome » / « 110 », `.tm-mt`) ;
  « Pause » est un bouton rond à l'icône seule au bout de la première ligne (son nom reste dans `aria-label`) ;
- la barre ; puis le bouton plein, et à sa droite l'arrêt du cycle.

Sous le palier `zw360` (320 px à 130 %), la phrase reprend sa ligne et les commandes passent sous le temps.

**La ligne d'un geste** tient sur une ligne : « il y a 00:10 · 1 passage sur 2 » (au lieu de « dernière fois il y a
00:10 » puis « rappel : 1 passage sur 2 », demande de l'auteur). L'étape du bloc garde « dernière fois il y a » (A1175).

**La rangée du bas** (`#cdBloc`, `cdSync`) dit ce qu'elle fait : une flèche « ‹ » à gauche, « Revenir à l'aide · n étapes
restantes » en petite ligne, puis « Bloc 3 · Choquable (FV / TVsp) ». Le chevron de droite, qui la faisait lire comme
une rangée de réglage, est retiré.

**L'arrêt du cycle et sa reprise.** Deux mots FACULTATIFS de l'auteur sur le minuteur bouclé : `halt` (24 caractères,
« RACS ») et `resume` (48 caractères, « Nouvel arrêt — reprendre la RCP »), bornés par `tmSigField`.

- Le cycle tourne : à côté du bouton plein, un bouton bordé « RACS » (`[data-tmhalt]`, 56 px). **« Pause » reste**
  (demande de l'auteur le soir même : « on peut vouloir mettre en pause pour dire "on arrête la réa" mais toujours
  vouloir accéder à l'aide ») : un bouton rond à l'icône, au bout de la ligne « Cycle n », 32 px dessinés et 44 px
  touchables (halo `::after`, règle 9) — à côté du temps il ne tenait pas à 390 px, le temps débordait. Elle arrête
  le cycle sans rien noter, « RACS » l'arrête en notant l'heure. Dans tous les états, « Revenir à l'aide » reste.
- Un toucher : l'heure est notée (repère `ref:{type:'timer',id,h:1}`, libellé dérivé au rendu : le mot de l'auteur), le
  cycle s'arrête, donc le signal d'avant et le métronome se taisent. La carte dit « RACS depuis 02:14 » (lu sur
  `stoppedAt`) et n'a plus qu'UN bouton, plein : « Nouvel arrêt » / « reprendre la RCP » (`[data-tmresume]`).
- Ce bouton note l'heure (`h:2`), fait repartir le cycle de zéro et compte un cycle de plus. Autant d'allers-retours
  qu'il faut ; les comptes des gestes et leurs « dernière fois il y a » ne bougent pas.
- **L'état n'est pas un champ** : c'est le dernier repère d'arrêt ou de reprise de ce minuteur, tant qu'il est à
  l'arrêt (`tmHaltEv`, `tmHalted`). « Retirer » ce repère dans les dernières actions défait donc l'état (la carte
  redevient un cycle en pause, « Reprendre ») ; une session reprise le retrouve sans rien de plus à enregistrer.
- Le repère voyage comme tout repère de minuteur dans une session partagée (le serveur accepte un `ref` objet ; une
  version antérieure ignore `h` et affiche le nom du minuteur). Aucun texte libre ne part (règle 15) : le libellé est
  dérivé de l'aide sur chaque appareil.
- Hors de la Conduite (colonne du bureau, volet du téléphone couché), ces deux boutons ne sont pas montrés : la carte
  garde « Pause » — la disposition tablette et bureau est un lot à venir.

**Réglementaire (§ 2, écrit avant le commit).** L'écran ne déduit jamais un retour de circulation : c'est un toucher
de l'équipe, qui note une heure et arrête un minuteur d'auteur. Qualification inchangée (*afficher/archiver*).

**Suivent le modèle** : commentaire « MODÈLE DE DONNÉES », `AI_PROMPT`, `seed()` (ACR : `halt:'RACS'`,
`resume:'Nouvel arrêt — reprendre la RCP'`), la feuille d'un minuteur (« Ce qui arrête le cycle », « Ce qui le
reprend »), `tmResume`, `tkRefNorm` (garde `h` 1 ou 2), le libellé d'un repère.

**Formes écartées.**

- *Un bouton « RACS » sous la carte* : une rangée de plus, alors que l'auteur demandait moins de hauteur.
- *« RACS » à la place de « Pause »* : essayé, refusé par l'auteur (on arrête aussi une réanimation sans RACS).
- *« Pause » ronde de 44 px entre le temps et le métronome* : essayé, le temps de 60 px débordait à 390 px.
- *Un état enregistré sur le minuteur* (`haltAt`) : un champ de plus à persister, à assainir et à partager, pour une
  information que le journal porte déjà.
- *Mener d'office à un bloc « Après RACS »* : l'aide d'exemple n'en a pas ; à faire quand un auteur l'écrit (un champ
  `go`, comme les jalons).
- *« Pause » en mot à côté du temps* : la largeur ne le permet pas à 390 px avec le métronome.

**Amende** A1179 (la rangée « Pause · Métronome » sous le bouton, la phrase sur sa ligne) et A1178 (la rangée du bloc).

**Témoins.** `tests.html` : deux tests (`tmSigField` pour `halt`/`resume`, `tmHalted`). `audit-doctrine`, section
« v6.19 · A1179-A1180 » : cinq contrôles A1180 (hauteur mesurée, « RACS » à côté du bouton plein, l'arrêt, « Retirer »,
la reprise) ; la section v6.17 relit la rangée « Revenir à l'aide ». Non vérifié : WebKit, un vrai téléphone, une
session partagée à deux appareils.
