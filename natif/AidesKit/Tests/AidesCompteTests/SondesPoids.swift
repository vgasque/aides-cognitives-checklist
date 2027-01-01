import Foundation
import Testing
@testable import AidesBibliotheque
import AidesModele
import AidesMoteur
@testable import AidesCompte

final class DisquePesant: Disque, @unchecked Sendable {
    let vrai = DisqueFichiers()
    var octets = 0, noms: [String: Int] = [:]
    var disponible: Bool { true }
    func existe(_ u: URL) -> Bool { vrai.existe(u) }
    func lire(_ u: URL) throws -> Data { try vrai.lire(u) }
    func ecrire(_ d: Data, _ u: URL) throws { try vrai.ecrire(d, u); octets += d.count; noms[u.lastPathComponent, default: 0] += d.count }
    func proteger(_ dossier: URL) {}
}

/// Chaque geste courant sur un gros compte : son temps, et ce qu'il écrit (A2095). Aucune passe n'avait croisé la taille du
/// compte avec les gestes : les essais n'avaient que quelques éléments, sans image.
@MainActor @Suite("Sondes · poids des gestes") struct SondesPoids {
    static let grand = ProcessInfo.processInfo.environment["AIDES_VITESSE"] != nil
    private func image(_ i: Int, _ n: Int) -> String {
        var d = Data([0x89, 0x50, 0x4E, 0x47]); var x = UInt64(i + 1)
        while d.count < n { x = x &* 6364136223846793005 &+ 1442695040888963407; d.append(UInt8(truncatingIfNeeded: x >> 33)) }
        return "data:image/png;base64," + d.base64EncodedString()
    }

