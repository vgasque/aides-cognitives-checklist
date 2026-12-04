# Lot v6.9 — le cas clinique ciblé sur son lieu, et le cas libre (A1048-A1049)

> Fichier normatif. Les numéros A sont des adresses : ne jamais renuméroter.

Constat de l'auteur (04/12/2026), sur capture : un cas « Régulation » (état de mal non convulsif, appel au 15) était
corrigé par une aide écrite pour le SMUR — monitorage, benzodiazépine, EEG. « J'avais demandé à ce que l'IA puisse
créer des cas nouveaux sans forcément utiliser des aides existantes, ce qui semblait mieux adapté car les aides et
protocoles ne concernent pas toujours la prise en charge en régulation ou à telle étape. » La demande figurait dans
la cible A850 (« quiz sur un sujet soit traité dans les protocoles, soit non traité » ; « cas non sourcés en repli ») ;
A855 avait livré la moitié « sur un élément » et renvoyé l'autre à plus tard. L'auteur a choisi « les deux : ciblé +
cas libre » le 04/12/2026, après qu'on lui eut dit que le cas libre franchissait la ligne du § 2 réglementaire ; le
§ 2 a été réécrit AVANT le code (`docs/deploiement-et-conformite.md`, « Le cas clinique ciblé sur son lieu, et le cas
libre corrigé par une IA »).

## A1048 — La correction d'un cas s'arrête à son lieu (amende A855, A905)

**Cause.** Le contrat disait « la conduite attendue est celle du TEXTE » et la correction montrait le texte entier ;
le lieu ne changeait que le décor de l'énoncé.

**Décision.**
- **Le contrat** (`IA_CONTRAT.cas`) arrête la question au lieu (`IA_CAS_LIEUX` : en régulation, analyser l'appel, les
  questions, les conseils à l'appelant, le moyen engagé ; en SMUR, la prise en charge sur place, le transport,
  l'orientation ; aux urgences, la prise en charge au service et l'orientation) et demande « cite » : 1 à 12 extraits
  du TEXTE, à l'identique, qui répondent à la question DANS CE LIEU. Si le texte ne dit rien de ce lieu :
  `{"hors":true}`.
- **Le contrôle** (`iaCas(o, texte)`) garde les extraits retrouvés à la lettre (`iaCite`), sans doublon, dans l'ordre
  du texte ; aucun extrait vrai, pas de cas (comme les questions d'A878). La dose refuse toujours le cas en entier.
- **La correction** s'intitule « Votre texte, en régulation » (`apprDans`). Le texte reste dessiné comme en lecture
  (A905) ; sans relecture, les lignes citées sont posées sans étiquette (`ici`, `data-apici`) et la forme B range le
  reste : « + n autres lignes », « + n rubriques non citées pour ce lieu ». Avec relecture, celle-ci juge contre les
  seuls extraits (`rep`), et c'est elle qui range, comme avant.
- **« Hors »** : la fenêtre se ferme, un mot le dit, et c'est retenu sur l'appareil par élément et par lieu
  (`appr.hl`, `apprHors`). L'élément n'est plus PROPOSÉ pour ce lieu (proposé, hasard : `apprNonIci`) ; il reste au
  choix dans la liste. Le cas de la semaine de ce lieu devient un cas libre (A1049).
- Un cas de la semaine garde ses extraits (`appr.sem.c[l].a`) : rejoué, il ne redemande rien (A1038). Un cas gardé
  avant la v6.9 (sans extraits) se rejoue comme avant.
- « Voir sur la Page » reste offert sous un cas ciblé sur une aide (le texte entier est à un toucher).

**Formes écartées.** Remplacer « Votre texte » par la seule liste des extraits (perd le dessin de la lecture, A905) ;
deviner le lieu d'une aide d'après ses mots-clés (l'IA lit le texte, l'app vérifie ce qu'elle cite) ; reproposer
plus tard un élément « hors » pour ce lieu (un texte qui change se rechoisit à la main).

## A1049 — Le cas libre, écrit et corrigé par une IA (décision de l'auteur, § 2 réécrit d'abord)

**Décision.**
- **Où.** Dans la feuille « Un cas clinique » (A952), après « Au hasard » : « Un sujet hors de vos aides · écrit et
  corrigé par votre IA · non sourcé ». Et le cas de la semaine d'un lieu dont l'élément ne dit rien (A1048) :
  « Régulation · Sujet libre ».
- **La demande** (`IA_CONTRAT_LIBRE`, tâche `cas`, `d.libre`) ne porte AUCUN texte de l'utilisateur : le lieu, et les
  sujets des douze derniers cas libres (`appr.lib`, écrits par l'IA) pour ne pas les redonner. La fenêtre le dit
  (« aucun texte de vos aides »). L'IA choisit un sujet fréquent ou piège pour ce lieu, rend `sujet`, `situation`,
  `question`, `attendus` (3 à 8 lignes, « conforme aux recommandations françaises en vigueur »). Même tâche serveur :
  rien à redéployer.
- **Le contrôle** (`iaCas(o, null, true)`) : sujet présent, au moins deux attendus (dix au plus, dédoublonnés) ; une
  dose ou un volume dans l'énoncé OU dans la correction refuse le cas EN ENTIER.
- **L'écran.** « Cas libre » en tête, « Cas libre · écrit et corrigé par une IA · lieu » au-dessus de l'énoncé ; le
  sujet (qui nomme le diagnostic) n'est dit qu'une fois la correction montrée ; « Voir la correction » ; au-dessus
  d'elle, « Correction écrite par une IA · non sourcée, à vérifier ». « Faire relire par une IA » juge contre cette
  correction (« La correction : … »). On se juge soi-même.
- **Rien ne renvoie à un élément** (`_ap.el` nul) : ni « Ouvrir l'aide », ni « Voir sur la Page », ni le suivi, ni
  « Ne plus me le proposer ». Rien dans l'historique des séances ni dans les résultats. Le cas de la semaine est noté
  fait (`sem.f[l]='libre'`) et gardé avec sa correction (`sem.c[l]` : `a`, `sj`) — rejoué sans redemander (A1038).

**Formes écartées.** Afficher la correction sans étiquette ou la ranger dans une aide ou le suivi d'office ; retirer
la seule ligne qui porte une dose (un texte amputé peut dire autre chose, A855) ; laisser l'utilisateur taper un
sujet libre (un champ libre peut recevoir un récit réel ; à rouvrir si l'auteur le demande) ; une source citée par
l'IA de mémoire, affichée telle quelle (ni l'existence ni le contenu ne seraient vérifiés — la question de la source
est soumise à l'auteur, 04/12/2026).

**Vérifié.** Tests unitaires (`iaCas` : extraits, ordre, inventé écarté, « hors », dose ; cas libre : sujet,
attendus, dose dans la correction ; `iaPrompt` des deux contrats) ; section « A1048-A1049 » d'`audit-doctrine` ; les
témoins des cas (A855, A904-A907, A950) répondent désormais en citant le texte de la demande (`citer`).
