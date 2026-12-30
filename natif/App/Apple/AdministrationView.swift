import SwiftUI
import AidesCompte
import AidesBibliotheque

/// Moi › Administration, première passe (A2019) : ce qui attend une décision en tête (`admTodo`, les plus anciennes
/// d'abord), la règle des nouveaux comptes, puis les comptes, les bibliothèques et l'état du serveur. Visible pour
/// l'administrateur de l'instance seul ; le serveur le redit à chaque geste. Jamais pendant une session (Moi n'y est pas).
struct AdministrationView: View {
    @Environment(Compte.self) private var compte
    @State private var adm: Administration?
    @State private var message: String?
    @State private var aRefuser: CompteAdmin?
    @State private var aSupprimer: CompteAdmin?
    @State private var validation: Bool?

    var body: some View {
        List {
            Group {
            if let a = adm, a.charge {
                contenu(a)
            } else {
                HStack(spacing: 10) { ProgressView(); Text("Chargement…") }
            }
        }
            .rangeePWA()
        }
        .listePWA()
        .navigationTitle("Administration")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar { Button("Actualiser", systemImage: "arrow.clockwise") { Task { await adm?.charger() } } }
        .refreshable { await adm?.charger() }
        .task {
            if adm == nil { adm = Administration(compte: compte) }
            await adm?.charger()
        }
        .alert(message ?? "", isPresented: Binding(get: { message != nil }, set: { if !$0 { message = nil } })) {
            Button("OK") { message = nil }
        }
        .alert("Refuser le compte \(aRefuser?.email ?? "") ?", isPresented: Binding(get: { aRefuser != nil }, set: { if !$0 { aRefuser = nil } }), presenting: aRefuser) { c in
            Button("Refuser", role: .destructive) { agir { await $0.poserStatut(c, "rejected") } }
            Button("Annuler", role: .cancel) {}
        } message: { c in
            if c.statut == "approved" {
                Text("Ce compte perd l’accès à la synchronisation et à ses \(c.bibliotheques) bibliothèque\(c.bibliotheques > 1 ? "s" : "") partagée\(c.bibliotheques > 1 ? "s" : ""). S’il est réapprouvé, il faudra le réinviter.")
            }
        }
        .alert("Supprimer définitivement le compte \(aSupprimer?.email ?? "") ?", isPresented: Binding(get: { aSupprimer != nil }, set: { if !$0 { aSupprimer = nil } }), presenting: aSupprimer) { c in
            Button("Supprimer le compte", role: .destructive) { agir { await $0.supprimer(c) } }
            Button("Annuler", role: .cancel) {}
        } message: { _ in Text("La personne pourra recréer un compte avec cette adresse e-mail (nouvelle demande à valider).") }
        .alert(validation == true ? "Valider chaque nouveau compte ?" : "Accepter les nouveaux comptes sans validation ?",
                            isPresented: Binding(get: { validation != nil }, set: { if !$0 { validation = nil } }), presenting: validation) { v in
            Button("Confirmer") { agir { await $0.poserValidation(v) } }
            Button("Annuler", role: .cancel) {}
        } message: { v in
            Text(v ? "Les comptes créés à partir de maintenant attendront votre approbation."
                                    : "Toute personne qui vérifie son adresse e-mail pourra synchroniser aussitôt.")
        }
    }

    private func agir(_ f: @escaping (Administration) async -> Administration.Issue) {
        guard let a = adm else { return }
        Task {
            switch await f(a) {
            case .fait(let m): message = m
            case .refus(let m): message = "⚠\u{FE0E} " + m
            }
        }
    }

