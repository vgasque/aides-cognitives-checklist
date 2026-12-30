import SwiftUI
import AidesBibliotheque
import CoreText
import AidesModele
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
        for nom in Police.fichiers {
            guard let url = Bundle.main.url(forResource: nom, withExtension: "ttf") else { continue }
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }
}

/// Les fichiers de `Polices/`, écrits par `natif/outils/polices.py` : une instance STATIQUE par graisse, appelée par
/// son nom PostScript. `Font.custom("Manrope")` ne trouvait rien — la police variable se nommait « Manrope ExtraLight » —
/// et `.weight()` sur une famille absente ne fait rien : tout s'affichait en police de secours (essai iPhone, 27/12/2026).
enum Police {
    static let fichiers = ["Manrope-Regular", "Manrope-Medium", "Manrope-SemiBold", "Manrope-Bold", "Manrope-ExtraBold",
                           "IBMPlexMono-SemiBold", "IBMPlexMono-Bold", "SourceSerif4-SemiBold"]
    static func manrope(_ g: Font.Weight) -> String {
        switch g {
        case .ultraLight, .thin, .light, .regular: "Manrope-Regular"
        case .medium: "Manrope-Medium"
        case .semibold: "Manrope-SemiBold"
        case .bold: "Manrope-Bold"
        default: "Manrope-ExtraBold"
        }
    }
    static func plex(_ g: Font.Weight) -> String { g == .bold || g == .heavy || g == .black ? "IBMPlexMono-Bold" : "IBMPlexMono-SemiBold" }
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
        .custom(Police.manrope(graisse), size: taille, relativeTo: style)
    }
    /// Manrope à corps FIXE : le Schéma, dont la géométrie est calculée par le noyau à la taille écrite (P2-9) —
    /// une police système ou qui suit la taille du texte débordait des boîtes mesurées.
    static func uiFixe(_ taille: CGFloat, _ graisse: Font.Weight = .semibold) -> Font {
        .custom(Police.manrope(graisse), fixedSize: taille)
    }
    /// IBM Plex Mono — les valeurs : temps, comptes, codes (600 ou 700).
    static func mono(_ taille: CGFloat, _ graisse: Font.Weight = .semibold, relativeTo style: Font.TextStyle = .body) -> Font {
        .custom(Police.plex(graisse), size: taille, relativeTo: style)
    }
    /// Source Serif 4 — la marque et le document (600).
    static func titre(_ taille: CGFloat, relativeTo style: Font.TextStyle = .title) -> Font {
        .custom("SourceSerif4-SemiBold", size: taille, relativeTo: style)
    }
}

/// Les composants de la PWA les plus lus, en modificateurs.
extension View {
    /// Une CARTE de la PWA : matière de travail, filet opaque, rayon 14, ombre posée (le jour seulement).
    func carte(rayon: CGFloat = Mesure.cardR, bord: Color = Color.Contrat.workLine, epaisseur: CGFloat = 1) -> some View {
        // L'ombre sur le FOND seul (A1464) : posée sur la carte entière, elle descendait sur tout ce qu'elle contient
        // (cases à cocher, réponses d'une décision, cadres de la Page — essai iPhone en clair).
        background {
            RoundedRectangle(cornerRadius: rayon).fill(Color.Contrat.work)
                .shadow(color: Color.Contrat.ombre, radius: 1, y: 1)
        }
            .overlay(RoundedRectangle(cornerRadius: rayon).strokeBorder(bord, lineWidth: epaisseur))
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
    /// Le fond de la Conduite (`--cd-bg`) : `--amb-2` le jour, `--amb` la nuit — des cartes blanches sur un gris (A1179).
    static let cdBg = Color.contrat(clair: RVB(0.925, 0.933, 0.945, 1), sombre: RVB(0.051, 0.059, 0.075, 1))
}

/// Les boutons de la PWA, en styles : PLEIN (`.btn.primary`, bleu d'action, texte blanc) et CONTOUR (`.btn`, matière de
/// travail, bord `--btn-bd`) — à la place du verre d'iOS (`.glass`, `.glassProminent`) dans les vues de l'app.
/// Le `.btn` du contrat (P2-12) : rayon 12, 44 pt, 15/700, marge 16 ; petit, 40 pt à 13,5. Seuls les boutons du HAUT
/// d'une page (`.pg-btn`) sont des pilules : `page` (40 pt, 15/600).
struct BoutonPWA: ButtonStyle {
    var plein: Bool
    var page = false
    @Environment(\.controlSize) private var taille
    @Environment(\.isEnabled) private var actif

