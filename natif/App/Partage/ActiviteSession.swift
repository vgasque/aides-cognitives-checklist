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
        /// « RACS » touché une fois : la carte demande confirmation (A2065).
        var demande: Date?
        /// Un toucher qui n'a pas été pris : ce qu'il faut refaire (A2067).
        var refus: String?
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
        await GesteActivite.jouer?(aide, session, .compter(geste: geste, avant: avant))
        return .result()
    }
}

/// Les gestes du minuteur sur la carte (A2064, A2065) : « Vu », « RACS » en deux touchers, « Nouvel arrêt », « Démarrer » (A2068). Chacun porte ce que la
/// carte montrait ; l'app juge, et ne fait rien si l'état a changé depuis.
struct AgirMinuteur: LiveActivityIntent {
    static let title: LocalizedStringResource = "Agir sur un minuteur"
    static let isDiscoverable = false

    @Parameter(title: "Aide") var aide: String
    @Parameter(title: "Session") var session: String
    @Parameter(title: "Geste") var quoi: String
    @Parameter(title: "Minuteur") var minuteur: String
    /// L'heure affichée : l'échéance de « Vu », la demande que « Confirmer » confirme.
    @Parameter(title: "Heure") var heure: Double

    enum Quoi: String { case vu, demander, annuler, confirmer, reprendre, demarrer }

    init() {}
    init(_ quoi: Quoi, aide: String, session: String, minuteur: String, heure: Date? = nil) {
        self.quoi = quoi.rawValue; self.aide = aide; self.session = session; self.minuteur = minuteur
        self.heure = heure?.timeIntervalSince1970 ?? 0
    }

    func perform() async throws -> some IntentResult {
        let h = Date(timeIntervalSince1970: heure)
        let g: GesteActivite.Geste? = switch Quoi(rawValue: quoi) {
        case .vu: .vu(minuteur: minuteur, echeance: h)
        case .demander: .demanderArret
        case .annuler: .annulerArret
        case .confirmer: .confirmerArret(minuteur: minuteur, demande: h)
        case .reprendre: .reprendreCycle(minuteur: minuteur)
        case .demarrer: .demarrer(minuteur: minuteur)
        case nil: nil
        }
        if let g { await GesteActivite.jouer?(aide, session, g) }
        return .result()
    }
}

/// Ce que l'app branche au lancement ; nil dans l'extension. Attendu jusqu'au bout : iOS endort l'app dès que le geste rend la
/// main, et la carte gardait l'état d'avant.
@MainActor enum GesteActivite {
    enum Geste: Sendable {
        case compter(geste: String, avant: Int)
        case vu(minuteur: String, echeance: Date)
        case demanderArret, annulerArret
        case confirmerArret(minuteur: String, demande: Date)
        case reprendreCycle(minuteur: String)
        case demarrer(minuteur: String)
    }
    static var jouer: (@MainActor (_ aide: String, _ session: String, _ geste: Geste) async -> Void)?
}
#endif
