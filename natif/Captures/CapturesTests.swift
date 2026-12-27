import XCTest

/// Le parcours de l'app dans le simulateur, une image par écran : sert à MONTRER l'app, pas à la valider. Un élément
/// introuvable se dit dans le journal et le parcours continue : l'image prise montre où il en était.
/// Lancé par `.github/workflows/natif-captures.yml` ; les images sortent en artefact.
final class CapturesTests: XCTestCase {
    @MainActor func testClair() { parcourir("clair") }
    @MainActor func testSombre() { parcourir("sombre") }

    @MainActor private func parcourir(_ suffixe: String) {
        continueAfterFailure = true
        let tablette = UIDevice.current.userInterfaceIdiom == .pad
        XCUIDevice.shared.orientation = tablette ? .landscapeLeft : .portrait
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR"]
        app.launch()
        var n = 0

        func image(_ nom: String) {
            Thread.sleep(forTimeInterval: 1.2)
            n += 1
            let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            a.name = String(format: "%02d-%@-%@", n, nom, suffixe)
            a.lifetime = .keepAlways
            add(a)
        }

        // Tirer depuis le milieu : un balayage qui part du bas de l'écran réduit la fenêtre d'un iPad.
        func defiler() {
            let a = app.coordinate(withNormalizedOffset: CGVector(dx: 0.6, dy: 0.65))
            a.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.6, dy: 0.3)))
        }

        @discardableResult
        func toucher(_ mot: String, exact: Bool = false, attente: TimeInterval = 4) -> Bool {
            let p = NSPredicate(format: exact ? "label == %@" : "label CONTAINS %@", mot)
            let fin = Date.now.addingTimeInterval(attente)
            var glisses = 0
            repeat {
                for q in [app.buttons, app.cells, app.staticTexts] {
                    if let e = q.matching(p).allElementsBoundByIndex.last(where: { $0.exists && $0.isHittable }) {
                        e.tap()
                        return true
                    }
                }
                if glisses < 3 { defiler(); glisses += 1 }
            } while Date.now < fin
            print("CAPTURES · introuvable : \(mot)")
            return false
        }

        func autoriser() {
            let b = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons
            for mot in ["Autoriser", "Allow"] where b[mot].waitForExistence(timeout: 2) { b[mot].tap(); return }
        }

        func finirSession(_ nom: String) {
            toucher("Fin", exact: true)
            image("\(nom)-terminer")
            toucher("Terminer", exact: true)
            image("\(nom)-compte-rendu")
            defiler()
            image("\(nom)-compte-rendu-suite")
            toucher("Fermer", exact: true)
        }

        image("accueil")
        toucher("Bibliothèque", exact: true)
        image("bibliotheque")
        toucher("Moi", exact: true)
        image("moi")
        if !toucher("Rechercher", exact: true, attente: 1) { toucher("Recherche", exact: true) }
        let champ = app.searchFields.firstMatch
        if champ.waitForExistence(timeout: 4) { champ.tap(); champ.typeText("adrénaline") }
        image("recherche")

        // Anaphylaxie : l'écran d'entrée, un bloc, une décision, la complication, le compte rendu.
        app.terminate()
        app.launch()
        toucher("Anaphylaxie")
        image("anaphylaxie-entree")
        defiler()
        image("anaphylaxie-entree-suite")
        app.terminate()
        app.launch()
        toucher("Anaphylaxie")
        toucher("Démarrer")
        autoriser()
        image("anaphylaxie-bloc")
        toucher("Retirer / arrêter")
        toucher("Appeler à l")
        image("anaphylaxie-bloc-coche")
        toucher("Continuer", exact: true)
        image("anaphylaxie-decision")
        toucher("Bronchospasme")
        // La touche ouvre un menu ; l'entrée du menu ouvre la complication.
        Thread.sleep(forTimeInterval: 1)
        toucher("Bronchospasme")
        image("anaphylaxie-complication")
        finirSession("anaphylaxie")

        // Arrêt cardiaque : la Conduite.
        app.terminate()
        app.launch()
        toucher("Arrêt cardiaque")
        image("acr-entree")
        toucher("Démarrer")
        autoriser()
        image("acr-bloc")
        toucher("RCP immédiate")
        toucher("Continuer", exact: true)
        image("acr-decision")
        toucher("Oui — choquable")
        image("acr-choquable")
        toucher("Tout voir —")
        for vue in ["Liste", "Page", "Schéma"] {
            toucher(vue, exact: true)
            image("acr-tout-voir-\(vue == "Schéma" ? "schema" : vue.lowercased())")
        }
        toucher("Liste", exact: true, attente: 2)
        toucher("Revenir au bloc", attente: 2)
        toucher("Choc immédiat")
        toucher("Conduite")
        image("acr-conduite")
        toucher("Démarrer", exact: true, attente: 2)
        toucher("Noter — Adrénaline", attente: 2)
        Thread.sleep(forTimeInterval: 5)
        image("acr-conduite-en-cours")
        defiler()
        image("acr-conduite-suite")
        toucher("Aide", exact: true)
        finirSession("acr")
    }
}
