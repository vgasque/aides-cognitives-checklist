import XCTest

/// Écrire un protocole à côté de son PDF (A2210-A2211).
@MainActor
final class EssaisAtelier: EssaisCommuns {
    /// Sélectionne un mot du document (appui long), jusqu'à ce que ses gestes s'affichent, puis en choisit un.
    private func prendrePassage(_ geste: String) throws {
        let x = grandEcran && app.windows.firstMatch.frame.width > app.windows.firstMatch.frame.height ? 0.14 : 0.3
        for y in [0.25, 0.3, 0.35, 0.22, 0.4, 0.45, 0.5, 0.55] {
            app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: x, dy: y)).press(forDuration: 1.2)
            if app.buttons[geste].firstMatch.waitForExistence(timeout: 2) { break }
        }
        app.buttons[geste].firstMatch.tap()
    }
    private func ouvrirLeProtocole() throws {
        try lancer(enPlus: ["-essaiProtocole"])
        try aller("Bibliothèque")
        try toucher("Ranger le chariot")
    }

    func testEcrireACoteDuPDF() throws {
        app.launchEnvironment["AIDES_ESSAI_PDF"] = "1"
        defer { app.launchEnvironment["AIDES_ESSAI_PDF"] = nil }
        try ouvrirLeProtocole()
        try toucher("Modifier", exact: true)
        try constater("« Modifier » propose le texte seul ou le PDF à côté") { self.present("Le texte seul") && self.present("Avec un PDF à côté") }
        try entree("Inventaire du chariot", exact: true)
        try constater("le document est ouvert à côté") { self.present("Page 1 sur 2") && self.present("Protocole") }
        let avant = texteDuProtocole()
        try constater("le texte du protocole est là") { !avant.isEmpty }

        // Un passage devient une puce, avec sa page.
        try prendrePassage("Puce")
        try constater("la puce est posée") { self.texteDuProtocole().count > avant.count && self.texteDuProtocole().hasPrefix(avant.trimmingCharacters(in: .whitespacesAndNewlines)) }
        let pose = texteDuProtocole()
        if app.buttons["Protocole"].firstMatch.exists { try toucher("Protocole", exact: true) }
        try constater("la ligne dit sa page") { self.present("Page 1 de Inventaire du chariot") }
        // Sa page la montre dans le document.
        try toucher("Page 1 de Inventaire du chariot", pause: false)
        try constater("le document revient à l'écran") { self.present("Page 1 sur 2") }

        // ✕ ne demande rien : la mise à jour attend, à part du protocole enregistré.
        try toucher("Fermer", exact: true)
        try constater("la mise à jour est gardée à part") { self.present("Une mise à jour est en cours") }
        try toucher("Reprendre", exact: true)
        try constater("le texte écrit est rendu") { self.texteDuProtocole() == pose }
        if app.buttons["Protocole"].firstMatch.exists { try toucher("Protocole", exact: true) }
        try toucher("Terminer", exact: true)
        try constater("le protocole est à jour") { !self.present("Une mise à jour est en cours") && self.present("Modifier") }
        try toucher("Modifier", exact: true)
        try toucher("Le texte seul", exact: true)
        try constater("la puce est dans le protocole enregistré") { self.texteDuProtocole() == pose }
    }

    func testRepartirEtChangerDeDocument() throws {
        app.launchEnvironment["AIDES_ESSAI_PDF"] = "1"
        defer { app.launchEnvironment["AIDES_ESSAI_PDF"] = nil }
        try ouvrirLeProtocole()
        try toucher("Modifier", exact: true)
        try entree("Inventaire du chariot", exact: true)
        try constater("le document est ouvert") { self.present("Page 1 sur 2") }
        let avant = texteDuProtocole()
        try prendrePassage("Texte")
        try constater("le passage est posé") { self.texteDuProtocole() != avant }
        try toucher("Document à côté")
        try entree("Ranger le PDF")
        try toucher("Mise à jour gardée à part")
        try entree("Repartir de la version enregistrée…")
        try toucher("Repartir", exact: true)
        try constater("le texte enregistré est rendu") { self.texteDuProtocole() == avant }
        try toucher("Écrire à côté d’un PDF…")
        try entree("Un autre PDF…")
        try constater("le document joint s'ouvre à côté") { self.present("Document d’essai") }
    }

    func testPartirDunPDF() throws {
        app.launchEnvironment["AIDES_ESSAI_PDF"] = "1"
        defer { app.launchEnvironment["AIDES_ESSAI_PDF"] = nil }
        try lancer()
        try creer("Partir d’un PDF…")
        try constater("le document s'ouvre à côté d'un protocole neuf") { self.present("Page 1 sur 2") }
        try prendrePassage("Titre")
        try constater("le titre est posé") { self.texteDuProtocole().hasPrefix("#") }
    }
}
