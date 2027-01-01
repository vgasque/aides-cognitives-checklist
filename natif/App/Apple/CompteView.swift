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

extension Synchronisation {
    /// La même chose en une phrase, sous l'adresse du compte.
    var phrase: String {
        guard etat == .ok else { return etat.mot.capitaleApresSigne }
        guard let d = derniere, Date.now.timeIntervalSince(d) >= 60 else { return "Synchronisé à l’instant" }
        return "Synchronisé " + d.formatted(.relative(presentation: .numeric, unitsStyle: .wide).locale(Locale(identifier: "fr_FR")))
    }
}

private extension String {
    /// « pas encore synchronisé » : « Pas encore synchronisé ». Un état qui commence par son signe reste tel quel.
    var capitaleApresSigne: String { first?.isLetter == true ? capitalisePremiere : self }
}

/// Moi › Compte : se connecter par un code reçu par e-mail (aucun mot de passe, A648), voir où en est la synchro, se
/// déconnecter, supprimer son compte. Tout reste utilisable sans compte : la synchro est un miroir, jamais une
/// dépendance.
struct CompteView: View {
    @Environment(Compte.self) private var compte
    @Environment(Synchronisation.self) private var synchro
    @Environment(Bibliotheque.self) private var bibliotheque
    /// L'adresse et l'heure du code demandé survivent à la page et à l'app fermée par le système (A2142) : on quitte l'app pour
    /// lire son e-mail, on revient au champ du code. Effacées une fois connecté ; une heure au plus.
    @AppStorage(CompteView.cleAdresse) private var email = ""
    @AppStorage(CompteView.cleCode) private var codeLe = 0.0
    static let cleAdresse = "connexionAdresse", cleCode = "connexionCodeLe"
    @State private var code = ""
    private var codeEnvoye: Bool { codeLe > 0 && Date.now.timeIntervalSince1970 - codeLe < 3600 }
    @State private var occupe = false
    @FocusState private var codeFocalise: Bool
    @State private var erreur: String?
    @State private var supprimer = false
    @State private var deconnecter = false
    @State private var historiqueAConfirmer = false

