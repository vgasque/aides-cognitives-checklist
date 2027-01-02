import Foundation
import Testing
import AidesModele
import AidesMoteur
@testable import AidesBibliotheque

/// Les fonctions que nul essai n'exécutait (troisième audit, A2084).
@MainActor @Suite("Ce qui n'était jamais exécuté") struct JamaisExecutees {
    func neuve() -> (Bibliotheque, URL) {
        let d = FileManager.default.temporaryDirectory.appendingPathComponent("jamais-" + UUID().uuidString)
        return (Bibliotheque(dossier: d), d)
    }

    @Test func collectionsEtCategoriesSeRenommentEtTiennent() {
        let (b, d) = neuve()
        var a = Aide.vierge(id: "a"); a.commun.titre = "A"; b.enregistrer(a)
        let c = b.creerCollection("Zèbre", ids: ["a"])!, k = b.creerCategorie("Cœur")!
        b.renommerCollection(c.id, "  Garde  "); b.renommerCollection(c.id, "   ")
        b.modifierCategorie(k.id, nom: " Poumon ", couleur: "#123456"); b.modifierCategorie(k.id, nom: "  ", couleur: "rouge\"")
        let r = Bibliotheque(dossier: d)
        #expect(r.collections.first?.nom == "Garde" && r.collections.first?.ids == ["a"])
        #expect(r.categorie(k.id)?.nom == "Poumon")
        #expect(r.categorie(k.id)?.couleur.hasPrefix("#") == true)
        #expect(r.categoriesPourRanger(["a"]).contains { $0.id == k.id })
        #expect(r.catalogue.elements(de: r.collections[0]).map(\.id) == ["a"])
    }

    /// A2240 : tout s'enregistre seul. L'état d'avant la séance est dans les versions, et une version restaurée le rend.
    @Test func lEtatDAvantSeRestaureDUneVersion() async {
        let (b, d) = neuve()
        var p = Protocole.vierge(id: "p"); p.commun.titre = "Avant"; p.texte = "un"; b.enregistrer(p)
        let e = EditeurProtocole(b.protocole("p")!, neuf: false, bibliotheque: b)
        #expect(e.etat == .aJour)
        e.modifier { $0.texte = "deux" }
        #expect(e.etat == .aEnregistrer)
        e.enregistrer()
        #expect(e.etat == .enregistre && b.protocole("p")?.texte == "deux")
        e.modifier { $0.texte = "trois" }; e.enregistrer()
        let V = b.versions(de: "p")
        #expect(V.count == 1 && V.first?.lueProtocole?.texte == "un")
        if let v = V.first, let r = b.restaurerProtocole(version: v) { e.remplacer(r) }
        #expect(!e.change && e.brouillon.texte == "un")
        #expect(b.protocole("p")?.texte == "un" && Bibliotheque(dossier: d).protocole("p")?.texte == "un")
        e.modifier { $0.commun.titre = "" }; e.enregistrer()
        #expect(e.etat == .sansTitre && b.protocole("p")?.titre == "Avant")
    }

    @Test func remplacerRepartDeZero() {
        let (b, _) = neuve()
        var a = Aide.vierge(id: "a"); a.commun.titre = "A"; b.enregistrer(a)
        let e = EditeurAide(b.aide("a")!, bibliotheque: b)
        e.modifier { $0.commun.titre = "A bis" }
        var v = a; v.commun.titre = "Version"; b.enregistrer(v); e.remplacer(b.aide("a")!)
        #expect(e.brouillon.commun.titre == "Version")
        e.annuler()
        #expect(e.brouillon.commun.titre == "Version", "rien à défaire d'avant la version restaurée")
        _ = e.enregistrer()
        #expect(b.aide("a")?.commun.titre == "Version")
    }

    @Test func liensEtBlocsDansLaSeance() {
        let s = SeanceBlocsTests().seance("Voir ici\n\n![x](img:i1)\n\nFin")
        s.ouvrir(0, 5, 8)
        s.lier("p:abc", nom: "Autre [nom]")
        #expect(s.texte.hasPrefix("Voir [ici](p:abc)"))
        s.ouvrir(0, 0, 4)
        s.lienWeb()
        #expect(s.texte.contains("[Voir]("))
        s.termine()
        s.remplacer(1, "![y](img:i1)")
        #expect(s.texte.contains("![y](img:i1)") && !s.texte.contains("![x]") && s.texte.hasSuffix("Fin"))
    }

    @Test func motsDeLExport() {
        #expect(Echange.nomDeFichier("///") == "fiche")
        #expect(Echange.nomDeFichier(String(repeating: "é long ", count: 30)).count <= 40)
        #expect(Annotation.tamponValide(Annotation.tamponDuJour(Date(timeIntervalSince1970: 1_780_000_000))))
        for r in [Echange.Refus.illisible, .structure, .vide, .melange, .suite] { #expect(r.phrase.hasSuffix(".")) }
    }
}
