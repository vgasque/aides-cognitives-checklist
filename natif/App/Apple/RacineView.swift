import SwiftUI
import AidesModele
import AidesBibliotheque

/// Les lieux de l'app, comme la PWA (A985) : Accueil, Bibliothèque, Moi, et la recherche.
/// `sidebarAdaptable` : une barre d'onglets sur iPhone, une barre latérale sur iPad et Mac —
/// c'est le système qui décide (design natif). Le Suivi arrive avec la synchro (lot 8).
struct RacineView: View {
    @State private var onglet: Onglet = .accueil

    enum Onglet: Hashable { case accueil, bibliotheque, moi, recherche }

    var body: some View {
        TabView(selection: $onglet) {
            Tab("Accueil", systemImage: "house", value: .accueil) { AccueilView() }
            Tab("Bibliothèque", systemImage: "books.vertical", value: .bibliotheque) { BibliothequeView() }
            Tab("Moi", systemImage: "person.crop.circle", value: .moi) { MoiView() }
            Tab(value: .recherche, role: .search) { RechercheView() }
        }
        .tabViewStyle(.sidebarAdaptable)
    }
}

/// Le détail d'un élément, à droite (iPad, Mac) ou poussé (iPhone).
struct DetailElement: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    let id: String?

    var body: some View {
        switch bibliotheque.element(id) {
        case .aide(let a)?:
            AideView(aide: a).id(a.id).onAppear { bibliotheque.ouvert(a.id) }
        case .protocole(let p)?:
            ProtocoleView(protocole: p).id(p.id).onAppear { bibliotheque.ouvert(p.id) }
        case nil:
            ContentUnavailableView("Choisissez une aide ou un protocole", systemImage: "cross.case",
                                   description: Text("Il s'ouvre ici."))
        }
    }
}
