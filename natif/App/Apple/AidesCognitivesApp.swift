import SwiftUI
import AidesBibliotheque
import AidesCompte

@main
struct AidesCognitivesApp: App {
    @State private var bibliotheque: Bibliotheque
    @State private var horloge = Horloge()
    @State private var compte: Compte
    @State private var synchro: Synchronisation
    @Environment(\.scenePhase) private var phase

    /// Direction A (A1535) : les polices de la PWA, chargées avant le premier écran.
    init() {
        Theme.enregistrerPolices()
        let b = Bibliotheque(), c = Compte(coffre: Trousseau())
        _bibliotheque = State(initialValue: b)
        _compte = State(initialValue: c)
        _synchro = State(initialValue: Synchronisation(compte: c, bibliotheque: b))
    }

    /// La synchro passe au lancement, au retour au premier plan, puis toutes les minutes — jamais pendant une session
    /// (règle 11 : rien ne redessine le mode crise) ; elle reprend dès la session terminée (A2013).
    private func synchroniser() async {
        guard compte.connecte, bibliotheque.sessions.isEmpty else { return }
        await synchro.passer()
    }

    var body: some Scene {
        WindowGroup {
            RacineView()
                .environment(bibliotheque)
                .environment(horloge)
                .environment(compte)
                .environment(synchro)
                .tint(Color.Contrat.act)
                // Direction A : tout texte sans police dite est en Manrope (le corps des rangées, des listes, des menus
                // de l'app) — sans ceci, ce qui n'avait pas de `.font(.ui…)` restait en SF.
                .font(.ui(Mesure.tItem, .medium))
                // Une seule horloge pour toutes les sessions vives : elle sonne où que l'on soit dans l'app.
                .task { horloge.lancer(bibliotheque) }
                .task(id: compte.connecte) {
                    while compte.connecte && !Task.isCancelled {
                        await synchroniser()
                        try? await Task.sleep(for: .seconds(60))
                    }
                }
                .onChange(of: bibliotheque.sessions.isEmpty) { _, vide in if vide { Task { await synchroniser() } } }
                // L'autorisation des notifications se demande au lancement, hors de toute session : demandée au
                // démarrage d'une aide, sa feuille système tombait par-dessus le mode crise ou le compte rendu (essai
                // iPad) — règle 11, rien n'interrompt une session. Le système ne la repose plus une fois répondue.
                // Une fois la réponse connue, les notifications d'une session reprise sont posées.
                .task { await Alarmes.demander(); Alarmes.reconcilier(bibliotheque) }
                // A2003 : l'autorisation des alarmes du système, au lancement aussi (jamais au démarrage d'une session),
                // dès qu'une aide porte un minuteur vital.
                .task {
                    if bibliotheque.aides.contains(where: { $0.minuteurs.contains(where: \.vital) }) { await AlarmesVitales.demander() }
                }
        }
        .onChange(of: phase) { _, p in
            horloge.phase(p, bibliotheque)
            if p != .inactive { Task { await synchroniser() } }   // au retour, et en partant : ce qui vient d'être écrit
        }
        #if os(macOS)
        .defaultSize(width: 1100, height: 760)
        #endif
    }
}
