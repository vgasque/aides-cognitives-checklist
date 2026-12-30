import SwiftUI
import AidesModele
import AidesBibliotheque
import AidesCompte

/// LA BIBLIOTHÈQUE PAR BIBLIOTHÈQUE (A2027, au dessin de la PWA : `renderCatalogue`, `renderCatalogueVolets`).
/// Une seule bibliothèque : sa liste, titrée « Bibliothèque » (A935, A1121). Plusieurs : au téléphone et sous 900 pt de
/// large, un PARCOURS (A1072) — « Tout », puis « Vos bibliothèques » ; une bibliothèque montre ses catégories ; une
/// catégorie, ses éléments. Au-delà de 900 pt (iPad couché, Mac), des VOLETS (A602) : la colonne des bibliothèques, la
/// bibliothèque choisie dépliée sur ses catégories, et la liste à côté.
enum LieuBib: Hashable {
    case tout(collection: String?)
    case biblio(String)                 // "" = Perso
    case elements(String)               // tous les éléments d'une bibliothèque
    case categorie(String, String)      // bibliothèque, catégorie ("" = sans catégorie)
}

struct BibliothequeView: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(Aiguillage.self) private var aig: Aiguillage?
    @State private var chemin = NavigationPath()
    @State private var largeur: CGFloat = 0
    @State private var lieu: LieuBib = .tout(collection: nil)   // en volets
    @State private var gererCategories: String?
    @State private var gererBib: GroupeBibliotheque?
    @Environment(Compte.self) private var compte
    /// Les lieux du parcours ouverts, dans l'ordre (au téléphone) : le chemin les porte en tête, les éléments ouverts
    /// par-dessus. Tenus à part pour qu'un iPad tourné (sous ou au-dessus de 900 pt) garde l'endroit où l'on était.
    @State private var pile: [LieuBib] = []

    private var volets: Bool { largeur >= 900 }

    private func aller(_ l: LieuBib) { pile.append(l); chemin.append(l) }

    /// Passer des volets au parcours, ou l'inverse : le lieu suit. Un élément ouvert par-dessus reste ouvert, tel quel.
    private func basculer(versVolets: Bool) {
        if versVolets {
            lieu = pile.last ?? .tout(collection: nil)
            if chemin.count == pile.count { chemin = NavigationPath(); pile = [] }
        } else {
            guard chemin.isEmpty else { return }
            switch lieu {
            case .tout(.none): pile = []
            case .tout: pile = [lieu]
            case .biblio: pile = [lieu]
            case .elements(let k), .categorie(let k, _): pile = [.biblio(k), lieu]
            }
            pile.forEach { chemin.append($0) }
        }
    }

    var body: some View {
        let groupes = bibliotheque.catalogue.groupes(partagees: bibliotheque.envoi.partagees)
        NavigationStack(path: $chemin) {
            Group {
                if volets { voletsVue(groupes) }
                else if groupes.count == 1 {
                    ListeBibliotheque(contexte: Filtre(), titre: "Bibliothèque", racine: true, gestion: true)
                } else { RacineBibliotheques(groupes: groupes) }
            }
            .navigationDestination(for: String.self) { DetailElement(id: $0) }
            .navigationDestination(for: LieuBib.self) { page($0, groupes) }
        }
        .environment(\.allerLieu, aller)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { largeur = $0 }
        .onChange(of: volets) { _, v in if largeur > 0 { basculer(versVolets: v) } }
        // Un retour du système : les lieux refermés quittent la pile (les éléments sont toujours par-dessus).
        .onChange(of: chemin.count) { _, n in if n < pile.count { pile.removeLast(pile.count - n) } }
        // `#collection=<id>` : la liste de « Tout », filtrée sur la collection.
        .onChange(of: aig?.collection, initial: true) { _, c in
            guard let c, groupes.count > 1 else { return }
            aig?.collection = nil
            if volets { lieu = .tout(collection: c) } else { chemin = NavigationPath(); pile = []; aller(.tout(collection: c)) }
        }
        // `#bibliotheque=<id>` (U19) : la bibliothèque ouverte, sur ses catégories.
        .onChange(of: aig?.bibliothequeOuverte, initial: true) { _, k in
            guard let k, groupes.contains(where: { $0.cle == k }) else { return }
            aig?.bibliothequeOuverte = nil
            if volets { lieu = .biblio(k) } else { chemin = NavigationPath(); pile = []; aller(.biblio(k)) }
        }
        // Une bibliothèque quittée pendant qu'on y est : retour à la racine (`renderCatalogue` : « bibliothèque disparue »).
        .onChange(of: groupes.map(\.cle)) { _, cles in
            if case .biblio(let k) = lieu, !cles.contains(k) { lieu = .tout(collection: nil) }
            if case .elements(let k) = lieu, !cles.contains(k) { lieu = .tout(collection: nil) }
            if case .categorie(let k, _) = lieu, !cles.contains(k) { lieu = .tout(collection: nil) }
        }
        .sheet(item: Binding(get: { gererCategories.map { EspaceCat(id: $0) } }, set: { gererCategories = $0?.id })) { e in
            CategoriesView(espace: e.id == "*" ? nil : e.id).couvreLaFenetre()
        }
    }

    @ViewBuilder private func page(_ l: LieuBib, _ groupes: [GroupeBibliotheque]) -> some View {
        switch l {
        case .tout(let c):
            ListeBibliotheque(contexte: Filtre(collection: c), titre: "Tout", puceBibliotheque: true)
        case .biblio(let k):
            if let g = groupes.first(where: { $0.cle == k }) { PageBibliotheque(groupe: g) }
            else { ContentUnavailableView("Cette bibliothèque n’est plus sur l’appareil", systemImage: "books.vertical") }
        case .elements(let k):
            ListeBibliotheque(contexte: Filtre(bibliotheque: k), titre: groupes.first { $0.cle == k }?.nom ?? "",
                              surTitre: "Tous ses éléments")
        case .categorie(let k, let c):
            ListeBibliotheque(contexte: Filtre(categorie: c, bibliotheque: k), titre: nomCategorie(c),
                              surTitre: groupes.first { $0.cle == k }?.nom)
        }
    }

    private func nomCategorie(_ c: String) -> String { c.isEmpty ? "Sans catégorie" : (bibliotheque.categorie(c)?.nom ?? "Catégorie") }

    // MARK: Volets

    private func voletsVue(_ groupes: [GroupeBibliotheque]) -> some View {
        let une = groupes.count == 1 ? groupes[0] : nil
        let ouverte: String? = {
            if let une { return une.cle }
            switch lieu { case .biblio(let k), .elements(let k), .categorie(let k, _): return k; case .tout: return nil }
        }()
        return HStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: Mesure.gapGroupe) {
                    if let une {
                        // A1009 : une seule bibliothèque, la colonne des bibliothèques disparaît ; celle des catégories
                        // porte son nom, « Tout » en tête.
                        VStack(alignment: .leading, spacing: 2) {
                            Text(une.partagee ? une.nom : "Bibliothèque").font(.ui(Mesure.tStepL, .heavy, relativeTo: .title2)).foregroundStyle(Color.Contrat.ink)
                            Text(sousLigne(une) + "\u{00A0}· \(une.nombre)").font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2)
                        }
                        VStack(spacing: 0) {
                            rangeeVolet(.tout(collection: nil), "Tout", icone: "list.bullet", n: une.nombre, courante: estTout)
                            categoriesVolet(une)
                        }
                        .carte()
                    } else {
                        VStack(spacing: 0) {
                            rangeeVolet(.tout(collection: nil), "Tout", icone: "list.bullet",
                                        n: groupes.reduce(0) { $0 + $1.nombre }, courante: estTout)
                        }
                        .carte()
                        IntertitreGroupe(titre: "Vos bibliothèques", n: groupes.count)
                        VStack(spacing: 0) {
                            ForEach(Array(groupes.enumerated()), id: \.element.id) { i, g in
                                if i > 0 { FiletRangee(retrait: Mesure.cardPad + 36) }
                                rangeeVolet(.biblio(g.cle), g.nom, icone: g.partagee ? "person.2" : "person",
                                            sous: sousLigne(g) + (g.aTraiter > 0 ? "\u{00A0}· \(g.aTraiter) à traiter" : ""),
                                            n: g.nombre, courante: ouverte == g.cle && !estCategorie)
                                if ouverte == g.cle {
                                    categoriesVolet(g).padding(.leading, 20)
                                }
                            }
                        }
                        .carte()
                    }
                    gestion(ouverte, groupes)
                }
                .padding(18)
            }
            .frame(width: 320)
            .background(Color.Contrat.amb)
            Rectangle().fill(Color.Contrat.line).frame(width: 1).ignoresSafeArea()
            listeVolet(groupes, une: une).id(lieu)
        }
        #if os(iOS)
        .toolbar(.hidden, for: .navigationBar)
        #endif
        .sheet(item: $gererBib) { g in
            GererBibliothequeView(compte: compte, groupe: g) { lieu = .tout(collection: nil) }.couvreLaFenetre()
        }
    }

    private var estTout: Bool { if case .tout = lieu { true } else { false } }
    private var estCategorie: Bool { if case .categorie = lieu { true } else { false } }

    @ViewBuilder private func listeVolet(_ groupes: [GroupeBibliotheque], une: GroupeBibliotheque?) -> some View {
        switch lieu {
        case .tout(let c):
            // « Tout », comme la rangée choisie à gauche : avec une seule bibliothèque, la colonne porte déjà son nom, et
            // « Bibliothèque » s'écrivait deux fois côte à côte (essai iPad).
            ListeBibliotheque(contexte: Filtre(collection: c, bibliotheque: une?.cle), titre: "Tout",
                              racine: true, puceBibliotheque: une == nil, puceCategorie: une == nil)
        case .biblio(let k), .elements(let k):
            ListeBibliotheque(contexte: Filtre(bibliotheque: k), titre: groupes.first { $0.cle == k }?.nom ?? "", racine: true)
        case .categorie(let k, let c):
            ListeBibliotheque(contexte: Filtre(categorie: c, bibliotheque: k), titre: nomCategorie(c),
                              surTitre: une == nil ? groupes.first { $0.cle == k }?.nom : nil, racine: true)
        }
    }

    @ViewBuilder private func categoriesVolet(_ g: GroupeBibliotheque) -> some View {
        let courante: String? = { if case .categorie(let k, let c) = lieu, k == g.cle { return c }; return nil }()
        ForEach(bibliotheque.catalogue.categories(de: g.cle, courante: courante)) { c in
            FiletRangee(retrait: Mesure.cardPad + 36)
            rangeeVolet(.categorie(g.cle, c.id), c.nom, pastille: c.couleur, n: c.nombre, courante: courante == c.id)
        }
    }

    private func rangeeVolet(_ l: LieuBib, _ titre: String, icone: String? = nil, pastille: String? = nil, sous: String = "",
                             n: Int, courante: Bool) -> some View {
        Button { withAnimation(.snappy) { lieu = l } } label: {
            RangeeBib(titre: titre, icone: icone, pastille: pastille, sous: sous, n: n)
                .background(courante ? Color.Contrat.act.opacity(0.10) : .clear)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(courante ? .isSelected : [])
    }

    /// Les portes de gestion (A606, A730) : les catégories de la bibliothèque ouverte (si on peut y écrire), les collections.
    @ViewBuilder private func gestion(_ ouverte: String?, _ groupes: [GroupeBibliotheque]) -> some View {
        VStack(spacing: 12) {
            if let g = groupes.first(where: { $0.cle == ouverte }), g.partagee {
                Button { gererBib = g } label: { RangeeListe(titre: "Gérer la bibliothèque", icone: "person.2") }
                    .buttonStyle(.plain).carte()
            }
            if bibliotheque.peutModifier(ouverte.flatMap { $0.isEmpty ? nil : $0 }) {
                Button { gererCategories = ouverte ?? "*" } label: { RangeeListe(titre: "Gérer les catégories", icone: "tag") }
                    .buttonStyle(.plain).carte()
            }
            NavigationLink { CollectionsView() } label: {
                RangeeListe(titre: "Collections", icone: "bookmark",
                            valeur: bibliotheque.collections.isEmpty ? "" : "\(bibliotheque.collections.count)")
            }
            .buttonStyle(.plain).carte()
        }
    }
}

