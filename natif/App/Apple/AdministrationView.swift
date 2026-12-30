import SwiftUI
import AidesCompte
import AidesBibliotheque

/// Moi › Administration (A2019, redessinée en A2049) : ce qui attend une décision en tête (`admTodo`, les plus anciennes
/// d'abord), l'annuaire, les règles, puis le serveur. Une rangée dit son état et mène à sa page ; un geste sensible est
/// écrit sur la page de ce qu'il touche, plus caché sous un balayage. Visible pour l'administrateur de l'instance seul ;
/// le serveur le redit à chaque geste. Jamais pendant une session (Moi n'y est pas).
struct AdministrationView: View {
    @Environment(Compte.self) private var compte
    @State private var adm: Administration?
    @State private var issue: Administration.Issue?
    @State private var aRefuser: CompteAdmin?

    var body: some View {
        List {
            if let a = adm, a.charge { contenu(a) } else {
                Section { HStack(spacing: 10) { ProgressView(); Text("Chargement…").foregroundStyle(Color.Contrat.ink2) } }.rangeePWA()
            }
        }
        .pageDeReglages("Administration")
        .refreshable { await adm?.charger() }
        .task {
            if adm == nil { adm = Administration(compte: compte) }
            await adm?.charger()
        }
        .toolbar { Button("Actualiser", systemImage: "arrow.clockwise") { Task { await adm?.charger() } } }
        .issueAdmin($issue)
        .refuserCompte($aRefuser, adm: adm) { issue = $0 }
    }

    @ViewBuilder private func contenu(_ a: Administration) -> some View {
        aTraiter(a).rangeePWA()
        Section {
            NavigationLink { ComptesAdminView(adm: a) } label: {
                RangeeReglage(titre: "Comptes", icone: "person.2", valeur: a.comptes.map { "\($0.count)" } ?? "indisponible")
            }
            NavigationLink { BibliothequesAdminView(libs: a.bibliotheques ?? []) } label: {
                let sans = (a.bibliotheques ?? []).filter { $0.admins == 0 }.count
                RangeeReglage(titre: "Bibliothèques", icone: "books.vertical", sous: sans > 0 ? "△ \(sans) sans administrateur" : "", alerte: true,
                              valeur: a.bibliotheques.map { "\($0.count)" } ?? "indisponible")
            }
        } header: { TeteReglages("Annuaire") }
        .rangeePWA()
        Section {
            NavigationLink { NouveauxComptesAdminView(adm: a) } label: {
                RangeeReglage(titre: "Nouveaux comptes", valeur: a.validationExigee ? "validés" : "ouverts")
            }
            NavigationLink { CreationAdminView(adm: a) } label: {
                RangeeReglage(titre: "Qui crée une bibliothèque", valeur: Self.court(a.modeCreation))
            }
            NavigationLink { QuotasAdminView(adm: a) } label: {
                RangeeReglage(titre: "Quotas et corbeille", valeur: a.corbeille.map { "\($0) jour\($0 > 1 ? "s" : "")" } ?? (a.quotas == nil ? "indisponible" : ""))
            }
        } header: { TeteReglages("Règles") }
        .rangeePWA()
        Section {
            NavigationLink { StockageAdminView(adm: a) } label: {
                let n = a.orphelins?.count ?? 0
                RangeeReglage(titre: "Stockage", icone: "internaldrive",
                              sous: n > 0 ? "\(n) fichier\(n > 1 ? "s" : "") ne ser\(n > 1 ? "vent" : "t") plus" : "",
                              valeur: a.etat.map { octets($0.total) } ?? "indisponible")
            }
        } header: { TeteReglages("Serveur") } footer: {
            NoteReglages((a.miseAJour.map { "Mis à jour à \($0.formatted(date: .omitted, time: .shortened)). " } ?? "")
                         + "Les règles des appareils temporaires, de l’IA et de la veille se règlent dans l’application web.")
        }
        .rangeePWA()
    }

    static func court(_ m: ModeCreation?) -> String {
        switch m { case .admins?: "administrateurs"; case .createurs?: "autorisés"; case .approuves?: "tous"; case nil: "indisponible" }
    }

