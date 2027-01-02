import XCTest

/// L'ESSAI DES COMMANDES : chaque commande de l'app est cherchée, touchée, et son EFFET est constaté à l'écran.
/// Une commande absente, cachée ou sans effet fait échouer l'essai, avec une image. À l'inverse des captures
/// (`natif/Captures`), rien n'est toléré ici.
///
/// Les règles de sûreté du mode crise y sont écrites telles que la PWA les tient : un essai rouge est un défaut de
/// l'app, pas de l'essai. `natif/outils/commandes.py` vérifie qu'aucune commande du code n'est oubliée ici.
///
/// Les essais sont rangés par domaine (`Essais*.swift`), une classe par domaine : Xcode ne répartit que des classes entre
/// simulateurs. Cette classe-ci n'en porte aucun, elle porte leurs outils. Aucun essai ne dépend d'un autre.
///
/// Les essais partagent le stockage du simulateur : chacun remet en place ce qu'il a changé, et repart d'une aide
/// sans session (`demarrer`).
@MainActor
class EssaisCommuns: XCTestCase {
    lazy var app = XCUIApplication()
    lazy var accueilSysteme = XCUIApplication(bundleIdentifier: "com.apple.springboard")

    enum Aide {
        static let acr = "Arrêt cardiaque"
        static let ana = "Anaphylaxie"
    }

