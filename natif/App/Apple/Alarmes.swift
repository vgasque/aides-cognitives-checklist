import Foundation
import SwiftUI
import UserNotifications
import AidesBibliotheque
import AidesModele
import AidesMoteur

/// LES ALARMES EN ARRIÈRE-PLAN (A1295, porté) : chaque minuteur qui tourne a sa notification locale à son échéance (et au
/// signal d'avant écrit par l'auteur). Le système tient l'heure : rien ne tourne en arrière-plan.
///
/// RÉCONCILIÉES, PLUS POSÉES AU DÉPART EN ARRIÈRE-PLAN (essai iPad) : posées au passage en arrière-plan, sans attendre
/// le système, juste avant la suspension, elles manquaient parfois (aucune bannière en 2 min 50), et la liste de ce qui
/// était posé vivait en mémoire — après un relancement, une notification d'une session close a sonné 35 s après le
/// départ d'un nouveau cycle. Désormais elles sont posées DÈS qu'un minuteur part, s'arrête ou change (`Horloge`), et à
/// chaque fois l'app lit la file du système (`pendingNotificationRequests`) : ce qui n'appartient à aucun minuteur en
/// marche part, ce qui manque est ajouté et attendu. Au premier plan, le délégué les tait (l'app sonne elle-même) ; une
/// app tuée prévient encore.
///
/// Notification « sensible au temps » : elle passe un mode Concentration. Elle ne passe pas l'interrupteur silencieux
/// (il faudrait l'autorisation « alertes critiques » d'Apple) — dit dans la décision du lot.
/// Ce que l'écran de session doit dire quand les alarmes d'arrière-plan ne sont pas assurées : notifications refusées
/// par l'utilisateur, ou poses refusées par le système malgré les reprises. Dit sur place, sans fenêtre (règle 11).
@MainActor
@Observable
final class EtatAlarmes {
    static let partage = EtatAlarmes()
    enum Probleme: Equatable { case refusees, echec }
    var probleme: Probleme?
}

/// La ligne de l'écran de session quand un minuteur tourne et que son alarme ne sonnera pas app fermée : sur place, en
/// ambre (là où l'on risque de se tromper, règle 8), un glyphe et des mots ; jamais une fenêtre (règle 11).
struct NoticeAlarmes: View {
    let session: Session
    var body: some View {
        if let p = EtatAlarmes.partage.probleme, session.minuteurs.values.contains(where: { $0.enMarche }) {
            Text(p == .refusees
                 ? "△ Notifications désactivées : app fermée, les minuteurs ne sonneront pas. Réglages › Notifications."
                 : "△ Les alarmes n’ont pas pu être posées : app fermée, les minuteurs pourraient ne pas sonner.")
                .font(.ui(Mesure.tMeta, .semibold, relativeTo: .caption))
                .foregroundStyle(Color.Contrat.warn)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 10).padding(.vertical, 6)
                .background(Color.Contrat.warnSoft, in: .rect(cornerRadius: Mesure.r1))
        }
    }
}

@MainActor
enum Alarmes {
    /// Préfixe de toute notification de minuteur posée par l'app.
    private static let prefixe = "ac|"
    private static let delegue = Delegue()

