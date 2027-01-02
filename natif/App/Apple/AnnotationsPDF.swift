import SwiftUI
import PDFKit
import ImageIO
import UniformTypeIdentifiers
import AidesModele
import AidesBibliotheque
#if canImport(UIKit)
import UIKit
import UIKit.UIGestureRecognizerSubclass
typealias VuePlateforme = UIView
typealias CouleurPlateforme = UIColor
#else
import AppKit
typealias VuePlateforme = NSView
typealias CouleurPlateforme = NSColor
#endif

// ANNOTER UN PDF (lot natif 6 bis, A2011) — le calque de la PWA (A1487-A1522) dessiné par l'app native : une vue posée
// sur chaque page par PDFKit (`PDFPageOverlayViewProvider`), en coordonnées de PAGE (celles de PDFKit et de la PWA, points,
// origine en bas à gauche). Le fichier n'est jamais réécrit ; l'état (annotations, tombes, histoire) est celui de la PWA,
// gardé à côté (`Bibliotheque.annotations(de:)`). Le stylet dessine et le doigt défile ; sans stylet, un doigt dessine et deux défilent (A1489, A2140). Jamais en
// session (A1491, règle 11) : la visionneuse ne propose pas « Annoter » quand une session est en cours.

extension PDFSelection {
    /// Le même passage, aux mots entiers (`PassagesPDF.entiers`, A1609) : ni un mot ni une dose coupés.
    func enMotsEntiers() -> PDFSelection { motsEntiers() ?? self }
    /// nil : la page ne le permet pas.
    func motsEntiers() -> PDFSelection? {
        guard let d = pages.first?.document else { return nil }
        let s = PDFSelection(document: d)
        for p in pages {
            let m = (0..<numberOfTextRanges(on: p)).map { range(at: $0, on: p) }
            for r in PassagesPDF.entiers((p.string ?? "") as NSString, m) { if let x = p.selection(for: r) { s.add(x) } }
        }
        // Le texte d'une page et ses rangs ne s'accordent pas toujours : jamais moins que ce qui était choisi.
        let n = { (x: PDFSelection) in (x.string ?? "").filter { !$0.isWhitespace }.count }
        return n(s) >= n(self) ? s : nil
    }
}

// MARK: - Le modèle

/// Ce qu'un document montre du protocole qu'on écrit à côté de lui (A2211).
struct SourcesSurPDF { var passages: [OrigineLigne] = []; var cadre: Provenance? }

@MainActor @Observable
final class AnnotateurPDF {
    enum Outil: String, CaseIterable, Identifiable {
        case sel, hl, pen, txt, note, shp, gom
        var id: String { rawValue }
        /// Les outils qui prennent le doigt (un doigt dessine, deux défilent).
        var dessine: Bool { self != .sel }
    }
    /// Les réglages de chaque outil, gardés d'un document à l'autre le temps de l'app (`ANN_PREF` de la PWA).
    struct Reglages {
        var marque = "hl", trait = "pen", forme = "rect"
        /// Le dernier outil pris dans « ⋯ » : il reste dans la rangée.
        var extra: String?
        var couleurs = ["hl": "jaune", "ul": "rouge", "st": "rouge", "pen": "bleu", "mk": "jaune", "txt": "noir", "note": "jaune", "forme": "rouge"]
        var epaisseurs = ["pen": 1, "mk": 1, "forme": 1]
        var corps = 14
        /// Le doigt annote ; sinon il fait défiler, et seul l'Apple Pencil annote (A1489).
        var auDoigt = true
        /// Un Apple Pencil a déjà touché une page sur cet appareil : on ne change plus `auDoigt` à la place de l'utilisateur.
        var stylet = false
    }
    /// Le stylet et le doigt survivent à l'app fermée, comme dans la PWA. Jamais sous un essai : le suivant annote au doigt.
    private static var gardes: Reglages = {
        var r = Reglages()
        guard !TemoinsEssai.actif else { return r }
        r.stylet = UserDefaults.standard.bool(forKey: "annotStylet")
        r.auDoigt = UserDefaults.standard.object(forKey: "annotAuDoigt") as? Bool ?? true
        return r
    }()
    var reglages = AnnotateurPDF.gardes {
        didSet {
            Self.gardes = reglages
            if !TemoinsEssai.actif, reglages.auDoigt != oldValue.auDoigt || reglages.stylet != oldValue.stylet {
                UserDefaults.standard.set(reglages.stylet, forKey: "annotStylet")
                UserDefaults.standard.set(reglages.auDoigt, forKey: "annotAuDoigt")
            }
            rafraichir()
        }
    }

    let attId: String
    let empreinte: String?
    private let bib: Bibliotheque
    private(set) var etat: EtatAnnotations
    var actif = false { didSet { if actif { visibles = true } else { selection = nil }; rafraichir() } }
    /// Surligner d'abord (sur une image, le stylo) : on lit, on marque.
    var outil: Outil = .hl { didSet { if outil != .sel { selection = nil }; rafraichir() } }
    /// La clé de l'outil en main : la nature qu'il pose, « sel » ou « gom ».
    var enMain: String {
        switch outil { case .sel: "sel"; case .gom: "gom"; default: nature }
    }
    func prendreOutil(_ cle: String) {
        selection = nil
        switch cle {
        case "sel": outil = .sel
        case "hl", "ul", "st": reglages.marque = cle; outil = .hl
        case "pen", "mk": reglages.trait = cle; outil = .pen
        case "note": outil = .note
        case "txt": outil = .txt
        case "gom": outil = .gom
        default: reglages.forme = cle; outil = .shp
        }
        if !["sel", "hl", "pen", "note"].contains(cle) { reglages.extra = cle }
    }
    /// « Montrer les annotations » : la page nue, le temps de la lire. Annoter les remontre.
    var visibles = true { didSet { rafraichir() } }
    /// La nature que pose l'outil choisi, et ses réglages.
    var nature: String {
        switch outil {
        case .hl: reglages.marque; case .pen: reglages.trait; case .shp: reglages.forme
        case .txt: "txt"; default: "note"
        }
    }
    private var cle: String { outil == .shp ? "forme" : nature }
    var couleur: String { get { reglages.couleurs[cle] ?? "jaune" } set { reglages.couleurs[cle] = newValue } }
    var epaisseur: Int { get { reglages.epaisseurs[cle] ?? 1 } set { reglages.epaisseurs[cle] = newValue } }
    var selection: String? { didSet { rafraichir() } }
    /// Le geste en cours, dessiné par-dessus (page, annotation provisoire).
    private(set) var provisoire: (page: Int, x: Annotation)?
    /// Saisies demandées à l'interface.
    var aEcrire: (page: Int, point: CGPoint, ancienne: Annotation?)?
    var noteOuverte: String?
    var annonce: String?
    /// Ce que la palette demande à l'interface.
    enum Demande: Equatable { case photo, tampon(String), signature, nouvelleSignature }
    var demande: Demande?
    /// Ce qu'on vient d'annoter, que « Au protocole » prendrait si on le touchait : une annotation, ou les traits d'un même dessin.
    private var recentes: [String] = []
    var aPrendre: [Annotation] { recentes.compactMap { etat.a[$0] }.filter { $0.del == nil } }
    func oublierLesRecentes() { recentes = [] }
    private func retenir(_ c: [GesteAnnotation.Changement]) {
        guard let x = c.first(where: { $0.b == nil && $0.x != nil && $0.x?.t != "rep" })?.x else { return }
        let D = aPrendre
        // Un dessin se fait en plusieurs traits : le suivant, tout près, en fait partie.
        func pres(_ a: [Double], _ b: [Double]) -> Bool { a[0] - 40 <= b[2] && b[0] - 40 <= a[2] && a[1] - 40 <= b[3] && b[1] - 40 <= a[3] }
        let suite = porteUnDessin(x) && !D.isEmpty && D.allSatisfy { $0.p == x.p && porteUnDessin($0) }
            && D.contains { pres(Annotations.boite($0), Annotations.boite(x)) }
        recentes = suite ? recentes + [x.id] : [x.id]
    }
    /// Le nom du document, pour la source d'un passage.
    @ObservationIgnored var nom = ""
    /// Le numéro de version des dessins : chaque vue de page se redessine quand il change.
    private(set) var version = 0

    /// Le compte connecté (`annBy`) et la bibliothèque du document : ce qu'on pose y va par défaut quand on y écrit.
    let moi: String?
    let lib: String?

    /// Une image de protocole (A2045) : le même calque, sans empreinte ni marquage de texte. Ce qui est « pour l'équipe »
    /// ne se montre que dans la bibliothèque de l'élément ouvert — une image dupliquée garde son identifiant (A1563).
    let surImage: Bool
    /// À côté d'un protocole (A2211) : les passages déjà pris, en crochets dans la marge, et celui qu'on montre, encadré.
    var sources: SourcesSurPDF? { didSet { rafraichir() } }
    /// Un crochet touché : sa ligne dans le protocole.
    @ObservationIgnored var touchePassage: ((OrigineLigne) -> Void)?
    /// Le fichier est-il celui où le passage a été pris ? Sinon sa place ne veut plus rien dire (`srcIci`).
    func memeFichier(_ s: Provenance) -> Bool { s.empreinte == nil || empreinte == nil || s.empreinte == empreinte }
    /// Le document affiché : « Marquer le texte » y cherche les mots.
    @ObservationIgnored weak var pdf: PDFDocument?

    init(attId: String, empreinte: String?, bib: Bibliotheque, moi: String? = nil, image element: Element? = nil, surImage: Bool = false) {
        self.attId = attId; self.empreinte = empreinte; self.bib = bib; self.moi = moi; self.surImage = surImage
        lib = surImage ? element?.commun.bibliotheque : bib.fichiersCites.first { $0.id == attId }?.espaces.compactMap { $0 }.first
        outil = surImage ? .pen : .hl
        etat = bib.annotations(de: attId)
        vuRecu = bib.calquesRecus[attId] ?? 0
    }

    // MARK: la relève (A1504)

    /// Le numéro du calque relu ici : la synchro l'a changé sur le disque quand il diffère (`Bibliotheque.calquesRecus`).
    @ObservationIgnored private var vuRecu = 0
    /// Le nombre de gestes faits ici : la vue les envoie 3 s après le dernier (`annPartSoon`).
    private(set) var gestes = 0
    /// Ce que la synchro a fusionné se montre, jamais sous un geste en cours (`annAppliquer`).
    func relire() {
        guard provisoire == nil, (bib.calquesRecus[attId] ?? 0) != vuRecu else { return }
        recharger()
        if let s = selection, etat.a[s]?.del != nil || etat.a[s] == nil { selection = nil }
        rafraichir()
    }
    /// Avant d'écrire : un calque changé par la synchro est relu d'abord, sans quoi le geste l'écraserait.
    private func recharger() {
        let n = bib.calquesRecus[attId] ?? 0
        guard n != vuRecu else { return }
        etat = bib.annotations(de: attId); vuRecu = n
    }

