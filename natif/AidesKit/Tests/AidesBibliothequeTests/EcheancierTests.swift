import Foundation
import Testing
import AidesModele
import AidesMoteur
@testable import AidesBibliotheque

@Suite("L'horloge du poignet (A2061)") @MainActor
struct EcheancierTests {
    let t = Date(timeIntervalSince1970: 1_000_000)
    func acr() throws -> (Aide, Minuteur) {
        let a = try #require(Exemples.aides().first { $0.commun.code == "ACR" })
        return (a, try #require(a.minuteurs.first { $0.nature == .cycle && $0.boucle }))
    }

    /// Le défaut du 31/12 : l'écran ouvert avant « Démarrer », puis laissé tranquille, ne disait jamais l'échéance.
    @Test func demarreApresLOuvertureLEcheanceSeDitUneFois() throws {
        let b = Bibliotheque(dossier: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString))
        let (a, m) = try acr()
        let aide = try #require(b.aides.first { $0.titre == a.titre })
        _ = b.demarrer(aide, t: t)
        let battement: (Date) -> BattementMontre? = { [id = aide.id] in b.battre(id, t: $0) }   // la capture de la vue
        var e = Echeancier(), dites: [Echeancier.Echeance] = [], bientot = 0
        let depart = t.addingTimeInterval(5), P = Double(m.secondes)
        for k in 0..<Int((P * 2 + 40) * 2) {
            let ici = t.addingTimeInterval(Double(k) / 2)
            if ici == depart { b.modifier(aide) { $0.demarrer(m.id, t: ici) } }
            let y = battement(ici), x = try #require(y)
            let pas = e.battre(avant: x.avant, apres: x.apres, aide: x.aide, t: ici)
            dites += pas.echeances; bientot += pas.bientot.count
        }
        #expect(dites.map { $0.t.timeIntervalSince(depart).rounded() } == [P, 2 * P])
        #expect(dites.map(\.cycles) == [1, 2] && dites.allSatisfy(\.boucle))
        #expect(bientot == (m.signalAvant == nil ? 0 : 2))
    }

    /// Le miroir arrive avec le cycle déjà compté par l'iPhone : l'échéance se sent quand même. « Cycle suivant », lui, n'en est pas une.
    @Test func lIPhoneACompteLePremier() throws {
        let (a, m) = try acr()
        var s = Session(aide: a, debut: t)
        s.demarrer(m.id, t: t)
        var miroir = MiroirMontre.de([(s, a)]), e = Echeancier()
        let P = Double(m.secondes)
        func battre(_ d: Double) throws -> [Echeancier.Echeance] {
            let y = miroir.battre(session: s.id, t: t.addingTimeInterval(d)), x = try #require(y)
            return e.battre(avant: x.avant, apres: x.apres, aide: x.aide, t: t.addingTimeInterval(d)).echeances
        }
        #expect(try battre(P - 1).isEmpty)
        s.avancer(aide: a, t: t.addingTimeInterval(P + 0.1)); miroir = MiroirMontre.de([(s, a)])
        #expect(try battre(P + 0.3).count == 1)
        #expect(try battre(P + 0.8).isEmpty)
        s.cycleSuivant(m.id, t: t.addingTimeInterval(P + 40)); miroir = MiroirMontre.de([(s, a)])
        #expect(try battre(P + 40.5).isEmpty)
        // Le poignet a dormi au-delà d'une échéance : elle se dit à son heure, pas à celle du réveil.
        #expect(try battre(P + 40 + P + 9).first?.t.timeIntervalSince(t).rounded() == 2 * P + 40)
        let autre = miroir.battre(session: "autre", t: t)
        #expect(autre == nil)
    }

    @Test func unMinuteurSimpleSonneUneFois() throws {
        let a = try #require(Exemples.aides().first { a in a.minuteurs.contains { $0.nature == .cycle && !$0.boucle && $0.secondes > 0 } })
        let m = try #require(a.minuteurs.first { $0.nature == .cycle && !$0.boucle && $0.secondes > 0 })
        var s = Session(aide: a, debut: t), e = Echeancier()
        s.demarrer(m.id, t: t)
        var n = 0
        for k in 0..<4 {
            let ici = t.addingTimeInterval(Double(m.secondes) - 1 + Double(k)), avant = s
            s.avancer(aide: a, t: ici)
            n += e.battre(avant: avant, apres: s, aide: a, t: ici).echeances.filter { $0.minuteur == m.id }.count
        }
        #expect(n == 1)
    }
}

@Test("Un nom sur deux lignes se coupe entre deux mots, jamais dedans")
func nomSurDeuxLignes() {
    #expect(Libelle.deuxLignes("Adrénaline") == "Adrénaline")
    #expect(Libelle.deuxLignes("") == "")
    #expect(Libelle.deuxLignes("Adrénaline IM") == "Adrénaline\nIM")
    #expect(Libelle.deuxLignes("Bolus de remplissage") == "Bolus de\nremplissage")
}
