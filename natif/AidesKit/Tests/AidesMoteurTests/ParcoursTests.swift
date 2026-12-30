import Foundation
import Testing
import AidesModele
@testable import AidesMoteur

@Suite("Le parcours en petit (A2063)")
struct ParcoursTests {
    let t = Date(timeIntervalSince1970: 1_000_000)
    func ana() throws -> Aide { try #require(Exemples.aides().first { $0.commun.code == "ANA" }) }

    @Test func dOuLOnVientOuCelaMene() throws {
        let a = try ana()
        var s = Session(aide: a, debut: t)
        let b1 = try #require(s.blocCourant(a)), b2 = try #require(b1.suivant.flatMap { a.bloc($0) })
        var p = Parcours(s, aide: a)
        #expect(p.avant == nil && p.faits == 0 && p.ici == b1.titre && p.suites.map(\.titre) == [b2.titre] && p.ensuite == b2.titre)
        // On avance sans tout cocher : le bloc d'avant n'est pas dit « fait ».
        s.allerA(b2.id, aide: a, t: t)
        p = Parcours(s, aide: a)
        #expect(p.avant?.titre == b1.titre && p.avant?.fait == false && p.faits == 1)
        // Une décision : ses réponses, dans l'ordre et avec les mots de l'auteur.
        #expect(b2.nature == .decision && p.suites.map(\.reponse) == (b2.options ?? []).map(\.libelle))
        #expect(p.ensuite == "\(p.suites.count) réponses possibles")
    }

    @Test func uneComplicationRamene() throws {
        let a = try ana()
        var s = Session(aide: a, debut: t)
        let ici = try #require(s.blocCourant(a))
        s.ouvrirComplication(a.excursions[0].cible, aide: a, t: t)
        let p = Parcours(s, aide: a)
        #expect(p.retour == ici.titre && p.suites.isEmpty && p.ensuite == "retour à " + ici.titre)
    }

    @Test func uneBoucleSeDit() throws {
        let acr = try #require(Exemples.aides().first { $0.commun.code == "ACR" })
        var s = Session(aide: acr, debut: t)
        let d = try #require(acr.blocs.first { $0.nature == .decision })
        let b = try #require(acr.blocs.first { $0.suivant == d.id && $0.id != s.blocCourant(acr)?.id })
        s.allerA(d.id, aide: acr, t: t); s.allerA(b.id, aide: acr, t: t)
        #expect(Parcours(s, aide: acr).suites == [.init(reponse: "", titre: d.titre, deja: true)])
        s.allerA(d.id, aide: acr, t: t)
        #expect(Parcours(s, aide: acr).passage == 2)
        // Une aide qui compte des gestes garde la place des « ＋ ».
        let o = CoupDOeil(s, aide: acr, t: t)
        #expect(!o.gestes.isEmpty && o.ensuite.isEmpty && o.passes == 0)
    }
}
