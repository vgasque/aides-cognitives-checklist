import SwiftUI
import PDFKit
import ImageIO
import UniformTypeIdentifiers
import AidesModele
import AidesBibliotheque
#if canImport(UIKit)
import UIKit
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
// gardé à côté (`Bibliotheque.annotations(de:)`). Un doigt ou le stylet dessine, deux doigts défilent (A1489). Jamais en
// session (A1491, règle 11) : la visionneuse ne propose pas « Annoter » quand une session est en cours.

// MARK: - Le modèle

@MainActor @Observable
final class AnnotateurPDF {
    enum Outil: String, CaseIterable, Identifiable {
        case sel, pen, mk, shp, txt, note, img, gom
        var id: String { rawValue }
        var nom: String {
            switch self {
            case .sel: "Sélectionner"; case .pen: "Stylo"; case .mk: "Marqueur"; case .shp: "Formes"
            case .txt: "Texte"; case .note: "Note"; case .img: "Image ou tampon"; case .gom: "Gomme"
            }
        }
        var symbole: String {
            switch self {
            case .sel: "cursorarrow"; case .pen: "pencil.tip"; case .mk: "highlighter"; case .shp: "square.on.circle"
            case .txt: "textformat"; case .note: "note.text"; case .img: "seal"; case .gom: "eraser"
            }
        }
        /// Les outils qui prennent le doigt (un doigt dessine, deux défilent).
        var dessine: Bool { self != .sel }
    }

    let attId: String
    let empreinte: String?
    private let bib: Bibliotheque
    private(set) var etat: EtatAnnotations
    var actif = false { didSet { if !actif { selection = nil }; rafraichir() } }
    var outil: Outil = .pen { didSet { if outil != .sel { selection = nil }; rafraichir() } }
    var forme = "rect"
    var couleur = "rouge"
    var epaisseur = 1
    var corps = 14
    /// Ce que pose l'outil « Image ou tampon » au prochain toucher : un mot de la liste fermée, ou une image réduite.
    var tampon: String = "Vu"
    var image: String?
    var selection: String? { didSet { rafraichir() } }
    /// Le geste en cours, dessiné par-dessus (page, annotation provisoire).
    private(set) var provisoire: (page: Int, x: Annotation)?
    /// Saisies demandées à l'interface.
    var aEcrire: (page: Int, point: CGPoint, ancienne: Annotation?)?
    var noteOuverte: String?
    var annonce: String?
    /// Le numéro de version des dessins : chaque vue de page se redessine quand il change.
    private(set) var version = 0

    /// Le compte connecté (`annBy`) et la bibliothèque du document : ce qu'on pose y va par défaut quand on y écrit.
    let moi: String?
    let lib: String?

    init(attId: String, empreinte: String?, bib: Bibliotheque, moi: String? = nil) {
        self.attId = attId; self.empreinte = empreinte; self.bib = bib; self.moi = moi
        lib = bib.fichiersCites.first { $0.id == attId }?.espaces.compactMap { $0 }.first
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
        let roles = Dictionary(bib.envoi.partagees.map { ($0.id, $0.role.rawValue) }, uniquingKeysWith: { a, _ in a })
        return Annotations.droit(x, moi: moi, role: { roles[$0] })
    }
    /// `annPeutLib` : connecté, document d'une bibliothèque où l'on écrit.
    var peutLib: Bool { moi != nil && lib != nil && bib.peutModifier(lib) }
    /// `annPortee` : la bibliothèque, sauf si l'on a choisi « Pour moi » dans ce document.
    var portee: String? { peutLib && !etat.pourMoi ? lib : nil }
    var nomBibliotheque: String { bib.envoi.partagees.first { $0.id == lib }?.nom ?? "la bibliothèque" }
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

    var vues: [Annotation] { etat.vuesIci(empreinte) }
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