    @ViewBuilder private func contenu(_ a: Administration) -> some View {
        let file = a.aExaminer, dem = a.demandes ?? []
        Section {
            if file.isEmpty && dem.isEmpty {
                Label("Rien à traiter\u{00A0}· aucune demande en attente", systemImage: "checkmark").foregroundStyle(Color.Contrat.ink2)
            }
            ForEach(file) { c in
                VStack(alignment: .leading, spacing: 6) {
                    Text("Demande de compte").font(.ui(Mesure.tMeta, .semibold)).foregroundStyle(Color.Contrat.ink2)
                    Text(c.email).font(.ui(Mesure.tItem, .semibold, relativeTo: .body))
                    HStack {
                        Button("Refuser") { aRefuser = c }.buttonStyle(.pwaContour).controlSize(.small)
                        Button("Approuver") { agir { await $0.poserStatut(c, "approved") } }.buttonStyle(.pwaPlein).controlSize(.small)
                    }
                }
            }
            ForEach(dem) { d in
                VStack(alignment: .leading, spacing: 6) {
                    Text("Demande de bibliothèque").font(.ui(Mesure.tMeta, .semibold)).foregroundStyle(Color.Contrat.ink2)
                    Text("« \(d.nom) »").font(.ui(Mesure.tItem, .semibold, relativeTo: .body))
                    Text(["par " + d.email, "\(d.invites) invité\(d.invites > 1 ? "s" : "")", BibliothequePartagee.Role(rawValue: d.role)?.mot ?? "Éditeur"].joined(separator: "\u{00A0}· "))
                        .font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2)
                    HStack {
                        Button("Refuser") { agir { await $0.decider(d, creer: false) } }.buttonStyle(.pwaContour).controlSize(.small)
                        Button("Créer") { agir { await $0.decider(d, creer: true) } }.buttonStyle(.pwaPlein).controlSize(.small)
                    }
                }
            }
        } header: {
            Text("À traiter")
        } footer: {
            if let t = a.miseAJour { Text("Mise à jour à \(t.formatted(date: .omitted, time: .shortened))") }
        }
        Section("Règles") {
            Toggle("Valider chaque nouveau compte", isOn: Binding(get: { a.validationExigee }, set: { validation = $0 }))
            NavigationLink { CreationAdminView(adm: a) } label: {
                LabeledContent("Création de bibliothèques", value: a.modeCreation?.nom.lowercased() ?? "indisponible")
            }
            NavigationLink { QuotasAdminView(adm: a) } label: {
                LabeledContent("Quotas et corbeille", value: a.quotas.map {
                    "\($0[.aides].formatted()) aides" + (a.corbeille.map { "\u{00A0}· corbeille \($0) j" } ?? "")
                } ?? "indisponible")
            }
        }
        Section {
            NavigationLink { ComptesAdminView(adm: a, aRefuser: $aRefuser, aSupprimer: $aSupprimer, agir: agir) } label: {
                LabeledContent("Comptes", value: a.comptes.map { "\($0.count)" } ?? "indisponible")
            }
            NavigationLink { BibliothequesAdminView(libs: a.bibliotheques ?? []) } label: {
                LabeledContent("Bibliothèques", value: a.bibliotheques.map { "\($0.count)" } ?? "indisponible")
            }
        }
        Section("Stockage") {
            if let e = a.etat {
                let o = { (n: Int) in ByteCountFormatter.string(fromByteCount: Int64(n), countStyle: .file) }
                LabeledContent("Données (aides, sessions)", value: o(e.donnees))
                LabeledContent("Documents PDF", value: o(e.pdf))
                LabeledContent("Images", value: o(e.images))
                LabeledContent("Vidéos", value: o(e.videos))
                LabeledContent("Total", value: o(e.total))
                LabeledContent("Aides\u{00A0}· protocoles", value: "\(e.aides)\u{00A0}· \(e.protocoles)")
                LabeledContent("Partages en cours", value: "\(e.partagesVivants)")
            } else {
                Text("État indisponible pour le moment.").foregroundStyle(Color.Contrat.ink2)
            }
            NavigationLink { OrphelinsAdminView(adm: a) } label: {
                LabeledContent("Fichiers sans élément", value: a.orphelins.map { "\($0.count)" } ?? "indisponible")
            }
        }
    }
}

private struct ComptesAdminView: View {
    let adm: Administration
    @Binding var aRefuser: CompteAdmin?
    @Binding var aSupprimer: CompteAdmin?
    let agir: (@escaping (Administration) async -> Administration.Issue) -> Void
    @State private var q = ""

