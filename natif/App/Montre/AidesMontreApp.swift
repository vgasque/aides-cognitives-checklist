import SwiftUI
import AidesBibliotheque
import AidesModele
import AidesMoteur

/// L'Apple Watch : la session au poignet — le bloc courant, ses étapes, les minuteurs.
/// Lot 0 : la montre a sa propre bibliothèque (les exemples). Le miroir de la session de l'iPhone
/// (WatchConnectivity) est le lot 12.
@main
struct AidesMontreApp: App {
    @State private var bibliotheque = Bibliotheque()

    var body: some Scene {
        WindowGroup {
            NavigationStack {
                List(bibliotheque.visibles) { aide in
                    NavigationLink(value: aide.id) {
                        VStack(alignment: .leading) {
                            Text(aide.titre).font(.headline).lineLimit(3)
                            if bibliotheque.session(pour: aide) != nil {
                                Label("En cours", systemImage: "circle.fill").font(.caption2).foregroundStyle(.green)
                            }
                        }
                    }
                }
                .navigationTitle("Aides")
                .navigationDestination(for: String.self) { id in MontreSessionView(aideId: id) }
            }
            .environment(bibliotheque)
        }
    }
}

struct MontreSessionView: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    let aideId: String
    @State private var alarme = 0

    var body: some View {
        if let aide = bibliotheque.aideEnSession(aideId), let s = bibliotheque.session(pour: aide) {
            TabView {
                bloc(aide, s)
                instruments(aide, s)
            }
            .tabViewStyle(.verticalPage)
            .navigationTitle(aide.commun.code.isEmpty ? aide.titre : aide.commun.code)
            .sensoryFeedback(.warning, trigger: alarme)
            .task {
                while !Task.isCancelled {
                    var echus: [String] = []
                    bibliotheque.modifier(aide) { echus = $0.avancer(aide: aide, t: .now) }
                    if !echus.isEmpty { alarme += 1; Alarme.sonner() }
                    try? await Task.sleep(for: .milliseconds(500))
                }
            }
        } else if let aide = bibliotheque.aide(aideId) {
            ProgressView().onAppear { _ = bibliotheque.demarrer(aide) }
        }
    }

    @ViewBuilder
    private func bloc(_ aide: Aide, _ s: Session) -> some View {
        if let b = s.blocCourant(aide) {
            List {
                Section(b.titre) {
                    if b.nature == .decision {
                        Text(b.question ?? "").font(.headline)
                        ForEach(Array((b.options ?? []).enumerated()), id: \.offset) { i, o in
                            Button(o.libelle) { bibliotheque.modifier(aide) { _ = $0.choisir(i, aide: aide, t: .now) } }
                        }
                    } else {
                        ForEach(Array(aide.items(du: b).enumerated()), id: \.element.id) { i, it in
                            Button {
                                bibliotheque.modifier(aide) { $0.basculer(i, aide: aide, t: .now) }
                            } label: {
                                HStack(alignment: .top) {
                                    Image(systemName: s.estCochee(i) ? "checkmark.circle.fill" : "circle")
                                        .foregroundStyle(s.estCochee(i) ? .green : .secondary)
                                    VStack(alignment: .leading) {
                                        PastilleNiveau(it.niveau)
                                        Text(Markdown.attribue(it.faire))
                                    }
                                }
                            }
                        }
                        if b.suivant != nil || s.dansUneComplication {
                            Button("Continuer") { bibliotheque.modifier(aide) { _ = $0.continuer(aide: aide, t: .now) } }
                                .buttonStyle(.glassProminent)
                        }
                    }
                }
            }
        }
    }

    private func instruments(_ aide: Aide, _ s: Session) -> some View {
        List {
            ForEach(aide.minuteurs) { m in
                TimelineView(.periodic(from: .now, by: 1)) { ctx in
                    Button {
                        bibliotheque.modifier(aide) { x in
                            if x.minuteurs[m.id]?.enMarche == true { x.pause(m.id, t: .now) }
                            else { if x.estEchu(m.id, aide: aide) { x.remettre(m.id) }; x.demarrer(m.id, t: .now) }
                        }
                    } label: {
                        VStack(alignment: .leading) {
                            Text(m.court ?? m.libelle).font(.caption)
                            Text(duree(m.nature == .cycle ? (s.restant(m.id, aide: aide, t: ctx.date) ?? 0).rounded(.up) : s.ecoule(m.id, t: ctx.date)))
                                .font(.title2.monospacedDigit().bold())
                        }
                        .foregroundStyle(s.estEchu(m.id, aide: aide) ? .red : .primary)
                    }
                }
            }
            ForEach(aide.compteurs) { c in
                Button {
                    bibliotheque.modifier(aide) { $0.incrementer(c.id, aide: aide, t: .now) }
                } label: {
                    HStack {
                        Text(c.court ?? c.libelle).font(.caption)
                        Spacer()
                        Text("\(s.compteurs[c.id] ?? c.depart)").font(.title2.monospacedDigit().bold())
                        Image(systemName: "plus.circle.fill")
                    }
                }
            }
        }
    }
}
