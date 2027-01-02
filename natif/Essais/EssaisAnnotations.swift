import XCTest

/// Annoter un PDF, une image.
@MainActor
final class EssaisAnnotations: EssaisCommuns {
    /// Annoter un PDF (A2011) : le document d'essai joint au protocole (le panneau de fichiers du système, hors de l'app,
    /// est remplacé par lui), ouvert depuis son lien ; un trait, ↶ ↷, une forme, un texte, la gomme, la liste. La suite est dans
    /// `testNotesTamponEtSignature` et `testTexteRechercheEtCopies` : à lui seul, cet essai prenait 8 minutes (Mac, 2/1).
    func testAnnoterUnPDF() throws {
        rapide = true
        let nom = "Essai annoter \(Int(Date.now.timeIntervalSince1970) % 100_000)"
        app.launchEnvironment["AIDES_ESSAI_PDF"] = "1"
        try lancer()
        try creer("Protocole")
        try ecrire("Nom du protocole", nom)
        try ajouterBloc("Texte")
        try ecrire("Texte du bloc", "Voir ")
        // Le témoin a manqué une fois en 6 s alors que « Voir » était à l'écran (iPhone, 31/12) : plus long, même constat, et
        // l'échec dit ce qu'il a lu.
        do { try constater("le texte est écrit", delai: 20) { self.texteDuProtocole().hasPrefix("Voir")
            // iPad, 31/12 : « Voir » était à l'écran et le témoin absent de l'arbre. Le champ fait foi aussi.
            || self.app.textViews.allElementsBoundByIndex.contains { ($0.value as? String)?.hasPrefix("Voir") == true } } }
        catch {
            let la = app.descendants(matching: .any)["temoinProtocole"].firstMatch.exists
            throw echec(la ? "le texte est écrit : témoin lu « \(texteDuProtocole()) »" : "le texte est écrit : témoin introuvable dans l'écran")
        }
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
        try constater("la rangée des outils est entière à l'écran") {
            ["Choisir", "Surligner", "Stylo", "Note", "Annuler", "Plus d’outils"].allSatisfy { m in
                let b = self.app.buttons[m].firstMatch
                return b.exists && self.app.frame.contains(CGPoint(x: b.frame.midX, y: b.frame.midY)) && b.frame.maxX <= self.app.frame.maxX
            }
        }
        try toucher("Stylo", exact: true)
        // Retouché, l'outil en main ouvre ses réglages, au-dessus de la rangée.
        try toucher("Stylo", exact: true)
        try toucher("Vert", exact: true)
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
        let annuler = app.buttons["Annuler"].firstMatch
        try toucher("Annuler", exact: true, pause: false)
        try constater("↶ retire le trait d'avant la fermeture : plus rien à annuler") { annuler.exists && !annuler.isEnabled }
        try toucher("Terminé", exact: true)
        try constater("plus rien : la liste quitte le pied") { !self.app.buttons["Liste des annotations"].firstMatch.exists }
        try toucher("Annoter", exact: true)
        try outil("Rétablir")
        try constater("↷ le rend : on peut l'annuler") { annuler.exists && annuler.isEnabled }

        try outil("Formes", "Rectangle")
        // Au-dessus de la palette, loin du trait de la gomme.
        glisserSurLaPage(CGVector(dx: 0.6, dy: 0.5), CGVector(dx: 0.85, dy: 0.57))
        try outil("Texte")
        toucherLaPage(CGVector(dx: 0.3, dy: 0.45))
        try ecrire("Texte", "Vu ce jour")
        try toucher("Poser", exact: true)
        try revenirAuxOutils()
        try listeDesAnnotations()
        try constater("la liste a la forme et le texte") { self.present("Rectangle") && self.present("Vu ce jour") }
        try toucher("Fermer", exact: true)

        try toucher("Annoter", exact: true)
        try outil("Gomme")
        glisserSurLaPage(CGVector(dx: 0.45, dy: 0.5), CGVector(dx: 0.55, dy: 0.65))
        try toucher("Terminé", exact: true)

        try toucher("Fermer", exact: true)
        try toucher("Plus", exact: true)
        try entree("Supprimer…")
        try toucher("Supprimer", exact: true)
    }

    /// Le PDF déjà joint au protocole d'exemple, ouvert dans le lecteur.
    private func ouvrirLInventaire() throws {
        rapide = true
        app.launchEnvironment["AIDES_ESSAI_PDF"] = "1"
        try lancer(enPlus: ["-essaiProtocole"])
        try aller("Bibliothèque")
        try toucher("Ranger le chariot")
        try toucher("Inventaire du chariot", pause: false)
        try constater("le document s'ouvre, « Annoter » proposé") { self.present("Annoter") }
    }

    /// Une note et sa réponse, leurs ébauches gardées, un tampon, la signature.
    func testNotesTamponEtSignature() throws {
        try ouvrirLInventaire()
        try toucher("Annoter", exact: true)
        try toucher("Note", exact: true)
        toucherLaPage(CGVector(dx: 0.86, dy: 0.4))
        try ecrire("Écrire la note…", "À revoir")
        // Audit U11 : fermer une note commencée demande, au lieu de la perdre.
        try toucher("Fermer", exact: true, pause: false)
        try constater("la note commencée n'est pas jetée") { self.present("Poser cette note") }
        try toucher("Continuer d’écrire")
        try toucher("Poser la note")
        // La note posée n'ouvre rien : les outils restent, « Au protocole » l'attend à côté.
        try constater("la note peut aller au protocole") { self.app.buttons["Au protocole"].firstMatch.exists && !((self.app.buttons["Au protocole"].firstMatch.value as? String) == "Rien à envoyer") }
        try outil("Tampon", "Validé le")
        try listeDesAnnotations()
        try constater("la liste a la note et le tampon") { self.present("À revoir") && self.present("Validé le") }
        try toucher("Fermer", exact: true)

        // La signature : tracée une fois, posée, gardée.
        try toucher("Annoter", exact: true)
        try outil("Signature…")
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
    }

