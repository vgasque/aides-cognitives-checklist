import Foundation
import AidesModele

/// LE SUIVI (A613-A631, A851) — les tâches attachées à une aide ou à un protocole, et « À faire ».
///
/// Même forme que la PWA (`sanitizeSuiviItem`, table `aid_followups`) pour que la synchro du lot 8 n'ait rien à
/// convertir : `{id, ent, k, lib, body, at, t:{type, ref, refTxt, prio, due, done, by}}`. Ici, sans compte, tout est
/// « pour moi » (`lib` nul) ; les notes (`k:'note'`) sont lues et gardées mais pas encore écrites.
/// Le suivi ne décide rien (A625) : une tâche en retard change de PLACE, jamais de priorité.
public struct ElementSuivi: Sendable, Hashable, Identifiable {
    public enum Nature: String, Sendable { case tache = "task", note = "note" }
    public enum TypeTache: String, Sendable, CaseIterable {
        case revoir, fusion, confronter, completer, autre
        /// `SUIVI_TYPES`.
        public var mot: String {
            switch self {
            case .revoir: "À revoir"
            case .fusion: "À fusionner avec"
            case .confronter: "À confronter à"
            case .completer: "À enrichir"
            case .autre: "Autre"
            }
        }
    }

    public var id: String
    public var ent: String
    public var k: Nature
    public var lib: String?
    public var corps: String
    public var auteur: String
    public var a: Double             // `at`, ms
    public var type: TypeTache
    public var ref: String
    public var refTexte: String
    public var prio: Int             // 1 D'abord · 2 Ensuite · 3 Plus tard
    public var echeance: String      // `due`, « AAAA-MM-JJ » ou ""
    public var fait: Double          // `done`, ms, 0 = ouverte
    public var par: String

    public static let prios: [Int: String] = [1: "D’abord", 2: "Ensuite", 3: "Plus tard"]   // `SUIVI_PRIO`

    public init(ent: String, type: TypeTache = .autre, corps: String, prio: Int = 2, echeance: String = "", maintenant: Date = .now) {
        id = Identifiant.nouveau("su"); self.ent = ent; k = .tache; lib = nil
        self.corps = GardeFous.texte(corps, max: 2000); auteur = ""; a = maintenant.timeIntervalSince1970 * 1000
        self.type = type; ref = ""; refTexte = ""; self.prio = [1, 2, 3].contains(prio) ? prio : 2
        self.echeance = Self.dateSure(echeance) ? echeance : ""; fait = 0; par = ""
    }

    /// `sanitizeSuiviItem` : ce qui n'a pas d'identifiant sûr, d'élément ou de nature connue est écarté.
    public init?(json x: JSON) {
        guard x.objet != nil, let id = GardeFous.reference(x["id"]), let ent = GardeFous.reference(x["ent"]),
              let k = Nature(rawValue: x["k"].chaine ?? "") else { return nil }
        self.id = id; self.ent = ent; self.k = k
        lib = GardeFous.reference(x["lib"])
        corps = GardeFous.texte(x["body"], max: 2000)
        auteur = GardeFous.texte(x["author"], max: 160)
        a = x["at"].nombre.flatMap { $0.isFinite ? $0 : nil } ?? 0
        let t = x["t"]
        type = TypeTache(rawValue: t["type"].chaine ?? "") ?? .autre
        ref = GardeFous.reference(t["ref"]) ?? ""
        refTexte = GardeFous.texte(t["refTxt"], max: 200)
        let p = GardeFous.entierSur(t["prio"].nombreJS ?? 2)
        prio = [1, 2, 3].contains(p) ? p : 2
        let d = t["due"].chaine ?? ""
        echeance = Self.dateSure(d) ? d : ""
        fait = t["done"].nombre.flatMap { $0.isFinite && $0 > 0 ? $0 : nil } ?? 0
        par = GardeFous.texte(t["by"], max: 160)
    }

