import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
import Observation
import AidesModele

/// Le serveur Supabase de l'application, parlé en REST sans SDK (règle 13) — le même que la PWA (`SUPA`).
/// La clé est la clé PUBLIABLE : elle n'ouvre rien seule, la RLS du serveur borne tout (lot 8, A2013).
public struct Serveur: Sendable, Equatable {
    public var url: URL
    public var cle: String
    public init(url: URL, cle: String) { self.url = url; self.cle = cle }
    public static let application = Serveur(url: URL(string: "https://xhvgiwcxaqcnacuiovhh.supabase.co")!,
                                            cle: "sb_publishable_X6kvCMh6XiCvKQEOc1c0PQ_BrMZDIQd")
}

public struct Requete: Sendable {
    public var methode: String
    public var chemin: String
    public var corps: Data?
    public var entetes: [String: String]
    public var delai: TimeInterval
    public init(methode: String, chemin: String, corps: Data? = nil, entetes: [String: String] = [:], delai: TimeInterval = 25) {
        self.methode = methode; self.chemin = chemin; self.corps = corps; self.entetes = entetes; self.delai = delai
    }
}

public struct Reponse: Sendable {
    public var statut: Int
    public var corps: Data
    public init(statut: Int, corps: Data) { self.statut = statut; self.corps = corps }
    public var json: JSON? { corps.isEmpty ? nil : JSON.lire(corps) }
}

/// Le transport : URLSession dans l'app, un faux serveur dans les essais.
public protocol Transport: Sendable {
    func envoyer(_ r: Requete, a serveur: Serveur) async throws -> Reponse
}

/// Une erreur du serveur, dite pour ce qu'elle est (`authErrMsg`, `explainSyncError`) : sans statut, la requête n'a pas
/// atteint le serveur.
public struct ErreurServeur: Error, Sendable, Equatable {
    public var statut: Int?
    public var message: String
    /// Le serveur n'a pas répondu dans le délai (une demande à une IA le dit autrement qu'une panne).
    public var horsDelai = false
    public init(statut: Int?, message: String, horsDelai: Bool = false) { self.statut = statut; self.message = message; self.horsDelai = horsDelai }
}

public struct TransportURLSession: Transport {
    public init() {}
    /// A2084 : ni cache ni cookie. `URLSession.shared` garde sur le disque les réponses qu'un serveur dit réutilisables, avec
    /// leur demande : une copie des documents et du jeton y resterait après la déconnexion, hors du coffre et de l'effacement.
    private static let session: URLSession = {
        let c = URLSessionConfiguration.ephemeral
        c.urlCache = nil; c.httpCookieStorage = nil; c.requestCachePolicy = .reloadIgnoringLocalCacheData
        return URLSession(configuration: c)
    }()
    /// Ce qu'une version d'avant y a laissé part au premier envoi.
    private static let menage: Void = URLCache.shared.removeAllCachedResponses()
    public func envoyer(_ r: Requete, a serveur: Serveur) async throws -> Reponse {
        _ = Self.menage
        guard let u = URL(string: serveur.url.absoluteString + r.chemin) else { throw ErreurServeur(statut: nil, message: "adresse") }
        var q = URLRequest(url: u, timeoutInterval: r.delai)
        q.httpMethod = r.methode
        q.httpBody = r.corps
        for (k, v) in r.entetes { q.setValue(v, forHTTPHeaderField: k) }
        do {
            let (d, rep) = try await Self.session.data(for: q)
            return Reponse(statut: (rep as? HTTPURLResponse)?.statusCode ?? 0, corps: d)
        } catch {
            throw ErreurServeur(statut: nil, message: (error as NSError).localizedDescription, horsDelai: (error as? URLError)?.code == .timedOut)
        }
    }
}

/// La session du compte (`Auth.session`).
public struct SessionCompte: Sendable, Equatable {
    public var jeton: String
    public var rafraichir: String
    public var expire: Double          // secondes, horloge de CET appareil (A710)
    public var utilisateur: String
    public var email: String

    public var json: JSON {
        ["access_token": .string(jeton), "refresh_token": .string(rafraichir), "expires_at": .number(expire),
         "user": ["id": .string(utilisateur), "email": .string(email)]]
    }

