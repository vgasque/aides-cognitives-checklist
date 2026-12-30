import SwiftUI
import AidesBibliotheque

/// `onDisappear` à la vraie fermeture seulement. Sur iOS, une vue recouverte par un `fullScreenCover` reçoit
/// `onDisappear` — ce qui coupait, en ouvrant la Conduite ou un document, ce qui devait vivre jusqu'à la fin (le
/// métronome, l'écran allumé, l'essai). Ici, une seule fois : quand la vue quitte l'arbre (`dismantleUIViewController`
/// — remplacée par le compte rendu, ou fermée ; jamais sous un plein écran), ou après la disparition d'un contrôleur
/// ancêtre réellement fermé ou retiré de sa pile (`viewDidDisappear` : une fermeture annulée ne compte pas). Mac :
/// `onDisappear`.
extension View {
    func aLaFermeture(_ action: @escaping () -> Void) -> some View {
        #if os(iOS)
        background { FinDeVie(action: action).frame(width: 0, height: 0) }
        #else
        onDisappear(perform: action)
        #endif
    }
}

#if os(iOS)
struct FinDeVie: UIViewControllerRepresentable {
    let action: () -> Void
    func makeUIViewController(context: Context) -> Temoin { Temoin(action: action) }
    func updateUIViewController(_ vc: Temoin, context: Context) { vc.action = action }
    static func dismantleUIViewController(_ vc: Temoin, coordinator: ()) { vc.finir() }
    final class Temoin: UIViewController {
        var action: () -> Void
        private var fait = false
        init(action: @escaping () -> Void) { self.action = action; super.init(nibName: nil, bundle: nil) }
        required init?(coder: NSCoder) { fatalError() }
        func finir() { guard !fait else { return }; fait = true; action() }
        override func viewWillDisappear(_ animated: Bool) {
            super.viewWillDisappear(animated)
            var c: UIViewController? = self
            fermeture = false
            while let v = c { if v.isBeingDismissed || v.isMovingFromParent { fermeture = true; break }; c = v.parent }
        }
        private var fermeture = false
        override func viewDidDisappear(_ animated: Bool) {
            super.viewDidDisappear(animated)
            if fermeture { finir() }
        }
        override func viewWillAppear(_ animated: Bool) { super.viewWillAppear(animated); fermeture = false }
    }
}
#endif

/// Le témoin lu par l'essai (lancé avec `-temoins`) : le métronome bat-il, combien de sessions à l'écran.
struct TemoinsEssai: ViewModifier {
    @Environment(Aiguillage.self) private var aig: Aiguillage?
    static let actif = ProcessInfo.processInfo.arguments.contains("-temoins")
    func body(content: Content) -> some View {
        if Self.actif {
            content.overlay(alignment: .topLeading) {
                TimelineView(.periodic(from: .now, by: 0.5)) { _ in
                    Text("témoin")
                        .accessibilityIdentifier("temoinSession")
                        .accessibilityValue("métronome \(Son.partage.metronome == nil ? "arrêté" : "en marche")\u{00A0}· sessions \(aig?.enSession ?? -1)")
                }
                .font(.system(size: 2)).opacity(0.02).frame(width: 2, height: 2).allowsHitTesting(false)
            }
        } else { content }
    }
}
