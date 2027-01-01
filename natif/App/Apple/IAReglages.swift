import SwiftUI
import AidesBibliotheque
import AidesCompte
import AidesModele

private func nb(_ n: Int, _ mot: String) -> String { "\(n)\u{a0}\(mot)\(n > 1 ? "s" : "")" }

extension Bibliotheque {
    /// Un réglage d'IA changé à la main : borné par la règle de l'établissement, s'il y en a une.
    func changerIA(_ regle: RegleIA?, _ f: (inout EtatIA) -> Void) { reglerIA { f(&$0); $0.borner(regle) } }
}

/// « AVEC VOTRE IA » (A865, A873, A896, A898 ; A2203), dans « Veille et IA » : l'interrupteur, la clé, le niveau d'usage.
/// L'app n'a que l'IA branchée, par le serveur ; le copier-coller reste à la PWA.
struct SectionsIA: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(ServiceIA.self) private var service
    @Environment(Compte.self) private var compte

    var body: some View {
        let ia = bibliotheque.ia, E = service.regle, perso = E.map { $0.clePersonnelle && !$0.fournisseurs.isEmpty } ?? true
        Section {
            if !compte.connecte {
                RangeeReglage(titre: "Brancher votre IA", sous: "Il faut un compte\u{a0}: la clé est gardée chiffrée sur le serveur.")
            } else {
                if ia.active || service.branchee {
                    Toggle(isOn: Binding(get: { ia.active }, set: { oui in
                        withAnimation(Mouvement.moyen) { bibliotheque.changerIA(E) { $0.active = oui; if oui && $0.taches.isEmpty { $0.poser(.limite) } } }
                    })) { RangeeReglage(titre: "Utiliser l’IA", sous: !service.branchee ? "Aucune IA n’est branchée" : ia.cleEtablissement ? "Fournie par votre établissement" : "Avec votre clé") }
                }
                if let c = ia.cle, ia.cleEtablissement {
                    RangeeReglage(titre: c.f.nom, sous: c.modele.isEmpty ? "Modèle à choisir par l’administrateur" : "Branchée", valeur: "Établissement")
                    if perso { NavigationLink(value: PageVeille.cle) { RangeeReglage(titre: "Utiliser ma propre clé") } }
                } else if !perso && ia.cle == nil {
                    RangeeReglage(titre: "Aucune IA", sous: "Votre établissement n’a pas branché d’IA, et ne permet pas de clé personnelle.")
                } else {
                    NavigationLink(value: PageVeille.cle) {
                        RangeeReglage(titre: ia.cle?.f.nom ?? "Brancher votre IA", sous: ia.cle.map { $0.modele.isEmpty ? "Modèle à choisir" : "Branchée" } ?? "Claude, Mistral, Gemini ou ChatGPT, avec votre clé")
                    }
                }
            }
        } header: { TeteReglages("Avec votre IA") } footer: {
            if service.branchee, let f = service.fournisseur {
                NoteReglages("Vos demandes partent chez \(f.societe), par le serveur de l’application et avec \(service.motsCle). Rien n’est proposé pendant une session.")
            } else if let m = etat { NoteReglages(Text("△ " + m).foregroundStyle(Color.Contrat.warn)) }
        }
        .rangeePWA()
        if ia.active && service.branchee {
            Section {
                ForEach(EtatIA.Niveau.choix) { niveau($0, ia, E) }
                if ia.niveau == .perso {
                    NavigationLink(value: PageVeille.details) { choix("Personnalisé", "Vos réglages détaillés", true) }
                }
            } header: { TeteReglages("Usage") } footer: { NoteReglages(dit(ia)) }
            .rangeePWA()
        }
        if compte.connecte && (ia.active || service.branchee) {
            Section {
                if service.branchee {
                    NavigationLink(value: PageVeille.consommation) { RangeeReglage(titre: "Consommation", sous: "Aujourd’hui", valeur: "\(service.faites) sur \(ia.plafond)") }
                }
                NavigationLink(value: PageVeille.details) { RangeeReglage(titre: "Réglages détaillés", sous: "Chaque usage, les consignes") }
            }
            .rangeePWA()
        }
    }

    /// Pourquoi rien n'est branché, quand ce n'est pas un choix.
    private var etat: String? {
        switch service.etat {
        case .pasInstallee: IA.message("config", nil)
        case .refuse: IA.message("refuse", nil)
        case .muet: IA.message("reseau", nil)
        default: nil
        }
    }

    @ViewBuilder private func niveau(_ n: EtatIA.Niveau, _ ia: EtatIA, _ E: RegleIA?) -> some View {
        if RegleIA.ouvre(E, n) {
            Button { withAnimation(Mouvement.court) { bibliotheque.changerIA(E) { $0.poser(n) } } } label: { choix(n.nom, n.dit, ia.niveau == n) }
                .buttonStyle(.plain).accessibilityAddTraits(ia.niveau == n ? .isSelected : [])
        } else {
            choix(n.nom, "Réservé par votre établissement", false).opacity(0.45)
        }
    }
    private func choix(_ t: String, _ sous: String, _ on: Bool) -> some View {
        HStack(spacing: 12) {
            RangeeReglage(titre: t, sous: sous)
            if on { Image(systemName: "checkmark").font(.system(size: 16, weight: .semibold)).foregroundStyle(Color.Contrat.act).accessibilityHidden(true) }
        }
        .contentShape(.rect)
    }
    private func dit(_ ia: EtatIA) -> String {
        "\(ia.niveau.nom)\u{a0}: jusqu’à \(ia.plafond) demandes par jour, "
            + (ia.office ? "dont \(ia.officeMax) lectures que l’application lance seule." : "toutes à votre demande.")
            + (ia.niveau == .perso ? " Choisir un niveau remet ses réglages." : "")
    }
}

