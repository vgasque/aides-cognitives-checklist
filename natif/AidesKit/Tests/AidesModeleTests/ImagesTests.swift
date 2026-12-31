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

@Suite struct CompressionTests {
    /// Une data-URL d'environ `n` octets, reconnaissable par sa lettre.
    static func image(_ lettre: String, _ n: Int) -> String { "data:image/jpeg;base64," + String(repeating: lettre, count: n * 4 / 3) }

    @Test func laPlusDouceQuiSuffit() async throws {
        var a = Aide.vierge()
        let lourde = Self.image("A", 6_000_000), moyenne = Self.image("B", 3_000_000), petite = Self.image("C", 2_100_000)
        let b = a.ajouterBloc(titre: "B1")
        for (d, bloc) in [(lourde, String?.none), (moyenne, String?.none), (petite, b)] {
            a.commun.images.append(ImageJointe(id: Identifiant.nouveau("i"), donnees: d, l: 100, h: 100, legende: "", echelle: 100))
            if let bloc, let i = a.blocs.firstIndex(where: { $0.id == bloc }) { a.blocs[i].image = d }
        }
        #expect(Images.poids(a) == 13_200_000)   // la petite compte deux fois
        // Un encodeur factice : la taille suit la qualité (à 1180 px) puis la taille.
        let plan = await Images.plan(a, budget: 12_500_000) { d, cote, q in
            let n = Images.poids(d)
            let f = q * Double(cote) / 1180 / 0.95
            return (Self.image(String(d.dropFirst(23).prefix(1)).lowercased(), Int(Double(n) * f)), cote, cote)
        }
        #expect(plan.ok && plan.avant == 13_200_000 && plan.apres <= 12_500_000)
        // La plus lourde d'abord, au palier le plus doux : la petite (même à deux copies) reste intacte.
        #expect(plan.recodages[lourde]?.palier == 0)
        #expect(plan.recodages[petite] == nil)
        #expect(plan.lignes.first?.contains("qualité 78") == true)
        #expect(plan.lignes.last?.hasSuffix("inchangée") == true || plan.lignes.last?.hasSuffix("inchangées") == true)
        var c = a
        #expect(c.appliquer(plan) == plan.recodages.count)
        #expect(Images.poids(c) == plan.apres)
    }
}

/// Le temps de décoder et de peser une image de 250 Ko (`AIDES_VITESSE`).
@Test(.enabled(if: ProcessInfo.processInfo.environment["AIDES_VITESSE"] != nil)) func vitesseDesImages() {
    let u = Images.dataURL(Data((0..<255_000).map { UInt8(truncatingIfNeeded: $0 &* 31) }))
    let c = ContinuousClock()
    var t = c.now; for _ in 0..<20 { _ = Images.octets(u) }; print("VITESSE décoder \((c.now - t) / 20)")
    t = c.now; for _ in 0..<20 { _ = Images.poids(u) }; print("VITESSE peser \((c.now - t) / 20)")
}
@Test func uneImageCoupeeEnLignesSeDecode() {
    let d = Data((0..<90).map { UInt8($0) }), b = d.base64EncodedString()
    #expect(Images.octets("data:image/png;base64," + b.prefix(40) + "\r\n " + b.dropFirst(40)) == d)
}
