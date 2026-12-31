import SwiftUI
#if canImport(UIKit)
import UIKit
import UIKit.UIGestureRecognizerSubclass
#else
import AppKit
#endif

/// UNE PLANCHE QU'ON DÉPLACE ET QU'ON AGRANDIT (A2042), la même pour la Page et le Schéma : le point sous les doigts y
/// reste, un double toucher approche ce qu'il vise puis rend la planche entière. Le défileur est celui du système
/// (`UIScrollView`, `NSScrollView`) : en SwiftUI, un pincer agrandissait depuis le coin et la lecture partait ailleurs.
///
/// La planche dit où sont ses parties (`reperes`, en points de la planche, échelle 1) : un toucher s'y résout ici, une
/// seule fois, parce qu'un toucher simple doit attendre de savoir s'il est double.
@Observable @MainActor
final class Planche {
    enum Cible: Hashable { case bloc(String), renvoi(de: String, rang: Int, vers: String), partie(Int) }

    /// L'échelle affichée, 1 = la taille du papier.
    private(set) var echelle: CGFloat = 1
    /// Le bloc où mène un renvoi se signale un instant.
    private(set) var eclat: String?

    @ObservationIgnored var reperes: [Cible: CGRect] = [:]
    @ObservationIgnored var toucher: ((String) -> Void)?
    /// L'échelle de lecture d'une partie de cette largeur.
    @ObservationIgnored var lecture: (_ largeur: CGFloat, _ vue: CGSize) -> CGFloat = { l, v in min(1.6, (v.width - 30) / min(l, 352)) }
    /// L'échelle qui montre toute la largeur (jamais plus que `ajusteMax`).
    @ObservationIgnored var ajusteMax: CGFloat = 9
    @ObservationIgnored var maximum: CGFloat = 3
    /// S'ouvre entière quand elle y tient presque : le bas d'un schéma restait derrière la barre de zoom (essai iPhone).
    @ObservationIgnored var entiereSiPossible = false
    fileprivate var ouvreEntiere: Bool { entiereSiPossible && minimum >= ajuste * 0.75 }
    /// Le bloc à montrer à l'ouverture (« mon bloc » en session).
    @ObservationIgnored var depart: String?
    @ObservationIgnored fileprivate(set) var taille: CGSize = .zero
    @ObservationIgnored fileprivate(set) var vue: CGSize = .zero
    @ObservationIgnored fileprivate var viser: ((_ z: CGFloat, _ point: CGPoint, _ ancre: CGPoint, _ anime: Bool) -> Void)?
    @ObservationIgnored private var extinction: Task<Void, Never>?

    static let margeBas: CGFloat = 84

    var ajuste: CGFloat { taille.width > 0 ? min(ajusteMax, max(0.05, (vue.width - 20) / taille.width)) : 1 }
    var minimum: CGFloat { taille.height > 0 ? min(ajuste, max(0.05, (vue.height - Self.margeBas - 16) / taille.height)) : 0.1 }

    fileprivate func noter(_ z: CGFloat) { if abs(z - echelle) > 0.0005 { echelle = z } }

    /// Agrandir ou réduire autour du milieu de l'écran.
    func multiplier(_ f: CGFloat) { zoomCentre(echelle * f) }
    private func zoomCentre(_ z: CGFloat) {
        guard let centre = centre?() else { return }
        viser?(borner(z), centre, CGPoint(x: vue.width / 2, y: vue.height / 2), true)
    }
    @ObservationIgnored fileprivate var centre: (() -> CGPoint)?

    /// Toute la largeur, sans quitter la hauteur où l'on est.
    func ajuster(anime: Bool = true) {
        let c = centre?() ?? .zero
        viser?(ajuste, CGPoint(x: 0, y: c.y), CGPoint(x: 10, y: vue.height / 2), anime)
    }

