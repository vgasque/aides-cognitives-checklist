import Foundation
import AidesModele

/// Une COLLECTION (A475) : le rangement PERSONNEL. Une liste nommée d'ids, jamais une copie : un
/// élément reste dans sa bibliothèque et peut être dans plusieurs collections, même en lecture seule.
public struct CollectionPerso: Sendable, Hashable, Identifiable, Codable {
    public var id: String
    public var nom: String
    public var ids: [String]
    public var enTete: Bool          // `top` : gardée en tête de l'accueil (A598)

    public init(id: String = Identifiant.nouveau("k"), nom: String, ids: [String] = [], enTete: Bool = false) {
        self.id = id; self.nom = nom; self.ids = ids; self.enTete = enTete
    }
}

/// Les préférences de rangement d'un utilisateur : Accès direct (épingles), collections, usage.
/// Elles voyagent ensemble dans le document PERSO de la PWA (`category_sets`, scope
/// `personal:<uid>`) : par utilisateur, elles n'imposent jamais un ordre à une équipe.
public enum Rangement {
    public static let epinglesMax = 50
    public static let collectionsMax = 50
    public static let idsParCollection = 300
    public static let usagesMax = 200

    static func idSur(_ v: JSON) -> String? {
        guard let s = v.chaine, GardeFous.idSur(s), !GardeFous.cleInterdite(s) else { return nil }
        return s
    }

    // MARK: - Accès direct (`pins`)

    /// `sanitizePins` : ids sûrs, 50 au plus.
    public static func epingles(_ j: JSON) -> [String] {
        (j.tableau ?? []).prefix(epinglesMax).compactMap(idSur)
    }

    public enum RefusEpingle: Error, Equatable { case brouillon, plein }

    /// `togglePin` : on n'épingle pas un BROUILLON (K5 : l'Accès direct est l'accès de crise),
    /// et au plafond on refuse — désépingler reste toujours possible.
    public static func basculer(_ id: String, dans epingles: inout [String], estBrouillon: Bool) throws(RefusEpingle) {
        if let i = epingles.firstIndex(of: id) { epingles.remove(at: i); return }
        if estBrouillon { throw .brouillon }
        if epingles.count >= epinglesMax { throw .plein }
        epingles.insert(id, at: 0)
    }

    // MARK: - Collections (`sanitizeColls`)