    var body: some View {
        let tous = (adm.comptes ?? []).filter { q.isEmpty || $0.email.localizedCaseInsensitiveContains(q) }
        List {
            Group {
            ForEach([CompteAdmin.Categorie.aExaminer, .approuve, .administrateur, .refuse], id: \.self) { k in
                let l = tous.filter { $0.categorie(validationExigee: adm.validationExigee) == k }
                if !l.isEmpty {
                    Section(Self.titre(k)) {
                        ForEach(l) { c in rangee(c, k) }
                    }
                }
            }
        }
            .rangeePWA()
        }
        .listePWA()
        .searchable(text: $q, prompt: "Rechercher un e-mail")
        .navigationTitle("Comptes")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }

    static func titre(_ k: CompteAdmin.Categorie) -> String {
        switch k { case .aExaminer: "À examiner"; case .approuve: "Approuvés"; case .administrateur: "Administrateurs"; case .refuse: "Refusés" }
    }

    private func rangee(_ c: CompteAdmin, _ k: CompteAdmin.Categorie) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(c.email).font(.ui(Mesure.tItem, .semibold, relativeTo: .body))
            Text(["\(c.bibliotheques) bibliothèque\(c.bibliotheques > 1 ? "s" : "")", c.peutCreer ? "peut créer" : ""].filter { !$0.isEmpty }.joined(separator: "\u{00A0}· "))
                .font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2)
        }
        .swipeActions(edge: .trailing) {
            if k == .refuse {
                Button("Supprimer le compte", systemImage: "trash") { aSupprimer = c }.tint(Color.Contrat.crit)
            } else if k != .administrateur {
                Button("Refuser", systemImage: "xmark") { aRefuser = c }.tint(Color.Contrat.crit)
            }
        }
        .swipeActions(edge: .leading) {
            if k == .aExaminer || k == .refuse {
                Button("Approuver", systemImage: "checkmark") { agir { await $0.poserStatut(c, "approved") } }.tint(Color.Contrat.act)
            }
        }
        .contextMenu {
            if k != .administrateur && k != .refuse {
                Button(c.peutCreer ? "Retirer le droit de créer" : "Peut créer des bibliothèques", systemImage: "books.vertical") {
                    agir { await $0.poserCreateur(c, !c.peutCreer) }
                }
            }
        }
    }
}

private struct BibliothequesAdminView: View {
    let libs: [BibliothequeAdmin]

    var body: some View {
        List(libs) { l in
            Group {
            VStack(alignment: .leading, spacing: 2) {
                Text(l.nom.isEmpty ? "Bibliothèque partagée" : l.nom).font(.ui(Mesure.tItem, .semibold, relativeTo: .body))
                Text(["\(l.membres) membre\(l.membres > 1 ? "s" : "")", l.admins == 0 ? "△ sans administrateur" : "",
                      "\(l.aides) aide\(l.aides > 1 ? "s" : "")", "\(l.protocoles) protocole\(l.protocoles > 1 ? "s" : "")"]
                    .filter { !$0.isEmpty }.joined(separator: "\u{00A0}· "))
                    .font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2)
                if !l.createur.isEmpty {
                    Text("créée par " + l.createur).font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2)
                }
            }
        }
            .rangeePWA()
        }
        .listePWA()
        .overlay { if libs.isEmpty { CarteVide(titre: "Aucune bibliothèque partagée").carteVidePosee() } }
        .navigationTitle("Bibliothèques")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }
}


/// Règles › Création de bibliothèques (`LIB_MODES`) : un choix, confirmé avant d'être appliqué.
private struct CreationAdminView: View {
    let adm: Administration
    @State private var issue: String?
    @State private var demande: ModeCreation?

