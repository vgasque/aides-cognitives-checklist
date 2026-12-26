import AidesModele

/// LE SCHÉMA (`buildFlowSVG`, v4.7.0) : l'organigramme de l'aide en couches. Ici la GÉOMÉTRIE PURE, sans état de
/// session (la PWA peint l'état par-dessus, `flowPaintState`) : niveaux par parcours en largeur depuis le départ,
/// ordre dans la rangée par barycentre des parents (moins de croisements), rangées centrées (`flowPlace`), et la
/// nature de chaque arête — vers le bas, de retour (pointillé, une boucle), latérale (`flowRoute`). La taille de chaque
/// bloc vient de l'interface, qui mesure son texte : le noyau ne connaît pas la police.
public struct Schema: Sendable, Hashable {
    /// Écarts du dessin (`FLOWK`) : entre deux blocs d'une rangée, entre deux rangées, marges.
    public static let ecartH = 36.0, ecartV = 52.0, margeX = 14.0, margeY = 14.0

    public struct Cadre: Sendable, Hashable {
        public var x, y, l, h: Double
        public var milieuX: Double { x + l / 2 }
        public var bas: Double { y + h }
    }

    public struct Arete: Sendable, Hashable {
        public enum Sorte: Sendable, Hashable { case avant, retour, laterale }
        public var de: String
        public var vers: String
        /// L'intitulé de la réponse sur l'arête d'une décision (vide sinon).
        public var libelle: String
        public var sorte: Sorte
    }

    public var depart: String?
    /// Les rangées, de haut en bas, chacune dans son ordre de gauche à droite.
    public var rangees: [[String]]
    /// Les cibles de complication hors séquence : « ⚡ À TOUT MOMENT », registre alerte en contour (v5.0.9).
    public var complications: Set<String>
    public var aretes: [Arete] = []
    public var cadres: [String: Cadre] = [:]
    public var largeur = 0.0, hauteur = 0.0

    /// Les blocs dessinés (une revue n'est pas un bloc du schéma).
    static func blocs(_ aide: Aide) -> [Bloc] { aide.blocs.filter { $0.nature != .revue } }

    static func cibles(_ b: Bloc, _ ok: Set<String>) -> [String] {
        if b.nature == .decision { return (b.options ?? []).compactMap(\.cible).filter { ok.contains($0) } }
        return b.suivant.flatMap { ok.contains($0) ? [$0] : nil } ?? []
    }

    /// La topologie : rangées et complications. `disposer` y pose ensuite les tailles.
    public init(_ aide: Aide) {
        let blocs = Self.blocs(aide)
        let ok = Set(blocs.map(\.id))
        var parId: [String: Bloc] = [:]
        for b in blocs where parId[b.id] == nil { parId[b.id] = b }
        guard let premier = blocs.first else { depart = nil; rangees = []; complications = []; return }
        let dep = aide.depart.flatMap { ok.contains($0) ? $0 : nil } ?? premier.id
        depart = dep
        // Complications : déclarées, et jamais atteintes depuis le départ.
        var vus: Set<String> = [dep], file = [dep]
        while !file.isEmpty { let id = file.removeFirst(); for t in Self.cibles(parId[id]!, ok) where vus.insert(t).inserted { file.append(t) } }
        complications = Set(aide.excursions.map(\.cible).filter { ok.contains($0) && !vus.contains($0) })
        // Niveaux : parcours en largeur depuis le départ, puis depuis chaque racine orpheline sous les niveaux occupés.
        var niveau: [String: Int] = [:]
        func couches(_ racine: String, _ base: Int) -> Int {
            niveau[racine] = base
            var q = [racine], mx = base
            while !q.isEmpty {
                let id = q.removeFirst()
                for t in Self.cibles(parId[id]!, ok) where niveau[t] == nil { niveau[t] = niveau[id]! + 1; mx = max(mx, niveau[t]!); q.append(t) }
            }
            return mx
        }
        var mx = couches(dep, 0)
        for b in blocs where niveau[b.id] == nil { mx = couches(b.id, mx + 1) }
        var parNiveau: [Int: [String]] = [:]
        for b in blocs { parNiveau[niveau[b.id]!, default: []].append(b.id) }
        var parents: [String: [String]] = [:]
        for b in blocs { for t in Self.cibles(b, ok) where niveau[t]! > niveau[b.id]! { parents[t, default: []].append(b.id) } }
        let rangDansAide = Dictionary(blocs.enumerated().map { ($1.id, $0) }, uniquingKeysWith: { a, _ in a })
        var rang: [String: Int] = [:]
        var out: [[String]] = []
        for (li, l) in parNiveau.keys.sorted().enumerated() {
            var row = parNiveau[l]!
            if li > 0 {
                var bc: [String: Double] = [:]
                for id in row {
                    let ps = parents[id] ?? []
                    bc[id] = ps.isEmpty ? 1e9 : Double(ps.reduce(0) { $0 + (rang[$1] ?? 0) }) / Double(ps.count)
                }
                row.sort { (bc[$0]!, rangDansAide[$0]!) < (bc[$1]!, rangDansAide[$1]!) }
            }
            for (i, id) in row.enumerated() { rang[id] = i }
            out.append(row)
        }
        rangees = out
    }

    /// Pose les tailles mesurées par l'interface : rangées centrées, arêtes classées d'après les positions.
    public mutating func disposer(_ aide: Aide, taille: (String) -> (l: Double, h: Double)) {
        let t = Dictionary(rangees.joined().map { ($0, taille($0)) }, uniquingKeysWith: { a, _ in a })
        let largeurs = rangees.map { r in r.reduce(0) { $0 + t[$1]!.l } + Double(max(0, r.count - 1)) * Self.ecartH }
        let maxL = largeurs.max() ?? 0
        var y = Self.margeY
        cadres = [:]
        for (k, r) in rangees.enumerated() {
            var x = Self.margeX + (maxL - largeurs[k]) / 2
            let hr = r.map { t[$0]!.h }.max() ?? 0
            for id in r { cadres[id] = Cadre(x: x.rounded(), y: y, l: t[id]!.l, h: t[id]!.h); x += t[id]!.l + Self.ecartH }
            y += hr + Self.ecartV
        }
        largeur = Self.margeX * 2 + maxL
        hauteur = (rangees.isEmpty ? 0 : y - Self.ecartV) + Self.margeY
        aretes = []
        for b in Self.blocs(aide) {
            guard let p = cadres[b.id] else { continue }
            let conns: [(String, String)] = b.nature == .decision
                ? (b.options ?? []).compactMap { o in o.cible.map { ($0, o.libelle) } }
                : (b.suivant.map { [($0, "")] } ?? [])
            for (c, lib) in conns {
                guard let q = cadres[c] else { continue }
                let s: Arete.Sorte = q.y > p.y ? .avant : (q.y < p.y || c == b.id) ? .retour : .laterale
                aretes.append(Arete(de: b.id, vers: c, libelle: lib, sorte: s))
            }
        }
    }
}