    /// L'ordre est ALPHABÉTIQUE, sans ordre manuel (A475, A587), rétabli à l'ENTRÉE (A592) ;
    /// tri stable, à la casse et aux accents près.
    public static func trier(_ c: [CollectionPerso]) -> [CollectionPerso] {
        c.enumerated().sorted { a, b in
            let r = a.element.nom.compare(b.element.nom, options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "fr_FR"))
            return r == .orderedSame ? a.offset < b.offset : r == .orderedAscending
        }.map(\.element)
    }

    public static func collections(_ j: JSON) -> [CollectionPerso] {
        var vus = Set<String>()
        let c: [CollectionPerso] = (j.tableau ?? []).prefix(collectionsMax).compactMap { c in
            guard c.objet != nil, let id = idSur(c["id"]) else { return nil }
            let nom = GardeFous.texte(c["name"].chaine ?? "", max: 60).trimmingCharacters(in: .whitespacesAndNewlines)
            guard !nom.isEmpty, vus.insert(id).inserted else { return nil }
            var ids: [String] = [], dedans = Set<String>()
            for x in (c["ids"].tableau ?? []).prefix(500) { if let i = idSur(x), dedans.insert(i).inserted { ids.append(i) } }
            return CollectionPerso(id: id, nom: nom, ids: Array(ids.prefix(idsParCollection)), enTete: c["top"] == .bool(true))
        }
        return trier(c)
    }

    public static func json(_ c: [CollectionPerso]) -> JSON {
        .array(c.map { k in
            var o: [String: JSON] = ["id": .string(k.id), "name": .string(k.nom), "ids": .array(k.ids.map(JSON.string))]
            if k.enTete { o["top"] = .bool(true) }
            return .object(o)
        })
    }

    /// `collNew` : le nom borné à 60, « CollectionPerso » à défaut ; les ids sans doublon, 300 au plus.
    public static func nouvelle(_ nom: String, ids: [String] = []) -> CollectionPerso {
        let n = GardeFous.texte(nom, max: 60).trimmingCharacters(in: .whitespacesAndNewlines)
        var vus = Set<String>()
        return CollectionPerso(nom: n.isEmpty ? "Collection" : n, ids: Array(ids.filter { vus.insert($0).inserted }.prefix(idsParCollection)))
    }

    // MARK: - Joindre deux rangements (A2130)

    /// Ce que deux appareils ont fait chacun de leur côté depuis `base`. Un seul a changé : sa liste, dans son ordre. Les deux :
    /// la liste de là-bas, sans ce qui a été retiré ici, avec ce qui a été ajouté ici. Retiré d'un côté et changé de l'autre : gardé.
    static func joindre<T: Equatable, K: Hashable>(base: [T], ici: [T], la: [T], cle: KeyPath<T, K>, _ deux: (T?, T, T) -> T) -> [T] {
        if la == base || ici == la { return ici }
        if ici == base { return la }
        func index(_ l: [T]) -> [K: T] { Dictionary(l.map { ($0[keyPath: cle], $0) }, uniquingKeysWith: { a, _ in a }) }
        let b = index(base), i = index(ici), l = index(la)
        var out: [T] = ici.filter { l[$0[keyPath: cle]] == nil && b[$0[keyPath: cle]] != $0 }
        for x in la {
            let k = x[keyPath: cle]
            if let y = i[k] { out.append(y == x || y == b[k] ? x : x == b[k] ? y : deux(b[k], y, x)) }
            else if b[k] != x { out.append(x) }
        }
        return out
    }
    static func joindre<T: Equatable & Identifiable>(base: [T], ici: [T], la: [T], _ deux: (T?, T, T) -> T) -> [T] {
        joindre(base: base, ici: ici, la: la, cle: \.id, deux)
    }
    static func joindre(base: [String], ici: [String], la: [String]) -> [String] {
        joindre(base: base, ici: ici, la: la, cle: \.self) { _, x, _ in x }
    }

    // MARK: - Usage (`_frecency`)

    public struct Usage: Sendable, Hashable, Codable {
        public var n: Int       // ouvertures, 1…9999
        public var t: Double    // dernière ouverture (ms)
        public init(n: Int, t: Double) { self.n = n; self.t = t }
    }

    /// `sanitizeUsage` : ids sûrs, n entier 1-9999, t ≥ 0, les 200 plus récents.
    public static func usages(_ j: JSON) -> [String: Usage] {
        var out: [String: Usage] = [:]
        for (id, u) in j.objet ?? [:] where GardeFous.idSur(id) && !GardeFous.cleInterdite(id) && u.objet != nil {
            let vn = u["n"].nombreJS ?? 0, vt = u["t"].nombreJS ?? 0
            let n = min(9999, max(0, Int(floor(vn.isFinite ? vn : 0))))
            let t = max(0, floor(vt.isFinite ? vt : 0))
            if n > 0 { out[id] = Usage(n: n, t: t) }
        }
        return borner(out)
    }

    static func borner(_ u: [String: Usage]) -> [String: Usage] {
        guard u.count > usagesMax else { return u }
        var o = u
        for k in u.sorted(by: { $0.value.t < $1.value.t }).prefix(u.count - usagesMax).map(\.key) { o[k] = nil }
        return o
    }

    public static func json(_ u: [String: Usage]) -> JSON {
        .object(u.mapValues { ["n": .number(Double($0.n)), "t": .number($0.t)] })
    }

    /// `mergeUsage` : par id, le n le plus GRAND (à égalité, le t le plus récent).
    public static func fusionner(_ a: [String: Usage], _ b: [String: Usage]) -> [String: Usage] {
        var o = a
        for (id, u) in b {
            if let c = o[id], !(u.n > c.n || (u.n == c.n && u.t > c.t)) { continue }
            o[id] = u
        }
        return borner(o)
    }

    /// `bumpUsage`.
    public static func ouvrir(_ id: String, dans u: inout [String: Usage], maintenant: Double) {
        var x = u[id] ?? Usage(n: 0, t: 0)
        x.n = min(9999, x.n + 1); x.t = maintenant
        u[id] = x
        u = borner(u)
    }

    /// `frecencyScore` : le compte d'ouvertures, pleine valeur ≤ 15 j, demie ≤ 60 j, quart au-delà
    /// (en urgence, une fiche saisonnière revient).
    public static func frequence(_ u: Usage?, maintenant: Double) -> Double {
        guard let u, u.n > 0 else { return 0 }
        let jours = max(0, (maintenant - u.t) / 86_400_000)
        return Double(u.n) * (jours <= 15 ? 1 : (jours <= 60 ? 0.5 : 0.25))
    }
}