    var body: some View {
        List {
            Group {
            if adm.modeCreation == nil {
                Text("Ce réglage n’est pas disponible : le serveur est d’une version antérieure, ou il ne répond pas.")
                    .foregroundStyle(Color.Contrat.ink2)
            }
            Section {
                ForEach(ModeCreation.allCases, id: \.self) { m in
                    Button { if m != adm.modeCreation { demande = m } } label: {
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: m == adm.modeCreation ? "largecircle.fill.circle" : "circle")
                                .foregroundStyle(m == adm.modeCreation ? Color.Contrat.act : Color.Contrat.ink3)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(m.nom).font(.ui(Mesure.tItem, .semibold, relativeTo: .body)).foregroundStyle(Color.Contrat.ink)
                                Text(m.description).font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2)
                            }
                        }
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .disabled(adm.modeCreation == nil)
                    .accessibilityAddTraits(m == adm.modeCreation ? .isSelected : [])
                }
            } footer: {
                Text("« Personnes autorisées » : le droit se donne compte par compte, dans Comptes (maintenir la rangée).")
            }
        }
            .rangeePWA()
        }
        .listePWA()
        .navigationTitle("Création de bibliothèques")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .issueAdmin($issue)
        .alert("Passer à « \(demande?.nom ?? "") » ?", isPresented: Binding(get: { demande != nil }, set: { if !$0 { demande = nil } }), presenting: demande) { m in
            Button("Confirmer") { adm.faire({ await $0.poserModeCreation(m) }) { issue = $0 } }
            Button("Annuler", role: .cancel) {}
        } message: { m in Text("Appliqué tout de suite : " + m.effet) }
    }
}

/// Règles › Quotas et corbeille (A688, A1170) : une rangée par limite, l'usage de l'espace le plus rempli, la saisie
/// demande et « Confirmer » applique. Raccourcir la corbeille est le seul sens qui efface : la question le dit.
private struct QuotasAdminView: View {
    let adm: Administration
    @State private var issue: String?
    @State private var saisies: [Quotas.Cle: String] = [:]
    @State private var jours = ""
    @State private var demande: Demande?

    enum Demande: Identifiable {
        case quota(Quotas.Cle, Int), corbeille(Int)
        var id: String { switch self { case .quota(let k, let v): "\(k.rawValue)\(v)"; case .corbeille(let j): "t\(j)" } }
    }

