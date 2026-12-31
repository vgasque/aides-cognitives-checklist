import Foundation

/// Où couper un long document en pages : jamais au milieu d'une ligne de texte. Le document est vu en gris, un octet par
/// point, la première rangée en haut ; une rangée pareille à ses deux voisines est un vide (ou l'intérieur d'un cadre).
public enum CoupePages {
    /// Le haut de chaque page, puis la hauteur totale. On remonte d'un quart de page au plus pour trouver un vide ; faute
    /// de vide (une grande image), la page se coupe à sa hauteur.
    public static func hauts(gris: [UInt8], largeur: Int, hauteur: Int, page: Int) -> [Int] {
        guard largeur > 0, page > 0, hauteur > page, gris.count >= largeur * hauteur else { return [0, max(0, hauteur)] }
        func pareilles(_ a: Int, _ b: Int) -> Bool {
            (0..<largeur).allSatisfy { gris[a * largeur + $0] == gris[b * largeur + $0] }
        }
        var out = [0]
        while hauteur - out.last! > page {
            let max = out.last! + page
            let y = stride(from: max, to: max - page / 4, by: -1).first { pareilles($0, $0 - 1) && $0 + 1 < hauteur && pareilles($0, $0 + 1) }
            out.append(y ?? max)
        }
        return out + [hauteur]
    }

    /// Une feuille de papier RÉELLE, après le découpage : la bande du document qu'elle porte, son rang et le total.
    public struct Feuille: Equatable, Sendable {
        public let haut, bas: Double
        /// À peine plus longue que l'A4, elle est réduite.
        public let reduit: Double
        /// Elle continue la précédente : rien du document n'y dit de quelle aide il s'agit, il lui faut une tête.
        public let suite: Bool
        public let rang, total: Int
        public var pied: String { CoupePages.pied(rang, sur: total) }
    }
    public static func pied(_ rang: Int, sur total: Int) -> String { "Page \(rang) sur \(total)" }

    /// Les cadres dessinés (haut, bas) coupés à la hauteur d'une page : entre deux blocs quand c'est possible, avec `tete` et
    /// `marge` réservées à la tête et au pied. Le total compte ce qui sort de l'imprimante, jamais les cadres.
    public static func feuilles(_ cadres: [(haut: Double, bas: Double)], blocs: [(haut: Double, bas: Double)],
                                page: Double, tete: Double, marge: Double) -> [Feuille] {
        var L: [(haut: Double, bas: Double, reduit: Double, suite: Bool)] = []
        for c in cadres {
            let h = c.bas - c.haut
            if h <= page + 1 { L.append((c.haut, c.bas, 1, false)); continue }
            if h <= page / 0.85 { L.append((c.haut, c.bas, page / h, false)); continue }
            var y = c.haut
            while y < c.bas - 1 {
                let suite = y > c.haut
                var fin = min(c.bas, y + page - (suite ? tete : 0) - marge)
                if fin < c.bas, let b = blocs.filter({ $0.haut < fin && $0.bas > fin && $0.haut - 5 > y + 200 }).map(\.haut).min() { fin = b - 5 }
                L.append((y, fin, 1, suite))
                y = fin
            }
        }
        return L.enumerated().map { Feuille(haut: $1.haut, bas: $1.bas, reduit: $1.reduit, suite: $1.suite, rang: $0 + 1, total: L.count) }
    }
}