    func makeBody(configuration: Configuration) -> some View {
        let petit = taille == .small || taille == .mini
        let forme = page ? AnyShape(Capsule()) : AnyShape(RoundedRectangle(cornerRadius: Mesure.btnR))
        configuration.label
            .font(.ui(petit && !page ? Mesure.tBody : Mesure.tItem, page ? .semibold : .bold, relativeTo: .subheadline))
            .foregroundStyle(plein ? Color.Contrat.onPrimary : Color.Contrat.ink)
            .padding(.horizontal, petit ? 12 : Mesure.btnPx)
            .frame(minHeight: page || petit ? Mesure.btnHS : Mesure.btnH)
            .background(plein ? Color.Contrat.act : Color.Contrat.work, in: forme)
            .overlay { if !plein { forme.stroke(Color.Contrat.btnBd, lineWidth: 1) } }
            .opacity(actif ? (configuration.isPressed ? 0.75 : 1) : 0.45)
            .contentShape(forme)
            .animation(Mouvement.court, value: configuration.isPressed)
    }
}

extension View {
    /// Un champ de la PWA (`--field-bg`, `--field-bd`, `--field-r`) à la place du `.roundedBorder` d'iOS (P2-11).
    func champPWA() -> some View {
        textFieldStyle(.plain)
            .padding(10)
            .background(Color.Contrat.fieldBg, in: .rect(cornerRadius: Mesure.fieldR))
            .overlay(RoundedRectangle(cornerRadius: Mesure.fieldR).strokeBorder(Color.Contrat.fieldBd, lineWidth: 1))
    }
    /// Une matière de travail de la PWA (`work`, bord `workLine`, ombre) au lieu d'une matière translucide d'iOS (P3-5).
    func flottantPWA<S: InsettableShape>(_ forme: S) -> some View {
        background { forme.fill(Color.Contrat.work).shadow(color: Color.Contrat.ombre, radius: 8, y: 3) }
            .overlay(forme.strokeBorder(Color.Contrat.workLine, lineWidth: 1))
    }
    /// Une liste ou un formulaire sur le fond de la PWA (`--amb`) au lieu du gris d'iOS (P2-15) ; les rangées posent
    /// `rangeePWA()` pour la matière de travail.
    func listePWA() -> some View { scrollContentBackground(.hidden).background(Color.Contrat.amb) }
    func rangeePWA() -> some View { listRowBackground(Color.Contrat.work) }
}

/// L'échelle du mouvement de la PWA (A1087 : `--dur-1/2/3`, `--ease-out`, `--ease-pop`). Règle 11 : rien ne bouge en
/// session sans un geste ; « Réduire les animations » ramène tout déplacement ou agrandissement à un fondu de 120 ms.
enum Mouvement {
    static let court = Animation.timingCurve(0.2, 0.8, 0.2, 1, duration: 0.12)
    static let moyen = Animation.timingCurve(0.2, 0.8, 0.2, 1, duration: 0.20)
    static let long = Animation.timingCurve(0.2, 0.8, 0.2, 1, duration: 0.30)
    static let pop = Animation.spring(duration: 0.28, bounce: 0.35)
    /// Le fondu qui remplace tout mouvement sous « Réduire les animations ».
    static let calme = Animation.easeOut(duration: 0.12)
    static func ou(_ a: Animation, calme reduit: Bool) -> Animation { reduit ? calme : a }
}

/// L'état d'appui de la PWA (`:active`) sur ce qui se touche : un léger assombrissement, et un enfoncement à l'échelle
/// donnée (quai .96, capsule .98, fil .86, case .92) — sans enfoncement sous « Réduire les animations ».
struct AppuiPWA: ButtonStyle {
    var echelle: CGFloat = 1
    @Environment(\.accessibilityReduceMotion) private var calme
    func makeBody(configuration c: Configuration) -> some View {
        c.label
            .brightness(c.isPressed ? -0.07 : 0)
            .scaleEffect(c.isPressed && !calme ? echelle : 1)
            .animation(Mouvement.court, value: c.isPressed)
    }
}

extension ButtonStyle where Self == AppuiPWA {
    static func appui(_ echelle: CGFloat = 1) -> AppuiPWA { AppuiPWA(echelle: echelle) }
}

extension ButtonStyle where Self == BoutonPWA {
    static var pwaPlein: BoutonPWA { BoutonPWA(plein: true) }
    static var pwaContour: BoutonPWA { BoutonPWA(plein: false) }
    /// Un bouton du haut de page (`.pg-btn`) : pilule blanche bordée, 40 pt, 15/600.
    static var pwaPage: BoutonPWA { BoutonPWA(plein: false, page: true) }
}


extension Niveau {
    /// La teinte du contrat pour un registre (règle 8) — celle du bloc en session : `--crit`, `--warn`. Le
    /// `couleur` de `Registre.swift` (rouge et orange du système) ne sert plus qu'à la montre, qui n'a pas le contrat.
    var teinte: Color {
        switch self {
        case .critique: Color.Contrat.crit
        case .vigilance: Color.Contrat.warn
        case .ordinaire: Color.Contrat.ink
        }
    }
}

extension View {
    /// Le CONTENU CLINIQUE (étape, réponse attendue, dose, repère) : jamais tronqué, jamais rétréci, à aucune taille de
    /// texte. Il passe à la ligne, toute sa hauteur (essai iPhone en très grand texte : « 30:2 — san… »). Aucun `lineLimit`
    /// ne doit s'y ajouter.
    func clinique() -> some View {
        minimumScaleFactor(1).fixedSize(horizontal: false, vertical: true)
    }
}

extension View {
    /// Un TEMPS (« 02:00 ») ne se coupe jamais : une ligne, et il rétrécit plutôt que de passer à la ligne.
    func temps() -> some View { lineLimit(1).minimumScaleFactor(0.5) }

