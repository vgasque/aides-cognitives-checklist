#if os(iOS)
import UIKit

/// Le délégué de l'app sur l'iPhone et l'iPad, pour une seule chose : la barre des menus du clavier. Le menu Édition du
/// système porte déjà « Rechercher » (⌘F, `find:`) ; la commande de l'app (`CommandesApp`), qui revient à l'accueil et met
/// son champ au clavier, tombait en double et n'agissait pas (journal d'iOS : « duplicate modifierFlags: command,
/// input: F », essai iPhone du 29/12/2026). Le menu « Rechercher » du système est donc retiré : ⌘F est celui de l'app,
/// et, sous le lecteur PDF où les menus sont grisés, celui de son champ « Chercher dans le document ».
final class DelegueApp: UIResponder, UIApplicationDelegate {
    override func buildMenu(with builder: any UIMenuBuilder) {
        super.buildMenu(with: builder)
        guard builder.system == .main else { return }
        builder.remove(menu: .find)
    }
}
#endif
