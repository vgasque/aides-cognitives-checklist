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
}
