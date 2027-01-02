import XCTest

/// Écrire un protocole à côté de son PDF (A2210-A2211).
@MainActor
final class EssaisAtelier: EssaisCommuns {
    /// Un toucher prend le paragraphe ; « Au protocole », puis ce qu'il devient.
    private func prendrePassage(_ geste: String) throws {
        toucherUnParagraphe()
        try auProtocole(geste)
    }
    private func auProtocole(_ geste: String) throws {
        try constater("« Au protocole » est proposé") { self.app.buttons["Au protocole"].firstMatch.exists }
        Thread.sleep(forTimeInterval: 0.8)   // la rangée qui vient d'arriver n'écoute pas tout de suite
        try toucher("Au protocole", exact: true)
        try toucher(geste, exact: true)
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

    /// Parti du lecteur : on surligne, et le passage surligné va au protocole, qui s'ouvre à côté, le document à la même page.
    func testDeLAnnotationAuProtocole() throws {
        app.launchEnvironment["AIDES_ESSAI_PDF"] = "1"
        defer { app.launchEnvironment["AIDES_ESSAI_PDF"] = nil }
        try ouvrirLeProtocole()
        try toucher("Inventaire du chariot", pause: false)
        try toucher("Annoter", exact: true)
        try constater("« Surligner » est en main") { self.app.buttons["Surligner"].firstMatch.isSelected }
        for y in [0.25, 0.3, 0.35, 0.4, 0.45, 0.5] where (app.buttons["Au protocole"].firstMatch.value as? String) == "Rien à envoyer" {
            glisserSurLaPage(CGVector(dx: 0.15, dy: y), CGVector(dx: 0.8, dy: y))
            Thread.sleep(forTimeInterval: 0.5)
        }
        try constater("annoter n'ouvre rien : les outils restent") { self.app.buttons["Stylo"].firstMatch.exists && !self.present("Puce") }
        try auProtocole("Puce")
        try constater("l'éditeur est ouvert à côté du document") { self.app.buttons["Protocole"].firstMatch.exists || self.app.buttons["Terminer"].firstMatch.exists }
        if app.buttons["Protocole"].firstMatch.exists {
            try constater("le document est resté devant, ses outils aussi") { self.app.buttons["Stylo"].firstMatch.exists }
            try toucher("Protocole", exact: true)
        }
        try constater("la ligne dit sa page") { self.present("Page 1 de Inventaire du chariot") }
        try toucher("Terminer", exact: true)
        try constater("on est revenu au protocole, à jour") { !self.present("Une mise à jour est en cours") && self.present("Modifier") }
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
