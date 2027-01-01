import Foundation
import Testing
@testable import AidesModele

/// A2152 : le format commun « d'où vient une ligne », joué sur les MÊMES exemples que la PWA (`docs/formats/sources-lignes.json`).
@Suite("Sources des lignes · format commun") struct ProvenancesTests {
    static let exemples: JSON = {
        let u = (0..<5).reduce(URL(fileURLWithPath: #filePath)) { u, _ in u.deletingLastPathComponent() }.appendingPathComponent("docs/formats/sources-lignes.json")
        return (try? Data(contentsOf: u)).flatMap(JSON.lire) ?? .null
    }()

    @Test func sourcesCommeLaPWA() throws {
        let l = try #require(Self.exemples["source"].tableau)
        #expect(l.count >= 18)
        for x in l { #expect((Provenance(x["lu"])?.json ?? .null) == x["garde"], "\(x["dit"].chaine ?? "")") }
    }

    @Test func lignesCommeLaPWA() throws {
        let l = try #require(Self.exemples["lignes"].tableau)
        #expect(l.count >= 6)
        for x in l {
            let attendu = x["garde"].tableau ?? [], lu = LigneSourcee.liste(x["lu"])
            #expect(Set(lu.map(\.id)).count == lu.count)
            let rendu = zip(lu, attendu).map { a, b -> JSON in
                guard b["id"] == "~", var o = a.json.objet else { return a.json }
                o["id"] = "~"; return .object(o)
            }
            #expect(lu.count == attendu.count && rendu == attendu, "\(x["dit"].chaine ?? "")")
        }
    }

    static let note: JSON = ["k": "note", "n": "x"]
    static func aide(_ src: JSON?) -> JSON {
        func avec(_ o: [String: JSON]) -> JSON { var o = o; if let src { o["src"] = src }; return .object(o) }
        return ["id": "f1", "v": 4, "title": "ACR", "start": "b1", "updatedAt": 1, "order": 1,
                "items": [avec(["id": "i1", "role": "do", "do": "Masser"])],
                "blocks": [avec(["id": "b1", "kind": "do", "title": "B", "items": ["i1"]])],
                "timers": [avec(["id": "t1", "label": "Cycle", "type": "interval", "seconds": 120])],
                "counters": [avec(["id": "n1", "label": "Chocs"])]]
    }
    static let porteurs = ["items", "blocks", "timers", "counters"]

    /// Absente, `null` ou illisible : absente. Vide : vide. Rien n'est mis de côté.
    @Test func absenteVideOuIllisible() {
        for k in Self.porteurs {
            func rend(_ s: JSON?) -> JSON? { Migration.aide(Self.aide(s)).json[k].tableau?.first?.objet?["src"] }
            #expect(rend(nil) == nil && rend(.null) == nil && rend("texte") == nil && rend([["k": "pdf"]]) == nil, "\(k)")
            #expect(rend([]) == [] && rend([Self.note]) == [Self.note], "\(k)")
        }
        func lignes(_ l: JSON?) -> JSON? {
            var o: [String: JSON] = ["id": "p1", "title": "P", "body": "a"]; if let l { o["lines"] = l }
            return Migration.protocole(.object(o)).json.objet?["lines"]
        }
        #expect(lignes(nil) == nil && lignes(.null) == nil && lignes(["a": 1]) == nil && lignes([["t": "a"]]) == nil)
        #expect(lignes([]) == [])
        #expect(lignes([["id": "l1", "t": "a", "s": [Self.note]]]) == [["id": "l1", "t": "a", "s": [Self.note]]])
    }

    /// 400 000 caractères une fois écrit : les dernières lignes partent, les premières restent.
    @Test func unProtocoleTresSourceEstBorne() {
        let q = String(repeating: "é", count: 600)
        let s: JSON = .array((0..<5).map { _ in ["k": "pdf", "q": .string(q)] })
        let l = LigneSourcee.liste(.array((0..<600).map { ["id": .string("l\($0)"), "t": .string("ligne \($0)"), "s": s] }))
        #expect((125..<131).contains(l.count) && l.first?.id == "l0", "\(l.count)")
        #expect(LigneSourcee.liste(.array((0..<900).map { ["id": .string("l\($0)"), "t": "a", "s": [Self.note]] })).count == 600)
    }

    @Test func unDocumentQuiChangeEtUnDocumentPerdu() {
        var p = Migration.protocole(["id": "p1", "title": "P", "body": "a", "lines": [["id": "l1", "t": "a", "s": [
            ["k": "pdf", "d": "a1", "q": "x", "p": 3], ["k": "pdf", "d": "a2", "q": "y"], ["k": "tab", "d": "a3"], ["k": "pdf", "d": "a4"]]]]])
        p.suivreDocuments([("a1", "a2")]) { _ in true }
        #expect(p.lignes?.first?.provenances.map(\.json) == [["k": "pdf", "d": "a2", "q": "x", "p": 3], ["k": "pdf", "q": "y"],
                                                              ["k": "tab", "n": "Tableau"], ["k": "pdf", "n": "Document"]])
    }

    /// « Je ne sais pas » se complète, « retirées exprès » jamais ; par identité.
    @Test func completerNeDefaitPasUnRetrait() {
        let pleine = Migration.aide(Self.aide([Self.note]))
        var vide = Migration.aide(Self.aide([])), nue = Migration.aide(Self.aide(nil))
        vide.completerProvenances(de: pleine); nue.completerProvenances(de: pleine)
        #expect(vide.items[0].provenances == [] && vide.blocs[0].provenances == [] && vide.minuteurs[0].provenances == [] && vide.compteurs[0].provenances == [])
        #expect(nue == pleine)
        #expect(nue.sansProvenances == Migration.aide(Self.aide(nil)))
    }

    /// Une étape sourcée ne se fond pas dans la précédente : sa source y mentirait (`stepPlate`).
    @Test func uneEtapeSourceeNeSeRecollePas() {
        var a = Migration.aide(["id": "f1", "v": 4, "title": "A", "items": [["id": "i1", "role": "do", "do": "Un"], ["id": "i2", "role": "do", "do": "Deux", "src": [Self.note]]],
                                "blocks": [["id": "b1", "kind": "do", "items": ["i1", "i2"]]]])
        #expect(a.recollerEtape("b1", 1) == nil && a.items.count == 2)
    }
}
