import Foundation
import Observation
import AidesModele
import AidesBibliotheque

/// Ce qu'une synchro en panne dit (`explainSyncError`, A765 : l'étape et le message du serveur voyagent avec).
public struct ProblemeSynchro: Sendable, Equatable {
    public var titre: String
    public var detail: String
    public var etape: String
    public var technique: String

    public static func de(_ e: Error, etape: String) -> ProblemeSynchro {
        let s = (e as? ErreurServeur)?.statut
        let tech = String(((e as? ErreurServeur)?.message ?? String(describing: e)).prefix(300))
        let (t, d): (String, String)
        if let q = quota(tech) { return ProblemeSynchro(titre: "Quota atteint", detail: q, etape: etape, technique: tech) }
        switch s {
        case 401?: (t, d) = ("Session expirée", "Votre connexion au compte a expiré. Reconnectez-vous depuis Moi › Compte pour reprendre la synchronisation.")
        case 403?: (t, d) = ("Écriture refusée", "Le serveur a refusé d’enregistrer certaines données. Cause la plus fréquente : vos droits sur une bibliothèque partagée ont changé — ces données restent lisibles, mais vos modifications n’y sont plus publiées. Pour un document, ce peut aussi être le quota de documents de l’espace (Administration › Règles › Quotas).")
        case 413?: (t, d) = ("Contenu trop volumineux", "Une aide ou un protocole contient des images trop lourdes, ou un document dépasse la taille maximale autorisée. Réduisez ou supprimez des images, puis réessayez.")
        case 409?: (t, d) = ("Conflit de données", "Une incohérence a été détectée en enregistrant vos données. Nouvelle tentative automatique en cours.")
        case let x? where x >= 500: (t, d) = ("Service indisponible", "Le service de synchronisation rencontre un problème de son côté. Nouvelle tentative automatique en cours.")
        case nil: (t, d) = ("Serveur injoignable", "Le service de synchronisation n’a pas répondu (réseau instable, Wi-Fi filtrant, coupure). Nouvelle tentative automatique en cours ; vos modifications restent sur cet appareil en attendant.")
        default: (t, d) = ("Erreur inattendue", "Détail technique : " + tech)
        }
        return ProblemeSynchro(titre: t, detail: d, etape: etape, technique: tech)
    }

    /// `quotaErrInfo` (A688) : la limite d'un espace, tenue par le serveur, se dit en mots — l'app montrait son JSON (A2085).
    static func quota(_ corps: String) -> String? {
        guard corps.contains("quota_exceeded") else { return nil }
        let j = JSON.lire(Data(corps.utf8)) ?? .null, cle = j["details"].chaine ?? ""
        let mots = ["aids": ("aide", "aides"), "protocols": ("protocole", "protocoles"), "sessions": ("session enregistrée", "sessions enregistrées"),
                    "docs": ("document", "documents")][cle] ?? ("élément", "éléments")
        let lim = j["hint"].chaine.flatMap(Int.init).map { " de \($0) \($0 > 1 ? mots.1 : mots.0)" } ?? ""
        return "Le serveur a refusé un ajout : la limite" + lim + (cle == "sessions" ? " par compte" : " par espace (vos éléments personnels, ou une bibliothèque)")
            + " est atteinte. Rien n’est perdu : ce qui n’a pas pu partir reste sur cet appareil et repartira dès qu’une place se libère"
            + " (en supprimant des éléments) ou qu’un administrateur relève la limite (Administration › Règles › Quotas)."
    }
}

/// Une invitation à rejoindre une bibliothèque (`my_invitations`, A685).
public struct Invitation: Sendable, Hashable, Identifiable {
    public var id: String
    public var nom: String
    public var role: BibliothequePartagee.Role
    public var par: String
}

/// La synchronisation local-first (`Sync.full`) : l'appareil reste la source de vérité, le serveur un miroir. Le tirage
/// d'abord (dernier écrivain gagnant, version locale gardée), puis l'envoi de ce qui a changé ici. Tout échec est
/// silencieux à l'usage, dit dans Moi, et retenté.
@MainActor
@Observable
public final class Synchronisation {
    public enum Etat: Sendable, Equatable {
        case repos, enCours(String), ok, enAttente, refuse, erreur(ProblemeSynchro)
    }

    public private(set) var etat: Etat = .repos
    public private(set) var derniere: Date?
    public private(set) var invitations: [Invitation] = []
    public private(set) var administrateur = false
    /// Les modifications locales écrasées par une version plus récente du serveur (gardées dans « Versions »).
    public private(set) var conflits: [String] = []
    /// Les modifications d'ici qui n'ont pas pu être publiées (droits perdus) : leur copie est au Perso.
    public private(set) var nonPubliees: [String] = []
    @ObservationIgnored let compte: Compte
    /// `_syncProg` (A761, A763) : où en est un lot de lignes, de documents ou d'images. `nil` quand rien ne se compte.
    public struct Progres: Sendable, Equatable {
        public var quoi: String, fait: Int, total: Int, octets: Int, octetsTotal: Int
        /// Mérite une barre à l'accueil et l'écran allumé (`syncProgGros`) : six éléments, ou vingt mégaoctets.
        public var gros: Bool { total >= 6 || octetsTotal >= 20 << 20 }
        public var part: Double { octetsTotal > 0 ? min(1, Double(octets) / Double(octetsTotal)) : total > 0 ? min(1, Double(fait) / Double(total)) : 0 }
        public var mot: String {
            "Réception\u{00A0}· \(min(fait, total))\u{00A0}/\u{00A0}\(total) \(quoi)"
                + (octetsTotal >= 1 << 20 ? "\u{00A0}· \(min(octets, octetsTotal) >> 20)\u{00A0}/\u{00A0}\(octetsTotal >> 20)\u{00A0}Mo" : "")
        }
    }
    public private(set) var progres: Progres?
    /// Une grosse réception de fichiers arrêtée en route (A2111) : ce qui manquait alors. L'accueil le dit jusqu'à la reprise ;
    /// avant, le compteur montait à « 273 / 274 » dans le vide, disparaissait, et 139 images manquaient sans un mot.
    public struct Coupee: Sendable, Equatable { public var quoi: String, reste: Int }
    /// Gardée avec l'état d'envoi : elle se dit encore après une relance sans réseau (A2131).
    public private(set) var coupee: Coupee? {
        get { let e = bibliotheque.reflet; return e.coupureQuoi.isEmpty || e.coupureReste == 0 ? nil : .init(quoi: e.coupureQuoi, reste: e.coupureReste) }
        set { bibliotheque.noterCoupure(newValue?.quoi, reste: newValue?.reste ?? 0) }
    }
    /// Le PREMIER chargement d'un compte sur cet appareil (A653, A733, A887) : vrai tant que les aides et les protocoles ne
    /// sont pas tous arrivés. L'accueil le dit, au lieu d'annoncer une bibliothèque vide. Repris après une interruption.
    public private(set) var premierChargement: Bool

    /// Le compte arrive, ou s'est arrêté en route : une liste vide n'est pas une bibliothèque vide.
    public var arrive: Bool {
        guard premierChargement else { return false }
        switch etat { case .enCours, .erreur: return true; default: return false }
    }

    @ObservationIgnored let bibliotheque: Bibliotheque
    @ObservationIgnored private var enVol = false
    @ObservationIgnored private var encore = false
    @ObservationIgnored private var imagesTentees: Set<String> = []
    @ObservationIgnored private var delaiReprise: Double = 0
    @ObservationIgnored private var reprise: Task<Void, Never>?
    @ObservationIgnored private var etape = ""
    @ObservationIgnored var premiereReprise: Double = 5
    /// Serveur dont le schéma n'a pas été rejoué (404 sur la table, 400 sur la clé `repr`) : plus d'essai de la session.
    @ObservationIgnored private var etatKo = false
    @ObservationIgnored private var etatRefuse: Set<String> = []
    @ObservationIgnored private var equipeKo = false
    /// Pas encore de table `ia_textes` ; et les textes que le serveur a refusés, plus renvoyés de la session.
    @ObservationIgnored private var textesKo = false
    @ObservationIgnored private var textesRefuses: [String: Double] = [:]
    /// Des termes de veille sont arrivés d'un autre appareil du compte : l'app cherche avec eux (A1523).
    @ObservationIgnored public var surTermesVeille: (() -> Void)?
    /// Un fichier introuvable partout (`attAbsentRecent`, A770).
    @ObservationIgnored private var absents: [String: (fois: Int, jusqua: Double)] = [:]
    /// Introuvable partout : on le recherche au passage d'après, puis de moins en moins souvent, jusqu'à une demi-heure
    /// (A770). L'élément part avant son fichier : un collègue qui passait pendant l'envoi d'un gros document l'attendait
    /// trente minutes (A2085).
    private func absent(_ id: String) {
        let n = (absents[id]?.fois ?? 0) + 1
        absents[id] = (n, compte.horloge() + min(1800, 50 * pow(2, Double(n - 1))))
    }
    private func enRepit(_ id: String) -> Bool {
        guard let a = absents[id] else { return false }
        return (0...1800).contains(a.jusqua - compte.horloge())   // une horloge reculée ne fait pas attendre davantage
    }
    /// `rxEtat` (A781) : ce fichier est-il en route ? Vrai tant qu'une synchro tourne et ne l'a pas cherché en vain.
    public func enReception(_ id: String) -> Bool {
        if case .enCours = etat { return !enRepit(id) && refuses[id] == nil }
        return false
    }
    /// Une synchro demandée à la main recherche tout ce qui manque, tout de suite.
    public func passerSansRepit() async { absents = [:]; refuses = [:]; await passer() }

