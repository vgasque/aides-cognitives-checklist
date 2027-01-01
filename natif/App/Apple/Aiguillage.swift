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
    /// `#bibliotheque=<id>` (U19) : la Bibliothèque s'ouvre sur cette bibliothèque, comme la collection ci-dessus.
    var bibliothequeOuverte: String?
    var rejoindre: String?
    /// Chaque lien reçu pendant que « Rejoindre une session » est ouverte la refait, son code dans le champ.
    var rejoindreTour = 0
    /// Un lien d'invitation reçu pendant que la fenêtre est prise (session, éditeur, feuille) attend qu'elle se libère, au plus
    /// la vie du code (A2122) : le système a déjà ouvert l'app à la place de la PWA, l'ignorer perdrait l'invitation.
    @ObservationIgnored private var lienGarde: (code: String, recu: Date)?

    func garderLien(_ code: String) { lienGarde = (code, .now) }
    func ouvrirLienGarde() {
        guard let l = lienGarde else { return }
        lienGarde = nil
        if Date.now.timeIntervalSince(l.recu) < 120 { rejoindre = l.code }
    }
    var refus: String?
    /// « Rechercher » (⌘F au Mac, ⇧⌘F à l'iPhone et à l'iPad) : chaque demande ouvre la recherche, le champ au clavier.
    var chercher = 0
    /// La dernière demande prise par le champ : il la prend en apparaissant aussi (l'accueil peut naître de la bascule
    /// d'onglet, après la demande — un `onChange` ne la voyait jamais, et le champ restait sans clavier).
    var chercherPris = 0
    /// Le nombre de présentations (éditeur, PDF, « Tout voir », feuille) qui couvrent la fenêtre : les menus s'y grisent,
    /// car ils vident le chemin de l'accueil, ce qui fermerait l'éditeur en pleine frappe (relecture de d94f9e6).
    var couvert = 0
    /// Un écran couvre la page : ce qui est dessous ne change pas de structure, il l'emporterait (A2142).
    var pris: Bool { couvert > 0 || enSession > 0 }
    /// Les pages à l'écran qui prennent la place des onglets (`PageSansOnglets`).
    var sansOnglets = 0
    /// La bibliothèque partagée ouverte dans l'onglet Bibliothèques, et celle que la recherche montre d'abord (A934).
    var bibliothequeVue: String?
    var contexteRecherche: String?
    /// Un lieu demandé par une page (l'accueil d'un iPad mène au Suivi, à une collection) : la racine y va.
    var lieu: RacineView.Onglet?
    /// Le nombre d'écrans de session ouverts (un lien attend qu'on en sorte : il n'est pas suivi).
    var enSession = 0
    /// « Reprendre » d'une rangée de session de l'accueil : la session s'ouvre depuis la racine, par le chemin de la bande
    /// des alarmes — une présentation posée sur la rangée partait avec elle quand la session se terminait.
    var reprendreSession: String?
    /// Le PDF qu'on lisait quand le système a fermé l'app (A2145) : l'accueil le présente.
    var pdfARouvrir: DocOuvert?
}

/// La destination « Sessions » de l'accueil (`#sessions`).
struct CibleSessions: Hashable {}

/// Posé à la racine de ce qui couvre la fenêtre (éditeur, PDF, feuille) : compté par l'aiguillage tant qu'il est à
/// l'écran. Une feuille ouverte depuis une présentation déjà comptée n'a pas besoin de lui. Rendu à la vraie fermeture
/// (A2142) : sous un second plein écran (« Essayer » depuis l'éditeur), `onDisappear` disait la fenêtre libre.
struct CouvreLaFenetre: ViewModifier {
    @Environment(Aiguillage.self) private var aig: Aiguillage?
    @State private var compte = false
    func body(content: Content) -> some View {
        content
            .onAppear { if !compte, let aig { compte = true; aig.couvert += 1 } }
            .aLaFermeture { if compte, let aig { compte = false; aig.couvert = max(0, aig.couvert - 1) } }
    }
}

extension View {
    func couvreLaFenetre() -> some View { modifier(CouvreLaFenetre()) }
}
