import Foundation
import Testing
import AidesModele
@testable import AidesMoteur

/// Le moment des étapes comparé à la PWA : `natif/outils/vecteurs-moteur.mjs` rejoue des scénarios dans `momentOf`,
/// `momPass` et `stepsDone`, ce test rejoue les mêmes gestes dans `Session` et compare pas à pas.
@Suite("Moment des étapes (vecteurs de la PWA)")
struct MomentTests {
    struct Scenario: Decodable { let aide: Int; let gestes: [[Geste]]; let pas: [Pas] }
    enum Geste: Decodable {
        case mot(String), n(Int)
        init(from d: Decoder) throws {
            let c = try d.singleValueContainer()
            if let i = try? c.decode(Int.self) { self = .n(i) } else { self = .mot(try c.decode(String.self)) }
        }
    }
    struct Pas: Decodable { let bloc: String; let mom: [Etape]; let faites: Faites }
    struct Faites: Decodable { let d: Int; let t: Int }
    struct Etape: Decodable { let mo: Mo?; let ps: Ps? }
    struct Mo: Decodable { let st: String; let why: String?; let req: Int?; let first: Int?; let at: Int?; let n: Int? }
    struct Ps: Decodable { let ever: Bool; let since: Int }

    static let scenarios: [Scenario] = {
        let url = Bundle.module.url(forResource: "vecteurs-moment", withExtension: "json")!
        return try! JSONDecoder().decode([Scenario].self, from: Data(contentsOf: url))
    }()

    static let st: [Moment.Etat: String] = [.attente: "wait", .faite: "gone", .maintenant: "due", .auBesoin: "need", .atteint: "met"]

    func verifier(_ s: Session, _ aide: Aide, _ pas: Pas, _ ou: String) {
        #expect(s.passageCourant?.bloc == pas.bloc, "\(ou) : bloc")
        let f = s.etapesFaites(aide)
        #expect(f.faites == pas.faites.d && f.total == pas.faites.t, "\(ou) : étapes faites \(f) ≠ \(pas.faites)")
        guard let p = s.passageCourant, let b = aide.bloc(p.bloc) else { return }
        let items = aide.items(du: b)
        for (i, e) in pas.mom.enumerated() {
            let m = s.moment(i, aide: aide)
            if let mo = e.mo {
                #expect(m.map { Self.st[$0.etat] } == mo.st, "\(ou) étape \(i) : état \(String(describing: m))")
                #expect(m?.pourquoi?.rawValue == mo.why, "\(ou) étape \(i) : pourquoi")
                #expect(m?.retient == (mo.req == 1), "\(ou) étape \(i) : retient")
                #expect(m?.premier == (mo.first == 1), "\(ou) étape \(i) : premier")
                #expect(m?.depuis == mo.at, "\(ou) étape \(i) : depuis")
                #expect(m?.n == mo.n, "\(ou) étape \(i) : n")
            } else {
                #expect(m == nil, "\(ou) étape \(i) : aucun moment attendu, \(String(describing: m))")
            }
            if let ps = e.ps {
                let q = Moment.passages(items[i], aide: aide, chemin: s.chemin, coches: s.coches, visite: p.visite)
                #expect(q.deja == ps.ever && q.depuis == ps.since, "\(ou) étape \(i) : passages \(q)")
            }
        }
    }

    @Test(arguments: 0..<2) func scenario(_ k: Int) throws {
        let sc = Self.scenarios[k]
        let code = sc.aide == 0 ? "ANA" : "ACR"
        let aide = try #require(Exemples.aides().first { $0.commun.code == code })
        let t0 = Date(timeIntervalSince1970: 1_000_000)
        var s = Session(aide: aide, debut: t0)
        verifier(s, aide, sc.pas[0], "départ")
        for (j, g) in sc.gestes.enumerated() {
            let t = t0.addingTimeInterval(Double(j + 1))
            guard case .mot(let m) = g[0] else { continue }
            let n: Int = { if g.count > 1, case .n(let x) = g[1] { return x } else { return 0 } }()
            switch m {
            case "c": s.basculer(n, aide: aide, t: t)
            case "k": s.continuer(aide: aide, t: t)
            default: s.choisir(n, aide: aide, t: t)
            }
            verifier(s, aide, sc.pas[j + 1], "\(code) geste \(j + 1) \(m)\(n)")
        }
    }

