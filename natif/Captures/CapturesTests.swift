import XCTest

/// Le parcours de l'app dans le simulateur, une image par écran : sert à MONTRER l'app, pas à la valider. Un élément
/// introuvable se dit dans le journal et le parcours continue : l'image prise montre où il en était.
/// Lancé par `.github/workflows/natif-captures.yml` ; les images sortent en artefact.
final class CapturesTests: XCTestCase {
    @MainActor func testClair() { parcourir("clair") }
    @MainActor func testSombre() { parcourir("sombre") }
    /// Annoter un PDF et compléter le protocole, seulement (A2211) : quelques minutes.
    @MainActor func testDocument() { parcourir("clair", document: true) }
    /// L'iPhone couché (l'iPad debout) : l'orientation qu'aucune capture n'avait encore montrée.
    @MainActor func testCouche() { parcourir("couche", tourne: true) }

    /// « Travail » seul (À faire, Veille, Apprendre, l'IA) : `-f lesquels=Travail`, quelques minutes au lieu d'un parcours entier.
    @MainActor func testTravail() { parcourir("travail", travailSeul: true) }

    /// Un usage réel, filmé (`natif/outils/film.sh`) : lire un PDF, surligner, envoyer au protocole, continuer à lire. Le protocole et le
    /// document sont inventés, et le document le dit.
    @MainActor func testFilm() {
        continueAfterFailure = true
        let tablette = UIDevice.current.userInterfaceIdiom == .pad
        XCUIDevice.shared.orientation = tablette ? .landscapeLeft : .portrait
        let app = XCUIApplication(), feuille = FeuilleDeFilm()
        app.launchArguments = ["-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR", "-sansBienvenue", "-essaiNeuf", "-essaiFilm"]
        app.launchEnvironment = ["AIDES_FILM_TITRE": "Transfert entre hôpitaux", "AIDES_FILM_NOM": "Recommandation transfert",
                                 "AIDES_FILM_PDF": feuille.pdf.base64EncodedString(), "AIDES_FILM_TEXTE": FeuilleDeFilm.protocole]
        app.launch()
        func pause(_ s: TimeInterval) { Thread.sleep(forTimeInterval: s) }
        func dit(_ m: String) { print(String(format: "FILM %.2f ", Date.now.timeIntervalSince1970) + m) }
        @discardableResult func toucher(_ mot: String, attente: TimeInterval = 8) -> Bool {
            let fin = Date.now.addingTimeInterval(attente)
            repeat {
                for (p, q) in ["label == %@", "label BEGINSWITH %@"].flatMap({ f in [app.buttons, app.cells, app.staticTexts].map { (NSPredicate(format: f, mot), $0) } }) {
                    if let e = q.matching(p).allElementsBoundByIndex.last(where: { $0.exists && $0.isHittable }) {
                        dit("touche " + mot)
                        e.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(forDuration: 0.12)
                        return true
                    }
                }
                pause(0.3)
            } while Date.now < fin
            // À l'écran et pourtant dit « pas touchable » (iPhone, « Choisir ») : on touche sa place, et on le dit.
            if let e = app.buttons.matching(NSPredicate(format: "label == %@", mot)).allElementsBoundByIndex.last(where: { app.frame.contains($0.frame) && !$0.frame.isEmpty }) {
                dit("touche " + mot + " (par sa place, \(e.frame))")
                app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: e.frame.midX, dy: e.frame.midY)).press(forDuration: 0.12)
                return true
            }
            dit("INTROUVABLE " + mot + " · boutons : " + app.buttons.allElementsBoundByIndex.map(\.label).joined(separator: " | "))
            return false
        }
        let w = app.windows.firstMatch.frame.width
        func lieu(_ q: CGPoint, aCote: Bool) -> XCUICoordinate {
            let k = (aCote && tablette ? w / 2 : w) / (FeuilleDeFilm.page.width + 7.5)
            let haut: CGFloat = !tablette ? 115 : aCote ? 140 : 86
            return app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: (q.x + 3.75) * k, dy: haut + (q.y + 4.5) * k))
        }
        let autoriser = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["Autoriser"]
        if autoriser.waitForExistence(timeout: 4) { autoriser.tap() }
        toucher("Bibliothèque"); toucher("Transfert entre hôpitaux")
        pause(2)
        dit("DEBUT")
        pause(2)
        toucher("Recommandation transfert"); pause(3)
        // Lire, surligner une phrase : la suite est proposée.
        toucher("Annoter"); pause(3)
        let r = feuille.places["surveillance"]!
        lieu(CGPoint(x: r.minX + 2, y: r.minY + 8), aCote: false)
            .press(forDuration: 0.15, thenDragTo: lieu(CGPoint(x: r.maxX, y: r.maxY - 8), aCote: false), withVelocity: 220, thenHoldForDuration: 0.1)
        dit("surligné")
        if !app.buttons["Au protocole"].firstMatch.waitForExistence(timeout: 5) { dit("INTROUVABLE « Au protocole »") }
        pause(1.8)
        toucher("Au protocole"); pause(1.8)
        toucher("Puce"); pause(3)
        // Le protocole : la ligne est là, avec sa page. En grand il est déjà à côté.
        if !tablette { toucher("Protocole"); pause(3.5); toucher("Document"); pause(1.8) } else { pause(1) }
        // On continue de lire : un toucher prend un paragraphe.
        toucher("Choisir"); pause(1)
        let s = feuille.places["aggravation"]!
        dit("paragraphe")
        lieu(CGPoint(x: s.minX + 60, y: s.minY + 8), aCote: true).press(forDuration: 0.1)
        pause(2)
        toucher("Au protocole"); pause(1.5)
        toucher("Attention"); pause(3)
        if !tablette { toucher("Protocole"); pause(3.5) } else { pause(1) }
        toucher("Terminer"); pause(2.5)
        for _ in 0..<2 {
            app.coordinate(withNormalizedOffset: CGVector(dx: tablette ? 0.75 : 0.5, dy: 0.7))
                .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: tablette ? 0.75 : 0.5, dy: 0.35)), withVelocity: 500, thenHoldForDuration: 0.1)
            pause(1)
        }
        pause(2)
        dit("FIN")
    }

    @MainActor private func parcourir(_ suffixe: String, tourne: Bool = false, travailSeul: Bool = false, document: Bool = false) {
        continueAfterFailure = true
        let tablette = UIDevice.current.userInterfaceIdiom == .pad
        XCUIDevice.shared.orientation = tablette != tourne ? .landscapeLeft : .portrait
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR", "-sansBienvenue", "-essaiNeuf"]
        app.launch()
        // Un appareil neuf au départ, gardé d'une relance à l'autre : une session laissée par un passage arrêté ferme
        // « Apprendre » et cache ce qu'on veut montrer.
        app.launchArguments[app.launchArguments.count - 1] = "-essaiGarde"
        var n = 0

        func image(_ nom: String) {
            Thread.sleep(forTimeInterval: 1.2)
            n += 1
            let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            a.name = String(format: "%02d-%@-%@", n, nom, suffixe)
            a.lifetime = .keepAlways
            add(a)
        }

        // Tirer depuis le milieu : un balayage qui part du bas de l'écran réduit la fenêtre d'un iPad.
        func defiler() {
            let a = app.coordinate(withNormalizedOffset: CGVector(dx: 0.6, dy: 0.65))
            a.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.6, dy: 0.3)))
        }

        // En session, le bas de l'écran (instruments et touches) couvre la page : ce qui est dessous se dit pourtant
        // « touchable », et le toucher se perd. Dans la page, un élément ne compte que s'il est au-dessus.
        /// La colonne du quai couché : la page s'arrête à sa gauche.
        func lateral() -> Bool {
            let h = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Horodater'")).firstMatch
            return !tablette && h.exists && h.frame.minX > app.frame.width * 0.6
        }
        func basDeLaPage() -> CGFloat {
            let h = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Horodater'")).firstMatch
            // Téléphone couché (A1135) : le quai est une colonne à droite, il ne borne pas le bas de la page.
            return h.exists && !lateral() ? h.frame.minY - 12 : .infinity
        }
        func droiteDeLaPage() -> CGFloat {
            let h = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Horodater'")).firstMatch
            return lateral() ? h.frame.minX - 12 : .infinity
        }

        @discardableResult
        func toucher(_ mot: String, exact: Bool = false, page: Bool = false, attente: TimeInterval = 4) -> Bool {
            let m = motifCaptures(mot)
            let p = exact ? NSPredicate(format: "label == %@ OR label ENDSWITH %@ OR label MATCHES %@ OR label MATCHES %@", mot, ", " + mot, "(?s)" + m, "(?s).*, " + m)
                : NSPredicate(format: "label CONTAINS %@ OR label CONTAINS %@ OR label MATCHES %@ OR label MATCHES %@", mot, mot.uppercased(),
                              "(?s).*" + m + ".*", "(?s).*" + motifCaptures(mot.uppercased()) + ".*")
            let fin = Date.now.addingTimeInterval(page ? max(attente, 15) : attente)   // une étape au bas du bloc demande plusieurs glissés
            var glisses = 0
            let bas = page ? basDeLaPage() : .infinity
            let droite = page ? droiteDeLaPage() : .infinity
            // En trois colonnes, le parcours (280 pt à gauche) cite les mêmes étapes : y toucher ouvre un aperçu.
            let gauche: CGFloat = page && tablette ? 280 : 0
            repeat {
                for q in [app.buttons, app.cells, app.staticTexts] {
                    if let e = q.matching(p).allElementsBoundByIndex.last(where: { $0.exists && $0.isHittable && $0.frame.midY < bas && $0.frame.midX > gauche && $0.frame.midX < droite }) {
                        // Par son milieu : un intitulé sans point d'activation (« Quand l'utiliser », iPad couché) faisait
                        // échouer `tap()`.
                        e.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
                        return true
                    }
                }
                if glisses < 3 { defiler(); glisses += 1 }
            } while Date.now < fin
            // Dernier recours : un bouton d'en-tête de liste se dit « intouchable » alors qu'il répond au doigt.
            if !page, let e = app.buttons.matching(p).allElementsBoundByIndex.last(where: { $0.exists && !$0.frame.isEmpty && $0.frame.minY > 60 && $0.frame.maxY < app.frame.height - 100 }) {
                e.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
                return true
            }
            print("CAPTURES · introuvable : \(mot)")
            return false
        }

        // Un segment touché pendant une transition ne change pas la vue : on vérifie, et on recommence.
        func segment(_ mot: String) {
            let b = app.segmentedControls.buttons[mot].firstMatch
            guard b.waitForExistence(timeout: 4) else { print("CAPTURES · introuvable : \(mot)"); return }
            for _ in 0..<4 where !b.isSelected { b.tap(); Thread.sleep(forTimeInterval: 1) }
            if !b.isSelected { print("CAPTURES · sans effet : \(mot)") }
        }

        // La touche ⚡ ouvre un menu, dont l'entrée ne se dit pas toujours « touchable » : on vise alors son milieu.
        func complication(_ mot: String) {
            let p = NSPredicate(format: "label CONTAINS %@ OR label MATCHES %@", mot, "(?s).*" + motifCaptures(mot) + ".*")
            // La touche du QUAI : en trois colonnes, le Parcours cite la même complication, et la toucher ouvrait son
            // aperçu (iPad). On prend la plus proche de « Horodater ».
            let h = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Horodater'")).firstMatch
            let candidates = app.buttons.matching(p).allElementsBoundByIndex.filter(\.isHittable)
            let touche = h.exists
                ? candidates.min { hypot($0.frame.midX - h.frame.midX, $0.frame.midY - h.frame.midY) < hypot($1.frame.midX - h.frame.midX, $1.frame.midY - h.frame.midY) }
                : candidates.last
            guard let touche else { print("CAPTURES · introuvable : touche \(mot)"); return }
            let cadre = touche.frame
            touche.tap()
            Thread.sleep(forTimeInterval: 1.5)
            let entree = app.descendants(matching: .any).matching(p).allElementsBoundByIndex.last {
                $0.exists && !$0.frame.isEmpty && !$0.frame.intersects(cadre) && $0.frame.height < 120
            }
            guard let entree else { print("CAPTURES · introuvable : menu \(mot)"); return }
            entree.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        }

        func autoriser() {
            let b = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons
            for mot in ["Autoriser", "Allow"] where b[mot].waitForExistence(timeout: 2) { b[mot].tap(); return }
        }

        // « Terminer » se maintient 1,2 s.
        func maintenirTerminer() {
            let t = app.buttons.matching(NSPredicate(format: "label CONTAINS 'maintenir 1,2 s'")).allElementsBoundByIndex.last { $0.exists && $0.isHittable }
            if let t { t.press(forDuration: 2) } else { print("CAPTURES · introuvable : Terminer") }
        }
        func demanderLaFin() { toucher("Plus", exact: true); toucher("Terminer la session") }
        func terminer() { demanderLaFin(); maintenirTerminer() }

        func finirSession(_ nom: String) {
            demanderLaFin()
            image("\(nom)-terminer")
            maintenirTerminer()
            image("\(nom)-compte-rendu")
            defiler()
            image("\(nom)-compte-rendu-suite")
            toucher("Fermer", exact: true)
        }

        // Couché, une page ne tient pas dans l'écran : son bas a sa propre image.
        func etBas(_ nom: String) {
            guard app.frame.width > app.frame.height else { return }
            for _ in 0..<4 { defiler() }
            image(nom + "-bas")
        }
        // Le clavier fermé avant l'image : il couvrait la moitié de l'éditeur. Un toucher sur le titre de la barre, inerte.
        func sansClavier() {
            guard app.keyboards.firstMatch.exists else { return }
            let barre = app.navigationBars.firstMatch
            if barre.exists { barre.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap() }
            Thread.sleep(forTimeInterval: 0.8)
        }

        func ecrire(_ attente: String, _ texte: String) {
            let c = app.descendants(matching: .any).matching(NSPredicate(format: "elementType IN %@ AND (placeholderValue == %@ OR label == %@ OR value == %@ OR placeholderValue MATCHES %@ OR label MATCHES %@ OR value MATCHES %@ OR label MATCHES %@)",
                [XCUIElement.ElementType.textField, .textView].map(\.rawValue), attente, attente, attente, "(?s)" + motifCaptures(attente), "(?s)" + motifCaptures(attente),
                "(?s)" + motifCaptures(attente), "(?s)" + motifCaptures(attente) + "[ \\u00A0\\u202F].*")).firstMatch
            guard c.waitForExistence(timeout: 5) else { print("CAPTURES · champ introuvable : \(attente)"); return }
            c.tap()
            c.typeText(texte)
        }
        func veilleEtIA() {
            // La veille (A2202) : éteinte, puis avec des parutions inventées ; ses réglages et un élément.
            app.terminate(); app.launch()
            toucher("Travail", exact: true)
            segment("Veille")
            image("veille-eteinte")
            app.terminate()
            app.launchArguments += ["-essaiVeille"]
            app.launch()
            toucher("Travail", exact: true)
            toucher("Veille")
            image("veille")
            toucher("Moi", exact: true)
            toucher("Veille et IA")
            image("veille-et-ia")
            toucher("Réglages de veille")
            image("veille-reglages")
            toucher("Éléments suivis")
            image("veille-elements")
            toucher("Anaphylaxie")
            image("veille-un-element")
            toucher("Annuler", exact: true)
            // L'IA (A2203) : ses réglages, un cas relu, une parution lue — compte et réponses inventés.
            app.terminate()
            app.launchArguments += ["-essaiIA"]
            app.launch()
            toucher("Moi", exact: true)
            toucher("Veille et IA")
            defiler()
            image("ia-reglages")
            toucher("Consommation")
            image("ia-consommation")
            toucher("Travail", exact: true)
            toucher("Veille")
            toucher("Essais")   // repliés : les recommandations sont déjà lues d'office
            toucher("Lire avec votre IA")
            image("ia-lire")
            toucher("Lire le résumé")
            _ = app.staticTexts["Lecture par une IA, à vérifier"].waitForExistence(timeout: 8)
            image("ia-lecture")
            toucher("Fermer", exact: true)
            segment("Apprendre")
            image("ia-apprendre")
            let cas = app.buttons["casSemaine-Urgences"].firstMatch
            if cas.waitForExistence(timeout: 4) { cas.tap() } else { print("CAPTURES · introuvable : casSemaine-Urgences") }
            let reponse = app.descendants(matching: .any).matching(NSPredicate(format: "placeholderValue BEGINSWITH 'Votre réponse'")).firstMatch
            if reponse.waitForExistence(timeout: 8) { image("ia-cas"); reponse.tap(); reponse.typeText("Une réponse d’essai") }
            toucher("Faire relire par l’IA")
            _ = app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'Relu par une IA'")).firstMatch.waitForExistence(timeout: 8)
            image("ia-correction")
            app.launchArguments.removeAll { $0 == "-essaiVeille" || $0 == "-essaiIA" }
        }
        func travail() {
            // « Travail » (A2204) : un brouillon sans titre et une révision laissés en plan, en tête d'« À faire ».
            app.terminate()
            app.launch()
            toucher("Travail", exact: true)
            segment("Apprendre")
            image("apprendre-page")
            toucher("Réviser", exact: true)
            if !toucher("Vérifier", exact: true) { toucher("Voir le texte", exact: true) }
            toucher("Arrêter", exact: true)
            toucher("Bibliothèque", exact: true)
            toucher("Créer", exact: true)
            toucher("Aide cognitive")
            Thread.sleep(forTimeInterval: 1.2)   // le titre prend le clavier, qui couvre le sommaire
            sansClavier()
            toucher("Prise en charge")
            ecrire("Étape", "Préparer le plateau d’intubation")
            sansClavier()
            let arriere = app.navigationBars.buttons["BackButton"].firstMatch
            if arriere.exists && arriere.isHittable && !app.buttons["Fermer"].firstMatch.exists { arriere.tap(); Thread.sleep(forTimeInterval: 1) }
            toucher("Fermer", exact: true)
            toucher("Garder en brouillon")
            toucher("Travail", exact: true)
            toucher("À faire")
            image("travail-en-cours")
            toucher("Ajouter une tâche", exact: true)
            toucher("Anaphylaxie")
            ecrire("Ce qu’il faut faire", "Vérifier le chariot d’urgence")
            image("travail-tache")
            toucher("Ajouter", exact: true)
            image("travail-rempli")
            app.terminate()
            app.launch()
            toucher("Accueil", exact: true)
            image("accueil-sans-brouillon")
        }

        func avecVotreIA() {
            // Écrire avec l'IA (A2205) : les sources, l'attente, ses questions, la revue, « À traiter ».
            app.terminate()
            app.launchArguments += ["-essaiIA", "-essaiProtocole"]
            app.launch()
            toucher("Bibliothèque", exact: true)
            toucher("Créer", exact: true)
            image("ia-creer")
            toucher("Avec votre IA")
            toucher("Un de vos protocoles")
            toucher("Ranger le chariot")
            image("ia-sources")
            app.buttons["ecrireAvecIA"].firstMatch.tap()
            Thread.sleep(forTimeInterval: 1)
            image("ia-attente")
            _ = app.buttons["repondreIA"].firstMatch.waitForExistence(timeout: 10)
            image("ia-questions")
            toucher("Fermer", exact: true)
            toucher("Travail", exact: true)
            toucher("À faire")
            image("ia-a-traiter")
            let l = app.buttons["ecritureLigne"].firstMatch
            if l.waitForExistence(timeout: 4) { l.tap() } else { print("CAPTURES · introuvable : ecritureLigne") }
            toucher("OK pour tout")
            _ = app.buttons["integrerEcriture"].firstMatch.waitForExistence(timeout: 12)
            image("ia-revue")
            defiler()
            image("ia-revue-suite")
            app.buttons["integrerEcriture"].firstMatch.tap()
            Thread.sleep(forTimeInterval: 2)
            image("ia-aide")
            defiler(); defiler()
            image("ia-aide-source")
            app.launchArguments.removeAll { $0 == "-essaiIA" || $0 == "-essaiProtocole" }
        }

        func leDocument() {
            // Un protocole en lecture (A2043) : le haut, puis la page défilée.
            app.terminate()
            app.launchArguments += ["-essaiProtocole"]
            app.launchEnvironment["AIDES_ESSAI_PDF"] = "1"
            app.launch()
            toucher("Bibliothèque", exact: true)
            toucher("Ranger le chariot")
            image("protocole")
            defiler()
            image("protocole-suite")
            // Écrire à côté de son PDF (A2211) : le choix, le document, un passage choisi, le protocole et la page de la ligne.
            toucher("Modifier", exact: true)
            image("atelier-choix")
            if let d = app.buttons.matching(NSPredicate(format: "label == 'Inventaire du chariot'")).allElementsBoundByIndex.last { d.tap() }
            Thread.sleep(forTimeInterval: 2)
            image("atelier-document")
            let fenetre = app.windows.firstMatch
            func toucherLaPage(_ bouton: String) {
                for y in [0.25, 0.3, 0.35, 0.22, 0.4, 0.45, 0.5, 0.55] {
                    fenetre.coordinate(withNormalizedOffset: CGVector(dx: fenetre.frame.width > fenetre.frame.height ? 0.14 : 0.3, dy: y)).tap()
                    if app.buttons[bouton].firstMatch.waitForExistence(timeout: 2) { break }
                }
                Thread.sleep(forTimeInterval: 0.8)
            }
            toucherLaPage("Copier")
            image("atelier-passage")
            toucher("Au protocole", exact: true)
            image("atelier-prises")
            toucher("Puce", exact: true)
            image("atelier-pose")
            toucher("Protocole", exact: true, attente: 2)
            image("atelier-protocole")
            toucher("Fermer", exact: true)
            image("atelier-en-cours")
            // Le lecteur : « Annoter », la rangée, les réglages d'un outil, le surlignage et sa suite, « ⋯ ».
            for _ in 0..<3 {   // sa rangée est en tête : sous la barre, le toucher remontait la page sans l'ouvrir
                let c = app.coordinate(withNormalizedOffset: CGVector(dx: 0.6, dy: 0.35))
                c.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.6, dy: 0.8)))
            }
            toucher("Inventaire du chariot")
            image("document-lecture")
            toucher("Annoter", exact: true)
            Thread.sleep(forTimeInterval: 3.5)   // la consigne du premier lancement s'efface
            image("document-outils")
            toucher("Surligner", exact: true)
            image("document-reglages")
            for y in [0.25, 0.3, 0.35, 0.4, 0.45, 0.5] where (app.buttons["Au protocole"].firstMatch.value as? String) == "Rien à envoyer" {
                fenetre.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: y)).press(forDuration: 0.1, thenDragTo: fenetre.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: y)))
                Thread.sleep(forTimeInterval: 0.5)
            }
            image("document-surligne")
            toucher("Plus d’outils", exact: true)
            image("document-plus")
            app.launchArguments.removeAll { $0 == "-essaiProtocole" }
            app.launchEnvironment["AIDES_ESSAI_PDF"] = nil
        }

        autoriser()   // demandée par le système au premier lancement
        if travailSeul { travail(); veilleEtIA(); avecVotreIA(); return }
        if document { leDocument(); return }
        image("accueil")
        etBas("accueil")
        toucher("Bibliothèque", exact: true)
        image("bibliotheque")
        etBas("bibliotheque")
        toucher("Moi", exact: true)
        image("moi")
        etBas("moi")
        toucher("Affichage et alarmes")
        image("moi-affichage")
        toucher("Travail", exact: true)
        image("travail")
        // Apprendre (A2201) : la page, un exercice, sa correction.
        segment("Apprendre")
        image("apprendre")
        toucher("Réviser", exact: true)
        image("apprendre-exercice")
        if !toucher("Vérifier", exact: true) { toucher("Voir le texte", exact: true) }
        image("apprendre-correction")
        toucher("Arrêter", exact: true)
        toucher("Accueil", exact: true)
        toucher("Recherche")
        let champ = app.searchFields.firstMatch
        if champ.waitForExistence(timeout: 4) { champ.tap(); champ.typeText("adrénaline") }
        image("recherche")

        // Anaphylaxie : l'écran d'entrée, un bloc, une décision, la complication, le compte rendu.
        app.terminate()
        app.launch()
        toucher("Anaphylaxie")
        image("anaphylaxie-entree")
        defiler()
        image("anaphylaxie-entree-suite")
        app.terminate()
        app.launch()
        toucher("Anaphylaxie")
        toucher("Démarrer")
        autoriser()
        image("anaphylaxie-bloc")
        toucher("Retirer / arrêter", page: true)
        toucher("Appeler à l", page: true)
        image("anaphylaxie-bloc-coche")
        // « Continuer » n'apparaît qu'une fois toutes les étapes nécessaires cochées.
        for e in ["Adrénaline IM, face", "Allonger, jambes", "O₂ fort débit"] { toucher(e, page: true) }
        toucher("Continuer : ", page: true)
        image("anaphylaxie-decision")
        complication("Bronchospasme")
        image("anaphylaxie-complication")
        finirSession("anaphylaxie")

        veilleEtIA()

        leDocument()

        // L'éditeur d'aide : créer, écrire deux étapes, régler l'une ; puis les critères de l'anaphylaxie.
        app.terminate()
        app.launch()
        toucher("Bibliothèque", exact: true)
        toucher("Créer", exact: true)
        image("creer")
        toucher("Aide cognitive")
        image("editeur-neuve")
        ecrire("Nom de l’aide", "Essai de l’éditeur")
        sansClavier()
        image("editeur-sommaire")
        toucher("Prise en charge")
        ecrire("Étape", "Appeler le renfort\nPoser une voie veineuse")
        sansClavier()
        image("editeur-bloc")
        toucher("Réglages de l’étape", exact: true)
        image("editeur-etape")
        app.terminate()
        app.launch()
        toucher("Anaphylaxie")
        toucher("Plus d’actions")
        toucher("Modifier")
        image("editeur-anaphylaxie")
        toucher("Quand l’utiliser")
        image("editeur-criteres")

        travail()

        // Arrêt cardiaque : la Conduite.
        app.terminate()
        app.launch()
        toucher("Arrêt cardiaque")
        // Une session laissée par le parcours précédent se termine d'abord : l'image attendue est celle d'un départ.
        if app.buttons.matching(NSPredicate(format: "label CONTAINS 'Reprendre l'")).firstMatch.waitForExistence(timeout: 2) {
            toucher("Reprendre l")
            terminer()
            toucher("Fermer", exact: true)
        }
        image("acr-entree")
        toucher("Démarrer", exact: true)
        autoriser()
        image("acr-bloc")
        for e in ["Vérifier conscience", "Alerter, appeler", "Relais du masseur", "RCP immédiate"] { toucher(e, page: true) }
        toucher("Continuer : ", page: true)
        image("acr-decision")
        toucher("Oui — choquable", page: true)
        image("acr-choquable")
        toucher("Vue d’ensemble —")
        for vue in ["Liste", "Page", "Schéma"] {
            segment(vue)
            image("acr-tout-voir-\(vue == "Schéma" ? "schema" : vue.lowercased())")
        }
        segment("Liste")
        toucher("Revenir au bloc", attente: 2)
        toucher("Choc immédiat", page: true)
        toucher("Ouvrir la Conduite")   // sur iPhone ; en trois colonnes, elle est déjà là
        image("acr-conduite")
        toucher("Démarrer", exact: true, attente: 2)
        toucher("Noter — Adrénaline", attente: 2)
        Thread.sleep(forTimeInterval: 5)
        image("acr-conduite-en-cours")
        defiler()
        image("acr-conduite-suite")
        toucher("Aide", exact: true)
        finirSession("acr")
    }
}

