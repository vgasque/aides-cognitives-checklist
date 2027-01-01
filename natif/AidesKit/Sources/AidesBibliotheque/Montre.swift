import Foundation
import AidesModele
import AidesMoteur

// L'APPLE WATCH EN MIROIR (lot 12, A2021). L'iPhone tient la session ; la montre en reçoit une copie (le miroir) et y
// fait des gestes, que l'iPhone rejoue sur SA session avant de renvoyer le miroir. Rien ne passe par un serveur :
// WatchConnectivity relie la montre appairée à son iPhone. Chaque geste porte ce qu'il attend (le passage, la coche
// voulue, le compte d'avant) : rejoué deux fois, ou arrivé après un geste fait sur l'iPhone, il ne fait rien de plus.

/// Un geste fait au poignet.
public enum GesteMontre: Codable, Sendable, Hashable {
    /// L'étape `index` du passage `passage` doit être cochée (`coche == true`) ou non.
    case cocher(passage: Session.Passage, index: Int, coche: Bool)
    case continuer(passage: Session.Passage)
    case choisir(passage: Session.Passage, option: Int)
    /// Les gestes d'un minuteur portent l'empreinte de l'état vu au poignet (`Session.empreinte`) : un « lancer » resté en
    /// file, ou reçu deux fois, ne relance pas un minuteur arrêté depuis sur l'iPhone.
    case lancer(minuteur: String, vu: String)
    case pause(minuteur: String, vu: String)
    case remettre(minuteur: String, vu: String)
    case acquitter(minuteur: String, vu: String)
    /// Le « ＋ » d'un compteur qui valait `avant` : il coche l'étape du bloc qui compte ce geste, comme sur l'iPhone.
    case compter(compteur: String, avant: Int)
    /// Le cycle repart (« ✓ Analyse du rythme »), s'arrête (« RACS »), reprend (« Nouvel arrêt ») — A2061.
    case cycleSuivant(minuteur: String, vu: String)
    case arreterCycle(minuteur: String, vu: String)
    case reprendreCycle(minuteur: String, vu: String)
    /// Une complication s'ouvre depuis le passage `passage` ; « Reprendre » en revient.
    case complication(cible: String, passage: Session.Passage)
    case reprendre(passage: Session.Passage)
    /// Une heure notée, sans mot.
    case horodater
}

/// Un geste, pour quelle session, et quand il a été fait (l'heure du poignet : c'est elle que le journal retient).
public struct GesteDate: Codable, Sendable, Hashable {
    public var session: String
    public var aide: String
    public var geste: GesteMontre
    public var t: Date
    public init(session: String, aide: String, geste: GesteMontre, t: Date) {
        self.session = session; self.aide = aide; self.geste = geste; self.t = t
    }
}

