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
    /// La dernière demande annulée ou confirmée : son « Confirmer », touché encore une fois, ne fait plus rien.
    private static var close: Date?
    /// L'heure du dernier « Annuler » pris.
    private static var annuleLe: Date?
    /// Un toucher refusé, dit quelques secondes à la place du bloc.
    private static var refus: (mot: String, t: Date)?
    private static let refusS: TimeInterval = 5
    private static var sourdJusqua = Date.distantPast
    private static var expiree = false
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
        let etat = ActiviteSession.ContentState(oeil: o, annonce: annonce, bloque: bloque, demande: demande,
                                                refus: refus.flatMap { t.timeIntervalSince($0.t) < refusS ? $0.mot : nil })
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

    /// La carte se redessine seule une fois, à `staleDate` : à l'échéance, ou quand la demande de confirmation ou un refus s'efface, si
    /// cela vient avant (l'app rétablit ensuite l'échéance).
    private static func envoyer(_ etat: ActiviteSession.ContentState, a id: String) {
        let fin = etat.oeil.phase == .marche ? etat.oeil.fin : nil
        let expire = etat.demande?.addingTimeInterval(DemandeArret.duree)
        let redit = etat.refus == nil ? nil : Date.now.addingTimeInterval(refusS)
        let perime = [fin, expire, redit].compactMap { $0 }.min()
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
            guard let b = Raccourcis.partage.bibliotheque, let a = b.aideEnSession(aide), let s = b.session(pour: a), s.id == session else {
                await refuserSansSession(session); return
            }
            let t = Date.now
            guard !bloque else { refuser("Appuis bloqués dans l’app"); await montrer(b); return }
            // La carte vient de changer de boutons : ce toucher visait celui d'avant. Le second appui d'un « Confirmer » ou d'un « Annuler »
            // déjà pris se tait ; un « Confirmer » effacé sous le doigt se dit.
            let sourd = switch g { case .compter, .demanderArret, .reprendreCycle, .demarrer: t <= sourdJusqua; default: false }
            if sourd {
                if expiree { refuser(CoupDOeil(s, aide: a, t: t).arret, encore: true); await montrer(b) }
                return
            }
            @MainActor func rejouer(_ x: GesteMontre) -> Bool { b.rejouer(GesteDate(session: session, aide: aide, geste: x, t: t)) }
            /// L'état du moment : c'est la demande, en deux touchers, qui garde l'arrêt ; la carte d'une app endormie montre un cycle
            /// que la session n'a pas encore compté.
            @MainActor func vu(_ m: String) -> String {
                b.modifier(a) { $0.avancer(aide: a, t: t) }
                return b.session(pour: a)?.empreinte(minuteur: m, aide: a) ?? ""
            }
            @MainActor func mot(_ m: String, _ reprise: Bool) -> String {
                let d = a.minuteurs.first { $0.id == m }
                return reprise ? d?.reprise ?? "Reprise" : d?.arret ?? "Arrêt"
            }
            var annoncer = true
            switch g {
            case .vu(let m, let e):
                b.modifier(a) { $0.vuADistance(m, echeance: e, aide: a, t: t) }
                Horloge.courante?.vueHorsDeLApp(aide, session: session, minuteur: m)
                AlarmesVitales.taire(session: session, minuteur: m)
                annoncer = false
            case .compter(let c, let avant):
                // Un doigt qui touche deux fois : le geste est noté, le second appui n'a rien à dire.
                let double = b.session(pour: a)?.dernierGeste(c).map { abs(t.timeIntervalSince($0)) < 1.5 } ?? false
                if rejouer(.compter(compteur: c, avant: avant)) { refus = nil } else if !double {
                    let k = a.compteurs.first { $0.id == c }
                    refuser(k?.court ?? k.map { Libelle.parties($0.libelle).nom } ?? "Geste", encore: true)
                }
            // Demander et annuler ne changent rien à la session : la carte seule repart, sans attendre les alarmes ni la montre.
            case .demanderArret:
                if DemandeArret.vive(demande, t: t) { return }
                demande = t; annuleLe = nil; refus = nil
                expirer(t, b)
                await montrer(b); return
            case .annulerArret:
                if let d = demande, t.timeIntervalSince(d) < 1 { return }   // le second appui d'un doigt qui tremble
                // « Annuler », encore affiché quelques secondes, couvre un « ＋ » : le toucher visait peut-être un geste, il se dit (A2067).
                if demande == nil, let a = annuleLe {
                    if t.timeIntervalSince(a) >= 1 { refuser("Touchez le geste de nouveau") }
                    await montrer(b); return
                }
                annuleLe = t
                close = demande ?? t; demande = nil; sourdJusqua = t + 1; expiree = false
                await montrer(b); return
            case .confirmerArret(let m, let d):
                // La carte montrait « Confirmer » : il confirme, même redessinée en retard par iOS (A2067).
                switch DemandeArret.reponse(affichee: d, close: close, t: t) {
                case .deja: await montrer(b); return
                case .tropTot: refuser(mot(m, false), encore: true); await montrer(b); return
                case .oui: break
                }
                close = d; demande = nil; sourdJusqua = t + 1; expiree = false
                if rejouer(.arreterCycle(minuteur: m, vu: vu(m))) || (b.session(pour: a)?.cycleArrete(m, aide: a) ?? false) { refus = nil }
                else { refuser(mot(m, false), encore: true) }
            case .reprendreCycle(let m):
                if !rejouer(.reprendreCycle(minuteur: m, vu: vu(m))) { refuser(mot(m, true), encore: true) }
                else { sourdJusqua = t + 1; expiree = false; refus = nil }
            case .demarrer(let m):
                // Déjà parti (second appui, ou lancé dans l'app ou au poignet) : la carte le montre, il n'y a rien à redire.
                if b.session(pour: a)?.minuteurs[m]?.enMarche == true { await montrer(b); return }
                // « RACS » prend cette place : sourde une seconde, la carte ne demande pas à confirmer au second appui.
                if b.session(pour: a)?.minuteurs[m]?.premierLancement == nil, rejouer(.lancer(minuteur: m, vu: vu(m))) { sourdJusqua = t + 1; expiree = false; refus = nil }
                else { refuser("Le minuteur a changé") }
            }
            await suite(b, annoncer: annoncer)
        }
    }

    /// Un toucher que l'app n'a pas pris se dit sur la carte (A2067) : sans un mot, on croit au soin que c'est noté.
    private static func refuser(_ quoi: String, encore: Bool = false) {
        let d = Date.now
        refus = (encore ? quoi + "\u{00A0}: touchez de nouveau" : quoi, d)
        eveillee("refus", refusS) {
            guard refus?.t == d, let b = Raccourcis.partage.bibliotheque else { return }
            refus = nil
            await montrer(b)
        }
    }

    /// La session n'est pas lisible ici (iPhone pas encore déverrouillé depuis son démarrage), ou n'est plus : la carte le dit.
    private static func refuserSansSession(_ session: String) async {
        guard let x = Activity<ActiviteSession>.activities.first(where: { $0.attributes.sessionId == session }) else { return }
        var e = x.content.state
        e.demande = nil; e.refus = "Ouvrez l’app pour le noter"
        envoyer(e, a: x.id)
        await chaine?.value
    }

    private static func montrer(_ b: Bibliotheque) async {
        reprendre(b)
        suivre(b)
        await chaine?.value
    }

    /// Après un geste fait hors de l'app : la montre, les alarmes du système et la carte suivent la session, et l'on attend que la
    /// carte soit partie. Sans cela, « RACS » laissait sonner les cycles déjà confiés au système.
    static func suite(_ b: Bibliotheque, annoncer: Bool = true) async {
        reprendre(b)
        if !annoncer, let c = courante, let s = b.sessions[c.aide], s.id == c.session, let a = b.aideEnSession(c.aide) {
            mettreAJour(s, aide: a, annoncer: false)
        } else { suivre(b) }
        await chaine?.value   // la carte d'abord : c'est elle qu'on regarde
        PontMontre.partage.publier()
        AlarmesVitales.apresArret(b)
        Alarmes.reconcilier(b)
        await chaine?.value
    }

    /// La demande s'efface seule ; endormie quand même, l'app laisse la carte revenir d'elle-même (`staleDate`), à l'heure que choisit
    /// iOS : jusque-là « Confirmer » confirme.
    private static func expirer(_ d: Date, _ b: Bibliotheque) {
        eveillee("confirmer", DemandeArret.duree) {
            guard demande == d else { return }
            demande = nil; sourdJusqua = .now + 1; expiree = true   // un doigt déjà parti vers « Confirmer » ne compte pas une dose
            await montrer(b)
        }
    }

    /// Fait `quoi` dans quelques secondes, l'app tenue éveillée jusque-là.
    private static func eveillee(_ nom: String, _ s: TimeInterval, _ quoi: @escaping @MainActor () async -> Void) {
        var tache = UIBackgroundTaskIdentifier.invalid
        @MainActor func rendre() { if tache != .invalid { UIApplication.shared.endBackgroundTask(tache); tache = .invalid } }
        tache = UIApplication.shared.beginBackgroundTask(withName: nom) { MainActor.assumeIsolated { rendre() } }
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(s))
            await quoi()
            rendre()
        }
    }
    #endif
}
