import Foundation
import AidesModele
import AidesMoteur
#if canImport(ActivityKit) && os(iOS)
import ActivityKit
#endif

/// L'activité en direct de la session (iPhone) : elle naît au démarrage, suit le bloc et le cycle, et finit avec la
/// session. Le compte à rebours est tenu par le système (`Text(timerInterval:)`) : rien ne tourne en arrière-plan.
@MainActor
enum ActiviteEnDirect {
    #if canImport(ActivityKit) && os(iOS)
    private static var courante: Activity<ActiviteSession>?
    #endif

    static func demarrer(aideId: String, titre: String) {
        #if canImport(ActivityKit) && os(iOS)
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        if let c = courante, c.attributes.aideId == aideId, c.activityState == .active { return }
        finir()
        let etat = ActiviteSession.ContentState(bloc: "", minuteur: nil, fin: nil, mot: "", cycle: 0, exercice: false)
        courante = try? Activity.request(attributes: ActiviteSession(aideId: aideId, titre: titre),
                                         content: .init(state: etat, staleDate: nil), pushType: nil)
        #endif
    }

    static func mettreAJour(_ s: Session, aide: Aide) {
        #if canImport(ActivityKit) && os(iOS)
        guard let id = courante?.id else { return }
        let t = Date.now
        let cy = Conduite.cycle(aide)
        let enMarche = aide.minuteurs.first { m in m.nature == .cycle && s.minuteurs[m.id]?.enMarche == true && (cy == nil || m.id == cy?.id) }
            ?? aide.minuteurs.first { m in m.nature == .cycle && s.minuteurs[m.id]?.enMarche == true }
        let fin = enMarche.flatMap { m in s.restant(m.id, aide: aide, t: t).map { t.addingTimeInterval($0) } }
        let etat = ActiviteSession.ContentState(
            bloc: s.blocCourant(aide)?.titre ?? "",
            minuteur: enMarche.map { $0.court ?? Libelle.parties($0.libelle).nom },
            fin: fin,
            mot: enMarche.map(Conduite.motEcheance) ?? "",
            cycle: cy.map { (s.minuteurs[$0.id]?.cycles ?? 0) + 1 } ?? 0,
            exercice: s.exercice)
        Task { await envoyer(etat, a: id) }
        #endif
    }

    static func finir() {
        #if canImport(ActivityKit) && os(iOS)
        guard let id = courante?.id else { return }
        courante = nil
        Task { await terminer(id) }
        #endif
    }

    #if canImport(ActivityKit) && os(iOS)
    // `Activity` n'est pas `Sendable`, et `update`/`end` s'exécutent hors de l'acteur principal : on ne passe que
    // l'identifiant, et l'activité se relit de l'autre côté (Swift 6, « sending risks causing data races »).
    @concurrent private static func envoyer(_ etat: ActiviteSession.ContentState, a id: String) async {
        await Activity<ActiviteSession>.activities.first { $0.id == id }?.update(.init(state: etat, staleDate: nil))
    }

    @concurrent private static func terminer(_ id: String) async {
        await Activity<ActiviteSession>.activities.first { $0.id == id }?.end(nil, dismissalPolicy: .immediate)
    }
    #endif
}
