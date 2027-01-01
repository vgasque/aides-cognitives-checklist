import SwiftUI
import WatchKit
import WidgetKit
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
    @State private var alarmes = AlarmesMontre.partage
    @State private var notifications = NotificationsMontre.partage
    @State private var chemin: [CibleMontre] = []
    /// La session de l'iPhone déjà ouverte d'office : si l'on en revient, on n'y est pas renvoyé tant que l'app reste à l'écran.
    @State private var ouverte: String?
    /// L'activité en direct a été touchée avant que l'iPhone ait dit quelle session est en cours : elle s'ouvrira dès qu'il répond.
    @State private var attendue = false
    /// L'app a quitté l'écran : au retour, c'est la session qu'on vient lire.
    @State private var partie = false
    @Environment(\.scenePhase) private var phase

    init() { NotificationsMontre.partage.brancher() }

    /// Ouvre la session en cours sur l'iPhone (A2127). `touchee` : depuis l'activité en direct, quoi que la montre montrait ; sinon,
    /// seulement depuis la liste ou une session finie.
    private func ouvrirSession(touchee: Bool) {
        let vives = pont.miroir.entrees.map(\.session)
        if case .iphone(let id)? = chemin.last, vives.contains(where: { $0.id == id }) { attendue = false; return }
        // Plusieurs sessions : la dernière démarrée.
        guard let s = vives.max(by: { $0.debut < $1.debut }) else { attendue = attendue || touchee; return }
        var libre = chemin.isEmpty
        if case .iphone? = chemin.last { libre = true }   // « Plus de session ici »
        guard touchee || libre else { return }
        attendue = false
        ouverte = s.id
        chemin = [.iphone(s.id)]
    }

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
                                    EtatSession(session: e.session, aide: e.aideLue)
                                }
                            }
                        }
                    }
                    Section("Sur la montre") {
                        AlertesMontre(etat: alarmes.etat) { Task { await alarmes.demander(bibliotheque) } }
                        ForEach(bibliotheque.visibles) { aide in
                            NavigationLink(value: CibleMontre.montre(aide.id)) {
                                VStack(alignment: .leading) {
                                    Text(aide.titre).font(.headline).lineLimit(3)
                                    if let a = bibliotheque.aideEnSession(aide.id), let s = bibliotheque.session(pour: a) {
                                        EtatSession(session: s, aide: a, oubliee: !alarmes.suivie(s))
                                    }
                                }
                            }
                        }
                    }
                }
                .navigationTitle("Aides")
                .navigationDestination(for: CibleMontre.self) { c in
                    switch c {
                    // `.id` : passer d'une session à l'autre remplace l'écran, son horloge et sa page avec lui.
                    case .iphone(let id): MontreMiroirView(sessionId: id).id(c)
                    case .montre(let id): MontreSessionView(aideId: id).id(c)
                    }
                }
            }
            .environment(bibliotheque)
            .environment(pont)
            .tint(Color.Contrat.act)
            .task { pont.activer() }
            // Toucher l'activité en direct (Smart Stack) : le système ouvre l'app en le disant, app déjà en mémoire ou non (A2127).
            .onContinueUserActivity(NSUserActivityTypeLiveActivity) { _ in ouvrirSession(touchee: true) }
            .onChange(of: phase, initial: true) { _, p in
                if p == .background { partie = true }
                if p != .active { alarmes.poignetBaisse(bibliotheque) }
                if p == .active, partie { partie = false; ouvrirSession(touchee: false) }
            }
            .onChange(of: phase == .active ? chemin.last : nil, initial: true) { _, c in
                NotificationsMontre.partage.aEcran = switch c {
                case .iphone(let id)?: id
                case .montre(let id)?: bibliotheque.sessions[id]?.id
                case nil: nil
                }
            }
            // La notification touchée ouvre sa session, pas la liste (A2144).
            .onChange(of: notifications.touchee, initial: true) { _, id in
                guard let id else { return }
                notifications.touchee = nil
                notifications.versTemps += 1
                if let s = bibliotheque.sessions.values.first(where: { $0.id == id }) { chemin = [.montre(s.aideId)] }
                else if pont.miroir.entrees.contains(where: { $0.session.id == id }) { ouverte = id; chemin = [.iphone(id)] }
                else { ouvrirSession(touchee: true) }
            }
            // L'horloge de la montre, sur tous les écrans (A2144).
            .task(id: phase) {
                guard phase != .background else { return }
                if phase == .active { alarmes.reconcilier(bibliotheque) }
                while !Task.isCancelled {
                    let t = Date.now
                    var ici: String?
                    if case .montre(let id)? = chemin.last { ici = id; NotificationsMontre.partage.aEcran = bibliotheque.sessions[id]?.id }
                    alarmes.battre(bibliotheque, aEcran: ici, t: t)
                    // Les lignes de l'iPhone disent l'heure juste ; lui seul prévient.
                    if chemin.isEmpty { for e in pont.miroir.entrees { _ = pont.battre(session: e.session.id, t: t) } }
                    try? await Task.sleep(for: .milliseconds(500))
                }
            }
            // La permission se demande au calme : aucune session nulle part, et l'iPhone a dit ce qu'il en est (règle 11). Muet
            // dix secondes, il ne la retient plus : la demande ne paraissait jamais.
            .task(id: "\(alarmes.etat)\(pont.etat)\(phase)") {
                guard phase == .active, alarmes.etat == .aDemander else { return }
                if pont.etat == .cherche { try? await Task.sleep(for: .seconds(10)) }
                guard !Task.isCancelled, chemin.isEmpty, pont.miroir.entrees.isEmpty, bibliotheque.sessions.isEmpty else { return }
                await alarmes.demander(bibliotheque)
            }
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
            .onChange(of: pont.miroir.entrees.map(\.session.id), initial: true) { _, ids in
                if attendue { ouvrirSession(touchee: true) }
                else if let id = ids.first, id != ouverte { ouverte = id; ouvrirSession(touchee: false) }
            }
        }
    }
}

