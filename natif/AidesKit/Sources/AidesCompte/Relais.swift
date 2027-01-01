import Foundation
import Observation
import AidesModele
import AidesMoteur
import AidesBibliotheque

/// LE PARTAGE DE SESSION PAR LE SERVEUR (lot natif 9, A2015) — le client du relais de la PWA (`Share`), parlé par les
/// fonctions `share_*` du schéma : ouvrir (`share_open`), redonner un code (`share_admit`), rejoindre (`share_join`),
/// tirer (`share_pull`), pousser (`share_push`).
///
/// RÈGLE 15 — UN MIROIR ADDITIF, JAMAIS UNE DÉPENDANCE. Aucun chemin d'interface n'attend ce client : un geste se pose
/// dans la session locale, puis part par la file ; couper le réseau ne change, chez l'hôte, qu'un mot dans le quai.
/// Le serveur est l'autorité : liste blanche des champs, secret par participant, code consommé, journal append-only.
///
/// Le cycle (`cycle()`) pousse D'ABORD (ce que le soignant vient de faire prime sur ce qu'il reçoit), tire ensuite,
/// mesure l'horloge du serveur (Cristian, `shareOffset`) et vérifie qu'il est à jour en deux étages — le COMPTE des
/// évènements et l'EMPREINTE du flux (SHA-256 des couples numéro:identifiant, calculée aussi par le serveur) : un
/// miroir à l'heure et faux est le pire mode de défaillance (ECRI n°2). Un miroir faux se refait, il ne se rattrape pas.
@MainActor
@Observable
public final class Relais {
    public enum Mode: String, Sendable { case off, hote, invite }

    public struct Participant: Sendable, Hashable, Identifiable {
        public var id: String
        public var libelle: String
        public var role: String
        public var hote: Bool
        public var vu: Double
        public var retire: Bool
        public var detache: Bool
    }

    /// Les neuf intitulés de rôle (le seul texte saisi qui voyage : un CHOIX, jamais un champ libre — règle 15).
    public static let roles = ["Médecin", "Interne", "IADE", "IDE", "Ambulancier", "Sage-femme", "Aide-soignant(e)",
                               "Étudiant(e)", "Renfort"]

    public private(set) var mode: Mode = .off
    /// `active`, `revoked`, `detached`, `expired`, `ended`, ou `off`.
    public private(set) var statut = "off"
    public private(set) var role: String?
    public private(set) var moi: String?
    public private(set) var partage: String?
    /// Change à chaque arrêt : ce qui revient d'un aller-retour commencé avant ne s'applique plus.
    @ObservationIgnored private var generation = 0
    public private(set) var code: String?
    public private(set) var codeJusqua: Double = 0
    public private(set) var expire: Double = 0
    public private(set) var participants: [Participant] = []
    /// L'état PLIÉ du fil : l'unique état de l'invité (jamais chez l'hôte, dont la session fait autorité).
    public private(set) var pli: PliPartage?
    /// La fiche remise à l'invité, déjà passée par la liste blanche du serveur (à relire par `Migration`, règle 5).
    public private(set) var fiche: JSON?
    public private(set) var dernierOk: Double = 0
    /// Qui a pris le code (pour le DIRE, jamais pour l'accès) : le code est mort dès que quelqu'un entre.
    public private(set) var codePrisPar: String?
    /// L'aide de la session partagée (chez l'hôte : la sienne ; chez l'invité : celle de la fiche reçue).
    public private(set) var aideId: String?
    /// PASSATION DE LA MAIN (trois temps, AC 61-115) : l'hôte propose, l'autre prend, le changement de rôle confirme.
    /// Chez l'invité : la main lui est offerte (un mot dans la tête, le geste dans le menu ⋯). Chez l'hôte : à qui.
    public private(set) var mainOfferte = false
    public private(set) var mainProposeeA: String?
    @ObservationIgnored private var prise: String?