extension Session {
    /// Rejoue un geste de la montre. Rend vrai s'il a changé quelque chose ; un geste périmé (on a avancé depuis, la
    /// coche est déjà dans l'état voulu, le compteur a bougé) ne fait rien.
    @discardableResult
    public mutating func appliquer(_ g: GesteMontre, aide: Aide, t: Date) -> Bool {
        // A2080 : un geste fait hors de portée arrive après d'autres ; le journal reste dans l'ordre des heures.
        defer { rangerSiEnRetard(t) }
        switch g {
        case .cocher(let p, let i, let v):
            guard passageCourant == p, estCochee(i) != v else { return false }
            basculer(i, aide: aide, t: t)
            return estCochee(i) == v
        case .continuer(let p):
            // La règle de l'iPhone : « Continuer » attend les étapes nécessaires (A972, A1534).
            guard passageCourant == p, restantes(aide) == 0 else { return false }
            return continuer(aide: aide, t: t)
        case .choisir(let p, let o):
            guard passageCourant == p else { return false }
            return choisir(o, aide: aide, t: t)
        case .lancer(let id, let vu), .pause(let id, let vu), .remettre(let id, let vu), .acquitter(let id, let vu),
             .cycleSuivant(let id, let vu), .arreterCycle(let id, let vu), .reprendreCycle(let id, let vu):
            // Les deux côtés jugent l'état à l'heure du geste : l'horloge d'abord, l'empreinte ensuite.
            avancer(aide: aide, t: t)
            guard minuteurs[id] != nil, empreinte(minuteur: id, aide: aide) == vu else { return false }
            // A2080 : reçu en retard, le geste trouve un cycle déjà reparti ; il s'applique au cycle où il a été fait.
            // A2099 : jugé avant de revenir au cycle du geste, qui refait le départ.
            if case .cycleSuivant = g, secondAppui(id, aide: aide, t: t) { return false }
            if case .cycleSuivant = g { revenirAuCycle(de: id, aide: aide, t: t, numero: true) }
            else { revenirAuCycle(de: id, aide: aide, t: t, numero: false) }
            let m = minuteurs[id]!
            switch g {
            case .lancer:
                guard !m.enMarche else { return false }
                if estEchu(id, aide: aide) { remettre(id) }
                demarrer(id, t: t)
            case .pause:
                guard m.enMarche else { return false }
                pause(id, t: t)
            case .remettre:
                guard m.ecouleMs > 0 || m.enMarche else { return false }
                remettre(id)
            case .cycleSuivant, .arreterCycle:
                guard m.enMarche, let def = aide.minuteurs.first(where: { $0.id == id }), def.nature == .cycle, def.boucle else { return false }
                if case .cycleSuivant = g { if analyseAttendue(id, aide: aide, t: t) { relancer(id, t: t) } else { cycleSuivant(id, t: t) } } else {
                    guard def.arret != nil else { return false }
                    arreterCycle(id, aide: aide, t: t)
                }
            case .reprendreCycle:
                guard cycleArrete(id, aide: aide) else { return false }
                reprendreCycle(id, aide: aide, t: t)
            default:
                guard !m.vu else { return false }
                acquitter(id)
            }
            return true
        case .compter(let id, let avant):
            guard let c = aide.compteurs.first(where: { $0.id == id }), (compteurs[id] ?? c.depart) == avant else { return false }
            // Un doigt ganté ou qui tremble touche deux fois : dans la même seconde, un seul geste (A2062).
            if let d = dernierGeste(id), abs(t.timeIntervalSince(d)) < 1 { return false }
            // A2080 : le minuteur que ce geste relance l'a peut-être été depuis (une étape, un autre compteur) : le plus
            // récent des deux gestes tient, un geste ancien ne le ramène pas en arrière.
            let avant = minuteurs[c.relance], parti = avant.flatMap { m in m.enMarche ? m.depuis?.addingTimeInterval(-m.ecouleMs / 1000) : nil }
            noterGeste(id, aide: aide, t: t)
            if let avant, let parti, !(aide.minuteurs.first { $0.id == c.relance }?.boucle ?? true), parti > t { rendre(c.relance, avant) }
            return true
        case .complication(let cible, let p):
            guard passageCourant == p else { return false }
            return ouvrirComplication(cible, aide: aide, t: t)
        case .reprendre(let p):
            guard passageCourant == p else { return false }
            return reprendre(aide: aide, t: t)
        case .horodater:
            // Le même geste reçu deux fois (message, puis file) porte la même heure.
            guard !journal.contains(where: { e in if case .libre = e.ref { return e.t == t } else { return false } }) else { return false }
            horodater(t: t)
            return true
        }
    }
}

/// Ce que l'iPhone envoie à la montre : chaque session vive, exercice compris (il se dit, A2066), et l'aide telle que sa session la voit,
/// sans images ni documents (le poignet n'en montre pas, et le contexte de WatchConnectivity doit rester léger).
public struct MiroirMontre: Codable, Sendable, Equatable {
    public struct Entree: Codable, Sendable, Equatable, Identifiable {
        public var session: Session
        public let aide: JSON
        /// L'aide relue UNE fois, à la réception, par la migration (règle 5) : le miroir est une donnée entrante.
        public let aideLue: Aide
        public var id: String { session.aideId }

        public init(session: Session, aide: JSON) { self.session = session; self.aide = aide; aideLue = Migration.aide(aide) }
        enum CodingKeys: String, CodingKey { case session, aide }
        public init(from d: Decoder) throws {
            let c = try d.container(keyedBy: CodingKeys.self)
            self.init(session: try c.decode(Session.self, forKey: .session), aide: try c.decode(JSON.self, forKey: .aide))
        }
        public func encode(to e: Encoder) throws {
            var c = e.container(keyedBy: CodingKeys.self)
            try c.encode(session, forKey: .session); try c.encode(aide, forKey: .aide)
        }
        public static func == (a: Entree, b: Entree) -> Bool { a.session == b.session && a.aide == b.aide }
    }
    /// Ce que WatchConnectivity porte sans peine : au-delà, les sessions les plus anciennes ne partent pas.
    public static let tailleMax = 60_000
    public static let version = 1
    public var v = MiroirMontre.version
    public var entrees: [Entree]

    public init(entrees: [Entree]) { self.entrees = entrees }

    /// Le miroir de ces sessions.
    public static func de(_ L: [(Session, Aide)]) -> MiroirMontre {
        MiroirMontre(entrees: L.filter { $0.0.finLe == nil }
            .sorted { $0.0.debut > $1.0.debut }
            .map { s, a in
                let a = a.avec(s).sansProvenances.json, j = Echange.leger(["fiches": [a]])["fiches"].tableau?.first ?? a
                return Entree(session: s.pourLePoignet(), aide: j)
            })
    }

    /// Les octets à envoyer, clés triées (deux miroirs égaux font les mêmes octets) ; vide si même une seule
    /// session dépasse `tailleMax` (rien envoyer laisserait au poignet une session finie, minuteurs en marche). Trop gros, le miroir perd ses sessions les plus anciennes (la plus récente part toujours).
    public func donnees() -> Data? { envoi()?.octets }