    /// Un bloc en haut à gauche, à la taille de lecture.
    func lire(_ id: String, anime: Bool = true) {
        guard let r = reperes[.bloc(id)] else { return }
        viser?(borner(lecture(r.width, vue)), CGPoint(x: r.minX, y: r.minY), CGPoint(x: 14, y: 30), anime)
    }

    /// Le bloc où mène un renvoi : à l'échelle où l'on est déjà, sauf si la planche est entière.
    func aller(_ id: String) {
        guard let r = reperes[.bloc(id)] else { return }
        let z = echelle < ajuste * 1.15 ? max(echelle, borner(lecture(r.width, vue))) : echelle
        let x = r.width * z > vue.width - 20 ? 14 : max(14, min(r.minX * z + 10, vue.width - r.width * z - 14))
        viser?(z, r.origin, CGPoint(x: x, y: 50), true)
        eclat = id
        extinction?.cancel()
        extinction = Task { [weak self] in
            try? await Task.sleep(for: .seconds(1.4))
            if !Task.isCancelled { self?.eclat = nil }
        }
    }

    func borner(_ z: CGFloat) -> CGFloat { min(maximum, max(minimum, z)) }

    /// Un renvoi d'abord, avec 44 pt pour le doigt ; sinon la plus petite partie sous le point.
    fileprivate func simple(_ p: CGPoint) {
        let renvois: [(String, CGFloat)] = reperes.compactMap { c, r in
            guard case let .renvoi(_, _, vers) = c else { return nil }
            let dx = max(0, (44 / echelle - r.width) / 2), dy = max(0, (44 / echelle - r.height) / 2)
            guard r.insetBy(dx: -dx, dy: -dy).contains(p) else { return nil }
            return (vers, abs(r.midY - p.y))
        }
        if let v = renvois.min(by: { $0.1 < $1.1 }) { aller(v.0); return }
        let blocs: [(String, CGFloat)] = reperes.compactMap { c, r in
            guard case let .bloc(id) = c, r.contains(p) else { return nil }
            return (id, r.width * r.height)
        }
        if let b = blocs.min(by: { $0.1 < $1.1 }) { toucher?(b.0) }
    }

    fileprivate func double(_ p: CGPoint, _ ecran: CGPoint) {
        if echelle > ajuste * 1.15 { viser?(ajuste, CGPoint(x: 0, y: p.y), CGPoint(x: 10, y: ecran.y), true); return }
        let sous = reperes.filter { c, r in
            if case .renvoi = c { return false }
            return r.contains(p)
        }
        guard let r = sous.values.min(by: { $0.width * $0.height < $1.width * $1.height }) else {
            viser?(borner(echelle * 2), p, ecran, true); return
        }
        let z = borner(lecture(r.width, vue))
        let large = r.width * z > vue.width
        viser?(z, CGPoint(x: large ? r.minX : r.midX, y: p.y), CGPoint(x: large ? 14 : vue.width / 2, y: ecran.y), true)
    }
}

/// La barre flottante : réduire, l'échelle (toucher ajuste à la largeur), agrandir, et « Mon bloc » en session.
struct BarrePlanche: View {
    let planche: Planche
    let monBloc: String?
    /// Couché, en colonne à droite : en bas, elle couvrait les réponses (essai iPhone, peu de hauteur).
    var colonne = false

