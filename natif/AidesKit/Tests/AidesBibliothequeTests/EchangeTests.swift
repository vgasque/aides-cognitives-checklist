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

    /// A2085 : une étape de plus de 500 caractères, un protocole de plus de 50 000 entrent coupés ; la rangée le dit.
    @Test func unTexteTropLongSeDitAvantDEntrer() throws {
        let (b, d) = biblio(); defer { try? FileManager.default.removeItem(at: d) }
        func aide(_ n: Int) -> JSON { ["title": "A", "items": [["id": "i1", "role": "do", "do": .string(String(repeating: "x", count: n))]]] }
        func proto(_ n: Int) -> JSON { ["title": "P", "body": .string(String(repeating: "x", count: n))] }
        let lot = Echange.Lot(fiches: [aide(500), aide(501)], protocoles: [proto(50_000), proto(50_001)], categories: [], memeEspace: false, documents: [:])
        #expect(b.rangeesImport(lot).map(\.coupe) == [false, true, false, true])
    }

    @Test func leNomDUnPDFEstLeTitre() {
        #expect(Echange.nomDuPapier("**Arrêt** cardiaque\n de l’adulte : 1/2") == "Arrêt cardiaque de l’adulte - 1-2")
        #expect(Echange.nomDuPapier("") == "aide" && Echange.nomDuPapier("..") == "aide")
        #expect(Echange.nomDuPapier(String(repeating: "é", count: 200)).utf8.count <= 200)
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
        let r = b.importer(lot, garder: ["f:0"])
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
        let r1 = a.importer(lot, garder: ["f:0"], remplacerDoublons: true)
        #expect(r1.remplacees == 1 && a.aides.count == n0)
        let r2 = a.importer(lot, garder: ["f:0"], remplacerDoublons: false)
        #expect(r2.remplacees == 0 && a.aides.count == n0 + 1 && r2.ajoutees[0] != aide.id)
    }

    /// A2051 : le choix se fait rangée par rangée ; l'élément remplacé reste dans SA bibliothèque et laisse une version ;
    /// ce qui s'ajoute entre dans la bibliothèque choisie, sous une catégorie de cette bibliothèque.
    @Test func remplacerRangeeParRangeeEtImporterDansUneBibliotheque() throws {
        let (a, da) = biblio(); defer { try? FileManager.default.removeItem(at: da) }
        a.envoi.partagees = [BibliothequePartagee(id: "l1", nom: "SMUR", role: .editeur)]
        var x = try #require(a.aides.first)
        x.commun.bibliotheque = "l1"; x.commun.titre = "Ancien titre"
        a.enregistrer(x)
        let f = a.exporter([x.id], base: "x", avecJoints: false)
        guard case .success(let lot) = Echange.lire(f.donnees) else { Issue.record("illisible"); return }
        x.commun.titre = "Titre du jour"; a.enregistrer(x)
        let v0 = a.versions(de: x.id).count
        let r1 = a.importer(lot, garder: ["f:0"], remplacer: ["f:0"])
        #expect(r1.remplacees == 1)
        #expect(a.aide(x.id)?.titre == "Ancien titre" && a.aide(x.id)?.commun.bibliotheque == "l1")
        #expect(a.versions(de: x.id).count == v0 + 1)
        let r2 = a.importer(lot, garder: ["f:0"], remplacer: [], espace: "l1")
        let n = try #require(a.aide(r2.ajoutees[0]))
        #expect(n.id != x.id && n.commun.bibliotheque == "l1")
        #expect(n.commun.categorie.isEmpty || a.categorie(n.commun.categorie)?.bibliotheque == "l1")
        // « Remplacer toute la bibliothèque » ne met à la corbeille que la destination, jamais une bibliothèque partagée.
        a.importer(lot, garder: ["f:0"], remplacerTout: true, remplacer: [])
        #expect(a.aide(x.id)?.commun.supprimeLe == nil && a.aide(n.id)?.commun.supprimeLe == nil)
        #expect(a.aides.filter { $0.commun.supprimeLe == nil && $0.commun.bibliotheque == nil }.count == 1)
        // Une bibliothèque où l'on n'écrit pas ne reçoit rien : l'élément entre dans la vôtre.
        a.envoi.partagees = [BibliothequePartagee(id: "l1", nom: "SMUR", role: .lecteur)]
        let r3 = a.importer(lot, garder: ["f:0"], remplacer: ["f:0"], espace: "l1")
        #expect(r3.remplacees == 0 && a.aide(r3.ajoutees[0])?.commun.bibliotheque == nil)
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
        let r = b.importer(lot, garder: ["f:0"])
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
        _ = a.importer(lot, garder: ["f:0"], remplacerTout: true)
        #expect(avant.allSatisfy { a.aide($0)?.commun.supprimeLe != nil })
        #expect(a.aides.filter { $0.commun.supprimeLe == nil }.count == 1)
    }

    @Test func unProtocoleVoyageAvecSesDocumentsEtSesVideos() throws {
        let (a, da) = biblio(); defer { try? FileManager.default.removeItem(at: da) }
        let pdf = Data("%PDF-1.7 x".utf8)
        var mp4 = Data([0, 0, 0, 0x18]); mp4.append(Data("ftypisom".utf8)); mp4.append(Data(repeating: 1, count: 20))
        #expect(Echange.natureVideo(mp4) == "video/mp4")
        #expect(a.ecrireDocument("a-d", pdf) && a.ecrireVideo("v-f", mp4))
        let src: JSON = ["id": "p-src", "title": "Protocole", "body": "Voir [la reco](att:a-d#p2).\n![Film](vid:v-f)\n![Perdue](vid:v-x)",
                         "docs": [["id": "a-d", "name": "R.pdf", "size": 10]],
                         "videos": [["id": "v-f", "name": "f.mp4", "size": 32, "mime": "video/mp4"], ["id": "v-x", "name": "x.mp4", "size": 3, "mime": "video/mp4"]]]
        guard case .success(let l0) = Echange.lire(Echange.exporter([], protocoles: [Migration.protocole(src)], categories: []).ecrire(), espace: Echange.espaceLocal)
        else { Issue.record("illisible"); return }
        _ = a.importer(l0, garder: ["p:0"])
        let f = a.exporter(["p-src"], base: "p", avecJoints: true)
        #expect(f.nom.hasSuffix(".zip") && f.manquants == 1)   // la vidéo v-x n'a pas de binaire
        guard case .success(let lot) = Echange.lire(f.donnees, espace: "autre") else { Issue.record("illisible"); return }
        #expect(a.rangeesImport(lot).map(\.cle) == ["p:0"])
        let (b, db) = biblio(); defer { try? FileManager.default.removeItem(at: db) }
        let r = b.importer(lot, garder: ["p:0"])
        #expect(r.protocoles == 1 && r.videosEcartees == 1 && r.documentsEcartes == 0)
        let p = try #require(b.protocole(r.ajoutees[0]))
        let doc = try #require(p.commun.documents.first), vid = try #require(p.videos.first)
        #expect(doc.id != "a-d" && vid.id != "v-f" && p.videos.count == 1)
        #expect(p.texte.contains("](att:\(doc.id)#p2)") && p.texte.contains("](vid:\(vid.id))"))
        #expect(p.texte.contains("*[Vidéo absente du fichier]*"))
        #expect(b.document(doc.id) == pdf && b.video(vid.id) == mp4)
        #expect(r.phrase == "1 protocole importé · △ 1 vidéo non importée.")
    }
}
