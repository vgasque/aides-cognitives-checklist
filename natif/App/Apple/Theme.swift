import SwiftUI
import AidesBibliotheque
import AidesModele
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

/// UNE APP IOS, LA MÉTHODE DE SOIN DE LA PWA (A2037, amende A1535) : la police, les matières, les barres et les gestes du
/// système ; le contenu, les mots et les garde-fous de la PWA. Les valeurs sont dans `Theme+Contrat.swift`.
///
/// Les noms de police que `Mesureur` sait mesurer sans construire de vue.
enum Police {
    static func texte(_ g: Font.Weight) -> String { "texte-" + (g == .regular || g == .medium ? "400" : g == .semibold ? "600" : "700") }
    static func chiffres(_ g: Font.Weight) -> String { "chiffres-" + (g == .semibold ? "600" : "700") }
}

/// L'app iPad ouverte sur un Mac (le système la dit « iOS ») et la version macOS.
enum SurMac {
    #if os(macOS)
    static let oui = true
    #else
    static let oui = ProcessInfo.processInfo.isiOSAppOnMac
    #endif
}

/// Moi › Affichage › « Taille du texte » SUR UN MAC : le système n'y fait pas suivre les styles de texte, le réglage ne changeait
/// rien. L'échelle est alors dans le corps lui-même. Observée : tout corps écrit par `Font.ui` se refait quand elle change.
@Observable final class EchelleTexte: @unchecked Sendable {
    static let partage = EchelleTexte()
    var facteur: CGFloat = 1
    /// 1 hors d'un Mac : là, c'est `dynamicTypeSize` qui agrandit.
    static var ici: CGFloat { SurMac.oui ? partage.facteur : 1 }
}

/// SF, la police du système, en trois graisses : 400 pour ce qui se lit, 600 pour ce qui se choisit, 700 à partir de
/// 22 pt. Sur iPhone et iPad, un corps EST un style de texte d’iOS : il suit la taille du texte choisie (Dynamic Type) et
/// les plafonds posés sur une vue (`dynamicTypeSize`). Au-delà de 34 pt, le corps est fixe : c’est déjà un affichage.
extension Font {
    static func style(_ taille: CGFloat) -> Font.TextStyle? {
        switch taille {
        case ..<11.5: .caption2
        case ..<12.5: .caption
        case ..<14: .footnote
        case ..<15.5: .subheadline
        case ..<16.5: .callout
        case ..<18.5: .body
        case ..<21: .title3
        case ..<25: .title2
        case ..<31: .title
        case ..<36: .largeTitle
        default: nil
        }
    }
    static func poids(_ taille: CGFloat, _ g: Font.Weight) -> Font.Weight {
        switch g {
        case .bold, .heavy, .black: taille >= 22 ? .bold : .semibold
        case .semibold: .semibold
        default: .regular
        }
    }
    static func ui(_ taille: CGFloat, _ graisse: Font.Weight = .semibold, relativeTo _: Font.TextStyle = .body) -> Font {
        let k = EchelleTexte.ici
        if k != 1 { return .system(size: taille * (style(taille) == nil ? 1 : k), weight: poids(taille, graisse)) }
        #if os(iOS)
        if let s = style(taille) { return .system(s, weight: poids(taille, graisse)) }
        #endif
        return .system(size: taille, weight: poids(taille, graisse))
    }
    /// À corps FIXE : le Schéma, dont la géométrie est calculée par le noyau à la taille écrite (P2-9).
    static func uiFixe(_ taille: CGFloat, _ graisse: Font.Weight = .semibold) -> Font { .system(size: taille, weight: graisse) }
    /// Les valeurs (temps, comptes, codes) : la même police, chiffres de même chasse — un temps ne tremble pas.
    static func mono(_ taille: CGFloat, _ graisse: Font.Weight = .semibold, relativeTo style: Font.TextStyle = .body) -> Font {
        ui(taille, graisse, relativeTo: style).monospacedDigit()
    }
    static func titre(_ taille: CGFloat, relativeTo style: Font.TextStyle = .title) -> Font { ui(taille, .bold, relativeTo: style) }
}

