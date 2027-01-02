import Foundation
import AidesModele

/// L'ÉTAT DU COMPTE, FORMAT COMMUN (A2220-A2223, `docs/formats/etat-compte.md` ; A2207 ici) : les lectures de l'IA (`lec`),
/// la révision (`appr`) et les textes « À traiter » (`ia_textes`). Port de `etat-compte.mjs`, comparé aux mêmes exemples
/// (`etat-compte.json`). Il travaille sur le JSON déjà nettoyé : chaque type a son entrée unique.
public enum EtatCompte {
    public static let max = EtatVeille.tailleMax, lecturesMax = 40, resultatsMax = 4000, seancesMax = 30, ecartesMax = 500, chapitresMax = 300, horsLieuMax = 500
    static let listes: [(k: String, n: Int)] = [("cas", 6), ("lib", 12), ("pm", 20)]
    public struct Fusion: Sendable, Equatable { public var v: JSON, change: Bool, pousse: Bool }

    public static func longueur(_ v: JSON) -> Int { EtatVeille.taille(v) }
    static func avant(_ a: String, _ b: String) -> Bool { EtatVeille.avant(a, b) }

    private typealias O = [String: JSON]
    private static func n(_ v: JSON) -> Double { v.nombre ?? 0 }
    /// Les plus récentes d'abord, puis par clé.
    private static func recents(_ o: O, _ d: (String) -> Double) -> [String] {
        o.keys.map { ($0, d($0)) }.sorted { $0.1 != $1.1 ? $0.1 > $1.1 : avant($0.0, $1.0) }.map(\.0)
    }
    private static func garde(_ o: O, _ max: Int, _ d: (String) -> Double) -> O {
        o.count <= max ? o : Dictionary(uniqueKeysWithValues: recents(o, d).prefix(max).map { ($0, o[$0]!) })
    }
    /// À date égale, la version du compte reste.
    private static func parDate(_ l: O, _ r: O, _ d: String) -> O { r.merging(l) { b, a in n(a[d]) > n(b[d]) ? a : b } }
    /// Jusqu'à la première qui ne tient plus : chaque paire compte `"clé":valeur,`.
    private static func tient(_ o: O, _ base: Int, _ max: Int) -> O {
        var t = base, s: O = [:]
        for k in recents(o, { n(o[$0]!["at"]) }) {
            t += longueur(.string(k)) + 2 + longueur(o[k]!) + 2
            if t > max { break }
            s[k] = o[k]
        }
        return s
    }
    private static func fin(_ l: JSON, _ r: JSON?, _ v: JSON, _ out: JSON) -> Fusion { Fusion(v: v, change: v != l, pousse: r == nil || out != r) }

    // MARK: - Les lectures

    public static func lecturesAEnvoyer(_ x: JSON, max: Int = max) -> JSON {
        let L = x["L"].objet ?? [:]
        return ["L": .object(tient(garde(L, lecturesMax) { n(L[$0]!["at"]) }, longueur(["L": .object([:])]), max))]
    }
    public static func lectures(_ ici: JSON?, _ compte: JSON?, max: Int = max) -> Fusion {
        let vide: JSON = ["L": .object([:])], l = ici ?? vide, r = compte ?? vide
        let m = parDate(l["L"].objet ?? [:], r["L"].objet ?? [:], "at")
        let v: JSON = ["L": .object(garde(m, lecturesMax) { n(m[$0]!["at"]) })]
        return fin(l, r, v, lecturesAEnvoyer(v, max: max))
    }

    // MARK: - La révision

