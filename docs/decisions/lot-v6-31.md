# Lot v6.31 — le métronome sur le Mac, la Frise qui montre le passé, le compteur qui dit son minuteur

Retours de l'auteur du 13/12/2026, après usage. Planches avant / après montrées et validées (« OK pour le reste »)
avant le code de la Frise.

## A1233 — Le son du métronome : session audio déclarée avant le contexte, contexte refait s'il se bloque

**Constat.** Sur Safari du Mac, le point du métronome bat mais rien ne sonne ; l'alarme d'un minuteur sonne. Sur
iPhone, le métronome sonne. Non reproductible ici (pas de WebKit) : le défaut n'est pas observé, il est déduit du
code. Deux chemins pouvaient laisser le contexte audio muet sans rien dire :
1. la session audio « lecture » (A1190) était déclarée au premier son, donc APRÈS la création du contexte. Changer la
   catégorie d'une session audio pendant qu'un contexte joue peut l'interrompre, et un contexte interrompu ne se
   relance que sous un toucher. Quand le métronome était le premier son de la session, il se coupait lui-même ;
2. le tick du métronome tentait `resume()` hors d'un toucher (refusé par Safari) et recommençait indéfiniment.

**Décision.**
- `audioLecture()` déclare la session avant toute création de contexte (`ensureAudio`, `audioNeuf`) ; `audioSortie`
  ne la change plus en cours de route (sans effet si elle est déjà posée).
- Le tick compte ses échecs : un contexte qui n'est pas « running » après cinq battements (0,5 s), ou qui se dit
  « running » mais dont l'horloge ne bouge plus depuis 600 ms, est marqué douteux (`_acDoute`) ; le prochain toucher
  le refait (`audioNeuf`, A1189), et le métronome s'y rebranche.
- Le toucher du bouton « Métronome » refait sur-le-champ un contexte arrêté ou interrompu (hors « suspended », que
  `ensureAudio` relance déjà sous ce même toucher).

Rien ne change à l'écran (règle 11 : aucune notification). **À vérifier sur un Mac par l'auteur.**

## A1234 — La Frise montre les cycles passés ; la ligne « Parcours » la quitte

**Constat.** « Pourquoi on ne voit pas ce qu'il s'est passé avant ? » La ligne du cycle ne dessinait que le cycle en
cours et les deux suivants : l'heure de début de chaque cycle n'était écrite nulle part (seuls `firstAt` et le compte
`cycles` existaient). Et la ligne « Parcours » (A1219), le temps passé sur chaque bloc, n'était « peut-être pas
nécessaire ».

**Décision.**
- Nouveau champ de session `timers[id].deb` : `[[n, t]…]`, le numéro de chaque cycle et son heure de début, pour un
  minuteur qui se relance. Noté au tick (`tmDebNote`), une fois par numéro — une pause ne le déplace pas ; les cycles
  passés app masquée sont rattrapés à leur durée ; remis à zéro avec le minuteur ; 500 au plus. Relu borné par
  `tmDebFrom` (numéros et heures strictement croissants, entrées impropres écartées), dans `sanitizeSession` comme à la
  restauration. Champ AJOUTÉ (règle 12 : libre), local comme `firstAt` : `shareSnap`/`shareDiff` ne le portent pas
  (règle 15).
- La Frise dessine chaque cycle passé (`.cfz-seg.pas`, neutre, numéro gris) de son début au début du suivant ; un
  écart de plus d'une fois et demie la durée (un arrêt « RACS », une pause) le borne à sa durée — la bande hachurée de
  l'arrêt dit le reste. Le cycle arrêté se dessine jusqu'à son arrêt. Numéro muet s'il ne tient pas (22 px, 30 pour
  deux chiffres).
- La ligne « Parcours » est retirée de la Frise : `cdParcRow` et son CSS (`.cfz-seg.pc` et variantes) purgés
  (règle 14 : zéro émission). `Runtime.parc` reste écrit et enregistré (A1219) — le retirer serait retirer un champ du
  modèle (règle 12), sans gain ; il reste disponible pour le compte-rendu.

**Forme écartée.** Garder « Parcours » en tête (option proposée, non retenue).

## A1235 — La feuille d'un compteur dit le minuteur que chaque ＋ relance

**Constat.** « Ce geste revient « quand on veut » » s'affichait pour un compteur relié à un minuteur, et rien ne
disait que chaque ＋ relançait ce minuteur ; l'auteur l'a découvert en le supprimant (« toutes les 4 minutes »). Le
message de suppression parlait d'étapes, pas du compteur qui perdait son rythme.

**Décision.**
- Rangée « Ce geste revient » : seconde ligne « et chaque ＋ relance « nom » (durée) », ou « tenu par le minuteur
  « nom » » en mode « après un délai ».
- « Quand on veut », compteur relié : « Rien n'est annoncé ; chaque ＋ relance quand même « nom » (durée). » ;
  « Après un délai… », délai tenu par le minuteur : « … le supprimer retire le délai. »
- La durée se dit une fois, dans la rangée du rythme : la rangée du minuteur relancé n'a pas de seconde ligne (essayée,
  « il sonne 4 min après chaque ＋ » redisait la même chose et portait la feuille au-delà de 760 px, borne d'A1227).
- Supprimer un minuteur dit le compteur qui le perd (`edLiensOk` rend `cns`, `tmDelDit`) : « « Adrénaline » ne relance
  plus de minuteur », ou « « Chocs » revient désormais quand on veut » quand le compteur n'a plus d'autre rythme.

Aucun champ du modèle ne change. Non reproduit : « pas cliquable, ouvre les autres » (tous les choix répondent sous
Chromium) — en attente de précisions de l'auteur.