    @Test func chaqueGesteEcritPeu() async throws {
        let np = Self.grand ? 161 : 30, poids = Self.grand ? 255_000 : 60_000, nh = Self.grand ? 200 : 40
        let k = DisquePesant(), srv = FauxServeur()
        let b = Bibliotheque(dossier: FileManager.default.temporaryDirectory.appendingPathComponent("poids-" + UUID().uuidString), disque: k)
        defer { try? FileManager.default.removeItem(at: b.dossier) }
        let compte = Compte(transport: srv, coffre: CoffreMemoire())
        try await compte.verifierCode("v@exemple.fr", "12345678")
        let syn = Synchronisation(compte: compte, bibliotheque: b)
        let texte = String(repeating: "- Une ligne de protocole, dose et seuil **important**.\n", count: 220)
        let ps: [JSON] = (0..<np).map { i in
            ["id": .string("p\(i)"), "title": .string("Protocole \(i)"), "body": .string(texte), "status": "validated",
             "images": .array((0..<2).map { ["id": .string("i\(i)x\($0)"), "data": .string(image(i * 2 + $0, poids)), "w": 800, "h": 600] })]
        }
        var fs = (0..<8).map { i -> JSON in var o = Exemples.aides()[i % 2].json.objet!; o["id"] = .string("f\(i)"); o["title"] = .string("Aide \(i)"); return .object(o) }
        var o = fs[0].objet!; o["images"] = [["id": "im1", "data": .string(image(999, poids)), "w": 10, "h": 10]]; fs[0] = .object(o)
        guard case .success(let lot) = Echange.lire((["version": 3, "origin": "x", "categories": [], "fiches": .array(fs), "protocols": .array(ps)] as JSON).ecrire()) else { Issue.record("import"); return }
        _ = b.importer(lot, garder: Set((0..<8).map { "f:\($0)" } + (0..<np).map { "p:\($0)" }))
        #expect(b.protocoles.count >= np)
        let a = b.aides.first { $0.commun.titre == "Aide 1" }!, ill = b.aides.first { $0.commun.titre == "Aide 0" }!
        for i in 0..<nh {
            let t = Date(timeIntervalSince1970: 1_700_000_000 + Double(i) * 9000)
            _ = b.demarrer(a, t: t)
            b.modifier(a) { s in for e in 0..<30 { s.horodater("Repère \(e)", t: t.addingTimeInterval(Double(e) * 20)) } }
            b.terminer(a, t: t.addingTimeInterval(900))
        }
        let total = np * 2 * poids
        var fautes: [String] = []
        func geste(_ nom: String, max: Int = 0, _ f: () -> Void) {
            k.octets = 0; k.noms = [:]
            let c = ContinuousClock(), t = c.now; f(); let d = c.now - t
            let ms = Double(d.components.seconds) * 1000 + Double(d.components.attoseconds) / 1e15
            print("POIDS \(nom.padding(toLength: 34, withPad: " ", startingAt: 0)) \(String(format: "%7.1f", ms)) ms \(k.octets / 1024) Ko  \(k.noms.sorted { $0.value > $1.value }.prefix(3).map { "\($0.key) \($0.value / 1024)" })")
            // Aucun geste ne réécrit les images du compte.
            if k.octets > total / 4 { fautes.append("\(nom) : \(k.octets) octets") }
        }
        let p = b.protocoles[3]
        geste("premier enregistrement") { var x = p; x.commun.titre += "."; b.enregistrer(x) }
        geste("ouvrir un protocole") { b.ouvert(p.id) }
        geste("épingler") { _ = b.basculerEpingle(p.id) }
        geste("note personnelle") { b.ecrireNote(a.id, "Une note") }
        geste("tâche") { b.ajouterTache(ElementSuivi(ent: p.id, corps: "À revoir")) }
        geste("démarrer une session") { _ = b.demarrer(a) }
        geste("cocher") { b.modifier(a) { _ = $0.basculer(0, aide: a, t: .now) } }
        geste("horodater") { b.modifier(a) { $0.horodater("x", t: .now) } }
        geste("terminer la session") { b.terminer(a) }
        geste("rouvrir") { _ = b.rouvrir(b.historique[0].id) }
        b.terminer(a)
        geste("garder une version illustrée") { b.garderVersion(ill) }
        geste("garder une version de protocole") { b.garderVersion(p) }
        var q = Migration.protocole(["id": "pneuf", "title": "", "body": "x"]); q.commun.images = p.commun.images
        geste("brouillon sans titre, illustré") { b.garderBrouillon(q) }
        geste("brouillon, une frappe") { q.texte += "y"; b.garderBrouillon(q) }
        let ed = EditeurProtocole(p, neuf: false, bibliotheque: b)
        geste("éditeur de protocole : une frappe") { let av = ed.brouillon; ed.brouillon.texte += "z"; ed.frappe(ed.brouillon.texte, depuis: av) }
        geste("éditeur de protocole : écrire") { ed.enregistrer() }
        let ea = EditeurAide(ill, bibliotheque: b)
        geste("éditeur d'aide : une frappe") { ea.modifier("t") { $0.commun.titre += "z" } }
        geste("éditeur d'aide : écrire") { _ = ea.enregistrer() }
        geste("supprimer un protocole") { b.supprimer([b.protocoles[5].id]) }
        geste("restaurer") { _ = b.restaurer(b.corbeille[0].id) }
        geste("catalogue") { _ = b.catalogue.liste() }
        geste("à revalider") { _ = b.aRevalider }
        geste("images attendues") { _ = b.imagesAttendues }
        geste("à envoyer") { _ = b.aEnvoyer }
        geste("rouvrir l'app") { _ = Bibliotheque(dossier: b.dossier) }
        // La synchro : la première, puis une à vide.
        for nom in ["première synchro", "synchro à vide", "synchro à vide, encore"] {
            k.octets = 0; k.noms = [:]; srv.appels = []
            let c = ContinuousClock(), t = c.now; await syn.passer(); let d = c.now - t
            print("POIDS \(nom.padding(toLength: 34, withPad: " ", startingAt: 0)) \(d) \(k.octets / 1024) Ko \(srv.appels.count) requêtes \(k.noms.sorted { $0.value > $1.value }.prefix(3).map { "\($0.key) \($0.value / 1024)" }) \(syn.etat)")
            if k.octets > total / 4 && nom.contains("vide") { fautes.append(nom) }
        }
        #expect(fautes.isEmpty, "\(fautes)")
    }

