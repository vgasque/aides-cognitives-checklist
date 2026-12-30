import SwiftUI
import UserNotifications
import AidesModele
import AidesBibliotheque
import AidesMoteur
import AidesCompte

/// MOI, en racine et en pages (A880, A886, A990), au dessin de la PWA : des cartes de rangées qui ouvrent leur page,
/// la version en pied. Ce lot a « Données » (sessions terminées, corbeille) ; le rangement (catégories, collections)
/// est dans la Bibliothèque, comme la PWA (A1147). Le compte, l'affichage et les alarmes, la veille et l'IA, « Prendre
/// en main » viennent avec leurs lots ; le compte et sa synchro sont arrivés au lot 8 (A2013) : aucune rangée qui ne mène nulle part (A1160).
struct MoiView: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(Compte.self) private var compte
    @Environment(Synchronisation.self) private var synchro
    @State private var rejoindre = false

    /// « auto », « clair », « sombre » : la valeur de la rangée « Affichage et alarmes », comme la PWA (« auto · 100 % »).
    private var motTheme: String {
        switch bibliotheque.theme { case "light": "clair"; case "dark": "sombre"; default: "auto" }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Mesure.gapGroupe) {
                    Text("Moi").font(.ui(34, .heavy, relativeTo: .largeTitle)).tracking(-0.68)
                        .foregroundStyle(Color.Contrat.ink)
                        .padding(.top, 8)
                    NavigationLink { CompteView() } label: {
                        RangeeListe(titre: compte.session?.email ?? "Se connecter ou créer un compte", icone: "person.crop.circle",
                                    valeur: compte.connecte ? synchro.etat.mot : "")
                    }
                    .buttonStyle(.plain)
                    .carte()
                    // P2-14 : comme la PWA, les pages de Moi dans UNE carte à filets, sans icône, chacune avec sa valeur.
                    VStack(spacing: 0) {
                        NavigationLink { DonneesView() } label: {
                            let n = bibliotheque.catalogue.visibles.filter(\.estAide).count
                            RangeeListe(titre: "Données", valeur: "\(n) aide\(n > 1 ? "s" : "")")
                        }
                        .buttonStyle(.plain)
                        FiletRangee(retrait: Mesure.cardPad)
                        NavigationLink { AffichageView() } label: {
                            RangeeListe(titre: "Affichage et alarmes", valeur: "\(motTheme)\u{00A0}· \(bibliotheque.zoom) %")
                        }
                        .buttonStyle(.plain)
                        FiletRangee(retrait: Mesure.cardPad)
                        NavigationLink { LiensView() } label: { RangeeListe(titre: "Liens et raccourcis") }
                            .buttonStyle(.plain)
                        // A2019 : l'administrateur de l'instance seul (le serveur le redit à chaque geste).
                        if compte.connecte && synchro.administrateur {
                            FiletRangee(retrait: Mesure.cardPad)
                            NavigationLink { AdministrationView() } label: { RangeeListe(titre: "Administration") }
                                .buttonStyle(.plain)
                        }
                    }
                    .carte()
                    // Le partage de session (A2015) : suivre la session d'un collègue avec le code qu'il montre.
                    Button { rejoindre = true } label: {
                        RangeeListe(titre: "Rejoindre une session", icone: "person.2")
                    }
                    .buttonStyle(.plain)
                    .carte()
                    Text("v\(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "")")
                        .font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2)
                        .frame(maxWidth: .infinity)
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 24)
                .frame(maxWidth: 820)
                .frame(maxWidth: .infinity)
            }
            .background(Color.Contrat.amb)
            #if os(iOS)
            .toolbar(.hidden, for: .navigationBar)
            #endif
            .sheet(isPresented: $rejoindre) { RejoindreFeuille().couvreLaFenetre() }
        }
    }
}

