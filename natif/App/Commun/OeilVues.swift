import SwiftUI
import AidesMoteur

/// Le temps qui mène, écrit par une HEURE : le système le fait avancer seul (activité en direct, app endormie, écran
/// toujours allumé de la montre). `du` : l'échéance est passée, on dit depuis quand.
struct TempsOeil: View {
    let o: CoupDOeil
    var du: Date?

    var body: some View {
        if let d = du ?? depuis {
            Text(d, style: .timer)
        } else if o.phase == .marche, let fin = o.fin {
            Text(timerInterval: fin.addingTimeInterval(-max(1, o.duree))...fin, countsDown: true, showsHours: o.duree >= 3600)
        } else {
            Text(duree(o.fige.rounded(.up)))
        }
    }

    private var depuis: Date? {
        switch o.phase {
        case .echu, .arrete, .chrono: o.depuis
        default: nil
        }
    }
}

extension CoupDOeil {
    /// L'échéance à dire : un minuteur simple échu et pas encore vu.
    var echeance: Date? { phase == .echu && !vu ? depuis : nil }

    /// Les deux lignes à côté du temps : où l'on en est, et ce que le temps compte.
    func lignes(du: Date?) -> (haut: String, bas: String) {
        let mot = motBref, quoi = mot.isEmpty ? tete : mot
        if du != nil { return ("△ C’est l’heure", quoi) }
        switch phase {
        case .marche: return (boucle ? tete : bloc, mot.isEmpty ? (boucle ? "Fin du cycle dans" : tete) : mot + " dans")
        case .echu: return ("△ Échéance passée", quoi)
        case .arrete: return (arret, reprise.isEmpty ? "Cycle arrêté depuis" : "Arrêté depuis")
        case .chrono: return (bloc, tete)
        case .pause: return (tete, "En pause")
        case .pret: return ("Session en cours", boucle ? "Cycle prêt" : tete + ", prêt")
        case .sans: return ("Session en cours", bloc)
        }
    }
}
