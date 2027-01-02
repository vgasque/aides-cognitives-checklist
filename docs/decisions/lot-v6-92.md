# Lot v6.92 — La session comme sur iOS, essayée en exercice (A1632-A1633)

Dernière étape du rapprochement web et iOS (audit « Audit web et iOS », étape « la session »), après A1621-A1631. L'auteur a choisi
« par étapes », la session en dernier et **d'abord en exercice** : le mode crise ne change pas d'écran sans avoir été essayé.
**Une session réelle est donc inchangée, au pixel** (captures avant et après, téléphone et tablette).

## A1632 — En exercice libre, au téléphone : un seul panneau, en bas

L'app native met ce qui bouge et ce qui se touche au même endroit, sous le pouce (A2099, A2108 de l'app). Le web partageait la session
entre une capsule en haut (le temps) et un quai en bas (les touches).

- **Le panneau** (`#panHead`, dans `#sessionDock`) : une ligne qui dit ce que compte le temps (« Cycle 3 · Analyse du rythme dans »), le
  temps, deux gestes au plus (ce qui est dû d'abord, puis ce qui a une échéance, puis ce qui est compté). Le toucher ouvre la Conduite.
- **Les boutons ne viennent que quand ils servent** : « Vu » sur une alarme ; « Analyse du rythme » et « RACS » (maintenu) dans les 15
  dernières secondes ; « Nouvel arrêt » pendant l'arrêt ; « Démarrer » sur un minuteur à l'arrêt. Parus seuls, ils sont sourds 0,6 s et poussent vers le
  haut : les trois touches ne bougent pas.
- **Un cycle reparti seul attend l'analyse**, en ambre, 30 s au plus ; la dire ramène son temps à zéro sans compter un tour (`panAttend`).
- **Trois touches égales** : complication · Horodater · Vue d'ensemble (le mot d'A1621, jusque-là tenu hors de la session).
- **« Terminer l'exercice… »** passe dans le menu ⋯ ; plus de « Fin » en bas. Le placard « ▲ Exercice · 05:19 » est sous le titre,
  l'en-tête reste hachuré ; la capsule et le bandeau se taisent.
- **Quand** : `panOn()` — exercice LIBRE, moins de 780 px, téléphone debout, hors partage, aperçu et essai. Le reste garde son écran : session
  réelle, exercice guidé (il montre les touches une à une), exercice partagé, tablette, téléphone couché (quai latéral, A1135).

Une seule logique : `panSync` ne fait que peindre ; les gestes sont ceux de la Conduite (`tmNextDo`, `tmHaltDo`, sortis de ses écouteurs).

Pièges payés : `gd-on` de la carte du guide varie à chaque pose ; s'en servir faisait clignoter le panneau (la présence de `#gdTip` fait foi).
Les classes `.pan-…` appartiennent aux annotations d'un PDF (A1487) : le panneau est en `.spn-…`, la page en `pan-ex`.

Mots de l'app non repris, et dits : « ▲ Critique » et « Compte 1 dose » sur une étape (le web garde A1315 et A1203).

**Ce qui reste à décider par l'auteur, après essai** : l'étendre aux sessions réelles. Rien d'autre ne l'engage.

## A1633 — « S'exercer », en haut de l'aide

Avant la session, « Démarrer » partageait le bas de l'écran avec « ▲ Exercice » : deux départs côte à côte, dont un seul compte en urgence.
« S'exercer » est un bouton de l'en-tête, comme dans l'app ; « Démarrer » a la largeur pour lui seul. Le choix (libre, guidé) est le
même (A963), la cible aussi (44 px — le halo des boutons ronds de l'en-tête n'en donnait que 42, corrigé pour tous). À 360 px de mise en page,
la vue d'ensemble s'y réduit à son icône, nommée.

Formes refusées (par l'auteur, sur l'app native) : « S'exercer » dans le menu ⋯ ; en second bouton à toute largeur ; en lien sous « Démarrer ».