    @ObservationIgnored public var curseur = 0
    @ObservationIgnored public private(set) var seq = 0
    @ObservationIgnored public private(set) var nEvenements = 0
    @ObservationIgnored public private(set) var appliques = 0
    /// Le décalage d'horloge mesuré (ms) : `now() = horloge + décalage`.
    @ObservationIgnored public private(set) var decalage: Double = 0
    @ObservationIgnored public private(set) var file: [JSON] = []
    @ObservationIgnored public private(set) var echecs = 0
    @ObservationIgnored private var secret: String?
    /// La session que l'hôte partage, et jusqu'où le fil est entré dans elle (le billet de reprise, A2105).
    @ObservationIgnored private var sessionHote: String?
    @ObservationIgnored private var curseurApplique = 0
    @ObservationIgnored private var ids: [String] = []
    @ObservationIgnored private var mesures: [(t0: Double, t1: Double, srv: Double)] = []
    @ObservationIgnored private var enVol = false
    @ObservationIgnored private var resync = false
    /// Le fil lu jusqu'au bout au dernier cycle (le miroir a pu se déclarer faux juste après) ; ce que l'hôte a reçu et
    /// pas encore appliqué ; un rejeu depuis zéro est en cours.
    @ObservationIgnored private var filLu = false
    @ObservationIgnored private var recusHote: [Partage.EvenementFil] = []
    @ObservationIgnored private var rejeu = false
    @ObservationIgnored public private(set) var derniereActivite: Double = 0

    /// Les évènements reçus, dans l'ordre, après le pli (l'hôte les applique à sa session, l'invité repeint).
    @ObservationIgnored public var surEvenements: ([Partage.EvenementFil]) -> Void = { _ in }
    /// Le miroir s'est déclaré faux et repart de zéro (la raison : `compte`, `empreinte`, `geste refusé`).
    @ObservationIgnored public var surDivergence: (String) -> Void = { _ in }
    /// La file a changé (à persister : un onglet meurt, une app aussi).
    @ObservationIgnored public var surFile: ([JSON]) -> Void = { _ in }
    @ObservationIgnored public var horloge: () -> Double = { Date.now.timeIntervalSince1970 * 1000 }

    let compte: Compte
    public init(compte: Compte) { self.compte = compte }

    public static let cadenceNominale: Double = 2000
    public static let perime: Double = 4000
    public static let lotMax = 50

    public func maintenant() -> Double { horloge() + decalage }

    /// `canWrite` : le rôle ne suffit pas — un participant coupé ou détaché n'émet rien.
    public func peutEcrire(_ genre: String) -> Bool {
        mode != .off && statut == "active" && (mode == .hote || Partage.peut(role ?? "", genre))
    }

    /// Le silence d'un participant (A2105, `shareSeenSilenceMs`) : l'heure de son dernier sondage, écrite par le serveur et
    /// comparée en heure du serveur. Une heure recopiée, rien de jugé. Quarante-cinq secondes : une information ; trois
    /// minutes : absent (un téléphone posé pendant un geste ne quitte pas la session).
    public static let silenceDit: Double = 45_000, silenceAbsent: Double = 180_000
    public func silence(_ p: Participant) -> Double { p.vu > 0 ? Swift.max(0, maintenant() - p.vu) : 0 }
    /// Chez l'invité : le serveur répond, l'hôte s'est tu (app tuée, veille, réseau). Son écran ne bouge plus.
    public var hoteSilencieux: Bool {
        guard mode == .invite, statut == "active", let h = participants.first(where: \.hote) else { return false }
        return silence(h) > Self.silenceDit
    }

    public var perime: Bool { mode != .off && horloge() - dernierOk > Swift.max(Self.perime, 2.5 * Self.cadenceNominale) }

    // MARK: - La fiche qui part

    /// `SHARE_KEEP` : ce que le serveur garde de la fiche, et rien d'autre ; les images de bloc ne partent pas (le
    /// serveur les retire aussi — mais la sûreté ne repose pas sur un seul côté).
    nonisolated public static let clesFiche: Set<String> = ["id", "title", "discriminant", "code", "status", "validatedAt", "blocks", "start", "timers", "counters", "items"]
    nonisolated public static func projection(_ aide: JSON) -> JSON {
        var o = (aide.objet ?? [:]).filter { clesFiche.contains($0.key) }
        if let b = o["blocks"]?.tableau {
            o["blocks"] = .array(b.map { x in .object((x.objet ?? [:]).filter { $0.key != "image" && $0.key != "images" }) })
        }
        // Un texte d'origine, un nom de document n'ont rien à faire chez l'invité (règle 15, A2152).
        for k in ["items", "blocks", "timers", "counters"] {
            if let l = o[k]?.tableau { o[k] = .array(l.map { x in x.objet.map { .object($0.filter { $0.key != "src" }) } ?? x }) }
        }
        return .object(o)
    }

    // MARK: - L'hôte

    public enum Refus: Error, Equatable { case raison(String) }