    var body: some View {
        let pile = colonne ? AnyLayout(VStackLayout(spacing: 0)) : AnyLayout(HStackLayout(spacing: 0))
        pile {
            Button { planche.multiplier(1 / 1.3) } label: { Image(systemName: "minus").frame(width: 48, height: 48).contentShape(.rect) }
                .accessibilityLabel("Réduire")
            Button { planche.ajuster() } label: {
                Text("\(Int((planche.echelle * 100).rounded()))\u{00A0}%").font(.uiFixe(15, .semibold)).monospacedDigit()
                    .lineLimit(1).fixedSize()
                    .frame(minWidth: 58, minHeight: 48).contentShape(.rect)
            }
            .accessibilityLabel("Largeur")
            .accessibilityValue("\(Int((planche.echelle * 100).rounded())) %")
            .accessibilityHint("Ajuste à la largeur de l’écran")
            Button { planche.multiplier(1.3) } label: { Image(systemName: "plus").frame(width: 48, height: 48).contentShape(.rect) }
                .accessibilityLabel("Agrandir")
            if let monBloc {
                Button { planche.lire(monBloc) } label: {
                    Group {
                        if colonne { Image(systemName: "scope") } else { Text("Mon bloc").font(.uiFixe(15, .semibold)) }
                    }
                    .padding(.horizontal, colonne ? 0 : 12).frame(minWidth: 48, minHeight: 48).contentShape(.rect)
                }
                .foregroundStyle(Color.Contrat.act)
                .accessibilityLabel("Mon bloc")
            }
        }
        .font(.uiFixe(17, .semibold))
        .foregroundStyle(Color.Contrat.ink)
        .buttonStyle(.plain)
        .padding(.horizontal, 4)
        .glassEffect(.regular.interactive(), in: .capsule)
        .padding(colonne ? 8 : 12)
    }
}

/// La planche et sa barre, dans la page.
struct PlancheVue<Contenu: View>: View {
    let planche: Planche
    let monBloc: String?
    /// Ce dont dépend le dessin : la planche n'est remesurée que quand il change.
    let signature: AnyHashable
    @ViewBuilder let contenu: () -> Contenu

    var body: some View {
        GeometryReader { geo in
            let couche = geo.size.width > geo.size.height && geo.size.height < 500
            DefileurPlanche(planche: planche, signature: signature, contenu: contenu())
                .ignoresSafeArea(edges: .horizontal)
                .overlay(alignment: couche ? .trailing : .bottom) {
                    BarrePlanche(planche: planche, monBloc: monBloc, colonne: couche)
                }
        }
        .background(Color.Contrat.amb)
    }
}

#if canImport(UIKit)
/// Deux doigts sur la planche sont pour elle : tant qu'ils y sont, les gestes de déplacement des vues qui la portent (la
/// feuille de la vue d'ensemble, qu'un doigt vers le bas ferme) sont coupés. Aucun geste n'en attend un autre : l'attente
/// croisée du pincer et de la feuille les laissait tous deux sans effet sur iPad (essai du 31/12).
private final class DeuxDoigts: UIGestureRecognizer {
    private var coupes: [UIGestureRecognizer] = []

    override func canPrevent(_: UIGestureRecognizer) -> Bool { false }
    override func canBePrevented(by _: UIGestureRecognizer) -> Bool { false }

    override func touchesBegan(_: Set<UITouch>, with event: UIEvent) {
        guard coupes.isEmpty, let v = view, (event.touches(for: self)?.count ?? 0) >= 2 else { return }
        var parent = v.superview
        while let p = parent {
            for g in p.gestureRecognizers ?? [] where g is UIPanGestureRecognizer && !(g is UIScreenEdgePanGestureRecognizer) && g.isEnabled {
                g.isEnabled = false
                coupes.append(g)
            }
            parent = p.superview
        }
    }
    override func touchesEnded(_: Set<UITouch>, with event: UIEvent) { finir(event) }
    override func touchesCancelled(_: Set<UITouch>, with event: UIEvent) { finir(event) }
    private func finir(_ event: UIEvent) {
        let reste = event.touches(for: self)?.contains { $0.phase != .ended && $0.phase != .cancelled } ?? false
        if !reste { rendre(); state = .failed }
    }
    override func reset() { super.reset(); rendre() }
    private func rendre() { coupes.forEach { $0.isEnabled = true }; coupes = [] }
}

private struct DefileurPlanche<Contenu: View>: UIViewRepresentable {
    let planche: Planche
    let signature: AnyHashable
    let contenu: Contenu

    func makeCoordinator() -> Meneur { Meneur(planche) }