    public init(compte: Compte, bibliotheque: Bibliotheque) {
        self.compte = compte; self.bibliotheque = bibliotheque
        premierChargement = ["cognitive_aids", "protocols"].contains { bibliotheque.curseur($0) == nil }
    }

    /// Un passage est en route : l'app qui part en arrière-plan demande au système le temps de le finir.
    public var enRoute: Bool { enVol }

    public func oublierConflits() { conflits = [] }
    public func oublierNonPubliees() { nonPubliees = [] }

    /// `full` : une demande pendant un passage n'est pas perdue, elle est rejouée à la fin (A661).
    /// Le compte au DÉBUT du passage : toute lecture qui peut retirer quelque chose de l'appareil (profil, liste entière
    /// d'une table) se vérifie contre lui (`memeCompte`) — lue avec le jeton d'un autre compte connecté entre-temps, elle
    /// décrit un autre espace (relecture de 557b7eb).
    @ObservationIgnored private var compteDuPassage: String?

    /// Arrête le passage si un autre compte s'est connecté depuis son début.
    func memeCompte() throws {
        guard let d = compteDuPassage, compte.session?.utilisateur == d else {
            throw ErreurServeur(statut: nil, message: "Le compte a changé pendant la synchro")
        }
    }

    public func passer() async {
        guard let s = compte.session else { etat = .repos; return }
        guard !bibliotheque.attendLeDisque else { return }   // relu au déverrouillage ; le passage suivant tirera tout
        if enVol { encore = true; return }
        enVol = true
        compteDuPassage = s.utilisateur
        reprise?.cancel()
        defer {
            enVol = false; progres = nil
            if encore { encore = false; Task { await self.rejouer() } }
        }
        do {
            etape = "état du compte"; etat = .enCours("Synchro en cours")
            await compte.frais()
            switch try await compte.rpc("my_status")?.chaine {
            case "pending": etat = .enAttente; return
            case "rejected": etat = .refuse; return
            default: break
            }
            etape = "profil"
            try await lireProfil(s.utilisateur)
            if !bibliotheque.envoi.initFait {
                let r = try await compte.rest("GET", "/rest/v1/cognitive_aids?select=id&library_id=is.null&limit=1")
                bibliotheque.premiereSynchro(serveurVide: (r.json?.tableau ?? []).isEmpty)
            }
            // A1170 : la durée de la corbeille, avant le tirage qui s'en sert.
            if let q = try? await compte.rpc("get_quotas"),
               let n = q["trash"].nombre ?? q["trash"].chaine.flatMap({ $0.count <= 3 && $0.allSatisfy(\.isNumber) ? Double($0) : nil }) {
                bibliotheque.poserJoursCorbeille(n)
            }
            var conf: [String] = []
            // Un premier tirage par cette version apporte déjà les sources : rien à relire.
            for t in Synchro.tables where bibliotheque.curseur(t) == nil { bibliotheque.provenancesRelues(t) }
            etape = "réception des aides"; conf += try await tirer("cognitive_aids")
            etape = "réception des protocoles"; conf += try await tirer("protocols")
            premierChargement = false
            try await relireProvenances()
            if !conf.isEmpty { conflits += conf }
            etape = "vérification des fichiers"; await verifierDossiers()
            // Un envoi refusé (quota, contrainte) n'arrête pas le reste : il se dit à la fin (la PWA de même, `pushErr`).
            // Sans réseau, on s'arrête là : chaque étape suivante attendrait son délai pour rien.
            var retenue: (Error, String)?
            func retenir(_ e: Error, _ nom: String) async throws {
                if await reseauMort(e) { throw e }
                if retenue == nil { retenue = (e, nom) }
            }
            for (t, nom) in [("cognitive_aids", "envoi des aides"), ("protocols", "envoi des protocoles")] {
                etape = nom
                do { try await envoyer(t, proprietaire: s.utilisateur) } catch { try await retenir(error, nom) }
            }
            etape = "catégories"
            do { try await rangement(s.utilisateur) } catch { try await retenir(error, "catégories") }
            etape = "suivi"; try? await suivi()
            etape = "état personnel"; try? await etatPersonnel(s.utilisateur)
            etape = "textes à traiter"; try? await textes(s.utilisateur)
            etape = "veille de l'équipe"; try? await equipeVeille()
            etape = "notes"; try? await notesPerso(s.utilisateur)
            etape = "annotations"; try? await annotations(s.utilisateur)
            etape = "historique des sessions"; try? await historique(s.utilisateur)
            // Un fichier qui ne passe pas n'empêche pas les images d'arriver : l'erreur se dit après elles.
            etape = "fichiers"
            do { try await fichiers(s.utilisateur) } catch { try await retenir(error, "fichiers") }
            etape = "images"
            do { try await images(s.utilisateur) } catch { try await retenir(error, "images") }
            bibliotheque.oublierFichiersSansElement()
            if let (e, nom) = retenue { etape = nom; throw e }
            delaiReprise = 0
            derniere = .now
            etat = .ok
        } catch {
            etat = .erreur(ProblemeSynchro.de(error, etape: etape))
            reprogrammer()
        }
    }

    /// Un échec sans réponse du serveur : le réseau est-il mort, ou cette requête seule était-elle trop lourde pour lui ?
    /// Une question brève le dit. Sans elle, trente aides en attente faisaient trente délais de deux minutes à la suite.
    private func reseauMort(_ e: Error) async -> Bool {
        if let s = (e as? ErreurServeur)?.statut, s > 0 { return false }
        do { _ = try await compte.rpc("my_status"); return false }
        catch { return ((error as? ErreurServeur)?.statut ?? 0) == 0 }
    }

    /// Le serveur a refusé ce contenu (droit, contrainte, taille) : le renvoyer tel quel ne changera rien.
    private static func refus(_ e: Error) -> Bool {
        guard let s = (e as? ErreurServeur)?.statut else { return false }
        return (400..<500).contains(s) && ![401, 404, 408, 429].contains(s)
    }

    /// Des lignes par lots. PostgREST refuse le lot entier pour UNE ligne fautive : il repart alors ligne par ligne, et
    /// `partis` reçoit ce que le serveur a pris. Rend les refusées ; huit refus sans une seule acceptée arrêtent là.
    private func parLots<T>(_ xs: [T], _ chemin: String, lot n: Int, ligne: (T) -> JSON, partis: ([T]) -> Void) async throws -> [T] {
        let entetes = ["Prefer": "resolution=merge-duplicates,return=minimal"]
        var refusees: [T] = []
        for k in stride(from: 0, to: xs.count, by: n) {
            let lot = Array(xs[k..<min(k + n, xs.count)])
            do { _ = try await compte.rest("POST", chemin, .array(lot.map(ligne)), entetes: entetes); partis(lot); continue }
            catch where Self.refus(error) { if lot.count == 1 { refusees += lot; continue } }
            var pris = 0, non = 0
            for x in lot {
                do { _ = try await compte.rest("POST", chemin, .array([ligne(x)]), entetes: entetes); pris += 1; partis([x]) }
                catch where Self.refus(error) { non += 1; refusees.append(x); if pris == 0, non >= 8 { return refusees } }
            }
        }
        return refusees
    }

    /// Nouvelle tentative : 5 s, 10 s, 20 s… jusqu'à 2 min.
    private func reprogrammer() {
        delaiReprise = min(delaiReprise > 0 ? delaiReprise * 2 : premiereReprise, 120)
        let d = delaiReprise
        reprise = Task { [weak self] in
            try? await Task.sleep(for: .seconds(d))
            guard !Task.isCancelled else { return }
            await self?.rejouer()
        }
    }

    /// Un passage que personne n'a demandé : jamais pendant une session (règle 11). Rien n'est reprogrammé, la boucle de
    /// l'app reprend dès la session terminée.
    func rejouer() async {
        guard bibliotheque.sessions.isEmpty else { return }
        await passer()
    }

    // MARK: Profil

    /// `loadProfile` : mes bibliothèques (filtrées sur moi, A483), mes invitations d'abord (A685) ; en échec, la
    /// dernière liste connue reste.
    private func lireProfil(_ moi: String) async throws {
        let inv = (try? await compte.rpc("my_invitations"))?.tableau ?? []
        invitations = inv.prefix(50).compactMap { r in
            guard let id = r["library_id"].chaine ?? r["id"].chaine, GardeFous.idSur(id), !GardeFous.cleInterdite(id) else { return nil }
            return Invitation(id: id, nom: String((r["name"].chaine ?? "").prefix(120)),
                              role: BibliothequePartagee.Role(rawValue: r["role"].chaine ?? "") ?? .lecteur,
                              par: String((r["invited_by"].chaine ?? r["by"].chaine ?? "").prefix(160)))
        }
        let attente = Set(invitations.map(\.id))
        let q = "/rest/v1/memberships?select=role,library_id,libraries(id,name,ai_ok)&user_id=eq." + Self.enc(moi)
        let rows: [JSON]
        // Un 200 illisible n'est pas « aucune bibliothèque » : sans tableau, la lecture échoue et la dernière liste reste
        // (sinon `poserBibliotheques([])` retirait les catégories de toutes les bibliothèques — relecture de 15d597e).
        let illisible = ErreurServeur(statut: nil, message: "Réponse illisible du serveur")
        do {
            guard let t = try await compte.rest("GET", q).json?.tableau else { throw illisible }
            rows = t
        } catch let e as ErreurServeur where e.message == illisible.message {
            throw e
        } catch {
            guard let t = try await compte.rest("GET", q.replacingOccurrences(of: ",ai_ok", with: "")).json?.tableau else { throw illisible }
            rows = t
        }
        var par: [String: BibliothequePartagee] = [:]
        for r in rows {
            guard let id = r["library_id"].chaine, GardeFous.idSur(id), !GardeFous.cleInterdite(id), !attente.contains(id), r["libraries"].objet != nil else { continue }
            let role = BibliothequePartagee.Role(rawValue: r["role"].chaine ?? "") ?? .lecteur
            if let c = par[id], c.role.rang >= role.rang { continue }
            par[id] = BibliothequePartagee(id: id, nom: String((r["libraries"]["name"].chaine ?? "").prefix(120)), role: role,
                                           sansIA: r["libraries"]["ai_ok"] == .bool(false))
        }
        try memeCompte()
        bibliotheque.poserBibliotheques(Array(par.values))
        administrateur = (try? await compte.rpc("is_app_admin")) == .bool(true)
    }

