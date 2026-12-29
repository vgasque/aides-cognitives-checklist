import Foundation
import Testing
import AidesModele
@testable import AidesBibliotheque

/// A1545 : une tâche commencée est gardée sur l'appareil jusqu'à « Ajouter » ou « Annuler ».
@Suite("Textes commencés (A1545)") @MainActor struct EbauchesTests {
    func tache(_ corps: String) -> ElementSuivi {
        ElementSuivi(json: ["id": "t1", "ent": "aide1", "k": "task", "body": .string(corps), "type": "other", "prio": 2])!
    }

    @Test func gardeeRelueEtOtee() {
        let d = FileManager.default.temporaryDirectory.appendingPathComponent("eb-" + UUID().uuidString)
        let b = Bibliotheque(dossier: d)
        b.garderEbauche("s:aide1.task", tache("Revoir la dose"), maintenant: 1000)
        b.garderEbauche("s:aide1.task", tache("Revoir la dose d’adrénaline"), maintenant: 2000)
        let r = Bibliotheque(dossier: d).ebauche("s:aide1.task")
        #expect(r?.tache.corps == "Revoir la dose d’adrénaline")
        #expect(r?.debut == 1000 && r?.a == 2000)
        b.oterEbauche("s:aide1.task")
        #expect(Bibliotheque(dossier: d).ebauche("s:aide1.task") == nil)
    }

    @Test func vingtAuPlusLesPlusRecentes() {
        let b = Bibliotheque(dossier: FileManager.default.temporaryDirectory.appendingPathComponent("eb-" + UUID().uuidString))
        for i in 0..<25 { b.garderEbauche("s:e\(i).task", tache("t\(i)"), maintenant: Double(1000 + i)) }
        #expect(b.ebauches.count == 20)
        #expect(b.ebauche("s:e0.task") == nil && b.ebauche("s:e24.task") != nil)
    }

    @Test func uneEntreeIllisibleEstIgnoree() {
        let j: JSON = [["cle": "s:a.task", "at": 5, "t": ["id": "__proto__"]], ["cle": "s:b.task", "at": "x", "t": ["id": "t", "ent": "b", "k": "task"]],
                       ["cle": "s:c.task", "at": 7, "t": ["id": "t", "ent": "c", "k": "task", "body": "ok"]]]
        #expect(Array(Bibliotheque.ebauchesLues(j).keys) == ["s:c.task"])
    }
}