    // MARK: la portée (A1492-A1494, A1522)

    func droit(_ x: Annotation) -> DroitAnnotation {
        let roles = Dictionary(bib.partagees.map { ($0.id, $0.role.rawValue) }, uniquingKeysWith: { a, _ in a })
        return Annotations.droit(x, moi: moi, role: { roles[$0] })
    }
    /// `annPeutLib` : connecté, document d'une bibliothèque où l'on écrit.
    var peutLib: Bool { moi != nil && lib != nil && bib.peutModifier(lib) }
    /// `annPortee` : la bibliothèque, sauf si l'on a choisi « Pour moi » dans ce document.
    var portee: String? { peutLib && !etat.pourMoi ? lib : nil }
    var nomBibliotheque: String { bib.partagees.first { $0.id == lib }?.nom ?? "la bibliothèque" }
    /// `annScChoisir` : retenu pour ce document, sur cet appareil.
    func choisirPortee(pourMoi: Bool) {
        guard etat.pourMoi != pourMoi else { return }
        etat.pourMoi = pourMoi
        enregistrer()
    }
    /// Le nombre de réponses qu'une note perdrait en changeant de portée (elle renaît sous un autre identifiant).
    func reponsesDetachees(_ id: String) -> Int { max(0, etat.fil(id).count - 1) }
    /// `annScChanger` : l'annotation part d'un espace et naît dans l'autre (une ligne par espace au serveur).
    func changerPortee(_ id: String, pourMoi: Bool) {
        guard let x = etat.a[id], x.del == nil, droit(x).modifier, peutLib else { return }
        let vers: String? = pourMoi ? nil : lib
        guard x.s != vers else { return }
        var n = x
        n.id = Identifiant.nouveau("an"); n.au = nil; n.s = vers; n.by = moi
        faire([.init(id: x.id, b: x, x: nil), .init(id: n.id, b: nil, x: n)])
        selection = n.id
        annonce = vers == nil ? "Annotation gardée pour vous." : "Annotation partagée avec la bibliothèque."
    }

    func rafraichir() { version &+= 1; NotificationCenter.default.post(name: .annotationsChangees, object: self) }

    /// `annIci` : sur une image, ce qui est à une autre bibliothèque ne se montre pas ici.
    private func ici(_ x: Annotation) -> Bool { !surImage || EtatAnnotations.ici(x, image: lib) }
    var vues: [Annotation] { etat.vuesIci(empreinte).filter(ici) }
    func vues(page: Int) -> [Annotation] { vues.filter { $0.p == page && $0.t != "rep" } }
    var ailleurs: Int { etat.ailleurs(empreinte) }
    var peutAnnuler: Bool { !etat.h.isEmpty }
    var peutRetablir: Bool { !etat.r.isEmpty }
    var choisie: Annotation? { selection.flatMap { etat.a[$0] }.flatMap { $0.del == nil ? $0 : nil } }

    // MARK: les gestes

    private func maintenant() -> Double { (Date.now.timeIntervalSince1970 * 1000).rounded() }
    /// `annCommit` : un geste, l'empreinte posée sur ce qui naît, l'histoire, « à envoyer », l'enregistrement.
    func faire(_ c: [GesteAnnotation.Changement]) {
        guard !c.isEmpty else { return }
        recharger()
        var c = c
        if let fp = empreinte { for i in c.indices where c[i].b == nil && c[i].x != nil && c[i].x?.f == nil { c[i].x?.f = fp } }
        let ts = maintenant()
        etat.faire(c, ts: ts)
        etat.sale(GesteAnnotation(t: ts, c: c), ts: ts)
        gestes &+= 1
        retenir(c)
        enregistrer()
    }
    func annuler(_ retablir: Bool = false) {
        recharger()
        let ts = maintenant()
        guard let op = retablir ? etat.retablir(ts: ts) : etat.annuler(ts: ts) else { return }
        etat.sale(op, ts: ts)
        gestes &+= 1
        selection = nil
        enregistrer()
        if let e = op.c.first, let x = e.x ?? e.b {
            annonce = (retablir ? "Rétabli : " : "Annulé : ") + (Annotation.mot[x.t] ?? "annotation")
        }
    }
    private func enregistrer() { bib.enregistrerAnnotations(etat, de: attId); rafraichir() }

    func nouvelle(_ t: String, page: Int) -> Annotation {
        var x = Annotation(id: Identifiant.nouveau("an"), t: t, p: page, c: couleur, w: epaisseur, at: maintenant())
        x.f = empreinte; x.by = moi; x.s = portee
        return x
    }

    /// Les quarts de tour de la page affichée (`/Rotate`, A1517) : ce qui se pose doit se lire droit à l'écran.
    private func quart(_ page: Int) -> Int { (pdf?.page(at: page)?.rotation ?? 0) / 90 }

    /// Le texte du document sélectionné, surligné, souligné ou barré (A1500) : un quadrilatère par ligne.
    @discardableResult
    func marquer(_ t: String, lignes: [(page: Int, rect: CGRect)], passage: String) -> Annotation? {
        var parPage: [Int: [Double]] = [:]
        for l in lignes where l.rect.width > 0.5 {
            let r = l.rect
            parPage[l.page, default: []] += Annotations.coins(r.minX, r.minY, r.maxX, r.maxY, quart: quart(l.page))
        }
        var c: [GesteAnnotation.Changement] = []
        for (p, q) in parPage.sorted(by: { $0.key < $1.key }) {
            var x = nouvelle(t, page: p)
            x.c = reglages.couleurs[t] ?? "jaune"; x.w = 1
            x.q = q.map { (($0 * 100).rounded()) / 100 }
            let qt = passage.trimmingCharacters(in: .whitespacesAndNewlines)
            if !qt.isEmpty { x.qt = String(qt.prefix(PassagesPDF.citationMax)) }
            c.append(.init(id: x.id, b: nil, x: x))
        }
        faire(c)
        return c.first?.x
    }
    // MARK: vers le protocole (A2211)

