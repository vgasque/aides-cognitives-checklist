import Foundation
import Testing
import AidesModele
@testable import AidesMoteur

/// A2128 : ce qu'on coche puis décoche ne laisse aucune trace dans ce que l'app annonce ensuite (question de V, 01/01).
@Suite("Cocher puis décocher")
struct DecocherTests {
    private let t0 = Date(timeIntervalSince1970: 1_800_000_000)
    private let acr = Exemples.aides().first { $0.commun.code == "ACR" }!
    private let ana = Exemples.aides().first { $0.commun.code == "ANA" }!
    private let choquable = "ex-acr-b6", chocs = "ex-acr-n48", amio = 2

    private func auChoquable() -> Session {
        var s = Session(aide: acr, debut: t0); s.allerA(choquable, aide: acr, t: t0); return s
    }
    private func troisChocs(_ s: inout Session) { for k in 0..<3 { s.incrementer(chocs, aide: acr, t: t0 + 100 + Double(k)) } }

    @Test func avantLeSeuilPuisLeSeuil() {
        for d in [2.0, 30] {
            var s = auChoquable()
            s.basculer(amio, aide: acr, t: t0 + 1); s.basculer(amio, aide: acr, t: t0 + 1 + d)
            troisChocs(&s)
            #expect(s.moment(amio, aide: acr)?.etat == .atteint)
            #expect(s.moment(amio, aide: acr)?.retient == true)
        }
    }

    /// Cochée en avance au premier passage : le second le dit tout de suite, pas seulement une fois le seuil atteint.
    @Test func cocheeAUnPassageAnterieur() {
        var s = auChoquable()
        s.basculer(amio, aide: acr, t: t0 + 1)
        s.allerA("ex-acr-b0", aide: acr, t: t0 + 2); s.allerA(choquable, aide: acr, t: t0 + 3)
        #expect(s.moment(amio, aide: acr)?.etat == .faite)
        troisChocs(&s)
        #expect(s.moment(amio, aide: acr)?.etat == .faite)
        s.pasFaite(amio, aide: acr, t: t0 + 120)
        #expect(s.moment(amio, aide: acr)?.etat == .atteint)
    }

    /// Le minuteur qu'un geste compté relance ne garde pas l'heure d'un geste décoché, même passé les dix secondes.
    @Test func leMinuteurNeGardePasUnGesteDecoche() {
        for d in [5.0, 12, 290, 400] {
            var s = Session(aide: ana, debut: t0); s.allerA("ex-ana-b2", aide: ana, t: t0)
            s.basculer(0, aide: ana, t: t0 + 1)
            _ = s.avancer(aide: ana, t: t0 + 1 + d)
            s.basculer(0, aide: ana, t: t0 + 1 + d)
            _ = s.avancer(aide: ana, t: t0 + 900)
            #expect(s.compteurs["ex-ana-n40"] == 0)
            #expect(s.minuteurs["ex-ana-t41"]?.enMarche == false, "décochée après \(d) s")
            #expect(s.etatGeste("ex-ana-n40", aide: ana) == nil, "décochée après \(d) s")
        }
    }

    /// Il reste une vraie dose : le minuteur reprend depuis elle. Relancé à la main entre-temps, il n'est pas touché.
    @Test func ilRevientAuGesteQuiReste() {
        var s = Session(aide: ana, debut: t0); s.allerA("ex-ana-b2", aide: ana, t: t0)
        s.incrementer("ex-ana-n40", aide: ana, t: t0 + 10)
        s.basculer(0, aide: ana, t: t0 + 60)
        var main = s
        s.basculer(0, aide: ana, t: t0 + 90)
        #expect(s.minuteurs["ex-ana-t41"]?.depuis == t0 + 10)
        main.relancer("ex-ana-t41", t: t0 + 80); main.basculer(0, aide: ana, t: t0 + 90)
        #expect(main.minuteurs["ex-ana-t41"]?.depuis == t0 + 80)
    }

