import SwiftUI
import AidesModele

/// Les registres (AGENTS.md, règle 8), en couleurs SYSTÈME : rouge = ce qui tue si on l'oublie,
/// orange = là où l'on risque de se tromper, vert = fait, bleu (la teinte de l'app) = l'action.
/// Une couleur n'est JAMAIS seule : toujours un symbole et un mot.
extension Niveau {
    public var mot: String? {
        switch self {
        case .critique: "Critique"
        case .vigilance: "Vigilance"
        case .ordinaire: nil
        }
    }

    public var couleur: Color {
        switch self {
        case .critique: .red
        case .vigilance: .orange
        case .ordinaire: .primary
        }
    }

    public var symbole: String? {
        switch self {
        case .critique: "exclamationmark.octagon.fill"
        case .vigilance: "exclamationmark.triangle.fill"
        case .ordinaire: nil
        }
    }
}

extension Statut {
    public var mot: String {
        switch self {
        case .validee: "Validée"
        case .aRelire: "À relire"
        case .brouillon: "Brouillon"
        }
    }
}

/// La pastille d'un registre : symbole + mot, jamais la couleur seule.
public struct PastilleNiveau: View {
    let niveau: Niveau
    public init(_ niveau: Niveau) { self.niveau = niveau }
    public var body: some View {
        if let mot = niveau.mot, let s = niveau.symbole {
            Label(mot.uppercased(), systemImage: s)
                .font(.caption.weight(.bold))
                .foregroundStyle(niveau.couleur)
                .accessibilityLabel(mot)
        }
    }
}

/// Une durée en « m:ss » (ou « h:mm:ss »), chiffres à chasse fixe.
public func duree(_ s: TimeInterval) -> String {
    let t = s.isFinite ? Int(min(max(s, -359_999), 359_999).rounded(.down)) : 0
    let h = t / 3600, m = (t % 3600) / 60, sec = t % 60
    return h > 0 ? String(format: "%d:%02d:%02d", h, m, sec) : String(format: "%d:%02d", m, sec)
}

/// UN DOIGT PRESSÉ TOUCHE DEUX FOIS (A2099). Un geste qui change le bloc met autre chose sous le doigt : le second appui
/// cochait la première étape du bloc suivant, ou répondait à la décision suivante, sans qu'on l'ait lue. Une demi-seconde
/// de silence après un tel geste ; personne ne lit et ne touche plus vite. L'horloge du système, jamais l'heure du jour.
@MainActor enum Appui {
    static let silence: TimeInterval = 0.5
    private static var place = -Double.infinity
    private static var derniers: [String: TimeInterval] = [:]
    private static var t: TimeInterval { ProcessInfo.processInfo.systemUptime }

    /// Un geste qui change ce qui est sous le doigt : lui, puis le silence.
    static func change(_ f: () -> Void) {
        guard t - place >= silence else { return }
        place = t
        f()
    }
    /// Un geste sur place (une case, un interrupteur) : ni pendant ce silence, ni deux fois de suite sur la même chose.
    static func surPlace(_ quoi: String, _ f: () -> Void) {
        guard t - place >= silence, t - (derniers[quoi] ?? -.infinity) >= silence else { return }
        derniers = [quoi: t]
        f()
    }
}
