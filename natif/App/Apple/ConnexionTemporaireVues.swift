import SwiftUI
import AidesModele
import AidesBibliotheque
import AidesCompte

// LA CONNEXION TEMPORAIRE, vue de l'appareil connecté (A2121 ; PWA : A643, A656, A883). « Connecter un appareil » ouvre le
// viseur d'un toucher ; le nombre, puis l'heure, une étape à la fois. « Connexions temporaires » liste ce qui est connecté,
// prolonge, déconnecte, et règle les deux fins de garde proposées (elles suivent le compte, `prefs.linkFins`).

private func signe(_ nom: String) -> String {
    nom.contains("iPad") ? "ipad" : nom.contains("iPhone") || nom.contains("Android") ? "iphone" : "desktopcomputer"
}

private struct MotDeRefus: View {
    let mot: String
    init(_ m: String) { mot = m }
    var body: some View {
        Text("△ " + mot).font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.warn).textCase(nil)
            .fixedSize(horizontal: false, vertical: true)
    }
}

#if os(iOS)
struct ConnecterAppareilFeuille: View {
    @Environment(ConnexionsTemporaires.self) private var liens
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(\.dismiss) private var fermer

    private enum Etape {
        case viseur, lecture
        case demande(DemandePoste)
        case refus(String)
        case connecte(DemandePoste, Date?)
        case deconnecte
    }
    @State private var etape = Etape.viseur
    @State private var nombreVu = false
    @State private var faux: Int?
    @State private var erreurs = 0
    @State private var fins: [FinProposee] = []
    @State private var fin: Date?
    @State private var occupe = false
    @State private var echec: String?

    private var titre: String {
        switch etape {
        case .viseur, .lecture, .refus: "Connecter un appareil"
        case .demande(let d): d.deverrouiller ? "Déverrouiller l’appareil ?" : "Connecter cet appareil ?"
        case .connecte(let d, _): d.deverrouiller ? "Appareil déverrouillé" : "Appareil connecté"
        case .deconnecte: "Appareil déconnecté"
        }
    }
    private var fini: Bool {
        switch etape { case .connecte, .deconnecte: true; default: false }
    }

    var body: some View {
        NavigationStack {
            Group {
                if case .viseur = etape {
                    ViseurQR(consigne: "Visez le code affiché sur l’écran devant vous. Sur cet appareil : Moi › Se connecter › Temporaire.",
                             refus: "Ce n’est pas un code de connexion d’appareil.") { lu in
                        guard let l = LienPoste.lire(lu) else { return false }
                        if case .viseur = etape { etape = .lecture; Task { await lire(l) } }
                        return true
                    }
                    .navigationTitle(titre).navigationBarTitleDisplayMode(.inline)
                } else {
                    List { contenu }.pageDeReglages(titre)
                }
            }
            .toolbar {
                if fini { ToolbarItem(placement: .confirmationAction) { Button("Terminé") { fermer() } } }
                else { ToolbarItem(placement: .cancellationAction) { Button("Annuler") { fermer() } } }
            }
            .interactiveDismissDisabled(occupe)
        }
    }

    private func lire(_ l: LienPoste) async {
        // La durée permise d'abord : elle borne les heures proposées.
        if liens.appareils == nil { await liens.charger() }
        switch await liens.viser(l) {
        case .refus(let m): etape = .refus(m)
        case .demande(let d):
            nombreVu = false; faux = nil; erreurs = 0; echec = nil
            fins = d.deverrouiller ? [] : FinsDeGarde.proposees(.now, FinsDeGarde.normer(bibliotheque.preference("linkFins")), dureeMax: liens.dureeMax)
            fin = fins.first(where: \.parDefaut)?.quand
            etape = .demande(d)
        }
    }