    /// Le motif d'un refus, dit pour ce qu'il est (le serveur ne le détaille qu'au propriétaire).
    public static func message(_ err: String) -> String {
        switch err {
        case "draft": return "Une aide en brouillon ne se partage pas : publiez-la d’abord."
        case "too_many_shares": return "Cinq partages sont déjà ouverts depuis ce compte. Terminez-en un, puis réessayez."
        case "full": return "La session compte déjà le nombre maximal d’invités."
        case "ended": return "Le partage est terminé."
        case "expired": return "Le partage a expiré."
        case "deja": return "Cet appareil partage déjà une session. Arrêtez ce partage d’abord."
        case "rate": return "Trop de gestes envoyés d’un coup : ils repartiront dans un instant."
        case "reseau": return "Serveur injoignable : vérifiez la connexion Internet. Rien n’est perdu sur cet appareil."
        default: return "Code inconnu, déjà utilisé ou expiré. Demandez un nouveau code à celui qui conduit."
        }
    }

    /// Un partage vivant ne s'abandonne pas pour un autre ; un partage fini laisse la place.
    private func libre() throws {
        guard mode == .off || statut != "active" else { throw Refus.raison("deja") }
        if mode != .off { arreter() }
    }

    /// Ouvrir le partage d'une session vive. La fiche part par sa projection ; le code se lit à voix haute.
    public func heberger(session: Session, aide: JSON, invitesConduisent: Bool = false, dureeMinutes: Int = 180) async throws {
        try libre()
        let id = Identifiant.nouveau("sh")
        let t0 = horloge()
        let r: JSON?
        do {
            r = try await compte.rpc("share_open", ["p_id": .string(id), "p_session_id": .string(session.id), "p_fiche_id": .string(session.aideId),
                                                    "p_fiche_snap": Self.projection(aide), "p_guest_role": .string(invitesConduisent ? "lead" : "scribe"),
                                                    "p_ttl_min": .number(Double(dureeMinutes))])
        } catch { throw Refus.raison("reseau") }
        guard let r, r["ok"].booleen == true else { throw Refus.raison(r?["err"].chaine ?? "refused") }
        mesurer(t0, r["server_time"])
        mode = .hote; statut = "active"; role = "lead"; partage = id; secret = nil; aideId = session.aideId; base = nil
        sessionHote = session.id; curseurApplique = 0
        code = r["code"].chaine; codeJusqua = Partage.heure(r["join_open_until"]); expire = Partage.heure(r["expires_at"])
        codePrisPar = nil; curseur = 0; seq = 0; nEvenements = 0; appliques = 0; ids = []; file = []; participants = []
        dernierOk = horloge(); derniereActivite = horloge()
    }

    /// Redonner un code (le précédent est consommé ou expiré).
    public func admettre(secondes: Int = 120) async throws {
        guard mode == .hote, let partage else { return }
        let r: JSON?
        do { r = try await compte.rpc("share_admit", ["p_share": .string(partage), "p_seconds": .number(Double(secondes))]) }
        catch { throw Refus.raison("reseau") }
        guard let r, r["ok"].booleen == true else { throw Refus.raison(r?["err"].chaine ?? "refused") }
        code = r["code"].chaine; codeJusqua = Partage.heure(r["join_open_until"]); codePrisPar = nil
    }

    /// Couper l'accès d'un participant (la RLS autorise au propriétaire la seule colonne `revoked_at`).
    public func retirer(_ participant: String) async {
        guard mode == .hote, let partage, GardeFous.idSur(partage) else { return }
        _ = try? await compte.rest("PATCH", "/rest/v1/session_participants?share_id=eq.\(partage)&participant=eq.\(participant)",
                                   ["revoked_at": .string(Horodatage.iso(maintenant()))])
    }

    /// Terminer le partage pour tous : le statut passe à `ended` ; la session locale, elle, continue.
    public func terminer() async {
        if mode == .hote, let partage, GardeFous.idSur(partage) {
            _ = try? await compte.rest("PATCH", "/rest/v1/shared_sessions?id=eq.\(partage)", ["status": "ended"])
        }
        arreter()
    }

    // MARK: - La passation de la main (offerLead, takeLead, grantLead)

