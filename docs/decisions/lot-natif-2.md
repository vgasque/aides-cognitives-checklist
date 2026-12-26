# Lot natif 2 — Le mode crise complet, en natif

## A1532 — Le mode crise de l'app native : le moment des étapes vérifié contre la PWA, les coches liées au même comportement, les sons et les alarmes du système

**Contexte.** Lot 2 du plan natif (`natif/PLAN.md`, A1529) : tout ce qui sert pendant une session — moment des
étapes, revue « à tout moment », bande des repères, quai, Conduite, métronome, signal d'avant, sons, alarmes en
arrière-plan, activité en direct, écran gardé allumé, reprise, compte rendu et son PDF, exercice.

**Décision.**

1. **Le moment d'une étape est porté nom pour nom et vérifié contre la PWA.** `AidesMoteur/Moment.swift` porte
   `momentOf`, `momGroup`, `momPass`, `momTid`, `stepMoment`, `visitNeed`, `stepsDone` (avec l'appartenance de
   `flowPlan` : blocs atteints depuis le départ, plus les orphelins qui ne sont ni une complication ni une revue),
   `momTag` et `momNextHtml` (« … au prochain passage », A1174). `natif/outils/vecteurs-moteur.mjs` joue deux
   scénarios dans la PWA (`?__actest`) et écrit `vecteurs-moment.json` ; les tests Swift exigent les mêmes états,
   les mêmes comptes de passages et le même total d'étapes.
2. **Une coche liée se comporte comme dans la PWA.** Cocher une étape qui lance un minuteur le relance
   (`tmRestart`) ; une étape qui compte un geste incrémente son compteur et relance le minuteur que ce compteur
   relance ; décocher dans les 10 s rend le minuteur d'avant (délai de grâce) et retire le repère du compteur
   (`evRetire`). Le texte de l'étape cochée est archivé avec la session (A707). Quitter une boucle arrête ses
   minuteurs (`loopExitStops`) ; entrer dans un bloc arme ses minuteurs une fois.
3. **La revue « à tout moment » et la bande des repères** (`Revue.swift`) : clés de coche de revue, « Nouvelle
   revue », repères d'`item.poso` en trois états dits en mots (« fait », « à faire », « à préparer »).
4. **La Conduite** (`Conduite.swift`, `ConduiteView`) : carte du cycle (temps à 60 pt, « Cycle suivant » ou le mot
   de l'échéance écrit par l'auteur, « RACS » maintenu 0,8 s, « Nouvel arrêt »), rangées de gestes (`gstTag`,
   `gstNext`, « il y a mm:ss · 1 fois sur N »), journal des quatre derniers repères avec « Retirer », Cartes · Frise
   et « Lecture seule » en largeur régulière. Plein écran au téléphone, feuille au Mac.
5. **Les sons passent par `AVAudioEngine`**, session audio « lecture » sur iPhone : le signal d'avant (deux notes),
   la fin (les deux notes puis une note tenue, A1190), le métronome bouclé sur un tampon. Le contexte est refait
   après une interruption (A1189, A1233).
6. **En arrière-plan, des notifications « sensibles au temps », pas critiques.** `Alarmes` programme l'échéance de
   chaque minuteur qui tourne (huit pour un minuteur bouclé) et son signal d'avant quand l'app passe en arrière-plan,
   et les retire au retour. Les alertes critiques exigent un droit d'Apple ; AlarmKit reste une option à évaluer au
   lot 14. L'activité en direct (ActivityKit, extension `AidesActivite`, iPhone seulement) montre le bloc, le
   minuteur et l'échéance sur l'écran verrouillé et dans la Dynamic Island.
7. **La session terminée entre dans l'historique** (`historique.json`, 200 au plus), et son compte rendu
   (`CompteRendu` dans le noyau, `CompteRenduView`) se lit dans Moi › Sessions et depuis l'aide ; « Enregistrer… »
   écrit un PDF A4 vectoriel découpé en pages (`ImageRenderer`). Aucune donnée patient.
8. **L'exercice** : une porte « Exercice » à côté de « Démarrer » (A963), un bandeau pendant la session, un compte
   rendu « d'exercice ».

**Ce qui n'est pas fait dans ce lot.** L'exercice GUIDÉ (`GUIDE_ETAPES`, A467) attend le lot 3, parce qu'il suit
« Tout voir ». Le partage de session (lot 9) et la synchro de l'historique (lot 8) ne sont pas là. Le noyau est
testé sous Linux (tous les tests passent) ; **l'interface de ce lot n'a pas encore été compilée** par Xcode, et
rien n'a été lancé sur un appareil.
