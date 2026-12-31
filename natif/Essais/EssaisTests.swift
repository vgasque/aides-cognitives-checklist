import XCTest

/// L'ESSAI DES COMMANDES : chaque commande de l'app est cherchée, touchée, et son EFFET est constaté à l'écran.
/// Une commande absente, cachée ou sans effet fait échouer l'essai, avec une image. À l'inverse des captures
/// (`natif/Captures`), rien n'est toléré ici.
///
/// Les règles de sûreté du mode crise y sont écrites telles que la PWA les tient : un essai rouge est un défaut de
/// l'app, pas de l'essai. `natif/outils/commandes.py` vérifie qu'aucune commande du code n'est oubliée ici.
///
/// Les essais partagent le stockage du simulateur : chacun remet en place ce qu'il a changé, et repart d'une aide
/// sans session (`demarrer`).
@MainActor
final class EssaisTests: XCTestCase {
    private lazy var app = XCUIApplication()
    private lazy var accueilSysteme = XCUIApplication(bundleIdentifier: "com.apple.springboard")

    private enum Aide {
        static let acr = "Arrêt cardiaque"
        static let ana = "Anaphylaxie"
    }

    // MARK: - L'accessibilité, écran par écran (mesure, à la demande)

    /// L'audit d'accessibilité d'Apple sur chaque écran principal, en clair, en sombre puis en très grand texte. C'est une
    /// MESURE, pas une règle : elle ne joue qu'à la demande (`TEST_RUNNER_AUDIT_ACCES=1`), et sa liste se trie à la main.
    func testAccesClair() throws { try auditerLAcces("clair", []) }
    func testAccesSombre() throws { try auditerLAcces("sombre", [], sombre: true) }
    func testAccesGrandTexte() throws {
        try auditerLAcces("grand texte", ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"])
    }

    private func auditerLAcces(_ regime: String, _ enPlus: [String], sombre: Bool = false) throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["AUDIT_ACCES"] != nil, "mesure jouée à la demande")
        let avant = XCUIDevice.shared.appearance
        XCUIDevice.shared.appearance = sombre ? .dark : .light
        defer { XCUIDevice.shared.appearance = avant }
        var trouves: [String] = [], manques: [String] = []
        func ecran(_ nom: String, _ chemin: () throws -> Void) {
            // Un écran qu'on n'atteint pas n'empêche pas de mesurer les suivants : il est dit à la fin.
            do {
                try lancer(enPlus: enPlus)
                try chemin()
                Thread.sleep(forTimeInterval: 1)   // horloge : l'écran posé, une animation fausse contrastes et cadres
                let image = XCTAttachment(screenshot: app.screenshot())
                image.name = "\(regime) · \(nom)"; image.lifetime = .keepAlways
                add(image)
                try app.performAccessibilityAudit { p in
                    let e = p.element
                    trouves.append("\(nom) | \(p.compactDescription) | \(e?.label ?? "?") | \(e.map { NSCoder.string(for: $0.frame) } ?? "?")")
                    return true   // noté, jamais arrêté : la liste entière d'un coup
                }
            } catch { manques.append("\(nom) : \(error)") }
        }
        ecran("Accueil") {}
        ecran("Bibliothèque") { try aller("Bibliothèque") }
        ecran("Suivi") { try aller("Suivi") }
        ecran("Moi") { try aller("Moi") }
        ecran("Affichage et alarmes") { try aller("Moi"); try toucher("Affichage et alarmes") }
        ecran("Une aide") { try toucher(Aide.acr, pause: false) }
        ecran("Une session") { try demarrer(Aide.acr) }
        ecran("La Conduite") { try demarrer(Aide.acr); try ouvrirConduite() }
        ecran("Tout voir") { try demarrer(Aide.acr); try toucher("Vue d’ensemble —", quai: true) }
        ecran("L'éditeur d'aide") { try creer("Aide cognitive") }
        ecran("L'éditeur de protocole") { try creer("Protocole") }
        let liste = XCTAttachment(string: (["\(trouves.count) constats, \(manques.count) écrans non atteints (\(regime))"] + manques + trouves).joined(separator: "\n"))
        liste.name = "acces-\(regime)"; liste.lifetime = .keepAlways
        add(liste)
        print("ACCES " + (manques + trouves).joined(separator: "\nACCES "))
        XCTAssertTrue(manques.isEmpty, "écrans non atteints : \(manques.joined(separator: " ; "))")
    }

    // MARK: - Ouvrir une aide

    func testUneAideSOuvreDepuisLaBibliotheque() throws {
        try lancer()
        try aller("Bibliothèque")
        try toucher(Aide.ana, pause: false)
        try constater("toucher une aide dans la bibliothèque l'ouvre") { self.aideOuverte }
    }

    // MARK: - Menus et raccourcis (clavier d'iPad, barre des menus du Mac)

    /// Les commandes des menus (`CommandesApp`) au clavier : « Moi » (⌘4 ; « Réglages… », ⌘,, sur le Mac seulement)
    /// mène à Moi, « Rechercher » (⇧⌘F ; ⌘F sur le Mac) ouvre la recherche, son champ au clavier ; pendant une session, aucune n'emporte le
    /// mode crise (règle 11).
    func testLesRaccourcisDuClavier() throws {
        _ = ["Réglages…": ",", "Rechercher": "⇧f", "Rejoindre une session…": "j"]   // les commandes et leurs touches
        try lancer()
        // Aucun chiffre au clavier : le simulateur est en AZERTY, où ⌘4 part en ⌘⇧4 (la capture d'écran d'iPadOS).
        try aller("Moi")
        try constater("Moi est à l'écran") { self.present("Rejoindre une session") }
        app.typeKey("f", modifierFlags: [.command, .shift])   // « Rechercher »
        app.typeText("Anaph")
        try constater("⇧⌘F (« Rechercher ») ouvre la recherche, le champ au clavier") { self.present("résultat") && self.present(Aide.ana) }
        try demarrer(Aide.acr)
        app.typeKey("j", modifierFlags: .command)   // « Rejoindre une session… »
        app.typeKey("f", modifierFlags: [.command, .shift])
        Thread.sleep(forTimeInterval: 1)   // horloge : un témoin négatif, rien ne doit se passer
        try constater("pendant une session, ⌘J et ⇧⌘F ne quittent pas le mode crise") { self.enSession && !self.present("Rejoindre une session") }
    }

    /// Un éditeur ouvert couvre la fenêtre : ⌘2, « Rechercher » et ⌘N vidaient le chemin de l'accueil et pouvaient le fermer en
    /// pleine frappe (relecture de d94f9e6). L'éditeur reste, et ce qu'on a écrit aussi.
    func testLesRaccourcisNeFermentPasLEditeur() throws {
        try lancer()
        try creer("Aide cognitive")
        try constater("l'éditeur s'ouvre") { self.present("donnez-lui un titre") }   // le clavier monte sur le titre
        try fermerLeClavier()   // il couvre « Prise en charge » au téléphone
        try toucher("Prise en charge")
        try ecrire("Étape", "Raccourci tenu")
        app.typeKey("j", modifierFlags: .command)   // pas de chiffre : en AZERTY, ⌘2 partirait en ⌘⇧2
        app.typeKey("f", modifierFlags: [.command, .shift])
        app.typeKey("n", modifierFlags: .command)
        Thread.sleep(forTimeInterval: 1)   // horloge : un témoin négatif, rien ne doit se passer
        try constater("l'éditeur est toujours là, l'étape aussi") { self.tousLesChamps().contains("Raccourci tenu") }
        try retourSommaire()
        try toucher("Fermer", exact: true)
        try toucher("Quitter sans la garder")
        try constater("l'éditeur se ferme") { !self.editeurOuvert }
    }

    // MARK: - Session

    func testUneEtapeSeCocheEtSeDecoche() throws {
        try demarrer(Aide.acr)
        let etape = "Vérifier conscience"
        try toucher(etape, pause: false)
        try constater("« \(etape) » est cochée") { self.coche(etape) }
        try toucher(etape)
        try constater("« \(etape) » n'est plus cochée") { !self.coche(etape) }
    }

    /// Tant qu'une étape nécessaire reste à faire, « Continuer » ne doit pas faire avancer.
    func testContinuerNeLaissePasserAucuneEtape() throws {
        try demarrer(Aide.acr)
        try toucher("Vérifier conscience")
        if let c = visible("Continuer : "), c.isEnabled {
            throw echec("« Continuer » est proposé alors qu'il reste des étapes critiques")
        }
        try cocherPremierBloc()
        try toucher("Continuer : ", pause: false)
        try constater("la décision s'affiche") { self.present("Rythme choquable") }
        try constater("le bloc neuf s'affiche par son haut") { self.hautDuBlocVisible }
    }

    func testVoirLaSuivanteNeCocheRien() throws {
        try demarrer(Aide.acr)
        try toucher("Voir la suivante", pause: false)
        try constater("la première étape à faire est à l'écran") { self.visible("Vérifier conscience") != nil }
        for e in Self.premierBloc where coche(e) { throw echec("« Voir la suivante » a coché « \(e) »") }
    }

    func testChaqueReponseMeneASonBloc() throws {
        for (reponse, arrivee) in [("Oui — choquable", "Choc immédiat"), ("Non — non choquable", "RCP 2 min sans interruption"),
                                   ("RACS — pouls repris", "Confirmer le pouls")] {
            try demarrer(Aide.acr)
            try cocherPremierBloc()
            try toucher("Continuer : ")
            try toucher(reponse, pause: false)
            try constater("« \(reponse) » mène à « \(arrivee) »") { self.present(arrivee) }
        }
    }

    /// Le dernier bloc a une issue écrite dans la page, pas seulement le menu ⋯.
    func testLeDernierBlocATerminer() throws {
        try demarrer(Aide.acr)
        try cocherPremierBloc()
        try toucher("Continuer : ")
        try toucher("RACS — pouls repris")
        for e in ["Confirmer le pouls", "Ventilation", "Pression artérielle", "ECG 12"] { try toucher(e) }
        try commande("Terminer l", dansLaPage: true).tap()
        try constater("l'algorithme est dit terminé, la session continue") {
            self.present("Algorithme terminé") && self.present("Horodater")
        }
    }

    /// Une aide qui n'a qu'une complication l'ouvre d'un seul toucher ; « Reprendre » ramène au bloc interrompu.
    func testComplicationEtReprendre() throws {
        try demarrer(Aide.acr)
        let etape = Self.premierBloc[0]
        if !coche(etape) { try toucher(etape) }
        try constater("l'étape est cochée") { self.coche(etape) }
        try toucher("FV réfractaire", quai: true, pause: false)
        try constater("la complication s'ouvre d'un toucher") { self.present("Changer la position des pads") }
        try toucher("Reprendre", pause: false)
        try constater("on revient au bloc interrompu") { self.present(etape) }
        // Le MÊME passage, pas un second passage vide (A333) : ce qui était fait reste fait.
        try constater("l'étape cochée avant la complication l'est encore") { self.coche(etape) }

        try toucher("FV réfractaire", quai: true, pause: false)
        try constater("la complication s'ouvre de nouveau") { self.present("Changer la position des pads") }
        // Dedans, la touche devient le retour, en vert : elle ne rouvre jamais la complication.
        try constater("la touche porte le retour") { self.visible("Retour bloc 1", quai: true) != nil }
        try toucher("Retour bloc 1", quai: true, pause: false)
        try constater("un seul « Retour » ramène au bloc, coches comprises") { self.present(etape) && self.coche(etape) }
    }

    func testHorodater() throws {
        try demarrer(Aide.acr)
        try toucher("Horodater", quai: true)
        try ouvrirConduite()
        try constater("l'heure est au journal") { self.present("Heure notée") }
        try fermerConduite()
        try constater("on revient au bloc") { self.present("Vérifier conscience") }
    }

    func testRevueEtReperes() throws {
        try demarrer(Aide.acr)
        try cocherPremierBloc()
        try toucher("Continuer : ")
        try toucher("Oui — choquable")
        try toucher("causes réversibles")
        try toucher("Hypoxie", pause: false)
        try constater("l'hypothèse compte dans la revue") { self.present("1/8") }
        try toucher("Fermer", exact: true)
        try toucher("Plus", exact: true)
        try entree("Nouvelle revue · ")
        try constater("la revue repart de zéro") { !self.present("1/8") }
        try toucher("causes réversibles")
        try toucher("Hypoxie", pause: false)
        try constater("l'hypothèse se coche de nouveau") { self.present("1/8") }
        try toucher("Nouvelle revue", exact: true)
        try constater("« Nouvelle revue », sous la grille, remet aussi à zéro") { !self.present("1/8") }
        try toucher("Fermer", exact: true)
        try amener("Repères de ce bloc")
    }

    /// Une étape constatée se coche, un écart ne coche rien ; « Quitter » sort sans rien changer.
    func testRelireAVoixHaute() throws {
        try demarrer(Aide.acr)
        try toucher("Relire à voix haute", pause: false)
        try constater("la passe s'annonce") { self.present("lisez chaque étape à voix haute") }
        try toucher("Quitter", exact: true)
        try constater("« Quitter » rend le bloc") { !self.present("lisez chaque étape à voix haute") && !self.coche("Vérifier conscience") }
        try toucher("Relire à voix haute")
        for geste in ["Constaté ✓", "△ Écart", "Constaté ✓", "Constaté ✓"] { try toucher(geste) }
        try constater("le bilan dit l'écart") { self.present("3/4 vérifiées") }
        try toucher("Revenir au bloc", exact: true)
        try constater("les étapes constatées sont cochées, l'écart ne l'est pas") {
            self.coche("Vérifier conscience") && !self.coche("Alerter, appeler")
        }
    }

    func testLesListesSousLeBloc() throws {
        try demarrer(Aide.acr)
        try toucher("Ne pas oublier", pause: false)
        try constater("« Ne pas oublier » s'ouvre") { self.present("Minimiser les interruptions") }
        try toucher("Fermer", exact: true)
        try toucher("À vérifier", pause: false)
        try constater("« À vérifier » s'ouvre") { self.present("Plan dur sous le thorax") }
    }

    // MARK: - Fin de session

    func testFinDemandePuisTermine() throws {
        try demarrer(Aide.acr)
        try toucher("Plus", exact: true)
        try entree("Terminer la session")
        _ = try commande("maintenir 1,2 s")
        try toucher("Poursuivre", exact: true, pause: false)
        try constater("la session continue") { self.present("Vérifier conscience") }
        try toucher("Plus", exact: true)
        try entree("Nommer la session")
        try nommer("Essai nommé", puis: "Enregistrer")
        try toucher("Plus", exact: true)
        try entree("Terminer la session")
        try terminerSiDemande()
        try constater("le compte rendu s'affiche") { self.present("Compte rendu") }
        try toucher("Enregistrer…", pause: false)
        try constater("la feuille de partage s'ouvre", delai: 25) { self.app.otherElements["ActivityListView"].exists || self.present("PDF") }
        fermerFeuille()
        try toucher("Fermer", exact: true)
        _ = try commande("Démarrer", exact: true)
        try aller("Moi")
        try toucher("Données")
        try toucher("Sessions terminées", pause: false)
        try constater("la session est dans l'historique, avec son nom") { self.present("Essai nommé") }
        try toucher("Essai nommé", pause: false)   // d'autres essais ont pu laisser des sessions de la même aide
        try constater("son compte rendu se relit, avec son nom") { self.present("Durée totale") && self.present("Essai nommé") }
    }

    /// Le partage de session (A2015), sans compte et sans serveur : rejoindre dit ce qui est enregistré avant tout envoi ;
    /// partager demande d'abord un compte. Ce qui parle au serveur est essayé par le noyau (RelaisTests).
    func testPartageSansCompte() throws {
        try lancer()
        try aller("Moi")
        try toucher("Rejoindre une session", pause: false)
        try constater("l'écran d'entrée dit ce qui est enregistré, avant tout envoi") {
            self.present("Ce qui est enregistré, et par qui") && self.present("Rejoindre la session")
        }
        try toucher("Annuler", exact: true)
        try demarrer(Aide.acr)
        try toucher("Plus", exact: true)
        try entree("Partager la session")
        try constater("sans compte, la feuille dit d'abord de se connecter") { self.present("Connectez-vous") }
        try toucher("Terminé", exact: true, pause: false)
        try constater("la session continue") { self.enSession }
    }

    /// Quitter l'écran puis tuer l'app : la session et ses coches reviennent.
    func testLaSessionSurvitALaFermeture() throws {
        try demarrer(Aide.acr)
        try toucher("Vérifier conscience", pause: false)
        try constater("l'étape est cochée") { self.coche("Vérifier conscience") }
        try toucher("Ranger la session", exact: true)
        Thread.sleep(forTimeInterval: 1)
        app.terminate()
        // La relance garde ce qui a été écrit (c'est le témoin) : la même racine d'essai, sans la vider.
        app.launchArguments = app.launchArguments.map { $0 == "-essaiNeuf" ? "-essaiGarde" : $0 }
        app.launch()
        try toucher(Aide.acr)
        try toucher("Reprendre la session", pause: false)
        try constater("la coche est toujours là") { self.coche("Vérifier conscience") }
    }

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

    /// Bloqués, les appuis ne cochent rien ; maintenir rend la main.
    func testBloquerLesAppuis() throws {
        try demarrer(Aide.acr)
        try toucher("Plus", exact: true)
        try entree("Bloquer les appuis")
        try constater("l'écran le dit") { self.present("Appuis bloqués") }
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45)).tap()
        for e in Self.premierBloc where coche(e) { throw echec("un appui a coché « \(e) » malgré le blocage") }
        try commande("Débloquer").press(forDuration: 2)
        try constater("maintenir rend la main") { !self.present("Appuis bloqués") }
    }

    /// Le bloc neuf s'ouvre par son titre, sous la tête : caché sous le fil, on lisait le bloc sans son début.
    private var hautDuBlocVisible: Bool {
        let haut = cadreDeLaPage().minY
        return app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Bloc 2, '")).allElementsBoundByIndex
            .contains { $0.exists && !$0.frame.isEmpty && $0.frame.minY >= haut - 4 && $0.frame.minY < haut + 80 }
    }

    // MARK: - Conduite

    func testConduiteCycle() throws {
        try demarrer(Aide.acr)
        try ouvrirConduite()
        try toucher("Démarrer", exact: true)
        let depart = temps()
        try constater("le cycle décompte") { self.temps() != depart }
        try toucher("Pause", exact: true)
        let pause = temps()
        Thread.sleep(forTimeInterval: 3)
        if temps() != pause { throw echec("« Pause » n'arrête pas le cycle") }
        try toucher("Relancer", exact: true, pause: false)
        try constater("« Relancer » relance le cycle") { self.temps() != pause }
        try toucher("Analyse du rythme", exact: true, pause: false)
        try constater("le cycle 2 commence") { self.present("Cycle 2") }

        let racs = try commande("RACS", exact: true)
        racs.tap()
        Thread.sleep(forTimeInterval: 1)
        if present("Nouvel arrêt") { throw echec("« RACS » part sur un simple toucher : il doit se maintenir") }
        racs.press(forDuration: 1.3)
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
        try constater("la dose est au journal et au compte") { self.present("n° 1") && !self.app.staticTexts["0"].exists }
        try amener("Adrénaline IM", exact: true).press(forDuration: 1.2)
        try entree("Retirer 1")
        // Comme dans la PWA : le compte redescend, l'heure notée reste au journal.
        try constater("la dose est retirée du compte") { self.app.staticTexts["0"].exists }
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

    // MARK: - Vue d'ensemble

    func testToutVoirSesTroisVues() throws {
        try demarrer(Aide.acr)
        try toucher("Vue d’ensemble —", quai: true)
        try toucher("Page", exact: true)
        _ = try commande("Imprimer ou enregistrer…")
        // La Page s'ouvre sur le bloc en cours, à taille de lecture ; « Largeur » rend la feuille entière.
        try constater("l'échelle de la Page est dite") { self.echelle() != "" }
        let lecture = echelle()
        try toucher("Largeur", exact: true, pause: false)
        try constater("« Largeur » montre la feuille entière") { self.grandEcran || self.echelle() != lecture }
        let entiere = echelle()
        // Sur la planche : à l'échelle de l'app, sur iPad, les doigts partent hors de la feuille, qui n'occupe que le milieu.
        app.scrollViews["planche"].firstMatch.pinch(withScale: 2, velocity: 1)
        try constater("écarter deux doigts agrandit la Page") { self.echelle() != entiere }
        try toucher("Mon bloc", exact: true, pause: false)
        try toucher("Schéma", exact: true, pause: false)
        try toucher("Largeur", exact: true, pause: false)
        try constater("l'échelle est dite") { self.echelle() != "" }
        let zoom = echelle()
        try toucher("Agrandir", exact: true, pause: false)
        try constater("« Agrandir » change l'échelle") { self.echelle() != zoom }
        try toucher("Réduire", exact: true)
        try toucher("Largeur", exact: true, pause: false)
        try constater("« Largeur » revient à l'échelle ajustée") { self.echelle() == zoom }
        // Le même geste que `testPincerOuvreToutVoir`, là où il ne fait que zoomer : il dit si l'essai sait pincer.
        app.scrollViews["planche"].firstMatch.pinch(withScale: 2, velocity: 1)
        try constater("écarter deux doigts agrandit le Schéma") { self.echelle() != zoom }
        try toucher("Liste", exact: true)
        try toucher("Reconnaissance & alerte", pause: false)
        try constater("toucher un bloc en montre l'aperçu") { self.app.sheets.count > 0 || self.app.buttons.matching(self.contient("Revenir")).count > 1 }
        try toucher("Revenir au bloc 1")   // celui de l'aperçu : il ferme l'aperçu et « Tout voir » d'un seul toucher
        try constater("l'aperçu se ferme") { !self.present("Regarder ne coche rien") }
        try constater("on revient au bloc") { self.app.buttons.matching(self.contient("Horodater")).firstMatch.isHittable }
        try toucher("Plus", exact: true)
        // Trois « Vue d’ensemble » dans l'arbre : la touche du panneau, l'écran de l'aide derrière la session, et l'entrée du
        // menu, qu'on reconnaît à sa colonne : la même que « Bloquer les appuis ».
        let voisine = try entreeDeMenu("Bloquer les appuis", exact: true).frame
        guard let duMenu = app.buttons.matching(egal("Vue d’ensemble")).allElementsBoundByIndex.last(where: {
            abs($0.frame.minX - voisine.minX) < 3 && abs($0.frame.width - voisine.width) < 3
        }) else { throw echec("le menu n'a pas « Vue d’ensemble »") }
        duMenu.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        _ = try commande("Schéma", exact: true)
    }

    func testPincerOuvreToutVoir() throws {
        try demarrer(Aide.acr)
        // Sur une étape : à l'échelle de l'app, un des deux doigts partait du panneau du bas, qui n'a pas ce geste.
        try amener("Vérifier conscience").pinch(withScale: 0.4, velocity: -1)
        try constater("rapprocher deux doigts ouvre « Tout voir »") { self.present("Schéma") }
    }

    func testLeFilMontreLaSuite() throws {
        try demarrer(Aide.acr)
        if grandEcran {
            // Sans fil, le même aperçu s'ouvre depuis la colonne du parcours.
            let bloc = app.buttons.matching(contient("Analyse du rythme")).allElementsBoundByIndex.first { $0.isHittable && $0.frame.midX < Self.largeurParcours }
            guard let bloc else { throw echec("la colonne du parcours ne montre pas le bloc suivant") }
            bloc.tap()
        } else {
            try toucher("Suite : Bloc 2")
        }
        try constater("l'aperçu montre le bloc suivant") { self.present("Rythme choquable") }
        try toucher("Revenir au bloc 1")
        try constater("l'aperçu se ferme, rien n'a avancé") { self.present("Vérifier conscience") && !self.present("Regarder ne coche rien") }   // le schéma de la colonne cite aussi la question
    }

    func testToutVoirHorsSession() throws {
        try ouvrirHorsSession(Aide.ana)
        try toucher("Vue d’ensemble", exact: true, pause: false)
        try constater("l'aide entière s'affiche") { self.present("Schéma") }
        try toucher("Fermer", exact: true)
        _ = try commande("Démarrer", exact: true)
    }

    /// Le menu ⋯ d'avant la session : une aide quitte l'accès direct et y revient sans passer par la bibliothèque.
    func testMenuDeLAide() throws {
        try ouvrirHorsSession(Aide.ana)
        try toucher("Plus d’actions")
        try entree("Retirer de l’accès direct")
        try toucher("Plus d’actions", pause: false)
        try constater("l'aide n'est plus en accès direct") { self.present("Mettre en accès direct") }
        try entree("Mettre en accès direct")
        try toucher("Plus d’actions", pause: false)
        try constater("l'aide est de nouveau en accès direct") { self.present("Retirer de l’accès direct") }
        try constater("le menu porte « Supprimer… »") { self.present("Supprimer…") }
    }

    func testLeTableauNeCollePas() throws {
        try ouvrirHorsSession(Aide.ana)
        try toucher("Le tableau ne colle pas", pause: false)
        try constater("les diagnostics différentiels s'ouvrent") { self.visible("Malaise vagal") != nil }
    }

    // MARK: - Exercice

    func testExercice() throws {
        try demarrer(Aide.ana, par: "Exercice")
        try constater("la session se dit « exercice »") { self.present("Exercice, pas un vrai patient") }
    }

    func testExerciceGuide() throws {
        try demarrer(Aide.ana, par: "Exercice guidé")
        // La carte traverse les trois colonnes de l'iPad : son titre est à gauche, là où `present` ne regarde pas.
        let carte = app.descendants(matching: .any).matching(contient("Exercice guidé, ")).firstMatch
        try constater("la carte du guide s'affiche") { carte.exists }
        let avant = try commande("Exercice guidé, ").label
        if visible("Suivant", exact: true) != nil { try toucher("Suivant", exact: true) } else { try toucher("Passer", exact: true) }
        try constater("le guide avance") { self.app.staticTexts.matching(self.contient("Exercice guidé, ")).firstMatch.label != avant }
        try toucher("Quitter le guide")
        try constater("le guide se ferme, l'exercice continue") { !carte.exists && self.present("Exercice, pas un vrai patient") }
    }

    func testGarderLEcranAllume() throws {
        try demarrer(Aide.ana)
        let etat: () throws -> Bool = {
            try self.toucher("Plus", exact: true)
            let b = try self.entreeDeMenu("Garder l’écran allumé")
            defer { b.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap(); Thread.sleep(forTimeInterval: 1) }
            return b.isSelected || (b.value as? String) == "1"
        }
        let avant = try etat()
        if try etat() == avant { throw echec("« Garder l'écran allumé » ne change pas d'état") }
    }

    // MARK: - Rangement

    func testAccesDirect() throws {
        try lancer()
        try aller("Bibliothèque")
        try menu(Aide.ana, "Retirer de l’accès direct")
        try menu(Aide.ana, "Mettre en accès direct")
        try aller("Accueil")
        try constater("l'aide est en accès direct") { self.present(Aide.ana) }
    }

    func testCollections() throws {
        let nom = "Essai collection"
        // La session laissée par l'essai d'avant se termine d'abord : son bandeau d'alarme arrivait au milieu d'un
        // toucher, poussait la liste, et le toucher tombait à côté de la collection (28/12/2026).
        try ouvrirHorsSession(Aide.acr)
        // Relancée : l'onglet Accueil garderait la page de l'aide, et l'essai finit sur la liste de l'accueil.
        try lancer()
        try aller("Bibliothèque")
        try toucher("Plus", exact: true)
        try entree("Mes collections")
        try toucher("Nouvelle collection")
        try nommer(nom, puis: "Créer")
        try constater("la collection est créée") { self.present(nom) }
        try retour(a: "Bibliothèque")
        try menu(Aide.ana, "Collection", nom)
        try toucher("Plus", exact: true)
        try entree("Mes collections")
        try toucher(nom, pause: false)
        try constater("l'aide est dans la collection") { self.present(Aide.ana) }
        try toucher("Plus", exact: true)
        try entree("Garder en tête de l’accueil")
        try toucher("Plus", exact: true)
        try constater("le menu propose l'inverse") { self.present("Ne plus garder en tête de l’accueil") }
        try entree("Renommer la collection…")
        try nommer(nom + " 2", puis: "Renommer")
        try constater("la collection est renommée") { self.present(nom + " 2") }
        try aller("Accueil")
        try constater("elle est en tête de l'accueil") { self.present(nom + " 2") }
        try aller("Bibliothèque")
        try retour(a: "Collections")
        try balayer(nom + " 2", "Supprimer")
        try constater("la collection est supprimée") { !self.present(nom + " 2") }
    }

    func testCategories() throws {
        let nom = "Essai catégorie"
        try lancer()
        try aller("Bibliothèque")
        try toucher("Plus", exact: true)
        try entree("Gérer les catégories")
        let champ = app.textFields["Nouvelle catégorie"]
        guard champ.waitForExistence(timeout: 5) else { throw echec("le champ « Nouvelle catégorie » manque") }
        champ.tap()
        champ.typeText(nom)
        try toucher("Ajouter", exact: true, pause: false)
        try constater("la catégorie est créée") { self.app.textFields.matching(NSPredicate(format: "value == %@", nom)).firstMatch.exists }
        try toucher("Terminé", exact: true)
        try menu(Aide.ana, "Ranger dans", nom)
        try constater("l'aide est sous sa catégorie") { self.present(nom) }
        try menu(Aide.ana, "Ranger dans", "Sans catégorie")
        try toucher("Plus", exact: true)
        try entree("Gérer les catégories")
        let rangee = app.cells.containing(NSPredicate(format: "value == %@", nom)).firstMatch
        guard rangee.waitForExistence(timeout: 5) else { throw echec("la catégorie créée a disparu") }
        rangee.swipeLeft()
        try toucher("Supprimer", exact: true)
        try toucher("Supprimer la catégorie")
        try constater("la catégorie est supprimée") { !rangee.exists }
        try toucher("Terminé", exact: true)
        try constater("« Terminé » referme la fenêtre") { !champ.exists }
    }

    func testSelection() throws {
        try lancer()
        try aller("Bibliothèque")
        try toucher("Plus", exact: true)
        try entree("Choisir plusieurs éléments")
        try toucher("Tous", exact: true, pause: false)
        try constater("tout est choisi") { self.app.buttons["Aucun"].exists }
        try toucher("Aucun", exact: true)
        try toucher(Aide.ana, pause: false)
        try constater("la sélection se compte") { self.present("1 choisi") }
        // A599 : deux actes directs, le reste derrière « Autres actions ».
        for m in ["Collection", "Exporter"] { _ = try commande(m, exact: true) }
        try toucher("Autres actions", exact: true)
        for m in ["Ranger dans une catégorie", "Supprimer…"] { _ = try entreeDeMenu(m) }
        // Referme le menu sans toucher la liste (un toucher y choisirait une rangée) : au milieu de la barre, sur son titre.
        let barre = app.navigationBars.firstMatch
        (barre.exists ? barre.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
                      : app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.12))).tap()
        Thread.sleep(forTimeInterval: 0.6)
        try constater("le menu se referme, la sélection reste") { self.present("1 choisi") && self.visible("Ranger dans une catégorie") == nil }
        try toucher("Annuler", exact: true)
        try constater("la sélection se referme") { !self.present("1 choisi") }
    }

    /// L'accès direct d'un balayage : l'étoile ne se montre que sur ce qui y est.
    func testBalayerVersLAccesDirect() throws {
        try lancer()
        try aller("Bibliothèque")
        let etoiles = { self.app.images.matching(self.egal("En accès direct")).count + self.app.cells.matching(self.contient("En accès direct")).count }
        let avant = etoiles()
        try balayer(Aide.ana, "Retirer")
        try constater("l'étoile part") { etoiles() < avant }
        try balayer(Aide.ana, "Accès direct")
        try constater("l'étoile revient") { etoiles() == avant }
    }

    func testSupprimerPuisRestaurer() throws {
        try lancer()
        try aller("Bibliothèque")
        try menu(Aide.ana, "Supprimer…")
        try toucher("Supprimer", exact: true)
        try constater("l'aide quitte la bibliothèque") { !self.present(Aide.ana) }
        try aller("Moi")
        try toucher("Données")
        try toucher("Corbeille")
        _ = try commande(Aide.ana)
        _ = try commande("Vider", exact: true)
        // U34 : « Restaurer » est sur la rangée, un toucher suffit (avant : appui long, puis le menu).
        try toucher("Restaurer", exact: true)
        try constater("elle quitte la corbeille") { !self.present(Aide.ana) }
        try aller("Bibliothèque")
        try constater("elle est revenue") { self.present(Aide.ana) }
    }

    /// Les pages de Moi (A2048), sans compte : chacune s'ouvre, dit ce qu'elle règle, et revient.
    func testLesPagesDeMoi() throws {
        try lancer()
        try aller("Moi")
        try toucher("Affichage et alarmes")
        try constater("l'affichage, la session et les alarmes") { self.present("Taille du texte") && self.present("Une session s’ouvre sur") }
        try toucher("Tester l’alarme")
        try retourMoi()
        try toucher("Données")
        try constater("les données s'exportent, s'importent, se reprennent") {
            self.present("Exporter mes données") && self.present("Importer un fichier") && self.present("Corbeille")
        }
        try retourMoi()
        try toucher("Prendre en main")
        try toucher("S’exercer sur une aide")
        try constater("on choisit l'aide sur laquelle s'exercer") { self.present(Aide.acr) }
        try retour(a: "Prendre en main")
        try retourMoi()
        try constater("sans compte, ni bibliothèques ni administration") { !self.present("Administration") }
    }

    /// Ce qu'on montre et dans quel ordre : le segmenté, puis « Filtrer et trier » ; un filtre actif est dit en puce, et la
    /// puce le retire.
    func testFiltresEtTri() throws {
        // Une session laissée par un autre essai peut se dire au bandeau : il cite l'aide, la liste non.
        func acrListee() -> Bool {
            app.descendants(matching: .any).matching(NSCompoundPredicate(andPredicateWithSubpredicates: [contient(Aide.acr),
                NSPredicate(format: "elementType IN %@", [XCUIElement.ElementType.cell, .button].map(\.rawValue))]))
                .allElementsBoundByIndex.contains { $0.exists && $0.isHittable && !$0.label.contains("à la session") && !$0.label.contains("Reprendre") }
        }
        func filtrer(_ entree: String) throws {
            try toucher("Filtrer et trier", exact: true)
            try self.entree(entree)
        }
        try lancer()
        try aller("Bibliothèque")
        // Sur une app neuve, l'Anaphylaxie est rangée dans « Urgences » : le filtre du bas de l'essai la veut sans catégorie.
        try menu(Aide.ana, "Ranger dans", "Sans catégorie")
        try filtrer("À traiter")
        try constater("le filtre est dit") { self.present("Retirer le filtre « À traiter »") }
        try toucher("Retirer le filtre « À traiter »")
        try constater("la puce le retire") { !self.present("Retirer le filtre") && acrListee() }
        try filtrer("Avec des tâches")
        try constater("rien ne porte de tâche, l'écran le dit") { self.present("Rien ne correspond à ces filtres") }
        try toucher("Tout effacer")
        try constater("tout est revenu") { acrListee() }
        try filtrer("Récentes d’abord")
        try constater("une seule liste, sans catégories") { !self.app.buttons.matching(self.egal("Sans catégorie")).firstMatch.exists }
        try filtrer("Par catégorie")
        try constater("les catégories reviennent") { self.app.buttons.matching(self.egal("Sans catégorie")).firstMatch.exists }
        try toucher("Protocoles", exact: true)
        try constater("le type s'applique") { !acrListee() }
        try toucher("Tout", exact: true)
        try constater("tout est revenu") { acrListee() }
        try toucher("Filtrer et trier", exact: true)
        try entree("Catégorie")
        // Le sous-menu est là : avant lui, « Sans catégorie » désignait l'en-tête du groupe, dans la liste, et le repliait.
        // Et l'entrée se reconnaît à sa colonne : l'en-tête, derrière, porte le même nom, et son milieu tombait sur « SMUR ».
        let colonneDuMenu = try entreeDeMenu("Toutes les catégories", exact: true).frame
        let choix = app.descendants(matching: .any).matching(egal("Sans catégorie")).allElementsBoundByIndex
            .last { $0.exists && !$0.frame.isEmpty && $0.frame.minX >= colonneDuMenu.minX - 4 && $0.frame.maxX <= colonneDuMenu.maxX + 4 && $0.frame.minY > colonneDuMenu.minY }
        guard let choix else { throw echec("le menu ne propose pas « Sans catégorie »") }
        choix.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        Thread.sleep(forTimeInterval: 1)
        try constater("le choix est pris, sa puce le dit") { self.present("Retirer le filtre « Sans catégorie »") }
        try constater("la catégorie filtre") { !acrListee() && self.present(Aide.ana) }
        try toucher("Retirer le filtre")
        try constater("tout est revenu") { acrListee() }
        // Les catégories se replient, toutes ou une.
        try toucher("Plus", exact: true)
        try entree("Replier les catégories")
        try constater("repliées, il ne reste que leurs noms") { !acrListee() && self.present("Sans catégorie") }
        try toucher("Plus", exact: true)
        try entree("Déplier les catégories")
        try constater("dépliées") { acrListee() }
    }

    /// La recherche a sa page, le bouton rond à droite des onglets (A2040) ; les listes gardent leur champ.
    func testRecherche() throws {
        try lancer()
        try toucher("Recherche")   // le mot du système, « Recherche » ou « Rechercher »
        let champ = app.searchFields.firstMatch
        guard champ.waitForExistence(timeout: 5) else { throw echec("le champ de recherche manque") }
        champ.tap()
        champ.typeText("cardiaque")
        try constater("la recherche ne garde que l'aide voulue") { self.present("1 résultat") }
        try toucher(Aide.acr, pause: false)
        try constater("le résultat s'ouvre") { self.aideOuverte }
    }

    // MARK: - Import, export, lecture d'un protocole

    /// Le fichier de l'essai : une aide et un protocole illustré, au format de la PWA. Les identifiants changent à chaque
    /// passage (un fichier venu d'un autre espace en reçoit de neufs, J191) : rien ne se confond avec un passage précédent.
    private static func fichierEssai(aide: String, protocole: String) -> String {
        let png = "data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg=="
        let corps = "# Premier titre\n\nUn **texte** rédigé.\n\n## Deuxième titre\n\n- [ ] Vérifier la voie\n\n> [!alerte] Ne pas oublier\n\n![Schéma d’essai](img:im1)"
        let o: [String: Any] = [
            "version": 3,
            "categories": [["id": "essai", "name": "Essai", "color": "#888888"]],
            "fiches": [["id": "ea1", "title": aide, "category": "essai"]],
            "protocols": [["id": "ep1", "title": protocole, "category": "essai", "body": corps,
                           "images": [["id": "im1", "data": png, "w": 1, "h": 1]]]],
        ]
        return (try? JSONSerialization.data(withJSONObject: o))?.base64EncodedString() ?? ""
    }

    /// Importer un fichier (A2007) : l'atelier, ce qui entre, ses catégories, « Remplacer toute la bibliothèque » ; puis lire le
    /// protocole importé (A2009) — sommaire, case cochée sur l'appareil, encadré à son mot — et l'exporter « Sans les
    /// fichiers joints ». Le panneau de fichiers du système, hors de l'app, est remplacé par le fichier de l'essai.
    func testImporterPuisLireUnProtocole() throws {
        let n = Int(Date.now.timeIntervalSince1970) % 100_000
        let aide = "Aide importée \(n)", proto = "Protocole importé \(n)"
        app.launchEnvironment["AIDES_ESSAI_IMPORT"] = Self.fichierEssai(aide: aide, protocole: proto)
        try lancer()
        try creer("Importer un fichier…")
        try constater("l'atelier s'ouvre sur le fichier") { self.present("dans « essai.json »") }
        try toucher("Tout ignorer")
        try constater("plus rien n'entre") { self.present("Rien à importer") && self.present("Tout reprendre") }
        try toucher("Tout reprendre", pause: false)
        try constater("tout entre de nouveau") { self.present("Importer 2 éléments") }
        // La rangée entière ouvre son sort et sa catégorie.
        try toucher("Aide, \(aide)")
        try entree("Ignorer", exact: true)
        try constater("un seul élément entre") { self.present("Importer 1 élément") }
        try toucher("Aide, \(aide)")
        try entree("Ajouter", exact: true)
        try toucher("Aide, \(aide)")
        try entree("Catégorie", exact: true)
        try entree("Celle du fichier :")
        try constater("la rangée garde la catégorie du fichier") { self.app.buttons.matching(NSPredicate(format: "value CONTAINS %@", "Catégorie : Essai")).firstMatch.exists }

        // « Remplacer toute la bibliothèque » demande ; on n'y va pas (l'aide d'exemple irait à la corbeille).
        try toucher("Remplacer toute la bibliothèque…")
        try constater("la question dit la corbeille et porte « Tout remplacer »") {
            self.present("iront à la corbeille") && self.present("Tout remplacer")
        }
        try toucher("Annuler", exact: true)
        try toucher("Importer 2 éléments")
        try constater("l'import se termine") { self.present("Import terminé") }
        try toucher("OK", exact: true)

        // La lecture du protocole importé.
        try aller("Bibliothèque")
        try toucher(proto, pause: false)
        try constater("le protocole s'ouvre, son texte rendu") { self.present("Premier titre") && self.present("Alerte") }
        try toucher("Non cochée", pause: false)
        try constater("la case se coche") { self.present("Cochée") }
        // A2043 : les sections en puces sous le nom ; la page défilée, le titre de la barre ouvre le même sommaire.
        try toucher("Deuxième titre", exact: true)
        try constater("la puce mène au titre") { self.visible("Deuxième titre") != nil }
        try toucher("Plus", exact: true)
        try entree("Exporter…")
        try constater("l'export demande avec ou sans l'image") { self.present("Sans les fichiers joints") }
        try toucher("Sans les fichiers joints")
        // Le panneau d'enregistrement du système : refermé sans rien écrire.
        let annuler = app.buttons.matching(NSPredicate(format: "label IN %@", ["Annuler", "Cancel"])).firstMatch
        if annuler.waitForExistence(timeout: 6) { annuler.tap() }

        // L'aide et le protocole importés repartent (à la corbeille).
        try lancer(garde: true)   // relancée sur ce qui a été écrit : c'est le témoin
        try aller("Bibliothèque")
        try toucher(aide)
        try toucher("Plus d’actions")
        try entree("Supprimer…")
        try toucher("Supprimer", exact: true)
        try aller("Bibliothèque")
        try toucher(proto)
        try toucher("Plus", exact: true)
        try entree("Supprimer…")
        try toucher("Supprimer", exact: true)
        try constater("le protocole quitte la bibliothèque") { !self.present(proto) }
    }

    // MARK: - Éditeur de protocole

    /// Le texte du protocole ouvert dans l'éditeur, tel qu'il est écrit (témoin des essais, `-temoins`).
    private func texteDuProtocole() -> String {
        // Éditeur refermé, le témoin n'existe plus : lire sa valeur ferait échouer l'essai.
        let e = app.descendants(matching: .any)["temoinProtocole"].firstMatch
        return e.exists ? (e.value as? String ?? "") : ""
    }
    /// « ＋ Ajouter », puis un type de bloc de la feuille.
    private func ajouterBloc(_ quoi: String) throws {
        try toucher(visible("Ajouter dessous", exact: true) != nil ? "Ajouter dessous" : "Ajouter", exact: true)
        try constater("la feuille « Ajouter » s'ouvre") { self.present("Coller du Markdown") }
        try toucher(quoi, exact: true)
    }
    /// Un texte entier, d'un coup : « Ajouter », « Coller du Markdown ».
    private func collerMarkdown(_ texte: String) throws {
        try toucher(visible("Ajouter dessous", exact: true) != nil ? "Ajouter dessous" : "Ajouter", exact: true)
        try toucher("Coller du Markdown", pause: false)
        try ecrire("Texte du protocole, en Markdown", texte)
        try toucher("Utiliser", exact: true)
    }

    /// Créer un protocole par blocs (A2044) : le nom, un texte collé, un passage écrit sur place, chaque type de la barre,
    /// un tableau, un lien, un bloc déplacé, supprimé puis repris ; la relecture ; puis « Modifier » et la suppression.
    func testCreerUnProtocole() throws {
        let nom = "Essai protocole \(Int(Date.now.timeIntervalSince1970) % 100_000)"
        try lancer()
        try creer("Protocole")
        try ecrire("Nom du protocole", nom)
        try collerMarkdown("**Un**\n\n**Deux**\n\nAdré .5 mg puis 5,0 mg\n\nDernière")
        try constater("le texte est écrit") { self.texteDuProtocole().hasSuffix("Dernière") }

        // Toucher un passage l'ouvre sur place ; la barre dit ce qu'il est et le change.
        try toucher("Dernière")
        try constater("le bloc s'ouvre") { self.app.textViews["bloc-ouvert"].firstMatch.exists }
        try toucher("Mise en forme", exact: true)
        for (choix, attendu) in [("Grand titre", "\n# Dernière"), ("Titre", "\n## Dernière"), ("Sous-titre", "\n### Dernière"), ("Texte", "\nDernière"), ("Liste numérotée", "1. Dernière"), ("Liste à puces", "- Dernière"),
                                 // Un encadré garde la liste qu'il entoure (A726) ; ici, on part d'un paragraphe.
                                 ("Encadré Alerte", "> [!CAUTION]\n> - Dernière"), ("Encadré Alerte", "\n- Dernière"), ("Texte", "\nDernière"), ("Encadré Alerte", "> [!CAUTION]\n> Dernière")] {
            try toucher(choix, exact: true)
            try constater("« \(choix) » pose « \(attendu) »") { self.texteDuProtocole().hasSuffix(attendu) }
        }
        try toucher("Texte", exact: true)
        app.textViews["bloc-ouvert"].firstMatch.doubleTap()
        try toucher("Gras", exact: true)
        try constater("le mot est en gras") { self.texteDuProtocole().hasSuffix("**Dernière**") }
        try toucher("Italique", exact: true)
        try constater("et en italique") { self.texteDuProtocole().hasSuffix("***Dernière***") }
        try toucher("Italique", exact: true)
        try toucher("Gras", exact: true)
        try constater("les deux se retirent") { self.texteDuProtocole().hasSuffix("\nDernière") }
        try toucher("Terminé", exact: true)
        try constater("le bloc se referme") { !self.app.textViews["bloc-ouvert"].firstMatch.exists }

        // Un paragraphe neuf, écrit au clavier ; Entrée ouvre le suivant (A829).
        try ajouterBloc("Texte")
        try ecrire("Texte du bloc", "Suite")
        try constater("la frappe va dans le texte") { self.texteDuProtocole().hasSuffix("Suite") }
        app.textViews["bloc-ouvert"].firstMatch.typeText("\nFin")
        try constater("Entrée ouvre un autre paragraphe") { self.texteDuProtocole().hasSuffix("Suite\n\nFin") }
        // Supprimer se reprend.
        try toucher("Actions du bloc", exact: true)
        try entree("Supprimer", exact: true)
        try constater("le bloc part") { self.texteDuProtocole().hasSuffix("Suite") }
        try toucher("Annuler le dernier geste", exact: true)
        try constater("↶ le rend") { self.texteDuProtocole().hasSuffix("Fin") }
        if visible("Terminé", exact: true) != nil { try toucher("Terminé", exact: true) }

        try ajouterBloc("Séparateur")
        try constater("le filet est posé") { self.texteDuProtocole().contains("---") }
        if visible("Terminé", exact: true) != nil { try toucher("Terminé", exact: true) }
        try ajouterBloc("Tableau")
        try constater("la fenêtre du tableau s'ouvre") { self.present("Nouveau tableau") }
        // Un mot dans l'en-tête : décocher la ligne d'en-tête le garde, en première rangée ordinaire (`basculerTete`).
        // Avec un en-tête vide, l'essai ne prouvait rien.
        try ecrire("En-tête 1", "Sepsis")
        // Pas d'Entrée : une case est un champ à plusieurs lignes, Entrée y écrivait « Sepsis » suivi d'un saut (essai
        // iPhone). « ＋ Rangée » et « ＋ Colonne » retirent le focus de la case (`caseFocus = false`) : le clavier se ferme.
        try toucher("＋ Rangée")
        try toucher("＋ Colonne")
        try constater("le clavier se ferme") { !self.app.keyboards.firstMatch.exists || self.app.keyboards.firstMatch.frame.minY >= self.app.frame.maxY - 1 }
        // Audit P2-16 : au téléphone (et dans la feuille de l'iPad), les en-têtes et les retraits sont sous « ⋯ ».
        if app.switches["Ligne d’en-tête"].firstMatch.exists {
            try basculer("Ligne d’en-tête")
            try basculer("Colonne d’en-tête")
            try toucher("Retirer la dernière colonne")
        } else {
            for m in ["Ligne d’en-tête", "Colonne d’en-tête", "Retirer la dernière colonne"] {
                try toucher("Plus d’outils du tableau")
                try entree(m)
            }
        }
        try constater("le mot de l'en-tête reste, en première rangée") {
            self.app.descendants(matching: .any).matching(NSPredicate(format: "label == %@ AND value == %@", "Case 1, 1", "Sepsis")).firstMatch.exists
        }
        // Audit U10 : un tableau modifié ne se jette pas sans demander (`mdToolQuit`).
        try toucher("Annuler", exact: true, pause: false)
        try constater("« Annuler » demande avant d'abandonner") { self.present("Abandonner les modifications du tableau") }
        try toucher("Revenir au tableau")
        try toucher("Poser", exact: true, pause: false)
        try constater("le tableau est écrit") { self.texteDuProtocole().contains("| --") || self.texteDuProtocole().contains("|----") }

        // Déplacer sans glisser : le bloc choisi, « Déplacer… », puis le premier « Poser ici ».
        try toucher("Actions du bloc", exact: true)
        try entree("Déplacer…")
        try constater("les places s'offrent") { self.present("Poser ici") }
        for _ in 0..<4 { app.swipeDown() }
        try toucher("Poser ici")
        try constater("le tableau a changé de place") { !self.texteDuProtocole().hasSuffix("|") }
        if visible("Terminé", exact: true) != nil { try toucher("Terminé", exact: true) }

        // Un lien web dans un paragraphe neuf.
        try ajouterBloc("Texte")
        try toucher("Lier", exact: true)
        try entree("Lien web…")
        try ecrire("Adresse", "exemple.org")
        try toucher("Lier", exact: true, pause: false)
        try constater("le lien est écrit") { self.texteDuProtocole().contains("(https://exemple.org)") }
        try toucher("Terminé", exact: true)

        // Le plan : la même structure, d'un coup d'œil.
        if !grandEcran {
            try toucher("Plan", exact: true)
            try constater("le plan liste les blocs") { self.present("Suite") && self.present("Modifier en Markdown") }
            try toucher("Fermer", exact: true)
        }

        // La relecture : deux lignes en gras seules, deux écritures de dose.
        for _ in 0..<4 { app.swipeDown() }
        try toucher("remarques")
        try toucher("Tout convertir en titres (", pause: false)
        try constater("les lignes en gras deviennent des titres") { self.texteDuProtocole().contains("## Un") && self.texteDuProtocole().contains("## Deux") }
        try toucher("Tout corriger l’écriture des doses (", pause: false)
        try constater("les doses sont réécrites") { self.texteDuProtocole().contains("0,5 mg") && self.texteDuProtocole().contains("5 mg") }
        try toucher("Terminé", exact: true)
        try toucher("Enregistrer", exact: true)

        try aller("Bibliothèque")
        try toucher(nom, pause: false)
        try constater("le protocole s'ouvre, son texte rendu") { self.present("Suite") }
        try toucher("Modifier", exact: true)
        try constater("l'éditeur rouvre le protocole") { self.texteDuProtocole().contains("Suite") }
        // ✕ sans rien changer ne demande rien.
        try toucher("Fermer", exact: true)
        try constater("l'éditeur se referme") { self.texteDuProtocole().isEmpty }
        // ✕ après un changement demande, et peut rendre le protocole d'avant.
        try toucher("Modifier", exact: true)
        try collerMarkdown("À ne pas garder")
        try toucher("Réglages du protocole", exact: true)
        try toucher("Relire le texte", exact: true)
        try constater("les réglages mènent à la relecture") { !self.present("Documents joints") }
        try toucher("Terminé", exact: true)
        try toucher("Fermer", exact: true)
        try toucher("Ne pas garder les changements")
        try constater("le protocole est celui d'avant") { self.present("Suite") && !self.present("À ne pas garder") }
        try toucher("Plus", exact: true)
        try entree("Supprimer…")
        try toucher("Supprimer", exact: true)
        try constater("le protocole quitte la bibliothèque") { !self.present(nom) }
    }

    /// « Reprendre » (A1539-A1540) : deux protocoles lus jusqu'au milieu, la carte de l'accueil les dit ; elle ramène à
    /// la ligne lue (« Vous étiez ici »), « Revenir au début » retire la lecture ; la croix aussi.
    /// Lot 8 (A2013) : Moi › Compte sans serveur — le formulaire se tient, rien ne part tant qu'on ne demande pas de
    /// code (l'essai n'envoie aucun e-mail réel).
    func testCompteSeConnecterSansEnvoyer() throws {
        try lancer()
        try aller("Moi")
        try toucher("Se connecter ou créer un compte", pause: false)
        try constater("le formulaire dit l'absence de mot de passe") { self.present("Aucun mot de passe") }
        try constater("« Recevoir un code » attend une adresse") { !self.app.buttons["Recevoir un code"].isEnabled }
        try ecrire("Adresse e-mail", "essai@exemple.invalid")
        try constater("l'adresse saisie, la commande s'ouvre") { self.app.buttons["Recevoir un code"].isEnabled }
    }

    func testReprendreUneLecture() throws {
        rapide = true
        let n = Int(Date.now.timeIntervalSince1970) % 100_000
        let noms = ["Essai lecture A \(n)", "Essai lecture B \(n)"]
        // Court à taper (124 s pour deux textes longs, série du 30/12) ; 60 paragraphes font toujours plusieurs écrans.
        let texte = (1...60).map { ($0 == 20 ? "## Milieu\n\n" : $0 == 40 ? "## Suite\n\n" : "") + "Paragraphe \($0) du texte." }.joined(separator: "\n\n")
        try lancer()
        for nom in noms {
            try creer("Protocole")
            try ecrire("Nom du protocole", nom)
            try collerMarkdown(texte)
            try toucher("Enregistrer", exact: true)
        }
        for nom in noms {
            try aller("Bibliothèque")
            try toucher(nom)
            for _ in 0..<5 { app.swipeUp() }
            // L'onglet se rouvrirait sur ce protocole (sur iPad aussi, essai) : on revient à la liste, comme à la main.
            try retour(a: "Bibliothèque")
            try aller("Accueil")
        }
        try constater("la carte « Reprendre » dit la dernière lecture") { self.present("Reprendre") && self.present(noms[1]) }
        if !grandEcran {
            try toucher("1 autre", exact: true, pause: false)
            try constater("dépliée, elle dit les deux") { self.present(noms[0]) }
            try toucher("Replier", exact: true)
        }
        // La rangée de la carte, pas la tuile « Récents » qui porte le même nom (essai iPhone).
        let ligne = app.descendants(matching: .any).matching(NSCompoundPredicate(andPredicateWithSubpredicates: [NSPredicate(format: "identifier == 'repriseLigne'"), Self.labelContient(noms[1])])).firstMatch
        guard ligne.waitForExistence(timeout: 5) else { throw echec("la rangée « Reprendre » de « \(noms[1]) » manque") }
        ligne.tap()
        // À l'écran ou non, par le cadre : la page n'est pas paresseuse, le système voit le 1ᵉʳ paragraphe hors champ.
        func aLEcran(_ mot: String) -> Bool {
            app.staticTexts.matching(contient(mot)).allElementsBoundByIndex.contains { e in
                e.exists && !e.frame.isEmpty && app.frame.intersects(e.frame)
                    && e.frame.minY >= app.frame.minY && e.frame.maxY <= app.frame.maxY
            }
        }
        try constater("le protocole revient à la ligne lue") { self.present("Vous étiez ici") && !aLEcran("Paragraphe 1 du") }
        try constater("défilée, la barre ouvre le sommaire (A2043)") { self.app.buttons["Sommaire"].firstMatch.exists }
        try toucher("Revenir au début", pause: false)
        try constater("au début") { aLEcran("Paragraphe 1 du") }
        try aller("Accueil")
        // Par les rangées de la carte : les titres restent dans « Récents » (essai iPhone).
        func aReprendre(_ nom: String) -> Bool {
            app.descendants(matching: .any).matching(NSCompoundPredicate(andPredicateWithSubpredicates: [NSPredicate(format: "identifier == 'repriseLigne'"), Self.labelContient(nom)])).firstMatch.exists
        }
        try constater("la lecture est retirée") { !aReprendre(noms[1]) }
        try toucher("Retirer «\u{a0}\(noms[0])\u{a0}» de Reprendre")
        try constater("la croix retire la dernière") { !aReprendre(noms[0]) }
        for nom in noms {
            try aller("Bibliothèque")
            try toucher(nom)
            try toucher("Plus", exact: true)
            try entree("Supprimer…")
            try toucher("Supprimer", exact: true)
        }
    }

    /// Annoter un PDF (A2011) : le document d'essai joint au protocole (le panneau de fichiers du système, hors de l'app,
    /// est remplacé par lui), ouvert depuis son lien ; un trait, ↶ ↷, une forme, un texte, une note et sa réponse, un
    /// tampon, la gomme, la liste ; le texte sélectionné surligné, souligné, barré ; la copie avec et sans annotations.
    func testAnnoterUnPDF() throws {
        rapide = true
        let nom = "Essai annoter \(Int(Date.now.timeIntervalSince1970) % 100_000)"
        app.launchEnvironment["AIDES_ESSAI_PDF"] = "1"
        try lancer()
        try creer("Protocole")
        try ecrire("Nom du protocole", nom)
        try ajouterBloc("Texte")
        try ecrire("Texte du bloc", "Voir ")
        try constater("le texte est écrit") { self.texteDuProtocole().hasPrefix("Voir") }
        try toucher("Lier", exact: true)
        try entree("Joindre un PDF…")
        try constater("le document est joint et lié") { self.texteDuProtocole().contains("](att:") }
        try toucher("Terminé", exact: true)
        // Audit U24 : les documents joints se renomment et se retirent depuis l'éditeur.
        try toucher("Réglages du protocole", exact: true)
        try toucher("Documents joints")
        try constater("la fenêtre liste le document") { !self.champs("Nom du document").isEmpty }
        try toucher("Terminé", exact: true)
        try toucher("Terminé", exact: true)
        try toucher("Enregistrer", exact: true)
        try aller("Bibliothèque")
        try toucher(nom)
        try toucher("Document d’essai", pause: false)
        try constater("le document s'ouvre, « Annoter » proposé") { self.present("Annoter") }

        try toucher("Annoter", exact: true, pause: false)
        // Tout est visible d'emblée, sans rien faire glisser (essai iPhone : hors de l'écran, à droite).
        try constater("↶, ↷ et tous les outils sont à l'écran") {
            ["Annuler", "Rétablir", "Choisir", "Marquer le texte", "Dessiner", "Écrire", "Note", "Ajouter", "Gomme"].allSatisfy { m in
                let b = self.app.buttons[m].firstMatch
                return b.exists && self.app.frame.contains(CGPoint(x: b.frame.midX, y: b.frame.midY)) && b.frame.maxX <= self.app.frame.maxX
            }
        }
        try toucher("Dessiner", exact: true)
        try toucher("Stylo", exact: true)
        glisserSurLaPage(CGVector(dx: 0.3, dy: 0.55), CGVector(dx: 0.7, dy: 0.6))
        try listeDesAnnotations()
        try constater("la liste a le trait") { self.present("Pour vous seul, page 1") }
        // Le trait tiré sur 40 % de la largeur en fait au moins 30 % (essai iPhone : 30 points sur 160, la feuille
        // prenait le doigt).
        try constater("le trait a toute sa longueur") {
            let r = self.app.buttons.matching(self.contient("Pour vous seul, page 1")).firstMatch
            let v = (r.value as? String) ?? ""
            let pc = Int(v.filter(\.isNumber)) ?? 0
            return pc >= 30
        }
        try toucher("Fermer", exact: true)
        // L'histoire suit le document : fermé puis rouvert, le trait s'annule encore (V, 30/12).
        try toucher("Fermer", exact: true)
        try toucher("Document d’essai", pause: false)
        try toucher("Annoter", exact: true)
        // Des états qui durent, pas l'accusé de 3 s (essai iPad : « Rétabli : trait » passé avant d'être lu).
        let retablir = app.buttons["Rétablir"].firstMatch
        try toucher("Annuler", exact: true, pause: false)
        try constater("↶ retire le trait d'avant la fermeture : ↷ devient possible") { retablir.exists && retablir.isEnabled }
        try toucher("Terminé", exact: true)
        try constater("plus rien : la liste quitte le pied") { !self.app.buttons["Liste des annotations"].firstMatch.exists }
        try toucher("Annoter", exact: true)
        try toucher("Rétablir", exact: true)
        try constater("↷ le rend : plus rien à rétablir") { retablir.exists && !retablir.isEnabled }

        try toucher("Ajouter", exact: true)
        try entree("Rectangle")
        // Au-dessus de la palette, loin du trait de la gomme.
        glisserSurLaPage(CGVector(dx: 0.6, dy: 0.5), CGVector(dx: 0.85, dy: 0.57))
        try toucher("Écrire", exact: true)
        toucherLaPage(CGVector(dx: 0.3, dy: 0.45))
        try ecrire("Texte", "Vu ce jour")
        try toucher("Poser", exact: true)
        try toucher("Note", exact: true)
        toucherLaPage(CGVector(dx: 0.86, dy: 0.4))
        try ecrire("Écrire la note…", "À revoir")
        // Audit U11 : fermer une note commencée demande, au lieu de la perdre.
        try toucher("Fermer", exact: true, pause: false)
        try constater("la note commencée n'est pas jetée") { self.present("Poser cette note") }
        try toucher("Continuer d’écrire")
        try toucher("Poser la note")
        try toucher("Ajouter", exact: true)
        try entree("Validé le")
        try listeDesAnnotations()
        try constater("la liste a la forme, le texte, la note et le tampon") {
            self.present("Rectangle") && self.present("Vu ce jour") && self.present("À revoir") && self.present("Validé le")
        }
        try toucher("Fermer", exact: true)

        // La signature : tracée une fois, posée, gardée.
        try toucher("Annoter", exact: true)
        try toucher("Ajouter", exact: true)
        try entree("Signature…")
        let cadre = app.descendants(matching: .any)["Cadre de signature"].firstMatch
        try constater("le cadre de signature") { cadre.exists }
        cadre.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.6)).press(forDuration: 0.05, thenDragTo: cadre.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.4)))
        try toucher("Poser sur la page", exact: true)
        try toucher("Supprimer l’annotation", exact: true)

        // La note s'ouvre d'un toucher, et l'on se répond (A1509).
        try toucher("Choisir", exact: true)
        toucherLaPage(CGVector(dx: 0.86, dy: 0.4))
        if champs("Répondre…").isEmpty {   // une invite de champ, pas un libellé
            try toucher("Ouvrir la note")
        }
        try ecrire("Répondre…", "Fait")
        try toucher("Répondre", exact: true, pause: false)
        try constater("la réponse rejoint le fil") { self.present("Fait") }
        // Audit U11 : une réponse commencée reste pour ce fil quand la feuille se ferme.
        try ecrire("Répondre…", "Plus tard")
        try toucher("Fermer", exact: true)
        toucherLaPage(CGVector(dx: 0.86, dy: 0.4))
        // La feuille « Note » peut être restée ouverte : un champ rempli ne porte plus son invite, on le reconnaît à sa valeur.
        if champs("Répondre…").isEmpty && !champRempli("Plus tard") { try toucher("Ouvrir la note") }
        try constater("la réponse commencée est rendue") { self.champRempli("Plus tard") }
        try toucher("Fermer", exact: true)

        try toucher("Gomme", exact: true)
        glisserSurLaPage(CGVector(dx: 0.45, dy: 0.5), CGVector(dx: 0.55, dy: 0.65))
        try toucher("Terminé", exact: true)

        // Le texte du document se sélectionne (appui long), puis se marque.
        for geste in ["Surligner", "Souligner", "Barrer"] {
            app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.25)).press(forDuration: 1.2)
            try toucher(geste, exact: true)
        }
        try toucher("Liste des annotations", pause: false)
        try constater("le passage est surligné") { self.present("Surlignage") }
        try toucher("Fermer", exact: true)

        // Chercher : au pied, au-dessus du clavier, avec le compte.
        try toucher("Chercher", exact: true)
        try ecrire("Chercher dans le document", "mg")
        try constater("la recherche compte") { self.present("Occurrence 1 sur") }
        try toucher("Occurrence suivante", exact: true)
        try toucher("Fermer la recherche", exact: true)

        // Les pages : la seconde s'ouvre d'un toucher, le titre la dit.
        try toucher("Sommaire et pages", exact: true)
        try toucher("Page 2", exact: true)
        try constater("la page 2 est à l'écran") { self.present("Page 2 sur 2") }

        for copie in ["Avec les annotations", "Sans les annotations"] {
            try toucher("Partager une copie", exact: true)
            try entree(copie)
            try fermerLePartage()
        }
        try toucher("Fermer", exact: true)
        try toucher("Plus", exact: true)
        try entree("Supprimer…")
        try toucher("Supprimer", exact: true)
    }
    /// Annoter l'image d'un protocole (A2045), au repère de la PWA (A1563) : un trait, visible dans la page une fois l'image
    /// refermée, annulable après l'avoir rouverte ; la copie annotée se partage.
    func testAnnoterUneImage() throws {
        rapide = true
        let nom = "Essai image \(Int(Date.now.timeIntervalSince1970) % 100_000)"
        app.launchEnvironment["AIDES_ESSAI_IMAGE"] = "1"
        try lancer()
        try creer("Protocole")
        try ecrire("Nom du protocole", nom)
        try ajouterBloc("Photo")
        try constater("la photo est dans le texte") { self.texteDuProtocole().contains("](img:") }
        try toucher("Enregistrer", exact: true)
        try aller("Bibliothèque")
        try toucher(nom)
        let image = app.buttons["Image"].firstMatch
        try constater("l'image est dans le protocole") { image.exists }
        image.tap()
        try toucher("Annoter", exact: true)
        try constater("on dessine d'emblée, pas de marquage de texte") { self.app.buttons["Dessiner"].firstMatch.isSelected && !self.app.buttons["Marquer le texte"].exists }
        glisserSurLaPage(CGVector(dx: 0.3, dy: 0.45), CGVector(dx: 0.7, dy: 0.5))
        try listeDesAnnotations()
        try constater("la liste a le trait, sans numéro de page") { self.present("Pour vous seul") && !self.present("page 1") }
        try toucher("Fermer", exact: true)
        try toucher("Partager une copie", exact: true)
        try entree("Avec les annotations")
        try fermerLePartage()
        try toucher("Fermer", exact: true)

        try constater("le protocole est revenu") { image.exists }
        image.tap()
        try toucher("Annoter", exact: true)
        let annuler = app.buttons["Annuler"].firstMatch
        try constater("rouverte, l'image garde son histoire") { annuler.exists && annuler.isEnabled }
        try toucher("Annuler", exact: true)
        try toucher("Terminé", exact: true)
        try constater("le trait est retiré") { !self.app.buttons["Liste des annotations"].firstMatch.exists }
        try toucher("Fermer", exact: true)
        try toucher("Plus", exact: true)
        try entree("Supprimer…")
        try toucher("Supprimer", exact: true)
    }
    /// La liste se lit hors du mode « Annoter » : « Terminé », puis la bulle du pied.
    private func listeDesAnnotations() throws {
        try toucher("Terminé", exact: true)
        try toucher("Liste des annotations", pause: false)
    }
    /// La feuille de partage du système se ferme par sa croix, sinon d'un balayage.
    private func fermerLePartage() throws {
        let croix = app.buttons["header.closeButton"].firstMatch
        if croix.waitForExistence(timeout: 6), croix.isHittable { croix.tap() }
        else { app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.08)).tap() }
        try constater("le partage est refermé") { !croix.exists }
    }
    private func glisserSurLaPage(_ a: CGVector, _ b: CGVector) {
        let w = app.windows.firstMatch
        w.coordinate(withNormalizedOffset: a).press(forDuration: 0.1, thenDragTo: w.coordinate(withNormalizedOffset: b))
        Thread.sleep(forTimeInterval: 0.6)
    }
    private func toucherLaPage(_ a: CGVector) {
        app.windows.firstMatch.coordinate(withNormalizedOffset: a).tap()
        Thread.sleep(forTimeInterval: 0.8)
    }

    // MARK: - Éditeur d'aide

    /// Créer une aide, l'écrire, la retrouver, la supprimer : ce que l'éditeur dit enregistré l'est.
    func testCreerUneAide() throws {
        // Un nom par passage : une aide laissée par un essai interrompu ne se confond pas avec celle-ci.
        let nom = "Essai éditeur \(Int(Date.now.timeIntervalSince1970) % 100_000)"
        try lancer()
        try creer("Aide cognitive")
        try constater("l'éditeur s'ouvre et dit qu'il faut un titre") { self.present("donnez-lui un titre") }
        try ecrire("Nom de l’aide", nom)
        try constater("la frappe est enregistrée", delai: 10) { self.present("Enregistré sur cet appareil") }
        try fermerLeClavier()
        try toucher("Prise en charge")
        try ecrire("Étape", "Appeler le renfort\nPoser une voie")
        try constater("Entrée ouvre l'étape suivante") {
            // Un champ rempli ne porte plus son invite : on lit tous les champs, et une étape = un bouton de réglages.
            let lus = self.tousLesChamps()
            return self.app.buttons.matching(self.egal("Réglages de l’étape")).count == 2
                && lus.filter { $0 == "Appeler le renfort" }.count == 1 && lus.filter { $0 == "Poser une voie" }.count == 1
        }
        // Le curseur de l'étape neuve est en fin de ligne (essai iPhone : posé après la 1ʳᵉ lettre).
        app.typeText("x")
        try constater("la suite s'écrit en fin de ligne") { self.tousLesChamps().contains("Poser une voiex") }
        app.typeText(XCUIKeyboardKey.delete.rawValue)
        try constater("l'effacement rend « Poser une voie »") { self.tousLesChamps().contains("Poser une voie") }

        // Le registre et la feuille de l'étape.
        try toucher("Réglages de l’étape", exact: true)
        for registre in ["▲ critique", "△ une vigilance", "normale"] {
            try toucher("Cette étape est")
            try toucher(registre, pause: false)
            try constater("la phrase dit « \(registre) »") { self.present("Cette étape est " + registre) }
        }
        try toucher("On la propose")
        try toucher("un passage sur 2", pause: false)
        try constater("la phrase dit le rythme") { self.present("On la propose un passage sur 2") }
        try toucher("à chaque passage", pause: false)
        try constater("et revient") { self.present("On la propose à chaque passage") }
        try toucher("À vérifier à deux")
        try toucher("Terminé", exact: true, pause: false)
        try constater("la ligne dit « double contrôle »") { self.present("×2 double contrôle") }
        try retourSommaire()

        // Un second bloc devient le départ.
        try toucher("Ajouter un bloc")
        try entree("Bloc d’étapes", exact: true)
        try constater("le bloc neuf s'ouvre") { self.present("Titre du bloc") }
        try retourSommaire()
        let blocs = app.cells.containing(contient("Sans titre"))
        try constater("un bloc s'ajoute au parcours") { blocs.firstMatch.exists }
        blocs.firstMatch.press(forDuration: 1.2)
        try entree("Commencer ici")
        try constater("le départ change") { self.app.cells.containing(self.contient("Sans titre")).containing(self.contient("départ, ")).firstMatch.exists }

        try toucher("Enregistrer", exact: true)
        try aller("Bibliothèque")
        try constater("l'aide créée est dans la bibliothèque") { self.present(nom) }
        try toucher(nom, pause: false)
        try constater("elle porte ce qu'on a écrit") { self.present("Démarrer") }
        try toucher("Plus d’actions")
        try entree("Modifier")
        try toucher("Mettre à la corbeille…")
        try toucher("Supprimer", exact: true)
        try constater("l'éditeur se ferme") { !self.present("Versions précédentes…") }
        try lancer(garde: true)   // relancée sur ce qui a été écrit : c'est le témoin
        try aller("Bibliothèque")
        try constater("l'aide supprimée n'est plus là") { !self.present(nom) }
    }

    /// « ✕ » après un changement demande ; « Ne pas garder les changements » rend l'aide comme à l'ouverture (A2046).
    func testNePasGarderLesChangements() throws {
        try ouvrirHorsSession(Aide.ana)
        try toucher("Plus d’actions")
        try entree("Modifier")
        try constater("l'éditeur s'ouvre") { self.editeurOuvert }
        try toucher("Réordonner", exact: true)
        try toucher("Fini", exact: true)
        try toucher("Ajouter un bloc")
        try entree("Décision", exact: true)
        try constater("le bloc neuf s'ouvre") { self.present("Titre du bloc") }
        try ecrire("Ce qu’on décide ici", "Bloc à oublier")
        try fermerLeClavier()
        try toucher("Commencer l’aide par ce bloc")
        try retourSommaire()
        try toucher("Fermer", exact: true)
        try toucher("Continuer d’écrire")
        try constater("on reste dans l'éditeur, le bloc y est") { self.present("Bloc à oublier") }
        try toucher("Fermer", exact: true)
        try toucher("Ne pas garder les changements")
        try constater("l'aide revient") { self.aideOuverte }
        try toucher("Plus d’actions")
        try entree("Modifier")
        try constater("elle est comme avant") { self.editeurOuvert && !self.present("Bloc à oublier") }
        try toucher("Fermer", exact: true)
    }

    /// Fermer une aide neuve sans titre demande d'abord ; « Lui donner un titre » y ramène ; « Garder en brouillon » la
    /// met sur l'accueil, d'où elle se rouvre ; « Quitter sans la garder » l'efface.
    func testQuitterUneAideSansTitre() throws {
        try lancer()
        try creer("Aide cognitive")
        try constater("l'éditeur s'ouvre") { self.present("donnez-lui un titre") }
        try fermerLeClavier()
        try toucher("Prise en charge")
        try ecrire("Étape", "Sans nom")
        try retourSommaire()
        try toucher("Fermer", exact: true, pause: false)
        try constater("l'app prévient que rien n'est enregistré") { self.present("Cette aide n’a pas de titre") }
        // Sur iPad, la question est une bulle sans bouton d'annulation : toucher à côté la referme.
        if visible("Lui donner un titre") != nil { try toucher("Lui donner un titre") } else { fermerFeuille() }
        try constater("on reste dans l'éditeur") { self.editeurOuvert }
        // « Garder en brouillon » (A2020) : l'aide sans titre revient sur l'accueil, par ses premiers mots.
        try toucher("Fermer", exact: true)
        try toucher("Garder en brouillon")
        try constater("l'éditeur se ferme") { !self.editeurOuvert }
        let ligne = app.buttons.matching(identifier: "brouillonLigne").firstMatch
        try aller("Accueil")
        try constater("l'accueil montre le brouillon") { ligne.exists && ligne.label.contains("Sans nom") }
        ligne.tap()
        try constater("l'éditeur se rouvre sur ce qu'on avait écrit") { self.editeurOuvert }
        try toucher("Prise en charge", pause: false)
        try constater("l'étape est là") { self.tousLesChamps().contains("Sans nom") }
        try retourSommaire()
        try toucher("Enregistrer", exact: true)
        try toucher("Quitter sans la garder")
        try constater("l'éditeur se ferme") { !self.editeurOuvert }
        try constater("le brouillon n'est plus sur l'accueil") { !self.app.buttons.matching(identifier: "brouillonLigne").firstMatch.exists }
    }

    /// Une copie de l'anaphylaxie : critères en groupes, minuteur, annuler, versions. L'original n'est pas touché.
    /// « Essayer » depuis l'éditeur : une session d'essai entière (Conduite comprise) ne laisse rien — ni session, ni
    /// historique, ni métronome — et le brouillon n'a pas bougé.
    func testEssayerNeLaisseRien() throws {
        func temoin() -> String { (app.descendants(matching: .any)["temoinSession"].firstMatch.value as? String) ?? "" }
        try ouvrirHorsSession(Aide.acr)
        try toucher("Plus d’actions")
        try entree("Dupliquer")
        try constater("la copie s'ouvre dans l'éditeur") { self.editeurOuvert }
        let avant = tousLesChamps()
        try toucher("Essayer", exact: true, pause: false)
        try constater("l'essai s'ouvre") { self.present("Essai · rien n’est enregistré") }
        try toucher("Démarrer l’essai", exact: true)   // le mot de l'essai (AideView)
        autoriser(attente: 1)
        try cocherPremierBloc()
        try ouvrirConduite()
        try fermerConduite()
        try toucher("Plus", exact: true)
        try entree("Terminer la session")
        // En essai, pas de compte rendu : la fin ramène à l'entrée du brouillon, d'où l'on rejoue (SessionView `terminer`).
        try commande("maintenir 1,2 s").press(forDuration: 2)
        try constater("la fin ramène à l'entrée de l'essai") { self.present("Démarrer l’essai") && !self.present("Compte rendu") }
        try constater("l'entrée de l'essai ne montre aucune « Dernière session »") {
            // Sur l'écran de l'essai seulement : la fiche restée derrière l'éditeur n'est pas concernée.
            !self.app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Dernière session'")).allElementsBoundByIndex.contains(where: \.isHittable)
        }
        // Puis « Fermer » (celui de l'essai) jusqu'à l'éditeur. Sur l'iPad, l'éditeur reste dans l'arbre derrière
        // l'essai : on attend la disparition du bandeau, pas l'apparition de l'éditeur.
        for _ in 0..<3 where present("Essai · rien n’est enregistré") {
            if let f = app.buttons.matching(egal("Fermer")).allElementsBoundByIndex.last(where: \.isHittable) { f.tap() }
            Thread.sleep(forTimeInterval: 1)
        }
        try constater("retour à l'éditeur") { !self.present("Essai · rien n’est enregistré") && self.editeurOuvert }
        // L'éditeur est resté où on l'avait laissé, au pied du sommaire : remonter pour relire le nom, comme au départ.
        try commande("Identité")
        try constater("le brouillon est intact") { self.tousLesChamps() == avant }
        try toucher("Mettre à la corbeille…")
        try toucher("Supprimer", exact: true, pause: false)
        try constater("plus de session, métronome arrêté") { Self.normaliser(temoin()) == "métronome arrêté · sessions 0" }
        try constater("aucune session dans l'accueil") {
            !self.app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Session en cours, ' OR label BEGINSWITH 'Alarme — '")).firstMatch.exists
        }
        try aller("Accueil")
        if present("Sessions passées") {
            try toucher("Sessions passées")
            try constater("l'historique n'a pas l'essai") { !self.present("(copie)") }
        }
    }

    func testModifierUneCopie() throws {
        try ouvrirHorsSession(Aide.ana)
        try toucher("Plus d’actions")
        try entree("Dupliquer")
        try constater("la copie s'ouvre dans l'éditeur") { self.editeurOuvert }

        try toucher("Quand l’utiliser")
        try constater("les critères écrits sont là") { !self.valeurs("Critère").isEmpty || !self.app.cells.allElementsBoundByIndex.isEmpty }
        // L’anaphylaxie a déjà ses groupes : la commande dit alors « Ajouter un groupe « ou » ».
        try toucher("Ajouter un groupe")
        for regle in ["Un seul suffit", "Au moins … parmi les critères", "Selon la tranche", "Score", "Tous"] {
            let avant = regleDuGroupe()
            guard let r = avant else { throw echec("le groupe ne dit pas sa règle") }
            // Un autre groupe porte peut-être déjà cette règle (essai iPhone : son bouton était touché) : l'entrée du menu
            // a le nom exact de la règle et n'est le bouton d'aucun groupe (`regleGroupe`).
            r.tap()
            let fin = Date.now.addingTimeInterval(6)
            var choix: XCUIElement?
            repeat {
                Thread.sleep(forTimeInterval: 0.4)
                choix = self.app.buttons.matching(NSPredicate(format: "label == %@ AND identifier != 'regleGroupe'", regle))
                    .allElementsBoundByIndex.last { b in b.exists && !b.frame.isEmpty && b.isHittable }
            } while choix == nil && Date.now < fin
            guard let choix else { throw echec("la règle « \(regle) » n'est pas au menu") }
            choix.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
            Thread.sleep(forTimeInterval: 1)
            try constater("la règle « \(regle) » se lit") { self.regleDuGroupe()?.label.hasPrefix(String(regle.prefix(5))) ?? false }
        }
        // Un critère, pas le titre d'un groupe : seul le critère se déplace par ce menu.
        let critere = app.descendants(matching: .any).matching(NSPredicate(format: "elementType IN %@ AND value CONTAINS 'Hypotension'",
            [XCUIElement.ElementType.textField, .textView].map(\.rawValue))).firstMatch
        // Clavier refermé d'abord, puis dans les deux sens (essai iPhone : hors champ sous le clavier, on ne cherchait qu'en haut).
        // (essai iPhone : swipeDown ne referme pas le clavier, et un swipeUp saute un écran entier, donc le critère).
        let masquer = app.keyboards.buttons.matching(NSPredicate(format: "label IN %@",
            ["Masquer le clavier", "Hide keyboard", "Terminé", "OK", "Done"])).firstMatch
        if masquer.exists { masquer.tap(); Thread.sleep(forTimeInterval: 0.5) }
        func demiEcran(versLeHaut: Bool) {
            let w = app.windows.firstMatch
            let (a, b) = versLeHaut ? (0.35, 0.65) : (0.65, 0.35)
            w.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: a))
                .press(forDuration: 0.05, thenDragTo: w.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: b)))
            Thread.sleep(forTimeInterval: 0.4)
        }
        for i in 0..<20 where !critere.exists || !critere.isHittable { demiEcran(versLeHaut: i < 8) }
        guard critere.exists, critere.isHittable else { throw echec("critère introuvable : « Hypotension »") }
        critere.press(forDuration: 1.2)
        try entree("Déplacer vers")
        for m in ["Sans groupe", "Nouveau groupe"] { _ = try entreeDeMenu(m) }
        try entree("Nouveau groupe")
        try toucher("Dégrouper", exact: true)
        try retourSommaire()

        try toucher("Minuteurs et compteurs")
        try toucher("Ajouter un minuteur")
        try entree("Minuteur (compte à rebours)")
        try ecrire("Nom (« Cycle RCP »)", "Essai cycle")
        // Clavier ouvert, le premier toucher de « Durées courantes » le fermait sans ouvrir le menu (rouge intermittent).
        try fermerLeClavier()
        try basculer("Se relance à l’échéance (cycle)")
        // Audit U33 : des durées toutes faites, comme la PWA.
        try toucher("Durées courantes")
        try entree("15 min", exact: true)
        try constater("la durée choisie est écrite") { self.present("Durée : 15 min") }
        try toucher("Terminé", exact: true, pause: false)
        try constater("le minuteur dit ses réglages") { self.present("Essai cycle") && self.present("se relance") }
        try toucher("Ajouter un minuteur")
        try entree("Chronomètre")
        try toucher("Terminé", exact: true)
        try retourSommaire()

        try toucher("Annuler le dernier geste", exact: true, pause: false)
        try constater("↶ s'applique, ↷ devient possible") { self.app.buttons["Refaire"].firstMatch.isEnabled }
        try toucher("Refaire", exact: true)
        try toucher("Versions précédentes…")
        try constater("les versions s'ouvrent") { self.present("Une version est gardée avant chaque séance") }
        try toucher("Terminé", exact: true)
        try toucher("Mettre à la corbeille…")
        try toucher("Supprimer", exact: true)
        try lancer(garde: true)   // relancée sur ce qui a été écrit : c'est le témoin
        try aller("Bibliothèque")
        try constater("l'original est toujours là") { self.present(Aide.ana) }
    }

    /// A2027 : plusieurs bibliothèques, l'onglet les liste (« Vos bibliothèques ») ; une bibliothèque montre ses
    /// éléments sous leurs catégories, qui se replient (A2040). Bibliothèque partagée
    /// posée sans serveur (`-essaiPartagee`, simulateur seulement).
    func testLaBibliothequeParBibliotheque() throws {
        try lancer(enPlus: ["-essaiPartagee"])
        try aller("Bibliothèques")
        try constater("la page liste les bibliothèques") { self.present("Vos bibliothèques") && self.present("Perso") }
        try toucher("SMUR", exact: true, pause: false)   // la rangée de la bibliothèque, pas une aide qui la nomme (iPad)
        try constater("la bibliothèque montre ses éléments sous leur catégorie") { self.present("Voies aériennes") && self.present("Intubation difficile") }
        try constater("un élément de Perso n'y est pas") { !self.present(Aide.acr) }
        try toucher("Voies aériennes", exact: true, pause: false)
        try constater("la catégorie se replie") { !self.present("Intubation difficile") }
        try toucher("Voies aériennes", exact: true, pause: false)
        try constater("et se déplie") { self.present("Intubation difficile") }
        try retour(a: "Bibliothèques")
        try toucher("Tout", exact: true, pause: false)
        try constater("« Tout » réunit les bibliothèques") { self.present(Aide.acr) && self.present("Intubation difficile") }
    }

    /// A2028 : une bibliothèque partagée se gère sous ses catégories ; un éditeur y voit son nom (sans le changer) et
    /// « Quitter » — les membres ne sont listés qu'à un administrateur, par le serveur.
    func testGererLaBibliotheque() throws {
        try lancer(enPlus: ["-essaiPartagee"])
        try aller("Bibliothèques")
        try toucher("SMUR", exact: true, pause: false)
        try constater("la bibliothèque montre ses catégories") { self.present("Voies aériennes") }
        try toucher("Plus", exact: true)
        try entree("Voir les membres")
        try constater("la fenêtre dit qu'on peut la quitter") { self.present("Quitter cette bibliothèque") }
        try constater("un éditeur ne voit pas la zone sensible") { !self.present("Supprimer la bibliothèque") }
        try toucher("Terminé", exact: true)
    }

    /// A2003 : « Vital » se marque sur un compte à rebours (section « Sons ») ; iOS demande l'autorisation des alarmes, qui
    /// est acceptée ; le marquage reste après la fermeture de la feuille et une relance de l'app.
    func testMarquerUnMinuteurVital() throws {
        // L'autorisation à part (`-alarmesAcceptees`, simulateur seulement) : le simulateur ne montre pas la question
        // d'AlarmKit et refuse seul. Ici, seul compte que le marquage soit écrit et relu.
        try marquerVital(lancement: ["-alarmesAcceptees"])
        try toucher("Terminé", exact: true)
        try retourSommaire()
        try lancer(garde: true, enPlus: ["-alarmesAcceptees"])   // relancée sur ce qui a été écrit
        try aller("Bibliothèque")
        try toucher("algorithme (copie)")   // « Arrêt cardiaque (ACR) — algorithme (copie) »
        try toucher("Plus d’actions")
        try entree("Modifier")
        try toucher("Minuteurs et compteurs")
        try toucher("Essai vital")
        let v = try commande("Vital : sonne même en silencieux")
        try constater("le marquage est gardé") { (v.value as? String) == "1" }
    }

    /// L'autorisation acceptée (`-alarmesAcceptees`) : aucun avertissement sous l'interrupteur. L'acceptation réelle et la
    /// sonnerie en silencieux ne se prouvent que sur un vrai iPhone.
    func testVitalAlarmesAcceptees() throws {
        try marquerVital(lancement: ["-alarmesAcceptees"])
        try constater("acceptée, aucun avertissement") { !self.present("Alarmes refusées par iOS") }
        try toucher("Terminé", exact: true)
    }

    /// L'autorisation des alarmes refusée (`-alarmesRefusees`, simulateur seulement : la réponse d'iOS ne se rejoue pas) :
    /// l'interrupteur ne laisse pas croire que le minuteur sonnera en silencieux.
    func testVitalAlarmesRefusees() throws {
        try marquerVital(lancement: ["-alarmesRefusees"])
        // Visible sans défiler : né hors de l'écran, personne ne le lisait.
        try constater("le refus est dit sur l'interrupteur, à l'écran") { self.visible("Alarmes refusées par iOS") != nil }
        try toucher("Terminé", exact: true)
    }

    private func marquerVital(lancement: [String]) throws {
        try lancer(enPlus: lancement)
        try toucher(Aide.acr, pause: false)
        try constater("l'aide s'ouvre") { self.aideOuverte }
        try toucher("Plus d’actions")
        try entree("Dupliquer")
        try constater("la copie s'ouvre dans l'éditeur") { self.editeurOuvert }
        try toucher("Minuteurs et compteurs")
        try toucher("Ajouter un minuteur")
        try entree("Minuteur (compte à rebours)")
        // Une feuille de l'éditeur a toute sa largeur : sur iPad, la marge qui borne l'éditeur descendait dans la
        // feuille, et son formulaire tenait dans 18 pt (essai iPad, 193dbb7).
        if grandEcran {
            try constater("le champ du nom a sa largeur (au moins 300 pt)") {
                self.champs("Nom (« Cycle RCP »)").contains { $0.frame.width >= 300 }
            }
        }
        try ecrire("Nom (« Cycle RCP »)", "Essai vital")
        try fermerLeClavier()
        _ = try amener("Vital : sonne même en silencieux")
        try basculer("Vital : sonne même en silencieux")
    }

    /// Une copie de l'arrêt cardiaque : le jalon des chocs est là, son seuil se règle, un autre s'ajoute ; « Comparer »
    /// dit ce que restaurer changerait.
    func testJalonsEtComparerUneVersion() throws {
        try ouvrirHorsSession(Aide.acr)
        try toucher("Plus d’actions")
        try entree("Dupliquer")
        try constater("la copie s'ouvre dans l'éditeur") { self.editeurOuvert }
        // La rangée du parcours, pas « Mène à, Analyse du rythme » du bloc ouvert à côté (iPad).
        let rangee = app.cells.containing(contient("Analyse du rythme")).allElementsBoundByIndex.first {
            $0.exists && $0.isHittable && !$0.descendants(matching: .any).matching(self.contient("Mène à")).firstMatch.exists
        }
        guard let rangee else { throw echec("le parcours ne montre pas « Analyse du rythme »") }
        rangee.tap()
        _ = try commande("Jalons de boucle")
        let condition = NSPredicate(format: "label BEGINSWITH 'Si ' AND label CONTAINS '≥'")
        let avant = app.staticTexts.matching(condition).firstMatch
        for _ in 0..<4 where !avant.exists { app.swipeUp() }
        guard avant.exists else { throw echec("le jalon des chocs n'est pas dans le bloc") }
        let dit = avant.label
        let pas = app.steppers.firstMatch
        for _ in 0..<4 where !pas.isHittable { app.swipeUp() }
        guard pas.exists else { throw echec("le seuil du jalon n'a pas de réglage") }
        pas.buttons.element(boundBy: 1).tap()
        try constater("le seuil change, et la phrase le dit") { self.app.staticTexts.matching(condition).firstMatch.label != dit }

        try toucher("Ajouter un jalon")
        // Le champ VIDE, celui du jalon ajouté : le premier jalon porte le même nom de champ, et un essai qui
        // écrivait dedans réussissait sans rien prouver.
        let vides = app.descendants(matching: .any).matching(NSPredicate(
            format: "elementType IN %@ AND label == 'Texte du jalon' AND (value == nil OR value == '' OR value BEGINSWITH 'ex. ')",
            [XCUIElement.ElementType.textField.rawValue, XCUIElement.ElementType.textView.rawValue]))
        for _ in 0..<5 where !vides.allElementsBoundByIndex.contains(where: \.isHittable) { app.swipeUp() }
        guard let vide = vides.allElementsBoundByIndex.last(where: \.isHittable) else { throw echec("le jalon ajouté n'a pas de champ vide") }
        vide.tap()
        vide.typeText("Essai jalon")
        // Un jalon neuf compte les passages : « À partir du », jamais « Si ».
        let phrase = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'À partir du' AND label ENDSWITH 'Essai jalon'"))
        try constater("le jalon ajouté se lit en entier") { phrase.firstMatch.exists }
        let image = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        image.name = "editeur-jalons"; image.lifetime = .keepAlways
        add(image)
        try retourSommaire()

        try toucher("Versions précédentes…")
        try toucher("Comparer", exact: true, pause: false)
        try constater("la comparaison dit le jalon ajouté") { self.present("Restaurer supprimerait") && self.present("Essai jalon") }
        let image2 = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        image2.name = "editeur-comparer"; image2.lifetime = .keepAlways
        add(image2)
        try toucher("Masquer", exact: true)
        try constater("la comparaison se referme") { !self.present("Restaurer supprimerait") }
        try toucher("Terminé", exact: true)
        try toucher("Mettre à la corbeille…")
        try toucher("Supprimer", exact: true)
    }

    // MARK: - Suivi

    /// A1545 : une tâche commencée survit à l'app fermée ; rouverte, elle le dit ; « Repartir de zéro » la vide.
    func testUneTacheCommenceeEstGardee() throws {
        let texte = "Tâche gardée"
        try lancer()
        try toucher(Aide.ana, pause: false)
        try constater("l'aide s'ouvre") { self.aideOuverte }
        try toucher("Plus d’actions")
        try entree("Ajouter une tâche…")
        try ecrire("Ce qu’il faut faire", texte)
        try lancer(garde: true)   // l'app quittée en pleine frappe
        try toucher(Aide.ana, pause: false)
        try constater("l'aide s'ouvre") { self.aideOuverte }
        try toucher("Plus d’actions")
        try entree("Ajouter une tâche…")
        try constater("la tâche commencée revient et le dit") { self.present("Tâche commencée à") && self.tousLesChamps().contains(texte) }
        try toucher("Repartir de zéro")
        try constater("repartie de zéro") { !self.tousLesChamps().contains(texte) && !self.present("Tâche commencée à") }
        try toucher("Annuler", exact: true)
    }

    /// Une tâche naît d'une aide, se retrouve dans « Suivi », se modifie, se coche, se rouvre, se supprime.
    func testSuivi() throws {
        let texte = "Essai tâche \(Int(Date.now.timeIntervalSince1970) % 100_000)", suite = " relue"   // un nom par passage
        try ouvrirHorsSession(Aide.ana)
        try toucher("Plus d’actions")
        try entree("Ajouter une tâche…")
        let corps = app.descendants(matching: .any).matching(NSPredicate(
            format: "elementType IN %@ AND placeholderValue BEGINSWITH 'Ce qu'",
            [XCUIElement.ElementType.textField.rawValue, XCUIElement.ElementType.textView.rawValue])).firstMatch
        guard corps.waitForExistence(timeout: 5) else { throw echec("la feuille de la tâche ne s'ouvre pas") }
        corps.tap()
        corps.typeText(texte)
        let echeance = app.switches["Échéance"].firstMatch
        if !echeance.isHittable { app.swipeUp() }
        echeance.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap()
        try constater("l'échéance se choisit") { self.present("Avant le") }
        try toucher("Ajouter", exact: true)
        try aller("Suivi")
        try constater("la tâche est dans « Suivi », avec sa date") { self.present(texte) && self.present("avant le") }
        try toucherDansLaRangee("Modifier la tâche", de: texte)
        // Rempli, le champ ne dit plus son invite : on le retrouve à ce qu'il contient.
        let rempli = app.descendants(matching: .any).matching(NSPredicate(
            format: "elementType IN %@ AND value BEGINSWITH %@",
            [XCUIElement.ElementType.textField.rawValue, XCUIElement.ElementType.textView.rawValue], texte)).firstMatch
        guard rempli.waitForExistence(timeout: 5) else { throw echec("le crayon n'ouvre pas la tâche") }
        rempli.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5)).tap()
        rempli.typeText(suite)
        try toucher("Enregistrer", exact: true, pause: false)
        try constater("la tâche est modifiée") { self.present(texte + suite) }
        try toucherDansLaRangee("Marquer comme fait", de: texte)
        try constater("elle passe dans « Fait », replié") { !self.present(texte) && self.present("Afficher") }
        try toucher("Afficher")
        try toucherDansLaRangee("Rouvrir", de: texte)
        try constater("elle est de nouveau à faire") { self.app.buttons["Marquer comme fait"].exists }
        try toucher(texte, pause: false)
        try constater("son texte ouvre l'aide") { self.aideOuverte }
        try aller("Suivi")
        try constater("on revient à la liste") { self.present(texte) || self.aideOuverte }
        if !present(texte) { try retour(a: "Suivi") }
        try menu(texte, "Supprimer la tâche")
        guard app.alerts.buttons["Supprimer"].waitForExistence(timeout: 5) else { throw echec("supprimer une tâche ne pose pas la question") }
        app.alerts.buttons["Supprimer"].tap()
        try constater("la tâche est supprimée") { !self.present(texte) }
        // Depuis « Suivi » (A2047) : l'élément d'abord, puis la tâche.
        try toucher("Ajouter une tâche", exact: true)
        try toucher(Aide.ana)
        let neuf = app.descendants(matching: .any).matching(NSPredicate(
            format: "elementType IN %@ AND placeholderValue BEGINSWITH 'Ce qu'",
            [XCUIElement.ElementType.textField.rawValue, XCUIElement.ElementType.textView.rawValue])).firstMatch
        guard neuf.waitForExistence(timeout: 5) else { throw echec("la feuille de la tâche ne s'ouvre pas depuis Suivi") }
        neuf.tap(); neuf.typeText(texte)
        try toucher("Ajouter", exact: true, pause: false)
        try constater("la tâche ajoutée depuis Suivi y est") { self.present(texte) && self.app.buttons["Marquer comme fait"].exists }
        try menu(texte, "Supprimer la tâche")
        guard app.alerts.buttons["Supprimer"].waitForExistence(timeout: 5) else { throw echec("supprimer une tâche ne pose pas la question") }
        app.alerts.buttons["Supprimer"].tap()
        try constater("elle est supprimée aussi") { !self.present(texte) }
    }

    // MARK: - Outils

    /// Le bouton de CETTE rangée : une tâche laissée par un essai interrompu porte les mêmes boutons.
    private func toucherDansLaRangee(_ bouton: String, de texte: String) throws {
        let y = try commande(texte).frame.midY
        guard let b = app.buttons.matching(egal(bouton)).allElementsBoundByIndex.filter(\.isHittable)
            .min(by: { abs($0.frame.midY - y) < abs($1.frame.midY - y) }) else { throw echec("« \(bouton) » manque dans la rangée") }
        b.tap()
        Thread.sleep(forTimeInterval: 1)
    }

    private static let premierBloc = ["Vérifier conscience", "Alerter, appeler", "Relais du masseur", "RCP immédiate"]

    private struct Echec: Error, CustomStringConvertible { let description: String }

    private func echec(_ quoi: String) -> Echec {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = "echec-" + quoi
        a.lifetime = .keepAlways
        add(a)
        // L'écran en mots dans le journal : le bilan se lit sans ouvrir les images.
        let vus = app.descendants(matching: .any).matching(NSPredicate(format: "label != '' AND elementType IN %@", Self.natures.map(\.rawValue)))
            .allElementsBoundByIndex.prefix(60).filter { $0.exists && app.frame.intersects($0.frame) }.map { "« \($0.label.prefix(60)) »" }
        print("ESSAIS · à l'écran quand « \(quoi) » : \(vus.joined(separator: " "))")
        return Echec(description: quoi)
    }

    /// Un texte mis en capitales par le style peut se dire en capitales : les deux formes sont le même mot.
    private func contient(_ mot: String) -> NSPredicate {
        // Le nom d'une aide désigne l'original : une copie laissée par un essai interrompu porte le même, suivi de « (copie) ».
        if mot == Aide.ana || mot == Aide.acr { return NSPredicate(format: "label CONTAINS %@ AND NOT label CONTAINS '(copie)'", mot) }
        // A621 : l'app colle le « · » au morceau d'avant par une espace insécable ; l'essai l'écrit avec une espace simple.
        return NSPredicate(format: "label CONTAINS %@ OR label CONTAINS %@ OR label MATCHES %@ OR label MATCHES %@", mot, mot.uppercased(),
                           "(?s).*" + Self.motif(mot) + ".*", "(?s).*" + Self.motif(mot.uppercased()) + ".*")
    }
    /// L'app colle « · » par une insécable (A621), lie une valeur à son unité (`Markdown.insecable` : U+00A0, U+2060).
    /// Une seule règle, des DEUX côtés : le mot cherché est normalisé (toute insécable devient une espace, les liants
    /// partent), puis cherché par un motif où chaque espace vaut toute espace et où un liant peut s'intercaler partout.
    static func normaliser(_ s: String) -> String {
        s.replacingOccurrences(of: "\u{00A0}", with: " ").replacingOccurrences(of: "\u{202F}", with: " ")
            .replacingOccurrences(of: "\u{2060}", with: "")
    }
    /// Toujours ACCOMPAGNÉ de la comparaison littérale (CONTAINS, ==) : sous XCTest, MATCHES manquait « ＋ Rangée »
    /// (« ＋ » pleine chasse suivi d'un caractère, prouvé sur le Mac) — le littéral rattrape ce que le motif rate.
    static func motif(_ s: String) -> String {
        normaliser(s).map { c in c == " " ? "[ \\u00A0\\u202F]" : NSRegularExpression.escapedPattern(for: String(c)) }
            .joined(separator: "\\u2060?")
    }
    /// `label` contient `mot` (aux espaces et liants près).
    static func labelContient(_ mot: String) -> NSPredicate {
        NSPredicate(format: "label CONTAINS %@ OR label MATCHES %@", mot, "(?s).*" + motif(mot) + ".*")
    }
    /// Une touche faite d'une icône et d'un mot se dit parfois « icône, mot ».
    private func egal(_ mot: String) -> NSPredicate {
        let m = Self.motif(mot)
        return NSPredicate(format: "label == %@ OR label == %@ OR label ENDSWITH %@ OR label MATCHES %@ OR label MATCHES %@ OR label MATCHES %@",
                           mot, mot.uppercased(), ", " + mot, "(?s)" + m, "(?s)" + Self.motif(mot.uppercased()), "(?s).*, " + m)
    }

    /// Un iPad couché montre trois colonnes : le parcours, le bloc, la Conduite.
    private var grandEcran: Bool { UIDevice.current.userInterfaceIdiom == .pad }
    private static let largeurParcours: CGFloat = 290, largeurConduite: CGFloat = 350
    /// Les gestes suivants visent la colonne de la Conduite.
    private var colonne = false
    private var enSession: Bool { app.buttons.matching(contient("Horodater")).firstMatch.isHittable }

    /// Sur iPhone, la ligne du panneau ; en trois colonnes, la Conduite est déjà là.
    private func ouvrirConduite() throws {
        if grandEcran {
            guard present("Conduite") else { throw echec("la colonne « Conduite » manque") }
            colonne = true
        } else {
            try toucher("Ouvrir la Conduite")
        }
    }

    private func fermerConduite() throws {
        if colonne { colonne = false } else { try toucher("Replier la Conduite") }
    }

    /// La colonne du parcours cite tous les blocs : elle ne prouve pas que l'un d'eux est ouvert.
    private func present(_ mot: String) -> Bool {
        // Lecture rapide : une présence lue sur la photographie suffit ; une absence, la voie d'avant la confirme.
        if rapide, let vus = lecture() {
            let large = grandEcran && enSession
            if vus.contains(where: { Self.vuContient($0.label, mot) && (!large || $0.frame.midX > Self.largeurParcours) }) { return true }
        }
        let q = app.descendants(matching: .any).matching(contient(mot))
        guard grandEcran, enSession else { return q.firstMatch.exists }
        return q.allElementsBoundByIndex.contains { $0.exists && $0.frame.midX > Self.largeurParcours }
    }

    /// Ce qui reste de la page entre la tête de la session (jusqu'au fil) et ses touches : le système dit « touchable »
    /// ce qui est caché dessous.
    private func cadreDeLaPage() -> CGRect {
        let touches = app.buttons.matching(contient("Horodater")).firstMatch
        // Le compte des étapes ferme le fil ; en trois colonnes, il est en tête du parcours.
        let fil = app.staticTexts.matching(NSPredicate(format: "label MATCHES %@", "[0-9]+ étapes faites sur [0-9]+")).firstMatch
        let haut = fil.exists && !fil.frame.isEmpty ? fil.frame.maxY : 0
        let bas = touches.exists && !touches.frame.isEmpty ? touches.frame.minY - 12 : 10_000
        guard grandEcran, touches.isHittable, app.frame.width >= 1000 else { return CGRect(x: 0, y: haut, width: 10_000, height: bas - haut) }
        let droite = app.frame.width - Self.largeurConduite
        return colonne ? CGRect(x: droite, y: haut, width: Self.largeurConduite, height: bas - haut)
                       : CGRect(x: Self.largeurParcours, y: haut, width: droite - Self.largeurParcours, height: bas - haut)
    }

    /// Le quai : la bande de « Horodater ». Le parcours, à gauche, cite les mêmes complications.
    private func cadreDuQuai() -> CGRect {
        let touches = app.buttons.matching(contient("Horodater")).firstMatch
        guard touches.exists, !touches.frame.isEmpty else { return .infinite }
        // En trois colonnes, la fin du parcours descend à la hauteur du quai : sa rangée était touchée à la place.
        let gauche = grandEcran && app.frame.width >= 1000 ? Self.largeurParcours : 0
        return CGRect(x: gauche, y: touches.frame.minY - 20, width: 10_000, height: touches.frame.height + 40)
    }

    // MARK: Lecture rapide (essais plus rapides, 30/12 : 63 % du temps iPad passait à chercher les éléments)
    //
    // Chaque requête XCTest relit tout l'arbre, et chaque propriété d'un élément lié (`exists`, `frame`, `isHittable`) la
    // relit encore : `visible` en faisait des dizaines par appel. La lecture rapide prend UNE photographie de l'arbre
    // (`snapshot()`), compare les libellés en Swift (mêmes règles que `contient` et `egal` : insécables et liants
    // normalisés, capitales), et ne relit l'arbre que pour l'élément retenu, par son libellé LITTÉRAL (aucun MATCHES).
    // Aucun contrôle ne s'en trouve affaibli : une absence lue sur la photographie n'est jamais crue seule — la voie
    // d'avant tranche avant tout échec, et `present` la consulte avant de répondre « absent ».
    // Activée essai par essai (`rapide`), pour mesurer avant de généraliser.
    private var rapide = false
    /// `-essaiMinuteursCourts` à chaque lancement de l'essai : les minuteurs de l'ACR d'exemple durent 20 s au plus.
    private var minuteursCourts = false

    private struct Vu {
        let type: XCUIElement.ElementType, label: String, frame: CGRect, enabled: Bool
        /// Ce que ses défileurs laissent voir (l'intersection de leurs cadres) ; infini hors de tout défileur.
        let clip: CGRect
        /// Le milieu est-il dans ce que ses défileurs montrent ? Sur iPad, une rangée qui dépasse à peine du bas d'une
        /// feuille est « touchable » pour XCTest, mais son milieu tombe sous la feuille, qui se ferme (essai iPad, rangée
        /// « Vital »). Il faut alors faire défiler d'abord.
        var montre: Bool {
            guard !clip.isInfinite else { return true }
            let c = CGPoint(x: frame.midX, y: frame.midY)
            return !clip.isNull && clip.insetBy(dx: 0, dy: 4).contains(c)
        }
    }
    private static let defileurs: Set<XCUIElement.ElementType> = [.scrollView, .table, .collectionView]

    /// L'arbre entier en une lecture, à plat, dans l'ordre du parcours. `nil` si la photographie échoue.
    private func lecture() -> [Vu]? {
        guard let racine = try? app.snapshot() else { return nil }
        var vus: [Vu] = []
        vus.reserveCapacity(1_000)
        func parcourir(_ n: XCUIElementSnapshot, _ clip: CGRect) {
            vus.append(Vu(type: n.elementType, label: n.label, frame: n.frame, enabled: n.isEnabled, clip: clip))
            let sous = Self.defileurs.contains(n.elementType) && !n.frame.isEmpty ? clip.intersection(n.frame) : clip
            for c in n.children { parcourir(c, sous) }
        }
        parcourir(racine, .infinite)
        return vus
    }

    /// `contient`, en Swift.
    private static func vuContient(_ label: String, _ mot: String) -> Bool {
        guard !label.isEmpty else { return false }
        let l = normaliser(label), m = normaliser(mot)
        guard l.contains(m) || l.contains(m.uppercased()) else { return false }
        return !(mot == Aide.ana || mot == Aide.acr) || !label.contains("(copie)")
    }

    /// `egal`, en Swift.
    private static func vuEgal(_ label: String, _ mot: String) -> Bool {
        guard !label.isEmpty else { return false }
        let l = normaliser(label), m = normaliser(mot)
        return l == m || l == m.uppercased() || l.hasSuffix(", " + m) || l.hasSuffix(", " + m.uppercased())
    }

    /// L'élément vivant d'une entrée de la photographie : même nature, même libellé littéral, même cadre.
    private func element(_ v: Vu) -> XCUIElement? {
        let q = app.descendants(matching: v.type).matching(NSPredicate(format: "label == %@", v.label))
        let n = q.count
        if n == 1 { return q.element(boundBy: 0) }
        for i in 0..<n {
            let e = q.element(boundBy: i)
            if e.frame == v.frame { return e }
        }
        return nil
    }

    /// `visible` sur la photographie. `nil` : rien de touchable trouvé (ou photographie impossible).
    private func visibleRapide(_ mot: String, exact: Bool, page: CGRect) -> XCUIElement? {
        guard let vus = lecture() else { return nil }
        let ecran = app.frame
        let trouves = vus.enumerated().compactMap { (i, v) -> (Int, Int, Vu)? in
            guard let rang = Self.natures.firstIndex(of: v.type), exact ? Self.vuEgal(v.label, mot) : Self.vuContient(v.label, mot)
            else { return nil }
            return (rang, i, v)
        }
        guard !trouves.isEmpty else { return nil }
        // Même préférence que `visible` : par nature, puis le dernier posé d'abord.
        let ordre = trouves.sorted { $0.0 != $1.0 ? $0.0 < $1.0 : $0.1 > $1.1 }
        for (_, _, v) in ordre {
            let c = CGPoint(x: v.frame.midX, y: v.frame.midY)
            guard !v.frame.isEmpty, v.montre, page.contains(c), ecran.contains(c), let e = element(v), e.isHittable else { continue }
            return e
        }
        // Clavier ouvert : la règle de `visible` (un bouton actif au-dessus du clavier est accepté).
        if let clavier = vus.first(where: { $0.type == .keyboard && !$0.frame.isEmpty }) {
            for (rang, _, v) in ordre where rang == 0 && v.enabled && v.montre {
                let c = CGPoint(x: v.frame.midX, y: v.frame.midY)
                if page.contains(c) && ecran.contains(c) && c.y < clavier.frame.minY, let e = element(v) { return e }
            }
        }
        return nil
    }

    /// `Vu.montre` pour un élément trouvé par la voie d'avant : sur iPad seulement (les feuilles n'y couvrent pas l'écran),
    /// une photographie par élément retenu. Introuvable sur la photographie : accepté, comme avant.
    private func montre(_ e: XCUIElement) -> Bool {
        guard grandEcran, let vus = lecture() else { return true }
        let f = e.frame, t = e.elementType, l = e.label
        return vus.first { $0.type == t && $0.label == l && $0.frame == f }?.montre ?? true
    }

    private func visible(_ mot: String, exact: Bool = false, quai: Bool = false, dansLaPage: Bool = false, voieLente: Bool = false) -> XCUIElement? {
        let page = quai ? cadreDuQuai() : (dansLaPage ? cadreDeLaPage() : .infinite)
        if rapide && !voieLente { return visibleRapide(mot, exact: exact, page: page) }
        // Une seule lecture de l'écran, puis l'ordre de préférence : lire chaque nature à part prenait des minutes.
        let trouves = app.descendants(matching: .any)
            .matching(NSCompoundPredicate(andPredicateWithSubpredicates: [
                exact ? egal(mot) : contient(mot), NSPredicate(format: "elementType IN %@", Self.natures.map(\.rawValue))]))
            .allElementsBoundByIndex
        guard !trouves.isEmpty else { return nil }
        let rangs = trouves.map { e in Self.natures.firstIndex(of: e.elementType) ?? Self.natures.count }
        for rang in Self.natures.indices {
            // Hors de la fenêtre (une barre qui défile à l'horizontale), XCTest échoue à juger « touchable » : on n'y demande pas.
            for (e, r) in zip(trouves, rangs).reversed() where r == rang && e.exists && page.contains(CGPoint(x: e.frame.midX, y: e.frame.midY))
                && app.frame.contains(CGPoint(x: e.frame.midX, y: e.frame.midY)) && e.isHittable && montre(e) { return e }
        }
        // CLAVIER OUVERT, la fenêtre du clavier trompe `isHittable` (« Insérer », « Aperçu » de l'éditeur de protocole :
        // touchés au centre, ils répondent — vérifié sur le Mac). Un bouton actif dont le centre est à l'écran ET au-dessus
        // du clavier est donc accepté ; `presser` le touche par coordonnées, et le constat de l'effet qui suit tranche.
        let clavier = app.keyboards.firstMatch
        if clavier.exists, !clavier.frame.isEmpty {
            for (e, r) in zip(trouves, rangs).reversed() where r == 0 && e.exists && e.isEnabled {
                let c = CGPoint(x: e.frame.midX, y: e.frame.midY)
                if page.contains(c) && app.frame.contains(c) && c.y < clavier.frame.minY && montre(e) { return e }
            }
        }
        return nil
    }

    /// Toucher un élément trouvé par `visible` : directement s'il est touchable, sinon par son milieu (clavier ouvert).
    private func presser(_ e: XCUIElement) {
        if e.isHittable { e.tap() } else { e.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap() }
    }

    /// Les rangées du sommaire de l'éditeur d'aide (`ZoneEditeur`, puis ses commandes).
    private static let duSommaire = ["Identité", "Quand l’utiliser", "À ne pas oublier", "À tout moment", "Minuteurs et compteurs", "Repères", "Images et références",
                                     "Prise en charge", "Ajouter un bloc", "Essayer", "Relecture", "Versions précédentes", "Dupliquer", "Mettre à la corbeille"]
    private static let natures: [XCUIElement.ElementType] = [.button, .switch, .menuItem, .cell, .staticText, .other]

    /// La commande, visible et touchable ; on fait défiler la page pour l'atteindre, dans les deux sens. Sinon : échec.
    @discardableResult
    private func commande(_ mot: String, exact: Bool = false, quai: Bool = false, dansLaPage: Bool = false) throws -> XCUIElement {
        let debut = Date.now, fin = debut.addingTimeInterval(5)
        // Déjà dans l'arbre mais hors de vue (plus bas dans la page) : attendre 5 s n'y change rien, on fait défiler après
        // 1 s (le temps d'une animation d'entrée). Absent de l'arbre, il peut encore apparaître : les 5 s restent.
        // Seulement s'il est HORS de la fenêtre (ou sous le clavier) : à l'écran mais pas encore touchable (une feuille qui
        // monte, un voile), il garde ses 5 s comme avant.
        let dansLArbre = app.descendants(matching: .any).matching(exact ? egal(mot) : contient(mot)).firstMatch
        var horsDeVue: CGRect? = nil
        func horsFenetre(_ f: CGRect) -> Bool {
            let c = CGPoint(x: f.midX, y: f.midY), k = app.keyboards.firstMatch
            return !app.frame.contains(c) || (k.exists && !k.frame.isEmpty && c.y > k.frame.minY)
        }
        repeat {
            if let e = visible(mot, exact: exact, quai: quai, dansLaPage: dansLaPage) { return e }
            if !quai, Date.now.timeIntervalSince(debut) >= 1, dansLArbre.exists, case let f = dansLArbre.frame, !f.isEmpty, horsFenetre(f) {
                horsDeVue = f; break
            }
            Thread.sleep(forTimeInterval: 0.3)
        } while Date.now < fin
        // Conduite ouverte : l'outil dit « intouchables » des boutons du bas qui répondent au doigt. Un bouton actif, à l'écran et
        // dans ce que son défileur montre est accepté ; `presser` vise son milieu, et l'effet constaté ensuite tranche.
        if !quai, colonne || app.buttons["Replier la Conduite"].firstMatch.exists, let vus = lecture() {
            let page = cadreDeLaPage()
            for v in vus.reversed() where v.type == .button && v.enabled && !v.frame.isEmpty && v.montre
                && (exact ? Self.vuEgal(v.label, mot) : Self.vuContient(v.label, mot)) {
                let c = CGPoint(x: v.frame.midX, y: v.frame.midY)
                if page.contains(c), app.frame.contains(c), let e = element(v) { return e }
            }
        }
        // Lecture rapide : avant de faire défiler, la voie d'avant tranche (une absence sur la photographie n'est pas crue seule).
        if rapide, let e = visible(mot, exact: exact, quai: quai, dansLaPage: dansLaPage, voieLente: true) { return e }
        var x = colonne ? 0.9 : 0.6
        // iPad, éditeur d'aide : le sommaire est la colonne de gauche. Glisser à droite ne l'aurait jamais fait défiler.
        if grandEcran, app.frame.width >= 980, editeurOuvert, Self.duSommaire.contains(where: { mot.hasPrefix($0) }) { x = 200 / app.frame.width }
        // iPad : une feuille (« Terminé » dans sa barre) n'occupe que le milieu de la fenêtre ; glisser hors d'elle la
        // fermait (testMarquerUnMinuteurVital). On glisse au milieu de sa barre, sous elle.
        var dansFeuille: (haut: Double, bas: Double)? = nil
        if grandEcran, app.frame.height > 0,
           let t = app.buttons.matching(egal("Terminé")).allElementsBoundByIndex.last(where: { $0.exists && $0.isHittable }),
           let barre = app.navigationBars.allElementsBoundByIndex.last(where: { $0.exists && $0.frame.contains(CGPoint(x: t.frame.midX, y: t.frame.midY)) }),
           barre.frame.width < app.frame.width * 0.9 {
            x = barre.frame.midX / app.frame.width
            let h = (barre.frame.maxY + 60) / app.frame.height
            dansFeuille = (h, h + 0.3)
        }
        if !quai {
            // Sous la tête de la session (la capsule et le fil descendent au quart de l'écran), sinon la page ne défile pas.
            // Au-dessus du clavier s'il est ouvert : parti de 0,72, le glisser tombait sur ses touches et écrivait « îîîî ».
            let clavier = app.keyboards.firstMatch
            // La barre de suggestions, au-dessus des touches, n'est pas toujours dans le cadre lu du clavier : parti à 4 %
            // au-dessus, le glisser tombait dessus et la page ne bougeait pas (« Vital », vu sur le Mac). Marge de 10 %.
            let haut = clavier.exists && clavier.frame.height > 0 && app.frame.height > 0 ? clavier.frame.minY / app.frame.height - 0.10 : 0.76
            // En session, au-dessus du panneau : un glisser parti de lui l'ouvrirait au lieu de faire défiler le bloc.
            var bas = max(0.2, min(!grandEcran && enSession ? 0.6 : 0.72, haut)), sommet = max(0.12, bas - 0.38)
            // Conduite dépliée : glisser dans ses gestes seulement. Parti de sa tête, un glisser vers le bas la replie (c'est
            // voulu à la main) et « Minuteur » disparaissait (testMinuteurEtCompteurDeSession).
            let replier = app.buttons["Replier la Conduite"].firstMatch, touches = app.buttons.matching(contient("Horodater")).firstMatch
            if !grandEcran, replier.exists, touches.exists, app.frame.height > 0 {
                bas = (touches.frame.minY - 24) / app.frame.height; sommet = bas - 0.2
            }
            if let f = dansFeuille { sommet = f.haut; bas = max(sommet + 0.1, min(bas, f.bas)) }
            // Au-dessus de la page (on avait défilé plus bas) : remonter d'abord, au lieu de huit glissers dans le mauvais sens.
            let auDessus = horsDeVue.map { app.frame.height > 0 && $0.maxY < app.frame.height * sommet } ?? false
            let passes = auDessus ? Array(repeating: (sommet, bas), count: 10) + Array(repeating: (bas, sommet), count: 8)
                                  : Array(repeating: (bas, sommet), count: 8) + Array(repeating: (sommet, bas), count: 10)
            for (de, a) in passes {
                app.coordinate(withNormalizedOffset: CGVector(dx: x, dy: de))
                    .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: x, dy: a)))
                Thread.sleep(forTimeInterval: 0.6)
                if let e = visible(mot, exact: exact, dansLaPage: dansLaPage) { return e }
            }
        }
        if rapide, let e = visible(mot, exact: exact, quai: quai, dansLaPage: dansLaPage, voieLente: true) { return e }
        // Ce qui a été trouvé mais jugé caché, dit dans l'échec : cadre, touchable, clavier (« ＋ Rangée » vue à l'écran
        // et jugée cachée, cause non établie).
        let vus = app.descendants(matching: .any).matching(exact ? egal(mot) : contient(mot)).allElementsBoundByIndex.prefix(4)
            .map { "\($0.elementType.rawValue) \(Int($0.frame.minX)),\(Int($0.frame.minY)) \(Int($0.frame.width))×\(Int($0.frame.height))\($0.isHittable ? " touchable" : "")\($0.isEnabled ? "" : " inactif")" }
        let clavier = app.keyboards.firstMatch
        let k = clavier.exists ? "clavier y=\(Int(clavier.frame.minY)) h=\(Int(clavier.frame.height))" : "sans clavier"
        throw echec("commande introuvable ou cachée : « \(mot) »" + (vus.isEmpty ? "" : " — vus : " + vus.joined(separator: " ; ") + " ; " + k))
    }

    /// `pause: false` quand l'appelant constate aussitôt l'effet du toucher (`constater` attend lui-même, jusqu'à 6 s) :
    /// les 0,6 s n'y ajoutaient rien. Gardée là où aucun effet n'est vérifié ensuite.
    private func toucher(_ mot: String, exact: Bool = false, quai: Bool = false, pause: Bool = true) throws {
        // Dans une session, ce qui n'est pas au quai se touche dans la page, au-dessus de lui.
        let page = enSession && !quai && Self.estDansLaPage(mot)
        presser(try commande(mot, exact: exact, quai: quai, dansLaPage: page))
        if pause { Thread.sleep(forTimeInterval: 0.6) }
    }

    /// Les commandes de la tête, de la capsule et des feuilles ne sont pas « dans la page ».
    /// « Plein écran » (iPad) est au pied de la colonne de la Conduite, à la hauteur du quai.
    private static func estDansLaPage(_ mot: String) -> Bool {
        !["Accueil", "Ranger", "Aide", "Ouvrir la Conduite", "Plein écran", "Replier", "Fermer", "Suite", "Tout voir", "Exercice guidé", "Suivant", "Passer", "Quitter", "Vu", "Terminer", "Poursuivre", "Remettre", "Retirer", "Plus", "Garder"].contains { mot.hasPrefix($0) }
    }

    /// Une entrée du menu ouvert. Dans une session, le système la dit « non touchable » bien qu'elle soit devant : on
    /// vise son milieu, et c'est l'effet, constaté ensuite, qui prouve qu'elle répond.
    /// `exact` : un bouton de ce nom exact (la tuile « Récents » d'un protocole dit aussi « Protocole, … », essai iPad).
    private func entreeDeMenu(_ mot: String, exact: Bool = false) throws -> XCUIElement {
        let fin = Date.now.addingTimeInterval(6)
        repeat {
            if rapide, let vus = lecture(),
               let v = vus.last(where: { (exact ? $0.type == .button && Self.normaliser($0.label) == Self.normaliser(mot) : Self.vuContient($0.label, mot))
                   && !$0.frame.isEmpty && $0.frame.height < 120 }),
               let e = element(v) { return e }
            let e = app.descendants(matching: .any).matching(exact ? NSPredicate(format: "(label == %@ OR label MATCHES %@) AND elementType == %d", mot, "(?s)" + Self.motif(mot), XCUIElement.ElementType.button.rawValue) : contient(mot)).allElementsBoundByIndex.last { $0.exists && !$0.frame.isEmpty && $0.frame.height < 120 }
            if let e { return e }
            Thread.sleep(forTimeInterval: 0.3)
        } while Date.now < fin
        throw echec("entrée de menu introuvable : « \(mot) »")
    }

    private func entree(_ mot: String, exact: Bool = false) throws {
        try entreeDeMenu(mot, exact: exact).coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        Thread.sleep(forTimeInterval: 1)
    }

    /// L'échelle du Schéma, « 43 % ».
    /// L'échelle de la Page ou du Schéma : la valeur du bouton qui ajuste à la largeur.
    private func echelle() -> String { app.buttons["Largeur"].firstMatch.exists ? (app.buttons["Largeur"].firstMatch.value as? String ?? "") : "" }

    @discardableResult
    private func amener(_ mot: String, exact: Bool = false) throws -> XCUIElement { try commande(mot, exact: exact, dansLaPage: true) }

    private func constater(_ quoi: String, delai: TimeInterval = 6, _ condition: () -> Bool) throws {
        let fin = Date.now.addingTimeInterval(delai)
        repeat {
            if condition() { return }
            Thread.sleep(forTimeInterval: 0.3)
        } while Date.now < fin
        throw echec("sans effet : \(quoi)")
    }

    /// Le haut de l'écran d'une aide : « Tout voir », plus bas, n'existe pas tant qu'on n'a pas défilé.
    /// L'éditeur d'aide, à son sommaire. Par sa barre : « Minuteurs et compteurs », plus bas dans la liste, n'est dans l'arbre
    /// qu'une fois défilé jusqu'à lui.
    private var editeurOuvert: Bool { app.buttons.matching(egal("Enregistrer")).firstMatch.exists }
    private var aideOuverte: Bool { present("Quand l’utiliser") }

    private func coche(_ mot: String) -> Bool {
        app.buttons.matching(NSCompoundPredicate(andPredicateWithSubpredicates: [contient(mot), NSPredicate(format: "selected == true")])).firstMatch.exists
    }

    /// Le grand temps de la Conduite : le texte « mm:ss » le plus haut.
    private func temps() -> String { grandTemps()?.label ?? "" }
    private func grandTemps() -> XCUIElement? {
        app.staticTexts.matching(NSPredicate(format: "label MATCHES %@", "[0-9]+:[0-9]{2}")).allElementsBoundByIndex
            .max { $0.frame.height < $1.frame.height }
    }

    /// `garde` : une relance sur les données déjà écrites par l'essai (`-essaiGarde`) ; sinon un appareil neuf.
    private func lancer(garde: Bool = false, enPlus: [String] = []) throws {
        XCUIDevice.shared.orientation = UIDevice.current.userInterfaceIdiom == .pad ? .landscapeLeft : .portrait
        // Un appareil neuf à chaque essai (`-essaiNeuf`) : rien n'hérite des essais d'avant.
        app.launchArguments = ["-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR", "-temoins", garde ? "-essaiGarde" : "-essaiNeuf"] + enPlus
            + (minuteursCourts ? ["-essaiMinuteursCourts"] : [])
        if surveillance == nil { surveillance = surveillerLaDemande() }
        app.launch()
        autoriser(attente: Self.dejaLancee ? 0 : 5)
        Self.dejaLancee = true
        // Chaque essai part sans les sessions laissées par les autres : leur bande (et leur alarme) prenait la hauteur de
        // la page et la faisait descendre sous le doigt (vidéos iPad et iPhone). Les essais de la bande lancent la leur.
        try terminerLesSessionsHorsEcran()
    }

    /// La demande d'autoriser les notifications vient du système, au premier lancement ; dans la langue du simulateur.
    /// Sur une machine lente, elle paraît plus d'une minute après le lancement, et avalait le toucher en cours : elle est
    /// alors acceptée au passage (`surveillerLaDemande`), et l'essai de l'alarme l'attend.
    private static var dejaLancee = false
    private static var autorisee = false
    private var surveillance: NSObjectProtocol?
    private func surveillerLaDemande() -> NSObjectProtocol {
        addUIInterruptionMonitor(withDescription: "autoriser les notifications") { alerte in
            let b = alerte.buttons.matching(NSPredicate(format: "label IN %@", ["Autoriser", "Allow"])).firstMatch
            guard b.exists else { return false }
            b.tap(); Self.autorisee = true
            return true
        }
    }
    private func autoriser(attente: TimeInterval) {
        let b = accueilSysteme.buttons.matching(NSPredicate(format: "label IN %@", ["Autoriser", "Allow"])).firstMatch
        if b.exists || (attente > 0 && b.waitForExistence(timeout: attente)) { b.tap(); Self.autorisee = true }
    }

    private func aller(_ lieu: String) throws {
        // Sur iPhone, une aide ou un protocole prend la place des onglets : on en sort d'abord, comme à la main.
        for _ in 0..<3 where !grandEcran && visible(lieu, exact: true) == nil { try retour(a: "Accueil") }
        try toucher(lieu, exact: true)
    }

    /// « Créer » vit dans la bibliothèque, où ce qu'on crée se range (A2040).
    private func creer(_ quoi: String) throws {
        try aller("Bibliothèque")
        try toucher("Créer", exact: true)
        try entree(quoi, exact: true)
    }

    /// Par l'accueil, où l'app s'ouvre ; l'ouverture depuis la bibliothèque a son propre essai.
    private func ouvrir(_ aide: String) throws {
        try lancer()
        try toucher(aide, pause: false)
        try constater("toucher « \(aide) » sur l'accueil ouvre l'aide") { self.aideOuverte }
    }

    /// L'aide ouverte, sans session en cours : celle qui serait restée d'un autre essai est d'abord terminée.
    private func ouvrirHorsSession(_ aide: String) throws {
        try ouvrir(aide)
        if visible("Reprendre la session") != nil || visible("Reprendre l’exercice") != nil {
            try toucher("Reprendre l")
            try toucher("Plus", exact: true)
            try entree("Terminer l")
            try terminerSiDemande()
            try toucher("Fermer", exact: true)
        }
    }

    /// Une session neuve sur cette aide.
    private func demarrer(_ aide: String, par porte: String = "Démarrer") throws {
        try ouvrirHorsSession(aide)
        if porte == "Démarrer" {
            try toucher("Démarrer", exact: true)
        } else {
            try toucher("S’exercer", exact: true)
            try entree(porte, exact: true)
        }
        autoriser(attente: 2)
        guard app.buttons.matching(contient("Horodater")).firstMatch.waitForExistence(timeout: 8) else {
            throw echec("« \(porte) » n'ouvre pas la session")
        }
    }

    /// « Terminer » se maintient 1,2 s, comme dans la PWA.
    /// Termine, par la bande en tête de l'écran, chaque session laissée en cours par un autre essai.
    private func terminerLesSessionsHorsEcran() throws {
        let bande = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Alarme — ' OR label BEGINSWITH 'Session en cours, '"))
        for k in 0..<4 {
            let l = bande.firstMatch
            guard l.waitForExistence(timeout: k == 0 ? 1.5 : 0.5), l.isHittable else { return }
            Thread.sleep(forTimeInterval: 0.7)   // horloge : la ligne n'agit qu'après 600 ms de présence
            l.tap()
            try constater("la bande rouvre la session") { self.enSession }
            try toucher("Plus", exact: true)
            try entree("Terminer l")
            try terminerSiDemande()
            try toucher("Fermer", exact: true)
            try aller("Accueil")
        }
    }

    private func terminerSiDemande() throws {
        let t = try commande("maintenir 1,2 s")
        t.press(forDuration: 2)
        try constater("la session se termine") { self.present("Compte rendu") }
    }

    private func cocherPremierBloc() throws {
        for e in Self.premierBloc where !coche(e) { try toucher(e) }
    }

    private func lancerLeCycle() throws {
        try demarrer(Aide.acr)
        try ouvrirConduite()
        try toucher("Démarrer", exact: true, pause: false)
        try constater("le cycle tourne") { self.app.buttons["Pause"].exists }
        try fermerConduite()
    }

    private func menu(_ rangee: String, _ entrees: String...) throws {
        try commande(rangee).press(forDuration: 1.2)
        for e in entrees { try toucher(e) }
    }

    private func balayer(_ rangee: String, _ action: String) throws {
        try commande(rangee).swipeLeft()
        Thread.sleep(forTimeInterval: 1)
        let alerte = app.alerts.firstMatch
        if !alerte.exists && present(rangee) { try toucher(action, exact: true) }   // un balayage long a déjà fait l'action
        // Une suppression se confirme maintenant (« Supprimer la collection « … » ? ») : toucher le bouton de l'alerte.
        if alerte.waitForExistence(timeout: 2) {
            let b = alerte.buttons.matching(NSPredicate(format: "label == %@ OR label MATCHES %@", action, "(?s)" + Self.motif(action))).firstMatch
            guard b.exists else { throw echec("l'alerte « \(alerte.label) » n'a pas de bouton « \(action) »") }
            b.tap()
        }
    }

    private func nommer(_ nom: String, puis bouton: String) throws {
        let champ = app.alerts.textFields.firstMatch
        guard champ.waitForExistence(timeout: 5) else { throw echec("la fenêtre du nom ne s'ouvre pas") }
        champ.tap()
        if let v = champ.value as? String, v != "Nom" { champ.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: v.count)) }
        champ.typeText(nom)
        app.alerts.buttons[bouton].tap()
    }

    /// Les champs de saisie d'une sorte, par leur texte d'attente ; un champ sur plusieurs lignes est un `textView`.
    private func champs(_ attente: String) -> [XCUIElement] {
        let m = "(?s)" + Self.motif(attente)
        return app.descendants(matching: .any).matching(NSPredicate(format: "elementType IN %@ AND (placeholderValue == %@ OR label == %@ OR value == %@ OR label BEGINSWITH %@ OR placeholderValue MATCHES %@ OR label MATCHES %@ OR value MATCHES %@ OR label MATCHES %@)",
            [XCUIElement.ElementType.textField, .textView].map(\.rawValue), attente, attente, attente, attente + " ", m, m, m, m + "[ \\u00A0\\u202F].*")).allElementsBoundByIndex.filter(\.exists)
    }
    /// Un champ (texte ou zone) dont la valeur contient `texte`, quel que soit son libellé ou son invite.
    private func champRempli(_ texte: String) -> Bool {
        app.descendants(matching: .any).matching(NSPredicate(format: "elementType IN %@ AND (value CONTAINS %@ OR value MATCHES %@)",
            [XCUIElement.ElementType.textField, .textView].map(\.rawValue), texte, "(?s).*" + Self.motif(texte) + ".*")).firstMatch.exists
    }
    private func valeurs(_ attente: String) -> [String] { champs(attente).compactMap { $0.value as? String }.filter { $0 != attente } }

    private func tousLesChamps() -> [String] {
        app.descendants(matching: .any).matching(NSPredicate(format: "elementType IN %@", [XCUIElement.ElementType.textField, .textView].map(\.rawValue)))
            .allElementsBoundByIndex.filter(\.exists).compactMap { $0.value as? String }
    }

    private func ecrire(_ attente: String, _ texte: String) throws {
        let fin = Date.now.addingTimeInterval(6)
        // Touchable, pas seulement dans l'arbre : la page peut encore glisser en place.
        while !champs(attente).contains(where: \.isHittable), Date.now < fin { Thread.sleep(forTimeInterval: 0.3) }
        guard let c = champs(attente).last(where: \.isHittable) else { throw echec("champ introuvable : « \(attente) »") }
        c.tap()
        c.typeText(texte)
        Thread.sleep(forTimeInterval: 0.6)
    }

    /// Valider le champ (Entrée) ferme le clavier ; on attend qu'il soit parti, sinon le glisser qui suit tombe sur ses touches.
    private func fermerLeClavier() throws {
        let clavier = app.keyboards.firstMatch
        guard clavier.exists else { return }
        app.typeText("\n")
        try constater("le clavier se ferme") { !clavier.exists || clavier.frame.isEmpty || clavier.frame.minY >= self.app.frame.maxY - 1 }
    }

    /// L'interrupteur, à droite de sa rangée : toucher le mot ne le change pas.
    private func basculer(_ mot: String) throws {
        let i = try commande(mot)
        i.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap()
        Thread.sleep(forTimeInterval: 0.6)
    }

    /// La règle d'un groupe de critères, dite par sa puce.
    private func regleDuGroupe() -> XCUIElement? {
        // Le groupe qu'on vient d'ajouter : le dernier de la section.
        app.buttons.matching(identifier: "regleGroupe").allElementsBoundByIndex.last { $0.exists && $0.isHittable }
    }

    /// Le bouton de retour : par son nom, sinon « Précédent » (iPad), sinon le premier de la barre.
    private func retour(a page: String) throws {
        let nomme = app.navigationBars.buttons[page].firstMatch
        let b = nomme.waitForExistence(timeout: 3) ? nomme
            : app.navigationBars.buttons.matching(NSPredicate(format: "identifier == 'BackButton' OR label IN {'Précédent', 'Retour'}")).allElementsBoundByIndex.last { $0.isHittable }
            ?? app.navigationBars.buttons.firstMatch
        guard b.exists else { throw echec("aucun bouton de retour") }
        b.tap()
        Thread.sleep(forTimeInterval: 1)
    }

    /// D'une page de Moi à sa liste. Sur une grande fenêtre elle est toujours là, à gauche.
    private func retourMoi() throws {
        if visible("Rejoindre une session") == nil { try retour(a: "Moi") }
    }

    /// Du bloc ou de la section d'un éditeur d'aide à son sommaire. Sur une grande fenêtre il est toujours là, à gauche :
    /// « Enregistrer » n'est que dans sa barre.
    private func retourSommaire() throws {
        if visible("Enregistrer", exact: true) != nil { return }
        let b = app.navigationBars.buttons.matching(NSPredicate(format: "identifier == 'BackButton' OR label IN {'Précédent', 'Retour'}"))
            .allElementsBoundByIndex.last { $0.isHittable } ?? app.navigationBars.buttons.firstMatch
        guard b.exists else { throw echec("aucun bouton de retour") }
        b.tap()
        try constater("le sommaire revient") { self.visible("Enregistrer", exact: true) != nil }
    }

    private func fermerFeuille() {
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.04)).tap()
        Thread.sleep(forTimeInterval: 1)
    }
}