// MARK: - La clé

/// « VOTRE IA » (A873) : le fournisseur, sa clé, son modèle. La clé part une fois vers le serveur, qui la garde chiffrée et ne
/// la rend jamais ; ici, le champ se vide à l'envoi.
struct CleIAView: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(ServiceIA.self) private var service
    @State private var f = IA.Fournisseur.claude
    @State private var saisie = ""
    @State private var modeles: [String]?
    @State private var travail = ""
    @State private var erreur = ""
    @State private var aRetirer = false
    @State private var lu = false

    private var cle: CleIA? { service.cles.first { $0.f == f } }

    var body: some View {
        let E = service.regle
        let L = IA.Fournisseur.allCases.filter { x in E.map { $0.fournisseurs.contains(x) } ?? true || service.cles.contains { $0.f == x } }
        List {
            if service.etat != .pret {
                Section {
                    switch service.etat {
                    case .inconnu: RangeeReglage(titre: "Lecture de vos réglages…")
                    case .pasInstallee: RangeeReglage(titre: "△ " + IA.message("config", nil))
                    case .refuse: RangeeReglage(titre: "△ " + IA.message("refuse", nil))
                    default:
                        RangeeReglage(titre: "△ " + IA.message("reseau", nil))
                        GesteReglage(titre: "Réessayer") { Task { await service.relire(); await arriver() } }
                    }
                }
                .rangeePWA()
            } else {
                Section {
                    Picker("Fournisseur", selection: $f) {
                        ForEach(L) { x in Text(x.nom + "\u{a0}· " + x.societe + (service.cles.contains { $0.f == x } ? "\u{a0}✓" : "")).tag(x) }
                    }
                }
                .rangeePWA()
                if let c = cle { gardee(c); modele(c) } else { neuve }
                if !erreur.isEmpty { Section { Text("△ " + erreur).font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.warn) }.rangeePWA() }
                Section {} footer: { NoteReglages(avis(E)) }
            }
        }
        .pageDeReglages("Votre IA")
        .task { await service.relire(); await arriver() }
        .onChange(of: f) { _, _ in saisie = ""; erreur = ""; modeles = nil; Task { await lister() } }
        .confirmationDialog("Retirer cette clé\u{a0}?", isPresented: $aRetirer, titleVisibility: .visible) {
            Button("Retirer la clé", role: .destructive) { retirer() }
            Button("Annuler", role: .cancel) {}
        } message: { Text("Elle est effacée du serveur. Vos réglages restent.") }
    }

    private var neuve: some View {
        Section {
            SecureField("Collez la clé", text: $saisie).autocorrectionDisabled()
                #if os(iOS)
                .textInputAutocapitalization(.never).textContentType(.oneTimeCode)   // jamais proposée au trousseau des mots de passe
                #endif
                .accessibilityLabel("Votre clé " + f.nom)
                .onSubmit { brancher() }
            GesteReglage(titre: travail.isEmpty ? "Brancher" : travail) { brancher() }.disabled(!travail.isEmpty || saisie.isEmpty)
        } header: { TeteReglages("Votre clé " + f.nom) } footer: {
            NoteReglages("Elle se crée dans votre compte \(f.societe), qui vous facture ses envois. L’application la fait vérifier par \(f.societe), puis la garde chiffrée sur son serveur.")
        }
        .rangeePWA()
    }
    private func gardee(_ c: CleIA) -> some View {
        Section {
            RangeeReglage(titre: "Clé enregistrée" + (c.active ? "" : ", pas utilisée"), sous: c.fin.isEmpty ? "Elle n’est plus jamais montrée." : "Elle se termine par «\u{a0}\(c.fin)\u{a0}». Elle n’est plus jamais montrée.")
            GesteReglage(titre: "Retirer la clé…", retire: true) { aRetirer = true }.disabled(!travail.isEmpty)
        } header: { TeteReglages("Votre clé " + f.nom) }
        .rangeePWA()
    }
    private func modele(_ c: CleIA) -> some View {
        Section {
            if let M = modeles, !M.isEmpty {
                Picker("Modèle", selection: Binding(get: { c.active ? c.modele : "" }, set: { choisir($0) })) {
                    if !c.active || c.modele.isEmpty { Text("Choisir un modèle").tag("") }
                    if c.active && !c.modele.isEmpty && !M.contains(c.modele) { Text(c.modele + ", plus proposé").tag(c.modele) }
                    ForEach(M, id: \.self) { Text($0).tag($0) }
                }
                #if os(iOS)
                .pickerStyle(.navigationLink)
                #endif
                .disabled(!travail.isEmpty)
            } else {
                RangeeReglage(titre: "Modèle", sous: travail.isEmpty ? (c.modele.isEmpty ? "Aucun modèle choisi" : c.modele) : travail)
                GesteReglage(titre: "Relire la liste") { Task { await lister() } }.disabled(!travail.isEmpty)
            }
        } header: { TeteReglages("Modèle") }
        .rangeePWA()
    }

    private func avis(_ E: RegleIA?) -> String {
        "Une fois \(f.nom) branché, vos demandes partent chez \(f.societe)\u{a0}: le texte de l’aide ou du protocole, la réponse à une question, le titre et le résumé d’une parution. Jamais pendant une session, jamais de donnée de patient."
            + (E?.cle.map { " Sans clé personnelle, c’est l’IA de votre établissement (\($0.f.nom)) qui sert." } ?? "")
    }

    /// Ce qui sert d'abord : un autre appareil a pu le changer.
    private func arriver() async {
        guard service.etat == .pret else { return }
        if !lu {
            lu = true
            let x = service.cles.first(where: \.active)?.f ?? service.regle?.fournisseurs.first ?? service.fournisseur ?? .claude
            if x != f { f = x; return }   // le changement relit les modèles
        }
        await lister()
    }
    private func lister() async {
        guard cle != nil, travail.isEmpty else { return }
        let pour = f
        travail = "Lecture des modèles…"; defer { travail = "" }
        let r = await service.modeles(pour)
        guard pour == f else { return }
        recevoir(r)
    }
    private func recevoir(_ r: Result<[String], RefusIA>) {
        switch r {
        case .success(let m): modeles = m; erreur = ""
        case .failure(let e): modeles = []; if e.code != "annule" { erreur = IA.message(e.code, f, max: e.max) }
        }
    }
    private func brancher() {
        let k = saisie.trimmingCharacters(in: .whitespacesAndNewlines), pour = f
        guard travail.isEmpty, !k.isEmpty else { return }
        saisie = ""
        guard ServiceIA.cleValide(k) else { erreur = "Cette clé n’a pas la forme attendue\u{a0}: collez-la entière, sans espace."; return }
        erreur = ""; travail = "Vérification de la clé…"
        Task {
            let r = await service.brancher(pour, cle: k)
            travail = ""
            if pour == f { recevoir(r) }
        }
    }
    private func choisir(_ m: String) {
        guard !m.isEmpty, travail.isEmpty else { return }
        travail = "Enregistrement…"; erreur = ""
        let pour = f
        Task {
            let ok = await service.choisir(pour, modele: m)
            travail = ""
            if !ok { erreur = "Ce réglage n’a pas été enregistré. Vérifiez la connexion." }
        }
    }
    private func retirer() {
        travail = "Retrait de la clé…"; erreur = ""
        let pour = f
        Task {
            let ok = await service.retirer(pour)
            travail = ""; modeles = nil
            if !ok { erreur = "Ce réglage n’a pas été enregistré. Vérifiez la connexion." }
        }
    }
}

