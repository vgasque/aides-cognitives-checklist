# Lot natif 0 — L'app native, réécrite en SwiftUI

## A1529 — L'application devient aussi native (iPhone, iPad, Mac, Apple Watch), réécrite de zéro, sur le même format

**Demande de l'auteur (20/12/2026).** « Porter absolument toutes les fonctionnalités en natif sur iPhone, iPad, macOS
et watchOS » ; « repars de zéro et recode tout s'il le faut pour avoir le plus propre possible » ; « le design natif
également » ; « iOS 27 minimum ».

**Décision.**

1. **Réécriture complète en Swift 6 / SwiftUI, par lots** (choix sur carte parmi trois : tout en SwiftUI · coque native
   embarquant la PWA · natif pour le seul mode crise). Le plan et l'état des lots vivent dans `natif/PLAN.md`.
2. **Le format ne bouge pas.** L'app native lit et écrit le modèle v4, champ pour champ ; elle partage la base Supabase,
   les exports et le prompt IA avec la PWA. `Migration` est le portage de `migrate()`, `migrateProtocol()` et
   `sanitizeCats()` — mêmes bornes, mêmes renommages, références jamais régénérées, champs inconnus bornés (A695).
   Témoin : les deux aides d'exemple, extraites de la PWA, ressortent de l'app native à l'identique.
3. **Le design est celui du système**, pas une copie du dessin web : Liquid Glass, `NavigationSplitView`, listes,
   feuilles et menus natifs, styles de texte Dynamic Type, couleurs système. La doctrine des registres (règle 8) se
   traduit en `.red`, `.orange`, `.green` et la teinte de l'app, **toujours avec un symbole et un mot**.
4. **Le noyau est séparé de l'interface** (`natif/AidesKit` : `AidesModele`, `AidesMoteur`) et compile sur Linux. Le
   moteur de session est un type valeur sans horloge (chaque geste reçoit son heure) : déterministe, testé, identique
   sur les quatre appareils.
5. **iOS, iPadOS, macOS et watchOS 27 au minimum**, Swift 6 en concurrence stricte. Aucune dépendance tierce (règle 13) :
   PDFKit, Vision, AVFoundation et Network remplacent pdf.js, jsQR et WebRTC ; la synchro parle à Supabase en REST.
6. **Le projet Xcode est décrit en texte** (`natif/project.yml`, XcodeGen) : le `.xcodeproj` se régénère, il ne se
   modifie pas à la main.

**Constat pendant le portage.** Les jalons de boucle (`milestones`) sont normalisés sur **tous** les blocs par `migrate`,
décisions comprises — l'« Analyse du rythme » de l'ACR d'exemple porte le sien. Le premier portage les réservait aux
blocs « à faire » ; le test de forme contre la PWA l'a montré.

**Ce qui reste à faire** : les lots 1 à 14 de `natif/PLAN.md`.

**Numérotation.** Écrite d'abord sous le numéro A1487, pris entre-temps par le lot v6.57 (annoter un
PDF) sur `main` ; renumérotée A1529 à la fusion. Le modèle v4 n'a pas changé entre la base du lot et
la v6.65.0 (`migrate`, `migrateProtocol`, `sanitizeCats`, `seed`, `seed2` intacts) : le noyau natif
reste à jour, seul le plan des lots gagne l'annotation des PDF (lot 6 bis).