    func boiteDePage(_ x: Annotation) -> CGRect? { pdf?.page(at: x.p)?.bounds(for: .cropBox) }
    /// La source d'un passage : le fichier, la page, la place de chaque ligne, le texte mot pour mot (`atlPrendre`).
    func source(page: Int, places g: [Double], citation: String?, annotation: String? = nil) -> Provenance? {
        var o: [String: JSON] = ["k": .string("pdf"), "d": .string(attId), "p": .number(Double(page)), "n": .string(nom), "at": .number(maintenant())]
        if let q = citation?.split(whereSeparator: \.isWhitespace).joined(separator: " "), !q.isEmpty { o["q"] = .string(q) }
        if !g.isEmpty, g.count % 8 == 0 { o["g"] = .array(g.prefix(Provenance.placesMax).map { .number($0) }) }
        if let empreinte { o["f"] = .string(empreinte) }
        if let annotation { o["a"] = .string(annotation) }
        return Provenance(.object(o))
    }
    /// Ce qu'une annotation peut porter au protocole : le texte qu'elle marque, ou celui qu'on y a écrit.
    func porteUnTexte(_ x: Annotation) -> Bool {
        !surImage && (x.q != nil || !(x.tx ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
    }
    /// Un texte marqué se RELIT toujours dans la page, aux mots entiers : un surlignage d'avant A1609 pouvait couper une dose, et
    /// le texte gardé est borné. Il ne se relit pas : nil, et rien ne part (`illisible`).
    func passage(_ x: Annotation) -> PassagePret? {
        guard !surImage else { return nil }
        guard let q = x.q else {
            guard let t = x.tx, !t.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
            let g = x.r.map { Annotations.coins($0[0], $0[1], $0[2], $0[3], quart: quart(x.p)) } ?? []
            return source(page: x.p, places: g, citation: nil, annotation: x.id).map { PassagePret(texte: t, source: $0) }
        }
        guard let p = pdf?.page(at: x.p), let d = p.document, q.count >= 8 else { return nil }
        let mots = (p.string ?? "") as NSString
        var place: [NSRange] = []
        for i in stride(from: 0, to: q.count - 7, by: 8) {
            let X = stride(from: i, to: i + 8, by: 2).map { q[$0] }, Y = stride(from: i + 1, to: i + 8, by: 2).map { q[$0] }
            let r = CGRect(x: X.min()!, y: Y.min()!, width: X.max()! - X.min()!, height: Y.max()! - Y.min()!)
            // Un peu en dedans : ni la ligne d'à côté, ni le mot voisin que le bord effleure.
            let debout = quart(x.p) % 2 == 0, long = debout ? r.width : r.height, haut = debout ? r.height : r.width
            let e = min(1.5, long / 4), c = haut / 4
            guard let l = p.selection(for: debout ? r.insetBy(dx: e, dy: c) : r.insetBy(dx: c, dy: e)) else { continue }
            place += (0..<l.numberOfTextRanges(on: p)).map { l.range(at: $0, on: p) }
        }
        guard let R = PassagesPDF.relu(mots, place, x.qt ?? "") else { return nil }
        let sel = PDFSelection(document: d)
        for r in R { if let l = p.selection(for: r) { sel.add(l) } }
        let L = sel.selectionsByLine()
        let t = L.compactMap { $0.string?.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }.joined(separator: "\n")
        // Le texte d'une page et ses rangs ne s'accordent pas toujours : ce qui part dit bien ce qui était surligné.
        guard PassagesPDF.memeTexte(t, x.qt ?? "") else { return nil }
        let g = L.map { $0.bounds(for: p) }.filter { $0.width > 0.5 }.flatMap { r in
            Annotations.coins(r.minX, r.minY, r.maxX, r.maxY, quart: quart(x.p)).map { ($0 * 100).rounded() / 100 }
        }
        return source(page: x.p, places: g, citation: t, annotation: x.id).map { PassagePret(texte: t, source: $0) }
    }
    static let illisible = "△ Le texte sous cette annotation n’a pas pu être relu\u{00A0}: rien n’est parti. Choisissez le passage dans la page."
    /// Un trait, une forme, une photo, un tampon : ce qu'on y voit, pas un texte.
    func porteUnDessin(_ x: Annotation) -> Bool { !surImage && (x.ps != nil || x.g != nil || x.t == "img") }
    /// La zone qu'il entoure, 14 points de marge, la page et lui seul (`piedZone`, `zoneCanvas`).
    func dessinEnImage(_ X: [Annotation]) -> PassagePret? {
        guard !surImage, let x = X.first, let p = pdf?.page(at: x.p) else { return nil }
        let B = X.map { Annotations.boite($0) }
        let T = p.transform(for: .cropBox), b = [B.map { $0[0] }.min()!, B.map { $0[1] }.min()!, B.map { $0[2] }.max()!, B.map { $0[3] }.max()!], feuille = p.bounds(for: .cropBox).applying(T)
        let z = CGRect(x: b[0], y: b[1], width: b[2] - b[0], height: b[3] - b[1]).applying(T).insetBy(dx: -14, dy: -14).intersection(feuille)
        guard !z.isNull, z.width > 1, z.height > 1 else { return nil }
        let k = min(4, 1600 / max(z.width, z.height))
        guard let ctx = CGContext(data: nil, width: Int((z.width * k).rounded(.up)), height: Int((z.height * k).rounded(.up)), bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return nil }
        ctx.setFillColor(CGColor(gray: 1, alpha: 1)); ctx.fill(CGRect(x: 0, y: 0, width: ctx.width, height: ctx.height))
        ctx.scaleBy(x: k, y: k); ctx.translateBy(x: -z.minX, y: -z.minY)
        ctx.saveGState(); p.draw(with: .cropBox, to: ctx); ctx.restoreGState()
        for d in X { DessinAnnotation.dessiner(d, ctx: ctx, vers: T, basEnBas: false) }
        let sortie = NSMutableData()
        guard let cg = ctx.makeImage(), let dest = CGImageDestinationCreateWithData(sortie as CFMutableData, UTType.png.identifier as CFString, 1, nil) else { return nil }
        CGImageDestinationAddImage(dest, cg, nil)
        guard CGImageDestinationFinalize(dest) else { return nil }
        let r = z.applying(T.inverted())
        let g = Annotations.coins(r.minX, r.minY, r.maxX, r.maxY, quart: quart(x.p)).map { ($0 * 100).rounded() / 100 }
        return source(page: x.p, places: g, citation: p.selection(for: r)?.motsEntiers()?.string, annotation: x.id)
            .map { PassagePret(texte: nom + ", page \(x.p + 1)", source: $0, image: sortie as Data) }
    }
    /// Une note à côté de ce qu'on vient de marquer (`annNoteAcote`), dans la page.
    func noteACote(_ x: Annotation) {
        guard let B = boiteDePage(x) else { return }
        let b = Annotations.boite(x), h = Annotation.notePt / 2
        let cx = min(max(b[2] + h + 4, Double(B.minX) + h + 4), Double(B.maxX) - h - 4)
        let cy = min(max(b[3] - h, Double(B.minY) + h + 4), Double(B.maxY) - h - 4)
        var n = nouvelle("note", page: x.p)
        n.c = reglages.couleurs["note"] ?? "jaune"; n.w = 1; n.s = x.s
        n.r = [cx - h, cy - h, cx + h, cy + h].map { ($0 * 100).rounded() / 100 }
        brouillonNote = n; noteOuverte = n.id
    }

    private var depart: [Double]?
    private var origine: Annotation?
    private var poignee: String?
    private var trace: [Double] = []
    private var gommees: [GesteAnnotation.Changement] = []
    private var etaitChoisie = false

    /// Le premier contact, en points de page ; `tol` : la tolérance d'un toucher, en points de page.
    func debut(page: Int, _ pt: [Double], tol: Double) {
        depart = pt; trace = [pt[0], pt[1]]; origine = nil; poignee = nil; gommees = []; etaitChoisie = false
        switch outil {
        case .sel:
            if let x = choisie, x.p == page,
               let h = Annotations.poignees(x, cotes: true).first(where: { hypot($0.x - pt[0], $0.y - pt[1]) <= tol * 1.6 }) {
                origine = x; poignee = h.h; return
            }
            let x = vues(page: page).sorted { $0.at > $1.at }.first { Annotations.touche($0, pt[0], pt[1], tol: tol, plein: true) }
            etaitChoisie = x != nil && x?.id == selection
            selection = x?.id
            origine = x
        case .hl:
            provisoire = passage(page, pt, pt).map { (page, $0) }
        case .pen:
            var x = nouvelle(nature, page: page); x.ps = [[pt[0], pt[1]]]
            provisoire = (page, x)
        case .shp:
            var x = nouvelle(nature, page: page); x.g = [pt[0], pt[1], pt[0], pt[1]]
            provisoire = (page, x)
        case .gom:
            gommer(page: page, pt, tol: tol)
        case .txt, .note:
            break
        }
        rafraichir()
    }
    func quitterLeChoix() { selection = nil }

    func glisse(page: Int, _ pt: [Double], tol: Double, maj: Bool) {
        guard let p0 = depart else { return }
        switch outil {
        case .sel:
            guard let o = origine, o.p == page, droit(o).modifier else { return }
            let y = poignee.map { Annotations.redimensionner(o, $0, pt, maj: maj) } ?? {
                // Une annotation tirée s'arrête au bord de sa page (A1519) : au-delà, plus rien ne la touchait.
                let b = pdf?.page(at: page)?.bounds(for: .cropBox)
                let d = Annotations.resteLa(o, pt[0] - p0[0], pt[1] - p0[1], page: b.map { [Double($0.minX), Double($0.minY), Double($0.maxX), Double($0.maxY)] } ?? [])
                return Annotations.deplacer(o, d[0], d[1])
            }()
            provisoire = (page, y)
        case .hl:
            if hypot(pt[0] - p0[0], pt[1] - p0[1]) > tol / 3 { provisoire = passage(page, p0, pt).map { (page, $0) } }
        case .pen:
            guard var x = provisoire?.x else { return }
            let n = trace.count
            if hypot(pt[0] - trace[n - 2], pt[1] - trace[n - 1]) >= tol / 6 { trace += [pt[0], pt[1]] }
            x.ps = [trace]
            provisoire = (page, x)
        case .shp:
            guard var x = provisoire?.x else { return }
            x.g = maj ? Annotations.contrainte(nature, p0, pt) : [p0[0], p0[1], pt[0], pt[1]]
            provisoire = (page, x)
        case .gom:
            gommer(page: page, pt, tol: tol)
        default: return
        }
        rafraichir()
    }
    func fin(page: Int, _ pt: [Double], tol: Double, maj: Bool) {
        defer { depart = nil; provisoire = nil; rafraichir() }
        guard let p0 = depart else { return }
        let bouge = hypot(pt[0] - p0[0], pt[1] - p0[1]) > tol / 3
        switch outil {
        case .sel:
            if let o = origine, let y = provisoire?.x, bouge, y != o { faire([.init(id: o.id, b: o, x: y)]) }
            else if let o = origine, !bouge, o.t == "note" { noteOuverte = o.id }
            else if let o = origine, !bouge, o.t == "txt", etaitChoisie, poignee == nil, droit(o).modifier { aEcrire = (page, CGPoint(x: pt[0], y: pt[1]), o) }
        case .hl:
            if let x = provisoire?.x { faire([.init(id: x.id, b: nil, x: x)]) }
            else { annonce = "Passez le doigt sur le texte à marquer." }
        case .pen:
            guard var x = provisoire?.x else { return }
            var l = Annotations.simplifier(trace, tol / 8).map { ($0 * 100).rounded() / 100 }
            if x.t == "mk", let d = Annotations.droite(l, tol: tol / 2) { l = d }   // le marqueur redressé au lever (A1496)
            x.ps = [l]
            faire([.init(id: x.id, b: nil, x: x)])
        case .shp:
            guard var x = provisoire?.x, let g = x.g, hypot(g[2] - g[0], g[3] - g[1]) > tol / 2 else { return }
            x.g = g.map { ($0 * 100).rounded() / 100 }
            faire([.init(id: x.id, b: nil, x: x)])
        case .gom:
            faire(gommees); gommees = []
        case .txt:
            if !bouge {
                let x = vues(page: page).first { $0.t == "txt" && droit($0).modifier && Annotations.touche($0, pt[0], pt[1], tol: tol, plein: true) }
                aEcrire = (page, CGPoint(x: pt[0], y: pt[1]), x)
            }
        case .note:
            if !bouge {
                if let n = vues(page: page).first(where: { $0.t == "note" && Annotations.touche($0, pt[0], pt[1], tol: tol, plein: true) }) {
                    noteOuverte = n.id
                } else {
                    var x = nouvelle("note", page: page)
                    let h = Annotation.notePt / 2
                    x.r = [pt[0] - h, pt[1] - h, pt[0] + h, pt[1] + h]
                    brouillonNote = x; noteOuverte = x.id
                }
            }
        }
    }
    /// Les mots entre deux points de la page, un quadrilatère par ligne (`annRunAt`, `annQuads`) : le marquage se cale sur
    /// les mots entiers, jamais sur le trait du doigt.
    private func passage(_ page: Int, _ a: [Double], _ b: [Double]) -> Annotation? {
        guard let p = pdf?.page(at: page) else { return nil }
        let A = CGPoint(x: a[0], y: a[1]), B = CGPoint(x: b[0], y: b[1])
        var sel = PDFSelection(document: p.document ?? PDFDocument())
        for s in [A == B ? nil : p.selection(from: A, to: B), p.selectionForWord(at: A), p.selectionForWord(at: B)] { if let s { sel.add(s) } }
        sel = sel.enMotsEntiers()
        let lignes = sel.selectionsByLine().map { $0.bounds(for: p) }.filter { $0.width > 0.5 && $0.height > 0.5 }
        guard !lignes.isEmpty else { return nil }
        var x = provisoire?.x ?? nouvelle(nature, page: page)
        x.q = lignes.flatMap { r in Annotations.coins(r.minX, r.minY, r.maxX, r.maxY, quart: quart(page)).map { ($0 * 100).rounded() / 100 } }
        let qt = (sel.string ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        x.qt = qt.isEmpty ? nil : String(qt.prefix(PassagesPDF.citationMax))
        return x
    }
    private func gommer(page: Int, _ pt: [Double], tol: Double) {
        for x in vues(page: page) where !gommees.contains(where: { $0.id == x.id }) && x.t != "note"
            && droit(x).supprimer && Annotations.touche(x, pt[0], pt[1], tol: tol) {
            gommees.append(.init(id: x.id, b: x, x: nil))
        }
    }
    /// Ce que la gomme a déjà pris, effacé du dessin pendant le geste.
    func gommee(_ id: String) -> Bool { gommees.contains { $0.id == id } }
    /// Le geste interrompu par le système (`annCancel` de la PWA, sur `pointercancel`) : rien n'est créé, rien n'est gommé.
    func abandonner() {
        depart = nil; provisoire = nil; gommees = []; origine = nil; poignee = nil
        rafraichir()
    }

    // MARK: l'Apple Pencil (A1489, A2140)

    /// Un trait au stylet est en cours : la paume et les doigts posés à côté ne font rien.
    @ObservationIgnored private(set) var auStylet = false
    /// Jamais pendant une session (A1491), ni sur l'image d'une aide : le stylet y fait défiler, comme un doigt.
    @ObservationIgnored var styletPermis = false
    /// Le stylet se pose. La première fois sur cet appareil, le doigt cesse d'annoter et fait défiler (il se rallume dans ⋯).
    /// En lecture, il dessine aussitôt et la rangée d'outils paraît au contact, à la même hauteur : rien ne bouge sous la pointe.
    func poserStylet() {
        abandonner()
        auStylet = true
        if !reglages.stylet {
            var r = reglages
            r.stylet = true; r.auDoigt = false
            reglages = r
            annonce = "Apple Pencil reconnu : il dessine, le doigt fait défiler"
        }
        guard !actif else { return }
        // L'outil d'abord, le mode ensuite, le trait enfin (`GesteStylet`).
        outil = .pen
        actif = true
    }
    /// Il se lève. Un trait interrompu par le système est abandonné, comme au doigt.
    func leverStylet(interrompu: Bool) {
        auStylet = false
        if interrompu { abandonner() }
    }

    func enCours(_ id: String) -> Bool { provisoire?.x.id == id }
    func enCoursSur(page: Int) -> Annotation? { provisoire?.page == page ? provisoire?.x : nil }

    /// Ce que l'on ajoute sans le dessiner : posé au milieu de ce qu'on regarde, puis choisi, prêt à déplacer.
    enum Ajout { case image(String), tampon(String), signature(SignatureTracee) }
    func poser(_ a: Ajout, page: Int, centre c: CGPoint, boite: CGRect) {
        var x: Annotation, w: Double, h: Double
        switch a {
        case .image(let im):
            guard let cg = DessinAnnotation.imageCG(im), cg.width > 0, cg.height > 0 else { return }
            let k = 160 / Double(max(cg.width, cg.height))
            w = Double(cg.width) * k; h = Double(cg.height) * k
            x = nouvelle("img", page: page); x.im = im
        case .tampon(let t):
            guard Annotation.tamponValide(t) else { return }
            h = 28; w = max(60, Double(t.count) * h * 0.42 + 20)
            x = nouvelle("stp", page: page); x.tx = t; x.c = t == "À revoir" ? "rouge" : "noir"
        case .signature(let s):
            w = 160; h = s.h * w / s.w
            x = nouvelle("pen", page: page); x.c = "noir"; x.w = 1; x.sg = true
        }
        // Sur la page, une annotation droite à l'écran est couchée quand la page est tournée d'un quart.
        let q = quart(page), W = q % 2 == 0 ? w : h, H = q % 2 == 0 ? h : w
        let gx = min(max(Double(c.x) - W / 2, boite.minX + 4), max(boite.minX + 4, boite.maxX - W - 4))
        let gy = min(max(Double(c.y) - H / 2, boite.minY + 4), max(boite.minY + 4, boite.maxY - H - 4))
        let r = [gx, gy, gx + W, gy + H]
        if case .signature(let s) = a {
            let o = Annotations.hautGauche(r, quart: q)
            x.ps = s.traits(x: 0, y: 0, largeur: w).map { l in
                Annotations.tour(l, 4 - q).enumerated().map { (($1 + ($0 % 2 == 0 ? o[0] : o[1])) * 100).rounded() / 100 }
            }
        } else { x.r = r.map { ($0 * 100).rounded() / 100 } }
        faire([.init(id: x.id, b: nil, x: x)])
        outil = .sel; selection = x.id
    }

    // MARK: texte, note, sélection

    /// Le texte écrit sur la page (`txt`) : posé, modifié, ou vidé (retiré).
    func ecrire(_ texte: String, page: Int, point: CGPoint, ancienne: Annotation?) {
        let t = String(texte.prefix(2000)), vide = t.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        if let a = ancienne {
            if vide { faire([.init(id: a.id, b: a, x: nil)]); return }
            var y = a; y.tx = t; let q = quart(a.p), o = a.r.map { Annotations.hautGauche($0, quart: q) } ?? [Double(point.x), Double(point.y)]
            y.r = Self.boiteTexte(t, x: o[0], haut: o[1], corps: a.corps, quart: q)
            if y != a { faire([.init(id: a.id, b: a, x: y)]) }
            return
        }
        guard !vide else { return }
        var x = nouvelle("txt", page: page)
        x.tx = t; x.pt = reglages.corps; x.w = Annotation.cran(reglages.corps)
        x.r = Self.boiteTexte(t, x: Double(point.x), haut: Double(point.y), corps: reglages.corps, quart: quart(page))
        faire([.init(id: x.id, b: nil, x: x)])
    }
    /// La boîte d'un texte, en points de page : une largeur estimée au corps, une ligne par ligne écrite.
    static func boiteTexte(_ t: String, x: Double, haut: Double, corps: Int, quart q: Int) -> [Double] {
        let lignes = t.split(separator: "\n", omittingEmptySubsequences: false)
        let larg = Double(lignes.map(\.count).max() ?? 1) * Double(corps) * 0.56 + 4
        let h = Double(lignes.count) * Double(corps) * 1.25 + 2
        return Annotations.boiteDroite(x, haut, larg, h, quart: q)
    }

    var brouillonNote: Annotation?
    /// Les réponses commencées, par fil : un « Terminé » ou un balayage ne les perd pas (`_ntEb`, A1520 — U11).
    /// Gardées sur l'appareil (A1545, A2083) : elles ne vivaient qu'en mémoire, l'app fermée par iOS les perdait.
    func ebauche(_ id: String) -> String? { bib.texteCommence("a:" + id) }
    func garderEbauche(_ id: String, _ v: String?) { bib.garderTexte("a:" + id, v, ent: "annotation") }
    /// La feuille de la note se ferme : le brouillon d'une note jamais écrite part avec elle (jamais à l'ouverture).
    func fermerNote() {
        if let b = brouillonNote, b.id == noteOuverte { brouillonNote = nil }
        noteOuverte = nil
    }
    func note(_ id: String) -> Annotation? { brouillonNote?.id == id ? brouillonNote : etat.a[id] }
    func fil(_ id: String) -> [Annotation] { etat.fil(id) }
    /// Écrire une note (la première fois, elle naît) ou une réponse (A1497 ; « pour moi », on se répond à soi-même, A1509).
    func ecrireNote(_ id: String, texte: String) {
        let t = String(texte.prefix(2000))
        guard !t.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        if var n = brouillonNote, n.id == id {
            n.tx = t; brouillonNote = nil
            faire([.init(id: n.id, b: nil, x: n)])
        } else if let n = etat.a[id], n.del == nil {
            var r = nouvelle("rep", page: n.p); r.pa = n.id; r.tx = t; r.s = n.s
            faire([.init(id: r.id, b: nil, x: r)])
        }
    }
    func modifierTexte(_ id: String, _ texte: String) {
        guard let a = etat.a[id], a.del == nil, a.tx != texte, droit(a).modifier else { return }
        let t = String(texte.prefix(2000))
        if t.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { supprimer(id); return }
        var y = a; y.tx = t
        faire([.init(id: a.id, b: a, x: y)])
    }
    func supprimer(_ id: String) {
        guard let x = etat.a[id], x.del == nil, droit(x).supprimer else { return }
        var c: [GesteAnnotation.Changement] = [.init(id: x.id, b: x, x: nil)]
        if x.t == "note" { c += etat.fil(x.id).dropFirst().map { .init(id: $0.id, b: $0, x: nil) } }
        if selection == id { selection = nil }
        faire(c)
        annonce = "Annotation supprimée\u{00A0}· ↶ pour la rendre"
    }
    /// Dupliquer (A1509, ⌘D) : décalée de 12 points, dans la page.
    func dupliquer(_ id: String, page boite: CGRect?) {
        guard let x = etat.a[id], x.del == nil, x.t != "rep" else { return }
        var (dx, dy) = (12.0, -12.0)
        if let p = boite {
            let b = Annotations.boite(x)
            if b[2] + dx > p.maxX { dx = -12 }
            if b[1] + dy < p.minY { dy = 12 }
        }
        var n = Annotations.deplacer(x, dx, dy)
        n.id = Identifiant.nouveau("an"); n.at = maintenant(); n.by = moi; n.au = nil; n.del = nil; n.s = portee
        faire([.init(id: n.id, b: nil, x: n)])
        selection = n.id
    }
    func recolorer(_ id: String, _ c: String) {
        guard let x = etat.a[id], x.del == nil, x.c != c, droit(x).modifier else { return }
        var y = x; y.c = c
        faire([.init(id: x.id, b: x, x: y)])
    }
    func changerEpaisseur(_ id: String, _ w: Int) {
        guard let x = etat.a[id], x.del == nil, x.ps != nil || x.g != nil, x.w != w, droit(x).modifier else { return }
        var y = x; y.w = w
        faire([.init(id: x.id, b: x, x: y)])
    }
    func changerCorps(_ id: String, _ pt: Int) {
        guard let x = etat.a[id], x.del == nil, x.t == "txt", x.corps != pt, let tx = x.tx, let r = x.r, droit(x).modifier else { return }
        var y = x; y.pt = pt; y.w = Annotation.cran(pt); let q = quart(x.p), o = Annotations.hautGauche(r, quart: q)
        y.r = Self.boiteTexte(tx, x: o[0], haut: o[1], corps: pt, quart: q)
        faire([.init(id: x.id, b: x, x: y)])
    }
    func liste(_ f: EtatAnnotations.Filtre) -> [EtatAnnotations.Rangee] { etat.liste(f, moi: moi, fp: empreinte).filter { ici($0.x) } }
    /// « vous », ce qui précède l'arobase, ou « un membre » (`annQui`).
    func qui(_ x: Annotation) -> String {
        if x.by == nil || x.by == "" || x.by == moi { return "vous" }
        let a = (x.au ?? "").split(separator: "@", omittingEmptySubsequences: false).first.map(String.init) ?? ""
        return a.isEmpty ? "un membre" : a
    }
}

extension Notification.Name {
    static let annotationsChangees = Notification.Name("ac.annotationsChangees")
    /// La visionneuse d'une image se ferme : la page qui la porte relit son calque (`object` : l'identifiant de l'image).
    static let annotationsFermees = Notification.Name("ac.annotationsFermees")
}

// MARK: - Le dessin (vue de page et PDF téléchargé : un seul code)

enum DessinAnnotation {
    static func couleur(_ c: String, alpha: CGFloat = 1) -> CGColor {
        let h = Annotation.hex(c).dropFirst()
        let v = UInt32(h, radix: 16) ?? 0
        return CGColor(srgbRed: CGFloat((v >> 16) & 255) / 255, green: CGFloat((v >> 8) & 255) / 255, blue: CGFloat(v & 255) / 255, alpha: alpha)
    }
    /// Dessine une annotation dans `ctx`. `vers` : du point de page au point du contexte ; `basEnBas` : le contexte a
    /// son axe y vers le bas (une vue d'iPhone), il faut redresser le texte et les images.
    static func dessiner(_ x: Annotation, ctx: CGContext, vers T: CGAffineTransform, basEnBas: Bool, choisie: Bool = false) {
        let k = hypot(T.a, T.b)
        func pt(_ a: Double, _ b: Double) -> CGPoint { CGPoint(x: a, y: b).applying(T) }
        func rect(_ r: [Double]) -> CGRect {
            let p = pt(r[0], r[1]), q = pt(r[2], r[3])
            return CGRect(x: min(p.x, q.x), y: min(p.y, q.y), width: abs(q.x - p.x), height: abs(q.y - p.y))
        }
        ctx.saveGState(); defer { ctx.restoreGState() }
        ctx.setLineCap(.round); ctx.setLineJoin(.round)
        switch x.t {
        case "hl", "ul", "st":
            guard let q = x.q else { break }
            for i in stride(from: 0, to: q.count - 7, by: 8) {
                let hg = pt(q[i], q[i + 1]), hd = pt(q[i + 2], q[i + 3]), bg = pt(q[i + 4], q[i + 5]), bd = pt(q[i + 6], q[i + 7])
                if x.t == "hl" {
                    ctx.setFillColor(couleur(x.c, alpha: 0.38))
                    ctx.setBlendMode(.multiply)
                    ctx.beginPath(); ctx.move(to: hg); ctx.addLine(to: hd); ctx.addLine(to: bd); ctx.addLine(to: bg); ctx.closePath(); ctx.fillPath()
                    ctx.setBlendMode(.normal)
                } else {
                    let h = hypot(hg.x - bg.x, hg.y - bg.y), f: CGFloat = x.t == "ul" ? 0.08 : 0.5
                    let a = CGPoint(x: bg.x + (hg.x - bg.x) * f, y: bg.y + (hg.y - bg.y) * f), b = CGPoint(x: bd.x + (hd.x - bd.x) * f, y: bd.y + (hd.y - bd.y) * f)
                    ctx.setStrokeColor(couleur(x.c)); ctx.setLineWidth(max(1, h * 0.08)); ctx.setLineCap(.butt)
                    ctx.strokeLineSegments(between: [a, b])
                }
            }
        case "pen", "mk":
            guard let ps = x.ps else { break }
            ctx.setStrokeColor(couleur(x.c, alpha: x.t == "mk" ? 0.45 : 1)); ctx.setLineWidth(x.largeur * k)
            if x.t == "mk" { ctx.setBlendMode(.multiply) }
            for l in ps {
                ctx.beginPath(); ctx.move(to: pt(l[0], l[1]))
                if l.count == 2 { ctx.addLine(to: pt(l[0] + 0.01, l[1])) }
                for i in stride(from: 2, to: l.count - 1, by: 2) { ctx.addLine(to: pt(l[i], l[i + 1])) }
                ctx.strokePath()
            }
        case "rect", "ell", "line", "arr":
            guard let g = x.g else { break }
            ctx.setStrokeColor(couleur(x.c)); ctx.setLineWidth(x.largeur * k)
            switch x.t {
            case "rect": ctx.stroke(rect(Annotations.boiteNue(x)))
            case "ell": ctx.strokeEllipse(in: rect(Annotations.boiteNue(x)))
            default:
                ctx.strokeLineSegments(between: [pt(g[0], g[1]), pt(g[2], g[3])])
                if x.t == "arr" { for t in Annotations.tete(x) { ctx.strokeLineSegments(between: [pt(t[0], t[1]), pt(t[2], t[3])]) } }
            }
        case "txt":
            guard let r = x.r, let tx = x.tx else { break }
            let R = rect(r)   // la boîte affichée : juste aussi sur une page tournée
            let boite = CGRect(x: R.minX, y: basEnBas ? R.minY : R.maxY - 4000, width: max(R.width, 40) + 4000, height: 4000)
            texte(tx, dans: boite, corps: CGFloat(x.corps) * k, couleur: couleur(x.c), gras: false, centre: false, ctx: ctx, basEnBas: basEnBas)
        case "note":
            guard let r = x.r else { break }
            let b = rect(r)
            ctx.setFillColor(couleur(x.c)); ctx.addPath(CGPath(roundedRect: b, cornerWidth: b.width * 0.2, cornerHeight: b.width * 0.2, transform: nil)); ctx.fillPath()
            ctx.setStrokeColor(CGColor(gray: 0, alpha: 0.55)); ctx.setLineWidth(max(1, b.width * 0.06))
            for i in 0..<3 {
                let y = b.minY + b.height * (0.32 + 0.18 * CGFloat(i))
                ctx.strokeLineSegments(between: [CGPoint(x: b.minX + b.width * 0.25, y: y), CGPoint(x: b.maxX - b.width * 0.25, y: y)])
            }
        case "stp":
            guard let r = x.r, let tx = x.tx else { break }
            let b = rect(r), lw = max(2, b.height * 0.07)
            ctx.setFillColor(CGColor(gray: 1, alpha: 0.9)); ctx.fill(b)
            ctx.setStrokeColor(couleur(x.c)); ctx.setLineWidth(lw)
            ctx.addPath(CGPath(roundedRect: b.insetBy(dx: lw / 2, dy: lw / 2), cornerWidth: b.height * 0.18, cornerHeight: b.height * 0.18, transform: nil)); ctx.strokePath()
            let corps = b.height * 0.46
            texte(tx.uppercased(), dans: b.insetBy(dx: lw * 2, dy: (b.height - corps * 1.25) / 2), corps: corps, couleur: couleur(x.c), gras: true, centre: true, ctx: ctx, basEnBas: basEnBas)
        case "img":
            guard let r = x.r, let im = x.im, let cg = imageCG(im) else { break }
            let b = rect(r)
            ctx.saveGState()
            if basEnBas { ctx.translateBy(x: 0, y: b.maxY + b.minY); ctx.scaleBy(x: 1, y: -1) }
            ctx.draw(cg, in: b)
            ctx.restoreGState()
        default: break
        }
        if choisie {
            let b = rect(Annotations.boite(x)).insetBy(dx: -3, dy: -3)
            ctx.setStrokeColor(CGColor(srgbRed: 0.16, green: 0.45, blue: 0.85, alpha: 1)); ctx.setLineWidth(1.5); ctx.setLineDash(phase: 0, lengths: [4, 3])
            ctx.stroke(b); ctx.setLineDash(phase: 0, lengths: [])
            for h in Annotations.poignees(x, cotes: b.width > 56 && b.height > 56) {
                let c = pt(h.x, h.y), s: CGFloat = 9
                let q = CGRect(x: c.x - s / 2, y: c.y - s / 2, width: s, height: s)
                ctx.setFillColor(CGColor(gray: 1, alpha: 1)); ctx.fillEllipse(in: q)
                ctx.setStrokeColor(CGColor(srgbRed: 0.16, green: 0.45, blue: 0.85, alpha: 1)); ctx.strokeEllipse(in: q)
            }
        }
    }

    /// Un texte dans une boîte du contexte, redressé si le contexte a son axe y vers le bas (Core Text dessine y vers le haut).
    static func texte(_ s: String, dans b: CGRect, corps: CGFloat, couleur: CGColor, gras: Bool, centre: Bool, ctx: CGContext, basEnBas: Bool) {
        let police = CTFontCreateWithName((gras ? "Helvetica-Bold" : "Helvetica") as CFString, max(corps, 1), nil)
        var al: CTTextAlignment = centre ? .center : .left
        let style = withUnsafeBytes(of: &al) { p in
            [CTParagraphStyleSetting(spec: .alignment, valueSize: MemoryLayout<CTTextAlignment>.size, value: p.baseAddress!)].withUnsafeBufferPointer {
                CTParagraphStyleCreate($0.baseAddress, 1)
            }
        }
        let attr = NSAttributedString(string: s, attributes: [
            NSAttributedString.Key(kCTFontAttributeName as String): police,
            NSAttributedString.Key(kCTForegroundColorAttributeName as String): couleur,
            NSAttributedString.Key(kCTParagraphStyleAttributeName as String): style])
        let cadre = CTFramesetterCreateFrame(CTFramesetterCreateWithAttributedString(attr), CFRange(location: 0, length: 0), CGPath(rect: b, transform: nil), nil)
        ctx.saveGState()
        ctx.textMatrix = .identity
        if basEnBas { ctx.translateBy(x: 0, y: b.maxY + b.minY); ctx.scaleBy(x: 1, y: -1) }
        CTFrameDraw(cadre, ctx)
        ctx.restoreGState()
    }

    nonisolated(unsafe) private static var cache: [String: CGImage] = [:]
    static func imageCG(_ im: String) -> CGImage? {
        let cle = String(im.suffix(64)) + "\(im.count)"
        if let c = cache[cle] { return c }
        guard let i = im.firstIndex(of: ","), let d = Data(base64Encoded: String(im[im.index(after: i)...])),
              let src = CGImageSourceCreateWithData(d as CFData, nil), let cg = CGImageSourceCreateImageAtIndex(src, 0, nil) else { return nil }
        if cache.count > 40 { cache.removeAll() }
        cache[cle] = cg
        return cg
    }

    /// Le PDF téléchargé « avec les annotations » (A1490) : chaque page redessinée, ses annotations par-dessus. Le
    /// fichier d'origine n'est pas touché ; la copie garde le texte et les liens de la page dessinée par PDFKit.
    static func pdfAvecAnnotations(_ pdf: PDFDocument, _ vues: [Annotation], fil: (String) -> [Annotation]) -> Data? {
        let sortie = NSMutableData()
        guard let conso = CGDataConsumer(data: sortie as CFMutableData), let premiere = pdf.page(at: 0) else { return nil }
        var boite = premiere.bounds(for: .cropBox)
        guard let ctx = CGContext(consumer: conso, mediaBox: &boite, nil) else { return nil }
        for i in 0..<pdf.pageCount {
            guard let page = pdf.page(at: i) else { continue }
            // Une page tournée se dessine tournée : la feuille prend ses dimensions affichées, et les annotations la suivent.
            // Le CADRE de la page (`cropBox`), comme à l'écran : dessinée entière, une page rognée montrait dans la copie ce que
            // son rognage cachait.
            let b = page.bounds(for: .cropBox), couchee = (page.rotation / 90) % 2 != 0
            var mb = CGRect(x: 0, y: 0, width: couchee ? b.height : b.width, height: couchee ? b.width : b.height)
            let info = [kCGPDFContextMediaBox as String: Data(bytes: &mb, count: MemoryLayout<CGRect>.size)] as CFDictionary
            ctx.beginPDFPage(info)
            ctx.saveGState()
            ctx.clip(to: mb)
            ctx.saveGState(); page.draw(with: .cropBox, to: ctx); ctx.restoreGState()
            let T = page.transform(for: .cropBox)
            for x in vues where x.p == i && x.t != "rep" { dessiner(x, ctx: ctx, vers: T, basEnBas: false) }
            for x in vues where x.p == i && x.t == "note" { noteEcrite(fil(x.id), ctx: ctx, vers: T, largeur: mb.width) }
            ctx.restoreGState()
            ctx.endPDFPage()
        }
        ctx.closePDF()
        return sortie as Data
    }

    /// Dans une copie, une pastille ne s'ouvre pas : la note et ses réponses s'écrivent à côté d'elle (A1564).
    private static func noteEcrite(_ fil: [Annotation], ctx: CGContext, vers T: CGAffineTransform, largeur: CGFloat) {
        guard let r = fil.first?.r else { return }
        let s = fil.enumerated().map { ($0.offset == 0 ? "" : "↳ ") + ($0.element.tx ?? "") }.joined(separator: "\n")
        guard !s.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        let k = hypot(T.a, T.b), corps: CGFloat = 9, max: CGFloat = 170
        // La pastille telle qu'elle est posée sur la copie, page tournée ou non.
        let R = CGRect(x: r[0], y: r[1], width: r[2] - r[0], height: r[3] - r[1]).applying(T), g = R.minX / k, d = R.maxX / k
        let police = CTFontCreateWithName("Helvetica" as CFString, corps, nil)
        let f = CTFramesetterCreateWithAttributedString(NSAttributedString(string: s, attributes: [NSAttributedString.Key(kCTFontAttributeName as String): police]))
        let t = CTFramesetterSuggestFrameSizeWithConstraints(f, CFRange(location: 0, length: 0), nil, CGSize(width: max, height: 2000), nil)
        let w = ceil(t.width) + 2, h = ceil(t.height) + 2
        let droite = d + 6 + w + 8 <= largeur
        let x = droite ? d + 6 : Swift.max(2, g - 6 - w - 8)
        ctx.saveGState(); defer { ctx.restoreGState() }
        ctx.scaleBy(x: k, y: k)
        let b = CGRect(x: x, y: R.maxY / k - h - 4, width: w + 8, height: h + 4)
        ctx.setFillColor(CGColor(gray: 1, alpha: 0.94)); ctx.fill(b)
        ctx.setStrokeColor(CGColor(gray: 0.6, alpha: 1)); ctx.setLineWidth(0.5); ctx.stroke(b)
        texte(s, dans: b.insetBy(dx: 4, dy: 2), corps: corps, couleur: CGColor(gray: 0, alpha: 1), gras: false, centre: false, ctx: ctx, basEnBas: false)
    }

    // MARK: les images (A2045)

    /// L'image droite (orientation de l'appareil photo comprise), à sa pleine définition.
    static func imageDroite(_ donnees: Data) -> CGImage? {
        guard let src = CGImageSourceCreateWithData(donnees as CFData, nil), let cg = CGImageSourceCreateImageAtIndex(src, 0, nil) else { return nil }
        let o: [CFString: Any] = [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true,
                                  kCGImageSourceThumbnailMaxPixelSize: max(cg.width, cg.height)]
        return CGImageSourceCreateThumbnailAtIndex(src, 0, o as CFDictionary) ?? cg
    }
    /// Une image ouverte comme un document d'une page : 600 points de large, la hauteur à sa proportion, jamais arrondie.
    /// C'est le repère partagé avec la PWA (`imgVp`, A1563) : compresser l'image ne déplace aucune annotation.
    static let largeurImage: CGFloat = 600
    static func pageDImage(_ donnees: Data) -> PDFDocument? {
        guard let cg = imageDroite(donnees), cg.width > 0, cg.height > 0 else { return nil }
        let sortie = NSMutableData()
        var boite = CGRect(x: 0, y: 0, width: largeurImage, height: largeurImage * CGFloat(cg.height) / CGFloat(cg.width))
        guard let conso = CGDataConsumer(data: sortie as CFMutableData), let ctx = CGContext(consumer: conso, mediaBox: &boite, nil) else { return nil }
        ctx.beginPDFPage(nil)
        ctx.interpolationQuality = .high
        ctx.draw(cg, in: boite)
        ctx.endPDFPage(); ctx.closePDF()
        return PDFDocument(data: sortie as Data)
    }
    /// La copie d'une image « avec les annotations » (`annImgExporter`) : un JPEG de 1 200 points de large au moins.
    static func imageAvecAnnotations(_ donnees: Data, _ vues: [Annotation], fil: (String) -> [Annotation]) -> Data? {
        guard let cg = imageDroite(donnees), cg.width > 0 else { return nil }
        let W = max(cg.width, 1200), H = Int((Double(W) * Double(cg.height) / Double(cg.width)).rounded())
        guard H < 20_000, let ctx = CGContext(data: nil, width: W, height: H, bitsPerComponent: 8, bytesPerRow: 0,
                                              space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return nil }
        let cadre = CGRect(x: 0, y: 0, width: W, height: H), k = CGFloat(W) / largeurImage, T = CGAffineTransform(scaleX: k, y: k)
        ctx.setFillColor(CGColor(gray: 1, alpha: 1)); ctx.fill(cadre)
        ctx.interpolationQuality = .high
        ctx.draw(cg, in: cadre)
        for x in vues.sorted(by: { $0.at < $1.at }) where x.t != "rep" { dessiner(x, ctx: ctx, vers: T, basEnBas: false) }
        for x in vues where x.t == "note" { noteEcrite(fil(x.id), ctx: ctx, vers: T, largeur: largeurImage) }
        guard let fini = ctx.makeImage() else { return nil }
        let sortie = NSMutableData()
        guard let dest = CGImageDestinationCreateWithData(sortie as CFMutableData, UTType.jpeg.identifier as CFString, 1, nil) else { return nil }
        CGImageDestinationAddImage(dest, fini, [kCGImageDestinationLossyCompressionQuality: 0.9] as CFDictionary)
        return CGImageDestinationFinalize(dest) ? sortie as Data : nil
    }
}

/// Les annotations d'une image, sur l'image dans la page (`annImgsPose`, A1564) : qui lit le protocole sait qu'elles
/// existent. Le calque ne prend jamais le toucher ; relu quand la visionneuse se ferme et quand la synchro en apporte.
struct CalqueImage: View {
    let id: String
    let lib: String?
    @Environment(Bibliotheque.self) private var bib
    @State private var vues: [Annotation] = []
    var body: some View {
        Canvas { c, t in
            let k = t.width / DessinAnnotation.largeurImage
            let T = CGAffineTransform(a: k, b: 0, c: 0, d: -k, tx: 0, ty: t.height)
            c.withCGContext { ctx in for x in vues { DessinAnnotation.dessiner(x, ctx: ctx, vers: T, basEnBas: true) } }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(vues.isEmpty)
        .accessibilityLabel("\(vues.count) annotation\(vues.count > 1 ? "s" : "")")
        .onAppear(perform: lire)
        .onChange(of: bib.calquesRecus[id]) { _, _ in lire() }
        .onReceive(NotificationCenter.default.publisher(for: .annotationsFermees)) { n in if n.object as? String == id { lire() } }
    }
    private func lire() {
        let v = bib.annotations(de: id).vues(image: lib).filter { $0.t != "rep" }.sorted { $0.at < $1.at }
        if v != vues { vues = v }
    }
}

// MARK: - La vue posée sur chaque page

final class CalquePage: VuePlateforme {
    weak var pdfView: PDFView?
    weak var page: PDFPage?
    var annot: AnnotateurPDF?

    init(pdfView: PDFView, page: PDFPage, annot: AnnotateurPDF) {
        self.pdfView = pdfView; self.page = page; self.annot = annot
        super.init(frame: .zero)
        #if canImport(UIKit)
        backgroundColor = .clear
        isOpaque = false
        contentMode = .redraw
        addGestureRecognizer(RetientAnnotation(self))
        #endif
        NotificationCenter.default.addObserver(self, selector: #selector(changees), name: .annotationsChangees, object: annot)
    }
    required init?(coder: NSCoder) { nil }

    @objc private func changees(_ n: Notification) { redessiner() }
    func redessiner() {
        #if canImport(UIKit)
        setNeedsDisplay()
        #else
        needsDisplay = true
        #endif
    }
    var numero: Int? { guard let page, let d = page.document else { return nil }; return d.index(for: page) }

    /// Du point de page au point de cette vue (et l'inverse), d'après PDFKit : le zoom et la rotation compris.
    var versVue: CGAffineTransform {
        guard let v = pdfView, let page else { return .identity }
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { convert(v.convert(CGPoint(x: x, y: y), from: page), from: v) }
        let o = p(0, 0), a = p(1, 0), b = p(0, 1)
        return CGAffineTransform(a: a.x - o.x, b: a.y - o.y, c: b.x - o.x, d: b.y - o.y, tx: o.x, ty: o.y)
    }
    /// Les quarts de tour entre ce calque et l'écran, mesurés (jamais déduits de `/Rotate` : c'est PDFKit qui tourne).
    private var versEcran: CGAffineTransform {
        #if canImport(UIKit)
        guard let v = pdfView else { return .identity }
        let o = convert(CGPoint.zero, to: v), u = convert(CGPoint(x: 1, y: 0), to: v)
        #else
        guard window != nil else { return .identity }
        let o = convert(CGPoint.zero, to: nil), u = convert(CGPoint(x: 1, y: 0), to: nil)
        #endif
        guard hypot(u.x - o.x, u.y - o.y) > 0 else { return .identity }
        let q = ((Int((atan2(u.y - o.y, u.x - o.x) / (.pi / 2)).rounded()) % 4) + 4) % 4
        let c = CGFloat([1, 0, -1, 0][q]), n = CGFloat([0, 1, 0, -1][q])
        return CGAffineTransform(a: c, b: n, c: -n, d: c, tx: 0, ty: 0)
    }
    func versPage(_ q: CGPoint) -> [Double] { let r = q.applying(versVue.inverted()); return [Double(r.x), Double(r.y)] }
    /// Une tolérance de toucher (en points de page) : 10 points d'écran.
    var tolerance: Double { Double(10 / max(hypot(versVue.a, versVue.b), 0.01)) }

    #if canImport(UIKit)
    override func draw(_ rect: CGRect) {
        guard let ctx = UIGraphicsGetCurrentContext() else { return }
        peindre(ctx, basEnBas: true)
    }
    #else
    override var isFlipped: Bool { false }
    override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        peindre(ctx, basEnBas: false)
    }
    #endif

    private func peindre(_ ctx: CGContext, basEnBas: Bool) {
        guard let annot, annot.visibles, let n = numero else { return }
        // PDFKit tourne ce calque avec une page tournée : dessinés dans son repère, un texte se couchait et un tampon, dont
        // le corps suit la hauteur affichée, devenait un pavé. On dessine donc dans le repère de l'ÉCRAN.
        let R = versEcran, T = versVue.concatenating(R)
        ctx.concatenate(R.inverted())
        if annot.sources != nil { peindreLesSources(ctx, T, annot, page: n) }
        for x in annot.vues(page: n).sorted(by: { $0.at < $1.at }) where !annot.gommee(x.id) && !annot.enCours(x.id) {
            DessinAnnotation.dessiner(x, ctx: ctx, vers: T, basEnBas: basEnBas, choisie: annot.actif && x.id == annot.selection)
        }
        if let p = annot.enCoursSur(page: n) {
            DessinAnnotation.dessiner(p, ctx: ctx, vers: T, basEnBas: basEnBas, choisie: annot.outil == .sel)
        }
    }

    // MARK: les passages pris (A2211)

    /// La boîte d'un passage dans le repère de l'écran (`srcBoite`).
    private func boite(_ s: Provenance, _ T: CGAffineTransform) -> CGRect? {
        guard let g = s.places, g.count >= 2 else { return nil }
        var r = CGRect.null
        for i in stride(from: 0, to: g.count - 1, by: 2) {
            r = r.union(CGRect(origin: CGPoint(x: g[i], y: g[i + 1]).applying(T), size: .zero))
        }
        return r.isNull ? nil : r
    }
    /// Le début de la ligne où commence un passage, en points de page : pris au milieu d'une ligne, son crochet se posait sur
    /// le mot d'avant. Relu une fois par passage : la page se redessine souvent.
    private var lignes: [[Double]: CGRect] = [:]
    private func ligne(_ s: Provenance) -> CGRect? {
        guard let g = s.places, g.count >= 8, let page else { return nil }
        if let r = lignes[g] { return r.isNull ? nil : r }
        let X = [g[0], g[2], g[4], g[6]], Y = [g[1], g[3], g[5], g[7]]
        let m = CGPoint(x: (X.min()! + X.max()!) / 2, y: (Y.min()! + Y.max()!) / 2)
        let r = page.selectionForLine(at: m)?.bounds(for: page) ?? .null
        lignes[g] = r
        return r.isNull ? nil : r
    }
    /// Le crochet, juste à gauche du passage et de sa ligne, jamais hors de la page.
    private func crochet(_ s: Provenance, _ b: CGRect, _ T: CGAffineTransform) -> CGRect {
        let bord = (page?.bounds(for: .cropBox).applying(T).minX ?? 0) + 4
        return CGRect(x: max(bord, min(b.minX, ligne(s)?.applying(T).minX ?? b.minX) - 13), y: b.minY, width: 5, height: b.height)
    }
    private func peindreLesSources(_ ctx: CGContext, _ T: CGAffineTransform, _ annot: AnnotateurPDF, page n: Int) {
        guard let s = annot.sources else { return }
        // Le papier est blanc de jour comme de nuit : le bleu du jour.
        let bleu = CGColor(srgbRed: 0.09, green: 0.28, blue: 0.50, alpha: 1)
        ctx.saveGState()
        ctx.setStrokeColor(bleu); ctx.setLineWidth(2.5); ctx.setLineCap(.round); ctx.setLineJoin(.round)
        for o in s.passages where o.source.page == n && annot.memeFichier(o.source) {
            guard let b = boite(o.source, T) else { continue }
            let c = crochet(o.source, b, T)
            ctx.move(to: CGPoint(x: c.maxX, y: c.minY)); ctx.addLine(to: CGPoint(x: c.minX, y: c.minY))
            ctx.addLine(to: CGPoint(x: c.minX, y: c.maxY)); ctx.addLine(to: CGPoint(x: c.maxX, y: c.maxY))
            ctx.strokePath()
        }
        if let m = s.cadre, m.page == n, annot.memeFichier(m), let b = boite(m, T) {
            let r = CGPath(roundedRect: b.insetBy(dx: -5, dy: -4), cornerWidth: 6, cornerHeight: 6, transform: nil)
            ctx.setFillColor(bleu.copy(alpha: 0.10) ?? bleu); ctx.addPath(r); ctx.fillPath()
            ctx.addPath(r); ctx.strokePath()
        }
        ctx.restoreGState()
    }
    /// Le passage dont on touche le crochet : un doigt de large, un demi-doigt de haut au moins.
    private func passageSous(_ q: CGPoint) -> OrigineLigne? {
        guard let annot, !annot.actif || !annot.outil.dessine, let s = annot.sources, !s.passages.isEmpty, let n = numero else { return nil }
        let R = versEcran, T = versVue.concatenating(R), e = q.applying(R)
        return s.passages.first { o in
            guard o.source.page == n, annot.memeFichier(o.source), let b = boite(o.source, T) else { return false }
            let c = crochet(o.source, b, T)
            return e.x >= c.minX - 22 && e.x <= c.maxX + 6 && e.y >= min(c.minY, c.midY - 16) && e.y <= max(c.maxY, c.midY + 16)
        }
    }
    private var presse: OrigineLigne?

    /// Le calque prend le geste en mode « Annoter » avec un outil qui dessine, ou sur une annotation à sélectionner ;
    /// hors du mode, seulement une note (qui s'ouvre). Sinon le geste passe à PDFKit (défiler, sélectionner le texte).
    func prend(_ q: CGPoint) -> Bool {
        guard let annot, annot.visibles, let n = numero else { return false }
        if passageSous(q) != nil { return true }   // à côté d'un protocole : le crochet d'un passage déjà pris
        let pt = versPage(q), tol = tolerance
        if annot.actif {
            if annot.outil.dessine { return true }
            if let x = annot.choisie, x.p == n, Annotations.poignees(x, cotes: true).contains(where: { hypot($0.x - pt[0], $0.y - pt[1]) <= tol * 1.6 }) { return true }
            return annot.vues(page: n).contains { Annotations.touche($0, pt[0], pt[1], tol: tol, plein: true) }
        }
        return annot.vues(page: n).contains { $0.t == "note" && Annotations.touche($0, pt[0], pt[1], tol: tol, plein: true) }
    }

    /// Avec « Choisir », le doigt posé sur l'annotation DÉJÀ choisie, ou sur une de ses poignées, la tire : la page ne
    /// défile pas dessous. Partout ailleurs, un doigt défile.
    func tient(_ q: CGPoint) -> Bool {
        guard let annot, annot.visibles, annot.actif, !annot.outil.dessine, let x = annot.choisie, x.p == numero, annot.droit(x).modifier else { return false }
        let pt = versPage(q), tol = tolerance
        return Annotations.touche(x, pt[0], pt[1], tol: tol, plein: true)
            || Annotations.poignees(x, cotes: true).contains { hypot($0.x - pt[0], $0.y - pt[1]) <= tol * 1.6 }
    }

    private func debut(_ q: CGPoint) {
        guard let annot, let n = numero else { return }
        presse = passageSous(q)
        if presse != nil { return }
        if !annot.actif {   // hors du mode : une note s'ouvre
            let pt = versPage(q)
            if let note = annot.vues(page: n).first(where: { $0.t == "note" && Annotations.touche($0, pt[0], pt[1], tol: tolerance, plein: true) }) {
                annot.noteOuverte = note.id
            }
            return
        }
        annot.debut(page: n, versPage(q), tol: tolerance)
    }
    private func glisse(_ q: CGPoint, maj: Bool) { if let annot, annot.actif, let n = numero { annot.glisse(page: n, versPage(q), tol: tolerance, maj: maj) } }
    private func fin(_ q: CGPoint, maj: Bool) {
        if let p = presse {
            presse = nil
            if passageSous(q)?.id == p.id { annot?.touchePassage?(p) }
            return
        }
        if let annot, annot.actif, let n = numero { annot.fin(page: n, versPage(q), tol: tolerance, maj: maj) }
    }

    #if canImport(UIKit)
    private var ignore = false
    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool { prend(point) }
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard touches.count == 1, let t = touches.first else { return }
        // Le stylet passe par `GesteStylet`. « Annoter au doigt » éteint : le doigt fait défiler (A1489).
        ignore = annot?.auStylet == true || (annot?.styletPermis == true && GesteStylet.estStylet(t, dans: pdfView))
            || (annot?.actif == true && annot?.outil.dessine == true && annot?.reglages.auDoigt == false)
        guard !ignore else { return }
        debut(t.location(in: self))
    }
    /// Le stylet s'est posé, ou un second doigt (on déplace la page, on zoome) : ce que le doigt traçait est abandonné.
    private func laisser(_ event: UIEvent?) -> Bool {
        if ignore { return true }
        if annot?.auStylet == true { ignore = true; return true }   // déjà abandonné par `poserStylet`
        guard let v = pdfView, let tous = event?.allTouches, tous.filter({ $0.type == .direct && $0.view?.isDescendant(of: v) == true }).count > 1 else { return false }
        ignore = true
        annot?.abandonner()
        return true
    }
    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard !laisser(event), let t = touches.first else { return }
        let pts = (event?.coalescedTouches(for: t) ?? [t]).map { $0.location(in: self) }
        for q in pts { glisse(q, maj: event?.modifierFlags.contains(.shift) ?? false) }
    }
    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard !laisser(event), let t = touches.first else { return }
        fin(t.location(in: self), maj: event?.modifierFlags.contains(.shift) ?? false)
    }
    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        // Comme la PWA (`annCancel`) : un geste interrompu est abandonné, jamais posé à moitié (essai iPhone : un trait
        // arrêté à 30 points sur 160 quand la feuille du document prenait le doigt).
        presse = nil
        if !ignore { annot?.abandonner() }
    }
    #else
    override func hitTest(_ point: NSPoint) -> NSView? {
        guard let s = superview else { return nil }
        return prend(convert(point, from: s)) ? self : nil
    }
    override func mouseDown(with event: NSEvent) { debut(convert(event.locationInWindow, from: nil)) }
    override func mouseDragged(with event: NSEvent) { glisse(convert(event.locationInWindow, from: nil), maj: event.modifierFlags.contains(.shift)) }
    override func mouseUp(with event: NSEvent) { fin(convert(event.locationInWindow, from: nil), maj: event.modifierFlags.contains(.shift)) }
    #endif
}

