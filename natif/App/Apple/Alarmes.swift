import Foundation
import SwiftUI
import UserNotifications
import os
#if os(iOS)
import UIKit
#endif
#if os(iOS) && canImport(AlarmKit)
import AlarmKit
#endif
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
    /// `refusees` : refusées par l'utilisateur. `sansReponse` : la demande d'autorisation est restée sans réponse
    /// (`.notDetermined`) — rien ne sonnera tant qu'elle ne l'a pas eue. `reessai` : le système a refusé une pose, les
    /// reprises tournent ; dit DÈS le premier refus (essai : 44 s sans un mot, cycle en marche). `echec` : reprises épuisées.
    enum Probleme: Equatable { case refusees, sansReponse, reessai, echec }
    var probleme: Probleme?
    /// A2003 : l'autorisation des alarmes du système est refusée ; un minuteur vital ne sonnera, app pas au premier
    /// plan, que par la notification habituelle (pas en silencieux). Dit sur place.
    var vitalesRefusees = false
}

/// La ligne de l'écran de session quand un minuteur tourne et que son alarme ne sonnera pas app fermée : sur place, en
/// ambre (là où l'on risque de se tromper, règle 8), un glyphe et des mots ; jamais une fenêtre (règle 11).
struct NoticeAlarmes: View {
    let session: Session
    var aide: Aide? = nil
    var body: some View {
        if EtatAlarmes.partage.vitalesRefusees, let aide,
           aide.minuteurs.contains(where: { $0.vital && session.minuteurs[$0.id]?.enMarche == true }) {
            Text("△ Alarmes refusées : en silencieux, un minuteur vital ne sonnera pas, app fermée. Réglages › Aides cognitives › Alarmes.")
                .font(.ui(Mesure.tMeta, .semibold, relativeTo: .caption))
                .foregroundStyle(Color.Contrat.warn)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 10).padding(.vertical, 6)
                .background(Color.Contrat.warnSoft, in: .rect(cornerRadius: Mesure.r1))
        }
        if let p = EtatAlarmes.partage.probleme, session.minuteurs.values.contains(where: { $0.enMarche }) {
            Text(Self.mot(p))
                .font(.ui(Mesure.tMeta, .semibold, relativeTo: .caption))
                .foregroundStyle(Color.Contrat.warn)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 10).padding(.vertical, 6)
                .background(Color.Contrat.warnSoft, in: .rect(cornerRadius: Mesure.r1))
        }
    }
}

/// La même ligne, hors de l'écran de session : dès qu'une session vive a un minuteur en marche.
struct NoticeAlarmesHorsSession: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    var body: some View {
        if let p = EtatAlarmes.partage.probleme,
           bibliotheque.sessions.values.contains(where: { $0.minuteurs.values.contains(where: { $0.enMarche }) }) {
            Text(NoticeAlarmes.mot(p))
                .font(.ui(Mesure.tMeta, .semibold, relativeTo: .caption))
                .foregroundStyle(Color.Contrat.warn)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 10).padding(.vertical, 6)
                .background(Color.Contrat.warnSoft, in: .rect(cornerRadius: Mesure.r1))
                .padding(.horizontal, 12).padding(.vertical, 4)
        }
    }
}

extension NoticeAlarmes {
    static func mot(_ p: EtatAlarmes.Probleme) -> String {
        switch p {
        case .refusees: "△ Notifications désactivées : app fermée, les minuteurs ne sonneront pas. Réglages › Notifications."
        case .sansReponse: "△ Notifications pas encore autorisées : app fermée, les minuteurs ne sonneront pas. Répondez à la demande, ou Réglages › Notifications."
        case .reessai: "△ Alarmes pas encore posées, nouvel essai en cours : app fermée, les minuteurs pourraient ne pas sonner."
        case .echec: "△ Les alarmes n’ont pas pu être posées : app fermée, les minuteurs pourraient ne pas sonner."
        }
    }
}