    private func aTraiter(_ a: Administration) -> some View {
        let file = a.aExaminer, dem = a.demandes ?? [], n = file.count + dem.count
        return Section {
            if n == 0 { RangeeReglage(titre: "Rien à traiter", icone: "checkmark") }
            ForEach(file) { c in
                demande("person", adresseSecable(c.email), ["Demande un compte", quand(c.cree)].filter { !$0.isEmpty }.joined(separator: ", ")) {
                    DeuxReponses(non: "Refuser", oui: "Approuver", quoi: c.email, plein: false) { aRefuser = c } accepter: {
                        a.faire({ await $0.poserStatut(c, "approved") }) { issue = $0 }
                    }
                }
            }
            ForEach(dem) { d in
                demande("books.vertical", "« \(d.nom) »",
                        "Bibliothèque demandée par \(adresseSecable(d.email))" + (d.invites > 0 ? ", \(d.invites) invité\(d.invites > 1 ? "s" : "") comme \(GestionBibliotheque.nomDuRole(d.role).lowercased())" : "")) {
                    DeuxReponses(non: "Refuser", oui: "Créer", quoi: d.nom, plein: false) {
                        a.faire({ await $0.decider(d, creer: false) }) { issue = $0 }
                    } accepter: { a.faire({ await $0.decider(d, creer: true) }) { issue = $0 } }
                }
            }
        } header: { TeteReglages("À traiter", n == 0 ? nil : n) } footer: { DitAdmin(issue: issue) }
    }

    private func demande<G: View>(_ signe: String, _ titre: String, _ sous: String, @ViewBuilder gestes: () -> G) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline, spacing: 14) {
                Image(systemName: signe).font(.system(size: 18)).foregroundStyle(Color.Contrat.act).frame(width: 24).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(titre).font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
                    Text(sous).font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2)
                }
                .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)
            gestes()
        }
        .padding(.vertical, 6)
    }
}

/// Une date du serveur : « ce jour », « hier », « le 3 mars ».
private func quand(_ s: String) -> String {
    guard let ms = Horodatage.ms(s) else { return "" }
    let d = Date(timeIntervalSince1970: ms / 1000)
    if Calendar.current.isDateInToday(d) { return "ce jour" }
    if Calendar.current.isDateInYesterday(d) { return "hier" }
    let memeAn = Calendar.current.isDate(d, equalTo: .now, toGranularity: .year)
    return "le " + (memeAn ? d.formatted(.dateTime.day().month(.wide)) : d.formatted(.dateTime.day().month(.wide).year()))
}

private func octets(_ n: Int) -> String { ByteCountFormatter.string(fromByteCount: Int64(n), countStyle: .file) }

// MARK: - Annuaire

private struct ComptesAdminView: View {
    let adm: Administration
    @State private var q = ""
    @State private var filtre = Filtre.tous

    enum Filtre: String, CaseIterable {
        case tous = "Tous", attente = "En attente", approuves = "Approuvés", refuses = "Refusés"
        func garde(_ k: CompteAdmin.Categorie) -> Bool {
            switch self { case .tous: true; case .attente: k == .aExaminer; case .approuves: k == .approuve || k == .administrateur; case .refuses: k == .refuse }
        }
    }

    var body: some View {
        let cle = Texte.replie(q)
        let tous = (adm.comptes ?? []).filter { cle.isEmpty || Texte.replie($0.email).contains(cle) }
        let groupes = [CompteAdmin.Categorie.aExaminer, .administrateur, .approuve, .refuse].filter(filtre.garde)
            .map { k in (k, tous.filter { $0.categorie(validationExigee: adm.validationExigee) == k }.sorted { Texte.compare($0.email, $1.email) == .orderedAscending }) }
            .filter { !$0.1.isEmpty }
        List {
            Section {
                Picker("Comptes montrés", selection: $filtre) { ForEach(Filtre.allCases, id: \.self) { Text($0.rawValue) } }
                    .pickerStyle(.segmented).labelsHidden()
            }
            .rangeeNue()
            ForEach(groupes, id: \.0) { k, l in
                Section {
                    ForEach(l) { c in
                        NavigationLink { CompteAdminView(adm: adm, id: c.id) } label: {
                            HStack(spacing: 12) {
                                PastilleInitiales(email: c.email)
                                RangeeReglage(titre: adresseSecable(c.email), sous: k == .aExaminer
                                    ? (quand(c.cree).isEmpty ? "" : "Inscrit " + quand(c.cree))
                                    : (c.bibliotheques == 0 ? "Aucune bibliothèque" : "\(c.bibliotheques) bibliothèque\(c.bibliotheques > 1 ? "s" : "")"))
                            }
                        }
                    }
                } header: { TeteReglages(Self.titre(k), l.count) }
                .rangeePWA()
            }
        }
        .pageDeReglages("Comptes")
        .searchable(text: $q, prompt: "Rechercher un e-mail")
        .overlay { if groupes.isEmpty { CarteVide(titre: "Aucun compte", phrase: adm.comptes == nil ? "La liste n’est pas disponible pour le moment." : "Rien ne correspond.").carteVidePosee() } }
    }

