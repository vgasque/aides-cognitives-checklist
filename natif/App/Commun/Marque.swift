import SwiftUI
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

// Ce que l'app, son activité en direct et l'Apple Watch dessinent ensemble (A2060) : la couleur qui suit le thème et la
// marque. Sorti de `Theme.swift`, sans rien y changer ; les valeurs restent dans `Theme+Contrat.swift`, compilé lui aussi
// dans les trois cibles.

/// Une couleur en composantes (0…1), alpha compris.
struct RVB: Sendable {
    let r, g, b, a: Double
    init(_ r: Double, _ g: Double, _ b: Double, _ a: Double) { self.r = r; self.g = g; self.b = b; self.a = a }
}

extension Color {
    /// Une couleur qui suit le thème du système : `clair` le jour, `sombre` la nuit (`html[data-theme="dark"]`).
    static func contrat(clair: RVB, sombre: RVB) -> Color {
        #if os(watchOS)
        return Color(red: sombre.r, green: sombre.g, blue: sombre.b, opacity: sombre.a)   // la montre est toujours sombre
        #elseif canImport(UIKit)
        return Color(uiColor: UIColor { t in
            let c = t.userInterfaceStyle == .dark ? sombre : clair
            return UIColor(red: c.r, green: c.g, blue: c.b, alpha: c.a)
        })
        #elseif canImport(AppKit)
        return Color(nsColor: NSColor(name: nil) { ap in
            let c = ap.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? sombre : clair
            return NSColor(srgbRed: c.r, green: c.g, blue: c.b, alpha: c.a)
        })
        #else
        return Color(red: clair.r, green: clair.g, blue: clair.b, opacity: clair.a)
        #endif
    }
}

/// LA MARQUE (A2037) : un chronomètre ouvert, traversé par une coche. Elle ne décore rien : l'anneau SE VIDE avec le temps
/// d'un cycle dans le bandeau de session, la coche est celle d'une étape faite. Bouts droits, jointures en biseau.
/// Les points sont ceux du logo (cadre 1024, vue utile 276-780).
enum Marque {
    static func pt(_ x: CGFloat, _ y: CGFloat, _ r: CGRect) -> CGPoint {
        let k = Swift.min(r.width, r.height) / 504
        return CGPoint(x: r.midX + (x - 528) * k, y: r.midY + (y - 488) * k)
    }
}

/// L'anneau ouvert de 300°, de trois heures à une heure dans le sens des aiguilles ; `part` : ce qu'il en reste.
struct AnneauMarque: Shape {
    var part: Double = 1
    var animatableData: Double { get { part } set { part = newValue } }
    func path(in r: CGRect) -> Path {
        Path { p in
            p.addArc(center: Marque.pt(512, 512, r), radius: 208 * Swift.min(r.width, r.height) / 504,
                     startAngle: .degrees(0), endAngle: .degrees(300 * Swift.max(0, Swift.min(1, part))), clockwise: false)
        }
    }
}

/// Le poussoir du chronomètre, en haut à gauche.
struct PoussoirMarque: Shape {
    /// L'épaisseur (dans le cadre du logo) d'un anneau qui se vide : le poussoir se pose alors sur son bord extérieur et
    /// reste net au-dessus de la partie vidée. 0 : le logo, d'un seul tenant.
    var trait: CGFloat = 0
    func path(in r: CGRect) -> Path {
        let rayon = trait > 0 ? 207 + trait / 2 : 208
        // Le côté droit descend de (490, 236) vers (517,49, 304,07), jusqu'à l'anneau.
        let (dx, dy): (CGFloat, CGFloat) = (27.49, 68.07), (fx, fy): (CGFloat, CGFloat) = (-22, -276)
        let a = dx * dx + dy * dy, b = fx * dx + fy * dy, c = fx * fx + fy * fy - rayon * rayon
        let u = (-b - (b * b - a * c).squareRoot()) / a
        let bas = CGPoint(x: 490 + dx * u, y: 236 + dy * u)
        let gauche = CGPoint(x: 368, y: 512 - (rayon * rayon - 144 * 144).squareRoot())
        func angle(_ q: CGPoint) -> Angle { .radians(atan2(q.y - 512, q.x - 512)) }
        return Path { p in
            p.move(to: Marque.pt(368, 236, r))
            p.addLine(to: Marque.pt(490, 236, r))
            p.addLine(to: Marque.pt(bas.x, bas.y, r))
            p.addArc(center: Marque.pt(512, 512, r), radius: rayon * Swift.min(r.width, r.height) / 504,
                     startAngle: angle(bas), endAngle: angle(gauche), clockwise: true)
            p.closeSubpath()
        }
    }
}

