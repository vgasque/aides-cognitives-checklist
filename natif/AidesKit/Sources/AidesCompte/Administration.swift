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

/// Les quotas de l'instance (A687-A688, `quotasNorm`) : quatre entiers bornés comme le serveur, défauts du serveur pour
/// une clé absente ou illisible. `quota_usage` rend la même forme (l'espace le plus rempli), entiers ≥ 0.
public struct Quotas: Sendable, Hashable {
    public enum Cle: String, Sendable, CaseIterable { case aides = "aids", protocoles = "protocols", sessions, documents = "docs" }
    public static let defauts: [Cle: Int] = [.aides: 2000, .protocoles: 2000, .sessions: 5000, .documents: 1000]
    public static let min = 10, max = 1_000_000
    public var valeurs: [Cle: Int]
    public subscript(_ k: Cle) -> Int { valeurs[k] ?? Self.defauts[k]! }

    /// `quotaClamp` : arrondi, borné ; nil si ce n'est pas un nombre.
    public static func borne(_ v: Double?) -> Int? {
        guard let v, v.isFinite else { return nil }
        return Swift.max(min, Swift.min(max, GardeFous.entierSur(v.rounded())))
    }
    public static func lus(_ j: JSON) -> Quotas {
        // Une clé absente vaut son défaut (`hasOwnProperty`), une clé nulle se lit comme 0, donc le minimum (`+null`).
        Quotas(valeurs: Dictionary(uniqueKeysWithValues: Cle.allCases.map { k in
            (k, j.objet?[k.rawValue].flatMap { borne($0.nombreJS) } ?? defauts[k]!)
        }))
    }
    public static func usage(_ j: JSON) -> Quotas {
        Quotas(valeurs: Dictionary(uniqueKeysWithValues: Cle.allCases.map { k in
            let n = j[k.rawValue].nombreJS.map { $0.rounded() } ?? 0
            return (k, n.isFinite && n > 0 ? GardeFous.entierSur(n) : 0)
        }))
    }

    /// `ADM_QUOTA_ROWS` : libellé, ce qui est compté, la portée.
    public static func libelle(_ k: Cle) -> (nom: String, quoi: String, portee: String) {
        switch k {
        case .aides: ("Aides", "Les aides non supprimées d’un même espace.", "par espace")
        case .protocoles: ("Protocoles", "Les protocoles non supprimés d’un même espace.", "par espace")
        case .sessions: ("Sessions enregistrées", "Les sessions enregistrées et non supprimées d’un même compte.", "par compte")
        case .documents: ("Documents PDF et vidéos", "Les documents PDF joints aux aides et aux protocoles d’un même espace, et les vidéos des protocoles.", "par espace")
        }
    }
}

