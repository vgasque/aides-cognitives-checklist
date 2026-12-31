import SwiftUI
import AidesModele
import AidesBibliotheque
import AidesCompte

/// « Gérer la bibliothèque » (A2028, `renderMembers` de la PWA, planche 20) : le nom enregistré sur place, les membres puis
/// les invités, l'invitation, l'IA, puis « Quitter » ou la zone sensible. Un lecteur ou un éditeur n'y voit que le nom
/// et « Quitter » : le serveur ne liste les membres qu'à un administrateur.
struct GererBibliothequeView: View {
    @Environment(\.dismiss) private var fermer
    @Environment(Synchronisation.self) private var synchro
    @Environment(Bibliotheque.self) private var bibliotheque
    @State private var g: GestionBibliotheque
    let estAdmin: Bool
    private let role: BibliothequePartagee.Role?
    @State private var categories = false
    /// Appelé quand la bibliothèque n'est plus la nôtre (quittée ou supprimée) : la page qui la montrait se referme.
    let partie: () -> Void
    @State private var champNom: String
    @State private var msgNom: String?
    @State private var nomRefuse = false
    @State private var email = ""
    @State private var roleNeuf = "editor"
    @State private var msg: String?
    @State private var msgRefus = false
    /// La section du dernier geste : son retour s'y affiche, au contact du bouton touché.
    enum Ou { case membres, inviter, ia, quitter, suppr }
    @State private var msgOu: Ou = .inviter
    @State private var nomEnCours = false
    @State private var occupe = false
    @State private var aRetirer: MembreBibliotheque?
    @State private var confirmerQuitter = false
    @State private var confirmerSuppr = false
    @State private var confirmerIA = false
    @FocusState private var nomFocalise: Bool

    init(compte: Compte, groupe: GroupeBibliotheque, partie: @escaping () -> Void) {
        _g = State(initialValue: GestionBibliotheque(compte: compte, id: groupe.cle, nom: groupe.nom))
        _champNom = State(initialValue: groupe.nom)
        estAdmin = groupe.role == .administrateur
        role = groupe.role
        self.partie = partie
    }