/// L'état d'une session dans la liste : son temps, et son échéance dès qu'elle tombe.
private struct EtatSession: View {
    let session: Session
    let aide: Aide
    /// Pas ouverte depuis trois heures : elle ne prévient plus.
    var oubliee = false

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { ctx in
            let o = CoupDOeil(session, aide: aide, t: ctx.date)
            let heure = o.echeance != nil || aide.minuteurs.contains { $0.boucle && AnnonceCycle.vive(session.derniereEcheance($0.id, aide: aide), t: ctx.date) }
            if oubliee {
                Text("△ Ne prévient plus. Ouvrez-la.").foregroundStyle(Color.Contrat.warnLine)
            } else if heure {
                Text("△ C’est l’heure").fontWeight(.semibold).foregroundStyle(Color.Contrat.warnLine)
            } else {
                HStack(spacing: 4) {
                    Label(session.exercice ? "Exercice en cours" : "En cours", systemImage: "circle.fill")
                    if o.phase == .marche { Text("·"); TempsOeil(o: o).monospacedDigit() }
                }
                .foregroundStyle(Color.Contrat.ok)
            }
        }
        .font(.caption2)
    }
}

/// Poignet baissé, rien ne préviendrait : dit dans la liste, avec ce qu'il y a à faire.
private struct AlertesMontre: View {
    let etat: AlarmesMontre.Etat
    let demander: () -> Void
    var body: some View {
        switch etat {
        case .aDemander:
            Button(action: demander) { mots("△ Alertes à autoriser", "Sans elles, poignet baissé, la montre ne prévient pas.") }
        case .refusees: mots("△ Alertes refusées", "Poignet baissé, la montre ne prévient pas. Réglages, puis Notifications.")
        case .echec: mots("△ Alertes en échec", "La montre réessaie. Gardez l’app à l’écran.")
        case .inconnu, .ok: EmptyView()
        }
    }
    private func mots(_ a: String, _ b: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(a).font(.headline).foregroundStyle(Color.Contrat.warnLine)
            Text(b).font(.footnote).foregroundStyle(.secondary)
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
    @Environment(\.dismiss) private var fermer
    @State private var finie = false
    let aideId: String

    var body: some View {
        if finie {
            // Sans cet écran, la vue sans session en redémarrait une le temps de se fermer.
            ContentUnavailableView("Session terminée", systemImage: "checkmark")
                .task { try? await Task.sleep(for: .seconds(1)); fermer() }
        } else if let aide = bibliotheque.aideEnSession(aideId), let s = bibliotheque.session(pour: aide) {
            MontreDeroule(aide: aide, session: s, sansAlerte: AlarmesMontre.partage.muettes,
                          terminer: { finie = true; bibliotheque.terminer(aide) },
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