/// Les composants les plus lus, en modificateurs.
extension View {
    /// Une CARTE : une matière pleine sans bord ni ombre, posée sur le fond gris. Un bord ne se dessine que s'il dit
    /// quelque chose (`bord:` — le geste attendu maintenant, l'alarme).
    func carte(rayon: CGFloat = Mesure.cardR, fond: Color = Color.Contrat.work, bord: Color = .clear, epaisseur: CGFloat = 1) -> some View {
        background(fond, in: .rect(cornerRadius: rayon))
            .overlay(RoundedRectangle(cornerRadius: rayon).strokeBorder(bord, lineWidth: epaisseur))
    }
    /// Une étiquette d'état : un mot en bas de casse sur sa teinte.
    func etiquette(fond: Color, encre: Color) -> some View {
        font(.ui(Mesure.tCap, .semibold))
            .padding(.horizontal, Mesure.tagPx)
            .padding(.vertical, 3)
            .foregroundStyle(encre)
            .background(fond, in: .rect(cornerRadius: Mesure.tagR))
    }
}

extension Color.Contrat {
    /// L'ombre d'un objet qui flotte (éteinte la nuit).
    static let ombre = Color.contrat(clair: RVB(20 / 255, 24 / 255, 29 / 255, 0.08), sombre: RVB(0, 0, 0, 0))
    /// Le fond de la Conduite : celui de l'app.
    static let cdBg = amb
}

/// Les boutons : PLEIN (l'action de l'écran, une seule) et CONTOUR (tout le reste, une pilule grise). 52 pt de haut, 44 en
/// petit ou en haut d'une page ; jamais moins.
struct BoutonPWA: ButtonStyle {
    var plein: Bool
    var page = false
    /// Un trait bleu, sans fond : noter un geste (il se touche souvent, sans être l'action de l'écran).
    var trait = false
    /// Le trait sur bleu doux : le geste dont c'est le moment.
    var teinte = false
    @Environment(\.controlSize) private var taille
    @Environment(\.isEnabled) private var actif

    func makeBody(configuration: Configuration) -> some View {
        let petit = page || taille == .small || taille == .mini
        configuration.label
            .font(.ui(petit ? Mesure.tBody : Mesure.tItem, .semibold))
            .foregroundStyle(plein ? Color.Contrat.onPrimary : trait ? Color.Contrat.act : Color.Contrat.ink)
            // Un mot long sur deux lignes : centré, et jamais contre le bord de la pilule.
            .multilineTextAlignment(.center)
            .padding(.horizontal, petit ? 16 : Mesure.btnPx).padding(.vertical, 4)
            .frame(minHeight: petit ? Mesure.btnHS : Mesure.btnH)
            .background(plein ? Color.Contrat.act : teinte ? Color.Contrat.primarySoft : trait ? Color.Contrat.work : Color.Contrat.amb2, in: .capsule)
            .overlay { if trait { Capsule().strokeBorder(Color.Contrat.act, lineWidth: 1.5) } }
            .opacity(actif ? (configuration.isPressed ? 0.75 : 1) : 0.45)
            .contentShape(.capsule)
            .animation(Mouvement.court, value: configuration.isPressed)
    }
}

extension View {
    /// Un champ : une matière pleine, un bord fin, 44 pt.
    func champPWA() -> some View {
        textFieldStyle(.plain)
            .padding(.horizontal, 14).padding(.vertical, 11)
            .background(Color.Contrat.fieldBg, in: .rect(cornerRadius: Mesure.fieldR))
            .overlay(RoundedRectangle(cornerRadius: Mesure.fieldR).strokeBorder(Color.Contrat.fieldBd, lineWidth: 1))
    }
    /// Ce qui flotte au-dessus d'un contenu qui défile : le verre du système.
    func flottantPWA<S: InsettableShape>(_ forme: S) -> some View { glassEffect(.regular, in: forme) }
    /// Une liste ou un formulaire sur le fond de l'app ; les rangées posent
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
    static var pwaTrait: BoutonPWA { BoutonPWA(plein: false, trait: true) }
    static var pwaPage: BoutonPWA { BoutonPWA(plein: false, page: true) }
}

