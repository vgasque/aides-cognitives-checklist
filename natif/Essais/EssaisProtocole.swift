import XCTest

/// Un protocole : importé, lu, écrit.
@MainActor
final class EssaisProtocole: EssaisCommuns {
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

    /// Les PDF joints d'un protocole sont avant son texte, comme dans la PWA (A2138), et s'ouvrent de là.
    func testDocumentsAvantLeTexte() throws {
        rapide = true
        app.launchEnvironment["AIDES_ESSAI_PDF"] = "1"
        defer { app.launchEnvironment["AIDES_ESSAI_PDF"] = nil }
        try lancer(enPlus: ["-essaiProtocole"])
        try aller("Bibliothèque")
        try toucher("Ranger le chariot")
        let pdf = try commande("Inventaire du chariot")
        let texte = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Un paragraphe d’exemple")).firstMatch
        try constater("le PDF est au-dessus du texte") { texte.exists && pdf.frame.maxY <= texte.frame.minY }
        pdf.tap()
        try constater("le PDF s'ouvre") { self.present("Annoter") }
        // Plus petit que la largeur (A2139), au bouton là où il y en a un (iPad).
        func zoom() -> Int { Int(app.descendants(matching: .any)["temoinZoom"].firstMatch.label) ?? 0 }
        try constater("le document s'ouvre à la largeur") { (95...105).contains(zoom()) }
        if grandEcran {
            for _ in 0..<6 { try toucher("Réduire", exact: true, pause: false) }
            try constater("« Réduire » descend à 25 %") { (24...27).contains(zoom()) }
            for _ in 0..<5 { try toucher("Agrandir", exact: true, pause: false) }
            try constater("« Agrandir » remonte au-delà de la largeur") { zoom() > 110 }
        }
        // Le pincement : `pinch()` n'atteint pas le document sur iPad, et n'y réduit nulle part, même posé sur lui ; deux vrais doigts
        // y réduisent et agrandissent (mesuré le 01/01, iPad et iPhone). On garde ici ce que l'outil sait faire ; les bornes sont les
        // mêmes qu'aux boutons (`VuePDFZoom.borner`).
        if !grandEcran {
            app.windows.firstMatch.pinch(withScale: 3, velocity: 2)
            try constater("pincer agrandit le document") { zoom() > 110 }
        }
    }

