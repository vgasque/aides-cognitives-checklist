import SwiftUI
import WidgetKit

/// Le widget « Accès direct » (A2025) : les aides et protocoles épinglés, en lecture seule. Toucher un titre ouvre
/// l'élément par son lien d'application (A586) — donc avec les refus du lien : rien pendant une session (règle 11),
/// rien par-dessus un éditeur ouvert. Le widget ne lit qu'un instantané de titres écrit par l'app ; il n'agit sur rien.
struct AccesDirectWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: InstantaneAccesDirect.genre, provider: Fournisseur()) { e in
            VueAccesDirect(entrees: e.entrees)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Accès direct")
        .description("Vos aides et protocoles épinglés, à un toucher.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryRectangular])
    }

    struct Moment: TimelineEntry {
        var date: Date
        var entrees: [InstantaneAccesDirect.Entree]
    }

    /// Une seule entrée, jamais de rafraîchissement programmé : l'app recharge le widget quand l'Accès direct change.
    struct Fournisseur: TimelineProvider {
        func placeholder(in context: Context) -> Moment {
            Moment(date: .now, entrees: [.init(id: "x", titre: "Arrêt cardiaque", aide: true),
                                         .init(id: "y", titre: "Anaphylaxie", aide: true)])
        }
        func getSnapshot(in context: Context, completion: @escaping (Moment) -> Void) {
            let x = InstantaneAccesDirect.lire().entrees
            completion(x.isEmpty && context.isPreview ? placeholder(in: context) : Moment(date: .now, entrees: x))
        }
        func getTimeline(in context: Context, completion: @escaping (Timeline<Moment>) -> Void) {
            completion(Timeline(entries: [Moment(date: .now, entrees: InstantaneAccesDirect.lire().entrees)], policy: .never))
        }
    }
}

struct VueAccesDirect: View {
    @Environment(\.widgetFamily) private var famille
    let entrees: [InstantaneAccesDirect.Entree]

    private var combien: Int {
        switch famille {
        case .systemSmall: 1
        case .systemMedium: 4
        case .accessoryRectangular: 2
        default: 8
        }
    }

    var body: some View {
        if entrees.isEmpty {
            VStack(alignment: .leading, spacing: 4) {
                Text("Accès direct").font(.headline)
                Text("Épinglez une aide dans l'app pour la retrouver ici.").font(.caption).foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .widgetURL(URL(string: "aidescognitives://acces-direct"))
        } else {
            let liste = Array(entrees.prefix(combien))
            VStack(alignment: .leading, spacing: famille == .accessoryRectangular ? 2 : 6) {
                if famille != .accessoryRectangular {
                    Text("Accès direct").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                }
                if famille == .systemMedium {
                    LazyVGrid(columns: [GridItem(.flexible(), alignment: .leading), GridItem(.flexible(), alignment: .leading)],
                              alignment: .leading, spacing: 6) {
                        ForEach(liste) { rangee($0) }
                    }
                } else {
                    ForEach(liste) { rangee($0) }
                }
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            // Un petit widget et celui de l'écran verrouillé n'ont qu'une zone de toucher : l'élément seul, sinon la liste.
            .widgetURL(URL(string: liste.count == 1 ? "aidescognitives://a=\(liste[0].id)" : "aidescognitives://acces-direct"))
        }
    }

    /// Un titre et sa nature (une couleur n'est jamais seule, règle 8 : l'icône du protocole porte un nom lu).
    private func rangee(_ e: InstantaneAccesDirect.Entree) -> some View {
        Link(destination: URL(string: "aidescognitives://a=\(e.id)") ?? URL(string: "aidescognitives://")!) {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                if !e.aide { Image(systemName: "doc.text").accessibilityLabel("Protocole") }
                Text(e.titre.isEmpty ? "Sans titre" : e.titre)
                    .font(famille == .accessoryRectangular ? .caption : .subheadline.weight(.semibold))
                    .lineLimit(famille == .systemLarge ? 1 : 2)
            }
        }
    }
}