/// Le signe contre son mot : dans une liste, le système réserve au signe une colonne entière, et un bouton s'écrivait « ✓      Lu ».
struct EtiquetteSerree: LabelStyle {
    func makeBody(configuration c: Configuration) -> some View { HStack(spacing: 6) { c.icon; c.title } }
}
extension LabelStyle where Self == EtiquetteSerree { static var serree: EtiquetteSerree { EtiquetteSerree() } }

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
    /// Le texte prend toute la largeur : `centre` dans un bouton, sinon il s'y collait à gauche (capture de V, 01/01, A2125).
    func motsEntiers(_ texte: String, _ police: Font, centre: Bool = false) -> some View { modifier(MotsEntiersVue(texte: texte, police: police, centre: centre)) }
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
    var centre = false
    @Environment(\.dynamicTypeSize) private var taille
    /// La place DISPONIBLE (le conteneur pleine largeur, pas le texte) et le mot le plus long À LA TAILLE DE
    /// L'UTILISATEUR (mesuré hors du plafond) : le cran s'en déduit par un calcul pur (`AidesBibliotheque.MotsEntiers`),
    /// refait à chaque mesure — il descend ET remonte. Sans mesure, aucun plafond.
    @State private var place: CGFloat = 0
    @State private var mot: CGFloat = 0

    /// Une liste qui pose `motsEntiersReference` (tous ses titres) : chaque rangée prend le cran du mot le plus long
    /// de la LISTE, une même taille pour tous les noms (« Anaphylaxie » plus petite qu'« Arrêt cardiaque », essai iPhone).
    @Environment(\.motsEntiersReference) private var reference
    private var plusLong: String { Self.plusLong([reference ?? "", texte]) }
    /// Le mot le plus long, lu par scalaires : par caractères, la liste entière (160 titres) se relisait à CHAQUE dessin de chaque
    /// rangée, donc à chaque image d'une animation de largeur (A2136). Une liste pose dans `motsEntiersReference` ce seul mot.
    static func plusLong(_ textes: [String]) -> String {
        var meilleur = "", n = 0
        for t in textes {
            let u = t.unicodeScalars
            var debut = u.startIndex, k = 0, i = u.startIndex
            while true {
                let fin = i == u.endIndex
                if fin || u[i].properties.isWhitespace || u[i] == "/" {
                    if k > n { n = k; meilleur = String(u[debut..<i]) }
                    if fin { break }
                    i = u.index(after: i); debut = i; k = 0
                } else {
                    switch u[i] { case "*", "_", "`", "=", "#", ">": break; default: k += 1 }
                    i = u.index(after: i)
                }
            }
        }
        return meilleur.filter { !"*_`=#>".contains($0) }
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
            .frame(maxWidth: .infinity, alignment: centre ? .center : .leading)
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

    /// Le corps à la taille du texte en cours, comme `Font.ui` : celui du style de texte d'iOS.
    static func echelle(_ corps: CGFloat, style _: Font.TextStyle = .body, taille: DynamicTypeSize) -> CGFloat {
        guard let s = Font.style(corps) else { return corps }
        if EchelleTexte.ici != 1 { return corps * EchelleTexte.ici }
        #if os(iOS)
        return UIFont.preferredFont(forTextStyle: s.uiStyle,
                                    compatibleWith: UITraitCollection(preferredContentSizeCategory: UIContentSizeCategory(taille))).pointSize
        #else
        _ = s
        return corps
        #endif
    }

    /// `police` : `Police.texte(_:)` ou `Police.chiffres(_:)`.
    static func largeur(_ texte: String, police: String, corps: CGFloat) -> CGFloat {
        let cle = "\(police)|\(corps)|\(texte)"
        if let l = memo[cle] { return l }
        let chiffres = police.hasPrefix("chiffres")
        #if canImport(UIKit)
        let g: UIFont.Weight = police.hasSuffix("400") ? .regular : police.hasSuffix("600") ? .semibold : .bold
        let f = chiffres ? UIFont.monospacedDigitSystemFont(ofSize: corps, weight: g) : UIFont.systemFont(ofSize: corps, weight: g)
        #else
        let g: NSFont.Weight = police.hasSuffix("400") ? .regular : police.hasSuffix("600") ? .semibold : .bold
        let f = chiffres ? NSFont.monospacedDigitSystemFont(ofSize: corps, weight: g) : NSFont.systemFont(ofSize: corps, weight: g)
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
    /// Une liste en colonne (le sommaire d'un éditeur) qui continue plus bas : le bas s'efface au lieu de couper une ligne, et
    /// la dernière rangée peut remonter au-dessus du fondu (A2056).
    func finFondue(_ fond: Color = Color.Contrat.work) -> some View {
        safeAreaPadding(.bottom, 24).overlay(alignment: .bottom) {
            LinearGradient(colors: [fond.opacity(0), fond], startPoint: .top, endPoint: .bottom)
                .frame(height: 36).allowsHitTesting(false).accessibilityHidden(true)
        }
    }
    /// Mac : une feuille à la taille de la fenêtre (session, éditeurs, vue d'ensemble). Le système n'y a pas de plein écran posé
    /// sur une fenêtre ; à 720 de large, ni les trois colonnes ni le sommaire ne paraissaient (A2056).
    @ViewBuilder func fenetreEntiere() -> some View {
        #if os(macOS)
        let t = FenetreConnue.taille
        frame(minWidth: Swift.max(900, t.width), maxWidth: .infinity, minHeight: Swift.max(640, t.height), maxHeight: .infinity)
        #else
        self
        #endif
    }
    /// A2056 : dans une grande fenêtre (l'app iPad sur un Mac, un grand écran), un lieu garde une colonne centrée. Posé AUTOUR
    /// de sa `NavigationStack` : son titre, ses boutons et son champ suivent ses cartes. La page d'un iPad 13 pouces couché fait
    /// 1 096 pt : rien n'y change.
    /// La page de droite, à côté d'une liste : sa barre commence au milieu de la fenêtre, là où flottent les onglets quand la
    /// barre latérale est masquée. « Fermer », « Masquer la liste », le retour d'une page poussée passaient dessous, ni vus ni
    /// touchables (iPad 11 couché, A2154). Elle descend alors d'une rangée. Un vrai cadre, pour la même raison qu'en dessous.
    @ViewBuilder func sousLesOnglets(_ oui: Bool) -> some View {
        #if os(iOS)
        padding(.top, oui ? 48 : 0)
        #else
        self
        #endif
    }

    /// Les onglets sont en haut de la fenêtre quand la barre latérale ne pousse pas la page.
    func mesureOnglets(_ action: @escaping (Bool) -> Void) -> some View {
        mesureTenue(Bool.self, sousCouvert: true) { $0.frame(in: .global).minX < 100 } action: { action($0) }
    }

    @ViewBuilder func colonneDeLieu(_ max: CGFloat = 1100) -> some View {
        #if os(iOS)
        // Un vrai CADRE, pas `largeurBornee` : une marge de zone sûre n'atteint ni la barre d'une pile, ni ses listes.
        modifier(ColonneDeLieu(max: max))
        #else
        self
        #endif
    }
}

/// La taille de la fenêtre, mesurée par la racine (`RacineView`) : un écran qui s'ouvre en plein écran (la session, la
/// Conduite) en part au lieu de 0 — sa première mesure ne change plus rien, aucune passe de mise en page de plus.
enum FenetreConnue {
    /// Écrite et lue sur le fil principal seulement (mesures et initialisations de vues).
    nonisolated(unsafe) static var taille: CGSize = .zero
}

/// Le champ actif, quel qu'il soit, rend le clavier (son `@FocusState` suit).
@MainActor func rendreLeClavier() {
    #if canImport(UIKit)
    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    #elseif canImport(AppKit)
    NSApp.keyWindow?.makeFirstResponder(nil)
    #endif
}

/// Ce qu'un choix d'une feuille (`confirmationDialog`) présente à son tour attend qu'elle soit partie : demandée pendant
/// qu'elle se ferme, l'alerte « Nommer… » ne venait jamais (iPhone, 31/12).
@MainActor func apresLaFeuille(_ presenter: @escaping @MainActor () -> Void) {
    Task { @MainActor in
        try? await Task.sleep(for: .milliseconds(450))
        presenter()
    }
}

// MARK: - La signature

/// La coche d'une étape faite (bouts droits, 24 × 24) : elle se trace en 240 ms quand le geste vient d'être fait.
struct CocheEtape: Shape {
    func path(in r: CGRect) -> Path {
        let k = Swift.min(r.width, r.height) / 24, o = CGPoint(x: r.midX - 12 * k, y: r.midY - 12 * k)
        return Path { p in
            p.move(to: CGPoint(x: o.x + 4.3 * k, y: o.y + 12.9 * k))
            p.addLine(to: CGPoint(x: o.x + 8.9 * k, y: o.y + 16.2 * k))
            p.addLine(to: CGPoint(x: o.x + 20 * k, y: o.y + 4.6 * k))
        }
    }
}

#if os(iOS)
/// Une page plus large que sa colonne : le voile de la barre (`BordDeBarre`) se prolonge de chaque côté, jusqu'aux bords de la zone.
struct ColonneDeLieu: ViewModifier {
    let max: CGFloat
    @State private var deborde = false
    @State private var voile = VoileEtat()
    func body(content: Content) -> some View {
        content.environment(\.voile, voile).frame(maxWidth: max).frame(maxWidth: .infinity).background(Color.Contrat.amb.ignoresSafeArea())
            .onGeometryChange(for: Bool.self) { $0.size.width > max + 1 } action: { deborde = $0 }
            .overlay {
                if deborde && voile.montre {
                    HStack(spacing: 0) {
                        Voile(hauteur: voile.hauteur)
                        Color.clear.frame(width: max, height: 1)
                        Voile(hauteur: voile.hauteur)
                    }
                    .frame(maxHeight: .infinity, alignment: .top).ignoresSafeArea(edges: .top)
                    .allowsHitTesting(false).accessibilityHidden(true)
                }
            }
    }
}
#endif

#if os(iOS)
/// Le voile de la barre, dit par la page à sa colonne (`ColonneDeLieu`), qui le prolonge jusqu'aux bords de la fenêtre.
@Observable final class VoileEtat { var hauteur: CGFloat = 0; var montre = false }
extension EnvironmentValues { @Entry var voile: VoileEtat? = nil }

/// La matière du voile : translucide, un filet en bas ; assez pleine pour que le titre se lise sur ce qui passe dessous.
struct Voile: View {
    let hauteur: CGFloat
    var body: some View {
        Rectangle().fill(.regularMaterial)
            .overlay(Color.Contrat.work.opacity(0.6))
            .overlay(alignment: .bottom) { Rectangle().fill(Color.Contrat.line).frame(height: 1) }
            .frame(height: hauteur)
    }
}

/// iPad et Mac : sous la barre, le voile de l'app au lieu de celui du système. Le sien s'arrête au bord de la pile : dans une grande
/// fenêtre, en pleine page ; et le texte flou se lisait derrière le titre (A2056).
struct BordDeBarre: ViewModifier {
    private static let ici = UIDevice.current.userInterfaceIdiom != .phone
    @Environment(\.voile) private var voile
    @State private var defile = false
    @State private var haut: CGFloat = 0
    func body(content: Content) -> some View {
        if Self.ici {
            content
                .scrollEdgeEffectHidden(true, for: .top)
                .onScrollGeometryChange(for: Bool.self) { $0.contentOffset.y + $0.contentInsets.top > 2 } action: { _, v in defile = v; dire() }
                .onGeometryChange(for: CGFloat.self) { $0.safeAreaInsets.top } action: { haut = $0; dire() }
                .onAppear { dire() }
                .overlay(alignment: .top) {
                    Voile(hauteur: haut).opacity(defile ? 1 : 0)
                        .frame(maxHeight: .infinity, alignment: .top).ignoresSafeArea(edges: .top)
                        .allowsHitTesting(false).accessibilityHidden(true)
                }
        } else { content }
    }
    private func dire() { voile?.hauteur = haut; voile?.montre = defile }
}
#endif

/// Le titre d'une page est dans la page ; quand il passe sous la barre, elle le reprend en petit.
struct TitreEnBarre: ViewModifier {
    let titre: String
    @State private var passe = false
    func body(content: Content) -> some View {
        content
            .onScrollGeometryChange(for: Bool.self) { $0.contentOffset.y + $0.contentInsets.top > 44 } action: { _, v in
                withAnimation(Mouvement.court) { passe = v }
            }
            .navigationTitle(titre)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            .modifier(BordDeBarre())
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(titre).font(.headline).lineLimit(1).opacity(passe ? 1 : 0).accessibilityHidden(true)
                }
            }
            #endif
    }
}

extension View {
    /// Sur un `ScrollView`.
    func titreEnBarre(_ titre: String) -> some View { modifier(TitreEnBarre(titre: titre)) }
    /// Un des quatre lieux (A2054).
    func titreDeLieu(_ titre: String) -> some View { modifier(TitreDeLieu(titre: titre)) }
}

/// Le titre d'un lieu, en grand, SUR la ligne des boutons (A2054). `.large` posait une barre vide au-dessus de lui. Aux tailles
/// d'accessibilité, il reprend sa ligne à lui : à côté des boutons, « Bibliothèques » n'y tiendrait pas entier.
struct TitreDeLieu: ViewModifier {
    let titre: String
    @Environment(\.dynamicTypeSize) private var taille
    func body(content: Content) -> some View {
        content
            .navigationTitle(titre)
            #if os(iOS)
            .toolbarTitleDisplayMode(taille.isAccessibilitySize ? .large : .inlineLarge)
            .modifier(BordDeBarre())
            #endif
    }
}