    var body: some View {
        List {
            Group {
            if let q = adm.quotas {
                Section {
                    ForEach(Quotas.Cle.allCases, id: \.self) { k in rangee(k, q) }
                } header: { Text("Quotas") } footer: {
                    Text("Le serveur les applique : au-delà, plus aucun ajout dans l’espace concerné, rien n’est effacé. De \(Quotas.min.formatted()) à \(Quotas.max.formatted()).")
                }
            } else {
                Text("Les quotas ne sont pas disponibles : le serveur est d’une version antérieure, ou il ne répond pas.")
                    .foregroundStyle(Color.Contrat.ink2)
            }
            if let c = adm.corbeille {
                Section {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Durée de la corbeille").font(.ui(Mesure.tItem, .semibold, relativeTo: .body))
                            Text("en jours\u{00A0}· défaut \(DureeCorbeille.defaut)").font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2)
                        }
                        Spacer()
                        TextField("\(c)", text: $jours)
                            .multilineTextAlignment(.trailing).frame(maxWidth: 90)
                            #if os(iOS)
                            .keyboardType(.numberPad)
                            #endif
                            .accessibilityLabel("Durée de la corbeille, en jours")
                            .onSubmit { valider(jours: c) }
                    }
                } header: { Text("Corbeille") } footer: {
                    Text("Une aide ou un protocole supprimé reste dans la corbeille de ceux qui peuvent le modifier, puis il est effacé pour de bon, sur les appareils et sur le serveur. La durée vaut pour tous.")
                }
            }
        }
            .rangeePWA()
        }
        .listePWA()
        .navigationTitle("Quotas et corbeille")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .issueAdmin($issue)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Appliquer") { appliquer() }.disabled(!aChange)
            }
        }
        .alert(titre, isPresented: Binding(get: { demande != nil }, set: { if !$0 { demande = nil } }), presenting: demande) { d in
            Button("Confirmer") {
                switch d {
                case .quota(let k, let v): adm.faire({ await $0.poserQuota(k, v) }) { issue = $0 }; saisies[k] = nil
                case .corbeille(let j): adm.faire({ await $0.poserCorbeille(j) }) { issue = $0 }; jours = ""
                }
            }
            Button("Annuler", role: .cancel) {}
        } message: { _ in Text(message) }
    }

    private var aChange: Bool { saisies.values.contains { !$0.isEmpty } || !jours.isEmpty }

    private func rangee(_ k: Quotas.Cle, _ q: Quotas) -> some View {
        let l = Quotas.libelle(k), u = adm.usage?[k]
        return HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(l.nom).font(.ui(Mesure.tItem, .semibold, relativeTo: .body))
                Text((u.map { "le plus rempli : \($0.formatted())\u{00A0}· " } ?? "") + "défaut \(Quotas.defauts[k]!.formatted())\u{00A0}· " + l.portee)
                    .font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2)
                if let u, q[k] < u {
                    Text("△ En dessous de l’usage actuel : plus aucun ajout. Rien n’est effacé.")
                        .font(.ui(Mesure.tMeta, .semibold)).foregroundStyle(Color.Contrat.warn)
                }
            }
            Spacer()
            TextField(q[k].formatted(), text: Binding(get: { saisies[k] ?? "" }, set: { saisies[k] = $0 }))
                .multilineTextAlignment(.trailing).frame(maxWidth: 110)
                #if os(iOS)
                .keyboardType(.numberPad)
                #endif
                .accessibilityLabel(l.nom + ", limite " + l.portee)
                .onSubmit { valider(k, q) }
        }
    }

    private func entier(_ t: String) -> Int? { Int(t.filter(\.isNumber)) }

    private func valider(_ k: Quotas.Cle, _ q: Quotas) {
        guard let v = entier(saisies[k] ?? ""), let n = Quotas.borne(Double(v)), n != q[k] else { saisies[k] = nil; return }
        demande = .quota(k, n)
    }
    private func valider(jours c: Int) {
        guard let j = entier(jours), (DureeCorbeille.min...DureeCorbeille.max).contains(j), j != c else { jours = ""; return }
        demande = .corbeille(j)
    }
    private func appliquer() {
        if let q = adm.quotas, let k = Quotas.Cle.allCases.first(where: { !(saisies[$0] ?? "").isEmpty }) { valider(k, q); return }
        if let c = adm.corbeille, !jours.isEmpty { valider(jours: c) }
    }

    private var titre: String {
        switch demande {
        case .quota(let k, _)?: "Changer « \(Quotas.libelle(k).nom) » ?"
        case .corbeille?: "Changer la durée de la corbeille ?"
        case nil: ""
        }
    }
    private var message: String {
        switch demande {
        case .quota(let k, let v)?:
            let avant = adm.quotas?[k] ?? 0, u = adm.usage?[k]
            return "La limite passe de \(avant.formatted()) à \(v.formatted()) \(Quotas.libelle(k).portee). Appliqué tout de suite, pour tous."
                + (u.map { v < $0 ? " C’est en dessous de l’usage actuel (\($0.formatted())) : plus aucun ajout dans cet espace, rien n’est effacé." : "" } ?? "")
        case .corbeille(let j)?:
            let c = adm.corbeille ?? DureeCorbeille.defaut
            return "La corbeille passe de \(c) à \(j) jours, pour tous. " + (j < c
                ? "Ce qui a été supprimé depuis plus de \(j) jours sera effacé pour de bon dès la prochaine synchronisation, sans retour possible."
                : "Ce qui est déjà dans la corbeille y reste plus longtemps ; ce qui en est déjà sorti ne revient pas.")
        case nil: return ""
        }
    }
}

/// Stockage › Fichiers sans élément (A771) : ceux du serveur qu'aucune aide ni aucun protocole ne cite plus. Un fichier
/// de moins de 7 jours se montre mais ne se supprime pas encore ; le serveur revérifie chacun au moment de supprimer.
private struct OrphelinsAdminView: View {
    @Environment(Compte.self) private var compte
    let adm: Administration
    @State private var issue: String?
    @State private var aSupprimer: [FichierOrphelin] = []

