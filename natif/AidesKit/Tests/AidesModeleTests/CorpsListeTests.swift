import Testing
@testable import AidesModele

/// A726, A788 : les lignes « - » ou « 1. » d'un encadré ou d'une case se rendent en liste (`qBody`).
@Suite("Liste dans un encadré ou une case") struct CorpsListeTests {
    @Test func listeEtSousNiveauInsecable() throws {
        let b = try #require(MiniMarkdown.corpsListe(["- Diurèse", "&nbsp;&nbsp;- horaire", "- Lactates"]))
        guard case .liste(let l) = b.first else { Issue.record("liste attendue"); return }
        #expect(l.items.map(\.texte) == ["Diurèse", "Lactates"])
        #expect(l.items[0].sous?.items.map(\.texte) == ["horaire"])
    }
    @Test func libellePuisListeNumerotee() throws {
        let b = try #require(MiniMarkdown.corpsListe(["Surveiller :", "1. PA", "2. FC"]))
        guard b.count == 2, case .paragraphe(let p, _) = b[0], case .liste(let l) = b[1] else { Issue.record("paragraphe puis liste"); return }
        #expect(p == ["Surveiller :"] && l.ordonnee && l.items.count == 2)
    }
    @Test func sansListeRienNeChange() {
        #expect(MiniMarkdown.corpsListe(["Adrénaline", "5 - 10 mg"]) == nil)
        #expect(MiniMarkdown.corpsListe(["- a", "# Titre"]) == nil)
    }
}