#if canImport(UIKit)
/// L'APPLE PENCIL (A2140) — il dessine toujours, le doigt défile (A1489 de la PWA). Posé sur toute la vue PDFKit et non sur
/// le calque : en lecture, le calque laisse passer le toucher, et le stylet doit pourtant entrer seul dans le mode. Reconnu
/// au premier contact ; le temps du trait, le défilement et le zoom sont coupés : la paume posée ne déplace pas la page.
final class GesteStylet: UIGestureRecognizer {
    private let calques: FournisseurCalques
    private var pointe: UITouch?
    private weak var calque: CalquePage?
    private var coupes: [UIGestureRecognizer] = []

    init(_ c: FournisseurCalques) {
        calques = c
        super.init(target: nil, action: nil)
        allowedTouchTypes = (Self.essai ? [.pencil, .direct] : [UITouch.TouchType.pencil]).map { NSNumber(value: $0.rawValue) }
    }
    /// Le simulateur n'a pas d'Apple Pencil : sous cet essai, la moitié gauche de la page touche comme un stylet.
    static let essai = ProcessInfo.processInfo.arguments.contains("-essaiStylet")
    static func estStylet(_ t: UITouch, dans v: UIView?) -> Bool {
        if t.type == .pencil { return true }
        guard essai, let v else { return false }
        return t.location(in: v).x < v.bounds.midX
    }
    override func canBePrevented(by autre: UIGestureRecognizer) -> Bool { false }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        for t in touches where pointe != nil || !Self.estStylet(t, dans: view) { ignore(t, for: event) }
        guard pointe == nil else { return }
        guard let t = touches.first(where: { Self.estStylet($0, dans: view) }), let v = view as? PDFView, let a = calques.annot,
              let p = v.page(for: t.preciseLocation(in: v), nearest: false), let c = calques.calque(p), let n = c.numero else { state = .failed; return }
        pointe = t; calque = c
        for s in VuePDF.defileurs(v) {
            for g in ([s.panGestureRecognizer, s.pinchGestureRecognizer] as [UIGestureRecognizer?]).compactMap({ $0 }) where g.isEnabled { g.isEnabled = false; coupes.append(g) }
            if s.isDecelerating { s.setContentOffset(s.contentOffset, animated: false) }
        }
        state = .began
        a.poserStylet()
        a.debut(page: n, c.versPage(t.preciseLocation(in: c)), tol: c.tolerance)
    }
    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
        guard let t = pointe, touches.contains(t), let c = calque, let n = c.numero else { return }
        let maj = event.modifierFlags.contains(.shift), tol = c.tolerance
        for q in event.coalescedTouches(for: t) ?? [t] { calques.annot?.glisse(page: n, c.versPage(q.preciseLocation(in: c)), tol: tol, maj: maj) }
        state = .changed
    }
    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {
        guard let t = pointe, touches.contains(t) else { return }
        if let c = calque, let n = c.numero {
            calques.annot?.fin(page: n, c.versPage(t.preciseLocation(in: c)), tol: c.tolerance, maj: event.modifierFlags.contains(.shift))
            finir(interrompu: false)
        } else { finir(interrompu: true) }
        state = .ended
    }
    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) {
        guard let t = pointe, touches.contains(t) else { return }
        finir(interrompu: true)
        state = .cancelled
    }
    /// Coupé en plein trait (une session démarre) : rien ne reste pendu, et la page défile de nouveau.
    override func reset() { super.reset(); finir(interrompu: true) }
    private func finir(interrompu: Bool) {
        for g in coupes { g.isEnabled = true }
        coupes = []
        guard pointe != nil else { return }
        pointe = nil; calque = nil
        calques.annot?.leverStylet(interrompu: interrompu)
    }
}

