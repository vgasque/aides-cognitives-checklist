import XCTest

/// Une session : cocher, continuer, compliquer, terminer, reprendre.
@MainActor
final class EssaisSession: EssaisCommuns {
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

    /// A2099 : un doigt pressé touche deux fois. Ce qui prend la place du premier bouton ne reçoit pas le second appui.
    /// Il tient la règle, il ne la prouve pas : `doubleTap` part avant que l'écran ait changé, et passait déjà avant A2099.
    func testUnDoubleAppuiNeCompteQuUneFois() throws {
        try demarrer(Aide.acr)
        let etape = Self.premierBloc[0]
        try commande("FV réfractaire", quai: true).doubleTap()
        try constater("la complication s'ouvre et reste ouverte") { self.present("Changer la position des pads") }
        try toucher("Reprendre")
        try commande(etape, dansLaPage: true).doubleTap()
        try constater("l'étape touchée deux fois est cochée") { self.coche(etape) }
        try cocherPremierBloc()
        try commande("Continuer : ", dansLaPage: true).doubleTap()
        try constater("la décision s'affiche, et attend") { self.present("Oui — choquable") }
        try commande("Oui — choquable", dansLaPage: true).doubleTap()
        try constater("le choc s'affiche") { self.present("Choc immédiat") }
        if coche("Choc immédiat") { throw echec("un double appui sur la réponse a coché la première étape du bloc suivant") }
    }

    /// Le dernier bloc a une issue écrite dans la page, pas seulement le menu ⋯.
    func testLeDernierBlocATerminer() throws {
        try demarrer(Aide.acr)
        try cocherPremierBloc()
        montrer("Continuer")
        try toucher("Continuer : ")
        try toucher("RACS — pouls repris")
        for e in ["Confirmer le pouls", "Ventilation", "Pression artérielle", "ECG 12"] { try toucher(e) }
        try commande("Terminer l", dansLaPage: true).tap()
        try constater("l'algorithme est dit terminé, la session continue") {
            self.present("Algorithme terminé") && self.present("Horodater")
        }
        montrer("Algorithme terminé")
        // A2129 : à la place de « Continuer », à la hauteur du haut-parleur, et sans rien à toucher.
        let etat = app.descendants(matching: .any).matching(contient("Algorithme terminé")).firstMatch.frame
        let son = app.buttons["Relire à voix haute"].firstMatch.frame
        // En très grand texte le pied se met en colonne, comme pour « Continuer » : l'état vient dessous, à sa pleine largeur.
        let dessous = etat.height > 90 && etat.minY >= son.maxY
        if !dessous && (abs(etat.midY - son.midY) > 12 || etat.minX < son.maxX) { throw echec("« Algorithme terminé » n'est pas à côté du haut-parleur : \(etat) et \(son)") }
    }

    /// A2128 : avant son moment, une étape demande d'être confirmée ; annuler ne la coche pas, cocher puis décocher ne la dit pas faite.
    func testUneEtapeEnAttenteDemande() throws {
        let amio = "Amiodarone, 300 mg"   // l'aide en a deux
        try demarrer(Aide.acr)
        try cocherPremierBloc()
        try toucher("Continuer : ")
        try toucher("Oui — choquable")
        try toucher(amio, pause: false)
        // La dernière étape du bloc, juste au-dessus du panneau : ses boutons naissaient dessous (A2132).
        try toucher("Amiodarone, 150 mg", pause: false)
        try constater("les boutons de la question sont au-dessus du panneau") {
            let b = self.app.buttons.matching(self.contient("Cocher quand même")).firstMatch
            let p = self.app.buttons.matching(self.contient("Ouvrir la Conduite")).firstMatch
            return b.exists && (!p.exists || p.frame.minX > b.frame.maxX || b.frame.maxY <= p.frame.minY)
        }
        montrer("Question au-dessus du panneau")
        try toucher("Annuler", exact: true, pause: false)
        try toucher(amio, pause: false)
        try constater("la question s'affiche sous l'étape") { self.present("Prévue dans 3") }
        montrer("Étape en attente")
        try toucher("Annuler", exact: true, pause: false)
        try constater("la question se referme") { !self.present("Prévue dans 3") }
        if coche(amio) { throw echec("« Annuler » a coché l'étape") }
        try toucher(amio, pause: false)
        try toucher("Cocher quand même", pause: false)
        try constater("l'étape est cochée") { self.coche(amio) }
        try toucher(amio, pause: false)
        try constater("l'étape se décoche") { !self.coche(amio) }
        if present("Déjà faite") { throw echec("une étape décochée est dite « Déjà faite »") }
    }