    /// `inviteAnswer` (A685, A710) : Rejoindre ou Refuser. Rend le message à dire ; seul « ok » est un succès — une
    /// invitation retirée entre-temps (`not_found`) le dit et disparaît. Rejoindre relance un passage : le contenu arrive.
    public enum Reponse: Sendable, Equatable { case rejointe, refusee, introuvable, nonPrise, echec(String) }
    @discardableResult
    public func repondre(_ i: Invitation, accepter: Bool) async -> Reponse {
        let r: JSON?
        do { r = try await compte.rpc("answer_invitation", ["p_library": .string(i.id), "p_accept": .bool(accepter)]) }
        catch { return .echec(ProblemeSynchro.de(error, etape: "invitation").titre) }
        if r == .string("refused") { return .nonPrise }
        invitations.removeAll { $0.id == i.id }
        guard r == .string("ok") else { return .introuvable }
        if accepter { await passer(); return .rejointe }
        return .refusee
    }

    // MARK: Tirage

    static func enc(_ s: String) -> String {
        var ok = CharacterSet.alphanumerics; ok.insert(charactersIn: "-._~")
        return s.addingPercentEncoding(withAllowedCharacters: ok) ?? s
    }

    private func legere(_ j: JSON) -> Synchro.Legere? {
        guard let id = j["id"].chaine else { return nil }
        return Synchro.Legere(id: id, maj: j["updated_at"].chaine.flatMap(Horodatage.ms) ?? 0,
                              supprimee: j["deleted_at"].chaine != nil, bibliotheque: j["library_id"].chaine)
    }

    /// Une suppression récente, dans un espace où j'écris, a besoin de ses données : elle va dans la corbeille (A1170).
    private func corbeille(_ r: Synchro.Legere, ligne: JSON) -> Bool {
        guard r.supprimee, let d = ligne["deleted_at"].chaine.flatMap(Horodatage.ms) else { return false }
        return Corbeille.contient(supprimeLe: d, maintenant: Date.now.timeIntervalSince1970 * 1000, jours: bibliotheque.joursCorbeille)
            && bibliotheque.peutModifier(r.bibliotheque)
    }

    /// `_pullTable` : la page légère d'abord, puis les seules lignes à rapatrier, par lots bornés en octets ; le
    /// curseur s'écrit après chaque lot ; puis le repêchage de complétude (`pullMissedIds`). Rend les conflits.
    func tirer(_ table: String) async throws -> [String] {
        let cur = bibliotheque.curseur(table)
        var maxTs = cur.flatMap(Horodatage.ms) ?? 0
        var since = cur.flatMap(Horodatage.ms).map { Horodatage.iso($0 - 2000) } ?? "1970-01-01T00:00:00.000Z"
        var conflits: [String] = []
        var k = 1
        let leger = "id,updated_at,deleted_at,library_id"
        var fait = 0, total = 0
        let quoi = table == "protocols" ? "protocoles" : "aides"
        var lus = Set<String>(), entier = false   // le premier tirage lit tout : sa liste vaut celle de la relecture
        defer { progres = nil }
        func rapatrier(_ ids: [String]) async throws {
            var i = 0
            total += ids.count
            while i < ids.count {
                let lot = Array(ids[i..<min(ids.count, i + k)]); i += lot.count
                let r = try await compte.rest("GET", "/rest/v1/\(table)?select=*&id=in.(" + lot.joined(separator: ",") + ")", delai: 120)
                conflits += bibliotheque.appliquerLignes(r.json?.tableau ?? [], table: table)
                k = Synchro.lot(k, taille: r.taille, cible: Synchro.lotOctets, max: 60)
                fait += lot.count
                progres = Progres(quoi: quoi, fait: fait, total: total, octets: 0, octetsTotal: 0)
            }
        }
        for _ in 0..<50 {
            let recue = try await compte.rest("GET", "/rest/v1/\(table)?select=\(leger)&updated_at=gt.\(Self.enc(since))&order=updated_at.asc&limit=1000").json?.tableau
            let page = recue ?? []
            for j in page { if let id = j["id"].chaine { lus.insert(id) } }
            let locales = bibliotheque.locales(table)
            var aPrendre: [String] = [], directes: [JSON] = []
            for j in page {
                guard let r = legere(j), GardeFous.idSur(r.id), !GardeFous.cleInterdite(r.id) else { continue }
                if r.supprimee {
                    if corbeille(r, ligne: j) && (locales[r.id].map { !$0.supprime || r.maj > $0.maj } ?? true) { aPrendre.append(r.id) }
                    else { directes.append(j) }
                } else if locales[r.id].map({ r.maj > $0.maj }) ?? true { aPrendre.append(r.id) }
            }
            bibliotheque.dejaAuServeur(page.compactMap(legere).filter { !$0.supprimee }.map { ($0.id, $0.maj) }, table: table)
            if !directes.isEmpty { conflits += bibliotheque.appliquerLignes(directes, table: table) }
            try await rapatrier(aPrendre)
            for j in page { if let t = j["updated_at"].chaine.flatMap(Horodatage.ms), t > maxTs { maxTs = t } }
            if maxTs > 0 { bibliotheque.poserCurseur(table, Horodatage.iso(maxTs)) }
            if page.count < 1000 { entier = recue != nil; break }
            let next = Horodatage.iso(maxTs)
            if next == since { break }
            since = next
        }
        if cur == nil, entier, table == "cognitive_aids", !lus.isEmpty {
            try memeCompte()
            bibliotheque.retirerExemplesDIci(presents: lus)
        }
        if cur != nil {
            var manquees: [String] = [], apres = "", presents = Set<String>(), complet = false
            for _ in 0..<50 {
                // Un 200 qui n'est pas un tableau (page d'un portail Wi-Fi, d'un proxy) n'est PAS une liste vide : la
                // lecture s'arrête, incomplète, et rien ne part (relecture de 15d597e).
                guard let rows = try await compte.rest("GET", "/rest/v1/\(table)?select=\(leger)&order=id.asc" + (apres.isEmpty ? "" : "&id=gt." + Self.enc(apres)) + "&limit=1000").json?.tableau else { break }
                let L = rows.compactMap(legere)
                for j in rows { if let id = j["id"].chaine { presents.insert(id) } }
                bibliotheque.dejaAuServeur(L.filter { !$0.supprimee }.map { ($0.id, $0.maj) }, table: table)
                let brut = Dictionary(rows.compactMap { j in j["id"].chaine.map { ($0, j) } }, uniquingKeysWith: { a, _ in a })
                manquees += Synchro.manquees(L, locales: bibliotheque.locales(table)) { r in self.corbeille(r, ligne: brut[r.id] ?? .null) }
                if rows.count < 1000 { complet = true; break }
                apres = rows.last?["id"].chaine ?? ""   // la dernière ligne BRUTE (comme la PWA) : `L` est filtrée
                if apres.isEmpty { break }
            }
            try await rapatrier(manquees)
            // `_reconcileTable` (A796) : la liste lue en ENTIER, ce qui n'y est plus part de l'appareil — une bibliothèque
            // dont l'accès a été retiré ne restait pas (essai de V, 29/12/2026). Une lecture coupée n'efface rien ; ni
            // une liste d'un autre compte ; ni une liste vide tant que je suis membre d'une bibliothèque (ses
            // suppressions y laissent des tombes : le vide total n'est pas crédible).
            if complet, !(presents.isEmpty && !bibliotheque.envoi.rangs.isEmpty) {
                try memeCompte()   // une liste lue avec le jeton d'un autre compte n'est pas la mienne : le passage s'arrête
                bibliotheque.retirerAbsents(table: table, presents: presents)
                bibliotheque.revoirPerso(table: table, presents: presents)
                if table == "cognitive_aids", !presents.isEmpty { bibliotheque.retirerExemplesDIci(presents: presents) }
            }
        }
        return conflits
    }

    // MARK: Rangement (`_syncCats`)

