import Foundation
import Testing
@testable import AidesModele
import AidesMoteur
@testable import AidesBibliotheque

@Suite("L'échéance vue hors de l'app (A2064, A2065)") struct EcheanceDistanteTests {
    let t0 = Date(timeIntervalSince1970: 1_800_000_000)
    func aide() -> Aide {
        var a = Aide.vierge()
        a.minuteurs = [Minuteur(id: "b", libelle: "Cycle RCP", nature: .cycle, secondes: 120, boucle: true, aEcheance: "Analyse du rythme", arret: "RACS", reprise: "Nouvel arrêt"),
                       Minuteur(id: "s", libelle: "Réévaluation", nature: .cycle, secondes: 300, boucle: false, aEcheance: "")]
        return a
    }

    /// Le retour de V : app endormie, « Arrêter » sur l'alarme. La carte, l'app et la montre disent le même cycle et la même fin.
    @Test func arreterLAlarmeMontreLeCycleReparti() throws {
        let a = aide()
        for retard in [0.4, 3, 47, 119, 121, 1000] {
            var s = Session(aide: a, debut: t0); s.demarrer("b", t: t0)
            let carte = CoupDOeil(s, aide: a, t: t0)
            var montre = s
            let t = t0 + 120 + retard
            do { let r = s.vuADistance("b", aide: a, t: t); #expect(!r) }
            let apres = CoupDOeil(s, aide: a, t: t)
            #expect(apres.phase == .marche && !apres.vu)
            #expect(apres.cycle == 2 + Int(retard / 120))
            // La carte laissée seule arrive au même cycle et à la même heure.
            let seule = carte.rattrape(t)
            #expect(seule.cycle == apres.cycle && seule.tete == apres.tete)
            #expect(abs(try #require(seule.fin).timeIntervalSince(try #require(apres.fin))) < 0.01)
            // La montre a battu de son côté : même empreinte, ses gestes valent encore.
            var u = t0; while u < t { u = min(t, u + 0.5); montre.avancer(aide: a, t: u) }
            #expect(montre.empreinte(minuteur: "b", aide: a) == s.empreinte(minuteur: "b", aide: a))
            #expect(abs(try #require(CoupDOeil(montre, aide: a, t: t).fin).timeIntervalSince(try #require(apres.fin))) < 0.01)
        }
    }

    @Test func avantLEcheanceLaCarteNeBougePas() {
        let a = aide(); var s = Session(aide: a, debut: t0); s.demarrer("b", t: t0)
        let o = CoupDOeil(s, aide: a, t: t0)
        #expect(o.rattrape(t0 + 119) == o)
        #expect(o.rattrape(t0 + 120).cycle == 2)
    }

    @Test func vuSurUnMinuteurSimple() {
        let a = aide(); var s = Session(aide: a, debut: t0); s.demarrer("s", t: t0)
        var tot = s
        do { let r = tot.vuADistance("s", aide: a, t: t0 + 200); #expect(!r) }
        do { let r = s.vuADistance("s", echeance: t0 + 100, aide: a, t: t0 + 320); #expect(!r) }   // une autre échéance
        #expect(s.estEchu("s", aide: a) && s.minuteurs["s"]?.vu == false)
        do { let r = s.vuADistance("s", echeance: t0 + 300, aide: a, t: t0 + 320); #expect(r) }
        #expect(s.minuteurs["s"]?.arreteDepuis == t0 + 300)
        do { let r = s.vuADistance("s", echeance: t0 + 300, aide: a, t: t0 + 321); #expect(!r) }   // touché deux fois
    }

    @Test func racsDemandeDeuxTouchers() {
        let d = t0
        #expect(DemandeArret.reponse(affichee: d, close: nil, t: d + 0.6) == .tropTot)
        #expect(DemandeArret.reponse(affichee: d, close: nil, t: d + 1.2) == .oui)
        // La carte montre encore « Confirmer » 25 s après : il confirme (A2067).
        #expect(DemandeArret.reponse(affichee: d, close: nil, t: d + 25) == .oui)
        #expect(DemandeArret.reponse(affichee: d, close: d - 60, t: d + 2) == .oui)
        // Annulée ou déjà confirmée : plus rien.
        #expect(DemandeArret.reponse(affichee: d, close: d, t: d + 2) == .deja)
        #expect(DemandeArret.reponse(affichee: d, close: d + 3, t: d + 5) == .deja)
        #expect(DemandeArret.vive(d, t: d + 7.9) && !DemandeArret.vive(d, t: d + 8))
    }
}
