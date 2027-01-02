import XCTest

/// La Conduite : cycle, gestes, journal, métronome, Frise.
@MainActor
final class EssaisConduite: EssaisCommuns {
    // MARK: - Conduite

    /// Le bouton du cycle, à la hauteur de « RACS » : sur iPad, le fil affiché à côté porte un bloc du même nom.
    private func analyse() throws -> XCUIElement {
        let y = try commande("RACS", exact: true).frame.midY
        guard let b = app.buttons.matching(egal("Analyse du rythme")).allElementsBoundByIndex
            .first(where: { $0.isHittable && abs($0.frame.midY - y) < 30 }) else { throw echec("« Analyse du rythme » manque à côté de « RACS »") }
        return b
    }

    func testConduiteCycle() throws {
        try demarrer(Aide.acr)
        try ouvrirConduite()
        try toucher("Démarrer", exact: true)
        let depart = temps()
        try constater("le cycle décompte") { self.temps() != depart }
        // A2099 : un doigt pressé touche deux fois ; un seul cycle passe.
        try analyse().doubleTap()
        try constater("un double appui passe au cycle 2") { self.present("Cycle 2") }
        Thread.sleep(forTimeInterval: 1)
        if present("Cycle 3") { throw echec("un double appui sur « Analyse du rythme » a compté deux cycles") }
        try toucher("Pause", exact: true)
        let pause = temps()
        Thread.sleep(forTimeInterval: 3)
        if temps() != pause { throw echec("« Pause » n'arrête pas le cycle") }
        try toucher("Relancer", exact: true, pause: false)
        try constater("« Relancer » relance le cycle") { self.temps() != pause }
        try analyse().tap()
        try constater("le cycle 3 commence") { self.present("Cycle 3") }

        let racs = try commande("RACS", exact: true)
        racs.tap()
        Thread.sleep(forTimeInterval: 1)
        if present("Nouvel arrêt") { throw echec("« RACS » part sur un simple toucher : il doit se maintenir") }
        // A2099 : le doigt glisse de vingt-cinq points pendant l'appui ; il tient encore.
        let ici = racs.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.5))
        ici.press(forDuration: 0.1, thenDragTo: ici.withOffset(CGVector(dx: 25, dy: 0)), withVelocity: .slow, thenHoldForDuration: 1.3)
        try constater("maintenir « RACS » arrête le cycle") { self.present("Nouvel arrêt") }
        try toucher("Nouvel arrêt", pause: false)
        try constater("« Nouvel arrêt » relance le cycle") { self.app.buttons["Pause"].exists }
    }

    /// Ce qui vit avec la session survit à la Conduite en plein écran, et s'arrête avec la session — chaque fois.
    func testMetronomeEtSessionALaFermeture() throws {
        // Deux témoins peuvent exister (la racine, et la session présentée par-dessus) : le premier trouvé pouvait être
        // celui de la racine, masqué sous la session sur iPad. On lit celui qui existe et porte une valeur, le dernier
        // posé d'abord (le plus haut dans la pile).
        func temoin() -> String {
            let tous = app.descendants(matching: .any).matching(identifier: "temoinSession").allElementsBoundByIndex
            for t in tous.reversed() where t.exists { if let v = t.value as? String, !v.isEmpty { return Self.normaliser(v) } }
            return ""
        }
        try demarrer(Aide.acr)
        try constater("une session à l'écran") { temoin().hasSuffix("sessions 1") }
        try ouvrirConduite()
        try toucher("Démarrer", exact: true)
        try basculer("Métronome 110")
        try constater("le métronome bat") { temoin().hasPrefix("métronome en marche") }
        try fermerConduite()
        try constater("il bat encore, la Conduite fermée") { temoin().hasPrefix("métronome en marche") && temoin().hasSuffix("sessions 1") }
        try ouvrirConduite()
        try fermerConduite()
        try constater("encore après un aller-retour") { temoin().hasPrefix("métronome en marche") && temoin().hasSuffix("sessions 1") }
        for tour in 1...2 {
            try toucher("Plus", exact: true)
            try entree("Terminer la session")
            try terminerSiDemande()
            try constater("tour \(tour) : sur le compte rendu, le métronome est arrêté, plus de session") {
                temoin().hasPrefix("métronome arrêté") && temoin().hasSuffix("sessions 0")
            }
            try toucher("Fermer", exact: true, pause: false)
            try constater("tour \(tour) : l'accueil compte zéro session") { temoin().hasSuffix("sessions 0") }
            if tour == 1 {
                try toucher("Démarrer", exact: true)
                autoriser(attente: 1)
                try constater("une session rouverte repart de zéro") { temoin().hasSuffix("sessions 1") }
            }
        }
    }

    func testConduiteGesteEtJournal() throws {
        try demarrer(Aide.acr)
        try ouvrirConduite()
        for geste in ["Noter — Chocs", "Noter — Adrénaline"] {
            try toucher(geste, pause: false)
            try constater("« \(geste) » s'inscrit au journal") { self.present("n° 1") }
            try toucher("Retirer — ")
            try constater("« Retirer » efface « \(geste) »") { !self.present("n° 1") }
        }
    }

    /// Maintenir le nom d'un geste propose « Retirer 1 ».
    func testRetirerUnDepuisLeGeste() throws {
        try demarrer(Aide.ana)
        try ouvrirConduite()
        try toucher("Noter — Adrénaline")
        // La carte se lit d'un seul tenant (A2156) : son nom, et pour valeur le compte puis l'état.
        func compteur() -> String { self.app.descendants(matching: .any).matching(self.egal("Adrénaline IM")).firstMatch.value as? String ?? "" }
        try constater("la dose est au journal et au compte") { self.present("n° 1") && compteur().hasPrefix("1") }
        try amener("Adrénaline IM", exact: true).press(forDuration: 1.2)
        try entree("Retirer 1")
        // Comme dans la PWA : le compte redescend, l'heure notée reste au journal.
        try constater("la dose est retirée du compte") { compteur().hasPrefix("0") }
    }

    /// Un minuteur et un compteur ajoutés pour cette session seulement, puis retirés.
    func testMinuteurEtCompteurDeSession() throws {
        try demarrer(Aide.ana)
        try ouvrirConduite()
        try toucher("Minuteur", exact: true)
        // Les durées s'amènent entières au-dessus des trois touches, sans défiler (elles s'ouvraient sous le bas du panneau).
        try constater("les six durées se voient") {
            // Par le cadre : l'outil dit ces boutons « non touchables » alors qu'ils sont entiers à l'image (essai iPhone).
            let h = self.app.buttons.matching(self.contient("Horodater")).allElementsBoundByIndex.map(\.frame).filter { !$0.isEmpty }.map(\.minY).max()
            let bas = min(self.app.frame.maxY, self.grandEcran ? .infinity : h ?? .infinity)
            return ["1:00", "2:00", "15:00"].allSatisfy { mot in
                let d = self.app.buttons[mot].firstMatch
                return d.exists && !d.frame.isEmpty && d.frame.minY >= self.app.frame.minY && d.frame.maxY <= bas + 1
            }
        }
        app.buttons["2:00"].firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        Thread.sleep(forTimeInterval: 0.6)
        let tuile = app.descendants(matching: .any).matching(NSPredicate(format: "label MATCHES %@", "Minuteur de 2[ \\u00A0]min, [0-9:]+")).firstMatch
        try constater("le minuteur de 2 minutes tourne") { tuile.exists && !tuile.label.hasSuffix(" 2:00") }
        try amener("Minuteur de 2 min").press(forDuration: 1.2)
        try entree("Nommer…")
        // Elle reste ouverte : portée par la tuile, l'horloge la refermait en une seconde et demie.
        guard app.alerts.textFields.firstMatch.waitForExistence(timeout: 5) else { throw echec("la fenêtre du nom ne s'ouvre pas") }
        Thread.sleep(forTimeInterval: 4)
        try constater("la fenêtre du nom reste ouverte") { self.app.alerts.textFields.firstMatch.exists }
        try nommer("Garrot", puis: "Enregistrer")
        try constater("le minuteur porte son nom") { self.present("Garrot dans") }
        try amener("Garrot dans").press(forDuration: 1.2)
        try entree("Retirer ce minuteur")
        try constater("le minuteur ajouté est retiré") { !self.present("Garrot dans") }
        try toucher("Compteur", exact: true, pause: false)
        try constater("le compteur naît à 1, noté au journal") { self.present("Noter — Compteur 1") && self.present("n° 1") }
        try amener("Compteur 1", exact: true).press(forDuration: 1.2)
        try entree("Retirer ce compteur")
        try constater("le compteur ajouté est retiré") { !self.present("Noter — Compteur 1") }
    }

    func testNommerUnRepere() throws {
        try demarrer(Aide.acr)
        try toucher("Horodater", quai: true)
        try ouvrirConduite()
        try toucher("Heure notée")
        try toucher("Reculer de 2 minutes", exact: true)
        try ecrire("Nom", "Intubation")
        try toucher("Enregistrer", exact: true)
        try constater("le repère porte son nom et sa nouvelle heure") { self.present("Intubation") && self.present("corrigée") }
        try toucher("Intubation")
        try toucher("Revenir à")
        try toucher("Enregistrer", exact: true)
        try constater("l'heure d'origine est revenue") { self.present("Intubation") && !self.present("corrigée") }
    }

    /// Le son lui-même ne s'entend pas depuis un essai : seul l'état du bouton est constaté.
    func testMetronome() throws {
        try demarrer(Aide.acr)
        try ouvrirConduite()
        try toucher("Démarrer", exact: true)
        let m = app.switches.matching(contient("Métronome 110")).firstMatch
        try basculer("Métronome 110")
        try constater("le métronome est en marche") { (m.value as? String) == "1" }
        try basculer("Métronome 110")
        try constater("le métronome est arrêté") { (m.value as? String) == "0" }
    }

    func testConduiteFriseEtLectureSeule() throws {
        try XCTSkipUnless(grandEcran, "sur grand écran seulement")
        try demarrer(Aide.acr)
        try ouvrirConduite()
        try toucher("Plein écran")
        colonne = false
        try toucher("Frise", exact: true, pause: false)
        try constater("la frise s'affiche") { self.present("Cycles") || self.present("Cycle 1 en cours") }
        try toucher("Cartes", exact: true, pause: false)
        try constater("les cartes reviennent") { self.present("Noter — Chocs") }
        // Comptés, pas « touchables » : l'outil juge caché un bouton du bas qui répond, et les trois colonnes sont derrière.
        func gestes() -> Int { app.buttons.matching(contient("Noter — Chocs")).count }
        let tous = gestes()
        try toucher("Lecture seule")
        try constater("aucun geste ne se touche") { self.present("aucun geste ne se touche") && gestes() < tous }
        try toucher("Rendre la main", pause: false)
        try constater("les gestes reviennent") { gestes() == tous }
        try toucher("Côte à côte")
        try constater("les colonnes reviennent") { self.present("Vérifier conscience") }
    }
}
