import Foundation

/// LE PARAGRAPHE SOUS LE DOIGT (A1609, `docs/formats/passages-pdf.md`) : où commence et où finit le passage qu'un toucher prend.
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

    /// Jamais un mot ni une dose coupés (A1609) : chaque morceau du texte d'une page rendu aux bords de ses mots, « 0, » à « 0,5 »,
    /// « ml/k » à « ml/kg ». Un mot s'arrête à une espace, rien d'autre ; un bout posé sur une espace n'emporte pas le mot d'à côté.
    public static func entiers(_ texte: NSString, _ morceaux: [NSRange]) -> [NSRange] {
        let n = texte.length
        func vide(_ i: Int) -> Bool { UnicodeScalar(texte.character(at: i)).map { CharacterSet.whitespacesAndNewlines.contains($0) } ?? false }
        var R: [NSRange] = []
        for m in morceaux where m.location != NSNotFound {
            var a = max(0, m.location), b = min(n, m.location + m.length)
            while a < b, vide(a) { a += 1 }
            while b > a, vide(b - 1) { b -= 1 }
            guard a < b else { continue }
            while a > 0, !vide(a - 1) { a -= 1 }
            while b < n, !vide(b) { b += 1 }
            R.append(NSRange(location: a, length: b - a))
        }
        // Deux morceaux élargis au même mot n'en font qu'un.
        return R.sorted { $0.location < $1.location }.reduce(into: []) { L, r in
            if let d = L.last, r.location <= d.location + d.length { L[L.count - 1] = NSUnionRange(d, r) } else { L.append(r) }
        }
    }

    /// UN SURLIGNAGE D'AVANT LA RÈGLE PEUT FINIR AU MILIEU D'UNE DOSE (`annRelu`, A1609). Avant d'aller au protocole, son texte est relu
    /// dans la page et rendu à ses mots entiers ; nil si la page ne dit pas la même chose à un mot près : rien ne part, jamais le vieux
    /// texte. `place` : ce que couvrent ses bandes ; sinon on le cherche dans la page, et deux endroits qui ne donnent pas le même
    /// texte ne décident pas.
    public static func relu(_ page: NSString, _ place: [NSRange], _ garde: String) -> [NSRange]? {
        let Q = pli(garde as NSString).t
        guard !Q.isEmpty else { return nil }
        func dit(_ R: [NSRange]) -> String { R.map { page.substring(with: $0) }.joined(separator: " ") }
        let ici = entiers(page, place)
        if memeTexte(dit(ici), garde) { return ici }
        if coupe(garde) { return nil }
        let P = pli(page)
        var trouve: [NSRange]?
        var de = 0
        while let i = rang(Q, dans: P.t, depuis: de) {
            de = i + 1
            let a = P.m[i], z = P.m[i + Q.count - 1]
            let R = entiers(page, [NSRange(location: a.location, length: z.location + z.length - a.location)])
            guard memeTexte(dit(R), garde) else { continue }
            if let t = trouve { if mots(dit(t)) != mots(dit(R)) { return nil } } else { trouve = R }
        }
        return trouve
    }
    /// `texte` dit ce que dit `garde`, au premier et au dernier mot près, qui ont pu être coupés.
    public static func memeTexte(_ texte: String, _ garde: String) -> Bool {
        let Q = pli(garde as NSString).t, A = pli(texte as NSString).t, W = mots(texte), fin = coupe(garde)
        let B = fin ? Array(Q.dropLast(4)) : Q
        guard !B.isEmpty, let premier = W.first, let dernier = W.last, let i = rang(B, dans: A, depuis: 0) else { return false }
        func n(_ m: String) -> Int { max(1, pli(m as NSString).t.count) }
        return i < n(premier) && (fin || A.count - i - B.count < n(dernier))
    }
    /// Le texte gardé avec un surlignage s'arrête à 1 200 unités (`ANN_QT`, A1591) ; 300 avant, et dans l'app jusqu'ici.
    public static let citationMax = 1200
    private static func coupe(_ g: String) -> Bool { let n = g.utf16.count; return n == 300 || n >= citationMax }
    private static func mots(_ t: String) -> [String] { t.split(whereSeparator: \.isWhitespace).map(String.init) }
    private static func rang(_ q: [Unicode.Scalar], dans t: [Unicode.Scalar], depuis: Int) -> Int? {
        guard !q.isEmpty, t.count - q.count >= depuis else { return nil }
        return (depuis...(t.count - q.count)).first { i in q.indices.allSatisfy { t[i + $0] == q[$0] } }
    }
    /// `pdfPli` : lettres, chiffres et signes de mesure, sans accent ni casse ; `m` : d'où vient chacun.
    private static func pli(_ s: NSString) -> (t: [Unicode.Scalar], m: [NSRange]) {
        var t: [Unicode.Scalar] = [], m: [NSRange] = [], trou: [Unicode.Scalar] = [], ou = 0
        func chiffre(_ c: Unicode.Scalar) -> Bool { ("0"..."9").contains(c) }
        for c in (s as String).unicodeScalars {
            let r = NSRange(location: ou, length: c.utf16.count)
            ou += r.length
            for x in String(c).decomposedStringWithCompatibilityMapping.lowercased().unicodeScalars where !(0x300...0x36F).contains(x.value) {
                if CharacterSet.letters.contains(x) || x.properties.numericType != nil || "%/<>≤≥±".unicodeScalars.contains(x) {
                    if !trou.isEmpty, chiffre(x), let d = t.last, chiffre(d) { t.append(trou == ["."] || trou == [","] ? "." : " "); m.append(r) }
                    t.append(x); m.append(r); trou = []
                } else { trou.append(x) }
            }
        }
        return (t, m)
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