    /// Un document par espace : Perso (`personal:<uid>`) et chaque bibliothèque (`lib:<id>`). On joint ce
    /// qui a changé des deux côtés (A2130), sinon le plus récent gagne ; on
    /// n'envoie une bibliothèque que si l'on y écrit. Un document illisible n'arrête pas les autres.
    func rangement(_ moi: String) async throws {
        var premiere: Error?
        for cle in bibliotheque.espacesRangement {
            let scope = cle.isEmpty ? "personal:" + moi : "lib:" + cle
            // Une réponse illisible n'est pas « rien là-bas » : seul un tableau vide permet d'envoyer sans avoir reçu.
            guard let rows = (try? await compte.rest("GET", "/rest/v1/category_sets?select=*&scope_key=eq." + Self.enc(scope)))?.json?.tableau
            else { continue }
            let distant = rows.first
            let local = bibliotheque.envoi.catsMaj[cle] ?? 0
            let jamaisVu = bibliotheque.envoi.catsSig[cle] == nil
            if let d = distant, let t = d["updated_at"].chaine.flatMap(Horodatage.ms), t > local || jamaisVu || bibliotheque.rangementSale(cle) {
                let doc: JSON = d["data"].objet != nil ? d["data"] : [:]
                // Rangé ici depuis le dernier accord : les deux se joignent, quelle que soit l'heure (A2130).
                if bibliotheque.rangementSale(cle), bibliotheque.rangementABase(cle) { bibliotheque.rangementJoint(cle, doc: doc, le: t) }
                else if t > local || jamaisVu { bibliotheque.rangementRecu(cle, doc: doc, le: t) }
                // Reçu tel quel : rien à renvoyer. Des préférences posées avant ce premier document s'y sont fusionnées :
                // il repart dans le même passage.
                if !bibliotheque.rangementSale(cle) { continue }
            }
            guard bibliotheque.peutModifier(cle.isEmpty ? nil : cle), distant == nil || bibliotheque.rangementSale(cle) else { continue }
            // Relu ici : un document reçu juste au-dessus a avancé la date. Datée d'avant lui, la copie d'ici était tenue pour
            // plus ancienne que le serveur, et le geste suivant (une collection supprimée) était défait par son retour.
            let date = bibliotheque.envoi.catsMaj[cle] ?? 0
            let le = date > 0 ? date : Date.now.timeIntervalSince1970 * 1000
            let doc = bibliotheque.rangementAEnvoyer(cle), sig = bibliotheque.sigRangement(cle)
            let ligne: JSON = ["scope_key": .string(scope), "owner": .string(moi), "library_id": cle.isEmpty ? .null : .string(cle),
                               "data": doc, "updated_at": .string(Horodatage.iso(le))]
            do {
                _ = try await compte.rest("POST", "/rest/v1/category_sets", .array([ligne]),
                                          entetes: ["Prefer": "resolution=merge-duplicates,return=minimal"])
                bibliotheque.rangementEnvoye(cle, doc: doc, sig: sig, le: le)
            } catch where Self.refus(error) { if premiere == nil { premiere = error } }   // les autres espaces continuent
        }
        if let premiere { throw premiere }
    }

    // MARK: Suivi (`_syncSuivi`)

    /// Volume minuscule : tiré depuis le curseur (moins une minute), puis l'envoi de ce qui a changé ici. Une panne du
    /// suivi n'arrête pas la synchro (la PWA l'attrape de même).
    func suivi() async throws {
        bibliotheque.releverEnEntierSiDu()
        let cur = bibliotheque.envoi.suiviCurseur
        let rows = try await compte.rest("GET", "/rest/v1/aid_followups?select=id,library_id,entity_id,kind,body,task,author,deleted,updated_at&order=updated_at.asc&limit=1000"
                                         + (cur.isEmpty ? "" : "&updated_at=gte." + Self.enc(cur))).json?.tableau ?? []
        bibliotheque.suiviRecu(rows)
        if let last = rows.last?["updated_at"].chaine.flatMap(Horodatage.ms) { bibliotheque.poserCurseurSuivi(Horodatage.iso(last - 60000)) }
        let env = bibliotheque.suiviAEnvoyer
        guard !env.isEmpty else { return }
        _ = try await parLots(env, "/rest/v1/aid_followups", lot: 500, ligne: { Synchro.suiviLigne($0.0, supprime: $0.1) },
                              partis: bibliotheque.suiviEnvoyes)
    }

    // MARK: État personnel (`_syncEtat`)

    /// Les clés lues et écrites ici : « Reprendre » (`repr`, A1553), la veille (`veille`, A875, A1523) et les réglages de l'IA
    /// (`ia`, A2203 : jamais la clé, que seul le serveur garde). Au premier passage, ce que l'appareil a déjà part.
    func etatPersonnel(_ moi: String) async throws {
        guard !etatKo else { return }
        // Une fois par appareil, tout est relu : ses versions d'avant passaient le curseur sur une veille qu'elles ne lisaient pas.
        let cur = bibliotheque.etatCurseur
        let rows: [JSON]
        do {
            rows = try await compte.rest("GET", "/rest/v1/user_state?select=k,data,updated_at&order=updated_at.asc"
                                         + (cur.isEmpty ? "" : "&updated_at=gt." + Self.enc(cur))).json?.tableau ?? []
        } catch let e as ErreurServeur where e.statut == 404 { etatKo = true; return }
        try memeCompte()   // lu avec le jeton d'un autre compte connecté entre-temps, rien n'entre ici (A2162)
        var last = bibliotheque.envoi.etatCurseur, vues: Set<String> = [], termes = false
        for r in rows {
            if let u = r["updated_at"].chaine, u > last { last = u }
            guard let k = r["k"].chaine, r["data"].objet != nil else { continue }
            switch k {
            case "repr": vues.insert(k); bibliotheque.etatReprendreRecu(r["data"])
            case "veille": vues.insert(k); if bibliotheque.veilleRecue(r["data"]) { termes = true }
            case "ia": vues.insert(k); bibliotheque.iaRecue(r["data"])
            case "lec": vues.insert(k); bibliotheque.lecturesRecues(r["data"])
            case "appr": vues.insert(k); bibliotheque.revisionRecue(r["data"])
            default: break
            }
        }
        if cur.isEmpty { bibliotheque.etatRelu(vues: vues) }
        if last != bibliotheque.envoi.etatCurseur { bibliotheque.poserCurseurEtat(last) }
        bibliotheque.veilleConfrontee(); bibliotheque.iaConfrontee()
        if termes { surTermesVeille?() }
        // Chacune à part : un serveur dont le schéma n'a pas été rejoué refuse une clé (400), l'autre partirait avec elle.
        for k in EtatEnvoi.clesEtat where bibliotheque.envoi.etatSale.contains(k) && !etatRefuse.contains(k) {
            let d = bibliotheque.etatDuCompte(k)
            do {
                _ = try await compte.rest("POST", "/rest/v1/user_state?on_conflict=user_id,k",
                                          .array([["user_id": .string(moi), "k": .string(k), "data": d]]),
                                          entetes: ["Prefer": "resolution=merge-duplicates,return=minimal"])
                bibliotheque.etatEnvoye(k, d)
            } catch let e as ErreurServeur where e.statut == 400 { etatRefuse.insert(k) }
        }
    }

    /// L'état du compte seul, relu puis envoyé, entre deux passages (A2206) : avant une lecture d'office, ce qu'un autre
    /// appareil vient de lire ; après, notre marque. Un passage en route finit d'abord. Faux : on ne sait pas, donc on ne lit pas.
    public func releverEtat() async -> Bool { await aPart { try await self.etatPersonnel($0) } }
    /// Les textes « À traiter » seuls, de même : dès qu’un texte est demandé, rendu, intégré ou retiré.
    public func releverTextes() async { _ = await aPart { try await self.textes($0) } }
    private func aPart(_ f: (String) async throws -> Void) async -> Bool {
        for _ in 0..<150 where enVol { try? await Task.sleep(for: .milliseconds(200)) }
        guard !enVol, !bibliotheque.attendLeDisque, bibliotheque.sessions.isEmpty, let s = compte.session else { return false }
        enVol = true; compteDuPassage = s.utilisateur
        defer { enVol = false; if encore { encore = false; Task { await self.rejouer() } } }
        do { await compte.frais(); try memeCompte(); try await f(s.utilisateur); return true } catch { return false }
    }

    // MARK: Les textes de l'IA (`ia_textes`, A2222)

    /// Une ligne par texte : la liste légère d'abord, puis le contenu de ce qui manque ici ; ensuite, un par un, ce qui a changé.
    func textes(_ moi: String) async throws {
        guard !textesKo else { return }
        let rows: [JSON]
        do {
            rows = try await compte.rest("GET", "/rest/v1/ia_textes?select=id,updated_at,m:data->m,fin:data->fin&order=updated_at.asc&limit=200"
                                         + (bibliotheque.curseurTextes.isEmpty ? "" : "&updated_at=gt." + Self.enc(bibliotheque.curseurTextes))).json?.tableau ?? []
        } catch let e as ErreurServeur where e.statut == 404 { textesKo = true; return }
        try memeCompte()
        for r in rows {
            guard let id = r["id"].chaine else { continue }
            if (r["fin"].nombre ?? 0) != 0 { bibliotheque.texteRecu(id, ["m": r["m"], "fin": 1]) }
            else if bibliotheque.texteAttendu(id, m: r["m"].nombre ?? 0) { try await relireTexte(id) }
            if let u = r["updated_at"].chaine { bibliotheque.poserCurseurTextes(u) }
        }
        for t in bibliotheque.textesAEnvoyer where textesRefuses[t.id] != t.m {
            do {
                let r = try await compte.rest("POST", "/rest/v1/ia_textes?on_conflict=user_id,id&select=id",
                                              .array([["user_id": .string(moi), "id": .string(t.id), "data": t.data]]),
                                              entetes: ["Prefer": "resolution=merge-duplicates,return=representation"], delai: 60)
                // Rien en retour : le compte a plus récent, ou fini. On relit la ligne.
                if r.json?.tableau?.isEmpty == false { bibliotheque.texteEnvoye(t.id, m: t.m) } else { try await relireTexte(t.id) }
            } catch let e as ErreurServeur where e.statut == 404 { textesKo = true; return }
            catch where Self.refus(error) { textesRefuses[t.id] = t.m }   // trop de textes au compte : il reste ici
        }
    }
    private func relireTexte(_ id: String) async throws {
        let L = try await compte.rest("GET", "/rest/v1/ia_textes?select=id,data&id=in.(" + Self.enc(id) + ")", delai: 60).json?.tableau ?? []
        try memeCompte()
        for r in L { bibliotheque.texteRecu(id, r["data"]) }
    }