    static func titre(_ k: CompteAdmin.Categorie) -> String {
        switch k { case .aExaminer: "En attente"; case .approuve: "Approuvés"; case .administrateur: "Administrateurs"; case .refuse: "Refusés" }
    }
}

/// Un compte : son état, ses droits, et ce qu'on peut en faire — en toutes lettres.
private struct CompteAdminView: View {
    @Environment(\.dismiss) private var fermer
    let adm: Administration
    let id: String
    @State private var issue: Administration.Issue?
    @State private var aRefuser: CompteAdmin?
    @State private var aSupprimer: CompteAdmin?

    var body: some View {
        List {
            if let c = adm.comptes?.first(where: { $0.id == id }) { contenu(c, c.categorie(validationExigee: adm.validationExigee)) }
        }
        .pageDeReglages("Compte")
        .issueAdmin($issue)
        .refuserCompte($aRefuser, adm: adm) { issue = $0 }
        .alert("Supprimer définitivement le compte \(aSupprimer?.email ?? "") ?",
               isPresented: Binding(get: { aSupprimer != nil }, set: { if !$0 { aSupprimer = nil } }), presenting: aSupprimer) { c in
            Button("Supprimer le compte", role: .destructive) {
                adm.faire({ await $0.supprimer(c) }) { i in if case .fait = i { fermer() } else { issue = i } }
            }
            Button("Annuler", role: .cancel) {}
        } message: { _ in Text("La personne pourra recréer un compte avec cette adresse e-mail (nouvelle demande à valider).") }
    }

    private func statut(_ k: CompteAdmin.Categorie) -> String {
        switch k { case .aExaminer: "En attente"; case .approuve: "Approuvé"; case .administrateur: "Administrateur"; case .refuse: "Refusé" }
    }

    @ViewBuilder private func contenu(_ c: CompteAdmin, _ k: CompteAdmin.Categorie) -> some View {
        Section {
            HStack(spacing: 14) {
                PastilleInitiales(email: c.email, taille: 48)
                VStack(alignment: .leading, spacing: 2) {
                    Text(adresseSecable(c.email)).font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink).textSelection(.enabled)
                    Text([statut(k), quand(c.cree).isEmpty ? "" : "inscrit " + quand(c.cree)].filter { !$0.isEmpty }.joined(separator: "\u{00A0}· "))
                        .font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2)
                }
                .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.vertical, 6).accessibilityElement(children: .combine)
            if k == .aExaminer {
                DeuxReponses(non: "Refuser", oui: "Approuver", quoi: c.email, plein: false) { aRefuser = c } accepter: { approuver(c) }
                    .padding(.vertical, 6)
            }
        } footer: { DitAdmin(issue: issue) }
        .rangeePWA()
        if k == .approuve {
            Section {
                Toggle("Peut créer des bibliothèques", isOn: Binding(get: { c.peutCreer }, set: { v in adm.faire({ await $0.poserCreateur(c, v) }) { issue = $0 } }))
            } header: { TeteReglages("Droits") } footer: {
                NoteReglages(adm.modeCreation == .createurs ? "Sinon, la personne en fait la demande." : "Sans effet avec la règle actuelle, « \(adm.modeCreation?.nom ?? "indisponible") ».")
            }
            .rangeePWA()
        }
        if k == .approuve || k == .administrateur {
            Section { RangeeReglage(titre: "Bibliothèques", icone: "books.vertical", valeur: "\(c.bibliotheques)") } footer: {
                if k == .administrateur { NoteReglages("Un administrateur de l’établissement ne se suspend pas d’ici.") }
            }
            .rangeePWA()
        }
        if k == .approuve {
            Section { GesteReglage(titre: "Suspendre l’accès…", retire: true) { aRefuser = c } }.rangeePWA()
        }
        if k == .refuse {
            Section {
                GesteReglage(titre: "Réapprouver") { approuver(c) }
                GesteReglage(titre: "Supprimer le compte…", retire: true) { aSupprimer = c }
            }
            .rangeePWA()
        }
    }

    private func approuver(_ c: CompteAdmin) { adm.faire({ await $0.poserStatut(c, "approved") }) { issue = $0 } }
}

