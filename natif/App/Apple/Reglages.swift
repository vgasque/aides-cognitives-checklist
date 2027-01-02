import SwiftUI

/// Les pages de RÉGLAGES (A2048) : Moi et ses pages, une bibliothèque à gérer, l'Administration. Le dessin des Réglages
/// d'iOS — listes groupées, intitulés en graisse normale, intertitres petits et gris, une phrase sous un groupe quand elle
/// apprend quelque chose. Le gras y est rare : c'est ce qui les distingue d'une page de contenu.
extension View {
    func pageDeReglages(_ titre: String) -> some View {
        font(.ui(Mesure.tItem, .regular))
            .listeDeLieu()
            .navigationTitle(titre)
            #if os(iOS)
            .modifier(TitreDeReglages())
            #endif
    }
}

extension EnvironmentValues {
    /// À côté de la liste de « Moi » (iPad), une page porte son grand titre : rien d'autre ne la nomme.
    @Entry var grandTitre = false
}

#if os(iOS)
private struct TitreDeReglages: ViewModifier {
    @Environment(\.grandTitre) private var grand
    @Environment(\.dynamicTypeSize) private var taille
    /// Le même dessin que « Moi », à sa gauche : les deux titres sont sur la même ligne.
    func body(content: Content) -> some View {
        if grand { content.hautDeLieu().modifier(BordDeBarre()).toolbarTitleDisplayMode(taille.isAccessibilitySize ? .large : .inlineLarge) }
        else { content.modifier(BordDeBarre()).navigationBarTitleDisplayMode(.inline) }
    }
}
#endif

/// L'intertitre d'un groupe de réglages : 15/600 gris, un nombre à droite s'il compte quelque chose.
struct TeteReglages: View {
    let titre: String
    var nombre: String = ""
    init(_ t: String, _ n: Int? = nil) { titre = t; nombre = n.map(String.init) ?? "" }
    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(titre).font(.ui(Mesure.tBody, .semibold))
            Spacer(minLength: 8)
            if !nombre.isEmpty { Text(nombre).font(.ui(Mesure.tBody, .regular)).monospacedDigit() }
        }
        .foregroundStyle(Color.Contrat.ink2).textCase(nil)
        .accessibilityElement(children: .combine).accessibilityAddTraits(.isHeader)
    }
}

/// La phrase sous un groupe.
struct NoteReglages: View {
    let texte: Text
    init(_ t: String) { texte = Text(Markdown.typo(t)) }
    init(_ t: Text) { texte = t }
    var body: some View {
        texte.font(.ui(Mesure.tMeta, .regular)).foregroundStyle(Color.Contrat.ink2).textCase(nil)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// Une rangée de réglage : son signe, son intitulé, ce qui le précise dessous, sa valeur à droite (dessous en très grand
/// texte). Le chevron vient du système, quand elle mène quelque part.
struct RangeeReglage: View {
    @Environment(\.dynamicTypeSize) private var tailleTexte
    let titre: String
    var icone: String? = nil
    var sous: String = ""
    var alerte = false
    var valeur: String = ""

    var body: some View {
        HStack(spacing: 14) {
            if let icone {
                Image(systemName: icone).font(.system(size: 18, weight: .regular)).foregroundStyle(Color.Contrat.act)
                    .frame(width: 24).accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(titre).font(.ui(Mesure.tItem, .regular)).foregroundStyle(Color.Contrat.ink)
                if tailleTexte.isAccessibilitySize && !valeur.isEmpty {
                    Text(valeur).font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2)
                }
                if !sous.isEmpty {
                    Text(Markdown.typo(sous)).font(.ui(Mesure.tBody, alerte ? .semibold : .regular))
                        .foregroundStyle(alerte ? Color.Contrat.warn : Color.Contrat.ink2)
                }
            }
            .motsEntiers(titre, .ui(Mesure.tItem, .regular))
            .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
            if !tailleTexte.isAccessibilitySize && !valeur.isEmpty {
                Spacer(minLength: 8)
                Text(valeur).font(.ui(Mesure.tItem, .regular)).foregroundStyle(Color.Contrat.ink2).monospacedDigit().lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 32, alignment: .leading)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}

/// Un geste dans une page de réglages : son intitulé EST le bouton, à l'encre de l'action ; rouge s'il retire quelque chose.
struct GesteReglage: View {
    let titre: String
    var icone: String? = nil
    var retire = false
    let agir: () -> Void

    var body: some View {
        Button(action: agir) {
            HStack(spacing: 14) {
                if let icone { Image(systemName: icone).font(.system(size: 18, weight: .regular)).frame(width: 24).accessibilityHidden(true) }
                Text(titre).font(.ui(Mesure.tItem, .regular)).multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
            }
            .foregroundStyle(retire ? Color.Contrat.crit : Color.Contrat.act)
            .frame(maxWidth: .infinity, minHeight: 32, alignment: .leading)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}

/// Les deux premières lettres d'une adresse, dans un rond (`emailIni`).
struct PastilleInitiales: View {
    let email: String
    var taille: CGFloat = 36
    var body: some View {
        let s = String(email.trimmingCharacters(in: .whitespaces).filter { $0.isLetter || $0.isNumber }.prefix(2)).uppercased()
        Text(s.isEmpty ? "?" : s).font(.ui(taille > 40 ? Mesure.tItem : Mesure.tMeta, .semibold)).foregroundStyle(Color.Contrat.act)
            .dynamicTypeSize(...DynamicTypeSize.large)
            .frame(width: taille, height: taille)
            .background(Color.Contrat.primarySoft, in: .circle)
            .accessibilityHidden(true)
    }
}

/// Une adresse e-mail se coupe après son arobase, jamais au milieu d'un mot.
func adresseSecable(_ e: String) -> String { e.replacingOccurrences(of: "@", with: "@\u{200B}") }

/// Deux réponses à une question, côte à côte : la réserve à gauche, l'accord à droite.
struct DeuxReponses: View {
    @Environment(\.dynamicTypeSize) private var tailleTexte
    let non: String
    let oui: String
    /// Ce dont il s'agit, pour VoiceOver : plusieurs cartes portent les mêmes mots.
    let quoi: String
    var plein = true
    let refuser: () -> Void
    let accepter: () -> Void

    var body: some View {
        let l = tailleTexte.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 8)) : AnyLayout(HStackLayout(spacing: 8))
        l {
            Button(action: refuser) { Text(non).frame(maxWidth: .infinity) }.buttonStyle(.pwaContour).accessibilityLabel("\(non), \(quoi)")
            if plein { Button(action: accepter) { Text(oui).frame(maxWidth: .infinity) }.buttonStyle(.pwaPlein).accessibilityLabel("\(oui), \(quoi)") }
            else { Button(action: accepter) { Text(oui).frame(maxWidth: .infinity) }.buttonStyle(.pwaTrait).accessibilityLabel("\(oui), \(quoi)") }
        }
        .controlSize(.small)
    }
}

extension String {
    /// « mercredi 30 décembre » en tête d'un groupe : « Mercredi 30 décembre ».
    var capitalisePremiere: String { prefix(1).uppercased() + dropFirst() }
}
