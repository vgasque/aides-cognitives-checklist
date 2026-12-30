import SwiftUI

/// Les menus du Mac et de l'iPad (barre des menus, et la liste des raccourcis qu'affiche ⌘ maintenu sur un clavier
/// d'iPad) : les gestes de la PWA qui ont une adresse (`LienApp`, A586) prennent une commande et un raccourci.
/// Une commande ne fait qu'aiguiller, comme un lien : elle n'écrit rien. JAMAIS PENDANT UNE SESSION À L'ÉCRAN
/// (règle 11) : la fenêtre publie `enSession`, et toutes les commandes se grisent — un ⌘2 ne doit pas emporter le mode
/// crise. La fenêtre au premier plan publie ses ordres (`focusedSceneValue`) ; sans fenêtre, tout est grisé.
struct OrdresFenetre {
    enum Lieu { case accueil, bibliotheque, suivi, moi }
    var enSession: Bool
    var aller: (Lieu) -> Void
    var chercher: () -> Void
    var creer: () -> Void
    var sessions: () -> Void
    var rejoindre: () -> Void
}

private struct CleOrdres: FocusedValueKey { typealias Value = OrdresFenetre }

extension FocusedValues {
    var ordresFenetre: OrdresFenetre? {
        get { self[CleOrdres.self] }
        set { self[CleOrdres.self] = newValue }
    }
}

struct CommandesApp: Commands {
    /// La touche de « Rechercher » (A2023) : ⌘F au Mac, ⇧⌘F à l'iPhone et à l'iPad.
    #if os(macOS)
    static let toucheChercher: EventModifiers = .command
    #else
    static let toucheChercher: EventModifiers = [.command, .shift]
    #endif

    @FocusedValue(\.ordresFenetre) private var ordres

    private var libre: Bool { ordres.map { !$0.enSession } ?? false }

    var body: some Commands {
        // « Nouvelle fenêtre » remplacé : une seule fenêtre, donc un seul écran de session par aide et une seule
        // horloge qui sonne (deux fenêtres auraient pu montrer la même session et doubler ses gestes).
        CommandGroup(replacing: .newItem) {
            Button("Créer une aide ou un protocole…") { ordres?.creer() }
                .keyboardShortcut("n", modifiers: .command)
                .disabled(!libre)
            Button("Rejoindre une session…") { ordres?.rejoindre() }
                .keyboardShortcut("j", modifiers: .command)
                .disabled(!libre)
        }
        // « Réglages… » (⌘,) mène à Moi, où vivent l'affichage, les alarmes et le compte : pas de seconde fenêtre.
        // Sur le Mac seulement : sur l'iPad, ⌘, appartient au système, qui ouvre parfois l'app Réglages à la place
        // (essai sur iPad Pro, rouge une fois sur deux) — ⌘4 y mène à Moi.
        #if os(macOS)
        CommandGroup(replacing: .appSettings) {
            Button("Réglages…") { ordres?.aller(.moi) }
                .keyboardShortcut(",", modifiers: .command)
                .disabled(!libre)
        }
        #endif
        // ⌘F au Mac ; ⇧⌘F à l'iPhone et à l'iPad, où ⌘F est la commande « Rechercher » du système (en double, la nôtre
        // n'agissait pas ; reçue par un délégué, rien non plus), et ⌥⌘F « Rechercher et remplacer », du même menu.
        CommandGroup(after: .textEditing) {
            Button("Rechercher") { ordres?.chercher() }
                .keyboardShortcut("f", modifiers: Self.toucheChercher)
                .disabled(!libre)
        }
        CommandMenu("Aller") {
            Button("Accueil") { ordres?.aller(.accueil) }.keyboardShortcut("1", modifiers: .command).disabled(!libre)
            Button("Bibliothèque") { ordres?.aller(.bibliotheque) }.keyboardShortcut("2", modifiers: .command).disabled(!libre)
            Button("Suivi") { ordres?.aller(.suivi) }.keyboardShortcut("3", modifiers: .command).disabled(!libre)
            Button("Moi") { ordres?.aller(.moi) }.keyboardShortcut("4", modifiers: .command).disabled(!libre)
            Divider()
            Button("Sessions passées") { ordres?.sessions() }.keyboardShortcut("5", modifiers: .command).disabled(!libre)
        }
    }
}
