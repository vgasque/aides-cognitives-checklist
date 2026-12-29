import SwiftUI
import AidesModele
import AidesBibliotheque

/// LA BIBLIOTHÈQUE (A1009, A1072, A1147), au dessin de la PWA : le grand titre et son compte, la recherche, les puces
/// de filtre (« À traiter », le tri, le type, la catégorie — un filtre est toujours DIT), la liste en une carte, puis
/// « Gérer les catégories » et « Collections ». « Sélectionner » range, met en collection ou supprime plusieurs
/// éléments d'un coup (A170). « ＋ Créer » ouvre l'éditeur, la catégorie filtrée déjà posée (A725).
struct BibliothequeView: View {
    @Environment(\.dynamicTypeSize) private var tailleTexte
    @Environment(Bibliotheque.self) private var bibliotheque
    @State private var filtre = Filtre()
    @State private var requete = ""
    @State private var selection: Set<String> = []
    @State private var exporter = false
    @State private var enSelection = false
    @State private var gererCategories = false
    @State private var aSupprimer = false
    @State private var nouvelleCollection = false
    @State private var nomCollection = ""
    @State private var refus: String?
    @State private var neuve: Aide?
    @Environment(Aiguillage.self) private var aig: Aiguillage?

    var body: some View {
        @Bindable var b = bibliotheque
        NavigationStack {
            let cat = bibliotheque.catalogue
            let res = cat.liste(filtre, tri: bibliotheque.tri, requete: requete)
            let total = cat.visibles.count
            let aRelire = cat.visibles.filter { Revision.aTraiter($0.commun) }.count
            ScrollView {
                VStack(alignment: .leading, spacing: Mesure.gapGroupe) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Bibliothèque").font(.ui(34, .heavy, relativeTo: .largeTitle)).tracking(-0.68)
                            .foregroundStyle(Color.Contrat.ink)
                        Text("\(total) élément\(total > 1 ? "s" : "")" + (aRelire > 0 ? " · \(aRelire) à traiter" : ""))
                            .font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2)
                    }
                    VStack(alignment: .leading, spacing: 12) {
                        ChampRecherche(texte: $requete)
                        puces(b, aRelire: aRelire)
                    }
                    if res.isEmpty {
                        vide(total: total)
                    } else {
                        VStack(spacing: 0) {
                            ForEach(Array(res.enumerated()), id: \.element.id) { i, r in
                                if i > 0 { FiletRangee(retrait: Mesure.cardPad + (enSelection ? 44 : 20)) }
                                rangee(r)
                            }
                        }
                        .carte()
                    }
                    if !enSelection {
                        VStack(spacing: 12) {
                            Button { gererCategories = true } label: { RangeeListe(titre: "Gérer les catégories", icone: "tag") }
                                .buttonStyle(.plain).carte()
                            NavigationLink { CollectionsView() } label: {
                                RangeeListe(titre: "Collections", icone: "bookmark",
                                            valeur: bibliotheque.collections.isEmpty ? "" : "\(bibliotheque.collections.count)")
                            }
                            .buttonStyle(.plain).carte()
                        }
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)
                .padding(.bottom, enSelection ? 96 : 24)
                .frame(maxWidth: 820)
                .frame(maxWidth: .infinity)
            }
            .background(Color.Contrat.amb)
            .safeAreaInset(edge: .top, spacing: 0) {
                HStack {
                    Spacer()
                    if !enSelection {
                        BoutonCreer { neuve = .neuve(categorie: filtre.categorie.flatMap { $0.isEmpty ? nil : $0 }) }
                    }
                    Button { withAnimation(.snappy) { enSelection.toggle(); selection = [] } } label: {
                        Text(enSelection ? "OK" : "Sélectionner").lineLimit(1)
                    }
                    .buttonStyle(.pwaContour)
                }
                .padding(.horizontal, 18).padding(.top, 4)
                .background(Color.Contrat.amb)
            }
            .safeAreaInset(edge: .bottom, spacing: 0) { if enSelection { barreSelection } }
            .navigationDestination(for: String.self) { DetailElement(id: $0) }
            // `#collection=<id>` : la liste arrive filtrée sur la collection.
            .onChange(of: aig?.collection, initial: true) { _, c in
                if let c { filtre = Filtre(collection: c); requete = ""; aig?.collection = nil }
            }
            #if os(iOS)
            .toolbar(.hidden, for: .navigationBar)
            // En sélection, la barre d'onglets cède la place à la barre de sélection (comme Photos) : sur iPhone,
            // elle la recouvrait et la rendait inatteignable.
            .toolbar(enSelection ? .hidden : .automatic, for: .tabBar)
            #endif
            .sheet(isPresented: $gererCategories) { CategoriesView().couvreLaFenetre() }
            .modifier(PresenterEditeur(aide: $neuve))
            .modifier(ConfirmationSuppression(ids: Array(selection), presente: $aSupprimer) { selection = [] })
            // A392 : l’export d’une sélection (aides et protocoles cochés).
            .modifier(ExportAides(ids: Array(selection), base: "aides-cognitives", presente: $exporter))
            .alert("Nouvelle collection", isPresented: $nouvelleCollection) {
                TextField("Nom", text: $nomCollection)
                Button("Annuler", role: .cancel) { nomCollection = "" }
                Button("Créer") { bibliotheque.creerCollection(nomCollection, ids: Array(selection)); nomCollection = ""; selection = [] }
            }
            .alert("Accès direct", isPresented: Binding(get: { refus != nil }, set: { if !$0 { refus = nil } })) {
                Button("OK", role: .cancel) {}
            } message: { Text(refus ?? "") }
        }
    }

    private var filtreActif: Bool { filtre != Filtre() || !requete.trimmingCharacters(in: .whitespaces).isEmpty }

    /// Les puces de filtre de la PWA (`.ctg-f`, 32 pt, 13,5/600, pilule) : choisie, elle est PLEINE (A1469).
    private func puces(_ b: Bibliotheque, aRelire: Int) -> some View {
        @Bindable var b = b
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                Button { filtre.aTraiter.toggle() } label: {
                    HStack(spacing: 6) {
                        Text("À traiter")
                        Text("\(aRelire)").monospacedDigit().opacity(0.8)
                    }
                    .modifier(Puce(on: filtre.aTraiter))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(filtre.aTraiter ? .isSelected : [])
                Menu {
                    Picker("Trier", selection: $b.tri) {
                        Text("A → Z").tag(Tri.alphabetique)
                        Text("Plus récentes").tag(Tri.recentes)
                    }
                } label: { puceMenu(b.tri == .alphabetique ? "A → Z" : "Plus récentes", on: false) }
                Menu {
                    Picker("Type", selection: $filtre.type) {
                        Text("Aides et protocoles").tag(TypeMontre.tout)
                        Text("Aides").tag(TypeMontre.aides)
                        Text("Protocoles").tag(TypeMontre.protocoles)
                    }
                } label: {
                    puceMenu(filtre.type == .aides ? "Aides" : filtre.type == .protocoles ? "Protocoles" : "Aides et protocoles",
                             on: filtre.type != .tout)
                }
                Menu {
                    Picker("Catégorie", selection: $filtre.categorie) {
                        Text("Toutes les catégories").tag(String?.none)
                        ForEach(bibliotheque.catalogue.categories) { c in Text(c.nom).tag(String?.some(c.id)) }
                        Text("Sans catégorie").tag(String?.some(""))
                    }
                } label: {
                    puceMenu(filtre.categorie.map { $0.isEmpty ? "Sans catégorie" : (bibliotheque.categorie($0)?.nom ?? "Catégorie") } ?? "Catégorie",
                             on: filtre.categorie != nil)
                }
            }
            .padding(.vertical, 1)
        }
        .scrollClipDisabled()
    }

    private func puceMenu(_ t: String, on: Bool) -> some View {
        HStack(spacing: 4) {
            Text(t)
            Image(systemName: "chevron.down").font(.system(size: 10, weight: .bold))
        }
        .modifier(Puce(on: on))
    }

    /// `dirRowHtml` : la pastille de catégorie, le titre, la ligne d'information (catégorie · discriminant · état), l'étoile.
    private func rangee(_ r: Resultat) -> some View {
        let e = r.element
        let c = e.commun
        let choisi = selection.contains(r.id)
        return HStack(spacing: 12) {
            if enSelection {
                Image(systemName: choisi ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 22)).foregroundStyle(choisi ? Color.Contrat.act : Color.Contrat.ctlLine)
                    .frame(width: 32).accessibilityHidden(true)
            }
            Circle().fill(bibliotheque.categorie(c.categorie).map { Color(hex: $0.couleur) } ?? .clear)
                .frame(width: 8, height: 8).accessibilityHidden(true)
            Group {
                if enSelection {
                    Button { if choisi { selection.remove(r.id) } else { selection.insert(r.id) } } label: { texteRangee(r) }
                        .accessibilityAddTraits(choisi ? .isSelected : [])
                } else {
                    NavigationLink(value: r.id) { texteRangee(r) }.glissable(r.id)
                }
            }
            .buttonStyle(.plain)
            if !enSelection {
                let epingle = bibliotheque.estEpingle(r.id)
                Button { refus = bibliotheque.basculerEpingle(r.id) } label: {
                    Image(systemName: epingle ? "star.fill" : "star").font(.system(size: 16, weight: .medium))
                        .foregroundStyle(epingle ? Color.Contrat.act : Color.Contrat.ink2)
                        .frame(width: 44, height: 44).contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(epingle ? "Retirer de l’accès direct" : "Épingler en accès direct")
            }
        }
        .padding(.leading, Mesure.cardPad)
        .padding(.trailing, enSelection ? Mesure.cardPad : 4)
        .frame(minHeight: Mesure.rowH)
        .actionsElement([r.id])
    }

    private func texteRangee(_ r: Resultat) -> some View {
        let e = r.element
        let c = e.commun
        var info: [String] = []
        if let cat = bibliotheque.categorie(c.categorie) { info.append(cat.nom) }
        if !c.discriminant.isEmpty { info.append(c.discriminant) }
        if !e.estAide { info.append("protocole") }
        // `Etat` ne dit rien d'un élément validé, à jour et sans session : alors pas de « · » qui pend.
        let sansEtat: Bool = {
            if case .aide(let a) = e, bibliotheque.session(pour: a) != nil { return false }
            return c.statut == .validee && !Revision.aReverifier(valideLe: c.valideLe, tousLes: c.revoirTousLes)
        }()
        return VStack(alignment: .leading, spacing: 2) {
            Text(e.titre.isEmpty ? "Sans titre" : e.titre)
                .font(.ui(Mesure.tItem, .semibold, relativeTo: .body)).foregroundStyle(Color.Contrat.ink)
                // En taille d'accessibilité, le titre entier : tronqué, une copie ne se distinguait plus de l'original.
                .lineLimit(tailleTexte.isAccessibilitySize ? nil : 2).multilineTextAlignment(.leading)
                .motsEntiers(e.titre, .ui(Mesure.tItem, .semibold, relativeTo: .body))
            // L'état ne se coupe jamais au milieu du mot : s'il ne tient pas au bout de la ligne, il passe dessous.
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 0) {
                    Text(info.joined(separator: " · ") + (info.isEmpty || sansEtat ? "" : " · ")).lineLimit(1)
                    if !sansEtat { Etat(element: e).fixedSize() }
                }
                VStack(alignment: .leading, spacing: 2) {
                    if !info.isEmpty { Text(info.joined(separator: " · ")) }
                    if !sansEtat { Etat(element: e).fixedSize() }
                }
            }
            .font(.ui(Mesure.tMeta, .medium, relativeTo: .caption)).foregroundStyle(Color.Contrat.ink2)
            if let x = r.extrait {
                Text(RangeeElement.attribue(x)).font(.ui(Mesure.tMeta, .medium, relativeTo: .caption))
                    .foregroundStyle(Color.Contrat.ink2).lineLimit(2)
            }
        }
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(.rect)
    }

    /// Deux états vides séparés (A1107, A1149) : rien ne correspond, ou la bibliothèque est vide.
    private func vide(total: Int) -> some View {
        VStack(spacing: 6) {
            Text(total == 0 ? "La bibliothèque est vide" : "Rien ne correspond")
                .font(.ui(Mesure.tItem, .bold)).foregroundStyle(Color.Contrat.ink)
            Text(total == 0 ? "Les aides et les protocoles que vous créez ou importez arrivent ici." : "Aucun élément ne passe les filtres choisis.")
                .font(.ui(Mesure.tBody, .medium)).foregroundStyle(Color.Contrat.ink2).multilineTextAlignment(.center)
            if filtreActif {
                Button("Retirer les filtres") { filtre = Filtre(); requete = "" }.buttonStyle(.pwaContour).padding(.top, 6)
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .background(Color.Contrat.work.opacity(0.5), in: .rect(cornerRadius: Mesure.cardR))
        .overlay(RoundedRectangle(cornerRadius: Mesure.cardR).strokeBorder(Color.Contrat.ctlLine, style: StrokeStyle(lineWidth: 1, dash: [4, 4])))
    }

    /// La barre de sélection, en bas (A540, A619) : Ranger, Collection, le compte, Supprimer.
    @ViewBuilder private func menuRanger(_ ids: [String]) -> some View {
        ForEach(bibliotheque.catalogue.categories) { c in Button(c.nom) { bibliotheque.ranger(ids, dans: c.id); selection = [] } }
        Divider()
        Button("Sans catégorie") { bibliotheque.ranger(ids, dans: ""); selection = [] }
    }

    @ViewBuilder private func menuCollection(_ ids: [String]) -> some View {
        ForEach(bibliotheque.collections) { c in Button(c.nom) { bibliotheque.basculer(ids, dans: c.id); selection = [] } }
        Divider()
        Button("Nouvelle collection…", systemImage: "plus") { nouvelleCollection = true }
    }

    /// `selBarHtml` : le compte est le SEUL élément élastique de la ligne, aucun libellé ne se coupe. Quand même les deux
    /// actes directs ne tiennent pas (petit écran, grand texte), tout passe derrière « Actions ▾ », comme la PWA (A476, A599).
    private var barreSelection: some View {
        let ids = Array(selection)
        let compte = Text("\(ids.count) coché\(ids.count > 1 ? "s" : "")").font(.ui(Mesure.tMeta, .medium)).monospacedDigit()
            .foregroundStyle(Color.Contrat.ink2).lineLimit(1)
        return ViewThatFits(in: .horizontal) {
            // A599 : « Collection… » et « Exporter… » en toutes lettres, le reste derrière « ⋯ » — « Supprimer… » y
            // garde une étape de plus. Les cinq actes sur la ligne ne tenaient plus sur iPhone depuis « Exporter ».
            HStack(spacing: 10) {
                Menu { menuCollection(ids) } label: { Text("Collection…").fixedSize().modifier(Puce(on: false)) }
                Button { exporter = true } label: { Text("Exporter…").fixedSize().modifier(Puce(on: false)) }.buttonStyle(.plain)
                Spacer(minLength: 4)
                compte
                Menu {
                    Menu("Ranger dans une catégorie") { menuRanger(ids) }
                    Divider()
                    Button("Supprimer…", systemImage: "trash", role: .destructive) { aSupprimer = true }
                } label: {
                    Image(systemName: "ellipsis").frame(width: 32, height: 32).modifier(Puce(on: false))
                }
                .accessibilityLabel("Autres actions")
            }
            HStack(spacing: 10) {
                compte.frame(maxWidth: .infinity, alignment: .leading)
                // « Supprimer… » en tête : en grand texte, le bas du menu système sortait de l'écran à l'ouverture.
                Menu {
                    Button("Supprimer…", systemImage: "trash", role: .destructive) { aSupprimer = true }
                    Divider()
                    Menu("Ranger dans une catégorie") { menuRanger(ids) }
                    Menu("Ajouter à une collection") { menuCollection(ids) }
                    Button("Exporter…", systemImage: "square.and.arrow.up") { exporter = true }
                } label: {
                    HStack(spacing: 4) { Text("Actions"); Image(systemName: "chevron.down").font(.system(size: 11, weight: .bold)) }
                        .fixedSize().modifier(Puce(on: false))
                }
            }
        }
        .disabled(ids.isEmpty)
        .padding(.horizontal, 18).padding(.vertical, 10)
        .background(Color.Contrat.work)
        .overlay(alignment: .top) { Rectangle().fill(Color.Contrat.line).frame(height: 1) }
    }
}

/// Une puce de filtre de la PWA (`.ctg-f`) : 32 pt, 13,5/600, pilule bordée ; choisie, pleine au bleu d'action.
struct Puce: ViewModifier {
    var on: Bool
    func body(content: Content) -> some View {
        content
            .font(.ui(Mesure.tBody, .semibold, relativeTo: .subheadline))
            .foregroundStyle(on ? Color.Contrat.onPrimary : Color.Contrat.ink)
            .padding(.horizontal, 12)
            .frame(minHeight: 32)
            .background(on ? Color.Contrat.act : Color.Contrat.work, in: .capsule)
            .overlay { if !on { Capsule().strokeBorder(Color.Contrat.ctlLine, lineWidth: 1) } }
            .contentShape(.capsule)
    }
}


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
            .alert("Supprimer « \(aSupprimer?.nom ?? "") » ?",
                                isPresented: Binding(get: { aSupprimer != nil }, set: { if !$0 { aSupprimer = nil } })) {
                Button("Supprimer la catégorie", role: .destructive) { if let c = aSupprimer { bibliotheque.supprimerCategorie(c.id) } }
                Button("Annuler", role: .cancel) {}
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