/// Reconnu dès que le doigt se pose sur l'annotation choisie, il retient le défilement et les gestes de PDFKit : sans lui, la
/// page défilait à un doigt et le calque recevait `touchesCancelled` (essai du 31/12, 3 fois sur 3). Il échoue aussitôt
/// ailleurs, donc n'y retarde rien ; le calque, lui, garde ses touchers.
private final class RetientAnnotation: UIGestureRecognizer, UIGestureRecognizerDelegate {
    private weak var calque: CalquePage?
    private var doigt: UITouch?
    init(_ c: CalquePage) {
        calque = c
        super.init(target: nil, action: nil)
        cancelsTouchesInView = false; delaysTouchesBegan = false; delaysTouchesEnded = false
        delegate = self
    }
    func gestureRecognizer(_ g: UIGestureRecognizer, shouldBeRequiredToFailBy autre: UIGestureRecognizer) -> Bool { autre is UIPanGestureRecognizer }
    override func canBePrevented(by autre: UIGestureRecognizer) -> Bool { false }
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        guard doigt == nil else { for t in touches { ignore(t, for: event) }; return }
        guard touches.count == 1, let t = touches.first, let calque, calque.annot?.auStylet != true, !GesteStylet.estStylet(t, dans: calque.pdfView), calque.tient(t.location(in: calque)) else { state = .failed; return }
        doigt = t
        state = .began
    }
    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) { state = .changed }
    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) { state = .ended }
    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) { state = .cancelled }
    override func reset() { super.reset(); doigt = nil }
}
#endif

