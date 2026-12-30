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
    @Environment(PartageApp.self) private var partage
    @State private var aig = Aiguillage()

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
        // Lue par les écrans plein écran à leur ouverture ; non observée, elle ne redessine rien.
        .onGeometryChange(for: CGSize.self) { $0.size } action: { FenetreConnue.taille = $0 }
        .onOpenURL { suivre($0) }
        // Spotlight, Siri, un raccourci (A2024) : le même chemin qu'un lien.
        .onChange(of: Raccourcis.partage.lien, initial: true) { _, u in
            guard let u else { return }
            Raccourcis.partage.lien = nil
            suivre(u)
        }
        .indexSpotlight()
        // Un fichier de l'app glissé sur la fenêtre (A2024) : l'atelier d'import, jamais en session ni sous une feuille.
        .depotImport(libre: !ordres.enSession && aig.couvert == 0)
        // Les menus du Mac et de l'iPad (`CommandesApp`) : la fenêtre publie ses ordres, grisés pendant une session.
        .focusedSceneValue(\.ordresFenetre, ordres)
        .alert("Lien", isPresented: Binding(get: { aig.refus != nil }, set: { if !$0 { aig.refus = nil } })) {
            Button("OK", role: .cancel) {}
        } message: { Text(aig.refus ?? "") }
        .sheet(isPresented: Binding(get: { aig.rejoindre != nil }, set: { if !$0 { aig.rejoindre = nil } })) {
            RejoindreFeuille(codeInitial: aig.rejoindre ?? "").couvreLaFenetre().environment(aig)
        }
        .modifier(TemoinsEssai())
        // L'invité d'un partage (A2015) : la session suivie prend l'écran, dans sa bibliothèque jetable.
        #if os(iOS)
        .fullScreenCover(isPresented: Binding(get: { partage.invitee != nil }, set: { if !$0 { Task { await partage.quitter() } } })) {
            if let b = partage.invitee { SessionInviteeView(bibliotheque: b) }
        }
        #else
        .sheet(isPresented: Binding(get: { partage.invitee != nil }, set: { if !$0 { Task { await partage.quitter() } } })) {
            if let b = partage.invitee { SessionInviteeView(bibliotheque: b).frame(minWidth: 720, minHeight: 640) }
        }
        #endif
        // Plus de réduction commune à 0,6 posée ici (essai iPhone) : descendue par l'environnement, elle faisait tomber
        // tout texte à l'étroit sous le plancher de 11 pt (15 → 9, 12 → 7) sans que rien ne le dise. Seules les lignes
        // uniques voulues (quai, capsule, en-têtes, temps) posent leur propre facteur, à leur place.
        .onChange(of: aig.reprendreSession) { _, id in
            guard let id else { return }
            aig.reprendreSession = nil
            reprendre = id
        }
        #if os(iOS)
        .fullScreenCover(item: Binding(get: { reprendre.map(IdAide.init) }, set: { reprendre = $0?.id })) { SessionView(aideId: $0.id) }
        #else
        .sheet(item: Binding(get: { reprendre.map(IdAide.init) }, set: { reprendre = $0?.id })) { SessionView(aideId: $0.id).frame(minWidth: 720, minHeight: 640) }
        #endif
        // Le thème et la taille du texte du compte (Moi › Affichage, `data.prefs`) : la taille du système reste la plus
        // petite (L et XL ne font que relever le plancher, comme le zoom de la PWA s'ajoute à celle du navigateur).
        .preferredColorScheme(bibliotheque.theme == "dark" ? .dark : bibliotheque.theme == "light" ? .light : nil)
        .modifier(PlancherTexte(zoom: bibliotheque.zoom))
        // En dernier : les feuilles et les écrans plein écran posés au-dessus en héritent aussi.
        .environment(aig)
    }
}

private struct IdAide: Identifiable { let id: String }

/// `zoom` 115 et 130 : la taille du texte ne descend pas sous L ou XL.
private struct PlancherTexte: ViewModifier {
    let zoom: Int
    func body(content: Content) -> some View {
        switch zoom {
        case 130: content.dynamicTypeSize(.xxxLarge...)
        case 115: content.dynamicTypeSize(.xLarge...)
        default: content
        }
    }
}