/// Moi › « Affichage et alarmes » (A990, A1396) : le thème et la taille du texte, réglages de PERSONNE — ils suivent le
/// compte (`data.prefs`, comme la PWA) ; puis l'état des notifications et « Tester l'alarme ».
struct AffichageView: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @State private var autorisation: UNAuthorizationStatus?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Mesure.gapGroupe) {
                VStack(alignment: .leading, spacing: 8) {
                    VStack(spacing: 0) {
                        ligne("Thème") {
                            Picker("Thème", selection: Binding(get: { bibliotheque.theme },
                                                               set: { bibliotheque.poserPreference("theme", .string($0)) })) {
                                Text("Auto").tag("auto"); Text("Clair").tag("light"); Text("Sombre").tag("dark")
                            }
                        }
                        FiletRangee(retrait: Mesure.cardPad)
                        ligne("Taille du texte") {
                            Picker("Taille du texte", selection: Binding(get: { bibliotheque.zoom },
                                                                         set: { bibliotheque.poserPreference("zoom", .number(Double($0))) })) {
                                Text("M").tag(100); Text("L").tag(115); Text("XL").tag(130)
                            }
                        }
                    }
                    .carte()
                    Text("La taille s’applique à toute l’application ; le thème et la taille sont enregistrés pour votre compte, vous les retrouvez sur vos autres appareils connectés. La taille choisie dans les réglages du système reste la plus petite.")
                        .font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2)
                        .padding(.horizontal, Mesure.cardPad)
                    DisclosureGroup("Plus de réglages") {
                        ligne("Ouvrir les aides en") {
                            Picker("Ouvrir les aides en", selection: Binding(get: { bibliotheque.modeLecture },
                                                                             set: { bibliotheque.poserPreference("readMode", .string($0)) })) {
                                Text("Un bloc").tag("overview"); Text("Tout voir").tag("static")
                            }
                        }
                        .padding(.horizontal, -Mesure.cardPad)
                        Text("Le format dans lequel une session s’ouvre. Pendant un soin, « Tout voir » montre l’aide entière et ramène au bloc sans changer ce réglage.")
                            .font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2)
                    }
                    .font(.ui(Mesure.tBody, .semibold)).tint(Color.Contrat.act)
                    .padding(.horizontal, Mesure.cardPad)
                }
                VStack(alignment: .leading, spacing: 8) {
                    Text("Alarmes").font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink2)
                        .padding(.horizontal, Mesure.cardPad)
                    Text(motNotifications)
                        .font(.ui(Mesure.tBody, .medium)).foregroundStyle(Color.Contrat.ink)
                        .padding(Mesure.cardPad).frame(maxWidth: .infinity, alignment: .leading).carte()
                    VStack(spacing: 0) {
                        Button { Son.partage.fin() } label: { RangeeListe(titre: "Tester l’alarme", icone: "bell") }
                            .buttonStyle(.plain)
                        if autorisation == .notDetermined {
                            FiletRangee(retrait: Mesure.cardPad + 36)
                            Button { Task { await Alarmes.demander(); await relire() } } label: {
                                RangeeListe(titre: "Autoriser les notifications", icone: "bell.badge")
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .carte()
                    Text("Un minuteur échu sonne, vibre et s’annonce sur l’écran. La notification prévient quand l’application est en arrière-plan.")
                        .font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2)
                        .padding(.horizontal, Mesure.cardPad)
                }
            }
            .padding(18)
            .frame(maxWidth: 820)
            .frame(maxWidth: .infinity)
        }
        .background(Color.Contrat.amb)
        .navigationTitle("Affichage et alarmes")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .task { await relire() }
    }

    private var motNotifications: String {
        switch autorisation {
        case .authorized?, .provisional?: "Notifications autorisées : un minuteur échu prévient aussi app fermée."
        case .denied?: "△ Notifications désactivées : app fermée, les minuteurs ne sonneront pas. Réglages › Notifications."
        case .notDetermined?: "Notifications pas encore autorisées : app fermée, les minuteurs ne sonneront pas."
        default: "…"
        }
    }
    private func relire() async { autorisation = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus }
    /// P3-12 : à 320 pt ou en grand texte, le segmenté passe sous son titre au lieu de le serrer.
    private func ligne<C: View>(_ titre: String, @ViewBuilder _ controle: () -> C) -> some View {
        let t = Text(titre).font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
        let c = controle().pickerStyle(.segmented).fixedSize()
        return ViewThatFits(in: .horizontal) {
            HStack(spacing: 12) { t.fixedSize(); Spacer(minLength: 8); c }
            VStack(alignment: .leading, spacing: 8) { t; c }.padding(.vertical, 10)
        }
        .padding(.horizontal, Mesure.cardPad).frame(minHeight: Mesure.rowH)
    }
}

