import Foundation
import Testing
import AidesModele
@testable import AidesMoteur

@Suite("Minuteurs et compteurs ad hoc, jalons suivis")
struct AdHocTests {
    let acr = Exemples.aides().first { $0.commun.code == "ACR" }!
    let t0 = Date(timeIntervalSince1970: 1_000_000)

    @Test func minuteurAdHocSonne() throws {
        var s = Session(aide: acr, debut: t0)
        let nouveau = s.ajouterMinuteur(secondes: 180, t: t0)
        let id = try #require(nouveau)
        let a = acr.avec(s)
        #expect(a.minuteurs.last?.libelle == "3 min")
        #expect(s.minuteurs[id]?.enMarche == true)
        #expect(s.avancer(aide: a, t: t0.addingTimeInterval(181)).contains(id))
        #expect(s.estEchu(id, aide: a))
        #expect(acr.minuteurs.allSatisfy { $0.id != id })   // l'aide elle-même n'a pas changé
        let relue = try JSONDecoder().decode(Session.self, from: JSONEncoder().encode(s))
        #expect(acr.avec(relue).minuteurs.count == acr.minuteurs.count + 1)
        s.retirerAdHoc(id, t: t0)
        #expect(acr.avec(s).minuteurs.count == acr.minuteurs.count)
    }

    @Test func compteurAdHocNaitAUn() throws {
        var s = Session(aide: acr, debut: t0)
        let nouveau = s.ajouterCompteur(aide: acr, t: t0)
        let id = try #require(nouveau)
        #expect(s.compteurs[id] == 1)
        #expect(s.journal.last?.ref == .compteur(id))
        s.incrementer(id, aide: acr.avec(s), t: t0)
        #expect(s.compteurs[id] == 2)
    }

    /// A1550 : le compte rendu nomme un compteur ajouté en session, dans la chronologie comme dans le tableau, que
    /// l'appelant passe l'aide nue ou déjà augmentée.
    @Test func compteRenduNommeLeCompteurAdHoc() throws {
        var s = Session(aide: acr, debut: t0)
        let nouveau = s.ajouterCompteur(aide: acr, t: t0)
        _ = try #require(nouveau)
        for a in [acr, acr.avec(s)] {
            let r = CompteRendu(session: s, aide: a, maintenant: t0)
            #expect(r.chronologie.contains { $0.libelle == "Compteur 1 n° 1" })
            #expect(r.compteurs.filter { $0.libelle == "Compteur 1" }.count == 1)
        }
    }

    @Test func jalonsSuivisCompteLeCompteur() throws {
        var s = Session(aide: acr, debut: t0)
        let js = s.jalonsSuivis(acr)
        let j = try #require(js.first { $0.jalon.mesure == .compte })
        #expect(j.valeur == 0 && !j.atteint)
        for _ in 0..<j.jalon.n { s.incrementer(j.jalon.compteur, aide: acr, t: t0) }
        #expect(s.jalonsSuivis(acr).first { $0.id == j.id }?.atteint == true)
    }
}
