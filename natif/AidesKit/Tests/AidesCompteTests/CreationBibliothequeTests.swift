import Foundation
import Testing
import AidesModele
@testable import AidesCompte

/// Le serveur réduit à ce que touche « Nouvelle bibliothèque » (A2048).
private final class ServeurCreation: Transport, @unchecked Sendable {
    private let verrou = NSLock()
    var peut = true
    var refusDemande: String?
    var creees: [JSON] = [], demandes: [JSON] = [], invitations: [JSON] = []
    var comptes: Set<String> = ["b@exemple.fr"]

    func envoyer(_ r: Requete, a serveur: Serveur) async throws -> Reponse { verrou.withLock { traiter(r) } }

    private func traiter(_ r: Requete) -> Reponse {
        let corps = r.corps.flatMap(JSON.lire) ?? .null
        let rep: (JSON, Int) -> Reponse = { Reponse(statut: $1, corps: $0.ecrire()) }
        switch (r.methode, FauxServeur.decouper(r.chemin).0) {
        case (_, "/auth/v1/verify"):
            return rep(["access_token": "A1", "refresh_token": "R", "expires_in": 3600, "user": ["id": "u1", "email": "v@exemple.fr"]], 200)
        case ("POST", "/rest/v1/rpc/can_create_library"): return rep(.bool(peut), 200)
        case ("POST", "/rest/v1/rpc/my_library_requests"): return rep(.array(demandes), 200)
        case ("POST", "/rest/v1/rpc/request_library"):
            if let m = refusDemande { return rep(["message": .string(m)], 400) }
            demandes.append(["id": "d1", "name": corps["p_name"], "status": "pending", "invitees": .number(Double(corps["p_invitees"].tableau?.count ?? 0))])
            return rep("d1", 200)
        case ("POST", "/rest/v1/rpc/cancel_library_request"): demandes = []; return Reponse(statut: 204, corps: Data())
        case ("POST", "/rest/v1/libraries"): creees += corps.tableau ?? []; return Reponse(statut: 201, corps: Data())
        case ("POST", "/rest/v1/rpc/invite_member"):
            invitations.append(corps)
            return rep(comptes.contains(corps["p_email"].chaine ?? "") ? "ok" : "not_found", 200)
        default: return rep(["message": "?"], 404)
        }
    }
}

@Suite("Nouvelle bibliothèque (A2048)") @MainActor struct CreationBibliothequeTests {
    private func creation(_ s: ServeurCreation) async throws -> CreationBibliotheque {
        let k = Compte(transport: s, coffre: CoffreMemoire())
        try await k.verifierCode("v@exemple.fr", "12345678")
        let c = CreationBibliotheque(compte: k)
        await c.charger()
        return c
    }

    @Test func lesAdressesDUnChamp() {
        #expect(CreationBibliotheque.adresses(" A@x.fr, b@y.fr;a@x.fr  pas-une-adresse @z.fr c@z c@z. ") == ["a@x.fr", "b@y.fr"])
        #expect(CreationBibliotheque.adresses("").isEmpty)
    }

    @Test func creerPuisInviterEtDireQuiManque() async throws {
        let s = ServeurCreation(), c = try await creation(s)
        #expect(c.peutCreer == true)
        guard case .creee(let id, let non) = await c.creer("  Équipe déchocage ", invites: ["b@exemple.fr", "x@exemple.fr"], role: "viewer") else {
            Issue.record("pas créée"); return
        }
        #expect(id.hasPrefix("lib-equipe-dechocage-"))
        #expect(non == ["x@exemple.fr"])
        #expect(s.creees.first?["name"].chaine == "Équipe déchocage")
        #expect(s.invitations.allSatisfy { $0["p_library"].chaine == id && $0["p_role"].chaine == "viewer" })
        #expect(await c.creer("   ", invites: [], role: "editor") == .refus("Donnez un nom à la bibliothèque."))
        #expect(s.creees.count == 1)
    }

    @Test func sansLeDroitUneDemandeQuiSAnnule() async throws {
        let s = ServeurCreation(); s.peut = false
        let c = try await creation(s)
        #expect(c.peutCreer == false)
        #expect(await c.creer("Régulation, nuit", invites: ["b@exemple.fr"], role: "editor") == .demandee)
        #expect(s.creees.isEmpty)
        #expect(c.demandes.map(\.nom) == ["Régulation, nuit"])
        #expect(c.demandes.first?.invites == 1)
        #expect(await c.annuler(c.demandes[0]))
        #expect(c.demandes.isEmpty)
    }

    @Test func lesRefusDuServeurEnClair() async throws {
        let s = ServeurCreation(); s.peut = false; s.refusDemande = "too_many"
        let c = try await creation(s)
        guard case .refus(let m) = await c.creer("A", invites: [], role: "editor") else { Issue.record("accepté"); return }
        #expect(m.hasPrefix("Trois demandes"))
        s.refusDemande = "can_create"
        _ = await c.creer("A", invites: [], role: "editor")
        #expect(c.peutCreer == true)
    }
}
