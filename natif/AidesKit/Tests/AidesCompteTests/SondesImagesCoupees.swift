import Foundation
import Testing
@testable import AidesModele
import AidesBibliotheque
@testable import AidesCompte

/// Le réseau tombe pendant que les images d'un compte arrivent (A2111, mesuré sur l'iPhone simulé le 1er janvier) : la
/// réception s'arrête, ne compte que le reçu, et le dit ; elle ne continue pas dans le vide jusqu'à « 273 / 274 ».
@Suite("Images · réseau coupé en route") @MainActor struct SondesImagesCoupees {
    final class Coupe: @unchecked Sendable { var n = 0 }

    @Test func laReceptionSArreteEtLeDit() async throws {
        let s = FauxServeur(), coupe = Coupe()
        let b = Bibliotheque(dossier: FileManager.default.temporaryDirectory.appendingPathComponent("imgcoup-" + UUID().uuidString))
        let c = Compte(transport: s, coffre: CoffreMemoire())
        try await c.verifierCode("v@exemple.fr", "12345678")
        var ims: [JSON] = []
        for i in 0..<12 {
            let png = SondesEditionSynchro.png + Data([UInt8(i)])
            s.stockage["u/u1/i\(i).png"] = png
            ims.append(["id": .string("i\(i)"), "w": 10, "h": 10, "mime": "image/png", "size": .number(Double(png.count)), "fp": ""])
        }
        s.tables["protocols"]!["p1"] = ["id": "p1", "owner_id": "u1", "library_id": .null, "title": "Brûlures", "updated_at": "2026-12-30T10:00:00.000Z",
                                        "deleted_at": .null, "data": ["id": "p1", "title": "Brûlures", "body": "x", "images": .array(ims)]]
        s.apresMotif = "/storage/v1/object/attachments/"
        s.apresListe = { coupe.n += 1; if coupe.n == 4 { s.sous { s.horsLigne = true } } }
        let sy = Synchronisation(compte: c, bibliotheque: b)
        await sy.passer()
        #expect(b.imagesAttendues.count == 8, "reste \(b.imagesAttendues.count)")
        let essais = s.sous { s.essaisMuets }
        #expect(essais <= 3, "\(essais) requêtes lancées dans le vide")
        var erreur = false; if case .erreur = sy.etat { erreur = true }
        #expect(erreur, "état \(sy.etat)")
        #expect(sy.coupee == .init(quoi: "images", reste: 8))
        // Le réseau revient : tout arrive, et plus rien ne se dit.
        s.sous { s.horsLigne = false }; s.apresListe = nil
        await sy.passer()
        #expect(b.imagesAttendues.isEmpty && sy.coupee == nil)
    }
}