    var body: some View {
        let L = adm.orphelins ?? []
        let mur = L.filter { $0.mur() }
        let o = { (n: Int) in ByteCountFormatter.string(fromByteCount: Int64(n), countStyle: .file) }
        List {
            Group {
            Section {
                Text("Un fichier est « sans élément » quand plus aucune aide ni aucun protocole ne le cite, ni dans ses pièces ni dans son texte. Le supprimer libère de la place ; rien d’autre ne change. Un fichier de moins de 7 jours ne se supprime pas encore : un appareil peut être en train d’envoyer l’élément qui le cite.")
                    .font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2)
            }
            if adm.orphelins == nil {
                Text("La liste n’est pas disponible : le serveur est d’une version antérieure, ou il ne répond pas.").foregroundStyle(Color.Contrat.ink2)
            } else if L.isEmpty {
                Label("Aucun fichier sans élément : chaque fichier du serveur sert à une aide ou à un protocole.", systemImage: "checkmark")
                    .foregroundStyle(Color.Contrat.ink2)
            } else {
                Section {
                    ForEach(L) { f in
                        let d = f.dit(bibliotheques: adm.bibliotheques ?? [], comptes: adm.comptes ?? [], moi: compte.session?.utilisateur)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(d.nature).font(.ui(Mesure.tMeta, .semibold)).foregroundStyle(Color.Contrat.ink2)
                            Text(d.ou).font(.ui(Mesure.tItem, .semibold, relativeTo: .body))
                            Text([o(f.taille), f.depose.map { "déposé le " + $0.formatted(date: .abbreviated, time: .omitted) } ?? "",
                                  f.mur() ? "" : "récent : supprimable après 7 jours"].filter { !$0.isEmpty }.joined(separator: "\u{00A0}· "))
                                .font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2)
                        }
                        .swipeActions(edge: .trailing) {
                            if f.mur() { Button("Supprimer", systemImage: "trash") { aSupprimer = [f] }.tint(Color.Contrat.crit) }
                        }
                    }
                } header: {
                    Text("\(L.count) fichier\(L.count > 1 ? "s" : "")" + (mur.isEmpty ? "" : "\u{00A0}· \(mur.count) de plus de 7 jours, \(o(mur.reduce(0) { $0 + $1.taille }))"))
                }
            }
        }
            .rangeePWA()
        }
        .listePWA()
        .navigationTitle("Fichiers sans élément")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .issueAdmin($issue)
        .toolbar {
            if !mur.isEmpty {
                Button("Tout supprimer", role: .destructive) { aSupprimer = mur }
            }
        }
        .alert(aSupprimer.count == 1 ? "Supprimer ce fichier du serveur ?" : "Supprimer ces \(aSupprimer.count) fichiers du serveur ?",
               isPresented: Binding(get: { !aSupprimer.isEmpty }, set: { if !$0 { aSupprimer = [] } }),
               presenting: aSupprimer.isEmpty ? nil : aSupprimer) { L in
            Button("Supprimer", role: .destructive) {
                let c = L.map(\.chemin)
                adm.faire({ await $0.supprimerOrphelins(c) }) { issue = $0 }
            }
            Button("Annuler", role: .cancel) {}
        } message: { L in
            Text("\(o(L.reduce(0) { $0 + $1.taille })). Aucune aide ni aucun protocole ne " + (L.count == 1 ? "le" : "les") + " cite. La suppression est définitive.")
        }
    }
}

extension View {
    /// Le résultat d'un geste d'administration, dit dans la page où il a été fait (une page poussée ne voit pas
    /// l'alerte de la liste qui l'a ouverte).
    func issueAdmin(_ m: Binding<String?>) -> some View {
        alert(m.wrappedValue ?? "", isPresented: Binding(get: { m.wrappedValue != nil }, set: { if !$0 { m.wrappedValue = nil } })) {
            Button("OK") { m.wrappedValue = nil }
        }
    }
}

extension Administration {
    func faire(_ f: @escaping (Administration) async -> Issue, _ dire: @escaping (String) -> Void) {
        Task {
            switch await f(self) {
            case .fait(let m): dire(m)
            case .refus(let m): dire("⚠\u{FE0E} " + m)
            }
        }
    }
}