    private var nA: Int { bibliotheque.aides.filter { $0.commun.bibliotheque == g.id }.count }
    private var nP: Int { bibliotheque.protocoles.filter { $0.commun.bibliotheque == g.id }.count }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    if estAdmin {
                        TextField("Nom de la bibliothèque", text: $champNom, prompt: Text("ex. Équipe déchocage")).accessibilityLabel("Nom de la bibliothèque")
                            .focused($nomFocalise)
                            .submitLabel(.done)
                            .onSubmit { Task { await enregistrerNom() } }
                            .frame(minHeight: 32)
                    } else {
                        RangeeReglage(titre: g.nom)
                    }
                } header: { TeteReglages("Nom") } footer: {
                    if let msgNom { Text(msgNom).font(.ui(Mesure.tBody, .semibold)).foregroundStyle(nomRefuse ? Color.Contrat.warn : Color.Contrat.ok).textCase(nil) }
                    else if !estAdmin { NoteReglages(MesBibliothequesView.droit(role) + ". Ses administrateurs gèrent le reste.") }
                }
                .rangeePWA()
                if estAdmin {
                    membres.rangeePWA()
                    inviter.rangeePWA()
                    if let ia = g.iaPermise { iaSection(ia).rangeePWA() }
                    Section {
                        Button { categories = true } label: {
                            HStack(spacing: 8) {
                                RangeeReglage(titre: "Catégories", icone: "tag", valeur: "\(bibliotheque.catalogue.categories.filter { ($0.bibliotheque ?? "") == g.id }.count)")
                                Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundStyle(Color.Contrat.rowChevC)
                                    .accessibilityHidden(true)
                            }
                            .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                    } header: { TeteReglages("Rangement") }
                    .rangeePWA()
                }
                quitterSection.rangeePWA()
                if estAdmin { zoneSensible.rangeePWA() }
            }
            .pageDeReglages("Gérer la bibliothèque")
            .scrollDismissesKeyboard(.interactively)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Terminé") { Task { await enregistrerNom(); fermer() } } } }
            .task { if estAdmin { await g.charger() } }
            .onChange(of: nomFocalise) { _, f in if !f { Task { await enregistrerNom() } } }
            .sheet(isPresented: $categories) { CategoriesView(espace: g.id).couvreLaFenetre() }
            .confirmationDialog("Retirer \(aRetirer?.email ?? "ce membre") de « \(g.nom) » ?", isPresented: Binding(get: { aRetirer != nil }, set: { if !$0 { aRetirer = nil } }), titleVisibility: .visible) {
                Button("Retirer", role: .destructive) { if let m = aRetirer { geste(.membres) { await g.retirer(m) } } }
            }
            .confirmationDialog("Quitter « \(g.nom) » ?", isPresented: $confirmerQuitter, titleVisibility: .visible) {
                Button("Quitter", role: .destructive) { Task { await quitter() } }
            } message: { Text("Vous ne verrez plus ses aides ni ses protocoles sur vos appareils. Un administrateur pourra vous y rajouter.") }
            .confirmationDialog("Supprimer « \(g.nom) » ?", isPresented: $confirmerSuppr, titleVisibility: .visible) {
                Button("Supprimer définitivement", role: .destructive) { Task { await supprimer() } }
            } message: { Text("« \(g.nom) » et tout son contenu disparaissent pour tous ses membres, sans corbeille.") }
            .confirmationDialog("Fermer « \(g.nom) » à l’IA ?", isPresented: $confirmerIA, titleVisibility: .visible) {
                Button("Fermer à l’IA") { geste(.ia) { await g.poserIA(false) } }
            } message: { Text("Plus aucun de ses éléments ne sera envoyé à une IA, pour aucun de ses membres.") }
        }
    }

    // MARK: Sections

    @ViewBuilder private var membres: some View {
        Section {
            if let e = g.erreur {
                Text("△ " + e).font(.ui(Mesure.tItem, .regular)).foregroundStyle(Color.Contrat.warn)
                GesteReglage(titre: "Réessayer", icone: "arrow.clockwise") { Task { await g.charger() } }
            } else if g.membres == nil {
                HStack(spacing: 10) { ProgressView(); Text("Chargement des membres…") }.foregroundStyle(Color.Contrat.ink2)
            } else { ForEach(g.acceptes) { rangee($0) } }
        } header: { TeteReglages("Membres", g.membres == nil ? nil : g.acceptes.count) } footer: { retour(.membres) }
        if !g.invites.isEmpty {
            Section { ForEach(g.invites) { rangee($0) } } header: { TeteReglages("Invités, en attente de leur réponse", g.invites.count) }
        }
    }

    /// Toute la rangée ouvre le choix du rôle ; la nôtre se lit seulement.
    @ViewBuilder private func rangee(_ m: MembreBibliotheque) -> some View {
        let moi = m.id == g.moi
        let corps = HStack(spacing: 12) {
            PastilleInitiales(email: m.email)
            RangeeReglage(titre: moi ? "Vous" : adresseSecable(m.email), valeur: GestionBibliotheque.nomDuRole(m.role))
            if !moi {
                Image(systemName: "chevron.up.chevron.down").font(.system(size: 13, weight: .semibold)).foregroundStyle(Color.Contrat.rowChevC)
                    .accessibilityHidden(true)
            }
        }
        if moi { corps } else {
            Menu {
                Picker("Rôle", selection: Binding(get: { m.role }, set: { r in geste(.membres) { await g.poserRole(m, r) } })) {
                    ForEach(GestionBibliotheque.roles, id: \.self) { Text(GestionBibliotheque.nomDuRole($0)).tag($0) }
                }
                Divider()
                Button(m.enAttente ? "Retirer l’invitation" : "Retirer de la bibliothèque", systemImage: "person.badge.minus", role: .destructive) { aRetirer = m }.tint(Color.Contrat.crit)
            } label: { corps.contentShape(.rect) }
            .buttonStyle(.plain).disabled(occupe)
            .accessibilityLabel("Rôle de \(m.email)")
            .accessibilityValue(GestionBibliotheque.nomDuRole(m.role))
        }
    }

    private var inviter: some View {
        Section {
            TextField("Adresse e-mail de la personne à inviter", text: $email, prompt: Text("Adresse e-mail")).accessibilityLabel("Adresse e-mail de la personne à inviter")
                #if os(iOS)
                .keyboardType(.emailAddress).textInputAutocapitalization(.never)
                #endif
                .autocorrectionDisabled()
                .submitLabel(.send)
                .onSubmit { envoyerInvitation() }
                .frame(minHeight: 32)
            Picker("Rôle proposé", selection: $roleNeuf) {
                ForEach(GestionBibliotheque.roles, id: \.self) { Text(GestionBibliotheque.nomDuRole($0)).tag($0) }
            }
            let vide = email.trimmingCharacters(in: .whitespaces).isEmpty
            GesteReglage(titre: "Inviter", icone: "plus", agir: envoyerInvitation).disabled(occupe || vide).opacity(vide ? 0.45 : 1)
        } header: { TeteReglages("Inviter quelqu’un") } footer: {
            VStack(alignment: .leading, spacing: 6) {
                retour(.inviter)
                NoteReglages("Un lecteur consulte, un éditeur écrit, un administrateur gère les membres. La personne doit s’être connectée une fois à l’application ; elle entre en acceptant l’invitation.")
            }
        }
    }

    private func iaSection(_ ia: Bool) -> some View {
        Section {
            Toggle("L’IA peut lire cette bibliothèque", isOn: Binding(get: { ia }, set: { v in
                if v { geste(.ia) { await g.poserIA(true) } } else { confirmerIA = true }
            }))
        } header: { TeteReglages("IA") } footer: {
            VStack(alignment: .leading, spacing: 6) {
                retour(.ia)
                // A1021 : la phrase décrit la position où l'interrupteur EST.
                NoteReglages(ia ? "Ses éléments peuvent partir vers l’IA de chaque membre, selon ses propres réglages."
                             : "Aucun élément de cette bibliothèque n’est envoyé à une IA, quel que soit le réglage de ses membres.")
            }
        }
    }

    private var quitterSection: some View {
        let seul = estAdmin && g.membres != nil && g.seulMembre
        return Section {
            GesteReglage(titre: "Quitter cette bibliothèque…", retire: true) { confirmerQuitter = true }.disabled(occupe || seul).opacity(seul ? 0.45 : 1)
        } footer: {
            VStack(alignment: .leading, spacing: 6) {
                retour(.quitter)
                // A718 : le seul membre ne quitte pas — la bibliothèque resterait sans personne.
                if seul { NoteReglages("Vous en êtes le seul membre : invitez d’abord quelqu’un, ou supprimez-la.") }
            }
        }
    }

    private var zoneSensible: some View {
        Section {
            GesteReglage(titre: "Supprimer la bibliothèque…", retire: true) { confirmerSuppr = true }.disabled(occupe)
        } footer: {
            VStack(alignment: .leading, spacing: 6) {
                retour(.suppr)
                NoteReglages(((nA + nP) > 0 ? "Supprime \(nA) aide\(nA > 1 ? "s" : "") et \(nP) protocole\(nP > 1 ? "s" : ""), pour tous les membres. " : "")
                             + "C’est définitif, sans corbeille.")
            }
        }
    }

    @ViewBuilder private func retour(_ ou: Ou) -> some View {
        if msgOu == ou, let msg {
            Text(msg).font(.ui(Mesure.tBody, .semibold)).foregroundStyle(msgRefus ? Color.Contrat.warn : Color.Contrat.ok).textCase(nil)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: Gestes

    private func geste(_ ou: Ou, _ f: @escaping () async -> GestionBibliotheque.Issue) {
        Task {
            occupe = true
            let r = await f()
            occupe = false
            msgOu = ou
            switch r { case .fait(let t): msg = t; msgRefus = false; case .refus(let t): msg = t; msgRefus = true }
            await synchro.passer()
        }
    }

    private func envoyerInvitation() {
        let e = email
        geste(.inviter) {
            let r = await g.inviter(e, role: roleNeuf)
            if case .fait = r { email = "" }
            return r
        }
    }

    /// Une seule écriture à la fois : « Terminé » avec le champ focalisé l'appelait deux fois (le bouton, puis la perte
    /// du focus).
    private func enregistrerNom() async {
        guard estAdmin, !nomEnCours else { return }
        nomEnCours = true
        defer { nomEnCours = false }
        guard let r = await g.renommer(champNom) else { return }
        switch r {
        case .fait(let t): msgNom = t; nomRefuse = false; await synchro.passer()
        case .refus(let t): msgNom = t; nomRefuse = true; champNom = g.nom
        }
    }

    private func quitter() async {
        occupe = true
        let r = await g.quitter()
        occupe = false
        switch r {
        case .fait: await synchro.passer(); fermer(); partie()
        case .refus(let t): msgOu = .quitter; msg = t; msgRefus = true
        }
    }

    private func supprimer() async {
        occupe = true
        let r = await g.supprimer()
        occupe = false
        switch r {
        case .fait: await synchro.passer(); fermer(); partie()
        case .refus(let t): msgOu = .suppr; msg = t; msgRefus = true
        }
    }
}
