import Foundation
import SwiftUI
import UserNotifications
import AppIntents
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
    /// A2036 : l'heure jusqu'à laquelle tout sonnera app fermée, quand ce n'est pas l'heure visée (limites du système,
    /// plusieurs sessions). `nil` : l'heure visée est couverte, rien à dire.
    var assureJusqua: Date?
}

/// La ligne de l'écran de session quand un minuteur tourne et que son alarme ne sonnera pas app fermée : sur place, en
/// ambre (là où l'on risque de se tromper, règle 8), un glyphe et des mots ; jamais une fenêtre (règle 11).
struct NoticeAlarmes: View {
    let session: Session
    var aide: Aide? = nil
    /// L'heure jusqu'à laquelle tout sonnera app fermée tient en une ligne ; la phrase entière au toucher (essai du 30/12 : à
    /// taille normale, ses deux lignes poussaient une étape sous le panneau). Un refus, lui, garde toujours sa phrase.
    @State private var entier = false
    /// Un seul bandeau (essai du 30/12 : deux bandeaux empilés prenaient 120 points) : le refus des alarmes
    /// d'abord, puis le problème des notifications ou l'heure jusqu'à laquelle tout sonnera app fermée.
    private var mots: [String] {
        let enMarche = session.minuteurs.values.contains(where: { $0.enMarche })
        guard enMarche else { return [] }
        var m: [String] = []
        if EtatAlarmes.partage.vitalesRefusees, let aide,
           aide.minuteurs.contains(where: { $0.vital && session.minuteurs[$0.id]?.enMarche == true }) {
            m.append("△ Alarmes refusées (Réglages › Aides cognitives) : en silencieux, le minuteur vital ne sonnera pas app fermée.")
        }
        if let p = EtatAlarmes.partage.probleme {
            let t = Self.mot(p)
            m.append(m.isEmpty ? t : String(t.dropFirst(2)))
        } else if let fin = EtatAlarmes.partage.assureJusqua {
            let h = fin.formatted(date: .omitted, time: .shortened)
            m.append(m.isEmpty ? "△ App fermée\u{00A0}: les alarmes sont programmées jusqu’à \(h) : rouvrez l’app avant."
                               : "Rien n’est programmé après \(h) : rouvrez l’app avant.")
        }
        return m
    }
    var body: some View {
        let m = mots
        if !m.isEmpty {
            let phrase = m.joined(separator: " ")
            let court = m.count == 1 && EtatAlarmes.partage.probleme == nil && !EtatAlarmes.partage.vitalesRefusees
                ? EtatAlarmes.partage.assureJusqua.map { "△ App fermée\u{00A0}: alarmes jusqu’à " + $0.formatted(date: .omitted, time: .shortened) } : nil
            Text(entier ? phrase : court ?? phrase)
                .font(.ui(Mesure.tMeta, .semibold, relativeTo: .caption))
                // Il grandit avec le texte jusqu'à un cran d'accessibilité, pas plus, pour que le bloc reste visible.
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                .foregroundStyle(Color.Contrat.warn)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 10).padding(.vertical, 6)
                .background(Color.Contrat.warnSoft, in: .rect(cornerRadius: Mesure.r1))
                .contentShape(.rect)
                .onTapGesture { if court != nil { withAnimation(Mouvement.moyen) { entier.toggle() } } }
                .accessibilityLabel(phrase)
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

    /// Les échéances de toutes les sessions vives (A2036 : calculées par le noyau, `PlanAlarmes`).
    static func echeances(_ b: Bibliotheque, t: Date) -> [PlanAlarmes.Echeance] {
        let vives = b.sessions.compactMap { id, s in b.aide(id).map { (s, $0.avec(s)) } }
        return PlanAlarmes.echeances(vives, t: t)
    }

    /// Les notifications à tenir chez le système : tout ce qu'une alarme vitale réellement posée ne couvre pas, dans
    /// l'ordre des heures, toutes sessions confondues, au plus 60 (le système en garde 64).
    static func voulues(_ b: Bibliotheque, t: Date) -> [PlanAlarmes.Notification] {
        PlanAlarmes.plan(echeances(b, t: t), t: t, parAlarme: AlarmesVitales.couvertes).notifications
    }

    /// Ce que l'écran doit dire : l'heure jusqu'à laquelle tout sonnera app fermée, si ce n'est pas l'heure visée —
    /// calculée comme le fera l'arrière-plan (alarmes vitales comprises, si elles sont autorisées).
    static func assureJusqua(_ b: Bibliotheque, t: Date) -> Date? {
        PlanAlarmes.plan(echeances(b, t: t), t: t, vitalesOk: AlarmesVitales.autorisees, vitalesMax: AlarmesVitales.plafond).assureJusqua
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
        EtatAlarmes.partage.assureJusqua = assureJusqua(b, t: t)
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

    /// A2036 : une alarme posée, PAR ÉCHÉANCE (clé « session|minuteur|cycle » du plan), avec ce qui a été posé — une
    /// relance change l'heure sous la même clé, une « dernière alarme » change le titre : l'alarme est alors reposée.
    struct Posee: Equatable { let id: UUID; let date: Date; let titre: String }
    private(set) static var posees: [String: Posee] = [:]
    private static var enFond = false
    /// La limite du système, apprise d'un refus `maximumLimitReached` (Apple ne la chiffre pas).
    private static var limite: Int?
    /// Une seule pose à la fois, et toute pose dépassée par une autre (ou par le retour au premier plan) s'arrête et
    /// retire ce qu'elle venait de poser : sans cela, deux poses se croisaient pendant les `await`, et une pose tardive
    /// sonnait par-dessus l'app revenue au premier plan.
    private static var generation = 0
    private static var chaine: Task<Void, Never>?
    private static let journal = Logger(subsystem: "fr.aides-cognitives", category: "alarmes-vitales")

    static func cle(_ session: String, _ minuteur: String, cycle: Int) -> String { "\(session)|\(minuteur)|\(cycle)" }
    /// L'échéance de ce cycle est confiée à une alarme du système : l'app ne la sonne pas une seconde fois.
    static func couvre(_ session: String, _ minuteur: String, cycle: Int) -> Bool { posees[cle(session, minuteur, cycle: cycle)] != nil }
    static var couvertes: Set<String> { Set(posees.keys) }
    static var plafond: Int { limite ?? PlanAlarmes.maxVitales }

    static var autorisees: Bool {
        #if targetEnvironment(simulator)
        if ProcessInfo.processInfo.arguments.contains("-alarmesAcceptees") { return true }
        #endif
        #if os(iOS) && canImport(AlarmKit)
        return AlarmManager.shared.authorizationState == .authorized
        #else
        return false
        #endif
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
        case .background: enFond = true; demanderPose(b)
        case .active: enFond = false; generation += 1; retirer(); Alarmes.reconcilier(b)
        default: break
        }
    }

    /// L'état des minuteurs a changé : en arrière-plan, les alarmes sont reposées d'après le nouvel état.
    static func changement(_ b: Bibliotheque) { if enFond { demanderPose(b) } }

    /// « Arrêter » touché sur une alarme, app pas au premier plan (l'intention tourne dans l'app, sans l'ouvrir) : l'état
    /// du plan est relu et la réserve complétée.
    static func apresArret(_ b: Bibliotheque) {
        #if os(iOS)
        if UIApplication.shared.applicationState != .active { enFond = true }
        #endif
        if enFond { demanderPose(b) }
    }

    private static func demanderPose(_ b: Bibliotheque) {
        generation += 1
        let g = generation, avant = chaine
        chaine = Task { @MainActor in
            await avant?.value
            await poser(b, g)
        }
    }
    private static func valide(_ g: Int) -> Bool { g == generation && enFond }

    /// Aligne les alarmes du système sur le plan : ce qui n'est plus voulu part, ce qui manque est posé, les plus proches
    /// d'abord ; puis les notifications couvrent le reste. Une pose tient l'app éveillée le temps qu'il faut (iOS
    /// suspendait au milieu), et s'arrête dès qu'une autre l'a dépassée.
    private static func poser(_ b: Bibliotheque, _ g: Int) async {
        #if os(iOS) && canImport(AlarmKit)
        guard valide(g) else { return }
        var tache = UIBackgroundTaskIdentifier.invalid
        tache = UIApplication.shared.beginBackgroundTask(withName: "alarmes-vitales") {
            MainActor.assumeIsolated { if tache != .invalid { UIApplication.shared.endBackgroundTask(tache); tache = .invalid } }
        }
        defer { if tache != .invalid { UIApplication.shared.endBackgroundTask(tache); tache = .invalid } }
        let m = AlarmManager.shared
        let t = Date.now
        let ech = Alarmes.echeances(b, t: t)
        EtatAlarmes.partage.vitalesRefusees = m.authorizationState == .denied && ech.contains(where: \.vital)
        guard m.authorizationState == .authorized else {
            for p in posees.values { try? m.cancel(id: p.id) }
            posees = [:]
            Alarmes.reconcilier(b)
            return
        }
        taireAnciennes(t)
        let plan = PlanAlarmes.plan(ech, t: t, vitalesMax: plafond)
        let voulues = Dictionary(plan.vitales.map { ($0.cle, $0) }, uniquingKeysWith: { a, _ in a })
        // Ce qui n'est plus voulu, ou plus à la même heure ou sous le même titre, part. Une alarme dont l'heure est
        // passée reste : elle sonne peut-être, et seule l'échéance suivante du même minuteur la fait taire.
        for (k, p) in posees where p.date > t {
            let v = voulues[k]
            let titre = v.map { $0.titreAlarme(derniere: plan.dernieres.contains(k)) }
            if v == nil || abs(v!.date.timeIntervalSince(p.date)) > 1 || titre != p.titre {
                try? m.cancel(id: p.id); posees[k] = nil
            }
        }
        // Ce qu'une app tuée a laissé et que l'app ne connaît plus.
        let connues = Set(posees.values.map(\.id))
        for a in (try? m.alarms) ?? [] where !connues.contains(a.id) && a.state != .alerting { try? m.cancel(id: a.id) }
        for v in plan.vitales where posees[v.cle] == nil {
            guard v.date.timeIntervalSinceNow > 1 else { continue }
            let titre = v.titreAlarme(derniere: plan.dernieres.contains(v.cle))
            let id = UUID()
            do {
                _ = try await m.schedule(id: id, configuration: configuration(v, titre: titre))
                guard valide(g) else { try? m.cancel(id: id); return }   // dépassée pendant l'attente : rien de tardif
                posees[v.cle] = Posee(id: id, date: v.date, titre: titre)
            } catch {
                guard valide(g) else { return }
                journal.error("alarme vitale refusée : \(String(describing: error), privacy: .public)")
                if String(describing: error).contains("maximumLimitReached") {
                    // La limite est connue : la pose suivante (dans un instant) titrera la dernière alarme et confiera le
                    // reste aux notifications.
                    let futures = posees.values.filter { $0.date > .now }.count
                    if futures > 0, futures < plafond { limite = futures; demanderPose(b) }
                }
                break
            }
        }
        Alarmes.reconcilier(b)
        #endif
    }

    #if os(iOS) && canImport(AlarmKit)
    private static func configuration(_ v: PlanAlarmes.Echeance, titre: String) -> sending AlarmManager.AlarmConfiguration<DonneesAlarmeVitale> {
        let alerte = AlarmPresentation.Alert(title: LocalizedStringResource(stringLiteral: titre),
                                             stopButton: AlarmButton(text: "Arrêter", textColor: .white, systemImageName: "stop.circle"),
                                             secondaryButton: nil, secondaryButtonBehavior: nil)
        let attributs = AlarmAttributes<DonneesAlarmeVitale>(presentation: AlarmPresentation(alert: alerte),
                                                             metadata: DonneesAlarmeVitale(), tintColor: Color.Contrat.crit)
        return .alarm(schedule: .fixed(v.date), attributes: attributs,
                      stopIntent: ArreterAlarmeVitale(aide: v.aide, minuteur: v.minuteur), secondaryIntent: nil, sound: .default)
    }
    #endif

    /// Une alarme qui sonne encore quand l'échéance suivante du même minuteur arrive se tait : une seule sonne à la fois.
    /// Appelé à chaque pose et, quand l'app tourne en arrière-plan (métronome), à chaque échéance.
    static func taireAnciennes(_ t: Date = .now) {
        #if os(iOS) && canImport(AlarmKit)
        var parGroupe: [String: [(String, Posee)]] = [:]
        for (k, p) in posees where p.date <= t {
            parGroupe[String(k.split(separator: "|").prefix(2).joined(separator: "|")), default: []].append((k, p))
        }
        for (_, l) in parGroupe where l.count > 1 {
            for (k, p) in l.sorted(by: { $0.1.date < $1.1.date }).dropLast() { try? AlarmManager.shared.cancel(id: p.id); posees[k] = nil }
        }
        #endif
    }

    /// Retire toutes les alarmes de l'app (au retour au premier plan, au lancement au premier plan).
    static func retirer() {
        #if os(iOS) && canImport(AlarmKit)
        let m = AlarmManager.shared
        for a in (try? m.alarms) ?? [] { try? m.cancel(id: a.id) }
        #endif
        posees = [:]
    }
}

#if os(iOS) && canImport(AlarmKit)
/// « Arrêter » sur une alarme vitale (A2036) : l'échéance est marquée « Vu » dans sa session, sans toucher au cycle ni
/// ouvrir l'app, et la réserve d'alarmes est complétée. Toute autre alarme de l'app qui sonnerait encore se tait aussi.
/// Le système ne la lance pas toujours (alarme écartée d'un glissement) : la réserve couvre déjà une heure sans elle.
struct ArreterAlarmeVitale: LiveActivityIntent {
    static var title: LocalizedStringResource { "Arrêter l’alarme du minuteur" }
    static var isDiscoverable: Bool { false }
    static var openAppWhenRun: Bool { false }

    @Parameter(title: "Aide") var aide: String
    @Parameter(title: "Minuteur") var minuteur: String

    init() {}
    init(aide: String, minuteur: String) { self.aide = aide; self.minuteur = minuteur }

    @MainActor func perform() async throws -> some IntentResult {
        let m = AlarmManager.shared
        for a in (try? m.alarms) ?? [] where a.state == .alerting { try? m.cancel(id: a.id) }
        if let b = Raccourcis.partage.bibliotheque, let a = b.aideEnSession(aide), b.session(pour: a) != nil {
            b.modifier(a) { $0.acquitter(minuteur) }
            AlarmesVitales.apresArret(b)
        }
        return .result()
    }
}
#endif

#if os(iOS) && canImport(AlarmKit)
/// Aucune donnée : l'alarme dit son titre, rien d'autre ne quitte l'app.
nonisolated struct DonneesAlarmeVitale: AlarmMetadata {}
#endif