extension RacineView {
    /// Les ordres des menus : les mêmes chemins que les liens d'application, jamais par-dessus une session (règle 11).
    var ordres: OrdresFenetre {
        OrdresFenetre(
            enSession: reprendre != nil || partage.invitee != nil || aig.enSession > 0 || aig.couvert > 0,
            aller: { l in
                switch l {
                case .accueil: onglet = .accueil
                case .bibliotheque: onglet = .bibliotheque
                case .suivi: onglet = .suivi
                case .moi: onglet = .moi
                }
            },
            chercher: { onglet = .accueil; aig.accueil = NavigationPath(); aig.chercher += 1 },
            creer: { onglet = .accueil; aig.accueil = NavigationPath(); aig.creer = true },
            sessions: { onglet = .accueil; var p = NavigationPath(); p.append(CibleSessions()); aig.accueil = p },
            rejoindre: { aig.rejoindre = "" }
        )
    }

    /// `applyDeepLink` : un lien ouvre, il n'écrit rien ; ce qu'il vise et qui manque ici se dit en une phrase.
    func suivre(_ url: URL) {
        guard let l = LienApp.lire(url.absoluteString) else { return }
        // Jamais par-dessus une session réelle à l'écran (règle 11) : le lien n'est pas suivi.
        guard reprendre == nil, partage.invitee == nil, aig.enSession == 0 else { return }
        // Ni par-dessus un éditeur, une feuille ou un PDF ouverts : vider la pile de l'accueil les fermerait (A2023).
        guard aig.couvert == 0 else { return }
        switch l {
        case .ouvrir(let id):
            guard bibliotheque.element(id) != nil else {
                aig.refus = "Ce lien vise une aide absente de cet appareil (autre bibliothèque, ou pas encore synchronisée)."; return
            }
            onglet = .accueil
            var p = NavigationPath(); p.append(id); aig.accueil = p
        case .aller(let d):
            switch d {
            // U19 : « Rechercher » met le curseur dans le champ, comme `applyDeepLink`.
            case .chercher: onglet = .accueil; aig.accueil = NavigationPath(); aig.chercher += 1
            case .accesDirect: onglet = .accueil; aig.accueil = NavigationPath()
            case .sessions: onglet = .accueil; var p = NavigationPath(); p.append(CibleSessions()); aig.accueil = p
            case .creer: onglet = .accueil; aig.accueil = NavigationPath(); aig.creer = true
            case .bibliotheques: onglet = .bibliotheque
            }
        case .bibliotheque(let id):
            if let id, !bibliotheque.envoi.partagees.contains(where: { $0.id == id }) {
                aig.refus = "Ce lien vise une bibliothèque dont vous n’êtes pas membre sur cet appareil (connectez-vous, ou demandez l’accès)."; return
            }
            onglet = .bibliotheque
            if let id { aig.bibliothequeOuverte = id }
        case .collection(let id):
            guard bibliotheque.collections.contains(where: { $0.id == id }) else {
                aig.refus = "Ce lien vise une collection absente de cet appareil (créée ailleurs, ou supprimée)."; return
            }
            onglet = .bibliotheque; aig.collection = id
        case .rejoindre(let c):
            aig.rejoindre = c
        }
    }
}

