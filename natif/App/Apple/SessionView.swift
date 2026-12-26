import SwiftUI
import AidesBibliotheque
import AidesModele
import AidesMoteur

/// LE MODE CRISE. Rien ne l'interrompt (règle 11) : aucune fenêtre, aucune synchro, aucun
/// défilement imposé. Le bloc courant au centre, les instruments (minuteurs, compteurs) en verre
/// au bas de l'écran, sous le pouce.
struct SessionView: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(\.dismiss) private var fermer
    let aideId: String
    @State private var echus: Set<String> = []
    @State private var confirmerFin = false
    @State private var alarme = 0

    var body: some View {
        if let aide = bibliotheque.aide(aideId), let s = bibliotheque.session(pour: aide) {
            NavigationStack {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        if s.dansUneComplication { bandeauComplication(aide) }
                        if let bloc = s.blocCourant(aide) {
                            BlocView(aide: aide, session: s, bloc: bloc)
                        } else {
                            ContentUnavailableView("Fin du parcours", systemImage: "flag.checkered")
                        }
                    }
                    .padding()
                    .frame(maxWidth: 760)
                    .frame(maxWidth: .infinity)
                }
                .safeAreaInset(edge: .bottom) {
                    InstrumentsView(aide: aide, session: s, echus: echus)
                }
                .navigationTitle(aide.titre)
                #if os(iOS)
                .navigationBarTitleDisplayMode(.inline)
                #endif
                .toolbar { barre(aide) }
                .confirmationDialog("Terminer la session ?", isPresented: $confirmerFin, titleVisibility: .visible) {
                    Button("Terminer", role: .destructive) { bibliotheque.terminer(aide); fermer() }
                    Button("Poursuivre", role: .cancel) {}
                } message: {
                    Text("Le parcours, les coches et les minuteurs de cette session s'arrêtent.")
                }
            }
            .sensoryFeedback(.warning, trigger: alarme)
            .task { await battre(aide) }
        } else {
            ContentUnavailableView("Session terminée", systemImage: "checkmark.circle")
                .onAppear { fermer() }
        }
    }

    /// L'horloge du mode crise : fait avancer les minuteurs et sonne à l'échéance.
    private func battre(_ aide: Aide) async {
        while !Task.isCancelled {
            var nouveaux: [String] = []
            bibliotheque.modifier(aide) { nouveaux = $0.avancer(aide: aide, t: .now) }
            if !nouveaux.isEmpty {
                echus.formUnion(nouveaux)
                alarme += 1
                Alarme.sonner()
            }
            try? await Task.sleep(for: .milliseconds(250))
        }
    }

    @ToolbarContentBuilder
    private func barre(_ aide: Aide) -> some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button("Accueil", systemImage: "chevron.down") { fermer() }
        }
        ToolbarItem(placement: .primaryAction) {
            Menu("Plus", systemImage: "ellipsis") {
                Button("Horodater", systemImage: "clock.badge.checkmark") {
                    bibliotheque.modifier(aide) { $0.horodater(t: .now) }
                }
                if !aide.excursions.isEmpty {
                    Section("À tout moment") {
                        ForEach(aide.excursions, id: \.cible) { cx in
                            Button(cx.libelle, systemImage: "bolt.fill") {
                                bibliotheque.modifier(aide) { _ = $0.ouvrirComplication(cx.cible, aide: aide, t: .now) }
                            }
                        }
                    }
                }
                Divider()
                Button("Terminer la session…", systemImage: "stop.fill", role: .destructive) { confirmerFin = true }
            }
        }
    }

    private func bandeauComplication(_ aide: Aide) -> some View {
        HStack {
            Label("Complication", systemImage: "bolt.fill").font(.headline)
            Spacer()
            Button("Reprendre", systemImage: "arrow.uturn.backward") {
                bibliotheque.modifier(aide) { _ = $0.reprendre(aide: aide, t: .now) }
            }
            .buttonStyle(.glassProminent)
        }
        .padding()
        .glassEffect(.regular.tint(.orange.opacity(0.25)), in: .rect(cornerRadius: 20))
    }
}