    /// Un document complet : les champs absents vides, les anciennes listes de textes datées par leur rang.
    static func revision(_ x: JSON?) -> JSON {
        var o: O = ["cu": 0, "mode": "sans", "lieu": "", "src": "", "res": .object([:]), "his": .array([]), "non": .object([:]), "nou": .object([:]),
                    "cas": .array([]), "lib": .array([]), "pm": .array([]), "ch": .object([:]), "hl": .object([:])]
        o.merge(x?.objet ?? [:]) { _, b in b }
        for (k, _) in listes {
            o[k] = .array((o[k]?.tableau ?? []).enumerated().map { i, v in v.chaine == nil ? v : ["v": v, "at": .number(Double(i + 1))] })
        }
        o["sem"] = .object(["w": "", "f": .object([:]), "c": .object([:])].merging(x?["sem"].objet ?? [:]) { _, b in b })
        return .object(o)
    }
    private static func liste(_ l: JSON, _ r: JSON, _ max: Int) -> JSON {
        var m: [String: Double] = [:]
        for e in (l.tableau ?? []) + (r.tableau ?? []) { if let v = e["v"].chaine { m[v] = Swift.max(m[v] ?? 0, n(e["at"])) } }
        return .array(m.sorted { $0.value != $1.value ? $0.value < $1.value : avant($0.key, $1.key) }.suffix(max).map { ["v": .string($0.key), "at": .number($0.value)] })
    }
    /// Le rang d'une semaine ISO (« 2026-53 »), pour comparer d'une année à l'autre ; −1 : ce n'en est pas une.
    static func rang(_ w: String) -> Int {
        let p = w.split(separator: "-", omittingEmptySubsequences: false)
        guard p.count == 2, p[0].utf8.count == 4, (1...2).contains(p[1].utf8.count), w.utf8.allSatisfy({ $0 == 0x2D || (0x30...0x39).contains($0) }), let a = Int(p[0]), let s = Int(p[1]) else { return -1 }
        // Le nombre de jours du 1970-01-01 au 4 janvier de l'année, puis le lundi de cette semaine.
        let y = a - 1, j4 = 365 * (a - 1970) + (y / 4 - y / 100 + y / 400) - (1969 / 4 - 1969 / 100 + 1969 / 400) + 3
        let lundi = j4 - (((j4 + 3) % 7) + 7) % 7
        return Int((Double(lundi) / 7).rounded()) + s - 1
    }
    private static func semaine(_ l0: JSON, _ r0: JSON, _ w: String?) -> JSON {
        let borne = rang(w ?? "") + 1
        func lu(_ x: JSON) -> JSON { let n = rang(x["w"].chaine ?? ""); return n < 0 || (w ?? "").isEmpty == false && n > borne ? ["w": "", "f": .object([:]), "c": .object([:])] : x }
        let l = lu(l0), r = lu(r0), nl = rang(l["w"].chaine ?? ""), nr = rang(r["w"].chaine ?? "")
        if nl != nr { return nl > nr ? l : r }
        var f: O = [:], c: O = [:]
        for p in IA.Lieu.allCases.map(\.rawValue) {
            for s in [r, l] where f[p] == nil { if let v = s["f"].objet?[p], v != "" { f[p] = v } }
            let a = l["c"].objet?[p], b = r["c"].objet?[p]
            guard a != nil || b != nil else { continue }
            let na = a.map { n($0["n"]) } ?? -1, nb = b.map { n($0["n"]) } ?? -1
            c[p] = na > nb || (na == nb && n(a!["at"]) < n(b!["at"])) ? a : b
        }
        return ["w": r["w"], "f": .object(f), "c": .object(c)]
    }
    public static func revisionAEnvoyer(_ x: JSON, max: Int = max) -> JSON {
        var o = x.objet ?? [:]
        let R = o["res"]?.objet ?? [:]
        o["res"] = .object([:])
        o["res"] = .object(tient(garde(R, resultatsMax) { n(R[$0]!["at"]) }, longueur(.object(o)), max))
        return .object(o)
    }
    public static func revisions(_ ici: JSON?, _ compte: JSON?, semaine w: String?, max: Int = max) -> Fusion {
        let l = revision(ici), r = revision(compte), g = n(l["cu"]) > n(r["cu"]) ? l : r
        func o(_ x: JSON, _ k: String) -> O { x[k].objet ?? [:] }
        var v: O = ["cu": g["cu"], "mode": g["mode"], "lieu": g["lieu"], "src": g["src"]]
        let res = parDate(o(l, "res"), o(r, "res"), "at")
        v["res"] = .object(garde(res, resultatsMax) { n(res[$0]!["at"]) })
        var h: O = [:]   // le compte en dernier : il gagne à clé égale
        for s in (l["his"].tableau ?? []) + (r["his"].tableau ?? []) { h["\(n(s["at"]))|" + (s["el"].chaine ?? "")] = s }
        v["his"] = .array(Array(h.values.sorted { n($0["at"]) != n($1["at"]) ? n($0["at"]) < n($1["at"]) : avant($0["el"].chaine ?? "", $1["el"].chaine ?? "") }.suffix(seancesMax)))
        var non: O = [:], nou: O = [:]
        let ln = o(l, "non"), rn = o(r, "non"), lu = o(l, "nou"), ru = o(r, "nou")
        for k in Set(ln.keys).union(rn.keys).union(lu.keys).union(ru.keys) {
            let a = n(lu[k] ?? 0), b = n(ru[k] ?? 0), d = Swift.max(a, b)
            if d > 0 { nou[k] = .number(d) }
            if d > 0 ? (a > b ? ln[k] : rn[k]) != nil : ln[k] != nil || rn[k] != nil { non[k] = 1 }
        }
        let K = garde(non.merging(nou) { $1 }, ecartesMax) { n(nou[$0] ?? 0) }
        v["non"] = .object(non.filter { K[$0.key] != nil }); v["nou"] = .object(nou.filter { K[$0.key] != nil })
        for (k, m) in listes { v[k] = liste(l[k], r[k], m) }
        func u(_ x: JSON) -> O { o(x, "ch").mapValues { .object(["u": JSON.number(0)].merging($0.objet ?? [:]) { $1 }) } }
        let ch = parDate(u(l), u(r), "u")
        v["ch"] = .object(garde(ch, chapitresMax) { n(ch[$0]!["u"]) })
        v["hl"] = .object(garde(o(l, "hl").merging(o(r, "hl")) { $1 }, horsLieuMax) { _ in 0 })
        v["sem"] = semaine(l["sem"], r["sem"], w)
        let d = JSON.object(v)
        return fin(l, compte.map { _ in r }, d, revisionAEnvoyer(d, max: max))
    }

    // MARK: - Un texte de l'IA

    public enum Sort: String, Sendable { case envoie, rien, retire, adopte }
    /// `ici`, `compte` : `{m,x}` ou `{m,fin:1}` ; `mien` : cet appareil est en train de l'écrire.
    public static func texte(_ ici: JSON?, _ compte: JSON?, mien: Bool = false) -> Sort {
        func fini(_ x: JSON) -> Bool { n(x["fin"]) != 0 }
        guard let c = compte else { return ici != nil ? .envoie : .rien }
        guard let i = ici else { return fini(c) ? .rien : .adopte }
        if fini(c) { return fini(i) ? .rien : .retire }
        let a = n(i["m"]), b = n(c["m"])
        if fini(i) || a > b { return .envoie }
        return !mien && (a < b || i["x"] != c["x"]) ? .adopte : .rien
    }
}
