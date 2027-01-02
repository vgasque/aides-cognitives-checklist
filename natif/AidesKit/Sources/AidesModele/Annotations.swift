import Foundation

// LES ANNOTATIONS D'UN PDF (lot natif 6 bis, A2011) — le calque de la PWA (A1487-A1522), porté tel quel et comparé à
// elle (`natif/outils/vecteurs-annotations.mjs`). Le fichier n'est jamais réécrit : les annotations vivent à côté de lui,
// en coordonnées de PAGE PDF (points, origine en bas à gauche — celles de PDFKit), avec l'histoire des gestes (annuler
// demain, sur cet appareil), les tombes (`del`) qu'un geste cite encore, la portée (`s` : la bibliothèque, absente = « pour
// moi »), l'empreinte du fichier annoté (`f`) et ce qui attend d'être envoyé (`d`). Rien n'entre sans `Annotation.lue`
// (`annClean`, règles 5 et 6).

/// Une annotation lue et bornée (`annClean`).
public struct Annotation: Sendable, Hashable {
    public var id: String
    public var t: String
    public var p: Int
    public var c: String = "jaune"
    public var w: Int = 1
    public var at: Double = 0
    public var del: Double?
    public var by: String?
    public var s: String?
    public var au: String?
    public var f: String?
    public var q: [Double]?
    public var qt: String?
    public var ps: [[Double]]?
    public var sg = false
    public var r: [Double]?
    public var im: String?
    public var tx: String?
    public var g: [Double]?
    public var pa: String?
    public var pt: Int?

    public init(id: String, t: String, p: Int, c: String = "jaune", w: Int = 1, at: Double = 0) {
        self.id = id; self.t = t; self.p = p; self.c = c; self.w = w; self.at = at
    }

    public static let couleurs: [(cle: String, hex: String, nom: String)] = [
        ("jaune", "#ffd43b", "Jaune"), ("vert", "#51cf66", "Vert"), ("bleu", "#4dabf7", "Bleu"),
        ("rose", "#f783ac", "Rose"), ("rouge", "#e03131", "Rouge"), ("noir", "#212529", "Noir")]
    public static let types = ["hl", "ul", "st", "pen", "mk", "txt", "rect", "ell", "line", "arr", "note", "rep", "img", "stp"]
    public static let formes = ["rect", "ell", "line", "arr"]
    public static let nomForme = ["rect": "Rectangle", "ell": "Ellipse", "line": "Ligne", "arr": "Flèche"]
    public static let mot = ["hl": "surlignage", "ul": "soulignement", "st": "texte barré", "pen": "trait", "mk": "trait de marqueur",
                             "txt": "texte", "rect": "rectangle", "ell": "ellipse", "line": "ligne", "arr": "flèche", "note": "note",
                             "rep": "réponse", "img": "image", "stp": "tampon"]
    public static let tampons = ["Vu", "À revoir"]
    public static let imageMax = 180_000
    public static let notePt: Double = 18
    public static let epaisseurs: [Double] = [1, 2.5, 5]
    public static let marqueurs: [Double] = [8, 14, 22]
    public static let corpsCrans = [10, 14, 20]
    public static let corps = [8, 10, 12, 14, 16, 18, 20, 24, 28, 32, 40, 48]
    public static let histoire = 400

    public static func hex(_ c: String) -> String { couleurs.first { $0.cle == c }?.hex ?? "#ffd43b" }
    /// `annPtW` : le cran d'avant le plus proche d'un corps, gardé pour un appareil qui ne lit pas encore `pt`.
    public static func cran(_ pt: Int) -> Int { pt <= 11 ? 0 : pt <= 17 ? 1 : 2 }
    /// `annFs` : le corps d'un texte.
    public var corps: Int { pt ?? Annotation.corpsCrans[w] }
    /// `annLarg` : l'épaisseur d'un trait, en points PDF.
    public var largeur: Double { t == "mk" ? Annotation.marqueurs[w] : Annotation.epaisseurs[w] }
    /// `annPointe` : la pointe d'une flèche.
    public var pointe: Double { max(8, largeur * 4) }

    /// `annTampon` : un mot de la liste fermée, ou « Validé le JJ/MM/AAAA ».
    public static func tamponValide(_ t: String) -> Bool {
        if tampons.contains(t) { return true }
        let u = Array(t.unicodeScalars), pre = Array("Validé le ".unicodeScalars)
        guard u.count == pre.count + 10, Array(u[0..<pre.count]) == pre else { return false }
        let d = Array(u[pre.count...])
        for (i, c) in d.enumerated() {
            if i == 2 || i == 5 { if c != "/" { return false } } else if !("0"..."9").contains(c) { return false }
        }
        return true
    }
    /// `annValide` : le tampon du jour.
    public static func tamponDuJour(_ d: Date) -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: "fr_FR"); f.dateFormat = "dd/MM/yyyy"
        return "Validé le " + f.string(from: d)
    }

    static func image(_ s: String) -> Bool {
        let u = Array(s.utf8)
        var debut = -1
        for pre in ["data:image/png;base64,", "data:image/jpeg;base64,", "data:image/webp;base64,"] where s.hasPrefix(pre) { debut = pre.utf8.count }
        guard debut > 0, debut < u.count else { return false }
        var i = debut
        func b64(_ c: UInt8) -> Bool { (65...90).contains(c) || (97...122).contains(c) || (48...57).contains(c) || c == 43 || c == 47 }
        guard b64(u[i]) else { return false }
        while i < u.count, b64(u[i]) { i += 1 }
        var egal = 0
        while i < u.count, u[i] == 61 { i += 1; egal += 1 }
        return i == u.count && egal <= 2
    }
    static func empreinte(_ s: String) -> Bool {
        let u = s.utf8
        return (8...64).contains(u.count) && u.allSatisfy { (48...57).contains($0) || (65...90).contains($0) || (97...122).contains($0) }
    }
    static func num(_ v: JSON) -> Double? {
        guard case .number(let n) = v, n.isFinite, abs(n) < 1e6 else { return nil }
        return n
    }
    static func ts(_ v: JSON) -> Double? {
        guard case .number(let n) = v, n.isFinite, n >= 0, n < 1e14 else { return nil }
        return n
    }
    static func nums(_ v: JSON, _ max: Int) -> [Double]? {
        guard let a = v.tableau, a.count <= max else { return nil }
        var o: [Double] = []; o.reserveCapacity(a.count)
        for x in a { guard let n = num(x) else { return nil }; o.append(n) }
        return o
    }
    static func entier(_ v: JSON) -> Int? {
        guard case .number(let n) = v, n.isFinite, n == n.rounded(), abs(n) < 1e9 else { return nil }
        return Int(n)
    }
    static func idSur(_ v: JSON) -> String? {
        guard let s = v.chaine, GardeFous.idSur(s), !GardeFous.cleInterdite(s) else { return nil }
        return s
    }
    static func plein(_ s: String) -> Bool { !s.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    /// `annClean` : une annotation lue, bornée, ou nil.
    public static func lue(_ x: JSON) -> Annotation? {
        guard let o = x.objet else { return nil }
        guard let t = o["t"]?.chaine, types.contains(t) else { return nil }
        guard let id = idSur(x["id"]) else { return nil }
        guard let p = entier(x["p"]), (0...9999).contains(p) else { return nil }
        var a = Annotation(id: id, t: t, p: p)
        if let c = x["c"].chaine, couleurs.contains(where: { $0.cle == c }) { a.c = c }
        if let w = entier(x["w"]), (0...2).contains(w) { a.w = w }
        a.at = ts(x["at"]) ?? 0
        if let d = ts(x["del"]), d != 0 { a.del = d }
        if let b = x["by"].chaine, !b.isEmpty { a.by = GardeFous.texte(b, max: 64) }
        let vieuxTx = t == "txt" && o["tx"] == nil
        if !vieuxTx, let s = idSur(x["s"]) { a.s = s }
        if a.s != nil, let au = x["au"].chaine, !au.isEmpty { a.au = GardeFous.texte(au, max: 160) }
        if let f = x["f"].chaine, empreinte(f) { a.f = f }
        switch t {
        case "hl", "ul", "st":
            guard let q = nums(x["q"], 4000), !q.isEmpty, q.count % 8 == 0 else { return nil }
            a.q = q
            if let qt = x["qt"].chaine, plein(qt) { a.qt = GardeFous.texte(qt, max: PassagesPDF.citationMax) }
        case "pen", "mk":
            guard let ps = x["ps"].tableau, !ps.isEmpty, ps.count <= 100 else { return nil }
            var o: [[Double]] = []
            for l in ps { guard let n = nums(l, 20000), n.count >= 2, n.count % 2 == 0 else { return nil }; o.append(n) }
            a.ps = o
            if t == "pen", x["sg"] == .number(1) { a.sg = true }
        case "img", "stp":
            guard let r = nums(x["r"], 4), r.count == 4, r[2] > r[0], r[3] > r[1] else { return nil }
            a.r = r
            if t == "img" {
                guard let im = x["im"].chaine, im.utf16.count <= imageMax, image(im) else { return nil }
                a.im = im
            } else {
                guard let tx = x["tx"].chaine, tamponValide(tx) else { return nil }
                a.tx = tx
            }
        case "rect", "ell", "line", "arr":
            guard let g = nums(x["g"], 4), g.count == 4 else { return nil }
            a.g = g
        case "rep":
            guard let pa = idSur(x["pa"]) else { return nil }
            a.pa = pa
            a.tx = GardeFous.texte(x["tx"], max: 2000)
            guard plein(a.tx!) else { return nil }
        default:
            guard let r = nums(x["r"], 4), r.count == 4 else { return nil }
            a.r = r
            a.tx = GardeFous.texte(vieuxTx ? x["s"] : x["tx"], max: 2000)
            guard plein(a.tx!) else { return nil }
            if let pt = entier(x["pt"]), corps.contains(pt) { a.pt = pt }
        }
        return a
    }

    /// L'annotation écrite au format de la PWA.
    public var json: JSON {
        var o: [String: JSON] = ["id": .string(id), "t": .string(t), "p": .number(Double(p)), "c": .string(c),
                                 "w": .number(Double(w)), "at": .number(at)]
        func n(_ a: [Double]) -> JSON { .array(a.map { .number($0) }) }
        if let del { o["del"] = .number(del) }
        if let by { o["by"] = .string(by) }
        if let s { o["s"] = .string(s) }
        if let au { o["au"] = .string(au) }
        if let f { o["f"] = .string(f) }
        if let q { o["q"] = n(q) }
        if let qt { o["qt"] = .string(qt) }
        if let ps { o["ps"] = .array(ps.map(n)) }
        if sg { o["sg"] = .number(1) }
        if let r { o["r"] = n(r) }
        if let im { o["im"] = .string(im) }
        if let tx { o["tx"] = .string(tx) }
        if let g { o["g"] = n(g) }
        if let pa { o["pa"] = .string(pa) }
        if let pt { o["pt"] = .number(Double(pt)) }
        return .object(o)
    }
}

