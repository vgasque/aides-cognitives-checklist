import Foundation
import Testing
import AidesModele
@testable import AidesMoteur

/// « Relire à voix haute » (Do-Verify) : la trace de la passe, sans effet de lien, et l'écart qui ne décoche jamais.
@Suite("Relire à voix haute")
struct VerificationTests {
    let acr = Exemples.aides().first { $0.commun.code == "ACR" }!
    let ana = Exemples.aides().first { $0.commun.code == "ANA" }!
    let t0 = Date(timeIntervalSince1970: 1_000_000)

    @Test func constatEtEcart() throws {
        var s = Session(aide: acr, debut: t0)
        s.basculer(1, aide: acr, t: t0)
        #expect(s.constat(1) == nil)                     // cochée avant la passe : encore à constater
        s.constater(0, aide: acr, t: t0)
        #expect(s.estCochee(0) && s.constat(0) == .constate)
        s.signalerEcart(1, aide: acr, t: t0)
        #expect(s.estCochee(1) && s.constat(1) == .ecart) // un écart ne décoche jamais
        s.signalerEcart(2, aide: acr, t: t0)
        #expect(!s.estCochee(2) && s.constat(2) == .ecart) // ni ne coche
        let relue = try JSONDecoder().decode(Session.self, from: JSONEncoder().encode(s))
        #expect(relue.constat(0) == .constate && relue.constat(2) == .ecart)
    }

    @Test func constateNeCompteRien() throws {
        // Une étape qui compte un geste : « Constaté ✓ » la coche sans ajouter au compteur, et la décocher n'y retire rien.
        for aide in [acr, ana] {
            var s = Session(aide: aide, debut: t0)
            for _ in 0..<12 {
                guard let b = s.blocCourant(aide) else { break }
                let items = aide.items(du: b)
                if let i = items.firstIndex(where: { $0.compte != nil }), let id = items[i].compte {
                    let avant = s.compteurs[id]
                    s.constater(i, aide: aide, t: t0)
                    #expect(s.compteurs[id] == avant)
                    s.basculer(i, aide: aide, t: t0)
                    #expect(!s.estCochee(i) && s.compteurs[id] == avant)
                    return
                }
                if b.nature == .decision { s.choisir(0, aide: aide, t: t0) } else {
                    for i in items.indices where !s.estCochee(i) { s.basculer(i, aide: aide, t: t0) }
                    if !s.continuer(aide: aide, t: t0) { break }
                }
            }
        }
        Issue.record("aucune étape qui compte un geste dans les exemples")
    }
}
