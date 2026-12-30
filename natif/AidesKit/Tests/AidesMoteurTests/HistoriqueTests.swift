import Foundation
import Testing
import AidesModele
@testable import AidesMoteur

/// L'historique de sessions au format de la PWA : `natif/outils/vecteurs-historique.mjs` demande à la source ce que
/// `sessionFromRow` / `sanitizeSession` gardent d'enregistrements bien et mal formés ; la relecture native garde la même
/// chose. Puis l'aller-retour : une session jouée ici, écrite au format de la PWA et relue, revient la même.
@Suite("Historique de sessions (format de la PWA)")
struct HistoriqueTests {
    static let v: [JSON] = {
        let url = Bundle.module.url(forResource: "vecteurs-historique", withExtension: "json")!
        return JSON.lire(try! Data(contentsOf: url))!.tableau!
    }()
    let acr = Exemples.aides().first { $0.commun.code == "ACR" }!
    let t0 = Date(timeIntervalSince1970: 1_798_426_800)
    func t(_ s: Double) -> Date { t0.addingTimeInterval(s) }

    @Test func memesBornesQueLaPWA() throws {
        for x in Self.v {
            let d = x["d"], r = x["r"]
            let s = try #require(Session(enregistrementPWA: d))
            #expect(s.id == r["id"].chaine)
            if GardeFous.idSur(d["ficheId"].chaine ?? ""), d["ficheId"].chaine != "__proto__" { #expect(s.aideId == r["ficheId"].chaine) }
            else { #expect(s.aideId != d["ficheId"].chaine) }
            #expect(s.estVive == (r["live"].booleen == true))
            #expect(s.exercice == (r["exercise"].booleen == true))
            let coches = Set((r["checked"].objet ?? [:]).filter { $0.value.booleen == true }.keys)
            #expect(s.coches == coches)
            #expect(s.compteurs == (r["counters"].objet ?? [:]).mapValues { Int($0.nombre!) })
            #expect(Set(s.minuteurs.keys) == Set((r["timers"].objet ?? [:]).keys))
            for (k, m) in r["timers"].objet ?? [:] {
                #expect(s.minuteurs[k]?.ecouleMs == m["elapsedMs"].nombre)
                #expect(s.minuteurs[k]?.cycles == Int(m["cycles"].nombre ?? 0))
                #expect(s.minuteurs[k]?.premierLancement?.ms == m["firstAt"].nombre)
            }
            #expect(s.chemin.map(\.bloc) == (r["nav"].tableau ?? []).compactMap(\.chaine))
            #expect(s.chemin.map(\.visite) == (r["navSeq"].tableau ?? []).compactMap(\.nombre).map { Int($0) })
            // Un repère sans heure est gardé par la PWA, écarté ici (il se dessinerait en 1970).
            let evs = (r["events"].tableau ?? []).filter { ($0["t"].nombre ?? 0) > 0 }
            let natifs = s.journal.filter(\.estChronologique)
            #expect(natifs.map(\.id) == evs.compactMap { $0["id"].chaine })
            for (e, j) in zip(natifs, evs) {
                #expect(e.t.ms == j["t"].nombre)
                #expect(PliPartage.ref(de: e) == j["ref"])
                let lib = j["label"].chaine ?? ""
                #expect((e.libelle ?? { if case .libre(let l) = e.ref { return l } else { return nil } }() ?? "") == lib)
                #expect(e.coche == j["ck"].chaine)
                #expect(e.annuleLe?.ms == j["voidAt"].nombre)
            }
            // `natif`, gardé par la PWA, rend les décisions et les complications.
            let rep = r["natif"]["rep"].tableau ?? []
            #expect(s.journal.filter { !$0.estChronologique }.map(\.id) == rep.compactMap { $0["id"].chaine })
            #expect(s.algorithmeTermine == (r["natif"]["fin"].booleen == true))
        }
    }

    @Test func lesLibellesSontBornes() throws {
        let s = try #require(Session(enregistrementPWA: Self.v[0]["d"]))
        #expect(s.journal.allSatisfy { e in
            if case .libre(let l) = e.ref { return (l ?? "").count <= 200 }
            return (e.libelle ?? "").count <= 200
        })
        #expect(s.textesEtapes["1:b1:0"]?.texte == "Appeler à l’aide")
        #expect(s.verifiees["1:b1:0"]?.ms == t(10).ms)
        #expect(s.ecarts["1:b1:1"]?.ms == t(11).ms)
        #expect(s.adHoc.minuteurs.map(\.id) == ["tx"])
        #expect(s.adHoc.compteurs.map(\.libelle) == ["Remplissage"])
    }

    @Test func sansIdentiteRienNEntre() {
        #expect(Session(enregistrementPWA: ["ficheId": "f1"]) == nil)
        #expect(Session(enregistrementPWA: "x") == nil)
        #expect(Session(enregistrementPWA: ["id": "__proto__"]) == nil)
    }

