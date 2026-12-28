import Foundation
import Testing
@testable import AidesModele
import AidesBibliotheque
@testable import AidesCompte

@Suite("Synchro · relecture du lot 8 (sondes)") @MainActor struct Sondes {
    func app(_ s: FauxServeur, _ d: URL) async throws -> (Bibliotheque, Synchronisation) {
        let b = Bibliotheque(dossier: d); let k = Compte(transport: s, coffre: CoffreMemoire())
        try await k.verifierCode("v@exemple.fr", "12345678"); return (b, Synchronisation(compte: k, bibliotheque: b))
    }
    // A : restauree ailleurs, puis ce telephone rouvre apres la duree de la corbeille
    @Test func expirationTueRestauree() async throws {
        let s = FauxServeur(), d = dossierNeuf()
        let (b1, s1) = try await app(s, d)
        var a = Aide.vierge(); a.commun.titre = "ACR"; b1.enregistrer(a); await s1.passer()
        let j = 86_400_000.0, now = Date.now.timeIntervalSince1970 * 1000
        var x = b1.aide(a.id)!; x.commun.modifieLe = now - 40 * j; x.commun.supprimeLe = now - 40 * j
        _ = b1.appliquerLignes([], table: "cognitive_aids")
        b1.supprimer([a.id]); await s1.passer()
        // recule la suppression dans le fichier de l'appareil
        let f = d.appendingPathComponent("aides.json")
        let fs = try FileManager.default.contentsOfDirectory(atPath: d.path); _ = fs
        var t = try String(contentsOf: f, encoding: .utf8)
        let del = b1.aide(a.id)?.commun.supprimeLe ?? 0
        let n = String(Int(del)); #expect(t.contains(n))
        t = t.replacingOccurrences(of: n, with: String(Int(del - 40 * j))); try t.write(to: f, atomically: true, encoding: .utf8)
        // restauree sur la PWA
        var r = b1.aide(a.id)!; r.commun.supprimeLe = nil; r.commun.modifieLe = now - 20 * j
        s.tables["cognitive_aids"]![a.id] = Synchro.ligne(.aide(r), proprietaire: "u1")
        let (b2, s2) = try await app(s, d)
        #expect(b2.envoi.tombes.isEmpty, "l’expiration n’envoie rien")
        await s2.passer()
        #expect(s.tables["cognitive_aids"]![a.id]!["deleted_at"].chaine == nil, "l'aide restauree doit survivre")
        #expect(s.tables["cognitive_aids"]![a.id]!["data"]["title"].chaine == "ACR")
    }
    // D : restaurer ici, tirage suivant
    @Test func restaurerTient() async throws {
        let s = FauxServeur(); let (b, y) = try await app(s, dossierNeuf())
        var a = Aide.vierge(); a.commun.titre = "ACR"; b.enregistrer(a); await y.passer()
        b.supprimer([a.id]); await y.passer(); await y.passer()
        try await Task.sleep(for: .milliseconds(30))
        b.restaurer(a.id); await y.passer()
        #expect(b.aide(a.id)?.commun.supprimeLe == nil, "restauration defaite")
        #expect(s.tables["cognitive_aids"]![a.id]!["deleted_at"].chaine == nil)
    }
    // B : l'image d'ici reste quand la ligne revient allegee
    @Test func imageGardee() async throws {
        let s = FauxServeur(); let (b, y) = try await app(s, dossierNeuf())
        var a = Aide.vierge(); a.commun.titre = "ACR"
        a.commun.images = [ImageJointe(id: "img1", donnees: "data:image/png;base64,iVBORw0KGgo=", l: 10, h: 10, legende: "", echelle: 100)]
        b.enregistrer(a); await y.passer()
        #expect(b.aide(a.id)?.commun.images.count == 1)
        var l = s.tables["cognitive_aids"]![a.id]!.objet!; var dd = l["data"]!.objet!
        dd["images"] = [["id": "img1", "w": 10, "h": 10, "mime": "image/png", "size": 8, "fp": .string(Synchro.empreinteImage("data:image/png;base64,iVBORw0KGgo="))]]
        l["data"] = .object(dd); l["updated_at"] = .string(Horodatage.iso(Date.now.timeIntervalSince1970 * 1000 + 5000))
        s.tables["cognitive_aids"]![a.id] = .object(l); await y.passer()
        #expect(b.aide(a.id)?.commun.images.count == 1, "image perdue ici")
        #expect(b.aide(a.id)?.commun.imagesEnAttente.count ?? 0 <= 1)
        // D'autres octets sous le même id (empreinte différente) : l'image d'ici n'est pas gardée à sa place.
        var c = Aide.vierge().commun; c.imagesEnAttente = [ImageEnAttente(id: "img1", l: 1, h: 1, legende: "", echelle: 100, mime: "image/png", taille: 8, empreinte: "autre")]
        var l0 = Aide.vierge().commun; l0.images = b.aide(a.id)!.commun.images
        Bibliotheque.porterImagesPourEssai(&c, de: l0)
        #expect(c.images.isEmpty && c.imagesEnAttente.count == 1)
        // modifier ici : la reference repart
        var m = b.aide(a.id)!; m.commun.titre = "ACR 2"; m.commun.modifieLe += 1; b.enregistrer(m); await y.passer()
        #expect(s.tables["cognitive_aids"]![a.id]!.ecrireTexte.contains("img1"))
    }
}
extension JSON { var ecrireTexte: String { String(decoding: ecrire(), as: UTF8.self) } }
