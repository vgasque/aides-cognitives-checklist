import Foundation
import AidesModele

/// LE NOYAU DU PARTAGE DE SESSION (lot natif 9) — porté de la PWA et comparé à elle (`vecteurs-partage.mjs`) :
/// `shareCan` (qui peut quoi), `shareFold` (le journal du fil → un état), `shareSnap` (une session → l'état qui voyage),
/// `shareDiff` (deux états → les évènements à envoyer), le code d'appariement et la liste blanche des charges.
///
/// Rien ici ne touche au réseau ni à l'horloge : deux appareils qui plient la même suite obtiennent le même état.
///
/// RÈGLE 15 (AGENTS.md) : AUCUN TEXTE LIBRE NE TRAVERSE. Ce n'est pas un filtre, c'est le format : un repère voyage par
/// sa RÉFÉRENCE (étape, compteur, cycle…) et son heure ; le libellé d'un repère reste sur l'appareil qui l'a écrit.
/// Une référence reçue passe par `reference(_:)`, jeu fermé : tout ce qui n'y est pas devient `null`.
public enum Partage {

    // MARK: - Qui peut quoi (`shareCan`)

    /// Les rôles que le serveur connaît : celui qui conduit (`lead`), celui qui note (`scribe`), celui qui regarde.
    public enum Role: String, Sendable, CaseIterable { case lead, scribe, viewer }

    /// Les genres que tout participant qui écrit peut émettre (`SHARE_KINDS_ANY`).
    public static let genresTous: [String] = ["sig", "check", "verify", "gap", "counter", "timer_arm", "timer_stop", "mark", "mark_void",
                                              "nav", "flow_end", "cx", "presence", "detach", "offline_mark", "handoff"]
    /// Les genres réservés à celui qui conduit (`SHARE_KINDS_LEAD`) : défaire, remettre à zéro, finir, démarrer.
    public static let genresConduite: [String] = ["uncheck", "timer_reset", "end", "session_start"]

    public static func peut(_ role: String, _ genre: String) -> Bool {
        if genresTous.contains(genre) { return role == "scribe" || role == "lead" }
        if genresConduite.contains(genre) { return role == "lead" }
        return false
    }

    /// La liste blanche des clés d'une charge (`SHARE_PAYLOAD_KEYS`), miroir de celle du serveur (`share_push`) : un
    /// double du serveur qui ne reproduit pas ses amputations est un banc qui ment.
    public static let clesCharge: Set<String> = ["k", "t", "id", "v", "running", "elapsedMs", "cycles", "anchor",
                                                 "nav", "navSeq", "on", "exo", "ref", "was", "to", "take", "o", "a", "code", "cxb"]

    /// Ampute une charge comme le serveur : seules les clés de la liste blanche restent.
    public static func amputer(_ charge: JSON) -> JSON {
        guard let o = charge.objet else { return .object([:]) }
        return .object(o.filter { clesCharge.contains($0.key) })
    }

    // MARK: - Le code d'appariement

    /// L'alphabet du serveur : 32 symboles, sans `0`, `1`, `I` ni `O` (confondables). On ne devine pas : un caractère
    /// absent est une erreur qu'on dit, jamais une correction qui consommerait un essai.
    public static let alphabet = "23456789ABCDEFGHJKLMNPQRSTUVWXYZ"
    public static let longueurCode = 8