    @Test("Les cycles passés restent après « RACS », et suivent l'enregistrement de la PWA (A1234)") func lesCyclesPasses() throws {
        var s = Session(aide: acr, nom: "", debut: t0)
        let cy = try #require(acr.minuteurs.first { $0.boucle && $0.arret != nil }), per = Double(cy.secondes)
        s.demarrer(cy.id, t: t(10))
        s.avancer(aide: acr, t: t(10.5))
        s.cycleSuivant(cy.id, t: t(100)); s.avancer(aide: acr, t: t(100.5))
        // App suspendue deux cycles entiers : rattrapés à leur durée.
        s.avancer(aide: acr, t: t(100 + 2 * per + 5))
        #expect(s.minuteurs[cy.id]?.debuts == [DebutCycle(n: 1, t: t(10)), .init(n: 2, t: t(100)), .init(n: 3, t: t(100 + per)), .init(n: 4, t: t(100 + 2 * per))])
        #expect(s.minuteurs[cy.id]?.cyclesPasses(periode: per, t: t(100 + 2 * per + 5)).map(\.n) == [1, 2, 3])
        s.arreterCycle(cy.id, aide: acr, t: t(100 + 2 * per + 30))
        let p = try #require(s.minuteurs[cy.id]?.cyclesPasses(periode: per, t: t(2000)))
        #expect(p.map(\.n) == [1, 2, 3, 4])
        #expect(p.map(\.a) == [t(100), t(100 + per), t(100 + 2 * per), t(100 + 2 * per + 30)])
        // Une session gardée avant ce champ se relit ; l'enregistrement l'emporte et le rend.
        let r = try #require(Session(enregistrementPWA: s.enregistrementPWA(t: t(2000))))
        #expect(r.minuteurs[cy.id]?.debuts?.map(\.n) == [1, 2, 3, 4])
        let vieux = try JSONDecoder().decode(EtatMinuteur.self, from: Data(#"{"ecouleMs":5,"cycles":2,"enMarche":false,"vu":false}"#.utf8))
        #expect(vieux.cycles == 2 && vieux.debuts == nil)
    }

    @Test("Une heure corrigée avant le début se dit avant, jamais « +00:00 »") func avantLeDebut() {
        #expect(Duree.signee(-285) == "−04:45")
        #expect(Duree.signee(0) == "+00:00")
        #expect(Duree.signee(252) == "+04:12")
    }

    @Test func allerRetourDUneSessionJouee() throws {
        var s = Session(aide: acr, nom: "Box 3", debut: t0)
        let items = acr.items(du: try #require(s.blocCourant(acr)))
        for i in items.indices { s.basculer(i, aide: acr, t: t(Double(i + 1))) }
        let cycle = try #require(acr.minuteurs.first { $0.boucle })
        s.demarrer(cycle.id, t: t(5))
        s.incrementer(try #require(acr.compteurs.first).id, aide: acr, t: t(30))
        s.horodater("Intubé", t: t(40))
        s.continuer(aide: acr, t: t(50))
        let cx = try #require(acr.excursions.first)
        let ouverte = s.ouvrirComplication(cx.cible, aide: acr, t: t(60))
        #expect(ouverte)
        #expect(!s.ancres.isEmpty)
        s.ajouterMinuteur(secondes: 180, t: t(70))
        s.terminer(t: t(600))

        let pwa = s.enregistrementPWA()
        // L'enregistrement passe par du JSON réel, comme par la table.
        let relu = try #require(Session(enregistrementPWA: JSON.lire(try JSONEncoder().encode(pwa))!))
        #expect(relu.id == s.id && relu.aideId == s.aideId && relu.nom == "Box 3")
        #expect(relu.debut.ms == s.debut.ms && relu.finLe?.ms == s.finLe?.ms && !relu.estVive)
        #expect(relu.coches == s.coches)
        #expect(relu.compteurs == s.compteurs)
        #expect(relu.chemin == s.chemin)
        #expect(relu.ancres == s.ancres)
        #expect(relu.textesEtapes == s.textesEtapes)
        #expect(relu.adHoc == s.adHoc)
        #expect(relu.journal.map(\.id) == s.journal.map(\.id))
        #expect(relu.journal.map(\.ref) == s.journal.map(\.ref))
        #expect(relu.journal.map(\.bloc) == s.journal.map(\.bloc))
        for (k, m) in s.minuteurs {
            #expect(abs((relu.minuteurs[k]?.ecouleMs ?? -1) - m.ecouleMs) < 1)
            #expect(relu.minuteurs[k]?.enMarche == false)
        }
        // Le compte rendu dit la même chose des deux côtés.
        let a = CompteRendu(session: s, aide: acr, maintenant: t(600)), b = CompteRendu(session: relu, aide: acr, maintenant: t(600))
        #expect(a.chronologie.map { $0.libelle } == b.chronologie.map { $0.libelle })
        #expect(a.etapes == b.etapes && !a.etapes.isEmpty && a.complications.count == 1)
        #expect(a.complications.map { $0.titre } == b.complications.map { $0.titre })
        // L'heure d'entrée de la complication part dans l'ancre (la PWA la lit là).
        if let (v, _) = s.ancres.first { #expect(pwa["cxBack"][String(v)]["t"].nombre == t(60).ms) }
    }
}
