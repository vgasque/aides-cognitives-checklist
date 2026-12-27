import SwiftUI
import CoreText
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

/// DIRECTION A — « la PWA telle quelle » (choisie par l'auteur le 27/12/2026, A1535) : mêmes écrans, couleurs et
/// polices que la PWA ; iOS seulement pour les menus, les gestes, les retours haptiques et les réglages. Les valeurs
/// viennent du contrat de design de la PWA (`design/contrat.mjs`), projeté dans `Theme+Contrat.swift` (généré).
enum Theme {
    /// Charge les polices de la PWA (`Polices/`) une fois, au lancement.
    static func enregistrerPolices() {
        for nom in ["Manrope-Variable", "IBMPlexMono-SemiBold", "IBMPlexMono-Bold", "SourceSerif4-SemiBold"] {
            guard let url = Bundle.main.url(forResource: nom, withExtension: "ttf") else { continue }
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }
}

/// Une couleur en composantes (0…1), alpha compris.
struct RVB: Sendable {
    let r, g, b, a: Double
    init(_ r: Double, _ g: Double, _ b: Double, _ a: Double) { self.r = r; self.g = g; self.b = b; self.a = a }
}

extension Color {
    /// Une couleur qui suit le thème du système : `clair` le jour, `sombre` la nuit (`html[data-theme="dark"]`).
    static func contrat(clair: RVB, sombre: RVB) -> Color {
        #if canImport(UIKit)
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

/// Les trois familles de la PWA, aux corps de son échelle fermée (12 · 13,5 · 15 · 17,5 · 21 · 24, plus l'affichage).
/// `relativeTo` garde la taille du texte du système (Dynamic Type) : c'est le pendant natif du réglage de zoom de la PWA.
extension Font {
    /// Manrope — l'interface (graisses 500 à 800).
    static func ui(_ taille: CGFloat, _ graisse: Font.Weight = .semibold, relativeTo style: Font.TextStyle = .body) -> Font {
        .custom("Manrope", size: taille, relativeTo: style).weight(graisse)
    }
    /// IBM Plex Mono — les valeurs : temps, comptes, codes (600 ou 700).
    static func mono(_ taille: CGFloat, _ graisse: Font.Weight = .semibold, relativeTo style: Font.TextStyle = .body) -> Font {
        .custom("IBM Plex Mono", size: taille, relativeTo: style).weight(graisse == .bold || graisse == .heavy ? .bold : .semibold)
    }
    /// Source Serif 4 — la marque et le document (600).
    static func titre(_ taille: CGFloat, relativeTo style: Font.TextStyle = .title) -> Font {
        .custom("Source Serif 4", size: taille, relativeTo: style)
    }
}

/// Les composants de la PWA les plus lus, en modificateurs.
extension View {
    /// Une CARTE de la PWA : matière de travail, filet opaque, rayon 14, ombre posée (le jour seulement).
    func carte(rayon: CGFloat = Mesure.cardR, bord: Color = Color.Contrat.workLine, epaisseur: CGFloat = 1) -> some View {
        background(Color.Contrat.work, in: .rect(cornerRadius: rayon))
            .overlay(RoundedRectangle(cornerRadius: rayon).strokeBorder(bord, lineWidth: epaisseur))
            .shadow(color: Color.Contrat.ombre, radius: 1, y: 1)
    }
    /// Une étiquette d'état de la PWA (`--tag-*`) : capitales, interlettrage .07 em, rayon 8.
    func etiquette(fond: Color, encre: Color) -> some View {
        font(.ui(Mesure.tCap, .bold, relativeTo: .caption))
            .textCase(.uppercase)
            .tracking(0.84)
            .padding(.horizontal, Mesure.tagPx)
            .padding(.vertical, 3)
            .foregroundStyle(encre)
            .background(fond, in: .rect(cornerRadius: Mesure.tagR))
    }
}

extension Color.Contrat {
    /// L'ombre posée de la PWA (`0 1px 2px rgba(20,24,29,.05)`), éteinte la nuit (la nuit ne projette pas : elle borde).
    static let ombre = Color.contrat(clair: RVB(20 / 255, 24 / 255, 29 / 255, 0.08), sombre: RVB(0, 0, 0, 0))
}