// MARK: - Les réglages détaillés (A896)

struct DetailsIAView: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(ServiceIA.self) private var service

    var body: some View {
        let ia = bibliotheque.ia, E = service.regle, borne = RegleIA.max(E), f = service.fournisseur
        List {
            Section {
                ForEach(IA.Tache.allCases) { t in
                    Toggle(isOn: Binding(get: { ia.taches.contains(t) }, set: { o in bibliotheque.changerIA(E) { if o { $0.taches.insert(t) } else { $0.taches.remove(t) } } })) {
                        RangeeReglage(titre: t.nom, sous: t.fait)
                    }
                }
            } header: { TeteReglages("À votre demande") }
            .rangeePWA()
            if borne.office > 0 {
                Section {
                    Toggle(isOn: Binding(get: { ia.office }, set: { o in
                        withAnimation(Mouvement.moyen) { bibliotheque.changerIA(E) { $0.office = o } }
                        if o { Task { await service.lireDOffice() } }
                    })) { RangeeReglage(titre: "Lire d’office les nouvelles parutions", sous: "Recommandations, méta-analyses, essais") }
                    if ia.office {
                        Picker(selection: Binding(get: { ia.officeMax }, set: { n in bibliotheque.changerIA(E) { $0.officeMax = n } })) {
                            ForEach(EtatIA.offices.filter { $0 <= borne.office }, id: \.self) { Text("\($0)").tag($0) }
                        } label: { RangeeReglage(titre: "Au plus par jour", sous: nb(service.officeFaites, "lecture") + " aujourd’hui, " + (service.office == nil ? "sur cet appareil" : "tous appareils confondus")) }
                    }
                } header: { TeteReglages("Sans que vous le demandiez") } footer: {
                    NoteReglages((ia.office ? "Allumée\u{a0}: le texte de l’élément concerné part chez \(f?.societe ?? "votre fournisseur") sans geste de votre part, au plus \(ia.officeMax) fois par jour, comptées sur \(service.motsCle)."
                                  : "Éteinte. Allumée, chaque lecture est une demande à \(f?.nom ?? "votre IA"), comptée sur \(service.motsCle).")
                                 + " L’IA ne marque rien «\u{a0}lu\u{a0}» et n’écarte rien\u{a0}: elle ajoute sa lecture sous la parution.")
                }
                .rangeePWA()
            }
            Section {
                Picker(selection: Binding(get: { ia.plafond }, set: { n in bibliotheque.changerIA(E) { $0.plafond = n } })) {
                    ForEach(EtatIA.plafonds.filter { $0 <= borne.plafond }, id: \.self) { Text("\($0)").tag($0) }
                } label: { RangeeReglage(titre: "Demandes par jour", sous: "Tous usages, tous vos appareils") }
            } header: { TeteReglages("Limite") }
            .rangeePWA()
            Section {
                NavigationLink(value: PageVeille.consignes) {
                    let n = ia.consignes.values.filter { !$0.isEmpty }.count
                    RangeeReglage(titre: "Consignes", sous: "Une par usage", valeur: n > 0 ? nb(n, "personnalisée") : "d’origine")
                }
            } footer: {
                NoteReglages(ia.niveau == .perso ? "Ces réglages ne sont ceux d’aucun niveau\u{a0}: le niveau est «\u{a0}Personnalisé\u{a0}»."
                             : "Ces réglages sont ceux du niveau «\u{a0}\(ia.niveau.nom)\u{a0}». En changer un fait passer le niveau à «\u{a0}Personnalisé\u{a0}».")
            }
            .rangeePWA()
        }
        .pageDeReglages("Réglages détaillés")
    }
}