    @Test func continuerAttendLesEtapesQuiRetiennent() throws {
        let acr = try #require(Exemples.aides().first { $0.commun.code == "ACR" })
        let t0 = Date(timeIntervalSince1970: 1_000_000)
        var s = Session(aide: acr, debut: t0)
        #expect(s.restantes(acr) == 4)
        #expect(s.suivanteARetenir(acr) == 0)
        s.basculer(0, aide: acr, t: t0)
        #expect(s.restantes(acr) == 3)
        #expect(s.suivanteARetenir(acr) == 1)
    }
}

@Suite("Coches liées et journal (A377, A440, A1177, A1196)")
struct CochesLieesTests {
    let acr = Exemples.aides().first { $0.commun.code == "ACR" }!
    let ana = Exemples.aides().first { $0.commun.code == "ANA" }!
    let t0 = Date(timeIntervalSince1970: 1_000_000)
    func t(_ s: Double) -> Date { t0.addingTimeInterval(s) }

    /// Anaphylaxie : « Adrénaline IM » compte un geste et relance le minuteur de 5 min.
    func adrenaline(_ s: inout Session) -> (index: Int, compteur: String, minuteur: String) {
        let items = ana.items(du: s.blocCourant(ana)!)
        let i = items.firstIndex { $0.compte != nil }!
        let c = items[i].compte!
        return (i, c, ana.compteurs.first { $0.id == c }!.relance)
    }

    @Test func decocherDefaitLeCompteEtRendLeMinuteur() {
        var s = Session(aide: ana, debut: t0)
        let a = adrenaline(&s)
        s.basculer(a.index, aide: ana, t: t(1))
        #expect(s.compteurs[a.compteur] == 1)
        #expect(s.minuteurs[a.minuteur]?.enMarche == true)
        #expect(s.journal.last?.ref == .compteur(a.compteur))
        s.basculer(a.index, aide: ana, t: t(5))   // dans les 10 s
        #expect(s.compteurs[a.compteur] == 0)
        #expect(s.minuteurs[a.minuteur]?.enMarche == false)
        #expect(s.journal.last?.annuleLe != nil)
    }

    /// A2128 a renversé la règle reprise de la PWA (le minuteur continuait) : sans geste vivant, il n'a rien à décompter.
    @Test func horsDuDelaiLeMinuteurSArrete() {
        var s = Session(aide: ana, debut: t0)
        let a = adrenaline(&s)
        s.basculer(a.index, aide: ana, t: t(1))
        s.basculer(a.index, aide: ana, t: t(30))
        #expect(s.compteurs[a.compteur] == 0)
        #expect(s.minuteurs[a.minuteur]?.enMarche == false)
    }

    @Test func retirerPuisRetablirUnRepere() {
        var s = Session(aide: ana, debut: t0)
        let a = adrenaline(&s)
        s.incrementer(a.compteur, aide: ana, t: t(10))
        s.incrementer(a.compteur, aide: ana, t: t(100))
        let dernier = s.journal.last!
        s.annuler(dernier.id, aide: ana, t: t(110))
        #expect(s.compteurs[a.compteur] == 1)
        // Le minuteur repart du geste qui reste (t 10) : 100 s écoulées à t 110.
        #expect(abs(s.ecoule(a.minuteur, t: t(110)) - 100) < 0.001)
        s.annuler(dernier.id, aide: ana, t: t(120))
        #expect(s.compteurs[a.compteur] == 2)
        #expect(abs(s.ecoule(a.minuteur, t: t(120)) - 20) < 0.001)
        #expect(s.derniersReperes().count == 2)
    }

