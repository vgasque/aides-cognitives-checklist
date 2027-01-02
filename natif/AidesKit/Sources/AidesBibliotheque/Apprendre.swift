import Foundation
import AidesModele

// APPRENDRE — LA RÉVISION SANS IA (A853, A866, A1039, A1552, A1581 de la PWA ; A2201 ici). Des exercices tirés du TEXTE
// d'une aide ou d'un protocole, par le code seul : rien n'est inventé, rien ne part de l'appareil, tout marche hors ligne.
// Port pur des fonctions `appr*` de la PWA, comparé à elle par `natif/outils/vecteurs-apprendre.mjs` : la même semaine tire
// le même élément et la même séance sur les deux clients.

/// Un exercice. `trou` : des valeurs chiffrées masquées ; `ordre` : les étapes d'un bloc mélangées ; `libre` : une question
/// ouverte, qu'on juge soi-même devant le texte.
public struct Exercice: Sendable, Hashable, Identifiable {
    public enum Sorte: String, Sendable { case trou, ordre, libre }
    public var k: Sorte
    /// Stable, pour retrouver un exercice manqué.
    public var id: String
    /// Le bloc ou la section, en clair.
    public var ctx: String
    /// Ce qui précède une ligne qui ne se comprend pas seule (A1039).
    public var avant: [String] = []
    public var parts: [String] = []
    public var vals: [String] = []
    /// Une étape à deux colonnes : « Tamponnade → ____ » (A953).
    public var face = ""
    public var q = ""
    /// Ce que le texte dit, ligne à ligne, et le même en Markdown (vide : une seule ligne).
    public var rep: [String] = []
    public var md = ""
    /// `ordre` : les étapes dans l'ordre du texte, l'ordre mélangé montré, et s'il y en avait plus de sept.
    public var etapes: [String] = []
    public var melange: [Int] = []
    public var tronque = false
    /// Écrit par l'IA (A878), ou un cas clinique fictif (A855).
    public var ia = false
    public var cas: InfoCas?

    public init(k: Sorte, id: String, ctx: String) { self.k = k; self.id = id; self.ctx = ctx }

    /// La forme de la PWA, pour comparer les deux.
    public var json: JSON {
        func t(_ l: [String]) -> JSON { .array(l.map(JSON.string)) }
        var o: [String: JSON] = ["k": .string(k.rawValue), "id": .string(id), "ctx": .string(ctx)]
        switch k {
        case .trou: o["avant"] = t(avant); o["parts"] = t(parts); o["vals"] = t(vals)
        case .ordre: o["tr"] = .bool(tronque); o["steps"] = t(etapes)
        case .libre: o["face"] = .string(face); o["q"] = .string(q); o["rep"] = t(rep); o["md"] = .string(md)
        }
        return .object(o)
    }
}

/// Ce qu'on s'est donné : « Je l'avais », « En partie », « Non ».
public enum Jugement: String, Sendable, Codable { case ok, part, no }

/// Une valeur tapée, comparée à celle du texte.
public enum Verdict: String, Sendable { case ok, unite, non }

public enum Apprendre {
    static let unites = #"g/dL|g/dl|mg/dL|mg/dl|mg/L|mg/l|µg/L|μg/L|ng/mL|ng/ml|mEq/L|UI/L|mg/kg/h|µg/kg/min|μg/kg/min|mg/kg|µg/kg|μg/kg|mL/kg|ml/kg|J/kg|UI/kg|mmol/L|mmol/l|g/L|g/l|L/min|l/min|mL/h|ml/h|mmHg|mmol|mcg|mg|µg|μg|mL|ml|UI|kPa|bpm|/min|min|mois|ans|kg|cm|mm|°C|g|L|J|G|h|H|s|%"#
    static let nombre = #"(?:[0-9]{1,3}(?:[ \u00a0\u202f][0-9]{3})+|[0-9]+)(?:[.,][0-9]+)?"#
    static let S = #"[\t\n\u000B\f\r \u00A0\u1680\u2000-\u200A\u2028\u2029\u202F\u205F\u3000\uFEFF]"#