    @ViewBuilder private var contenu: some View {
        switch etape {
        case .viseur: EmptyView()
        case .lecture:
            Section { HStack(spacing: 10) { ProgressView(); Text("Lecture du code…").foregroundStyle(Color.Contrat.ink2) } }.rangeePWA()
        case .refus(let m): refuse(m)
        case .demande(let d): demande(d)
        case .connecte(let d, let f): connecte(d, f)
        case .deconnecte:
            Section { Text("Cet appareil n’a plus accès à votre compte.").fixedSize(horizontal: false, vertical: true) }.rangeePWA()
        }
    }

    @ViewBuilder private func refuse(_ m: String) -> some View {
        Section { Text(m).foregroundStyle(Color.Contrat.ink).fixedSize(horizontal: false, vertical: true) }.rangeePWA()
        Section {
            Button { etape = .viseur } label: { Text("Viser à nouveau").frame(maxWidth: .infinity) }.buttonStyle(.pwaPlein)
        }
        .rangeeNue()
    }

    @ViewBuilder private func demande(_ d: DemandePoste) -> some View {
        Section {
            RangeeReglage(titre: d.nom, icone: signe(d.nom), sous: "Code affiché il y a \(d.secondes)\u{A0}s")
        } footer: { NoteReglages(Text("Ne confirmez que pour **un écran que vous avez devant vous**.")) }
        .rangeePWA()
        if !nombreVu {
            Section {
                HStack(spacing: 12) {
                    ForEach(d.lien.choix, id: \.self) { n in
                        Button { toucher(n, d) } label: { Text("\(n)").monospacedDigit().frame(maxWidth: .infinity) }
                            .buttonStyle(.pwaTrait)
                            .disabled(faux == n)
                    }
                }
            } header: { TeteReglages("Touchez le nombre affiché sur cet écran") } footer: {
                if erreurs > 0 {
                    MotDeRefus(erreurs > 1 ? "Toujours pas le bon nombre. Annulez : ce code ne vient peut-être pas de l’écran devant vous."
                          : "Ce n’est pas le nombre affiché. Regardez l’écran que vous avez devant vous.")
                }
            }
            .rangeeNue()
        } else {
            if !d.deverrouiller {
                Section {
                    ForEach(fins) { f in
                        Button { fin = f.quand } label: {
                            HStack(spacing: 8) {
                                RangeeReglage(titre: FinsDeGarde.jour(f.quand) + " " + FinsDeGarde.heure(f.quand),
                                              valeur: "dans " + FinsDeGarde.duree(f.quand.timeIntervalSinceNow))
                                Image(systemName: "checkmark").font(.system(size: 15, weight: .bold)).foregroundStyle(Color.Contrat.act)
                                    .opacity(fin == f.quand ? 1 : 0).accessibilityHidden(true)
                            }
                            .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(fin == f.quand ? .isSelected : [])
                    }
                } header: { TeteReglages("Jusqu’à quelle heure ?") } footer: {
                    NoteReglages("À cette heure, tout s’efface de l’appareil, après la session en cours s’il y en a une. Les sessions faites dessus rejoignent votre historique.")
                }
                .rangeePWA()
            }
            Section {
                Button { Task { await accorder(d) } } label: {
                    Text(occupe ? "Envoi…" : d.deverrouiller ? "Déverrouiller" : "Connecter jusqu’à " + (fin.map { FinsDeGarde.enClair($0) } ?? ""))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.pwaPlein).disabled(occupe || (!d.deverrouiller && fin == nil))
            }
            .rangeeNue()
        }
    }

    private func toucher(_ n: Int, _ d: DemandePoste) {
        if n == d.lien.nombre { nombreVu = true } else { faux = n; erreurs += 1 }
    }

    private func accorder(_ d: DemandePoste) async {
        guard !occupe else { return }
        occupe = true
        defer { occupe = false }
        if let m = await liens.accorder(d, jusqua: fin) { etape = .refus(m) } else { etape = .connecte(d, d.deverrouiller ? nil : fin) }
    }

    @ViewBuilder private func connecte(_ d: DemandePoste, _ f: Date?) -> some View {
        Section {
            RangeeReglage(titre: d.nom, icone: "checkmark.circle", sous: f.map { "Jusqu’à " + FinsDeGarde.enClair($0) } ?? "Il se met à jour dans quelques secondes")
        } footer: {
            if f != nil { NoteReglages("Il s’ouvre dans quelques secondes et affiche votre adresse. Pour prolonger ou déconnecter : Moi › Connexions temporaires.") }
        }
        .rangeePWA()
        if f != nil {
            // Le dernier mot à celui qui approuve : un code relayé par un faux site se retire d'un geste.
            Section {
                GesteReglage(titre: "Déconnecter", icone: "xmark.circle", retire: true) {
                    guard !occupe else { return }
                    occupe = true
                    Task {
                        echec = await liens.deconnecter(d.lien.id)
                        occupe = false
                        if echec == nil { etape = .deconnecte }
                    }
                }
            } header: { TeteReglages("Rien ne s’ouvre devant vous ?") } footer: {
                if let echec { MotDeRefus(echec) } else { NoteReglages("Ce n’était pas votre écran : retirez-lui l’accès.") }
            }
            .rangeePWA()
        }
    }
}
#endif

/// Moi › « Connexions temporaires ».
struct ConnexionsTemporairesView: View {
    @Environment(ConnexionsTemporaires.self) private var liens
    @Environment(Bibliotheque.self) private var bibliotheque
    @State private var connecter = false
    @State private var ouvert: AppareilTemporaire?

