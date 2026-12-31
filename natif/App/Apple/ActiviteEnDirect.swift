import Foundation
import AidesBibliotheque
import AidesModele
import AidesMoteur
#if canImport(ActivityKit) && os(iOS)
import ActivityKit
import UIKit
#endif

/// L'activité en direct de la session (iPhone) : elle naît au démarrage, suit chaque geste, et finit avec la session
/// (A2060). Tout temps y est une heure, que le système fait avancer : rien ne tourne en arrière-plan.
@MainActor
enum ActiviteEnDirect {
    #if canImport(ActivityKit) && os(iOS)
    private struct Tenue { let id: String; let aide: String; let session: String; var etat: ActiviteSession.ContentState? }
    private static var courante: Tenue?
    /// L'échéance d'un cycle qui repart seul se dit encore 15 s ; après, le cycle suivant.
    private static let annonceS: TimeInterval = 15
    private static var retombe: Task<Void, Never>?
    /// Les envois partent un par un, dans l'ordre : deux gestes de suite ne se doublent pas.
    private static var chaine: Task<Void, Never>?
    /// « Bloquer les appuis » dans l'app : l'écran verrouillé ne compte plus rien non plus (gouttes, sang).
    private static var bloque = false
    /// « RACS » attend sa confirmation (A2065), et l'heure jusqu'à laquelle la carte, qui vient de changer de boutons, n'écoute plus :
    /// un second appui au même endroit tomberait sur un autre geste.
    private static var demande: Date?
    private static var sourdJusqua = Date.distantPast
    #endif

    static func demarrer(aideId: String, titre: String, session: String) {
        #if canImport(ActivityKit) && os(iOS)
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        let vives = Activity<ActiviteSession>.activities.filter { $0.activityState == .active || $0.activityState == .stale }
        if let c = courante, c.session == session, vives.contains(where: { $0.id == c.id }) { return }
        // Une activité d'avant un relancement de l'app, pour la même session : reprise, pas doublée. Les autres finissent.
        let gardee = vives.first { $0.attributes.sessionId == session }?.id
        for a in vives where a.id != gardee { let id = a.id; Task { await terminer(id) } }
        if let gardee { courante = Tenue(id: gardee, aide: aideId, session: session); return }
        let etat = ActiviteSession.ContentState(oeil: CoupDOeil(), annonce: nil)
        courante = (try? Activity.request(attributes: ActiviteSession(aideId: aideId, sessionId: session, titre: titre),
                                          content: .init(state: etat, staleDate: nil), pushType: nil))
            .map { Tenue(id: $0.id, aide: aideId, session: session) }
        #endif
    }

    /// Les sessions ont changé (geste dans l'app, au poignet, sur l'écran verrouillé, partage) : l'activité suit.
    static func suivre(_ b: Bibliotheque) {
        #if canImport(ActivityKit) && os(iOS)
        guard let c = courante else { return }
        guard let s = b.sessions[c.aide], s.id == c.session, let a = b.aideEnSession(c.aide) else { finir(); return }
        mettreAJour(s, aide: a)
        #endif
    }

    /// App relancée en arrière-plan par un geste (écran verrouillé, poignet) : l'activité affichée d'une session encore
    /// vive est reprise, sinon le compte monterait dans la session sans se voir ici.
    static func reprendre(_ b: Bibliotheque) {
        #if canImport(ActivityKit) && os(iOS)
        guard courante == nil else { return }
        if b.sessionsLues {
            // L'app a été fermée par le système pendant une session, puis la session s'est terminée sans son activité :
            // celle-ci restait sur l'écran verrouillé, chrono en marche, jusqu'à 8 h.
            for a in Activity<ActiviteSession>.activities where b.sessions[a.attributes.aideId]?.id != a.attributes.sessionId {
                let id = a.id; Task { await terminer(id) }
            }
        }
        courante = Activity<ActiviteSession>.activities
            .first { a in (a.activityState == .active || a.activityState == .stale) && b.sessions[a.attributes.aideId]?.id == a.attributes.sessionId }
            .map { Tenue(id: $0.id, aide: $0.attributes.aideId, session: $0.attributes.sessionId) }
        #endif
    }

