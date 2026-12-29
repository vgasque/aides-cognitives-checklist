import SwiftUI
import AidesModele
import AidesBibliotheque

/// Où mène un lien d'application (A464, A586) : la PWA pose l'état AVANT le rendu (on arrive sur la liste déjà filtrée,
/// jamais sur l'accueil puis la liste) ; ici, l'aiguillage tient le chemin de l'accueil et les demandes que les lieux
/// lisent. Jamais par-dessus une session à l'écran (règle 11) : la session le dit en apparaissant (`enSession`).
@MainActor @Observable
final class Aiguillage {
    var accueil = NavigationPath()
    var creer = false
    var collection: String?
    var rejoindre: String?
    var refus: String?
    /// ⌘F (menus du Mac et de l'iPad) : chaque demande met le champ de recherche de l'accueil au clavier.
    var chercher = 0
    /// Le nombre d'écrans de session ouverts (un lien attend qu'on en sorte : il n'est pas suivi).
    var enSession = 0
}

/// La destination « Sessions » de l'accueil (`#sessions`).
struct CibleSessions: Hashable {}
