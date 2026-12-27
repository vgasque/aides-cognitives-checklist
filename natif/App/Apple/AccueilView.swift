import SwiftUI
import AidesModele
import AidesBibliotheque

/// L'ACCUEIL, un lanceur (A606, A911) : les sessions en cours, l'Accès direct, les collections
/// gardées en tête, puis les récents. Rien d'autre : le répertoire complet est dans « Bibliothèque ».
/// Aucun bandeau (A908).
struct AccueilView: View {
    @Environment(Bibliotheque.self) private var bibliotheque

    var body: some View {
        NavigationStack {
            let cat = bibliotheque.catalogue
            let enCours = bibliotheque.visibles.filter { bibliotheque.session(pour: $0) != nil }
            let direct = cat.accesDirect
            let tete = bibliotheque.collections.filter(\.enTete)
            let recents = cat.recents().filter { !bibliotheque.estEpingle($0.id) }
            List {
                if !bibliotheque.illisibles.isEmpty {
                    // Un fichier n'a pas pu être relu : il est gardé à part, jamais remplacé — l'app le dit (seule
                    // exception au « aucun bandeau » d'A908 : c'est un état du système, pas une annonce).
                    Section {
                        Label {
                            Text("Une partie de vos données n’a pas pu être relue (\(bibliotheque.illisibles.joined(separator: ", "))). Le fichier est gardé à part sur l’appareil, rien n’a été effacé.")
                        } icon: { Image(systemName: "exclamationmark.triangle.fill") }
                        .font(.callout)
                        .foregroundStyle(.orange)
                    }
                }
                if !enCours.isEmpty {
                    Section("Sessions") {
                        ForEach(enCours) { a in lien(.aide(a)) }
                    }
                }
                Section {
                    if direct.isEmpty {
                        Text("Épinglez une aide ou un protocole pour le retrouver ici d'un toucher : maintenez sa rangée, puis « Mettre en accès direct ».")
                            .font(.callout).foregroundStyle(.secondary)
                    }
                    ForEach(direct) { lien($0) }
                } header: {
                    HStack { Text("Accès direct"); Spacer(); Text("\(direct.count)").monospacedDigit() }
                }
                ForEach(tete) { c in
                    Section(c.nom) {
                        let els = cat.elements(de: c)
                        if els.isEmpty { Text("Collection vide").foregroundStyle(.secondary) }
                        ForEach(els) { lien($0) }
                    }
                }
                if !recents.isEmpty {
                    Section("Récents") { ForEach(recents) { lien($0) } }
                }
            }
            .navigationTitle("Accueil")
            .navigationDestination(for: String.self) { DetailElement(id: $0) }
        }
    }

    private func lien(_ e: Element) -> some View {
        NavigationLink(value: e.id) { RangeeElement(element: e) }
            .actionsElement([e.id])
    }
}

/// Une page de texte rédigé, en attendant le lot 5 (le mini-Markdown complet, ses tableaux, ses
/// images et ses vidéos) : le texte sans balises, le gras gardé.
struct ProtocoleView: View {
    let protocole: Protocole
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text(protocole.titre.isEmpty ? "Sans titre" : protocole.titre).font(.largeTitle.bold())
                HStack(spacing: 8) {
                    if !protocole.commun.code.isEmpty { Text(protocole.commun.code).monospaced() }
                    Text(protocole.commun.statut.mot)
                    if !protocole.commun.valideLe.isEmpty { Text("· \(protocole.commun.valideLe)") }
                }
                .font(.subheadline).foregroundStyle(.secondary)
                ForEach(Array(paragraphes.enumerated()), id: \.offset) { _, p in
                    Text(Markdown.attribue(p)).textSelection(.enabled)
                }
            }
            .padding()
            .frame(maxWidth: 738, alignment: .leading)   // la largeur de lecture de la PWA (A1524)
            .frame(maxWidth: .infinity)
        }
        .navigationTitle(protocole.titre)
        #if !os(macOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }

    private var paragraphes: [String] {
        protocole.texte.components(separatedBy: "\n\n")
            .map { TexteRedige.sansBalises($0).trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }
}