    /// `annoncer` : faux quand l'échéance vient d'être vue (« Vu », « Arrêter » de l'alarme) ; elle ne se dit pas une seconde fois.
    static func mettreAJour(_ s: Session, aide: Aide, annoncer: Bool = true) {
        #if canImport(ActivityKit) && os(iOS)
        guard let c = courante, c.session == s.id else { return }
        let t = Date.now
        let o = CoupDOeil(s, aide: aide, t: t)
        let avant = c.etat
        var annonce = avant?.annonce.flatMap { t.timeIntervalSince($0) < annonceS && o.phase == .marche && o.cycle == avant?.oeil.cycle ? $0 : nil }
        // Le cycle vient de repartir seul : le temps d'avant est allé au bout, et un cycle s'est ajouté.
        if o.boucle, o.phase == .marche, let p = avant?.oeil, p.phase == .marche, p.minuteur == o.minuteur, o.cycle > p.cycle,
           let f = o.fin.map({ $0.addingTimeInterval(-o.duree) }), let pf = p.fin, pf <= t.addingTimeInterval(0.3),
           t.timeIntervalSince(f) < annonceS { annonce = f }
        if !annoncer { annonce = nil }
        if !DemandeArret.vive(demande, t: t) || !o.peutArreter { demande = nil }
        let etat = ActiviteSession.ContentState(oeil: o, annonce: annonce, bloque: bloque, demande: demande)
        if let p = avant, memes(p, etat) { return }
        courante?.etat = etat
        // `staleDate` est l'échéance : app endormie, le système redessine à cette heure-là, et la carte le dit.
        envoyer(etat, a: c.id)
        retombe?.cancel()
        if let annonce {
            retombe = Task {
                try? await Task.sleep(for: .seconds(max(0.1, annonceS - Date.now.timeIntervalSince(annonce))))
                guard !Task.isCancelled, var e = courante?.etat, courante?.id == c.id else { return }
                e.annonce = nil
                courante?.etat = e
                envoyer(e, a: c.id)
            }
        }
        #endif
    }

    static func bloquer(_ v: Bool, _ s: Session, aide: Aide) {
        #if canImport(ActivityKit) && os(iOS)
        bloque = v
        if v { demande = nil }
        mettreAJour(s, aide: aide)
        #endif
    }

    static func finir() {
        #if canImport(ActivityKit) && os(iOS)
        retombe?.cancel()
        guard let id = courante?.id else { return }
        courante = nil
        demande = nil
        let prec = chaine
        chaine = Task { await prec?.value; await terminer(id) }
        #endif
    }

    #if canImport(ActivityKit) && os(iOS)
    /// Deux états pareils à l'œil : les heures recalculées à chaque passage bougent de quelques millisecondes.
    private static func memes(_ a: ActiviteSession.ContentState, _ b: ActiviteSession.ContentState) -> Bool {
        func net(_ x: ActiviteSession.ContentState) -> ActiviteSession.ContentState {
            func r(_ d: Date?) -> Date? { d.map { Date(timeIntervalSince1970: ($0.timeIntervalSince1970 * 5).rounded() / 5) } }
            var x = x
            x.annonce = r(x.annonce); x.oeil.fin = r(x.oeil.fin); x.oeil.depuis = r(x.oeil.depuis)
            for i in x.oeil.gestes.indices { x.oeil.gestes[i].attendu = r(x.oeil.gestes[i].attendu) }
            return x
        }
        return net(a) == net(b)
    }

    /// La carte se redessine seule une fois, à `staleDate` : à l'échéance, ou quand la demande de confirmation expire si elle vient
    /// avant (l'app rétablit ensuite l'échéance, `expirer`).
    private static func envoyer(_ etat: ActiviteSession.ContentState, a id: String) {
        let fin = etat.oeil.phase == .marche ? etat.oeil.fin : nil
        let expire = etat.demande?.addingTimeInterval(DemandeArret.duree)
        let perime = [fin, expire].compactMap { $0 }.min()
        let prec = chaine
        chaine = Task { await prec?.value; await poser(etat, perime: perime, a: id) }
    }

    // `Activity` n'est pas `Sendable`, et `update`/`end` s'exécutent hors de l'acteur principal : on ne passe que
    // l'identifiant, et l'activité se relit de l'autre côté (Swift 6, « sending risks causing data races »).
    @concurrent private static func poser(_ etat: ActiviteSession.ContentState, perime: Date?, a id: String) async {
        await Activity<ActiviteSession>.activities.first { $0.id == id }?.update(.init(state: etat, staleDate: perime))
    }

