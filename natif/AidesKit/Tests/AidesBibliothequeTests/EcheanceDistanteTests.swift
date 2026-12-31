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

    /// A2068 : « Démarrer » n'est proposé que pour un minuteur jamais lancé ; touché deux fois, il ne relance rien.
    @Test func demarrerDepuisLaCarteUneSeuleFois() throws {
        let a = aide()
        var s = Session(aide: a, debut: t0)
        var o = CoupDOeil(s, aide: a, t: t0)
        #expect(o.minuteur == "b" && o.peutDemarrer && !o.peutArreter)
        let vu = s.empreinte(minuteur: "b", aide: a)
        do { let r = s.appliquer(.lancer(minuteur: "b", vu: vu), aide: a, t: t0 + 5); #expect(r) }
        do { let r = s.appliquer(.lancer(minuteur: "b", vu: s.empreinte(minuteur: "b", aide: a)), aide: a, t: t0 + 5.4); #expect(!r) }
        o = CoupDOeil(s, aide: a, t: t0 + 6)
        #expect(!o.peutDemarrer && o.peutArreter && o.cycle == 1)
        #expect(abs(try #require(o.fin).timeIntervalSince(t0 + 125)) < 0.01)
        // En pause, ou arrêté par « RACS » : ce n'est plus un premier départ.
        s.pause("b", t: t0 + 20)
        #expect(!CoupDOeil(s, aide: a, t: t0 + 21).peutDemarrer)
        s.demarrer("b", t: t0 + 30); s.arreterCycle("b", aide: a, t: t0 + 40)
        #expect(!CoupDOeil(s, aide: a, t: t0 + 41).peutDemarrer)
        // Une aide sans minuteur ne propose rien.
        let vide = Aide.vierge()
        #expect(!CoupDOeil(Session(aide: vide, debut: t0), aide: vide, t: t0).peutDemarrer)
    }

    /// A2087 : app rouverte 98 s après l'échéance d'un cycle de 2 min, l'accueil demandait encore l'analyse.
    @Test func uneEcheanceSeDateDElleMemePasDuReveil() throws {
        let a = aide()
        for (reveil, dite) in [(120.2, true), (134, true), (136, false), (218, false), (239, false), (241, true), (3600 + 98, false)] {
            var s = Session(aide: a, debut: t0); s.demarrer("b", t: t0)
            #expect(s.derniereEcheance("b", aide: a) == nil)
            #expect(s.avancer(aide: a, t: t0 + reveil) == ["b"])
            let e = try #require(s.derniereEcheance("b", aide: a))
            #expect(abs(e.timeIntervalSince(t0 + (reveil / 120).rounded(.down) * 120)) < 0.01)
            #expect(AnnonceCycle.vive(e, t: t0 + reveil) == dite, "réveil à \(reveil) s")
        }
        // Un cycle mis en pause puis repris : l'échéance suit le temps qui a vraiment tourné.
        var p = Session(aide: a, debut: t0); p.demarrer("b", t: t0); p.pause("b", t: t0 + 60); p.demarrer("b", t: t0 + 100)
        p.avancer(aide: a, t: t0 + 170)
        #expect(abs(try #require(p.derniereEcheance("b", aide: a)).timeIntervalSince(t0 + 160)) < 0.01)
        // Le cycle simple reste échu, à l'heure de son échéance.
        var s = Session(aide: a, debut: t0); s.demarrer("s", t: t0); s.avancer(aide: a, t: t0 + 900)
        #expect(s.derniereEcheance("s", aide: a) == t0 + 300)
        #expect(!AnnonceCycle.vive(nil, t: t0))
    }

    /// A2087 : « Arrêter » passe l'échéance ; l'horloge qui bat ensuite n'a plus rien à dire, sauf l'échéance d'après.
    @Test func uneEcheanceArreteeNeSeRepresentePas() {
        let a = aide(); var s = Session(aide: a, debut: t0); s.demarrer("b", t: t0); s.demarrer("s", t: t0)
        s.vuADistance("b", aide: a, t: t0 + 122)
        #expect(s.avancer(aide: a, t: t0 + 122.3).isEmpty)
        #expect(s.avancer(aide: a, t: t0 + 239).isEmpty)
        #expect(s.avancer(aide: a, t: t0 + 240.2) == ["b"])
        // Le minuteur simple, échu et pas encore vu, reste échu : lui se dit jusqu'à « Vu ».
        s.avancer(aide: a, t: t0 + 700)
        #expect(s.estEchu("s", aide: a) && s.minuteurs["s"]?.vu == false)
        s.vuADistance("s", aide: a, t: t0 + 701)
        #expect(s.minuteurs["s"]?.vu == true)
    }

    /// A2099 : un doigt pressé touche deux fois. « ✓ Analyse » prend la place de « Démarrer » et reste sous le doigt après
    /// lui-même : le second appui ne compte pas un cycle de plus, dans l'app comme au poignet.
    @Test func unDoubleAppuiNeComptePasUnCycleDePlus() {
        let a = aide()
        var s = Session(aide: a, debut: t0)
        s.demarrer("b", t: t0); s.analyseFaite("b", aide: a, t: t0 + 0.3)
        #expect(s.minuteurs["b"]?.cycles == 0)
        s.analyseFaite("b", aide: a, t: t0 + 100); s.analyseFaite("b", aide: a, t: t0 + 100.3)
        #expect(s.minuteurs["b"]?.cycles == 1)
        // Juste après l'échéance : le premier appui recale, le second se tait.
        s.avancer(aide: a, t: t0 + 220.2); s.analyseFaite("b", aide: a, t: t0 + 220.4); s.analyseFaite("b", aide: a, t: t0 + 220.7)
        #expect(s.minuteurs["b"]?.cycles == 2 && s.ecoule("b", t: t0 + 221.4) == 1)
        let vu = s.empreinte(minuteur: "b", aide: a)
        let pris = s.appliquer(.cycleSuivant(minuteur: "b", vu: vu), aide: a, t: t0 + 220.9)
        #expect(!pris && s.minuteurs["b"]?.cycles == 2)
    }

    /// A2104 : « Pause », « Relancer », « ✓ Analyse ». Le temps écoulé gardé par la pause faisait croire le tour reparti seul :
    /// l'analyse relançait le temps sans compter le cycle. Vu au Mac deux fois sur deux, à l'écran « Cycle 2 » au lieu de 3.
    @Test func uneAnalyseApresUnePauseCompteLeCycle() throws {
        let a = aide()
        for deja in 0...3 { for ecoule in [2.0, 20, 29, 40, 90] { for relue in [false, true] {
            var s = Session(aide: a, debut: t0), t = t0
            s.demarrer("b", t: t)
            for _ in 0..<deja { t += 60; s.analyseFaite("b", aide: a, t: t) }
            t += ecoule; s.avancer(aide: a, t: t); s.pause("b", t: t)
            if relue { s = try JSONDecoder().decode(Session.self, from: JSONEncoder().encode(s)) }
            t += 3; s.demarrer("b", t: t)
            t += 2.5; s.avancer(aide: a, t: t)
            var poignet = s
            s.analyseFaite("b", aide: a, t: t)
            #expect(s.minuteurs["b"]?.cycles == deja + 1 && s.restant("b", aide: a, t: t) == 120, "cycle \(deja + 1), pause à \(ecoule) s, relue \(relue)")
            let pris = poignet.appliquer(.cycleSuivant(minuteur: "b", vu: poignet.empreinte(minuteur: "b", aide: a)), aide: a, t: t)
            #expect(pris)
            #expect(poignet.minuteurs["b"]?.cycles == deja + 1, "au poignet, pause à \(ecoule) s")
        } } }
        // La pause tombe après un tour reparti SEUL : l'analyse de ce tour-là reste à dire, elle ne compte pas deux fois.
        var s = Session(aide: a, debut: t0); s.demarrer("b", t: t0); s.avancer(aide: a, t: t0 + 120.2)
        s.pause("b", t: t0 + 125); s.demarrer("b", t: t0 + 130)
        #expect(s.analyseAttendue("b", aide: a, t: t0 + 132))
        s.analyseFaite("b", aide: a, t: t0 + 132)
        #expect(s.minuteurs["b"]?.cycles == 1 && s.restant("b", aide: a, t: t0 + 132) == 120)
        // Et l'analyse suivante, après une autre pause, compte.
        s.pause("b", t: t0 + 140); s.demarrer("b", t: t0 + 143); s.analyseFaite("b", aide: a, t: t0 + 146)
        #expect(s.minuteurs["b"]?.cycles == 2)
        // « RACS » puis « Nouvel arrêt » : le cycle repart de zéro, une pause dedans ne change rien au compte.
        s.arreterCycle("b", aide: a, t: t0 + 150); s.reprendreCycle("b", aide: a, t: t0 + 200)
        let c = try #require(s.minuteurs["b"]?.cycles)
        s.pause("b", t: t0 + 210); s.demarrer("b", t: t0 + 213); s.analyseFaite("b", aide: a, t: t0 + 216)
        #expect(s.minuteurs["b"]?.cycles == c + 1)
    }

    /// A2104 : chez l'invité d'un partage, même règle : le tour reparti seul chez l'hôte se reconnaît à son numéro.
    @Test func leTourRepartiSeulSeReconnaitAuPartage() {
        let a = aide()
        var hote = Session(aide: a, debut: t0), invite = Session(aide: a, debut: t0)
        hote.demarrer("b", t: t0); invite.appliquer(PliPartage(session: hote))
        hote.avancer(aide: a, t: t0 + 120.2); invite.appliquer(PliPartage(session: hote))
        #expect(invite.analyseAttendue("b", aide: a, t: t0 + 122))
        hote.analyseFaite("b", aide: a, t: t0 + 125); invite.appliquer(PliPartage(session: hote))
        #expect(!invite.analyseAttendue("b", aide: a, t: t0 + 127))
        hote.pause("b", t: t0 + 130); invite.appliquer(PliPartage(session: hote)); hote.demarrer("b", t: t0 + 133); invite.appliquer(PliPartage(session: hote))
        #expect(!invite.analyseAttendue("b", aide: a, t: t0 + 135))
    }

    /// A2089 : les boutons du cycle restent après l'échéance, et « ✓ Analyse » touché là ne compte pas un second cycle.
    @Test func lAnalyseDiteApresLEcheanceNeComptePasDeux() {
        let a = aide()
        func parti(_ t: Double) -> Session { var s = Session(aide: a, debut: t0); s.demarrer("b", t: t0); s.avancer(aide: a, t: t0 + t); return s }
        #expect(!parti(119).analyseAttendue("b", aide: a, t: t0 + 119))
        var s = parti(120.2)
        #expect(s.analyseAttendue("b", aide: a, t: t0 + 120.2) && s.analyseAttendue("b", aide: a, t: t0 + 149))
        #expect(!s.analyseAttendue("b", aide: a, t: t0 + 151))
        // Dite douze secondes après : cycle 2, deux minutes pleines, plus rien d'attendu.
        s.analyseFaite("b", aide: a, t: t0 + 132)
        #expect(s.minuteurs["b"]?.cycles == 1 && s.restant("b", aide: a, t: t0 + 132) == 120)
        #expect(!s.analyseAttendue("b", aide: a, t: t0 + 133))
        #expect(s.avancer(aide: a, t: t0 + 251).isEmpty)
        #expect(s.avancer(aide: a, t: t0 + 252.2) == ["b"])
        #expect(s.minuteurs["b"]?.cycles == 2)
        // Avant l'échéance, comme la PWA : un cycle de plus, et les boutons partent.
        var v = parti(110)
        v.analyseFaite("b", aide: a, t: t0 + 110)
        #expect(v.minuteurs["b"]?.cycles == 1 && !v.analyseAttendue("b", aide: a, t: t0 + 111))
        // Passé la fenêtre, un toucher (panneau ouvert) compte un cycle.
        var p = parti(120.2); p.analyseFaite("b", aide: a, t: t0 + 170)
        #expect(p.minuteurs["b"]?.cycles == 2)
        // « RACS » juste après l'échéance arrête le cycle ; un minuteur simple n'attend rien.
        var r = parti(120.2); r.arreterCycle("b", aide: a, t: t0 + 125)
        #expect(!r.analyseAttendue("b", aide: a, t: t0 + 126))
        var e = Session(aide: a, debut: t0); e.demarrer("s", t: t0); e.avancer(aide: a, t: t0 + 301)
        #expect(!e.analyseAttendue("s", aide: a, t: t0 + 302))
        // Depuis la montre, même règle.
        var w = parti(120.2)
        let recu = w.appliquer(.cycleSuivant(minuteur: "b", vu: w.empreinte(minuteur: "b", aide: a)), aide: a, t: t0 + 125)
        #expect(recu)
        #expect(w.minuteurs["b"]?.cycles == 1)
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
