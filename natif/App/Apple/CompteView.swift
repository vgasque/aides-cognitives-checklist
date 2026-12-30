import SwiftUI
import Security
import AidesModele
import AidesBibliotheque
import AidesCompte

/// La session du compte gardée dans le trousseau (jamais dans un fichier ni dans les réglages), lisible après le
/// premier déverrouillage pour que la synchro de fond reprenne (lot 8, A2013).
struct Trousseau: CoffreSession {
    private var base: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: "aides-cognitives.compte",
         kSecAttrAccount as String: "session"]
    }

    func lire() -> Data? {
        if case .lu(let d) = lecture() { return d }
        return nil
    }

    /// A2052 : avant le premier déverrouillage, le trousseau répond `errSecInteractionNotAllowed` — ce n'est pas
    /// « aucune session ». Toute autre erreur que « absent » est traitée de même : le compte est inconnu, pas parti.
    func lecture() -> LectureCoffre {
        var q = base
        q[kSecReturnData as String] = true
        q[kSecMatchLimit as String] = kSecMatchLimitOne
        var r: AnyObject?
        switch SecItemCopyMatching(q as CFDictionary, &r) {
        case errSecSuccess: return (r as? Data).map(LectureCoffre.lu) ?? .vide
        case errSecItemNotFound: return .vide
        default: return .verrouille
        }
    }

    func ecrire(_ d: Data?) {
        SecItemDelete(base as CFDictionary)
        guard let d else { return }
        var q = base
        q[kSecValueData as String] = d
        q[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        SecItemAdd(q as CFDictionary, nil)
    }
}

/// Ce que dit la rangée « Compte » de Moi.
extension Synchronisation.Etat {
    var mot: String {
        switch self {
        case .repos: "pas encore synchronisé"
        case .enCours: "↻ synchro en cours"
        case .ok: "✓ à jour"
        case .enAttente: "○ en attente de validation"
        case .refuse: "✕ accès refusé"
        case .erreur(let p): "△ " + p.titre.lowercased()
        }
    }
}

/// Moi › Compte : se connecter par un code reçu par e-mail (aucun mot de passe, A648), voir où en est la synchro, se
/// déconnecter, supprimer son compte. Tout reste utilisable sans compte : la synchro est un miroir, jamais une
/// dépendance.
struct CompteView: View {
    @Environment(Compte.self) private var compte
    @Environment(Synchronisation.self) private var synchro
    @Environment(Bibliotheque.self) private var bibliotheque
    @State private var email = ""
    @State private var code = ""
    @State private var codeEnvoye = false
    @State private var occupe = false
    @State private var erreur: String?
    @State private var supprimer = false
    @State private var aRefuser: Invitation?
    @State private var dit: String?
    @State private var historiqueAConfirmer = false

    var body: some View {
        Form {
            Group {
            if let s = compte.session { connecte(s) } else { connexion }
        }
            .rangeePWA()
        }
        .formStyle(.grouped)
        .listePWA()
        .navigationTitle("Compte")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .alert("Supprimer votre compte ?", isPresented: $supprimer) {
            Button("Supprimer le compte", role: .destructive) {
                Task {
                    do { try await compte.supprimerLeCompte() } catch { erreur = Compte.message(error, code: false) }
                }
            }
            Button("Annuler", role: .cancel) {}
        } message: {
            Text("Vos données du serveur sont effacées, ainsi que votre accès aux bibliothèques partagées. Ce qui est sur cet appareil reste.")
        }
        .alert("Synchroniser l’historique ?", isPresented: $historiqueAConfirmer) {
            Button("Synchroniser") { bibliotheque.suivreHistorique(true); Task { await synchro.passer() } }
            Button("Annuler", role: .cancel) {}
        } message: {
            Text("Vos comptes rendus de sessions terminées seront enregistrés sur le serveur de synchronisation et disponibles sur vos autres appareils. Les sessions en cours ne partent jamais, et la trace de vérification reste sur l’appareil qui l’a produite.")
        }
        .alert("Refuser l’invitation à « \(aRefuser?.nom ?? "cette bibliothèque") » ?",
                            isPresented: Binding(get: { aRefuser != nil }, set: { if !$0 { aRefuser = nil } })) {
            Button("Refuser", role: .destructive) { if let i = aRefuser { repondre(i, false) } }
            Button("Annuler", role: .cancel) {}
        } message: {
            Text("Vous ne recevrez rien de cette bibliothèque. Un de ses administrateurs pourra vous réinviter.")
        }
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

    // MARK: Sans compte

    @ViewBuilder private var connexion: some View {
        Section {
            TextField("Adresse e-mail", text: $email)
                .textContentType(.emailAddress)
                .autocorrectionDisabled()
                #if os(iOS)
                .keyboardType(.emailAddress)
                .textInputAutocapitalization(.never)
                #endif
                .disabled(codeEnvoye)
            if codeEnvoye {
                TextField("Code reçu par e-mail", text: $code)
                    .textContentType(.oneTimeCode)
                    #if os(iOS)
                    .keyboardType(.numberPad)
                    #endif
                Button("Se connecter") { verifier() }
                    .disabled(occupe || code.trimmingCharacters(in: .whitespaces).count < 6)
                Button("Changer d’adresse") { codeEnvoye = false; code = ""; erreur = nil }
            } else {
                Button("Recevoir un code") { envoyer() }
                    .disabled(occupe || !email.contains("@"))
            }
            if let erreur { Text("△ " + erreur).font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2) }
        } header: {
            Text("Se connecter ou créer un compte")
        } footer: {
            Text(codeEnvoye ? "Un code a été envoyé à \(email). Il vaut quelques minutes."
                 : "Aucun mot de passe : un code à usage unique arrive par e-mail. Avec un compte, vos aides et vos protocoles se retrouvent sur vos autres appareils et dans vos bibliothèques partagées.")
        }
    }