/// Comme les essais : toute insécable vaut une espace, un liant (U+2060) peut s'intercaler partout — l'app colle « · »
/// et lie une valeur à son unité (A621, `Markdown.insecable`).
func motifCaptures(_ s: String) -> String {
    s.replacingOccurrences(of: "\u{00A0}", with: " ").replacingOccurrences(of: "\u{202F}", with: " ")
        .replacingOccurrences(of: "\u{2060}", with: "")
        .map { c in c == " " ? "[ \\u00A0\\u202F]" : NSRegularExpression.escapedPattern(for: String(c)) }
        .joined(separator: "\\u2060?")
}

/// Le PDF du film, et la place de ses paragraphes (en points de page, l'origine en haut).
@MainActor struct FeuilleDeFilm {
    static let page = CGSize(width: 500, height: 707)
    static let protocole = "## Avant le départ\n\n- Prévenir le service qui reçoit le patient\n- Vérifier le brancard, l’oxygène et la batterie du moniteur\n- Prendre le dossier et les images\n\n"
        + "## Pendant le trajet\n\n- Garder le patient et le moniteur en vue\n- Dire à voix haute ce qui change"
    let pdf: Data
    let places: [String: CGRect]
    init() {
        var places: [String: CGRect] = [:]
        pdf = UIGraphicsPDFRenderer(bounds: CGRect(origin: .zero, size: Self.page)).pdfData { c in
            var y: CGFloat = 36
            func ecrire(_ t: String, _ corps: CGFloat, gras: Bool = false, gris: Bool = false, apres: CGFloat, nom: String? = nil) {
                let a = NSAttributedString(string: t, attributes: [.font: UIFont(name: gras ? "Helvetica-Bold" : "Helvetica", size: corps)!,
                                                                   .foregroundColor: gris ? UIColor.darkGray : .black])
                let h = a.boundingRect(with: CGSize(width: 428, height: 600), options: .usesLineFragmentOrigin, context: nil).height.rounded(.up)
                let r = CGRect(x: 36, y: y, width: 428, height: h)
                a.draw(with: r, options: .usesLineFragmentOrigin, context: nil)
                if let nom { places[nom] = r }
                y += h + apres
            }
            c.beginPage()
            ecrire("Transfert médicalisé entre hôpitaux", 21, gras: true, apres: 4)
            ecrire("Exemple inventé pour la démonstration, sans valeur médicale", 11, gris: true, apres: 20)
            ecrire("1. Pendant le trajet", 15, gras: true, apres: 10)
            ecrire("La surveillance est notée toutes les dix minutes, et à chaque changement d’état du patient.", 14, apres: 16, nom: "surveillance")
            ecrire("En cas d’aggravation, l’équipe prévient la régulation avant de décider d’un détour.", 14, apres: 16, nom: "aggravation")
            ecrire("Le chauffeur est averti avant chaque geste : la conduite s’adapte au soin, et non l’inverse.", 14, apres: 24)
            ecrire("2. À l’arrivée", 15, gras: true, apres: 10)
            ecrire("La transmission se fait au lit du patient, l’équipe qui reçoit au complet. Elle redit ce qu’elle a compris.", 14, apres: 16)
            ecrire("L’heure d’arrivée, les traitements en cours et les appareils laissés sur place sont écrits dans le dossier.", 14, apres: 24)
            ecrire("3. Après le transfert", 15, gras: true, apres: 10)
            ecrire("Le matériel est nettoyé, rechargé et rangé avant le départ suivant. Ce qui a manqué est signalé le jour même.", 14, apres: 16)
            c.beginPage(); y = 36
            ecrire("4. Organisation du service", 15, gras: true, apres: 10)
            ecrire("Chaque équipe relit ce document une fois par an et propose ses corrections.", 14, apres: 16)
        }
        self.places = places
    }
}
