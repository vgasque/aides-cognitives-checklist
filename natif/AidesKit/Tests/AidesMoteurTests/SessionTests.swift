import Foundation
import Testing
import AidesModele
@testable import AidesMoteur

@Suite("Session")
struct SessionTests {
    let acr = Exemples.aides().first { $0.commun.code == "ACR" }!
    let ana = Exemples.aides().first { $0.commun.code == "ANA" }!
    let t0 = Date(timeIntervalSince1970: 1_000_000)
    func t(_ s: Double) -> Date { t0.addingTimeInterval(s) }

    @Test func departEtProgression() {
        let s = Session(aide: acr, debut: t0)
        #expect(s.blocCourant(acr)?.id == acr.depart)
        #expect(s.progression(acr).faites == 0)
        #expect(s.progression(acr).total == 4)
    }

    @Test func cocherLanceLeCycle() throws {
        var s = Session(aide: acr, debut: t0)
        let items = acr.items(du: try #require(s.blocCourant(acr)))
        let i = try #require(items.firstIndex { $0.lance != nil })
        s.basculer(i, aide: acr, t: t(1))
        let m = try #require(items[i].lance)
        #expect(s.minuteurs[m]?.enMarche == true)
        #expect(abs(s.ecoule(m, t: t(31)) - 30) < 0.001)
        #expect(s.estCochee(i))
        s.basculer(i, aide: acr, t: t(20))
        #expect(!s.estCochee(i))
        #expect(s.minuteurs[m]?.enMarche == true)   // passé 10 s, décocher ne rend plus le minuteur
        s.basculer(i, aide: acr, t: t(21))
        s.basculer(i, aide: acr, t: t(22))
        #expect(s.minuteurs[m]?.enMarche == true)   // rendu à son état d'avant la coche : il tournait
    }

    /// A2153 (`restartCourse`) : le chemin s'efface ; l'heure, les compteurs, le journal et les numéros de visite restent.
    @Test func recommencerGardeToutSaufLeChemin() throws {
        var s = Session(aide: acr, debut: t0)
        s.basculer(0, aide: acr, t: t(1))
        let c = try #require(acr.compteurs.first), cx = try #require(acr.excursions.first)
        s.incrementer(c.id, aide: acr, t: t(2))
        let ouverte = s.ouvrirComplication(cx.cible, aide: acr, t: t(3)); #expect(ouverte)
        let n = s.journal.filter { $0.annuleLe == nil }.count, visites = s.chemin.map(\.visite)
        s.recommencer(aide: acr, t: t(60))
        #expect(s.chemin.count == 1 && s.passageCourant?.bloc == acr.depart)
        #expect(!s.dansUneComplication && s.ancres.isEmpty)
        #expect(!visites.contains(s.passageCourant!.visite) && !s.estCochee(0))
        #expect(s.debut == t0 && s.compteurs[c.id] == c.depart + max(1, c.pas))
        #expect(s.journal.filter { $0.annuleLe == nil }.count == n)
    }

    /// A2084 : un minuteur que son bloc a armé, puis relancé par une coche, n'est plus à son bloc : quitter la boucle ne
    /// l'arrête plus (la PWA : `linkArm(…, '')`). Décoché aussitôt, il lui revient.
    @Test func relanceParUneCocheIlSurvitALaSortieDeLaBoucle() throws {
        let a = Migration.aide(["id": "f1", "title": "T", "start": "b1", "timers": [["id": "t1", "label": "T", "type": "interval", "seconds": 300]],
            "items": [["id": "i1", "role": "do", "do": "Lancer", "starts": "t1"]],
            "blocks": [["id": "b1", "kind": "do", "title": "Boucle", "items": ["i1"], "timer": "t1", "next": "b2"],
                       ["id": "b2", "kind": "decision", "title": "Encore ?", "options": [["label": "Oui", "target": "b1"], ["label": "Non", "target": "b3"]]],
                       ["id": "b3", "kind": "do", "title": "Suite", "items": []]]])
        for (coche, decoche, tourne) in [(false, false, false), (true, false, true), (true, true, false)] {
            var s = Session(aide: a, debut: t0)
            if s.minuteurs["t1"]?.enMarche != true { s.demarrer("t1", t: t0) }
            s.continuer(aide: a, t: t(1)); s.choisir(0, aide: a, t: t(2))   // le bloc l'arme à l'entrée
            if coche { s.basculer(0, aide: a, t: t(3)) }
            if decoche { s.basculer(0, aide: a, t: t(4)) }
            s.continuer(aide: a, t: t(5)); s.choisir(1, aide: a, t: t(6))
            #expect(s.passageCourant?.bloc == "b3")
            #expect(s.minuteurs["t1"]?.enMarche == tourne, "coche \(coche), décoche \(decoche)")
        }
    }

    @Test func cycleQuiBoucleCompteSesCycles() throws {
        var s = Session(aide: acr, debut: t0)
        let cycle = try #require(acr.minuteurs.first { $0.boucle })
        s.demarrer(cycle.id, t: t0)
        #expect(s.avancer(aide: acr, t: t(119)).isEmpty)
        #expect(s.avancer(aide: acr, t: t(121)) == [cycle.id])
        #expect(s.minuteurs[cycle.id]?.cycles == 1)
        #expect(abs(s.ecoule(cycle.id, t: t(121)) - 1) < 0.001)
        s.avancer(aide: acr, t: t(121 + 240))
        #expect(s.minuteurs[cycle.id]?.cycles == 3)
    }

    @Test func cycleSimpleResteEchu() throws {
        var s = Session(aide: ana, debut: t0)
        let m = try #require(ana.minuteurs.first)
        s.demarrer(m.id, t: t0)
        #expect(s.avancer(aide: ana, t: t(Double(m.secondes) + 1)) == [m.id])
        #expect(s.estEchu(m.id, aide: ana))
        #expect(s.restant(m.id, aide: ana, t: t(999)) == 0)
    }

    /// A1549 : constaté bien après (app suspendue), l'arrêt se date de l'échéance, pas du pas qui le voit.
    @Test func echuDateDeSonEcheance() throws {
        var s = Session(aide: ana, debut: t0)
        let m = try #require(ana.minuteurs.first)
        s.demarrer(m.id, t: t0)
        s.avancer(aide: ana, t: t(Double(m.secondes) + 600))
        #expect(s.minuteurs[m.id]?.arreteDepuis == t(Double(m.secondes)))
    }

    @Test func compteurRelanceSonMinuteur() throws {
        var s = Session(aide: ana, debut: t0)
        let c = try #require(ana.compteurs.first { !$0.relance.isEmpty })
        s.demarrer(c.relance, t: t0)
        s.incrementer(c.id, aide: ana, t: t(100))
        #expect(s.compteurs[c.id] == 1)
        #expect(abs(s.ecoule(c.relance, t: t(110)) - 10) < 0.001)
    }

    @Test func decisionEtBoucle() throws {
        var s = Session(aide: acr, debut: t0)
        let ok1 = s.continuer(aide: acr, t: t(1))
        #expect(ok1)
        let d = try #require(s.blocCourant(acr))
        #expect(d.nature == .decision)
        let ok2 = s.choisir(0, aide: acr, t: t(2))
        #expect(ok2)
        let ok3 = s.continuer(aide: acr, t: t(3))
        #expect(ok3)
        #expect(s.blocCourant(acr)?.id == d.id)
        #expect(s.passages(sur: d.id) == 2)
        // Les cases d'une nouvelle visite sont neuves.
        let ok4 = s.choisir(0, aide: acr, t: t(4))
        #expect(ok4)
        #expect(s.progression(acr).faites == 0)
    }

    @Test func jalonAuCompte() throws {
        var s = Session(aide: acr, debut: t0)
        let bd = try #require(acr.blocs.first { !$0.jalons.isEmpty })
        let j = try #require(bd.jalons.first)
        s.continuer(aide: acr, t: t(1))
        #expect(s.jalonsAtteints(acr).isEmpty)
        for k in 0..<j.n { s.incrementer(j.compteur, aide: acr, t: t(2 + Double(k))) }
        #expect(s.jalonsAtteints(acr).count == 1)
    }

    @Test func complicationEtReprise() throws {
        var s = Session(aide: acr, debut: t0)
        let ici = try #require(s.passageCourant)
        let cx = try #require(acr.excursions.first)
        let ok5 = s.ouvrirComplication(cx.cible, aide: acr, t: t(1))
        #expect(ok5)
        #expect(s.dansUneComplication)
        let ok6 = s.reprendre(aide: acr, t: t(2))
        #expect(ok6)
        #expect(s.blocCourant(acr)?.id == ici.bloc)
        #expect(!s.dansUneComplication)
    }

    /// A918 : une complication où l'on est déjà ne se rouvre pas (un seul « Reprendre » ramène au bloc).
    @Test func complicationDejaOuverte() throws {
        var s = Session(aide: acr, debut: t0)
        let ici = try #require(s.passageCourant)
        let cx = try #require(acr.excursions.first { $0.cible != ici.bloc })
        let a1 = s.ouvrirComplication(cx.cible, aide: acr, t: t(1))
        #expect(a1)
        let n = s.chemin.count
        let a2 = s.ouvrirComplication(cx.cible, aide: acr, t: t(2))
        #expect(!a2)
        #expect(s.chemin.count == n && s.retours.count == 1)
        s.reprendre(aide: acr, t: t(3))
        #expect(s.passageCourant == ici && !s.dansUneComplication)
    }

    /// A333 : « Reprendre » revient sur le passage interrompu — même visite, mêmes coches, rien ne repart.
    @Test func reprendreGardeLesCoches() throws {
        var s = Session(aide: acr, debut: t0)
        let ici = try #require(s.passageCourant)
        s.basculer(0, aide: acr, t: t(1))
        #expect(s.estCochee(0))
        let m = acr.bloc(ici.bloc)?.minuteur
        let avant = m.flatMap { s.minuteurs[$0] }
        let cx = try #require(acr.excursions.first { $0.cible != ici.bloc })
        s.ouvrirComplication(cx.cible, aide: acr, t: t(5))
        s.basculer(0, aide: acr, t: t(6))
        s.reprendre(aide: acr, t: t(10))
        #expect(s.passageCourant == ici)                 // même visite
        #expect(s.estCochee(0))                          // la coche est toujours là
        #expect(s.chemin.count == 2)                     // aucun passage neuf
        #expect(s.chemin.first?.bloc == cx.cible)        // la carte ⚡ juste avant
        if let m { #expect(s.minuteurs[m] == avant) }    // le minuteur du bloc ne repart pas
        // Deux complications de suite : chacune ramène la précédente.
        let cx2 = try #require(acr.excursions.last)
        s.ouvrirComplication(cx.cible, aide: acr, t: t(20))
        s.ouvrirComplication(cx2.cible, aide: acr, t: t(21))
        s.reprendre(aide: acr, t: t(22))
        if cx2.cible != cx.cible { #expect(s.passageCourant?.bloc == cx.cible) }
        s.reprendre(aide: acr, t: t(23))
        #expect(s.passageCourant == ici && s.estCochee(0))
    }

    @Test func racsArreteEtMene() throws {
        var s = Session(aide: acr, debut: t0)
        let cycle = try #require(acr.minuteurs.first { $0.arret != nil })
        s.demarrer(cycle.id, t: t0)
        s.arreterCycle(cycle.id, aide: acr, t: t(50))
        #expect(s.minuteurs[cycle.id]?.enMarche == false)
        #expect(s.blocCourant(acr)?.id == cycle.arretVers)
        s.reprendreCycle(cycle.id, aide: acr, t: t(60))
        #expect(s.minuteurs[cycle.id]?.enMarche == true)
        #expect(s.ecoule(cycle.id, t: t(61)) < 2)
    }

    @Test func journalReversible() throws {
        var s = Session(aide: acr, debut: t0)
        s.horodater("Intubation", t: t(5))
        let e = try #require(s.journal.last)
        s.annuler(e.id, t: t(6))
        #expect(s.journal.last?.annuleLe != nil)
        s.annuler(e.id, t: t(7))
        #expect(s.journal.last?.annuleLe == nil)
    }

    @Test func seCodeEtSeRelit() throws {
        var s = Session(aide: acr, debut: t0)
        s.basculer(0, aide: acr, t: t(1))
        let d = try JSONEncoder().encode(s)
        #expect(try JSONDecoder().decode(Session.self, from: d) == s)
    }

    /// Le Journal de la Conduite ne compte ni la réponse à une décision ni l'entrée en complication (`annex`).
    @Test func journalSansDecisionNiComplication() throws {
        var s = Session(aide: acr, debut: t0)
        for k in 0..<4 { s.horodater("g\(k)", t: t(Double(k))) }
        s.basculer(0, aide: acr, t: t(5)); s.continuer(aide: acr, t: t(5)); _ = s.choisir(0, aide: acr, t: t(6))
        let cx = try #require(acr.excursions.first)
        _ = s.ouvrirComplication(cx.cible, aide: acr, t: t(7))
        let r = s.derniersReperes()
        #expect(r.count == 4)
        #expect(r.allSatisfy { if case .libre = $0.ref { true } else { false } })
        var v = Session(aide: acr, debut: t0)
        v.basculer(0, aide: acr, t: t(1)); v.continuer(aide: acr, t: t(1)); _ = v.choisir(0, aide: acr, t: t(2))
        _ = v.ouvrirComplication(cx.cible, aide: acr, t: t(3))
        #expect(v.derniersReperes().allSatisfy { $0.estChronologique })
    }

    /// Un temps démesuré (fichier abîmé, appareil fautif) ne doit jamais arrêter l'app en session (31/12).
    @Test func unTempsDemesureNArretePas() {
        let aide = acr
        let t = Date(timeIntervalSince1970: 1_800_000_000)
        guard let m = aide.minuteurs.first(where: { $0.nature == .cycle && $0.boucle }) else { Issue.record("pas de cycle"); return }
        for ms in [Double.infinity, 1e300, 9e15, -1e300, .nan] {
            var s = Session(aide: aide, debut: t)
            s.demarrer(m.id, t: t)
            s.minuteurs[m.id]?.ecouleMs = ms
            _ = s.empreinte(minuteur: m.id, aide: aide)
            s.avancer(aide: aide, t: t.addingTimeInterval(1))
            let e = s.minuteurs[m.id]?.ecouleMs ?? 0
            #expect(ms.isNaN || e <= Double(m.secondes) * 1000)
        }
        #expect(EtatMinuteur.tempsLu(.infinity) == 0 && EtatMinuteur.tempsLu(1e300) == 3.6e9 && EtatMinuteur.tempsLu(-5) == 0 && EtatMinuteur.tempsLu(1500) == 1500)
    }
}
