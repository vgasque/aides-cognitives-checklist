import SwiftUI
import AidesBibliotheque
import AidesModele
import AidesMoteur

/// L'HORLOGE DES SESSIONS : une seule, pour toute l'app, qui fait avancer les minuteurs de TOUTES les sessions vives,
/// prévient avant l'échéance (signal écrit par l'auteur) et sonne à l'échéance — où que l'on soit (accueil, autre
/// aide, Moi). Elle vivait dans l'écran de session : fermé, plus rien ne sonnait (audit, « Cassé ou dangereux »).
///
/// En arrière-plan, le système prend le relais : chaque session vive pose ses notifications locales (`Alarmes`) ;
/// au retour, elles sont retirées et l'horloge reprend.
@MainActor
@Observable
final class Horloge {
    /// Le nombre d'échéances sonnées : le retour haptique de l'écran de session le suit.
    private(set) var alarmes = 0
    @ObservationIgnored private var prevenus: Set<String> = []
    @ObservationIgnored private var tache: Task<Void, Never>?

    /// Lance l'horloge une fois ; au lancement de l'app, retire les notifications d'un lancement précédent (une app
    /// tuée ne les retire jamais elle-même : elles sonnaient pour une session déjà close).
    func lancer(_ b: Bibliotheque) {
        guard tache == nil else { return }
        Alarmes.toutRetirer()
        tache = Task {
            while !Task.isCancelled {
                self.battre(b)
                try? await Task.sleep(for: .milliseconds(250))
            }
        }
    }

    /// L'app change de plan : en arrière-plan, chaque session vive pose ses notifications ; au premier plan, on les retire.
    func phase(_ p: ScenePhase, _ b: Bibliotheque) {
        switch p {
        case .background:
            for (id, s) in b.sessions { if let a = b.aide(id)?.avec(s) { Alarmes.planifier(s, aide: a, maintenant: .now) } }
        case .active:
            Alarmes.toutRetirer()
        default: break
        }
    }

    private func battre(_ b: Bibliotheque) {
        let t = Date.now
        for id in b.sessions.keys.sorted() {
            guard let aide = b.aideEnSession(id), let vive = b.session(pour: aide) else { continue }
            // Rien ne tourne : rien à faire avancer, et aucun passage par `modifier` (la boucle bat quatre fois par seconde
            // et l'essai a vu le fil principal saturé sur un simulateur lent).
            guard vive.minuteurs.values.contains(where: { $0.enMarche }) else { continue }
            var nouveaux: [String] = []
            b.modifier(aide) { nouveaux = $0.avancer(aide: aide, t: t) }
            guard let s = b.session(pour: aide) else { continue }
            for m in aide.minuteurs where m.nature == .cycle {
                guard let pre = m.signalAvant, m.secondes > pre, s.minuteurs[m.id]?.enMarche == true,
                      let r = s.restant(m.id, aide: aide, t: t) else { continue }
                let cle = "\(s.id):\(m.id):\(s.minuteurs[m.id]?.cycles ?? 0)"
                if r > 0 && r <= Double(pre) && !prevenus.contains(cle) {
                    prevenus.insert(cle)
                    Son.partage.signalAvant()
                }
            }
            if !nouveaux.isEmpty {
                alarmes += 1
                Son.partage.fin()
                Alarme.sonner()
                ActiviteEnDirect.mettreAJour(s, aide: aide)
            }
        }
        // Le métronome ne bat que si son cycle tourne, dans une session encore vive.
        if let m = Son.partage.metronome,
           !b.sessions.values.contains(where: { $0.minuteurs[m.minuteur]?.enMarche == true }) {
            Son.partage.arreterMetronome()
        }
    }
}
