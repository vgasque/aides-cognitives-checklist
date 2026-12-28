import Foundation
import Testing
import AidesModele
import AidesBibliotheque
@testable import AidesCompte

/// Sondes de la relecture des fichiers par le serveur (eb08d97 à 3ce4347). Rouges tant que le défaut est là.
@Suite("Sondes · stockage") @MainActor struct SondesStockage {
    let png = Data([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 1, 2, 3, 4])
    func appareil(_ s: FauxServeur) async throws -> (Bibliotheque, Synchronisation) {
        try await SynchroDeuxAppareilsTests().appareil(s)
    }

    /// L'image retirée sur un autre appareil : la PWA efface son fichier. Une version restaurée ici doit le renvoyer.
    @Test func uneVersionRestaureeRenvoieSonImage() async throws {
        let s = FauxServeur()
        let (b, sy) = try await appareil(s)
        var a = Aide.vierge(); a.commun.titre = "Illustrée"
        let url = "data:image/png;base64," + png.base64EncodedString()
        let id = a.ajouterImage(url, l: 4, h: 3, bloc: a.blocs[0].id)!
        b.enregistrer(a); await sy.passer()
        #expect(s.stockage["u/u1/\(id).png"] == png)
        // la PWA retire l'image, puis supprime son fichier (ménage de `_syncImages`)
        var sans = b.aide(a.id)!
        sans.commun.images = []; for i in sans.blocs.indices { sans.blocs[i].image = nil }
        sans.commun.modifieLe += 60_000
        s.tables["cognitive_aids"]![a.id] = Synchro.ligne(.aide(sans), proprietaire: "u1")
        s.stockage["u/u1/\(id).png"] = nil
        await sy.passer()
        #expect(b.aide(a.id)!.commun.images.isEmpty)
        // restaurée ici
        var r = b.aide(a.id)!
        r.commun.images = [ImageJointe(id: id, donnees: url, l: 4, h: 3, legende: "", echelle: 100)]
        r.commun.modifieLe += 60_000
        b.enregistrer(r); await sy.passer()
        let im = s.tables["cognitive_aids"]![a.id]!["data"]["images"].tableau![0]
        #expect(im["data"].chaine != nil || s.stockage["u/u1/\(id).png"] == png, "ni l'image dans la ligne, ni son fichier : perdue pour les autres appareils")
    }

    /// Demande `var refusPOST = false` dans `FauxServeur` : le POST d'un fichier rend 413 quand il est vrai.
    /// Un PDF refusé par le serveur (trop lourd, type) ne doit pas empêcher les images d'arriver.
    @Test func unFichierRefuseNArretePasLesImages() async throws {
        let s = FauxServeur()
        let (b, sy) = try await appareil(s)
        var a = Aide.vierge(); a.commun.titre = "PWA"
        var l = Synchro.ligne(.aide(a), proprietaire: "u1").objet!; var d = l["data"]!.objet!
        d["images"] = [["id": "im1", "w": 4, "h": 3, "mime": "image/png", "size": 12, "fp": "x"]]
        l["data"] = .object(d); s.tables["cognitive_aids"]![a.id] = .object(l); s.stockage["u/u1/im1.png"] = png
        s.refusPOST = true
        var c = Aide.vierge(); c.commun.titre = "Avec PDF"
        guard case .success(let doc) = b.joindreDocument(Data("%PDF-1.4 essai".utf8), nom: "reco.pdf", deja: 0) else { Issue.record("PDF refusé"); return }
        c.commun.documents = [doc]; b.enregistrer(c)
        await sy.passer()
        #expect(b.aide(a.id)?.commun.imagesEnAttente.isEmpty == true, "l'image attend derrière un PDF refusé")
    }
}
