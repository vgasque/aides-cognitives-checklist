import Foundation
import Testing
@testable import AidesModele

/// A1517, A1519 côté natif : page tournée, et une annotation tirée qui reste dans sa page.
@Suite("Annotations : page tournée, bord de page") struct PageTourneeTests {
    /// La page affichée après `q` quarts de tour horaires : x vers la droite, y vers le BAS.
    func ecran(_ x: Double, _ y: Double, _ q: Int) -> (Double, Double) {
        switch q { case 1: (y, x); case 2: (-x, y); case 3: (-y, -x); default: (x, -y) }
    }
    @Test(arguments: 0...3) func boiteEtCoins(q: Int) {
        let b = Annotations.boiteDroite(100, 200, 60, 20, quart: q)
        #expect(b[0] < b[2] && b[1] < b[3])
        #expect(Annotations.hautGauche(b, quart: q) == [100, 200])
        let a = ecran(b[0], b[1], q), c = ecran(b[2], b[3], q), hg = ecran(100, 200, q)
        #expect(abs(a.0 - c.0) == 60 && abs(a.1 - c.1) == 20, "60 de large et 20 de haut à l'écran")
        #expect(min(a.0, c.0) == hg.0 && min(a.1, c.1) == hg.1)
        let k = Annotations.coins(b[0], b[1], b[2], b[3], quart: q)
        let p = stride(from: 0, to: 8, by: 2).map { ecran(k[$0], k[$0 + 1], q) }
        #expect(p[0].0 < p[1].0 && p[0].1 == p[1].1 && p[0].0 == p[2].0 && p[0].1 < p[2].1 && p[3].0 == p[1].0 && p[3].1 == p[2].1)
    }
    /// Une signature : tracée à plat, tournée puis posée, elle se lit droite.
    @Test(arguments: 0...3) func traitsDroits(q: Int) {
        let t = Annotations.tour([0, 0, 10, 0, 0, -5], 4 - q)
        let p = stride(from: 0, to: 6, by: 2).map { ecran(t[$0], t[$0 + 1], q) }
        #expect(p[1].0 - p[0].0 == 10 && p[1].1 == p[0].1)
        #expect(p[2].1 - p[0].1 == 5 && p[2].0 == p[0].0)
    }
    @Test func resteDansLaPage() throws {
        let page = [0.0, 0, 600, 800]
        func rect(_ g: [Double]) throws -> Annotation {
            try #require(Annotation.lue(["id": "an1", "t": "rect", "p": 0, "c": "rouge", "w": 1, "at": 1, "g": .array(g.map { .number($0) })]))
        }
        let x = try rect([100, 100, 200, 150])
        let libre = Annotations.deplacer(x, 5000, -5000)
        #expect(Annotations.boite(libre)[0] > 600, "sans la borne, elle quitte la page")
        let d = Annotations.resteLa(x, 5000, -5000, page: page), b = Annotations.boite(Annotations.deplacer(x, d[0], d[1]))
        #expect(b[0] >= 0 && b[1] >= 0 && b[2] <= 600.01 && b[3] <= 800.01)
        #expect(Annotations.resteLa(x, 10, 20, page: page) == [10, 20])
        let dehors = try rect([-50, 100, 40, 150])
        #expect(Annotations.resteLa(dehors, -30, 0, page: page)[0] == 0)
        #expect(Annotations.resteLa(dehors, 30, 0, page: page)[0] == 30)
    }
}