    public static func codeNorme(_ s: String) -> String {
        String(s.uppercased().unicodeScalars.filter { ($0 >= "0" && $0 <= "9") || ($0 >= "A" && $0 <= "Z") }.map(Character.init))
    }
    public static func codeValide(_ s: String) -> Bool {
        let c = codeNorme(s)
        return c.count == longueurCode && c.allSatisfy { alphabet.contains($0) }
    }
    /// Les caractères saisis qui n'existent dans aucun code, une fois chacun : pour le message, jamais pour corriger.
    public static func caracteresFautifs(_ s: String) -> [Character] {
        var vus: [Character] = []
        for ch in codeNorme(s) where !alphabet.contains(ch) && !vus.contains(ch) { vus.append(ch) }
        return vus
    }
    /// Deux groupes de quatre, pour la voix et la main ; le tiret n'est jamais transmis.
    public static func codeAffiche(_ s: String) -> String {
        let c = codeNorme(s)
        guard c.count == longueurCode else { return c }
        return String(c.prefix(4)) + "-" + String(c.suffix(4))
    }
    /// Le code d'un lien d'invitation, porté par le FRAGMENT (`#j=…`) : un fragment n'est envoyé à aucun serveur.
    public static func codeDuLien(_ lien: String) -> String? {
        guard let r = lien.range(of: #"[#&]j=([0-9A-Za-z-]{1,24})"#, options: .regularExpression) else { return nil }
        let v = String(lien[r].drop { $0 != "=" }.dropFirst())
        return codeValide(v) ? codeNorme(v) : nil
    }
    /// Une recherche qui est un code (`qJoinCode`, A741) : 8 signes d'un tenant, ou 4 + 4 séparés par un tiret ou une espace,
    /// rien d'autre ; « ACR réfrac » n'en est pas un. Ou un lien d'invitation collé.
    public static func codeCherche(_ q: String) -> String? {
        let t = q.trimmingCharacters(in: .whitespacesAndNewlines)
        if let c = codeDuLien(t) { return c }
        guard t.range(of: "^[0-9A-Za-z]{4}[- ]?[0-9A-Za-z]{4}$", options: .regularExpression) != nil, codeValide(t) else { return nil }
        return codeNorme(t)
    }

    // MARK: - Les gardes du fil

    /// `SHARE_KEY_RX` : une clé de coche `visite:bloc:index`, jeu de caractères fermé (index d'objet ET attribut).
    public static func cle(_ v: JSON?) -> String? {
        let t = v.map { $0.texteJS } ?? ""
        let p = t.split(separator: ":", omittingEmptySubsequences: false)
        guard p.count == 3, GardeFous.idSur(String(p[0])), GardeFous.idSur(String(p[1])),
              (1...4).contains(p[2].count), p[2].utf8.allSatisfy({ $0 >= 0x30 && $0 <= 0x39 }) else { return nil }
        return t
    }

    /// `_fnum` : `+v`, sinon la valeur par défaut. Une clé ABSENTE (`undefined`) vaut NaN, `null` vaut 0.
    static func nombre(_ v: JSON?, _ def: Double) -> Double {
        guard let v else { return def }
        return v.nombreJS ?? def
    }
    /// `!!v` de JavaScript.
    static func vrai(_ v: JSON?) -> Bool {
        switch v {
        case nil, .null?: return false
        case .bool(let b)?: return b
        case .number(let n)?: return n != 0 && !n.isNaN
        case .string(let s)?: return !s.isEmpty
        default: return true
        }
    }
    /// `Math.round` : la demie monte.
    static func arrondi(_ x: Double) -> Double { (x + 0.5).rounded(.down) }

    /// L'heure d'un évènement du fil (ISO du serveur ou nombre), 0 si absente (`_ets`).
    public static func heure(_ ts: JSON?) -> Double {
        switch ts {
        case .number(let n)?: return n.isFinite ? n : 0
        case .string(let s)?:
            let f = ISO8601DateFormatter()
            f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            if let d = f.date(from: s) { return (d.timeIntervalSince1970 * 1000).rounded() }
            f.formatOptions = [.withInternetDateTime]
            if let d = f.date(from: s) { return (d.timeIntervalSince1970 * 1000).rounded() }
            return 0
        default: return 0
        }
    }

    /// `tkRefNorm` : une référence de repère reçue, ramenée au jeu FERMÉ (compteur, cycle, étape, repère posologique,
    /// noyau livré, étiquette personnelle) ; tout le reste devient `null`, jamais recopié.
    public static func reference(_ r: JSON?) -> JSON {
        guard let o = r?.objet else { return .null }
        let type = o["type"]?.chaine
        let i = arrondi(nombre(o["i"], .nan))
        switch type {
        case "counter":
            var x: [String: JSON] = ["type": "counter", "id": .string(GardeFous.id(o["id"] ?? .null, prefixe: "c"))]
            if let v = o["v"], !v.estNul {
                let n = arrondi(nombre(v, .nan))
                x["v"] = .number(Swift.max(0, n.isNaN || n == 0 ? 0 : n))
            }
            return .object(x)
        case "timer":
            var x: [String: JSON] = ["type": "timer", "id": .string(GardeFous.id(o["id"] ?? .null, prefixe: "t"))]
            if let h = o["h"]?.nombre, h == 1 || h == 2 { x["h"] = .number(h) }
            return .object(x)
        case "step":
            guard i >= 0, i < 10000 else { return .null }
            return ["type": "step", "b": .string(GardeFous.id(o["b"] ?? .null, prefixe: "b")), "i": .number(i)]
        case "poso":
            guard i >= 0, i < 10000 else { return .null }
            return ["type": "poso", "i": .number(i)]
        case "core":
            let k = GardeFous.texte(o["k"] ?? .null, max: 32)
            return noyau.contains(k) ? ["type": "core", "k": .string(k)] : .null
        case "tag":
            return ["type": "tag", "k": .string(GardeFous.id(o["k"] ?? .null, prefixe: "t"))]
        default: return .null
        }
    }
    /// Un nombre reçu devenu entier, borné : le serveur ne vérifie que « c'est un nombre », et `Int(1e300)` arrête l'app
    /// en pleine session, chez l'hôte comme chez l'invité (relecture). Non fini → 0.
    public static func entier(_ v: Double?, borne: Double = 1e9) -> Int {
        guard let v, v.isFinite else { return 0 }
        return GardeFous.entierSur(v.rounded(), borne: borne)
    }

    /// Les clés du vocabulaire livré (`TAG_CORE`) : une clé inconnue n'est pas « à tolérer », elle n'existe pas.
    public static let noyau: Set<String> = ["renfort", "regul", "dep-base", "arr-lieu", "bilan", "transm", "releve", "depart", "arr-hop"]

    /// `shareNavNorm` : le couple chemin / numéros de visite, indissociable — les clés de coche valent
    /// `visite:bloc:index`. Longueurs égales, non vide, 512 au plus ; une visite fautive est ramenée à 1.
    public static func chemin(_ nav: JSON?, _ seq: JSON?) -> (nav: [String], seq: [Int])? {
        guard let n = nav?.tableau, let s = seq?.tableau, n.count == s.count, !n.isEmpty, n.count <= 512 else { return nil }
        let ids = n.map { GardeFous.id($0, prefixe: "b") }
        let seqs = s.map { x -> Int in
            let v = arrondi(nombre(x, .nan))
            return (v.isFinite && v > 0 && v < 1e6) ? Int(v) : 1
        }
        return (ids, seqs)
    }

    /// `shareCxbNorm` : les ancres d'excursion, références seules — une visite connue → un id de bloc.
    public static func ancres(_ cxb: JSON?, _ seq: [Int]) -> [Int: PliPartage.Ancre] {
        guard let o = cxb?.objet else { return [:] }
        let connues = Set(seq)
        var r: [Int: PliPartage.Ancre] = [:]
        for (k, v) in o {
            let n = arrondi(Double(k.trimmingCharacters(in: .whitespaces)) ?? .nan)
            guard n.isFinite, n > 0, n < 1e6, connues.contains(Int(n)), let w = v.objet else { continue }
            let t = nombre(w["t"], .nan)
            r[Int(n)] = .init(id: GardeFous.id(w["id"] ?? .null, prefixe: "b"), t: t.isNaN ? 0 : t)
        }
        return r
    }

    // MARK: - Le pli (`shareFold`)

    /// Un évènement du fil tel que le serveur le rend.
    public struct EvenementFil: Sendable, Hashable {
        public var genre: String
        public var charge: JSON
        public var acteur: String?
        public var ts: JSON?
        public init(genre: String, charge: JSON, acteur: String? = nil, ts: JSON? = nil) {
            self.genre = genre; self.charge = charge; self.acteur = acteur; self.ts = ts
        }
    }

    /// Plie le journal sur un état. Déterministe et pur. Les valeurs fautives ne sont pas rejetées mais RAMENÉES à
    /// l'inoffensif : un évènement perdu en pleine réanimation serait pire qu'un identifiant régénéré.
    public static func plier(_ evenements: [EvenementFil], base: PliPartage = PliPartage()) -> PliPartage {
        var s = base
        for e in evenements {
            let p = e.charge.objet ?? [:]
            let ets = heure(e.ts)
            switch e.genre {
            case "check":
                if let k = cle(p["k"]) { s.checked.insert(k); s.vgaps[k] = nil }
            case "uncheck":
                if let k = cle(p["k"]) { s.checked.remove(k); s.verified[k] = nil }
            case "verify":
                if let k = cle(p["k"]) { s.verified[k] = .init(a: e.acteur, t: nombre(p["t"], ets)); s.vgaps[k] = nil }
            case "gap":
                if let k = cle(p["k"]) { s.vgaps[k] = .init(a: e.acteur, t: nombre(p["t"], ets)); s.verified[k] = nil }
            case "counter":
                if let id = p["id"], !id.estNul { s.counters[GardeFous.id(id, prefixe: "c")] = nombre(p["v"], 0) }
            case "timer_arm", "timer_stop", "timer_reset":
                if let id = p["id"], !id.estNul {
                    let marche = vrai(p["running"])
                    s.timers[GardeFous.id(id, prefixe: "t")] = .init(running: marche, elapsedMs: nombre(p["elapsedMs"], 0),
                        cycles: nombre(p["cycles"], 0), anchor: nombre(p["anchor"], 0), stoppedAt: marche ? 0 : ets)
                }
            case "nav":
                if let n = chemin(p["nav"], p["navSeq"]) { s.nav = n.nav; s.navSeq = n.seq; s.cxb = ancres(p["cxb"], n.seq) }
            case "flow_end":
                s.flowEnded = vrai(p["on"])
            case "session_start":
                let t = nombre(p["t"], 0)
                if t > 0 { s.startedAt = t }
                s.exercise = vrai(p["exo"])
                if vrai(p["id"]) { s.sessId = p["id"]!.texteJS }
            case "mark":
                let id = GardeFous.id(p["id"] ?? .null, prefixe: "e")
                if let i = s.events.firstIndex(where: { $0.id == id }) {
                    s.events[i].t = nombre(p["t"], s.events[i].t)
                    s.events[i].ref = reference(p["ref"])
                    if let a = e.acteur, !a.isEmpty { s.events[i].a = a }
                } else {
                    s.events.append(.init(id: id, t: nombre(p["t"], ets), ref: reference(p["ref"]), a: e.acteur))
                }
            case "mark_void":
                let id = GardeFous.id(p["id"] ?? .null, prefixe: "e")
                if let i = s.events.firstIndex(where: { $0.id == id }) {
                    if vrai(p["on"]) { let t = nombre(p["t"], ets); s.events[i].voidAt = t == 0 ? 1 : t } else { s.events[i].voidAt = nil }
                }
            case "offline_mark":
                // L'ANNEXE : le relevé de qui a poursuivi seul rejoint le journal, jamais l'état.
                s.annex.append(.init(t: nombre(p["t"], ets), ref: reference(p["ref"]), a: e.acteur))
            default: break
            }
        }
        return s
    }

    // MARK: - L'émission par différence (`shareDiff`)

    /// Un évènement à envoyer : son genre et sa charge (déjà dans la liste blanche).
    public struct Envoi: Sendable, Hashable {
        public var genre: String
        public var charge: JSON
    }

    public static func difference(_ a: PliPartage, _ b: PliPartage) -> [Envoi] {
        var out: [Envoi] = []
        func n(_ x: Double) -> JSON { .number(x) }
        for k in b.checked.sorted() where !a.checked.contains(k) { out.append(.init(genre: "check", charge: ["k": .string(k)])) }
        for k in a.checked.sorted() where !b.checked.contains(k) { out.append(.init(genre: "uncheck", charge: ["k": .string(k)])) }
        for (k, y) in b.verified.sorted(by: { $0.key < $1.key }) where a.verified[k] != y {
            out.append(.init(genre: "verify", charge: ["k": .string(k), "t": n(y.t)]))
        }
        for (k, y) in b.vgaps.sorted(by: { $0.key < $1.key }) where a.vgaps[k] != y {
            out.append(.init(genre: "gap", charge: ["k": .string(k), "t": n(y.t)]))
        }
        for (k, v) in b.counters.sorted(by: { $0.key < $1.key }) where a.counters[k] != v {
            out.append(.init(genre: "counter", charge: ["id": .string(k), "v": n(v)]))
        }
        for (k, y) in b.timers.sorted(by: { $0.key < $1.key }) {
            let x = a.timers[k]
            if x == nil || x!.running != y.running || x!.elapsedMs != y.elapsedMs || x!.cycles != y.cycles || x!.anchor != y.anchor {
                out.append(.init(genre: y.running ? "timer_arm" : "timer_stop",
                                 charge: ["id": .string(k), "running": .bool(y.running), "elapsedMs": n(y.elapsedMs), "cycles": n(y.cycles), "anchor": n(y.anchor)]))
            }
        }
        // Le journal d'actions : append-only des deux côtés. Un repère ne disparaît pas, il s'annule — et l'annulation,
        // réversible, voyage comme un évènement à part entière. Un repère existant qui CHANGE (étiqueté après coup,
        // heure corrigée) émet aussi.
        let vus = Dictionary(a.events.map { ($0.id, $0) }, uniquingKeysWith: { _, d in d })
        for e in b.events {
            guard let v = vus[e.id] else {
                out.append(.init(genre: "mark", charge: ["id": .string(e.id), "t": n(e.t), "ref": e.ref]))
                if let va = e.voidAt { out.append(.init(genre: "mark_void", charge: ["id": .string(e.id), "on": true, "t": n(va)])) }
                continue
            }
            if v.ref != e.ref || v.t != e.t { out.append(.init(genre: "mark", charge: ["id": .string(e.id), "t": n(e.t), "ref": e.ref])) }
            if v.voidAt != e.voidAt {
                out.append(.init(genre: "mark_void", charge: ["id": .string(e.id), "on": .bool(e.voidAt != nil), "t": n(e.voidAt ?? 0)]))
            }
        }
        if a.nav != b.nav || a.navSeq != b.navSeq {
            var cx: [String: JSON] = [:]
            for (k, v) in b.cxb { cx[String(k)] = ["id": .string(v.id), "t": n(v.t)] }
            out.append(.init(genre: "nav", charge: ["nav": .array(b.nav.map { .string($0) }), "navSeq": .array(b.navSeq.map { n(Double($0)) }), "cxb": .object(cx)]))
        }
        if a.flowEnded != b.flowEnded { out.append(.init(genre: "flow_end", charge: ["on": .bool(b.flowEnded)])) }
        // `session_start` porte le placard d'exercice (il ne change qu'avec le démarrage) et l'identité de la session.
        if a.startedAt != b.startedAt && b.startedAt != 0 {
            var c: [String: JSON] = ["t": n(b.startedAt), "exo": .bool(b.exercise)]
            if let id = b.sessId { c["id"] = .string(id) }
            out.append(.init(genre: "session_start", charge: .object(c)))
        }
        return out
    }
}

/// L'état qui voyage, au format du fil (heures en millisecondes depuis 1970, comme la PWA). La frontière entre ce qui
/// voyage et ce qui reste propre à chaque écran (replis, position de lecture, feuilles ouvertes) est ICI : rien de ce
/// qui est propre à un écran n'y figure — l'imposer à l'autre serait un mouvement non commandé.
public struct PliPartage: Sendable, Hashable {
    public struct Trace: Sendable, Hashable { public var a: String?; public var t: Double }
    public struct Minuteur: Sendable, Hashable {
        public var running: Bool
        public var elapsedMs: Double
        public var cycles: Double
        public var anchor: Double
        public var stoppedAt: Double
    }
    public struct Ancre: Sendable, Hashable { public var id: String; public var t: Double }
    public struct Repere: Sendable, Hashable {
        public var id: String
        public var t: Double
        public var ref: JSON
        public var a: String?
        public var voidAt: Double?
    }
    public struct Annexe: Sendable, Hashable { public var t: Double; public var ref: JSON; public var a: String? }