/// Un geste : chaque annotation touchée, avant (`b`) et après (`x`) ; « rien » est une tombe.
public struct GesteAnnotation: Sendable, Hashable {
    public struct Changement: Sendable, Hashable {
        public var id: String
        public var b: Annotation?
        public var x: Annotation?
        public init(id: String, b: Annotation?, x: Annotation?) { self.id = id; self.b = b; self.x = x }
    }
    public var t: Double
    public var c: [Changement]
    public init(t: Double, c: [Changement]) { self.t = t; self.c = c }
}

/// Une ligne du serveur (`pdf_annotations`), lue.
public struct LigneAnnotation: Sendable, Hashable {
    public var id: String
    public var lib: String?
    public var owner: String?
    public var author: String?
    public var del = false
    public var at: Double = 0
    public var data: JSON = .null
    public init(id: String, lib: String? = nil, owner: String? = nil, author: String? = nil, del: Bool = false, at: Double = 0, data: JSON = .null) {
        self.id = id; self.lib = lib; self.owner = owner; self.author = author; self.del = del; self.at = at; self.data = data
    }
}

/// Une ligne qui part (`annEnvoi`).
public struct EnvoiAnnotation: Sendable, Hashable {
    public var id: String
    public var att: String
    public var library: String?
    public var data: JSON
    public var deleted: Bool
    public var updatedAt: String
}

/// Ce que je peux faire d'une annotation posée (`annDroit`).
public struct DroitAnnotation: Sendable, Hashable {
    public var modifier: Bool
    public var supprimer: Bool
}

/// L'état d'un document : ses annotations, l'histoire, ce qui attend d'être envoyé, la portée retenue.
public struct EtatAnnotations: Sendable, Hashable {
    public var a: [String: Annotation] = [:]
    public var h: [GesteAnnotation] = []
    public var r: [GesteAnnotation] = []
    public var d: [String: Double] = [:]
    /// `sc === 'm'` : ce qu'on pose dans ce document va « pour moi ».
    public var pourMoi = false
    public init() {}

    // MARK: lecture et écriture (annNorm, annOut)

    static func lueGeste(_ op: JSON) -> GesteAnnotation? {
        guard let c = op["c"].tableau, !c.isEmpty, c.count <= 500 else { return nil }
        var o: [GesteAnnotation.Changement] = []
        for e in c {
            guard let id = Annotation.idSur(e["id"]) else { return nil }
            let bj = e["b"], xj = e["x"]
            let b = bj.estNul ? nil : Annotation.lue(bj), x = xj.estNul ? nil : Annotation.lue(xj)
            if (!bj.estNul && b == nil) || (!xj.estNul && x == nil) || (b == nil && x == nil) { return nil }
            o.append(.init(id: id, b: b, x: x))
        }
        return GesteAnnotation(t: Annotation.ts(op["t"]) ?? 0, c: o)
    }
    /// `annImRend` : l'image rendue à un état d'image de l'histoire qui ne la porte pas.
    static func imageRendue(_ op: JSON, _ A: JSON) -> JSON {
        guard var o = op.objet, let c = op["c"].tableau, let A = A.objet else { return op }
        func rend(_ v: JSON, _ id: JSON) -> JSON {
            guard var vo = v.objet, vo["t"] == "img", vo["im"] == nil, let id = id.chaine,
                  let im = A[id]?["im"].chaine else { return v }
            vo["im"] = .string(im); return .object(vo)
        }
        o["c"] = .array(c.map { e in
            guard var eo = e.objet else { return e }
            eo["b"] = rend(e["b"], e["id"]); eo["x"] = rend(e["x"], e["id"]); return .object(eo)
        })
        return .object(o)
    }

    /// `annNorm` : l'état enregistré → un état sain ; ce qui ne se relit pas est laissé de côté, sans lever.
    public static func lu(_ raw: JSON) -> EtatAnnotations {
        var st = EtatAnnotations()
        guard raw.objet != nil else { return st }
        if let a = raw["a"].objet {
            for (k, v) in a { if let x = Annotation.lue(v), x.id == k { st.a[k] = x } }
        }
        for nm in ["h", "r"] {
            guard let L = raw[nm].tableau else { continue }
            for op in L.suffix(Annotation.histoire) {
                if let g = lueGeste(imageRendue(op, raw["a"])) { if nm == "h" { st.h.append(g) } else { st.r.append(g) } }
            }
        }
        if let d = raw["d"].objet {
            for (k, v) in d where GardeFous.idSur(k) && !GardeFous.cleInterdite(k) { if let t = Annotation.ts(v) { st.d[k] = t } }
        }
        st.pourMoi = raw["sc"] == "m"
        return st
    }