/// Fournit à PDFKit la vue de chaque page.
@MainActor final class FournisseurCalques: NSObject, @preconcurrency PDFPageOverlayViewProvider {
    var annot: AnnotateurPDF?
    private let poses = NSMapTable<PDFPage, CalquePage>.weakToWeakObjects()
    func calque(_ page: PDFPage) -> CalquePage? { poses.object(forKey: page) }
    func pdfView(_ view: PDFView, overlayViewFor page: PDFPage) -> VuePlateforme? {
        guard let annot else { return nil }
        let c = CalquePage(pdfView: view, page: page, annot: annot)
        poses.setObject(c, forKey: page)
        return c
    }
}

// MARK: - L'empreinte du fichier

extension PDFDocument {
    /// L'empreinte du fichier, la même que pdf.js (`Annotations.empreinte`) : le premier identifiant de la remorque, sinon
    /// le MD5 de ses 1 024 premiers octets.
    func empreinteAnnotations(_ donnees: Data) -> String {
        var id: [UInt8]?
        if let arr = documentRef?.fileIdentifier {
            var s: CGPDFStringRef?
            if CGPDFArrayGetString(arr, 0, &s), let s, let p = CGPDFStringGetBytePtr(s) {
                id = Array(UnsafeBufferPointer(start: p, count: CGPDFStringGetLength(s)))
            }
        }
        return Annotations.empreinte(identifiant: id, debut: donnees)
    }
}

