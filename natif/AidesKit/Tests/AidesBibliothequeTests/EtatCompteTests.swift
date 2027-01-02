import Foundation
import Testing
import AidesModele
@testable import AidesBibliotheque

/// Les exemples du format commun, les mêmes que pour la PWA (`docs/formats/etat-compte.json`).
struct EtatCompteTests {
    static let J: JSON = {
        let u = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appending(path: "../../../../docs/formats/etat-compte.json")
        return JSON.lire(try! Data(contentsOf: u))!
    }()
    private func vrai(_ v: JSON) -> JSON? { v.estNul ? JSON?.none : .some(v) }
    private func attendu(_ e: JSON, _ f: EtatCompte.Fusion, _ envoi: JSON) {
        let a = e["attendu"], nom = e["nom"].chaine ?? ""
        #expect(f.v == a["v"], "\(nom) : v"); #expect(f.change == (a["change"] == .bool(true)), "\(nom) : change")
        #expect(f.pousse == (a["pousse"] == .bool(true)), "\(nom) : pousse")
        if f.pousse { #expect(envoi == a["envoi"], "\(nom) : envoi") }
    }
    private func max(_ e: JSON) -> Int { e["max"].nombre.map { Int($0) } ?? EtatCompte.max }

    @Test func longueurs() {
        let L = Self.J["longueur"].tableau ?? []
        #expect(!L.isEmpty)
        for e in L { #expect(Double(EtatCompte.longueur(e["valeur"])) == e["attendu"].nombre, "\(e["nom"].chaine ?? "")") }
    }
    @Test func lectures() {
        let L = Self.J["lec"].tableau ?? []
        #expect(L.count >= 6)
        for e in L { let f = EtatCompte.lectures(vrai(e["ici"]), vrai(e["compte"]), max: max(e)); attendu(e, f, EtatCompte.lecturesAEnvoyer(f.v, max: max(e))) }
    }
    @Test func revision() {
        let L = Self.J["appr"].tableau ?? []
        #expect(L.count >= 12)
        for e in L { let f = EtatCompte.revisions(vrai(e["ici"]), vrai(e["compte"]), semaine: e["semaine"].chaine, max: max(e)); attendu(e, f, EtatCompte.revisionAEnvoyer(f.v, max: max(e))) }
    }
    @Test func textes() {
        let L = Self.J["textes"].tableau ?? []
        #expect(L.count >= 12)
        for e in L { #expect(EtatCompte.texte(vrai(e["ici"]), vrai(e["compte"]), mien: e["mien"] == .bool(true)).rawValue == e["attendu"].chaine, "\(e["nom"].chaine ?? "")") }
    }
    /// Le rang des semaines suit le calendrier : 2026 a 53 semaines, la suivante est la première de 2027.
    @Test func semaines() {
        #expect(EtatCompte.rang("2027-1") == EtatCompte.rang("2026-53") + 1)
        #expect(EtatCompte.rang("2026-1") == EtatCompte.rang("2025-52") + 1)
        #expect(EtatCompte.rang("2021-01") == EtatCompte.rang("2020-53") + 1)
        #expect(EtatCompte.rang("") == -1); #expect(EtatCompte.rang("2026-123") == -1)
    }
}
