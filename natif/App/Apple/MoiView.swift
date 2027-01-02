import SwiftUI
import UserNotifications
import AidesModele
import AidesBibliotheque
import AidesMoteur
import AidesCompte

/// MOI, en racine et en pages (A880, A886, A990 ; dessin des Réglages d'iOS, A2048) : le compte, ce qui règle l'app, ses
/// bibliothèques, ses données, « Veille et IA » (A2202), « Prendre en main », la version en pied : aucune rangée qui ne mène
/// nulle part (A1160).
struct MoiView: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(Compte.self) private var compte
    @Environment(Synchronisation.self) private var synchro
    @Environment(ConnexionsTemporaires.self) private var temporaires
    @State private var rejoindre = false
    @State private var connecterUnAppareil = false
    /// En large : la page ouverte à côté de la liste, comme les Réglages de l'iPad.
    @State private var choix: PageMoi = .affichage
    /// Assez large pour deux colonnes, et non la largeur : elle change à chaque image quand la barre latérale s'ouvre (A2136).
    @State private var large: Bool?
    nonisolated private static let deux: CGFloat = 840
    @Environment(\.etroitTenu) private var etroit
    /// En étroit, les pages poussées ; tenu à part pour qu'un iPad tourné garde la page ouverte (A2142).
    @State private var chemin = NavigationPath()
    @State private var poussee: PageMoi?
    /// Une page touchée, pas celle montrée d'office.
    @State private var touchee = false

    enum PageMoi: Hashable { case compte, affichage, bibliotheques, donnees, liens, veille, temporaires, administration, prendreEnMain, role }

    private var cote: Bool {
        #if os(iOS)
        if etroit { return false }
        return large ?? (FenetreConnue.taille.width - 320 >= Self.deux)
        #else
        // Mac : deux piles de navigation dans une fenêtre se disputent son titre et sa barre, l'app s'y figeait (A2056).
        return false
        #endif
    }
    /// Déconnecté, ce qui demandait un compte n'est plus là.
    private var ouverte: PageMoi {
        switch choix {
        case .bibliotheques, .temporaires: compte.connecte ? choix : .compte
        case .administration: compte.connecte && synchro.administrateur ? choix : .compte
        default: choix
        }
    }

    @ViewBuilder private func page(_ p: PageMoi) -> some View {
        switch p {
        case .compte: CompteView()
        case .affichage: AffichageView()
        case .bibliotheques: MesBibliothequesView()
        case .donnees: DonneesView()
        case .liens: LiensView()
        case .veille: VeilleEtIAView()
        case .temporaires: ConnexionsTemporairesView()
        case .administration: AdministrationView()
        case .prendreEnMain: PrendreEnMainView()
        case .role: RoleView()
        }
    }

    /// Une rangée de la liste : elle ouvre sa page à côté, ou la pousse.
    @ViewBuilder private func porte<L: View>(_ p: PageMoi, @ViewBuilder _ mot: () -> L) -> some View {
        if cote {
            let on = ouverte == p
            Button { choix = p; touchee = true } label: {
                HStack(spacing: 8) {
                    mot()
                    Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundStyle(Color.Contrat.rowChevC)
                        .accessibilityHidden(true)
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .listRowBackground(on ? Color.Contrat.primarySoft : Color.Contrat.work)
            .accessibilityAddTraits(on ? .isSelected : [])
        } else {
            NavigationLink(value: p) { mot() }
        }
    }

    private var motVeille: String {
        let v = bibliotheque.veille
        return !v.active ? "éteinte" : v.enPause(Suivi.aujourdhui()) ? "en pause" : "active"
    }
    private var motTheme: String {
        switch bibliotheque.theme { case "light": "Clair"; case "dark": "Sombre"; default: "Auto" }
    }

    var body: some View {
        HStack(spacing: 0) {
            liste.frame(maxWidth: cote ? 360 : .infinity)
            if cote {
                Rectangle().fill(Color.Contrat.line).frame(width: 1).ignoresSafeArea()
                NavigationStack {
                    page(ouverte).navigationDestination(for: String.self) { DetailElement(id: $0) }.destinationsVeille()
                }
                .colonneDeLieu(880)
                .environment(\.grandTitre, true)
                .id(ouverte)
            }
        }
        .mesureTenue(Bool.self, sousCouvert: true) { $0.size.width >= Self.deux } action: { large = $0 }
        .onChange(of: cote) { _, c in
            if c { if let p = poussee { choix = p; touchee = true }; chemin = NavigationPath() }
            else if touchee { var n = NavigationPath(); n.append(ouverte); chemin = n }
        }
        .onChange(of: chemin.isEmpty) { _, vide in if vide, !cote { poussee = nil; touchee = false } }
        .sheet(isPresented: $rejoindre) { RejoindreFeuille().couvreLaFenetre() }
        #if os(iOS)
        .sheet(isPresented: $connecterUnAppareil) { ConnecterAppareilFeuille().couvreLaFenetre() }
        #endif
        .task(id: compte.session?.utilisateur) { if compte.connecte && bibliotheque.sessions.isEmpty { await temporaires.charger() } }
    }

    private var liste: some View {
        NavigationStack(path: $chemin) {
            List {
                Section {
                    porte(.compte) { rangeeCompte }
                }
                .rangeePWA()
                Section {
                    porte(.affichage) { RangeeReglage(titre: "Affichage et alarmes", icone: "textformat.size", valeur: motTheme) }
                    if compte.connecte {
                        let n = synchro.invitations.count
                        porte(.bibliotheques) {
                            RangeeReglage(titre: "Bibliothèques", icone: "person.2",
                                          valeur: n > 0 ? "\(n) invitation\(n > 1 ? "s" : "")" : "\(bibliotheque.partagees.count + 1)")
                        }
                    }
                    porte(.donnees) {
                        let n = bibliotheque.catalogue.visibles.count
                        RangeeReglage(titre: "Données", icone: "internaldrive", valeur: "\(n)")
                    }
                    porte(.veille) { RangeeReglage(titre: "Veille et IA", icone: "newspaper", valeur: motVeille) }
                    porte(.liens) { RangeeReglage(titre: "Liens et raccourcis", icone: "link") }
                }
                .rangeePWA()
                // Le partage de session (A2015) : suivre la session d'un collègue avec le code qu'il montre.
                Section {
                    GesteReglage(titre: "Rejoindre une session", icone: "rectangle.on.rectangle.angled") { rejoindre = true }
                }
                .rangeePWA()
                // A2121 : prêter son compte à un ordinateur du service, le temps d'une garde.
                if compte.connecte {
                    Section {
                        #if os(iOS)
                        if ViseurQR.possible {
                            GesteReglage(titre: "Connecter un appareil", icone: "qrcode.viewfinder") { connecterUnAppareil = true }
                        }
                        #endif
                        porte(.temporaires) {
                            let n = temporaires.appareils?.count ?? 0
                            RangeeReglage(titre: "Connexions temporaires", icone: "desktopcomputer", valeur: n > 0 ? "\(n) en cours" : "")
                        }
                    }
                    .rangeePWA()
                }
                // A2019 : l'administrateur de l'établissement seul (le serveur le redit à chaque geste).
                if compte.connecte && synchro.administrateur {
                    Section {
                        porte(.administration) {
                            RangeeReglage(titre: "Administration", icone: "lock", sous: "Comptes, bibliothèques, règles")
                        }
                    }
                    .rangeePWA()
                }
                Section {
                    porte(.prendreEnMain) { RangeeReglage(titre: "Prendre en main", icone: "questionmark.circle") }
                    porte(.role) { RangeeReglage(titre: "Rôle et limites", icone: "shield") }
                } footer: {
                    NoteReglages("Aides cognitives, version \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "")")
                }
                .rangeePWA()
            }
            .font(.ui(Mesure.tItem, .regular))
            .listeDeLieu()
            .hautDeLieu()
            .titreDeLieu("Moi")
            .destinationsVeille()
            .navigationDestination(for: PageMoi.self) { p in page(p).onAppear { poussee = p } }
            .navigationDestination(for: String.self) { DetailElement(id: $0) }
        }
    }

    private var rangeeCompte: some View {
        HStack(spacing: 14) {
            if let e = compte.session?.email { PastilleInitiales(email: e, taille: 48) }
            else {
                Image(systemName: "person.crop.circle").font(.system(size: 34, weight: .light)).foregroundStyle(Color.Contrat.act)
                    .frame(width: 48, height: 48).accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 2) {
                let nom = Text(compte.session.map { adresseSecable($0.email) } ?? "Se connecter ou créer un compte")
                    .font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
                // Une adresse se coupe où l'on veut ; des mots, jamais en leur milieu (A2158).
                if compte.session == nil { nom.motsEntiers("Se connecter ou créer un compte", .ui(Mesure.tItem, .semibold)) } else { nom }
                Text(compte.connecte ? synchro.phrase : Markdown.typo("Facultatif : tout marche sans compte"))
                    .font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2)
            }
            .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading).contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}

/// Moi › « Affichage et alarmes » (A990, A1396) : le thème et la taille du texte, réglages de PERSONNE — ils suivent le
/// compte (`data.prefs`, comme la PWA) ; comment une session s'ouvre ; puis les notifications et « Tester l'alarme ».
struct AffichageView: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @State private var autorisation: UNAuthorizationStatus?
    @Environment(\.scenePhase) private var phase

    var body: some View {
        List {
            Section {
                ligne("Thème") {
                    Picker("Thème", selection: Binding(get: { bibliotheque.theme },
                                                       set: { bibliotheque.poserPreference("theme", .string($0)) })) {
                        Text("Auto").tag("auto"); Text("Clair").tag("light"); Text("Sombre").tag("dark")
                    }
                }
                ligne("Taille du texte") {
                    Picker("Taille du texte", selection: Binding(get: { bibliotheque.zoom },
                                                                 set: { bibliotheque.poserPreference("zoom", .number(Double($0))) })) {
                        Text("M").tag(100); Text("L").tag(115); Text("XL").tag(130)
                    }
                }
            } header: { TeteReglages("Affichage") } footer: {
                NoteReglages("Ces deux réglages suivent votre compte. La taille choisie dans les réglages du système reste la plus petite.")
            }
            .rangeePWA()
            Section {
                ligne("Une session s’ouvre sur") {
                    Picker("Une session s’ouvre sur", selection: Binding(get: { bibliotheque.modeLecture },
                                                                         set: { bibliotheque.poserPreference("readMode", .string($0)) })) {
                        Text("Un bloc").tag("overview"); Text("Tout voir").tag("static")
                    }
                }
            } header: { TeteReglages("En session") }
            .rangeePWA()
            Section {
                RangeeReglage(titre: "Notifications", icone: refusees ? "bell.slash" : "bell",
                              sous: refusees ? "△ Si vous quittez l’app, les minuteurs ne sonneront pas. À autoriser dans les réglages du système." : "",
                              alerte: refusees, valeur: motAutorisation)
                if autorisation == .notDetermined {
                    GesteReglage(titre: "Autoriser les notifications", icone: "bell.badge") { Task { await Alarmes.demander(); await relire() } }
                }
                GesteReglage(titre: "Tester l’alarme", icone: "speaker.wave.2") { Son.partage.fin() }
            } header: { TeteReglages("Alarmes") } footer: {
                NoteReglages("Un minuteur échu sonne, vibre et s’affiche en ambre. La notification prévient quand l’app est en arrière-plan.")
            }
            .rangeePWA()
        }
        .pageDeReglages("Affichage et alarmes")
        // Au retour des réglages du système aussi : la page disait encore « refusées » après les y avoir autorisées.
        .task(id: phase) { await relire() }
    }

    private var refusees: Bool { autorisation == .denied }
    private var motAutorisation: String {
        switch autorisation {
        case .authorized?, .provisional?: "autorisées"
        case .denied?: "refusées"
        case .notDetermined?: "à autoriser"
        default: ""
        }
    }
    private func relire() async { autorisation = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus }
    /// P3-12 : à 320 pt ou en grand texte, le segmenté passe sous son titre au lieu de le serrer.
    private func ligne<C: View>(_ titre: String, @ViewBuilder _ controle: () -> C) -> some View {
        let t = Text(titre).font(.ui(Mesure.tItem, .regular)).foregroundStyle(Color.Contrat.ink)
        let c = controle().labelsHidden().pickerStyle(.segmented).fixedSize()
        return ViewThatFits(in: .horizontal) {
            HStack(spacing: 12) { t.fixedSize(); Spacer(minLength: 8); c }
            VStack(alignment: .leading, spacing: 8) { t; c }.padding(.vertical, 6)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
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
        List {
            groupe("Adresses de l’application", Self.lignes.map { ($0.1, $0.2, LienApp.aller($0.0)) },
                   note: Text("Touchez une rangée pour partager ou copier son lien. Il ne transporte **aucune donnée** : il ouvre l’endroit, et ce qu’on y voit vient de l’appareil qui l’ouvre."))
            groupe("Bibliothèques", [("Perso", "person", LienApp.bibliotheque(nil))]
                   + bibliotheque.partagees.map { ($0.nom, "person.2", LienApp.bibliotheque($0.id)) })
            if !bibliotheque.collections.isEmpty {
                groupe("Collections", bibliotheque.collections.map { ($0.nom, "folder", LienApp.collection($0.id)) })
            }
            Section {} footer: {
                NoteReglages(Text("Dans l’app **Raccourcis** d’Apple, l’action « Ouvrir les URL » suivie d’un de ces liens se lance par Siri, depuis l’écran d’accueil ou un widget."))
            }
        }
        .pageDeReglages("Liens et raccourcis")
    }

    private func groupe(_ titre: String, _ rangs: [(String, String, LienApp)], note: Text? = nil) -> some View {
        Section {
            ForEach(Array(rangs.enumerated()), id: \.offset) { _, r in
                if let u = URL(string: r.2.adresse) {
                    ShareLink(item: u, subject: Text(r.0)) {
                        HStack(spacing: 8) {
                            RangeeReglage(titre: r.0, icone: r.1)
                            Image(systemName: "square.and.arrow.up").font(.system(size: 16, weight: .regular)).foregroundStyle(Color.Contrat.ink2)
                                .accessibilityHidden(true)
                        }
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Partager le lien « \(r.0) »")
                }
            }
        } header: { TeteReglages(titre) } footer: { if let note { NoteReglages(note) } }
        .rangeePWA()
    }
}

/// Moi › Données : ce qui est gardé sur l'appareil — les sessions terminées, la corbeille (A1170), l'export et l'import au
/// fichier de la PWA (A2007).
struct DonneesView: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @State private var exporter = false
    @State private var importer = false

    var body: some View {
        let v = bibliotheque.catalogue.visibles
        let a = v.filter(\.estAide).count, p = v.count - a
        List {
            Section {
                NavigationLink { SessionsView() } label: {
                    RangeeReglage(titre: "Sessions terminées", icone: "clock.arrow.circlepath", valeur: "\(bibliotheque.historique.count)")
                }
                NavigationLink { CorbeilleView() } label: {
                    RangeeReglage(titre: "Corbeille", icone: "trash", valeur: bibliotheque.corbeille.isEmpty ? "vide" : "\(bibliotheque.corbeille.count)")
                }
            } footer: {
                NoteReglages("\(a) aide\(a > 1 ? "s" : "") et \(p) protocole\(p > 1 ? "s" : "") sont gardés sur cet appareil. Ce que vous supprimez se reprend pendant \(bibliotheque.joursCorbeille) jours.")
            }
            .rangeePWA()
            Section {
                GesteReglage(titre: "Exporter mes données", icone: "square.and.arrow.up") { exporter = true }
                GesteReglage(titre: "Importer un fichier", icone: "square.and.arrow.down") { importer = true }
            } footer: {
                NoteReglages("Un export se relit sur l’app comme sur la version web. Rien n’est écrit à l’import avant votre accord.")
            }
            .rangeePWA()
        }
        .pageDeReglages("Données")
        .modifier(ExportAides(ids: nil, base: "aides-cognitives", presente: $exporter))
        .modifier(PorteImport(presente: $importer))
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
            Section {
            ForEach(bibliotheque.collections) { c in
                NavigationLink { ListeBibliotheque(contexte: Filtre(collection: c.id)) } label: {
                    RangeeReglage(titre: c.nom, icone: c.enTete ? "pin.fill" : "folder", valeur: "\(bibliotheque.catalogue.elements(de: c).count)")
                }
                .contextMenu {
                    Button(c.enTete ? "Retirer de l’accueil" : "Garder en tête", systemImage: c.enTete ? "pin.slash" : "pin") {
                        bibliotheque.basculerEnTete(c.id)
                    }
                    Button("Supprimer", systemImage: "trash", role: .destructive) { aSupprimer = c }.tint(Color.Contrat.crit)
                }
                .swipeActions {
                    Button("Supprimer", systemImage: "trash") { aSupprimer = c }.tint(Color.Contrat.crit)
                    Button(c.enTete ? "Retirer de l’accueil" : "Garder en tête", systemImage: c.enTete ? "pin.slash" : "pin") {
                        bibliotheque.basculerEnTete(c.id)
                    }
                }
            }
            } footer: {
                if !bibliotheque.collections.isEmpty {
                    NoteReglages("Pour ranger ce que vous utilisez, d’où que cela vienne. Vous seul les voyez. Une collection gardée en tête paraît la première sur l’accueil.")
                }
            }
            .rangeePWA()
        }
        .pageDeReglages("Collections")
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
            Section {
                ForEach(els) { e in
                    // U34 : « Restaurer » visible sur la rangée, comme les boutons de la PWA ; le balayage reste un raccourci.
                    HStack(spacing: 12) {
                        RangeeReglage(titre: e.titre.isEmpty ? "Sans titre" : e.titre, icone: e.estAide ? "checklist" : "doc.text",
                                      sous: e.estAide ? "Aide, " + bibliotheque.quand(e).replacingOccurrences(of: "supprimé ", with: "supprimée ").replacingOccurrences(of: "effacé ", with: "effacée ")
                                          : "Protocole, " + bibliotheque.quand(e))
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
                        Button("Supprimer définitivement", systemImage: "trash", role: .destructive) { aEffacer = [e.id]; confirmer = true }.tint(Color.Contrat.crit)
                    }
                }
            } footer: {
                if !els.isEmpty { NoteReglages("Ce que vous supprimez est gardé \(bibliotheque.joursCorbeille) jours, puis effacé.") }
            }
            .rangeePWA()
        }
        .pageDeReglages("Corbeille")
        .overlay {
            if els.isEmpty {
                CarteVide(titre: "La corbeille est vide", phrase: "Ce que vous supprimez reste ici \(bibliotheque.joursCorbeille) jours.").carteVidePosee()
            }
        }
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
            if bibliotheque.historique.isEmpty {
                CarteVide(titre: "Aucune session terminée", phrase: "Le compte rendu d’une session reste lisible ici après « Terminer ».")
                    .rangeeNue()
            }
            ForEach(jours.keys.sorted(by: >), id: \.self) { j in
                Section {
                    ForEach(jours[j] ?? []) { s in
                        NavigationLink {
                            CompteRenduView(session: s, aide: bibliotheque.aide(s.aideId)?.avec(s))
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(bibliotheque.aide(s.aideId)?.titre ?? s.aideTitre).font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
                                Text("\(s.debut.formatted(date: .omitted, time: .shortened))\(s.exercice ? "\u{00A0}· exercice" : "")\(s.nom.isEmpty ? "" : "\u{00A0}· " + s.nom)")
                                    .font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2)
                            }
                        }
                        .swipeActions {
                            Button("Supprimer", systemImage: "trash") { aSupprimer = s }.tint(Color.Contrat.crit)
                        }
                    }
                } header: { TeteReglages(j.formatted(date: .complete, time: .omitted).capitalisePremiere) }
                .rangeePWA()
            }
        }
        .pageDeReglages("Sessions")
        .alert("Supprimer cette session ?", isPresented: Binding(get: { aSupprimer != nil }, set: { if !$0 { aSupprimer = nil } })) {
            Button("Supprimer", role: .destructive) { if let s = aSupprimer { bibliotheque.supprimerDeLHistorique(s.id) }; aSupprimer = nil }
            Button("Annuler", role: .cancel) { aSupprimer = nil }
        } message: {
            if let s = aSupprimer {
                Text("« \(bibliotheque.aide(s.aideId)?.titre ?? s.aideTitre) », \(s.debut.formatted(date: .abbreviated, time: .shortened)) : le compte rendu sera effacé de l’historique, sans corbeille.")
            }
        }
    }
}