private struct BibliothequesAdminView: View {
    let libs: [BibliothequeAdmin]

    var body: some View {
        List {
            Section {
                ForEach(libs.sorted { ($0.admins == 0 ? 0 : 1, $0.nom.lowercased()) < ($1.admins == 0 ? 0 : 1, $1.nom.lowercased()) }) { l in
                    let n = l.aides + l.protocoles
                    HStack(spacing: 14) {
                        Image(systemName: "books.vertical").font(.system(size: 18)).foregroundStyle(Color.Contrat.act).frame(width: 24).accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(l.nom.isEmpty ? "Bibliothèque partagée" : l.nom).foregroundStyle(Color.Contrat.ink)
                            Text("\(l.membres) membre\(l.membres > 1 ? "s" : "")\u{00A0}· " + (n == 0 ? "vide" : "\(l.aides) aide\(l.aides > 1 ? "s" : ""), \(l.protocoles) protocole\(l.protocoles > 1 ? "s" : "")"))
                                .font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2)
                            if !l.createur.isEmpty {
                                Text("Créée par " + adresseSecable(l.createur)).font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2)
                            }
                            if l.admins == 0 {
                                Text("△ Personne ne l’administre").font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.warn)
                            }
                        }
                        .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.vertical, 4).accessibilityElement(children: .combine)
                }
            } footer: { if !libs.isEmpty { NoteReglages("Toutes celles de l’établissement, même celles dont vous n’êtes pas membre. Vous n’en lisez pas le contenu.") } }
            .rangeePWA()
        }
        .pageDeReglages("Bibliothèques")
        .overlay { if libs.isEmpty { CarteVide(titre: "Aucune bibliothèque partagée").carteVidePosee() } }
    }
}

// MARK: - Règles

private struct NouveauxComptesAdminView: View {
    let adm: Administration
    @State private var issue: Administration.Issue?
    @State private var demande: Bool?

    var body: some View {
        List {
            Section {
                Toggle("Valider chaque nouveau compte", isOn: Binding(get: { adm.validationExigee }, set: { demande = $0 }))
            } footer: {
                NoteReglages(adm.validationExigee ? "Un compte attend votre accord, une fois son e-mail vérifié."
                                                  : "Un compte est approuvé dès que son e-mail est vérifié.")
            }
            .rangeePWA()
        }
        .pageDeReglages("Nouveaux comptes")
        .issueAdmin($issue)
        .alert(demande == true ? "Valider chaque nouveau compte ?" : "Accepter les nouveaux comptes sans validation ?",
               isPresented: Binding(get: { demande != nil }, set: { if !$0 { demande = nil } }), presenting: demande) { v in
            Button("Confirmer") { adm.faire({ await $0.poserValidation(v) }) { issue = $0 } }
            Button("Annuler", role: .cancel) {}
        } message: { v in
            Text(v ? "Les comptes créés à partir de maintenant attendront votre approbation."
                   : "Toute personne qui vérifie son adresse e-mail pourra synchroniser aussitôt.")
        }
    }
}

/// Règles › Qui crée une bibliothèque (`LIB_MODES`) : un choix, confirmé avant d'être appliqué ; la liste des personnes
/// autorisées sous le choix qui s'en sert.
private struct CreationAdminView: View {
    let adm: Administration
    @State private var issue: Administration.Issue?
    @State private var demande: ModeCreation?

