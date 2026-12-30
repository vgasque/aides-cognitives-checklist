import Foundation
import Testing
import AidesModele
@testable import AidesMoteur

/// Le plan et le fil comparés à la PWA : `natif/outils/vecteurs-fil.mjs` demande `flowPlan` et `filModel` à la source,
/// ce test rejoue les mêmes aides et les mêmes gestes et compare entrée par entrée.
@Suite("Plan et fil (vecteurs de la PWA)")
struct FilTests {
    static let j: JSON = {
        let url = Bundle.module.url(forResource: "vecteurs-fil", withExtension: "json")!
        return JSON.lire(try! Data(contentsOf: url))!
    }()
    static let exemples = Exemples.aides()
    static func aide(_ k: Int) -> Aide { exemples.first { $0.commun.code == (k == 0 ? "ANA" : "ACR") }! }

    static func txt(_ j: JSON) -> String {
        if j.estNul { return "-" }
        if let b = j.booleen { return b ? "1" : "0" }
        if let n = j.nombre { return String(Int(n)) }
        return j.chaine ?? "?"
    }
    static func n(_ x: Int?) -> String { x.map(String.init) ?? "-" }

    static func ligne(_ e: Plan.Entree) -> String {
        switch e {
        case .bloc(let id, let p): return "block|\(id)|\(p)"
        case .branche(let d, let o, let l, let c, let p): return "bropen|\(d)|\(o)|\(l)|\(c ?? "-")|\(p)"
        case .finBranche: return "brclose"
        case .lien(let v, let de, let p, let r): return "link|\(v)|\(de ?? "-")|\(p)|\(r ? 1 : 0)"
        case .fin(let p): return "end|\(p)"
        }
    }

    @Test func plans() {
        let plans = Self.j["plans"].tableau!
        for (k, pj) in plans.enumerated() {
            let aide = k < 2 ? Self.aide(k) : Migration.aide(pj["brut"])
            let plan = Plan(aide)
            #expect(plan.ordre == (pj["order"].tableau ?? []).compactMap(\.chaine), "plan \(k) : ordre")
            let attendu = (pj["items"].tableau ?? []).map { ($0.tableau ?? []).map(Self.txt).joined(separator: "|") }
            #expect(plan.entrees.map(Self.ligne) == attendu, "plan \(k)")
            var sch = Schema(aide)
            let rows = (pj["schema"]["rows"].tableau ?? []).map { ($0.tableau ?? []).compactMap(\.chaine) }
            #expect(sch.rangees == rows, "schéma \(k) : rangées")
            #expect(sch.complications.sorted() == (pj["schema"]["cx"].tableau ?? []).compactMap(\.chaine), "schéma \(k) : complications")
            sch.disposer(aide) { _ in (150, 60) }
            #expect(sch.cadres.count == rows.joined().count && sch.largeur > 0 && sch.hauteur > 0)
        }
    }

    static func pasTxt(_ p: Fil.Pas, suite: Bool = false) -> String {
        "\(p.bloc):\(n(p.numero)):\(p.decision ? 1 : 0)" + (suite ? ":\(p.deja ? 1 : 0)" : ":\(p.fait ? 1 : 0)")
    }
    static func unite(_ u: Fil.Unite) -> String {
        switch u {
        case .passe(let p): return "p:" + pasTxt(p) + ":\(n(p.index))"
        case .boucle(let a, let b, let f, let m, let i): return "l:\(n(a)):\(n(b)):\(f):\(m):\(i)"
        case .points(let m, let i): return "d:\(m):\(i)"
        case .ici(let p, let r, let t): return "h:\(p.bloc):\(n(p.numero)):\(r):\(t)"
        case .reprise(let b, let nu): return "r:\(b):\(n(nu))"
        case .suite(let p): return "n:" + pasTxt(p, suite: true)
        case .choix(let o): return "f:" + o.map { pasTxt($0, suite: true) }.joined(separator: ",")
        }
    }
    static func uniteJ(_ x: JSON) -> String {
        let t = { (k: String) in Self.txt(x[k]) }
        switch x["k"].chaine ?? "" {
        case "past": return "p:\(t("id")):\(t("num")):\(t("dec")):\(t("done")):\(t("idx"))"
        case "loop": return "l:\(t("a")):\(t("b")):\(t("n")):\(t("m")):\(t("idx"))"
        case "dots": return "d:\(t("n")):\(t("idx"))"
        case "here": return "h:\(t("id")):\(t("num")):\(t("pass")):\(t("total"))"
        case "resume": return "r:\(t("id")):\(t("num"))"
        case "next": return "n:\(t("id")):\(t("num")):\(t("dec")):\(t("again"))"
        default: return "f:" + (x["opts"].tableau ?? []).map { "\(Self.txt($0["id"])):\(Self.txt($0["num"])):\(Self.txt($0["dec"])):\(Self.txt($0["again"]))" }.joined(separator: ",")
        }
    }

