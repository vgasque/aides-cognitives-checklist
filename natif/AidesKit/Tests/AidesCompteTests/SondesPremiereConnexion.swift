import Foundation
import Testing
@testable import AidesModele
@testable import AidesBibliotheque
@testable import AidesCompte

/// LE PREMIER JOUR D'UN COMPTE DE L'APP WEB (A2098) : l'app native qui s'y connecte n'écrit RIEN sur le serveur, et ce qu'elle
/// modifie ensuite garde tout ce que la PWA y avait mis.
@MainActor @Suite("Sondes · première connexion") struct SondesPremiereConnexion {
    nonisolated static let fichier = ProcessInfo.processInfo.environment["VECTEURS_HASARD"]

    /// Les éléments que la PWA a normalisés (`migrate`), rangés comme ses lignes du serveur.
    static func remplir(_ s: FauxServeur, _ cas: [JSON], n: Int) {
        var k = 0, vusA = 0, vusP = 0
        for x in cas {
            guard let c = x.tableau, c.count > 2, let op = c[0].chaine, op == "migrer" || op == "migrerP", var d = c[2].objet, d["id"] != nil else { continue }
            if op == "migrer" { vusA += 1; if vusA > n { continue } } else { vusP += 1; if vusP > n { continue } }
            k += 1
            let id = "e\(k)"
            d["id"] = JSON.string(id); d["dirty"] = nil
            // Données abîmées exprès dans le tirage : la PWA et l'app ne les écrivent pas pareil, un vrai compte n'en a pas.
            if d["videos"]?.tableau?.contains(where: { $0["mime"].chaine?.hasPrefix("video/") != true }) == true { d["videos"] = [] }
            if d["blocks"]?.tableau?.contains(where: { $0.objet == nil }) == true { continue }
            let lib: JSON = k % 3 == 0 ? "libA" : .null
            let t = 1_700_000_000_000 + Double(k) * 1000
            let suppr = k % 11 == 0
            d["updatedAt"] = JSON.number(t); d["library"] = lib; d["deletedAt"] = suppr ? JSON.number(t) : JSON.null
            s.tables[op == "migrer" ? "cognitive_aids" : "protocols"]![id] = ["id": .string(id), "owner": .string(k % 3 == 0 ? "u2" : "u1"), "library_id": lib,
                "data": .object(d), "updated_at": .string(Horodatage.iso(t)), "deleted_at": suppr ? .string(Horodatage.iso(Date.now.timeIntervalSince1970 * 1000 - 86_400_000)) : .null]
        }
    }

    @Test(.enabled(if: fichier != nil), arguments: ["editor", "viewer"]) func rienNEstEcritEtRienNeSePerd(role: String) async throws {
        let cas = try #require(JSON.lire(Data(contentsOf: URL(fileURLWithPath: Self.fichier!)))?.tableau)
        let s = FauxServeur(); s.membres = ["libA"]; s.role = role
        Self.remplir(s, cas, n: 400)
        s.tables["category_sets"]!["personal:u1"] = ["scope_key": "personal:u1", "owner": "u1", "library_id": .null, "updated_at": "2026-12-01T10:00:00.000Z",
            "data": ["categories": [["id": "cat_1", "name": "Cardio", "color": "#c1121f", "order": 1]], "pins": ["e1", "e2"], "autre": ["a": 1], "colls": [["id": "co1", "name": "Garde", "ids": ["e1"]]], "deleted": [], "catDeleted": []]]
        s.tables["category_sets"]!["lib:libA"] = ["scope_key": "lib:libA", "owner": "u2", "library_id": "libA", "updated_at": "2026-12-01T10:00:00.000Z",
            "data": ["categories": [], "deleted": []]]
        s.tables["user_state"]!["u1:veille"] = ["k": "veille", "data": ["on": true], "updated_at": "2026-12-01T10:00:00.000Z"]
        s.tables["aid_notes"]!["e1"] = ["fiche_id": "e1", "text": "ma note", "updated_at": "2026-12-01T10:00:00.000Z"]
        let avant = s.tables
        let k = Compte(transport: s, coffre: CoffreMemoire())
        try await k.verifierCode("v@exemple.fr", "12345678")
        let b = Bibliotheque(dossier: dossierNeuf()), sy = Synchronisation(compte: k, bibliotheque: b)
        await sy.passer(); await sy.passer()
        #expect(sy.etat == .ok)
        let ecrits = s.appels.filter { ($0.hasPrefix("POST") || $0.hasPrefix("PATCH") || $0.hasPrefix("DELETE")) && !$0.contains("/rpc/") && !$0.contains("/auth/") && !$0.contains("/list/") }
        #expect(ecrits.filter { !$0.contains("/storage/") }.isEmpty, "\(ecrits.prefix(8))")
        for (t, r) in avant { for (id, l) in r where s.tables[t]![id] != l { Issue.record("\(t) \(id) a changé") } }
        guard role == "editor" else { return }
        // Un mot changé dans chacun : tout le reste revient tel que la PWA l'avait écrit.
        for a in b.aides where a.commun.supprimeLe == nil { var x = a; x.commun.titre = "NEUF"; x.commun.modifieLe = Bibliotheque.maintenant; b.enregistrer(x) }
        for p in b.protocoles where p.commun.supprimeLe == nil { var x = p; x.commun.titre = "NEUF"; b.enregistrer(x) }
        await sy.passer()
        #expect(sy.etat == .ok)
        var ecarts: [String: (Int, String)] = [:]
        for t in ["cognitive_aids", "protocols"] {
            for (id, l) in avant[t]! where l["deleted_at"] == .null {
                let v = l["data"].objet!, n = s.tables[t]![id]!["data"].objet!
                #expect(n["title"] == "NEUF")
                for c in Set(v.keys).union(n.keys) where !["title", "updatedAt", "updatedBy", "ownerId", "images"].contains(c) && (v[c] ?? .null) != (n[c] ?? .null) {
                    let e = ecarts["\(t).\(c)"]
                    ecarts["\(t).\(c)"] = ((e?.0 ?? 0) + 1, e?.1 ?? "\(id): \(String(decoding: (v[c] ?? .null).ecrire(), as: UTF8.self).prefix(700))\n   → \(String(decoding: (n[c] ?? .null).ecrire(), as: UTF8.self).prefix(700))")
                }
            }
        }
        for (c, e) in ecarts.sorted(by: { $0.key < $1.key }) { print("ECART", c, e.0, e.1) }
        #expect(ecarts.isEmpty)
    }
}
