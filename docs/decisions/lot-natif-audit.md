# L'app native : les audits d'usage, de dessin et de fluidité (29/12/2026)

Trois audits de l'app native face à la PWA 6.65.0, sur le commit 2a09309 (usage, design, fluidité ; hors Veille, IA,
Apprendre), rangés en cinq lots. Le détail de chaque défaut (fichier, ligne, ce que fait la PWA, correction proposée)
vit dans les rapports d'audit ; ici, ce qui a été décidé et fait, lot par lot. Les numéros U, P et F sont ceux des
rapports (`ux.md`, `design.md`, `fluidite.md`).

## A2031 — Lot 1 : session et données

- **U1, une bibliothèque en lecture seule ne se change pas sur l'appareil** (`canEditFiche`). Le noyau porte
  `ecritDans`, `ecrit`, `modifiables` ; `modifierCommun` ne touche jamais un élément d'une bibliothèque en lecture seule
  (filet : aucun chemin de synchro n'y passe), `supprimer` n'agit que sur les modifiables. Les menus (aide, protocole,
  rangée, contexte) retirent « Modifier », « Ranger dans » et « Supprimer… » et écrivent « Lecture seule dans « … » » ;
  pas de balayage de suppression ; une sélection agit sur les seuls éléments modifiables et la question dit combien sont
  écartés ; les catégories d'une bibliothèque en lecture seule se lisent sans se changer. Sans compte (aucune
  bibliothèque connue), ce qui est sur l'appareil reste à soi.
- **U4, « Dupliquer » et « Restaurer » replient dans Perso** ce qu'on ne peut plus écrire là (`dupToPerso`,
  `trashRestore`) ; la corbeille le dit (« est revenu dans Perso »).
- **U2, un protocole existant dont on a vidé le titre** : « Terminé » ne ferme plus en silence ; « Le titre est vide »
  propose de reprendre l'ancien titre ou de revenir.
- **U3, l'invité d'un partage n'a pas « Fin »** au quai : il sort par « Quitter le partage ». **U23** : la fin d'un
  essai dit « Rien n'est enregistré : c'est un essai. » (la PWA a la même phrase fausse : notée, non corrigée ici).
- **P1-1, la Liste de « Tout voir » écrit la ligne entière** : le geste, sa précision (la dose) en gris, le mot du
  registre au bout, puis double contrôle, « un passage sur N », « +1 … », « lance … » ; une revue a sa rangée.
- **P1-2** : une étape CRITIQUE ou VIGILANCE cochée passe son mot en gris (`li.done .stp-mk`).
- **P1-3, la bande des repères** : sans boîte, un filet ; l'ambre sur le nom (« △ Adrénaline »), l'état en pastille
  (« à faire » bleu, « fait » vert, « à préparer » gris), la posologie en mono 13,5/600, le compte dans le titre.
- **P2-1 et U25, une décision** : la question en 21/800, le titre du bloc en 17,5/700 sous « Décision · bloc n » en
  ambre ; chaque réponse dit où elle mène (« → bloc 3 · Choquable »), une réponse sans suite reste nette et dit « ■ fin ».
- **U5, l'accueil** : une session en cours a sa rangée, « Reprendre » (la session d'un toucher) et « Terminer… » (la
  question de fin) ; **U6** : un seul état par tuile, « Exercice en cours » en exercice.
- **U9, U20, la question de suppression** dit ce qu'elle emporte : la disparition pour les membres d'une bibliothèque,
  la session en cours terminée, les noms (dix au plus) quand ils sont plusieurs, le bon chemin de la corbeille
  (« Moi › Données › Corbeille »). Les comptes rendus restent (la PWA les efface : sa phrase n'est pas reprise).
- **F4** : « Voir la suivante » entoure l'étape d'un anneau bleu de 3 pt, 1,4 s (`.ck-voir`).
- **F5** : de la Conduite à « Fin » ou à « Tout voir », la suite s'ouvre quand la Conduite a fini de se fermer
  (`onDismiss`), plus après un délai fixe de 450 ms.

## A2032 — Lot 2 : la fluidité de la session

- **Le socle** (`Theme.swift`) : `Mouvement` porte l'échelle de la PWA (120, 200, 300 ms, sortie
  `cubic-bezier(.2,.8,.2,1)`, le rebond `pop`) ; `AppuiPWA` (`.appui(échelle)`) est l'état d'appui des boutons de la
  session : un léger assombrissement et un enfoncement (quai .96, cartes .98) ; `EtatAppui` fait de même pour les
  tuiles de la capsule, qui ne sont pas des boutons (lu sur leur appui long, sans le changer). « Réduire les
  animations » est lu : plus d'enfoncement ni de glissement, un fondu de 120 ms.
- **F1** : un bloc neuf entre en glissant de 14 pt (depuis la gauche au retour d'une complication, `cxReturn`), 300 ms ;
  l'ancien part d'un coup — jamais deux blocs l'un sur l'autre ; le haut de page sans animation.
- **F2** : la coche fait le `pop` de la PWA (0,6 → 1,15 → 1, 280 ms), au geste seulement — ni à l'apparition du bloc,
  ni au décochage.
- **F3** : tout ce qui se touche en session s'enfonce sous le doigt (étapes, réponses, « Continuer », quai, Conduite,
  capsule) ; les boutons de la PWA (`BoutonPWA`) animent leur appui.
- **F6** : les horloges battent ensemble : ancrées sur le début de la session, plus sur l'instant où la vue a été faite.
- **F8** : la jauge du cycle descend d'un trait continu (`Jauge`), sa remise à zéro se fait d'un coup.
- **F9** : le compte d'un geste fait le `cnPop` (1 → 1,09 → 1) et un retour haptique au « + n » touché (jamais quand
  le compte change par une étape ou un partage) ; « Horodater » aussi.
- **F10** : « RACS » maintenu se remplit pendant 0,8 s, se vide au relâcher ; un toucher trop bref fait dire
  « maintenir » deux secondes ; un retour haptique de succès.
- **F11** : le point du métronome bat au rythme choisi ; le bord d'une tuile échue bat jusqu'à « Vu » (fixes sous
  « Réduire les animations »).
- **F12** : « Relire à voix haute », « Constaté », « Quitter », le détail d'un repère et l'aperçu « ✓ heure » du quai
  s'ouvrent en 200 ms.
- **Reporté : F7** (la Conduite refaite deux fois par seconde) — il faut sortir le défilement de la `TimelineView` et
  en poser une par carte ; c'est une restructuration de l'écran, à mesurer sur l'appareil avant et après : elle se fera
  quand la série d'essais du Mac pourra la vérifier.