    func makeUIView(context: Context) -> Defileur {
        let v = Defileur(), m = context.coordinator
        let h = UIHostingController(rootView: AnyView(contenu.fixedSize()))
        h.view.backgroundColor = .clear
        h.safeAreaRegions = []
        m.hote = h; m.vue = v; m.signature = signature
        v.addSubview(h.view)
        v.delegate = m
        v.contentInsetAdjustmentBehavior = .never
        v.showsHorizontalScrollIndicator = false
        v.bouncesZoom = true
        v.backgroundColor = .clear
        v.accessibilityIdentifier = "planche"
        v.apresPose = { [weak m] in m?.poser() }
        let deux = UITapGestureRecognizer(target: m, action: #selector(Meneur.double(_:)))
        deux.numberOfTapsRequired = 2
        let un = UITapGestureRecognizer(target: m, action: #selector(Meneur.simple(_:)))
        un.require(toFail: deux)
        v.addGestureRecognizer(deux); v.addGestureRecognizer(un)
        let paire = DeuxDoigts(target: nil, action: nil)
        paire.cancelsTouchesInView = false
        paire.delaysTouchesEnded = false
        v.addGestureRecognizer(paire)
        m.brancher()
        m.mesurer()
        return v
    }

    func updateUIView(_ v: Defileur, context: Context) {
        let m = context.coordinator
        guard m.signature != signature else { return }
        m.signature = signature
        m.hote?.rootView = AnyView(contenu.fixedSize())
        m.mesurer()
    }

    final class Defileur: UIScrollView {
        var apresPose: (() -> Void)?
        override func layoutSubviews() { super.layoutSubviews(); apresPose?() }
    }

    @MainActor final class Meneur: NSObject, UIScrollViewDelegate {
        let planche: Planche
        var hote: UIHostingController<AnyView>?
        weak var vue: Defileur?
        var signature: AnyHashable?
        private var posee: CGSize = .zero

        init(_ p: Planche) { planche = p }

        func brancher() {
            planche.viser = { [weak self] z, p, a, anime in self?.viser(z, p, a, anime) }
            planche.centre = { [weak self] in
                guard let self, let v = self.vue, let h = self.hote?.view else { return .zero }
                return v.convert(CGPoint(x: v.bounds.midX, y: v.bounds.midY), to: h)
            }
        }

        func mesurer() {
            guard let v = vue, let h = hote else { return }
            let t = h.sizeThatFits(in: CGSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude))
            guard t.width > 0, t.height > 0 else { return }
            planche.taille = t
            let z = v.zoomScale
            h.view.bounds = CGRect(origin: .zero, size: t)
            h.view.center = CGPoint(x: t.width * z / 2, y: t.height * z / 2)
            v.contentSize = CGSize(width: t.width * z, height: t.height * z)
            bornes()
            marges()
        }

        private func bornes() {
            guard let v = vue, planche.vue.width > 0 else { return }
            v.minimumZoomScale = planche.minimum
            v.maximumZoomScale = planche.maximum
        }

        /// La première pose ouvre sur mon bloc, ou sur toute la largeur ; ensuite, un écran tourné garde la planche
        /// entière si elle l'était.
        func poser() {
            guard let v = vue, v.bounds.width > 0, v.bounds.size != posee else { return }
            let premiere = posee == .zero
            // Jamais pendant un pincer : l'ajustement reprendrait la main sous les doigts.
            let entiere = abs(planche.echelle - planche.ajuste) < 0.01 && !v.isZooming
            posee = v.bounds.size
            planche.vue = v.bounds.size
            bornes()
            if premiere {
                hote?.view.layoutIfNeeded()   // les repères sont notés par la mise en page
                planche.viser?(planche.ouvreEntiere ? planche.minimum : planche.ajuste, .zero, CGPoint(x: 10, y: 12), false)
                if !planche.ouvreEntiere, let d = planche.depart { planche.lire(d, anime: false) }
            } else if entiere { planche.ajuster(anime: false) } else { marges() }
        }

        /// Plus petite que l'écran, la planche est au milieu ; la barre flottante garde sa place en bas.
        private func marges() {
            guard let v = vue else { return }
            let t = v.contentSize, b = v.bounds.size
            let x = max(10, (b.width - t.width) / 2)
            let y = max(12, (b.height - Planche.margeBas - t.height) / 2)
            v.contentInset = UIEdgeInsets(top: y, left: x, bottom: Planche.margeBas, right: x)
        }

        /// Le point `p` de la planche posé au point `a` de l'écran, à l'échelle `z`.
        private func viser(_ z: CGFloat, _ p: CGPoint, _ a: CGPoint, _ anime: Bool) {
            guard let v = vue else { return }
            let faire = {
                v.zoomScale = z
                self.marges()
                let i = v.contentInset, t = v.contentSize, b = v.bounds.size
                let x = min(max(p.x * z - a.x, -i.left), max(-i.left, t.width + i.right - b.width))
                let y = min(max(p.y * z - a.y, -i.top), max(-i.top, t.height + i.bottom - b.height))
                v.contentOffset = CGPoint(x: x, y: y)
            }
            if anime && !UIAccessibility.isReduceMotionEnabled {
                UIView.animate(withDuration: 0.3, delay: 0, options: [.curveEaseOut, .allowUserInteraction], animations: faire) { _ in self.nettete() }
            } else { faire(); nettete() }
        }

        /// Le texte est redessiné à l'échelle où on le lit, geste fini. Bornée : une planche entière à 9 points par
        /// point tiendrait des centaines de mégaoctets.
        private func nettete() {
            guard let v = vue, let h = hote else { return }
            let e = v.traitCollection.displayScale
            h.view.traitOverrides.displayScale = min(6, e * max(1, v.zoomScale.rounded(.up)))
        }

        func viewForZooming(in _: UIScrollView) -> UIView? { hote?.view }
        func scrollViewDidZoom(_ v: UIScrollView) { marges(); planche.noter(v.zoomScale) }
        func scrollViewDidEndZooming(_: UIScrollView, with _: UIView?, atScale _: CGFloat) { nettete() }

        @objc func simple(_ g: UITapGestureRecognizer) { planche.simple(g.location(in: hote?.view)) }
        @objc func double(_ g: UITapGestureRecognizer) {
            guard let v = vue else { return }
            let p = g.location(in: v)
            planche.double(g.location(in: hote?.view), CGPoint(x: p.x - v.bounds.minX, y: p.y - v.bounds.minY))
        }
    }
}
#else
private struct DefileurPlanche<Contenu: View>: NSViewRepresentable {
    let planche: Planche
    let signature: AnyHashable
    let contenu: Contenu

