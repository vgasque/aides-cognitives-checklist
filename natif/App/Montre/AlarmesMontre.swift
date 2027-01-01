import SwiftUI
import Observation
import UserNotifications
import WatchKit
import AidesBibliotheque
import AidesModele
import AidesMoteur

/// Les échéances des sessions démarrées SUR LA MONTRE (A2144). Poignet baissé ou app quittée, watchOS suspend l'app : seule une
/// notification posée d'avance prévient encore. Le plan est celui de l'iPhone (`PlanAlarmes`) ; les sessions de l'iPhone, lui seul les
/// annonce. Aucune session d'exécution prolongée ne convient : Apple les réserve à des usages nommés (méditation, rééducation, réveil)
/// et les borne (une heure au plus).
@MainActor @Observable
final class AlarmesMontre {
    static let partage = AlarmesMontre()
    enum Etat { case inconnu, ok, aDemander, refusees, echec }
    private(set) var etat: Etat = .inconnu
    /// Ce que l'écran de session doit dire : poignet baissé, rien ne préviendra.
    var muettes: Bool { etat == .refusees || etat == .aDemander || etat == .echec }

    /// Quand chaque session de la montre a été vue pour la dernière fois : aucune ne vibre pendant des jours au poignet de quelqu'un
    /// qui l'a oubliée. Écrit sur le disque, l'app peut être tuée.
    private(set) var vues: [String: Double] = (UserDefaults.standard.dictionary(forKey: "ac-montre-vues") as? [String: Double]) ?? [:]

    /// Ce qui a été posé, et pour quelle heure : annoncée en avance (A2150), une alerte déjà partie ne se repose pas dans les secondes
    /// qui restent. Sur le disque aussi, l'app peut être tuée entre les deux.
    @ObservationIgnored private var posees: [String: Double] = (UserDefaults.standard.dictionary(forKey: "ac-montre-posees") as? [String: Double]) ?? [:]
    @ObservationIgnored private var echeanciers: [String: Echeancier] = [:]
    @ObservationIgnored private var signature: String?
    @ObservationIgnored private var enCours = false
    @ObservationIgnored private var encore = false
    @ObservationIgnored private var essais = 0

    func suivie(_ s: Session, t: Date = .now) -> Bool {
        PlanAlarmes.suivie(vue: vues[s.id].map { Date(timeIntervalSince1970: $0) }, t: t)
    }

    /// Tue parce que sa session était regardée, 15 s avant l'heure : si le poignet se baisse avant l'échéance, elle est à redire (A2150).
    @ObservationIgnored private var tues: Set<String> = []
    func tue(_ id: String) { tues.insert(id) }
    /// Mis en pause, arrêté ou relancé pendant l'avance : l'alerte que le système retenait encore dit une heure qui n'existe plus.
    func perimee(_ id: String, due: Double?, t: Date = .now) -> Bool {
        guard let due, due > t.timeIntervalSince1970 else { return false }
        return posees[id].map { abs($0 - due) >= 1.5 } ?? true
    }
    func poignetBaisse(_ b: Bibliotheque) {
        guard !tues.isEmpty else { return }
        for id in tues { posees[id] = nil }
        tues = []
        reconcilier(b)
    }

    func demander(_ b: Bibliotheque) async {
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
        reconcilier(b)
    }

    /// L'horloge de la montre, quel que soit l'écran : les sessions qui ne sont pas affichées avancent et se sentent aussi. Celle qui
    /// l'est a sa propre horloge (`MontreDeroule`). `aEcran` : l'id de l'aide.
    func battre(_ b: Bibliotheque, aEcran: String?, t: Date) {
        for (aideId, s) in b.sessions {
            if aideId == aEcran {
                echeanciers[aideId] = nil
                // Écrit une fois par minute au plus.
                if t.timeIntervalSince1970 - (vues[s.id] ?? 0) > 60 { noter(s.id, b, t) }
                continue
            }
            guard s.minuteurs.values.contains(where: \.enMarche), let p = b.battre(aideId, t: t) else { continue }
            var e = echeanciers[aideId] ?? Echeancier()
            let pas = e.battre(avant: p.avant, apres: p.apres, aide: p.aide, t: t)
            echeanciers[aideId] = e
            guard suivie(s, t: t) else { continue }
            // A2087 : un cycle déjà reparti, constaté au réveil de l'app, ne se dit plus.
            if pas.echeances.contains(where: { !$0.boucle || AnnonceCycle.vive($0.t, t: t) }) { Poignet.jouer(.notification) }
            else if !pas.bientot.isEmpty { Poignet.jouer(.directionUp) }
        }
        let sig = b.sessions.keys.sorted().map { id -> String in
            guard let s = b.sessions[id] else { return id }
            return s.id + (suivie(s, t: t) ? "" : "-") + ":" + s.minuteurs.keys.sorted().compactMap { k in
                guard let m = s.minuteurs[k] else { return nil }
                return "\(k)@\(m.enMarche ? "\(m.depuis?.timeIntervalSince1970 ?? 0)+\(m.ecouleMs)" : "\(m.vu)")#\(m.cycles)"
            }.joined(separator: ",")
        }.joined(separator: ";")
        if sig != signature { signature = sig; reconcilier(b) }
    }

