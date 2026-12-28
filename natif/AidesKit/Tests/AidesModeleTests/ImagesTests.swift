import Foundation
import Testing
@testable import AidesModele

@Suite("Images d'une aide")
struct ImagesTests {
    let png = "data:image/png;base64,iVBORw0KGgo="   // 8 octets (signature PNG)

    @Test func octetsEtPoids() {
        #expect(Images.octets(png)?.count == 8)
        #expect(Images.poids(png) == 8)
        #expect(Images.octets("http://x") == nil)
        #expect(Images.mo(3_565_158) == "3,4\u{00A0}Mo")
    }

    @Test func galerieEtBloc() throws {
        var a = Aide.vierge()
        let b = a.ajouterBloc(titre: "Bloc")
        let ajout = a.ajouterImage(png, l: 10, h: 5)
        let id = try #require(ajout)
        #expect(Images.poids(a) == 8)
        a.afficher(id, dans: b)
        #expect(a.bloc(b)?.image == png)
        #expect(Images.poids(a) == 16)            // affichée dans un bloc : deux copies
        a.legender(id, "Schéma")
        a.remplacerImage(id, par: "data:image/png;base64,AAAA", l: 1, h: 1)
        #expect(a.bloc(b)?.image == "data:image/png;base64,AAAA")   // le bloc suit
        a.afficher(id, dans: String?.none)
        #expect(a.bloc(b)?.image == nil)
        a.afficher(id, dans: b)
        a.retirerImage(id)
        #expect(a.commun.images.isEmpty && a.bloc(b)?.image == nil)
    }

    @Test func reconciliationIdempotente() {
        var a = Aide.vierge()
        let b = a.ajouterBloc(titre: "Bloc")
        a.modifierBloc(b) { $0.image = png }
        a.reconcilierImages(); a.reconcilierImages()
        #expect(a.commun.images.count == 1)
        #expect(a.blocAffichant(a.commun.images[0])?.id == b)
    }

    @Test func plafond() {
        #expect(Images.jauge(Images.maxAide + 1) == .plein)
        #expect(Images.jauge(Images.maxAide * 9 / 10) == .proche)
        #expect(Images.jauge(10) == .ok)
    }
}
