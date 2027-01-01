import SwiftUI
import AidesModele
import AidesBibliotheque
import AidesCompte

/// Moi › Bibliothèques (A2048, `renderAuth` de la PWA : A685, A721, A479) : l'invitation qui attend une réponse en tête, les
/// bibliothèques partagées, la vôtre, puis « Nouvelle bibliothèque ». Une rangée ouvre « Gérer la bibliothèque ».
struct MesBibliothequesView: View {
    @Environment(Compte.self) private var compte
    @Environment(Synchronisation.self) private var synchro
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(\.scenePhase) private var phase
    @State private var aRefuser: Invitation?
    @State private var gerer: GroupeBibliotheque?
    @State private var nouvelle = false
    @State private var creation: CreationBibliotheque?
    @State private var dit: String?

    var body: some View {
        let groupes = bibliotheque.catalogue.groupes(partagees: bibliotheque.envoi.partagees)
        let partagees = groupes.filter { g in bibliotheque.envoi.partagees.contains { $0.id == g.cle } }
        let demandes = creation?.demandes ?? []
        List {
            if let dit {
                Section { Text(dit).font(.ui(Mesure.tItem, .regular)).foregroundStyle(dit.hasPrefix("△") ? Color.Contrat.warn : Color.Contrat.ink) }.rangeePWA()
            }
            ForEach(synchro.invitations) { i in
                Section { invitation(i) } header: { TeteReglages("Invitation") }.rangeePWA()
            }
            Section {
                if partagees.isEmpty {
                    Text("Aucune pour le moment. Une bibliothèque partagée réunit les aides et les protocoles d’une équipe.")
                        .font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2)
                }
                ForEach(partagees) { g in
                    Button { dit = nil; gerer = g } label: {
                        HStack(spacing: 8) {
                            RangeeReglage(titre: g.nom.isEmpty ? "Sans nom" : g.nom, icone: "person.2", sous: Self.droit(g.role))
                            Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundStyle(Color.Contrat.rowChevC)
                                .accessibilityHidden(true)
                        }
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                }
            } header: { TeteReglages("Partagées", partagees.isEmpty ? nil : partagees.count) }
            .rangeePWA()
            Section {
                RangeeReglage(titre: "Perso", icone: "person", sous: "Vous seul la voyez")
            } header: { TeteReglages("À vous") }
            .rangeePWA()
            if !demandes.isEmpty {
                Section {
                    ForEach(demandes) { d in
                        HStack(spacing: 12) {
                            RangeeReglage(titre: d.nom, icone: d.refusee ? "xmark" : "hourglass",
                                          sous: (d.refusee ? "Refusée par l’administrateur" : "En attente de l’administrateur")
                                              + (d.invites > 0 ? ", \(d.invites) invité\(d.invites > 1 ? "s" : "")" : ""))
                            Button(d.refusee ? "Effacer" : "Annuler la demande") {
                                Task { if await creation?.annuler(d) == false { dit = "△ Annulation impossible : vérifiez la connexion." } }
                            }
                            .buttonStyle(.pwaContour).controlSize(.small)
                        }
                    }
                } header: { TeteReglages("Vos demandes", demandes.count) }
                .rangeePWA()
            }
            Section {
                GesteReglage(titre: creation?.peutCreer == false ? "Demander une bibliothèque" : "Nouvelle bibliothèque", icone: "plus") { dit = nil; nouvelle = true }
            } footer: { NoteReglages("Une bibliothèque sert à partager. Pour ranger ce que vous utilisez, une collection suffit.") }
            .rangeePWA()
        }
        .pageDeReglages("Bibliothèques")
        .refreshable { await synchro.passerSansRepit(); await creation?.charger() }
        .task {
            if creation == nil { creation = CreationBibliotheque(compte: compte) }
            await creation?.charger()
        }
        // Une demande attend la réponse d'un administrateur : la page restée ouverte (iPad) la dit quand elle arrive.
        .task(id: phase == .active && (creation?.demandes.contains { !$0.refusee } ?? false)) {
            guard phase == .active else { return }
            while !Task.isCancelled, creation?.demandes.contains(where: { !$0.refusee }) == true {
                try? await Task.sleep(for: .seconds(10))
                if !Task.isCancelled { await creation?.charger() }
            }
        }
        .sheet(item: $gerer) { g in GererBibliothequeView(compte: compte, groupe: g) {}.couvreLaFenetre() }
        .sheet(isPresented: $nouvelle) {
            if let creation { NouvelleBibliothequeView(creation: creation) { dit = $0 }.couvreLaFenetre() }
        }
        .alert("Refuser l’invitation à « \(aRefuser?.nom ?? "cette bibliothèque") » ?",
               isPresented: Binding(get: { aRefuser != nil }, set: { if !$0 { aRefuser = nil } }), presenting: aRefuser) { i in
            Button("Refuser", role: .destructive) { repondre(i, false) }
            Button("Annuler", role: .cancel) {}
        } message: { _ in
            Text("Vous ne recevrez rien de cette bibliothèque. Un de ses administrateurs pourra vous réinviter.")
        }
    }