    /// Un `handoff` reçu n'accorde rien à personne : il AFFICHE (un état, jamais une interruption). Le rôle vient
    /// toujours de la lecture suivante du serveur, jamais de l'évènement — sinon chacun se l'accorderait.
    func passation(_ fil: [Partage.EvenementFil]) {
        for e in fil where e.genre == "handoff" && e.acteur != moi {
            if let to = e.charge["to"].chaine {
                if to == moi { mainOfferte = true } else if mainOfferte { mainOfferte = false }   // offerte à un autre
            }
            if e.charge["take"] == .bool(true), mode == .hote, let a = e.acteur { prise = a }
        }
    }
    /// L'hôte PROPOSE : une offre, pas une décision ; le rôle changera quand l'autre l'aura prise.
    @discardableResult
    public func proposerMain(_ participant: String) -> Bool {
        guard mode == .hote, participants.contains(where: { $0.id == participant && !$0.hote && !$0.retire }) else { return false }
        mainProposeeA = participant
        return emettre("handoff", ["to": .string(participant)])
    }
    /// L'invité PREND : le geste est sur son écran, et il ne s'accorde rien — l'hôte l'inscrit.
    @discardableResult
    public func prendreMain() -> Bool {
        guard mode == .invite, mainOfferte else { return false }
        mainOfferte = false
        return emettre("handoff", ["take": .bool(true)])
    }
    /// Inscrire la passation (l'hôte seul, la RLS le veut) : rétrograder d'abord, promouvoir ensuite — une coupure entre
    /// les deux laisse zéro conducteur (dégradé, non ambigu), jamais deux. L'hôte, lui, écrit toujours (A714).
    @discardableResult
    public func accorderMain(_ participant: String) async -> Bool {
        guard mode == .hote, let partage, GardeFous.idSur(partage) else { return false }
        func poser(_ id: String, _ r: String) async throws {
            _ = try await compte.rest("PATCH", "/rest/v1/session_participants?share_id=eq.\(partage)&participant=eq.\(id)", ["role": .string(r)])
        }
        do {
            if let soi = participants.first(where: \.hote) { try await poser(soi.id, "scribe") }
            try await poser(participant, "lead")
            role = "scribe"; mainProposeeA = nil; prise = nil
            return true
        } catch { return false }
    }

    // MARK: - L'invité

    /// Rejoindre par le code dicté. Le rôle choisi dans la liste fermée est le seul texte qui voyage.
    public func rejoindre(code saisi: String, role libelle: String) async throws {
        try libre()   // avant l'envoi : un code brûlé ne se rend pas (A2105)
        guard Partage.codeValide(saisi) else { throw Refus.raison("refused") }
        let t0 = horloge()
        let r: JSON?
        do { r = try await compte.rpc("share_join", ["p_code": .string(Partage.codeNorme(saisi)), "p_label": .string(String(libelle.prefix(24)))]) }
        catch { throw Refus.raison("reseau") }
        guard let r, r["ok"].booleen == true, let s = r["share"].chaine, let sec = r["secret"].chaine else { throw Refus.raison(r?["err"].chaine ?? "refused") }
        mesurer(t0, r["server_time"])
        mode = .invite; statut = "active"; partage = s; secret = sec; moi = r["me"].chaine; role = r["role"].chaine
        fiche = r["fiche"]; expire = Partage.heure(r["expires_at"]); aideId = r["fiche"]["id"].chaine; base = nil
        pli = PliPartage(); curseur = 0; seq = 0; nEvenements = 0; appliques = 0; ids = []; file = []
        dernierOk = horloge(); derniereActivite = horloge()
    }

    /// Le billet de reprise de l'invité (après un redémarrage de l'app) : le code est consommé, le secret reste.
    public var billet: JSON? {
        guard mode == .invite, let partage, let secret else { return nil }
        return ["share": .string(partage), "secret": .string(secret)]
    }
    public enum Reprise: Sendable, Equatable { case repris, plusTard, fini }

    /// L'invité, app relancée (A2105) : le code est brûlé, son secret rouvre le fil depuis zéro et rend la fiche. Hors
    /// réseau, le billet attend ; partage fini ou accès retiré, il ne sert plus.
    public func reprendre(_ billet: JSON) async -> Reprise {
        guard mode == .off, let s = billet["share"].chaine, let sec = billet["secret"].chaine else { return .fini }
        let t0 = horloge()
        let r: JSON?
        do { r = try await compte.rpc("share_pull", ["p_secret": .string(sec), "p_share": .string(s), "p_since": 0]) } catch { return .plusTard }
        guard mode == .off, let r, r["ok"].booleen == true, r["status"].chaine == "active", r["fiche"]["id"].chaine != nil else { return .fini }
        mesurer(t0, r["server_time"])
        mode = .invite; statut = "active"; partage = s; secret = sec; moi = r["me"].chaine; role = r["role"].chaine
        fiche = r["fiche"]; expire = Partage.heure(r["expires_at"]); aideId = r["fiche"]["id"].chaine; base = nil
        pli = PliPartage(); curseur = 0; seq = 0; nEvenements = 0; appliques = 0; ids = []; file = []
        dernierOk = horloge(); derniereActivite = horloge()
        return .repris
    }