/// Une consigne par usage (A865) : ce que l'IA reçoit avant chaque demande. Les règles de l'app s'y ajoutent, non modifiables.
struct ConsignesIAView: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(ServiceIA.self) private var service
    @State private var ouverte: IA.Tache?

    var body: some View {
        List {
            Section {
                ForEach(IA.Tache.allCases) { t in
                    Button { ouverte = t } label: {
                        HStack(spacing: 12) {
                            RangeeReglage(titre: t.nom, sous: ((bibliotheque.ia.consignes[t] ?? "").isEmpty ? "D’origine" : "Personnalisée")
                                          + ((service.regle?.consignes[t] ?? "").isEmpty ? "" : ", avec celle de votre établissement"))
                            Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundStyle(Color.Contrat.rowChevC).accessibilityHidden(true)
                        }
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                }
            } footer: {
                NoteReglages("Ce que l’IA reçoit avant chaque demande, usage par usage. Les règles que l’application impose restent, quelle que soit la consigne.")
            }
            .rangeePWA()
        }
        .pageDeReglages("Consignes")
        .sheet(item: $ouverte) { FeuilleConsigne(tache: $0).couvreLaFenetre() }
    }
}

private struct FeuilleConsigne: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(ServiceIA.self) private var service
    @Environment(\.dismiss) private var fermer
    let tache: IA.Tache
    @State private var texte = ""
    @State private var lu = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Ma consigne", text: $texte, axis: .vertical).lineLimit(6...24).accessibilityLabel("Ma consigne")
                    if texte != tache.consigne { GesteReglage(titre: "Revenir à la consigne d’origine") { texte = tache.consigne } }
                } header: { TeteReglages("Ma consigne") }
                .rangeePWA()
                if let c = service.regle?.consignes[tache], !c.isEmpty {
                    Section { Text(c).font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2) } header: { TeteReglages("Consigne de votre établissement, ajoutée à chaque demande") }.rangeePWA()
                }
                Section { Text(tache.regles).font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2) } header: { TeteReglages("Les règles de l’application, non modifiables") }.rangeePWA()
            }
            .formStyle(.grouped).listePWA().font(.ui(Mesure.tItem, .regular))
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(tache.nom)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Annuler") { fermer() } }
                ToolbarItem(placement: .confirmationAction) { Button("Enregistrer") { enregistrer() } }
            }
            .onAppear { if !lu { lu = true; let c = bibliotheque.ia.consignes[tache] ?? ""; texte = c.isEmpty ? tache.consigne : c } }
        }
    }
    private func enregistrer() {
        let t = texte.trimmingCharacters(in: .whitespacesAndNewlines)
        // La consigne d'origine n'est pas « personnalisée » : elle suivra les versions de l'app.
        bibliotheque.reglerIA { $0.consignes[tache] = t.isEmpty || t == tache.consigne.trimmingCharacters(in: .whitespacesAndNewlines) ? nil : String(t.prefix(2000)) }
        fermer()
    }
}

