import Foundation
import Testing
import AidesModele
@testable import AidesBibliotheque

@MainActor
@Suite struct EssaiTests {
    @Test func lEssaiNePorteQueLeBrouillonEtSEfface() throws {
        var a = Aide.vierge()
        a.commun.titre = "Brouillon"
        let b = Bibliotheque.essai(a, categories: [])
        #expect(b.estEssai)
        #expect(b.aides.map(\.id) == [a.id])
        #expect(b.epingles.isEmpty)
        let s = b.demarrer(a)
        #expect(b.session(pour: a)?.id == s.id)
        let d = b.dossier
        #expect(FileManager.default.fileExists(atPath: d.path))
        b.effacerEssai()
        #expect(!FileManager.default.fileExists(atPath: d.path))
    }

    @Test func uneVraieBibliothequeNeSEffacePas() throws {
        let d = FileManager.default.temporaryDirectory.appendingPathComponent("essai-vraie-" + UUID().uuidString)
        let b = Bibliotheque(dossier: d)
        b.effacerEssai()
        #expect(FileManager.default.fileExists(atPath: d.path))
        try? FileManager.default.removeItem(at: d)
    }
}