    /// Le billet de l'hôte (A2105) : quel partage, de quelle session, et jusqu'où le fil a été appliqué. Aucune donnée
    /// clinique. Relevé après chaque tour.
    public var billetHote: JSON? {
        guard mode == .hote, statut == "active", let partage, let aideId, let sessionHote else { return nil }
        return ["share": .string(partage), "aide": .string(aideId), "session": .string(sessionHote), "curseur": .number(Double(curseurApplique)), "expire": .number(expire)]
    }

    /// L'hôte, app relancée (A2105, `rehost`). Le fil se relit depuis zéro : ce qu'il dit est ce que voient les invités, donc
    /// la BASE ; seuls les évènements d'après le billet (les gestes d'invités pendant la panne) entrent dans la session. La
    /// différence entre les deux part au premier tour, et chaque écran se recale. La session a fini entre-temps : le
    /// partage se ferme.
    public func reprendreHote(_ billet: JSON, _ b: Bibliotheque) async -> Reprise {
        guard mode == .off, let s = billet["share"].chaine, GardeFous.idSur(s), let ai = billet["aide"].chaine else { return .fini }
        guard let aide = b.aideEnSession(ai), let vive = b.session(pour: aide), vive.id == billet["session"].chaine else {
            do { _ = try await compte.rest("PATCH", "/rest/v1/shared_sessions?id=eq.\(s)", ["status": "ended"]) } catch { return .plusTard }
            return .fini
        }
        let g = generation, plancher = Partage.entier(billet["curseur"].nombre, borne: 1e15)
        var fil: [(seq: Int, id: String, e: Partage.EvenementFil)] = [], depuis = 0, dernier: JSON = .null
        for _ in 0..<40 {
            let t0 = horloge()
            let r: JSON?
            do { r = try await compte.rpc("share_pull", ["p_secret": .null, "p_share": .string(s), "p_since": .number(Double(depuis))]) } catch { return .plusTard }
            guard let r, r["ok"].booleen == true, r["owner"].booleen == true, r["status"].chaine == "active" else { return .fini }
            mesurer(t0, r["server_time"])
            let ev = Self.evenements(r)
            fil += ev; dernier = r
            if let d = ev.last { depuis = d.seq }
            if ev.count < 500 { break }
        }
        guard mode == .off, g == generation, b.session(pour: aide)?.id == vive.id else { return .fini }
        mode = .hote; statut = "active"; role = dernier["role"].chaine ?? "lead"; moi = dernier["me"].chaine
        partage = s; secret = nil; aideId = ai; sessionHote = vive.id; code = nil; codeJusqua = 0; codePrisPar = nil
        expire = Partage.heure(dernier["expires_at"]) > 0 ? Partage.heure(dernier["expires_at"]) : billet["expire"].nombre ?? 0
        participants = (dernier["participants"].tableau ?? []).compactMap(Self.participant)
        ids = fil.map { "\($0.seq):\($0.id)" }; appliques = fil.count; file = []; recusHote = []; rejeu = false; resync = false
        seq = Partage.entier(dernier["seq"].nombre, borne: 1e15); nEvenements = Partage.entier(dernier["n_events"].nombre, borne: 1e15)
        curseur = Swift.max(fil.last?.seq ?? 0, seq); curseurApplique = curseur
        dernierOk = horloge(); derniereActivite = horloge(); echecs = 0
        let lus = fil.filter { $0.e.genre != "sig" }
        let neufs = lus.filter { $0.seq > plancher }.map { enHeureLocale($0.e) }
        if !neufs.isEmpty { b.modifier(aide) { x in x.appliquer(sansTremblement(Partage.plier(neufs, base: PliPartage(session: x)), x)) } }
        base = Partage.plier(lus.map { enHeureLocale($0.e) })
        return .repris
    }

    private static func evenements(_ p: JSON) -> [(seq: Int, id: String, e: Partage.EvenementFil)] {
        (p["events"].tableau ?? []).map { e in
            (Partage.entier(e["seq"].nombre, borne: 1e15), e["id"].texteJS,
             Partage.EvenementFil(genre: e["kind"].chaine ?? "", charge: e["payload"], acteur: e["actor"].chaine, ts: e["ts"]))
        }
    }

    /// Partir : l'invité poursuit seul ; ses repères suivants rejoindront le journal de l'hôte en ANNEXE.
    public func detacher() {
        guard mode == .invite, statut == "active" else { return }
        file.append(evenement("detach", [:]))
        surFile(file)
    }