    // MARK: « Lu » partagé (`_syncVlu`, A892)

    /// Ce que les éditeurs de mes bibliothèques ont décidé depuis mon curseur, puis mes gestes en attente.
    func equipeVeille() async throws {
        guard !equipeKo else { return }
        let miennes = bibliotheque.envoi.partagees.map(\.id).filter { bibliotheque.peutModifier($0) && GardeFous.idSur($0) && !GardeFous.cleInterdite($0) }.sorted()
        bibliotheque.preparerEquipeVeille(miennes)
        guard !miennes.isEmpty else { return }
        let depuis = bibliotheque.equipeVeille.curseur
        var cur = depuis, recus: [(lib: String, pub: String, s: EtatVeille.Issue, a: Double)] = []
        for pg in 0..<20 {
            let rows: [JSON]
            do {
                rows = try await compte.rest("GET", "/rest/v1/veille_lu?select=library_id,pub,s,updated_at&order=updated_at.asc,library_id.asc,pub.asc&limit=1000&offset=\(pg * 1000)"
                                             + (depuis.isEmpty ? "" : "&updated_at=gt." + Self.enc(depuis))).json?.tableau ?? []
            } catch let e as ErreurServeur where e.statut == 404 { equipeKo = true; return }
            for r in rows {
                guard let l = r["library_id"].chaine, miennes.contains(l), let p = r["pub"].chaine, Veille.cle(p), let s = EquipeVeille.issue(r["s"].chaine) else { continue }
                let u = r["updated_at"].chaine ?? ""
                if u > cur { cur = u }
                recus.append((l, p, s, Horodatage.ms(u) ?? 0))
            }
            if rows.count < 1000 { break }
        }
        bibliotheque.equipeVeilleRecue(recus, curseur: cur)
        let L = bibliotheque.equipeVeille.aEnvoyer.sorted().prefix(500).compactMap { k -> (cle: String, l: String, p: String, s: EtatVeille.Issue)? in
            guard let (l, p) = EquipeVeille.separer(k), let e = bibliotheque.equipeVeille.st[l]?[p] else { return nil }
            return (k, l, p, e.s)
        }
        guard !L.isEmpty else { return }
        var refus = false
        do {
            _ = try await compte.rest("POST", "/rest/v1/veille_lu?on_conflict=library_id,pub",
                                      .array(L.map { ["library_id": .string($0.l), "pub": .string($0.p), "s": .string($0.s.rawValue)] }),
                                      entetes: ["Prefer": "resolution=merge-duplicates,return=minimal"])
        } catch let e as ErreurServeur where [400, 401, 403, 409].contains(e.statut) { refus = true }
        bibliotheque.equipeVeilleEnvoyee(L.map { ($0.cle, $0.s) }, refus: refus)
    }

    // MARK: Fichiers (`_syncAttachments`)

    /// Les fichiers que le serveur a refusés (taille, type, droit) : plus renvoyés pendant ce lancement.
    @ObservationIgnored private var refuses: [String: ErreurServeur] = [:]
    /// Les dossiers du stockage déjà vérifiés pendant ce lancement (`_attVu`, A767).
    @ObservationIgnored private var dossiersVus: Set<String> = []

    /// `_attVu` (A767) : ce qui est noté « envoyé » se vérifie, une fois par lancement et par dossier, sur la liste du
    /// serveur ; ce qui manque est oublié, donc renvoyé. Un échec de liste ne bloque rien (on réessaiera au lancement
    /// suivant), et ne fait rien oublier.
    func verifierDossiers() async {
        for d in bibliotheque.dossiersEnvoyes.subtracting(dossiersVus).sorted() {
            var noms = Set<String>(), ok = true
            for off in stride(from: 0, to: 20_000, by: 1000) {
                let corps: JSON = ["prefix": .string(d), "limit": 1000, "offset": .number(Double(off)), "sortBy": ["column": "name", "order": "asc"]]
                guard let j = try? await compte.rest("POST", "/storage/v1/object/list/attachments", corps).json?.tableau else { ok = false; break }
                for x in j { if let n = x["name"].chaine { noms.insert(n) } }
                if j.count < 1000 { break }
            }
            guard ok else { continue }
            dossiersVus.insert(d)
            bibliotheque.verifierDossier(d, noms: noms)
        }
    }

    /// Documents PDF et vidéos : ce qui est ici et que le serveur n'a pas à son chemin part, dans l'espace de l'élément
    /// qui le cite et où l'on écrit (jamais par un lecteur) ; ce qui est cité et manque ici se cherche dans les espaces
    /// qui le citent, bibliothèques d'abord. Rien ne s'efface sur le serveur d'ici (première passe).
    func fichiers(_ moi: String) async throws {
        var premiere: Error?
        let cites = bibliotheque.fichiersCites
        let attendus = cites.filter { !bibliotheque.fichierPresent($0) && !enRepit($0.id) && refuses[$0.id] == nil }
        let ids = Set(attendus.map(\.id))
        var p = Progres(quoi: "documents", fait: 0, total: attendus.count, octets: 0, octetsTotal: attendus.reduce(0) { $0 + $1.taille })
        let grosse = p.gros
        coupee = nil
        if p.total > 0 { progres = p }
        defer { progres = nil }
        imagesTentees = []
        var file = cites
        while !file.isEmpty {
            // A2113 : ce qui est ouvert passe devant, TOUTES files confondues. Sur un réseau lent, les images du protocole qu'on
            // lit attendaient que tous les documents du compte soient arrivés.
            if !ids.isEmpty {
                do { try await images(moi, ouvertes: true) }
                catch { if grosse { coupee = .init(quoi: "documents", reste: p.total - p.fait) }; throw error }
            }
            let ouverts = Set(bibliotheque.aLEcran.compactMap { bibliotheque.element($0) }.flatMap { e -> [String] in
                if case .protocole(let p) = e { return e.commun.documents.map(\.id) + p.videos.map(\.id) }
                return e.commun.documents.map(\.id)
            })
            let f = file.remove(at: file.firstIndex { ouverts.contains($0.id) } ?? 0)
            var recu = false   // seul le reçu compte ; ce qui n'est nulle part sort du total (A2111)
            defer { if ids.contains(f.id) { if recu { p.fait += 1; p.octets += f.taille } else { p.total -= 1; p.octetsTotal -= f.taille }; progres = p } }
            // Refusé, il ne se renvoie pas de la session, mais il se dit tant qu'il est cité : sans un mot, on croyait le
            // document chez ses collègues (A2085).
            if let e = refuses[f.id] { if premiere == nil { premiere = e }; continue }
            let ext = Synchro.extension_(f.mime)
            let connu = bibliotheque.envoi.fichiers[f.id]
            if bibliotheque.fichierPresent(f) {
                if let c = connu, f.espaces.contains(where: { Synchro.chemin(espace: $0, moi: moi, id: f.id, ext: ext) == c }) { continue }
                // Une bibliothèque d'abord : un document cité aussi au Perso doit atteindre ses membres.
                guard let esp = f.espaces.first(where: { $0 != nil && bibliotheque.peutModifier($0) }) ?? f.espaces.first(where: { bibliotheque.peutModifier($0) }),
                      let d = bibliotheque.fichier(f) else { continue }
                let chemin = Synchro.chemin(espace: esp, moi: moi, id: f.id, ext: ext)
                do {
                    _ = try await compte.stockage("POST", chemin, corps: d, type: f.mime ?? "application/pdf")
                    bibliotheque.fichierEnvoye(f.id, chemin: chemin)
                } catch let e as ErreurServeur where [400, 403, 413, 415].contains(e.statut ?? 0) {
                    refuses[f.id] = e; if premiere == nil { premiere = e }   // trop lourd, type refusé, espace plein, droit perdu
                } catch { if await reseauMort(error) { throw error }; if premiere == nil { premiere = error } }
            } else {
                if enRepit(f.id) { continue }
                let chemins = (f.espaces.filter { $0 != nil } + f.espaces.filter { $0 == nil })
                    .map { Synchro.chemin(espace: $0, moi: moi, id: f.id, ext: ext) }
                var trouve = false
                for c in chemins {
                    do {
                        let d = try await compte.stockage("GET", c)
                        bibliotheque.fichierRecu(f, d, chemin: c); trouve = true; recu = true; break
                    } catch let e as ErreurServeur where [400, 404].contains(e.statut ?? 0) {
                        continue
                    } catch { if await reseauMort(error) { if grosse { coupee = .init(quoi: "documents", reste: p.total - p.fait) }; throw error }; if premiere == nil { premiere = error }; trouve = true; break }
                }
                if !trouve { absent(f.id) }
            }
        }
        if let premiere { throw premiere }
    }

    // MARK: Notes personnelles (`_syncNotes`)

    /// Volume minuscule : tout est relu à chaque passage (pas de curseur), puis les notes modifiées ici partent.
    func notesPerso(_ moi: String) async throws {
        if let rows = try? await compte.rest("GET", "/rest/v1/aid_notes?select=fiche_id,note,updated_at").json?.tableau {
            bibliotheque.notesRecues(rows.compactMap { r in
                guard let id = r["fiche_id"].chaine else { return nil }
                return (id, r["note"].chaine ?? "", Horodatage.ms(r["updated_at"].chaine ?? "") ?? 0)
            })
        }
        let lot = bibliotheque.notesAEnvoyer
        guard !lot.isEmpty else { return }
        _ = try await parLots(lot, "/rest/v1/aid_notes", lot: 500, ligne: {
            ["user_id": .string(moi), "fiche_id": .string($0.id), "note": .string($0.note.texte), "updated_at": .string(Horodatage.iso($0.note.a))]
        }, partis: bibliotheque.notesEnvoyees)
    }

