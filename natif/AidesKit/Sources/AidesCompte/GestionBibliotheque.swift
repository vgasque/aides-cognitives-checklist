import Foundation
import Observation
import AidesModele

/// « Gérer la bibliothèque » (A2028, la fenêtre `membersModal` de la PWA : `renderMembers`, A1017-A1021, A718, A720, A899) :
/// le nom enregistré sur place, les membres puis les invités, chacun avec son rôle, l'invitation par adresse, l'IA,
/// « Quitter », la suppression. Tout passe par les mêmes appels que la PWA ; le serveur est l'autorité (RLS,
/// `last_admin`, `last_member`) : un refus se dit, rien n'est supposé fait.
public struct MembreBibliotheque: Sendable, Hashable, Identifiable {
    public var id: String          // `user_id`
    public var email: String
    public var role: String        // viewer · editor · admin
    public var enAttente: Bool     // `pending` : invité, pas encore membre

    /// `emailIni` : les deux premières lettres de l'adresse.
    public var initiales: String {
        let s = String(email.trimmingCharacters(in: .whitespaces).prefix(2)).uppercased()
        return s.isEmpty ? "?" : s
    }

    static func lu(_ j: JSON) -> MembreBibliotheque? {
        guard let id = j["user_id"].chaine, GardeFous.idSur(id) else { return nil }
        let r = j["role"].chaine ?? "viewer"
        return MembreBibliotheque(id: id, email: String((j["email"].chaine ?? "").prefix(200)),
                                  role: GestionBibliotheque.roles.contains(r) ? r : "viewer", enAttente: j["pending"] == .bool(true))
    }
}

@MainActor
@Observable
public final class GestionBibliotheque {
    public nonisolated static let roles = ["viewer", "editor", "admin"]
    /// `ROLE_FR`.
    public nonisolated static func nomDuRole(_ r: String) -> String { ["viewer": "Lecteur", "editor": "Éditeur", "admin": "Admin"][r] ?? r }

    public let id: String
    public private(set) var nom: String
    /// nil : pas encore lu ; une liste vide : rien (le serveur ne liste qu'à un administrateur).
    public private(set) var membres: [MembreBibliotheque]?
    public private(set) var erreur: String?
    /// `ai_ok` ; nil : serveur antérieur (la colonne manque), le réglage ne s'affiche pas.
    public private(set) var iaPermise: Bool?
    @ObservationIgnored let compte: Compte

    public init(compte: Compte, id: String, nom: String) { self.compte = compte; self.id = id; self.nom = nom }

    public var acceptes: [MembreBibliotheque] { (membres ?? []).filter { !$0.enAttente } }
    public var invites: [MembreBibliotheque] { (membres ?? []).filter(\.enAttente) }
    /// A718 : personne d'autre n'a accepté d'en être — la quitter la laisserait sans personne.
    public var seulMembre: Bool { acceptes.count <= 1 }
    public var moi: String? { compte.session?.utilisateur }

    private var cle: String { id.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? id }

    public func charger() async {
        erreur = nil
        do {
            let r = try await compte.rpc("list_members", ["p_library": .string(id)])
            guard let t = r?.tableau else { erreur = "Erreur de chargement des membres."; return }
            membres = t.compactMap(MembreBibliotheque.lu)
        } catch { erreur = "Erreur de chargement des membres." }
        if let r = try? await compte.rest("GET", "/rest/v1/libraries?select=ai_ok&id=eq." + cle).json,
           case .bool(let b)? = r.tableau?.first?["ai_ok"] { iaPermise = b } else { iaPermise = nil }
    }

    public enum Issue: Sendable, Equatable { case fait(String), refus(String) }

    /// Écrire et relire ce qui a changé : une ligne que la RLS écarte (un administrateur rétrogradé entre-temps) répond 200
    /// sans erreur et sans ligne — on ne l'annonce pas comme faite (comme A720).
    private func ecrire(_ methode: String, _ chemin: String, _ corps: JSON? = nil) async throws -> Bool {
        let r = try await compte.rest(methode, chemin, corps, entetes: ["Prefer": "return=representation"]).json
        return !(r?.tableau ?? []).isEmpty
    }
    static let ecarte = "vous n’en avez peut-être plus le droit. Rien n’a changé."

    /// `memErr` : les deux refus du serveur dits en clair.
    static func dit(_ e: Error) -> String {
        let m = (e as? ErreurServeur)?.message ?? String(describing: e)
        if m.contains("last_admin") { return "il faut au moins un administrateur dans la bibliothèque — nommez-en un autre d’abord." }
        if m.contains("last_member") { return "c’est son seul membre — une bibliothèque ne reste jamais sans personne. Supprimez-la plutôt." }
        return ProblemeSynchro.de(e, etape: "bibliothèque").titre
    }