    /// Partir pour de bon : un cycle déjà en route rend la main d'abord — sinon le départ et les derniers gestes, pas
    /// encore envoyés, seraient effacés avec la file.
    public func quitter() async {
        detacher()
        for _ in 0..<3 {
            while enVol { try? await Task.sleep(for: .milliseconds(30)) }
            let n = file.count
            guard mode != .off, n > 0 else { break }
            await cycle()
            if file.count >= n { break }
        }
        arreter()
    }

    public func arreter() {
        generation += 1
        mode = .off; statut = "off"; partage = nil; secret = nil; code = nil; pli = nil; fiche = nil; participants = []; aideId = nil; base = nil
        sessionHote = nil; curseurApplique = 0
        mainOfferte = false; mainProposeeA = nil; prise = nil
        file = []; ids = []; curseur = 0; resync = false; recusHote = []; rejeu = false; filLu = false
    }

    // MARK: - L'émission

    func evenement(_ genre: String, _ charge: JSON) -> JSON {
        ["event_id": .string(UUID().uuidString.lowercased()), "kind": .string(genre), "payload": Partage.amputer(charge),
         "ts": .string(Horodatage.iso(maintenant()))]
    }

    /// Un évènement part avec l'heure du GESTE, jamais celle de l'envoi. Un geste refusé n'est pas un silence : le
    /// miroir de l'invité ne peut plus garantir son état, il se déclare faux et redemande tout.
    @discardableResult
    public func emettre(_ genre: String, _ charge: JSON) -> Bool {
        guard mode != .off else { return false }
        guard peutEcrire(genre) else {
            if mode == .invite && statut == "active" { diverger("geste refusé") }
            return false
        }
        file.append(evenement(genre, charge))
        derniereActivite = horloge()
        surFile(file)
        return true
    }

    /// L'émission par différence (`shareEmitDiff`) : la base est l'état d'après le dernier lot appliqué.
    @ObservationIgnored public var base: PliPartage?
    public func emettre(session: Session) {
        let neuf = PliPartage(session: session)
        let avant = base ?? PliPartage()
        base = neuf
        for e in Partage.difference(avant, neuf) { emettre(e.genre, enHeureServeur(e.charge)) }
    }

    /// L'ANCRE D'UN MINUTEUR VOYAGE EN HEURE DU SERVEUR (A659) : deux appareils dont les horloges diffèrent de dix secondes
    /// lisaient sinon le même cycle à dix secondes d'écart. Convertie à l'émission et à la réception, jamais dans l'état.
    private func enHeureServeur(_ c: JSON) -> JSON {
        guard let a = c["anchor"].nombre, a > 0, var o = c.objet else { return c }
        o["anchor"] = .number(a + decalage)
        return .object(o)
    }
    private func enHeureLocale(_ e: Partage.EvenementFil) -> Partage.EvenementFil {
        guard e.genre.hasPrefix("timer_"), var o = e.charge.objet else { return e }
        var x = e
        o["anchor"] = .number(ancreLocale(o["anchor"]?.nombre ?? 0))
        x.charge = .object(o)
        let ts = Partage.heure(e.ts)
        x.ts = .number(ts > 0 ? ts - decalage : horloge())
        return x
    }
    private func ancreLocale(_ a: Double) -> Double { a > 0 ? a - decalage : horloge() }

    /// Ce qu'on applique, minuteurs compris. Le décalage mesuré bouge de quelques millisecondes à chaque tour : un minuteur
    /// que cet écran a déjà tel quel n'est pas touché, sinon ses alarmes se reposaient à chaque tour et l'heure de son
    /// propre arrêt glissait.
    private func sansTremblement(_ p: PliPartage, _ s: Session) -> PliPartage {
        var x = p
        for (k, m) in PliPartage(session: s).timers {
            guard let n = p.timers[k], n.running == m.running, n.cycles == m.cycles, abs(n.elapsedMs - m.elapsedMs) < 1,
                  !n.running || abs(n.anchor - m.anchor) < 500 else { continue }
            x.timers[k] = m
        }
        return x
    }

    // MARK: - Le cycle

    /// `_base` : 2 s quand on agit, 5 s puis 10 s au calme — mais 5 s au plus tant qu'une crise est à l'écran (pendant
    /// deux minutes de compressions, PERSONNE ne touche l'écran : l'inactivité du support n'est pas celle du soin).
    public func delai(crise: Bool, arrierePlan: Bool = false) -> Double {
        if arrierePlan { return 15000 }
        let calme = horloge() - derniereActivite
        let base = calme < 30000 ? Self.cadenceNominale : (calme < 120000 ? 5000 : (crise ? 5000 : 10000))
        let recul = echecs > 0 ? Swift.min(30000, Self.cadenceNominale * pow(2, Double(echecs))) : 0
        return Swift.max(base, recul) * Double.random(in: 0.8...1.2)
    }