@MainActor
enum Alarmes {
    /// Chaque refus de pose est écrit au journal du système, avec son message, pour qu'on le lise dans les essais.
    private static let journal = Logger(subsystem: "fr.aides-cognitives", category: "alarmes")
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
                // A2003 : couvert par une alarme du système posée (app pas au premier plan) — pas de notification en
                // plus, sinon deux sons. Le signal d'avant, lui, reste une notification.
                let couvert = AlarmesVitales.posees.contains(AlarmesVitales.cle(s.id, m.id))
                let nom = m.court ?? Libelle.parties(m.libelle).nom
                let titre = m.aEcheance.isEmpty ? "Fin du minuteur" : Conduite.motEcheance(m)
                // Un cycle qui boucle : les huit prochaines échéances (le système en garde 64 par app).
                let n = m.boucle ? 8 : 1
                for k in 0..<n {
                    let dans = r + Double(k * m.secondes)
                    let cle = prefixe + "\(s.id)|\(m.id)|\(e.cycles + k)"
                    if !couvert {
                        out.append(Voulue(id: cle, date: t.addingTimeInterval(dans), titre: titre,
                                          corps: "\(nom) — \(aide.titre)" + (s.exercice ? "\u{00A0}· exercice" : "")))
                    }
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
        eveil(true)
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

    /// Au passage en arrière-plan : une passe TOUT DE SUITE, même si une reprise attendait — iOS suspend l'app dans les
    /// secondes qui suivent, et une reprise endormie (`Task.sleep`) ne tournerait plus.
    static func enArrierePlan(_ b: Bibliotheque) {
        if repriseTache != nil { repriseTache?.cancel(); repriseTache = nil }
        reconcilier(b)
    }

    #if os(iOS)
    private static var tacheFond: UIBackgroundTaskIdentifier = .invalid
    #endif
    /// Tient l'app éveillée tant qu'une passe ou une reprise est en cours : quittée entre-temps, iOS la suspendrait et
    /// les reprises ne tourneraient plus — c'est justement le cas à couvrir (l'appareil posé juste après le départ).
    private static func eveil(_ veut: Bool) {
        #if os(iOS)
        if veut, tacheFond == .invalid {
            tacheFond = UIApplication.shared.beginBackgroundTask(withName: "alarmes") {
                MainActor.assumeIsolated { eveil(false) }
            }
        } else if !veut, tacheFond != .invalid {
            UIApplication.shared.endBackgroundTask(tacheFond)
            tacheFond = .invalid
        }
        #endif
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
            let rienAPoser = voulues(b, t: .now).isEmpty
            if statut == .denied || statut == .notDetermined {
                // Refusées, ou demande restée sans réponse : aucune reprise n'y changera rien ; l'écran le dit. Le retour
                // au premier plan (réponse donnée, Réglages) relance une passe.
                repriseTache?.cancel(); repriseTache = nil; reprise = 0
                EtatAlarmes.partage.probleme = rienAPoser ? nil : (statut == .denied ? .refusees : .sansReponse)
                if statut == .notDetermined && !rienAPoser { journal.notice("alarmes : autorisation sans réponse") }
                eveil(false)
                return
            }
            if ok {
                repriseTache?.cancel(); repriseTache = nil; reprise = 0
                EtatAlarmes.partage.probleme = nil
                eveil(false)
                return
            }
            guard reprise < reprises.count else {
                EtatAlarmes.partage.probleme = .echec
                journal.error("alarmes : reprises épuisées")
                eveil(false)
                return
            }
            // L'ambre dès le premier refus, tant que la pose n'a pas réussi.
            EtatAlarmes.partage.probleme = .reessai
            let attente = reprises[reprise]
            reprise += 1
            repriseTache?.cancel()
            repriseTache = Task { @MainActor in
                try? await Task.sleep(for: .seconds(attente))
                if !Task.isCancelled { repriseTache = nil; reconcilier(b) }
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
            do { try await centre.add(d) } catch {
                journal.error("alarmes : pose refusée (\(v.id, privacy: .public)) : \(error.localizedDescription, privacy: .public)")
                return false
            }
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


/// LES MINUTEURS VITAUX (A2003) : l'auteur marque un minuteur « vital » (`vital`, A1543) ; il sonne alors même en
/// silencieux, par une ALARME DU SYSTÈME (AlarmKit), qui passe le mode Concentration et l'interrupteur silencieux.
///
/// SEULEMENT QUAND L'APP N'EST PAS AU PREMIER PLAN : une alarme du système sonne jusqu'à ce qu'on la touche, et un
/// geste de plus à chaque cycle n'est pas tenable pendant un massage. App ouverte, c'est le son de l'app qui sonne,
/// comme avant (catégorie audio « lecture » : il s'entend en silencieux). Les alarmes sont posées au passage en
/// arrière-plan (`background`) et retirées au retour (`active`) ; l'état inactif (centre de contrôle, appel entrant)
/// ne change rien — l'app tourne encore et sonne elle-même, aucun trou ni double son.
///
/// Arrêter l'alarme n'arrête pas le cycle : elle ne touche pas à la session. « Terminer », « RACS », « Pause » se font
/// dans l'app ; si l'état des minuteurs change pendant que l'app est en arrière-plan (activité en direct), les alarmes
/// sont reposées d'après le nouvel état. Autorisation refusée : les notifications habituelles restent, l'app le dit.
@MainActor
enum AlarmesVitales {
    /// Montrer l'interrupteur « Vital » dans l'éditeur : il était caché tant que la PWA en ligne ne gardait pas le champ (A1543) —
    /// une synchro passée par une PWA plus ancienne effacerait le marquage sans un mot.
    static let marquageVisible = true   // la PWA garde le champ depuis la v6.66.2 (A1543)

    /// Les minuteurs (« session|minuteur ») dont l'échéance est confiée à une alarme du système.
    private(set) static var posees: Set<String> = []
    private static var enFond = false
    private static let journal = Logger(subsystem: "fr.aides-cognitives", category: "alarmes-vitales")

    static func cle(_ session: String, _ minuteur: String) -> String { session + "|" + minuteur }

    struct Voulue { let cle: String; let date: Date; let titre: String }

    /// Les échéances vitales à confier au système : minuteurs de cycle marqués, en marche ; pour un cycle qui boucle,
    /// les huit prochaines (comme les notifications).
    static func voulues(_ b: Bibliotheque, t: Date) -> [Voulue] {
        var out: [Voulue] = []
        for (id, s) in b.sessions {
            guard let aide = b.aide(id)?.avec(s) else { continue }
            for m in aide.minuteurs where m.vital && m.nature == .cycle && m.secondes > 0 {
                guard s.minuteurs[m.id]?.enMarche == true, let r = s.restant(m.id, aide: aide, t: t) else { continue }
                let nom = m.court ?? Libelle.parties(m.libelle).nom
                let titre = (m.aEcheance.isEmpty ? nom : Conduite.motEcheance(m)) + " — " + aide.titre
                for k in 0..<(m.boucle ? 8 : 1) {
                    let dans = r + Double(k * m.secondes)
                    if dans > 1 { out.append(Voulue(cle: cle(s.id, m.id), date: t.addingTimeInterval(dans), titre: titre)) }
                }
            }
        }
        return out
    }

    /// Au démarrage d'une session dont un minuteur est vital : la demande d'autorisation, une fois. Jamais pendant le
    /// soin s'il y a déjà une réponse (le système ne la repose pas).
    static func demander() async {
        #if targetEnvironment(simulator)
        // Les essais d'interface : la réponse d'iOS ne se rejoue pas, le refus se simule (simulateur seulement).
        if ProcessInfo.processInfo.arguments.contains("-alarmesRefusees") { EtatAlarmes.partage.vitalesRefusees = true; return }
        // L'acceptation aussi : le simulateur ne sait pas montrer la question d'AlarmKit et refuse seul (iOS 27.3, vu sur le Mac).
        if ProcessInfo.processInfo.arguments.contains("-alarmesAcceptees") { EtatAlarmes.partage.vitalesRefusees = false; return }
        #endif
        #if os(iOS) && canImport(AlarmKit)
        let m = AlarmManager.shared
        if m.authorizationState == .notDetermined { _ = try? await m.requestAuthorization() }
        EtatAlarmes.partage.vitalesRefusees = m.authorizationState == .denied
        #endif
    }

    /// L'app change de plan.
    static func phase(_ p: ScenePhase, _ b: Bibliotheque) {
        switch p {
        case .background: enFond = true; Task { await poser(b) }
        case .active: enFond = false; retirer(); Alarmes.reconcilier(b)
        default: break
        }
    }

    /// L'état des minuteurs a changé : en arrière-plan, les alarmes sont reposées d'après le nouvel état.
    static func changement(_ b: Bibliotheque) { if enFond { Task { await poser(b) } } }

    /// Pose les alarmes vitales (après avoir retiré les précédentes), puis réconcilie les notifications : celles que
    /// couvre une alarme partent. Sans autorisation, rien n'est posé et les notifications restent.
    static func poser(_ b: Bibliotheque) async {
        #if os(iOS) && canImport(AlarmKit)
        retirer()
        let voulues = voulues(b, t: .now)
        let m = AlarmManager.shared
        EtatAlarmes.partage.vitalesRefusees = m.authorizationState == .denied && !voulues.isEmpty
        guard !voulues.isEmpty, m.authorizationState == .authorized else { return }
        var ok: Set<String> = [], ko: Set<String> = []
        for v in voulues {
            let alerte = AlarmPresentation.Alert(title: LocalizedStringResource(stringLiteral: v.titre),
                                                 stopButton: AlarmButton(text: "Arrêter", textColor: .white, systemImageName: "stop.circle"),
                                                 secondaryButton: nil, secondaryButtonBehavior: nil)
            let attributs = AlarmAttributes<DonneesAlarmeVitale>(presentation: AlarmPresentation(alert: alerte),
                                                                 metadata: DonneesAlarmeVitale(), tintColor: Color.Contrat.crit)
            let config = AlarmManager.AlarmConfiguration<DonneesAlarmeVitale>.alarm(schedule: .fixed(v.date), attributes: attributs,
                                                                                     stopIntent: nil, secondaryIntent: nil, sound: .default)
            do { _ = try await m.schedule(id: UUID(), configuration: config); ok.insert(v.cle) } catch {
                ko.insert(v.cle)
                journal.error("alarme vitale refusée : \(error.localizedDescription, privacy: .public)")
            }
        }
        // Une seule alarme refusée suffit pour garder la notification de ce minuteur.
        posees = ok.subtracting(ko)
        Alarmes.reconcilier(b)
        #endif
    }

    /// Retire toutes les alarmes de l'app (au retour au premier plan, au lancement, avant une nouvelle pose).
    static func retirer() {
        #if os(iOS) && canImport(AlarmKit)
        let m = AlarmManager.shared
        for a in (try? m.alarms) ?? [] { try? m.cancel(id: a.id) }
        #endif
        posees = []
    }
}

#if os(iOS) && canImport(AlarmKit)
/// Aucune donnée : l'alarme dit son titre, rien d'autre ne quitte l'app.
nonisolated struct DonneesAlarmeVitale: AlarmMetadata {}
#endif
