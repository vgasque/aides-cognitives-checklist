import AidesModele

/// LE PLAN DE L'AIDE (`flowPlan`, v4.10.0, A344) : l'algorithme entier en arbre indenté, comme un algorithme papier.
/// Parcours en profondeur depuis le départ ; les branches d'une décision s'indentent sous leur option, et le tronc
/// reprend au POINT DE CONVERGENCE (le plus proche post-dominateur commun à au moins deux options). Une cible déjà
/// décrite devient un lien « ↺ reprendre à n » (boucle) ou « → n ». `ordre` est la NUMÉROTATION COMMUNE : la Liste,
/// la Page, le Schéma, le fil et le quai disent tous « bloc n » d'après lui.
///
/// Pur : rien n'est lu ailleurs que dans l'aide. Vérifié contre la PWA (`natif/outils/vecteurs-fil.mjs`).
public struct Plan: Sendable, Hashable {
    public enum Entree: Sendable, Hashable {
        /// Un bloc, à sa profondeur d'indentation.
        case bloc(id: String, profondeur: Int)
        /// L'ouverture d'une branche : l'option `option` de la décision, et sa cible (nil : l'option ne mène nulle part).
        case branche(decision: String, option: Int, libelle: String, cible: String?, profondeur: Int)
        case finBranche
        /// Un renvoi vers un bloc déjà décrit ; `retour` quand il remonte dans la numérotation (une boucle, « ↺ »).
        case lien(vers: String, depuis: String?, profondeur: Int, retour: Bool)
        /// La fin de l'algorithme sur ce chemin.
        case fin(profondeur: Int)
    }

    public var entrees: [Entree]
    /// L'ordre de lecture du plan : le numéro d'un bloc est sa place ici, plus un.
    public var ordre: [String]

    /// Le numéro d'un bloc (1…n), nil pour un bloc hors du parcours (une complication jamais atteinte, une revue).
    public func numero(_ id: String) -> Int? { ordre.firstIndex(of: id).map { $0 + 1 } }

    public init(_ aide: Aide) {
        var c = Constructeur(aide)
        c.construire()
        entrees = c.entrees
        ordre = c.ordre
    }
}

private struct Constructeur {
    static let X = "#exit"   // sentinelle : un identifiant de bloc ne contient jamais « # »
    let aide: Aide
    let parId: [String: Bloc]
    let ids: [String]
    var entrees: [Plan.Entree] = []
    var ordre: [String] = []
    var rendus = Set<String>()
    var retours = Set<String>()        // arêtes de retour « u>v »
    var pdom: [String: Set<String>] = [:]

    init(_ aide: Aide) {
        self.aide = aide
        var m: [String: Bloc] = [:]
        for b in aide.blocs where m[b.id] == nil { m[b.id] = b }
        parId = m
        ids = aide.blocs.map(\.id).filter { m[$0] != nil }
    }

    func succ(_ id: String) -> [String] {
        guard let b = parId[id] else { return [Self.X] }
        if b.nature == .decision {
            let t = (b.options ?? []).map { o in o.cible.flatMap { parId[$0] != nil ? $0 : nil } ?? Self.X }
            return t.isEmpty ? [Self.X] : t
        }
        return [b.suivant.flatMap { parId[$0] != nil ? $0 : nil } ?? Self.X]
    }

    /// A344 — les arêtes de retour valent une sortie pour la post-dominance, et rien d'autre.
    func succD(_ id: String) -> [String] { succ(id).map { $0 != Self.X && retours.contains(id + ">" + $0) ? Self.X : $0 } }