/// La bande des sessions hors de leur écran : UNE ligne par session dont un minuteur tourne ou a sonné. Neutre tant que
/// rien ne sonne (« Session en cours », l'aide, « Reprendre ») ; la même ligne, à la même place et à la même hauteur,
/// passe au rouge à l'échéance (« △ » et son mot, « · n autres » s'il en sonne plusieurs).
/// LA PLACE EST RÉSERVÉE DÈS QUE LE MINUTEUR TOURNE (essai iPad, vidéo) : une bande qui apparaissait à l'échéance
/// poussait la page sous le doigt, et le toucher visé sur la croix du champ de recherche tombait sur « Créer ». Rien de
/// touchable ne bouge plus quand une alarme arrive ; la ligne ne s'ajoute qu'au lancement d'un minuteur, geste de
/// l'utilisateur dans la session, donc jamais pendant qu'il vise autre chose ici.
struct BandeAlarmes: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(Horloge.self) private var horloge
    let maintenant: Date
    let reprendre: (String) -> Void
    /// L'instant où chaque ligne est apparue : pendant ses 600 premières ms, une ligne absorbe le toucher et ne fait rien
    /// (un toucher parti vers une rangée juste avant qu'elle se pose rouvrait la session, essai en vidéo, 0,4 s).
    @State private var apparue: [String: Date] = [:]
    static let garde: TimeInterval = 0.6

    var body: some View {
        let lignes = AlarmesHorsSession.bande(bibliotheque, horloge)
        if !lignes.isEmpty {
            VStack(spacing: 6) {
                ForEach(lignes, id: \.aide.id) { l in
                    let a = l.aide, sonne = l.echus.first
                    Button {
                        guard Date.now.timeIntervalSince(apparue[a.id] ?? .distantPast) >= Self.garde else { return }
                        horloge.retirer(a.id); reprendre(a.id)
                    } label: {
                        HStack(spacing: 10) {
                            VStack(alignment: .leading, spacing: 1) {
                                // LA BANDE NE CHANGE PAS DE HAUTEUR À L'ÉCHÉANCE (essai iPhone : elle perdait 2,5 pt et la page
                                // sautait). « △ » vient d'une police de repli à d'autres métriques : la ligne garde la hauteur
                                // de la plus haute des deux formes, posée à vide dessous.
                                ZStack(alignment: .leading) {
                                    Text("△ Session en cours").hidden().accessibilityHidden(true)
                                    Text(sonne.map { $0.mot + (l.echus.count > 1 ? "\u{00A0}· \(l.echus.count - 1) autre\(l.echus.count > 2 ? "s" : "")" : "") } ?? "Session en cours")
                                }
                                .font(.ui(Mesure.tItem, .heavy, relativeTo: .headline)).lineLimit(1)
                                Text(a.titre).font(.ui(Mesure.tMeta, .semibold, relativeTo: .caption)).lineLimit(1)
                            }
                            Spacer(minLength: 8)
                            Text(sonne == nil ? "Revenir" : "Reprendre").font(.ui(Mesure.tBody, .heavy))
                        }
                        .foregroundStyle(sonne == nil ? Color.Contrat.ink : Color.Contrat.onPrimary)
                        .padding(.horizontal, 14).padding(.vertical, 8).frame(minHeight: 52)
                        .background(sonne == nil ? Color.Contrat.work : Color.Contrat.crit, in: .rect(cornerRadius: Mesure.r3))
                        .overlay { if sonne == nil { RoundedRectangle(cornerRadius: Mesure.r3).stroke(Color.Contrat.line) } }
                    }
                    .buttonStyle(.plain)
                    .onAppear { apparue[a.id] = .now }
                    .onDisappear { apparue[a.id] = nil }
                    .accessibilityLabel(sonne.map { s in "Alarme — \(s.minuteur.aEcheance.isEmpty ? s.minuteur.libelle : s.minuteur.aEcheance), \(a.titre). Reprendre la session" }
                                        ?? "Session en cours, \(a.titre). Revenir à la session")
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
                out.append(Ligne(aide: a, minuteur: m, mot: "△ " + (m.aEcheance.isEmpty ? nom(m) + "\u{00A0}· échu" : m.aEcheance)))
            }
            for n in h.annonces where n.aide == a.id {
                guard let m = a.minuteurs.first(where: { $0.id == n.minuteur }), !out.contains(where: { $0.id == a.id + ":" + m.id }) else { continue }
                out.append(Ligne(aide: a, minuteur: m, mot: "△ " + (m.aEcheance.isEmpty ? nom(m) + "\u{00A0}· cycle terminé" : m.aEcheance)))
            }
        }
        return out
    }

    /// La bande : une entrée par session dont un minuteur tourne ou a sonné, avec ce qui sonne (vide : la ligne neutre).
    struct Entree { let aide: Aide; let echus: [Ligne] }
    @MainActor static func bande(_ b: Bibliotheque, _ h: Horloge) -> [Entree] {
        let echus = lignes(b, h)
        return b.aides.compactMap { a0 in
            guard let s = b.session(pour: a0) else { return nil }
            let e = echus.filter { $0.aide.id == a0.id }
            guard !e.isEmpty || s.minuteurs.values.contains(where: { $0.enMarche }) else { return nil }
            return Entree(aide: e.first?.aide ?? a0.avec(s), echus: e)
        }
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
            AideView(aide: a).id(a.id).onAppear { bibliotheque.ouvert(a.id); bibliotheque.aLEcran.insert(a.id) }.onDisappear { bibliotheque.aLEcran.remove(a.id) }
        case .protocole(let p)?:
            ProtocoleView(protocole: p).id(p.id).onAppear { bibliotheque.ouvert(p.id); bibliotheque.aLEcran.insert(p.id) }.onDisappear { bibliotheque.aLEcran.remove(p.id) }
        case nil:
            ContentUnavailableView("Choisissez une aide ou un protocole", systemImage: "cross.case",
                                   description: Text("Il s’ouvre ici."))
        }
    }
}
