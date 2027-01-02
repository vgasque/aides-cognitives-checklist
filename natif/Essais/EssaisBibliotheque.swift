import XCTest

/// La bibliothèque : ranger, filtrer, chercher, sélectionner, supprimer.
@MainActor
final class EssaisBibliotheque: EssaisCommuns {
    // MARK: - Ouvrir une aide

    func testUneAideSOuvreDepuisLaBibliotheque() throws {
        try lancer()
        try aller("Bibliothèque")
        try toucher(Aide.ana, pause: false)
        try constater("toucher une aide dans la bibliothèque l'ouvre") { self.aideOuverte }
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

    /// Créer depuis une collection de la barre latérale (iPad), sans puis avec une session rangée : le 1er janvier, les gestes
    /// au hasard y ont figé l'app pour de bon, feuille fermée et éditeur jamais ouvert (A2110).
    func testCreerDepuisUneCollectionDeLaBarreIPad() throws { try creerDepuisUneCollection(enSession: false) }
    func testCreerDepuisUneCollectionEnSessionIPad() throws { try creerDepuisUneCollection(enSession: true) }

    private func creerDepuisUneCollection(enSession: Bool) throws {
        guard grandEcran else { throw XCTSkip("la barre latérale n'existe que sur iPad") }
        try lancer(enPlus: ["-essaiPartagee", "-essaiProtocole", "-essaiTrace"])
        if enSession {
            try demarrer(Aide.acr)
            try toucher("Ranger la session", exact: true)
        }
        try toucher("Nouvelle collection", exact: true)
        try nommer("Garde", puis: "Créer")
        try constater("la collection s'ouvre, vide") { self.present("Collection vide") }
        try toucher("Créer", exact: true)
        try toucher("Aide cognitive", pause: false)
        try constater("l'éditeur s'ouvre", delai: 30) { self.present("donnez-lui un titre") }
        // Ce qui s'écrit redessine la racine (les nombres des collections) : l'éditeur doit rester le même, frappe comprise.
        try ecrire("Nom de l’aide", "Aide de réserve")
        try constater("la frappe est enregistrée", delai: 10) { self.present("Enregistré sur cet appareil") }
        try fermerLeClavier()
        try toucher("Prise en charge")
        try ecrire("Étape", "Appeler le renfort")
        Thread.sleep(forTimeInterval: 3)   // horloge : l'enregistrement, puis ce qu'il redessine
        try constater("l'éditeur n'est pas reparti de zéro") { self.tousLesChamps().contains("Appeler le renfort") }
    }

    /// A2154 : barre latérale masquée, la page ouverte à côté de la liste garde « Fermer » et « Masquer la liste » à découvert,
    /// sous les onglets qui flottent en haut.
    func testPageACoteSousLesOngletsIPad() throws {
        guard grandEcran else { throw XCTSkip("deux colonnes sur iPad seulement") }
        try lancer(enPlus: ["-essaiProtocole"])
        try aller("Bibliothèque")
        func basculerLaBarre() throws {
            let b = app.buttons.matching(NSPredicate(format: "identifier == 'ToggleSidebar' OR label CONTAINS[c] 'barre latérale' OR label CONTAINS[c] 'sidebar'")).firstMatch
            guard b.waitForExistence(timeout: 5) else { throw echec("pas de bouton de barre latérale") }
            b.tap()
        }
        for barre in ["ouverte", "masquée page ouverte", "masquée avant"] {
            if barre == "masquée avant" { try basculerLaBarre(); try basculerLaBarre() }   // remontrée puis masquée, sans page ouverte
            try toucher(Aide.acr, pause: false)
            if barre == "masquée page ouverte" { try basculerLaBarre() }
            let fermer = app.buttons["Fermer"].firstMatch, masquer = app.buttons["Masquer la liste"].firstMatch
            guard fermer.waitForExistence(timeout: 10), masquer.waitForExistence(timeout: 5) else { throw echec("barre \(barre) : pas de liste à côté") }
            try constater("barre \(barre) : les deux boutons se touchent") { fermer.isHittable && masquer.isHittable }
            // Une rangée sous les onglets, pas deux : le système descend parfois la page lui-même.
            if barre != "ouverte" { try constater("barre \(barre) : juste sous les onglets") { (72...125).contains(fermer.frame.minY) } }
            let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            a.name = "Page à côté, barre \(barre)"; a.lifetime = .keepAlways; add(a)
            masquer.tap()
            try constater("barre \(barre) : la liste se masque") { self.app.buttons["Montrer la liste"].firstMatch.isHittable }
            app.buttons["Montrer la liste"].firstMatch.tap()
            try constater("barre \(barre) : la liste revient") { masquer.isHittable }
            fermer.tap()
            try constater("barre \(barre) : la page se ferme") { !masquer.exists }
        }
    }

    /// Une session démarrée depuis une collection de la barre latérale : la même page, pendant un arrêt cardiaque (A2110).
    func testSessionDepuisUneCollectionIPad() throws {
        guard grandEcran else { throw XCTSkip("la barre latérale n'existe que sur iPad") }
        try lancer(enPlus: ["-essaiTrace"])
        try toucher("Nouvelle collection", exact: true)
        try nommer("Réserve", puis: "Créer")
        try constater("la collection s'ouvre, vide") { self.present("Collection vide") }
        try toucher("Accueil", exact: true)
        try menu(Aide.acr, "Collection", "Réserve")
        try toucher("Réserve")
        try constater("l'aide est dans la collection") { self.present(Aide.acr) }
        try toucher(Aide.acr)
        try toucher("Démarrer", exact: true)
        autoriser(attente: 2)
        guard app.buttons.matching(contient("Horodater")).firstMatch.waitForExistence(timeout: 30) else { throw echec("la session ne s'ouvre pas") }
        try toucher("Vérifier conscience", pause: false)
        try constater("l'étape est cochée") { self.coche("Vérifier conscience") }
        Thread.sleep(forTimeInterval: 3)   // horloge : la session s'écrit, les listes dessous se redessinent
        try constater("la session est toujours là, coche comprise") { self.enSession && self.coche("Vérifier conscience") }
        try toucher("Ranger la session", exact: true)
        try constater("on retrouve l'aide", delai: 15) { !self.enSession }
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

    /// Les points franchement rouges et franchement bleus d'un élément, lus sur l'écran.
    private static func encres(_ e: XCUIElement) -> (rouges: Int, bleus: Int) {
        guard let i = e.screenshot().image.cgImage else { return (0, 0) }
        let l = i.width, h = i.height
        guard l > 0, h > 0, let c = CGContext(data: nil, width: l, height: h, bitsPerComponent: 8, bytesPerRow: l * 4, space: CGColorSpaceCreateDeviceRGB(),
                                              bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return (0, 0) }
        c.draw(i, in: CGRect(x: 0, y: 0, width: l, height: h))
        guard let d = c.data?.assumingMemoryBound(to: UInt8.self) else { return (0, 0) }
        var rouges = 0, bleus = 0
        for k in 0..<(l * h) {
            let r = Int(d[k * 4]), b = Int(d[k * 4 + 2])
            if r > b + 80 { rouges += 1 } else if b > r + 80 { bleus += 1 }
        }
        return (rouges, bleus)
    }

    func testSupprimerPuisRestaurer() throws {
        try lancer()
        try aller("Bibliothèque")
        try commande(Aide.ana).press(forDuration: 1.2)
        // A2092 : le texte était rouge et l'icône bleue, la teinte de l'app l'emportant sur le rôle.
        let e = try entreeDeMenu("Supprimer…", exact: true)
        Thread.sleep(forTimeInterval: 0.6)   // horloge : le menu posé
        let (rouges, bleus) = Self.encres(e)
        if rouges == 0 || bleus * 10 > rouges { throw echec("« Supprimer… » n'est pas tout en rouge : \(rouges) points rouges, \(bleus) bleus") }
        try entree("Supprimer…", exact: true)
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
}
