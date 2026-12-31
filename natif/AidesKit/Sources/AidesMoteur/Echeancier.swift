import Foundation
import AidesModele

/// Ce qui vient d'arriver au bout, et ce qui va y arriver (A2061). La montre compare, à chaque battement, la session
/// VIVANTE à ce qu'elle en avait vu : jamais à la session reçue à l'ouverture de l'écran, où rien ne tournait encore.
/// L'iPhone peut avoir compté le cycle avant elle et envoyé son miroir : l'échéance se voit quand même, une seule fois.
public struct Echeancier: Sendable {
    public struct Echeance: Equatable, Sendable {
        public let minuteur: String
        /// L'heure de l'échéance elle-même, pas celle du battement qui la voit.
        public let t: Date
        /// Un cycle qui boucle est déjà reparti : ce cycle-là (`EtatMinuteur.cycles`).
        public let boucle: Bool
        public let cycles: Int
    }
    public struct Pas: Equatable, Sendable {
        public var echeances: [Echeance] = []
        /// Les minuteurs dont le signal d'avant la fin est dû (une fois par passage, A1548).
        public var bientot: [String] = []
    }
    private struct Vue { var fin: Date?; var cycles: Int; var echu: Bool }

    private var session: String?
    private var vues: [String: Vue] = [:]
    private var prevenus: [String: Int] = [:]

    public init() {}

    /// `avant` : la session telle que lue, avant de l'avancer (elle ne sert qu'au premier battement) ; `apres` : avancée à `t`.
    public mutating func battre(avant: Session, apres: Session, aide: Aide, t: Date) -> Pas {
        if session != apres.id { session = apres.id; vues = [:]; prevenus = [:] }
        var pas = Pas()
        for def in aide.minuteurs where def.nature == .cycle && def.secondes > 0 {
            guard let m = apres.minuteurs[def.id] else { continue }
            let periode = Double(def.secondes)
            let vue = vues[def.id] ?? Self.voir(avant, def, aide: aide)
            let ici = Self.voir(apres, def, aide: aide)
            vues[def.id] = ici
            if def.boucle {
                // « Cycle suivant » compte aussi un cycle : seul celui qui part à l'heure prévue est une échéance.
                if m.enMarche, m.cycles > vue.cycles, let prevue = vue.fin, let fin = ici.fin {
                    let debut = fin.addingTimeInterval(-periode), n = debut.timeIntervalSince(prevue) / periode
                    if n > -0.5, abs(n - n.rounded()) * periode < 0.5 {
                        pas.echeances.append(Echeance(minuteur: def.id, t: debut, boucle: true, cycles: m.cycles))
                    }
                }
            // A2080 : un geste retiré peut poser le minuteur déjà échu, « sans sonner » (`annuler`) ; seule une vraie échéance
            // compte un cycle.
            } else if ici.echu, !vue.echu, !m.vu, m.cycles > vue.cycles {
                pas.echeances.append(Echeance(minuteur: def.id, t: m.arreteDepuis ?? t, boucle: false, cycles: m.cycles))
            }
            if let pre = def.signalAvant, def.secondes > pre, m.enMarche, let r = apres.restant(def.id, aide: aide, t: t) {
                if r > Double(pre) { prevenus[def.id] = nil }
                else if r > 0, prevenus[def.id] != m.cycles { prevenus[def.id] = m.cycles; pas.bientot.append(def.id) }
            }
        }
        return pas
    }

    private static func voir(_ s: Session, _ def: Minuteur, aide: Aide) -> Vue {
        let m = s.minuteurs[def.id]
        let fin = m.flatMap { m in m.enMarche ? m.depuis?.addingTimeInterval(Double(def.secondes) - m.ecouleMs / 1000) : nil }
        return Vue(fin: fin, cycles: m?.cycles ?? 0, echu: s.estEchu(def.id, aide: aide))
    }
}
