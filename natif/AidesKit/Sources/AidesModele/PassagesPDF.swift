import Foundation

/// LE PARAGRAPHE SOUS LE DOIGT (A1602, `docs/formats/passages-pdf.md`) : où commence et où finit le passage qu'un toucher prend.
/// La même règle que la PWA, tenue par les mêmes exemples. Dans le doute, elle prend trop peu plutôt que trop.
public enum PassagesPDF {
    /// Une ligne d'une page remise droite, dans l'ordre de lecture ; `y` : sa ligne de base, comptée vers le bas ; `h` : le corps.
    public struct Ligne: Sendable, Equatable {
        public var x0: Double, x1: Double, y: Double, h: Double, t: String
        public init(x0: Double, x1: Double, y: Double, h: Double, t: String) { self.x0 = x0; self.x1 = x1; self.y = y; self.h = h; self.t = t }
    }

    /// Les lignes prises quand on touche la ligne `i`.
    public static func bloc(_ L: [Ligne], _ i: Int) -> ClosedRange<Int>? {
        guard L.indices.contains(i) else { return nil }
        let moi = L[i]
        var pas = Double.infinity
        for k in L.indices.dropLast() where memeColonne(L[k], L[k + 1]) && memeCorps(L[k], moi) && memeCorps(L[k + 1], moi) {
            let e = L[k + 1].y - L[k].y
            if e >= 0.8 * moi.h { pas = min(pas, e) }
        }
        var a = i, b = i
        while a > 0, liees(L, a - 1, a, pas) { a -= 1 }
        while b + 1 < L.count, liees(L, b, b + 1, pas) { b += 1 }
        return a...b
    }

    private static func memeColonne(_ a: Ligne, _ b: Ligne) -> Bool {
        min(a.x1, b.x1) - max(a.x0, b.x0) >= min(a.x1 - a.x0, b.x1 - b.x0) / 2
    }
    private static func memeCorps(_ a: Ligne, _ b: Ligne) -> Bool { abs(a.h - b.h) <= 0.15 * max(a.h, b.h) }
    private static func pareilles(_ a: Ligne, _ b: Ligne) -> Bool { memeColonne(a, b) && memeCorps(a, b) }

    private static func liees(_ L: [Ligne], _ i: Int, _ j: Int, _ pas: Double) -> Bool {
        let a = L[i], b = L[j], e = b.y - a.y
        guard e > 0, e <= 1.8 * a.h, e <= 1.3 * pas, pareilles(a, b) else { return false }
        let u = a.t.trimmingCharacters(in: .whitespacesAndNewlines), v = b.t.trimmingCharacters(in: .whitespacesAndNewlines)
        if commenceUnElement(v) || u.hasSuffix(":") { return false }
        guard let c = v.first, c.isUppercase || c.isNumber || "«\"“‘'’".contains(c) else { return true }
        let bord = L.filter { pareilles($0, a) }.map(\.x1).max() ?? a.x1, vide = bord - a.x1
        if let f = u.last, ".;!?…".contains(f), vide > 3 * a.h { return false }
        return vide <= (bord - a.x0) / 4
    }
    /// Une puce, ou un numéro : « 1. », « 2) », « 1.2 », « a) ».
    private static func commenceUnElement(_ t: String) -> Bool {
        t.range(of: #"^([•◦▪▫‣⁃·●○■□–—*-]\s|[•◦▪▫‣●○■□]|\d{1,3}(\.\d{1,3})+\.?\s|\d{1,3}[.)]\s|[A-Za-z]\)\s)"#, options: .regularExpression) != nil
    }
}
