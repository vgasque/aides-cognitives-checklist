import SwiftUI
import AidesBibliotheque
import AidesModele

/// L'écran d'entrée d'une aide : ce qu'elle est, quand l'utiliser, et « Démarrer ».
struct AideView: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    let aide: Aide
    @State private var enSession = false
    @State private var guide = false
    @State private var toutVoir = false

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Text(aide.titre).font(.largeTitle.bold())
                    HStack(spacing: 8) {
                        if !aide.commun.discriminant.isEmpty {
                            Text(aide.commun.discriminant)
                                .font(.subheadline.weight(.semibold))
                                .padding(.horizontal, 10).padding(.vertical, 4)
                                .glassEffect(.regular, in: .capsule)
                        }
                        if !aide.commun.code.isEmpty { Text(aide.commun.code).monospaced() }
                        Text(aide.commun.statut.mot)
                        if !aide.commun.valideLe.isEmpty { Text("· \(aide.commun.valideLe)") }
                    }
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                }
                .padding(.bottom, 12)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())

                let vive = bibliotheque.session(pour: aide)
                HStack(spacing: 10) {
                    Button {
                        _ = bibliotheque.demarrer(aide)
                        enSession = true
                        Task { await Alarmes.demander() }
                    } label: {
                        Label(vive == nil ? "Démarrer" : (vive!.exercice ? "Reprendre l’exercice" : "Reprendre la session"),
                              systemImage: "play.fill")
                            .labelStyle(.titleAndIcon)
                            .font(.title3.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.glassProminent)
                    if vive == nil {
                        // A963 : une porte « ▲ Exercice » — le choix démarre, aucun état armé ; l'exercice guidé (A467) à côté.
                        Menu {
                            Button("Exercice", systemImage: "graduationcap") {
                                _ = bibliotheque.demarrer(aide, exercice: true)
                                guide = false
                                enSession = true
                                Task { await Alarmes.demander() }
                            }
                            Button("Exercice guidé", systemImage: "hand.point.up.left") {
                                _ = bibliotheque.demarrer(aide, exercice: true)
                                guide = true
                                enSession = true
                                Task { await Alarmes.demander() }
                            }
                        } label: {
                            Label("Exercice", systemImage: "graduationcap.fill")
                                .labelStyle(.titleAndIcon)
                                .font(.title3.weight(.semibold))
                                .frame(minHeight: 44)
                        }
                        .buttonStyle(.glass)
                    }
                }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            }
            // Sa propre section : dans celle des boutons (rangées sans marge), la carte passait sous « Démarrer ».
            if let derniere = bibliotheque.historique.first(where: { $0.aideId == aide.id }) {
                Section {
                    NavigationLink {
                        CompteRenduView(session: derniere, aide: aide)
                    } label: {
                        let f = derniere.etapesFaites(aide)
                        LabeledContent(derniere.exercice ? "Dernier exercice" : "Dernière session",
                                       value: "\(derniere.debut.formatted(date: .abbreviated, time: .shortened)) · \(f.faites) étape\(f.faites > 1 ? "s" : "") cochée\(f.faites > 1 ? "s" : "") sur \(f.total)")
                    }
                }
            }

            let criteres = aide.items(role: .critere)
            if !criteres.isEmpty {
                Section("Quand l'utiliser") { Criteres(items: criteres) }
            }
            let memoire = aide.items.filter(\.memoire)
            if !memoire.isEmpty {
                Section("Ne pas oublier") { ForEach(memoire) { LigneItem(item: $0) } }
            }
            liste("À surveiller", .surveiller)
            liste("Repères posologiques", .repere)
            liste("Diagnostics différentiels", .differentiel)

            Section {
                Button { toutVoir = true } label: { Label("Tout voir : Liste · Page · Schéma", systemImage: "list.bullet.rectangle") }
            }
            Section("Prise en charge") {
                ForEach(aide.blocs.filter { $0.nature != .revue }) { b in
                    Label {
                        Text(b.nature == .decision ? (b.question ?? b.titre) : b.titre)
                    } icon: {
                        Image(systemName: b.nature == .decision ? "arrow.triangle.branch" : "checklist")
                    }
                }
            }
            if !aide.excursions.isEmpty {
                Section("À tout moment") {
                    ForEach(aide.excursions, id: \.cible) { Label($0.libelle, systemImage: "bolt.fill") }
                }
            }
            if !aide.local.isEmpty {
                Section("Contexte local") { Text(aide.local) }
            }
        }
        #if os(iOS)
        .listStyle(.insetGrouped)
        .navigationBarTitleDisplayMode(.inline)
        .fullScreenCover(isPresented: $enSession) { SessionView(aideId: aide.id, guide: guide) }
        .fullScreenCover(isPresented: $toutVoir) { ToutVoirView(aideId: aide.id) }
        #else
        .sheet(isPresented: $enSession) { SessionView(aideId: aide.id, guide: guide).frame(minWidth: 720, minHeight: 640) }
        .sheet(isPresented: $toutVoir) { ToutVoirView(aideId: aide.id).frame(minWidth: 760, minHeight: 680) }
        #endif
    }

    @ViewBuilder
    private func liste(_ titre: String, _ role: Role) -> some View {
        let items = aide.items(role: role)
        if !items.isEmpty {
            Section(titre) { ForEach(items) { LigneItem(item: $0) } }
        }
    }
}

/// Les critères d'entrée, en groupes à règle dite en mots (A1305). L'app recopie, elle ne coche
/// ni n'additionne.
struct Criteres: View {
    let items: [Item]
    var body: some View {
        ForEach(items) { it in
            if let g = it.groupe {
                VStack(alignment: .leading, spacing: 2) {
                    Text(it.faire).font(.headline)
                    Text(regle(g)).font(.caption).foregroundStyle(.secondary)
                }
            } else {
                LigneItem(item: it)
            }
        }
    }

    private func regle(_ g: RegleGroupe) -> String {
        switch g {
        case .tous: "Tous"
        case .unSeul: "Un seul suffit"
        case .auMoins(let n): "Au moins \(n)"
        case .selonTranche: "Selon la tranche"
        case .score(let s): s.map { "Score · seuil \($0)" } ?? "Score"
        }
    }
}

/// Une ligne de contenu : le registre en mot, le texte, la réponse attendue, ★ et ×2.
struct LigneItem: View {
    let item: Item
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            PastilleNiveau(item.niveau)
            Text(Markdown.attribue(item.faire))
                .font(.body.weight(item.niveau == .ordinaire ? .regular : .semibold))
            if !item.attendu.isEmpty {
                Text(item.attendu).font(.callout.monospaced()).foregroundStyle(.secondary)
            }
            if item.memoire || item.doubleControle {
                HStack(spacing: 10) {
                    if item.memoire { Label("De mémoire", systemImage: "star.fill") }
                    if item.doubleControle { Label("Double contrôle", systemImage: "person.2.fill") }
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
