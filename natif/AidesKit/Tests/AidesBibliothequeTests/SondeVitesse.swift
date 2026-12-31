import Foundation
import Testing
import AidesModele
@testable import AidesBibliotheque

/// Le temps des gestes courants à 400 aides et 300 protocoles ; joué seulement avec `AIDES_VITESSE` (en « release »).
@MainActor
@Suite("Sonde · vitesse", .enabled(if: ProcessInfo.processInfo.environment["AIDES_VITESSE"] != nil)) struct SondeVitesse {
    private func ms(_ nom: String, _ n: Int = 1, _ f: () -> Void) {
        var t: [Double] = []
        for _ in 0..<n { let a = ContinuousClock.now; f(); let d = ContinuousClock.now - a; t.append(Double(d.components.attoseconds) / 1e15 + Double(d.components.seconds) * 1000) }
        t.sort()
        print("VITESSE \(nom) : médiane \(String(format: "%.1f", t[t.count / 2])) ms, max \(String(format: "%.1f", t.last!)) ms")
    }
    @Test func septCentsElements() throws {
        let d = FileManager.default.temporaryDirectory.appendingPathComponent("vitesse-" + UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: d) }
        let b = Bibliotheque(dossier: d)
        let mots = ["adrénaline", "remplissage", "noradrénaline", "intubation", "kaliémie", "convulsion", "sepsis", "choc", "bronchospasme", "anaphylaxie", "trauma", "dilution"]
        var fs: [JSON] = [], ps: [JSON] = []
        let ex = Exemples.aides().map(\.json)
        for i in 0..<400 { var o = ex[i % ex.count].objet!; o["id"] = .string("f\(i)"); o["title"] = .string("\(mots[i % 12]) \(i)"); fs.append(.object(o)) }
        let para = (0..<60).map { "## Titre \($0)\n- **\(mots[$0 % 12])** 1 mg/kg [lien](https://x.org) puis \(mots[($0 + 5) % 12])\n| a | **b** |\n|---|---|\n| \(mots[$0 % 7]) | 2 mL |\n\nUn paragraphe *en italique* qui décrit la conduite devant un \(mots[($0 + 3) % 12]) et ==ce qu'il faut retenir==." }.joined(separator: "\n")
        for i in 0..<300 { ps.append(["id": .string("p\(i)"), "title": .string("Protocole \(mots[(i + 4) % 12]) \(i)"), "body": .string(para + "\nligne \(i)"), "status": "validated"]) }
        let j: JSON = ["version": 3, "origin": "x", "categories": [], "fiches": .array(fs), "protocols": .array(ps)]
        let octets = j.ecrire()
        print("VITESSE fichier \(octets.count / 1024) Ko")
        var lot: Echange.Lot?
        ms("lire l'export") { if case .success(let l) = Echange.lire(octets) { lot = l } }
        ms("importer 700") { _ = b.importer(lot!, garder: Set((0..<400).map { "f:\($0)" } + (0..<300).map { "p:\($0)" })) }
        ms("ouvrir la bibliothèque", 3) { _ = Bibliotheque(dossier: d) }
        let els = b.aides.map(Element.aide) + b.protocoles.map(Element.protocole)
        ms("catalogue et liste entière", 5) { _ = Catalogue(elements: els, categories: b.categories).liste() }
        for v in els.prefix(1) { _ = v }
        let c = Catalogue(elements: els, categories: b.categories)
        let pr = b.protocoles.last!
        ms("  sans balises", 20) { _ = TexteRedige.sansBalises(pr.texte) }
        let nu = TexteRedige.sansBalises(pr.texte)
        ms("  replier", 20) { _ = Texte.replie(nu) }
        let rep = Texte.replie(nu)
        ms("  graphies soudées", 20) { _ = Recherche.avecGraphiesSoudees(rep) }
        let ls = nu.split(separator: "\n").map(String.init)
        ms("  préparer les lignes", 20) { _ = ls.compactMap(Recherche.Ligne.init) }
        ms("première recherche") { _ = c.liste(requete: "adre") }
        for q in ["adr", "adrénaline", "choc remplissage", "kaliemie dose", "zzz"] { ms("recherche « \(q) »", 7) { _ = c.liste(requete: q) } }
        ms("correction « adrenalyne »", 3) { _ = c.correction("adrenalyne") }
        let p = b.protocoles.last!
        ms("extrait d'un protocole", 20) { _ = Recherche.extrait(Recherche.lignes(p), requete: "noradrénaline") }
        var a = b.aides.last!
        ms("enregistrer une aide", 7) { a.commun.titre += "x"; b.enregistrer(a) }
    }
}