    // MARK: Historique de sessions (`_pullSessions`, `_pushSessions`)

    /// Rien ne monte ni ne descend tant que le compte n'a pas choisi (`prefs.syncSessions`, lu après le rangement). Le
    /// garde est ICI, en tête : un chemin d'appel ajouté demain en hérite. Tirage depuis le curseur (une minute de
    /// marge), puis les sessions terminées que le serveur n'a pas, et les tombes.
    @ObservationIgnored private var histAbsente = false
    func historique(_ moi: String) async throws {
        guard bibliotheque.historiqueSuitLeCompte, !histAbsente else { return }
        var cu = bibliotheque.envoi.sessCurseur
        let depuis = cu.isEmpty ? "" : Horodatage.iso((Horodatage.ms(cu) ?? 0) - 60_000)
        for page in 0..<40 {
            var q = "/rest/v1/sessions?select=id,data,exercise,updated_at,deleted_at&order=updated_at.asc,id.asc&limit=200&offset=\(page * 200)"
            if !depuis.isEmpty { q += "&updated_at=gte." + Self.enc(depuis) }
            let rows: [JSON]
            do { rows = try await compte.rest("GET", q).json?.tableau ?? [] }
            catch let e as ErreurServeur where e.statut == 404 { histAbsente = true; return }
            bibliotheque.historiqueRecu(rows)
            for r in rows { if let u = r["updated_at"].chaine, u > cu { cu = u } }
            if rows.count < 200 { break }
        }
        bibliotheque.poserCurseurHistorique(cu)
        let env = bibliotheque.historiqueAEnvoyer, tombes = bibliotheque.envoi.sessTombes
        guard !env.isEmpty || !tombes.isEmpty else { return }
        let maintenant = Date.now.timeIntervalSince1970 * 1000
        var lignes: [(JSON, String, Double?)] = env.map { (Bibliotheque.ligneHistorique($0, proprietaire: moi, maintenant: maintenant), $0.id,
                                                           ($0.enregistreeLe.timeIntervalSince1970 * 1000).rounded()) }
        lignes += tombes.map { (Bibliotheque.tombeHistorique($0.key, le: max($0.value, maintenant), proprietaire: moi), $0.key, nil) }
        _ = try await parLots(lignes, "/rest/v1/sessions?on_conflict=id", lot: 50, ligne: \.0) { lot in
            var v: [String: Double] = [:], t: [String] = []
            for (_, id, ver) in lot { if let ver { v[id] = ver } else { t.append(id) } }
            bibliotheque.historiqueEnvoye(v, tombes: t)
        }
    }

    // MARK: Annotations des PDF (`_syncAnn`, A1492-A1494)

    /// Tirage incrémental (curseur `updated_at`, une minute de marge ; repart de zéro quand mes bibliothèques changent),
    /// fusion par document (`annFusion` : le plus récent gagne, un geste d'ici plus récent n'est jamais écrasé) ; puis les
    /// annotations des bibliothèques quittées disparaissent, et les gestes en attente partent (`annEnvoi`). Un refus
    /// (rôle perdu) laisse le geste sur l'appareil sans le renvoyer.
    @ObservationIgnored private var annAbsente = false
    /// Ce que le dernier passage complet a apporté d'un autre compte à un document (A1547) : le document ouvert le dit.
    public struct Arrivees: Sendable, Equatable { public var att: String; public var a: Int; public var r: Int; public var n: Int }
    public private(set) var annotationsNeuves: Arrivees?
    func annotations(_ moi: String) async throws {
        guard !annAbsente else { return }
        let libs = Set(bibliotheque.envoi.partagees.map(\.id)), sig = libs.sorted().joined(separator: ",")
        var cu = bibliotheque.envoi.annLibs == sig ? bibliotheque.envoi.annCurseur : ""
        let depuis = cu.isEmpty ? "" : Horodatage.iso((Horodatage.ms(cu) ?? 0) - 60_000)
        var par: [String: [LigneAnnotation]] = [:]
        for page in 0..<40 {
            var q = "/rest/v1/pdf_annotations?select=id,att_id,library_id,owner,author,data,deleted,updated_at&order=updated_at.asc,id.asc&limit=500&offset=\(page * 500)"
            if !depuis.isEmpty { q += "&updated_at=gte." + Self.enc(depuis) }
            let rows: [JSON]
            do { rows = try await compte.rest("GET", q).json?.tableau ?? [] }
            catch let e as ErreurServeur where e.statut == 404 { annAbsente = true; return }
            for r in rows {
                guard let att = r["att_id"].chaine, GardeFous.idSur(att), !GardeFous.cleInterdite(att), let id = r["id"].chaine else { continue }
                if let u = r["updated_at"].chaine, u > cu { cu = u }
                let lib = r["library_id"].chaine
                if let lib, !libs.contains(lib) { continue }
                par[att, default: []].append(LigneAnnotation(id: id, lib: lib, owner: r["owner"].chaine, author: r["author"].chaine,
                                                             del: r["deleted"] == .bool(true), at: Horodatage.ms(r["updated_at"].chaine ?? "") ?? 0,
                                                             data: r["data"]))
            }
            if rows.count < 500 { break }
        }
        for (att, rows) in par {
            var st = bibliotheque.annotations(de: att)
            let avant = Set(st.a.keys)
            if st.fusion(rows) > 0 {
                bibliotheque.enregistrerAnnotations(st, de: att)
                bibliotheque.calqueRecu(att)
                // A1547 : le document ouvert dit aussi ce que le passage complet lui apporte.
                let n = st.neuves(rows, avant: avant, moi: moi)
                if n.a + n.r > 0 { annotationsNeuves = Arrivees(att: att, a: n.a, r: n.r, n: (annotationsNeuves?.n ?? 0) &+ 1) }
            }
        }
        bibliotheque.poserCurseurAnnotations(cu, libs: sig)
        let roles = Dictionary(bibliotheque.envoi.partagees.map { ($0.id, $0.role.rawValue) }, uniquingKeysWith: { a, _ in a })
        for att in bibliotheque.documentsAnnotes {
            var st = bibliotheque.annotations(de: att)
            let quittees = st.a.filter { if let s = $0.value.s { return !libs.contains(s) } else { return false } }.map(\.key)
            if !quittees.isEmpty {
                for id in quittees { st.a[id] = nil; st.d[id] = nil }
                bibliotheque.enregistrerAnnotations(st, de: att); bibliotheque.calqueRecu(att)
            }
            guard !st.d.isEmpty else { continue }
            try await envoyerAnnotations(att, moi: moi, roles: roles)
        }
    }

    /// `_annPush` : les gestes en attente d'UN document partent (le passage complet, et la relève du document ouvert).
    private func envoyerAnnotations(_ att: String, moi: String, roles: [String: String]) async throws {
        var st = bibliotheque.annotations(de: att)
        guard !st.d.isEmpty else { return }
        let p = st.envoi(att: att, moi: moi, role: { roles[$0] }, le: Date.now.timeIntervalSince1970 * 1000)
        if !p.drop.isEmpty { for id in p.drop { st.d[id] = nil }; bibliotheque.enregistrerAnnotations(st, de: att) }
        guard !p.rows.isEmpty else { return }
        var partis: [EnvoiAnnotation] = []
        // Une refusée (rôle perdu) reste ici et ne se renvoie pas ; elle n'emporte plus les autres de son lot.
        let refusees = try await parLots(p.rows, "/rest/v1/pdf_annotations?on_conflict=id", lot: 100, ligne: { r in
            ["id": .string(r.id), "att_id": .string(r.att), "library_id": r.library.map(JSON.string) ?? .null,
             "data": r.data, "deleted": .bool(r.deleted), "updated_at": .string(r.updatedAt)]
        }, partis: { partis += $0 })
        var fait: [String: Double] = [:]
        for r in partis + refusees { fait[r.id] = p.ids[r.id] }
        var apres = bibliotheque.annotations(de: att)
        for (id, t) in fait where apres.d[id] == t { apres.d[id] = nil }
        bibliotheque.enregistrerAnnotations(apres, de: att)
    }

    // MARK: La relève du document ouvert (`_annDoc`, A1504)