    private func noter(_ id: String, _ b: Bibliotheque, _ t: Date) {
        let vives = Set(b.sessions.values.map(\.id))
        vues = vues.filter { vives.contains($0.key) }
        vues[id] = t.timeIntervalSince1970
        UserDefaults.standard.set(vues, forKey: "ac-montre-vues")
    }

    /// Aligne la file du système sur les minuteurs en marche : une passe à la fois.
    func reconcilier(_ b: Bibliotheque) {
        if enCours { encore = true; return }
        enCours = true
        Task {
            var pose = true
            repeat { encore = false; pose = await passe(b) } while encore
            enCours = false
            if pose { essais = 0 } else if essais < 20 {
                // Un refus peut n'être que passager (A2085).
                essais += 1
                let attente = essais < 4 ? 3.0 : 30.0
                Task { try? await Task.sleep(for: .seconds(attente)); reconcilier(b) }
            }
        }
    }

    private func passe(_ b: Bibliotheque) async -> Bool {
        let centre = UNUserNotificationCenter.current()
        let statut = await centre.notificationSettings().authorizationStatus
        let t = Date.now
        let vives = b.sessions.compactMap { id, s in suivie(s, t: t) ? b.aideEnSession(id).map { (s, $0) } : nil }
        // Pas d'alarme du système (AlarmKit) sur la montre : un minuteur vital y est une notification comme les autres. Pas de
        // « bientôt » non plus : la montre traite ses notifications une par une, et il retardait l'échéance (mesuré, iPhone absent).
        let voulues = PlanAlarmes.plan(PlanAlarmes.echeances(vives, t: t), t: t, vitalesOk: false, signal: false,
                                         avance: PlanAlarmes.avanceMontre).notifications
        let ids = Set(voulues.map(\.id))
        var gardees = Set<String>(), aRetirer: [String] = []
        for r in await centre.pendingNotificationRequests() {
            let at = (r.content.userInfo["at"] as? Double).map { Date(timeIntervalSince1970: $0) }
            if !ids.contains(r.identifier) {
                if let at, PlanAlarmes.part(at, t: t) { continue }   // elle part à l'instant (A2126)
                aRetirer.append(r.identifier)
            } else if let at, let v = voulues.first(where: { $0.id == r.identifier }), abs(at.timeIntervalSince(v.due)) < 1.5,
                      // Le titre aussi : « Dernière alarme programmée » ne l'est plus quand d'autres ont suivi.
                      r.content.title == v.titre {
                gardees.insert(r.identifier)
                // Connue, même si l'app a été tuée avant de l'écrire : sinon `perimee` ferait taire une alerte juste.
                posees[r.identifier] = v.due.timeIntervalSince1970
            }
        }
        if !aRetirer.isEmpty { centre.removePendingNotificationRequests(withIdentifiers: aRetirer) }
        // Affichées : ce que l'écran montre déjà, et ce qui vient d'une session finie.
        if WKApplication.shared().applicationState == .active {
            let autres = b.sessions.values.map(\.id).filter { $0 != NotificationsMontre.partage.aEcran }
            let vieilles = await centre.deliveredNotifications().map(\.request.identifier)
                .filter { id in id.hasPrefix("ac|") && !autres.contains { id.hasPrefix("ac|\($0)|") } }
            if !vieilles.isEmpty { centre.removeDeliveredNotifications(withIdentifiers: vieilles) }
        }
        switch statut {
        case .denied: etat = .refusees; return true
        case .notDetermined: etat = .aDemander; return true
        default: break
        }
        // Partie en avance, puis minuteur arrêté ou en pause : elle n'est plus en attente, peut-être encore retenue ou déjà affichée.
        let fausses = posees.filter { !ids.contains($0.key) && $0.value > t.timeIntervalSince1970 + 1 }.map(\.key)
        if !fausses.isEmpty {
            centre.removePendingNotificationRequests(withIdentifiers: fausses)
            centre.removeDeliveredNotifications(withIdentifiers: fausses)
        }
        // Une échéance passée y reste une minute : son alerte peut encore être retenue par le système.
        posees = posees.filter { k, d in ids.contains(k) || (d <= t.timeIntervalSince1970 && d > t.timeIntervalSince1970 - 60) }
        defer { UserDefaults.standard.set(posees, forKey: "ac-montre-posees") }
        for v in voulues where !gardees.contains(v.id) {
            guard v.due.timeIntervalSinceNow > 0.5 else { continue }
            var dans = v.date.timeIntervalSinceNow
            if dans < 1 {
                // Il reste moins que l'avance : déjà partie, on la laisse ; sinon (reprise, minuteur court) elle part tout de suite.
                if let d = posees[v.id], abs(d - v.due.timeIntervalSince1970) < 1.5 { continue }
                dans = 1
            }
            let c = UNMutableNotificationContent()
            c.title = v.titre
            c.body = v.corps
            c.sound = .default
            c.userInfo = ["at": v.due.timeIntervalSince1970]
            let d = UNNotificationRequest(identifier: v.id, content: c, trigger: UNTimeIntervalNotificationTrigger(timeInterval: dans, repeats: false))
            do { try await centre.add(d); posees[v.id] = v.due.timeIntervalSince1970 } catch { etat = .echec; return false }
        }
        etat = .ok
        return true
    }
}

