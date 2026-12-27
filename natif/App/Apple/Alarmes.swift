import Foundation
import UserNotifications
import AidesModele
import AidesMoteur

/// LES ALARMES EN ARRIÈRE-PLAN (A1295, porté) : quand l'app passe en arrière-plan pendant une session, chaque minuteur
/// qui tourne reçoit une notification locale à son échéance (et au signal d'avant écrit par l'auteur) ; au retour,
/// elles sont retirées et l'app sonne elle-même. Le système tient l'heure : rien ne tourne en arrière-plan.
///
/// Notification « sensible au temps » : elle passe un mode Concentration. Elle ne passe pas l'interrupteur silencieux
/// (il faudrait l'autorisation « alertes critiques » d'Apple) — dit dans la décision du lot.
@MainActor
enum Alarmes {
    static func demander() async {
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])
    }

    static func planifier(_ s: Session, aide: Aide, maintenant t: Date) {
        let centre = UNUserNotificationCenter.current()
        annuler(s.id)
        for m in aide.minuteurs where m.nature == .cycle && m.secondes > 0 && s.minuteurs[m.id]?.enMarche == true {
            guard let r = s.restant(m.id, aide: aide, t: t), r > 1 else { continue }
            let nom = m.court ?? Libelle.parties(m.libelle).nom
            // Un cycle qui boucle : les huit prochaines échéances (le système en garde 64 par app).
            let n = m.boucle ? 8 : 1
            for k in 0..<n {
                let dans = r + Double(k * m.secondes)
                ajouter(centre, id: "\(s.id):\(m.id):\(k)", dans: dans,
                        titre: m.aEcheance.isEmpty ? "Fin du minuteur" : Conduite.motEcheance(m),
                        corps: "\(nom) — \(aide.titre)" + (s.exercice ? " · exercice" : ""))
                if let pre = m.signalAvant, m.secondes > pre, dans - Double(pre) > 1 {
                    ajouter(centre, id: "\(s.id):\(m.id):\(k):avant", dans: dans - Double(pre),
                            titre: "\(m.aEcheance.isEmpty ? "Fin du minuteur" : Conduite.motEcheance(m)) dans \(pre) s",
                            corps: nom)
                }
            }
        }
    }

    static func annuler(_ session: String) {
        let centre = UNUserNotificationCenter.current()
        // Les identifiants sont connus d'avance : session:minuteur:k[:avant]. On retire large, sans lire la file.
        let ids = prevus[session] ?? []
        prevus[session] = nil
        centre.removePendingNotificationRequests(withIdentifiers: ids)
        centre.removeDeliveredNotifications(withIdentifiers: ids)
    }

    /// Retire toutes les notifications de l'app, en attente et affichées : au lancement (celles d'une app tuée qui
    /// sonneraient pour une session close) et à chaque retour au premier plan, où l'horloge reprend.
    static func toutRetirer() {
        let centre = UNUserNotificationCenter.current()
        centre.removeAllPendingNotificationRequests()
        centre.removeAllDeliveredNotifications()
        prevus = [:]
    }

    /// Les notifications posées pour chaque session (pour les retirer sans lire la file du système).
    private static var prevus: [String: [String]] = [:]

    private static func ajouter(_ centre: UNUserNotificationCenter, id: String, dans: TimeInterval, titre: String, corps: String) {
        let c = UNMutableNotificationContent()
        c.title = titre
        c.body = corps
        c.sound = .default
        c.interruptionLevel = .timeSensitive
        prevus[String(id.split(separator: ":").first ?? ""), default: []].append(id)
        let d = UNNotificationRequest(identifier: id, content: c, trigger: UNTimeIntervalNotificationTrigger(timeInterval: dans, repeats: false))
        centre.add(d)
    }
}