    /// Le texte du document sélectionné, surligné, souligné ou barré (A1500) : un quadrilatère par ligne.
    func marquer(_ t: String, lignes: [(page: Int, rect: CGRect)], passage: String) {
        var parPage: [Int: [Double]] = [:]
        for l in lignes where l.rect.width > 0.5 {
            let r = l.rect
            parPage[l.page, default: []] += [r.minX, r.maxY, r.maxX, r.maxY, r.minX, r.minY, r.maxX, r.minY]
        }
        var c: [GesteAnnotation.Changement] = []
        for (p, q) in parPage.sorted(by: { $0.key < $1.key }) {
            var x = nouvelle(t, page: p)
            if t == "hl" && couleur == "rouge" { x.c = "jaune" }
            x.q = q.map { (($0 * 100).rounded()) / 100 }
            let qt = passage.trimmingCharacters(in: .whitespacesAndNewlines)
            if !qt.isEmpty { x.qt = String(qt.prefix(300)) }
            c.append(.init(id: x.id, b: nil, x: x))
        }
        faire(c)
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
        case .pen, .mk:
            var x = nouvelle(outil.rawValue, page: page); x.ps = [[pt[0], pt[1]]]
            provisoire = (page, x)
        case .shp:
            var x = nouvelle(forme, page: page); x.g = [pt[0], pt[1], pt[0], pt[1]]
            provisoire = (page, x)
        case .gom:
            gommer(page: page, pt, tol: tol)
        case .txt, .note, .img:
            break
        }
        rafraichir()
    }
    func glisse(page: Int, _ pt: [Double], tol: Double, maj: Bool) {
        guard let p0 = depart else { return }
        switch outil {
        case .sel:
            guard let o = origine, o.p == page, droit(o).modifier else { return }
            let y = poignee.map { Annotations.redimensionner(o, $0, pt, maj: maj) } ?? Annotations.deplacer(o, pt[0] - p0[0], pt[1] - p0[1])
            provisoire = (page, y)
        case .pen, .mk:
            guard var x = provisoire?.x else { return }
            let n = trace.count
            if hypot(pt[0] - trace[n - 2], pt[1] - trace[n - 1]) >= tol / 6 { trace += [pt[0], pt[1]] }
            x.ps = [trace]
            provisoire = (page, x)
        case .shp:
            guard var x = provisoire?.x else { return }
            x.g = maj ? Annotations.contrainte(forme, p0, pt) : [p0[0], p0[1], pt[0], pt[1]]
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
            else if let o = origine, !bouge, o.t == "txt", etaitChoisie, poignee == nil { aEcrire = (page, CGPoint(x: pt[0], y: pt[1]), o) }
        case .pen, .mk:
            guard var x = provisoire?.x else { return }
            var l = Annotations.simplifier(trace, tol / 8).map { ($0 * 100).rounded() / 100 }
            if outil == .mk, let d = Annotations.droite(l, tol: tol / 2) { l = d }   // le marqueur redressé au lever (A1496)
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
                let x = vues(page: page).first { $0.t == "txt" && Annotations.touche($0, pt[0], pt[1], tol: tol, plein: true) }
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
        case .img:
            if !bouge { poserTampon(page: page, pt) }
        }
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
    func enCours(_ id: String) -> Bool { provisoire?.x.id == id }
    func enCoursSur(page: Int) -> Annotation? { provisoire?.page == page ? provisoire?.x : nil }

    private func poserTampon(page: Int, _ pt: [Double]) {
        if let im = image, let cg = DessinAnnotation.imageCG(im), cg.width > 0, cg.height > 0 {
            let w = Double(cg.width), h = Double(cg.height)
            var x = nouvelle("img", page: page)
            let L = 160.0, k = L / max(w, h)
            x.r = [pt[0], pt[1] - h * k, pt[0] + w * k, pt[1]].map { ($0 * 100).rounded() / 100 }
            x.im = im
            faire([.init(id: x.id, b: nil, x: x)])
            image = nil
            selection = x.id; outil = .sel
            return
        }
        var x = nouvelle("stp", page: page)
        let mot = tampon == "date" ? Annotation.tamponDuJour(.now) : tampon
        guard Annotation.tamponValide(mot) else { return }
        x.tx = mot
        let hauteur = 28.0, largeur = max(60, Double(mot.count) * hauteur * 0.42 + 20)
        x.r = [pt[0], pt[1] - hauteur, pt[0] + largeur, pt[1]].map { ($0 * 100).rounded() / 100 }
        faire([.init(id: x.id, b: nil, x: x)])
    }

    // MARK: texte, note, sélection

    /// Le texte écrit sur la page (`txt`) : posé, modifié, ou vidé (retiré).
    func ecrire(_ texte: String, page: Int, point: CGPoint, ancienne: Annotation?) {
        let t = String(texte.prefix(2000)), vide = t.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        if let a = ancienne {
            if vide { faire([.init(id: a.id, b: a, x: nil)]); return }
            var y = a; y.tx = t; y.r = Self.boiteTexte(t, x: a.r?[0] ?? Double(point.x), haut: a.r?[3] ?? Double(point.y), corps: a.corps)
            if y != a { faire([.init(id: a.id, b: a, x: y)]) }
            return
        }
        guard !vide else { return }
        var x = nouvelle("txt", page: page)
        x.tx = t; x.pt = corps; x.w = Annotation.cran(corps)
        x.r = Self.boiteTexte(t, x: Double(point.x), haut: Double(point.y), corps: corps)
        faire([.init(id: x.id, b: nil, x: x)])
    }
    /// La boîte d'un texte, en points de page : une largeur estimée au corps, une ligne par ligne écrite.
    static func boiteTexte(_ t: String, x: Double, haut: Double, corps: Int) -> [Double] {
        let lignes = t.split(separator: "\n", omittingEmptySubsequences: false)
        let larg = Double(lignes.map(\.count).max() ?? 1) * Double(corps) * 0.56 + 4
        let h = Double(lignes.count) * Double(corps) * 1.25 + 2
        return [x, haut - h, x + larg, haut].map { ($0 * 100).rounded() / 100 }
    }

    var brouillonNote: Annotation?
    /// Les réponses commencées, par fil : un « Terminé » ou un balayage ne les perd pas (`_ntEb`, A1520 — U11).
    var ebauches: [String: String] = [:]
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
        var y = x; y.pt = pt; y.w = Annotation.cran(pt); y.r = Self.boiteTexte(tx, x: r[0], haut: r[3], corps: pt)
        faire([.init(id: x.id, b: x, x: y)])
    }
    func liste(_ f: EtatAnnotations.Filtre) -> [EtatAnnotations.Rangee] { etat.liste(f, moi: moi, fp: empreinte) }
}

