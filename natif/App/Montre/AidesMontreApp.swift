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

    var body: some Scene {
        WindowGroup {
            NavigationStack {
                List {
                    if !pont.miroir.entrees.isEmpty {
                        Section("Sur l’iPhone") {
                            ForEach(pont.miroir.entrees) { e in
                                NavigationLink(value: CibleMontre.iphone(e.session.id)) {
                                    VStack(alignment: .leading) {
                                        Text(e.aideLue.titre).font(.headline).lineLimit(3)
                                        Label("En cours", systemImage: "circle.fill").font(.caption2).foregroundStyle(.green)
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
                                        Label("En cours", systemImage: "circle.fill").font(.caption2).foregroundStyle(.green)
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
            .task { pont.activer() }
        }
    }
}

enum CibleMontre: Hashable { case iphone(String), montre(String) }

/// Une session de l'iPhone, au poignet. L'horloge du poignet avance la copie ; l'échéance d'un minuteur se sent.
struct MontreMiroirView: View {
    @Environment(PontMontre.self) private var pont
    let sessionId: String
    @State private var alarme = 0

    var body: some View {
        if let e = pont.miroir.entrees.first(where: { $0.session.id == sessionId }) {
            let aide = e.aideLue
            MontreDeroule(aide: aide, session: e.session, alarme: alarme,
                          empreinte: { m, t in pont.empreinte(session: e.session.id, minuteur: m, t: t) }) { g, t in
                pont.envoyer(GesteDate(session: e.session.id, aide: e.session.aideId, geste: g, t: t))
            }
            .overlay(alignment: .top) {
                if !pont.joignable {
                    Text("iPhone hors de portée · les gestes partiront au retour").font(.caption2).foregroundStyle(.orange)
                        .multilineTextAlignment(.center).padding(4).background(.black.opacity(0.7), in: .capsule)
                }
            }
            .task {
                while !Task.isCancelled {
                    if !pont.avancer(.now).isEmpty { alarme += 1; Alarme.sonner() }
                    try? await Task.sleep(for: .milliseconds(500))
                }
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
    @State private var alarme = 0

    var body: some View {
        if let aide = bibliotheque.aideEnSession(aideId), let s = bibliotheque.session(pour: aide) {
            MontreDeroule(aide: aide, session: s, alarme: alarme,
                          empreinte: { m, t in
                              var x = bibliotheque.session(pour: aide) ?? s
                              x.avancer(aide: aide, t: t)
                              return x.empreinte(minuteur: m, aide: aide)
                          }) { g, t in
                bibliotheque.modifier(aide) { _ = $0.appliquer(g, aide: aide, t: t) }
            }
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
}

/// Le bloc courant et les instruments, en pages verticales. Chaque toucher est un geste (`GesteMontre`) ; le même écran
/// sert la session de l'iPhone et celle de la montre.
struct MontreDeroule: View {
    let aide: Aide
    let session: Session
    let alarme: Int
    /// L'empreinte d'un minuteur à l'heure du geste (ce que le geste a vu).
    let empreinte: (String, Date) -> String
    let faire: (GesteMontre, Date) -> Void
    @State private var touche = 0

    var body: some View {
        TabView {
            bloc
            instruments
        }
        .tabViewStyle(.verticalPage)
        .navigationTitle(aide.commun.code.isEmpty ? aide.titre : aide.commun.code)
        .sensoryFeedback(.warning, trigger: alarme)
        .sensoryFeedback(.selection, trigger: touche)
    }

    private func geste(_ g: GesteMontre) { touche += 1; faire(g, .now) }
    private func minuteur(_ id: String, _ f: (String, String) -> GesteMontre) {
        let t = Date.now
        touche += 1
        faire(f(id, empreinte(id, t)), t)
    }

    @ViewBuilder private var bloc: some View {
        if let b = session.blocCourant(aide), let p = session.passageCourant {
            List {
                Section(b.titre) {
                    if b.nature == .decision {
                        Text(b.question ?? "").font(.headline)
                        ForEach(Array((b.options ?? []).enumerated()), id: \.offset) { i, o in
                            Button(o.libelle) { geste(.choisir(passage: p, option: i)) }
                        }
                    } else {
                        ForEach(Array(aide.items(du: b).enumerated()), id: \.element.id) { i, it in
                            let fait = session.estCochee(i)
                            Button {
                                geste(.cocher(passage: p, index: i, coche: !fait))
                            } label: {
                                HStack(alignment: .top) {
                                    Image(systemName: fait ? "checkmark.circle.fill" : "circle")
                                        .foregroundStyle(fait ? .green : .secondary)
                                    VStack(alignment: .leading) {
                                        PastilleNiveau(it.niveau)
                                        Text(Markdown.attribue(it.faire))
                                    }
                                }
                            }
                            .accessibilityValue(fait ? "faite" : "à faire")
                        }
                        if b.suivant != nil || session.dansUneComplication {
                            // La règle de l'iPhone : « Continuer » attend les étapes nécessaires (A972, A1534).
                            let reste = session.restantes(aide)
                            if reste > 0 {
                                Text(reste > 1 ? "\(reste) étapes restantes" : "1 étape restante")
                                    .font(.footnote.weight(.semibold)).foregroundStyle(.secondary)
                            } else {
                                Button("Continuer") { geste(.continuer(passage: p)) }
                                    .buttonStyle(.glassProminent)
                            }
                        }
                    }
                }
            }
        }
    }

    private var instruments: some View {
        List {
            ForEach(aide.minuteurs) { m in
                TimelineView(.periodic(from: .now, by: 1)) { ctx in
                    let echu = session.estEchu(m.id, aide: aide)
                    Button {
                        if echu, session.minuteurs[m.id]?.vu == false { minuteur(m.id) { .acquitter(minuteur: $0, vu: $1) } }
                        else if session.minuteurs[m.id]?.enMarche == true { minuteur(m.id) { .pause(minuteur: $0, vu: $1) } }
                        else { minuteur(m.id) { .lancer(minuteur: $0, vu: $1) } }
                    } label: {
                        VStack(alignment: .leading) {
                            Text(m.court ?? m.libelle).font(.caption)
                            Text(duree(m.nature == .cycle ? (session.restant(m.id, aide: aide, t: ctx.date) ?? 0).rounded(.up)
                                       : session.ecoule(m.id, t: ctx.date)))
                                .font(.title2.monospacedDigit().bold())
                        }
                        .foregroundStyle(echu ? .red : .primary)
                    }
                }
            }
            ForEach(aide.compteurs) { c in
                let n = session.compteurs[c.id] ?? c.depart
                Button {
                    geste(.compter(compteur: c.id, avant: n))
                } label: {
                    HStack {
                        Text(c.court ?? c.libelle).font(.caption)
                        Spacer()
                        Text("\(n)").font(.title2.monospacedDigit().bold())
                        Image(systemName: "plus.circle.fill")
                    }
                }
            }
        }
    }
}
