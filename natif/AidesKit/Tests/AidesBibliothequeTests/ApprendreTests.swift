import Foundation
import Testing
import AidesModele
@testable import AidesBibliotheque

/// « Apprendre » (A2201), comparé aux vecteurs de la PWA (`natif/outils/vecteurs-apprendre.mjs`).
@Suite("Apprendre, comme la PWA")
struct ApprendreTests {
    static let v: JSON = JSON.lire(try! Data(contentsOf: Bundle.module.url(forResource: "vecteurs-apprendre", withExtension: "json")!))!
    var v: JSON { Self.v }
    func textes(_ l: [String]) -> JSON { .array(l.map(JSON.string)) }
    static func element(_ j: JSON) -> Element {
        if j["blocks"].tableau != nil { return .aide(Migration.aide(j)) }
        return .protocole(Migration.protocole(j))
    }

    @Test func lesValeursChiffrees() {
        for c in v["nums"].tableau! {
            let t = c["t"].chaine!
            let n: JSON = .array(Apprendre.valeurs(t).map { ["v": .string($0.v), "at": .number(Double($0.a))] })
            #expect(n == c["n"], "apprNums(\(t))")
            let r = Apprendre.trous(t)
            #expect(r.map { ["parts": textes($0.parts), "vals": textes($0.vals)] } ?? .null == c["trou"], "apprTrou(\(t))")
        }
    }

    @Test func laComparaisonNeConvertitRien() {
        for c in v["match"].tableau! {
            #expect(Apprendre.compare(attendu: c["a"].chaine!, donne: c["d"].chaine!).rawValue == c["r"].chaine, "apprMatch(\(c["a"]), \(c["d"]))")
        }
    }

    @Test func ceQuiPrecede() {
        for c in v["avant"].tableau! {
            let R = c["R"].tableau!.map { $0.chaine! }, j = Int(c["j"].nombre!)
            #expect(Apprendre.avant(R, j).map(textes) ?? .null == c["r"], "apprAvant ligne \(j) : \(R[j])")
        }
    }

    @Test func lesExercicesDUnElement() {
        for c in v["els"].tableau! {
            let e = Self.element(c["e"]), a = Apprendre.exercices(e), b = c["x"].tableau!
            #expect(a.count == b.count, "\(e.titre)")
            for (x, y) in zip(a, b) { #expect(x.json == y, "\(e.titre)") }
            #expect(Apprendre.texte(e) == c["t"].chaine, "iaTexte \(e.titre)")
        }
    }

    @Test func leTirage() {
        for c in v["rng"].tableau! {
            var R = Apprendre.Tirage(c["s"].chaine!)
            for x in c["r"].tableau! { #expect(R.suivant() == x.nombre) }
        }
        let els = v["els"].tableau!
        for c in v["tirages"].tableau! {
            let X = Apprendre.exercices(Self.element(els[Int(c["i"].nombre!)]["e"]))
            let res = c["res"].objet!.compactMapValues { $0.chaine.flatMap(Jugement.init) }
            let s = Apprendre.seance(X, resultats: res, graine: c["g"].chaine!)
            let j: JSON = .array(s.map { ["id": .string($0.id), "mix": .array($0.melange.map { .number(Double($0)) })] })
            #expect(j == c["r"], "apprPick \(c["g"])")
        }
    }

    @Test func laSemaineEtLOrdre() {
        for c in v["sem"].tableau! {
            #expect(Apprendre.semaine(Date(timeIntervalSince1970: c["ms"].nombre! / 1000), fuseau: TimeZone(identifier: "Europe/Paris")!) == c["r"].chaine)
        }
        let ids = v["ordre"]["ids"].tableau!.map { $0.chaine! }
        #expect(textes(ids.sorted(by: Apprendre.avantDansLOrdre)) == v["ordre"]["r"])
    }

    @Test func leSujetSauteCeQuOnAEcarte() {
        let ids = ["a", "b", "c"], i = (2026 * 53 + 53) % 3
        #expect(Apprendre.sujet(ids, ecartes: [], semaine: "2026-53") == ids[i])
        #expect(Apprendre.sujet(ids, ecartes: [ids[i]], semaine: "2026-53") == ids[(i + 1) % 3])
        #expect(Apprendre.sujet(ids, ecartes: ["a", "b", "c"], semaine: "2026-53") == nil)
    }
}

/// La séance, ses résultats, et sa reprise.
@MainActor @Suite("Séance de révision")
struct SeanceRevisionTests {
    let dossier = FileManager.default.temporaryDirectory.appending(path: "appr-" + UUID().uuidString)
    func biblio() -> Bibliotheque { Bibliotheque(dossier: dossier) }

    private func protocole(_ b: Bibliotheque, _ texte: String = "# Doses\n- Adrénaline 1 mg\n- Amiodarone 300 mg\n- Choc 150 J") -> Protocole {
        var p = Protocole.vierge(); p.commun.titre = "Essai"; p.commun.statut = .validee; p.texte = texte
        b.enregistrer(p)
        return b.protocole(p.id)!
    }

    @Test func manqueRevientEnPremierEtSeRelit() throws {
        let b = biblio(), p = protocole(b)
        var s = try #require(b.seance(sur: p.id))
        #expect(s.exercices.count == 4)
        #expect(!s.vaut, "rien de commencé : rien à reprendre")
        let premier = s.exercice!.id
        while !s.finie { b.juger(&s, s.i == 0 ? .no : .ok) }
        #expect(b.apprendre.faites.last?.ok == 3)
        #expect(b.aRevoir(parmi: b.revisables).map(\.n) == [1])
        #expect(b.seance(sur: p.id)?.exercice?.id == premier)
        #expect(biblio().apprendre == b.apprendre, "relu du disque")
    }

    @Test func uneSeanceInterrompueSeReprend() throws {
        let b = biblio(), p = protocole(b)
        var s = try #require(b.seance(sur: p.id))
        b.garderSeance(s)
        #expect(b.seanceInterrompue == nil)
        b.juger(&s, .ok)
        s.saisies[0] = "1 m"
        b.garderSeance(s)
        #expect(biblio().seanceInterrompue?.seance == s, "avec la frappe en cours")
        var q = p; q.texte += "\n- Un ajout 3 mg"; b.enregistrer(q)
        #expect(b.seanceInterrompue == nil, "texte modifié : on ne corrige pas contre un texte périmé")
    }

    @Test func abandonner() throws {
        let b = biblio(), p = protocole(b)
        var s = try #require(b.seance(sur: p.id))
        b.juger(&s, .ok)
        #expect(b.seanceInterrompue != nil)
        b.oublierSeance()
        #expect(b.seanceInterrompue == nil)
    }

    @Test func lOrdreEtLesTrousSeCorrigent() {
        var x = Exercice(k: .ordre, id: "o", ctx: ""); x.etapes = ["a", "b", "c", "b"]; x.melange = [3, 0, 2, 1]
        var s = SeanceRevision(debut: 1, el: "e", empreinte: "", exercices: [x])
        #expect(s.jugement == .part)
        s.deplacer(1, 0)   // a, b (le second), c, b : deux étapes au même texte se valent
        #expect(s.ordre == [0, 3, 2, 1] && s.jugement == .ok)
        var t = Exercice(k: .trou, id: "t", ctx: ""); t.parts = ["", " puis ", ""]; t.vals = ["1 mg", "2 mg"]
        s = SeanceRevision(debut: 1, el: "e", empreinte: "", exercices: [t])
        s.saisies = ["1 g", "3 mg"]
        #expect(s.verdicts == [.unite, .non] && s.jugement == .part)
    }
}
