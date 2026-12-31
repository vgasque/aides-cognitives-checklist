#if canImport(WatchConnectivity)
import Foundation
import Observation
import WatchConnectivity
import AidesBibliotheque
import AidesMoteur

/// Le pont entre l'iPhone et l'Apple Watch (lot 12, A2021), par WatchConnectivity — jamais par un serveur.
///
/// L'iPhone publie le MIROIR de ses sessions vives (contexte d'application : la montre retrouve le dernier état même
/// lancée plus tard ; message direct quand elle est joignable, pour que le poignet suive sans attendre). La montre
/// envoie des GESTES (message direct, ou file garantie quand l'iPhone n'est pas joignable) ; l'iPhone les rejoue sur sa
/// session et republie. Un geste porte ce qu'il attend : rejoué deux fois, il ne fait rien de plus.
@MainActor @Observable
final class PontMontre: NSObject {
    static let partage = PontMontre()

    #if os(watchOS)
    /// La copie du poignet : remplacée à chaque publication de l'iPhone, avancée entre deux par l'horloge du poignet.
    private(set) var miroir = MiroirMontre(entrees: [])
    private(set) var joignable = false
    #else
    @ObservationIgnored private weak var bibliotheque: Bibliotheque?
    @ObservationIgnored private var dernier: Data?
    #endif

    func activer() {
        guard WCSession.isSupported() else { return }
        let s = WCSession.default
        if s.delegate == nil { s.delegate = self }
        if s.activationState != .activated { s.activate() }
    }

    #if os(watchOS)
    /// Un geste du poignet : appliqué tout de suite à la copie, puis envoyé à l'iPhone.
    func envoyer(_ g: GesteDate) {
        miroir.appliquer(g)
        guard WCSession.isSupported(), let d = try? JSONEncoder().encode(g) else { return }
        let s = WCSession.default
        guard s.activationState == .activated else { return }
        if s.isReachable {
            s.sendMessage(["g": d], replyHandler: nil) { _ in WCSession.default.transferUserInfo(["g": d]) }
        } else {
            s.transferUserInfo(["g": d])
        }
    }

    /// Un battement : la copie n'est réécrite que si elle a changé, l'écran ne se redessine pas deux fois par seconde.
    func battre(session: String, t: Date) -> BattementMontre? {
        var m = miroir
        let b = m.battre(session: session, t: t)
        if m != miroir { miroir = m }
        return b
    }

    /// L'empreinte d'un minuteur de la copie à l'heure du geste, que le geste emporte.
    func empreinte(session: String, minuteur: String, t: Date) -> String { miroir.empreinte(session: session, minuteur: minuteur, t: t) }

    fileprivate func recu(miroir d: Data) { miroir = MiroirMontre.lu(d) }
    fileprivate func etat(joignable j: Bool) { joignable = j }
    #else
    /// La bibliothèque de l'espace ouvert (elle change avec le compte).
    func brancher(_ b: Bibliotheque) { bibliotheque = b; dernier = nil; publier() }

    /// Les sessions ont changé : le miroir part, s'il a changé et qu'une montre l'attend.
    func publier() {
        guard WCSession.isSupported(), let b = bibliotheque else { return }
        let s = WCSession.default
        guard s.activationState == .activated, s.isPaired, s.isWatchAppInstalled,
              let d = b.miroirMontre.donnees(), d != dernier else { return }
        // Retenu seulement s'il est parti : un contexte refusé sera renvoyé au prochain changement ou au retour de la montre.
        do { try s.updateApplicationContext(["m": d]) } catch { return }
        dernier = d
        if s.isReachable { s.sendMessage(["m": d], replyHandler: nil, errorHandler: nil) }
    }

    fileprivate func recu(geste d: Data) {
        guard let g = try? JSONDecoder().decode(GesteDate.self, from: d) else { return }
        bibliotheque?.rejouer(g)
        publier()
        // iPhone verrouillé, aucune vue ne redessine : l'activité en direct suit d'ici (A2060).
        if let bibliotheque { ActiviteEnDirect.reprendre(bibliotheque); ActiviteEnDirect.suivre(bibliotheque) }
    }
    fileprivate func etatChange() { dernier = nil; publier() }
    #endif
}

extension PontMontre: WCSessionDelegate {
    nonisolated func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        #if os(watchOS)
        let d = session.receivedApplicationContext["m"] as? Data
        let j = session.isReachable
        Task { @MainActor in
            if let d { self.recu(miroir: d) }
            self.etat(joignable: j)
        }
        #else
        Task { @MainActor in self.etatChange() }
        #endif
    }

    nonisolated func sessionReachabilityDidChange(_ session: WCSession) {
        let j = session.isReachable
        Task { @MainActor in
            #if os(watchOS)
            self.etat(joignable: j)
            #else
            if j { self.etatChange() }
            #endif
        }
    }

    #if os(iOS)
    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}
    nonisolated func sessionDidDeactivate(_ session: WCSession) { session.activate() }
    nonisolated func sessionWatchStateDidChange(_ session: WCSession) { Task { @MainActor in self.etatChange() } }
    #endif

    nonisolated func session(_ session: WCSession, didReceiveMessage message: [String: Any]) { recevoir(message["m"] as? Data, message["g"] as? Data) }
    nonisolated func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any]) { recevoir(nil, userInfo["g"] as? Data) }
    nonisolated func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        recevoir(applicationContext["m"] as? Data, nil)
    }

    nonisolated private func recevoir(_ m: Data?, _ g: Data?) {
        Task { @MainActor in
            #if os(watchOS)
            if let m { self.recu(miroir: m) }
            #else
            if let g { self.recu(geste: g) }
            #endif
        }
    }
}
#endif
