import Foundation
import Testing
@testable import AidesModele

/// Les verbes d'édition comparés à la PWA : `natif/outils/vecteurs-edition.mjs` rejoue les mêmes gestes sur
/// `listDel`, `listMove`, `listReorder`, `entrySpan`, `entryMoveSpan`, `entryDegrouper`, `entryVers`, `entryGroupes`,
/// `entryRegleTxt`, `stepLignes`, `stepPlate` et `edLiensOk`, et écrit ce que la source rend.
@Suite("Édition d'une aide, contre la PWA")
struct EditionTests {
    static let v: JSON = {
        // Lu à côté du test, pas par `Bundle.module` : dans cette cible, `Bundle.module` est celui d'AidesModele (exemples).
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("vecteurs-edition.json")
        return try! JSONDecoder().decode(JSON.self, from: Data(contentsOf: url))
    }()
    static func aide(_ k: Int) -> Aide { k == 2 ? Migration.aide(v["synth"]) : Exemples.aides()[k] }
    static func ids(_ j: JSON) -> [String] { (j.tableau ?? []).compactMap(\.chaine) }
    static func entier(_ j: JSON) -> Int { Int(j.nombre ?? -1) }

    @Test func listes() throws {
        for c in Self.v["listes"].tableau ?? [] {
            var a = Self.aide(Self.entier(c["aide"]))
            let l = try #require(Liste(rawValue: c["liste"].chaine ?? ""))
            #expect(a.items(de: l).map(\.id) == Self.ids(c["avant"]))
            let args = c["args"].tableau ?? []
            switch c["op"].chaine {
            case "del": a.retirer(l, Self.entier(args[0]))
            case "move": a.deplacer(l, de: Self.entier(args[0]), vers: Self.entier(args[1]))
            default:
                let L = a.items(de: l)
                a.reordonner(l, (args[0].tableau ?? []).map { L[Self.entier($0)] })
            }
            #expect(a.items(de: l).map(\.id) == Self.ids(c["apres"]), "\(c["op"].texteJS) \(l)")
            #expect(a.items.map(\.id) == Self.ids(c["pool"]), "pool \(c["op"].texteJS) \(l)")
        }
    }

    @Test func groupes() throws {
        let L = Self.aide(2).items(de: .criteres)
        let par = Dictionary(uniqueKeysWithValues: L.map { ($0.id, $0) })
        var neuf = Item(id: "gN", role: .critere); neuf.groupe = .tous
        for c in Self.v["groupes"].tableau ?? [] {
            switch c["op"].chaine {
            case "span": #expect(Aide.etendue(L, Self.entier(c["i"])) == Self.entier(c["r"]), "span \(c["i"].texteJS)")
            case "move":
                let r = Aide.deplacerEtendue(L, de: Self.entier(c["from"]), n: Self.entier(c["n"]), vers: Self.entier(c["to"]))
                #expect(r.map(\.id) == Self.ids(c["r"]), "move \(c["from"].texteJS)→\(c["to"].texteJS)")
            case "degr": #expect(Aide.degrouper(L, Self.entier(c["i"])).map(\.id) == Self.ids(c["r"]), "degr \(c["i"].texteJS)")
            case "vers":
                let M = Self.ids(c["M"]).compactMap { par[$0] }
                let h: Item? = c["h"].chaine.map { $0 == "gN" ? neuf : par[$0]! }
                #expect(Aide.versGroupe(L, M, h).map(\.id) == Self.ids(c["r"]), "vers \(c["h"].texteJS)")
            default: Issue.record("op inconnue")
            }
        }
        let g = Aide.groupes(L), r = Self.v["rang"]
        #expect(g.hors.map(\.id) == Self.ids(r["hors"]))
        #expect(g.groupes.map(\.tete.id) == (r["groupes"].tableau ?? []).compactMap { $0["tete"].chaine })
        #expect(g.groupes.map { $0.criteres.map(\.id) } == (r["groupes"].tableau ?? []).map { Self.ids($0["l"]) })
        #expect(g.n == Self.entier(r["n"]))
    }

    @Test func reglesEnMots() {
        for c in Self.v["regles"].tableau ?? [] {
            let g = c["g"], regle: RegleGroupe
            switch g["r"].chaine {
            case "tous": regle = .tous
            case "un": regle = .unSeul
            case "n": regle = .auMoins(g["n"].nombre.map { Int($0) } ?? 2)
            case "tranche": regle = .selonTranche
            default: regle = .score(seuil: g["s"].chaine)
            }
            #expect(Aide.regleEnMots(regle, Self.entier(c["m"])) == c["r"].chaine)
        }
    }

    @Test func lignesCollees() {
        for c in Self.v["lignes"].tableau ?? [] {
            #expect(Aide.lignesCollees(c["t"].chaine ?? "") == Self.ids(c["r"]), "\(c["t"].texteJS.prefix(30))")
        }
    }

    @Test func etapesNues() {
        let cas = Self.v["plates"].tableau ?? []
        let a = Migration.aide(["id": "f-p", "title": "P", "items": .array(cas.map { $0["it"] }), "blocks": [], "timers": [["id": "t1", "label": "T", "type": "interval", "seconds": 60]]])
        for c in cas {
            let id = c["it"]["id"].chaine ?? ""
            let it = a.item(id)
            #expect(it.map(Aide.etapeNue) == c["r"].booleen, "étape \(id)")
        }
    }

    @Test func liensRetires() {
        for c in Self.v["liens"].tableau ?? [] {
            var a = Self.aide(Self.entier(c["aide"]))
            let r = c["minuteur"].chaine.map { a.supprimerMinuteur($0) } ?? a.supprimerCompteur(c["compteur"].chaine ?? "")
            let w = c["r"]
            #expect(r.liens == Self.entier(w["liens"]) && r.seuils == Self.entier(w["seuils"]) && r.jalons == Self.entier(w["jalons"]),
                    "\(c["minuteur"].texteJS)\(c["compteur"].texteJS)")
            #expect(r.compteurs == Self.ids(w["compteurs"]))
        }
    }
}

@Suite("Blocs détachés")
struct BlocsDetachesTests {
    @Test func complicationNeuveHorsParcours() {
        var a = Exemples.aides()[0]
        let n = a.blocs.count
        let b = a.ajouterBlocDetache(titre: "Bronchospasme")
        a.ajouterComplication("Bronchospasme", cible: b)
        #expect(a.blocs.count == n + 1 && a.bloc(b)?.items?.count == 1)
        #expect(a.horsParcours.contains(b))
        #expect(!a.blocs.contains { $0.suivant == b })
    }
}