    private func envoyer() {
        occupe = true; erreur = nil
        Task {
            defer { occupe = false }
            do { try await compte.envoyerCode(email.trimmingCharacters(in: .whitespaces).lowercased()); codeEnvoye = true }
            catch { erreur = Compte.message(error, code: false) }
        }
    }

    private func verifier() {
        occupe = true; erreur = nil
        Task {
            defer { occupe = false }
            do {
                try await compte.verifierCode(email.trimmingCharacters(in: .whitespaces).lowercased(),
                                              code.filter(\.isNumber))
                code = ""; codeEnvoye = false   // l'espace du compte s'ouvre, puis sa synchro passe (App)
            } catch { erreur = Compte.message(error, code: true) }
        }
    }

    // MARK: Connecté

    @ViewBuilder private func connecte(_ s: SessionCompte) -> some View {
        Section {
            LabeledContent("Adresse", value: s.email)
            LabeledContent("Synchro", value: synchro.etat.mot)
            if let d = synchro.derniere {
                LabeledContent("Dernière", value: d.formatted(date: .abbreviated, time: .shortened))
            }
            if case .erreur(let p) = synchro.etat {
                Text(p.detail).font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2)
            }
            if case .enAttente = synchro.etat {
                Text("Un administrateur doit valider votre compte. Vos données restent sur cet appareil en attendant.")
                    .font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2)
            }
            Button("Synchroniser maintenant") { Task { await synchro.passer() } }
                .disabled(!bibliotheque.sessions.isEmpty || synchro.etat == .enCours("Synchro en cours"))
        } footer: {
            if !bibliotheque.sessions.isEmpty { Text("La synchro attend la fin de la session en cours.") }
        }
        if !synchro.conflits.isEmpty {
            Section {
                ForEach(synchro.conflits, id: \.self) { Text($0) }
                Button("Compris") { synchro.oublierConflits() }
            } header: {
                Text("Modifiées ailleurs")
            } footer: {
                Text("Une version plus récente est arrivée d’un autre appareil. Votre version est gardée sur cet appareil ; celle d’une aide se reprend dans « Versions précédentes ».")
            }
        }
        Section {
            Toggle("Synchroniser entre vos appareils", isOn: Binding(
                get: { bibliotheque.historiqueSuitLeCompte },
                set: { oui in
                    if oui { historiqueAConfirmer = true }
                    else { bibliotheque.suivreHistorique(false); Task { await synchro.passer() } }
                }))
        } header: {
            Text("Historique des sessions")
        } footer: {
            let n = bibliotheque.historique.count
            Text(bibliotheque.historiqueSuitLeCompte
                 ? "Vos \(n) session\(n > 1 ? "s" : "") terminée\(n > 1 ? "s" : "") suivent votre compte. Les sessions en cours ne partent jamais ; la trace de vérification reste sur l’appareil qui l’a produite."
                 : "Par défaut, un compte rendu de soin ne quitte pas l’appareil. Seules les sessions terminées sont concernées, jamais une session en cours.")
        }
        if !bibliotheque.envoi.partagees.isEmpty {
            Section("Vos bibliothèques") {
                ForEach(bibliotheque.envoi.partagees, id: \.id) { b in
                    LabeledContent(b.nom.isEmpty ? "Sans nom" : b.nom, value: b.role.mot)
                }
            }
        }
        if !synchro.invitations.isEmpty {
            Section("Invitations") {
                ForEach(synchro.invitations) { i in
                    // P3-12 (`.inv-row`, A1080) : à l'étroit, les boutons passent sous le nom au lieu de le serrer.
                    let texte = VStack(alignment: .leading, spacing: 2) {
                        Text(i.nom.isEmpty ? "Bibliothèque partagée" : i.nom).font(.ui(Mesure.tItem, .semibold))
                        Text("invitation" + (i.par.isEmpty ? "" : " de " + i.par) + "\u{00A0}· " + i.role.mot)
                            .font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2)
                    }
                    let boutons = HStack(spacing: 8) {
                        Button("Refuser") { aRefuser = i }.buttonStyle(.pwaContour)
                            .accessibilityLabel("Refuser l’invitation à « \(i.nom) »")
                        Button("Rejoindre") { repondre(i, true) }.buttonStyle(.pwaPlein)
                            .accessibilityLabel("Rejoindre « \(i.nom) »")
                    }
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 8) { texte.fixedSize(); Spacer(minLength: 8); boutons.fixedSize() }
                        VStack(alignment: .leading, spacing: 8) { texte; boutons }
                    }
                }
            }
        }
        if let dit {
            Section { Text(dit).font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2) }
        }
        Section {
            Button("Se déconnecter") { Task { await compte.deconnecter() } }
            Button("Supprimer mon compte…", role: .destructive) { supprimer = true }
            if let erreur { Text("△ " + erreur).font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2) }
        } footer: {
            Text("Se déconnecter ne touche qu’à cet appareil : les données du compte y restent et reviennent à la reconnexion ; sans compte, l’app rouvre un espace vide.")
        }
    }
}