    static func sansImage(_ op: GesteAnnotation, _ a: [String: Annotation]) -> GesteAnnotation {
        var o = op
        for (i, e) in op.c.enumerated() {
            guard let im = a[e.id]?.im else { continue }
            if e.b?.im == im { o.c[i].b?.im = nil }
            if e.x?.im == im { o.c[i].x?.im = nil }
        }
        return o
    }
    static func ecrireGeste(_ g: GesteAnnotation) -> JSON {
        .object(["t": .number(g.t), "c": .array(g.c.map { e in
            .object(["id": .string(e.id), "b": e.b?.json ?? .null, "x": e.x?.json ?? .null])
        })])
    }

    /// `annOut` : les vivantes, les tombes qu'un geste cite encore ou qui attendent d'être envoyées ; l'image une fois.
    public var json: JSON {
        var cit = Set<String>()
        for op in h + r { for e in op.c { cit.insert(e.id) } }
        var a: [String: Annotation] = [:]
        for (k, x) in self.a where x.del == nil || cit.contains(k) || (d[k] ?? 0) != 0 { a[k] = x }
        var o: [String: JSON] = ["v": 1, "a": .object(a.mapValues(\.json)),
                                 "h": .array(h.map { Self.ecrireGeste(Self.sansImage($0, a)) }),
                                 "r": .array(r.map { Self.ecrireGeste(Self.sansImage($0, a)) })]
        if !d.isEmpty { o["d"] = .object(d.mapValues { .number($0) }) }
        if pourMoi { o["sc"] = "m" }
        return .object(o)
    }

    // MARK: les gestes (annPose, annDo, annUndo, annRedo)

    mutating func poser(_ id: String, _ v: Annotation?, _ ts: Double) {
        if var v { v.del = nil; a[id] = v } else if var x = a[id], x.del == nil { x.del = ts; a[id] = x }
    }
    public mutating func faire(_ c: [GesteAnnotation.Changement], ts: Double) {
        for e in c { poser(e.id, e.x, ts) }
        h.append(GesteAnnotation(t: ts, c: c))
        if h.count > Annotation.histoire { h.removeFirst(h.count - Annotation.histoire) }
        r = []
    }
    @discardableResult public mutating func annuler(ts: Double) -> GesteAnnotation? {
        guard let op = h.popLast() else { return nil }
        for e in op.c.reversed() { poser(e.id, e.b, ts) }
        r.append(op); return op
    }
    @discardableResult public mutating func retablir(ts: Double) -> GesteAnnotation? {
        guard let op = r.popLast() else { return nil }
        for e in op.c { poser(e.id, e.x, ts) }
        h.append(op); return op
    }

    // MARK: ce qui se voit

    public var vives: [Annotation] { a.values.filter { $0.del == nil } }
    /// `annIci` : posée sur ce fichier (ou avant l'empreinte).
    public static func ici(_ x: Annotation, _ fp: String?) -> Bool { x.f == nil || fp == nil || x.f == fp }
    public func vuesIci(_ fp: String?) -> [Annotation] { vives.filter { Self.ici($0, fp) } }
    /// `annIci` sur une IMAGE de protocole (A1563) : ce qui est pour l'équipe ne se montre que dans la bibliothèque de l'élément ouvert.
    public static func ici(_ x: Annotation, image lib: String?) -> Bool { x.s == nil || x.s == lib }
    public func vues(image lib: String?) -> [Annotation] { vives.filter { Self.ici($0, image: lib) } }
    /// `annAilleurs` : combien ont été posées sur un autre fichier.
    public func ailleurs(_ fp: String?) -> Int {
        guard let fp, !fp.isEmpty else { return 0 }
        return vives.filter { $0.t != "rep" && !Self.ici($0, fp) }.count
    }
    /// `annFil` : la note, puis ses réponses vivantes dans l'ordre d'écriture.
    public func fil(_ id: String) -> [Annotation] {
        guard let n = a[id], n.del == nil, n.t == "note" else { return [] }
        return [n] + a.values.filter { $0.t == "rep" && $0.pa == id && $0.del == nil }
            .sorted { $0.at != $1.at ? $0.at < $1.at : $0.id < $1.id }
    }
    public enum Filtre: String, Sendable, CaseIterable { case tout, moi, lib }
    public struct Rangee: Sendable, Hashable { public var x: Annotation; public var p: Int; public var y: Double; public var n: Int }
    /// `annListe` : rangée par page puis du haut vers le bas.
    public func liste(_ filtre: Filtre, moi: String?, fp: String?) -> [Rangee] {
        var L: [Rangee] = []
        for x in a.values {
            if x.del != nil || x.t == "rep" || !Self.ici(x, fp) { continue }
            let f = x.t == "note" ? fil(x.id) : []
            if x.t == "note" && f.isEmpty { continue }
            if filtre == .moi, let by = x.by, !by.isEmpty, by != moi { continue }
            if filtre == .lib && x.s == nil { continue }
            L.append(Rangee(x: x, p: x.p, y: Annotations.boite(x)[3], n: x.t == "note" ? f.count - 1 : 0))
        }
        return L.sorted { $0.p != $1.p ? $0.p < $1.p : $0.y != $1.y ? $0.y > $1.y : $0.x.id < $1.x.id }
    }

    // MARK: la synchro (annSale, annFusion, annEnvoi, annNeuves)

    public mutating func sale(_ op: GesteAnnotation?, ts: Double) {
        guard let op else { return }
        for e in op.c { d[e.id] = ts }
    }
    /// `annFusion` : le plus récent gagne, par annotation ; un geste d'ici plus récent n'est jamais écrasé.
    @discardableResult public mutating func fusion(_ rows: [LigneAnnotation]) -> Int {
        var n = 0
        for row in rows {
            guard GardeFous.idSur(row.id), !GardeFous.cleInterdite(row.id) else { continue }
            let at = (row.at.isFinite && row.at >= 0 && row.at < 1e14) ? row.at : 0
            if let dd = d[row.id], dd != 0, dd > at { continue }
            let cur = a[row.id]
            if row.del {
                d[row.id] = nil
                if var c = cur, c.del == nil { c.del = at != 0 ? at : 1; a[row.id] = c; n += 1 }
                continue
            }
            var o = row.data.objet ?? [:]
            o["id"] = .string(row.id)
            o["s"] = row.lib.flatMap { $0.isEmpty ? nil : JSON.string($0) } ?? .null
            o["by"] = .string(row.owner ?? "")
            o["au"] = row.author.map { .string($0) } ?? .null
            guard let x = Annotation.lue(.object(o)) else { continue }
            d[row.id] = nil
            if cur != x { a[row.id] = x; n += 1 }
        }
        return n
    }
    static let ligneMax = 250_000
    static func iso(_ ms: Double) -> String {
        let f = ISO8601DateFormatter(); f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        f.timeZone = TimeZone(identifier: "UTC")
        return f.string(from: Date(timeIntervalSince1970: ms / 1000))
    }
    /// `le` : l'heure de l'envoi. Datée de l'écriture, une annotation faite hors ligne passait derrière le curseur des autres
    /// appareils et ne leur arrivait jamais (A2084).
    /// `annEnvoi` : les lignes à envoyer, ce qu'elles soldent, ce qui ne partira pas.
    public func envoi(att: String, moi: String?, role: (String) -> String?, le: Double = 0) -> (rows: [EnvoiAnnotation], ids: [String: Double], drop: [String]) {
        var rows: [EnvoiAnnotation] = [], ids: [String: Double] = [:], drop: [String] = []
        for id in d.keys.sorted() {
            guard let x = a[id] else { drop.append(id); continue }
            if let s = x.s {
                let rl = role(s), ed = Annotations.ecrit(x, rl), mien = x.by == nil || x.by == moi
                if !ed || !(mien || (rl == "admin" && x.del != nil)) { drop.append(id); continue }
            } else if let by = x.by, by != moi { drop.append(id); continue }
            var data = x.json.objet ?? [:]
            for k in ["id", "s", "by", "au", "del"] { data[k] = nil }
            let dj = JSON.object(data)
            if dj.ecrire().count > Self.ligneMax { drop.append(id); continue }
            rows.append(EnvoiAnnotation(id: id, att: att, library: x.s, data: dj, deleted: x.del != nil, updatedAt: Self.iso(max(d[id]!, le))))
            ids[id] = d[id]
        }
        return (rows, ids, drop)
    }
    /// `annNeuves` : annotations et réponses arrivées d'un autre compte.
    public func neuves(_ rows: [LigneAnnotation], avant: Set<String>, moi: String?) -> (a: Int, r: Int) {
        var o = (a: 0, r: 0)
        for row in rows {
            if row.del || avant.contains(row.id) { continue }
            if let moi, !moi.isEmpty, row.owner == moi { continue }
            guard let x = a[row.id], x.del == nil else { continue }
            if x.t == "rep" { o.r += 1 } else { o.a += 1 }
        }
        return o
    }
}