extension EnvironmentValues {
    /// Ouvrir un lieu du parcours (la pile de `BibliothequeView`).
    @Entry var allerLieu: @MainActor (LieuBib) -> Void = { _ in }
}

/// `libWho` : « vous seul » pour Perso ; pour une bibliothèque partagée, le rôle qu'on y a.
func sousLigne(_ g: GroupeBibliotheque) -> String {
    guard let r = g.role else { return "vous seul" }
    return "partagée\u{00A0}· " + r.mot.lowercased()
}

/// La feuille « Gérer les catégories » d'un espace ("*" = toutes, "" = Perso).
private struct EspaceCat: Identifiable { let id: String }

/// Un intertitre de groupe (A1481) : 13,5/600 et son compte à droite.
struct IntertitreGroupe: View {
    let titre: String
    var n: Int? = nil
    var body: some View {
        HStack {
            Text(titre).font(.ui(Mesure.tBody, .semibold, relativeTo: .subheadline)).foregroundStyle(Color.Contrat.ink2)
            Spacer()
            if let n { Text("\(n)").font(.ui(Mesure.tBody, .medium)).monospacedDigit().foregroundStyle(Color.Contrat.ink2) }
        }
        .padding(.horizontal, Mesure.cardPad)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

/// `ctgRowHtml` : l'icône ou la pastille de catégorie, le nom, la sous-ligne, le compte, le chevron.
struct RangeeBib: View {
    let titre: String
    var icone: String? = nil
    var pastille: String? = nil
    var sous: String = ""
    var n: Int
    var body: some View {
        HStack(spacing: 14) {
            if let icone {
                Image(systemName: icone).font(.system(size: 17, weight: .medium)).foregroundStyle(Color.Contrat.act)
                    .frame(width: 22).accessibilityHidden(true)
            } else if let pastille {
                Circle().fill(Color(hex: pastille)).frame(width: 10, height: 10).frame(width: 22).accessibilityHidden(true)
            } else {
                // Une seule teinte d'icône dans la colonne (rangée de liste, A1482) : gris ici et bleu au-dessus (essai iPad).
                Image(systemName: "list.bullet").font(.system(size: 17, weight: .medium)).foregroundStyle(Color.Contrat.act)
                    .frame(width: 22).accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(titre).font(.ui(Mesure.tItem, .semibold, relativeTo: .body)).foregroundStyle(Color.Contrat.ink)
                    .multilineTextAlignment(.leading)
                if !sous.isEmpty {
                    Text(sous).font(.ui(Mesure.tMeta, .medium, relativeTo: .caption)).foregroundStyle(Color.Contrat.ink2)
                }
            }
            .padding(.vertical, 8)
            Spacer(minLength: 8)
            Text("\(n)").font(.ui(Mesure.tBody, .medium, relativeTo: .subheadline)).monospacedDigit().foregroundStyle(Color.Contrat.ink2)
            Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundStyle(Color.Contrat.rowChevC)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, Mesure.cardPad)
        .frame(minHeight: Mesure.rowH)
        .contentShape(.rect)
        // Le nom seul en libellé (on le dit, on le vise) ; le compte et la sous-ligne en valeur.
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(titre)
        .accessibilityValue("\(n) élément\(n > 1 ? "s" : "")" + (sous.isEmpty ? "" : ", " + sous))
    }
}

/// La racine du parcours (plusieurs bibliothèques, téléphone) : « Tout », puis « Vos bibliothèques » (A1147).
struct RacineBibliotheques: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(\.allerLieu) private var allerLieu
    let groupes: [GroupeBibliotheque]
    @State private var gererCategories = false
    @State private var neuve: Aide?

    var body: some View {
        let total = groupes.reduce(0) { $0 + $1.nombre }
        ScrollView {
            VStack(alignment: .leading, spacing: Mesure.gapGroupe) {
                VStack(alignment: .leading, spacing: 4) {
                    // « ＋ Créer » sur la ligne du titre, centré sur lui comme à l'Accueil (essai iPhone : il était au-dessus).
                    HStack(alignment: .center) {
                        Text("Bibliothèques").font(.ui(34, .heavy, relativeTo: .largeTitle)).tracking(-0.68)
                            .foregroundStyle(Color.Contrat.ink).accessibilityAddTraits(.isHeader)
                        Spacer(minLength: 8)
                        BoutonCreer { neuve = .neuve() }
                    }
                    Text("\(groupes.count) bibliothèques\u{00A0}· \(total) élément\(total > 1 ? "s" : "")")
                        .font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2)
                }
                Button { allerLieu(LieuBib.tout(collection: nil)) } label: { RangeeBib(titre: "Tout", icone: "list.bullet", n: total) }
                    .buttonStyle(.plain).carte()
                VStack(alignment: .leading, spacing: 8) {
                    IntertitreGroupe(titre: "Vos bibliothèques", n: groupes.count)
                    VStack(spacing: 0) {
                        ForEach(Array(groupes.enumerated()), id: \.element.id) { i, g in
                            if i > 0 { FiletRangee(retrait: Mesure.cardPad + 36) }
                            Button { allerLieu(LieuBib.biblio(g.cle)) } label: {
                                RangeeBib(titre: g.nom, icone: g.partagee ? "person.2" : "person",
                                          sous: sousLigne(g) + (g.aTraiter > 0 ? "\u{00A0}· \(g.aTraiter) à traiter" : ""), n: g.nombre)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .carte()
                }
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
            .padding(.horizontal, 18).padding(.top, 8).padding(.bottom, 24)
            .frame(maxWidth: 820).frame(maxWidth: .infinity)
        }
        .background(Color.Contrat.amb)
        #if os(iOS)
        .toolbar(.hidden, for: .navigationBar)
        #endif
        .sheet(isPresented: $gererCategories) { CategoriesView().couvreLaFenetre() }
        .modifier(PresenterEditeur(aide: $neuve))
    }
}

/// Une bibliothèque ouverte (parcours) : ses catégories, puis « Gérer les catégories » (A730).
struct PageBibliotheque: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(\.allerLieu) private var allerLieu
    @Environment(Compte.self) private var compte
    @Environment(\.dismiss) private var retour
    let groupe: GroupeBibliotheque
    @State private var gererCategories = false
    @State private var gererBib = false
    @State private var neuve: Aide?

    var body: some View {
        let cats = bibliotheque.catalogue.categories(de: groupe.cle)
        let lib = groupe.cle.isEmpty ? nil : groupe.cle
        ScrollView {
            VStack(alignment: .leading, spacing: Mesure.gapGroupe) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Bibliothèque\u{00A0}· " + sousLigne(groupe)).font(.ui(Mesure.tMeta, .semibold)).foregroundStyle(Color.Contrat.ink2)
                    HStack(alignment: .center) {
                        Text(groupe.nom).font(.ui(34, .heavy, relativeTo: .largeTitle)).tracking(-0.68)
                            .foregroundStyle(Color.Contrat.ink).accessibilityAddTraits(.isHeader)
                        Spacer(minLength: 8)
                        if bibliotheque.peutModifier(lib) { BoutonCreer(creer: { neuve = .neuve(bibliotheque: lib) }, bibliotheque: lib) }
                    }
                    Text("\(groupe.nombre) élément\(groupe.nombre > 1 ? "s" : "")" + (groupe.aTraiter > 0 ? "\u{00A0}· \(groupe.aTraiter) à traiter" : ""))
                        .font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2)
                }
                if cats.isEmpty {
                    Text("Cette bibliothèque est vide.").font(.ui(Mesure.tBody, .medium)).foregroundStyle(Color.Contrat.ink2)
                        .padding(Mesure.cardPad).frame(maxWidth: .infinity, alignment: .leading).carte()
                } else {
                    VStack(spacing: 0) {
                        Button { allerLieu(LieuBib.elements(groupe.cle)) } label: { RangeeBib(titre: "Tous ses éléments", icone: "list.bullet", n: groupe.nombre) }
                            .buttonStyle(.plain)
                        ForEach(cats) { c in
                            FiletRangee(retrait: Mesure.cardPad + 36)
                            Button { allerLieu(LieuBib.categorie(groupe.cle, c.id)) } label: {
                                RangeeBib(titre: c.nom, pastille: c.couleur, n: c.nombre)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .carte()
                }
                if bibliotheque.peutModifier(lib) {
                    Button { gererCategories = true } label: { RangeeListe(titre: "Gérer les catégories", icone: "tag") }
                        .buttonStyle(.plain).carte()
                }
                // A2028 (A730, A1017) : sous ses catégories, la bibliothèque partagée se gère.
                if groupe.partagee {
                    Button { gererBib = true } label: { RangeeListe(titre: "Gérer la bibliothèque", icone: "person.2") }
                        .buttonStyle(.plain).carte()
                }
            }
            .padding(.horizontal, 18).padding(.top, 8).padding(.bottom, 24)
            .frame(maxWidth: 820).frame(maxWidth: .infinity)
        }
        .background(Color.Contrat.amb)
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .sheet(isPresented: $gererCategories) { CategoriesView(espace: groupe.cle).couvreLaFenetre() }
        .sheet(isPresented: $gererBib) { GererBibliothequeView(compte: compte, groupe: groupe) { retour() }.couvreLaFenetre() }
        .modifier(PresenterEditeur(aide: $neuve))
    }
}

/// LA BIBLIOTHÈQUE (A1009, A1072, A1147), au dessin de la PWA : le grand titre et son compte, la recherche, les puces
/// de filtre (« À traiter », le tri, le type, la catégorie — un filtre est toujours DIT), la liste en une carte, puis
/// « Gérer les catégories » et « Collections ». « Sélectionner » range, met en collection ou supprime plusieurs
/// éléments d'un coup (A170). « ＋ Créer » ouvre l'éditeur, la catégorie filtrée déjà posée (A725).
struct ListeBibliotheque: View {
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

    /// Ce que le lieu fixe (bibliothèque, catégorie, collection d'un lien) ; les puces filtrent dans ce lieu.
    var contexte = Filtre()
    var titre = "Bibliothèque"
    var surTitre: String? = nil
    /// À la racine d'un onglet (pas de retour) : la barre de navigation reste cachée.
    var racine = false
    /// Dans « Tout » de plusieurs bibliothèques : la puce « Bibliothèque » (`ctgFiltresHtml`).
    var puceBibliotheque = false
    var puceCategorie = true
    /// « Gérer les catégories » et « Collections » sous la liste (une seule bibliothèque, au téléphone).
    var gestion = false

    /// Le filtre appliqué : celui des puces, dans le lieu.
    private var applique: Filtre {
        var f = filtre
        if let l = contexte.bibliotheque { f.bibliotheque = l }
        if let c = contexte.categorie { f.categorie = c }
        if let k = contexte.collection, f.collection == nil { f.collection = k }
        return f
    }
    /// « Créer » : partout, sauf dans une bibliothèque où l'on ne peut pas écrire.
    private var creerPermis: Bool {
        guard let l = applique.bibliotheque, !l.isEmpty else { return true }
        return bibliotheque.peutModifier(l)
    }
    /// L'espace où « Créer » range : la bibliothèque du lieu ou de la puce, si l'on peut y écrire ; sinon Perso.
    private var espaceCreer: String? {
        guard let l = applique.bibliotheque, !l.isEmpty, bibliotheque.peutModifier(l) else { return nil }
        return l
    }

    var body: some View {
        @Bindable var b = bibliotheque
        let cat = bibliotheque.catalogue
        let res = cat.liste(applique, tri: bibliotheque.tri, requete: requete)
        let lieu = cat.liste(Filtre(categorie: contexte.categorie, bibliotheque: contexte.bibliotheque)).map(\.element)
        let total = lieu.count
        let aRelire = lieu.filter { Revision.aTraiter($0.commun) }.count
        ScrollView {
            VStack(alignment: .leading, spacing: Mesure.gapGroupe) {
                VStack(alignment: .leading, spacing: 4) {
                    if let surTitre {
                        Text(surTitre).font(.ui(Mesure.tMeta, .semibold)).foregroundStyle(Color.Contrat.ink2)
                    }
                    Text(titre).font(.ui(34, .heavy, relativeTo: .largeTitle)).tracking(-0.68)
                        .foregroundStyle(Color.Contrat.ink).accessibilityAddTraits(.isHeader)
                    Text("\(total) élément\(total > 1 ? "s" : "")" + (aRelire > 0 ? "\u{00A0}· \(aRelire) à traiter" : ""))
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
                    // Une même taille pour tous les noms de la liste (motsEntiers lit le mot le plus long de la LISTE).
                    .environment(\.motsEntiersReference, res.map(\.element.titre).joined(separator: " "))
                    .carte()
                }
                if !enSelection && gestion {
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
                // Une bibliothèque en lecture seule : pas de « Créer » (comme sa page) ; ailleurs, la catégorie du lieu
                // n'est passée que si elle est de l'espace où l'on crée (`Bibliotheque.categoriePourCreer`).
                Button { withAnimation(.snappy) { enSelection.toggle(); selection = [] } } label: {
                    // Jamais « Sélection… » : le mot entier, la place lui est laissée (essai iPhone, très grand texte).
                    Text(enSelection ? "OK" : "Sélectionner").fixedSize()
                }
                .buttonStyle(.pwaPage)
                // P2-13 : « ＋ Créer » à DROITE de « Sélectionner », comme la PWA.
                if !enSelection && creerPermis {
                    let catNeuve = bibliotheque.categoriePourCreer(applique.categorie, dans: espaceCreer)
                    BoutonCreer(creer: { neuve = .neuve(categorie: catNeuve, bibliotheque: espaceCreer) },
                                categorie: catNeuve, bibliotheque: espaceCreer)
                }
            }
            .padding(.horizontal, 18).padding(.top, 4)
            .background(Color.Contrat.amb)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { if enSelection { barreSelection } }
        // `#collection=<id>` : la liste arrive filtrée sur la collection (une seule bibliothèque ; sinon, « Tout »).
        .onChange(of: aig?.collection, initial: true) { _, c in
            if racine, let c, bibliotheque.envoi.partagees.isEmpty { filtre = Filtre(collection: c); requete = ""; aig?.collection = nil }
        }
        #if os(iOS)
        .toolbar(racine ? .hidden : .automatic, for: .navigationBar)
        .navigationBarTitleDisplayMode(.inline)
        // En sélection, la barre d'onglets cède la place à la barre de sélection (comme Photos) : sur iPhone,
        // elle la recouvrait et la rendait inatteignable.
        .toolbar(enSelection ? .hidden : .automatic, for: .tabBar)
        #endif
        .sheet(isPresented: $gererCategories) { CategoriesView(espace: contexte.bibliotheque).couvreLaFenetre() }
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
                if puceBibliotheque {
                    let groupes = bibliotheque.catalogue.groupes(partagees: bibliotheque.envoi.partagees)
                    Menu {
                        Picker("Bibliothèque", selection: $filtre.bibliotheque) {
                            Text("Toutes les bibliothèques").tag(String?.none)
                            ForEach(groupes) { g in Text(g.nom).tag(String?.some(g.cle)) }
                        }
                    } label: {
                        puceMenu(filtre.bibliotheque.map { bibliotheque.nomBibliotheque($0.isEmpty ? nil : $0) } ?? "Bibliothèque",
                                 on: filtre.bibliotheque != nil)
                    }
                    .onChange(of: filtre.bibliotheque) { filtre.categorie = nil }   // une catégorie est d'un espace
                }
                if puceCategorie && contexte.categorie == nil {
                    // Dans une bibliothèque, ses catégories seulement (`ctgCatRows`).
                    let espace = applique.bibliotheque
                    let cats = espace.map { e in bibliotheque.catalogue.categories(de: e).filter { !$0.id.isEmpty }.map(\.id) }
                    Menu {
                        Picker("Catégorie", selection: $filtre.categorie) {
                            Text("Toutes les catégories").tag(String?.none)
                            ForEach(bibliotheque.catalogue.categories.filter { cats?.contains($0.id) ?? true }) { c in Text(c.nom).tag(String?.some(c.id)) }
                            Text("Sans catégorie").tag(String?.some(""))
                        }
                    } label: {
                        puceMenu(filtre.categorie.map { $0.isEmpty ? "Sans catégorie" : (bibliotheque.categorie($0)?.nom ?? "Catégorie") } ?? "Catégorie",
                                 on: filtre.categorie != nil)
                    }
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
            Group {
                if let cat = bibliotheque.categorie(c.categorie) { PointCategorie(couleur: cat.couleur) } else { Color.clear }
            }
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
                    Text(info.joined(separator: "\u{00A0}· ") + (info.isEmpty || sansEtat ? "" : "\u{00A0}· ")).lineLimit(1)
                    if !sansEtat { Etat(element: e).fixedSize() }
                }
                VStack(alignment: .leading, spacing: 2) {
                    if !info.isEmpty { Text(info.joined(separator: "\u{00A0}· ")) }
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
        CarteVide(titre: total == 0 ? "La bibliothèque est vide" : "Rien ne correspond",
                  phrase: total == 0 ? "Les aides et les protocoles que vous créez ou importez arrivent ici." : (filtre != Filtre() ? "Aucun élément ne passe les filtres choisis." : "Aucun élément ne correspond à cette recherche.")) {
            if filtreActif {
                Button(filtre != Filtre() ? "Retirer les filtres" : "Effacer la recherche") { filtre = Filtre(); requete = "" }.buttonStyle(.pwaContour).padding(.top, 6)
            }
        }
    }

    /// La barre de sélection, en bas (A540, A619) : Ranger, Collection, le compte, Supprimer.
    @ViewBuilder private func menuRanger(_ tous: [String]) -> some View {
        // Les seuls éléments modifiables se rangent ; ceux d'une bibliothèque en lecture seule sont dits écartés (U1).
        let ids = bibliotheque.modifiables(tous)
        if ids.count < tous.count {
            Text("\(tous.count - ids.count) en lecture seule, laissé\(tous.count - ids.count > 1 ? "s" : "") à sa place")
        }
        if !ids.isEmpty {
            ForEach(bibliotheque.catalogue.categories) { c in Button(c.nom) { bibliotheque.ranger(ids, dans: c.id); selection = [] } }
            Divider()
            Button("Sans catégorie") { bibliotheque.ranger(ids, dans: ""); selection = [] }
        }
    }

    @ViewBuilder private func menuCollection(_ ids: [String]) -> some View {
        // U17 : quand tous les éléments cochés y sont déjà, le geste RETIRE — le menu le dit, une coche devant le nom.
        ForEach(bibliotheque.collections) { c in
            let tous = !ids.isEmpty && ids.allSatisfy(c.ids.contains)
            Button(tous ? "Retirer de « \(c.nom) »" : c.nom, systemImage: tous ? "checkmark" : "bookmark") {
                bibliotheque.basculer(ids, dans: c.id); selection = []
            }
        }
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
                    Menu("Collection") { menuCollection(ids) }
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
    /// L'espace dont on gère les catégories (A730) : nil = toutes, "" = Perso, sinon une bibliothèque.
    var espace: String? = nil
    @Environment(\.dismiss) private var fermer
    @State private var nouvelle = ""
    @State private var aSupprimer: Categorie?

    var body: some View {
        NavigationStack {
            // Lecture seule dans cette bibliothèque : ses catégories se lisent, rien ne s'y change (audit U1).
            let lecture = espace.map { !$0.isEmpty && !bibliotheque.ecritDans($0) } ?? false
            List {
                Group {
                if lecture {
                    Text("Lecture seule dans « \(bibliotheque.nomBibliotheque(espace)) »").foregroundStyle(Color.Contrat.ink2)
                } else {
                    Section {
                        HStack {
                            TextField("Nouvelle catégorie", text: $nouvelle).onSubmit(ajouter)
                            Button("Ajouter", action: ajouter).disabled(nouvelle.trimmingCharacters(in: .whitespaces).isEmpty)
                        }
                    }
                }
                Section {
                    ForEach(bibliotheque.catalogue.categories.filter { c in
                        (espace.map { (c.bibliotheque ?? "") == $0 } ?? true) && (espace != nil || bibliotheque.ecritDans(c.bibliotheque))
                    }) { c in
                        RangeeCategorie(categorie: c)
                            .disabled(lecture)
                            .swipeActions { if !lecture { Button("Supprimer", systemImage: "trash") { aSupprimer = c }.tint(Color.Contrat.crit) } }
                    }
                } footer: {
                    if !lecture { Text("Supprimer une catégorie ne supprime aucun élément : ils passent « Sans catégorie ».") }
                }
            }
                .rangeePWA()
            }
            .scrollContentBackground(.hidden)
            .background(Color.Contrat.amb)
            .navigationTitle(espace.map { "Catégories\u{00A0}· " + bibliotheque.nomBibliotheque($0.isEmpty ? nil : $0) } ?? "Catégories")
            // U18 : une catégorie tapée sans « Ajouter » n'est pas perdue.
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Terminé") {
                if !lecture && !nouvelle.trimmingCharacters(in: .whitespaces).isEmpty { ajouter() }
                fermer()
            } } }
            .alert("Supprimer « \(aSupprimer?.nom ?? "") » ?",
                                isPresented: Binding(get: { aSupprimer != nil }, set: { if !$0 { aSupprimer = nil } })) {
                Button("Supprimer la catégorie", role: .destructive) { if let c = aSupprimer { bibliotheque.supprimerCategorie(c.id) } }
                Button("Annuler", role: .cancel) {}
            }
        }
    }

    private func ajouter() {
        if bibliotheque.creerCategorie(nouvelle, bibliotheque: espace.flatMap { $0.isEmpty ? nil : $0 }) != nil { nouvelle = "" }
    }
}

struct RangeeCategorie: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    let categorie: Categorie
    @State private var nom = ""
    @FocusState private var focus: Bool
    /// Les noms des douze teintes de `Bibliotheque.palette`, dans son ordre.
    static let nomsTeintes = ["Brun", "Olive", "Mousse", "Vert", "Sarcelle", "Bleu",
                              "Ardoise", "Pin", "Indigo", "Violet", "Prune", "Rose"]

    var body: some View {
        HStack {
            Menu {
                ForEach(Bibliotheque.palette, id: \.self) { h in
                    Button { bibliotheque.modifierCategorie(categorie.id, couleur: h) } label: {
                        // U36 : chaque teinte a son nom, VoiceOver ne dit plus douze fois « Teinte ».
                        let nomT = Self.nomsTeintes[Bibliotheque.palette.firstIndex(of: h) ?? 0]
                        Label(h == categorie.couleur ? "\(nomT), teinte actuelle" : nomT, systemImage: h == categorie.couleur ? "checkmark.circle.fill" : "circle.fill")
                    }
                    .tint(Color(hex: h))
                }
            } label: {
                Circle().fill(Color(hex: categorie.couleur)).frame(width: 22, height: 22)
            }
            .accessibilityLabel("Teinte de la catégorie")
            // U18 : le nom s'enregistre quand le champ est quitté ou la fenêtre fermée, pas seulement à Entrée.
            TextField("Nom", text: $nom)
                .focused($focus)
                .onSubmit(enregistrer)
                .onChange(of: focus) { _, f in if !f { enregistrer() } }
                .onAppear { nom = categorie.nom }
                .onDisappear(perform: enregistrer)
        }
    }

    private func enregistrer() {
        let n = nom.trimmingCharacters(in: .whitespaces)
        guard !n.isEmpty, n != categorie.nom else { return }
        bibliotheque.modifierCategorie(categorie.id, nom: n)
    }
}
