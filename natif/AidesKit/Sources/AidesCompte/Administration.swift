import Foundation
import Observation
import AidesModele

/// Administration de l'instance, première passe (A2019) : ce qui demande une décision (comptes à examiner, demandes de
/// bibliothèque), la liste des comptes et des bibliothèques, l'état du serveur. Lecture par les RPC de la PWA (`admLoad`),
/// toutes vides pour qui n'est pas administrateur ; les gestes passent par les mêmes RPC que `admBind`. Le serveur est
/// l'autorité : un refus se dit, rien n'est supposé fait.
public struct CompteAdmin: Sendable, Hashable, Identifiable {
    public enum Categorie: String, Sendable { case aExaminer = "pending", approuve = "approved", administrateur = "admin", refuse = "rejected" }
    public var id: String
    public var email: String
    public var statut: String
    public var estAdmin: Bool
    public var peutCreer: Bool
    public var bibliotheques: Int
    public var cree: String

    /// `admCat` : un administrateur d'abord ; « en attente » vaut « approuvé » quand la validation n'est pas exigée.
    public func categorie(validationExigee: Bool) -> Categorie {
        if estAdmin { return .administrateur }
        if statut == "pending" && !validationExigee { return .approuve }
        return Categorie(rawValue: statut) ?? .approuve
    }
}

public struct DemandeBibliotheque: Sendable, Hashable, Identifiable {
    public var id: String
    public var email: String
    public var nom: String
    public var invites: Int
    public var role: String
    public var cree: String
}

public struct BibliothequeAdmin: Sendable, Hashable, Identifiable {
    public var id: String
    public var nom: String
    public var createur: String
    public var membres: Int
    public var admins: Int
    public var aides: Int
    public var protocoles: Int
}

/// `get_instance_stats` : les octets du bucket détaillés (A1169), les PDF étant le reste.
public struct EtatServeur: Sendable, Hashable {
    public var comptes = 0, enAttente = 0, bibliotheques = 0, aides = 0, protocoles = 0, sessions = 0, partagesVivants = 0
    public var donnees = 0, pdf = 0, images = 0, videos = 0
    public var total: Int { donnees + pdf + images + videos }
}

@MainActor
@Observable
public final class Administration {
    public private(set) var charge = false
    public private(set) var miseAJour: Date?
    public private(set) var comptes: [CompteAdmin]?
    public private(set) var demandes: [DemandeBibliotheque]?
    public private(set) var bibliotheques: [BibliothequeAdmin]?
    public private(set) var etat: EtatServeur?
    public private(set) var validationExigee = true
    @ObservationIgnored let compte: Compte

    public init(compte: Compte) { self.compte = compte }

    /// `admPendingAcc` puis `admTodo` : une seule file, les plus anciennes d'abord.
    public var aExaminer: [CompteAdmin] {
        guard validationExigee else { return [] }
        return (comptes ?? []).filter { $0.statut == "pending" && !$0.estAdmin }.sorted { $0.cree < $1.cree }
    }

    public func charger() async {
        async let a = lire("list_accounts"), l = lire("list_all_libraries"), d = lire("list_library_requests"),
                    s = lire("get_instance_stats"), v = lire("get_approval_required")
        let (acc, libs, reqs, st, ap) = await (a, l, d, s, v)
        comptes = acc?.tableau.map { $0.compactMap(Self.compteDe) }
        bibliotheques = libs?.tableau.map { $0.compactMap(Self.bibDe) }
        demandes = reqs?.tableau.map { $0.compactMap(Self.demandeDe) }
        etat = st.flatMap(Self.etatDe)
        validationExigee = ap.map { $0 != .bool(false) } ?? true
        miseAJour = Date(); charge = true
    }

    private func lire(_ n: String) async -> JSON? { try? await compte.rpc(n) }

    public enum Issue: Sendable, Equatable { case fait(String), refus(String) }

    /// `admSetStatus` : Approuver, Refuser ou Suspendre (le statut « rejected »).
    public func poserStatut(_ c: CompteAdmin, _ statut: String) async -> Issue {
        guard ["approved", "rejected"].contains(statut) else { return .refus("Statut inconnu.") }
        do { _ = try await compte.rpc("set_user_status", ["p_user": .string(c.id), "p_status": .string(statut)]) }
        catch { return .refus("Changement de statut impossible : " + ProblemeSynchro.de(error, etape: "administration").titre) }
        await charger()
        return .fait(statut == "approved" ? "Compte approuvé." : "Compte refusé.")
    }

