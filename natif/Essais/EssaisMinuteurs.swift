import XCTest

/// Les minuteurs et leurs alarmes : de vraies échéances, deux à quatre minutes chacun.
@MainActor
final class EssaisMinuteurs: EssaisCommuns {
    // MARK: - Minuteurs et alarmes (deux à quatre minutes chacun)

    func testMinuteurSeLanceSePauseSeRemet() throws {
        try demarrer(Aide.ana)
        // Son seul minuteur mène le panneau : le grand temps est le sien, « Démarrer » est là d'emblée ou une étape le lance.
        try ouvrirConduite()
        let depart = temps()
        try toucher("Démarrer", exact: true, pause: false)
        try constater("« Démarrer » lance le minuteur") { self.temps() != depart && self.temps() != "" }
        try toucher("Pause", exact: true)
        let pause = temps()
        Thread.sleep(forTimeInterval: 3)
        if temps() != pause || pause.isEmpty { throw echec("« Pause » n'arrête pas le minuteur") }
        // Maintenir le grand temps : « Remettre à zéro ».
        guard let grand = grandTemps() else { throw echec("le temps n'est pas à l'écran") }
        grand.press(forDuration: 1.2)
        try entree("Remettre à zéro")
        try constater("le minuteur est revenu au départ") { self.temps() == depart }
    }

    /// Le menu d'un minuteur EN MARCHE tient ouvert : l'écran se redessine deux fois par seconde sous lui (non prouvé du
    /// troisième audit).
    func testLeMenuDUnMinuteurTientOuvert() throws {
        try demarrer(Aide.acr)
        try ouvrirConduite()
        try toucher("Démarrer", exact: true, pause: false)
        guard let grand = grandTemps() else { throw echec("le temps n'est pas à l'écran") }
        grand.press(forDuration: 1.2)
        try constater("le menu s'ouvre") { self.app.buttons["Remettre à zéro"].firstMatch.exists }
        for s in 1...8 {   // horloge : 8 s, au-delà de tout rafraîchissement
            Thread.sleep(forTimeInterval: 1)
            guard app.buttons["Remettre à zéro"].firstMatch.exists else { throw echec("le menu s'est fermé seul après \(s) s") }
        }
        try entree("Remettre à zéro")
        try constater("le minuteur est revenu au départ") { self.app.buttons["Démarrer"].firstMatch.exists }
    }

    /// Audit U5 : une session en cours a, sur l'accueil, « Reprendre » (la session d'un toucher) et « Terminer… ».
    func testLaSessionSeReprendDeLAccueil() throws {
        func enSessionSansEntree() -> Bool {
            self.enSession && !self.app.buttons.matching(identifier: "entreeAide").allElementsBoundByIndex.contains { $0.exists && $0.isHittable }
        }
        try demarrer(Aide.acr)
        try toucher("Ranger la session", exact: true)
        // Une seule session : le bandeau du bas la porte, sans carte sur l'accueil (A2040). Un toucher y ramène.
        let bandeau = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Session en cours, '")).firstMatch
        try constater("le bandeau porte la session, seul") { bandeau.exists && bandeau.isHittable && !self.app.buttons["Terminer…"].exists }
        bandeau.tap()
        try constater("un toucher sur le bandeau rouvre la session, pas l'écran d'entrée") { enSessionSansEntree() }
        try toucher("Ranger la session", exact: true)
        // Deux sessions : l'accueil les liste, pour choisir laquelle reprendre ou terminer.
        try aller("Accueil")
        try toucher(Aide.ana, pause: false)
        try constater("la seconde aide s'ouvre") { self.aideOuverte }
        try toucher("Démarrer", exact: true)
        try constater("la seconde session démarre") { self.enSession }
        try toucher("Ranger la session", exact: true)
        try aller("Accueil")
        try toucher("Terminer…", exact: true, pause: false)
        try constater("« Terminer… » pose la question de fin") { self.present("Terminer la session ?") }
        try toucher("Poursuivre", exact: true)
        // Relecture du lot 1 : terminée depuis la session rouverte par l'accueil, son compte rendu reste à l'écran — la
        // rangée qui l'avait ouverte part, la présentation ne part pas avec elle.
        try toucher("Reprendre", exact: true)
        try constater("« Reprendre » rouvre la session, pas l'écran d'entrée") { enSessionSansEntree() }
        try toucher("Plus", exact: true)
        try entree("Terminer la session")
        try terminerSiDemande()
        try constater("le compte rendu s'affiche") { self.present("Compte rendu") }
        Thread.sleep(forTimeInterval: 1.5)   // horloge : le compte rendu ne doit pas se refermer seul
        try constater("le compte rendu reste à l'écran") { self.present("Compte rendu") }
    }

