import Foundation
import Observation
import AidesModele
import AidesBibliotheque

/// Une demande de bibliothèque que J'AI faite (`my_library_requests`, A479).
public struct MaDemande: Sendable, Hashable, Identifiable {
    public var id: String
    public var nom: String
    public var refusee: Bool
    public var invites: Int

    static func lue(_ j: JSON) -> MaDemande? {
        guard let id = j["id"].chaine, GardeFous.idSur(id), let s = j["status"].chaine, s == "pending" || s == "rejected" else { return nil }
        return MaDemande(id: id, nom: GardeFous.texte(j["name"].chaine ?? "", max: 60), refusee: s == "rejected", invites: Int(j["invitees"].nombre ?? 0))
    }
}

/// « Nouvelle bibliothèque » (A2048, la fenêtre `renderNewLib` de la PWA : A477-A479, A1081). Qui en a le droit la crée et
/// invite aussitôt ; les autres envoient une demande que l'administrateur tranche. Le serveur est l'autorité
/// (`can_create_library`, RLS) : le droit lu ici ne sert qu'à choisir les mots.
@MainActor
@Observable
public final class CreationBibliotheque {
    /// nil : pas encore lu.
    public private(set) var peutCreer: Bool?
    public private(set) var demandes: [MaDemande] = []
    @ObservationIgnored let compte: Compte

    public init(compte: Compte) { self.compte = compte }

    public enum Issue: Sendable, Equatable { case creee(id: String, nonInvites: [String]), demandee, refus(String) }

    public func charger() async {
        guard compte.connecte else { peutCreer = nil; demandes = []; return }
        if let r = try? await compte.rpc("can_create_library") { peutCreer = r == .bool(true) }
        if let t = (try? await compte.rpc("my_library_requests"))?.tableau { demandes = t.compactMap(MaDemande.lue) }
    }

    /// `emailsIn` : les adresses d'un champ, séparées par une virgule, un point-virgule ou une espace, sans doublon, vingt au plus.
    public nonisolated static func adresses(_ s: String) -> [String] {
        var vu = Set<String>()
        return Array(s.lowercased().split { $0 == "," || $0 == ";" || $0.isWhitespace }.map(String.init).filter { e in
            let p = e.split(separator: "@", omittingEmptySubsequences: false)
            guard e.count <= 254, p.count == 2, !p[0].isEmpty, let point = p[1].firstIndex(of: "."), point > p[1].startIndex,
                  p[1].last != "." else { return false }
            return vu.insert(e).inserted
        }.prefix(20))
    }

    /// Un nom en clair dans l'identifiant, puis quatre caractères tirés au sort : `lib-equipe-dechocage-x3k9`.
    nonisolated static func identifiant(_ nom: String) -> String {
        var s = String(Echange.slug(nom).prefix(32))
        if s.isEmpty { s = "x" }
        return "lib-\(s)-" + String((0..<4).map { _ in "abcdefghijklmnopqrstuvwxyz0123456789".randomElement()! })
    }

    public func creer(_ brut: String, invites: [String], role: String) async -> Issue {
        let nom = String(brut.trimmingCharacters(in: .whitespacesAndNewlines).prefix(60))
        guard !nom.isEmpty else { return .refus("Donnez un nom à la bibliothèque.") }
        let r = GestionBibliotheque.roles.contains(role) ? role : "editor"
        guard peutCreer == true else {
            do { _ = try await compte.rpc("request_library", ["p_name": .string(nom), "p_invitees": .array(invites.map(JSON.string)), "p_role": .string(r)]) }
            catch {
                let m = (error as? ErreurServeur)?.message ?? ""
                if m.contains("can_create") {
                    // Le droit est arrivé entre-temps : la même feuille crée désormais.
                    peutCreer = true
                    return .refus("Vous pouvez maintenant créer une bibliothèque vous-même : touchez « Créer la bibliothèque ».")
                }
                if m.contains("too_many") { return .refus("Trois demandes sont déjà en attente : attendez une réponse, ou annulez-en une.") }
                return .refus("Envoi impossible : " + ProblemeSynchro.de(error, etape: "bibliothèque").titre)
            }
            await charger()
            return .demandee
        }
        let id = Self.identifiant(nom)
        do { _ = try await compte.rest("POST", "/rest/v1/libraries", .array([["id": .string(id), "name": .string(nom)]]), entetes: ["Prefer": "return=minimal"]) }
        catch { return .refus("Création impossible : " + ProblemeSynchro.de(error, etape: "bibliothèque").titre) }
        // Une adresse refusée ne défait pas la bibliothèque : elle est créée, et l'app dit qui n'a pas été invité.
        var non: [String] = []
        for e in invites {
            let rep = try? await compte.rpc("invite_member", ["p_library": .string(id), "p_email": .string(e), "p_role": .string(r)])
            if rep?.chaine != "ok" { non.append(e) }
        }
        return .creee(id: id, nonInvites: non)
    }

    /// Annuler une demande en attente, ou effacer une demande refusée. Rend faux si le serveur n'a pas répondu.
    public func annuler(_ d: MaDemande) async -> Bool {
        do { _ = try await compte.rpc("cancel_library_request", ["p_id": .string(d.id)]) } catch { return false }
        demandes.removeAll { $0.id == d.id }
        return true
    }
}