    /// `libNameSave` (A1018) : un nom vide ne s'enregistre pas, le nom en vigueur est gardé et dit.
    public func renommer(_ brut: String) async -> Issue? {
        let n = String(brut.trimmingCharacters(in: .whitespacesAndNewlines).prefix(60))
        if n == nom { return nil }
        if n.isEmpty { return .refus("Le nom ne peut pas être vide : « \(nom) » est gardé.") }
        do { guard try await ecrire("PATCH", "/rest/v1/libraries?id=eq." + cle, ["name": .string(n)]) else { return .refus("Renommage non fait : " + Self.ecarte) } }
        catch { return .refus("Renommage impossible : " + Self.dit(error)) }
        nom = n
        return .fait("✓ Nom enregistré.")
    }

    public func poserRole(_ m: MembreBibliotheque, _ role: String) async -> Issue {
        guard Self.roles.contains(role) else { return .refus("Rôle inconnu.") }
        let u = m.id.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? m.id
        do {
            guard try await ecrire("PATCH", "/rest/v1/memberships?library_id=eq.\(cle)&user_id=eq.\(u)", ["role": .string(role)]) else {
                await charger(); return .refus("Rôle non changé : " + Self.ecarte)
            }
        }
        catch { await charger(); return .refus("Modification du rôle impossible : " + Self.dit(error)) }
        await charger()
        return .fait("Rôle changé.")
    }

    public func retirer(_ m: MembreBibliotheque) async -> Issue {
        let u = m.id.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? m.id
        do { guard try await ecrire("DELETE", "/rest/v1/memberships?library_id=eq.\(cle)&user_id=eq.\(u)") else { await charger(); return .refus("Retrait non fait : " + Self.ecarte) } }
        catch { return .refus("Retrait impossible : " + Self.dit(error)) }
        await charger()
        return .fait(m.enAttente ? "Invitation retirée." : "Membre retiré.")
    }

    /// `memInvite` : l'adresse d'abord vérifiée ; « pas de compte » et « compte non validé » ont une seule réponse (A685).
    public func inviter(_ brut: String, role: String) async -> Issue {
        let email = brut.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let at = email.firstIndex(of: "@"), at > email.startIndex else { return .refus("Saisissez un e-mail valide.") }
        guard Self.roles.contains(role) else { return .refus("Rôle inconnu.") }
        let r: JSON?
        do { r = try await compte.rpc("invite_member", ["p_library": .string(id), "p_email": .string(email), "p_role": .string(role)]) }
        catch { return .refus("Invitation impossible : " + Self.dit(error)) }
        if r?.chaine == "not_found" || r?.chaine == "not_approved" {
            return .refus("Aucun compte validé à cette adresse. La personne doit s’être connectée une fois à l’application, et son compte avoir été validé.")
        }
        await charger()
        return .fait("Invitation envoyée : elle rejoindra la bibliothèque en l’acceptant, sur son accueil.")
    }

    /// A899 : « L'IA peut lire cette bibliothèque », écrit par son administrateur pour tous ses membres.
    public func poserIA(_ oui: Bool) async -> Issue {
        do { guard try await ecrire("PATCH", "/rest/v1/libraries?id=eq." + cle, ["ai_ok": .bool(oui)]) else { return .refus("⚠ Le réglage n’a pas été enregistré : " + Self.ecarte) } }
        catch { return .refus("⚠ Le réglage n’a pas été enregistré. Vérifiez la connexion.") }
        iaPermise = oui
        return .fait(oui ? "✓ L’IA peut de nouveau lire cette bibliothèque." : "✓ Bibliothèque fermée à l’IA, pour tous ses membres.")
    }

    /// `leave_library` : le serveur répond `last_admin` ou `last_member` au lieu de lever.
    public func quitter() async -> Issue {
        let r: JSON?
        do { r = try await compte.rpc("leave_library", ["p_library": .string(id)]) }
        catch { return .refus("Départ impossible : " + Self.dit(error)) }
        if r?.chaine == "last_admin" { return .refus("Vous êtes le seul administrateur : " + Self.dit(ErreurServeur(statut: nil, message: "last_admin"))) }
        if r?.chaine == "last_member" { return .refus("Vous êtes le seul membre : " + Self.dit(ErreurServeur(statut: nil, message: "last_member"))) }
        return .fait("Vous avez quitté « \(nom) ».")
    }

    /// A720 : un DELETE que la RLS écarte répond 200 sans ligne — on relit ce qui est parti avant de le dire.
    public func supprimer() async -> Issue {
        let r: JSON?
        do { r = try await compte.rest("DELETE", "/rest/v1/libraries?id=eq." + cle, entetes: ["Prefer": "return=representation"]).json }
        catch { return .refus("⚠ Suppression impossible : " + Self.dit(error)) }
        guard let t = r?.tableau, !t.isEmpty else { return .refus("⚠ Suppression non faite : la bibliothèque et son contenu sont intacts.") }
        return .fait("Bibliothèque supprimée.")
    }
}