    /// `_setSession` : l'échéance se compte sur l'horloge de l'appareil (`expires_in`).
    public static func lue(_ j: JSON, maintenant: Double) -> SessionCompte? {
        guard let a = j["access_token"].chaine, !a.isEmpty, let id = j["user"]["id"].chaine else { return nil }
        let exp = j["expires_in"].nombre.map { (maintenant + $0).rounded(.down) } ?? j["expires_at"].nombre ?? (maintenant + 3600)
        return SessionCompte(jeton: a, rafraichir: j["refresh_token"].chaine ?? "", expire: exp, utilisateur: id, email: j["user"]["email"].chaine ?? "")
    }
}

/// Ce que le coffre a rendu (A2052) : rien, une session, ou VERROUILLÉ — l'appareil n'a pas encore été déverrouillé
/// depuis son démarrage (`errSecInteractionNotAllowed`). Verrouillé n'est pas « déconnecté » : l'app n'ouvre pas
/// l'espace sans compte à la place de celui du compte, elle attend de pouvoir relire.
public enum LectureCoffre: Sendable, Equatable { case vide, verrouille, lu(Data) }

/// Où la session est gardée : le trousseau dans l'app.
public protocol CoffreSession: Sendable {
    func lire() -> Data?
    func ecrire(_ d: Data?)
    func lecture() -> LectureCoffre
}

extension CoffreSession {
    public func lecture() -> LectureCoffre { lire().map(LectureCoffre.lu) ?? .vide }
}

/// Le compte : connexion par code, jeton rafraîchi une seule fois à la fois, appels REST (`Auth`, `rest`).
@MainActor
@Observable
public final class Compte {
    public private(set) var session: SessionCompte?
    @ObservationIgnored public let serveur: Serveur
    @ObservationIgnored let transport: Transport
    @ObservationIgnored let coffre: CoffreSession
    @ObservationIgnored private var enRafraichissement: Task<Bool, Never>?
    @ObservationIgnored public var horloge: () -> Double = { Date.now.timeIntervalSince1970 }

    public init(serveur: Serveur = .application, transport: Transport = TransportURLSession(), coffre: CoffreSession) {
        self.serveur = serveur; self.transport = transport; self.coffre = coffre
        switch coffre.lecture() {
        case .lu(let d): if let j = JSON.lire(d) { session = SessionCompte.lue(j, maintenant: horloge()) }
        case .verrouille: coffreVerrouille = true
        case .vide: break
        }
    }

    /// Le trousseau n'a pas pu être lu au lancement (appareil pas encore déverrouillé) : le compte est INCONNU, pas
    /// absent. Rien ne s'écrit dans le coffre tant que c'est vrai, et `relireCoffre` reprend au déverrouillage.
    public private(set) var coffreVerrouille = false

    /// Au déverrouillage et au retour au premier plan. Rend vrai si une session vient d'être retrouvée (l'espace du
    /// compte est alors à ouvrir à la place de celui où l'app attendait).
    @discardableResult
    public func relireCoffre() -> Bool {
        guard coffreVerrouille else { return false }
        switch coffre.lecture() {
        case .verrouille: return false
        case .vide: coffreVerrouille = false; return false
        case .lu(let d):
            coffreVerrouille = false
            guard let j = JSON.lire(d), let s = SessionCompte.lue(j, maintenant: horloge()) else { return false }
            session = s
            return true
        }
    }

    public var connecte: Bool { session != nil }

    private func garder(_ s: SessionCompte?) {
        session = s
        // Un coffre verrouillé n'est jamais effacé ni remplacé à l'aveugle : la session qu'il garde est peut-être la bonne.
        if coffreVerrouille && s == nil { return }
        coffreVerrouille = false
        coffre.ecrire(s.map { $0.json.ecrire() })
    }

    func entetes(_ plus: [String: String] = [:]) -> [String: String] {
        var h = ["apikey": serveur.cle, "Authorization": "Bearer " + (session?.jeton ?? serveur.cle), "Content-Type": "application/json"]
        for (k, v) in plus { h[k] = v }
        return h
    }

    private func post(_ chemin: String, _ corps: JSON) async throws -> JSON {
        let r = try await transport.envoyer(Requete(methode: "POST", chemin: chemin, corps: corps.ecrire(), entetes: entetes()), a: serveur)
        let j = r.json ?? .null
        guard (200..<300).contains(r.statut) else {
            let m = j["msg"].chaine ?? j["message"].chaine ?? j["error_description"].chaine ?? j["error"].chaine ?? "HTTP \(r.statut)"
            throw ErreurServeur(statut: r.statut, message: m)
        }
        return j
    }

    /// Envoyer un code à usage unique par e-mail (le compte est créé au besoin).
    public func envoyerCode(_ email: String) async throws {
        _ = try await post("/auth/v1/otp", ["email": .string(email), "create_user": true])
    }