    /// Le curseur de chaque document relevé, pour cette session de l'app.
    @ObservationIgnored private var annCu: [String: String] = [:]
    @ObservationIgnored private var releve = Set<String>()
    /// Tant qu'un PDF est ouvert : ce document seul, filtré au serveur, depuis ce que le passage complet a déjà tiré puis
    /// depuis la dernière relève ; nos gestes partent d'abord si `envoyer`. Rend les annotations et réponses arrivées
    /// d'un autre compte, jusque-là inconnues ici (`annNeuves`). Sans compte, serveur pas à jour, ou une relève déjà en
    /// vol pour ce document : rien (nil). Une erreur réseau ne dit rien non plus : la prochaine relève reprendra.
    public func releverDocument(_ att: String, envoyer: Bool) async -> (a: Int, r: Int)? {
        guard let s = compte.session, !annAbsente, GardeFous.idSur(att), !GardeFous.cleInterdite(att),
              !releve.contains(att) else { return nil }
        releve.insert(att); defer { releve.remove(att) }
        let moi = s.utilisateur
        let partagees = bibliotheque.envoi.partagees
        let libs = Set(partagees.map(\.id)), sig = libs.sorted().joined(separator: ",")
        if envoyer {
            let roles = Dictionary(partagees.map { ($0.id, $0.role.rawValue) }, uniquingKeysWith: { a, _ in a })
            try? await envoyerAnnotations(att, moi: moi, roles: roles)
        }
        // La première relève d'un document le lit en entier : ce qui est arrivé derrière le curseur du compte compris (A2084).
        let cu = annCu[att] ?? ""
        let depuis = cu.isEmpty ? "" : Horodatage.iso((Horodatage.ms(cu) ?? 0) - 60_000)
        var dernier = cu
        var rows: [LigneAnnotation] = []
        for page in 0..<20 {
            var q = "/rest/v1/pdf_annotations?select=id,att_id,library_id,owner,author,data,deleted,updated_at&att_id=eq." + Self.enc(att)
                + "&order=updated_at.asc,id.asc&limit=500&offset=\(page * 500)"
            if !depuis.isEmpty { q += "&updated_at=gte." + Self.enc(depuis) }
            let L: [JSON]
            do { L = try await compte.rest("GET", q).json?.tableau ?? [] }
            catch let e as ErreurServeur where e.statut == 404 { annAbsente = true; return nil }
            catch { return nil }
            for r in L where r["att_id"].chaine == att {
                guard let id = r["id"].chaine else { continue }
                if let u = r["updated_at"].chaine, u > dernier { dernier = u }
                let lib = r["library_id"].chaine
                if let lib, !libs.contains(lib) { continue }
                rows.append(LigneAnnotation(id: id, lib: lib, owner: r["owner"].chaine, author: r["author"].chaine,
                                            del: r["deleted"] == .bool(true), at: Horodatage.ms(r["updated_at"].chaine ?? "") ?? 0,
                                            data: r["data"]))
            }
            if L.count < 500 { break }
        }
        annCu[att] = dernier
        guard !rows.isEmpty else { return (0, 0) }
        var st = bibliotheque.annotations(de: att)
        let avant = Set(st.a.keys)
        guard st.fusion(rows) > 0 else { return (0, 0) }
        bibliotheque.enregistrerAnnotations(st, de: att)
        bibliotheque.calqueRecu(att)
        return st.neuves(rows, avant: avant, moi: moi)
    }

    // MARK: Images en fichiers (`imgStrip`, A766)

    /// Avant sa ligne, chaque image d'un élément monte en fichier à son chemin ; la ligne ne l'allège qu'une fois le fichier
    /// confirmé. Un échec laisse l'image dans la ligne, rien de plus (elle repartira au passage suivant).
    func envoyerImages(_ e: Element, moi: String) async {
        for im in e.commun.images {
            guard let mime = Synchro.typeImage(im.donnees), let ext = Synchro.typesImage[mime],
                  let octets = Images.octets(im.donnees) else { continue }
            let c = Synchro.chemin(espace: e.commun.bibliotheque, moi: moi, id: im.id, ext: ext)
            let fp = Synchro.empreinteImage(im.donnees)
            guard bibliotheque.envoi.imgCarte[c] != fp else { continue }
            do { _ = try await compte.stockage("POST", c, corps: octets, type: mime); bibliotheque.imageEnFichier(c, empreinte: fp) }
            catch { continue }
        }
    }

    // MARK: Images en attente (`imgHydrate`)

    /// Une image arrivée en référence seule (son fichier sur le serveur, A766) se cherche dans l'espace de son élément,
    /// puis au Perso, puis dans les autres bibliothèques qu'on lit (A1560 : copié dans Perso avant d'avoir reçu ses images,
    /// un élément les cherchait là où elles n'ont jamais été) ; introuvable partout, elle attend (`absent`). Une panne n'arrête rien : elle reviendra.
    /// `ouvertes` (A2113) : seulement celles de ce qui est à l'écran ou en session, une tentative chacune, entre deux documents.
    func images(_ moi: String, ouvertes: Bool = false) async throws {
        func devant(_ x: Bibliotheque.ImageAttendue) -> Bool { bibliotheque.aLEcran.contains(x.element) || bibliotheque.sessions[x.element] != nil }
        var file = (ouvertes ? bibliotheque.imagesAttendues(de: bibliotheque.aLEcran.union(bibliotheque.sessions.keys)) : bibliotheque.imagesAttendues).filter { !enRepit($0.image.id) && (!ouvertes || (devant($0) && !imagesTentees.contains($0.image.id))) }
        if ouvertes { guard !file.isEmpty else { return }; imagesTentees.formUnion(file.map(\.image.id)) }
        var premiere: Error?
        let ext: [String: String] = ["image/webp": "webp", "image/jpeg": "jpg", "image/png": "png", "image/gif": "gif"]
        defer { bibliotheque.ecrireSerie(fin: true) }
        var p = Progres(quoi: "images", fait: 0, total: file.count, octets: 0, octetsTotal: file.reduce(0) { $0 + $1.image.taille })
        let grosse = p.gros
        if !ouvertes { coupee = nil; if p.total > 0 { progres = p } }
        defer { if !ouvertes { progres = nil } }
        // A781 (`rxPrio`) : les images de ce qui est ouvert, ou en session, passent devant — la place se choisit à chaque tour.
        while !file.isEmpty {
            let x = file.remove(at: file.firstIndex(where: devant) ?? 0)
            var recue = false
            defer { if recue { p.fait += 1; p.octets += x.image.taille } else { p.total -= 1; p.octetsTotal -= x.image.taille }; if !ouvertes { progres = p } }
            let e = ext[x.image.mime] ?? "webp"
            let autres = bibliotheque.envoi.partagees.map(\.id).filter { $0 != x.espace }
            let chemins = ([x.espace] + (x.espace == nil ? [] : [nil]) + autres).map { Synchro.chemin(espace: $0, moi: moi, id: x.image.id, ext: e) }
            var trouve = false
            for c in chemins {
                do {
                    let d = try await compte.stockage("GET", c)
                    trouve = true; recue = true
                    if bibliotheque.imageRecue(x, d, enSerie: true),
                       let el = bibliotheque.aide(x.element).map(Element.aide) ?? bibliotheque.protocole(x.element).map(Element.protocole),
                       let im = el.commun.images.first(where: { $0.id == x.image.id }) {
                        let fp = Synchro.empreinteImage(im.donnees)
                        bibliotheque.imageEnFichier(c, empreinte: fp)   // elle n'a pas à repartir
                        // Trouvée au Perso pour un élément de bibliothèque : elle remonte au chemin de la bibliothèque,
                        // sans quoi ses membres ne la recevraient jamais.
                        let propre = chemins[0]
                        if c != propre, bibliotheque.peutModifier(x.espace) {
                            if (try? await compte.stockage("POST", propre, corps: d, type: x.image.mime)) != nil {
                                bibliotheque.imageEnFichier(propre, empreinte: fp)
                            }
                        }
                    }
                    break
                } catch let er as ErreurServeur where [400, 404].contains(er.statut ?? 0) { continue }
                catch {
                    // Le réseau est tombé : on s'arrête, comme les documents ; la reprise retrouvera ce qui manque (A2111).
                    if await reseauMort(error) { if grosse && !ouvertes { coupee = .init(quoi: "images", reste: p.total - p.fait) }; throw error }
                    if premiere == nil { premiere = error }
                    trouve = true; break
                }
            }
            if !trouve { absent(x.image.id) }
        }
        if let premiere, !ouvertes { throw premiere }   // entre deux documents, elle se redira au passage des images
    }

    // MARK: Sources des lignes (A2152, `_srcRelire`)

