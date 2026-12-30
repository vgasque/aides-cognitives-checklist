import Testing
@testable import AidesModele

@Suite("« Régler comme… »")
struct ReglerCommeTests {
    @Test func jumelleEtRecopie() throws {
        var a = Aide.vierge()
        let b1 = a.ajouterBloc(titre: "Choquable"), b2 = a.ajouterBloc(titre: "Non choquable")
        let i1 = try #require(a.bloc(b1)?.items?.first), i2 = try #require(a.bloc(b2)?.items?.first)
        a.modifierItem(i1) { $0.faire = "Adrénaline  1 mg"; $0.niveau = .critique; $0.repetition = .unPassageSurN; $0.tousLes = 2; $0.attendu = "après le 3e choc" }
        a.modifierItem(i2) { $0.faire = "adrénaline 1 mg"; $0.attendu = "immédiatement" }
        let j = try #require(a.jumelle(b2, 0))
        #expect(j.bloc.id == b1 && j.item.id == i1)
        #expect(Aide.Reglages(j.item).mots == "même importance, même rythme")
        a.reglerComme(b2, 0, source: i1)
        let it = try #require(a.item(i2))
        #expect(it.niveau == .critique && it.repetition == .unPassageSurN && it.tousLes == 2)
        #expect(it.attendu == "immédiatement")       // la réponse attendue n'est pas un réglage
        #expect(a.jumelle(b2, 0) == nil)              // réglages identiques : plus rien à proposer
        #expect(a.jumelle(b1, 0) == nil)
    }
}
