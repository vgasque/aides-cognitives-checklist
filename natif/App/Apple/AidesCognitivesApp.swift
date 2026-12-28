import SwiftUI
import AidesBibliotheque

@main
struct AidesCognitivesApp: App {
    @State private var bibliotheque = Bibliotheque()
    @State private var horloge = Horloge()
    @Environment(\.scenePhase) private var phase

    /// Direction A (A1535) : les polices de la PWA, chargées avant le premier écran.
    init() { Theme.enregistrerPolices() }

    var body: some Scene {
        WindowGroup {
            RacineView()
                .environment(bibliotheque)
                .environment(horloge)
                .tint(Color.Contrat.act)
                // Direction A : tout texte sans police dite est en Manrope (le corps des rangées, des listes, des menus
                // de l'app) — sans ceci, ce qui n'avait pas de `.font(.ui…)` restait en SF.
                .font(.ui(Mesure.tItem, .medium))
                // Une seule horloge pour toutes les sessions vives : elle sonne où que l'on soit dans l'app.
                .task { horloge.lancer(bibliotheque) }
                // L'autorisation des notifications se demande au lancement, hors de toute session : demandée au
                // démarrage d'une aide, sa feuille système tombait par-dessus le mode crise ou le compte rendu (essai
                // iPad) — règle 11, rien n'interrompt une session. Le système ne la repose plus une fois répondue.
                // Une fois la réponse connue, les notifications d'une session reprise sont posées.
                .task { await Alarmes.demander(); Alarmes.reconcilier(bibliotheque) }
                // A1546 : l'autorisation des alarmes du système, au lancement aussi (jamais au démarrage d'une session),
                // dès qu'une aide porte un minuteur vital.
                .task {
                    if bibliotheque.aides.contains(where: { $0.minuteurs.contains(where: \.vital) }) { await AlarmesVitales.demander() }
                }
        }
        .onChange(of: phase) { _, p in horloge.phase(p, bibliotheque) }
        #if os(macOS)
        .defaultSize(width: 1100, height: 760)
        #endif
    }
}