    @Test(arguments: 0..<4) func fil(_ k: Int) throws {
        let sc = Self.j["fils"].tableau![k]
        let aide = Self.aide(Int(sc["aide"].nombre!))
        let plan = Plan(aide)
        let t0 = Date(timeIntervalSince1970: 1_000_000)
        var s = Session(aide: aide, debut: t0)
        let pas = sc["pas"].tableau!
        func verifier(_ i: Int) {
            for (g, garder) in [3, 1].enumerated() {
                let f = Fil(session: s, aide: aide, plan: plan, garder: garder)
                let attendu = (pas[i].tableau![g]["items"].tableau ?? []).map(Self.uniteJ)
                #expect(f.unites.map(Self.unite) == attendu, "fil \(k) pas \(i) garder \(garder)")
            }
        }
        verifier(0)
        for (i, g) in (sc["gestes"].tableau ?? []).enumerated() {
            let a = g.tableau!, m = a[0].chaine!, x = a.count > 1 ? Int(a[1].nombre!) : 0
            let t = t0.addingTimeInterval(Double(i + 1))
            switch m {
            case "c": s.basculer(x, aide: aide, t: t)
            case "k": s.continuer(aide: aide, t: t)
            case "o": s.choisir(x, aide: aide, t: t)
            case "x": s.ouvrirComplication(aide.excursions[x].cible, aide: aide, t: t)
            default: s.reprendre(aide: aide, t: t)
            }
            verifier(i + 1)
        }
    }
}

@Suite("Exercice guidé (A467, A963)")
struct GuideTests {
    @Test func suitLaSession() throws {
        let ana = try #require(Exemples.aides().first { $0.commun.code == "ANA" })
        let t0 = Date(timeIntervalSince1970: 1_000_000)
        var s = Session(aide: ana, exercice: true, debut: t0)
        var g = Guide(ana)
        #expect(g.etapes.first == .demarrer && !g.etapes.contains(.revue))
        g.suivre(s, aide: ana)
        #expect(g.courante == .demarrer)
        g.suivant()
        #expect(g.courante == .cocher)
        s.basculer(0, aide: ana, t: t0)
        g.suivre(s, aide: ana)
        #expect(g.courante == .capsule)
        g.suivre(s, aide: ana, volet: true)
        g.suivre(s, aide: ana, volet: false)
        #expect(g.courante == .decision)
        s.continuer(aide: ana, t: t0)
        s.choisir(1, aide: ana, t: t0)
        g.suivre(s, aide: ana)
        #expect(g.courante == .moment)
        g.suivant()
        s.ouvrirComplication(ana.excursions[0].cible, aide: ana, t: t0)
        g.suivre(s, aide: ana)
        #expect(g.courante == .complication && g.consigne(.complication, s, ana).titre.hasPrefix("Vous êtes"))
        s.reprendre(aide: ana, t: t0)
        g.suivre(s, aide: ana)
        #expect(g.courante == .horodater)
        s.horodater(t: t0)
        g.suivre(s, aide: ana)
        #expect(g.courante == .terminer)
        g.suivre(nil, aide: ana, terminee: true)
        #expect(g.courante == nil && g.fini)
    }

    @Test func allerAEtAncre() throws {
        let ana = try #require(Exemples.aides().first { $0.commun.code == "ANA" })
        let t0 = Date(timeIntervalSince1970: 1_000_000)
        var s = Session(aide: ana, debut: t0)
        let ici = s.passageCourant!.bloc
        let r1 = s.allerA(ici, aide: ana, t: t0), r2 = s.allerA("ex-ana-b3", aide: ana, t: t0)
        #expect(!r1 && r2)
        s.ouvrirComplication("ex-ana-b4", aide: ana, t: t0)
        #expect(s.ancres[s.passageCourant!.visite] == "ex-ana-b3")
        let f = Fil(session: s, aide: ana)
        #expect(f.unites.last == .reprise(bloc: "ex-ana-b3", numero: 3))
    }

    /// Une complication rejointe par « Aller à ce bloc » de son aperçu garde le passage interrompu : « Reprendre » y ramène.
    @Test func allerAComplicationReprend() throws {
        let ana = try #require(Exemples.aides().first { $0.commun.code == "ANA" })
        let t0 = Date(timeIntervalSince1970: 1_000_000)
        var s = Session(aide: ana, debut: t0)
        let ici = s.passageCourant!.bloc
        let cx = ana.excursions[0].cible
        let alle = s.allerA(cx, aide: ana, t: t0)
        #expect(alle)
        #expect(s.passageCourant?.bloc == cx)
        #expect(s.retours.last?.bloc == ici)
        let repris = s.reprendre(aide: ana, t: t0)
        #expect(repris && s.passageCourant?.bloc == ici && s.retours.isEmpty)
    }

    /// … sauf quand ce bloc est une suite directe du bloc en cours (`peekEstCx`) : une avancée ordinaire, sans « Reprendre ».
    @Test func allerASuiteDirecteResteUneAvancee() throws {
        var ana = try #require(Exemples.aides().first { $0.commun.code == "ANA" })
        let t0 = Date(timeIntervalSince1970: 1_000_000)
        var s = Session(aide: ana, debut: t0)
        let ici = s.passageCourant!.bloc
        let cx = ana.excursions[0].cible
        ana.modifierBloc(ici) { $0.suivant = cx }
        let alle = s.allerA(cx, aide: ana, t: t0)
        #expect(alle && s.passageCourant?.bloc == cx && s.retours.isEmpty)
    }
}