    public var checked: Set<String> = []
    public var verified: [String: Trace] = [:]
    public var vgaps: [String: Trace] = [:]
    public var counters: [String: Double] = [:]
    public var timers: [String: Minuteur] = [:]
    public var nav: [String] = []
    public var navSeq: [Int] = []
    public var cxb: [Int: Ancre] = [:]
    public var events: [Repere] = []
    public var flowEnded = false
    public var annex: [Annexe] = []
    public var startedAt: Double = 0
    public var exercise = false
    public var sessId: String?
    public init() {}
}

// MARK: - Une session ↔ l'état qui voyage

extension Date {
    var ms: Double { (timeIntervalSince1970 * 1000).rounded() }
    init(ms: Double) { self.init(timeIntervalSince1970: ms / 1000) }
}

public extension PliPartage {
    /// `shareSnap` : ce qu'une session donne à voir. Les ACTEURS ne sont pas posés (le serveur les écrit) ; les
    /// repères ne portent que leur référence.
    init(session s: Session) {
        self.init()
        checked = s.coches
        verified = s.verifiees.mapValues { Trace(a: nil, t: $0.ms) }
        vgaps = s.ecarts.mapValues { Trace(a: nil, t: $0.ms) }
        counters = s.compteurs.mapValues(Double.init)
        timers = s.minuteurs.mapValues {
            Minuteur(running: $0.enMarche, elapsedMs: $0.ecouleMs, cycles: Double($0.cycles), anchor: $0.depuis?.ms ?? 0, stoppedAt: $0.arreteDepuis?.ms ?? 0)
        }
        nav = s.chemin.map(\.bloc)
        navSeq = s.chemin.map(\.visite)
        cxb = s.ancres.mapValues { Ancre(id: $0, t: 0) }
        events = s.journal.map { Repere(id: $0.id, t: $0.t.ms, ref: Self.ref(de: $0), a: nil, voidAt: $0.annuleLe?.ms) }
        flowEnded = s.algorithmeTermine
        exercise = s.exercice
        startedAt = s.debut.ms
        sessId = s.id
    }

