import Foundation
import Testing
import AidesModele
@testable import AidesBibliotheque

/// Second audit : l'import et l'export, poussés au hasard (A2080).
@MainActor
@Suite("Sondes · import et export") struct SondesImport {
    private func biblio() -> (Bibliotheque, URL) {
        let d = FileManager.default.temporaryDirectory.appendingPathComponent("sonde-import-" + UUID().uuidString)
        return (Bibliotheque(dossier: d), d)
    }

    private let bibCats: [Categorie] = [Categorie(id: "cat_1", nom: "Réanimation", couleur: "#3366aa")]

    /// A1557 : importés ensemble d'un autre espace, les éléments gardent leurs liens entre eux.
    @Test func lesLiensEntreElementsImportesEnsembleSuivent() throws {
        let fichier: JSON = ["version": 3, "origin": "ailleurs", "categories": [], "fiches": [
            ["id": "fA", "title": "A", "links": ["fB", "pP", "fHors"], "srcP": ["id": "pP", "title": "P", "at": 5, "h": "x"],
             "blocks": [["id": "fB", "kind": "do", "title": "Un", "items": []], ["id": "b2", "kind": "do", "title": "Deux", "items": []]],
             "excursions": [["label": "ACR", "target": "fC"], ["label": "Ici", "target": "fB"]]],
            ["id": "fB", "title": "B", "links": ["fA"], "blocks": [["id": "b1", "kind": "do", "title": "Un", "items": []]]],
            ["id": "fC", "title": "C", "blocks": [["id": "b1", "kind": "do", "title": "Un", "items": []]]],
        ], "protocols": [["id": "pP", "title": "P", "body": "x", "links": ["fA"]]]]
        guard case .success(let lot) = Echange.lire(fichier.ecrire()) else { Issue.record("illisible"); return }
        let (b, d) = biblio(); defer { try? FileManager.default.removeItem(at: d) }
        let r = b.importer(lot, garder: ["f:0", "f:1", "f:2", "p:0"])
        func neuf(_ t: String) -> String { b.aides.first { $0.titre == t && r.ajoutees.contains($0.id) }?.id ?? b.protocoles.first { $0.commun.titre == t && r.ajoutees.contains($0.id) }?.id ?? "?" }
        let a = try #require(b.aide(neuf("A")))
        #expect(a.commun.liens == [neuf("B"), neuf("P"), "fHors"], "liens \(a.commun.liens)")
        #expect(a.protocoleSource?.id == neuf("P"))
        #expect(a.excursions.map(\.cible) == [neuf("C"), "fB"], "un bloc de l'aide n'est pas un élément")
        #expect(b.aide(neuf("B"))?.commun.liens == [a.id])
        #expect(b.protocole(neuf("P"))?.commun.liens == [a.id])
    }

    /// A1559 : une image dont le fichier n'est pas encore reçu ne part pas : l'export le dit.
    @Test func uneImagePasEncoreRecueSeDit() throws {
        let (b, d) = biblio(); defer { try? FileManager.default.removeItem(at: d) }
        var a = try #require(b.aides.first)
        a.commun.images = []; for i in a.blocs.indices { a.blocs[i].image = nil }
        var o = a.json.objet!
        o["imgAttente"] = [["id": "i-loin", "w": 3, "h": 3, "mime": "image/png", "size": 9, "fp": "z"]]
        a = Migration.aide(.object(o))
        #expect(a.commun.imagesEnAttente.count == 1)
        b.enregistrer(a)
        #expect(Echange.joints([a]).images == 1, "la question « Avec ou sans » doit se poser")
        #expect(b.exporter([a.id], base: "x", avecJoints: true).manquants == 1)
        #expect(b.exporter([a.id], base: "x", avecJoints: false).manquants == 0)
    }