    /// `delete_rejected_user` : seul un compte refusé se supprime (le serveur le redit).
    public func supprimer(_ c: CompteAdmin) async -> Issue {
        do { _ = try await compte.rpc("delete_rejected_user", ["p_user": .string(c.id)]) }
        catch { return .refus("Suppression du compte impossible : " + ProblemeSynchro.de(error, etape: "administration").titre) }
        await charger()
        return .fait("Compte supprimé.")
    }

    /// `set_library_creator` : le droit de créer une bibliothèque, compte par compte.
    public func poserCreateur(_ c: CompteAdmin, _ oui: Bool) async -> Issue {
        do { _ = try await compte.rpc("set_library_creator", ["p_user": .string(c.id), "p_on": .bool(oui)]) }
        catch { return .refus("Changement du droit de créer impossible : " + ProblemeSynchro.de(error, etape: "administration").titre) }
        await charger()
        return .fait(oui ? "Peut créer des bibliothèques." : "Ne crée plus de bibliothèques.")
    }

    /// `decide_library_request` : « Créer » ou « Refuser » ; une demande déjà traitée le dit.
    public func decider(_ d: DemandeBibliotheque, creer: Bool) async -> Issue {
        let r: JSON?
        do { r = try await compte.rpc("decide_library_request", ["p_id": .string(d.id), "p_ok": .bool(creer)]) }
        catch { return .refus("Décision impossible : " + ProblemeSynchro.de(error, etape: "administration").titre) }
        await charger()
        guard creer else { return .fait("Demande refusée.") }
        guard r?["status"].chaine == "created" else { return .fait("Demande déjà traitée.") }
        let n = Int(r?["not_invited"].nombre ?? 0)
        return .fait("Bibliothèque créée" + (n > 0 ? " · \(n) invité\(n > 1 ? "s" : "") non ajouté\(n > 1 ? "s" : "") (compte absent ou en attente)" : "") + ".")
    }

    /// `set_approval_required` : les nouveaux comptes attendent, ou non, une validation.
    public func poserValidation(_ oui: Bool) async -> Issue {
        do { _ = try await compte.rpc("set_approval_required", ["p_value": .bool(oui)]) }
        catch { return .refus("Enregistrement de la règle impossible : " + ProblemeSynchro.de(error, etape: "administration").titre) }
        await charger()
        return .fait(oui ? "Les nouveaux comptes attendent votre validation." : "Les nouveaux comptes sont acceptés sans validation.")
    }

    // MARK: Lecture bornée (règle 5 : rien d'entrant sans garde)

    private static func s(_ j: JSON, _ k: String, _ n: Int = 200) -> String { String((j[k].chaine ?? "").prefix(n)) }
    private static func i(_ j: JSON, _ k: String) -> Int { max(0, Int(j[k].nombreJS ?? 0)) }

    static func compteDe(_ j: JSON) -> CompteAdmin? {
        guard let id = j["user_id"].chaine, GardeFous.idSur(id) else { return nil }
        return CompteAdmin(id: id, email: s(j, "email", 320), statut: s(j, "status", 20), estAdmin: j["is_admin"] == .bool(true),
                           peutCreer: j["can_create"] == .bool(true), bibliotheques: i(j, "libraries"), cree: s(j, "created_at", 40))
    }

    static func demandeDe(_ j: JSON) -> DemandeBibliotheque? {
        guard let id = j["id"].chaine, GardeFous.idSur(id) else { return nil }
        return DemandeBibliotheque(id: id, email: s(j, "email", 320), nom: s(j, "name", 120), invites: j["invitees"].tableau?.count ?? 0,
                                   role: s(j, "role", 20), cree: s(j, "created_at", 40))
    }

    static func bibDe(_ j: JSON) -> BibliothequeAdmin? {
        guard let id = j["id"].chaine, GardeFous.idSur(id), !GardeFous.cleInterdite(id) else { return nil }
        return BibliothequeAdmin(id: id, nom: s(j, "name", 120), createur: s(j, "creator", 320), membres: i(j, "members"),
                                 admins: i(j, "admins"), aides: i(j, "aids"), protocoles: i(j, "protocols"))
    }

    static func etatDe(_ j: JSON) -> EtatServeur? {
        guard j.objet != nil else { return nil }
        var e = EtatServeur()
        e.comptes = i(j, "users"); e.enAttente = i(j, "pending"); e.bibliotheques = i(j, "libraries")
        e.aides = i(j, "fiches_perso") + i(j, "fiches_shared"); e.protocoles = i(j, "protocols"); e.sessions = i(j, "sessions")
        e.partagesVivants = i(j, "shares_live"); e.donnees = i(j, "storage_bytes")
        let fich = i(j, "attachments_bytes")
        e.images = min(fich, i(j, "images_bytes")); e.videos = min(fich - e.images, i(j, "videos_bytes"))
        e.pdf = fich - e.images - e.videos
        return e
    }
}
