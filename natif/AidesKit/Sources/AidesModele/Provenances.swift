import Foundation

// D'OÙ VIENT UNE LIGNE (A1583 côté PWA, A2152 ici) — le format commun de `docs/formats/sources-lignes.md`, tenu des deux
// côtés par les mêmes exemples (`docs/formats/sources-lignes.json`). Une provenance dit d'où vient une ligne, jamais
// qu'elle est juste ; l'app ne l'affiche pas encore, elle la GARDE.
//
// `nil` et `[]` ne disent pas la même chose : clé absente = « je ne connais pas les sources » (le serveur remet alors
// l'ancienne valeur, A1588), liste vide = « retirées exprès ». On n'écrit donc jamais `[]` de soi-même.

/// Une source (`srcSan`). Les noms du format : k, d, f, p, g, a, q, n, u, e, l, at.
public struct Provenance: Sendable, Hashable {
    public var sorte: String             // `k` : pdf, tab, pub, proto, note, ou une sorte plus récente
    public var document: String?         // `d`
    public var empreinte: String?        // `f`
    public var page: Int?                // `p`, comptée de 0
    public var places: [Double]?         // `g` : 8 nombres par ligne de texte
    public var annotation: String?       // `a`
    public var citation: String?         // `q` : le texte d'origine, mot pour mot
    public var nom: String?              // `n`
    public var publication: String?      // `u`
    public var element: String?          // `e`
    public var ligne: String?            // `l`
    public var noteeLe: Double?          // `at`

    public static let parLigneMax = 5, examinees = 50, placesMax = 160

    public init?(_ x: JSON) {
        guard let o = x.objet, let k = o["k"]?.chaine, (1...12).contains(k.utf8.count),
              k.utf8.allSatisfy({ (0x61...0x7A).contains($0) }) else { return nil }
        sorte = k
        document = GardeFous.reference(o["d"] ?? .null)
        if let f = o["f"]?.chaine, (8...64).contains(f.utf8.count), f.utf8.allSatisfy(Self.alphanum) { empreinte = f }
        if let p = o["p"]?.nombre, p == p.rounded(), (0...9999).contains(p) { page = Int(p) }
        if let g = o["g"]?.tableau, !g.isEmpty, g.count % 8 == 0, g.count <= Self.placesMax {
            let n = g.compactMap(\.nombre)
            if n.count == g.count, n.allSatisfy({ $0.isFinite && abs($0) < 1e6 }) { places = n }
        }
        annotation = GardeFous.reference(o["a"] ?? .null)
        citation = Self.texte(o["q"], 600)
        nom = Self.texte(o["n"], 200)
        if let u = o["u"]?.chaine, (1...80).contains(u.utf8.count),
           u.utf8.allSatisfy({ Self.alphanum($0) || [0x3A, 0x2E, 0x5F, 0x2D].contains($0) }) { publication = u }
        element = GardeFous.reference(o["e"] ?? .null)
        ligne = GardeFous.reference(o["l"] ?? .null)
        if let at = o["at"]?.nombre, at.isFinite, at > 0, at < 1e14 { noteeLe = at.rounded(.down) }
        let ok: Bool
        switch k {
        case "pdf", "tab": ok = document != nil || citation != nil || nom != nil
        case "pub": ok = publication != nil || nom != nil
        case "proto": ok = element != nil || citation != nil
        default: ok = citation != nil || nom != nil || document != nil || publication != nil || element != nil
        }
        guard ok else { return nil }
    }

    /// `srcsSan` : cinq au plus, les cinquante premières examinées.
    static func liste(_ x: JSON?) -> [Provenance] {
        Array((x?.tableau ?? []).prefix(examinees).compactMap { Provenance($0) }.prefix(parLigneMax))
    }
    /// `srcField` : `[]` reçu reste `[]` ; une liste dont rien n'est valable redevient absente.
    static func champ(_ x: JSON?) -> [Provenance]? {
        let l = liste(x)
        return l.isEmpty && !(x?.tableau?.isEmpty ?? false) ? nil : l
    }

    public var json: JSON {
        var o: [String: JSON] = ["k": .string(sorte)]
        for (k, v) in [("d", document), ("f", empreinte), ("a", annotation), ("q", citation), ("n", nom), ("u", publication), ("e", element), ("l", ligne)] {
            if let v { o[k] = .string(v) }
        }
        if let page { o["p"] = .number(Double(page)) }
        if let places { o["g"] = .array(places.map(JSON.number)) }
        if let noteeLe { o["at"] = .number(noteeLe) }
        return .object(o)
    }

    private static func alphanum(_ c: UInt8) -> Bool { (0x30...0x39).contains(c) || (0x41...0x5A).contains(c) || (0x61...0x7A).contains(c) }

    /// `srcTxt` : sans blancs aux bouts (ceux de JavaScript), coupé, puis sans blanc au bout de la coupe ; nil si vide.
    static func texte(_ x: JSON?, _ max: Int) -> String? {
        guard let s = x?.chaine else { return nil }
        let t = rogne(GardeFous.texte(rogne(s), max: max))
        return t.isEmpty ? nil : t
    }
    private static func rogne(_ s: String) -> String {
        let u = s.utf16
        guard let a = u.firstIndex(where: { !Annotations.blanc($0) }), let z = u.lastIndex(where: { !Annotations.blanc($0) }) else { return "" }
        return String(s[a...z])
    }
}