    @Test func aEcheanceDevientLeMoment() throws {
        var s = Session(aide: ana, debut: t0)
        let a = adrenaline(&s)
        s.basculer(a.index, aide: ana, t: t(1))
        s.continuer(aide: ana, t: t(2))
        let dec = try #require(s.blocCourant(ana))
        let refractaire = try #require(dec.options?.firstIndex { o in
            ana.items(du: ana.bloc(o.cible)!).contains { $0.repetition == .aEcheance } })
        s.choisir(refractaire, aide: ana, t: t(3))
        let i = try #require(ana.items(du: s.blocCourant(ana)!).firstIndex { $0.repetition == .aEcheance })
        #expect(s.moment(i, aide: ana)?.etat == .attente)
        s.avancer(aide: ana, t: t(302))
        #expect(s.moment(i, aide: ana)?.etat == .maintenant)
        #expect(s.moment(i, aide: ana)?.retient == true)
    }
}

@Suite("Revue et bande des repères (A396-A398)")
struct RevueTests {
    let acr = Exemples.aides().first { $0.commun.code == "ACR" }!
    let t0 = Date(timeIntervalSince1970: 1_000_000)

    @Test func uneRevueParSession() throws {
        var s = Session(aide: acr, debut: t0)
        let rv = try #require(Session.revues(acr).first)
        let n = acr.items(du: rv).count
        for i in 0..<n { s.basculer(revue: rv.id, i, aide: acr, t: t0) }
        #expect(s.etatRevue(rv.id, aide: acr).faite)
        // Un autre passage ne la remet pas à zéro ; « Nouvelle revue » oui.
        s.basculer(0, aide: acr, t: t0); s.continuer(aide: acr, t: t0); s.choisir(0, aide: acr, t: t0)
        #expect(s.etatRevue(rv.id, aide: acr).faite)
        // L'étape-revue ne retient pas « Continuer ».
        let b = try #require(s.blocCourant(acr))
        let iRevue = try #require(acr.items(du: b).firstIndex { $0.revue != nil })
        #expect(s.suivanteARetenir(acr) != iRevue)
        s.nouvelleRevue(rv.id, t: t0)
        #expect(s.etatRevue(rv.id, aide: acr).cochees == 0)
    }

    @Test func partiesDUnRepere() {
        let it = Item(role: .repere, faire: "**Adrénaline** : 1 mg IV")
        #expect(Repere.parties(it) == ("Adrénaline", "1 mg IV"))
        #expect(Repere.parties(Item(role: .repere, faire: "1 mg IV")) == ("", "1 mg IV"))
    }
}

@Suite("Conduite (A1176-A1185, A1204)")
struct ConduiteTests {
    let acr = Exemples.aides().first { $0.commun.code == "ACR" }!
    let t0 = Date(timeIntervalSince1970: 1_000_000)
    func t(_ s: Double) -> Date { t0.addingTimeInterval(s) }

    @Test func durees() {
        #expect(Duree.texte(120) == "2\u{00A0}min")
        #expect(Duree.texte(90) == "1\u{00A0}min 30\u{00A0}s")
        #expect(Duree.texte(45) == "45\u{00A0}s")
        #expect(Duree.texte(3900) == "65\u{00A0}min")
        #expect(Duree.chrono(65.9) == "01:05")
        #expect(Duree.chrono(3725) == "1:02:05")
        #expect(Duree.chrono(-3) == "00:00")
    }

    @Test func leGesteSuitLeCycle() throws {
        #expect(Conduite.disponible(acr))
        let cy = try #require(Conduite.cycle(acr))
        let adre = try #require(acr.compteurs.first { c in Conduite.etapeDuGeste(c.id, aide: acr) != nil })
        #expect(Conduite.rythme(adre, aide: acr) == .unPassageSur(2))
        var s = Session(aide: acr, debut: t0)
        s.basculer(3, aide: acr, t: t(1))           // RCP : le cycle part
        #expect(s.minuteurs[cy.id]?.enMarche == true)
        s.continuer(aide: acr, t: t(2)); s.choisir(1, aide: acr, t: t(3))   // non choquable
        s.noterGeste(adre.id, aide: acr, t: t(10))  // coche « Adrénaline » du bloc
        #expect(s.compteurs[adre.id] == 1)
        #expect(s.etatGeste(adre.id, aide: acr)! == (false, "Pas encore"))
        let p = try #require(s.prochain(adre.id, aide: acr, t: t(10)))
        #expect(p.approche && p.cycle == 3)
        #expect(s.dernierGeste(adre.id) == t(10))
    }