/// La coche du logo.
struct CocheMarque: Shape {
    func path(in r: CGRect) -> Path {
        Path { p in
            p.move(to: Marque.pt(372, 528, r)); p.addLine(to: Marque.pt(482, 608, r)); p.addLine(to: Marque.pt(752, 322, r))
        }
    }
}

/// Le logo entier, à l'encre du texte. `trace` : il se dessine une fois (compte rendu) — l'anneau, puis la coche.
struct LogoMarque: View {
    var taille: CGFloat = 32
    var trace = false
    @Environment(\.accessibilityReduceMotion) private var calme
    @State private var anneau = 1.0
    @State private var coche = 1.0

    var body: some View {
        let trait = StrokeStyle(lineWidth: 42 * taille / 504, lineCap: .butt, lineJoin: .bevel)
        ZStack {
            AnneauMarque(part: anneau).stroke(style: trait)
            CocheMarque().trim(from: 0, to: coche).stroke(style: trait)
            PoussoirMarque()
        }
        .frame(width: taille, height: taille)
        .accessibilityHidden(true)
        .onAppear {
            guard trace && !calme else { return }
            var t = Transaction(); t.disablesAnimations = true
            withTransaction(t) { anneau = 0; coche = 0 }
            withAnimation(.timingCurve(0.3, 0, 0.2, 1, duration: 0.5)) { anneau = 1 }
            withAnimation(.timingCurve(0.3, 0, 0.2, 1, duration: 0.3).delay(0.42)) { coche = 1 }
        }
    }
}

/// L'anneau d'une session, dans son bandeau : plein sans minuteur, il se vide avec le temps qui reste, et redevient plein
/// et ambre à l'échéance (le mot, à côté, le dit aussi).
struct AnneauSession: View {
    /// nil : aucun minuteur ne tourne.
    var part: Double?
    var echu = false
    var taille: CGFloat = 28
    /// Le logo entier : le poussoir et la coche à l'encre du texte, l'arc seul en vert (activité en direct, montre). Sans
    /// coche à l'échéance : elle laisserait croire que c'est fait.
    var logo = false
    /// Le temps s'écrit au milieu : pas de coche dessous.
    var vide = false

    /// L'épaisseur suit la taille : fine en grand, plus forte en petit, où le trait du logo se perdrait.
    static func trait(_ taille: CGFloat) -> CGFloat { taille < 30 ? 56 : taille < 100 ? 46 : 32 }

    var body: some View {
        if logo { marque } else { bandeau }
    }

    private var marque: some View {
        let w = Self.trait(taille), k = taille / 504
        let temps = echu ? Color.Contrat.warnLine : Color.Contrat.ok
        let encre = echu ? Color.Contrat.warnLine : Color.Contrat.ink
        return ZStack {
            AnneauMarque().stroke(temps.opacity(0.26), lineWidth: w * k)
            AnneauMarque(part: echu ? 1 : Swift.max(0.015, part ?? 1)).stroke(temps, lineWidth: w * k)
            PoussoirMarque(trait: w).fill(encre)
            if !vide && !echu { CocheMarque().stroke(encre, style: StrokeStyle(lineWidth: (w - 4) * k, lineJoin: .bevel)) }
        }
        .frame(width: taille, height: taille)
        .accessibilityHidden(true)
    }

    private var bandeau: some View {
        let trait = StrokeStyle(lineWidth: taille * 0.1, lineCap: .butt)
        let encre = echu ? Color.Contrat.warnLine : Color.Contrat.ok
        return ZStack {
            AnneauMarque().stroke(encre.opacity(0.22), style: trait)
            AnneauMarque(part: echu ? 1 : Swift.max(0.03, part ?? 1)).stroke(encre, style: trait)
            PoussoirMarque().fill(encre)
        }
        .frame(width: taille, height: taille)
        .accessibilityHidden(true)
    }
}
