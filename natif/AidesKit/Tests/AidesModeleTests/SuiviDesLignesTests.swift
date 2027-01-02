import Foundation
import Testing
@testable import AidesModele

/// A2210 : une source suit sa ligne, et un passage d'un PDF devient une ligne — comparés à la PWA
/// (`natif/outils/vecteurs-atelier.mjs`) et joués sur les exemples communs (`docs/formats/sources-lignes.json`).
@Suite("Atelier · une ligne et sa source") struct SuiviDesLignesTests {
    typealias E = EditionMarkdown
    static func lignes(_ L: [LigneSourcee]?) -> JSON { L.map { .array($0.map(\.json)) } ?? .null }

    @Test func exemplesCommuns() throws {
        let X = ProvenancesTests.exemples
        let r = try #require(X["retrouver"].tableau), s = try #require(X["suivre"].tableau)
        #expect(r.count >= 4 && s.count >= 5)
        for x in r {
            let loc = E.retrouver(x["body"].chaine ?? "", LigneSourcee.liste(x["lignes"]))
            #expect(JSON.object(loc.mapValues { .number(Double($0)) }) == x["ou"], "\(x["dit"].chaine ?? "")")
        }
        for x in s {
            let g = E.suivre(LigneSourcee.liste(x["lignes"]), x["avant"].chaine ?? "", x["apres"].chaine ?? "")
            #expect(Self.lignes(g) == x["garde"], "\(x["dit"].chaine ?? "")")
        }
    }

    @Test func commeLaPWA() throws {
        let u = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("vecteurs-atelier.json")
        let cas = try #require(JSON.lire(Data(contentsOf: u))?.tableau)
        #expect(cas.count > 1000)
        func pose(_ p: E.PassagePose?) -> JSON { p.map { ["v": .string($0.texte), "lns": .array($0.lignes.map { .number(Double($0)) })] } ?? .null }
        for c in cas {
            let a = c["args"].tableau ?? [], f = c["f"].chaine ?? ""
            func t(_ k: Int) -> String { a[k].chaine ?? "" }
            func i(_ k: Int) -> Int { Int(a[k].nombre ?? 0) }
            func l(_ k: Int) -> [LigneSourcee] { LigneSourcee.liste(a[k]) }
            let r: JSON
            switch f {
            case "texte": r = .string(E.passage(t(0)))
            case "puces": r = .array(E.passages(t(0)).map(JSON.string))
            case "nue": r = .string(E.nue(t(0)))
            case "lignes": r = .array(E.lignesNues(t(0)).map { ["ln": .number(Double($0.ln)), "t": .string($0.texte), "h": .string($0.section)] })
            case "pose": r = pose(E.poserPassage(t(0), apres: i(1), E.PriseDePassage(rawValue: t(2))!, t(3)))
            case "change": r = pose(E.changerLigne(t(0), i(1), t(2), completer: a[3] == true))
            case "sim": #expect(abs(E.ressemblance(t(0), t(1)) - (c["r"].nombre ?? -1)) < 1e-9, "\(a)"); continue
            case "fidele": r = .bool(E.fidele(t(0), t(1)))
            case "loc": r = .object(E.retrouver(t(0), l(1)).mapValues { .number(Double($0)) })
            case "suivre": r = Self.lignes(E.suivre(l(2), t(0), t(1)))
            case "purge": r = Self.lignes(E.purger(t(0), l(1)))
            default: Issue.record("cas inconnu \(f)"); continue
            }
            #expect(r == c["r"], "\(f) \(a)")
        }
    }

    @Test func noterUneSource() throws {
        let b = "# A\n- Oxygène 15 L/min"
        func pdf(_ p: Int) throws -> Provenance { try #require(Provenance(["k": "pdf", "d": "a1", "p": .number(Double(p))])) }
        let L = try #require(E.noter(b, nil, ligne: 1, pdf(0), seule: true))
        #expect(L.count == 1 && L[0].texte == "Oxygène 15 L/min" && L[0].section == "A")
        #expect(try E.noter(b, L, ligne: 1, pdf(3), seule: false)?[0].provenances.map(\.page) == [0, 3])
        #expect(try E.noter(b, L, ligne: 1, pdf(3), seule: true)?[0].provenances.map(\.page) == [3])
        #expect(try E.noter(b, L, ligne: 1, pdf(3), seule: true)?[0].id == L[0].id)
        #expect(E.purger("# A", L) == [] && E.purger(b, L) == L && E.purger(b, nil) == nil)
    }
}