/// Moi › « Liens et raccourcis » (A586, A992, A2017) : les adresses de l'app (`APP_LINK_ROWS`), puis ses
/// bibliothèques et ses collections ; un toucher partage ou copie le lien. Le lien ne transporte aucune donnée.
struct LiensView: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    static let lignes: [(LienApp.Destination, String, String)] = [
        (.accesDirect, "Accès direct", "star"), (.chercher, "Chercher une aide", "magnifyingglass"),
        (.creer, "Créer une aide", "plus"), (.bibliotheques, "Bibliothèques", "books.vertical"),
        (.sessions, "Sessions", "clock.arrow.circlepath")]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Mesure.gapGroupe) {
                groupe("Adresses de l’application", Self.lignes.map { ($0.1, $0.2, LienApp.aller($0.0)) })
                groupe("Bibliothèques", [("Perso", "person", LienApp.bibliotheque(nil))]
                       + bibliotheque.envoi.partagees.map { ($0.nom, "books.vertical", LienApp.bibliotheque($0.id)) })
                if !bibliotheque.collections.isEmpty {
                    groupe("Collections", bibliotheque.collections.map { ($0.nom, "bookmark", LienApp.collection($0.id)) })
                }
                Text("Touchez une rangée pour partager ou copier son lien. Dans l’application **Raccourcis** d’Apple, l’action « Ouvrir les URL » suivie du lien crée un raccourci « Créer une aide » ou « Accès direct », à lancer par Siri, depuis l’écran d’accueil ou un widget. Le lien ne transporte **aucune donnée** : il ouvre l’endroit, et ce qu’on y voit vient de l’appareil qui l’ouvre.")
                    .font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2)
                    .padding(.horizontal, Mesure.cardPad)
            }
            .padding(18)
            .frame(maxWidth: 820)
            .frame(maxWidth: .infinity)
        }
        .background(Color.Contrat.amb)
        .navigationTitle("Liens et raccourcis")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }

    private func groupe(_ titre: String, _ rangs: [(String, String, LienApp)]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(titre).font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink2)
                .padding(.horizontal, Mesure.cardPad)
            VStack(spacing: 0) {
                ForEach(Array(rangs.enumerated()), id: \.offset) { i, r in
                    if i > 0 { FiletRangee(retrait: Mesure.cardPad + 36) }
                    if let u = URL(string: r.2.adresse) {
                        ShareLink(item: u, subject: Text(r.0)) {
                            RangeeListe(titre: r.0, icone: r.1, resume: r.2.adresse)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Partager le lien « \(r.0) »")
                    }
                }
            }
            .carte()
        }
    }
}