/// La signature tracée une fois et gardée sur cet appareil seulement (`ac-ann-sig`) : des tracés en points du cadre, sa
/// largeur et sa hauteur. Posée, c'est un trait comme un autre (`pen`, `sg`).
public struct SignatureTracee: Sendable, Equatable {
    public var ps: [[Double]], w: Double, h: Double
    public init?(ps: [[Double]], w: Double, h: Double) {
        guard w.isFinite, h.isFinite, w > 0, h > 0, !ps.isEmpty, ps.count <= 60,
              ps.allSatisfy({ $0.count >= 2 && $0.count <= 6000 && $0.count % 2 == 0 && $0.allSatisfy { $0.isFinite && abs($0) < 1e6 } }) else { return nil }
        self.ps = ps; self.w = w; self.h = h
    }
    /// `annSigNorm`.
    public init?(_ j: JSON) {
        guard let L = j["ps"].tableau, let w = Annotation.num(j["w"]), let h = Annotation.num(j["h"]) else { return nil }
        let ps = L.compactMap { Annotation.nums($0, 6000) }
        guard ps.count == L.count else { return nil }
        self.init(ps: ps, w: w, h: h)
    }
    public var json: JSON { ["ps": .array(ps.map { .array($0.map(JSON.number)) }), "w": .number(w), "h": .number(h)] }
    /// Le cadre ramené au tracé : la signature se pose à sa taille, sans le vide autour.
    public var rognee: SignatureTracee {
        let X = ps.flatMap { l in stride(from: 0, to: l.count, by: 2).map { l[$0] } }, Y = ps.flatMap { l in stride(from: 1, to: l.count, by: 2).map { l[$0] } }
        guard let x0 = X.min(), let x1 = X.max(), let y0 = Y.min(), let y1 = Y.max() else { return self }
        return SignatureTracee(ps: ps.map { l in l.indices.map { l[$0] - ($0 % 2 == 0 ? x0 : y0) } }, w: max(20, x1 - x0), h: max(8, y1 - y0)) ?? self
    }
    /// `annSigPs` : ramenée à `largeur` points, le coin haut-gauche en (x, y), l'axe des y retourné.
    public func traits(x: Double, y: Double, largeur: Double) -> [[Double]] {
        let k = largeur / w
        return ps.map { l in l.indices.map { (($0 % 2 == 0 ? x + l[$0] * k : y - l[$0] * k) * 100).rounded() / 100 } }
    }
}

/// Un morceau de texte d'une page : ligne de base `y`, hauteur `h`, `n` caractères (UTF-16).
public struct MorceauTexte: Sendable, Hashable {
    public var x, y, w, h: Double
    public var n: Int
    public var str: String
    public init(x: Double, y: Double, w: Double, h: Double, n: Int, str: String) {
        self.x = x; self.y = y; self.w = w; self.h = h; self.n = n; self.str = str
    }
}
public struct PointTexte: Sendable, Hashable {
    public var i: Int, k: Int
    public init(i: Int, k: Int) { self.i = i; self.k = k }
}

/// La géométrie d'une annotation, pure (comparée à la PWA).
public enum Annotations {
    static func rond(_ v: Double) -> Double { (v + 0.5).rounded(.down) }
    static func r2(_ v: Double) -> Double { rond(v * 100) / 100 }
    /// `Math.min` / `Math.max` : NaN se propage (Swift le laisse tomber).
    static func jmin(_ a: Double, _ b: Double) -> Double { a.isNaN || b.isNaN ? .nan : Swift.min(a, b) }
    static func jmax(_ a: Double, _ b: Double) -> Double { a.isNaN || b.isNaN ? .nan : Swift.max(a, b) }
    static func sign(_ v: Double) -> Double { v > 0 ? 1 : v < 0 ? -1 : 1 }

    static func ecrit(_ x: Annotation, _ r: String?) -> Bool { x.t == "rep" ? r != nil : (r == "editor" || r == "admin") }
    /// `annDroit`.
    public static func droit(_ x: Annotation, moi: String?, role: (String) -> String?) -> DroitAnnotation {
        guard let s = x.s else { return .init(modifier: true, supprimer: true) }
        let r = role(s), ed = ecrit(x, r), mien = x.by == nil || x.by == moi
        return .init(modifier: ed && mien, supprimer: (ed && mien) || r == "admin")
    }
    /// `annRepondable`.
    public static func repondable(_ n: Annotation?, role: (String) -> String?) -> Bool {
        guard let n, n.t == "note", n.del == nil else { return false }
        return n.s == nil || role(n.s!) != nil
    }