    /// Le texte du document surligné et copié, la recherche, les pages, la copie avec et sans annotations.
    func testTexteRechercheEtCopies() throws {
        try ouvrirLInventaire()

        // Le texte du document se choisit (appui long en lecture, un toucher avec « Choisir »), puis se surligne, ou se copie.
        app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.25)).press(forDuration: 1.2)
        Thread.sleep(forTimeInterval: 0.8)   // la rangée qui vient d'arriver n'écoute pas tout de suite
        try toucher("Surligner", exact: true)
        try revenirAuxOutils()
        try constater("en lecture, le pied est revenu") { self.app.buttons["Annoter"].firstMatch.exists }
        try toucher("Annoter", exact: true)
        try toucher("Choisir", exact: true)
        toucherUnParagraphe()
        Thread.sleep(forTimeInterval: 0.8)
        try toucher("Copier", exact: true)
        try constater("la copie rend les outils") { self.app.buttons["Stylo"].firstMatch.exists }
        try toucher("Terminé", exact: true)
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
    }

    /// L'Apple Pencil (A2140), sur iPad. Le simulateur n'en a pas : `-essaiStylet` fait toucher la moitié gauche de la page
    /// comme un stylet, la droite comme un doigt. Il dessine sans passer par « Annoter », le doigt fait alors défiler, et
    /// « Annoter au doigt » lui rend le dessin.
    func testAnnoterAuStylet() throws {
        try XCTSkipUnless(grandEcran, "sur iPad seulement")
        rapide = true
        let nom = "Essai stylet \(Int(Date.now.timeIntervalSince1970) % 100_000)"
        app.launchEnvironment["AIDES_ESSAI_PDF"] = "1"
        try lancer(enPlus: ["-essaiStylet"])
        try creer("Protocole")
        try ecrire("Nom du protocole", nom)
        try ajouterBloc("Texte")
        try ecrire("Texte du bloc", "Voir ")
        try toucher("Lier", exact: true)
        try entree("Joindre un PDF…")
        try constater("le document est joint et lié") { self.texteDuProtocole().contains("](att:") }
        try toucher("Terminé", exact: true)
        try toucher("Enregistrer", exact: true)
        try aller("Bibliothèque")
        try toucher(nom)
        try toucher("Document d’essai", pause: false)
        try constater("le document s'ouvre en lecture") { self.present("Annoter") }

        glisserSurLaPage(CGVector(dx: 0.15, dy: 0.35), CGVector(dx: 0.4, dy: 0.42))
        try constater("le stylet ouvre le mode, sur « Stylo »") { self.app.buttons["Stylo"].firstMatch.exists && self.app.buttons["Stylo"].firstMatch.isSelected }
        glisserSurLaPage(CGVector(dx: 0.15, dy: 0.5), CGVector(dx: 0.4, dy: 0.55))
        for _ in 0..<5 { glisserSurLaPage(CGVector(dx: 0.8, dy: 0.7), CGVector(dx: 0.8, dy: 0.15)) }
        try toucher("Terminé", exact: true)
        try constater("le doigt a fait défiler") { self.present("Page 2 sur 2") }
        try toucher("Liste des annotations", pause: false)
        let traits = app.buttons.matching(contient("Pour vous seul, page"))
        try constater("deux traits au stylet, aucun au doigt") { traits.count == 2 }
        // Le premier trait, commencé en lecture, est entier : 25 % de la largeur à l'écran.
        try constater("chaque trait a toute sa longueur") {
            traits.allElementsBoundByIndex.allSatisfy { (Int((($0.value as? String) ?? "").filter(\.isNumber)) ?? 0) >= 15 }
        }
        try toucher("Fermer", exact: true)

        try toucher("Plus", exact: true)
        try entree("Annoter au doigt")
        try toucher("Annoter", exact: true)
        glisserSurLaPage(CGVector(dx: 0.6, dy: 0.35), CGVector(dx: 0.85, dy: 0.42))
        try listeDesAnnotations()
        try constater("« Annoter au doigt » rallumé : le doigt dessine") { traits.count == 3 }
        try toucher("Fermer", exact: true)
    }

    /// Annoter l'image d'un protocole (A2045), au repère de la PWA (A1563) : un trait, visible dans la page une fois l'image
    /// refermée, annulable après l'avoir rouverte ; la copie annotée se partage.
    func testAnnoterUneImage() throws {
        rapide = true
        let nom = "Essai image \(Int(Date.now.timeIntervalSince1970) % 100_000)"
        app.launchEnvironment["AIDES_ESSAI_IMAGE"] = "1"
        try lancer(enPlus: ["-essaiImage"])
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
        try constater("on dessine d'emblée, pas de marquage de texte") { self.app.buttons["Stylo"].firstMatch.isSelected && !self.app.buttons["Surligner"].exists }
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
}