    public func verifierCode(_ email: String, _ code: String) async throws {
        let j = try await post("/auth/v1/verify", ["type": "email", "email": .string(email), "token": .string(code)])
        guard let s = SessionCompte.lue(j, maintenant: horloge()) else { throw ErreurServeur(statut: nil, message: "réponse") }
        garder(s)
    }

    /// `refresh` : une seule rotation à la fois (le jeton de rafraîchissement tourne) ; une panne réseau ne déconnecte
    /// jamais, seul un refus du serveur (400, 401, 403) le fait.
    public func rafraichir() async -> Bool {
        if let t = enRafraichissement { return await t.value }
        let t = Task<Bool, Never> { @MainActor in
            guard let s = self.session, !s.rafraichir.isEmpty else { return false }
            let r: Reponse
            do {
                r = try await self.transport.envoyer(Requete(methode: "POST", chemin: "/auth/v1/token?grant_type=refresh_token",
                                                             corps: JSON.object(["refresh_token": .string(s.rafraichir)]).ecrire(),
                                                             entetes: self.entetes()), a: self.serveur)
            } catch { return false }
            // Pendant l'aller-retour, on a pu se déconnecter ou changer de compte : cette réponse ne concerne plus personne.
            guard self.session?.rafraichir == s.rafraichir else { return false }
            guard (200..<300).contains(r.statut) else {
                if [400, 401, 403].contains(r.statut), Self.refusDuServeur(r) { await self.deconnecter() }
                return false
            }
            guard let n = r.json.flatMap({ SessionCompte.lue($0, maintenant: self.horloge()) }) else { return false }
            self.garder(n)
            return true
        }
        enRafraichissement = t
        let v = await t.value
        enRafraichissement = nil
        return v
    }

    /// Un refus du service d'identité dit sa raison dans son format. La page d'un filtre d'hôpital ou d'un portail Wi-Fi,
    /// rendue sous le même statut, n'en est pas un : se déconnecter sur elle changeait d'espace, et les aides du compte
    /// quittaient l'écran. La PWA se déconnecte.
    static func refusDuServeur(_ r: Reponse) -> Bool {
        guard let j = r.json else { return false }
        return j["error"].chaine != nil || j["error_code"].chaine != nil || j["msg"].chaine != nil
    }

    /// `ensureFresh` : rafraîchi s'il expire dans moins d'une minute.
    public func frais() async {
        guard let s = session, s.expire - horloge() < 60 else { return }
        _ = await rafraichir()
    }

    /// `signOut` : la session de CET appareil seulement (`scope=local`) ; les données restent sur l'appareil.
    public func deconnecter() async {
        let jeton = session?.jeton
        garder(nil)
        if let jeton {
            _ = try? await transport.envoyer(Requete(methode: "POST", chemin: "/auth/v1/logout?scope=local",
                                                     entetes: ["apikey": serveur.cle, "Authorization": "Bearer " + jeton]), a: serveur)
        }
    }

    /// `rest` : un appel PostgREST, le jeton rafraîchi d'abord ; un 401 se rattrape une fois. Rend aussi la taille de la
    /// réponse (`restRows`, pour régler le lot suivant).
    public func rest(_ methode: String, _ chemin: String, _ corps: JSON? = nil, entetes plus: [String: String] = [:],
                     delai: TimeInterval = 25, rejeu: Bool = false) async throws -> (json: JSON?, taille: Int) {
        await frais()
        let r = try await transport.envoyer(Requete(methode: methode, chemin: chemin, corps: corps?.ecrire(),
                                                    entetes: entetes(plus), delai: delai), a: serveur)
        if r.statut == 401 && !rejeu && session != nil, await rafraichir() {
            return try await rest(methode, chemin, corps, entetes: plus, delai: delai, rejeu: true)
        }
        guard (200..<300).contains(r.statut) else { throw Self.erreur(r) }
        let j = r.json
        guard Self.lisible(methode, chemin, r, j, plus) else { throw Self.illisible }
        return (j, r.corps.count)
    }

    /// Le serveur dit ses refus en JSON. Une page web rendue en 400, 403 ou 404 vient d'un filtre : tenue pour un refus, elle
    /// faisait renoncer pour de bon à envoyer une annotation, un PDF. Un 413 reste un refus (la porte d'entrée le dit en HTML).
    static func erreur(_ r: Reponse) -> ErreurServeur {
        let page = r.corps.first { !($0 == 32 || (9...13).contains($0)) } == UInt8(ascii: "<")
        let refus = (400..<500).contains(r.statut) && r.statut != 413
        return ErreurServeur(statut: page && refus ? nil : r.statut, message: String(decoding: r.corps.prefix(200), as: UTF8.self))
    }

