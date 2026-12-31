import Testing
@testable import AidesModele

@Suite("Le PDF ne coupe pas une ligne") struct CoupePagesTests {
    /// Des lignes de 10 points (motif changeant) séparées de 6 points de vide, un cadre vertical à gauche.
    func document(_ h: Int, _ l: Int = 20) -> [UInt8] {
        (0..<h).flatMap { y in (0..<l).map { x in x == 0 ? 0 : (y % 16 < 10 && (x + y) % 3 == 0 ? 0 : 255) } }
    }
    @Test func coupeDansLeVide() {
        let g = document(1000), c = CoupePages.hauts(gris: g, largeur: 20, hauteur: 1000, page: 300)
        #expect(300 % 16 == 12 && 600 % 16 == 8, "à hauteur fixe, la deuxième coupe tombait dans une ligne")
        #expect(c.first == 0 && c.last == 1000)
        for (a, b) in zip(c, c.dropFirst()) { #expect(b > a && b - a <= 300) }
        for y in c.dropFirst().dropLast() { #expect(y % 16 >= 10) }
    }
    @Test func sansVide() {
        let g = (0..<500).flatMap { y in (0..<8).map { x in UInt8((x + y) % 7) } }
        #expect(CoupePages.hauts(gris: g, largeur: 8, hauteur: 500, page: 200) == [0, 200, 400, 500])
        #expect(CoupePages.hauts(gris: [], largeur: 8, hauteur: 100, page: 200) == [0, 100])
    }
    /// Une aide de 30 blocs : le premier cadre fait plusieurs feuilles, le second une seule. On numérote les feuilles, pas
    /// les deux cadres (« Page 1 sur 2 » se lisait sur la sixième).
    @Test func feuillesNumerotees() {
        let blocs: [(haut: Double, bas: Double)] = (0..<30).map { i in let y = Double(i * 200); return (haut: 60 + y, bas: 250 + y) }
        let F = CoupePages.feuilles([(0, 6100), (6118, 7278)], blocs: blocs, page: 1160, tete: 40, marge: 26)
        #expect(F.count > 6)
        #expect(F.map { $0.rang } == Array(1...F.count) && F.allSatisfy { $0.total == F.count })
        #expect(F.last?.pied == "Page \(F.count) sur \(F.count)")
        let suites = F.map { $0.suite }
        #expect(suites.first == false && suites.last == false && suites.dropFirst().dropLast().allSatisfy { $0 })
        // Rien de perdu ni répété, tout tient avec sa tête et son pied, aucune coupe dans un bloc.
        for (a, b) in zip(F, F.dropFirst().dropLast()) { #expect(a.bas == b.haut) }
        #expect(F.first?.haut == 0 && F[F.count - 2].bas == 6100)
        for f in F.dropLast() { #expect(f.bas - f.haut + (f.suite ? 40 : 0) + 26 <= 1160) }
        for f in F.dropLast(2) { #expect(!blocs.contains { $0.haut < f.bas && $0.bas > f.bas }) }
    }
    @Test func uneFeuilleOuReduite() {
        #expect(CoupePages.feuilles([(0, 1160)], blocs: [], page: 1160, tete: 40, marge: 26).map(\.pied) == ["Page 1 sur 1"])
        let r = CoupePages.feuilles([(0, 1300)], blocs: [], page: 1160, tete: 40, marge: 26)
        #expect(r.count == 1 && r[0].reduit < 0.9 && r[0].reduit > 0.85)
    }
}
