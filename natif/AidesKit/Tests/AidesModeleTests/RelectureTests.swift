import Foundation
import Testing
@testable import AidesModele

/// La relecture comparée à la PWA (`reviewNotes`, `stepNote`, vecteurs de `natif/outils/vecteurs-edition.mjs`).
@Suite("Relecture d'une aide, contre la PWA")
struct RelectureTests {
    @Test func remarques() {
        let v = EditionTests.v["relecture"]
        let a = Migration.aide(v["aide"])
        let attendu = (v["notes"].tableau ?? []).map { ($0["cible"].chaine ?? "", $0["txt"].chaine ?? "") }
        let rendu = Relecture.remarques(a).map { ($0.cible, $0.texte) }
        #expect(rendu.count == attendu.count)
        for (r, e) in zip(rendu, attendu) { #expect(r.0 == e.0); #expect(r.1 == e.1) }
    }

    @Test func noteEtape() {
        for e in EditionTests.v["relecture"]["etapes"].tableau ?? [] {
            let r = e["r"].chaine ?? ""
            #expect((Relecture.noteEtape(e["t"].chaine ?? "") ?? "") == r, "\(e["t"].texteJS)")
        }
    }
}