    /// Mémoire vive en Mo (`VmRSS`) et son plus haut depuis la dernière remise à zéro ; 0 hors de Linux.
    static func memoire(_ cle: String = "VmHWM") -> Int {
        guard let t = try? String(contentsOfFile: "/proc/self/status", encoding: .utf8),
              let l = t.split(separator: "\n").first(where: { $0.hasPrefix(cle) }) else { return 0 }
        return (Int(l.split(whereSeparator: { !$0.isNumber }).first ?? "") ?? 0) / 1024
    }
    /// Tout exporter, relire, réimporter à la taille du compte de l'auteur : le temps où l'écran est figé, et la mémoire.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["AIDES_VITESSE"] != nil)) func exporterEtReimporterUnGrosCompte() throws {
        let d = FileManager.default.temporaryDirectory.appendingPathComponent("gros-" + UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: d) }
        do {
            let b = Bibliotheque(dossier: d)
            let texte = String(repeating: "- Une ligne de protocole, dose et seuil **important**.\n", count: 220)
            let ps: [JSON] = (0..<160).map { i in
                ["id": .string("p\(i)"), "title": .string("Protocole \(i)"), "body": .string(texte), "status": "validated",
                 "docs": i < 40 ? [["id": .string("d\(i)"), "name": "D.pdf", "size": 4_000_000]] : [],
                 "images": .array((0..<2).map { ["id": .string("i\(i)x\($0)"), "data": .string(image(i * 2 + $0, 255_000)), "w": 800, "h": 600] })]
            }
            guard case .success(let lot) = Echange.lire((["version": 3, "origin": .string(Echange.etiquette(Echange.espaceLocal)), "categories": [], "protocols": .array(ps)] as JSON).ecrire()) else { return }
            _ = b.importer(lot, garder: Set((0..<160).map { "p:\($0)" }))
            for i in 0..<40 { _ = b.ecrireDocument("d\(i)", Data("%PDF-1.4".utf8) + Data(repeating: UInt8(i), count: 4_000_000)) }
        }
        let b = Bibliotheque(dossier: d)
        func m<T>(_ nom: String, _ f: () throws -> T) rethrows -> T {
            try? "5".write(toFile: "/proc/self/clear_refs", atomically: false, encoding: .utf8)
            let a = Self.memoire("VmRSS"), t = Date(); let r = try f()
            print("POIDS \(nom) \(Int(Date().timeIntervalSince(t) * 1000)) ms, de \(a) à \(Self.memoire()) Mo au plus haut"); return r
        }
        let (la, lp) = b.elementsAExporter(nil)
        _ = m("compter les fichiers joints") { Echange.joints(la, lp) }
        let x = m("préparer l'export (écran)") { b.preparerExport(nil, base: "x", avecJoints: true) }
        let u = try m("écrire l'export (fond)") { try x.ecrire() }
        defer { ExportPret.effacer(u) }
        let f = Echange.ouvrir(u)!
        print("POIDS fichier \(f.count / 1_000_000) Mo")
        let lot = m("lire l'export") { try? Echange.lire(f).get() }!
        let r = m("rangées de l'atelier") { b.rangeesImport(lot) }
        _ = m("remplacer un par un") { b.importer(lot, garder: Set(r.map(\.cle)), remplacer: Set(r.map(\.cle))) }
        _ = m("importer en copies") { b.importer(lot, garder: Set(r.map(\.cle))) }
        _ = m("tout remplacer") { b.importer(lot, garder: Set(r.map(\.cle)), remplacerTout: true, remplacer: Set(r.map(\.cle))) }
    }
}
