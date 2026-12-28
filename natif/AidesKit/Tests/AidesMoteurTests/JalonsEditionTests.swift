import Testing
import AidesModele
@testable import AidesMoteur

/// Les jalons dans l'éditeur : la condition en mots (`jalonCondLbl`), trois au plus par bloc.
struct JalonsEditionTests {
    @Test func conditionEnMotsCommeLaPWA() {
        var a = Aide.vierge()
        let c = a.ajouterCompteur()
        if let i = a.compteurs.firstIndex(where: { $0.id == c }) { a.compteurs[i].libelle = "Chocs délivrés (choc)" }
        #expect(a.conditionJalon(Jalon(mesure: .compte, n: 3, compteur: c)) == "Chocs délivrés ≥ 3")
        #expect(a.conditionJalon(Jalon(mesure: .passage, n: 1)) == "à partir du 1ᵉʳ passage")
        #expect(a.conditionJalon(Jalon(mesure: .passage, n: 2)) == "à partir du 2ᵉ passage")
        #expect(a.conditionJalon(Jalon(mesure: .compte, n: 2, compteur: "absent")) == "compteur ≥ 2")
    }

    @Test func troisJalonsAuPlus() {
        var a = Aide.vierge()
        let b = a.ajouterBloc()
        let r = (0..<4).map { _ in a.ajouterJalon(b) }
        #expect(r == [true, true, true, false])
        #expect(a.bloc(b)?.jalons.count == 3)
    }
}

/// « Comparer » une version (`diffFicheLines`) : ce que restaurer rétablirait et supprimerait.
struct ComparerVersionTests {
    @Test func retablitEtSupprime() {
        var ancienne = Aide.vierge()
        ancienne.commun.titre = "Choc"
        let b = ancienne.ajouterBloc(titre: "Début")
        ancienne.ajouterEtape(b, 0, "Appeler le renfort")
        var actuelle = ancienne
        actuelle.commun.titre = "Choc anaphylactique"
        if let id = actuelle.bloc(b)?.items?.first { actuelle.modifierItem(id) { $0.faire = "Appeler le SMUR" } }
        let d = actuelle.comparer(avec: ancienne)
        #expect(d.retablirait.contains("Titre · Choc"))
        #expect(d.retablirait.contains { $0.hasSuffix("Appeler le renfort") })
        #expect(d.supprimerait.contains("Titre · Choc anaphylactique"))
        #expect(actuelle.comparer(avec: actuelle).retablirait.isEmpty)
    }
}