/// Moi › Données : ce qui est gardé sur l'appareil — les sessions terminées, la corbeille (A1170).
struct DonneesView: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @State private var exporter = false
    @State private var importer = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Mesure.gapGroupe) {
                VStack(spacing: 0) {
                    NavigationLink { SessionsView() } label: {
                        RangeeListe(titre: "Sessions terminées", icone: "clock.arrow.circlepath", valeur: "\(bibliotheque.historique.count)")
                    }
                    .buttonStyle(.plain)
                    FiletRangee(retrait: Mesure.cardPad + 36)
                    NavigationLink { CorbeilleView() } label: {
                        RangeeListe(titre: "Corbeille", icone: "trash", valeur: "\(bibliotheque.corbeille.count)")
                    }
                    .buttonStyle(.plain)
                }
                .carte()
                // « Exporter mes données » (A990) et « Importer un fichier » : le même fichier que la PWA (A2007).
                VStack(spacing: 0) {
                    Button { exporter = true } label: {
                        RangeeListe(titre: "Exporter mes données", icone: "square.and.arrow.up")
                    }
                    .buttonStyle(.plain)
                    FiletRangee(retrait: Mesure.cardPad + 36)
                    Button { importer = true } label: {
                        RangeeListe(titre: "Importer un fichier", icone: "square.and.arrow.down")
                    }
                    .buttonStyle(.plain)
                }
                .carte()
                Text("Tout est gardé sur cet appareil. Un élément supprimé se reprend depuis la corbeille pendant \(bibliotheque.joursCorbeille) jours.")
                    .font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2)
                    .padding(.horizontal, Mesure.cardPad)
            }
            .padding(18)
            .frame(maxWidth: 820)
            .frame(maxWidth: .infinity)
        }
        .background(Color.Contrat.amb)
        .navigationTitle("Données")
        .modifier(ExportAides(ids: nil, base: "aides-cognitives", presente: $exporter))
        .modifier(PorteImport(presente: $importer))
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }
}

/// Les collections : un rangement PERSONNEL (A475), qui ne change rien pour les autres. « Garder
/// en tête » les montre sur l'accueil (A598).
struct CollectionsView: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @State private var nouvelle = false
    @State private var nom = ""
    /// U35 : supprimer une collection se confirme, comme la PWA, en la nommant.
    @State private var aSupprimer: CollectionPerso?

    var body: some View {
        List {
            Group {
            ForEach(bibliotheque.collections) { c in
                NavigationLink { CollectionView(id: c.id) } label: {
                    LabeledContent {
                        Text("\(bibliotheque.catalogue.elements(de: c).count)").monospacedDigit()
                    } label: {
                        Label(c.nom, systemImage: c.enTete ? "pin.fill" : "bookmark")
                    }
                }
                .swipeActions {
                    Button("Supprimer", systemImage: "trash") { aSupprimer = c }.tint(Color.Contrat.crit)
                    Button(c.enTete ? "Retirer de l’accueil" : "Garder en tête", systemImage: c.enTete ? "pin.slash" : "pin") {
                        bibliotheque.basculerEnTete(c.id)
                    }
                }
            }
        }
            .rangeePWA()
        }
        .listePWA()
        .alert("Supprimer la collection « \(aSupprimer?.nom ?? "") » ?",
               isPresented: Binding(get: { aSupprimer != nil }, set: { if !$0 { aSupprimer = nil } })) {
            Button("Supprimer", role: .destructive) { if let c = aSupprimer { bibliotheque.supprimerCollection(c.id) }; aSupprimer = nil }
            Button("Annuler", role: .cancel) { aSupprimer = nil }
        } message: { Text("Les aides et les protocoles qu’elle range restent dans leur bibliothèque.") }
        .overlay {
            if bibliotheque.collections.isEmpty {
                CarteVide(titre: "Aucune collection",
                          phrase: "Rangez vos aides et vos protocoles à votre façon. Vos collections ne changent rien pour les autres.").carteVidePosee()
            }
        }
        .navigationTitle("Collections")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar {
            Button("Nouvelle collection", systemImage: "plus") { nouvelle = true }
                .disabled(bibliotheque.collections.count >= Rangement.collectionsMax)
        }
        .alert("Nouvelle collection", isPresented: $nouvelle) {
            TextField("Nom", text: $nom)
            Button("Annuler", role: .cancel) { nom = "" }
            Button("Créer") { bibliotheque.creerCollection(nom); nom = "" }
        }
    }
}