    /// Le cycle doit-il continuer ? (un statut terminal est une décision, pas une panne : on cesse de sonder.)
    public var vivant: Bool { mode != .off && (statut == "active" || (statut == "detached" && !file.isEmpty)) }

    @discardableResult
    public func cycle() async -> [Partage.EvenementFil] {
        guard mode != .off, !enVol, let partage else { return [] }
        enVol = true
        // Arrêté (ou remplacé) pendant un aller-retour : la réponse ne concerne plus l'état d'ici.
        let g = generation
        defer { enVol = false }
        let t0 = horloge()
        let s: JSON = secret.map { .string($0) } ?? .null
        var recus: [Partage.EvenementFil] = []
        do {
            if !file.isEmpty {
                let lot = Array(file.prefix(Self.lotMax))
                let r = try await compte.rpc("share_push", ["p_secret": s, "p_share": .string(partage), "p_events": .array(lot)])
                guard g == generation else { return [] }
                mesurer(t0, r?["server_time"])
                if r?["ok"].booleen == true { file.removeFirst(min(lot.count, file.count)); surFile(file) }
                else if let st = r?["status"].chaine { statut = st }
            }
            let t1 = horloge()   // l'heure du serveur se mesure sur CE trajet, pas depuis l'envoi qui précède
            let p = try await compte.rpc("share_pull", ["p_secret": s, "p_share": .string(partage), "p_since": .number(Double(curseur))])
            guard g == generation else { return [] }
            mesurer(t1, p?["server_time"])
            guard let p, p["ok"].booleen == true else { echecs += 1; return [] }
            echecs = 0; dernierOk = horloge()
            if let st = p["status"].chaine { statut = st }
            if let r = p["role"].chaine { role = r }
            if let m = p["me"].chaine { moi = m }
            if fiche == nil, mode == .invite, p["fiche"].objet != nil { fiche = p["fiche"] }
            let neufs = (p["participants"].tableau ?? []).compactMap(Self.participant)
            if let n = neufs.first(where: { x in !x.hote && !participants.contains { $0.id == x.id } }), code != nil {
                code = nil; codeJusqua = 0; codePrisPar = n.libelle
            }
            participants = neufs
            seq = Partage.entier(p["seq"].nombre, borne: 1e15); nEvenements = Partage.entier(p["n_events"].nombre, borne: 1e15)
            let ev = Self.evenements(p)
            if !ev.isEmpty {
                appliques += ev.count; curseur = ev.last!.0; derniereActivite = horloge()
                ids += ev.map { "\($0.0):\($0.1)" }
                let fil = ev.map(\.2).filter { $0.genre != "sig" }
                if mode == .invite { pli = Partage.plier(fil, base: pli ?? PliPartage()) }
                passation(fil)
                surEvenements(fil)
                recus = fil
            }
            // Avancer jusqu'à la borne haute du serveur, sauf lot tronqué : sinon le curseur reste sur un TROU (les
            // numéros sont alloués à tout le lot poussé, seuls les gestes autorisés sont insérés).
            if ev.count < 500 { curseur = Swift.max(curseur, seq) }
            // L'inscription est automatique : l'hôte a consenti en proposant (un quatrième temps serait de trop).
            if let who = prise { prise = nil; _ = await accorderMain(who); guard g == generation else { return [] } }
            let ajour = curseur >= seq
            filLu = ajour
            if ajour && appliques != nEvenements { diverger("compte") }
            else if ajour, let st = p["stream"].chaine {
                if Hachage.sha256Hex(ids.joined(separator: ",")) != st { diverger("empreinte") } else { resync = false }
            } else if ajour { resync = false }
        } catch {
            if g == generation { echecs += 1 }
        }
        return recus
    }

    /// Le miroir est-il à jour et juste ? (un invité n'applique jamais un pli à moitié refait.)
    public var juste: Bool { !resync && curseur >= seq }

