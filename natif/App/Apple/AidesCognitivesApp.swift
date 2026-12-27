import SwiftUI
import AidesBibliotheque

@main
struct AidesCognitivesApp: App {
    @State private var bibliotheque = Bibliotheque()
    @State private var horloge = Horloge()
    @Environment(\.scenePhase) private var phase

    var body: some Scene {
        WindowGroup {
            RacineView()
                .environment(bibliotheque)
                .environment(horloge)
                // Une seule horloge pour toutes les sessions vives : elle sonne où que l'on soit dans l'app.
                .task { horloge.lancer(bibliotheque) }
        }
        .onChange(of: phase) { _, p in horloge.phase(p, bibliotheque) }
        #if os(macOS)
        .defaultSize(width: 1100, height: 760)
        #endif
    }
}