    /// La référence d'un repère au format du fil. Un repère libre, une décision ou l'entrée d'une complication n'ont pas
    /// de référence dans le vocabulaire du partage : ils voyagent par leur heure seule (`null`), et le libellé reste ici.
    static func ref(de e: Evenement) -> JSON {
        switch e.ref {
        case .etape(let b, let i): return ["type": "step", "b": .string(b), "i": .number(Double(i))]
        case .compteur(let id):
            var o: [String: JSON] = ["type": "counter", "id": .string(id)]
            if let v = e.valeur { o["v"] = .number(Double(v)) }
            return .object(o)
        case .arretCycle(let m): return ["type": "timer", "id": .string(m), "h": 1]
        case .repriseCycle(let m): return ["type": "timer", "id": .string(m), "h": 2]
        case .decision, .complication, .libre: return .null
        }
    }
}

public extension Session {
    /// Le MIROIR : l'état reçu remplace l'état qui voyage de cette session ; ce qui est propre à l'écran (alarme vue,
    /// libellés donnés ici, minuteurs et compteurs ajoutés ici) reste. Un repère dont la référence n'a pas d'équivalent
    /// ici devient un repère libre sans texte ; s'il existait déjà, il garde son libellé local (règle 15).
    mutating func appliquer(_ p: PliPartage) {
        coches = p.checked
        verifiees = p.verified.mapValues { Date(ms: $0.t) }
        ecarts = p.vgaps.mapValues { Date(ms: $0.t) }
        for (k, v) in p.counters { compteurs[k] = Partage.entier(v) }
        for (k, m) in p.timers {
            var e = minuteurs[k] ?? EtatMinuteur()
            e.enMarche = m.running
            e.ecouleMs = EtatMinuteur.tempsLu(m.elapsedMs)
            // A2104 : un tour reparti seul ne voyage pas (le format transmis ne change pas) ; il se lit au numéro qui avance sans que
            // le temps ait été remis à zéro par un geste.
            let n = Partage.entier(m.cycles), seuls = (e.toursSeuls ?? 0) + Swift.max(-1_000_000, Swift.min(1_000_000, n - e.cycles))
            e.toursSeuls = e.ecouleMs > 0 && seuls > 0 ? seuls : nil
            e.cycles = n
            e.depuis = m.running && m.anchor > 0 ? Date(ms: m.anchor) : nil
            e.arreteDepuis = !m.running && m.stoppedAt > 0 ? Date(ms: m.stoppedAt) : nil
            if m.running, m.anchor > 0, e.premierLancement == nil { e.premierLancement = Date(ms: m.anchor) }
            minuteurs[k] = e
        }
        if !p.nav.isEmpty {
            chemin = zip(p.nav, p.navSeq).map { Passage(bloc: $0, visite: $1) }
            prochaineVisite = (p.navSeq.max() ?? 0) + 1
        }
        ancres = p.cxb.mapValues(\.id)
        let avant = Dictionary(journal.map { ($0.id, $0) }, uniquingKeysWith: { _, d in d })
        journal = p.events.map { r in
            var e = avant[r.id] ?? Evenement(id: r.id, t: Date(ms: r.t), ref: .libre(nil))
            e.t = Date(ms: r.t)
            e.annuleLe = r.voidAt.map { Date(ms: $0) }
            switch (r.ref["type"].chaine, r.ref) {
            case ("step"?, let o):
                if let b = o["b"].chaine, let i = o["i"].nombre { e.ref = .etape(bloc: b, index: Partage.entier(i, borne: 1e6)) }
            case ("counter"?, let o):
                if let id = o["id"].chaine { e.ref = .compteur(id); e.valeur = o["v"].nombre.map { Partage.entier($0) } }
            case ("timer"?, let o):
                if let id = o["id"].chaine, let h = o["h"].nombre { e.ref = h == 1 ? .arretCycle(minuteur: id) : .repriseCycle(minuteur: id) }
            default:
                if avant[r.id] == nil { e.ref = .libre(nil) }
            }
            return e
        }
        algorithmeTermine = p.flowEnded
        exercice = p.exercise
        if p.startedAt > 0 { debut = Date(ms: p.startedAt) }
    }
}