/// Une ligne sourcée d'un protocole (`lines`). Le texte du protocole ne porte aucune marque : elle se retrouve par `t`.
public struct LigneSourcee: Sendable, Hashable, Identifiable {
    public var id: String
    public var texte: String             // `t`, telle qu'elle était écrite
    public var section: String?          // `h`
    public var provenances: [Provenance] // `s`

    public static let lignesMax = 600, examinees = 5000, totalMax = 400_000

    public var json: JSON {
        var o: [String: JSON] = ["id": .string(id), "t": .string(texte), "s": .array(provenances.map(\.json))]
        if let section { o["h"] = .string(section) }
        return .object(o)
    }

    /// `linesSan`.
    static func liste(_ x: JSON?) -> [LigneSourcee] {
        var vus = Set<String>(), out: [LigneSourcee] = [], total = 0
        for l in (x?.tableau ?? []).prefix(examinees) {
            if out.count >= lignesMax { break }
            guard let t = Provenance.texte(l["t"], 240) else { continue }
            let s = Provenance.liste(l["s"])
            guard !s.isEmpty else { continue }
            var id = GardeFous.reference(l["id"]) ?? Identifiant.nouveau("l")
            while vus.contains(id) { id = Identifiant.nouveau("l") }
            let n = LigneSourcee(id: id, texte: t, section: Provenance.texte(l["h"], 120), provenances: s)
            // La longueur de `JSON.stringify`, en unités UTF-16.
            total += String(decoding: n.json.ecrire(), as: UTF8.self).utf16.count
            if total > totalMax { break }
            vus.insert(id); out.append(n)
        }
        return out
    }
    static func champ(_ x: JSON?) -> [LigneSourcee]? {
        let l = liste(x)
        return l.isEmpty && !(x?.tableau?.isEmpty ?? false) ? nil : l
    }
}

// MARK: - Ce qui suit un identifiant, ce qui se complète

extension Provenance {
    /// `srcDocs` : un document change d'identifiant, sa source suit ; il n'est pas venu (`perdu`), elle perd le lien et
    /// garde son texte, son nom et sa page (A669 : jamais accrochée à un document d'ici qui porterait le même id).
    mutating func suivreDocument(_ chg: [String: String], perdu: (String) -> Bool) {
        guard let d = document else { return }
        if let n = chg[d] { document = n } else if perdu(d) {
            document = nil
            if citation == nil && nom == nil { nom = sorte == "tab" ? "Tableau" : "Document" }
        }
    }
}

extension Aide {
    /// Toutes les provenances de l'aide : étapes, blocs, minuteurs, compteurs (`SRC_PORTE`).
    public mutating func modifierProvenances(_ geste: (inout Provenance) -> Void) {
        func sur(_ l: inout [Provenance]?) { guard var x = l else { return }; for i in x.indices { geste(&x[i]) }; l = x }
        for i in items.indices { sur(&items[i].provenances) }
        for i in blocs.indices { sur(&blocs[i].provenances) }
        for i in minuteurs.indices { sur(&minuteurs[i].provenances) }
        for i in compteurs.indices { sur(&compteurs[i].provenances) }
    }

    /// Ce que l'aide ne connaît pas (`nil`) est repris de `a`, par identité — la règle du serveur (A1588). `[]` reste `[]`.
    public mutating func completerProvenances(de a: Aide) {
        func table<T: Identifiable>(_ l: [T], _ k: KeyPath<T, [Provenance]?>) -> [String: [Provenance]] where T.ID == String {
            var r: [String: [Provenance]] = [:]
            for x in l { if let s = x[keyPath: k], !s.isEmpty { r[x.id] = s } }
            return r
        }
        func sur<T: Identifiable>(_ l: inout [T], _ k: WritableKeyPath<T, [Provenance]?>, _ de: [T]) where T.ID == String {
            let t = table(de, k)
            guard !t.isEmpty else { return }
            for i in l.indices where l[i][keyPath: k] == nil { l[i][keyPath: k] = t[l[i].id] }
        }
        sur(&items, \.provenances, a.items); sur(&blocs, \.provenances, a.blocs)
        sur(&minuteurs, \.provenances, a.minuteurs); sur(&compteurs, \.provenances, a.compteurs)
    }

    /// L'aide sans ses provenances : ce qui part à un invité (règle 15) ou au poignet.
    public var sansProvenances: Aide {
        var x = self
        for i in x.items.indices { x.items[i].provenances = nil }
        for i in x.blocs.indices { x.blocs[i].provenances = nil }
        for i in x.minuteurs.indices { x.minuteurs[i].provenances = nil }
        for i in x.compteurs.indices { x.compteurs[i].provenances = nil }
        return x
    }

    public mutating func suivreDocuments(_ chg: [(String, String)], perdu: (String) -> Bool) {
        let m = Dictionary(chg, uniquingKeysWith: { $1 })
        modifierProvenances { $0.suivreDocument(m, perdu: perdu) }
    }
}

extension Protocole {
    public mutating func modifierProvenances(_ geste: (inout Provenance) -> Void) {
        guard var l = lignes else { return }
        for i in l.indices { for j in l[i].provenances.indices { geste(&l[i].provenances[j]) } }
        lignes = l
    }
    public mutating func completerProvenances(de p: Protocole) {
        if lignes == nil, let l = p.lignes, !l.isEmpty { lignes = l }
    }
    public mutating func suivreDocuments(_ chg: [(String, String)], perdu: (String) -> Bool) {
        let m = Dictionary(chg, uniquingKeysWith: { $1 })
        modifierProvenances { $0.suivreDocument(m, perdu: perdu) }
    }
}
