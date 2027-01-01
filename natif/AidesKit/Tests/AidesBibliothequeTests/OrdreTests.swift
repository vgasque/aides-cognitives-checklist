import Foundation
import Testing
@testable import AidesBibliotheque

@Suite("L'ordre des noms (A2137)") struct OrdreTests {
    /// L'ordre gardé est celui de `compare`, quel que soit le chemin : un grand lot, puis des noms un par un.
    @Test func memeOrdre() {
        var g = SystemRandomNumberGenerator()
        let bouts = ["État", "etat", "ÉTAT ", "Ame", "âme", "Œdème", "oedeme", "n° 2", "n° 10", "n°10", "-", "", "ACR", "acr (adulte)", "Z", "été", "😀", "Insuffisance"]
        let noms = (0..<400).map { _ in bouts.randomElement(using: &g)! + [" ", ""].randomElement(using: &g)! + bouts.randomElement(using: &g)! }
        for paquets in [400, 7, 50] {
            let o = OrdreDesNoms()
            for i in stride(from: 0, to: 400, by: paquets) { _ = o.rangs(Array(noms[i..<min(400, i + paquets)])) }
            let r = o.rangs(noms)
            for _ in 0..<4000 {
                let i = Int.random(in: 0..<400, using: &g), j = Int.random(in: 0..<400, using: &g)
                let attendu = Texte.compare(noms[i], noms[j])
                #expect((r[i] < r[j]) == (attendu == .orderedAscending) && (r[i] == r[j]) == (attendu == .orderedSame), "« \(noms[i]) » · « \(noms[j]) »")
            }
        }
    }
}