    /// `annBox` : boîte avec l'épaisseur du trait, [x0,y0,x1,y1].
    public static func boite(_ x: Annotation) -> [Double] {
        var a = Double.infinity, b = Double.infinity, c = -Double.infinity, d = -Double.infinity
        func add(_ px: Double, _ py: Double) { a = jmin(a, px); c = jmax(c, px); b = jmin(b, py); d = jmax(d, py) }
        if let q = x.q { stride(from: 0, to: q.count - 1, by: 2).forEach { add(q[$0], q[$0 + 1]) } }
        if let ps = x.ps { for l in ps { stride(from: 0, to: l.count - 1, by: 2).forEach { add(l[$0], l[$0 + 1]) } } }
        if let r = x.r { add(r[0], r[1]); add(r[2], r[3]) }
        if let g = x.g { add(g[0], g[1]); add(g[2], g[3]) }
        let m = (x.ps != nil || x.g != nil) ? x.largeur / 2 + (x.t == "arr" ? x.pointe / 2 : 0) : 0
        return [a - m, b - m, c + m, d + m]
    }
    /// `annBoite` : la boîte nue.
    public static func boiteNue(_ x: Annotation) -> [Double] {
        if let g = x.g { return [jmin(g[0], g[2]), jmin(g[1], g[3]), jmax(g[0], g[2]), jmax(g[1], g[3])] }
        if let r = x.r { return r }
        var a = Double.infinity, b = Double.infinity, c = -Double.infinity, d = -Double.infinity
        for l in x.ps ?? [] { for i in stride(from: 0, to: l.count - 1, by: 2) { a = jmin(a, l[i]); c = jmax(c, l[i]); b = jmin(b, l[i + 1]); d = jmax(d, l[i + 1]) } }
        return [a, b, c, d]
    }
    public static func distSegment(_ px: Double, _ py: Double, _ ax: Double, _ ay: Double, _ bx: Double, _ by: Double) -> Double {
        let dx = bx - ax, dy = by - ay, l = dx * dx + dy * dy
        var t = l != 0 ? ((px - ax) * dx + (py - ay) * dy) / l : 0
        t = max(0, min(1, t))
        return hypot(px - (ax + t * dx), py - (ay + t * dy))
    }
    /// `annHit` : le point touche-t-il l'annotation, à `tol` près ? `plein` prend une forme fermée par l'intérieur.
    public static func touche(_ x: Annotation, _ px: Double, _ py: Double, tol: Double, plein: Bool = false) -> Bool {
        if let g = x.g {
            let a = g[0], b = g[1], c = g[2], d = g[3], m = x.largeur / 2 + tol
            if x.t == "line" || x.t == "arr" { return distSegment(px, py, a, b, c, d) <= m }
            let x0 = min(a, c), x1 = max(a, c), y0 = min(b, d), y1 = max(b, d)
            if x.t == "rect" {
                if plein && px > x0 && px < x1 && py > y0 && py < y1 { return true }
                return distSegment(px, py, x0, y0, x1, y0) <= m || distSegment(px, py, x1, y0, x1, y1) <= m
                    || distSegment(px, py, x1, y1, x0, y1) <= m || distSegment(px, py, x0, y1, x0, y0) <= m
            }
            let rx = max((x1 - x0) / 2, 0.5), ry = max((y1 - y0) / 2, 0.5), k = hypot((px - (x0 + x1) / 2) / rx, (py - (y0 + y1) / 2) / ry)
            if plein && k <= 1 { return true }
            return abs(k - 1) * min(rx, ry) <= m
        }
        if let ps = x.ps {
            let m = x.largeur / 2 + tol
            for l in ps {
                if l.count == 2 { if hypot(px - l[0], py - l[1]) <= m { return true }; continue }
                for i in stride(from: 2, to: l.count - 1, by: 2) where distSegment(px, py, l[i - 2], l[i - 1], l[i], l[i + 1]) <= m { return true }
            }
            return false
        }
        if let q = x.q {
            for i in stride(from: 0, to: q.count - 7, by: 8) {
                let xs = [q[i], q[i + 2], q[i + 4], q[i + 6]], ys = [q[i + 1], q[i + 3], q[i + 5], q[i + 7]]
                if px >= xs.min()! - tol && px <= xs.max()! + tol && py >= ys.min()! - tol && py <= ys.max()! + tol { return true }
            }
            return false
        }
        if let r = x.r { return px >= r[0] - tol && px <= r[2] + tol && py >= r[1] - tol && py <= r[3] + tol }
        return false
    }
    /// `annMove`.
    public static func deplacer(_ x: Annotation, _ dx: Double, _ dy: Double) -> Annotation {
        var o = x
        func m(_ a: [Double]) -> [Double] { a.enumerated().map { $0.offset % 2 == 1 ? $0.element + dy : $0.element + dx } }
        if let q = o.q { o.q = m(q) }
        if let ps = o.ps { o.ps = ps.map(m) }
        if let r = o.r { o.r = [r[0] + dx, r[1] + dy, r[2] + dx, r[3] + dy] }
        if let g = o.g { o.g = m(g) }
        return o
    }
    /// `annResteLa` (A1519) : le déplacement [dx, dy] ramené pour que l'annotation reste dans SA page ([x0, y0, x1, y1]) —
    /// tirée hors du cadre, plus rien ne la touchait. Ce qui dépassait déjà peut rentrer, jamais sortir davantage.
    public static func resteLa(_ x: Annotation, _ dx: Double, _ dy: Double, page p: [Double]) -> [Double] {
        let b = boite(x)
        guard p.count == 4, b.count == 4, b.allSatisfy(\.isFinite) else { return [dx, dy] }
        func borne(_ d: Double, _ a: Double, _ z: Double, _ lo: Double, _ hi: Double) -> Double {
            Swift.max(Swift.min(0, lo - a), Swift.min(Swift.max(0, hi - z), d))
        }
        return [borne(dx, b[0], b[2], p[0], p[2]), borne(dy, b[1], b[3], p[1], p[3])]
    }

    // UNE PAGE TOURNÉE (`/Rotate`, A1517). Le stockage reste en points PDF ; ce qui se pose DROIT à l'écran (texte, tampon,
    // image, signature) et les quatre coins d'un passage suivent la page AFFICHÉE. `q` : les quarts de tour horaires.
    /// Le coin haut-gauche À L'ÉCRAN d'une boîte, en points PDF.
    public static func hautGauche(_ r: [Double], quart q: Int) -> [Double] {
        switch ((q % 4) + 4) % 4 { case 1: [r[0], r[1]]; case 2: [r[2], r[1]]; case 3: [r[2], r[3]]; default: [r[0], r[3]] }
    }
    /// La boîte PDF large de `w` et haute de `h` À L'ÉCRAN, dont le coin haut-gauche affiché est en (x, y).
    public static func boiteDroite(_ x: Double, _ y: Double, _ w: Double, _ h: Double, quart q: Int) -> [Double] {
        let r: [Double] = switch ((q % 4) + 4) % 4 {
        case 1: [x, y, x + h, y + w]
        case 2: [x - w, y, x, y + h]
        case 3: [x - h, y - w, x, y]
        default: [x, y - h, x + w, y]
        }
        return r.map { ($0 * 100).rounded() / 100 }
    }
    /// Les quatre coins d'une ligne marquée, dans l'ordre affiché : haut-gauche, haut-droit, bas-gauche, bas-droit.
    public static func coins(_ x0: Double, _ y0: Double, _ x1: Double, _ y1: Double, quart q: Int) -> [Double] {
        switch ((q % 4) + 4) % 4 {
        case 1: [x0, y0, x0, y1, x1, y0, x1, y1]
        case 2: [x1, y0, x0, y0, x1, y1, x0, y1]
        case 3: [x1, y1, x1, y0, x0, y1, x0, y0]
        default: [x0, y1, x1, y1, x0, y0, x1, y0]
        }
    }