    @concurrent private static func terminer(_ id: String) async {
        await Activity<ActiviteSession>.activities.first { $0.id == id }?.end(nil, dismissalPolicy: .immediate)
    }

    /// Les gestes de la carte : rejoués comme ceux du poignet, sur cette session et ce compte-là seulement. Ce qui s'affiche se relit
    /// toujours dans la session : un geste qu'elle n'a pas reçu ne se voit pas ici.
    static func brancherGestes() {
        GesteActivite.jouer = { aide, session, g in
            let t = Date.now
            guard !bloque, let b = Raccourcis.partage.bibliotheque, let a = b.aideEnSession(aide),
                  b.session(pour: a)?.id == session else { return }
            @MainActor func rejouer(_ x: GesteMontre) { b.rejouer(GesteDate(session: session, aide: aide, geste: x, t: t)) }
            /// L'état du moment : c'est la demande, en deux touchers, qui garde l'arrêt ; la carte d'une app endormie montre un cycle
            /// que la session n'a pas encore compté.
            @MainActor func vu(_ m: String) -> String {
                b.modifier(a) { $0.avancer(aide: a, t: t) }
                return b.session(pour: a)?.empreinte(minuteur: m, aide: a) ?? ""
            }
            var annoncer = true
            switch g {
            case .vu(let m, let e):
                b.modifier(a) { $0.vuADistance(m, echeance: e, aide: a, t: t) }
                AlarmesVitales.taire(session: session, minuteur: m)
                annoncer = false
            case .compter(let c, let avant):
                guard t > sourdJusqua else { return }
                rejouer(.compter(compteur: c, avant: avant))
            case .demanderArret:
                guard t > sourdJusqua, !DemandeArret.vive(demande, t: t) else { return }
                demande = t
                expirer(t, b)
            case .annulerArret:
                guard let d = demande, t.timeIntervalSince(d) >= 1 else { return }   // le second appui d'un doigt qui tremble
                demande = nil; sourdJusqua = t + 1
            case .confirmerArret(let m, let d):
                guard DemandeArret.confirme(affichee: d, encours: demande, t: t) else { return }
                demande = nil; sourdJusqua = t + 1
                rejouer(.arreterCycle(minuteur: m, vu: vu(m)))
            case .reprendreCycle(let m):
                guard t > sourdJusqua else { return }
                sourdJusqua = t + 1
                rejouer(.reprendreCycle(minuteur: m, vu: vu(m)))
            }
            await suite(b, annoncer: annoncer)
        }
    }

    /// Après un geste fait hors de l'app : la montre, les alarmes du système et la carte suivent la session, et l'on attend que la
    /// carte soit partie. Sans cela, « RACS » laissait sonner les cycles déjà confiés au système.
    static func suite(_ b: Bibliotheque, annoncer: Bool = true) async {
        PontMontre.partage.publier()
        AlarmesVitales.apresArret(b)
        Alarmes.reconcilier(b)
        reprendre(b)
        if !annoncer, let c = courante, let s = b.sessions[c.aide], s.id == c.session, let a = b.aideEnSession(c.aide) {
            mettreAJour(s, aide: a, annoncer: false)
        } else { suivre(b) }
        await chaine?.value
    }

    /// La demande s'efface seule. L'app se tient éveillée ces quelques secondes ; endormie quand même, la carte revient d'elle-même
    /// à l'état normal (`staleDate`), et une confirmation tardive est refusée.
    private static func expirer(_ d: Date, _ b: Bibliotheque) {
        var tache = UIBackgroundTaskIdentifier.invalid
        @MainActor func rendre() { if tache != .invalid { UIApplication.shared.endBackgroundTask(tache); tache = .invalid } }
        tache = UIApplication.shared.beginBackgroundTask(withName: "confirmer") { MainActor.assumeIsolated { rendre() } }
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(DemandeArret.duree))
            if demande == d {
                demande = nil; sourdJusqua = .now + 1   // un doigt déjà parti vers « Confirmer » ne compte pas une dose
                suivre(b)
                await chaine?.value
            }
            rendre()
        }
    }
    #endif
}
