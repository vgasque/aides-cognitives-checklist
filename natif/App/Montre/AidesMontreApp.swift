import SwiftUI
import WatchKit
import AidesBibliotheque
import AidesModele
import AidesMoteur

/// L'Apple Watch (lot 12, A2021) : d'abord le MIROIR des sessions de l'iPhone — le bloc courant, ses étapes, ses
/// réponses, les minuteurs et les compteurs, au poignet ; chaque geste est rejoué par l'iPhone sur sa session. Ensuite,
/// pour s'exercer sans iPhone, les aides d'exemple de la montre (sa propre bibliothèque, lot 0).
@main
struct AidesMontreApp: App {
    @State private var bibliotheque = Bibliotheque()
    @State private var pont = PontMontre.partage
    @State private var chemin: [CibleMontre] = []
    /// La session de l'iPhone déjà ouverte d'office : si l'on en revient, on n'y est pas renvoyé.
    @State private var ouverte: String?

    var body: some Scene {
        WindowGroup {
            NavigationStack(path: $chemin) {
                List {
                    if !pont.miroir.entrees.isEmpty {
                        Section("Sur l’iPhone") {
                            ForEach(pont.miroir.entrees) { e in
                                NavigationLink(value: CibleMontre.iphone(e.session.id)) {
                                    VStack(alignment: .leading) {
                                        Text(e.aideLue.titre).font(.headline).lineLimit(3)
                                        Label("En cours", systemImage: "circle.fill").font(.caption2).foregroundStyle(Color.Contrat.ok)
                                    }
                                }
                            }
                        }
                    }
                    Section(pont.miroir.entrees.isEmpty ? "Aides" : "Sur la montre") {
                        ForEach(bibliotheque.visibles) { aide in
                            NavigationLink(value: CibleMontre.montre(aide.id)) {
                                VStack(alignment: .leading) {
                                    Text(aide.titre).font(.headline).lineLimit(3)
                                    if bibliotheque.session(pour: aide) != nil {
                                        Label("En cours", systemImage: "circle.fill").font(.caption2).foregroundStyle(Color.Contrat.ok)
                                    }
                                }
                            }
                        }
                    }
                }
                .navigationTitle("Aides")
                .navigationDestination(for: CibleMontre.self) { c in
                    switch c {
                    case .iphone(let id): MontreMiroirView(sessionId: id)
                    case .montre(let id): MontreSessionView(aideId: id)
                    }
                }
            }
            .environment(bibliotheque)
            .environment(pont)
            .tint(Color.Contrat.act)
            .task { pont.activer() }
            // Une session est en cours sur l'iPhone : la montre s'ouvre dessus (A2061).
            .onChange(of: pont.miroir.entrees.first?.session.id, initial: true) { _, id in
                guard let id, id != ouverte else { return }
                ouverte = id
                if chemin.isEmpty { chemin = [.iphone(id)] }
            }
        }
    }
}

enum CibleMontre: Hashable { case iphone(String), montre(String) }

/// Une session de l'iPhone, au poignet. L'horloge du poignet avance la copie ; l'échéance d'un minuteur se sent.
struct MontreMiroirView: View {
    @Environment(PontMontre.self) private var pont
    let sessionId: String

    var body: some View {
        if let e = pont.miroir.entrees.first(where: { $0.session.id == sessionId }) {
            MontreDeroule(aide: e.aideLue, session: e.session, horsPortee: !pont.joignable,
                          avancer: { t in pont.avancer(t) },
                          empreinte: { m, t in pont.empreinte(session: e.session.id, minuteur: m, t: t) }) { g, t in
                pont.envoyer(GesteDate(session: e.session.id, aide: e.session.aideId, geste: g, t: t))
            }
        } else {
            ContentUnavailableView("Session terminée", systemImage: "checkmark.circle",
                                   description: Text("Elle n’est plus en cours sur l’iPhone."))
        }
    }
}

/// Une aide déroulée sur la montre seule (sans iPhone).
struct MontreSessionView: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    let aideId: String

    var body: some View {
        if let aide = bibliotheque.aideEnSession(aideId), let s = bibliotheque.session(pour: aide) {
            MontreDeroule(aide: aide, session: s,
                          avancer: { t in
                              guard s.minuteurs.values.contains(where: { $0.enMarche }) else { return [] }
                              var echus: [String] = []
                              bibliotheque.modifier(aide) { echus = $0.avancer(aide: aide, t: t) }
                              return echus
                          },
                          empreinte: { m, t in
                              var x = bibliotheque.session(pour: aide) ?? s
                              x.avancer(aide: aide, t: t)
                              return x.empreinte(minuteur: m, aide: aide)
                          }) { g, t in
                bibliotheque.modifier(aide) { _ = $0.appliquer(g, aide: aide, t: t) }
            }
        } else if let aide = bibliotheque.aide(aideId) {
            ProgressView().onAppear { _ = bibliotheque.demarrer(aide) }
        }
    }
}