struct CollectionView: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    let id: String
    @State private var renommer = false
    @State private var nom = ""

    var body: some View {
        if let c = bibliotheque.collection(id) {
            List {
                Group {
                let els = bibliotheque.catalogue.elements(de: c)
                ForEach(els) { e in
                    NavigationLink { DetailElement(id: e.id) } label: { RangeeElement(element: e) }
                        .swipeActions {
                            Button("Retirer", systemImage: "minus.circle") { bibliotheque.basculer([e.id], dans: c.id) }
                        }
                }
                let absents = c.ids.count - els.count
                if absents > 0 {
                    Text("\(absents) élément\(absents > 1 ? "s" : "") indisponible\(absents > 1 ? "s" : "") (supprimé ou retiré).")
                        .font(.ui(Mesure.tMeta, .medium, relativeTo: .footnote)).foregroundStyle(Color.Contrat.ink2)
                }
            }
                .rangeePWA()
            }
            .listePWA()
            .overlay {
                if c.ids.isEmpty {
                    CarteVide(titre: "Collection vide", phrase: "Maintenez une aide ou un protocole, puis « Collection ».").carteVidePosee()
                }
            }
            .navigationTitle(c.nom)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                Menu("Collection", systemImage: "ellipsis.circle") {
                    Button(c.enTete ? "Retirer de l’accueil" : "Garder en tête de l’accueil", systemImage: "pin") { bibliotheque.basculerEnTete(c.id) }
                    Button("Renommer…", systemImage: "pencil") { nom = c.nom; renommer = true }
                }
            }
            .alert("Renommer", isPresented: $renommer) {
                TextField("Nom", text: $nom)
                Button("Annuler", role: .cancel) {}
                Button("Renommer") { bibliotheque.renommerCollection(c.id, nom) }
            }
        } else {
            CarteVide(titre: "Collection supprimée").carteVidePosee()
        }
    }
}

/// LA CORBEILLE (A1170) : ce qui a été supprimé se reprend pendant la durée réglée, les jours
/// comptés au calendrier (A1172).
struct CorbeilleView: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @State private var aEffacer: [String] = []
    @State private var confirmer = false
    @State private var remisPerso: String?

    var body: some View {
        let els = bibliotheque.corbeille
        List {
            Group {
            Section {
                ForEach(els) { e in
                    // U34 : « Restaurer » visible sur la rangée, comme les boutons de la PWA ; le balayage reste un raccourci.
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(e.titre.isEmpty ? "Sans titre" : e.titre).font(.ui(Mesure.tItem, .semibold, relativeTo: .body))
                            Text(bibliotheque.quand(e)).font(.ui(Mesure.tMeta, .medium, relativeTo: .caption)).foregroundStyle(Color.Contrat.ink2)
                        }
                        Spacer(minLength: 8)
                        Button("Restaurer") { restaurer(e) }
                            .buttonStyle(.pwaContour).controlSize(.small)
                    }
                    .swipeActions(edge: .leading) {
                        Button("Restaurer", systemImage: "arrow.uturn.backward") { restaurer(e) }.tint(Color.Contrat.act)
                    }
                    .swipeActions(edge: .trailing) {
                        Button("Supprimer définitivement", systemImage: "trash") { aEffacer = [e.id]; confirmer = true }.tint(Color.Contrat.crit)
                    }
                    .contextMenu {
                        Button("Restaurer", systemImage: "arrow.uturn.backward") { restaurer(e) }
                        Button("Supprimer définitivement", systemImage: "trash", role: .destructive) { aEffacer = [e.id]; confirmer = true }
                    }
                }
            } header: {
                Text("Gardé \(bibliotheque.joursCorbeille) jours, puis effacé")
            }
        }
            .rangeePWA()
        }
        .listePWA()
        .overlay {
            if els.isEmpty { CarteVide(titre: "La corbeille est vide").carteVidePosee() }
        }
        .navigationTitle("Corbeille")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar {
            if !els.isEmpty {
                Button("Vider", role: .destructive) { aEffacer = els.map(\.id); confirmer = true }
            }
        }
        .alert(aEffacer.count == 1 ? "Supprimer définitivement cet élément ?" : "Vider la corbeille ?",
                            isPresented: $confirmer) {
            Button("Supprimer définitivement", role: .destructive) { bibliotheque.effacer(aEffacer); aEffacer = [] }
            Button("Annuler", role: .cancel) {}
        } message: { Text(aEffacer.count == 1 ? "Il ne pourra plus être repris." : "Les \(aEffacer.count) éléments ne pourront plus être repris.") }
        .alert("Remis dans Perso", isPresented: Binding(get: { remisPerso != nil }, set: { if !$0 { remisPerso = nil } })) {
            Button("OK", role: .cancel) {}
        } message: { Text(remisPerso ?? "") }
    }

    /// `trashRestore` : un élément d'une bibliothèque où l'on n'écrit plus revient dans Perso, et on le dit (audit U4).
    private func restaurer(_ e: Element) {
        let nom = bibliotheque.nomBibliotheque(e.commun.bibliotheque)
        if bibliotheque.restaurer(e.id) {
            remisPerso = "« \(e.titre.isEmpty ? "Sans titre" : e.titre) » est revenu dans Perso : vous ne modifiez plus « \(nom) »."
        }
    }
}

