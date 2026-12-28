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
            if let a = adm, a.charge {
                contenu(a)
            } else {
                HStack(spacing: 10) { ProgressView(); Text("Chargement…") }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.Contrat.amb)
        .navigationTitle("Administration")
        .toolbar { Button("Actualiser", systemImage: "arrow.clockwise") { Task { await adm?.charger() } } }
        .refreshable { await adm?.charger() }
        .task {
            if adm == nil { adm = Administration(compte: compte) }
            await adm?.charger()
        }
        .alert(message ?? "", isPresented: Binding(get: { message != nil }, set: { if !$0 { message = nil } })) {
            Button("OK") { message = nil }
        }
        .confirmationDialog("Refuser le compte \(aRefuser?.email ?? "") ?", isPresented: Binding(get: { aRefuser != nil }, set: { if !$0 { aRefuser = nil } }),
                            titleVisibility: .visible) {
            Button("Refuser", role: .destructive) { if let c = aRefuser { agir { await $0.poserStatut(c, "rejected") } } }
        } message: {
            if let c = aRefuser, c.statut == "approved" {
                Text("Ce compte perd l’accès à la synchronisation et à ses \(c.bibliotheques) bibliothèque(s) partagée(s). S’il est réapprouvé, il faudra le réinviter.")
            }
        }
        .confirmationDialog("Supprimer définitivement le compte \(aSupprimer?.email ?? "") ?", isPresented: Binding(get: { aSupprimer != nil }, set: { if !$0 { aSupprimer = nil } }),
                            titleVisibility: .visible) {
            Button("Supprimer le compte", role: .destructive) { if let c = aSupprimer { agir { await $0.supprimer(c) } } }
        } message: { Text("La personne pourra recréer un compte avec cette adresse e-mail (nouvelle demande à valider).") }
        .confirmationDialog(validation == true ? "Valider chaque nouveau compte ?" : "Accepter les nouveaux comptes sans validation ?",
                            isPresented: Binding(get: { validation != nil }, set: { if !$0 { validation = nil } }), titleVisibility: .visible) {
            Button("Confirmer") { if let v = validation { agir { await $0.poserValidation(v) } } }
        } message: {
            Text(validation == true ? "Les comptes créés à partir de maintenant attendront votre approbation."
                                    : "Toute personne qui vérifie son adresse e-mail pourra synchroniser aussitôt.")
        }
    }

    private func agir(_ f: @escaping (Administration) async -> Administration.Issue) {
        guard let a = adm else { return }
        Task {
            switch await f(a) {
            case .fait(let m): message = m
            case .refus(let m): message = "⚠ " + m
            }
        }
    }

    @ViewBuilder private func contenu(_ a: Administration) -> some View {
        let file = a.aExaminer, dem = a.demandes ?? []
        Section {
            if file.isEmpty && dem.isEmpty {
                Label("Rien à traiter · aucune demande en attente", systemImage: "checkmark").foregroundStyle(Color.Contrat.ink2)
            }
            ForEach(file) { c in
                VStack(alignment: .leading, spacing: 6) {
                    Text("Demande de compte").font(.ui(Mesure.tMeta, .semibold)).foregroundStyle(Color.Contrat.ink2)
                    Text(c.email).font(.ui(Mesure.tItem, .semibold, relativeTo: .body))
                    HStack {
                        Button("Refuser") { aRefuser = c }.buttonStyle(.bordered)
                        Button("Approuver") { agir { await $0.poserStatut(c, "approved") } }.buttonStyle(.borderedProminent)
                    }
                }
            }
            ForEach(dem) { d in
                VStack(alignment: .leading, spacing: 6) {
                    Text("Demande de bibliothèque").font(.ui(Mesure.tMeta, .semibold)).foregroundStyle(Color.Contrat.ink2)
                    Text("« \(d.nom) »").font(.ui(Mesure.tItem, .semibold, relativeTo: .body))
                    Text(["par " + d.email, "\(d.invites) invité\(d.invites > 1 ? "s" : "")", BibliothequePartagee.Role(rawValue: d.role)?.mot ?? "Éditeur"].joined(separator: " · "))
                        .font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2)
                    HStack {
                        Button("Refuser") { agir { await $0.decider(d, creer: false) } }.buttonStyle(.bordered)
                        Button("Créer") { agir { await $0.decider(d, creer: true) } }.buttonStyle(.borderedProminent)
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
                LabeledContent("Aides · protocoles", value: "\(e.aides) · \(e.protocoles)")
                LabeledContent("Partages en cours", value: "\(e.partagesVivants)")
            } else {
                Text("État indisponible pour le moment.").foregroundStyle(Color.Contrat.ink2)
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
            ForEach([CompteAdmin.Categorie.aExaminer, .approuve, .administrateur, .refuse], id: \.self) { k in
                let l = tous.filter { $0.categorie(validationExigee: adm.validationExigee) == k }
                if !l.isEmpty {
                    Section(Self.titre(k)) {
                        ForEach(l) { c in rangee(c, k) }
                    }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.Contrat.amb)
        .searchable(text: $q, prompt: "Rechercher un e-mail")
        .navigationTitle("Comptes")
    }

    static func titre(_ k: CompteAdmin.Categorie) -> String {
        switch k { case .aExaminer: "À examiner"; case .approuve: "Approuvés"; case .administrateur: "Administrateurs"; case .refuse: "Refusés" }
    }

    private func rangee(_ c: CompteAdmin, _ k: CompteAdmin.Categorie) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(c.email).font(.ui(Mesure.tItem, .semibold, relativeTo: .body))
            Text(["\(c.bibliotheques) bibliothèque\(c.bibliotheques > 1 ? "s" : "")", c.peutCreer ? "peut créer" : ""].filter { !$0.isEmpty }.joined(separator: " · "))
                .font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2)
        }
        .swipeActions(edge: .trailing) {
            if k == .refuse {
                Button("Supprimer le compte", systemImage: "trash", role: .destructive) { aSupprimer = c }
            } else if k != .administrateur {
                Button("Refuser", systemImage: "xmark", role: .destructive) { aRefuser = c }
            }
        }
        .swipeActions(edge: .leading) {
            if k == .aExaminer || k == .refuse {
                Button("Approuver", systemImage: "checkmark") { agir { await $0.poserStatut(c, "approved") } }.tint(.accentColor)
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
            VStack(alignment: .leading, spacing: 2) {
                Text(l.nom.isEmpty ? "Bibliothèque partagée" : l.nom).font(.ui(Mesure.tItem, .semibold, relativeTo: .body))
                Text(["\(l.membres) membre\(l.membres > 1 ? "s" : "")", l.admins == 0 ? "△ sans administrateur" : "",
                      "\(l.aides) aide\(l.aides > 1 ? "s" : "")", "\(l.protocoles) protocole\(l.protocoles > 1 ? "s" : "")"]
                    .filter { !$0.isEmpty }.joined(separator: " · "))
                    .font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2)
                if !l.createur.isEmpty {
                    Text("créée par " + l.createur).font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.Contrat.amb)
        .overlay { if libs.isEmpty { ContentUnavailableView("Aucune bibliothèque partagée", systemImage: "books.vertical") } }
        .navigationTitle("Bibliothèques")
    }
}
