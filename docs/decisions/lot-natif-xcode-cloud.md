# Lot natif — Xcode Cloud

## A1530 — Xcode Cloud ne fait qu'envoyer sur TestFlight ; la compilation de tous les jours est sur GitHub

**Demande de l'auteur (26/12/2026).** « Ok oui prépare, mais il va falloir qu'on planifie pour respecter le 25 heures. »

**Décision.**

1. **Deux étages.** Chaque modification de `natif/` est compilée, archivée sans signature (iPhone · iPad · Watch, puis Mac) et
   testée par GitHub Actions (`.github/workflows/natif.yml` : archives sur `xcode-27`, tests sous Linux), gratuit pour un dépôt public. Xcode Cloud ne
   part que sur une étiquette `natif-…` ou à la main, pour signer et envoyer.
2. **Un seul workflow Xcode Cloud**, deux actions Archive, ni Test ni Analyze, cache gardé. Le déclencheur proposé d'office
   par Xcode (toute modification de `main`) est retiré : `main` vit au rythme de la PWA.
3. **Un budget écrit** (`natif/XCODE-CLOUD.md`) : 2 envois par semaine prévus, plafond à 20 h, 5 h de réserve. Le coût d'un
   envoi (30 min) est une HYPOTHÈSE, à remplacer par la mesure du premier.
4. **Le `.xcodeproj` reste dans le dépôt**, et XcodeGen ne tourne pas sur Xcode Cloud : Apple exige un projet présent en
   permanence. GitHub compare le projet committé à `project.yml` et prévient d'un écart.
5. **Le projet devient envoyable** : icône (tirée de `favicon.svg`, une par plateforme), version et numéro de build lus dans les
   réglages au lieu d'être figés à « 1.0 (1) » dans les `Info.plist`, signature automatique, catégorie « Médecine » exigée pour le Mac.
6. **Essais et captures une fois par version prête** (27/12/2026) : ils partent quand on pose l'étiquette « version prête »
   sur la PR (l'ôter, la remettre pour la suivante), plus à chaque poussée. GitHub n'offre que deux ou trois Mac à la fois et annule
   ce qui attend trop : six exécutions rouges sur quinze ne disaient rien de l'app. La compilation, les tests du noyau et
   l'inventaire des commandes restent automatiques. Retour arrière : remettre `paths:` dans les deux fichiers.

**Formes écartées.** Générer le projet dans `ci_scripts/ci_post_clone.sh` (déconseillé par Apple, et payé à chaque action) ;
un build Xcode Cloud par demande de fusion ; un envoi planifié chaque semaine (il partirait même sans changement).

**À revoir si** le dépôt devient privé : les minutes macOS de GitHub seraient alors facturées.