    /// `annDroite` : un tracé à peu près droit devient un segment, horizontal ou vertical à 8° près.
    public static func droite(_ pts: [Double], tol: Double) -> [Double]? {
        let n = pts.count
        guard n >= 4 else { return nil }
        let x0 = pts[0], y0 = pts[1], x1 = pts[n - 2], y1 = pts[n - 1], L = hypot(x1 - x0, y1 - y0)
        if L < tol * 4 { return nil }
        var dev = 0.0
        for i in stride(from: 0, to: n - 1, by: 2) { dev = max(dev, distSegment(pts[i], pts[i + 1], x0, y0, x1, y1)) }
        if dev > max(tol, L * 0.08) { return nil }
        let sn = abs(y1 - y0) / L, cs = abs(x1 - x0) / L, lim = sin(8 * Double.pi / 180)
        func moy(_ k: Int) -> Double { var t = 0.0; for i in stride(from: k, to: n, by: 2) { t += pts[i] }; return rond(t / Double(n / 2) * 100) / 100 }
        if sn < lim { let y = moy(1); return [x0, y, x1, y] }
        if cs < lim { let x = moy(0); return [x, y0, x, y1] }
        return [x0, y0, x1, y1]
    }
    /// `annForme` : le tracé tenu devient une ligne, un rectangle ou une ellipse, ou rien.
    public static func forme(_ pts: [Double], tol: Double) -> (t: String, g: [Double])? {
        if let l = droite(pts, tol: tol) { return ("line", l) }
        var a = Double.infinity, b = Double.infinity, c = -Double.infinity, d = -Double.infinity
        let n = Double(pts.count) / 2
        for i in stride(from: 0, to: pts.count - 1, by: 2) { a = min(a, pts[i]); c = max(c, pts[i]); b = min(b, pts[i + 1]); d = max(d, pts[i + 1]) }
        let w = c - a, h = d - b
        if n < 6 || w < tol * 4 || h < tol * 4 { return nil }
        if hypot(pts[0] - pts[pts.count - 2], pts[1] - pts[pts.count - 1]) > 0.3 * hypot(w, h) { return nil }
        let cx = (a + c) / 2, cy = (b + d) / 2, rx = w / 2, ry = h / 2
        var eE = 0.0, eR = 0.0
        for i in stride(from: 0, to: pts.count - 1, by: 2) {
            let px = pts[i], py = pts[i + 1]
            eE += abs(hypot((px - cx) / rx, (py - cy) / ry) - 1)
            eR += min(abs(px - a), abs(px - c), abs(py - b), abs(py - d)) / min(rx, ry)
        }
        eE /= n; eR /= n
        if min(eE, eR) > 0.25 { return nil }
        return (eR < eE ? "rect" : "ell", [a, b, c, d].map(r2))
    }
    /// `annContrainte` : un carré, un cercle, une ligne à 45° près.
    public static func contrainte(_ t: String, _ p0: [Double], _ pt: [Double]) -> [Double] {
        let dx = pt[0] - p0[0], dy = pt[1] - p0[1]
        if t == "rect" || t == "ell" {
            let m = max(abs(dx), abs(dy))
            return [p0[0], p0[1], p0[0] + sign(dx) * m, p0[1] + sign(dy) * m]
        }
        let L = hypot(dx, dy), q = Double.pi / 4, an = rond(atan2(dy, dx) / q) * q
        return [p0[0], p0[1], r2(p0[0] + L * cos(an)), r2(p0[1] + L * sin(an))]
    }
    /// `annSimplifie`.
    public static func simplifier(_ pts: [Double], _ d: Double) -> [Double] {
        if pts.count <= 4 { return pts }
        var o = [pts[0], pts[1]]
        for i in stride(from: 2, to: pts.count - 2, by: 2) where hypot(pts[i] - o[o.count - 2], pts[i + 1] - o[o.count - 1]) >= d {
            o.append(pts[i]); o.append(pts[i + 1])
        }
        o.append(pts[pts.count - 2]); o.append(pts[pts.count - 1])
        return o
    }
    /// `annTete` : la pointe d'une flèche, deux traits partis du bout.
    public static func tete(_ x: Annotation) -> [[Double]] {
        guard let g = x.g else { return [] }
        let a = g[0], b = g[1], c = g[2], d = g[3], L0 = hypot(c - a, d - b), L = L0 != 0 ? L0 : 1
        let h = min(x.pointe, L * 0.6), ux = (c - a) / L, uy = (d - b) / L, k = cos(0.5), q = sin(0.5)
        return [[r2(c - h * (ux * k - uy * q)), r2(d - h * (uy * k + ux * q)), c, d],
                [r2(c - h * (ux * k + uy * q)), r2(d - h * (uy * k - ux * q)), c, d]]
    }

    // MARK: texte (blancs au sens de JavaScript, offsets UTF-16)

    static func blanc(_ u: UInt16) -> Bool {
        switch u {
        case 9...13, 32, 0xA0, 0x1680, 0x2000...0x200A, 0x2028, 0x2029, 0x202F, 0x205F, 0x3000, 0xFEFF: return true
        default: return false
        }
    }
    static func s16(_ u: ArraySlice<UInt16>) -> String { String(decoding: u, as: UTF16.self) }
    static func blancsReduits(_ s: String) -> String {
        var o: [UInt16] = [], dans = false
        for u in s.utf16 { if blanc(u) { if !dans { o.append(32) }; dans = true } else { o.append(u); dans = false } }
        var a = 0, b = o.count
        while a < b, blanc(o[a]) { a += 1 }
        while b > a, blanc(o[b - 1]) { b -= 1 }
        return s16(o[a..<b])
    }
    /// `annCoupe` : un texte en lignes d'au plus `n` caractères, aux espaces.
    public static func couper(_ t: String, _ n: Int) -> [String] {
        var out: [String] = []
        for par in Array(t.utf16).split(separator: 10, omittingEmptySubsequences: false) {
            var mots: [ArraySlice<UInt16>] = [], debut = par.startIndex, i = par.startIndex
            while i < par.endIndex {
                if blanc(par[i]) {
                    mots.append(par[debut..<i])
                    while i < par.endIndex, blanc(par[i]) { i += 1 }
                    debut = i
                } else { i += 1 }
            }
            mots.append(par[debut..<par.endIndex])
            var l: [UInt16] = []
            for w in mots {
                if !l.isEmpty && l.count + 1 + w.count > n { out.append(s16(l[...])); l = Array(w) }
                else { l = l.isEmpty ? Array(w) : l + [32] + Array(w) }
            }
            out.append(s16(l[...]))
        }
        return out
    }
    /// `annRunAt` : le morceau le plus proche d'un point.
    public static func morceauSous(_ runs: [MorceauTexte], _ px: Double, _ py: Double) -> (i: Int, d: Double) {
        var best = -1, bd = Double.infinity
        for (i, r) in runs.enumerated() where r.n != 0 {
            let top = r.y + r.h, bot = r.y - r.h * 0.25
            let dy = py > top ? py - top : py < bot ? bot - py : 0, dx = px < r.x ? r.x - px : px > r.x + r.w ? px - (r.x + r.w) : 0
            let d = dy * 3 + dx
            if d < bd { bd = d; best = i }
        }
        return (best, bd)
    }
    /// `annCharAt`.
    public static func caractere(_ r: MorceauTexte, _ i: Int, _ px: Double, _ fr: (Int, Int) -> Double) -> Int {
        guard r.w > 0 else { return 0 }
        let f = (px - r.x) / r.w
        var k = 0
        while k < r.n { if (fr(i, k) + fr(i, k + 1)) / 2 > f { break }; k += 1 }
        return k
    }
    static func ordonnes(_ a: PointTexte, _ b: PointTexte) -> (PointTexte, PointTexte) {
        (a.i > b.i || (a.i == b.i && a.k > b.k)) ? (b, a) : (a, b)
    }
    /// `annQuads` : un quadrilatère par morceau (haut-gauche, haut-droit, bas-gauche, bas-droit).
    public static func quads(_ runs: [MorceauTexte], _ a0: PointTexte, _ b0: PointTexte, _ fr: (Int, Int) -> Double) -> [Double] {
        let (a, b) = ordonnes(a0, b0)
        var q: [Double] = []
        guard a.i <= b.i else { return q }
        for i in a.i...b.i {
            guard i >= 0, i < runs.count, runs[i].n != 0 else { continue }
            let r = runs[i], k0 = i == a.i ? a.k : 0, k1 = i == b.i ? b.k : r.n
            if k1 <= k0 { continue }
            let x0 = r.x + r.w * fr(i, k0), x1 = r.x + r.w * fr(i, k1), y0 = r.y - r.h * 0.22, y1 = r.y + r.h * 0.92
            q += [x0, y1, x1, y1, x0, y0, x1, y0]
        }
        return q
    }
    /// `annTexte` : le passage entre deux points du texte (300 caractères au plus).
    public static func passage(_ runs: [MorceauTexte], _ a0: PointTexte, _ b0: PointTexte) -> String {
        let (a, b) = ordonnes(a0, b0)
        var t: [UInt16] = []
        if a.i <= b.i {
            for i in a.i...b.i {
                guard i >= 0, i < runs.count, !runs[i].str.isEmpty else { continue }
                let u = Array(runs[i].str.utf16), k0 = i == a.i ? a.k : 0, k1 = i == b.i ? b.k : runs[i].n
                let lo = max(0, min(k0, u.count)), hi = max(0, min(k1, u.count))
                if k1 > k0 {
                    if !t.isEmpty, !blanc(t.last!) { t.append(32) }
                    if hi > lo { t += u[lo..<hi] }
                }
            }
        }
        return GardeFous.texte(blancsReduits(s16(t[...])), max: 300)
    }
    /// `annMot` : le bord du mot.
    public static func bordDuMot(_ s: String, _ k0: Int, fin: Bool) -> Int {
        let u = Array(s.utf16)
        var k = k0
        if fin { while k < u.count, k >= 0, !blanc(u[k]) { k += 1 } } else { while k > 0, k <= u.count, !blanc(u[k - 1]) { k -= 1 } }
        return k
    }
    /// `annBouts` : le premier et le dernier caractère couverts par un surlignage.
    public static func bouts(_ runs: [MorceauTexte], _ fr: (Int, Int) -> Double, _ q: [Double]) -> (a: PointTexte, b: PointTexte)? {
        guard !runs.isEmpty, q.count >= 8 else { return nil }
        let n = q.count
        let pa = [q[0] + 0.3, (q[1] + q[5]) / 2], pb = [q[n - 6] - 0.3, (q[n - 5] + q[n - 1]) / 2]
        let A = morceauSous(runs, pa[0], pa[1]), B = morceauSous(runs, pb[0], pb[1])
        if A.i < 0 || B.i < 0 || A.d > runs[A.i].h * 1.5 || B.d > runs[B.i].h * 1.5 { return nil }
        return (PointTexte(i: A.i, k: caractere(runs[A.i], A.i, pa[0], fr)), PointTexte(i: B.i, k: caractere(runs[B.i], B.i, pb[0], fr)))
    }
    /// `annEtendre` : un bout du passage tiré jusqu'au point, au bord du mot.
    public static func etendre(_ runs: [MorceauTexte], _ fr: (Int, Int) -> Double, _ x: Annotation,
                               _ b0: (a: PointTexte, b: PointTexte)?, _ h: String, _ pt: [Double]) -> Annotation {
        let R = morceauSous(runs, pt[0], pt[1])
        guard R.i >= 0, let bouts = b0 else { return x }
        let r = runs[R.i], k0 = caractere(r, R.i, pt[0], fr), autre = h == "a" ? bouts.b : bouts.a
        let apres = R.i > autre.i || (R.i == autre.i && k0 > autre.k)
        let p = PointTexte(i: R.i, k: bordDuMot(r.str, k0, fin: apres))
        let a = h == "a" ? p : bouts.a, b = h == "a" ? bouts.b : p, q = quads(runs, a, b, fr)
        if q.isEmpty { return x }
        var o = x; o.q = q
        let t = passage(runs, a, b)
        o.qt = t.isEmpty ? nil : t
        return o
    }

