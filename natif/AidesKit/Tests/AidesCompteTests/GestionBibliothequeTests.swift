import Foundation
import Testing
import AidesModele
@testable import AidesCompte

/// Un serveur réduit à ce que touche « Gérer la bibliothèque » (A2028).
final class ServeurBib: Transport, @unchecked Sendable {
    private let verrou = NSLock()
    var membres: [JSON] = [
        ["user_id": "u1", "email": "v@exemple.fr", "role": "admin", "pending": false],
        ["user_id": "u2", "email": "b@exemple.fr", "role": "editor", "pending": false],
        ["user_id": "u3", "email": "c@exemple.fr", "role": "viewer", "pending": true],
    ]
    var nom = "SMUR"
    var aiOk: JSON = true
    var appels: [String] = []
    var reponseQuitter: JSON = "ok"
    var supprimeLignes = 1
    var dernierAdmin = false
    var comptes: Set<String> = ["d@exemple.fr"]
    /// La RLS écarte toute écriture : 200, aucune ligne.
    var ecarte = false

    func envoyer(_ r: Requete, a serveur: Serveur) async throws -> Reponse { verrou.withLock { traiter(r) } }

    private func traiter(_ r: Requete) -> Reponse {
        appels.append(r.methode + " " + r.chemin)
        let corps = r.corps.flatMap(JSON.lire) ?? .null
        let rep: (JSON, Int) -> Reponse = { Reponse(statut: $1, corps: $0.ecrire()) }
        let (chemin, q) = FauxServeur.decouper(r.chemin)
        switch (r.methode, chemin) {
        case (_, "/auth/v1/verify"):
            return rep(["access_token": "A1", "refresh_token": "R", "expires_in": 3600, "user": ["id": "u1", "email": "v@exemple.fr"]], 200)
        case ("POST", "/rest/v1/rpc/list_members"): return rep(.array(membres), 200)
        case ("POST", "/rest/v1/rpc/invite_member"):
            let e = corps["p_email"].chaine ?? ""
            guard comptes.contains(e) else { return rep("not_found", 200) }
            membres.append(["user_id": "u9", "email": .string(e), "role": corps["p_role"], "pending": true])
            return rep("ok", 200)
        case ("POST", "/rest/v1/rpc/leave_library"): return rep(reponseQuitter, 200)
        case ("GET", "/rest/v1/libraries"): return rep(aiOk == .null ? .array([[:]]) : .array([["ai_ok": aiOk]]), 200)
        case ("PATCH", "/rest/v1/libraries") where ecarte, ("PATCH", "/rest/v1/memberships") where ecarte, ("DELETE", "/rest/v1/memberships") where ecarte:
            return rep(.array([]), 200)
        case ("PATCH", "/rest/v1/libraries"):
            if let n = corps["name"].chaine { nom = n }
            if case .bool = corps["ai_ok"] { aiOk = corps["ai_ok"] }
            return rep(.array([["id": "lib1"]]), 200)
        case ("DELETE", "/rest/v1/libraries"): return rep(.array(Array(repeating: ["id": "lib1"], count: supprimeLignes)), 200)
        case ("PATCH", "/rest/v1/memberships"):
            if dernierAdmin { return rep(["message": "last_admin"], 400) }
            let u = String((q["user_id"] ?? "").dropFirst(3))
            membres = membres.map { $0["user_id"].chaine == u ? JSON.object(($0.objet ?? [:]).merging(["role": corps["role"]]) { $1 }) : $0 }
            return rep(.array([["user_id": .string(u)]]), 200)
        case ("DELETE", "/rest/v1/memberships"):
            let u = String((q["user_id"] ?? "").dropFirst(3))
            membres.removeAll { $0["user_id"].chaine == u }
            return rep(.array([["user_id": .string(u)]]), 200)
        default: return rep(["message": "?"], 404)
        }
    }
}

