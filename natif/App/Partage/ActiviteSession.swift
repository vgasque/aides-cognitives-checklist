#if canImport(ActivityKit) && os(iOS)
import ActivityKit
import Foundation

/// L'activité en direct d'une session (écran verrouillé, Dynamic Island) : l'aide, le bloc, et le cycle qui tourne.
/// Partagée par l'app et son extension de widgets. Aucune donnée patient : un titre d'aide, un titre de bloc, des heures.
struct ActiviteSession: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        /// Le bloc courant.
        var bloc: String
        /// Le minuteur affiché (le cycle qui tourne, sinon le premier qui tourne), son libellé et son échéance.
        var minuteur: String?
        var fin: Date?
        /// Le mot d'échéance (« Analyse du rythme »), vide sinon.
        var mot: String
        /// Le cycle en cours (1, 2, …), 0 sans cycle.
        var cycle: Int
        var exercice: Bool
    }
    var aideId: String
    var titre: String
}
#endif