// MARK: - Une image à poser

/// Une image posée sur un PDF : réduite sur l'appareil (A1499) jusqu'à tenir dans une ligne du serveur (180 000 caractères).
enum ImageAnnotation {
    static func reduite(_ d: Data) -> String? {
        guard let src = CGImageSourceCreateWithData(d as CFData, nil) else { return nil }
        for cote in [1200, 900, 700, 520, 400, 300] {
            let o: [CFString: Any] = [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true,
                                      kCGImageSourceThumbnailMaxPixelSize: cote]
            guard let cg = CGImageSourceCreateThumbnailAtIndex(src, 0, o as CFDictionary) else { return nil }
            for q in [0.8, 0.6, 0.45] {
                let sortie = NSMutableData()
                guard let dest = CGImageDestinationCreateWithData(sortie as CFMutableData, UTType.jpeg.identifier as CFString, 1, nil) else { return nil }
                CGImageDestinationAddImage(dest, cg, [kCGImageDestinationLossyCompressionQuality: q] as CFDictionary)
                guard CGImageDestinationFinalize(dest) else { continue }
                let s = "data:image/jpeg;base64," + (sortie as Data).base64EncodedString()
                if s.utf16.count <= Annotation.imageMax { return s }
            }
        }
        return nil
    }
}