    /// A2141 : les documents à tout moment de la lecture — le trombone d'un protocole, page défilée, et le menu ⋯ d'une aide,
    /// avant la session et pendant.
    func testDocumentsATousMoments() throws {
        rapide = true
        app.launchEnvironment["AIDES_ESSAI_PDF"] = "2"
        defer { app.launchEnvironment["AIDES_ESSAI_PDF"] = nil }
        try lancer(enPlus: ["-essaiProtocole"])
        try aller("Bibliothèque")
        try toucher("Ranger le chariot")
        _ = try commande("Inventaire du chariot")
        for _ in 0..<3 {
            // iPad : la liste est à gauche, c'est la page qui défile.
            if grandEcran {
                app.coordinate(withNormalizedOffset: CGVector(dx: 0.7, dy: 0.75))
                    .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.7, dy: 0.25)))
            } else { app.swipeUp() }
        }
        try constater("la page a défilé") { self.visible("Inventaire du chariot") == nil }
        try toucher("Documents du protocole")
        let rangee = try commande("Plan du service")
        let vue = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); vue.name = "trombone"; vue.lifetime = .keepAlways; add(vue)
        rangee.tap()
        try constater("le document choisi s'ouvre") { self.present("Annoter") }
        try toucher("Fermer")
        try constater("on retrouve sa place") { self.present("Documents du protocole") && self.visible("Inventaire du chariot") == nil }

        // Par la bibliothèque : l'accueil ne montre pas toujours cette aide (iPad).
        if grandEcran { try toucher("Fermer", exact: true) }
        try aller("Bibliothèque")
        try toucher("Aide à deux documents")
        try constater("l'aide s'ouvre") { self.aideOuverte }
        try toucher("Démarrer", exact: true)
        autoriser(attente: 2)
        try constater("la session s'ouvre") { self.enSession }
        try toucher("Plus", exact: true)
        try entree("Documents · ")
        try entree("Fiche du service")
        try constater("le document s'ouvre en session") { self.present("Fiche du service") && self.present("Fermer") }
        try toucher("Fermer")
        try constater("la session est toujours là") { self.enSession }
        try toucher("Plus", exact: true)
        try entree("Terminer la session")
        try terminerSiDemande()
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
        // Un toucher un peu trop bas tombe sur le fond de la page : le bloc vide disparaissait sous le doigt (iPad, 31/12).
        let vide = app.textViews["bloc-ouvert"].firstMatch
        try constater("le bloc vide s'ouvre") { vide.exists }
        // Sur iPad, la barre d'outils est collée sous le bloc : le milieu tombait sur « Liste » et le paragraphe devenait une
        // puce (Mac, 01/01). On vise au même écart du bloc, à l'endroit où aucun bouton ne se trouve ; sinon, sous la barre.
        let f = vide.frame, boutons = app.buttons.allElementsBoundByIndex.filter(\.isHittable).map(\.frame)
        func sousUnBouton(_ x: CGFloat, _ y: CGFloat) -> CGRect? { boutons.first { $0.insetBy(dx: -4, dy: -4).contains(CGPoint(x: x, y: y)) } }
        let y = f.maxY + 12
        let libre = [0.5, 0.98, 0.02, 0.75, 0.25].map { f.minX + f.width * $0 }.first { sousUnBouton($0, y) == nil }
        let cible = CGPoint(x: libre ?? f.midX, y: libre != nil ? y : (sousUnBouton(f.midX, y)?.maxY ?? y) + 16)
        vide.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: cible.x - f.minX, dy: cible.y - f.minY)).tap()
        Thread.sleep(forTimeInterval: 1)   // horloge : un témoin négatif, rien ne doit se passer
        try constater("touché juste dessous, le bloc vide reste ouvert") { vide.exists }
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
            try constater("le plan liste les blocs") { self.present("Suite") }
            // À la fin de la liste : la feuille, à mi-hauteur, ne la montre qu'une fois défilée.
            _ = try commande("Modifier en Markdown")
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
        try toucher("Fermer", exact: true)

        try aller("Bibliothèque")
        try toucher(nom, pause: false)
        try constater("le protocole s'ouvre, son texte rendu") { self.present("Suite") }
        try toucher("Modifier", exact: true)
        try constater("l'éditeur rouvre le protocole") { self.texteDuProtocole().contains("Suite") }
        // Fermer sans rien changer ne demande rien.
        try toucher("Fermer", exact: true)
        try constater("l'éditeur se referme") { self.texteDuProtocole().isEmpty }
        // Après un changement non plus, et il est gardé (A2240) ; le protocole d'avant revient par ses versions.
        try toucher("Modifier", exact: true)
        try collerMarkdown("Un ajout de trop")
        try toucher("Réglages du protocole", exact: true)
        try toucher("Relire le texte", exact: true)
        try constater("les réglages mènent à la relecture") { !self.present("Documents joints") }
        try toucher("Terminé", exact: true)
        try toucher("Fermer", exact: true)
        try constater("le changement est gardé, sans question") { self.texteDuProtocole().isEmpty && self.present("Un ajout de trop") }
        try toucher("Modifier", exact: true)
        try toucher("Réglages du protocole", exact: true)
        try toucher("Versions précédentes…")
        app.buttons.matching(identifier: "Restaurer").firstMatch.tap()   // la plus récente en tête
        app.alerts.buttons["Restaurer"].firstMatch.tap()
        try constater("la fenêtre des versions se ferme") { !self.app.buttons["Restaurer"].exists }
        try toucher("Terminé", exact: true)
        try toucher("Fermer", exact: true)
        try constater("le protocole est celui d'avant") { self.present("Suite") && !self.present("Un ajout de trop") }
        try toucher("Plus", exact: true)
        try entree("Supprimer…")
        try toucher("Supprimer", exact: true)
        try constater("le protocole quitte la bibliothèque") { !self.present(nom) }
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
            try toucher("Fermer", exact: true)
        }
        for nom in noms {
            try aller("Bibliothèque")
            try toucher(nom)
            // Sur le texte : au milieu de l'écran d'un iPad, le balayage tombait sur la liste de gauche (essai iPad, 31/12).
            let x = grandEcran ? 0.75 : 0.5
            for _ in 0..<5 {
                app.coordinate(withNormalizedOffset: CGVector(dx: x, dy: 0.8))
                    .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: x, dy: 0.25)), withVelocity: .fast, thenHoldForDuration: 0)
            }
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

    // MARK: - Quitter l'app et revenir, tourner l'appareil (A2142)

    /// Une autre app, le temps que le système prenne ses images de la nôtre (il la redimensionne pour cela), puis le retour.
    private func quitterEtRevenir() {
        XCUIDevice.shared.press(.home)
        Thread.sleep(forTimeInterval: 5)   // horloge : les images du système, prises juste après le passage en fond
        app.activate()
        Thread.sleep(forTimeInterval: 2)   // horloge : ce qui se referme se referme au retour
    }
    private func tourner(_ o: UIDeviceOrientation) {
        XCUIDevice.shared.orientation = o
        Thread.sleep(forTimeInterval: 2.5)   // horloge : la rotation finie, et ce qu'elle redessine
    }
    /// Ce qui est ouvert le reste : app quittée, appareil tourné, app quittée une fois tourné.
    private func reste(_ quoi: String, _ la: () -> Bool) throws {
        try constater("\(quoi) est ouvert") { la() }
        quitterEtRevenir()
        try constater("\(quoi) est resté après un passage par une autre app") { la() }
        tourner(grandEcran ? .portrait : .landscapeLeft)
        try constater("\(quoi) est resté, l'appareil tourné") { la() }
        quitterEtRevenir()
        try constater("\(quoi) est resté après une autre app, l'appareil tourné") { la() }
        tourner(grandEcran ? .landscapeLeft : .portrait)
        try constater("\(quoi) est resté, l'appareil remis droit") { la() }
    }

    /// Un protocole neuf et son PDF, ouvert à l'écran. Rend le nom du protocole.
    private func ouvrirUnDocument() throws -> String {
        rapide = true
        let nom = "Essai retour \(Int(Date.now.timeIntervalSince1970) % 100_000)"
        app.launchEnvironment["AIDES_ESSAI_PDF"] = "1"
        try lancer(enPlus: ["-essaiTrace"])
        try creer("Protocole")
        try ecrire("Nom du protocole", nom)
        try ajouterBloc("Texte")
        try ecrire("Texte du bloc", "Voir ")
        try toucher("Lier", exact: true)
        try entree("Joindre un PDF…")
        try constater("le document est joint et lié", delai: 15) { self.texteDuProtocole().contains("](att:") }
        try toucher("Terminé", exact: true)
        try toucher("Fermer", exact: true)
        try aller("Bibliothèque")
        try toucher(nom)
        try toucher("Document d’essai", pause: false)
        return nom
    }

    func testUnDocumentResteOuvertAuRetour() throws {
        _ = try ouvrirUnDocument()
        try reste("le document") { self.present("Annoter") }
    }

    /// L'app fermée par le système pendant qu'elle est en fond, puis relancée (A2145).
    private func fermeeEnFond() {
        XCUIDevice.shared.press(.home)
        Thread.sleep(forTimeInterval: 3)   // horloge : l'app passe en fond et note son écran
        app.terminate()
        app.launchArguments = app.launchArguments.map { $0 == "-essaiNeuf" ? "-essaiGarde" : $0 } + ["-essaiRouvre"]
        app.launch()
    }

    func testUnDocumentSeRouvreAppFermeeAuRetour() throws {
        let nom = try ouvrirUnDocument()
        try constater("le document est ouvert") { self.present("Annoter") }
        fermeeEnFond()
        try constater("le document s'est rouvert", delai: 15) { self.present("Annoter") }
        try toucher("Fermer", exact: true)
        try constater("le protocole est dessous") { self.present(nom) && !self.present("Annoter") }
    }

    func testUneSessionSeRouvreAppFermeeAuRetour() throws {
        rapide = true
        try lancer()
        try aller("Bibliothèque")
        try toucher(Aide.acr, pause: false)
        try constater("l'aide s'ouvre") { self.aideOuverte }
        try toucher("Démarrer", exact: true)
        autoriser(attente: 2)
        try constater("la session est ouverte") { self.app.buttons.matching(self.contient("Horodater")).firstMatch.exists }
        fermeeEnFond()
        try constater("la session s'est rouverte", delai: 15) { self.app.buttons.matching(self.contient("Horodater")).firstMatch.exists }
    }

    /// Le mode crise d'abord (règle 11), ouvert depuis la bibliothèque : sur un iPad de 11 pouces, tourner la faisait passer
    /// de deux colonnes à une seule, page comprise.
    func testUneSessionResteOuverteAuRetour() throws {
        rapide = true
        try lancer(enPlus: ["-essaiTrace"])
        try aller("Bibliothèque")
        try toucher(Aide.acr, pause: false)
        try constater("l'aide s'ouvre") { self.aideOuverte }
        try toucher("Démarrer", exact: true)
        autoriser(attente: 2)
        try reste("la session") { self.app.buttons.matching(self.contient("Horodater")).firstMatch.exists }
    }

    func testUnEditeurResteOuvertAuRetour() throws {
        rapide = true
        try lancer(enPlus: ["-essaiTrace"])
        try creer("Aide cognitive")
        try ecrire("Nom de l’aide", "Aide au retour")
        try reste("l'éditeur") { self.editeurOuvert && self.present("Aide au retour") || self.champRempli("Aide au retour") }
    }
}
