import Foundation
import Testing
@testable import AidesBibliotheque
@testable import AidesModele

/// Un disque qui compte ce qu'il écrit, et qui peut refuser ou taire certains fichiers.
final class DisqueCompteur: Disque, @unchecked Sendable {
    let vrai = DisqueFichiers()
    var octets = 0, ecritures = 0
    var refuse: (URL) -> Bool = { _ in false }
    var tait: (URL) -> Bool = { _ in false }
    var disponible: Bool { true }
    func existe(_ u: URL) -> Bool { vrai.existe(u) }
    func lire(_ u: URL) throws -> Data { if tait(u) { throw CocoaError(.fileReadNoPermission) }; return try vrai.lire(u) }
    func ecrire(_ d: Data, _ u: URL) throws {
        if refuse(u) { throw CocoaError(.fileWriteOutOfSpace) }
        try vrai.ecrire(d, u); octets += d.count; ecritures += 1
    }
    func proteger(_ dossier: URL) {}
}

/// Les images à côté du JSON (A2094).
@MainActor @Suite("Magasin des images (A2094)") struct MagasinImagesTests {
    private func neuf() -> URL { FileManager.default.temporaryDirectory.appendingPathComponent("magasin-" + UUID().uuidString) }
    private func image(_ i: Int, _ n: Int) -> Data {
        var d = Data([0x89, 0x50, 0x4E, 0x47]); var x = UInt64(i + 1)
        d.reserveCapacity(n)
        while d.count < n { x = x &* 6364136223846793005 &+ 1442695040888963407; d.append(UInt8(truncatingIfNeeded: x >> 33)) }
        return d
    }
    /// Une bibliothèque dont `n` protocoles attendent chacun `par` images.
    private func attend(_ d: URL, _ disque: Disque, _ n: Int, _ par: Int, texte: String = "Texte") -> Bibliotheque {
        let b = Bibliotheque(dossier: d, disque: disque)
        for i in 0..<n {
            b.enregistrer(Migration.protocole(["id": .string("p\(i)"), "title": .string("P\(i)"), "body": .string(texte),
                "imgAttente": .array((0..<par).map { ["id": .string("i\(i)x\($0)"), "w": 10, "h": 10, "mime": "image/png"] })]))
        }
        return b
    }
    private func fichiers(_ d: URL) -> [String] { (try? FileManager.default.contentsOfDirectory(atPath: d.appendingPathComponent("images").path)) ?? [] }
    private func url(_ d: Data) -> String { "data:image/png;base64," + d.base64EncodedString() }

    @Test func uneImageRecueNEcritQuElle() throws {
        let d = neuf(), k = DisqueCompteur(); defer { try? FileManager.default.removeItem(at: d) }
        let b = attend(d, k, 10, 2)
        k.octets = 0
        var poids = 0
        for (i, x) in b.imagesAttendues.enumerated() { let im = image(i, 60_000); poids += url(im).utf8.count; #expect(b.imageRecue(x, im)) }
        print("OCTETS écrits \(k.octets) pour \(poids)")
        #expect(k.octets < poids * 2)
        let r = Bibliotheque(dossier: d)
        #expect(r.protocoles == b.protocoles && r.imagesAttendues.isEmpty)
        #expect(r.protocole("p3")?.commun.images.count == 2)
    }

    @Test func enSerieLaDerniereEstEcrite() throws {
        let d = neuf(), k = DisqueCompteur(); defer { try? FileManager.default.removeItem(at: d) }
        let b = attend(d, k, 10, 2)
        k.ecritures = 0
        for (i, x) in b.imagesAttendues.enumerated() { #expect(b.imageRecue(x, image(i, 60_000), enSerie: true)) }
        b.ecrireSerie(fin: true)
        #expect(k.ecritures <= 24, "20 images, le fichier deux ou trois fois")
        #expect(Bibliotheque(dossier: d).protocoles == b.protocoles)
    }

    private func aideIllustree(_ u: String) -> Aide {
        var o = Exemples.aides()[0].json.objet!
        o["id"] = "fimg"; o["images"] = [["id": "im1", "data": .string(u), "w": 10, "h": 10]]
        var bs = o["blocks"]!.tableau!, b0 = bs[0].objet!; b0["image"] = .string(u); bs[0] = .object(b0); o["blocks"] = .array(bs)
        return Migration.aide(.object(o))
    }
    /// Le fichier tel que la version d'avant l'écrivait : les images dedans.
    private func ancien(_ d: URL, _ a: Aide) throws {
        try JSON.array([a.json]).ecrire().write(to: d.appendingPathComponent("aides.json"))
        try? FileManager.default.removeItem(at: d.appendingPathComponent("images"))
    }

    @Test func leFichierDAvantSeLitPuisSeConvertit() throws {
        let d = neuf(); defer { try? FileManager.default.removeItem(at: d) }
        _ = Bibliotheque(dossier: d)
        let a = aideIllustree(url(image(1, 30_000)))
        try ancien(d, a)
        let b = Bibliotheque(dossier: d)
        #expect(b.aide("fimg") == a && fichiers(d).isEmpty)
        var x = a; x.commun.titre = "Autre"; b.enregistrer(x)
        #expect(fichiers(d).count == 1, "la même image deux fois : un fichier")
        #expect(try Data(contentsOf: d.appendingPathComponent("aides.json")).count < 40_000)
        let r = Bibliotheque(dossier: d)
        #expect(r.aide("fimg") == b.aide("fimg") && r.aide("fimg")?.blocs[0].image == a.blocs[0].image)
        #expect(r.versions.map(\.donnees) == b.versions.map(\.donnees))
    }

    /// App tuée pendant la conversion : l'image est écrite, le JSON pas encore.
    @Test func tueePendantLaConversion() throws {
        let d = neuf(), k = DisqueCompteur(); defer { try? FileManager.default.removeItem(at: d) }
        _ = Bibliotheque(dossier: d)
        let a = aideIllustree(url(image(1, 30_000)))
        try ancien(d, a)
        let b = Bibliotheque(dossier: d, disque: k)
        k.refuse = { $0.lastPathComponent.hasSuffix(".json") }
        var x = a; x.commun.titre = "Autre"; b.enregistrer(x)
        #expect(fichiers(d).count == 1)
        let r = Bibliotheque(dossier: d)
        #expect(r.aide("fimg") == a, "l'ancien fichier est intact")
        #expect(fichiers(d).isEmpty, "l'image que rien ne nomme est rangée")
    }

    /// Le disque refuse les images (plein) : elles restent dans le JSON, puis en sortent quand il les accepte.
    @Test func imageRefuseeResteDansLeJson() throws {
        let d = neuf(), k = DisqueCompteur(); defer { try? FileManager.default.removeItem(at: d) }
        let b = Bibliotheque(dossier: d, disque: k)
        k.refuse = { $0.path.contains("/images/") }
        let a = aideIllustree(url(image(1, 30_000)))
        b.enregistrer(a)
        #expect(fichiers(d).isEmpty)
        let r = Bibliotheque(dossier: d, disque: k)
        #expect(r.aide("fimg")?.commun.images == a.commun.images)
        k.refuse = { _ in false }
        var x = r.aide("fimg")!; x.commun.titre = "Autre"; r.enregistrer(x)
        #expect(fichiers(d).count == 1 && Bibliotheque(dossier: d).aide("fimg") == r.aide("fimg"))
    }

    @Test func imageFermeeLeJsonAttend() throws {
        let d = neuf(), k = DisqueCompteur(); defer { try? FileManager.default.removeItem(at: d) }
        let a = aideIllustree(url(image(1, 30_000)))
        do { Bibliotheque(dossier: d).enregistrer(a) }
        k.tait = { $0.path.contains("/images/") }
        let b = Bibliotheque(dossier: d, disque: k)
        #expect(b.aidesFermees && fichiers(d).count == 1)
        k.tait = { _ in false }
        b.relire()
        #expect(!b.aidesFermees && b.aide("fimg")?.commun.images == a.commun.images)
    }

    /// Un fichier d'image absent ou tronqué : l'image se redemande au serveur, le bloc garde son renvoi.
    @Test(arguments: [false, true]) func imageDisparue(_ tronquee: Bool) throws {
        let d = neuf(); defer { try? FileManager.default.removeItem(at: d) }
        let im = image(1, 30_000)
        do { Bibliotheque(dossier: d).enregistrer(aideIllustree(url(im))) }
        let f = d.appendingPathComponent("images").appendingPathComponent(try #require(fichiers(d).first))
        if tronquee { try Data(contentsOf: f).prefix(500).write(to: f) } else { try FileManager.default.removeItem(at: f) }
        let b = Bibliotheque(dossier: d)
        #expect(b.aide("fimg")?.commun.imagesEnAttente.map(\.id) == ["im1"] && b.aide("fimg")?.blocs[0].imageRef == "im1")
        #expect(b.imageRecue(try #require(b.imagesAttendues.first), im))
        #expect(Bibliotheque(dossier: d).aide("fimg")?.blocs[0].image == url(im))
    }

    /// Une image effacée part au lancement suivant ; celle qu'une version précédente ou un brouillon garde reste ; un
    /// fichier mis de côté suspend tout rangement.
    @Test func rangement() throws {
        let d = neuf(); defer { try? FileManager.default.removeItem(at: d) }
        let a = aideIllustree(url(image(1, 30_000)))
        let b = Bibliotheque(dossier: d); b.enregistrer(a)
        var p = Migration.protocole(["id": "pb", "title": "", "images": [["id": "ib", "data": .string(url(image(2, 30_000))), "w": 1, "h": 1]]])
        b.garderBrouillon(p)
        p.commun.id = "pseul"; p.commun.titre = "x"; p.commun.images[0].donnees = url(image(3, 30_000)); b.enregistrer(p)
        #expect(fichiers(d).count == 3)
        p.commun.images = []
        let avant = b.versions.count
        b.enregistrer(p)
        try Data("x".utf8).write(to: d.appendingPathComponent("aides.illisible-1.json"))
        _ = Bibliotheque(dossier: d); #expect(fichiers(d).count == 3)
        try FileManager.default.removeItem(at: d.appendingPathComponent("aides.illisible-1.json"))
        let r = Bibliotheque(dossier: d)
        #expect(fichiers(d).count == (b.versions.count > avant ? 3 : 2))
        #expect(r.brouillons.gardes == b.brouillons.gardes && r.aide("fimg") == b.aide("fimg"))
    }

    /// Une version antérieure de l'app, réinstallée par-dessus : elle lit le fichier sans `MagasinImages`. Ses images sont en
    /// attente (elle les redemande), et sa ligne pour le serveur les nomme toujours toutes.
    @Test func uneVersionAnterieureNePerdPasLesImages() throws {
        let d = neuf(); defer { try? FileManager.default.removeItem(at: d) }
        let a = aideIllustree(url(image(1, 30_000)))
        do { Bibliotheque(dossier: d).enregistrer(a) }
        let brut = JSON.lire(try Data(contentsOf: d.appendingPathComponent("aides.json")))?.tableau?.first { $0["id"] == "fimg" }
        let vue = Migration.aide(try #require(brut))
        #expect(vue.commun.images.isEmpty && vue.commun.imagesEnAttente.map(\.id) == ["im1"] && vue.blocs[0].imageRef == "im1")
        let ligne = Synchro.ligne(.aide(vue), proprietaire: "u1", carte: [:])
        #expect(ligne["data"]["images"].tableau?.map { $0["id"] } == ["im1"])
        #expect(vue.commun.imagesEnAttente[0].empreinte == Synchro.empreinteImage(a.commun.images[0].donnees))
    }

    /// A2098 : image ajoutée ici, jamais envoyée ; une version antérieure passe et réécrit le JSON sans son fichier. Elle
    /// revient à l'aide (galerie et bloc), à la version gardée, et l'aide repart vers le serveur.
    @Test func uneImageJamaisEnvoyeeSurvitAuRetourEnArriere() throws {
        let d = neuf(); defer { try? FileManager.default.removeItem(at: d) }
        let a = aideIllustree(url(image(1, 30_000)))
        var a2 = a; a2.commun.titre = "Un autre titre"
        do { let b = Bibliotheque(dossier: d); b.enregistrer(a); b.garderVersion(a); b.enregistrer(a2) }
        // L'app antérieure : elle lit, puis réécrit ce qu'elle a compris ; et note l'aide comme envoyée.
        for f in ["aides.json", "versions.json"] {
            let u = d.appendingPathComponent(f)
            func sansNom(_ j: JSON) -> JSON {
                switch j {
                case .array(let x): return .array(x.map(sansNom))
                case .object(var o): for k in ["fichier", "n", "rang"] where o["fp"] != nil { o[k] = nil }; return .object(o.mapValues(sansNom))
                default: return j
                }
            }
            try sansNom(try #require(JSON.lire(try Data(contentsOf: u)))).ecrire().write(to: u)
        }
        try Data("x".utf8).write(to: d.appendingPathComponent("images/" + UUID().uuidString.lowercased() + ".txt"))
        #expect(fichiers(d).count == 2)
        let r = Bibliotheque(dossier: d)
        #expect(r.aide("fimg")?.commun.images == a.commun.images && r.aide("fimg")?.blocs[0].image == a.blocs[0].image)
        #expect(r.aide("fimg")?.commun.imagesEnAttente.isEmpty == true && r.versions.first?.lue?.commun.images == a.commun.images)
        #expect(r.aEnvoyer.contains { $0.id == "fimg" } && fichiers(d).count == 1)
        let r2 = Bibliotheque(dossier: d)
        #expect(r2.aide("fimg") == r.aide("fimg") && r2.versions == r.versions && fichiers(d).count == 1)
    }

    /// A2098 : la copie de travail d'une écriture tuée s'en va, à la racine comme dans un sous-dossier ; une récente reste.
    @Test func lesCopiesDeTravailAbandonneesPartent() throws {
        let d = neuf(); defer { try? FileManager.default.removeItem(at: d) }
        let fm = FileManager.default
        try fm.createDirectory(at: d.appendingPathComponent("images"), withIntermediateDirectories: true)
        for n in ["images/a.txt.sb-1f-2", "aides.json.sb-9-9", "images/neuve.txt.sb-3-4"] {
            let u = d.appendingPathComponent(n); try Data("x".utf8).write(to: u)
            if !n.contains("neuve") { try fm.setAttributes([.modificationDate: Date.now.addingTimeInterval(-3600)], ofItemAtPath: u.path) }
        }
        _ = Bibliotheque(dossier: d)
        #expect(fichiers(d) == ["neuve.txt.sb-3-4"] && !fm.fileExists(atPath: d.appendingPathComponent("aides.json.sb-9-9").path))
    }

    /// L'ordre de la galerie, petite image gardée dans le JSON comprise.
    @Test func lOrdreDesImagesTient() throws {
        let d = neuf(); defer { try? FileManager.default.removeItem(at: d) }
        let p = Migration.protocole(["id": "po", "title": "O", "imgAttente": [["id": "loin", "mime": "image/png"]],
            "images": .array([9000, 40, 8000, 50, 7000].enumerated().map { ["id": .string("o\($0)"), "data": .string(url(image($0, $1))), "w": 1, "h": 1] })])
        do { Bibliotheque(dossier: d).enregistrer(p) }
        #expect(fichiers(d).count == 3)
        let r = try #require(Bibliotheque(dossier: d).protocole("po"))
        #expect(r.commun.images == p.commun.images && r.commun.imagesEnAttente == p.commun.imagesEnAttente)
    }

    /// Un renvoi venu d'ailleurs n'est jamais un chemin.
    @Test func unRenvoiFabriqueNeLitRien() throws {
        let d = neuf(); defer { try? FileManager.default.removeItem(at: d) }
        let m = MagasinImages(dossier: d, disque: DisqueFichiers())
        for n in ["../aides.json", "/etc/passwd", "a.txt"] {
            let j: JSON = ["images": [], "imgAttente": [["id": "i", "fichier": .string(n), "n": 3]]]
            #expect(try m.rentrer(j) == j)
        }
    }

    /// Un gros compte (161 protocoles, 274 images, 70 Mo), avec `AIDES_VITESSE` en « release ».
    @Test(.enabled(if: ProcessInfo.processInfo.environment["AIDES_VITESSE"] != nil)) func grosCompte() {
        let d = neuf(), k = DisqueCompteur(); defer { try? FileManager.default.removeItem(at: d) }
        let b = attend(d, k, 137, 2, texte: String(repeating: "Une ligne de protocole, dose et seuil.\n", count: 330))
        k.octets = 0
        let ims = (0..<274).map { image($0, 255_000) }
        var pire = 0.0
        let c = ContinuousClock(), t0 = c.now
        for (i, x) in b.imagesAttendues.enumerated() {
            let t = c.now; _ = b.imageRecue(x, ims[i], enSerie: true); b.imageEnFichier("c/\(i)", empreinte: "x")
            pire = max(pire, Double((c.now - t).components.attoseconds) / 1e15)
        }
        b.ecrireSerie(fin: true)
        print("VITESSE 274 images : \(c.now - t0), pire \(pire) ms, \(k.octets / 1_000_000) Mo écrits en \(k.ecritures) fois")
        let t1 = c.now; let r = Bibliotheque(dossier: d); print("VITESSE ouverture \(c.now - t1)")
        #expect(r.protocoles == b.protocoles)
        let t2 = c.now; var p = r.protocoles[0]; p.commun.titre = "x"; r.enregistrer(p); print("VITESSE un protocole modifié \(c.now - t2)")
    }
}