    static func droit(_ r: BibliothequePartagee.Role?) -> String {
        switch r { case .administrateur?: "Vous l’administrez"; case .editeur?: "Vous la modifiez"; default: "Lecture seule" }
    }

    private func invitation(_ i: Invitation) -> some View {
        let nom = i.nom.isEmpty ? "Bibliothèque partagée" : i.nom
        let role = switch i.role { case .lecteur: "lire"; case .editeur: "écrire"; case .administrateur: "l’administrer" }
        return VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(nom).font(.ui(Mesure.tStep, .bold)).foregroundStyle(Color.Contrat.ink)
                Text((i.par.isEmpty ? "On vous invite" : adresseSecable(i.par) + " vous invite") + " à \(i.role == .administrateur ? role : "y " + role).")
                    .font(.ui(Mesure.tItem, .regular)).foregroundStyle(Color.Contrat.ink2)
            }
            .fixedSize(horizontal: false, vertical: true)
            DeuxReponses(non: "Refuser", oui: "Rejoindre", quoi: nom, refuser: { aRefuser = i }, accepter: { repondre(i, true) })
        }
        .padding(.vertical, 6)
    }

    /// `inviteAnswer` : seul « ok » est un succès ; le reste est dit sur place (aucune fenêtre, rien en session).
    private func repondre(_ i: Invitation, _ ok: Bool) {
        Task {
            switch await synchro.repondre(i, accepter: ok) {
            case .rejointe: dit = "Vous avez rejoint « \(i.nom.isEmpty ? "la bibliothèque" : i.nom) ». Son contenu arrive."
            case .refusee: dit = nil
            case .introuvable: dit = "△ Cette invitation n’existe plus."
            case .nonPrise: dit = "△ Réponse non prise en compte : réessayez sur un appareil à vous."
            case .echec(let m): dit = "△ Réponse à l’invitation impossible : " + m
            }
        }
    }
}

/// « Nouvelle bibliothèque » (`renderNewLib`) : son nom, avec qui, à quel titre. Sans le droit de créer, la même feuille
/// envoie une demande (A479). Valider sans invité pose une question, une fois : une collection suffit peut-être (A1081).
struct NouvelleBibliothequeView: View {
    @Environment(\.dismiss) private var fermer
    @Environment(Synchronisation.self) private var synchro
    @Environment(Bibliotheque.self) private var bibliotheque
    let creation: CreationBibliotheque
    /// Ce qui s'est passé, dit par la page qui reste.
    let dire: (String) -> Void
    @State private var nom = ""
    @State private var qui = ""
    @State private var role = "editor"
    @State private var occupe = false
    @State private var refus: String?
    @State private var sansInvite = false
    @State private var abandon = false
    @FocusState private var focus: Bool
    @Environment(\.dynamicTypeSize) private var corps