@Suite("Gérer la bibliothèque (A2028)") @MainActor struct GestionBibliothequeTests {
    func gestion(_ s: ServeurBib) async throws -> GestionBibliotheque {
        let k = Compte(transport: s, coffre: CoffreMemoire())
        try await k.verifierCode("v@exemple.fr", "12345678")
        let g = GestionBibliotheque(compte: k, id: "lib1", nom: "SMUR")
        await g.charger()
        return g
    }

    @Test func lesMembresPuisLesInvites() async throws {
        let g = try await gestion(ServeurBib())
        #expect(g.acceptes.map(\.email) == ["v@exemple.fr", "b@exemple.fr"])
        #expect(g.invites.map(\.email) == ["c@exemple.fr"])
        #expect(!g.seulMembre)
        #expect(g.iaPermise == true)
        #expect(g.acceptes.first?.initiales == "V@")
    }

    @Test func unServeurSansLaColonneNeMontrePasLIA() async throws {
        let s = ServeurBib(); s.aiOk = .null
        #expect(try await gestion(s).iaPermise == nil)
    }

    @Test func leNomVideEstRefuseEtLeNomEnVigueurGarde() async throws {
        let s = ServeurBib(); let g = try await gestion(s)
        #expect(await g.renommer("   ") == .refus("Le nom ne peut pas être vide : « SMUR » est gardé."))
        #expect(await g.renommer("SMUR") == nil)
        #expect(!s.appels.contains { $0.hasPrefix("PATCH") })
        #expect(await g.renommer(" SMUR Nord ") == .fait("✓ Nom enregistré."))
        #expect(s.nom == "SMUR Nord" && g.nom == "SMUR Nord")
    }

    @Test func inviterUneAdresseSansCompteLeDit() async throws {
        let s = ServeurBib(); let g = try await gestion(s)
        if case .refus(let m) = await g.inviter("pasun-mail", role: "editor") { #expect(m == "Saisissez un e-mail valide.") } else { Issue.record("refus attendu") }
        if case .refus(let m) = await g.inviter("x@exemple.fr", role: "editor") { #expect(m.hasPrefix("Aucun compte validé")) } else { Issue.record("refus attendu") }
        if case .fait = await g.inviter("d@exemple.fr", role: "viewer") {} else { Issue.record("invitation attendue") }
        #expect(g.invites.map(\.email).contains("d@exemple.fr"))
    }

    @Test func leDernierAdministrateurEstDitEnClair() async throws {
        let s = ServeurBib(); s.dernierAdmin = true; let g = try await gestion(s)
        guard case .refus(let m) = await g.poserRole(g.acceptes[0], "viewer") else { Issue.record("refus attendu"); return }
        #expect(m.contains("au moins un administrateur"))
    }

    @Test func roleEtRetrait() async throws {
        let s = ServeurBib(); let g = try await gestion(s)
        _ = await g.poserRole(g.acceptes[1], "admin")
        #expect(g.acceptes[1].role == "admin")
        _ = await g.retirer(g.invites[0])
        #expect(g.invites.isEmpty)
    }

    @Test func quitterSeulMembreOuDernierAdmin() async throws {
        let s = ServeurBib(); s.reponseQuitter = "last_member"; let g = try await gestion(s)
        guard case .refus(let m) = await g.quitter() else { Issue.record("refus attendu"); return }
        #expect(m.hasPrefix("Vous êtes le seul membre"))
        s.reponseQuitter = "last_admin"
        guard case .refus(let m2) = await g.quitter() else { Issue.record("refus attendu"); return }
        #expect(m2.hasPrefix("Vous êtes le seul administrateur"))
        s.reponseQuitter = "ok"
        #expect(await g.quitter() == .fait("Vous avez quitté « SMUR »."))
    }

    /// A720 : un DELETE écarté par la RLS répond 200 sans ligne — la suppression n'est pas annoncée.
    @Test func uneSuppressionEcarteeNEstPasAnnoncee() async throws {
        let s = ServeurBib(); s.supprimeLignes = 0; let g = try await gestion(s)
        #expect(await g.supprimer() == .refus("⚠ Suppression non faite : la bibliothèque et son contenu sont intacts."))
        s.supprimeLignes = 1
        #expect(await g.supprimer() == .fait("Bibliothèque supprimée."))
    }

    /// Relecture 813f41b : une écriture écartée par la RLS (200 sans ligne) n'est jamais annoncée faite.
    @Test func uneEcritureEcarteeNEstPasAnnoncee() async throws {
        let s = ServeurBib(); let g = try await gestion(s); s.ecarte = true
        guard case .refus = await g.poserIA(false) else { Issue.record("l'IA annoncée fermée à tort"); return }
        #expect(g.iaPermise == true)
        guard case .refus = await g.renommer("Autre") else { Issue.record("renommage annoncé à tort"); return }
        #expect(g.nom == "SMUR")
        guard case .refus = await g.poserRole(g.acceptes[1], "admin") else { Issue.record("rôle annoncé à tort"); return }
        guard case .refus = await g.retirer(g.invites[0]) else { Issue.record("retrait annoncé à tort"); return }
    }

    @Test func fermerALIA() async throws {
        let s = ServeurBib(); let g = try await gestion(s)
        _ = await g.poserIA(false)
        #expect(s.aiOk == .bool(false) && g.iaPermise == false)
    }
}
