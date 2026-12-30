import Testing
@testable import AidesModele

/// A1005 : comparer deux versions d'un protocole (`flattenProtocol`, `diffSuite`).
@Suite("Comparer deux protocoles")
struct ComparerProtocoleTests {
    @Test func lignesEtOrdre() {
        var a = Protocole.vierge(); a.commun.titre = "Sepsis"; a.texte = "Un\nDeux"
        var b = a; b.texte = "Un\nTrois"
        let d = a.comparer(avec: b)
        #expect(d.retablirait == ["Texte · Trois"] && d.supprimerait == ["Texte · Deux"] && d.reste == nil)
        var c = a; c.texte = "Deux\nUn"
        #expect(a.comparer(avec: c).reste != nil)
        #expect(a.comparer(avec: a).reste == nil && a.comparer(avec: a).retablirait.isEmpty)
    }
}
