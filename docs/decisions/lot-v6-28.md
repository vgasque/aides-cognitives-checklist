# Lot v6.28 — La Conduite dans le même mouvement ; le pincer ; la ligne « Parcours » de la Frise

**Origine.** Plan « Bloc ⇄ Tout voir ⇄ Conduite » (12/12/2026), lots 2 à 4, lancés par l'auteur (« Go ») après la
v6.27.2. Maquette de référence : planche « Continuum » (trois vues d'une même session, chacune avec sa miniature en
haut : la capsule pour la Conduite, le fil pour « Tout voir »). Décidé par l'auteur avant le lot : la rangée du bas de la
Conduite est retirée, le métronome reste ; la ligne « Parcours » est montrée dans la Frise ; le pincer entre sans essai
préalable.

## A1216 — La Conduite du téléphone porte le fil ; sa rangée du bas est retirée ; la touche verte y ramène
Amende A1178, A1180 et A1187 (la rangée « ‹ Revenir à l'aide · Bloc n »), étend A1208.
- **Le fil sous la tête** « ‹ Aide · nom · durée » (`filHtml(f,{cd:true})`) : UN SEUL bouton (`.cd-fil`,
  `[data-cdfil]`), qui mène droit à « Tout voir » (`cdVersTout`) sans repasser par le bloc. Ses pastilles y sont des
  dessins, sans commande ni nom propre : le nom accessible est celui du bouton (« Parcours, ici bloc n — tout voir »).
  Au téléphone seulement (la Conduite plein écran, `cdOn()` hors mode étendu) : sur tablette, le fil est dans la page
  (planche « Continuum » : « le fil s'ajoute en haut de la page, pas dans la Frise »). En Lecture seule, il ne répond
  pas.
- **La rangée du bas est retirée** (`#cdBloc`, `.cd-bloc`, `.cd-bl`, et l'écriture de `cdSync`) : elle faisait
  double emploi avec la touche verte du quai. Le pied (`.cd-foot`) ne porte plus que le métronome, collé à droite, et
  n'existe que s'il y en a un.
- **La touche du quai est verte quand la Conduite est à l'écran** (`cdVisible()` : plein écran du téléphone, ou mode
  étendu de la tablette) — c'est « loin de chez soi », comme l'aperçu (A1207). Elle dit « Bloc n » ; son toucher ferme
  la Conduite, puis « Tout voir » si l'on y était venu du bloc, et pose la carte en cours (`cxScrollTo`, le passage en
  cours). « ‹ Aide » et « Côte à côte » font la même chose (`cdRetourBloc`).
- **Le mode étendu ne survit plus à un aller-retour par « Tout voir »** : la bascule de format remet `cdFull` et
  `cdRo` à zéro (il se rouvrait au retour sans qu'on l'ait demandé).
- La capsule ouvre toujours la Conduite depuis « Tout voir » (rien à câbler) : on passe de l'une à l'autre directement.

## A1217 — La capsule grandit en Conduite ; d'une vue d'ensemble à l'autre, un fondu
Valeurs de la planche « Continuum », sur l'échelle d'A1214 :
- **Capsule → Conduite** (téléphone) : le volet part du point de la capsule (`--zo`), de 86 % à 100 %, 240 ms sur
  `--ease-out`, fondu en 200 ms (`.rt-dock.cd.zm-cd`, `cdZoomDepuisCapsule`).
- **Conduite → « Tout voir »** et **Conduite → bloc** : un fondu croisé de 200 ms (`.zm-fd`, `cdFonduRetour`) — la
  capsule et le fil restent immobiles, repères ; on ne part pas du bloc, le zoom de la bascule n'a pas lieu d'être.
- Transform et opacité seulement, rien n'attend la fin (règle 11) ; sous mouvement réduit, le seul fondu en 120 ms.

## A1218 — Le pincer : la même bascule au doigt
- En session, sur le journal du bloc, rapprocher deux doigts ouvre « Tout voir » ; sur la Liste de « Tout voir », les
  écarter revient au bloc en cours (la touche du quai, donc le même chemin).
- La vue suit les doigts (échelle bornée à ±30 %, `PZ_COURSE`) et ne bascule qu'au relâchement, passé la moitié du
  geste ; en deçà elle revient (`.pz-back`, `--dur-2`). Règle de la pastille glissée (v4.29.0).
- La Page, le Schéma et la visionneuse gardent leur propre pincer, qui zoome (`pinchBind`, conteneurs marqués `_pz`) :
  on en sort par la touche verte, jamais en écartant les doigts.
- Jamais hors session, dans la Conduite, sous une fenêtre, ni quand un champ a le clavier (`pzPeut`). Safari :
  `gesturestart` arrêté pendant le geste. **Conséquence assumée** : en session, deux doigts sur le journal n'agrandissent
  plus la page ; la taille du texte reste réglable (Moi › Affichage). Hors session, rien ne change.
- Pas de View Transitions API : la bascule est déjà un zoom en CSS depuis A1214 (transform et opacité, mesuré à 130 %),
  sans instantané de page à capturer sous le `zoom` de `<html>` (règle 10).

## A1219 — La Frise a une ligne « Parcours » : chaque passage daté
Amende A700 (qui écartait ce couloir faute d'heures) pour la Frise.
- **Donnée neuve** : `Runtime.parc = [{s, b, t}]` — numéro de passage, bloc, heure où il devient le bloc en cours.
  Écrite par la seule porte du parcours (`navBout` → `parcSync`, juste avant le passage et une fois la tâche finie),
  donc par les quatre chemins locaux et par la réception d'un partage — l'hôte date alors à la RÉCEPTION : la ligne dit
  ce qui était à l'écran ici et à quelle heure, rien d'autre. Le premier passage prend l'heure du début de session.
  Garder `b` nomme un passage même après « Recommencer », qui renumérote.
- **Les heures ne voyagent pas** : `shareSnap`/`shareDiff` inchangés (règle 15).
- **Enregistrée** par `snapshotSession`, relue par le chargeur de session, **bornée** par `sanitizeSession`
  (`parcNorm` : 2 000 entrées, numéros et identifiants sûrs, heures dans la session, triées).
- **Dessin** (`cdParcRow`) : la rangée en tête de la Frise, aux classes de la Frise — un segment par passage, de son
  heure d'entrée au passage suivant, le dernier jusqu'à maintenant (ICI, au bleu de l'action) ; le numéro du bloc, ⚡ et
  l'ambre pour une complication (registre d'A918) ; un segment trop étroit pour son numéro reste muet ; au-delà de 60
  passages, les segments de moins d'un demi pour cent se fondent en un seul, muet. Calcul gardé tant que le parcours,
  l'échelle et la largeur n'ont pas changé (la Frise repeint chaque seconde).
- **Aucune durée écrite, aucune cible, aucun écart coloré** (§ 2, A700) : la ligne recopie des heures.
- **Registre RGPD** (`docs/deploiement-et-conformite.md` § 3, catégories de données) mis à jour dans le même lot :
  l'historique de sessions synchronisé porte l'heure d'entrée dans chaque bloc.

## Observé, non changé
- Le compte-rendu pourra recevoir la même ligne (sa frise, A700) : hors de ce lot.
- La Conduite du téléphone couché (`zlat`) garde son volet, sans fil (A1139).
