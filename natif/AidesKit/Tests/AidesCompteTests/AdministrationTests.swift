import Foundation
import Testing
import AidesModele
@testable import AidesCompte

/// Un faux serveur d'administration : les RPC d'`admLoad` et des gestes d'`admBind`, rien d'autre.
final class FauxAdmin: Transport, @unchecked Sendable {
    private let verrou = NSLock()
    var comptes: [JSON] = [
        ["user_id": "a1", "email": "chef@exemple.fr", "status": "approved", "is_admin": true, "can_create": true, "libraries": 2, "created_at": "2026-01-01"],
        ["user_id": "p2", "email": "neuf@exemple.fr", "status": "pending", "is_admin": false, "can_create": false, "libraries": 0, "created_at": "2026-12-02"],
        ["user_id": "p1", "email": "ancien@exemple.fr", "status": "pending", "is_admin": false, "can_create": false, "libraries": 0, "created_at": "2026-11-30"],
        ["user_id": "bad id!", "email": "x", "status": "approved"],
    ]
    var demandes: [JSON] = [["id": "d1", "email": "neuf@exemple.fr", "name": "SMUR", "invitees": ["a@b.fr", "c@d.fr"], "role": "editor", "created_at": "2026-12-01"]]
    var validation = true
    var refusStatut = false
    var appels: [String] = []

    func envoyer(_ r: Requete, a serveur: Serveur) async throws -> Reponse { verrou.withLock { traiter(r) } }

    private func traiter(_ r: Requete) -> Reponse {
        let corps = r.corps.flatMap(JSON.lire) ?? .null
        func rep(_ j: JSON, _ s: Int = 200) -> Reponse { Reponse(statut: s, corps: j.ecrire()) }
        if r.chemin.hasPrefix("/auth/v1/verify") {
            return rep(["access_token": "J", "refresh_token": "R", "expires_in": 3600, "user": ["id": "a1", "email": "chef@exemple.fr"]])
        }
        guard r.chemin.hasPrefix("/rest/v1/rpc/") else { return rep([]) }
        let n = String(r.chemin.dropFirst(13)); appels.append(n)
        switch n {
        case "list_accounts": return rep(.array(comptes))
        case "list_library_requests": return rep(.array(demandes))
        case "list_all_libraries": return rep([["id": "L1", "name": "Urgences", "creator": "chef@exemple.fr", "members": 3, "admins": 1, "aids": 4, "protocols": 2]])
        case "get_approval_required": return rep(.bool(validation))
        case "get_instance_stats":
            return rep(["users": 3, "pending": 2, "libraries": 1, "fiches_perso": 2, "fiches_shared": 4, "protocols": 2,
                        "storage_bytes": 1000, "attachments_bytes": 900, "images_bytes": 300, "videos_bytes": 5000])
        case "set_user_status":
            if refusStatut { return rep(["message": "not allowed"], 400) }
            let id = corps["p_user"].chaine, st = corps["p_status"]
            comptes = comptes.map { c in
                guard c["user_id"].chaine == id, var o = c.objet else { return c }
                o["status"] = st; return .object(o)
            }
            return rep(.null)
        case "decide_library_request":
            demandes.removeAll { $0["id"].chaine == corps["p_id"].chaine }
            return rep(corps["p_ok"] == .bool(true) ? ["status": "created", "not_invited": 1] : ["status": "rejected"])
        case "set_approval_required": validation = corps["p_value"] == .bool(true); return rep(.null)
        default: return rep(.null)
        }
    }
}

@MainActor
struct AdministrationTests {
    func pret() async throws -> (FauxAdmin, Administration) {
        let s = FauxAdmin(), k = Compte(transport: s, coffre: CoffreMemoire())
        try await k.verifierCode("chef@exemple.fr", "12345678")
        let a = Administration(compte: k)
        await a.charger()
        return (s, a)
    }

    @Test func laFileDitLesPlusAnciennesDabordEtEcarteLesIdsDouteux() async throws {
        let (_, a) = try await pret()
        #expect(a.comptes?.count == 3, "l'id douteux est écarté")
        #expect(a.aExaminer.map(\.id) == ["p1", "p2"])
        #expect(a.demandes?.first?.invites == 2)
        #expect(a.comptes?.first { $0.id == "a1" }?.categorie(validationExigee: true) == .administrateur)
    }

    @Test func lEtatDetailleLesFichiersSansDepasserLeTotal() async throws {
        let (_, a) = try await pret()
        let e = try #require(a.etat)
        #expect(e.aides == 6 && e.images == 300 && e.videos == 600 && e.pdf == 0 && e.total == 1900)
    }

    @Test func approuverRelitEtSansValidationLaFileSeVide() async throws {
        let (s, a) = try await pret()
        let c = try #require(a.aExaminer.first)
        #expect(await a.poserStatut(c, "approved") == .fait("Compte approuvé."))
        #expect(a.aExaminer.map(\.id) == ["p2"])
        #expect(await a.poserValidation(false) == .fait("Les nouveaux comptes sont acceptés sans validation."))
        #expect(a.aExaminer.isEmpty && !s.validation)
        #expect(a.comptes?.first { $0.id == "p2" }?.categorie(validationExigee: false) == .approuve)
    }

    @Test func unRefusDuServeurSeDitEtRienNeChange() async throws {
        let (s, a) = try await pret()
        s.refusStatut = true
        let c = try #require(a.aExaminer.first)
        guard case .refus = await a.poserStatut(c, "approved") else { Issue.record("refus attendu"); return }
        #expect(a.aExaminer.count == 2)
        #expect(await a.poserStatut(c, "admin") == .refus("Statut inconnu."), "aucun autre statut ne part")
    }

    @Test func creerUneBibliothequeDitLesInvitesNonAjoutes() async throws {
        let (_, a) = try await pret()
        let d = try #require(a.demandes?.first)
        #expect(await a.decider(d, creer: true) == .fait("Bibliothèque créée · 1 invité non ajouté (compte absent ou en attente)."))
        #expect(a.demandes?.isEmpty == true)
    }
}