    func makeCoordinator() -> Meneur { Meneur(planche) }

    func makeNSView(context: Context) -> NSScrollView {
        let v = Defileur(), m = context.coordinator
        let h = Hote(rootView: AnyView(contenu.fixedSize()))
        v.contentView = Centre()
        v.documentView = h
        v.allowsMagnification = true
        v.hasVerticalScroller = true
        v.hasHorizontalScroller = true
        v.drawsBackground = false
        m.hote = h; m.vue = v; m.signature = signature
        v.apresPose = { [weak m] in m?.poser() }
        let deux = NSClickGestureRecognizer(target: m, action: #selector(Meneur.double(_:)))
        deux.numberOfClicksRequired = 2
        let un = NSClickGestureRecognizer(target: m, action: #selector(Meneur.simple(_:)))
        un.delegate = m
        h.addGestureRecognizer(deux); h.addGestureRecognizer(un)
        m.deux = deux
        NotificationCenter.default.addObserver(m, selector: #selector(Meneur.agrandi(_:)), name: NSScrollView.didEndLiveMagnifyNotification, object: v)
        m.brancher()
        m.mesurer()
        return v
    }

    func updateNSView(_ v: NSScrollView, context: Context) {
        let m = context.coordinator
        guard m.signature != signature else { return }
        m.signature = signature
        m.hote?.rootView = AnyView(contenu.fixedSize())
        m.mesurer()
    }

    typealias Hote = NSHostingView<AnyView>

    final class Defileur: NSScrollView {
        var apresPose: (() -> Void)?
        override func layout() { super.layout(); apresPose?() }
    }

    /// Une planche plus petite que la fenêtre reste au milieu.
    final class Centre: NSClipView {
        override func constrainBoundsRect(_ propose: NSRect) -> NSRect {
            var r = super.constrainBoundsRect(propose)
            guard let d = documentView else { return r }
            if d.frame.width < r.width { r.origin.x = (d.frame.width - r.width) / 2 }
            if d.frame.height < r.height { r.origin.y = (d.frame.height - r.height) / 2 }
            return r
        }
    }

    @MainActor final class Meneur: NSObject, NSGestureRecognizerDelegate {
        let planche: Planche
        var hote: Hote?
        weak var vue: Defileur?
        weak var deux: NSGestureRecognizer?
        var signature: AnyHashable?
        private var posee: CGSize = .zero

        init(_ p: Planche) { planche = p }

        func brancher() {
            planche.viser = { [weak self] z, p, a, anime in self?.viser(z, p, a, anime) }
            planche.centre = { [weak self] in
                guard let r = self?.vue?.contentView.documentVisibleRect else { return .zero }
                return CGPoint(x: r.midX, y: r.midY)
            }
        }

        func mesurer() {
            guard let h = hote else { return }
            let t = h.fittingSize
            guard t.width > 0 else { return }
            h.setFrameSize(t)
            planche.taille = t
            bornes()
        }

        private func bornes() {
            guard let v = vue, planche.vue.width > 0 else { return }
            v.minMagnification = planche.minimum
            v.maxMagnification = planche.maximum
        }

        func poser() {
            guard let v = vue, v.frame.width > 0, v.frame.size != posee else { return }
            let premiere = posee == .zero, entiere = abs(planche.echelle - planche.ajuste) < 0.01
            posee = v.frame.size
            planche.vue = posee
            bornes()
            if premiere {
                hote?.layoutSubtreeIfNeeded()
                viser(planche.ouvreEntiere ? planche.minimum : planche.ajuste, .zero, CGPoint(x: 10, y: 12), false)
                if !planche.ouvreEntiere, let d = planche.depart { planche.lire(d, anime: false) }
            } else if entiere { planche.ajuster(anime: false) }
        }

        private func viser(_ z: CGFloat, _ p: CGPoint, _ a: CGPoint, _ anime: Bool) {
            guard let v = vue else { return }
            let coin = CGPoint(x: p.x - a.x / z, y: p.y - a.y / z)
            v.magnification = z
            let r = v.contentView.constrainBoundsRect(NSRect(origin: coin, size: v.contentView.bounds.size))
            v.contentView.scroll(to: r.origin)
            v.reflectScrolledClipView(v.contentView)
            planche.noter(z)
        }

        @objc func agrandi(_: Notification) { if let v = vue { planche.noter(v.magnification) } }
        @objc func simple(_ g: NSClickGestureRecognizer) { if let h = hote { planche.simple(g.location(in: h)) } }
        @objc func double(_ g: NSClickGestureRecognizer) {
            guard let v = vue, let h = hote else { return }
            let r = v.contentView.documentVisibleRect, p = g.location(in: h)
            planche.double(p, CGPoint(x: (p.x - r.minX) * v.magnification, y: (p.y - r.minY) * v.magnification))
        }
        func gestureRecognizer(_: NSGestureRecognizer, shouldRequireFailureOf autre: NSGestureRecognizer) -> Bool { autre === deux }
    }
}
#endif