/// L'historique des sessions terminées, groupé en jours du calendrier (A1296), chacune avec son compte rendu.
struct SessionsView: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    /// U8 : supprimer un compte rendu se confirme (`deleteSession`) : l'aide, le jour, l'heure, et pas de corbeille.
    @State private var aSupprimer: Session?

    var body: some View {
        let jours = Dictionary(grouping: bibliotheque.historique) { Calendar.current.startOfDay(for: $0.debut) }
        List {
            Group {
            if bibliotheque.historique.isEmpty {
                CarteVide(titre: "Aucune session terminée", phrase: "Le compte rendu d’une session reste lisible ici après « Terminer ».")
                    .listRowBackground(Color.clear).listRowInsets(EdgeInsets())
            }
            ForEach(jours.keys.sorted(by: >), id: \.self) { j in
                Section(j.formatted(date: .complete, time: .omitted)) {
                    ForEach(jours[j] ?? []) { s in
                        NavigationLink {
                            CompteRenduView(session: s, aide: bibliotheque.aide(s.aideId)?.avec(s))
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(bibliotheque.aide(s.aideId)?.titre ?? s.aideTitre).font(.ui(Mesure.tItem, .bold, relativeTo: .headline))
                                Text("\(s.debut.formatted(date: .omitted, time: .shortened))\(s.exercice ? "\u{00A0}· exercice" : "")\(s.nom.isEmpty ? "" : "\u{00A0}· " + s.nom)")
                                    .font(.ui(Mesure.tBody, .medium, relativeTo: .subheadline)).foregroundStyle(Color.Contrat.ink2)
                            }
                        }
                        .swipeActions {
                            Button("Supprimer", systemImage: "trash") { aSupprimer = s }.tint(Color.Contrat.crit)
                        }
                    }
                }
            }
        }
            .rangeePWA()
        }
        .listePWA()
        .alert("Supprimer cette session ?", isPresented: Binding(get: { aSupprimer != nil }, set: { if !$0 { aSupprimer = nil } })) {
            Button("Supprimer", role: .destructive) { if let s = aSupprimer { bibliotheque.supprimerDeLHistorique(s.id) }; aSupprimer = nil }
            Button("Annuler", role: .cancel) { aSupprimer = nil }
        } message: {
            if let s = aSupprimer {
                Text("« \(bibliotheque.aide(s.aideId)?.titre ?? s.aideTitre) », \(s.debut.formatted(date: .abbreviated, time: .shortened)) : le compte rendu sera effacé de l’historique, sans corbeille.")
            }
        }
        .navigationTitle("Sessions")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }
}