    private var demande: Bool { creation.peutCreer == false }
    private var nomNet: String { nom.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var invites: [String] { CreationBibliotheque.adresses(qui) }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    TextField("Son nom", text: $nom, prompt: Text("Son nom, par exemple Équipe de garde")).accessibilityLabel("Son nom")
                        .focused($focus).submitLabel(.done).frame(minHeight: 32)
                } footer: {
                    if demande { NoteReglages("Un administrateur de l’établissement la crée. Vous en deviendrez administrateur, et les personnes indiquées y seront invitées.") }
                }
                .rangeePWA()
                Section {
                    TextField("Adresses e-mail", text: $qui, prompt: Text(corps.isAccessibilitySize ? "E-mails" : "Adresses e-mail"), axis: .vertical)
                        #if os(iOS)
                        .keyboardType(.emailAddress).textInputAutocapitalization(.never)
                        #endif
                        .autocorrectionDisabled().lineLimit(1...4).frame(minHeight: 32)
                    Picker("Rôle", selection: $role) {
                        ForEach(GestionBibliotheque.roles, id: \.self) { Text(GestionBibliotheque.nomDuRole($0)).tag($0) }
                    }
                } header: { TeteReglages("Avec qui ?", invites.isEmpty ? nil : invites.count) } footer: {
                    NoteReglages("Plusieurs adresses se séparent par une virgule. Chaque personne doit s’être connectée une fois à l’application. Un éditeur écrit, un lecteur consulte.")
                }
                .rangeePWA()
                if let refus {
                    Section { Text("△ " + refus).font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.warn) }.rangeePWA()
                }
            }
            .pageDeReglages(demande ? "Demander une bibliothèque" : "Nouvelle bibliothèque")
            .toolbar {
                // Entre « Annuler » et « Créer » grossis, le titre se resserre au lieu d'être coupé.
                ToolbarItem(placement: .principal) {
                    Text(demande ? "Demander une bibliothèque" : "Nouvelle bibliothèque").font(.ui(Mesure.tItem, .semibold))
                        .lineLimit(2).multilineTextAlignment(.center).minimumScaleFactor(0.5)
                        .dynamicTypeSize(...DynamicTypeSize.xLarge).accessibilityAddTraits(.isHeader)
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuler") { if nomNet.isEmpty && qui.isEmpty { fermer() } else { abandon = true } }.disabled(occupe)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(demande ? "Envoyer" : "Créer") { if invites.isEmpty { sansInvite = true } else { Task { await valider() } } }
                        .disabled(occupe || nomNet.isEmpty)
                }
            }
            .interactiveDismissDisabled(occupe || !nomNet.isEmpty || !qui.isEmpty)
            .onAppear { focus = true }
            .alert("Personne n’est invité", isPresented: $sansInvite) {
                Button("Créer plutôt une collection") {
                    if bibliotheque.creerCollection(nomNet) != nil { dire("Collection « \(nomNet) » créée, à vous seul."); fermer() }
                    else { refus = "Vous avez déjà \(Rangement.collectionsMax) collections : supprimez-en une d’abord." }
                }
                Button(demande ? "Demander quand même" : "Créer quand même") { Task { await valider() } }
                Button("Annuler", role: .cancel) {}
            } message: { Text("Pour ranger vos propres aides, une collection suffit : elle est à vous seul, et rien n’est copié.") }
            .alert("Abandonner cette bibliothèque ?", isPresented: $abandon) {
                Button("Abandonner", role: .destructive) { fermer() }
                Button("Continuer", role: .cancel) {}
            }
        }
    }

    private func valider() async {
        occupe = true; refus = nil
        defer { occupe = false }
        let n = nomNet
        switch await creation.creer(n, invites: invites, role: role) {
        case .refus(let m): refus = m
        case .demandee:
            dire("Demande envoyée. L’administrateur crée « \(n) » pour vous, elle apparaîtra ici.")
            fermer()
        case .creee(_, let non):
            dire("Bibliothèque « \(n) » créée." + (non.isEmpty ? "" : " Sans compte validé, donc pas invité\(non.count > 1 ? "s" : "") : \(non.joined(separator: ", "))."))
            fermer()
            await synchro.passer()
        }
    }
}