/// Le document des essais de l'interface (`AIDES_ESSAI_PDF`) : deux pages de texte, à sélectionner et à annoter — le
/// panneau de fichiers du système, hors de l'app, ne se pilote pas.
enum DocumentEssai {
    static let pdf: Data? = ProcessInfo.processInfo.environment["AIDES_ESSAI_PDF"] == nil ? nil : fabriquer()
    /// L'image des mêmes essais (`-essaiImage`), à la place de la photothèque. Demandée et non fabriquée, l'essai le lit à
    /// l'écran : la photothèque du système ne s'ouvre jamais à sa place.
    static let imageDemandee = ProcessInfo.processInfo.arguments.contains("-essaiImage")
        || ProcessInfo.processInfo.environment["AIDES_ESSAI_IMAGE"] != nil
    static let image: Data? = {
        guard imageDemandee, let c = CGContext(data: nil, width: 900, height: 600, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return nil }
        c.setFillColor(CGColor(srgbRed: 0.85, green: 0.92, blue: 0.98, alpha: 1)); c.fill(CGRect(x: 0, y: 0, width: 900, height: 600))
        c.setFillColor(CGColor(srgbRed: 0.1, green: 0.3, blue: 0.5, alpha: 1)); c.fillEllipse(in: CGRect(x: 300, y: 150, width: 300, height: 300))
        let sortie = NSMutableData()
        guard let cg = c.makeImage(), let d = CGImageDestinationCreateWithData(sortie as CFMutableData, UTType.jpeg.identifier as CFString, 1, nil) else { return nil }
        CGImageDestinationAddImage(d, cg, nil)
        return CGImageDestinationFinalize(d) ? sortie as Data : nil
    }()
    static func fabriquer() -> Data? {
        let sortie = NSMutableData()
        var boite = CGRect(x: 0, y: 0, width: 595, height: 842)
        guard let conso = CGDataConsumer(data: sortie as CFMutableData), let ctx = CGContext(consumer: conso, mediaBox: &boite, nil) else { return nil }
        for p in 1...2 {
            ctx.beginPDFPage(nil)
            let lignes = ["Arrêt cardiaque — page \(p)", "Adrénaline 1 mg toutes les 4 minutes", "Amiodarone 300 mg après le troisième choc",
                          "Rechercher et traiter les causes réversibles"]
            for (i, l) in lignes.enumerated() {
                DessinAnnotation.texte(l, dans: CGRect(x: 60, y: 600 - Double(i) * 48, width: 480, height: 160),
                                       corps: i == 0 ? 26 : 20, couleur: CGColor(gray: 0, alpha: 1), gras: i == 0, centre: false, ctx: ctx, basEnBas: false)
            }
            ctx.endPDFPage()
        }
        ctx.closePDF()
        return sortie as Data
    }
}