    @Test func racsPuisNouvelArret() throws {
        let cy = try #require(acr.minuteurs.first { $0.arret != nil })
        var s = Session(aide: acr, debut: t0)
        s.basculer(3, aide: acr, t: t(1)); s.continuer(aide: acr, t: t(2)); s.choisir(0, aide: acr, t: t(3))
        let ici = s.passageCourant?.bloc
        s.arreterCycle(cy.id, aide: acr, t: t(30))
        #expect(s.cycleArrete(cy.id, aide: acr))
        if let to = cy.arretVers { #expect(s.passageCourant?.bloc == to) }
        s.reprendreCycle(cy.id, aide: acr, t: t(60))
        #expect(!s.cycleArrete(cy.id, aide: acr))
        #expect(s.derniereReprise(cy.id) == t(60))
        #expect(s.minuteurs[cy.id]?.cycles == 1)
        if cy.arretVers != nil { #expect(s.passageCourant?.bloc == (cy.repriseVers ?? ici)) }
    }
}

@Suite("Compte rendu")
struct CompteRenduTests {
    let ana = Exemples.aides().first { $0.commun.code == "ANA" }!
    let t0 = Date(timeIntervalSince1970: 1_000_000)
    func t(_ s: Double) -> Date { t0.addingTimeInterval(s) }

    @Test func chronologieEtapesChiffres() throws {
        var s = Session(aide: ana, nom: "Box 3", debut: t0)
        let items = ana.items(du: try #require(s.blocCourant(ana)))
        let i = try #require(items.firstIndex { $0.compte != nil })
        let c = try #require(items[i].compte)
        s.basculer(0, aide: ana, t: t(5))
        s.basculer(i, aide: ana, t: t(10))
        s.incrementer(c, aide: ana, t: t(310))
        s.horodater(t: t(320))
        s.annuler(s.journal.last!.id, aide: ana, t: t(330))
        s.terminer(t: t(400))
        let r = CompteRendu(session: s, aide: ana, maintenant: t(500))
        #expect(r.duree == 400)
        #expect(!r.partiel)
        #expect(r.etapes.count == 2)
        #expect(r.chiffres.first?.valeur == 2)
        #expect(r.chronologie.count == 3)
        #expect(r.chronologie[0].libelle.hasSuffix("n° 1"))
        #expect(r.chronologie[1].ecart == 300)
        #expect(r.chronologie[2].libelle == "Action 1")
        #expect(r.chronologie[2].retireLe == t(330))
        #expect(s.minuteurs.values.allSatisfy { !$0.enMarche })
    }

    /// A2055 : la complication à son heure, la frise et ses zones, l'arrêt et la reprise du cycle nommés l'un par l'autre.
    @Test func friseEtComplicationsALeurHeure() throws {
        let acr = Exemples.aides().first { $0.commun.code == "ACR" }!
        var s = Session(aide: acr, nom: "", debut: t0)
        let m = try #require(acr.minuteurs.first { $0.arret?.isEmpty == false }), c = acr.compteurs[0].id
        let b = try #require(acr.blocs.last)
        s.journal = [
            .init(id: "1", t: t(65), ref: .compteur(c), valeur: 1),
            .init(id: "2", t: t(190), ref: .compteur(c), valeur: 2),
            .init(id: "3", t: t(200), ref: .compteur(c), annuleLe: t(206), valeur: 3),
            .init(id: "5", t: t(806), ref: .arretCycle(minuteur: m.id)),
            .init(id: "4", t: t(330), ref: .complication(cible: b.id), bloc: acr.blocs[0].id),
            .init(id: "6", t: t(1060), ref: .repriseCycle(minuteur: m.id)),
            .init(id: "7", t: t(1212), ref: .arretCycle(minuteur: m.id)),
            .init(id: "8", t: t(1330), ref: .libre("ECG")),
        ]
        s.terminer(t: t(1470))
        let r = CompteRendu(session: s, aide: acr, maintenant: t(1500))
        #expect(r.chronologie.map(\.ecoule) == [65, 190, 200, 330, 806, 1060, 1212, 1330])
        #expect(r.chronologie[1].ecart == 125 && r.chronologie[1].apres == nil && r.chronologie[2].ecart == nil)
        #expect(r.chronologie[3].complication && r.chronologie[3].libelle == b.titre && r.chronologie[3].pendant == acr.blocs[0].titre)
        #expect(r.chronologie[5].ecart == 254 && r.chronologie[5].apres == r.chronologie[4].libelle)
        let f = try #require(r.frise)
        #expect(f.couloirs.map(\.points.count) == [2, 1, 1] && f.couloirs.map(\.complication) == [false, false, true])
        #expect(f.zones.count == 2 && f.zones[1].a == 1 && f.zones[0].libelle == m.arret)
        #expect(f.graduations.map(\.libelle) == ["0", "5\u{00A0}min", "10\u{00A0}min", "15\u{00A0}min", "24:30"])
        #expect(Duree.enUnites(r.duree) == "24\u{00A0}min\u{00A0}30\u{00A0}s" && Duree.enUnites(3725) == "1\u{00A0}h\u{00A0}02\u{00A0}min\u{00A0}05\u{00A0}s")
        s.journal = []
        #expect(CompteRendu(session: s, aide: acr, maintenant: t(1500)).frise == nil)
    }

    @Test func unMinuteurJamaisLanceLeDit() throws {
        let acr = Exemples.aides().first { $0.commun.code == "ACR" }!
        let i = try #require(acr.minuteurs.firstIndex { $0.boucle }), m = acr.minuteurs[i].id
        func valeur(_ s: Session) -> String { CompteRendu(session: s, aide: acr, maintenant: t(400)).minuteurs[i].valeur }
        var s = Session(aide: acr, nom: "", debut: t0); s.enregistreeLe = t(300)
        #expect(valeur(s) == "Pas lancé")
        s.demarrer(m, t: t(300))
        #expect(valeur(s).contains("0 cycle"))
        s.remettre(m)
        #expect(valeur(s).contains("0 cycle"))   // lancé puis remis à zéro : il a servi
    }

    @Test func uneSessionAncienneSeRelit() throws {
        let vieux = #"{"id":"s1","aideId":"a","debut":0,"chemin":[{"bloc":"b","visite":1}]}"#
        let s = try JSONDecoder().decode(Session.self, from: Data(vieux.utf8))
        #expect(s.passageCourant?.visite == 1)
        #expect(s.estVive && !s.exercice)
    }
}

@Suite("Étiquettes")
struct EtiquetteTests {
    let acr = Exemples.aides().first { $0.commun.code == "ACR" }!
    @Test func libelles() {
        #expect(Libelle.parties("Adrénaline (1 mg)") == ("Adrénaline", "1 mg"))
        #expect(Libelle.parties("Chocs") == ("Chocs", ""))
        #expect(Libelle.parties("X (a)") == ("X (a)", ""))
    }
    @Test func seuilEtPassage() throws {
        let amio = try #require(acr.items.first { $0.repetition == .uneFois && $0.aPartirDe?.n == 3 })
        let e = Etiquette.de(amio, moment: Moment(.attente, .seuil), aide: acr)
        #expect(e?.enAttente == true && e?.mot.hasSuffix("≥ 3") == true)
        let adre = try #require(acr.items.first { $0.repetition == .unPassageSurN })
        #expect(Etiquette.de(adre, moment: Moment(.maintenant, .passage, n: 2), aide: acr)?.registre == .moment)
        #expect(Etiquette.de(adre, moment: Moment(.maintenant, .passage, premier: true, n: 2), aide: acr) == nil)
    }
}