/// Moi › « Prendre en main » : s'exercer d'abord (rien ne s'apprend mieux que sur une aide), puis les gestes, chacun en
/// quelques lignes, et les mots de l'app (`GUIDE_GESTES`, `GLOSSAIRE` de la PWA, dits avec les mots de cette app).
struct PrendreEnMainView: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @State private var ouvert: String?

    private struct Entree: Identifiable { let id: String; let icone: String?; let texte: String; init(_ t: String, _ i: String?, _ x: String) { id = t; icone = i; texte = x } }

    private static let gestes: [Entree] = [
        Entree("Trouver une aide", "magnifyingglass", "La recherche lit les titres, les étapes et les doses. Une aide mise en accès direct est en tête de l’accueil."),
        Entree("Démarrer une session", "play", "Relisez « Quand l’utiliser », puis « Démarrer » : la durée court, les minuteurs sont prêts. « S’exercer », en haut à droite, fait la même chose sans patient."),
        Entree("Cocher une étape", "checkmark.circle", "Touchez-la quand le geste est fait : l’heure part au journal. Toucher de nouveau décoche. « Continuer » passe au bloc suivant."),
        Entree("Une étape qui attend son moment", "hourglass", "Sa condition est écrite près d’elle, un compte ou une échéance. Elle ne retient pas « Continuer ». La cocher avant demande une confirmation."),
        Entree("Lire les minuteurs", "timer", "Le premier minuteur et le premier compteur restent en vue. La Conduite les montre tous : touchez pour lancer ou compter."),
        Entree("Ouvrir une complication", "bolt", "La touche à l’éclair l’ouvre à tout moment. « Reprendre » ramène au bloc où vous étiez."),
        Entree("Horodater", "mappin", "Note l’heure d’un geste imprévu, que vous nommez ensuite. L’heure se corrige."),
        Entree("Tout voir", "rectangle.split.3x1", "L’aide entière, en trois vues : Liste, Page et Schéma. Rien ne s’y coche. La touche « Bloc » ramène au bloc en cours."),
        Entree("Partager la session", "person.2", "Un collègue suit et coche en direct sur son téléphone. Aucun texte libre ne voyage."),
        Entree("Terminer", "stop", "« Terminer la session » se maintient. Le compte rendu reste dans Moi, Données, Sessions terminées."),
        Entree("Écrire une aide", "square.and.pencil", "Des blocs, des étapes, des décisions. Elle naît en brouillon, et se valide une fois relue."),
    ]
    private static let mots: [Entree] = [
        Entree("Aide", nil, "Un parcours à cocher, bloc par bloc, en situation réelle ou en exercice."),
        Entree("Protocole", nil, "Un texte à lire : posologies, procédures, consignes. Il ne se coche pas."),
        Entree("Bibliothèque", nil, "Là où vivent les aides et les protocoles, et qui y a accès : « Perso », vous seul, ou partagée avec une équipe."),
        Entree("Collection", nil, "Votre rangement, à vous seul. Rien n’est copié ni déplacé, et une aide peut être dans plusieurs."),
        Entree("Session", nil, "Le déroulé réel d’une aide : durée, minuteurs, étapes horodatées, compte rendu."),
        Entree("Exercice", nil, "Une session de répétition, sans patient, marquée « Exercice » partout."),
        Entree("Bloc", nil, "Une étape du parcours : une liste d’actions à cocher."),
        Entree("Décision", nil, "Un bloc qui pose une question ; chaque réponse ouvre sa branche."),
        Entree("Complication", nil, "Un bloc qu’on ouvre à tout moment, hors de la suite normale."),
        Entree("Jalon", nil, "Un seuil de compteur qui fait paraître une consigne."),
        Entree("Critique, vigilance", nil, "Ce qui tue si on l’oublie ; là où l’on risque de se tromper, une dose ou un seuil."),
        Entree("Aperçu", nil, "Un bloc qu’on regarde sans y aller : rien ne s’y coche."),
        Entree("Repères posologiques", nil, "Les doses et les seuils à consulter pendant l’aide, sans les cocher."),
    ]

    var body: some View {
        List {
            Section {
                NavigationLink { ExercerSurView() } label: {
                    RangeeReglage(titre: "S’exercer sur une aide", icone: "graduationcap", sous: "Les gestes, un par un, sans trace clinique")
                }
                .disabled(!bibliotheque.catalogue.visibles.contains(where: \.estAide))
            }
            .rangeePWA()
            Section { ForEach(Self.gestes) { rangee($0) } } header: { TeteReglages("Les gestes") }.rangeePWA()
            Section { ForEach(Self.mots) { rangee($0) } } header: { TeteReglages("Les mots") }.rangeePWA()
        }
        .pageDeReglages("Prendre en main")
    }

    /// Une entrée s'ouvre sur place, une seule à la fois.
    private func rangee(_ e: Entree) -> some View {
        let o = ouvert == e.id
        return Button { withAnimation(Mouvement.moyen) { ouvert = o ? nil : e.id } } label: {
            HStack(alignment: .top, spacing: 8) {
                VStack(alignment: .leading, spacing: 6) {
                    RangeeReglage(titre: e.id, icone: e.icone)
                    if o {
                        Text(e.texte).font(.ui(Mesure.tItem, .regular)).foregroundStyle(Color.Contrat.ink2)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.leading, e.icone == nil ? 0 : 38).padding(.bottom, 6)
                    }
                }
                Image(systemName: "chevron.down").font(.system(size: 13, weight: .semibold)).foregroundStyle(Color.Contrat.rowChevC)
                    .rotationEffect(.degrees(o ? 180 : 0)).frame(height: 32).accessibilityHidden(true)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityValue(o ? "ouvert" : "replié")
    }
}

/// Choisir l'aide sur laquelle s'exercer : elle s'ouvre, « S'exercer » est en haut à droite.
private struct ExercerSurView: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    var body: some View {
        let L = bibliotheque.catalogue.visibles.filter(\.estAide).sorted { Texte.compare($0.titre, $1.titre) == .orderedAscending }
        List {
            Section {
                ForEach(L) { e in NavigationLink(value: e.id) { RangeeReglage(titre: e.titre.isEmpty ? "Sans titre" : e.titre) } }
            } footer: { NoteReglages("L’aide s’ouvre. Touchez « S’exercer », en haut à droite, puis « Exercice guidé » : les gestes viennent un par un.") }
            .rangeePWA()
        }
        .pageDeReglages("S’exercer sur une aide")
    }
}
