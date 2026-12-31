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
    @Environment(\.scenePhase) private var phase

    var body: some Scene {
        WindowGroup {
            NavigationStack(path: $chemin) {
                List {
                    // Toujours dite (A2066) : une montre qui ne sait pas ne montre pas ses propres aides comme si rien n'était en cours.
                    Section("Sur l’iPhone") {
                        if pont.miroir.entrees.isEmpty || pont.lourd { EtatIPhone(etat: pont.etat, lourd: pont.lourd) }
                        ForEach(pont.miroir.entrees) { e in
                            NavigationLink(value: CibleMontre.iphone(e.session.id)) {
                                VStack(alignment: .leading) {
                                    Text(e.aideLue.titre).font(.headline).lineLimit(3)
                                    Label(e.session.exercice ? "Exercice en cours" : "En cours", systemImage: "circle.fill").font(.caption2).foregroundStyle(Color.Contrat.ok)
                                }
                            }
                        }
                    }
                    Section("Sur la montre") {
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
            // À l'ouverture et à chaque retour à l'écran, la montre demande ; tant qu'elle n'a pas de réponse, elle redemande.
            .task(id: phase) {
                guard phase == .active else { return }
                pont.demander()
                while !Task.isCancelled {
                    try? await Task.sleep(for: .seconds(4))
                    if !Task.isCancelled, pont.etat != .repondu { pont.demander() }
                }
            }
            // Une session est en cours sur l'iPhone : la montre s'ouvre dessus (A2061).
            .onChange(of: pont.miroir.entrees.first?.session.id, initial: true) { _, id in
                guard let id, id != ouverte else { return }
                ouverte = id
                if chemin.isEmpty { chemin = [.iphone(id)] }
            }
        }
    }
}

/// Ce que la montre sait de l'iPhone quand elle n'a pas de session à montrer.
private struct EtatIPhone: View {
    @Environment(PontMontre.self) private var pont
    let etat: PontMontre.Etat
    let lourd: Bool
    var body: some View {
        Button { Poignet.jouer(.click); pont.demander() } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(mots.0).font(.headline)
                Text(mots.1).font(.footnote).foregroundStyle(.secondary)
            }
        }
        .accessibilityHint("Redemander à l’iPhone")
    }
    private var mots: (String, String) {
        if lourd { return ("Session trop longue", "Une aide est trop longue pour la montre. Suivez-la sur l’iPhone.") }
        return switch etat {
        case .cherche: ("Recherche…", "La montre interroge l’iPhone.")
        case .repondu: ("Aucune session", "Démarrez une aide sur l’iPhone\u{00A0}: elle s’affiche ici.")
        case .horsPortee: ("iPhone injoignable", "Rapprochez-le, puis touchez ici.")
        case .versions: ("Versions différentes", "Mettez à jour l’app sur l’iPhone et sur la montre.")
        case .verrouille: ("iPhone verrouillé", "Déverrouillez-le une fois depuis son démarrage.")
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
                          battement: { t in pont.battre(session: sessionId, t: t) },
                          empreinte: { m, t in pont.empreinte(session: e.session.id, minuteur: m, t: t) }) { g, t in
                pont.envoyer(GesteDate(session: e.session.id, aide: e.session.aideId, geste: g, t: t))
            }
        } else {
            // Terminée, ou trop lourde pour la montre (`MiroirMontre.tailleMax`) : la montre ne sait pas laquelle des deux.
            ContentUnavailableView("Plus de session ici", systemImage: "iphone",
                                   description: Text("Elle est terminée, ou se poursuit sur l’iPhone."))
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
                          battement: { t in bibliotheque.battre(aideId, t: t) },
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
