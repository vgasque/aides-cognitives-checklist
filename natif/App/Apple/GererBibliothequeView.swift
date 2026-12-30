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
        self.partie = partie
    }

    var body: some View {
        NavigationStack {
            Form {
                Group {
                Section {
                    TextField("Nom de la bibliothèque", text: $champNom, prompt: Text("ex. Équipe déchocage"))
                        .focused($nomFocalise)
                        .submitLabel(.done)
                        .onSubmit { Task { await enregistrerNom() } }
                        .disabled(!estAdmin)
                } header: { Text("Nom") } footer: {
                    if let msgNom { Text(msgNom).foregroundStyle(nomRefuse ? Color.Contrat.crit : Color.Contrat.ink2) }
                    else if estAdmin { Text("Enregistré en quittant le champ.") }
                }
                if estAdmin {
                    membres
                    inviter
                    if let ia = g.iaPermise { iaSection(ia) }
                }
                Section {
                    Text("Bibliothèque partagée : les droits d’accès sont appliqués côté serveur ; elle reste consultable hors ligne une fois synchronisée.")
                        .font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2)
                }
                quitterSection
                if estAdmin { zoneSensible }
            }
                .rangeePWA()
            }
            .formStyle(.grouped)
            .scrollContentBackground(.hidden)
            .scrollDismissesKeyboard(.interactively)
            .background(Color.Contrat.amb)
            .font(.ui(Mesure.tItem, .medium))
            .navigationTitle("Gérer la bibliothèque")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Terminé") { Task { await enregistrerNom(); fermer() } } } }
            .task { if estAdmin { await g.charger() } }
            .onChange(of: nomFocalise) { _, f in if !f { Task { await enregistrerNom() } } }
            .confirmationDialog("Retirer \(aRetirer?.email ?? "ce membre") de « \(g.nom) » ?", isPresented: Binding(get: { aRetirer != nil }, set: { if !$0 { aRetirer = nil } }), titleVisibility: .visible) {
                Button("Retirer", role: .destructive) { if let m = aRetirer { geste(.membres) { await g.retirer(m) } } }
            }
            .confirmationDialog("Quitter « \(g.nom) » ?", isPresented: $confirmerQuitter, titleVisibility: .visible) {
                Button("Quitter", role: .destructive) { Task { await quitter() } }
            } message: { Text("Vous ne verrez plus ses aides ni ses protocoles sur vos appareils. Un administrateur pourra vous y rajouter.") }
            .confirmationDialog("Supprimer la bibliothèque", isPresented: $confirmerSuppr, titleVisibility: .visible) {
                Button("Supprimer définitivement", role: .destructive) { Task { await supprimer() } }
            } message: { Text("Supprimer DÉFINITIVEMENT la bibliothèque « \(g.nom) » et TOUT son contenu partagé ? Action irréversible.") }
            .confirmationDialog("Fermer « \(g.nom) » à l’IA ?", isPresented: $confirmerIA, titleVisibility: .visible) {
                Button("Fermer à l’IA") { geste(.ia) { await g.poserIA(false) } }
            } message: { Text("Plus aucun de ses éléments ne sera envoyé à une IA, pour aucun de ses membres.") }
        }
    }

    // MARK: Sections

    @ViewBuilder private var membres: some View {
        Section {
            if let e = g.erreur { Text(e).foregroundStyle(Color.Contrat.crit) }
            else if g.membres == nil { HStack(spacing: 8) { ProgressView(); Text("Chargement des membres…") }.foregroundStyle(Color.Contrat.ink2) }
            else if g.acceptes.isEmpty { Text("Aucun membre pour le moment.").foregroundStyle(Color.Contrat.ink2) }
            else { ForEach(g.acceptes) { rangee($0) } }
            retour(.membres)
        } header: { Text("Membres\u{00A0}· \(g.acceptes.count)") }
        if !g.invites.isEmpty {
            Section { ForEach(g.invites) { rangee($0) } } header: { Text("Invités\u{00A0}· \(g.invites.count)\u{00A0}· en attente de leur réponse") }
        }
    }

    private func rangee(_ m: MembreBibliotheque) -> some View {
        let moi = m.id == g.moi
        return HStack(spacing: 12) {
            Text(m.initiales).font(.ui(Mesure.tMeta, .bold)).foregroundStyle(Color.Contrat.act)
                .frame(width: 34, height: 34).background(Color.Contrat.act.opacity(0.12), in: .circle)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(m.email + (moi ? " (vous)" : "")).font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
                    .lineLimit(1).truncationMode(.middle)
            }
            Spacer(minLength: 8)
            if moi {
                Text(GestionBibliotheque.nomDuRole(m.role)).font(.ui(Mesure.tMeta, .semibold)).foregroundStyle(Color.Contrat.ink2)
            } else {
                Menu {
                    Picker("Rôle", selection: Binding(get: { m.role }, set: { r in geste(.membres) { await g.poserRole(m, r) } })) {
                        ForEach(GestionBibliotheque.roles, id: \.self) { Text(GestionBibliotheque.nomDuRole($0)).tag($0) }
                    }
                    Divider()
                    Button(m.enAttente ? "Retirer l’invitation" : "Retirer de la bibliothèque", systemImage: "person.badge.minus", role: .destructive) { aRetirer = m }
                } label: {
                    HStack(spacing: 4) {
                        Text(GestionBibliotheque.nomDuRole(m.role))
                        Image(systemName: "chevron.up.chevron.down").font(.system(size: 11, weight: .semibold))
                    }
                    .font(.ui(Mesure.tMeta, .semibold))
                }
                .accessibilityLabel("Rôle de \(m.email)")
                .accessibilityValue(GestionBibliotheque.nomDuRole(m.role))
            }
        }
        .accessibilityElement(children: .contain)
    }

    @ViewBuilder private var inviter: some View {
        Section {
            TextField("Adresse e-mail de la personne à inviter", text: $email, prompt: Text("adresse e-mail…"))
                #if os(iOS)
                .keyboardType(.emailAddress).textInputAutocapitalization(.never)
                #endif
                .autocorrectionDisabled()
                .submitLabel(.send)
                .onSubmit { envoyerInvitation() }
            Picker("Rôle proposé", selection: $roleNeuf) {
                ForEach(GestionBibliotheque.roles, id: \.self) { Text(GestionBibliotheque.nomDuRole($0)).tag($0) }
            }
            Button("Inviter", action: envoyerInvitation).disabled(occupe || email.trimmingCharacters(in: .whitespaces).isEmpty)
            retour(.inviter)
        } header: { Text("Inviter") } footer: {
            Text("Rôles : Lecteur (consulte)\u{00A0}· Éditeur (rédige)\u{00A0}· Admin (gère les membres). La personne doit s’être connectée une fois à l’application ; elle rejoint la bibliothèque en acceptant l’invitation, sur son accueil.")
        }
    }

    private func iaSection(_ ia: Bool) -> some View {
        Section {
            Toggle("L’IA peut lire cette bibliothèque", isOn: Binding(get: { ia }, set: { v in
                if v { geste(.ia) { await g.poserIA(true) } } else { confirmerIA = true }
            }))
            retour(.ia)
        } header: { Text("IA") } footer: {
            // A1021 : la phrase décrit la position où l'interrupteur EST.
            Text(ia ? "Allumé : ses éléments peuvent partir vers l’IA de chaque membre, selon ses propres réglages."
                    : "Éteint : aucun élément de cette bibliothèque n’est envoyé à une IA, quel que soit le réglage de ses membres.")
        }
    }

    @ViewBuilder private var quitterSection: some View {
        Section {
            if estAdmin && g.membres != nil && g.seulMembre {
                // A718 : le seul membre ne quitte pas — la bibliothèque resterait sans personne.
                Text("Vous êtes le seul membre de cette bibliothèque : la quitter la laisserait sans personne. Supprimez-la plutôt (ci-dessous), ou invitez d’abord quelqu’un.")
                    .font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2)
            } else {
                Button("Quitter cette bibliothèque…", role: .destructive) { confirmerQuitter = true }.disabled(occupe)
            }
            retour(.quitter)
        }
    }

    private var zoneSensible: some View {
        let nA = bibliotheque.aides.filter { $0.commun.bibliotheque == g.id }.count
        let nP = bibliotheque.protocoles.filter { $0.commun.bibliotheque == g.id }.count
        return Section {
            Button("Supprimer la bibliothèque…", role: .destructive) { confirmerSuppr = true }.disabled(occupe)
            retour(.suppr)
        } header: { Text("Zone sensible") } footer: {
            Text(((nA + nP) > 0 ? "Supprime \(nA) aide\(nA > 1 ? "s" : "") et \(nP) protocole\(nP > 1 ? "s" : "") pour tous les membres. " : "")
                 + "Action irréversible — confirmation demandée.")
        }
    }

    @ViewBuilder private func retour(_ ou: Ou) -> some View {
        if msgOu == ou, let msg { Text(msg).foregroundStyle(msgRefus ? Color.Contrat.crit : Color.Contrat.ok) }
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
