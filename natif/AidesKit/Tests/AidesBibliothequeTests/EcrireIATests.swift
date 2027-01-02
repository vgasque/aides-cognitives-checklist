import Foundation
import Testing
import AidesModele
@testable import AidesBibliotheque

/// « Écrire avec l'IA » (A2205), comparé aux vecteurs de la PWA (`natif/outils/vecteurs-ecriture.mjs`).
@Suite("Écrire avec l’IA, comme la PWA") @MainActor
struct EcrireIATests {
    static let v: JSON = JSON.lire(try! Data(contentsOf: Bundle.module.url(forResource: "vecteurs-ecriture", withExtension: "json")!))!
    var v: JSON { Self.v }
    func t(_ k: String) -> [JSON] { v[k].tableau! }
    func s(_ x: JSON) -> String { x.chaine! }
    func nb(_ x: JSON) -> Int { Int(x.nombre!) }
    func liste(_ x: JSON) -> [String] { x.tableau!.map { $0.chaine! } }

    private func echange(_ x: JSON) -> EcrireIA.Echange {
        .init(questions: (x["qs"].tableau ?? []).map { .init(s($0["q"]), s($0["pr"]), reponse: s($0["r"])) }, dit: x["dit"].chaine ?? "", reponse: x["r"].chaine ?? "", tout: x["ok"] == .bool(true))
    }
    @Test func lesDemandes() {
        #expect(!t("demandes").isEmpty)
        for c in t("demandes") {
            let T = c["t"].tableau!.map(echange)
            #expect(EcrireIA.echanges(T, tours: nb(c["max"])) == c["fin"].chaine)
            let d = EcrireIA.demande(EcrireIA.Genre(rawValue: s(c["k"]))!, consigne: s(c["cons"]), tours: T, max: nb(c["max"]))
            #expect((d as NSString).length == nb(c["n"])); #expect(EtatReprendre.empreinte(d) == c["h"].chaine)
        }
        for c in t("sources") { #expect(EcrireIA.texteSources(c["L"].tableau!.map { (s($0["n"]), s($0["t"])) }) == c["r"].chaine) }
        for c in t("lbls") { #expect(EcrireIA.libelleSources(liste(c["L"])).replacingOccurrences(of: "\u{a0}", with: " ") == s(c["r"]).replacingOccurrences(of: "\u{a0}", with: " ")) }
        for c in t("md") { #expect(EcrireIA.textePourSource(titre: s(c["t"]), s(c["m"])) == c["r"].chaine) }
        for c in t("jetons") { let a = c["a"].tableau!; #expect(EcrireIA.jetons(caracteres: nb(a[0]), pages: nb(a[1]), images: nb(a[2]), lit: a[3] == .bool(true)) == nb(c["r"])) }
        for c in t("pct") {
            let x = c["s"].nombre!
            #expect(EcrireIA.avancement(secondes: x, .aide, relecture: false) == nb(c["a"])); #expect(EcrireIA.avancement(secondes: x, .protocole, relecture: false) == nb(c["p"]))
            #expect(EcrireIA.avancement(secondes: x, .aide, relecture: true) == nb(c["r"]))
        }
    }

    @Test func lesReponses() {
        for c in t("reponses") {
            let r = EcrireIA.lireAide(s(c["s"])), m = Comment(rawValue: String(s(c["s"]).prefix(70)))
            func qs(_ x: JSON) -> [[String]] { (x.tableau ?? []).map { [$0["q"].chaine ?? "", $0["pr"].chaine ?? ""] } }
            switch r {
            case .aide(let o, let d): #expect(o == c["o"], m); #expect(.array(d.map(\.json)) == (c["dout"].estNul ? [] : c["dout"]), m)
            case .questions(let q): #expect(q.map { [$0.q, $0.propose] } == qs(c["qs"]) && !q.isEmpty, m)
            case .casse: #expect(c["err"] == "casse", m)
            case .dit: #expect(c["o"].estNul && c["qs"].estNul && c["err"] != "casse", m)
            case .protocole: Issue.record(m)
            }
        }
        for c in t("protos") {
            let r = EcrireIA.lireProtocole(s(c["s"])), m = Comment(rawValue: String(s(c["s"]).prefix(70)))
            #expect(EcrireIA.texteProtocole(s(c["s"])) == c["t"].chaine, m)
            switch r {
            case .protocole(let md): #expect(md == c["r"]["md"].chaine, m)
            case .questions(let q): #expect(q.count == c["r"]["qs"].tableau?.count, m)
            case .dit(let d): #expect(c["r"]["md"].estNul && c["r"]["qs"].estNul, m); if let x = c["r"]["dit"].chaine { #expect(d == x, m) }
            default: Issue.record(m)
            }
        }
    }

    @Test func lesValeursEtLaRelecture() {
        let src = s(v["src"]), N = EcrireIA.norme(src), F = Migration.aide(v["fiche"])
        for c in t("normes") { #expect(EcrireIA.norme(s(c["s"])) == c["r"].chaine) }
        for c in t("valeurs") { #expect(EcrireIA.valeurs(s(c["s"])).map(\.v) == c["r"].tableau!.map { s($0["v"]) }, "\(c["s"])") }
        for c in t("dans") { #expect(EcrireIA.portee(s(c["v"]), parNorme: N) == (c["r"] == .bool(true)), "\(c["v"])") }
        #expect(EcrireIA.texte(F) == v["aT"].chaine)
        let a = EcrireIA.valeursAbsentes(F, source: N)
        #expect(a.n == nb(v["absentes"]["n"]))
        #expect(a.absentes.map { [$0.v, $0.ou] } == v["absentes"]["abs"].tableau!.map { [s($0["v"]), s($0["ou"])] })
        for c in t("revues") {
            let r = EcrireIA.lireRevue(s(c["s"]), aide: EcrireIA.texte(F), source: src), d = c["d"]
            #expect((r == nil) == d["rem"].estNul)
            guard let r else { continue }
            #expect(.array(r.remarques.map(\.json)) == d["rem"]); #expect(r.ecartees == nb(d["remEc"]))
        }
    }

    @Test func laFile() {
        for c in t("atrs") {
            let r = EcritureIA.lues(c["a"], maintenant: 1), a = c["r"].tableau!
            #expect(r.count == a.count)
            for (x, y) in zip(r, a) {
                // Ce que la PWA garde, lu par l'app : la même écriture. Et l'app relit ce qu'elle a écrit.
                #expect(x == EcritureIA.lues([y], maintenant: 1).first, "\(y["id"])")
                #expect(x == EcritureIA.lues([x.json], maintenant: 1).first)
                #expect(x.etat.rawValue == y["etat"].chaine && x.titre == (y["titre"].chaine ?? "") && x.consigne == (y["cons"].chaine ?? "") && x.code == (y["ek"].chaine ?? ""))
                #expect(x.erreur == (y["err"].chaine ?? "") && x.source == (y["src"]["txt"].chaine ?? "") && x.bibliotheque == y["dest"]["lib"].chaine)
                #expect(x.questions.count == (y["qs"].tableau?.count ?? 0) && x.tours.count == (y["tours"].tableau?.count ?? 0) && x.protocole?.empreinte == y["srcP"]["h"].chaine)
                #expect(x.remarques?.count == y["rem"].tableau?.count && x.ecartees == Int(y["remEc"].nombre ?? 0))
            }
        }
    }

    private func neuve() -> Bibliotheque { Bibliotheque(dossier: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)) }

    @Test func uneAideEcriteArriveEnBrouillonEtSuitSonProtocole() throws {
        let b = neuve()
        var p = Protocole.vierge(); p.commun.titre = "Anaphylaxie"; p.texte = "# Traiter\nAdrénaline 0,5 mg IM."; b.enregistrer(p); p = b.protocole(p.id)!
        #expect(b.peutEcrireAide(depuis: p) && b.protocolesPourAide.map(\.id) == [p.id])
        var x = EcritureIA(etat: .prete, genre: .aide, le: 1, titre: "T")
        x.texte = #"{"version":4,"fiches":[{"title":"Choc","status":"valid","validatedAt":"2026-01-01","blocks":[{"id":"b1","kind":"do","title":"Gestes","items":["Adrénaline 0,5 mg IM","Remplissage 20 mL/kg"],"next":null}]}]}"#
        x.protocole = Bibliotheque.suivi(p)
        b.poserEcriture(x)
        let r = RevueAide(try #require(b.aideEcrite(x)), source: Bibliotheque.textePourSource(p, chapitre: nil), libelle: "")
        #expect(r.valeurs?.n == 2 && r.valeurs?.absentes.map(\.v) == ["20 mL/kg"])
        #expect(r.bloc("Bloc «\u{a0}Gestes\u{a0}»") == 0 && r.bloc("Titre") == nil)
        #expect(r.lieu("Remplissage 20 mL/kg") == .aide("Bloc «\u{a0}Gestes\u{a0}»") && r.lieu("# Traiter") == .source && r.lieu("absent du texte") == .aucun)
        let relu = Bibliotheque(dossier: b.dossier)
        #expect(relu.ecriture(x.id) == b.ecriture(x.id) && relu.ecriture(x.id)?.texte == x.texte, "la file survit au redémarrage")
        let id = try #require(b.integrerEcriture(x.id)), a = try #require(b.aide(id))
        #expect(a.commun.statut == .brouillon && a.commun.parIA && a.commun.liens == [p.id] && b.ecritures.isEmpty)
        #expect(b.source(de: a)?.change == false)
        // Le protocole change : l'aide le dit, jusqu'à « Marquer comme revue ».
        p.texte += "\nRemplissage 20 mL/kg."; b.enregistrer(p)
        #expect(b.source(de: b.aide(id)!)?.change == true)
        #expect(b.sourcesPourRevoir(b.aide(id)!)?.texte.contains("Remplissage") == true)
        b.suivreSourceActuelle(id)
        #expect(b.source(de: b.aide(id)!)?.change == false)
    }

    @Test func unProtocoleEcritArriveAvecSesPDF() throws {
        let b = neuve()
        var x = EcritureIA(etat: .prete, genre: .protocole, le: 1); x.texte = "# Anaphylaxie\n\n## Traitement\n- Adrénaline\n\n![x](img:1)"
        b.poserEcriture(x)
        let pdf = EcrireIA.Piece(nom: "reco.pdf", mime: "application/pdf", texte: "t", pages: 1, octets: Data("%PDF-1.4 essai".utf8))
        let id = try #require(b.integrerEcriture(x.id, pieces: [pdf, .init(nom: "i.png", mime: "image/png", octets: Data([1]))])), p = try #require(b.protocole(id))
        #expect(p.titre == "Anaphylaxie" && p.texte == "## Traitement\n- Adrénaline" && p.commun.statut == .brouillon && p.commun.parIA)
        #expect(p.commun.documents.map(\.nom) == ["reco.pdf"])
    }
}
