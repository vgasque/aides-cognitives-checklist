import XCTest

/// DES GESTES AU HASARD (A2103) : les essais suivent des chemins écrits, un doigt pressé n'en suit aucun. Une graine, un écran,
/// un geste parmi ce qui est touchable ; l'app doit rester ouverte et répondre. Joué à la demande :
/// `TEST_RUNNER_HASARD=1-6` (graines), `TEST_RUNNER_HASARD_GESTES=120`. La suite des gestes est écrite au journal (« HASARD »),
/// et la même graine rejoue les mêmes choix tant que les écrans sont les mêmes.
final class EssaisAuHasard: EssaisCommuns {
    private struct De { var x: UInt64
        mutating func tirer(_ n: Int) -> Int { x = x &* 6364136223846793005 &+ 1442695040888963407; return Int((x >> 33) % UInt64(max(1, n))) }
    }
    /// Rien ne part chez un serveur, rien n'ouvre une autre app.
    private static let interdits = ["connect", "code", "compte", "Partager", "partage", "Imprimer", "Enregistrer dans", "Photo", "photo", "appareil",
                                    "Réglages du système", "iOS", "Rejoindre", "PubMed", "Annuler la dictée", "Dictée", "Emoji", "Clavier suivant"]
    private static let touchables: Set<XCUIElement.ElementType> = [.button, .cell, .switch, .tab, .menuItem, .textField, .textView, .searchField, .link, .slider, .segmentedControl]

    func testLAppTientAuxGestesAuHasard() throws {
        let env = ProcessInfo.processInfo.environment
        guard let g = env["HASARD"] else { throw XCTSkip("mesure jouée à la demande") }
        let bornes = g.split(separator: "-").compactMap { Int($0) }
        let graines = (bornes.first ?? 1)...(bornes.last ?? 1), n = Int(env["HASARD_GESTES"] ?? "") ?? 120
        for graine in graines { try jouer(graine, n, en: graine % 3) }
    }

    private func jouer(_ graine: Int, _ n: Int, en depart: Int) throws {
        var de = De(x: UInt64(graine) &* 0x9E37_79B9_7F4A_7C15 &+ 1), suite: [String] = []
        // Un départ sur trois en session, un sur trois au très grand texte.
        let grand = depart == 2 ? ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"] : []
        try lancer(enPlus: ["-essaiPartagee", "-essaiProtocole", "-essaiTrace"] + grand)
        if depart == 1 { try toucher(Aide.acr, pause: false); try toucher("Démarrer", exact: true) }
        func dire(_ s: String) { suite.append(s); print("HASARD \(graine) · \(suite.count) · \(s)") }
        for _ in 0..<n {
            guard app.state == .runningForeground else {
                if app.state == .notRunning { XCTFail("graine \(graine) : l'app s'est fermée après \(suite.suffix(8).joined(separator: " → "))"); return }
                dire("retour dans l'app"); app.activate(); Thread.sleep(forTimeInterval: 1); continue
            }
            let t = Date.now
            guard let vus = lecture() else {
                if app.state == .notRunning { XCTFail("graine \(graine) : l'app s'est fermée après \(suite.suffix(8).joined(separator: " → "))") }
                else { XCTFail("graine \(graine) : l'écran ne se lit plus après \(suite.suffix(8).joined(separator: " → "))") }
                return
            }
            let lu = Date.now.timeIntervalSince(t)
            if lu > 8 { dire("△ écran lu en \(Int(lu)) s") }
            let ecran = app.frame, clavier = vus.first { $0.type == .keyboard && !$0.frame.isEmpty }?.frame.minY ?? .infinity
            let choix = vus.filter { v in
                Self.touchables.contains(v.type) && v.enabled && v.montre && !v.frame.isEmpty
                    && ecran.insetBy(dx: 2, dy: 2).contains(CGPoint(x: v.frame.midX, y: v.frame.midY)) && v.frame.midY < clavier
                    && !Self.interdits.contains { v.label.contains($0) }
            }
            let w = app.windows.firstMatch
            func point(_ v: Vu) -> XCUICoordinate { w.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: v.frame.midX, dy: v.frame.midY)) }
            switch de.tirer(20) {
            case 0: dire("glisser vers le haut"); app.swipeUp()
            case 1: dire("glisser vers le bas"); app.swipeDown()
            case 2: dire("glisser du bord gauche")
                w.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: 0.5)).press(forDuration: 0.05, thenDragTo: w.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.5)))
            case 3 where clavier < .infinity: dire("écrire"); app.typeText(["1", "é ", "🫀", "\n", "**a** "][de.tirer(5)])
            case 4 where !choix.isEmpty: let v = choix[de.tirer(choix.count)]; dire("deux fois « \(v.label.prefix(50)) »"); point(v).doubleTap()
            case 5 where !choix.isEmpty: let v = choix[de.tirer(choix.count)]; dire("maintenir « \(v.label.prefix(50)) »"); point(v).press(forDuration: 1.3)
            case 6: dire("quitter l'app et revenir"); XCUIDevice.shared.press(.home); Thread.sleep(forTimeInterval: 0.6); app.activate()
            case 7: dire("tourner l'appareil"); XCUIDevice.shared.orientation = [.portrait, .landscapeLeft, .landscapeRight][de.tirer(3)]
            default:
                guard !choix.isEmpty else { dire("rien à toucher : au milieu"); w.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.1)).tap(); break }
                let v = choix[de.tirer(choix.count)]; dire("« \(v.label.prefix(50)) »"); point(v).tap()
            }
            Thread.sleep(forTimeInterval: 0.35)
        }
        XCUIDevice.shared.orientation = .portrait
        XCTAssertNotEqual(app.state, .notRunning, "graine \(graine) : l'app s'est fermée après \(suite.suffix(8).joined(separator: " → "))")
        // L'app rouverte sur ses propres données : ce que le hasard a écrit se relit.
        app.terminate(); try? lancer(garde: true)
        XCTAssertEqual(app.state, .runningForeground, "graine \(graine) : l'app ne se rouvre pas")
    }
}