    /// Toute étape des deux exemples : cochée puis décochée, chaque moment du bloc est celui d'une session où rien n'a été touché.
    @Test func touteEtape() {
        for aide in [acr, ana] {
            for b in aide.blocs where b.nature == .faire {
                for (i, it) in aide.items(du: b).enumerated() where it.revue == nil {
                    for d in [3.0, 45] {
                        var n = Session(aide: aide, debut: t0); n.allerA(b.id, aide: aide, t: t0)
                        var s = n
                        s.basculer(i, aide: aide, t: t0 + 1); s.basculer(i, aide: aide, t: t0 + 1 + d)
                        for c in aide.compteurs { n.compteurs[c.id] = 9; s.compteurs[c.id]! += 9 - c.depart }
                        for k in aide.items(du: b).indices { #expect(s.moment(k, aide: aide) == n.moment(k, aide: aide), "\(aide.commun.code) \(b.titre) \(it.faire) \(d)") }
                        for c in aide.compteurs { #expect(s.etatGeste(c.id, aide: aide)?.mot == n.etatGeste(c.id, aide: aide)?.mot) }
                        #expect(s.reperes(aide) == n.reperes(aide))
                    }
                }
            }
        }
    }

    @Test func ceQuiReste() {
        var s = auChoquable()
        let it = acr.items(du: acr.bloc(choquable)!)[amio]
        #expect(s.resteAvant(it, aide: acr) == "3\u{00A0}chocs délivrés")
        s.compteurs[chocs] = 2
        #expect(s.resteAvant(it, aide: acr) == "1\u{00A0}choc délivré")
    }

    /// PWA A1577 : une dose retirée au journal, sa case revenue cochée (partage, reprise) ou recochée, n'en retire jamais une seconde.
    @Test(arguments: [0, 1, 2]) func uneDoseRetireeNEnRetirePasDeux(_ cas: Int) throws {
        let cn = "ex-ana-n40"
        var s = Session(aide: ana, debut: t0); s.allerA("ex-ana-b2", aide: ana, t: t0)
        s.incrementer(cn, aide: ana, t: t0 + 10)
        s.basculer(0, aide: ana, t: t0 + 60)
        let k = try #require(s.journal.last { $0.coche != nil }?.coche), e = try #require(s.journal.last { $0.coche != nil }?.id)
        s.annuler(e, aide: ana, t: t0 + 90)
        #expect(s.compteurs[cn] == 1)
        switch cas {
        case 0: #expect(!s.estCochee(0))                       // la case a suivi : rien à décocher
        case 1: s.coches.insert(k); s.basculer(0, aide: ana, t: t0 + 100)   // la case revient d'ailleurs
        default: s.basculer(0, aide: ana, t: t0 + 100); #expect(s.compteurs[cn] == 2); s.basculer(0, aide: ana, t: t0 + 130)
        }
        #expect(s.compteurs[cn] == 1)
        #expect(s.journal.filter { $0.ref == .compteur(cn) && $0.annuleLe == nil }.count == 1)
        #expect(s.minuteurs["ex-ana-t41"]?.depuis == t0 + 10)
    }

    /// A2133 : l'heure du repère corrigée, ou un minuteur échu dont l'heure d'arrêt est perdue : il est toujours celui du geste.
    @Test func lHeureCorrigeeNeLeLaissePasCourir() throws {
        var s = Session(aide: ana, debut: t0); s.allerA("ex-ana-b2", aide: ana, t: t0)
        s.basculer(0, aide: ana, t: t0 + 200)
        let e = try #require(s.journal.last { $0.coche != nil }?.id)
        var perdue = s
        s.corrigerHeure(e, a: t0 + 100, maintenant: t0 + 220)
        s.basculer(0, aide: ana, t: t0 + 230)
        #expect(s.minuteurs["ex-ana-t41"]?.enMarche == false)
        // Corrigée avant une autre dose, réelle : le minuteur va quand même à celle qui reste.
        var deux = Session(aide: ana, debut: t0); deux.allerA("ex-ana-b2", aide: ana, t: t0)
        deux.incrementer("ex-ana-n40", aide: ana, t: t0 + 150); deux.basculer(0, aide: ana, t: t0 + 200)
        deux.corrigerHeure(try #require(deux.journal.last { $0.coche != nil }?.id), a: t0 + 100, maintenant: t0 + 220)
        deux.basculer(0, aide: ana, t: t0 + 230)
        #expect(deux.minuteurs["ex-ana-t41"]?.depuis == t0 + 150)
        _ = perdue.avancer(aide: ana, t: t0 + 900)
        perdue.minuteurs["ex-ana-t41"]?.arreteDepuis = nil
        perdue.basculer(0, aide: ana, t: t0 + 905)
        #expect(perdue.minuteurs["ex-ana-t41"]?.ecouleMs == 0)
    }

    /// A2134 : A cochée, son heure corrigée, B donnée puis retirée : le minuteur est revenu à A, à son heure corrigée. Décocher A l'arrête.
    /// Et retirer au journal une dose corrigée AVANT une autre rend le minuteur à celle qui reste.
    @Test func lHeureCorrigeePuisUneAutreDoseRetiree() throws {
        let cn = "ex-ana-n40", tm = "ex-ana-t41"
        var s = Session(aide: ana, debut: t0); s.allerA("ex-ana-b2", aide: ana, t: t0)
        s.basculer(0, aide: ana, t: t0 + 100)
        let a = try #require(s.journal.last { $0.coche != nil }?.id)
        s.corrigerHeure(a, a: t0 + 40, maintenant: t0 + 110)
        #expect(s.minuteurs[tm]?.depuis == t0 + 100)   // corriger ne déplace pas un minuteur qui court
        s.incrementer(cn, aide: ana, t: t0 + 150)
        let b = try #require(s.journal.last { $0.ref == .compteur(cn) }?.id)
        s.annuler(b, aide: ana, t: t0 + 160)
        #expect(s.minuteurs[tm]?.depuis == t0 + 40)
        for tard in [170.0, 900] {
            var x = s; _ = x.avancer(aide: ana, t: t0 + tard)
            x.basculer(0, aide: ana, t: t0 + tard)
            #expect(x.compteurs[cn] == 0)
            #expect(x.minuteurs[tm]?.enMarche == false && x.minuteurs[tm]?.ecouleMs == 0, "à \(tard) s")
        }
        var d = Session(aide: ana, debut: t0); d.allerA("ex-ana-b2", aide: ana, t: t0)
        d.incrementer(cn, aide: ana, t: t0 + 50); d.incrementer(cn, aide: ana, t: t0 + 100)
        let e = try #require(d.journal.last?.id)
        d.corrigerHeure(e, a: t0 + 20, maintenant: t0 + 110)
        d.annuler(e, aide: ana, t: t0 + 120)
        #expect(d.minuteurs[tm]?.depuis == t0 + 50)
    }
}
