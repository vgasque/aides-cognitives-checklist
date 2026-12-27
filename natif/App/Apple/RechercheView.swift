import SwiftUI
import AidesModele
import AidesBibliotheque

/// LA RECHERCHE : classée par pertinence (A735 : titre et code d'abord, mot entier avant
/// fragment), un extrait sur la meilleure ligne, la faute de frappe rattrapée et DITE (A739).
/// Les règles sont celles de la PWA, testées contre elle (`AidesBibliotheque`).
struct RechercheView: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @State private var requete = ""
    @State private var type: TypeMontre = .tout

    var body: some View {
        NavigationStack {
            let cat = bibliotheque.catalogue
            let filtre = Filtre(type: type)
            let directs = cat.liste(filtre, requete: requete)
            let correction = directs.isEmpty ? cat.correction(requete, filtre: filtre) : nil
            let resultats = correction.map { cat.liste(filtre, requete: $0) } ?? directs
            List {
                if let correction, !resultats.isEmpty {
                    Section {
                        Text("Aucun résultat pour « \(requete) » · affiché : « \(correction) »")
                            .font(.ui(Mesure.tItem, .medium, relativeTo: .callout)).foregroundStyle(Color.Contrat.ink2)
                    }
                }
                if !requete.trimmingCharacters(in: .whitespaces).isEmpty {
                    Section {
                        ForEach(resultats) { r in
                            NavigationLink(value: r.id) { RangeeElement(element: r.element, extrait: r.extrait) }
                                .actionsElement([r.id])
                        }
                    } header: {
                        if !resultats.isEmpty { Text("\(resultats.count) résultat\(resultats.count > 1 ? "s" : "")") }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.Contrat.amb)
            .overlay {
                if requete.trimmingCharacters(in: .whitespaces).isEmpty {
                    ContentUnavailableView("Rechercher", systemImage: "magnifyingglass",
                                           description: Text("Un titre, un code, un mot du contenu : une étape, une dose, un critère."))
                } else if resultats.isEmpty {
                    ContentUnavailableView.search(text: requete)
                }
            }
            .navigationTitle("Recherche")
            .searchable(text: $requete, prompt: "Aides et protocoles")
            .searchScopes($type) {
                Text("Tout").tag(TypeMontre.tout)
                Text("Aides").tag(TypeMontre.aides)
                Text("Protocoles").tag(TypeMontre.protocoles)
            }
            .navigationDestination(for: String.self) { DetailElement(id: $0) }
        }
    }
}
