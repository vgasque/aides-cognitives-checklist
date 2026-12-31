import Foundation
import Testing
import AidesModele
@testable import AidesBibliotheque

/// L'éditeur de protocole écrit dans la bibliothèque (lot natif 6).
@Suite("Éditer un protocole") @MainActor
struct ProtocoleEditionTests {
    static func bib() -> Bibliotheque {
        Bibliotheque(dossier: FileManager.default.temporaryDirectory.appendingPathComponent("proto-" + UUID().uuidString))
    }

    @Test func creerEnregistrerSupprimer() {
        let b = Self.bib()
        var p = Protocole.vierge()
        #expect(p.titre.isEmpty && p.texte.isEmpty && p.id.hasPrefix("p"))
        p.commun.titre = "Hyperkaliémie"
        p.texte = "# Conduite\n- ECG"
        b.enregistrer(p)
        #expect(b.protocole(p.id)?.texte == "# Conduite\n- ECG")
        p.texte += "\n- Calcium"
        b.enregistrer(p)
        #expect(b.protocoles.filter { $0.id == p.id }.count == 1)
        #expect(b.protocole(p.id)?.texte.hasSuffix("Calcium") == true)
        b.supprimer([p.id])
        #expect(b.corbeille.contains { $0.id == p.id })
    }

    @Test func lePlafondDuTexteTient() {
        let b = Self.bib()
        var p = Protocole.vierge()
        p.commun.titre = "Long"
        p.texte = String(repeating: "a", count: MiniMarkdown.maxCaracteres + 10)
        b.enregistrer(p)
        #expect(b.protocole(p.id)?.texte.utf16.count == MiniMarkdown.maxCaracteres)
    }

    @Test func joindreUnPdfEtUneVideo() {
        let b = Self.bib()
        if case .failure(let e) = b.joindreDocument(Data("pas un pdf".utf8), nom: "x.pdf", deja: 0) { #expect(e == .illisible) } else { Issue.record("refus attendu") }
        let pdf = Data("%PDF-1.4\n%%EOF".utf8)
        guard case .success(let d) = b.joindreDocument(pdf, nom: "guide/officiel.pdf", deja: 0) else { Issue.record("PDF refusé"); return }
        #expect(b.document(d.id) == pdf && !d.nom.contains("/"))
        if case .failure(let e) = b.joindreDocument(pdf, nom: "y.pdf", deja: Bibliotheque.maxDocuments) { #expect(e == .tropNombreux) } else { Issue.record("plafond attendu") }
        var mp4 = Data([0, 0, 0, 0x18]); mp4.append(Data("ftypisom".utf8)); mp4.append(Data(repeating: 0, count: 20))
        guard case .success(let v) = b.joindreVideo(mp4, nom: "", deja: 0) else { Issue.record("vidéo refusée"); return }
        #expect(v.mime == "video/mp4" && v.nom == "video.mp4" && b.videoPresente(v.id))
    }
}

@Suite("Annoter un document") @MainActor struct AnnotationsDocumentTests {
    @Test func lesAnnotationsSeGardentACoteDuFichier() throws {
        let dossier = FileManager.default.temporaryDirectory.appendingPathComponent("ann-" + UUID().uuidString)
        let bib = Bibliotheque(dossier: dossier)
        #expect(bib.annotations(de: "a1").a.isEmpty)
        var st = EtatAnnotations()
        var x = Annotation(id: "n1", t: "note", p: 0, at: 1); x.r = [0, 0, 18, 18]; x.tx = "À revoir"
        st.faire([.init(id: "n1", b: nil, x: x)], ts: 5)
        bib.enregistrerAnnotations(st, de: "a1")
        let relu = Bibliotheque(dossier: dossier).annotations(de: "a1")
        #expect(relu.a["n1"]?.tx == "À revoir" && relu.h.count == 1)
        bib.enregistrerAnnotations(st, de: "../x")   // jamais hors du dossier
        #expect(bib.annotations(de: "../x").a.isEmpty)
    }

    /// A2083 : ↶, puis une frappe aussitôt : ↶ rend l'état d'avant cette frappe. Au hasard, tout état montré se retrouve.
    @Test func annulerPuisEcrireSAnnuleAussi() {
        let d = FileManager.default.temporaryDirectory.appending(path: "ep-" + UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: d) }
        let b = Bibliotheque(dossier: d)
        for g in 0..<200 {
            var p = Protocole.vierge(id: "p-\(g)", maintenant: 1); p.commun.titre = "T"; p.texte = "départ"
            let e = EditeurProtocole(p, neuf: true, bibliotheque: b)
            var h = SystemRandomNumberGenerator(), avantRafale = "départ", rafale = false, n = 0, passe = [String]()
            for _ in 0..<30 {
                switch Int.random(in: 0..<6, using: &h) {
                case 0...2:   // une lettre
                    if !rafale { avantRafale = e.brouillon.texte }
                    rafale = true; n += 1
                    let a = e.brouillon; e.frappe(a.texte + " \(n)", depuis: a)
                    passe.append("frappe")
                case 3:
                    let t = e.brouillon.texte, peut = e.peutAnnuler
                    e.annuler(); passe.append("↶")
                    if rafale { #expect(e.brouillon.texte == avantRafale, "\(passe.suffix(6)) : \(t) → \(e.brouillon.texte), attendu \(avantRafale)") }
                    #expect(peut || !rafale)
                    rafale = false
                case 4: e.refaire(); passe.append("↷"); if e.peutRefaire || passe.dropLast().last == "↶" { rafale = false }
                default: n += 1; e.modifier { $0.commun.code = "c\(n)" }; passe.append("geste"); rafale = false
                }
                if e.brouillon.texte.isEmpty { Issue.record("vide") }
            }
            e.abandonner()
        }
    }
}
