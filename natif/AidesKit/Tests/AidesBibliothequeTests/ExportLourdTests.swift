import Foundation
import Testing
@testable import AidesBibliotheque
@testable import AidesModele

/// L'export en mémoire, pour les essais : l'app l'écrit dans un fichier (`ExportPret.ecrire`).
extension Echange {
    static func fichier(_ export: JSON, documents: [String: Data] = [:]) -> (donnees: Data, zip: Bool) {
        let json = export.ecrire(trie: true)
        guard !documents.isEmpty else { return (json, false) }
        return (Zip.construire([Zip.Entree(nom: "donnees.json", donnees: json)]
            + documents.keys.sorted().map { Zip.Entree(nom: "documents/" + $0 + ".pdf", donnees: documents[$0]!) }), true)
    }
}
extension Bibliotheque {
    func exporter(_ ids: [String]?, base: String, avecJoints: Bool, jour: String = Echange.jour()) -> (donnees: Data, nom: String, manquants: Int) {
        let x = preparerExport(ids, base: base, avecJoints: avecJoints, jour: jour), u = try! x.ecrire()
        defer { ExportPret.effacer(u) }
        return (try! Data(contentsOf: u), x.nom, x.manquants)
    }
}

/// A1555 côté natif : tout ce qui s'exporte se réimporte.
@Suite("Un export lourd se réimporte") struct ExportLourdTests {
    @Test func plusDeMilleFichiersJoints() throws {
        let docs = Dictionary(uniqueKeysWithValues: (0..<1100).map { ("d\($0)", Data("%PDF-1.4 \($0)".utf8)) })
        let z = Echange.fichier(["version": 3, "fiches": [["id": "a1", "title": "T"]], "categories": []], documents: docs).donnees
        let lot = try Echange.lire(z).get()
        #expect(lot.documents.count == 1100, "les derniers étaient perdus sans un mot")
    }
    @Test(.enabled(if: ProcessInfo.processInfo.environment["AIDES_LOURD"] != nil)) func troisCentsMo() throws {
        let d = Data("%PDF-1.4 ".utf8) + Data(count: 60_000_000)
        let z = Echange.fichier(["version": 3, "fiches": [["id": "a1", "title": "T"]], "categories": []],
                                documents: Dictionary(uniqueKeysWithValues: (0..<5).map { ("d\($0)", d) })).donnees
        let t = Date()
        let r = Echange.lire(z)
        print("MESURE", z.count, Date().timeIntervalSince(t))
        #expect(try r.get().documents.count == 5)
    }
    /// Un export en plusieurs fichiers de la PWA : l'élément dans le premier, une vidéo dans le deuxième.
    func fichier(_ serie: String, _ i: Int, element: Bool, docs: [String] = [], ou: JSON = [:]) -> Data {
        let j: JSON = ["version": 3, "categories": [["id": "c1", "name": "C"]], "fiches": element ? [["id": "a1", "title": "T"]] : [],
                       "serie": ["id": .string(serie), "i": .number(Double(i)), "n": 3, "ou": ou]]
        return Echange.fichier(j, documents: Dictionary(uniqueKeysWithValues: docs.map { ($0, Data("%PDF-\($0)".utf8)) })).donnees
    }
    @Test func lesFichiersDUnExportSeCompletent() throws {
        let ou: JSON = ["d2": 2, "d3": 3]
        let un = fichier("x1", 1, element: true, docs: ["d1"], ou: ou), deux = fichier("x1", 2, element: false, docs: ["d2"]),
            trois = fichier("x1", 3, element: false, docs: ["d3"])
        let tout = try Echange.lire(fichiers: [trois, un, deux, un]).get()
        #expect(tout.lot.fiches.count == 1 && tout.lot.categories.count == 1 && Set(tout.lot.documents.keys) == ["d1", "d2", "d3"] && tout.manque.isEmpty)
        #expect(try Echange.lire(fichiers: [un, trois]).get().manque == [2])
        #expect(Echange.manqueEnMots([2, 3], sur: 4) == "Il manque les fichiers 2 et 3 sur 4 de cet export. Choisissez tous ses fichiers d’un même geste.")
        func refus(_ d: [Data]) -> Echange.Refus? { if case .failure(let e) = Echange.lire(fichiers: d) { e } else { nil } }
        #expect(refus([deux]) == .suite)
        #expect(refus([un, fichier("autre", 2, element: false, docs: ["d2"])]) == .melange)
    }
}
