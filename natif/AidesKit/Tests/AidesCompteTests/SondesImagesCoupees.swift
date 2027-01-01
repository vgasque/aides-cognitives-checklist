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
        // Relancée sans réseau, l'app le dit encore (A2131).
        #expect(Synchronisation(compte: c, bibliotheque: Bibliotheque(dossier: b.dossier)).coupee == .init(quoi: "images", reste: 8))
        // Le réseau revient : tout arrive, et plus rien ne se dit.
        s.sous { s.horsLigne = false }; s.apresListe = nil
        await sy.passer()
        #expect(b.imagesAttendues.isEmpty && sy.coupee == nil)
    }

    /// A2113, mesuré sur l'iPhone simulé à 1 Mo/s : les images du protocole ouvert attendaient tous les PDF du compte.
    @Test func ceQuiEstOuvertPasseDevantLesDocuments() async throws {
        let s = FauxServeur()
        let b = Bibliotheque(dossier: FileManager.default.temporaryDirectory.appendingPathComponent("devant-" + UUID().uuidString))
        let c = Compte(transport: s, coffre: CoffreMemoire())
        try await c.verifierCode("v@exemple.fr", "12345678")
        func proto(_ id: String, _ ims: [JSON], _ docs: [JSON]) {
            s.tables["protocols"]![id] = ["id": .string(id), "owner_id": "u1", "library_id": .null, "title": .string(id), "updated_at": "2026-12-30T10:00:00.000Z",
                                          "deleted_at": .null, "data": ["id": .string(id), "title": .string(id), "body": "x", "images": .array(ims), "attachments": .array(docs)]]
        }
        func im(_ i: String) -> JSON {
            let png = SondesEditionSynchro.png + Data(i.utf8); s.stockage["u/u1/\(i).png"] = png
            return ["id": .string(i), "w": 10, "h": 10, "mime": "image/png", "size": .number(Double(png.count)), "fp": ""]
        }
        func pdf(_ i: String) -> JSON {
            let d = Data("%PDF-1.4 \(i)".utf8); s.stockage["u/u1/\(i).pdf"] = d
            return ["id": .string(i), "name": .string(i), "size": .number(Double(d.count)), "pages": 1]
        }
        proto("p0", [im("autre")], (0..<6).map { pdf("d\($0)") })
        proto("p1", [im("lu1"), im("lu2")], [pdf("joint")])
        // On ouvre « p1 » pendant que le deuxième document arrive.
        let coupe = Coupe()
        s.apresMotif = "/storage/v1/object/attachments/"
        s.apresListe = { coupe.n += 1; if coupe.n == 2 { await MainActor.run { b.aLEcran.insert("p1") } } }
        await Synchronisation(compte: c, bibliotheque: b).passer()
        let ordre = s.sous { s.appels }.filter { $0.contains("GET") && $0.contains("/attachments/") }.map { String($0.split(separator: "/").last!) }
        #expect(ordre.count == 10, "\(ordre)")
        // Deux éléments de même date arrivent dans un ordre quelconque : « joint » a pu venir avant l'ouverture.
        #expect(Set(ordre[2..<4]) == ["lu1.png", "lu2.png"] && ordre.prefix(5).contains("joint.pdf"), "\(ordre)")
        #expect(b.imagesAttendues.isEmpty)
    }
}