    var body: some View {
        List {
            if adm.modeCreation == nil {
                Section { Text("Ce réglage n’est pas disponible : le serveur est d’une version antérieure, ou il ne répond pas.").foregroundStyle(Color.Contrat.ink2) }.rangeePWA()
            } else {
                Section {
                    ForEach(ModeCreation.allCases, id: \.self) { m in
                        let oui = m == adm.modeCreation
                        Button { if !oui { demande = m } } label: {
                            HStack(spacing: 12) {
                                RangeeReglage(titre: m.nom, sous: m.description)
                                Image(systemName: "checkmark").font(.system(size: 17, weight: .semibold)).foregroundStyle(Color.Contrat.act).opacity(oui ? 1 : 0)
                                    .accessibilityHidden(true)
                            }
                            .contentShape(.rect)
                        }
                        .buttonStyle(.plain).accessibilityAddTraits(oui ? .isSelected : [])
                    }
                } footer: { NoteReglages("Pour ranger ses aides, personne n’a besoin de ce droit : les collections sont à tous.") }
                .rangeePWA()
                if adm.modeCreation == .createurs {
                    let l = (adm.comptes ?? []).filter { $0.peutCreer && !$0.estAdmin }
                    Section {
                        ForEach(l) { c in
                            NavigationLink { CompteAdminView(adm: adm, id: c.id) } label: {
                                HStack(spacing: 12) { PastilleInitiales(email: c.email); RangeeReglage(titre: adresseSecable(c.email)) }
                            }
                        }
                        NavigationLink("Choisir dans les comptes") { ComptesAdminView(adm: adm) }.foregroundStyle(Color.Contrat.act)
                    } header: { TeteReglages("Personnes autorisées", l.count) }
                    .rangeePWA()
                }
            }
        }
        .pageDeReglages("Qui crée une bibliothèque")
        .issueAdmin($issue)
        .alert("Passer à « \(demande?.nom ?? "") » ?", isPresented: Binding(get: { demande != nil }, set: { if !$0 { demande = nil } }), presenting: demande) { m in
            Button("Confirmer") { adm.faire({ await $0.poserModeCreation(m) }) { issue = $0 } }
            Button("Annuler", role: .cancel) {}
        } message: { m in Text("Appliqué tout de suite : " + m.effet) }
    }
}

/// Règles › Quotas et corbeille (A688, A1170) : une rangée par limite, l'usage de l'espace le plus rempli dessous ; un
/// toucher ouvre les valeurs courantes et « Autre valeur… », « Confirmer » applique. Raccourcir la corbeille est le seul
/// sens qui efface : la question le dit.
private struct QuotasAdminView: View {
    let adm: Administration
    @State private var issue: Administration.Issue?
    @State private var saisie: Limite?
    @State private var champ = ""
    @State private var demande: Demande?

    enum Limite: Hashable { case quota(Quotas.Cle), corbeille }
    struct Demande: Hashable { let quoi: Limite, valeur: Int }

    var body: some View {
        List {
            if let q = adm.quotas {
                Section { ForEach([Quotas.Cle.aides, .protocoles, .documents], id: \.self) { quota($0, q) } } header: { TeteReglages("Par espace") }
                    .rangeePWA()
                Section { quota(.sessions, q) } header: { TeteReglages("Par compte") } footer: {
                    NoteReglages("À la limite d’un quota, on ne peut plus ajouter, mais rien n’est effacé.")
                }
                .rangeePWA()
            } else {
                Section { Text("Les quotas ne sont pas disponibles : le serveur est d’une version antérieure, ou il ne répond pas.").foregroundStyle(Color.Contrat.ink2) }.rangeePWA()
            }
            if let c = adm.corbeille {
                Section {
                    rangee("Garder un élément supprimé", "", jours(c), [7, 30, 90, 365], c, .corbeille)
                } header: { TeteReglages("Corbeille") } footer: {
                    NoteReglages("Un élément supprimé reste dans la corbeille de ceux qui peuvent le modifier, puis il est effacé pour de bon, sur les appareils et sur le serveur.")
                }
                .rangeePWA()
            }
            if case .fait? = issue { Section {} footer: { DitAdmin(issue: issue) } }
        }
        .pageDeReglages("Quotas et corbeille")
        .issueAdmin($issue)
        .alert(saisie == .corbeille ? "Durée de la corbeille" : "Autre valeur", isPresented: Binding(get: { saisie != nil }, set: { if !$0 { saisie = nil } }), presenting: saisie) { l in
            TextField(l == .corbeille ? "En jours" : "Nombre", text: $champ)
                #if os(iOS)
                .keyboardType(.numberPad)
                #endif
            Button("Continuer") { proposer(l) }
            Button("Annuler", role: .cancel) {}
        } message: { l in
            Text(l == .corbeille ? "De \(DureeCorbeille.min) à \(DureeCorbeille.max) jours." : "De \(Quotas.min.formatted()) à \(Quotas.max.formatted()).")
        }
        .alert(titre, isPresented: Binding(get: { demande != nil }, set: { if !$0 { demande = nil } }), presenting: demande) { d in
            Button("Confirmer", role: d.quoi == .corbeille && d.valeur < (adm.corbeille ?? 0) ? .destructive : nil) {
                switch d.quoi {
                case .quota(let k): adm.faire({ await $0.poserQuota(k, d.valeur) }) { issue = $0 }
                case .corbeille: adm.faire({ await $0.poserCorbeille(d.valeur) }) { issue = $0 }
                }
            }
            Button("Annuler", role: .cancel) {}
        } message: { d in Text(message(d)) }
    }