    /// Session à l'écran, le cycle repart seul : l'écran passe à l'ambre (retour d'essai du 31/12, aucun signal lumineux).
    /// Mesuré sur la capture : le bleu moyen baisse par rapport au rouge.
    func testLeCycleQuiRepartSeVoitALEcran() throws {
        minuteursCourts = true
        try lancerLeCycle()
        let base = Self.teinte()
        var plus = 0.0
        let fin = Date.now.addingTimeInterval(30)
        while Date.now < fin && plus < 0.08 { plus = max(plus, Self.teinte() - base) }
        guard plus >= 0.08 else { throw echec("aucun signal lumineux à l'échéance (écart au plus \(plus))") }
    }
    /// Retour d'essai du 31/12 : lancer un minuteur faisait dire « App fermée » à l'écran, et descendait la page. Cycle court :
    /// l'heure limite n'est qu'à une vingtaine de minutes, le cas de l'auteur.
    func testLancerUnMinuteurNeDitPasQueLAppEstFermee() throws {
        minuteursCourts = true
        try lancerLeCycle()
        let fin = Date.now.addingTimeInterval(4)   // l'avis paraissait 2 s après la coche
        while Date.now < fin {
            if present("App fermée") || present("app fermée") || present("Alarmes jusqu") { throw echec("un avis paraît alors que tout va bien") }
        }
    }
    /// Rouge moins bleu, en moyenne sur l'écran (0 à 1).
    private static func teinte() -> Double {
        guard let i = XCUIScreen.main.screenshot().image.cgImage,
              let c = CGContext(data: nil, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpaceCreateDeviceRGB(),
                                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return 0 }
        c.interpolationQuality = .medium
        c.draw(i, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        guard let d = c.data?.assumingMemoryBound(to: UInt8.self) else { return 0 }
        return (Double(d[0]) - Double(d[2])) / 255
    }

    func testLAlarmeSAnnonceHorsDeLaSession() throws {
        minuteursCourts = true   // cycle de 20 s : l'échéance arrive en 20 s au lieu de 2 min
        try lancerLeCycle()
        try toucher("Ranger la session", exact: true)
        // La bande des alarmes est devant tout écran hors session, et ramène à la session d'un toucher. On l'attend elle :
        // « Analyse du rythme » seul est aussi un bloc, écrit dans la page de l'aide sur iPad.
        // La place est réservée dès que le cycle tourne : l'alarme prend la ligne sans rien déplacer (vidéo iPad : la page
        // descendait sous le doigt à l'échéance).
        let enCours = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Session en cours, '")).firstMatch
        try constater("la session qui tourne a sa ligne, avant l'échéance") { enCours.exists }
        let place = enCours.frame
        let bande = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Alarme — '")).firstMatch
        try constater("l'alarme du cycle s'annonce hors de la session", delai: 50) { bande.exists }
        try constater("l'alarme prend la même place, rien ne bouge") {
            abs(bande.frame.minY - place.minY) < 2 && abs(bande.frame.height - place.height) < 2
        }
        try constater("la bande des alarmes est touchable") { bande.exists && bande.isHittable }
        // Au bas de tout écran, sans rien recouvrir de ce qu'on touche en haut.
        try aller("Bibliothèque")
        let filtrer = try commande("Filtrer et trier", exact: true)
        let image = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        image.name = "bande-alarme-bibliotheque"; image.lifetime = .keepAlways
        add(image)
        try constater("la bande ne recouvre pas la Bibliothèque") {
            bande.exists && filtrer.isHittable && !filtrer.frame.intersects(bande.frame)
        }
        bande.tap()
        try constater("la bande rouvre la session") { self.enSession }
    }

    /// A2087 : l'annonce d'un cycle qui repart seul s'efface quinze secondes après l'échéance ; elle restait tout le cycle
    /// suivant, et demandait encore l'analyse 98 s plus tard.
    func testLAnnonceDUnCycleSEfface() throws {
        minuteursCourts = true
        try lancerLeCycle()
        try toucher("Ranger la session", exact: true)
        let bande = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Alarme — '")).firstMatch
        try constater("l'alarme du cycle s'annonce hors de la session", delai: 50) { bande.exists }
        try constater("puis la ligne dit de nouveau le temps qui reste", delai: 19) { !bande.exists }
        try constater("la session a toujours sa ligne") {
            self.app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Session en cours, '")).firstMatch.exists
        }
    }

    /// A2089 : panneau fermé, les boutons du cycle partaient à l'échéance, quand on analyse. On les touche juste après.
    func testLesBoutonsDuCycleRestentApresLEcheance() throws {
        minuteursCourts = true   // cycle de 20 s : fenêtre de 5 s
        try lancerLeCycle()
        let faite = app.buttons.matching(NSPredicate(format: "label == 'Analyse du rythme'")).firstMatch, racs = app.buttons["RACS"]
        func secondes() -> Int? { temps().split(separator: ":").last.flatMap { Int($0) } }
        // Le départ du premier cycle, d'après le temps lu : fermer la Conduite a pu prendre dix secondes.
        let depart = Date.now.addingTimeInterval(Double((secondes() ?? 20) - 20))
        // Le temps remonte : le cycle vient de repartir. Un simulateur lent le voit trop tard : on prend le tour suivant.
        func echeance() throws {
            var avant = 0
            try constater("le cycle repart", delai: 75) {
                guard let s = secondes() else { return false }
                defer { avant = s }
                return avant > 0 && avant < 12 && s >= 18
            }
        }
        try echeance()
        if !faite.exists || !racs.exists { throw echec("à l'échéance, « ✓ Analyse du rythme » ou « RACS » n'est plus là") }
        // Le numéro où l'on est, lu Conduite ouverte (fermée, la ligne entière est un bouton « Ouvrir la Conduite »).
        let touche = temps()
        // On touche juste après une échéance : le nombre de tours de 20 s, arrondi, dit laquelle — la première a pu être manquée.
        let tours = Int((Date.now.timeIntervalSince(depart) / 20).rounded())
        faite.tap()
        try constater("« ✓ Analyse » fait repartir le temps", delai: 3) { (secondes() ?? 0) >= 18 }
        try ouvrirConduite()
        let numero = (2...8).first { present("Cycle \($0)") }
        guard let numero else { throw echec("aucun numéro de cycle (touché à \(touche))") }
        try fermerConduite()
        try echeance()
        guard racs.exists else { throw echec("« RACS » n'est plus là juste après l'échéance") }
        racs.press(forDuration: 1.3)
        try constater("« RACS » maintenu juste après l'échéance arrête le cycle") { self.present("Nouvel arrêt") }
        // L'échéance a déjà compté son cycle : « ✓ Analyse » ne doit pas en ajouter un.
        if numero != tours + 1 { throw echec("« ✓ Analyse » juste après l'échéance : cycle \(numero), \(tours + 1) attendu") }
    }

    /// Sortir de la session, PUIS de l'app : le système doit tout de même prévenir à l'heure.
    func testLAlarmeNotifieAppEnArrierePlan() throws {
        minuteursCourts = true   // cycle de 20 s, signal d'avant à 5 s
        // Sans l'autorisation, aucune alarme n'est possible : une demande restée sans réponse accusait l'app à tort.
        try lancer()
        if !Self.autorisee { autoriser(attente: 90) }
        try lancerLeCycle()
        let depart = Date.now
        try toucher("Ranger la session", exact: true)
        XCUIDevice.shared.press(.home)
        let alerte = accueilSysteme.descendants(matching: .any).matching(contient("Analyse du rythme")).firstMatch
        guard alerte.waitForExistence(timeout: 60) else { throw echec("aucune notification à l'échéance du cycle") }
        // Le premier signal vient cinq secondes avant la fin des 20 s : bien plus tôt, c'est l'alarme d'une AUTRE session.
        let apres = Date.now.timeIntervalSince(depart)
        if apres < 10 { throw echec("une notification est arrivée au bout de \(Int(apres)) s : elle n'est pas de ce cycle") }
        // La session se termine ici : son cycle sonnait pendant l'essai suivant, et la bande recevait son toucher.
        try lancer()
        try ouvrirHorsSession(Aide.acr)
    }

    func testUnMinuteurEchuSAcquitte() throws {
        minuteursCourts = true   // l'adrénaline à 20 s au lieu de 4 min
        try demarrer(Aide.acr)
        try ouvrirConduite()
        try toucher("Noter — Adrénaline")
        try fermerConduite()
        guard app.buttons.matching(egal("Vu")).firstMatch.waitForExistence(timeout: 60) else {
            throw echec("un minuteur échu n'a pas de bouton « Vu »")
        }
        try toucher("Vu", exact: true)
        try constater("« Vu » acquitte l'alarme") { !self.app.buttons.matching(self.egal("Vu")).firstMatch.exists }
    }

    /// Replié, le panneau dit le compte sans rien compter : le toucher l'ouvre, un effleurement ne note jamais une dose.
    func testLePanneauReplieNeCompteRien() throws {
        try XCTSkipIf(grandEcran, "en trois colonnes, la Conduite est toujours dépliée")
        try demarrer(Aide.ana)
        try ouvrirConduite()
        try constater("la Conduite est dépliée") { self.present("Noter — Adrénaline IM") }
        try constater("rien n'est compté") { !self.present("n° 1") }
        try toucher("Noter — Adrénaline IM", pause: false)
        try constater("la dose est au journal") { self.present("n° 1") }
        try fermerConduite()
        try constater("replié, les boutons des gestes n'y sont plus") { !self.present("Noter — Adrénaline IM") }
        try constater("les trois touches n'ont pas bougé") { self.enSession }
    }

    /// Tirer le panneau vers le haut l'ouvre, vers le bas le replie ; le cycle reste sous les yeux dans les deux cas.
    func testTirerLePanneau() throws {
        try XCTSkipIf(grandEcran, "en trois colonnes, il n'y a pas de panneau à tirer")
        try lancerLeCycle()
        try constater("replié, le temps du cycle est là") { self.temps() != "" }
        try commande("Ouvrir la Conduite").coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.25)))
        try constater("tiré vers le haut, il s'ouvre") { self.present("Noter — Chocs") }
        try commande("Replier la Conduite").coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.9)))
        try constater("tiré vers le bas, il se replie, le cycle tourne") { !self.present("Noter — Chocs") && self.temps() != "" }
    }
}