    var body: some View {
        TimelineView(.everyMinute) { t in
            List {
                Section {
                    if let l = liens.appareils {
                        if l.isEmpty { Text("Aucun appareil connecté temporairement.").foregroundStyle(Color.Contrat.ink2).fixedSize(horizontal: false, vertical: true) }
                        ForEach(l) { a in
                            let reste = a.fin.timeIntervalSince(t.date)
                            Button { ouvert = a } label: {
                                HStack(spacing: 8) {
                                    RangeeReglage(titre: a.nom, icone: signe(a.nom),
                                                  sous: (reste <= 3600 ? "△ " : "") + "jusqu’à " + FinsDeGarde.enClair(a.fin, t.date) + ", reste " + FinsDeGarde.duree(reste),
                                                  alerte: reste <= 3600)
                                    Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundStyle(Color.Contrat.rowChevC)
                                        .accessibilityHidden(true)
                                }
                                .contentShape(.rect)
                            }
                            .buttonStyle(.plain)
                        }
                    } else if liens.indisponible {
                        Text("Liste indisponible hors ligne.").foregroundStyle(Color.Contrat.ink2)
                        GesteReglage(titre: "Réessayer", icone: "arrow.clockwise") { Task { await liens.charger() } }
                    } else {
                        HStack(spacing: 10) { ProgressView(); Text("Chargement…").foregroundStyle(Color.Contrat.ink2) }
                    }
                    #if os(iOS)
                    if ViseurQR.possible {
                        GesteReglage(titre: "Connecter un appareil", icone: "qrcode.viewfinder") { connecter = true }
                    }
                    #endif
                } footer: {
                    NoteReglages("Pour ouvrir vos aides sur un ordinateur du service : sur cet ordinateur, Moi › Se connecter › Temporaire, puis visez le code affiché avec votre iPhone ou votre iPad. La connexion se termine seule à son heure, \(liens.dureeMax)\u{A0}h au plus, puis l’appareil s’efface.")
                }
                .rangeePWA()
                Section {
                    heure("Première heure", 0)
                    heure("Seconde heure", 1)
                } header: { TeteReglages("Mes fins de garde") } footer: {
                    NoteReglages("Les deux heures proposées à chaque connexion. Comptez la marge : 10:00 pour une garde qui finit à 9:30.")
                }
                .rangeePWA()
            }
            .pageDeReglages("Connexions temporaires")
        }
        .task { await liens.charger() }
        .refreshable { await liens.charger() }
        .sheet(item: $ouvert) { AppareilTemporaireFeuille(appareil: $0).couvreLaFenetre() }
        #if os(iOS)
        .sheet(isPresented: $connecter) { ConnecterAppareilFeuille().couvreLaFenetre() }
        #endif
    }

