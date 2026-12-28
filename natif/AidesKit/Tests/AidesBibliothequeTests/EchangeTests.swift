import Foundation
import Testing
import AidesModele
@testable import AidesBibliotheque

/// L'export et l'import (A2007), comparés aux vecteurs de la PWA (`natif/outils/vecteurs-echange.mjs`).
@MainActor
@Suite struct EchangeTests {
    static let v: JSON = {
        let url = Bundle.module.url(forResource: "vecteurs-echange", withExtension: "json")!
        return JSON.lire(try! Data(contentsOf: url))!
    }()

    @Test func lesReglesDuFichierSontCellesDeLaPWA() {
        let l = Self.v["leger"]
        #expect(Echange.leger(l["entree"]) == l["sortie"])
        for c in Self.v["normaliser"].tableau ?? [] { #expect(Echange.normaliser(c["entree"]) == c["sortie"]) }
        for c in Self.v["clotures"].tableau ?? [] { #expect(Echange.sansClotures(c["entree"].texteJS) == c["sortie"].texteJS) }
        for c in Self.v["etiquettes"].tableau ?? [] { #expect(Echange.etiquette(c["entree"].texteJS) == c["sortie"].texteJS) }
        for c in Self.v["slugs"].tableau ?? [] { #expect(Echange.slug(c["entree"].texteJS) == c["sortie"].texteJS) }
    }

    private func biblio() -> (Bibliotheque, URL) {
        let d = FileManager.default.temporaryDirectory.appendingPathComponent("echange-" + UUID().uuidString)
        return (Bibliotheque(dossier: d), d)
    }

    @Test func unExportSeReimporteAilleursSousDesIdentifiantsNeufs() throws {
        let (a, da) = biblio(); defer { try? FileManager.default.removeItem(at: da) }
        let aide = try #require(a.aides.first)
        let f = a.exporter([aide.id], base: "test", avecJoints: true, jour: "2026-12-28")
        #expect(f.nom == "test-2026-12-28.json")
        // Un autre espace (une autre empreinte) : les identifiants sont régénérés, rien n'est doublon.
        guard case .success(let lot) = Echange.lire(f.donnees, espace: "autre") else { Issue.record("illisible"); return }
        #expect(!lot.memeEspace)
        let (b, db) = biblio(); defer { try? FileManager.default.removeItem(at: db) }
        let n0 = b.aides.count
        #expect(b.rangeesImport(lot).allSatisfy { !$0.doublon })
        let r = b.importer(lot, garder: [0])
        #expect(r.ajoutees.count == 1 && r.remplacees == 0)
        #expect(b.aides.count == n0 + 1)
        let neuve = try #require(b.aide(r.ajoutees[0]))
        #expect(neuve.id != aide.id && neuve.titre == aide.titre)
        // La catégorie du fichier est retrouvée par son NOM, pas recréée.
        #expect(b.categorie(neuve.commun.categorie)?.nom == a.categorie(aide.commun.categorie)?.nom)
        #expect(b.categories.count == Set(b.categories.map { Echange.slug($0.nom) }).count)
    }

    @Test func dansLeMemeEspaceUnDoublonSeRemplaceOuSeGarde() throws {
        let (a, da) = biblio(); defer { try? FileManager.default.removeItem(at: da) }
        let aide = try #require(a.aides.first)
        let f = a.exporter([aide.id], base: "x", avecJoints: false)
        guard case .success(let lot) = Echange.lire(f.donnees) else { Issue.record("illisible"); return }
        #expect(lot.memeEspace)
        #expect(a.rangeesImport(lot).first?.doublon == true)
        let n0 = a.aides.count
        let r1 = a.importer(lot, garder: [0], remplacerDoublons: true)
        #expect(r1.remplacees == 1 && a.aides.count == n0)
        let r2 = a.importer(lot, garder: [0], remplacerDoublons: false)
        #expect(r2.remplacees == 0 && a.aides.count == n0 + 1 && r2.ajoutees[0] != aide.id)
    }

    @Test func leZipPorteLesDocumentsEtLesRends() throws {
        let (a, da) = biblio(); defer { try? FileManager.default.removeItem(at: da) }
        var aide = try #require(a.aides.first)
        let pdf = Data("%PDF-1.4 test".utf8)
        #expect(a.ecrireDocument("a-doc1", pdf))
        aide.commun.documents = [Document(id: "a-doc1", nom: "Reco.pdf", taille: pdf.count),
                                 Document(id: "a-absent", nom: "Absent.pdf", taille: 3)]
        a.enregistrer(aide)
        let f = a.exporter([aide.id], base: "x", avecJoints: true)
        #expect(f.nom.hasSuffix(".zip") && f.manquants == 1)
        guard case .success(let lot) = Echange.lire(f.donnees, espace: "autre") else { Issue.record("illisible"); return }
        #expect(lot.documents["a-doc1"] == pdf)
        let (b, db) = biblio(); defer { try? FileManager.default.removeItem(at: db) }
        let r = b.importer(lot, garder: [0])
        let neuve = try #require(b.aide(r.ajoutees[0]))
        #expect(neuve.commun.documents.count == 1 && r.documentsEcartes == 1)
        #expect(b.document(neuve.commun.documents[0].id) == pdf)
        // « Sans les fichiers joints » : ni image ni document.
        let leger = a.exporter([aide.id], base: "x", avecJoints: false)
        guard case .success(let l2) = Echange.lire(leger.donnees) else { Issue.record("illisible"); return }
        #expect(l2.fiches[0]["docs"] == [] && l2.fiches[0]["images"] == [])
    }

    @Test func lesRefusDisentLeurCause() {
        func refus(_ s: String) -> Echange.Refus? { if case .failure(let r) = Echange.lire(Data(s.utf8)) { return r }; return nil }
        #expect(refus("pas du json") == .illisible)
        #expect(refus("{\"bonjour\":1}") == .structure)
        #expect(refus("{\"fiches\":[{}]}") == .vide)
        #expect(refus("```json\n[{\"title\":\"A\"}]\n```") == nil)
        // A660 : depuis « Créer › avec une IA », une aide sans état arrive en brouillon.
        if case .success(let l) = Echange.lire(Data("[{\"title\":\"A\"}]".utf8), ia: true) { #expect(l.fiches[0]["status"] == "draft") }
    }

    @Test func remplacerToutMetALaCorbeille() throws {
        let (a, da) = biblio(); defer { try? FileManager.default.removeItem(at: da) }
        let avant = a.aides.map(\.id)
        let f = a.exporter([avant[0]], base: "x", avecJoints: false)
        guard case .success(let lot) = Echange.lire(f.donnees, espace: "autre") else { Issue.record("illisible"); return }
        _ = a.importer(lot, garder: [0], remplacerTout: true)
        #expect(avant.allSatisfy { a.aide($0)?.commun.supprimeLe != nil })
        #expect(a.aides.filter { $0.commun.supprimeLe == nil }.count == 1)
    }
}