/// Une notification au poignet, app de la montre à l'écran : sans réponse de sa part, le système ne la montrait nulle part (A2126).
/// La session affichée dit déjà son échéance en plein écran et vibre ; toute autre se montre, quel que soit l'écran.
@MainActor @Observable
final class NotificationsMontre: NSObject, UNUserNotificationCenterDelegate {
    static let partage = NotificationsMontre()
    /// La session à l'écran du poignet, de l'iPhone ou de la montre.
    @ObservationIgnored var aEcran: String?
    /// La session dont on vient de toucher la notification : l'app s'ouvre dessus.
    var touchee: String?
    /// Une notification touchée, la session déjà ouverte sur une autre page : c'est l'échéance qu'on vient lire.
    var versTemps = 0

    func brancher() { UNUserNotificationCenter.current().delegate = self }

    // La réponse se rend sur le fil principal, sinon UIKit arrête l'app (« _performBlockAfterCATransactionCommitSynchronizes: »). Les
    // variantes `async` de ces deux méthodes la rendaient sur un fil secondaire : ne pas y revenir (A2144).
    private struct Reponse<R>: @unchecked Sendable { let rendre: R }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                            withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        let id = notification.request.identifier   // « ac|session|minuteur|cycle » (`PlanAlarmes`)
        let due = notification.request.content.userInfo["at"] as? Double
        let r = Reponse(rendre: completionHandler)
        Task { @MainActor in
            if AlarmesMontre.partage.perimee(id, due: due) { r.rendre([]); return }
            // Poignet baissé, l'app est encore « au premier plan » mais endormie : personne ne la regarde, la notification sonne.
            let regardee = WKApplication.shared().applicationState == .active
            let affichee = self.aEcran.map { id.hasPrefix("ac|\($0)|") } ?? false
            if regardee && affichee { AlarmesMontre.partage.tue(id) }
            r.rendre(regardee && affichee ? [] : [.banner, .list, .sound])
        }
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                            withCompletionHandler completionHandler: @escaping () -> Void) {
        let morceaux = response.notification.request.identifier.split(separator: "|")
        let session = morceaux.count > 1 && morceaux[0] == "ac" ? String(morceaux[1]) : nil
        let r = Reponse(rendre: completionHandler)
        Task { @MainActor in
            if let session { self.touchee = session }
            r.rendre()
        }
    }
}