extension Notification.Name {
    static let annotationsChangees = Notification.Name("ac.annotationsChangees")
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
            let haut = pt(r[0], r[3]), boite = CGRect(x: haut.x, y: basEnBas ? haut.y : haut.y - 4000, width: max(rect(r).width, 40) + 4000, height: 4000)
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
    static func pdfAvecAnnotations(_ pdf: PDFDocument, _ vues: [Annotation]) -> Data? {
        let sortie = NSMutableData()
        guard let conso = CGDataConsumer(data: sortie as CFMutableData), let premiere = pdf.page(at: 0) else { return nil }
        var boite = premiere.bounds(for: .mediaBox)
        guard let ctx = CGContext(consumer: conso, mediaBox: &boite, nil) else { return nil }
        for i in 0..<pdf.pageCount {
            guard let page = pdf.page(at: i) else { continue }
            var mb = page.bounds(for: .mediaBox)
            let info = [kCGPDFContextMediaBox as String: Data(bytes: &mb, count: MemoryLayout<CGRect>.size)] as CFDictionary
            ctx.beginPDFPage(info)
            page.draw(with: .mediaBox, to: ctx)
            let T = CGAffineTransform(translationX: -mb.minX, y: -mb.minY)
            for x in vues where x.p == i && x.t != "rep" { dessiner(x, ctx: ctx, vers: T, basEnBas: false) }
            ctx.endPDFPage()
        }
        ctx.closePDF()
        return sortie as Data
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
        guard let annot, let n = numero else { return }
        let T = versVue
        for x in annot.vues(page: n).sorted(by: { $0.at < $1.at }) where !annot.gommee(x.id) && !annot.enCours(x.id) {
            DessinAnnotation.dessiner(x, ctx: ctx, vers: T, basEnBas: basEnBas, choisie: annot.actif && x.id == annot.selection)
        }
        if let p = annot.enCoursSur(page: n) {
            DessinAnnotation.dessiner(p, ctx: ctx, vers: T, basEnBas: basEnBas, choisie: annot.outil == .sel)
        }
    }

    /// Le calque prend le geste en mode « Annoter » avec un outil qui dessine, ou sur une annotation à sélectionner ;
    /// hors du mode, seulement une note (qui s'ouvre). Sinon le geste passe à PDFKit (défiler, sélectionner le texte).
    func prend(_ q: CGPoint) -> Bool {
        guard let annot, let n = numero else { return false }
        let pt = versPage(q), tol = tolerance
        if annot.actif {
            if annot.outil.dessine { return true }
            if let x = annot.choisie, x.p == n, Annotations.poignees(x, cotes: true).contains(where: { hypot($0.x - pt[0], $0.y - pt[1]) <= tol * 1.6 }) { return true }
            return annot.vues(page: n).contains { Annotations.touche($0, pt[0], pt[1], tol: tol, plein: true) }
        }
        return annot.vues(page: n).contains { $0.t == "note" && Annotations.touche($0, pt[0], pt[1], tol: tol, plein: true) }
    }

