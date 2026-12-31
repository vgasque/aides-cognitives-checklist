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

    /// L'app arrêtée pendant qu'on suivait la session d'un autre : son dossier jetable part au lancement suivant.
    @Test func lesRestesDUnArretPartent() throws {
        let fm = FileManager.default, t = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        for d in ["invite-", "essai-", "copie-"].map({ $0 + UUID().uuidString }) + ["copie-de-travail", "essais-interface", "autre"] {
            try fm.createDirectory(at: t.appendingPathComponent(d), withIntermediateDirectories: true)
        }
        for f in ["video-v1.mp4", "compte-rendu-2026-12-31.pdf", "note.txt", "facture.pdf"] { try Data([1]).write(to: t.appendingPathComponent(f)) }
        Temporaires.effacer(Temporaires.restes(dans: t))
        #expect(try fm.contentsOfDirectory(atPath: t.path).sorted() == ["autre", "copie-de-travail", "essais-interface", "facture.pdf", "note.txt"])
        try? fm.removeItem(at: t)
    }

    /// Lire une vidéo ne la recopie pas, et une copie tronquée laissée par un arrêt n'est jamais lue.
    @Test func uneVideoSeLitSansCopie() throws {
        let fm = FileManager.default, t = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try fm.createDirectory(at: t, withIntermediateDirectories: true)
        let b = Bibliotheque(dossier: t.appendingPathComponent("bib"))
        let octets = Data(repeating: 7, count: 64_000_000)
        #expect(b.ecrireVideo("v1", octets))
        try Data([7]).write(to: t.appendingPathComponent("video-v1.mp4"))
        let h = ContinuousClock(), avant = h.measure { let d = b.video("v1"); try? d?.write(to: t.appendingPathComponent("avant.mp4")) }
        var u: URL?
        let apres = h.measure { u = b.videoALire("v1", "mp4", dans: t) }
        print("SONDE vidéo de 64 Mo · recopiée \(avant) · second nom \(apres)")
        #expect(try Data(contentsOf: #require(u)) == octets)
        try fm.removeItem(at: #require(u))
        #expect(b.video("v1")?.count == octets.count, "effacer le second nom ne touche pas la vidéo")
        try? fm.removeItem(at: t)
    }
}