    /// Une ligne qui rétrécit plutôt que de passer à la ligne, sans jamais descendre sous le plancher de 11 pt (règle 9) :
    /// le facteur se calcule sur le corps à la taille du texte en cours (« Bloc 2 » tombait à 6 pt avec 0,5).
    func ligneAuPlancher(_ corps: CGFloat, _ style: Font.TextStyle = .body) -> some View { modifier(UneLignePlancher(corps: corps, style: style)) }

    /// UN MOT N'EST JAMAIS COUPÉ EN SON MILIEU (essai iPhone en très grand texte : « Amiodaron/e », « défibrillate/ur »).
    /// SwiftUI coupe à la lettre un mot plus large que la ligne, et `minimumScaleFactor` n'y peut rien dans un texte à
    /// plusieurs lignes. On mesure donc le mot le plus long avec la même police ; s'il ne tient pas, la taille du texte
    /// descend d'un cran, puis d'un autre, juste assez pour qu'il tienne entier. Rien n'est tronqué : tout passe à la ligne.
    func motsEntiers(_ texte: String, _ police: Font) -> some View { modifier(MotsEntiersVue(texte: texte, police: police)) }
}

extension EnvironmentValues {
    /// Les mots d'une liste entière, pour que `motsEntiers` y donne une même taille à toutes les rangées.
    @Entry var motsEntiersReference: String? = nil
}

struct UneLignePlancher: ViewModifier {
    let corps: CGFloat
    let style: Font.TextStyle
    @Environment(\.dynamicTypeSize) private var taille
    func body(content: Content) -> some View {
        let reel = Mesureur.echelle(corps, style: style, taille: taille)
        return content.lineLimit(1).minimumScaleFactor(reel > 11 ? 11 / reel : 1)
    }
}

struct MotsEntiersVue: ViewModifier {
    let texte: String
    let police: Font
    @Environment(\.dynamicTypeSize) private var taille
    /// La place DISPONIBLE (le conteneur pleine largeur, pas le texte) et le mot le plus long À LA TAILLE DE
    /// L'UTILISATEUR (mesuré hors du plafond) : le cran s'en déduit par un calcul pur (`AidesBibliotheque.MotsEntiers`),
    /// refait à chaque mesure — il descend ET remonte. Sans mesure, aucun plafond.
    @State private var place: CGFloat = 0
    @State private var mot: CGFloat = 0

    /// Une liste qui pose `motsEntiersReference` (tous ses titres) : chaque rangée prend le cran du mot le plus long
    /// de la LISTE, une même taille pour tous les noms (« Anaphylaxie » plus petite qu'« Arrêt cardiaque », essai iPhone).
    @Environment(\.motsEntiersReference) private var reference
    private var plusLong: String {
        let propre = ((reference.map { $0 + " " } ?? "") + texte).filter { !"*_`=#>".contains($0) }
        let mots: [Substring] = propre.split(whereSeparator: { (c: Character) -> Bool in c.isWhitespace || c == "/" })
        return mots.max(by: { $0.count < $1.count }).map { String($0) } ?? ""
    }