    /// La clarté moyenne d'une capture, de 0 (noir) à 1 (blanc).
    func luminance(_ s: XCUIScreenshot) -> Double? {
        guard let im = s.image.cgImage else { return nil }
        guard let c = CGContext(data: nil, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpaceCreateDeviceRGB(),
                                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        c.interpolationQuality = .medium
        c.draw(im, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        guard let px = c.data?.assumingMemoryBound(to: UInt8.self) else { return nil }
        return (0.2126 * Double(px[0]) + 0.7152 * Double(px[1]) + 0.0722 * Double(px[2])) / 255
    }

    func auditerLAcces(_ regime: String, _ enPlus: [String], sombre: Bool = false) throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["AUDIT_ACCES"] != nil, "mesure jouée à la demande")
        let avant = XCUIDevice.shared.appearance
        XCUIDevice.shared.appearance = sombre ? .dark : .light
        defer { XCUIDevice.shared.appearance = avant }
        reglagesTenus = enPlus
        defer { reglagesTenus = [] }
        var trouves: [String] = [], manques: [String] = []
        func ecran(_ nom: String, _ chemin: () throws -> Void) {
            // Un écran qu'on n'atteint pas n'empêche pas de mesurer les suivants : il est dit à la fin.
            do {
                try lancer()
                try chemin()
                Thread.sleep(forTimeInterval: 1)   // horloge : l'écran posé, une animation fausse contrastes et cadres
                let vue = app.screenshot()
                // Le réglage du simulateur peut ne pas prendre : une mesure « sombre » d'un écran clair ne vaut rien (A2158).
                if let l = luminance(vue), (l < 0.5) != sombre { manques.append("\(nom) : apparence \(sombre ? "sombre" : "claire") non prise (clarté \(l))") ; return }
                let image = XCTAttachment(screenshot: vue)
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
        ecran("Travail") { try aller("Travail") }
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

    /// Le bloc neuf s'ouvre par son titre, sous la tête : caché sous le fil, on lisait le bloc sans son début.
    var hautDuBlocVisible: Bool {
        // iPad : le haut lu est le bas du compte d'étapes de la colonne voisine, 14 points sous celui de la page (mesuré : 130,5
        // pour un bloc posé à 117, entier à l'écran).
        let haut = cadreDeLaPage().minY - (grandEcran ? 16 : 0)
        return app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Bloc 2, '")).allElementsBoundByIndex
            .contains { $0.exists && !$0.frame.isEmpty && $0.frame.minY >= haut - 4 && $0.frame.minY < haut + 80 }
    }

    // MARK: - Import, export, lecture d'un protocole

    /// Le fichier de l'essai : une aide et un protocole illustré, au format de la PWA. Les identifiants changent à chaque
    /// passage (un fichier venu d'un autre espace en reçoit de neufs, J191) : rien ne se confond avec un passage précédent.
    static func fichierEssai(aide: String, protocole: String) -> String {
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

    // MARK: - Éditeur de protocole

    /// Le texte du protocole ouvert dans l'éditeur, tel qu'il est écrit (témoin des essais, `-temoins`).
    func texteDuProtocole() -> String {
        // Éditeur refermé, le témoin n'existe plus : lire sa valeur ferait échouer l'essai.
        let e = app.descendants(matching: .any)["temoinProtocole"].firstMatch
        return e.exists ? (e.value as? String ?? "") : ""
    }
    /// « ＋ Ajouter », puis un type de bloc de la feuille.
    func ajouterBloc(_ quoi: String) throws {
        try toucher(visible("Ajouter dessous", exact: true) != nil ? "Ajouter dessous" : "Ajouter", exact: true)
        try constater("la feuille « Ajouter » s'ouvre") { self.present("Coller du Markdown") }
        try toucher(quoi, exact: true)
    }
    /// Un texte entier, d'un coup : « Ajouter », « Coller du Markdown ».
    func collerMarkdown(_ texte: String) throws {
        try toucher(visible("Ajouter dessous", exact: true) != nil ? "Ajouter dessous" : "Ajouter", exact: true)
        try toucher("Coller du Markdown", pause: false)
        try ecrire("Texte du protocole, en Markdown", texte)
        try toucher("Utiliser", exact: true)
    }
    /// La liste se lit hors du mode « Annoter » : « Terminé », puis la bulle du pied.
    func listeDesAnnotations() throws {
        try toucher("Terminé", exact: true)
        try toucher("Liste des annotations", pause: false)
    }
    /// Un outil rangé dans « ⋯ », à un ou deux niveaux.
    func outil(_ mots: String...) throws {
        try toucher("Plus d’outils", exact: true)
        for m in mots { try entree(m, exact: m != "Validé le") }
    }
    /// D'une annotation posée ou choisie, on revient aux outils.
    func revenirAuxOutils() throws {
        for m in ["Revenir aux outils"] where app.buttons[m].firstMatch.waitForExistence(timeout: 1.5) {
            Thread.sleep(forTimeInterval: 0.7)
            try toucher(m, exact: true)
            return
        }
    }
    /// « Choisir » en main : touche la page jusqu'à ce qu'un paragraphe soit pris.
    func toucherUnParagraphe() {
        let w = app.windows.firstMatch, x = grandEcran && w.frame.width > w.frame.height ? 0.14 : 0.3
        for y in [0.25, 0.3, 0.35, 0.22, 0.4, 0.45, 0.5, 0.55] {
            w.coordinate(withNormalizedOffset: CGVector(dx: x, dy: y)).tap()
            if app.buttons["Copier"].firstMatch.waitForExistence(timeout: 1.5) { return }
        }
    }
    /// La feuille de partage du système se ferme par sa croix, sinon d'un balayage.
    func fermerLePartage() throws {
        let croix = app.buttons["header.closeButton"].firstMatch
        if croix.waitForExistence(timeout: 6), croix.isHittable { croix.tap() }
        else { app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.08)).tap() }
        try constater("le partage est refermé") { !croix.exists }
    }
    func glisserSurLaPage(_ a: CGVector, _ b: CGVector) {
        let w = app.windows.firstMatch
        w.coordinate(withNormalizedOffset: a).press(forDuration: 0.1, thenDragTo: w.coordinate(withNormalizedOffset: b))
        Thread.sleep(forTimeInterval: 0.6)
    }
    func toucherLaPage(_ a: CGVector) {
        app.windows.firstMatch.coordinate(withNormalizedOffset: a).tap()
        Thread.sleep(forTimeInterval: 0.8)
    }

    func marquerVital(lancement: [String]) throws {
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

    // MARK: - Outils

    /// Le bouton de CETTE rangée : une tâche laissée par un essai interrompu porte les mêmes boutons.
    func toucherDansLaRangee(_ bouton: String, de texte: String) throws {
        let y = try commande(texte).frame.midY
        guard let b = app.buttons.matching(egal(bouton)).allElementsBoundByIndex.filter(\.isHittable)
            .min(by: { abs($0.frame.midY - y) < abs($1.frame.midY - y) }) else { throw echec("« \(bouton) » manque dans la rangée") }
        b.tap()
        Thread.sleep(forTimeInterval: 1)
    }

    static let premierBloc = ["Vérifier conscience", "Alerter, appeler", "Relais du masseur", "RCP immédiate"]

    struct Echec: Error, CustomStringConvertible { let description: String }

    func echec(_ quoi: String) -> Echec {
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
    func contient(_ mot: String) -> NSPredicate {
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
            .replacingOccurrences(of: "\u{2060}", with: "").replacingOccurrences(of: "\u{200B}", with: "")   // U+200B : `adresseSecable`
    }
    /// Toujours ACCOMPAGNÉ de la comparaison littérale (CONTAINS, ==) : sous XCTest, MATCHES manquait « ＋ Rangée »
    /// (« ＋ » pleine chasse suivi d'un caractère, prouvé sur le Mac) — le littéral rattrape ce que le motif rate.
    static func motif(_ s: String) -> String {
        normaliser(s).map { c in c == " " ? "[ \\u00A0\\u202F]" : NSRegularExpression.escapedPattern(for: String(c)) }
            .joined(separator: "[\\u2060\\u200B]?")
    }
    /// `label` contient `mot` (aux espaces et liants près).
    static func labelContient(_ mot: String) -> NSPredicate {
        NSPredicate(format: "label CONTAINS %@ OR label MATCHES %@", mot, "(?s).*" + motif(mot) + ".*")
    }
    /// Une touche faite d'une icône et d'un mot se dit parfois « icône, mot ».
    func egal(_ mot: String) -> NSPredicate {
        let m = Self.motif(mot)
        return NSPredicate(format: "label == %@ OR label == %@ OR label ENDSWITH %@ OR label MATCHES %@ OR label MATCHES %@ OR label MATCHES %@",
                           mot, mot.uppercased(), ", " + mot, "(?s)" + m, "(?s)" + Self.motif(mot.uppercased()), "(?s).*, " + m)
    }

    /// Un iPad couché montre trois colonnes : le parcours, le bloc, la Conduite.
    var grandEcran: Bool { UIDevice.current.userInterfaceIdiom == .pad }
    static let largeurParcours: CGFloat = 290, largeurConduite: CGFloat = 350
    /// Les gestes suivants visent la colonne de la Conduite.
    var colonne = false
    var enSession: Bool { app.buttons.matching(contient("Horodater")).firstMatch.isHittable }

    /// Sur iPhone, la ligne du panneau ; en trois colonnes, la Conduite est déjà là.
    func ouvrirConduite() throws {
        if grandEcran {
            guard present("Conduite") else { throw echec("la colonne « Conduite » manque") }
            colonne = true
        } else {
            try toucher("Ouvrir la Conduite")
        }
    }

    func fermerConduite() throws {
        if colonne { colonne = false } else { try toucher("Replier la Conduite") }
    }

    /// La colonne du parcours cite tous les blocs : elle ne prouve pas que l'un d'eux est ouvert.
    func present(_ mot: String) -> Bool {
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
    func cadreDeLaPage() -> CGRect {
        let touches = app.buttons.matching(contient("Horodater")).firstMatch
        // Le compte des étapes ferme le fil ; en trois colonnes, il est en tête du parcours.
        let fil = app.staticTexts.matching(NSPredicate(format: "label MATCHES %@", "[0-9]+ étapes faites sur [0-9]+")).firstMatch
        let haut = fil.exists && !fil.frame.isEmpty ? fil.frame.maxY : 0
        let bas = touches.exists && !touches.frame.isEmpty ? touches.frame.minY - 12 : 10_000
        // iPhone, panneau replié : il commence une centaine de points au-dessus de ses touches.
        if let p = pageDuTelephone() { return CGRect(x: 0, y: p.haut, width: 10_000, height: p.bas - p.haut) }
        guard grandEcran, touches.isHittable, app.frame.width >= 1000 else { return CGRect(x: 0, y: haut, width: 10_000, height: bas - haut) }
        let droite = app.frame.width - Self.largeurConduite
        return colonne ? CGRect(x: droite, y: haut, width: Self.largeurConduite, height: bas - haut)
                       : CGRect(x: Self.largeurParcours, y: haut, width: droite - Self.largeurParcours, height: bas - haut)
    }

    /// iPhone en session, Conduite repliée : la page va du bas de la tête (le fil ; l'avertissement d'alarme est dans l'en-tête)
    /// au haut du panneau. Nil partout ailleurs (Conduite dépliée, iPad, hors session) : l'ancien calcul reste.
    func pageDuTelephone() -> (haut: CGFloat, bas: CGFloat)? {
        guard !grandEcran, let vus = lecture(), !vus.contains(where: { $0.type == .button && $0.label == "Replier la Conduite" }),
              let panneau = vus.last(where: { $0.type == .other && $0.label == "Conduite" && !$0.frame.isEmpty }),
              let fil = vus.first(where: { $0.type == .staticText && $0.label.range(of: "^[0-9]+ étapes? faites? sur [0-9]+$", options: .regularExpression) != nil && !$0.frame.isEmpty })
        else { return nil }
        // Les cases du fil sont plus hautes que son compte : « Suite : Bloc 2 » passait pour coupée par le bord de la page.
        let cases = vus.filter { $0.type == .button && ($0.label.hasPrefix("Suite") || $0.label.hasPrefix("Ici : ")) && $0.frame.minY < fil.frame.midY && $0.frame.maxY > fil.frame.midY }
        let haut = ([fil.frame.maxY + 4] + cases.map(\.frame.maxY)).max()!
        return panneau.frame.minY > haut ? (haut, panneau.frame.minY) : nil
    }

    /// Un élément à cheval sur le bord de la page (sous la tête ou derrière le panneau) n'est pas « visible » : XCTest le dit
    /// touchable pour quelques points, et le geste se perd (31/12 : « Continuer » montrait 5 points sur 56, sous le bandeau).
    /// Un élément plus haut que la page, ou l'écran couvert par une feuille : la règle d'avant.
    func entierDansLaPage(_ f: CGRect) -> Bool {
        guard let p = pageDuTelephone(), f.height < p.bas - p.haut else { return true }
        let coupe = (f.minY < p.haut - 1 && f.maxY > p.haut + 1) || (f.minY < p.bas - 1 && f.maxY > p.bas + 1)
        return !coupe || !app.buttons.matching(contient("Horodater")).firstMatch.isHittable
    }

    /// Le quai : la bande de « Horodater ». Le parcours, à gauche, cite les mêmes complications.
    func cadreDuQuai() -> CGRect {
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
    /// `TEST_RUNNER_ESSAIS_RAPIDES=1` l'active partout, avec l'attente de l'effet (`apresLeGeste`) : la même série, jouée avec
    /// et sans, dit si les résultats sont les mêmes AVANT d'en faire la règle.
    /// MESURÉ LE 02/01 (série entière, iPhone et iPad) : 11 à 13 % de gagné, et 7 rouges sur 9 que la voie d'avant rend verts.
    /// Il reste donc un accélérateur pour chercher ; une version se juge toujours sans lui.
    static let toutRapide = ProcessInfo.processInfo.environment["ESSAIS_RAPIDES"] == "1"
    var rapide = EssaisCommuns.toutRapide
    /// L'écran avant le geste (`apresLeGeste`).
    var empreinteAvant: Int?
    /// `-essaiMinuteursCourts` à chaque lancement de l'essai : les minuteurs de l'ACR d'exemple durent 20 s au plus.
    var minuteursCourts = false
    /// Ajoutés à CHAQUE lancement de l'essai : `demarrer` relance l'app, et perdait le grand texte de l'audit d'accessibilité.
    var reglagesTenus: [String] = []

    struct Vu {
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
    static let defileurs: Set<XCUIElement.ElementType> = [.scrollView, .table, .collectionView]

    /// L'arbre entier en une lecture, à plat, dans l'ordre du parcours. `nil` si la photographie échoue.
    func lecture() -> [Vu]? {
        let racine: XCUIElementSnapshot
        do { racine = try app.snapshot() } catch { print("ESSAIS · écran illisible : \(error.localizedDescription)"); return nil }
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

    /// Ce que l'écran montre, sans ses chiffres : un minuteur qui tourne n'est pas l'effet d'un geste.
    func empreinte() -> Int? {
        guard let vus = lecture() else { return nil }
        var h = Hasher()
        for v in vus where !v.label.contains(where: \.isNumber) {
            h.combine(v.type.rawValue); h.combine(v.label); h.combine(v.enabled)
            h.combine(Int(v.frame.minX)); h.combine(Int(v.frame.minY))
        }
        return h.finalize()
    }
    func avantLeGeste() { empreinteAvant = Self.toutRapide ? empreinte() : nil }
    /// Après un geste dont l'effet n'est pas constaté aussitôt : au plus `duree`, la durée fixe d'avant. En série rapide, on
    /// rend la main dès que l'écran a changé PUIS cessé de bouger ; un geste sans effet attend toute la durée, comme avant.
    func apresLeGeste(_ duree: TimeInterval) {
        guard Self.toutRapide, let avant = empreinteAvant else { Thread.sleep(forTimeInterval: duree); return }
        let fin = Date.now.addingTimeInterval(duree)
        var derniere: Int?
        while Date.now < fin {
            let e = empreinte()
            if let e, e != avant, e == derniere { return }
            derniere = e
            Thread.sleep(forTimeInterval: 0.05)
        }
    }

    /// `contient`, en Swift.
    static func vuContient(_ label: String, _ mot: String) -> Bool {
        guard !label.isEmpty else { return false }
        let l = normaliser(label), m = normaliser(mot)
        guard l.contains(m) || l.contains(m.uppercased()) else { return false }
        return !(mot == Aide.ana || mot == Aide.acr) || !label.contains("(copie)")
    }

    /// `egal`, en Swift.
    static func vuEgal(_ label: String, _ mot: String) -> Bool {
        guard !label.isEmpty else { return false }
        let l = normaliser(label), m = normaliser(mot)
        return l == m || l == m.uppercased() || l.hasSuffix(", " + m) || l.hasSuffix(", " + m.uppercased())
    }

    /// L'élément vivant d'une entrée de la photographie : même nature, même libellé littéral, même cadre.
    func element(_ v: Vu) -> XCUIElement? {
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
    func visibleRapide(_ mot: String, exact: Bool, page: CGRect, quai: Bool = false) -> XCUIElement? {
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
            guard !v.frame.isEmpty, v.montre, page.contains(c), ecran.contains(c), let e = element(v), e.isHittable, quai || entierDansLaPage(v.frame) else { continue }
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
    func montre(_ e: XCUIElement) -> Bool {
        guard grandEcran, let vus = lecture() else { return true }
        let f = e.frame, t = e.elementType, l = e.label
        return vus.first { $0.type == t && $0.label == l && $0.frame == f }?.montre ?? true
    }

    func visible(_ mot: String, exact: Bool = false, quai: Bool = false, dansLaPage: Bool = false, voieLente: Bool = false) -> XCUIElement? {
        let page = quai ? cadreDuQuai() : (dansLaPage ? cadreDeLaPage() : .infinite)
        if rapide && !voieLente { return visibleRapide(mot, exact: exact, page: page, quai: quai) }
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
                && app.frame.contains(CGPoint(x: e.frame.midX, y: e.frame.midY)) && e.isHittable && montre(e) && (quai || entierDansLaPage(e.frame)) { return e }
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
    func presser(_ e: XCUIElement) {
        if e.isHittable { e.tap() } else { e.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap() }
    }

    /// Les rangées du sommaire de l'éditeur d'aide (`ZoneEditeur`, puis ses commandes).
    static let duSommaire = ["Identité", "Quand l’utiliser", "À ne pas oublier", "À tout moment", "Minuteurs et compteurs", "Repères", "Images et références",
                                     "Prise en charge", "Ajouter un bloc", "Essayer", "Relecture", "Versions précédentes", "Dupliquer", "Faire relire par l’IA…", "Mettre à la corbeille"]
    static let natures: [XCUIElement.ElementType] = [.button, .switch, .menuItem, .cell, .staticText, .other]

    /// La commande, visible et touchable ; on fait défiler la page pour l'atteindre, dans les deux sens. Sinon : échec.
    @discardableResult
    func commande(_ mot: String, exact: Bool = false, quai: Bool = false, dansLaPage: Bool = false) throws -> XCUIElement {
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
            // À cheval sur le panneau : un glisser entier le faisait passer sous la tête, puis revenir au même endroit. On le
            // remonte d'abord d'un peu plus que sa hauteur.
            if horsDeVue == nil, let p = pageDuTelephone(), dansLArbre.exists, case let f = dansLArbre.frame, f.minY < p.bas, f.maxY > p.bas, app.frame.height > 0 {
                let de = (p.haut + p.bas) / 2 / app.frame.height
                app.coordinate(withNormalizedOffset: CGVector(dx: x, dy: de))
                    .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: x, dy: de - (f.maxY - p.bas + 40) / app.frame.height)),
                           withVelocity: .slow, thenHoldForDuration: 0.2)
                Thread.sleep(forTimeInterval: 0.6)
                if let e = visible(mot, exact: exact, dansLaPage: dansLaPage) { return e }
            }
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
    func toucher(_ mot: String, exact: Bool = false, quai: Bool = false, pause: Bool = true) throws {
        // Dans une session, ce qui n'est pas au quai se touche dans la page, au-dessus de lui.
        let page = enSession && !quai && Self.estDansLaPage(mot)
        let e = try commande(mot, exact: exact, quai: quai, dansLaPage: page)
        if pause { avantLeGeste() }
        presser(e)
        if pause { apresLeGeste(0.6) }
    }

    /// Les commandes de la tête, de la capsule et des feuilles ne sont pas « dans la page ».
    /// « Plein écran » (iPad) est au pied de la colonne de la Conduite, à la hauteur du quai.
    static func estDansLaPage(_ mot: String) -> Bool {
        !["Accueil", "Ranger", "Aide", "Ouvrir la Conduite", "Plein écran", "Replier", "Fermer", "Suite", "Tout voir", "Exercice guidé", "Suivant", "Passer", "Quitter", "Vu", "Terminer", "Poursuivre", "Remettre", "Retirer", "Plus", "Garder"].contains { mot.hasPrefix($0) }
    }

    /// Une entrée du menu ouvert. Dans une session, le système la dit « non touchable » bien qu'elle soit devant : on
    /// vise son milieu, et c'est l'effet, constaté ensuite, qui prouve qu'elle répond.
    /// `exact` : un bouton de ce nom exact (la tuile « Récents » d'un protocole dit aussi « Protocole, … », essai iPad).
    func entreeDeMenu(_ mot: String, exact: Bool = false) throws -> XCUIElement {
        // Écarte un conteneur qui porte le même mot ; en très grand texte, une entrée sur trois lignes dépasse 120 pt.
        let haut: CGFloat = app.launchArguments.contains("-UIPreferredContentSizeCategoryName") ? 320 : 120
        let fin = Date.now.addingTimeInterval(6)
        repeat {
            if rapide, let vus = lecture(),
               let v = vus.last(where: { (exact ? $0.type == .button && Self.normaliser($0.label) == Self.normaliser(mot) : Self.vuContient($0.label, mot))
                   && !$0.frame.isEmpty && $0.frame.height < haut }),
               let e = element(v) { return e }
            let e = app.descendants(matching: .any).matching(exact ? NSPredicate(format: "(label == %@ OR label MATCHES %@) AND elementType == %d", mot, "(?s)" + Self.motif(mot), XCUIElement.ElementType.button.rawValue) : contient(mot)).allElementsBoundByIndex.last { $0.exists && !$0.frame.isEmpty && $0.frame.height < haut }
            if let e { return e }
            Thread.sleep(forTimeInterval: 0.3)
        } while Date.now < fin
        throw echec("entrée de menu introuvable : « \(mot) »")
    }

    func entree(_ mot: String, exact: Bool = false) throws {
        let e = try entreeDeMenu(mot, exact: exact)
        avantLeGeste()
        e.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        apresLeGeste(1)
    }

    /// L'échelle du Schéma, « 43 % ».
    /// L'échelle de la Page ou du Schéma : la valeur du bouton qui ajuste à la largeur.
    func echelle() -> String { app.buttons["Largeur"].firstMatch.exists ? (app.buttons["Largeur"].firstMatch.value as? String ?? "") : "" }

    /// Une fenêtre dont le bas est tenu par un bouton (`pied`) : on remonte la page jusqu'à ce que `mot` soit au-dessus de
    /// lui. Dessous, il est « touchable » pour l'outil et couvert pour le doigt. Le glisser part de la fenêtre, pas de l'écran.
    func degager(_ mot: String, duPied pied: String) throws {
        let b = app.buttons[pied].firstMatch
        guard b.waitForExistence(timeout: 6) else { throw echec("le bas de la fenêtre manque : « \(pied) »") }
        let fin = Date.now.addingTimeInterval(40)
        repeat {
            let haut = b.frame.minY - 24   // le fond du pied déborde un peu au-dessus du bouton
            if app.descendants(matching: .any).matching(contient(mot)).allElementsBoundByIndex.contains(where: { !$0.frame.isEmpty && $0.frame.height < 200 && $0.frame.maxY <= haut }) { return }
            let de = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: b.frame.midX, dy: haut - 12))
            de.press(forDuration: 0.05, thenDragTo: de.withOffset(CGVector(dx: 0, dy: -160)))
            Thread.sleep(forTimeInterval: 0.6)
        } while Date.now < fin
        throw echec("resté sous le bas de la fenêtre : « \(mot) »")
    }

    @discardableResult
    func amener(_ mot: String, exact: Bool = false) throws -> XCUIElement { try commande(mot, exact: exact, dansLaPage: true) }

    func constater(_ quoi: String, delai: TimeInterval = 6, _ condition: () -> Bool) throws {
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
    var editeurOuvert: Bool { app.buttons.matching(egal("Enregistrer")).firstMatch.exists }
    var aideOuverte: Bool { present("Quand l’utiliser") }

    func coche(_ mot: String) -> Bool {
        app.buttons.matching(NSCompoundPredicate(andPredicateWithSubpredicates: [contient(mot), NSPredicate(format: "selected == true")])).firstMatch.exists
    }

    /// Le grand temps de la Conduite : le texte « mm:ss » le plus haut.
    func temps() -> String { grandTemps()?.label ?? "" }
    func grandTemps() -> XCUIElement? {
        app.staticTexts.matching(NSPredicate(format: "label MATCHES %@", "[0-9]+:[0-9]{2}")).allElementsBoundByIndex
            .max { $0.frame.height < $1.frame.height }
    }

    /// `garde` : une relance sur les données déjà écrites par l'essai (`-essaiGarde`) ; sinon un appareil neuf.
    func lancer(garde: Bool = false, enPlus: [String] = []) throws {
        XCUIDevice.shared.orientation = UIDevice.current.userInterfaceIdiom == .pad ? .landscapeLeft : .portrait
        // Un appareil neuf à chaque essai (`-essaiNeuf`) : rien n'hérite des essais d'avant.
        app.launchArguments = ["-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR", "-temoins", garde ? "-essaiGarde" : "-essaiNeuf"] + enPlus + reglagesTenus
            + (minuteursCourts ? ["-essaiMinuteursCourts"] : [])
        if surveillance == nil { surveillance = surveillerLaDemande() }
        app.launch()
        // Une activité en direct laissée par l'essai d'avant : iOS relance l'app fraîchement installée avant l'essai, SANS nos
        // arguments (Mac, 31/12 : « Annoter une image » partait dans cet état). Le témoin manque : on relance une fois.
        if !app.descendants(matching: .any)["temoinSession"].firstMatch.waitForExistence(timeout: 10) { app.terminate(); app.launch() }
        autoriser(attente: Self.dejaLancee ? 0 : 5)
        Self.dejaLancee = true
        // Chaque essai part sans les sessions laissées par les autres : leur bande (et leur alarme) prenait la hauteur de
        // la page et la faisait descendre sous le doigt (vidéos iPad et iPhone). Les essais de la bande lancent la leur.
        try terminerLesSessionsHorsEcran()
    }

    /// La demande d'autoriser les notifications vient du système, au premier lancement ; dans la langue du simulateur.
    /// Sur une machine lente, elle paraît plus d'une minute après le lancement, et avalait le toucher en cours : elle est
    /// alors acceptée au passage (`surveillerLaDemande`), et l'essai de l'alarme l'attend.
    static var dejaLancee = false
    static var autorisee = false
    var surveillance: NSObjectProtocol?
    func surveillerLaDemande() -> NSObjectProtocol {
        addUIInterruptionMonitor(withDescription: "autoriser les notifications") { alerte in
            let b = alerte.buttons.matching(NSPredicate(format: "label IN %@", ["Autoriser", "Allow"])).firstMatch
            guard b.exists else { return false }
            b.tap(); Self.autorisee = true
            return true
        }
    }
    func autoriser(attente: TimeInterval) {
        let b = accueilSysteme.buttons.matching(NSPredicate(format: "label IN %@", ["Autoriser", "Allow"])).firstMatch
        if b.exists || (attente > 0 && b.waitForExistence(timeout: attente)) { b.tap(); Self.autorisee = true }
    }

    func aller(_ lieu: String) throws {
        // Sur iPhone, une aide ou un protocole prend la place des onglets : on en sort d'abord, comme à la main.
        for _ in 0..<3 where !grandEcran && visible(lieu, exact: true) == nil { try retour(a: "Accueil") }
        try toucher(lieu, exact: true)
    }

    /// « Créer » vit dans la bibliothèque, où ce qu'on crée se range (A2040).
    func creer(_ quoi: String) throws {
        try aller("Bibliothèque")
        try toucher("Créer", exact: true)
        try entree(quoi, exact: true)
    }

    /// Par l'accueil, où l'app s'ouvre ; l'ouverture depuis la bibliothèque a son propre essai.
    func ouvrir(_ aide: String) throws {
        try lancer()
        try toucher(aide, pause: false)
        try constater("toucher « \(aide) » sur l'accueil ouvre l'aide") { self.aideOuverte }
    }

    /// L'aide ouverte, sans session en cours : celle qui serait restée d'un autre essai est d'abord terminée.
    func ouvrirHorsSession(_ aide: String) throws {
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
    func demarrer(_ aide: String, par porte: String = "Démarrer") throws {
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
    func terminerLesSessionsHorsEcran() throws {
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

    func terminerSiDemande() throws {
        let t = try commande("maintenir 1,2 s")
        t.press(forDuration: 2)
        try constater("la session se termine") { self.present("Compte rendu") }
    }

    func cocherPremierBloc() throws {
        for e in Self.premierBloc where !coche(e) { try toucher(e) }
    }

    func lancerLeCycle() throws {
        try demarrer(Aide.acr)
        try ouvrirConduite()
        try toucher("Démarrer", exact: true, pause: false)
        try constater("le cycle tourne") { self.app.buttons["Pause"].exists }
        try fermerConduite()
    }

    func menu(_ rangee: String, _ entrees: String...) throws {
        try commande(rangee).press(forDuration: 1.2)
        for e in entrees { try toucher(e) }
    }

    func balayer(_ rangee: String, _ action: String) throws {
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

    func nommer(_ nom: String, puis bouton: String) throws {
        let champ = app.alerts.textFields.firstMatch
        guard champ.waitForExistence(timeout: 5) else { throw echec("la fenêtre du nom ne s'ouvre pas") }
        champ.tap()
        if let v = champ.value as? String, v != "Nom" { champ.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: v.count)) }
        champ.typeText(nom)
        app.alerts.buttons[bouton].tap()
    }

    /// Les champs de saisie d'une sorte, par leur texte d'attente ; un champ sur plusieurs lignes est un `textView`.
    func champs(_ attente: String) -> [XCUIElement] {
        let m = "(?s)" + Self.motif(attente)
        return app.descendants(matching: .any).matching(NSPredicate(format: "elementType IN %@ AND (placeholderValue == %@ OR label == %@ OR value == %@ OR label BEGINSWITH %@ OR placeholderValue MATCHES %@ OR label MATCHES %@ OR value MATCHES %@ OR label MATCHES %@)",
            [XCUIElement.ElementType.textField, .textView].map(\.rawValue), attente, attente, attente, attente + " ", m, m, m, m + "[ \\u00A0\\u202F].*")).allElementsBoundByIndex.filter(\.exists)
    }
    /// Un champ (texte ou zone) dont la valeur contient `texte`, quel que soit son libellé ou son invite.
    func champRempli(_ texte: String) -> Bool {
        app.descendants(matching: .any).matching(NSPredicate(format: "elementType IN %@ AND (value CONTAINS %@ OR value MATCHES %@)",
            [XCUIElement.ElementType.textField, .textView].map(\.rawValue), texte, "(?s).*" + Self.motif(texte) + ".*")).firstMatch.exists
    }
    func valeurs(_ attente: String) -> [String] { champs(attente).compactMap { $0.value as? String }.filter { $0 != attente } }

    func tousLesChamps() -> [String] {
        app.descendants(matching: .any).matching(NSPredicate(format: "elementType IN %@", [XCUIElement.ElementType.textField, .textView].map(\.rawValue)))
            .allElementsBoundByIndex.filter(\.exists).compactMap { $0.value as? String }
    }

    func ecrire(_ attente: String, _ texte: String) throws {
        let fin = Date.now.addingTimeInterval(6)
        // Touchable, pas seulement dans l'arbre : la page peut encore glisser en place.
        while !champs(attente).contains(where: \.isHittable), Date.now < fin { Thread.sleep(forTimeInterval: 0.3) }
        let vus = champs(attente)
        // À l'écran mais dit « intouchable » (pavé numérique flottant de l'iPad) : on vise son milieu ; sans le curseur, `typeText` échoue.
        if let c = vus.last(where: \.isHittable) { c.tap() }
        else if let c = vus.last(where: { !$0.frame.isEmpty && app.frame.contains(CGPoint(x: $0.frame.midX, y: $0.frame.midY)) }) {
            c.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        }
        guard let c = vus.last(where: \.isHittable) ?? vus.last else { throw echec("champ introuvable : « \(attente) »") }
        avantLeGeste()
        c.typeText(texte)
        apresLeGeste(0.6)
    }

    /// Valider le champ (Entrée) ferme le clavier ; on attend qu'il soit parti, sinon le glisser qui suit tombe sur ses touches.
    func fermerLeClavier() throws {
        let clavier = app.keyboards.firstMatch
        guard clavier.exists else { return }
        app.typeText("\n")
        try constater("le clavier se ferme") {
            // Une seule lecture : il pouvait partir entre « il existe » et « où est-il ? », et l'essai échouait sur une app saine.
            guard let f = (try? clavier.snapshot())?.frame else { return true }
            return f.isEmpty || f.minY >= self.app.frame.maxY - 1
        }
    }

    /// L'interrupteur, à droite de sa rangée : toucher le mot ne le change pas.
    func basculer(_ mot: String) throws {
        let i = try commande(mot)
        avantLeGeste()
        i.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap()
        apresLeGeste(0.6)
    }

    /// La règle d'un groupe de critères, dite par sa puce.
    func regleDuGroupe() -> XCUIElement? {
        // Le groupe qu'on vient d'ajouter : le dernier de la section.
        app.buttons.matching(identifier: "regleGroupe").allElementsBoundByIndex.last { $0.exists && $0.isHittable }
    }

    /// Le bouton de retour : par son nom, sinon « Précédent » (iPad), sinon le premier de la barre.
    func retour(a page: String) throws {
        let nomme = app.navigationBars.buttons[page].firstMatch
        let b = nomme.waitForExistence(timeout: 3) ? nomme
            : app.navigationBars.buttons.matching(NSPredicate(format: "identifier == 'BackButton' OR label IN {'Précédent', 'Retour'}")).allElementsBoundByIndex.last { $0.isHittable }
            ?? app.navigationBars.buttons.firstMatch
        guard b.exists else { throw echec("aucun bouton de retour") }
        b.tap()
        Thread.sleep(forTimeInterval: 1)
    }

    /// D'une page de Moi à sa liste. Sur une grande fenêtre elle est toujours là, à gauche.
    func retourMoi() throws {
        if visible("Rejoindre une session") == nil { try retour(a: "Moi") }
    }

    /// Du bloc ou de la section d'un éditeur d'aide à son sommaire. Sur une grande fenêtre il est toujours là, à gauche :
    /// « Enregistrer » n'est que dans sa barre.
    func retourSommaire() throws {
        if visible("Enregistrer", exact: true) != nil { return }
        let b = app.navigationBars.buttons.matching(NSPredicate(format: "identifier == 'BackButton' OR label IN {'Précédent', 'Retour'}"))
            .allElementsBoundByIndex.last { $0.isHittable } ?? app.navigationBars.buttons.firstMatch
        guard b.exists else { throw echec("aucun bouton de retour") }
        b.tap()
        try constater("le sommaire revient") { self.visible("Enregistrer", exact: true) != nil }
    }

    func fermerFeuille() {
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.04)).tap()
        Thread.sleep(forTimeInterval: 1)
    }
}
