import SwiftUI
import AidesModele
import AidesBibliotheque
import AidesMoteur

/// Les lieux de l'app, comme la PWA (A985) : Accueil, Bibliothèque, Suivi, Moi — la recherche est en tête de l'accueil (A988).
/// `sidebarAdaptable` : une barre d'onglets sur iPhone, une barre latérale sur iPad et Mac —
/// c'est le système qui décide (design natif). Le Suivi arrive avec la synchro (lot 8).
struct RacineView: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @State private var onglet: Onglet = .accueil
    @State private var reprendre: String?

    enum Onglet: Hashable { case accueil, bibliotheque, suivi, moi }

    var body: some View {
        TabView(selection: $onglet) {
            Tab("Accueil", systemImage: "house", value: .accueil) { AccueilView() }
            Tab("Bibliothèque", systemImage: "books.vertical", value: .bibliotheque) { BibliothequeView() }
            Tab("Suivi", systemImage: "checklist", value: .suivi) { SuiviView() }
            Tab("Moi", systemImage: "person.crop.circle", value: .moi) { MoiView() }
        }
        .tabViewStyle(.sidebarAdaptable)
        // Hors du mode crise (entrée d'une aide, Bibliothèque, Suivi, Moi), une alarme d'une session qui court
        // s'annonce sur place, en haut, quel que soit l'écran : seul l'accueil la disait (essai iPhone — le cycle RCP
        // arrivait à échéance sur l'entrée de l'ACR sans un mot). Règle 11 : c'est l'écran de crise qui n'est jamais
        // interrompu ; ici on n'y est pas, et la bande ne bloque rien.
        .safeAreaInset(edge: .top, spacing: 0) {
            TimelineView(.periodic(from: .now, by: 1)) { ctx in
                BandeAlarmes(maintenant: ctx.date) { reprendre = $0 }
            }
        }
        #if os(iOS)
        .fullScreenCover(item: Binding(get: { reprendre.map(IdAide.init) }, set: { reprendre = $0?.id })) { SessionView(aideId: $0.id) }
        #else
        .sheet(item: Binding(get: { reprendre.map(IdAide.init) }, set: { reprendre = $0?.id })) { SessionView(aideId: $0.id).frame(minWidth: 720, minHeight: 640) }
        #endif
    }
}

private struct IdAide: Identifiable { let id: String }

/// La bande des alarmes hors session : une ligne par minuteur échu et pas encore « Vu », « △ » et son mot, l'aide, et
/// « Reprendre » qui rouvre la session. Rien quand rien ne sonne.
struct BandeAlarmes: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    let maintenant: Date
    let reprendre: (String) -> Void

    var body: some View {
        let echus: [(Aide, Minuteur)] = bibliotheque.aides.flatMap { a -> [(Aide, Minuteur)] in
            guard let s = bibliotheque.session(pour: a) else { return [] }
            let aide = a.avec(s)
            return aide.minuteurs.filter { s.estEchu($0.id, aide: aide) && !(s.minuteurs[$0.id]?.vu ?? false) }.map { (aide, $0) }
        }
        if !echus.isEmpty {
            VStack(spacing: 6) {
                ForEach(echus, id: \.1.id) { a, m in
                    Button { reprendre(a.id) } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "exclamationmark.triangle.fill").accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: 1) {
                                Text("△ " + (m.aEcheance.isEmpty ? (m.court ?? Libelle.parties(m.libelle).nom) + " · échu" : m.aEcheance))
                                    .font(.ui(Mesure.tItem, .heavy, relativeTo: .headline))
                                Text(a.titre).font(.ui(Mesure.tMeta, .semibold, relativeTo: .caption)).lineLimit(1)
                            }
                            Spacer(minLength: 8)
                            Text("Reprendre").font(.ui(Mesure.tBody, .heavy))
                        }
                        .foregroundStyle(Color.Contrat.onPrimary)
                        .padding(.horizontal, 14).frame(minHeight: 52)
                        .background(Color.Contrat.crit, in: .rect(cornerRadius: Mesure.r3))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Alarme — \(m.aEcheance.isEmpty ? m.libelle : m.aEcheance), \(a.titre). Reprendre la session")
                }
            }
            .padding(.horizontal, 14).padding(.vertical, 6)
        }
    }
}

/// Le détail d'un élément, à droite (iPad, Mac) ou poussé (iPhone).
struct DetailElement: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    let id: String?

    var body: some View {
        switch bibliotheque.element(id) {
        case .aide(let a)?:
            AideView(aide: a).id(a.id).onAppear { bibliotheque.ouvert(a.id) }
        case .protocole(let p)?:
            ProtocoleView(protocole: p).id(p.id).onAppear { bibliotheque.ouvert(p.id) }
        case nil:
            ContentUnavailableView("Choisissez une aide ou un protocole", systemImage: "cross.case",
                                   description: Text("Il s'ouvre ici."))
        }
    }
}