    private var plafond: DynamicTypeSize {
        let tous = DynamicTypeSize.allCases
        guard let i = tous.firstIndex(of: taille) else { return taille }
        let c = AidesBibliotheque.MotsEntiers.cran(mot: Double(mot), place: Double(place), actuel: i)
        return tous.indices.contains(c) ? tous[c] : taille
    }

    func body(content: Content) -> some View {
        content
            .dynamicTypeSize(...plafond)
            .frame(maxWidth: .infinity, alignment: .leading)
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { place = $0 }
            .background(alignment: .topLeading) {
                // Hors du plafond : à la taille choisie par l'utilisateur, toujours.
                Text(plusLong).font(police).lineLimit(1).fixedSize()
                    .hidden().accessibilityHidden(true)
                    .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { mot = $0 }
            }
    }
}

/// La largeur d'un mot à l'écran, sans construire de vue : pour choisir un cran par calcul (le quai) au lieu de faire
/// construire chaque variante à `ViewThatFits` (profil de « Démarrer », essai iPhone). Mémorisé : les mots se répètent.
@MainActor
enum Mesureur {
    private static var memo: [String: CGFloat] = [:]

    /// Le corps à la taille du texte en cours, comme `Font.custom(_:size:relativeTo:)`.
    static func echelle(_ corps: CGFloat, style: Font.TextStyle, taille: DynamicTypeSize) -> CGFloat {
        #if os(iOS)
        let trait = UITraitCollection(preferredContentSizeCategory: UIContentSizeCategory(taille))
        return UIFontMetrics(forTextStyle: style.uiStyle).scaledValue(for: corps, compatibleWith: trait)
        #else
        return corps
        #endif
    }

    static func largeur(_ texte: String, police: String, corps: CGFloat) -> CGFloat {
        let cle = "\(police)|\(corps)|\(texte)"
        if let l = memo[cle] { return l }
        #if canImport(UIKit)
        let f = UIFont(name: police, size: corps) ?? .systemFont(ofSize: corps, weight: .heavy)
        #else
        let f = NSFont(name: police, size: corps) ?? .systemFont(ofSize: corps, weight: .heavy)
        #endif
        let l = ceil((texte as NSString).size(withAttributes: [.font: f]).width)
        if memo.count > 500 { memo.removeAll() }
        memo[cle] = l
        return l
    }
}

#if os(iOS)
private extension Font.TextStyle {
    var uiStyle: UIFont.TextStyle {
        switch self {
        case .largeTitle: .largeTitle
        case .title: .title1
        case .title2: .title2
        case .title3: .title3
        case .headline: .headline
        case .subheadline: .subheadline
        case .callout: .callout
        case .footnote: .footnote
        case .caption: .caption1
        case .caption2: .caption2
        default: .body
        }
    }
}
#endif

/// Un éditeur (listes et formulaires) borné comme son sommaire (820 pt) : sur un iPad couché ou un Mac, ses rangées
/// s'étiraient sur 1 300 pt (essai iPad). Une marge de ZONE SÛRE, pas un cadre : le fond et le défilement restent à la
/// largeur de la fenêtre.
/// PAS `contentMargins` : c'est une valeur d'ENVIRONNEMENT, héritée par tout ce qui est présenté depuis ce contenu. Les
/// feuilles de l'éditeur (étape, minuteur, compteur, renvoi, tableau…) perdaient 2 × 278 pt sur un iPad de 1 376 pt, et
/// leur formulaire tenait dans 18 pt (essai iPad, testMarquerUnMinuteurVital). Une feuille a sa propre zone sûre.
struct LargeurBornee: ViewModifier {
    var max: CGFloat = 820
    @State private var largeur: CGFloat = 0
    func body(content: Content) -> some View {
        let m: CGFloat = largeur > max + 36 ? (largeur - max) / 2 : 0
        return content
            .safeAreaPadding(.horizontal, m)
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { w in if abs(largeur - w) > 0.5 { largeur = w } }
    }
}

extension View {
    func largeurBornee(_ max: CGFloat = 820) -> some View { modifier(LargeurBornee(max: max)) }
}

/// La taille de la fenêtre, mesurée par la racine (`RacineView`) : un écran qui s'ouvre en plein écran (la session, la
/// Conduite) en part au lieu de 0 — sa première mesure ne change plus rien, aucune passe de mise en page de plus.
enum FenetreConnue {
    /// Écrite et lue sur le fil principal seulement (mesures et initialisations de vues).
    nonisolated(unsafe) static var taille: CGSize = .zero
}