    /// Un 200 n'est pas toujours le serveur : un portail Wi-Fi ou le filtre d'un hôpital rend sa page sous ce statut. Prise
    /// pour une réponse, elle faisait noter « envoyée » une session ou une tâche jamais arrivée. Une lecture de table est
    /// un tableau, une écriture `return=minimal` est vide, le reste est vide ou du JSON.
    public static let illisible = ErreurServeur(statut: nil, message: "Réponse illisible du serveur")
    static func lisible(_ methode: String, _ chemin: String, _ r: Reponse, _ j: JSON?, _ entetes: [String: String]) -> Bool {
        if chemin.hasPrefix("/rest/v1/"), !chemin.hasPrefix("/rest/v1/rpc/") {
            if methode == "GET" { return j?.tableau != nil }
            if entetes["Prefer"]?.contains("return=minimal") == true { return blanc(r.corps) }
        }
        return blanc(r.corps) || j != nil
    }
    private static func blanc(_ d: Data) -> Bool { d.allSatisfy { $0 == 32 || (9...13).contains($0) } }
    /// Un fichier reçu : ni vide, ni une page web, ni un message d'erreur.
    static func estUnFichier(_ d: Data) -> Bool {
        guard let c = d.first(where: { !($0 == 32 || (9...13).contains($0) || $0 == 0xEF || $0 == 0xBB || $0 == 0xBF) }) else { return false }
        return c != UInt8(ascii: "<") && c != UInt8(ascii: "{")
    }

    /// Le stockage des fichiers (bucket `attachments`, `storageReq`) : octets bruts, délai à la taille (`fileTimeout`).
    public func stockage(_ methode: String, _ chemin: String, corps: Data? = nil, type: String? = nil, rejeu: Bool = false) async throws -> Data {
        await frais()
        var h = entetes(); h["Content-Type"] = type
        if methode == "POST" { h["x-upsert"] = "true" }
        let delai = max(120, Double(corps?.count ?? 0) / 40_000)
        let r = try await transport.envoyer(Requete(methode: methode, chemin: "/storage/v1/object/attachments/" + chemin,
                                                    corps: corps, entetes: h, delai: delai), a: serveur)
        if r.statut == 401 && !rejeu && session != nil, await rafraichir() {
            return try await stockage(methode, chemin, corps: corps, type: type, rejeu: true)
        }
        guard (200..<300).contains(r.statut) else {
            // Le stockage rend ses refus d'envoi sous un 400 et met le vrai statut dans le corps (`statusCode`) : lu tel quel,
            // un droit perdu ou un espace plein se disait « Erreur inattendue ».
            var e = Self.erreur(r)
            if methode != "GET", e.statut == 400, let s = r.json?["statusCode"].chaine.flatMap(Int.init), (400..<600).contains(s) { e.statut = s }
            throw e
        }
        guard methode == "GET" ? Self.estUnFichier(r.corps) : (Self.blanc(r.corps) || r.json != nil) else { throw Self.illisible }
        return r.corps
    }

    public func rpc(_ nom: String, _ corps: JSON = [:]) async throws -> JSON? {
        try await rest("POST", "/rest/v1/rpc/" + nom, corps).json
    }

    /// La suppression du compte et de ses données sur le serveur (RGPD).
    public func supprimerLeCompte() async throws {
        _ = try await rpc("delete_my_account")
        await deconnecter()
    }

    /// `authErrMsg` : l'erreur d'un code dite pour ce qu'elle est (`quoi` : le code, ou son envoi).
    public static func message(_ e: Error, code: Bool) -> String {
        let s = (e as? ErreurServeur)?.statut
        guard let s else { return "Serveur injoignable : vérifiez la connexion Internet, puis réessayez." + (code ? " Votre code reste valable." : "") }
        if s == 429 { return code ? "Trop de tentatives : patientez une minute, puis réessayez." : "Trop de demandes de code : patientez une minute avant d’en redemander un." }
        if s >= 500 { return "Le service de connexion est momentanément indisponible. Réessayez dans un instant." + (code ? " Votre code reste valable." : "") }
        return code ? "Code invalide ou expiré." : "L’envoi du code n’a pas abouti. Vérifiez l’adresse e-mail, puis réessayez."
    }
}