    private func heure(_ titre: String, _ i: Int) -> some View {
        let c = FinsDeGarde.calendrier
        return DatePicker(titre, selection: Binding(
            get: {
                let p = FinsDeGarde.normer(bibliotheque.preference("linkFins"))[i].split(separator: ":").compactMap { Int($0) }
                return c.date(bySettingHour: p[0], minute: p[1], second: 0, of: .now) ?? .now
            },
            set: { d in
                var f = FinsDeGarde.normer(bibliotheque.preference("linkFins"))
                f[i] = FinsDeGarde.heure(d)
                guard f[0] != f[1] else { return }   // deux fois la même heure : la précédente reste
                bibliotheque.poserPreference("linkFins", .array(f.sorted().map(JSON.string)))
            }), displayedComponents: .hourAndMinute)
            .frame(minHeight: 32)
    }
}

/// Un appareil connecté : son heure de fin, prolonger, déconnecter et effacer.
struct AppareilTemporaireFeuille: View {
    @Environment(ConnexionsTemporaires.self) private var liens
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(\.dismiss) private var fermer
    let appareil: AppareilTemporaire
    @State private var occupe = false
    @State private var echec: String?
    @State private var confirmer = false

    var body: some View {
        let a = liens.appareils?.first { $0.id == appareil.id } ?? appareil
        let limite = a.depuis.addingTimeInterval(Double(liens.dureeMax) * 3600)
        let suivante = FinsDeGarde.proposees(.now, FinsDeGarde.normer(bibliotheque.preference("linkFins")), dureeMax: liens.dureeMax)
            .map(\.quand).first { $0 > a.fin.addingTimeInterval(900) && $0 <= limite }
        NavigationStack {
            List {
                Section {
                    RangeeReglage(titre: "Se déconnecte à", icone: "clock", sous: "reste " + FinsDeGarde.duree(a.fin.timeIntervalSinceNow),
                                  valeur: FinsDeGarde.enClair(a.fin))
                } footer: {
                    NoteReglages("Connecté depuis \(FinsDeGarde.heure(a.depuis)). À l’heure de fin, l’appareil s’efface.")
                }
                .rangeePWA()
                Section {
                    GesteReglage(titre: "Prolonger d’une heure", icone: "plus") { prolonger(a, a.fin.addingTimeInterval(3600)) }
                        .disabled(occupe || a.fin.addingTimeInterval(3600) > limite)
                        .opacity(a.fin.addingTimeInterval(3600) > limite ? 0.45 : 1)
                    if let suivante {
                        GesteReglage(titre: "Prolonger jusqu’à " + FinsDeGarde.enClair(suivante), icone: "clock.arrow.circlepath") { prolonger(a, suivante) }
                            .disabled(occupe)
                    }
                } footer: {
                    if let echec { MotDeRefus(echec) } else { NoteReglages("Au plus \(liens.dureeMax)\u{A0}h après la connexion.") }
                }
                .rangeePWA()
                Section {
                    GesteReglage(titre: "Déconnecter et effacer…", retire: true) { confirmer = true }.disabled(occupe)
                }
                .rangeePWA()
            }
            .pageDeReglages(a.nom)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Terminé") { fermer() } } }
            .confirmationDialog("Déconnecter \(a.nom) ?", isPresented: $confirmer, titleVisibility: .visible) {
                Button("Déconnecter", role: .destructive) {
                    occupe = true
                    Task { echec = await liens.deconnecter(a.id); occupe = false; if echec == nil { fermer() } }
                }
            } message: {
                Text("Il s’arrête dès qu’il l’apprend, 15 secondes au plus s’il est en ligne. Une session en cours dessus n’est pas coupée : il s’effacera à sa fin.")
            }
        }
    }

    private func prolonger(_ a: AppareilTemporaire, _ f: Date) {
        occupe = true
        Task { echec = await liens.prolonger(a, jusqua: f); occupe = false }
    }
}
