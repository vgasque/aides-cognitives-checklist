import XCTest

/// La première ouverture (A2120), sur un appareil neuf : `-essaiBienvenue`. Les autres essais la passent (`-essaiNeuf` seul).
@MainActor
final class EssaisPremiereOuverture: EssaisCommuns {
    private static let titre = "Les bons gestes, cochés au bon moment."

    private func image(_ nom: String) {
        Thread.sleep(forTimeInterval: 0.8)   // horloge : l'écran posé
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = nom; a.lifetime = .keepAlways
        add(a)
    }
    private func ouvrir(_ enPlus: [String] = []) throws {
        try lancer(enPlus: ["-essaiBienvenue", "-alarmesAcceptees"] + enPlus)
        try constater("la bienvenue s'ouvre, sans demande du système") {
            self.present(Self.titre) && self.accueilSysteme.alerts.count == 0
        }
    }
    private func passerLesAutorisations() throws {
        try constater("la page des autorisations dit pourquoi") { self.present("Les notifications") && self.present("Les alarmes") }
        try toucher("Continuer", exact: true)
        autoriser(attente: 5)
    }

    func testBienvenueDecouvrir() throws {
        try ouvrir()
        image("bienvenue")
        // App fermée avant d'avoir choisi : la bienvenue attend.
        try lancer(garde: true, enPlus: ["-alarmesAcceptees", "-essaiSombre"])
        try constater("fermée sans choisir, la bienvenue revient") { self.present(Self.titre) }
        image("bienvenue-sombre")
        try toucher("Découvrir avec 2 exemples")
        image("autorisations-sombre")
        try passerLesAutorisations()
        try constater("l'accueil montre les deux exemples") { self.present(Aide.acr) && self.present(Aide.ana) }
        try lancer(garde: true)
        try constater("elle ne revient plus") { self.present(Aide.acr) && !self.present(Self.titre) }
        try aller("Moi")
        try toucher("Rôle et limites")
        try constater("le rôle se relit en entier dans Moi") { self.present("Ni diagnostic, ni calcul de dose") }
        image("role")
    }

    func testBienvenuePartirDeZero() throws {
        try ouvrir()
        try toucher("Partir de zéro")
        image("autorisations")
        try passerLesAutorisations()
        try constater("l'accueil est vide et dit quoi faire") { self.present("Commencez votre bibliothèque") && !self.present(Aide.acr) }
        image("accueil-vide")
        try toucher("Ajouter les 2 exemples")
        try constater("les exemples arrivent") { self.present(Aide.acr) && self.present(Aide.ana) }
        try constater("la suite se propose") { self.present("Faites-en votre bibliothèque") && self.present("Importer un fichier") }
        image("accueil-deux-exemples")
    }

    func testBienvenueMeConnecter() throws {
        try ouvrir()
        try toucher("Me connecter", pause: false)
        try passerLesAutorisations()
        try constater("l'écran de connexion s'ouvre", delai: 10) { self.present("Aucun mot de passe") }
        image("connexion")
        try toucher("Plus tard", exact: true)
        try constater("sans compte, l'accueil et ses exemples") { self.present(Aide.acr) && !self.present("Aucun mot de passe") }
    }

    /// Rejoindre ne demande rien d'autre que le code ; refermé, on retrouve la bienvenue. En très grand texte, les choix
    /// viennent après les rappels, et tout s'atteint.
    func testBienvenueRejoindre() throws {
        try ouvrir(["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"])
        image("bienvenue-grand-texte")
        try toucher("Rejoindre une session")
        try constater("la saisie du code s'ouvre") { self.present("Code affiché sur son écran") }
        try toucher("Annuler", exact: true)
        try constater("la bienvenue est de retour") { self.present(Self.titre) || self.present("Partir de zéro") }
        XCTAssertEqual(accueilSysteme.alerts.count, 0)
    }
}
