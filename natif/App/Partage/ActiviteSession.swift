#if canImport(ActivityKit) && os(iOS)
import ActivityKit
import AppIntents
import Foundation
import AidesMoteur

/// L'activité en direct d'une session (écran verrouillé, Dynamic Island, Smart Stack) : ce qu'on en lit d'un coup d'œil
/// (A2060). Partagée par l'app et son extension de widgets. Aucune donnée patient : les mots de l'aide et des heures.
struct ActiviteSession: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var oeil: CoupDOeil
        /// Le cycle vient de repartir seul : l'heure de l'échéance, à dire encore quelques secondes.
        var annonce: Date?
        /// « Bloquer les appuis » est levé dans l'app, pas ici : les gestes se lisent, sans leur « ＋ » (A2062).
        var bloque = false
    }
    var aideId: String
    var sessionId: String
    var titre: String
}

/// Le « ＋ » d'un geste sur l'écran verrouillé ou la Dynamic Island (A2060). Le système l'exécute dans le processus de
/// l'APP, lancée au besoin en arrière-plan ; l'extension n'a que le bouton. `avant` : le compte affiché — touché deux
/// fois, ou après un geste fait dans l'app, il ne compte pas deux fois.
struct CompterGeste: LiveActivityIntent {
    static let title: LocalizedStringResource = "Compter un geste"
    static let isDiscoverable = false

    @Parameter(title: "Aide") var aide: String
    @Parameter(title: "Session") var session: String
    @Parameter(title: "Geste") var geste: String
    @Parameter(title: "Compte") var avant: Int

    init() {}
    init(aide: String, session: String, geste: String, avant: Int) {
        self.aide = aide; self.session = session; self.geste = geste; self.avant = avant
    }

    func perform() async throws -> some IntentResult {
        await GesteActivite.compter?(aide, session, geste, avant)
        return .result()
    }
}

/// Ce que l'app branche au lancement ; nil dans l'extension.
@MainActor enum GesteActivite {
    static var compter: (@MainActor (_ aide: String, _ session: String, _ geste: String, _ avant: Int) -> Void)?
}
#endif