    /// Une archive abîmée est refusée ou lue juste : jamais de plantage, jamais un contenu à moitié.
    @Test func uneArchiveAbimeeNeFaitJamaisTomberLImport() {
        var g = SystemRandomNumberGenerator()
        let export = Echange.exporter(Exemples.aides(), categories: bibCats)
        let pdf = Data("%PDF-1.4 ".utf8) + Data((0..<3000).map { UInt8($0 % 251) })
        let bon = Echange.fichier(export, documents: ["a-1": pdf, "a-2": pdf + pdf]).donnees
        // Une petite archive compressée (DEFLATE), écrite par un autre outil.
        let gonflee = Data(base64Encoded: Self.deflate)!
        var lues = 0, refusees = 0, faux = 0
        for (base, n) in [(bon, 250), (gonflee, 6000)] {
            guard case .success(let l0) = Echange.lire(base) else { Issue.record("la base doit se lire"); return }
            for _ in 0..<n {
                var u = [UInt8](base)
                switch Int.random(in: 0..<5, using: &g) {
                case 0: u.removeLast(Int.random(in: 1..<u.count, using: &g))
                case 1: for _ in 0..<Int.random(in: 1...4, using: &g) { u[Int.random(in: 0..<u.count, using: &g)] = .random(in: 0...255, using: &g) }
                case 2: let i = Int.random(in: 0..<u.count, using: &g); u.removeSubrange(i..<min(u.count, i + Int.random(in: 1...40, using: &g)))
                case 3: u.insert(contentsOf: [UInt8](repeating: UInt8.random(in: 0...255, using: &g), count: Int.random(in: 1...40, using: &g)), at: Int.random(in: 0..<u.count, using: &g))
                default: let q = max(0, u.count - 200); for _ in 0..<3 { u[Int.random(in: q..<u.count, using: &g)] = [0, 0xFF, 0x7F, 0x80].randomElement(using: &g)! }
                }
                switch Echange.lire(Data(u)) {
                case .failure: refusees += 1
                case .success(let l):
                    lues += 1
                    if l.fiches != l0.fiches { faux += 1 }
                    for (k, v) in l.documents where v != l0.documents[k] && l0.documents[k] != nil { faux += 1 }
                }
            }
        }
        #expect(faux == 0 && refusees > 1000, "lues \(lues), refusées \(refusees), contenu faux \(faux)")
    }

    /// Tout exporter puis réimporter : ailleurs, le même contenu ; ici, « Remplacer » ne change rien.
    @Test func toutExporterPuisReimporterRendLeMemeContenu() throws {
        let (a, da) = biblio(); defer { try? FileManager.default.removeItem(at: da) }
        let f = a.exporter(nil, base: "x", avecJoints: true)
        func nu(_ x: Aide) -> JSON {
            var o = x.json.objet!
            for k in ["id", "updatedAt", "order", "category", "links", "dirty"] { o[k] = nil }
            return .object(o)
        }
        guard case .success(let ici) = Echange.lire(f.donnees), case .success(let la) = Echange.lire(f.donnees, espace: "autre") else { Issue.record("illisible"); return }
        let avant = a.aides
        let tout = Set(a.rangeesImport(ici).map(\.cle))
        a.importer(ici, garder: tout, remplacerDoublons: true)
        #expect(a.aides.map(nu) == avant.map(nu) && a.aides.map(\.id) == avant.map(\.id))
        let (b, db) = biblio(); defer { try? FileManager.default.removeItem(at: db) }
        let r = b.importer(la, garder: tout)
        #expect(r.ajoutees.compactMap { b.aide($0) }.map(nu) == avant.filter { $0.commun.supprimeLe == nil }.map(nu))
        // Relue du disque, la bibliothèque est la même.
        let c = Bibliotheque(dossier: db)
        #expect(c.aides == b.aides && c.categories == b.categories)
    }

