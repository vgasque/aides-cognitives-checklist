#if os(iOS)
import UIKit

/// Le délégué de l'app sur l'iPhone et l'iPad, pour une seule chose : ⌘F. Le menu Édition du système porte déjà
/// « Rechercher » (⌘F, action `find:`), et le retirer n'y faisait rien : une commande de l'app sur la même touche tombait en
/// double et n'agissait jamais (journal d'iOS : « duplicate modifierFlags: command, input: F », essais iPad du
/// 29/12/2026). On reçoit donc la commande du système, au bout de la chaîne de réponse :
/// - sous le lecteur PDF, elle met « Chercher dans le document » au clavier (`chercherIci`, posé par le lecteur) ;
/// - ailleurs, elle revient à l'accueil et met son champ au clavier — jamais pendant une session ni sous une feuille
///   (règle 11, `couvert`) : `canPerformAction` répond alors non, et le menu se grise.
final class DelegueApp: UIResponder, UIApplicationDelegate {
    /// L'aiguillage de la fenêtre (posé par `RacineView`) : la demande passe par lui, qui la refait vérifier.
    @MainActor static weak var aiguillage: Aiguillage?
    /// Posé par le lecteur PDF tant qu'il est à l'écran.
    @MainActor static var chercherIci: (() -> Void)?

    @MainActor private var libre: Bool {
        guard let a = Self.aiguillage else { return false }
        return a.enSession == 0 && a.couvert == 0
    }

    override func canPerformAction(_ action: Selector, withSender sender: Any?) -> Bool {
        if action == #selector(UIResponder.find(_:)) { return Self.chercherIci != nil || libre }
        return super.canPerformAction(action, withSender: sender)
    }

    override func find(_ sender: Any?) {
        if let ici = Self.chercherIci { ici(); return }
        guard libre else { return }
        Self.aiguillage?.chercherDemande += 1
    }
}
#endif
