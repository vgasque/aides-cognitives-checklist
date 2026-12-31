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
///
/// La montre DEMANDE aussi (A2066) : à l'ouverture, au retour à l'écran, quand l'iPhone redevient joignable. Le message réveille l'app
/// de l'iPhone, qui répond ce qu'elle a. Attendre un envoi ne suffisait pas : un envoi raté laissait « aucune session » au poignet.
@MainActor @Observable
final class PontMontre: NSObject {
    static let partage = PontMontre()

    #if os(watchOS)
    /// La copie du poignet : remplacée à chaque publication de l'iPhone, avancée entre deux par l'horloge du poignet.
    private(set) var miroir = MiroirMontre(entrees: [])
    private(set) var joignable = false
    /// Ce que la montre sait de l'iPhone : « aucune session » ne s'affiche que s'il l'a dit.
    enum Etat: Equatable { case cherche, repondu, horsPortee, versions, verrouille }
    private(set) var etat: Etat = .cherche
    /// L'iPhone a une session trop longue pour le poignet.
    private(set) var lourd = false
    #else
    @ObservationIgnored private weak var bibliotheque: Bibliotheque?
    @ObservationIgnored private var dernier: MiroirMontre.Envoi?
    /// Une montre a écrit : son app est là, quoi qu'en dise `isWatchAppInstalled`.
    @ObservationIgnored private var montreVue = false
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
            s.sendMessage(["g": d], replyHandler: nil) { @Sendable _ in WCSession.default.transferUserInfo(["g": d]) }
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

    /// « Que se passe-t-il ? » : l'iPhone répond son miroir du moment.
    func demander() {
        guard WCSession.isSupported() else { return }
        let s = WCSession.default
        guard s.activationState == .activated else { activer(); return }
        joignable = s.isReachable
        guard s.isReachable else { if etat != .repondu { etat = .horsPortee }; return }
        s.sendMessage(["d": true], replyHandler: { @Sendable r in
            let p = Paquet(r)
            Task { @MainActor in self.recu(p) }
        }, errorHandler: { @Sendable _ in
            Task { @MainActor in if self.etat != .repondu { self.etat = .horsPortee } }
        })
    }

    fileprivate func recu(_ p: Paquet) {
        if p.verrouille { if miroir.entrees.isEmpty { etat = .verrouille }; return }
        guard let d = p.miroir else { if miroir.entrees.isEmpty { etat = .versions }; return }
        guard let m = MiroirMontre.lisible(d) else { miroir = MiroirMontre(entrees: []); etat = .versions; return }
        miroir = m; lourd = p.lourd; etat = .repondu
    }
    fileprivate func change(joignable j: Bool) { joignable = j; if j { demander() } }
    #else
    /// La bibliothèque de l'espace ouvert (elle change avec le compte).
    func brancher(_ b: Bibliotheque) { if bibliotheque !== b { bibliotheque = b; dernier = nil }; publier() }

    /// Les sessions ont changé : le miroir part, s'il a changé et qu'une montre l'attend.
    func publier() {
        guard WCSession.isSupported(), let b = bibliotheque else { return }
        let s = WCSession.default
        guard s.activationState == .activated, s.isPaired, s.isWatchAppInstalled || montreVue, b.sessionsLues,
              let e = b.miroirMontre.envoi(comprimer: Paquet.comprimer), e != dernier else { return }
        let m = Paquet.message(e)
        // Retenu seulement s'il est parti : un contexte refusé sera renvoyé au prochain changement ou au retour de la montre.
        do { try s.updateApplicationContext(m) } catch { return }
        dernier = e
        if s.isReachable { s.sendMessage(m, replyHandler: nil, errorHandler: nil) }
    }

    /// La montre demande : ce que l'iPhone a maintenant, ou pourquoi il ne peut pas le dire (redémarré, jamais déverrouillé).
    fileprivate func reponse() -> [String: Any] {
        montreVue = true
        guard let b = bibliotheque else { return ["v": true] }
        if !b.sessionsLues { b.relire() }
        guard b.sessionsLues else { return ["v": true] }
        return b.miroirMontre.envoi(comprimer: Paquet.comprimer).map(Paquet.message) ?? [:]
    }

    fileprivate func recu(geste d: Data) {
        montreVue = true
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
        let c = session.receivedApplicationContext
        let p = c.isEmpty ? nil : Paquet(c)
        let j = session.isReachable
        Task { @MainActor in
            if let p { self.recu(p) }
            self.change(joignable: j)
            self.demander()
        }
        #else
        Task { @MainActor in self.etatChange() }
        #endif
    }

    nonisolated func sessionReachabilityDidChange(_ session: WCSession) {
        let j = session.isReachable
        Task { @MainActor in
            #if os(watchOS)
            self.change(joignable: j)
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

    nonisolated func session(_ session: WCSession, didReceiveMessage message: [String: Any]) { recevoir(message) }
    nonisolated func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any]) { recevoir(userInfo) }
    nonisolated func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) { recevoir(applicationContext) }

    #if os(iOS)
    nonisolated func session(_ session: WCSession, didReceiveMessage message: [String: Any], replyHandler: @escaping ([String: Any]) -> Void) {
        struct Rappel: @unchecked Sendable { let f: ([String: Any]) -> Void }
        let r = Rappel(f: replyHandler)
        recevoir(message)
        Task { @MainActor in r.f(self.reponse()) }
    }
    #endif

    nonisolated private func recevoir(_ x: [String: Any]) {
        #if os(watchOS)
        let p = Paquet(x)
        Task { @MainActor in self.recu(p) }
        #else
        guard let g = x["g"] as? Data else { return }
        Task { @MainActor in self.recu(geste: g) }
        #endif
    }
}

/// Un message de l'iPhone, sorti de son dictionnaire : `m` (tel quel) ou `z` (comprimé), `l` (une session trop longue est restée),
/// `v` (iPhone pas encore déverrouillé depuis son démarrage).
nonisolated struct Paquet: Sendable {
    let miroir: Data?
    let lourd: Bool
    let verrouille: Bool

    init(_ x: [String: Any]) {
        miroir = x["m"] as? Data ?? (x["z"] as? Data).flatMap { try? (($0 as NSData).decompressed(using: .zlib)) as Data }
        lourd = x["l"] as? Bool ?? false
        verrouille = x["v"] as? Bool ?? false
    }

    static func comprimer(_ d: Data) -> Data? { try? ((d as NSData).compressed(using: .zlib)) as Data }
    static func message(_ e: MiroirMontre.Envoi) -> [String: Any] { e.lourd ? [e.cle: e.octets, "l": true] : [e.cle: e.octets] }
}
#endif
