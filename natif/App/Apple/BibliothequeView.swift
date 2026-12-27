import SwiftUI
import AidesModele
import AidesBibliotheque

/// LA BIBLIOTHÈQUE : tout, rangé par catégorie. Le type et « À traiter » sont des filtres DITS
/// (jamais un filtre caché) ; le tri A → Z ou les plus récentes ; la sélection multiple pour
/// épingler, ranger, mettre en collection ou supprimer plusieurs éléments d'un coup (A170).
struct BibliothequeView: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @State private var filtre = Filtre()
    @State private var selection: Set<String> = []
    @State private var edition: EditMode = .inactive
    @State private var gererCategories = false
    @State private var aSupprimer = false
    @State private var nouvelleCollection = false
    @State private var nomCollection = ""

    var body: some View {
        @Bindable var b = bibliotheque
        NavigationStack {
            let cat = bibliotheque.catalogue
            let groupes = cat.parCategorie(cat.liste(filtre, tri: bibliotheque.tri))
            // La sélection n'est liée qu'en mode « Sélectionner » : liée en permanence, un toucher sélectionnait la
            // rangée au lieu d'ouvrir l'aide (constaté sur iPhone).
            List(selection: edition.isEditing ? $selection : nil) {
                if filtreActif {
                    Section {
                        Button("Retirer les filtres", systemImage: "line.3.horizontal.decrease.circle") { filtre = Filtre() }
                    } footer: { Text(filtreDit) }
                }
                ForEach(groupes, id: \.categorie?.id) { g in
                    Section {
                        ForEach(g.resultats) { r in
                            NavigationLink(value: r.id) { RangeeElement(element: r.element, montrerCategorie: false) }
                                .actionsElement([r.id])
                                .tag(r.id)
                        }
                    } header: {
                        HStack {
                            if let c = g.categorie { PastilleCategorie(categorie: c) } else { Text("Sans catégorie") }
                            Spacer()
                            Text("\(g.resultats.count)").monospacedDigit()
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.Contrat.amb)
            .overlay {
                if groupes.isEmpty {
                    ContentUnavailableView(filtreActif ? "Rien ne correspond aux filtres" : "La bibliothèque est vide",
                                           systemImage: "books.vertical",
                                           description: Text(filtreActif ? filtreDit : "Les aides et les protocoles que vous créez ou importez arrivent ici."))
                }
            }
            .navigationTitle("Bibliothèque")
            .navigationDestination(for: String.self) { DetailElement(id: $0) }
            #if !os(macOS)
            .environment(\.editMode, $edition)
            // En sélection, la barre d'onglets cède la place à la barre de sélection (comme Photos) : sur iPhone,
            // elle la recouvrait et la rendait inatteignable.
            .toolbar(edition.isEditing ? .hidden : .automatic, for: .tabBar)
            #endif
            .toolbar {
                ToolbarItem(placement: .primaryAction) { menuAffichage(b) }
                ToolbarItem(placement: Self.placementSelectionner) {
                    Button(edition.isEditing ? "OK" : "Sélectionner") {
                        withAnimation { edition = edition.isEditing ? .inactive : .active; selection = [] }
                    }
                }
                if edition.isEditing { barreSelection }
            }
            .sheet(isPresented: $gererCategories) { CategoriesView() }
            .modifier(ConfirmationSuppression(ids: Array(selection), presente: $aSupprimer) { selection = [] })
            .alert("Nouvelle collection", isPresented: $nouvelleCollection) {
                TextField("Nom", text: $nomCollection)
                Button("Annuler", role: .cancel) { nomCollection = "" }
                Button("Créer") { bibliotheque.creerCollection(nomCollection, ids: Array(selection)); nomCollection = ""; selection = [] }
            }
        }
    }

    private var filtreActif: Bool { filtre != Filtre() }

    /// Ce que les filtres cachent, en mots.
    private var filtreDit: String {
        var m: [String] = []
        switch filtre.type { case .aides: m.append("Aides seulement"); case .protocoles: m.append("Protocoles seulement"); case .tout: break }
        if filtre.aTraiter { m.append("À traiter : brouillons, à relire, à revérifier") }
        return m.joined(separator: " · ")
    }

    private func menuAffichage(_ b: Bibliotheque) -> some View {
        @Bindable var b = b
        return Menu("Affichage", systemImage: "line.3.horizontal.decrease.circle") {
            Picker("Type", selection: $filtre.type) {
                Text("Tout").tag(TypeMontre.tout)
                Text("Aides").tag(TypeMontre.aides)
                Text("Protocoles").tag(TypeMontre.protocoles)
            }
            Toggle("À traiter", systemImage: "exclamationmark.triangle", isOn: $filtre.aTraiter)
            Picker("Trier", selection: $b.tri) {
                Text("A → Z").tag(Tri.alphabetique)
                Text("Plus récentes").tag(Tri.recentes)
            }
            Divider()
            Button("Gérer les catégories…", systemImage: "tag") { gererCategories = true }
        }
    }

    #if os(macOS)
    static let placementSelection = ToolbarItemPlacement.automatic
    static let placementSelectionner = ToolbarItemPlacement.navigation
    #else
    static let placementSelection = ToolbarItemPlacement.bottomBar
    static let placementSelectionner = ToolbarItemPlacement.topBarLeading
    #endif

    @ToolbarContentBuilder private var barreSelection: some ToolbarContent {
        let ids = Array(selection)
        ToolbarItemGroup(placement: Self.placementSelection) {
            Menu("Ranger", systemImage: "tag") {
                ForEach(bibliotheque.catalogue.categories) { c in Button(c.nom) { bibliotheque.ranger(ids, dans: c.id); selection = [] } }
                Divider()
                Button("Sans catégorie") { bibliotheque.ranger(ids, dans: ""); selection = [] }
            }
            .disabled(ids.isEmpty)
            Spacer()
            Menu("Collection", systemImage: "folder") {
                ForEach(bibliotheque.collections) { c in Button(c.nom) { bibliotheque.basculer(ids, dans: c.id); selection = [] } }
                Divider()
                Button("Nouvelle collection…", systemImage: "plus") { nouvelleCollection = true }
            }
            .disabled(ids.isEmpty)
            Spacer()
            Text("\(ids.count) sélectionné\(ids.count > 1 ? "s" : "")").font(.ui(Mesure.tMeta, .medium, relativeTo: .footnote)).monospacedDigit()
            Spacer()
            Button("Supprimer", systemImage: "trash", role: .destructive) { aSupprimer = true }
                .disabled(ids.isEmpty)
        }
    }
}

#if os(macOS)
/// macOS n'a pas d'`EditMode` : la sélection multiple y est native (⌘-clic, ⇧-clic).
enum EditMode { case inactive, active; var isEditing: Bool { self == .active } }
#endif

/// « Gérer les catégories » : renommer, recolorer, ajouter, supprimer (les éléments d'une
/// catégorie supprimée passent « sans catégorie », rien n'est perdu).
struct CategoriesView: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(\.dismiss) private var fermer
    @State private var nouvelle = ""
    @State private var aSupprimer: Categorie?

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack {
                        TextField("Nouvelle catégorie", text: $nouvelle).onSubmit(ajouter)
                        Button("Ajouter", action: ajouter).disabled(nouvelle.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
                }
                Section {
                    ForEach(bibliotheque.catalogue.categories) { c in
                        RangeeCategorie(categorie: c)
                            .swipeActions { Button("Supprimer", systemImage: "trash", role: .destructive) { aSupprimer = c } }
                    }
                } footer: {
                    Text("Supprimer une catégorie ne supprime aucun élément : ils passent « Sans catégorie ».")
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.Contrat.amb)
            .navigationTitle("Catégories")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Terminé") { fermer() } } }
            .confirmationDialog("Supprimer « \(aSupprimer?.nom ?? "") » ?",
                                isPresented: Binding(get: { aSupprimer != nil }, set: { if !$0 { aSupprimer = nil } }),
                                titleVisibility: .visible) {
                Button("Supprimer la catégorie", role: .destructive) { if let c = aSupprimer { bibliotheque.supprimerCategorie(c.id) } }
            }
        }
    }

    private func ajouter() {
        if bibliotheque.creerCategorie(nouvelle) != nil { nouvelle = "" }
    }
}

struct RangeeCategorie: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    let categorie: Categorie
    @State private var nom = ""

    var body: some View {
        HStack {
            Menu {
                ForEach(Bibliotheque.palette, id: \.self) { h in
                    Button { bibliotheque.modifierCategorie(categorie.id, couleur: h) } label: {
                        Label(h == categorie.couleur ? "Teinte actuelle" : "Teinte", systemImage: h == categorie.couleur ? "checkmark.circle.fill" : "circle.fill")
                    }
                    .tint(Color(hex: h))
                }
            } label: {
                Circle().fill(Color(hex: categorie.couleur)).frame(width: 22, height: 22)
            }
            .accessibilityLabel("Teinte de la catégorie")
            TextField("Nom", text: $nom)
                .onSubmit { bibliotheque.modifierCategorie(categorie.id, nom: nom) }
                .onAppear { nom = categorie.nom }
        }
    }
}