    private func jours(_ n: Int) -> String { "\(n) jour\(n > 1 ? "s" : "")" }

    private func quota(_ k: Quotas.Cle, _ q: Quotas) -> some View {
        let u = adm.usage?[k], bas = u.map { q[k] < $0 } ?? false
        return rangee(Quotas.libelle(k).nom, bas ? "△ En dessous de l’usage actuel : plus aucun ajout" : u.map { "Le plus rempli : \($0.formatted())" } ?? "",
                      q[k].formatted(), k == .sessions ? [1000, 5000, 10000] : [500, 1000, 2000, 5000], q[k], .quota(k), alerte: bas)
    }

    private func rangee(_ nom: String, _ sous: String, _ valeur: String, _ choix: [Int], _ actuel: Int, _ l: Limite, alerte: Bool = false) -> some View {
        Menu {
            ForEach(Array(Set(choix + [actuel])).sorted(), id: \.self) { v in
                Button { if v != actuel { demande = Demande(quoi: l, valeur: v) } } label: {
                    let t = l == .corbeille ? jours(v) : v.formatted()
                    if v == actuel { Label(t, systemImage: "checkmark") } else { Text(t) }
                }
            }
            Divider()
            Button("Autre valeur…") { champ = ""; saisie = l }
        } label: {
            HStack(spacing: 8) {
                RangeeReglage(titre: nom, sous: sous, alerte: alerte, valeur: valeur)
                Image(systemName: "chevron.up.chevron.down").font(.system(size: 13, weight: .semibold)).foregroundStyle(Color.Contrat.rowChevC).accessibilityHidden(true)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    /// La question suit la saisie une fois celle-ci refermée : deux alertes ne se présentent pas ensemble.
    private func proposer(_ l: Limite) {
        guard let v = Int(champ.filter(\.isNumber)) else { return }
        let n: Int?
        switch l {
        case .quota(let k): n = Quotas.borne(Double(v)).flatMap { $0 == adm.quotas?[k] ? nil : $0 }
        case .corbeille:
            guard (DureeCorbeille.min...DureeCorbeille.max).contains(v) else {
                Task { issue = .refus("La corbeille garde entre \(DureeCorbeille.min) et \(DureeCorbeille.max) jours.") }
                return
            }
            n = v == adm.corbeille ? nil : v
        }
        if let n { Task { demande = Demande(quoi: l, valeur: n) } }
    }

    private var titre: String {
        switch demande?.quoi {
        case .quota(let k)?: "Changer « \(Quotas.libelle(k).nom) » ?"
        case .corbeille?: "Changer la durée de la corbeille ?"
        case nil: ""
        }
    }
    private func message(_ d: Demande) -> String {
        switch d.quoi {
        case .quota(let k):
            let avant = adm.quotas?[k] ?? 0, u = adm.usage?[k]
            return "La limite passe de \(avant.formatted()) à \(d.valeur.formatted()) \(Quotas.libelle(k).portee). Appliqué tout de suite, pour tous."
                + (u.map { d.valeur < $0 ? " C’est en dessous de l’usage actuel (\($0.formatted())) : plus aucun ajout dans cet espace, rien n’est effacé." : "" } ?? "")
        case .corbeille:
            let c = adm.corbeille ?? DureeCorbeille.defaut
            return "La corbeille passe de \(c) à \(d.valeur) jours, pour tous. " + (d.valeur < c
                ? "Ce qui a été supprimé depuis plus de \(d.valeur) jours sera effacé pour de bon dès la prochaine synchronisation, sans retour possible."
                : "Ce qui est déjà dans la corbeille y reste plus longtemps ; ce qui en est déjà sorti ne revient pas.")
        }
    }
}

// MARK: - Serveur

/// Serveur › Stockage : la place prise, par nature, puis les fichiers qui ne servent plus (A771). Un fichier de moins de
/// 7 jours se montre sans se supprimer ; le serveur revérifie chacun au moment de supprimer.
private struct StockageAdminView: View {
    @Environment(Compte.self) private var compte
    let adm: Administration
    @State private var issue: Administration.Issue?
    @State private var aSupprimer: [FichierOrphelin] = []

    var body: some View {
        let L = adm.orphelins ?? [], mur = L.filter { $0.mur() }
        List {
            Section {
                if let e = adm.etat { bilan(e) } else { Text("État indisponible pour le moment.").foregroundStyle(Color.Contrat.ink2) }
            }
            .rangeePWA()
            Section {
                if adm.orphelins == nil {
                    Text("La liste n’est pas disponible : le serveur est d’une version antérieure, ou il ne répond pas.").foregroundStyle(Color.Contrat.ink2)
                } else if L.isEmpty {
                    RangeeReglage(titre: "Chaque fichier sert à un élément", icone: "checkmark")
                } else {
                    ForEach(L) { rangee($0) }
                    if mur.count > 1 { GesteReglage(titre: "Tout supprimer (\(octets(mur.reduce(0) { $0 + $1.taille })))…", retire: true) { aSupprimer = mur } }
                }
            } header: { TeteReglages("Fichiers qui ne servent plus", L.isEmpty ? nil : L.count) } footer: {
                VStack(alignment: .leading, spacing: 6) {
                    DitAdmin(issue: issue)
                    if !L.isEmpty { NoteReglages("Aucune aide ni aucun protocole ne les cite. Un fichier se supprime après 7 jours, le temps qu’un appareil finisse d’envoyer.") }
                }
            }
            .rangeePWA()
        }
        .pageDeReglages("Stockage")
        .issueAdmin($issue)
        .alert(aSupprimer.count == 1 ? "Supprimer ce fichier du serveur ?" : "Supprimer ces \(aSupprimer.count) fichiers du serveur ?",
               isPresented: Binding(get: { !aSupprimer.isEmpty }, set: { if !$0 { aSupprimer = [] } }),
               presenting: aSupprimer.isEmpty ? nil : aSupprimer) { L in
            Button("Supprimer", role: .destructive) {
                let c = L.map(\.chemin)
                adm.faire({ await $0.supprimerOrphelins(c) }) { issue = $0 }
            }
            Button("Annuler", role: .cancel) {}
        } message: { L in
            Text("\(octets(L.reduce(0) { $0 + $1.taille })). Aucune aide ni aucun protocole ne " + (L.count == 1 ? "le" : "les") + " cite. La suppression est définitive.")
        }
    }

    /// La barre se lit aussi sans couleur : chaque part est nommée et chiffrée dessous.
    private func bilan(_ e: EtatServeur) -> some View {
        let parts: [(String, Int, Color)] = [("PDF", e.pdf, .Contrat.act), ("Images", e.images, .Contrat.act.opacity(0.6)), ("Vidéos", e.videos, .Contrat.act.opacity(0.32)), ("Aides et sessions", e.donnees, .Contrat.ink3)]
        return VStack(alignment: .leading, spacing: 12) {
            Text(octets(e.total)).font(.ui(Mesure.tVal, .semibold)).foregroundStyle(Color.Contrat.ink).monospacedDigit()
            GeometryReader { g in
                HStack(spacing: 2) {
                    ForEach(parts.filter { $0.1 > 0 }, id: \.0) { p in
                        p.2.frame(width: max(3, (g.size.width - 6) * CGFloat(p.1) / CGFloat(max(1, e.total))))
                    }
                    Spacer(minLength: 0)
                }
            }
            .frame(height: 12).background(Color.Contrat.amb2).clipShape(.capsule).accessibilityHidden(true)
            ForEach(parts, id: \.0) { p in
                HStack(spacing: 10) {
                    Circle().fill(p.2).frame(width: 10, height: 10).accessibilityHidden(true)
                    Text(p.0)
                    Spacer(minLength: 8)
                    Text(octets(p.1)).foregroundStyle(Color.Contrat.ink2).monospacedDigit()
                }
                .accessibilityElement(children: .combine)
            }
        }
        .padding(.vertical, 8)
    }

    private func rangee(_ f: FichierOrphelin) -> some View {
        let d = f.dit(bibliotheques: adm.bibliotheques ?? [], comptes: adm.comptes ?? [], moi: compte.session?.utilisateur)
        return HStack(spacing: 8) {
            RangeeReglage(titre: d.nature, sous: [d.ou, octets(f.taille), f.depose.map { "déposé le " + $0.formatted(.dateTime.day().month(.wide)) } ?? ""]
                .filter { !$0.isEmpty }.joined(separator: "\u{00A0}· "))
            if f.mur() {
                Button("Supprimer") { aSupprimer = [f] }
                    .buttonStyle(.plain).foregroundStyle(Color.Contrat.crit).frame(minHeight: 44).contentShape(.rect)
                    .accessibilityLabel("Supprimer, \(d.nature), \(d.ou)")
            }
        }
    }
}

// MARK: - Le résultat d'un geste

/// Un geste réussi se lit dans la page (ce qui change d'abord, puis cette ligne) ; un refus s'arrête sur une alerte.
private struct DitAdmin: View {
    let issue: Administration.Issue?
    var body: some View {
        if case .fait(let m)? = issue {
            Text(m).font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ok).textCase(nil).fixedSize(horizontal: false, vertical: true)
        }
    }
}

private extension View {
    func issueAdmin(_ i: Binding<Administration.Issue?>) -> some View {
        let refus: String? = if case .refus(let m)? = i.wrappedValue { m } else { nil }
        return alert("Rien n’a changé", isPresented: Binding(get: { refus != nil }, set: { if !$0 { i.wrappedValue = nil } })) {
            Button("OK", role: .cancel) {}
        } message: { Text(refus ?? "") }
        .onChange(of: i.wrappedValue) { _, v in
            if case .fait(let m)? = v { AccessibilityNotification.Announcement(m).post() }
        }
    }

    /// Refuser une demande et suspendre un accès sont le même geste du serveur (« rejected ») ; la question dit ce qu'il retire.
    func refuserCompte(_ c: Binding<CompteAdmin?>, adm: Administration?, dire: @escaping (Administration.Issue) -> Void) -> some View {
        let ouvert = c.wrappedValue?.statut == "approved"
        return alert(ouvert ? "Suspendre l’accès de \(c.wrappedValue?.email ?? "") ?" : "Refuser le compte \(c.wrappedValue?.email ?? "") ?",
                     isPresented: Binding(get: { c.wrappedValue != nil }, set: { if !$0 { c.wrappedValue = nil } }), presenting: c.wrappedValue) { x in
            Button(x.statut == "approved" ? "Suspendre" : "Refuser", role: .destructive) { adm?.faire({ await $0.poserStatut(x, "rejected") }, dire) }
            Button("Annuler", role: .cancel) {}
        } message: { x in
            if x.statut == "approved" {
                Text("Ce compte perd l’accès à la synchronisation" + (x.bibliotheques > 0 ? " et à \(x.bibliotheques > 1 ? "ses \(x.bibliotheques) bibliothèques partagées" : "sa bibliothèque partagée")" : "") + ". S’il est réapprouvé, il faudra le réinviter.")
            } else {
                Text("La personne ne pourra pas synchroniser. Vous pourrez la réapprouver.")
            }
        }
    }
}

private extension Administration {
    func faire(_ f: @escaping (Administration) async -> Issue, _ dire: @escaping (Issue) -> Void) {
        Task { dire(await f(self)) }
    }
}
