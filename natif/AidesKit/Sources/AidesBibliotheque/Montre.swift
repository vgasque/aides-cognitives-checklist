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
    case lancer(minuteur: String)
    case pause(minuteur: String)
    case remettre(minuteur: String)
    case acquitter(minuteur: String)
    /// Le « ＋ » d'un compteur qui valait `avant`.
    case compter(compteur: String, avant: Int)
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
        switch g {
        case .cocher(let p, let i, let v):
            guard passageCourant == p, estCochee(i) != v else { return false }
            basculer(i, aide: aide, t: t)
            return estCochee(i) == v
        case .continuer(let p):
            guard passageCourant == p else { return false }
            return continuer(aide: aide, t: t)
        case .choisir(let p, let o):
            guard passageCourant == p else { return false }
            return choisir(o, aide: aide, t: t)
        case .lancer(let id):
            guard let m = minuteurs[id], !m.enMarche else { return false }
            if estEchu(id, aide: aide) { remettre(id) }
            demarrer(id, t: t)
            return true
        case .pause(let id):
            guard minuteurs[id]?.enMarche == true else { return false }
            pause(id, t: t)
            return true
        case .remettre(let id):
            guard let m = minuteurs[id], m.ecouleMs > 0 || m.enMarche else { return false }
            remettre(id)
            return true
        case .acquitter(let id):
            guard let m = minuteurs[id], !m.vu else { return false }
            acquitter(id)
            return true
        case .compter(let id, let avant):
            guard let c = aide.compteurs.first(where: { $0.id == id }), (compteurs[id] ?? c.depart) == avant else { return false }
            incrementer(id, aide: aide, t: t)
            return true
        }
    }
}

/// Ce que l'iPhone envoie à la montre : chaque session vive (hors exercice) et l'aide telle que sa session la voit,
/// sans images ni documents (le poignet n'en montre pas, et le contexte de WatchConnectivity doit rester léger).
public struct MiroirMontre: Codable, Sendable, Equatable {
    public struct Entree: Codable, Sendable, Equatable, Identifiable {
        public var session: Session
        public var aide: JSON
        public var id: String { session.aideId }
        /// L'aide relue par la migration (règle 5) : le miroir est une donnée entrante comme une autre.
        public var aideLue: Aide { Migration.aide(aide) }
    }
    public static let version = 1
    public var v = MiroirMontre.version
    public var entrees: [Entree]

    public init(entrees: [Entree]) { self.entrees = entrees }

    /// Le miroir de ces sessions.
    public static func de(_ L: [(Session, Aide)]) -> MiroirMontre {
        MiroirMontre(entrees: L.filter { !$0.0.exercice && $0.0.finLe == nil }
            .sorted { $0.0.debut > $1.0.debut }
            .map { s, a in
                let j = Echange.leger(["fiches": [a.avec(s).json]])["fiches"].tableau?.first ?? a.avec(s).json
                return Entree(session: s, aide: j)
            })
    }

    public func donnees() -> Data? { try? JSONEncoder().encode(self) }

    /// Relu, borné : une version inconnue ou un fichier illisible donnent un miroir vide.
    public static func lu(_ d: Data?) -> MiroirMontre {
        guard let d, let m = try? JSONDecoder().decode(MiroirMontre.self, from: d), m.v == version else { return MiroirMontre(entrees: []) }
        return MiroirMontre(entrees: Array(m.entrees.prefix(8)))
    }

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

    /// Le geste appliqué tout de suite à la copie du poignet (la réponse de l'iPhone la remplacera).
    public mutating func appliquer(_ g: GesteDate) {
        guard let i = entrees.firstIndex(where: { $0.session.id == g.session }) else { return }
        let a = entrees[i].aideLue
        entrees[i].session.appliquer(g.geste, aide: a, t: g.t)
    }
}

extension Bibliotheque {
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
