import Testing
import Foundation
@testable import AidesMoteur
import AidesModele

@Test("« Terminer l'algorithme ✓ » : seulement sur un bloc final fait, hors complication ; retombe au bloc suivant")
func finDAlgorithme() throws {
    for a in Exemples.aides() {
        var s = Session(aide: a, debut: .now)
        // Sur le premier bloc (qui a une suite), rien ne se termine.
        var ok = s.terminerAlgorithme(aide: a, t: .now)
        #expect(!ok && !s.algorithmeTermine)
        let cibles = Set(a.excursions.map(\.cible))
        guard let fin = a.blocs.first(where: { $0.nature == .faire && $0.suivant == nil && !cibles.contains($0.id) }) else { continue }
        ok = s.allerA(fin.id, aide: a, t: .now)
        #expect(ok)
        if s.restantes(a) > 0 {
            ok = s.terminerAlgorithme(aide: a, t: .now)
            #expect(!ok)   // des étapes nécessaires restent
            for i in a.items(du: fin).indices where !s.estCochee(i) { _ = s.basculer(i, aide: a, t: .now) }
        }
        #expect(s.restantes(a) == 0)
        ok = s.terminerAlgorithme(aide: a, t: .now)
        #expect(ok && s.algorithmeTermine)
        ok = s.terminerAlgorithme(aide: a, t: .now)
        #expect(!ok)   // une fois
        // Relue du disque, la session le garde ; d'avant ce champ, elle le lit « non ».
        let d = try JSONEncoder().encode(s)
        #expect(try JSONDecoder().decode(Session.self, from: d).algorithmeTermine)
        var o = try #require(try JSONSerialization.jsonObject(with: d) as? [String: Any])
        o["algorithmeTermine"] = nil
        #expect(try !JSONDecoder().decode(Session.self, from: JSONSerialization.data(withJSONObject: o)).algorithmeTermine)
        // Un autre bloc : la bannière retombe.
        if let dep = a.depart { _ = s.allerA(dep, aide: a, t: .now); #expect(!s.algorithmeTermine) }
    }
}

@Test("Ce qui reste ouvert à la fin : étapes critiques non cochées des blocs parcourus, minuteurs qui tournent")
func resteOuvertALaFin() throws {
    for a in Exemples.aides() {
        var s = Session(aide: a, debut: .now)
        let b = try #require(s.blocCourant(a))
        let crit = a.items(du: b).filter { $0.niveau == .critique && $0.revue == nil }.count
        var r = s.resteOuvert(a)
        #expect(r.critiques == crit)
        #expect(r.ou == (crit > 0 ? b.titre : ""))
        for i in a.items(du: b).indices where !s.estCochee(i) { _ = s.basculer(i, aide: a, t: .now) }
        r = s.resteOuvert(a)
        #expect(r.critiques == 0)
        #expect(r.minuteurs == s.minuteurs.values.filter(\.enMarche).count)
    }
}