    var body: some View {
        List {
            if let s = compte.session { connecte(s) } else { connexion }
        }
        .pageDeReglages(compte.connecte ? "Compte" : "Se connecter")
        .onAppear { if codeLe > 0 && !codeEnvoye { codeLe = 0; email = "" } }   // demande périmée : l'adresse ne traîne pas ici
        .alert("Se déconnecter de cet appareil ?", isPresented: $deconnecter) {
            Button("Se déconnecter", role: .destructive) { Task { await compte.deconnecter() } }
            Button("Annuler", role: .cancel) {}
        } message: {
            Text("Vos aides restent sur l’appareil et reviennent à la reconnexion. En attendant, l’app ouvre un espace vide, sans compte.")
        }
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
                .submitLabel(.send)
                .onSubmit { if pretAEnvoyer { envoyer() } }
                .disabled(codeEnvoye)
                .frame(minHeight: 32)
            if codeEnvoye {
                TextField("Code reçu par e-mail", text: $code)
                    .textContentType(.oneTimeCode)
                    #if os(iOS)
                    .keyboardType(.numberPad)
                    #endif
                    .font(.ui(Mesure.tStep, .semibold)).monospacedDigit()
                    .focused($codeFocalise)
                    .frame(minHeight: 32)
            }
        } header: {
            // Pourquoi un compte, avant de demander quoi que ce soit. Le code envoyé, la raison est donnée : en très grand texte
            // elle poussait le champ du code derrière la barre d'onglets (A2123).
            if !codeEnvoye {
                Text("Un compte sert à retrouver vos aides sur vos autres appareils et à les partager avec votre équipe.")
                    .font(.ui(Mesure.tItem, .regular)).foregroundStyle(Color.Contrat.ink2).textCase(nil)
                    .fixedSize(horizontal: false, vertical: true).padding(.bottom, 8)
            }
        } footer: {
            VStack(alignment: .leading, spacing: 6) {
                NoteReglages(codeEnvoye ? "Un code a été envoyé à \(adresseSecable(email)). Il vaut quelques minutes."
                             : "Un code arrive par e-mail. Aucun mot de passe.")
                if let erreur { Text("△ " + erreur).font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.warn).textCase(nil) }
            }
        }
        .rangeePWA()
        Section {
            VStack(spacing: 8) {
                if codeEnvoye {
                    Button { verifier() } label: { Text("Se connecter").frame(maxWidth: .infinity) }
                        .buttonStyle(.pwaPlein).disabled(occupe || code.filter(\.isNumber).count < 6)
                    Button("Changer d’adresse") { codeLe = 0; code = ""; erreur = nil }
                        .font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.act).buttonStyle(.plain)
                        .multilineTextAlignment(.center).frame(maxWidth: .infinity, minHeight: 44)
                } else {
                    Button { envoyer() } label: { Text("Recevoir un code").frame(maxWidth: .infinity) }
                        .buttonStyle(.pwaPlein).disabled(!pretAEnvoyer)
                }
            }
        }
        .rangeeNue()
    }

    private var pretAEnvoyer: Bool { !occupe && email.contains("@") }

    private func envoyer() {
        occupe = true; erreur = nil
        Task {
            defer { occupe = false }
            do { try await compte.envoyerCode(email.trimmingCharacters(in: .whitespaces).lowercased()); codeLe = Date.now.timeIntervalSince1970; codeFocalise = true }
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
                code = ""; codeLe = 0; email = ""   // l'espace du compte s'ouvre, puis sa synchro passe (App)
            } catch { erreur = Compte.message(error, code: true) }
        }
    }

    // MARK: Connecté

    @ViewBuilder private func connecte(_ s: SessionCompte) -> some View {
        let enSoin = !bibliotheque.sessions.isEmpty
        Section {
            HStack(spacing: 14) {
                PastilleInitiales(email: s.email, taille: 48)
                Text(adresseSecable(s.email)).font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .rangeePWA()
        Section {
            RangeeReglage(titre: motSynchro, icone: signeSynchro, sous: detailSynchro, valeur: quandSynchro)
            GesteReglage(titre: "Synchroniser maintenant", icone: "arrow.triangle.2.circlepath") { Task { await synchro.passerSansRepit() } }
                .disabled(enSoin || synchro.etat == .enCours("Synchro en cours"))
                .opacity(enSoin ? 0.45 : 1)
        } header: { TeteReglages("Synchronisation") } footer: {
            if enSoin { NoteReglages("La synchro attend la fin de la session en cours.") }
        }
        .rangeePWA()
        if !synchro.nonPubliees.isEmpty {
            Section {
                ForEach(synchro.nonPubliees, id: \.self) { Text($0).font(.ui(Mesure.tItem, .regular)) }
                GesteReglage(titre: "Compris") { synchro.oublierNonPubliees() }
            } header: { TeteReglages("Non publiées", synchro.nonPubliees.count) } footer: {
                NoteReglages("Vos droits sur la bibliothèque ont changé. Votre version a été copiée dans « Perso », celle de l’équipe est revenue.")
            }
            .rangeePWA()
        }
        if !synchro.conflits.isEmpty {
            Section {
                ForEach(synchro.conflits, id: \.self) { Text($0).font(.ui(Mesure.tItem, .regular)) }
                GesteReglage(titre: "Compris") { synchro.oublierConflits() }
            } header: { TeteReglages("Modifiées ailleurs", synchro.conflits.count) } footer: {
                NoteReglages("Modifiées ici et ailleurs en même temps. La plus récente reste ; l’autre est gardée sur cet appareil, dans « Versions précédentes » de l’éditeur.")
            }
            .rangeePWA()
        }
        Section {
            Toggle(isOn: Binding(
                get: { bibliotheque.historiqueSuitLeCompte },
                set: { oui in
                    if oui { historiqueAConfirmer = true }
                    else { bibliotheque.suivreHistorique(false); Task { await synchro.passer() } }
                })) { RangeeReglage(titre: "Sur tous vos appareils", icone: "clock.arrow.circlepath") }
        } header: { TeteReglages("Sessions terminées") } footer: {
            let n = bibliotheque.historique.count
            NoteReglages(bibliotheque.historiqueSuitLeCompte
                 ? "Vos \(n) session\(n > 1 ? "s" : "") terminée\(n > 1 ? "s" : "") suivent votre compte. Une session en cours ne part jamais, et la trace de vérification reste sur l’appareil qui l’a produite."
                 : "Un compte rendu de soin ne quitte pas l’appareil. Une session en cours ne part jamais, quel que soit ce réglage.")
        }
        .rangeePWA()
        Section {
            GesteReglage(titre: "Se déconnecter…", retire: true) { deconnecter = true }
        } footer: { NoteReglages("Se déconnecter ne touche qu’à cet appareil.") }
        .rangeePWA()
        Section {
            GesteReglage(titre: "Supprimer mon compte…", retire: true) { supprimer = true }
        } footer: {
            if let erreur { Text("△ " + erreur).font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.warn).textCase(nil) }
        }
        .rangeePWA()
    }

    private var motSynchro: String {
        switch synchro.etat {
        case .ok: "Tout est à jour"
        case .enCours: "Synchro en cours"
        case .repos: "Pas encore synchronisé"
        case .enAttente: "En attente de validation"
        case .refuse: "Accès refusé"
        case .erreur(let p): p.titre
        }
    }
    private var signeSynchro: String {
        switch synchro.etat {
        case .ok: "checkmark"
        case .enCours: "arrow.triangle.2.circlepath"
        case .repos, .enAttente: "hourglass"
        case .refuse: "nosign"
        case .erreur: "exclamationmark.triangle"
        }
    }
    private var quandSynchro: String {
        guard synchro.etat == .ok, let d = synchro.derniere else { return "" }
        return Calendar.current.isDateInToday(d) ? "à " + d.formatted(date: .omitted, time: .shortened) : d.formatted(date: .abbreviated, time: .omitted)
    }
    private var detailSynchro: String {
        switch synchro.etat {
        case .erreur(let p): p.detail
        case .enCours: synchro.progres?.mot ?? ""
        case .enAttente: "Un administrateur doit valider votre compte. Vos données restent sur cet appareil en attendant."
        case .refuse: "Un administrateur a refusé ce compte. Vos données restent sur cet appareil."
        default: ""
        }
    }
}