    /// Ce qui part, et sous quelle clé : `m` tel quel s'il tient ; sinon `z`, comprimé, avant de perdre une session (une longue aide
    /// partait vide, et la montre disait « rien en cours », A2066). `lourd` : une session au moins n'est pas partie.
    public struct Envoi: Sendable, Equatable { public let cle: String; public let octets: Data; public let lourd: Bool }

    public func envoi(comprimer: (Data) -> Data? = { _ in nil }) -> Envoi? {
        let enc = JSONEncoder(); enc.outputFormatting = .sortedKeys
        var m = self
        while true {
            guard let d = try? enc.encode(m) else { return nil }
            let lourd = m.entrees.count < entrees.count
            if d.count <= Self.tailleMax { return Envoi(cle: "m", octets: d, lourd: lourd) }
            if let z = comprimer(d), z.count <= Self.tailleMax { return Envoi(cle: "z", octets: z, lourd: lourd) }
            guard !m.entrees.isEmpty else { return nil }
            m.entrees.removeLast()
        }
    }

    /// Relu, borné ; nil si la version est inconnue ou les octets illisibles : la montre le DIT, elle n'affiche pas « rien en cours ».
    public static func lisible(_ d: Data?) -> MiroirMontre? {
        guard let d, let m = try? JSONDecoder().decode(MiroirMontre.self, from: d), m.v == version else { return nil }
        return MiroirMontre(entrees: Array(m.entrees.prefix(8)))
    }
    public static func lu(_ d: Data?) -> MiroirMontre { lisible(d) ?? MiroirMontre(entrees: []) }

    /// Le pas de l'horloge du poignet : les minuteurs de la copie avancent comme ceux de l'iPhone (un cycle qui boucle
    /// compte, un cycle simple s'arrête échu). Rend les minuteurs arrivés à échéance pendant ce pas, pour l'haptique.
    @discardableResult
    public mutating func avancer(_ t: Date) -> [String] {
        var echus: [String] = []
        for i in entrees.indices {
            let a = entrees[i].aideLue
            echus += entrees[i].session.avancer(aide: a, t: t)
        }
        return echus
    }

    /// Un battement du poignet sur la session `id`, relue dans la copie du moment (l'iPhone peut l'avoir remplacée).
    public mutating func battre(session id: String, t: Date) -> BattementMontre? {
        guard let i = entrees.firstIndex(where: { $0.session.id == id }) else { return nil }
        let avant = entrees[i].session, aide = entrees[i].aideLue
        avancer(t)
        return BattementMontre(aide: aide, avant: avant, apres: entrees[i].session)
    }

    /// Le geste appliqué tout de suite à la copie du poignet (la réponse de l'iPhone la remplacera).
    public mutating func appliquer(_ g: GesteDate) {
        guard let i = entrees.firstIndex(where: { $0.session.id == g.session }) else { return }
        let a = entrees[i].aideLue
        entrees[i].session.appliquer(g.geste, aide: a, t: g.t)
    }

    /// L'empreinte d'un minuteur de la copie, à l'heure du geste (l'horloge du poignet d'abord).
    public mutating func empreinte(session: String, minuteur id: String, t: Date) -> String {
        guard let i = entrees.firstIndex(where: { $0.session.id == session }) else { return "-" }
        let a = entrees[i].aideLue
        entrees[i].session.avancer(aide: a, t: t)
        return entrees[i].session.empreinte(minuteur: id, aide: a)
    }
}

/// Une session relue VIVANTE, puis avancée à l'heure du battement : ce que l'`Echeancier` compare (A2061).
public struct BattementMontre: Sendable {
    public let aide: Aide
    public let avant: Session
    public let apres: Session
}

extension Bibliotheque {
    /// Un battement de la montre seule : la session vive de cette aide, relue à chaque fois, avancée à `t`.
    public func battre(_ aideId: String, t: Date) -> BattementMontre? {
        guard let a = aideEnSession(aideId), let avant = session(pour: a) else { return nil }
        modifier(a) { $0.avancer(aide: a, t: t) }
        return BattementMontre(aide: a, avant: avant, apres: session(pour: a) ?? avant)
    }

    /// Le miroir des sessions vives de cet appareil.
    public var miroirMontre: MiroirMontre {
        MiroirMontre.de(sessions.values.compactMap { s in aide(s.aideId).map { (s, $0) } })
    }

    /// Rejoue un geste reçu de la montre sur la session vive qu'il vise (rien si elle a été terminée ou remplacée).
    @discardableResult
    public func rejouer(_ g: GesteDate) -> Bool {
        guard let s = sessions[g.aide], s.id == g.session, let a = aideEnSession(g.aide) else { return false }
        var fait = false
        modifier(a) { fait = $0.appliquer(g.geste, aide: a, t: g.t) }
        return fait
    }
}