    // MARK: redimensionner (A1512, A1513)

    public enum Sorte: String, Sendable { case libre, bouts, texte, prop }
    /// `annPoigneeSorte`.
    public static func sorte(_ x: Annotation?) -> Sorte? {
        guard let x else { return nil }
        if x.t == "rect" || x.t == "ell" { return .libre }
        if x.t == "line" || x.t == "arr" { return .bouts }
        if x.q != nil { return .texte }
        if x.ps != nil || x.t == "img" || x.t == "stp" || x.t == "txt" { return .prop }
        return nil
    }
    public struct Poignee: Sendable, Hashable { public var h: String; public var x: Double; public var y: Double }
    /// `annPoignees` ; `cotes` ajoute les côtés d'une forme libre.
    public static func poignees(_ x: Annotation, cotes: Bool = false) -> [Poignee] {
        guard let S = sorte(x) else { return [] }
        if S == .bouts, let g = x.g { return [.init(h: "a", x: g[0], y: g[1]), .init(h: "b", x: g[2], y: g[3])] }
        if S == .texte, let q = x.q {
            let n = q.count
            return [.init(h: "a", x: (q[0] + q[4]) / 2, y: (q[1] + q[5]) / 2), .init(h: "b", x: (q[n - 6] + q[n - 2]) / 2, y: (q[n - 5] + q[n - 1]) / 2)]
        }
        let bx = boiteNue(x), a = bx[0], b = bx[1], c = bx[2], d = bx[3]
        if !(c - a > 0.5 || d - b > 0.5) { return [] }
        var L: [Poignee] = [.init(h: "nw", x: a, y: d), .init(h: "ne", x: c, y: d), .init(h: "sw", x: a, y: b), .init(h: "se", x: c, y: b)]
        if S == .libre && cotes {
            L += [.init(h: "n", x: (a + c) / 2, y: d), .init(h: "s", x: (a + c) / 2, y: b), .init(h: "w", x: a, y: (b + d) / 2), .init(h: "e", x: c, y: (b + d) / 2)]
        }
        return L
    }
    static let rzMin = 4.0, rzBout = 12.0
    /// `annRedimX` : `x` tiré par sa poignée `h` jusqu'au point.
    public static func redimensionner(_ x: Annotation, _ h: String, _ pt: [Double], maj: Bool = false) -> Annotation {
        let S = sorte(x)
        if S == .bouts, let g = x.g {
            let fix = h == "a" ? [g[2], g[3]] : [g[0], g[1]]
            var q = maj ? Array(contrainte("line", fix, pt)[2...]) : pt
            let dx = q[0] - fix[0], dy = q[1] - fix[1], L = hypot(dx, dy), M = rzBout
            if L < M {
                let o = h == "a" ? [g[0], g[1]] : [g[2], g[3]], lo0 = hypot(o[0] - fix[0], o[1] - fix[1]), lo = lo0 != 0 ? lo0 : 1
                let ux = L > 1e-6 ? dx / L : (o[0] - fix[0]) / lo, uy = L > 1e-6 ? dy / L : (o[1] - fix[1]) / lo
                q = [fix[0] + ux * M, fix[1] + uy * M]
                if ux == 0 && uy == 0 { q = [fix[0] + M, fix[1]] }
            }
            q = q.map(r2)
            var o = x; o.g = h == "a" ? [q[0], q[1], g[2], g[3]] : [g[0], g[1], q[0], q[1]]; return o
        }
        guard S == .libre || S == .prop else { return x }
        let bx = boiteNue(x), a = bx[0], b = bx[1], c = bx[2], d = bx[3], w = c - a, ht = d - b
        let W = h.contains("w"), E = h.contains("e"), N = h.contains("n"), So = h.contains("s")
        if S == .libre && !(maj && (W || E) && (N || So)) {
            var x0 = a, y0 = b, x1 = c, y1 = d
            if W { x0 = min(pt[0], c - rzMin) }
            if E { x1 = max(pt[0], a + rzMin) }
            if N { y1 = max(pt[1], b + rzMin) }
            if So { y0 = min(pt[1], d - rzMin) }
            var o = x; o.g = [x0, y0, x1, y1].map(r2); return o
        }
        let ax = W ? c : a, ay = N ? b : d, vx = (W ? a : c) - ax, vy = (N ? d : b) - ay, L2 = vx * vx + vy * vy
        var k = L2 > 0.25 ? ((pt[0] - ax) * vx + (pt[1] - ay) * vy) / L2 : 1
        if x.t == "img" || x.t == "stp" { k = max(k, 12 / ht) } else { k = max(k, rzMin / max(w, ht)) }
        var o = x
        if x.t == "txt" {
            let f0 = Double(x.corps)
            let f = Annotation.corps.reduce(Annotation.corps[0]) { m, v in abs(Double(v) - f0 * k) < abs(Double(m) - f0 * k) ? v : m }
            k = Double(f) / f0; o.pt = f; o.w = Annotation.cran(f)
        }
        func fx(_ v: Double) -> Double { r2(ax + (v - ax) * k) }
        func fy(_ v: Double) -> Double { r2(ay + (v - ay) * k) }
        if let r = x.r { o.r = [fx(r[0]), fy(r[1]), fx(r[2]), fy(r[3])] }
        if let g = x.g { o.g = g.enumerated().map { $0.offset % 2 == 1 ? fy($0.element) : fx($0.element) } }
        if let ps = x.ps { o.ps = ps.map { l in l.enumerated().map { $0.offset % 2 == 1 ? fy($0.element) : fx($0.element) } } }
        return o
    }
    /// `annRzMot` : ce que dit l'étiquette pendant le geste.
    public static func motRedim(_ x0: Annotation, _ x1: Annotation) -> String {
        let S = sorte(x1)
        func e(_ v: Double) -> String { v.isNaN ? "NaN" : v.isInfinite ? (v > 0 ? "Infinity" : "-Infinity") : String(GardeFous.entierSur(v)) }
        func mm(_ v: Double) -> String { e(rond(abs(v) * 25.4 / 72)) }
        if x1.t == "txt" { return "\(x1.corps)\u{a0}pt" }
        if S == .bouts, let g = x1.g { return "\(mm(hypot(g[2] - g[0], g[3] - g[1])))\u{a0}mm" }
        let b0 = boiteNue(x0), b1 = boiteNue(x1)
        if S == .libre { return "\(mm(b1[2] - b1[0]))\u{a0}×\u{a0}\(mm(b1[3] - b1[1]))\u{a0}mm" }
        func mx(_ a: Double, _ b: Double) -> Double { a.isNaN || b.isNaN ? .nan : max(a, b) }   // Math.max propage NaN
        let w0 = mx(b0[2] - b0[0], b0[3] - b0[1]), w1 = mx(b1[2] - b1[0], b1[3] - b1[1])
        return "\(e(rond(100 * w1 / (w0 != 0 ? w0 : 1))))\u{a0}%"
    }
    /// `annNeuvesTxt`.
    public static func neuvesTexte(_ a: Int, _ r: Int) -> String {
        if a == 0 && r == 0 { return "" }
        let ann = a > 1 ? "\(a) nouvelles annotations" : "Une nouvelle annotation", rep = r > 1 ? "\(r) nouvelles réponses" : "Une nouvelle réponse"
        if a != 0 && r != 0 { return ann + " et " + (r > 1 ? "\(r) réponses" : "une réponse") + " sur ce document." }
        return (a != 0 ? ann : rep) + " sur ce document."
    }
    /// `annTour` : des points tournés d'un quart de tour `k`.
    public static func tour(_ a: [Double], _ k0: Int) -> [Double] {
        let k = ((k0 % 4) + 4) % 4
        if k == 0 { return a }
        var o: [Double] = []
        for i in stride(from: 0, to: a.count - 1, by: 2) {
            let x = a[i], y = a[i + 1]
            o += k == 1 ? [y, -x] : k == 2 ? [-x, -y] : [-y, x]
        }
        return o.map { $0 == 0 ? 0 : $0 }
    }
}