/// `trashDaysNorm` (A1170) : la durée de la corbeille, de 1 à 365 jours, 30 par défaut.
public enum DureeCorbeille {
    public static let defaut = 30, min = 1, max = 365
    public static func lue(_ v: JSON) -> Int? {
        let n: Double? = v.nombre ?? v.chaine.flatMap { $0.range(of: #"^\d{1,3}$"#, options: .regularExpression) != nil ? Double($0) : nil }
        guard let n, n == n.rounded(), n >= Double(min), n <= Double(max) else { return v.estNul ? nil : defaut }
        return Int(n)
    }
}

/// `LIB_MODES` : qui crée une bibliothèque.
public enum ModeCreation: String, Sendable, CaseIterable {
    case admins, createurs = "creators", approuves = "approved"
    public var nom: String {
        switch self { case .admins: "Administrateurs seulement"; case .createurs: "Personnes autorisées"; case .approuves: "Tout compte approuvé" }
    }
    /// `LIB_MODE_DESC`.
    public var description: String {
        switch self {
        case .admins: "Seuls les administrateurs de l’établissement créent ; tous les autres font une demande."
        case .createurs: "Les personnes de la liste créent et administrent ce qu’elles créent ; les autres demandent."
        case .approuves: "Chacun crée librement et devient administrateur de ce qu’il crée. Aucune demande."
        }
    }
    /// `LIB_EFFET`.
    public var effet: String {
        switch self {
        case .admins: "seuls les administrateurs créeront ; les autres demanderont."
        case .createurs: "seules les personnes autorisées créeront ; les autres demanderont."
        case .approuves: "tout compte approuvé pourra créer des bibliothèques et en deviendra administrateur."
        }
    }
}

/// Un fichier du serveur qu'aucune aide ni aucun protocole ne cite plus (A771, `admOrphNorm`).
public struct FichierOrphelin: Sendable, Hashable, Identifiable {
    public static let delai: TimeInterval = 7 * 24 * 3600
    /// `ATT_PATH_RX` : le chemin au format de l'app, rien d'autre ne se supprime.
    static let cheminRx = #"^[ul]/[A-Za-z0-9_-]{1,64}/[A-Za-z0-9_-]{1,64}\.(pdf|mp4|webm|mov|webp|jpg|png|gif)$"#
    public var chemin: String
    public var taille: Int
    public var depose: Date?
    public var id: String { chemin }

    /// `admOrphMur` : plus de 7 jours — un appareil peut encore envoyer l'élément qui cite un fichier plus récent.
    public func mur(_ now: Date = .now) -> Bool { depose.map { now.timeIntervalSince($0) > Self.delai } ?? false }

    /// `admOrphDit` : la nature et l'espace, sans jamais montrer l'identifiant brut.
    public func dit(bibliotheques: [BibliothequeAdmin], comptes: [CompteAdmin], moi: String?) -> (nature: String, ou: String) {
        let e = (chemin as NSString).pathExtension.lowercased()
        let nature = e == "pdf" ? "Document PDF" : ["mp4", "webm", "mov"].contains(e) ? "Vidéo" : ["webp", "jpg", "png", "gif"].contains(e) ? "Image" : "Fichier"
        let p = chemin.split(separator: "/").map(String.init)
        guard p.count == 3 else { return (nature, "—") }
        if p[0] == "l" {
            return (nature, bibliotheques.first { $0.id == p[1] }.map { "Bibliothèque « " + ($0.nom.isEmpty ? "sans nom" : $0.nom) + " »" } ?? "Bibliothèque supprimée")
        }
        if p[1] == moi { return (nature, "Votre espace Perso") }
        return (nature, comptes.first { $0.id == p[1] }.map { $0.email.isEmpty ? "Compte supprimé" : "Perso de " + $0.email } ?? "Compte supprimé")
    }

    static func lus(_ j: JSON) -> [FichierOrphelin] {
        let iso = ISO8601DateFormatter(); iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let iso2 = ISO8601DateFormatter()
        return (j.tableau ?? []).compactMap { x in
            guard let n = x["name"].chaine, n.range(of: cheminRx, options: .regularExpression) != nil else { return nil }
            let t = x["size_bytes"].nombreJS ?? 0
            let d = x["created_at"].chaine.flatMap { iso.date(from: $0) ?? iso2.date(from: $0) }
            return FichierOrphelin(chemin: n, taille: t.isFinite && t > 0 ? GardeFous.entierSur(t.rounded()) : 0, depose: d)
        }
    }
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
    /// `get_library_creation` ; nil : serveur ancien ou refus (l'écran le dit).
    public private(set) var modeCreation: ModeCreation?
    public private(set) var quotas: Quotas?
    public private(set) var usage: Quotas?
    public private(set) var corbeille: Int?
    public private(set) var orphelins: [FichierOrphelin]?
    @ObservationIgnored let compte: Compte

    public init(compte: Compte) { self.compte = compte }

    /// `admPendingAcc` puis `admTodo` : une seule file, les plus anciennes d'abord.
    public var aExaminer: [CompteAdmin] {
        guard validationExigee else { return [] }
        return (comptes ?? []).filter { $0.statut == "pending" && !$0.estAdmin }.sorted { $0.cree < $1.cree }
    }

    public func charger() async {
        async let a = lire("list_accounts"), l = lire("list_all_libraries"), d = lire("list_library_requests"),
                    s = lire("get_instance_stats"), v = lire("get_approval_required"), m = lire("get_library_creation"),
                    q = lire("get_quotas"), u = lire("quota_usage"), o = lire("list_orphan_attachments")
        let (acc, libs, reqs, st, ap) = await (a, l, d, s, v)
        let (mo, qt, us, orph) = await (m, q, u, o)
        modeCreation = mo?.chaine.flatMap(ModeCreation.init(rawValue:))
        quotas = qt.flatMap { $0.objet != nil ? Quotas.lus($0) : nil }
        corbeille = qt.flatMap { $0.objet != nil ? DureeCorbeille.lue($0["trash"]) : nil }
        usage = us.flatMap { $0.objet != nil ? Quotas.usage($0) : nil }
        orphelins = orph.map(FichierOrphelin.lus)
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
        let n = GardeFous.entierSur(r?["not_invited"].nombre ?? 0)
        return .fait("Bibliothèque créée" + (n > 0 ? " · \(n) invité\(n > 1 ? "s" : "") non ajouté\(n > 1 ? "s" : "") (compte absent ou en attente)" : "") + ".")
    }

    /// `set_approval_required` : les nouveaux comptes attendent, ou non, une validation.
    public func poserValidation(_ oui: Bool) async -> Issue {
        do { _ = try await compte.rpc("set_approval_required", ["p_value": .bool(oui)]) }
        catch { return .refus("Enregistrement de la règle impossible : " + ProblemeSynchro.de(error, etape: "administration").titre) }
        await charger()
        return .fait(oui ? "Les nouveaux comptes attendent votre validation." : "Les nouveaux comptes sont acceptés sans validation.")
    }

    /// `set_library_creation`.
    public func poserModeCreation(_ m: ModeCreation) async -> Issue {
        do { _ = try await compte.rpc("set_library_creation", ["p_mode": .string(m.rawValue)]) }
        catch { return .refus("Enregistrement de la règle impossible : " + ProblemeSynchro.de(error, etape: "administration").titre) }
        await charger()
        return .fait("Création de bibliothèques : " + m.nom.lowercased() + ".")
    }

    /// `set_quotas` : une limite, bornée comme le serveur (10 à 1 000 000).
    public func poserQuota(_ k: Quotas.Cle, _ v: Int) async -> Issue {
        guard let n = Quotas.borne(Double(v)) else { return .refus("Valeur illisible.") }
        do { _ = try await compte.rpc("set_quotas", ["p": .object([k.rawValue: .number(Double(n))])]) }
        catch { return .refus("Enregistrement du quota impossible : " + ProblemeSynchro.de(error, etape: "administration").titre) }
        await charger()
        return .fait("« \(Quotas.libelle(k).nom) » : \(n.formatted()) \(Quotas.libelle(k).portee).")
    }

    /// `set_quotas` `{trash}` : la durée de la corbeille, de 1 à 365 jours.
    public func poserCorbeille(_ j: Int) async -> Issue {
        guard (DureeCorbeille.min...DureeCorbeille.max).contains(j) else { return .refus("Entre 1 et 365 jours.") }
        do { _ = try await compte.rpc("set_quotas", ["p": ["trash": .number(Double(j))]]) }
        catch { return .refus("Enregistrement de la durée impossible : " + ProblemeSynchro.de(error, etape: "administration").titre) }
        await charger()
        return .fait("Corbeille : \(j) jour\(j > 1 ? "s" : "").")
    }

    /// `admOrphDel` : seuls les fichiers de plus de 7 jours de la liste ; le serveur revérifie chacun (`att_orphan_del`).
    public func supprimerOrphelins(_ chemins: [String]) async -> Issue {
        let L = (orphelins ?? []).filter { chemins.contains($0.chemin) && $0.mur() }
        guard !L.isEmpty else { return .refus("Aucun fichier à supprimer.") }
        var ok = 0, ko = 0
        for f in L {
            do { _ = try await compte.stockage("DELETE", f.chemin); ok += 1 } catch { ko += 1 }
        }
        await charger()
        let a = ok > 0 ? "\(ok) fichier\(ok > 1 ? "s" : "") supprimé\(ok > 1 ? "s" : "")" : ""
        let b = ko > 0 ? "\(ko) fichier\(ko > 1 ? "s" : "") gardé\(ko > 1 ? "s" : "") : de nouveau cité, ou serveur à mettre à jour" : ""
        return .fait([a, b].filter { !$0.isEmpty }.joined(separator: " · ") + ".")
    }

    // MARK: Lecture bornée (règle 5 : rien d'entrant sans garde)

    private static func s(_ j: JSON, _ k: String, _ n: Int = 200) -> String { String((j[k].chaine ?? "").prefix(n)) }
    private static func i(_ j: JSON, _ k: String) -> Int { max(0, GardeFous.entierSur(j[k].nombreJS ?? 0)) }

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