/// Le bloc courant : ses étapes à cocher, ou sa question et ses réponses.
struct BlocView: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    let aide: Aide
    let session: Session
    let bloc: Bloc

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if !bloc.phase.isEmpty {
                Text(bloc.phase.uppercased()).font(.caption.weight(.bold)).foregroundStyle(.secondary)
            }
            Text(bloc.titre).font(.title.bold())

            ForEach(session.jalonsAtteints(aide), id: \.self) { j in
                HStack(alignment: .top) {
                    Image(systemName: "flag.fill")
                    Text(Markdown.attribue(j.texte))
                    Spacer(minLength: 0)
                    if !j.renvoi.isEmpty {
                        Button("Ouvrir", systemImage: "bolt.fill") {
                            bibliotheque.modifier(aide) { _ = $0.ouvrirComplication(j.renvoi, aide: aide, t: .now) }
                        }
                        .buttonStyle(.glass)
                    }
                }
                .foregroundStyle(.orange)
                .padding()
                .glassEffect(.regular.tint(.orange.opacity(0.15)), in: .rect(cornerRadius: 16))
            }

            if bloc.nature == .decision {
                decision
            } else {
                etapes
            }
        }
    }

    private var decision: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(bloc.question ?? "").font(.title2.weight(.semibold))
            ForEach(Array((bloc.options ?? []).enumerated()), id: \.offset) { i, o in
                Button {
                    bibliotheque.modifier(aide) { _ = $0.choisir(i, aide: aide, t: .now) }
                } label: {
                    HStack {
                        Text(o.libelle).font(.title3.weight(.semibold)).multilineTextAlignment(.leading)
                        Spacer()
                        Image(systemName: "chevron.right")
                    }
                    .frame(maxWidth: .infinity, minHeight: 56)
                }
                .buttonStyle(.glass)
                .disabled(o.cible == nil)
            }
        }
    }

    private var etapes: some View {
        let items = aide.items(du: bloc)
        let p = session.progression(aide)
        return VStack(alignment: .leading, spacing: 10) {
            ForEach(Array(items.enumerated()), id: \.element.id) { i, it in
                EtapeRangee(item: it, cochee: session.estCochee(i)) {
                    bibliotheque.modifier(aide) { $0.basculer(i, aide: aide, t: .now) }
                }
            }
            if bloc.suivant != nil || session.dansUneComplication {
                Button {
                    bibliotheque.modifier(aide) { _ = $0.continuer(aide: aide, t: .now) }
                } label: {
                    Text(p.faites < p.total ? "Continuer · \(p.total - p.faites) restante\(p.total - p.faites > 1 ? "s" : "")" : "Continuer")
                        .font(.title3.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 52)
                }
                .buttonStyle(.glassProminent)
                .padding(.top, 6)
            }
        }
    }
}

/// Une étape : toute la rangée se coche (cible ≥ 44 pt), le registre est dit en mot.
struct EtapeRangee: View {
    let item: Item
    let cochee: Bool
    let basculer: () -> Void

    var body: some View {
        Button(action: basculer) {
            HStack(alignment: .top, spacing: 14) {
                Image(systemName: cochee ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(cochee ? Color.green : Color.secondary)
                    .contentTransition(.symbolEffect(.replace))
                VStack(alignment: .leading, spacing: 4) {
                    PastilleNiveau(item.niveau)
                    Text(Markdown.attribue(item.faire))
                        .font(.title3.weight(item.niveau == .ordinaire ? .regular : .semibold))
                        .strikethrough(cochee && item.niveau == .ordinaire, color: .secondary)
                        .multilineTextAlignment(.leading)
                    if !item.attendu.isEmpty {
                        Text(item.attendu).font(.callout.monospaced()).foregroundStyle(.secondary)
                    }
                    if item.doubleControle {
                        Label("Double contrôle", systemImage: "person.2.fill").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .background(.background.secondary, in: .rect(cornerRadius: 16))
        .overlay {
            if item.niveau != .ordinaire {
                RoundedRectangle(cornerRadius: 16).strokeBorder(item.niveau.couleur.opacity(0.6), lineWidth: 2)
            }
        }
        .accessibilityAddTraits(cochee ? .isSelected : [])
        .sensoryFeedback(.selection, trigger: cochee)
    }
}