    struct Rx: @unchecked Sendable {
        let r: NSRegularExpression
        init(_ p: String, _ o: NSRegularExpression.Options = []) { r = try! NSRegularExpression(pattern: p.replacingOccurrences(of: "\\s", with: Apprendre.S), options: o) }
        func dans(_ s: String) -> [NSTextCheckingResult] { r.matches(in: s, range: NSRange(location: 0, length: (s as NSString).length)) }
        func t(_ s: String) -> Bool { r.firstMatch(in: s, range: NSRange(location: 0, length: (s as NSString).length)) != nil }
        func rep(_ s: String, _ m: String) -> String { r.stringByReplacingMatches(in: s, range: NSRange(location: 0, length: (s as NSString).length), withTemplate: m) }
    }
    static let numRx = Rx("(^|[^A-Za-zÀ-ÿ0-9.,/])(" + nombre + "(?:\\s?(?:à|-|–)\\s?" + nombre + ")?\\s?(?:" + unites + "))(?![A-Za-zÀ-ÿ0-9])")
    static let blancs = Rx("\\s+")
    static let bords = Rx("^\\s+|\\s+\\z")
    static let lienRx = Rx("^(?:ou|et|sauf|mais|ni|dont|soit|sinon)(?![A-Za-zÀ-ÿ0-9'’])", .caseInsensitive)
    static let condRx = Rx("^(?:si|puis|avec|sans)(?![A-Za-zÀ-ÿ0-9'’])", .caseInsensitive)
    static let listeRx = Rx("^\\s*(?:[-*+]|[0-9]{1,3}[.)])\\s+")
    static let minuscule = Rx("^[a-zà-ÿ]")
    static let intro1 = Rx(#":\s*(?:\*\*)?\s*\z"#), intro2 = Rx(#"^\s*\*\*[^*]+\*\*\s*:?\s*\z"#), intro3 = Rx(#"^#{4,6}\s"#)
    static let titreRx = Rx(#"^(#{1,3})\s+(.+)\z"#)
    static let dieses = Rx(#"^#{1,6}\s+"#)
    static let teteNum = Rx(#"^[0-9]+(?:\.[0-9]+)?(?:-[0-9]+(?:\.[0-9]+)?)?"#)

    public static func trim(_ s: String) -> String { bords.rep(s, "") }
    static func long(_ s: String) -> Int { s.utf16.count }
    /// Les `n` premières unités UTF-16, sans couper une paire.
    public static func prefixe(_ s: String, _ n: Int) -> String {
        guard long(s) > n else { return s }
        var u = Array(s.utf16.prefix(n))
        if let d = u.last, UTF16.isLeadSurrogate(d) { u.removeLast() }
        return String(decoding: u, as: UTF16.self)
    }
    /// `mdStrip` d'une ligne ou d'un texte : les lignes se recollent par une espace.
    static func nu(_ s: String) -> String { TexteRedige.sansBalises(s).replacingOccurrences(of: "\n", with: " ") }
    /// `apprTxt` : le texte d'une étape ou d'un titre, sans ses marques.
    public static func texteNu(_ s: String) -> String { trim(blancs.rep(nu(s), " ")) }

    // MARK: - Les valeurs chiffrées

    /// `apprNums` : les valeurs chiffrées d'un texte avec leur unité, telles qu'écrites (place en UTF-16).
    public static func valeurs(_ s: String) -> [(v: String, a: Int)] {
        let ns = s as NSString
        return numRx.dans(s).map { let g = $0.range(at: 2); return (ns.substring(with: g), g.location) }
    }

    /// `apprTrou` : les deux premières valeurs au plus remplacées par un blanc ; rien si le texte n'en porte pas.
    public static func trous(_ s: String) -> (parts: [String], vals: [String])? {
        let n = valeurs(s).prefix(2)
        guard !n.isEmpty else { return nil }
        let ns = s as NSString
        var parts: [String] = [], p = 0
        for x in n { parts.append(ns.substring(with: NSRange(location: p, length: x.a - p))); p = x.a + (x.v as NSString).length }
        parts.append(ns.substring(from: p))
        return (parts, n.map(\.v))
    }

    /// `apprMatch` : nombre ET unité, à la lettre (aux espaces, à la casse et à la virgule près). `unite` quand seule l'unité
    /// diffère : l'app montre les deux et laisse juger, elle ne convertit JAMAIS.
    public static func compare(attendu: String, donne: String) -> Verdict {
        func n(_ x: String) -> String {
            blancs.rep(x.lowercased(), "").replacingOccurrences(of: ",", with: ".").replacingOccurrences(of: "–", with: "-")
                .replacingOccurrences(of: "à", with: "-").replacingOccurrences(of: "μ", with: "µ", options: .literal)
        }
        let a = n(attendu), d = n(donne)
        if d.isEmpty { return .non }
        if a == d { return .ok }
        func num(_ x: String) -> String { teteNum.dans(x).first.map { (x as NSString).substring(with: $0.range) } ?? "" }
        let na = num(a)
        return !na.isEmpty && na == num(d) ? .unite : .non
    }

    // MARK: - Ce qui précède (A1039)

    static func coupe(_ s: String) -> String {
        guard long(s) > 80 else { return s }
        var t = prefixe(s, 79)
        while let c = t.unicodeScalars.last, blancs.t(String(c)) { t.unicodeScalars.removeLast() }
        return t + "…"
    }

    /// `apprAvant` : les lignes qui font comprendre une rangée de liste ou une suite de phrase ; nil quand elle ne se
    /// comprend pas seule et que rien ne la précède — alors, pas d'exercice.
    public static func avant(_ R: [String], _ j: Int) -> [String]? {
        let raw = R.indices.contains(j) ? R[j] : "", s = trim(nu(raw)), liste = listeRx.t(raw), lien = lienRx.t(s)
        if !liste && !lien && !condRx.t(s) && !minuscule.t(s) { return [] }
        func intro(_ r: String) -> Bool { intro1.t(r) || intro2.t(r) || intro3.t(r) }
        func vide(_ i: Int) -> Bool { trim(R[i]).isEmpty }
        var h = j
        while h > 0 && !vide(h - 1) { h -= 1 }
        var tete = -1
        if h < j && (!listeRx.t(R[h]) || intro(R[h])) { tete = h } else {
            var k = h - 1
            while k >= 0 && vide(k) { k -= 1 }
            if k >= 0 && intro(R[k]) && !listeRx.t(R[k]) { tete = k }
        }
        var idx: [Int] = tete >= 0 ? [tete] : []
        var k = j - 1
        while k >= h && idx.count < 2 {
            if k != tete && !trim(nu(R[k])).isEmpty {
                if tete >= 0 { idx.append(k); break }
                idx.insert(k, at: 0)
            }
            k -= 1
        }
        idx.sort()
        var out: [String] = []
        for (x, k) in idx.enumerated() {
            if x > 0 && k > idx[x - 1] + 1 { out.append("…") }
            out.append(coupe(trim(dieses.rep(nu(R[k]), ""))))
        }
        return lien && out.isEmpty ? nil : out
    }

    // MARK: - Les exercices d'un élément

    private static func ligne(_ it: Item) -> String {
        let e = texteNu(it.attendu)
        return texteNu(it.faire) + (e.isEmpty ? "" : " : " + e)
    }

    /// `apprExos`.
    public static func exercices(_ e: Element) -> [Exercice] {
        switch e { case .aide(let a): exercices(a); case .protocole(let p): exercices(p) }
    }

    static func exercices(_ a: Aide) -> [Exercice] {
        var out: [Exercice] = [], pris = Set<String>()
        for b in a.blocs where b.nature != .decision {
            let ctx = texteNu(b.titre), its = a.items(du: b).filter { !texteNu($0.faire).isEmpty }
            its.forEach { pris.insert($0.id) }
            for (j, it) in its.enumerated() {
                let l = ligne(it), att = texteNu(it.attendu)
                if let t = trous(l) {
                    let lien = lienRx.t(texteNu(it.faire))
                    if lien && j == 0 { continue }
                    var x = Exercice(k: .trou, id: "t" + it.id, ctx: ctx)
                    x.avant = lien ? [coupe(ligne(its[j - 1]))] : []; x.parts = t.parts; x.vals = t.vals
                    out.append(x)
                } else if !att.isEmpty {
                    var x = Exercice(k: .libre, id: "r" + it.id, ctx: ctx)
                    x.face = texteNu(it.faire); x.q = "«\u{a0}\(x.face)\u{a0}»\u{a0}: qu’écrit l’aide en face\u{a0}?"; x.rep = [att]
                    out.append(x)
                }
            }
            if its.count >= 3 && b.nature != .revue {
                var x = Exercice(k: .ordre, id: "o" + b.id, ctx: ctx)
                x.tronque = its.count > 7; x.etapes = its.prefix(7).map { texteNu($0.faire) }
                out.append(x)
            }
            if its.count >= 2 && !ctx.isEmpty {
                var x = Exercice(k: .libre, id: "l" + b.id, ctx: "")
                x.q = "«\u{a0}\(ctx)\u{a0}»\u{a0}: que faites-vous\u{a0}?"
                x.rep = its.prefix(12).map(ligne); x.md = x.rep.map { "- " + $0 }.joined(separator: "\n")
                out.append(x)
            }
        }
        // Les repères posologiques, hors de tout bloc : le cœur du texte à trous.
        for it in a.items where it.role == .repere && !pris.contains(it.id) && !texteNu(it.faire).isEmpty {
            guard let t = trous(ligne(it)) else { continue }
            var x = Exercice(k: .trou, id: "t" + it.id, ctx: "Repères posologiques")
            x.parts = t.parts; x.vals = t.vals
            out.append(x)
        }
        return out
    }

    static func exercices(_ p: Protocole) -> [Exercice] {
        var out: [Exercice] = [], titre = "", lignes: [String] = [], n = 0, niv = ["", "", ""]
        let doc = texteNu(p.titre)
        func clos() {
            let nues = lignes.map { trim(nu($0)) }, L = nues.filter { !$0.isEmpty }
            if !titre.isEmpty && !L.isEmpty && (L.count >= 2 || long(L.joined(separator: " ")) >= 60) {
                var x = Exercice(k: .libre, id: "s\(n)", ctx: "")
                x.q = "«\u{a0}\(titre)\u{a0}»\u{a0}: que retenez-vous\u{a0}?"
                x.rep = Array(L.prefix(12)); x.md = prefixe(trim(lignes.joined(separator: "\n")), 8000)
                out.append(x)
            }
            var i = -1
            for (j, l) in nues.enumerated() where !l.isEmpty {
                i += 1
                guard long(l) <= 220, let t = trous(l), let av = avant(lignes, j) else { continue }
                var x = Exercice(k: .trou, id: "t\(n)_\(i)", ctx: titre)
                x.avant = av; x.parts = t.parts; x.vals = t.vals
                out.append(x)
            }
            lignes = []
        }
        for l in decoupe(p.texte) {
            guard l.hasPrefix("#"), let m = titreRx.dans(l).first else { lignes.append(l); continue }
            clos(); n += 1
            let d = m.range(at: 1).length, tx = trim(nu((l as NSString).substring(with: m.range(at: 2))))
            niv[d - 1] = tx
            for i in d..<3 { niv[i] = "" }
            let par = d > 1 ? niv[0..<(d - 1)].reversed().first { !$0.isEmpty && $0 != doc } ?? "" : ""
            titre = (par.isEmpty ? "" : par + " › ") + tx
        }
        clos()
        return out
    }

    // MARK: - Le tirage

    /// `apprRng` : le même tirage pour la même graine, sur tous les appareils.
    public struct Tirage {
        var h: UInt32 = 2166136261
        public init(_ graine: String) { for u in graine.utf16 { h ^= UInt32(u); h = h &* 16777619 } }
        public mutating func suivant() -> Double {
            h ^= h << 13; h ^= h >> 17; h ^= h << 5
            return Double(h % 100000) / 100000
        }
        public mutating func melange<T>(_ a: [T]) -> [T] {
            var a = a, i = a.count - 1
            while i > 0 { a.swapAt(i, Int((suivant() * Double(i + 1)).rounded(.down))); i -= 1 }
            return a
        }
    }

    /// `apprPick` : ce qui a été manqué d'abord, puis un mélange des trois formes, huit au plus (deux « ordre », quatre des
    /// autres). L'ordre mélangé n'est jamais l'ordre juste.
    public static func seance(_ exos: [Exercice], resultats: [String: Jugement], graine: String, max: Int = 8) -> [Exercice] {
        var R = Tirage(graine)
        func rang(_ x: Exercice) -> Int { switch resultats[x.id] { case .no: 0; case .part: 1; case .ok: 3; case nil: 2 } }
        let tri = R.melange(exos).enumerated().sorted { (rang($0.element), $0.offset) < (rang($1.element), $1.offset) }.map(\.element)
        var par: [Exercice.Sorte: Int] = [:], out: [Exercice] = []
        for var x in tri where out.count < max {
            guard par[x.k, default: 0] < (x.k == .ordre ? 2 : 4) else { continue }
            par[x.k, default: 0] += 1
            if x.k == .ordre {
                x.melange = R.melange(Array(x.etapes.indices))
                if x.melange == Array(x.etapes.indices) { x.melange.append(x.melange.removeFirst()) }
            }
            out.append(x)
        }
        return out
    }

    /// `apprWeek` : « 2026-53 », la semaine ISO 8601 du jour local.
    public static func semaine(_ d: Date = .now, fuseau: TimeZone = .current) -> String {
        var c = Calendar(identifier: .iso8601); c.timeZone = fuseau
        let x = c.dateComponents([.yearForWeekOfYear, .weekOfYear], from: d)
        return "\(x.yearForWeekOfYear ?? 0)-\(x.weekOfYear ?? 0)"
    }

    /// `apprSujet` : le sujet de la semaine, par rotation ; ce qu'on a écarté est sauté. `ids` : déjà triés.
    public static func sujet(_ ids: [String], ecartes: Set<String>, semaine: String) -> String? {
        let w = semaine.split(separator: "-").compactMap { Int($0) }
        guard !ids.isEmpty, w.count == 2 else { return nil }
        let i0 = (w[0] * 53 + w[1]) % ids.count
        return (0..<ids.count).lazy.map { ids[(i0 + $0) % ids.count] }.first { !ecartes.contains($0) }
    }

    /// L'ordre de `localeCompare` sur des identifiants (`[A-Za-z0-9_-]`) : « _ », « - », les chiffres, puis les lettres, la
    /// minuscule avant la majuscule à lettre égale. Le sujet de la semaine en dépend, et il est le même sur les deux clients.
    public static func avantDansLOrdre(_ a: String, _ b: String) -> Bool {
        func cle(_ c: UInt8) -> Int {
            switch c {
            case 0x5F: 0
            case 0x2D: 1
            case 0x30...0x39: 2 + Int(c - 0x30)
            default: 12 + Int((c | 0x20) - 0x61)
            }
        }
        let x = Array(a.utf8), y = Array(b.utf8)
        for (p, q) in zip(x, y) where cle(p) != cle(q) { return cle(p) < cle(q) }
        if x.count != y.count { return x.count < y.count }
        for (p, q) in zip(x, y) where p != q { return p > q }
        return false
    }

    /// Le texte montré en correction, sans ses images ni ses vidéos : on compare des mots (A905).
    public static func sansMedias(_ s: String) -> String { mediaRx.rep(s, "") }
    static let mediaRx = Rx(#"!\[[^\]\n]{0,300}\]\((?:img|vid):[^) \t\n]{1,80}\)(?:\{[^}\n]{0,200}\})?"#)

    // MARK: - Le texte d'un élément

    /// `iaTexte` : l'élément en clair, ligne à ligne (ce qu'une séance suit pour savoir si le texte a changé).
    public static func texte(_ e: Element) -> String {
        var L = [texteNu(e.titre)]
        switch e {
        case .aide(let a):
            var pris = Set<String>()
            for b in a.blocs {
                let t = texteNu(b.titre), q = texteNu(b.question ?? "")
                // `apprTxt(b.title||b.question)||'Bloc'` : un titre fait d'espaces ne laisse pas la place à la question.
                let nom = b.titre.isEmpty ? q : t
                L += ["", nom.isEmpty ? "Bloc" : nom]
                if b.nature == .decision {
                    if !q.isEmpty && !t.isEmpty { L.append(q) }
                    for o in b.options ?? [] { let l = texteNu(o.libelle); if !l.isEmpty { L.append("- " + l) } }
                } else {
                    for it in a.items(du: b) where !texteNu(it.faire).isEmpty { pris.insert(it.id); L.append("- " + ligne(it)) }
                }
            }
            let roles: [(Role, String)] = [(.critere, "Critères d’entrée"), (.surveiller, "À vérifier"), (.repere, "Repères posologiques"),
                                           (.differentiel, "Diagnostics différentiels"), (.faire, "À ne pas oublier")]
            for (r, nom) in roles {
                let its = a.items.filter { $0.role == r && !pris.contains($0.id) && !texteNu($0.faire).isEmpty }
                if !its.isEmpty { L += ["", nom] + its.map { "- " + ligne($0) } }
            }
        case .protocole(let p):
            L += ["", trim(Self.troisLignes.rep(decoupe(p.texte).map { trim(nu($0)) }.joined(separator: "\n"), "\n\n"))]
        }
        return prefixe(L.joined(separator: "\n"), 24000)
    }
    /// Un texte collé de Windows : « \r\n » est UN caractère pour Swift, et ne se coupe pas à « \n ».
    static func decoupe(_ s: String) -> [String] { s.replacingOccurrences(of: "\r\n", with: "\n").components(separatedBy: "\n") }
    static let troisLignes = Rx("\n{3,}")
}
