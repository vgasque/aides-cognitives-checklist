import SwiftUI
import AidesModele
import AidesBibliotheque

/// « Essayer » depuis l'éditeur (A390, A520, A2006) : le brouillon, tel qu'il est à l'instant, déroulé comme une vraie
/// aide — son entrée, « Démarrer l'essai », le mode crise, la Conduite, « Tout voir » — sans rien écrire. Tout vit dans
/// une bibliothèque jetable et sous une horloge à elle (`Horloge(essai:)`), qui sonne mais ne pose ni notification, ni
/// alarme vitale, ni activité en direct : les vraies sessions de l'utilisateur ne voient jamais l'essai. « Fin » ramène
/// à l'entrée, d'où l'on rejoue ; « Fermer » revient à l'éditeur, et le dossier de l'essai part.
struct EssaiAide: View {
    @Environment(\.dismiss) private var fermer
    @State private var bib: Bibliotheque
    @State private var horloge = Horloge(essai: true)
    private let aide: Aide

    init(aide: Aide, categories: [Categorie]) {
        self.aide = aide
        _bib = State(initialValue: Bibliotheque.essai(aide, categories: categories))
    }

    var body: some View {
        NavigationStack {
            AideView(aide: aide)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Fermer") { fermer() }.font(.ui(Mesure.tBody, .bold))
                    }
                }
                .safeAreaInset(edge: .top, spacing: 0) {
                    // Le bandeau ne se confond pas avec une vraie aide : un glyphe et des mots, en gris (rien n'est à
                    // craindre, rien n'est enregistré).
                    HStack(spacing: 6) {
                        Image(systemName: "play.circle").accessibilityHidden(true)
                        Text("Essai\u{00A0}· rien n’est enregistré")
                    }
                    .font(.ui(Mesure.tMeta, .semibold, relativeTo: .footnote))
                    .foregroundStyle(Color.Contrat.ink2)
                    .frame(maxWidth: .infinity, minHeight: 32)
                    .background(Color.Contrat.amb2)
                    .accessibilityElement(children: .combine)
                }
        }
        .environment(bib)
        .environment(horloge)
        .environment(\.essai, true)
        .tint(Color.Contrat.act)
        .task { horloge.lancer(bib) }
        .aLaFermeture {   // pas sous la session en plein écran de l'essai : à sa vraie fermeture
            horloge.arreter()
            Son.partage.arreterMetronome()
            bib.effacerEssai()
        }
    }
}
