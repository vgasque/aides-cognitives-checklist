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

    /// A2039 : un chronomètre ajouté compte sans jamais sonner ; il se nomme et survit à l'enregistrement de la PWA.
    @Test func chronometreAdHocNeSonnePas() throws {
        var s = Session(aide: acr, debut: t0)
        let nouveau = s.ajouterChronometre(t: t0)
        let id = try #require(nouveau)
        #expect(acr.avec(s).minuteurs.last?.nature == .chronometre)
        #expect(!s.avancer(aide: acr.avec(s), t: t0.addingTimeInterval(4000)).contains(id))
        #expect(s.ecoule(id, t: t0.addingTimeInterval(90)) == 90)
        s.nommerAdHoc(id, "  Garrot  ", t: t0)
        #expect(acr.avec(s).minuteurs.last?.libelle == "Garrot")
        s.nommerAdHoc(id, "  ", t: t0)
        #expect(acr.avec(s).minuteurs.last?.libelle == "Garrot")
        let relue = try #require(Session(enregistrementPWA: s.enregistrementPWA()))
        #expect(acr.avec(relue).minuteurs.last?.nature == .chronometre)
    }

    /// J118 : l'heure d'un repère se corrige, le journal se range, l'heure d'origine reste et revient.
    @Test func heureCorrigee() throws {
        var s = Session(aide: acr, debut: t0)
        let t = t0.addingTimeInterval(600)
        s.horodater("A", t: t0.addingTimeInterval(300))
        s.horodater("B", t: t)
        let b = s.journal.last!.id
        s.corrigerHeure(b, a: t.addingTimeInterval(60), maintenant: t)   // pas encore passée
        #expect(s.journal.last?.id == b && s.journal.last?.tOrigine == nil)
        s.corrigerHeure(b, a: t0.addingTimeInterval(120), maintenant: t)
        #expect(s.journal.first?.id == b)
        s.corrigerHeure(b, a: t0.addingTimeInterval(180), maintenant: t)
        #expect(s.journal.first?.tOrigine == t)
        let relue = try #require(Session(enregistrementPWA: s.enregistrementPWA()))
        #expect(relue.journal.first?.tOrigine == t)
        s.retablirHeure(b, maintenant: t)
        #expect(s.journal.last?.t == t && s.journal.last?.tOrigine == nil)
    }

    @Test func heureAutourDeMinuit() {
        var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "Europe/Paris")!
        let o = c.date(from: DateComponents(year: 2026, month: 12, day: 30, hour: 0, minute: 3, second: 20))!
        #expect(c.dateComponents([.day, .hour, .minute], from: Session.heureProche(o, heure: 23, minute: 58, calendrier: c)) == DateComponents(day: 29, hour: 23, minute: 58))
        #expect(Session.heureProche(o, heure: 0, minute: 3, calendrier: c) == o)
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