    static func demander() async {
        UNUserNotificationCenter.current().delegate = delegue
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])
    }

    /// Ce qui doit être en attente chez le système, pour toutes les sessions vives. L'identifiant porte le NUMÉRO DU
    /// CYCLE (pas un rang relatif) : d'une réconciliation à l'autre, la même échéance garde le même identifiant et la
    /// même heure.
    struct Voulue { let id: String; let date: Date; let titre: String; let corps: String }

    static func voulues(_ b: Bibliotheque, t: Date) -> [Voulue] {
        var out: [Voulue] = []
        for (id, s0) in b.sessions {
            guard let aide = b.aide(id)?.avec(s0) else { continue }
            let s = s0
            for m in aide.minuteurs where m.nature == .cycle && m.secondes > 0 {
                // Aucun filtre sur le minuteur entier : dans la dernière seconde d'un cycle qui boucle, les échéances
                // suivantes restent dues (le filtre est par échéance, à la pose).
                guard let e = s.minuteurs[m.id], e.enMarche, let r = s.restant(m.id, aide: aide, t: t) else { continue }
                let nom = m.court ?? Libelle.parties(m.libelle).nom
                let titre = m.aEcheance.isEmpty ? "Fin du minuteur" : Conduite.motEcheance(m)
                // Un cycle qui boucle : les huit prochaines échéances (le système en garde 64 par app).
                let n = m.boucle ? 8 : 1
                for k in 0..<n {
                    let dans = r + Double(k * m.secondes)
                    let cle = prefixe + "\(s.id)|\(m.id)|\(e.cycles + k)"
                    out.append(Voulue(id: cle, date: t.addingTimeInterval(dans), titre: titre,
                                      corps: "\(nom) — \(aide.titre)" + (s.exercice ? " · exercice" : "")))
                    if let pre = m.signalAvant, m.secondes > pre, dans - Double(pre) > 1 {
                        out.append(Voulue(id: cle + "|avant", date: t.addingTimeInterval(dans - Double(pre)),
                                          titre: "\(titre) dans \(pre) s", corps: nom))
                    }
                }
            }
        }
        return out
    }

    private static var enCours = false
    private static var encore = false
    /// Reprises après un refus du système (« local client does not exist » sur une app tout juste installée) : 1, 3,
    /// 10 puis 30 s. Sans elles, rien ne sonnait si l'appareil était posé juste après le départ du cycle.
    private static let reprises: [Double] = [1, 3, 10, 30]
    private static var reprise = 0
    private static var repriseTache: Task<Void, Never>?

    /// Aligne la file du système sur les minuteurs en marche. Une seule à la fois ; un appel pendant qu'une tourne en
    /// relance une à la fin (l'état a pu changer entre-temps).
    static func reconcilier(_ b: Bibliotheque) {
        if enCours { encore = true; return }
        enCours = true
        Task { @MainActor in
            var ok = true
            repeat {
                encore = false
                ok = await passe(b)
            } while encore
            enCours = false
            apres(ok, b)
        }
    }

    /// Au lancement : une seconde passe quelques secondes plus tard — juste après un redémarrage, le système peut rendre
    /// une file encore vide (pas chargée) et ignorer un retrait (journal du simulateur iPad).
    static func auLancement(_ b: Bibliotheque) {
        reconcilier(b)
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(4))
            reconcilier(b)
        }
    }

    private static func apres(_ ok: Bool, _ b: Bibliotheque) {
        Task { @MainActor in
            let statut = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
            if statut == .denied {
                // Refusées par l'utilisateur : aucune reprise n'y changera rien ; l'écran le dit.
                repriseTache?.cancel(); reprise = 0
                EtatAlarmes.partage.probleme = voulues(b, t: .now).isEmpty ? nil : .refusees
                return
            }
            if ok {
                repriseTache?.cancel(); reprise = 0
                EtatAlarmes.partage.probleme = nil
                return
            }
            guard reprise < reprises.count else {
                EtatAlarmes.partage.probleme = .echec
                return
            }
            let attente = reprises[reprise]
            reprise += 1
            repriseTache?.cancel()
            repriseTache = Task { @MainActor in
                try? await Task.sleep(for: .seconds(attente))
                if !Task.isCancelled { reconcilier(b) }
            }
        }
    }

    /// Une passe ; rend `false` si le système a refusé une pose.
    private static func passe(_ b: Bibliotheque) async -> Bool {
        let centre = UNUserNotificationCenter.current()
        let t = Date.now
        let voulues = voulues(b, t: t)
        let parId = Dictionary(voulues.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        let attente = await centre.pendingNotificationRequests()
        var gardees = Set<String>()
        var aRetirer: [String] = []
        for r in attente {
            // Toute notification de l'app qui n'est pas voulue part — celles d'avant ce format aussi (sans préfixe).
            guard let v = parId[r.identifier] else { aRetirer.append(r.identifier); continue }
            // L'heure voulue est écrite dans la notification à la pose : `nextTriggerDate()` d'un déclencheur à
            // intervalle relu dans la file se compte depuis maintenant, il ne dit pas l'heure posée. Une heure qui a
            // changé n'est pas retirée : `add` sous le même identifiant la remplace.
            if let at = r.content.userInfo["at"] as? Double, abs(at - v.date.timeIntervalSince1970) < 1.5 { gardees.insert(r.identifier) }
        }
        if !aRetirer.isEmpty { centre.removePendingNotificationRequests(withIdentifiers: aRetirer) }
        for v in voulues where !gardees.contains(v.id) {
            let dans = v.date.timeIntervalSinceNow
            guard dans > 0.5 else { continue }
            let c = UNMutableNotificationContent()
            c.title = v.titre
            c.body = v.corps
            c.sound = .default
            c.interruptionLevel = .timeSensitive
            c.userInfo = ["at": v.date.timeIntervalSince1970]
            let d = UNNotificationRequest(identifier: v.id, content: c,
                                          trigger: UNTimeIntervalNotificationTrigger(timeInterval: dans, repeats: false))
            // Refusée (pas d'autorisation, file pleine) : jamais de relance immédiate — elle tournerait sans fin. On
            // retente au prochain changement d'un minuteur ou au retour au premier plan.
            do { try await centre.add(d) } catch { return false }
        }
        return true
    }

    /// Retire les notifications déjà affichées (au retour au premier plan : l'app dit elle-même ce qui sonne).
    static func retirerAffichees() {
        UNUserNotificationCenter.current().removeAllDeliveredNotifications()
    }

    /// Au premier plan, une notification de minuteur ne s'affiche pas : l'app sonne et l'annonce sur place (règle 11).
    final class Delegue: NSObject, UNUserNotificationCenterDelegate, Sendable {
        nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification)
            async -> UNNotificationPresentationOptions { [] }
    }
}
