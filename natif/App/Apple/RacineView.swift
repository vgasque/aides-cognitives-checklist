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
        // Hors du mode crise (entrée d'une aide, Bibliothèque, Suivi, Moi), une alarme d'une session qui court
        // s'annonce sur place, en haut, quel que soit l'écran : seul l'accueil la disait (essai iPhone — le cycle RCP
        // arrivait à échéance sur l'entrée de l'ACR sans un mot). Règle 11 : c'est l'écran de crise qui n'est jamais
        // interrompu ; ici on n'y est pas, et la bande ne bloque rien. Elle POUSSE la page, au-dessus des onglets : posée
        // en `safeAreaInset` sur la TabView, elle recouvrait « Sélectionner » et le titre de la Bibliothèque (essai iPhone).
        VStack(spacing: 0) {
        TimelineView(.periodic(from: .now, by: 1)) { ctx in
            BandeAlarmes(maintenant: ctx.date) { reprendre = $0 }
        }
        // Hors de la session aussi (entrée d'une aide, accueil : souvent le dernier écran vu avant de quitter l'app),
        // tant qu'une session a un minuteur en marche dont l'alarme app fermée n'est pas assurée.
        NoticeAlarmesHorsSession()
        TabView(selection: $onglet) {
            Tab("Accueil", systemImage: "house", value: .accueil) { AccueilView() }
            Tab("Bibliothèque", systemImage: "books.vertical", value: .bibliotheque) { BibliothequeView() }
            Tab("Suivi", systemImage: "checklist", value: .suivi) { SuiviView() }
            Tab("Moi", systemImage: "person.crop.circle", value: .moi) { MoiView() }
        }
        .tabViewStyle(.sidebarAdaptable)
        }
        // RÈGLE COMMUNE, en grand texte : un mot plus large que sa place RÉTRÉCIT (jusqu'à 60 %) au lieu de se couper au
        // hasard (« Accuei / l », « Sélecti / onner »). `minimumScaleFactor` descend par l'environnement : il vaut pour
        // tout texte de l'app, et ne joue que quand un mot ne tient pas — un texte qui passe à la ligne ne change pas.
        .minimumScaleFactor(0.6)
        #if os(iOS)
        .fullScreenCover(item: Binding(get: { reprendre.map(IdAide.init) }, set: { reprendre = $0?.id })) { SessionView(aideId: $0.id).minimumScaleFactor(0.6) }
        #else
        .sheet(item: Binding(get: { reprendre.map(IdAide.init) }, set: { reprendre = $0?.id })) { SessionView(aideId: $0.id).frame(minWidth: 720, minHeight: 640).minimumScaleFactor(0.6) }
        #endif
    }
}

private struct IdAide: Identifiable { let id: String }

/// La bande des alarmes hors session : une ligne par minuteur échu et pas encore « Vu », « △ » et son mot, l'aide, et
/// « Reprendre » qui rouvre la session. Rien quand rien ne sonne.
struct BandeAlarmes: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(Horloge.self) private var horloge
    let maintenant: Date
    let reprendre: (String) -> Void
    /// L'instant où chaque ligne est apparue. La bande POUSSE la page : un toucher parti vers une rangée juste avant
    /// qu'elle se pose tombait sur elle et rouvrait la session au lieu d'ouvrir l'aide visée (essai en vidéo, 0,4 s).
    /// Pendant ses 600 premières ms, une ligne absorbe le toucher et ne fait rien — ni la session, ni la rangée dessous.
    /// L'affichage et le son, eux, ne sont pas retardés.
    @State private var apparue: [String: Date] = [:]
    static let garde: TimeInterval = 0.6

    var body: some View {
        let echus = AlarmesHorsSession.lignes(bibliotheque, horloge)
        if !echus.isEmpty {
            VStack(spacing: 6) {
                ForEach(echus, id: \.id) { l in
                    let a = l.aide, m = l.minuteur
                    Button {
                        guard Date.now.timeIntervalSince(apparue[l.id] ?? .distantPast) >= Self.garde else { return }
                        horloge.retirer(a.id); reprendre(a.id)
                    } label: {
                        HStack(spacing: 10) {
                            VStack(alignment: .leading, spacing: 1) {
                                Text(l.mot)
                                    .font(.ui(Mesure.tItem, .heavy, relativeTo: .headline))
                                Text(a.titre).font(.ui(Mesure.tMeta, .semibold, relativeTo: .caption)).lineLimit(1)
                            }
                            Spacer(minLength: 8)
                            Text("Reprendre").font(.ui(Mesure.tBody, .heavy))
                        }
                        .foregroundStyle(Color.Contrat.onPrimary)
                        .padding(.horizontal, 14).padding(.vertical, 8).frame(minHeight: 52)
                        .background(Color.Contrat.crit, in: .rect(cornerRadius: Mesure.r3))
                    }
                    .buttonStyle(.plain)
                    .onAppear { apparue[l.id] = .now }
                    .onDisappear { apparue[l.id] = nil }
                    .accessibilityLabel("Alarme — \(m.aEcheance.isEmpty ? m.libelle : m.aEcheance), \(a.titre). Reprendre la session")
                }
            }
            .padding(.horizontal, 14).padding(.vertical, 6)
            .background(Color.Contrat.amb)
        }
    }
}

/// Ce qui sonne hors de l'écran de session : les cycles simples échus et pas encore « Vu » (`estEchu`), puis les
/// échéances annoncées par l'horloge (cycle qui repart seul, `Horloge.annonces`). Une seule source pour la bande et la
/// tuile de l'accueil.
enum AlarmesHorsSession {
    struct Ligne { let aide: Aide; let minuteur: Minuteur; let mot: String; var id: String { aide.id + ":" + minuteur.id } }

    @MainActor static func lignes(_ b: Bibliotheque, _ h: Horloge, aide seule: String? = nil) -> [Ligne] {
        var out: [Ligne] = []
        for a0 in b.aides where seule == nil || a0.id == seule {
            guard let s = b.session(pour: a0) else { continue }
            let a = a0.avec(s)
            for m in a.minuteurs where s.estEchu(m.id, aide: a) && !(s.minuteurs[m.id]?.vu ?? false) {
                out.append(Ligne(aide: a, minuteur: m, mot: "△ " + (m.aEcheance.isEmpty ? nom(m) + " · échu" : m.aEcheance)))
            }
            for n in h.annonces where n.aide == a.id {
                guard let m = a.minuteurs.first(where: { $0.id == n.minuteur }), !out.contains(where: { $0.id == a.id + ":" + m.id }) else { continue }
                out.append(Ligne(aide: a, minuteur: m, mot: "△ " + (m.aEcheance.isEmpty ? nom(m) + " · cycle terminé" : m.aEcheance)))
            }
        }
        return out
    }

    static func nom(_ m: Minuteur) -> String { m.court ?? Libelle.parties(m.libelle).nom }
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