    private func debut(_ q: CGPoint) {
        guard let annot, let n = numero else { return }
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
    private func fin(_ q: CGPoint, maj: Bool) { if let annot, annot.actif, let n = numero { annot.fin(page: n, versPage(q), tol: tolerance, maj: maj) } }

    #if canImport(UIKit)
    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool { prend(point) }
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard touches.count == 1, let t = touches.first else { return }
        debut(t.location(in: self))
    }
    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let t = touches.first else { return }
        let pts = (event?.coalescedTouches(for: t) ?? [t]).map { $0.location(in: self) }
        for q in pts { glisse(q, maj: event?.modifierFlags.contains(.shift) ?? false) }
    }
    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let t = touches.first else { return }
        fin(t.location(in: self), maj: event?.modifierFlags.contains(.shift) ?? false)
    }
    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        // Comme la PWA (`annCancel`) : un geste interrompu est abandonné, jamais posé à moitié (essai iPhone : un trait
        // arrêté à 30 points sur 160 quand la feuille du document prenait le doigt).
        annot?.abandonner()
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

/// Fournit à PDFKit la vue de chaque page.
@MainActor final class FournisseurCalques: NSObject, @preconcurrency PDFPageOverlayViewProvider {
    var annot: AnnotateurPDF?
    func pdfView(_ view: PDFView, overlayViewFor page: PDFPage) -> VuePlateforme? {
        guard let annot else { return nil }
        return CalquePage(pdfView: view, page: page, annot: annot)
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

// MARK: - La barre d'outils et les feuilles

/// La barre du mode « Annoter » : les outils, la couleur, l'épaisseur ou le corps, ↶ ↷, la liste.
struct BarreAnnotations: View {
    @Bindable var annot: AnnotateurPDF
    var pageDe: (Annotation) -> CGRect?
    var aller: (Annotation) -> Void = { _ in }

    #if os(iOS)
    @Environment(\.horizontalSizeClass) private var classe
    private var compacte: Bool { classe == .compact }
    #else
    private var compacte: Bool { false }
    #endif

    var body: some View {
        VStack(spacing: 8) {
            if let x = annot.choisie { choisie(x) }
            if compacte {
                // AU TÉLÉPHONE, RIEN D'ESSENTIEL DERRIÈRE UN DÉFILEMENT DE CÔTÉ (essai iPhone : ↶, ↷ et la liste hors de
                // l'écran, à droite, sans rien qui le dise). Comme la PWA (`html.zw700 .pdf-anb`) : une rangée d'actions
                // — les réglages de l'outil, puis ↶ ↷ et la liste, fixes à droite — et les outils sur une rangée entière.
                HStack(spacing: 4) {
                    ScrollView(.horizontal, showsIndicators: false) { HStack(spacing: 4) { options } }
                    Divider().frame(height: 28)
                    actions
                }
                .padding(.horizontal, 12)
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 2) { outils(36) }.padding(.horizontal, 12)
                    ScrollView(.horizontal, showsIndicators: false) { HStack(spacing: 2) { outils(36) }.padding(.horizontal, 12) }
                }
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 4) {
                        outils(40)
                        Divider().frame(height: 28)
                        options
                        Divider().frame(height: 28)
                        actions
                    }
                    .padding(.horizontal, 12)
                }
            }
            if annot.outil.dessine && annot.outil != .gom {
                Text(consigne).font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2)
            }
        }
        .padding(.vertical, 8)
        .background(Color.Contrat.work)
        .overlay(alignment: .bottom) { Rectangle().fill(Color.Contrat.line).frame(height: 1) }
    }

    @ViewBuilder private func outils(_ cote: CGFloat) -> some View {
        ForEach(AnnotateurPDF.Outil.allCases) { o in
            Button { annot.outil = o } label: {
                Image(systemName: o.symbole).frame(width: cote, height: 40)
                    .background(annot.outil == o ? Color.Contrat.act.opacity(0.18) : .clear, in: RoundedRectangle(cornerRadius: Mesure.r2))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(o.nom)
            .accessibilityAddTraits(annot.outil == o ? .isSelected : [])
        }
    }

    @ViewBuilder private var options: some View {
        if annot.outil == .shp {
            Picker("Forme", selection: $annot.forme) {
                ForEach(Annotation.formes, id: \.self) { Text(Annotation.nomForme[$0] ?? $0).tag($0) }
            }
            .fixedSize()
        }
        if annot.peutLib { menuPortee }
        if annot.outil == .img { menuTampon }
        menuCouleur(annot.couleur) { annot.couleur = $0 }
        if [.pen, .mk, .shp].contains(annot.outil) { menuEpaisseur(annot.epaisseur) { annot.epaisseur = $0 } }
        if annot.outil == .txt { menuCorps(annot.corps) { annot.corps = $0 } }
    }

    @ViewBuilder private var actions: some View {
        Button("Annuler", systemImage: "arrow.uturn.backward") { annot.annuler() }
            .labelStyle(.iconOnly).frame(minWidth: 40, minHeight: 40)
            .disabled(!annot.peutAnnuler).keyboardShortcut("z", modifiers: .command)
        Button("Rétablir", systemImage: "arrow.uturn.forward") { annot.annuler(true) }
            .labelStyle(.iconOnly).frame(minWidth: 40, minHeight: 40)
            .disabled(!annot.peutRetablir).keyboardShortcut("z", modifiers: [.command, .shift])
    }

    private var consigne: String {
        switch annot.outil {
        case .txt: "Touchez la page là où le texte commence."
        case .note: "Touchez la page pour y poser une note."
        case .img: "Touchez la page pour poser « \(annot.image == nil ? annot.tampon == "date" ? "Validé le …" : annot.tampon : "l’image") »."
        case .shp: "Tirez la forme ; Maj : carré, cercle, 45°."
        default: "Un doigt ou le stylet dessine, deux doigts défilent."
        }
    }

    @ViewBuilder private func choisie(_ x: Annotation) -> some View {
        // U12 : seulement ce que `annDroit` permet ; l'annotation d'un autre ne montre plus de commandes muettes.
        let d = annot.droit(x)
        HStack(spacing: 12) {
            Text(Annotation.mot[x.t].map { $0.prefix(1).uppercased() + $0.dropFirst() } ?? "Annotation").font(.ui(Mesure.tBody, .semibold))
            Spacer()
            if d.modifier {
                menuCouleur(x.c) { annot.recolorer(x.id, $0) }
                if x.ps != nil || x.g != nil { menuEpaisseur(x.w) { annot.changerEpaisseur(x.id, $0) } }
                if x.t == "txt" {
                    menuCorps(x.corps) { annot.changerCorps(x.id, $0) }
                    Button("Modifier le texte") { annot.aEcrire = (x.p, CGPoint(x: x.r?[0] ?? 0, y: x.r?[3] ?? 0), x) }
                }
            } else {
                Text("D’une autre personne").font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2)
            }
            if x.t == "note" { Button("Ouvrir la note") { annot.noteOuverte = x.id } }
            if annot.peutLib, x.t != "rep", d.modifier { menuPorteeDe(x) }
            Button("Dupliquer", systemImage: "plus.square.on.square") { annot.dupliquer(x.id, page: pageDe(x)) }
                .labelStyle(.iconOnly).keyboardShortcut("d", modifiers: .command)
            if d.supprimer {
                Button("Supprimer l’annotation", systemImage: "trash", role: .destructive) { annot.supprimer(x.id) }
                    .labelStyle(.iconOnly).keyboardShortcut(.delete, modifiers: .command)
            }
        }
        .padding(.horizontal, 16)
    }

    private func menuCouleur(_ c: String, _ choisir: @escaping @MainActor (String) -> Void) -> some View {
        Menu {
            ForEach(Annotation.couleurs, id: \.cle) { e in
                Button { choisir(e.cle) } label: { Label(e.nom, systemImage: e.cle == c ? "checkmark.circle.fill" : "circle.fill") }
            }
        } label: {
            Circle().fill(Color(cgColor: DessinAnnotation.couleur(c))).frame(width: 22, height: 22)
                .overlay(Circle().stroke(Color.Contrat.ink3, lineWidth: 1))
                .frame(width: 40, height: 40)
        }
        .accessibilityLabel("Couleur : " + (Annotation.couleurs.first { $0.cle == c }?.nom ?? c))
    }
    private func menuEpaisseur(_ w: Int, _ choisir: @escaping @MainActor (Int) -> Void) -> some View {
        Picker("Épaisseur", selection: Binding(get: { w }, set: choisir)) {
            Text("Fin").tag(0); Text("Moyen").tag(1); Text("Épais").tag(2)
        }
        .fixedSize()
    }
    private func menuCorps(_ pt: Int, _ choisir: @escaping @MainActor (Int) -> Void) -> some View {
        Picker("Taille du texte", selection: Binding(get: { pt }, set: choisir)) {
            ForEach(Annotation.corps, id: \.self) { Text("\($0)\u{a0}pt").tag($0) }
        }
        .fixedSize()
    }
    /// « Ce que vous posez va » : Pour la bibliothèque · Pour moi (`annScMenu`).
    private var menuPortee: some View {
        let moi = annot.portee == nil
        return Menu {
            Button { annot.choisirPortee(pourMoi: false) } label: {
                Label("Pour la bibliothèque", systemImage: moi ? "person.2" : "checkmark")
            }
            Button { annot.choisirPortee(pourMoi: true) } label: {
                Label("Pour moi", systemImage: moi ? "checkmark" : "lock")
            }
        } label: {
            Label(moi ? "Pour moi" : "Bibliothèque", systemImage: moi ? "lock" : "person.2").font(.ui(Mesure.tBody, .semibold))
        }
        .fixedSize()
        .accessibilityLabel("Ce que vous posez va : " + (moi ? "pour moi" : "pour « \(annot.nomBibliotheque) »"))
    }
    @State private var porteeAConfirmer: (id: String, pourMoi: Bool, n: Int)?
    private func menuPorteeDe(_ x: Annotation) -> some View {
        Menu {
            Button("Pour la bibliothèque") { changer(x, pourMoi: false) }.disabled(x.s != nil)
            Button("Pour moi") { changer(x, pourMoi: true) }.disabled(x.s == nil)
        } label: {
            Image(systemName: x.s == nil ? "lock" : "person.2").frame(width: 40, height: 40)
        }
        .accessibilityLabel("À qui va l’annotation : " + (x.s == nil ? "pour moi" : "la bibliothèque"))
        .alert(porteeAConfirmer?.pourMoi == true ? "Garder cette note pour vous ?" : "Partager cette note avec la bibliothèque ?",
                            isPresented: Binding(get: { porteeAConfirmer != nil }, set: { if !$0 { porteeAConfirmer = nil } }),
                            presenting: porteeAConfirmer) { c in
            Button(c.pourMoi ? "Garder pour moi" : "Partager", role: .destructive) {
                annot.changerPortee(c.id, pourMoi: c.pourMoi)
            }
            Button("Annuler", role: .cancel) {}
        } message: { c in
            let n = c.n
            Text(n > 1 ? "Ses \(n) réponses seront détachées : elles ne s’afficheront plus sur ce document."
                       : "Sa réponse sera détachée : elle ne s’affichera plus sur ce document.")
        }
    }
    /// A1522 : une note qui a des réponses prévient d'abord.
    private func changer(_ x: Annotation, pourMoi: Bool) {
        let n = annot.reponsesDetachees(x.id)
        if n > 0 { porteeAConfirmer = (x.id, pourMoi, n) } else { annot.changerPortee(x.id, pourMoi: pourMoi) }
    }

    @State private var choixImage = false
    private var menuTampon: some View {
        Menu("Tampon") {
            ForEach(Annotation.tampons, id: \.self) { t in Button(t) { annot.tampon = t; annot.image = nil } }
            Button("Validé le (date du jour)") { annot.tampon = "date"; annot.image = nil }
            Divider()
            Button("Une image…") { choixImage = true }
        }
        .fileImporter(isPresented: $choixImage, allowedContentTypes: [.image]) { r in
            guard case .success(let url) = r else { return }
            let acces = url.startAccessingSecurityScopedResource()
            defer { if acces { url.stopAccessingSecurityScopedResource() } }
            guard let d = try? Data(contentsOf: url), let im = ImageAnnotation.reduite(d) else {
                annot.annonce = "△ Image illisible ou trop lourde."; return
            }
            annot.image = im
        }
    }
}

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