// MARK: - L'empreinte du fichier (A1501)

public extension Annotations {
    /// L'empreinte d'un PDF, celle de pdf.js (`fingerprints[0]`) : le premier identifiant du fichier (`/ID` de la
    /// remorque, 16 octets non tous nuls) en hexadécimal ; sans lui, le MD5 de ses 1 024 premiers octets. La même que la
    /// PWA, sans quoi une annotation posée d'un côté serait tenue pour « posée sur un autre fichier » de l'autre.
    static func empreinte(identifiant: [UInt8]?, debut: Data) -> String {
        if let id = identifiant, id.count == 16, id.contains(where: { $0 != 0 }) { return hexa(id) }
        return hexa(md5(Array(debut.prefix(1024))))
    }
    static func hexa(_ o: [UInt8]) -> String {
        let h = Array("0123456789abcdef".utf8)
        return String(decoding: o.flatMap { [h[Int($0 >> 4)], h[Int($0 & 15)]] }, as: UTF8.self)
    }
    /// MD5 (RFC 1321) — seulement pour l'empreinte, jamais pour une sécurité.
    static func md5(_ message: [UInt8]) -> [UInt8] {
        let s: [UInt32] = [7, 12, 17, 22, 7, 12, 17, 22, 7, 12, 17, 22, 7, 12, 17, 22, 5, 9, 14, 20, 5, 9, 14, 20, 5, 9, 14, 20, 5, 9, 14, 20,
                           4, 11, 16, 23, 4, 11, 16, 23, 4, 11, 16, 23, 4, 11, 16, 23, 6, 10, 15, 21, 6, 10, 15, 21, 6, 10, 15, 21, 6, 10, 15, 21]
        let K: [UInt32] = (0..<64).map { UInt32(truncatingIfNeeded: Int64(abs(sin(Double($0 + 1))) * 4294967296.0)) }
        var a0: UInt32 = 0x67452301, b0: UInt32 = 0xefcdab89, c0: UInt32 = 0x98badcfe, d0: UInt32 = 0x10325476
        var m = message
        let bits = UInt64(message.count) * 8
        m.append(0x80)
        while m.count % 64 != 56 { m.append(0) }
        for i in 0..<8 { m.append(UInt8(truncatingIfNeeded: bits >> (8 * UInt64(i)))) }
        for bloc in stride(from: 0, to: m.count, by: 64) {
            var M = [UInt32](repeating: 0, count: 16)
            for i in 0..<16 {
                let j = bloc + i * 4
                M[i] = UInt32(m[j]) | UInt32(m[j + 1]) << 8 | UInt32(m[j + 2]) << 16 | UInt32(m[j + 3]) << 24
            }
            var A = a0, B = b0, C = c0, D = d0
            for i in 0..<64 {
                var F: UInt32, g: Int
                switch i {
                case 0..<16: F = (B & C) | (~B & D); g = i
                case 16..<32: F = (D & B) | (~D & C); g = (5 * i + 1) % 16
                case 32..<48: F = B ^ C ^ D; g = (3 * i + 5) % 16
                default: F = C ^ (B | ~D); g = (7 * i) % 16
                }
                F = F &+ A &+ K[i] &+ M[g]
                A = D; D = C; C = B
                B = B &+ ((F << s[i]) | (F >> (32 - s[i])))
            }
            a0 = a0 &+ A; b0 = b0 &+ B; c0 = c0 &+ C; d0 = d0 &+ D
        }
        return [a0, b0, c0, d0].flatMap { v in (0..<4).map { UInt8(truncatingIfNeeded: v >> (8 * UInt32($0))) } }
    }
}