    public var json: JSON {
        var o: [String: JSON] = ["id": .string(id), "ent": .string(ent), "k": .string(k.rawValue),
                                 "lib": lib.map(JSON.string) ?? .null, "body": .string(corps),
                                 "author": .string(auteur), "at": .number(a)]
        if k == .tache {
            o["t"] = .object(["type": .string(type.rawValue), "ref": .string(ref), "refTxt": .string(refTexte),
                              "prio": .number(Double(prio)), "due": .string(echeance), "done": .number(fait), "by": .string(par)])
        }
        return .object(o)
    }

    static func dateSure(_ s: String) -> Bool { s.wholeMatch(of: /\d{4}-\d{2}-\d{2}/) != nil }

    public var ouverte: Bool { k == .tache && fait == 0 }

    /// `suiviLate` : une échéance passée, comparée au jour LOCAL (`suiviToday`).
    public func enRetard(aujourdhui: String) -> Bool { ouverte && !echeance.isEmpty && echeance < aujourdhui }

    /// `suiviTaskTete` : « À revoir : doses », « À confronter à RFE 2025 », ou le texte seul pour « Autre ».
    public var tete: String { tete(cible: nil) }

    /// Avec le titre de l'aide ou du protocole visé (`ref`), que l'app retrouve par son identifiant.
    public func tete(cible titre: String?) -> String {
        let cible = titre.map { "« " + $0 + " »" } ?? refTexte
        switch type {
        case .autre: return corps.isEmpty ? "Tâche" : corps
        case .fusion, .confronter: return type.mot + (cible.isEmpty ? "" : " " + cible) + (corps.isEmpty ? "" : " : " + corps)
        case .revoir, .completer: return type.mot + (corps.isEmpty ? "" : " : " + corps)
        }
    }
}

public enum Suivi {
    /// `suiviToday` : « AAAA-MM-JJ » au calendrier local.
    public static func aujourdhui(_ d: Date = .now, calendrier: Calendar = .current) -> String {
        let c = calendrier.gregorien.dateComponents([.year, .month, .day], from: d)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    /// `suiviOrd` : par priorité ; dans une priorité, le retard d'abord, puis l'échéance la plus proche, puis la plus récente.
    public static func ordre(_ x: ElementSuivi, _ y: ElementSuivi, aujourdhui j: String) -> Bool {
        if x.prio != y.prio { return x.prio < y.prio }
        let lx = x.enRetard(aujourdhui: j), ly = y.enRetard(aujourdhui: j)
        if lx != ly { return lx }
        let dx = x.echeance.isEmpty ? "9" : x.echeance, dy = y.echeance.isEmpty ? "9" : y.echeance
        if dx != dy { return dx < dy }
        return x.a > y.a
    }

    /// `sanitizeSuivi` : un identifiant n'apparaît qu'une fois.
    public static func lire(_ j: JSON) -> [ElementSuivi] {
        var vus = Set<String>(), out: [ElementSuivi] = []
        for x in j.tableau ?? [] {
            guard let e = ElementSuivi(json: x), !vus.contains(e.id) else { continue }
            vus.insert(e.id); out.append(e)
        }
        return out
    }

    /// « À faire », rangé par urgence (A851) : ce qui a dépassé sa date en tête, puis D'abord, Ensuite, Plus tard, Fait.
    public struct AFaire: Sendable {
        public var enRetard: [ElementSuivi] = []
        public var parPrio: [Int: [ElementSuivi]] = [:]
        public var faites: [ElementSuivi] = []
    }

    public static func aFaire(_ s: [ElementSuivi], existe: (String) -> Bool, maintenant: Date = .now) -> AFaire {
        let j = aujourdhui(maintenant)
        let taches = s.filter { $0.k == .tache && existe($0.ent) }
        let ouvertes = taches.filter(\.ouverte).sorted { ordre($0, $1, aujourdhui: j) }
        var r = AFaire()
        r.enRetard = ouvertes.filter { $0.enRetard(aujourdhui: j) }.sorted { $0.echeance < $1.echeance }
        for p in [1, 2, 3] { r.parPrio[p] = ouvertes.filter { !$0.enRetard(aujourdhui: j) && $0.prio == p } }
        r.faites = taches.filter { !$0.ouverte }.sorted { $0.fait > $1.fait }
        return r
    }
}