/// La liste des annotations du document (A1498) : Toutes · Les miennes · Équipe, par page ; une rangée y mène.
struct ListeAnnotations: View {
    let annot: AnnotateurPDF
    var aller: (Annotation) -> Void = { _ in }
    /// La boîte de la page d'une annotation : l'étendue de chaque rangée se dit en part de la largeur de sa page.
    var pageDe: (Annotation) -> CGRect? = { _ in nil }
    @Environment(\.dismiss) private var fermer
    @State private var filtre: EtatAnnotations.Filtre = .tout

    var body: some View {
        NavigationStack {
            let L = annot.liste(filtre)
            List {
                Group {
                if annot.etat.a.values.contains(where: { $0.s != nil }) {
                    Picker("Filtre", selection: $filtre) {
                        Text("Toutes").tag(EtatAnnotations.Filtre.tout)
                        Text("Les miennes").tag(EtatAnnotations.Filtre.moi)
                        Text("Équipe").tag(EtatAnnotations.Filtre.lib)
                    }
                    .pickerStyle(.segmented)
                }
                if L.isEmpty {
                    Text("Aucune annotation sur ce document.").foregroundStyle(Color.Contrat.ink2)
                }
                ForEach(L, id: \.x.id) { r in
                    Button {
                        annot.actif = true; annot.outil = .sel; annot.selection = r.x.id
                        if r.x.t == "note" { annot.noteOuverte = r.x.id }
                        aller(r.x)
                        fermer()
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Page \(r.p + 1)\u{00A0}· " + (Annotation.mot[r.x.t] ?? "annotation") + (r.n > 0 ? "\u{00A0}· \(r.n) réponse\(r.n > 1 ? "s" : "")" : ""))
                                .font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2)
                            if let t = r.x.qt ?? r.x.tx { Text(t).lineLimit(3) }
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityValue(etendue(r.x))
                }
                if annot.ailleurs > 0 {
                    Text("△ \(annot.ailleurs) annotation\(annot.ailleurs > 1 ? "s ont été posées" : " a été posée") sur une autre version de ce fichier : gardée\(annot.ailleurs > 1 ? "s" : ""), pas montrée\(annot.ailleurs > 1 ? "s" : "").")
                        .font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2)
                }
            }
                .rangeePWA()
            }
            .listePWA()
            .navigationTitle("Annotations")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Terminé") { fermer() } } }
        }
    }
}

