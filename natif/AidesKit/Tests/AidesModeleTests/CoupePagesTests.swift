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
}