    mutating func construire() {
        guard let premier = aide.blocs.first else { return }
        let depart = aide.depart.flatMap { parId[$0] != nil ? $0 : nil } ?? premier.id
        // Arêtes de retour (DFS dans l'ordre des options).
        var pile = Set<String>(), finis = Set<String>()
        func dfs(_ u: String) {
            pile.insert(u)
            for v in succ(u) where v != Self.X {
                if pile.contains(v) { retours.insert(u + ">" + v) } else if !finis.contains(v) { dfs(v) }
            }
            pile.remove(u); finis.insert(u)
        }
        dfs(depart)
        for id in ids where !finis.contains(id) { dfs(id) }
        // Post-dominateurs, itératifs (graphes minuscules).
        pdom[Self.X] = [Self.X]
        let tous = Set(ids + [Self.X])
        for id in ids { pdom[id] = tous }
        var bouge = true
        while bouge {
            bouge = false
            for id in ids {
                var inter: Set<String>? = nil
                for s in succD(id) { let ps = pdom[s] ?? []; inter = inter.map { $0.intersection(ps) } ?? ps }
                var n = inter ?? []
                n.insert(id)
                if n.count != pdom[id]!.count { pdom[id] = n; bouge = true }
            }
        }
        chainer(depart, butee: nil, profondeur: 0)
        // Une cible de complication jamais atteinte reste hors du tronc : elle s'entre par l'événement.
        let cx = Set(aide.excursions.map(\.cible))
        for b in aide.blocs where parId[b.id] != nil && !rendus.contains(b.id) && !cx.contains(b.id) && b.nature != .revue {
            chainer(b.id, butee: nil, profondeur: 0)
        }
        // « ↺ » ou « → » se décide sur le NUMÉRO, pas sur l'ordre de visite.
        var idx: [String: Int] = [:]
        for (i, id) in ordre.enumerated() { idx[id] = i }
        entrees = entrees.map {
            guard case let .lien(vers, depuis, p, _) = $0 else { return $0 }
            let r = idx[vers].flatMap { a in depuis.flatMap { idx[$0] }.map { a < $0 } } ?? false
            return .lien(vers: vers, depuis: depuis, profondeur: p, retour: r)
        }
    }

    /// La convergence d'une décision : le plus proche post-dominateur commun à au moins deux de ses options.
    func convergence(_ id: String) -> String? {
        var cnt: [String: Int] = [:]
        for t in succD(id) where t != Self.X {
            for p in pdom[t] ?? [] where p != Self.X && p != id { cnt[p, default: 0] += 1 }
        }
        let c = cnt.keys.filter { cnt[$0]! >= 2 }
        return c.sorted { a, b in
            let pa = pdom[a]!.count, pb = pdom[b]!.count
            if pa != pb { return pa > pb }
            if cnt[a]! != cnt[b]! { return cnt[a]! > cnt[b]! }
            return (ids.firstIndex(of: a) ?? 0) < (ids.firstIndex(of: b) ?? 0)
        }.first
    }

    mutating func lien(_ vers: String, _ depuis: String?, _ p: Int) {
        entrees.append(.lien(vers: vers, depuis: depuis, profondeur: p, retour: false))
    }

    /// Les sorties en attente d'une décision se chaînent quand le tronc qui la porte est épuisé.
    mutating func chainer(_ id: String, butee: String?, profondeur: Int) {
        var attente: [String] = []
        marcher(id, butee: butee, profondeur: profondeur, attente: &attente)
        for t in attente where !rendus.contains(t) { chainer(t, butee: butee, profondeur: profondeur) }
    }

    mutating func marcher(_ id: String, butee: String?, profondeur d: Int, attente: inout [String]) {
        var cur: String? = id, prec: String? = nil
        while let c = cur, c != butee, c != Self.X {
            if rendus.contains(c) { lien(c, prec, d); return }
            guard let b = parId[c] else { return }
            rendus.insert(c); ordre.append(c)
            entrees.append(.bloc(id: c, profondeur: d))
            if b.nature == .decision {
                var join = convergence(c)
                if let j = join, rendus.contains(j) { join = nil }
                for (oi, o) in (b.options ?? []).enumerated() {
                    let tgt = o.cible.flatMap { parId[$0] != nil ? $0 : nil }
                    entrees.append(.branche(decision: c, option: oi, libelle: o.libelle.isEmpty ? "Option \(oi + 1)" : o.libelle,
                                            cible: tgt, profondeur: d + 1))
                    if let t = tgt {
                        if t == join || rendus.contains(t) { lien(t, c, d + 1) }
                        else if let j = join, !(pdom[t]?.contains(j) ?? false) { lien(t, c, d + 1); attente.append(t) }
                        else { chainer(t, butee: join, profondeur: d + 1) }
                    } else {
                        entrees.append(.fin(profondeur: d + 1))
                    }
                    entrees.append(.finBranche)
                }
                // Le tronc reprend au point de convergence — sauf s'il est déjà la butée du niveau englobant.
                if let j = join, j != butee { prec = c; cur = j; continue }
                return
            }
            guard let nx = b.suivant.flatMap({ parId[$0] != nil ? $0 : nil }) else { entrees.append(.fin(profondeur: d)); return }
            prec = c; cur = nx
        }
        // Une branche qui atteint le point de convergence : lien explicite « → n ».
        if let c = cur, c == butee, c != Self.X { lien(c, prec, d) }
    }
}