    /// Une image à relire, rangée avec les résultats.
    private func montrer(_ nom: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = nom; a.lifetime = .keepAlways
        add(a)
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

    /// A2153 : le chemin s'efface, l'étape n'est plus cochée ; les compteurs et le journal restent.
    func testRecommencerLeParcours() throws {
        try demarrer(Aide.acr)
        try toucher("Horodater", quai: true)
        try cocherPremierBloc()
        try toucher("Continuer : ")
        try toucher("Plus", exact: true)
        try entree("Recommencer le parcours…")
        try toucher("Annuler", exact: true, pause: false)
        try constater("« Annuler » garde le bloc où l'on est") { !self.present(Self.premierBloc[0]) }
        try toucher("Plus", exact: true)
        try entree("Recommencer le parcours…")
        try toucher("Recommencer", exact: true, pause: false)
        try constater("on repart du premier bloc, rien de coché") { self.present(Self.premierBloc[0]) && !self.coche(Self.premierBloc[0]) }
        try ouvrirConduite()
        try constater("le journal reste") { self.present("Heure notée") }
        try fermerConduite()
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

    /// Un code tapé dans la recherche (A2241) mène à « Rejoindre une session », le code saisi ; deux mots n'en sont pas un.
    func testCodeDansLaRecherche() throws {
        try lancer()
        try aller("Rechercher")
        let champ = app.searchFields.firstMatch
        try constater("le champ de recherche est là") { champ.exists }
        champ.tap(); champ.typeText("abcd-2345")
        try constater("le code est reconnu") { self.present("Rejoindre ABCD-2345") }
        try toucher("Rejoindre ABCD-2345", pause: false)
        try constater("la feuille s'ouvre, le code saisi") {
            self.present("Rejoindre la session") && (self.app.textFields["Code affiché sur son écran"].firstMatch.value as? String) == "ABCD-2345"
        }
    }

    /// Un lien d'invitation (A2122) : le code déjà saisi, rejoindre reste un geste ; un second lien remplace le code ; reçu
    /// pendant une session, il attend qu'on en sorte, sans rien poser dessus (règle 11).
    func testLienDInvitation() throws {
        try lancer()
        // Par le système, comme un lien touché dans Messages : `app.open` tue l'app et la relance (vu à son numéro de processus).
        func lien(_ c: String) {
            XCUIDevice.shared.system.open(URL(string: "aidescognitives://#j=" + c)!)
            let b = XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.buttons
                .matching(NSPredicate(format: "label IN {'Ouvrir', 'Open'}")).firstMatch
            if b.waitForExistence(timeout: 2) { b.tap() }
        }
        func code(_ c: String) -> Bool { app.textFields.allElementsBoundByIndex.contains { $0.value as? String == c } }
        lien("ABCD2345")
        try constater("le code du lien est dans le champ") { self.present("Rejoindre la session") && code("ABCD-2345") }
        lien("EFGH6789")
        try constater("un second lien remplace le code") { code("EFGH-6789") }
        try toucher("Annuler", exact: true)
        try demarrer(Aide.acr)
        lien("ABCD2345")
        Thread.sleep(forTimeInterval: 2)   // un témoin négatif : la feuille aurait le temps de paraître
        try constater("la session garde l'écran") { self.enSession && !self.present("Rejoindre la session") }
        try toucher("Ranger la session", exact: true)
        try constater("sortie de la session, l'invitation s'ouvre") { self.present("Rejoindre la session") && code("ABCD-2345") }
        try toucher("Annuler", exact: true)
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
}