extension ListeAnnotations {
    /// « étendue 42 % » : la largeur de l'annotation sur celle de sa page (ce que mesure l'essai d'un trait).
    func etendue(_ x: Annotation) -> String {
        guard let r = pageDe(x), r.width > 0 else { return "" }
        let b = Annotations.boiteNue(x)
        guard b[2].isFinite, b[0].isFinite else { return "" }
        return "étendue \(Int((100 * (b[2] - b[0]) / Double(r.width)).rounded())) %"
    }
}

/// Une note et son fil (A1497) : la note, ses réponses, « Répondre… » — une réponse commencée est gardée tant que la
/// feuille reste ouverte ; une note vide n'est pas posée.
struct FeuilleNote: View {
    let annot: AnnotateurPDF
    let id: String
    /// Figée à l'ouverture : une note neuve le reste jusqu'à ce que la feuille se ferme.
    @State private var neuve: Bool
    init(annot: AnnotateurPDF, id: String) {
        self.annot = annot; self.id = id
        _neuve = State(initialValue: annot.brouillonNote?.id == id)
    }
    @Environment(\.dismiss) private var fermer
    @State private var saisie = ""
    @State private var modif: String?
    @State private var texteModif = ""
    @State private var quitter = false

    var body: some View {
        NavigationStack {
            List {
                Group {
                if !neuve {
                    ForEach(annot.fil(id), id: \.id) { m in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(m.t == "note" ? "Note" : "Réponse").font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2)
                            if modif == m.id {
                                TextField("Texte", text: $texteModif, axis: .vertical)
                                HStack {
                                    Button("Annuler") { annot.ebauches["m:" + m.id] = nil; modif = nil }
                                    Spacer()
                                    Button("Enregistrer") { annot.modifierTexte(m.id, texteModif); annot.ebauches["m:" + m.id] = nil; modif = nil }
                                }
                                .buttonStyle(.borderless)
                            } else {
                                Text(m.tx ?? "").textSelection(.enabled)
                            }
                        }
                        .contextMenu {
                            let d = annot.droit(m)
                            if d.modifier { Button("Modifier") { texteModif = annot.ebauches["m:" + m.id] ?? m.tx ?? ""; modif = m.id } }
                            if d.supprimer { Button("Supprimer", role: .destructive) { annot.supprimer(m.id); if m.t == "note" { fermer() } } }
                        }
                    }
                }
                Section {
                    TextField(neuve ? "Écrire la note…" : "Répondre…", text: $saisie, axis: .vertical)
                        .lineLimit(2...8)
                    Button(neuve ? "Poser la note" : "Répondre") {
                        annot.ecrireNote(id, texte: saisie); saisie = ""; annot.ebauches[id] = nil
                        if neuve { fermer() }
                    }
                    .disabled(vide)
                }
            }
                .rangeePWA()
            }
            .listePWA()
            .navigationTitle(neuve ? "Nouvelle note" : "Note")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Terminé") { if neuve && !vide { quitter = true } else { fermer() } } } }
            // U11 : une réponse commencée reste pour ce fil ; une note neuve n'existe pas encore, on demande.
            .interactiveDismissDisabled(neuve && !vide)
            .onAppear { if !neuve, saisie.isEmpty { saisie = annot.ebauches[id] ?? "" } }
            .onChange(of: saisie) { _, v in if !neuve { annot.ebauches[id] = v.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : v } }
            // Un message qu'on modifiait est gardé aussi (relecture du lot 3) : rouvrir « Modifier » le retrouve.
            .onChange(of: texteModif) { _, v in if let m = modif { annot.ebauches["m:" + m] = v } }
            .alert("Poser cette note ?", isPresented: $quitter) {
                Button("Poser la note") { annot.ecrireNote(id, texte: saisie); fermer() }
                Button("Ne pas la poser", role: .destructive) { fermer() }
                Button("Continuer d’écrire", role: .cancel) {}
            }
        }
    }
    private var vide: Bool { saisie.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
}

