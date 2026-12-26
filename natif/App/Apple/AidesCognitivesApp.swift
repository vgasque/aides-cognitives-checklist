import SwiftUI
import AidesBibliotheque

@main
struct AidesCognitivesApp: App {
    @State private var bibliotheque = Bibliotheque()

    var body: some Scene {
        WindowGroup {
            RacineView()
                .environment(bibliotheque)
        }
        #if os(macOS)
        .defaultSize(width: 1100, height: 760)
        #endif
    }
}