    /// UN TOUR du partage, branché sur la bibliothèque : ce que la session a changé part (par différence), le fil
    /// revient, puis il est appliqué, DANS L'ORDRE DU FIL : c'est lui qui départage deux gestes croisés, et il est le même
    /// pour tous. L'hôte sautait ses propres évènements : la valeur d'un invité, plus ancienne, restait chez lui seul.
    /// Un geste fait pendant l'aller-retour part d'abord, puis tout ce qui attend encore dans la file se plie PAR-DESSUS ce
    /// qu'on a reçu : ni défait par son écho, ni confondu avec la base (il ne partait alors jamais).
    /// La session de l'hôte a pris fin : le partage aussi.
    public func tour(_ b: Bibliotheque) async {
        guard mode != .off else { return }
        guard let aideId, let aide = b.aideEnSession(aideId), let s = b.session(pour: aide) else {
            if mode == .hote { await terminer() } else { arreter() }
            return
        }
        // L'invité qui vient d'entrer : sa session est neuve. Elle sert de départ (rien d'elle ne part), et ce qu'il fait
        // pendant ce premier aller-retour se voit alors comme une différence, au lieu d'être recouvert.
        let premier = mode == .invite && base == nil
        if premier { base = PliPartage(session: s) }
        if statut == "active" && !premier { emettre(session: s) }
        let g = generation
        let depuisZero = resync
        filLu = false
        let ev = await cycle()
        guard g == generation, let aide2 = b.aideEnSession(aideId), let s1 = b.session(pour: aide2) else { return }
        if statut == "active", base != nil { emettre(session: s1) }
        let attente = file.map { e in
            enHeureLocale(Partage.EvenementFil(genre: e["kind"].chaine ?? "", charge: e["payload"], acteur: moi, ts: e["ts"]))
        }.filter { $0.genre != "sig" && $0.genre != "detach" }
        if mode == .hote {
            recusHote += ev.map(enHeureLocale)
            rejeu = rejeu || (depuisZero && !ev.isEmpty)
            // Un fil lu à moitié (plus de 500 évènements) ferait reculer l'écran : on attend la suite.
            if filLu && recusHote.isEmpty { curseurApplique = curseur }
            guard filLu, !recusHote.isEmpty else { return }
            defer { curseurApplique = curseur }
            let recus = recusHote, aFaire = rejeu || recus.contains { $0.acteur != moi }
            recusHote = []; rejeu = false
            guard aFaire else { return }
            b.modifier(aide2) { s in s.appliquer(sansTremblement(Partage.plier(recus + attente, base: PliPartage(session: s)), s)) }
        } else {
            guard var vu = pli, juste, !ev.isEmpty || premier else { return }
            for k in vu.timers.keys {
                if vu.timers[k]!.running { vu.timers[k]!.anchor = ancreLocale(vu.timers[k]!.anchor) }
                else if vu.timers[k]!.stoppedAt > 0 { vu.timers[k]!.stoppedAt -= decalage }
            }
            vu = Partage.plier(attente, base: vu)
            b.modifier(aide2) { s in s.appliquer(sansTremblement(vu, s)) }
        }
        if let s2 = b.session(pour: aide2) { base = PliPartage(session: s2) }
    }

    /// Reprise TOTALE : on ne rattrape pas un miroir dont on sait qu'il est faux, on le refait. Un lien mort ne se
    /// resynchronise pas (le serveur ne rend plus rien à un détaché).
    func diverger(_ raison: String) {
        guard !resync, statut == "active" else { return }
        resync = true; curseur = 0; appliques = 0; ids = []
        if mode == .invite { pli = PliPartage() }
        surDivergence(raison)
    }

    static func participant(_ j: JSON) -> Participant? {
        guard let id = j["id"].chaine else { return nil }
        return Participant(id: id, libelle: j["label"].chaine ?? "Invité", role: j["role"].chaine ?? "scribe", hote: j["owner"].booleen ?? false,
                           vu: Partage.heure(j["seen"]), retire: j["revoked"].booleen ?? false, detache: j["detached"].booleen ?? false)
    }

    /// `shareOffset` (Cristian) : la médiane des décalages des mesures dont l'aller-retour tient sous 400 ms ; une mesure
    /// trop lente ne remplace pas le dernier bon décalage.
    func mesurer(_ t0: Double, _ srv: JSON?) {
        let s = Partage.heure(srv)
        guard s > 0 else { return }
        mesures.append((t0, horloge(), s))
        if mesures.count > 5 { mesures.removeFirst() }
        if let o = Self.decalage(mesures) { decalage = o }
    }

    nonisolated static func decalage(_ m: [(t0: Double, t1: Double, srv: Double)], rttMax: Double = 400) -> Double? {
        let o = m.map { (rtt: $0.t1 - $0.t0, off: $0.srv + ($0.t1 - $0.t0) / 2 - $0.t1) }
            .filter { $0.rtt >= 0 && $0.rtt <= rttMax }.map(\.off).sorted()
        guard !o.isEmpty else { return nil }
        let k = o.count / 2
        return (o.count % 2 == 1 ? o[k] : (o[k - 1] + o[k]) / 2).rounded()
    }
}