/// Le texte posé sur la page (outil « Texte ») : écrit, modifié ; vidé, il est retiré.
struct FeuilleTexteAnnotation: View {
    let annot: AnnotateurPDF
    let page: Int
    let point: CGPoint
    let ancienne: Annotation?
    @Environment(\.dismiss) private var fermer
    @State private var texte = ""

    var body: some View {
        NavigationStack {
            Form {
                Group {
                TextField("Texte", text: $texte, axis: .vertical).lineLimit(3...12)
            }
                .rangeePWA()
            }
            .listePWA()
            .navigationTitle(ancienne == nil ? "Ajouter un texte" : "Modifier le texte")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Annuler") { fermer() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Poser") { annot.ecrire(texte, page: page, point: point, ancienne: ancienne); fermer() }
                }
            }
        }
        .onAppear { texte = ancienne?.tx ?? "" }
        .presentationDetents([.medium])
    }
}

/// Le document des essais de l'interface (`AIDES_ESSAI_PDF`) : deux pages de texte, à sélectionner et à annoter — le
/// panneau de fichiers du système, hors de l'app, ne se pilote pas.
enum DocumentEssai {
    static let pdf: Data? = ProcessInfo.processInfo.environment["AIDES_ESSAI_PDF"] == nil ? nil : fabriquer()
    static func fabriquer() -> Data? {
        let sortie = NSMutableData()
        var boite = CGRect(x: 0, y: 0, width: 595, height: 842)
        guard let conso = CGDataConsumer(data: sortie as CFMutableData), let ctx = CGContext(consumer: conso, mediaBox: &boite, nil) else { return nil }
        for p in 1...2 {
            ctx.beginPDFPage(nil)
            let lignes = ["Arrêt cardiaque — page \(p)", "Adrénaline 1 mg toutes les 4 minutes", "Amiodarone 300 mg après le troisième choc",
                          "Rechercher et traiter les causes réversibles"]
            for (i, l) in lignes.enumerated() {
                DessinAnnotation.texte(l, dans: CGRect(x: 60, y: 600 - Double(i) * 48, width: 480, height: 160 + Double(i) * 48),
                                       corps: i == 0 ? 26 : 20, couleur: CGColor(gray: 0, alpha: 1), gras: i == 0, centre: false, ctx: ctx, basEnBas: false)
            }
            ctx.endPDFPage()
        }
        ctx.closePDF()
        return sortie as Data
    }
}