    /// Un export dont le contenu est abîmé : rien ne tombe, ce qui était là reste, et ce qui est entré se relit pareil.
    @Test func unContenuAbimeNeTouchePasCeQuiEstLa() throws {
        var g = SystemRandomNumberGenerator()
        let sales: [JSON] = [.null, .bool(true), .number(-1), .number(1e300), "", "x", "__proto__", [], [:], [.null], ["a": 1]]
        func abimer(_ j: JSON, _ n: Int) -> JSON {
            if n == 0 { return sales.randomElement(using: &g)! }
            switch j {
            case .object(var o):
                guard let k = o.keys.sorted().randomElement(using: &g) else { return j }
                if Int.random(in: 0..<12, using: &g) == 0 { o[k] = nil } else { o[k] = abimer(o[k]!, n - 1) }
                return .object(o)
            case .array(var a):
                guard !a.isEmpty else { return j }
                let i = Int.random(in: 0..<a.count, using: &g); a[i] = abimer(a[i], n - 1); return .array(a)
            default: return sales.randomElement(using: &g)!
            }
        }
        let bon = Echange.exporter(Exemples.aides(), categories: bibCats)
        for _ in 0..<150 {
            var j = bon
            for _ in 0..<Int.random(in: 1...6, using: &g) { j = abimer(j, Int.random(in: 1...6, using: &g)) }
            guard case .success(let lot) = Echange.lire(j.ecrire(), espace: Bool.random(using: &g) ? "autre" : Echange.espaceLocal) else { continue }
            let (b, d) = biblio(); defer { try? FileManager.default.removeItem(at: d) }
            let avant = b.aides
            let rs = b.rangeesImport(lot)
            #expect(Set(rs.map(\.cle)).count == rs.count)
            let r = b.importer(lot, garder: Set(rs.map(\.cle)))
            #expect(r.aides + r.protocoles == rs.count && Array(b.aides.prefix(avant.count)) == avant)
            #expect(Set(b.aides.map(\.id)).count == b.aides.count, "deux aides du même identifiant")
            let c = Bibliotheque(dossier: d)
            #expect(c.aides == b.aides && c.protocoles == b.protocoles && c.categories == b.categories, "relu du disque, autre chose")
        }
    }

    static let deflate = "UEsDBBQAAAAIAP1Rn10/oGnwpwAAAHEDAAAMAAAAZG9ubmVlcy5qc29uxc5NCoMwEAXgq4RZu4h/i3bXc7RZxGS0g9YUjaUg3r0ZCwXJvlm+N/PgW+GF00xuhLMoMwFuoo44wBtCNNpjFzqcQ3VVoWnJ3L9pBbL82Er+9OQH5Hghi0IK3RiLLV+awZn+sGhy7nsa92TdYX9bpDQnr5/INXl87FtYRs4Wlx3mJ0czqE1tmfhB8hiSJ4EUMaRIAiljSJkEUsWQKgmkjiH1/yBq+wBQSwMEFAAAAAgA/VGfXS3FrZscAQAACQIAABEAAABkb2N1bWVudHMvYS0xLnBkZlMNcHHTNdQzUWBgZGJmYWVj5+Dk4ubh5eMXEBQSFhEVE5eQlJKWkZWTV1BUUlZRVVPX0NTS1tHV0zcwNDI2MTUzt7C0sraxtbN3cHRydnF1c/fw9PL28fXzDwgMCg4JDQuPiIyKjomNi09ITEpOSU1Lz8jMys7JzcsvKCwqLiktK6+orKquqa2rb2hsam5pbWvv6Ozq7unt658wcdLkKVOnTZ8xc9bsOXPnzV+wcNHiJUuXLV+xctXqNWvXrd+wcdPmLVu3bd+xc9fuPXv37T9w8NDhI0ePHT9x8tTpM2fPnb9w8dLlK1evXb9x89btO3fv3X/w8NHjJ0+fPX/x8tXrN2/fvf/w8dPnL1+/ff/x89fvP3///R/p/gcAUEsBAhQDFAAAAAgA/VGfXT+gafCnAAAAcQMAAAwAAAAAAAAAAAAAAIABAAAAAGRvbm5lZXMuanNvblBLAQIUAxQAAAAIAP1Rn10txa2bHAEAAAkCAAARAAAAAAAAAAAAAACAAdEAAABkb2N1bWVudHMvYS0xLnBkZlBLBQYAAAAAAgACAHkAAAAcAgAAAAA="
}