    /// Une fois par appareil, avant d'envoyer : les éléments reçus par une version qui ne gardait pas les sources ont la
    /// même date des deux côtés et ne reviendraient jamais d'eux-mêmes. Seuls ceux qui en portent, seules les listes qui
    /// en portent. Un refus du serveur n'arrête pas la synchro (le serveur remet lui-même ce qui manque, A1588) ; on
    /// réessaie aux passages suivants, trois fois par lancement au plus.
    @ObservationIgnored private var relectures = 0
    func relireProvenances() async throws {
        let restent = Synchro.tables.subtracting(bibliotheque.envoi.srcRelues).sorted()
        guard !restent.isEmpty, relectures < 3 else { return }
        for table in restent {
            let porteurs = table == "protocols" ? [("lines", "data-%3Elines=not.is.null")]
                : ["items", "blocks", "timers", "counters"].map { ($0, "data-%3E\($0)=cs." + Self.enc(#"[{"src":[{}]}]"#)) }
            var tout = true
            do {
                for (cle, filtre) in porteurs {
                    var apres = ""
                    for _ in 0..<500 {
                        guard let rows = try await compte.rest("GET", "/rest/v1/\(table)?select=id,updated_at,\(cle):data-%3E\(cle)&\(filtre)&deleted_at=is.null&order=id.asc"
                                                               + (apres.isEmpty ? "" : "&id=gt." + Self.enc(apres)) + "&limit=40", delai: 120).json?.tableau
                        else { throw ErreurServeur(statut: nil, message: "Réponse illisible du serveur") }
                        try memeCompte()
                        if !bibliotheque.completerProvenances(rows, table: table) { tout = false }
                        guard rows.count == 40, let d = rows.last?["id"].chaine else { break }
                        apres = d
                    }
                }
                if tout { bibliotheque.provenancesRelues(table) }
            } catch {
                if await reseauMort(error) { throw error }
                try memeCompte()
                relectures += 1
            }
        }
    }

    // MARK: Envoi

    /// `_pushTable` : ce qui a changé ici, par lots bornés en octets ; un lot refusé repasse ligne par ligne, pour
    /// isoler la fautive. Une ligne trop lourde attend (A1091).
    func envoyer(_ table: String, proprietaire: String) async throws {
        await rendreAuServeur(table)
        func sales() -> [Element] { bibliotheque.aEnvoyer.filter { ($0.estAide ? "cognitive_aids" : "protocols") == table } }
        var els = sales()
        let tombes = bibliotheque.envoi.tombes.filter { $0.value.table == table && bibliotheque.peutModifier($0.value.bibliotheque) }
        for e in els { await envoyerImages(e, moi: proprietaire) }
        // A2109 : juste avant l'envoi, ce qu'un collègue a écrit entre-temps est relu. Plus récent, il remplace (et la copie
        // d'ici est gardée) ; plus ancien, il est gardé avant de céder. Sans cette lecture, rien ne part.
        let ids = Set(els.map(\.id)), liste = els.map(\.id)
        var connues: [String: String] = [:]   // la date là-bas, telle qu'écrite par le serveur
        func retenir(_ rows: [JSON]) { for r in rows { if let id = r["id"].chaine, let u = r["updated_at"].chaine { connues[id] = u } } }
        for i in stride(from: 0, to: liste.count, by: 100) {
            let lot = liste[i..<min(i + 100, liste.count)].joined(separator: ",")
            guard let l = try await compte.rest("GET", "/rest/v1/\(table)?select=id,updated_at,deleted_at,library_id&id=in.(\(lot))").json?.tableau
            else { throw ErreurServeur(statut: nil, message: "Réponse illisible du serveur") }
            retenir(l)
            for id in bibliotheque.ecraserait(l.compactMap(legere), table: table) {   // une à une : rare, et une ligne peut peser
                let r = try await compte.rest("GET", "/rest/v1/\(table)?select=*&id=in.(\(id))", delai: 120).json?.tableau ?? []
                try memeCompte()
                retenir(r)
                conflits += bibliotheque.garderAvantEnvoi(r, table: table) + bibliotheque.appliquerLignes(r, table: table)
            }
        }
        els = sales().filter { ids.contains($0.id) }
        typealias Ligne = (JSON, Element?, String)
        func ligne(_ e: Element) -> Ligne? {
            let l = Synchro.ligne(e, proprietaire: proprietaire, carte: bibliotheque.envoi.imgCarte)
            return Synchro.tropLourde(l) ? nil : (l, e, e.id)
        }
        var lignes: [Ligne] = els.compactMap(ligne)
        for (id, t) in tombes { lignes.append((Synchro.ligneTombe(id: id, t, proprietaire: proprietaire), nil, id)) }
        guard !lignes.isEmpty else { return }
        let entetes = ["Prefer": "resolution=merge-duplicates,return=representation"]
        func envoi(_ lot: [Ligne]) async throws {
            bibliotheque.partent(lot.compactMap(\.1))
            let r = try await compte.rest("POST", "/rest/v1/\(table)?select=id,updated_at", .array(lot.map(\.0)), entetes: entetes, delai: 120)
            let dates = Dictionary((r.json?.tableau ?? []).compactMap { j in j["id"].chaine.flatMap { id in j["updated_at"].chaine.flatMap(Horodatage.ms).map { (id, $0) } } }, uniquingKeysWith: { $1 })
            bibliotheque.marquerEnvoyes(lot.compactMap(\.1), dates: dates)
            let tb = lot.filter { $0.1 == nil }.map(\.2)
            if !tb.isEmpty { bibliotheque.tombesEnvoyees(tb) }
        }
        // A2112 : un collègue peut écrire entre cette lecture et l'envoi. Ce qu'il connaît part
        // un par un, à la condition que la ligne n'ait pas bougé ; rien n'est pris : elle est relue, gardée, et l'on recommence.
        // A2116 : un échec sans réponse nette (réponse perdue, coupure, erreur du serveur) ne dit pas si la ligne a été prise.
        // On la relit et l'on recommence, toujours sous condition ; sinon elle attend le passage suivant. Seul un vrai refus
        // (droits, contenu) va à l'envoi ordinaire, qui le dira : sans condition, il écraserait un collègue sans un mot.
        enum Issue { case prise, refusee, plusTard(Error?) }
        func illisible<T>(_ x: T?) throws -> T { if let x { return x }; throw ErreurServeur(statut: nil, message: "Réponse illisible du serveur") }
        func siInchange(_ depart: Element) async throws -> Issue {
            var e = depart, pannes = 0
            for _ in 0..<4 {
                guard let u = connues[e.id], let l = ligne(e) else { return .refusee }
                bibliotheque.partent([e])
                var panne = false
                do {
                    let r = try illisible(try await compte.rest("PATCH", "/rest/v1/\(table)?select=id,updated_at&id=eq.\(e.id)&updated_at=eq." + Self.enc(u),
                                                                l.0, entetes: ["Prefer": "return=representation"], delai: 120).json?.tableau)
                    if let d = r.first?["updated_at"].chaine.flatMap(Horodatage.ms) { bibliotheque.marquerEnvoyes([e], dates: [e.id: d]); return .prise }
                } catch {
                    if Self.refus(error) { return .refusee }
                    if await reseauMort(error) { throw error }
                    pannes += 1; panne = true
                    if pannes > 1 { return .plusTard(error) }
                }
                let la = try illisible(try await compte.rest("GET", "/rest/v1/\(table)?select=*&id=in.(\(e.id))", delai: 120).json?.tableau)
                try memeCompte()
                guard let v = la.first?["updated_at"].chaine else { return .refusee }   // plus lisible : l'envoi ordinaire le dira
                if v == u { if panne { continue }; return .refusee }   // pas bougée, et pas prise : c'est un refus
                retenir(la)
                let notre = Horodatage.ms(v).map { abs($0 - e.commun.modifieLe) < 1 } ?? false   // déjà prise, réponse perdue
                if notre { bibliotheque.marquerEnvoyes([e]); return .prise }
                conflits += bibliotheque.garderAvantEnvoi(la, table: table) + bibliotheque.appliquerLignes(la, table: table)
                guard let n = sales().first(where: { $0.id == e.id }) else { return .prise }   // la sienne, plus récente, l'a remplacée
                e = n
            }
            return .plusTard(nil)
        }
        // A2115 : tous ceux que le serveur connaît, quel qu'en soit le nombre (neuf modifications perdaient celle d'un collègue),
        // quatre à la fois. Seul ce qu'il n'a jamais vu part groupé : le premier envoi d'un appareil plein reste aussi rapide.
        var faits = Set<String>(), persoSeul = false, premiere: Error?, ratees = 0
        var file = els.filter { connues[$0.id] != nil }, mort: Error?
        func ouvrier() async {
            while mort == nil, !file.isEmpty {
                let e = file.removeFirst()
                do {
                    switch try await siInchange(e) {
                    case .prise: faits.insert(e.id); if e.commun.bibliotheque == nil { persoSeul = true }
                    case .refusee: break
                    case .plusTard(let er): faits.insert(e.id); if let er { ratees += 1; if premiere == nil { premiere = er } }
                    }
                } catch {
                    faits.insert(e.id); ratees += 1
                    if premiere == nil { premiere = error }
                    if await reseauMort(error) { mort = error }
                }
                if ratees >= 8, mort == nil { mort = premiere }   // un serveur en panne ne se harcèle pas
            }
        }
        let ouvriers = (0..<min(4, file.count)).map { _ in Task { @MainActor in await ouvrier() } }
        for o in ouvriers { await o.value }
        if let mort { throw mort }
        lignes.removeAll { $0.1 != nil && faits.contains($0.2) }
        let lots = Synchro.decoupe(lignes, cible: Synchro.lotOctets, max: 200) { $0.0.ecrire().count }
        var reste: [Ligne] = []
        var persoPris = persoSeul, autreCompte: [Ligne] = []
        func auPerso(_ l: Ligne) -> Bool { l.1.map { $0.commun.bibliotheque == nil } ?? (tombes.first { $0.key == l.2 }?.value.bibliotheque == nil) }
        for l in lots {
            do { try await envoi(l); if l.contains(where: auPerso) { persoPris = true } }
            catch { if await reseauMort(error) { throw error }; reste += l }
        }
        for l in reste {
            let perso = auPerso(l)
            do { try await envoi([l]); if perso { persoPris = true } }
            catch {
                if await reseauMort(error) { throw error }
                if perso, (error as? ErreurServeur)?.statut == 403 { autreCompte.append(l) }
                else if premiere == nil { premiere = error }
            }
        }
        // 403 au Perso alors que ce compte y écrit : l'identifiant appartient à un AUTRE compte (une aide reçue par export,
        // importée avec le sien). Elle prend une identité neuve et part (`reassignFicheId`). Si tout le Perso est refusé,
        // c'est une panne de droits : rien ne change d'identité.
        if !autreCompte.isEmpty {
            if !persoPris { persoPris = (try? await compte.rpc("is_approved")) == .bool(true) }
            for l in autreCompte {
                guard persoPris else { if premiere == nil { premiere = ErreurServeur(statut: 403, message: "espace personnel indisponible en écriture") }; break }
                guard l.1 != nil else { bibliotheque.tombesEnvoyees([l.2]); continue }   // rien de nous là-bas à supprimer
                guard let n = bibliotheque.changerIdentite(l.2), let l2 = ligne(n) else { continue }
                do { try await envoi([l2]) } catch { if premiere == nil { premiere = error } }
            }
        }
        if let premiere { throw premiere }
    }

    /// Ce qui a été modifié dans une bibliothèque où l'on n'écrit plus (`_reclaimBlocked`) : la version d'ici va au Perso,
    /// celle de l'équipe revient ; une suppression est annulée. En échec de lecture, rien ne bouge : au passage suivant.
    private func rendreAuServeur(_ table: String) async {
        for id in bibliotheque.retenus(table) {
            guard let rows = try? await compte.rest("GET", "/rest/v1/\(table)?select=*&id=in.(\(id))", delai: 120).json?.tableau,
                  (try? memeCompte()) != nil else { continue }
            if let titre = bibliotheque.rendre(id, table: table, ligne: rows.first) { nonPubliees.append(titre) }
        }
    }
}