// MARK: - La consommation (A896)

struct ConsommationIAView: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(ServiceIA.self) private var service

    var body: some View {
        let ia = bibliotheque.ia
        List {
            Section {
                RangeeReglage(titre: "Demandes", sous: "Tous vos appareils", valeur: "\(service.faites) sur \(ia.plafond)")
                if ia.office { RangeeReglage(titre: "Dont lancées par l’application", valeur: "\(service.officeFaites) sur \(ia.officeMax)") }
            } header: { TeteReglages("Aujourd’hui") }
            .rangeePWA()
            if let J = service.jours {
                Section {
                    barres(J)
                    RangeeReglage(titre: "Texte envoyé", valeur: tokens(J.reduce(0) { $0 + $1.envoye }))
                    RangeeReglage(titre: "Texte reçu", valeur: tokens(J.reduce(0) { $0 + $1.recu }))
                } header: { TeteReglages("7 jours") } footer: {
                    NoteReglages("Ce sont les nombres rendus par \(service.fournisseur?.nom ?? "l’IA") avec chaque réponse. Son tarif dépend du modèle\u{a0}: l’application ne calcule pas de prix.")
                }
                .rangeePWA()
            } else {
                Section {} footer: { NoteReglages("Le détail de la semaine demande un serveur à jour.") }
            }
        }
        .pageDeReglages("Consommation")
        .task { await service.relire() }
    }

    private func tokens(_ n: Double) -> String { n.formatted(.number.precision(.fractionLength(0)).locale(Locale(identifier: "fr_FR"))) + "\u{a0}tokens" }

    /// Sept barres, un jour chacune : les jours du serveur (UTC).
    private func barres(_ J: [ServiceIA.Jour]) -> some View {
        var cal = Calendar(identifier: .gregorian); cal.timeZone = TimeZone(identifier: "UTC")!
        let f = Date.ISO8601FormatStyle(timeZone: cal.timeZone).year().month().day()
        let jours: [(cle: String, lettre: String, n: Int)] = (0..<7).reversed().map { k in
            let d = cal.date(byAdding: .day, value: -k, to: .now) ?? .now, c = d.formatted(f)
            return (c, ["D", "L", "M", "M", "J", "V", "S"][cal.component(.weekday, from: d) - 1], J.first { $0.jour == c }?.n ?? 0)
        }
        let haut = max(1, jours.map(\.n).max() ?? 1)
        return HStack(alignment: .bottom, spacing: 10) {
            ForEach(jours, id: \.cle) { j in
                VStack(spacing: 4) {
                    Text(j.n > 0 ? "\(j.n)" : " ").font(.ui(Mesure.tCap, .semibold)).monospacedDigit().foregroundStyle(Color.Contrat.ink2)
                    Capsule().fill(j.n > 0 ? Color.Contrat.act : Color.Contrat.line).frame(height: max(4, 72 * CGFloat(j.n) / CGFloat(haut)))
                    Text(j.lettre).font(.ui(Mesure.tCap, .semibold)).foregroundStyle(Color.Contrat.ink2)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .frame(height: 112, alignment: .bottom).padding(.vertical, 6)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Demandes des sept derniers jours").accessibilityValue(jours.map { String($0.n) }.joined(separator: ", "))
    }
}
