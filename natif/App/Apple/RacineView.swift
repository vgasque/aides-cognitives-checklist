import SwiftUI
import AidesModele

/// La structure de l'app : une liste et une aide. Sur iPhone, une pile ; sur iPad et Mac, deux
/// colonnes — c'est `NavigationSplitView` qui décide, pas l'app (design natif).
struct RacineView: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @State private var selection: String?
    @State private var recherche = ""

    var body: some View {
        NavigationSplitView {
            List(selection: $selection) {
                let enCours = filtrees.filter { bibliotheque.session(pour: $0) != nil }
                if !enCours.isEmpty {
                    Section("En cours") {
                        ForEach(enCours) { RangeeAide(aide: $0, enCours: true).tag($0.id) }
                    }
                }
                Section("Aides") {
                    ForEach(filtrees) { RangeeAide(aide: $0, enCours: false).tag($0.id) }
                }
            }
            .navigationTitle("Aides cognitives")
            .searchable(text: $recherche, prompt: "Rechercher une aide")
            .overlay {
                if filtrees.isEmpty {
                    ContentUnavailableView.search(text: recherche)
                }
            }
            #if os(macOS)
            .navigationSplitViewColumnWidth(min: 260, ideal: 300)
            #endif
        } detail: {
            if let aide = bibliotheque.aide(selection) {
                AideView(aide: aide)
                    .id(aide.id)
            } else {
                ContentUnavailableView("Choisissez une aide", systemImage: "cross.case",
                                       description: Text("Elle s'ouvre ici, prête à démarrer."))
            }
        }
    }

    private var filtrees: [Aide] {
        let q = recherche.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return bibliotheque.visibles }
        return bibliotheque.visibles.filter {
            $0.titre.localizedStandardContains(q) || $0.commun.code.localizedStandardContains(q)
                || $0.commun.discriminant.localizedStandardContains(q)
        }
    }
}

struct RangeeAide: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    let aide: Aide
    let enCours: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(aide.titre).font(.body.weight(.semibold)).lineLimit(2)
            HStack(spacing: 6) {
                if !aide.commun.discriminant.isEmpty { Text(aide.commun.discriminant) }
                if !aide.commun.code.isEmpty { Text(aide.commun.code).monospaced() }
                if enCours { Label("Session en cours", systemImage: "circle.fill").foregroundStyle(.green) }
                else if aide.commun.statut != .validee { Text(aide.commun.statut.mot) }
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(.vertical, 2)
    }
}
