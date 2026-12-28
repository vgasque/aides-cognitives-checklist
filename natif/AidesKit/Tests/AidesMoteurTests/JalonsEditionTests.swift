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

    /// A1541 : la structure compte — un jalon, une réponse, une suite redirigés ne sont plus « aucune différence ».
    @Test func laStructureCompte() {
        var ancienne = Aide.vierge()
        let b1 = ancienne.ajouterBloc(titre: "Début")
        let b2 = ancienne.ajouterBloc(titre: "Fin")
        ancienne.modifierBloc(b1) { $0.suivant = b2 }
        var actuelle = ancienne
        actuelle.modifierBloc(b1) { $0.suivant = nil }
        #expect(actuelle.comparer(avec: ancienne).retablirait.contains { $0.contains("suite → Fin") })
        var j = ancienne
        _ = j.ajouterJalon(b1)
        #expect(j.comparer(avec: ancienne).supprimerait.isEmpty)   // un jalon vide n'est pas gardé
        j.modifierBloc(b1) { $0.jalons[0].texte = "Envisager une FV réfractaire" }
        let dj = j.comparer(avec: ancienne)
        #expect(dj.supprimerait.contains { $0.contains("jalon") })
        var o = ancienne
        o.blocs.swapAt(0, 1)
        let d = o.comparer(avec: ancienne)
        #expect(d.retablirait.isEmpty && d.supprimerait.isEmpty)
        #expect(d.reste != nil)
    }
}
