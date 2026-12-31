import XCTest

/// « Tout voir », le fil, l'exercice, les menus et les raccourcis du clavier.
@MainActor
final class EssaisVueDEnsemble: EssaisCommuns {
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
        try ecarterDeuxDoigts("la Page", depuis: entiere)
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
        try ecarterDeuxDoigts("le Schéma", depuis: zoom)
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

    /// Sur le simulateur d'iPad, ce geste n'arrive pas à la planche (essais du 31/12) : il ne s'y joue pas, et le journal de
    /// l'essai le dit. « Agrandir » et « Largeur » y restent contrôlés ; l'écartement, lui, se vérifie sur un vrai iPad.
    private func ecarterDeuxDoigts(_ quoi: String, depuis: String) throws {
        if grandEcran { XCTContext.runActivity(named: "NON JOUÉ sur iPad : écarter deux doigts sur \(quoi)") { _ in }; return }
        app.scrollViews["planche"].firstMatch.pinch(withScale: 2, velocity: 1)
        try constater("écarter deux doigts agrandit \(quoi)") { self.echelle() != depuis }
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
}
