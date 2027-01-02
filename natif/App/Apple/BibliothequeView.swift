import SwiftUI
import AidesModele
import AidesBibliotheque
import AidesCompte

/// LES BIBLIOTHÈQUES (A2027, redessinées en A2040). Une seule bibliothèque : sa liste, d'emblée. Plusieurs : la page des
/// bibliothèques, puis LA LISTE D'UNE BIBLIOTHÈQUE, ses catégories en groupes qui se replient — plus de page de catégories
/// entre les deux. En large (iPad, Mac), la liste seule tant que rien n'est choisi (jamais une aide ouverte d'office, choix
/// de l'auteur) ; un toucher pose l'élément à côté d'elle, une croix la rend entière.
enum LieuBib: Hashable {
    case tout(aTraiter: Bool)
    case biblio(String)                 // "" = Perso
    case collection(String)

    var contexte: Filtre {
        switch self {
        case .tout(let t): Filtre(aTraiter: t)
        case .biblio(let k): Filtre(bibliotheque: k)
        case .collection(let c): Filtre(collection: c)
        }
    }
}

/// La page de droite, à côté de la liste (iPad) : sa barre commence au milieu de la fenêtre, là où flottent les onglets quand la
/// barre latérale est masquée. « Fermer » et « Masquer la liste » passaient dessous, ni vus ni touchables (A2154). Le système ne
/// la descend que si l'on masque la barre latérale page OUVERTE : on regarde donc où elle est, et l'on n'ajoute une rangée que
/// s'il ne l'a pas fait. Un vrai cadre : une marge de zone sûre n'atteint pas la barre d'une pile.
private struct SousLesOnglets: ViewModifier {
    let possible: Bool
    let haut: CGFloat?
    /// 48 points de marge en font 58 à l'écran : la page quitte la barre d'état (mesuré, iPad 11 et 13).
    private static let rangee: CGFloat = 48, effet: CGFloat = 58
    /// Sous sa barre, le contenu commence vers 85 quand elle est à la hauteur des onglets, vers 145 quand elle est dessous.
    private static let seuil: CGFloat = 115
    /// Vrai d'emblée : une page qui s'ouvre naît à sa place.
    @State private var dessous = true
    /// La barre latérale vient de partir : le système descend peut-être la page, on le laisse finir.
    @State private var attend = false
    private var descend: Bool { possible && dessous && !attend }

    func body(content: Content) -> some View {
        content
            .padding(.top, descend ? Self.rangee : 0)
            .onChange(of: haut) { _, _ in juger() }
            .onChange(of: possible) { _, p in attend = p }
            .task(id: attend) {
                guard attend else { return }
                try? await Task.sleep(for: .milliseconds(600))
                guard !Task.isCancelled else { return }
                attend = false   // `dessous` a suivi la page pendant l'attente
            }
    }

    private func juger() {
        guard let haut else { return }
        dessous = haut - (descend ? Self.effet : 0) < Self.seuil
    }
}

struct BibliothequeView: View {
    /// Ouverte depuis la barre latérale sur une collection : elle en est la racine.
    var collection: String? = nil
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(Aiguillage.self) private var aig: Aiguillage?
    /// Le parcours (étroit) : les lieux, puis les éléments ouverts par-dessus.
    @State private var chemin = NavigationPath()
    /// Les lieux ouverts, dans l'ordre ; en large, c'est le chemin de la liste. Tenus à part pour qu'un iPad tourné garde
    /// l'endroit où l'on était.
    @State private var pile: [LieuBib] = []
    /// L'élément ouvert.
    @State private var choix: String?
    /// Assez large pour deux colonnes, et non la largeur : elle change à chaque image quand la barre latérale s'ouvre, et tout se
    /// redessinait (A2136).
    @State private var large: Bool?
    nonisolated private static let deux: CGFloat = 840
    /// La barre latérale est masquée : les onglets flottent en haut de la fenêtre (A2154).
    @State private var ongletsEnHaut = false
    /// Où commence le contenu de la page ouverte, sous sa barre.
    @State private var hautPage: CGFloat?
    /// La liste s'efface pendant la lecture (A2136), comme dans la PWA où un élément prend toute la page. Le choix est gardé ; la
    /// liste revient quand l'élément se ferme.
    @AppStorage("listeMasquee") private var seul = false
    @Environment(\.etroitTenu) private var etroit

    private var cote: Bool {
        #if os(iOS)
        if etroit { return false }
        return large ?? (FenetreConnue.taille.width - 320 >= Self.deux)
        #else
        // Mac : deux piles de navigation dans une fenêtre se disputent son titre et sa barre, l'app s'y figeait (A2056).
        return false
        #endif
    }

    var body: some View {
        let _ = TraceEssai.active ? Self._printChanges() : ()
        let groupes = bibliotheque.catalogue.groupes(partagees: bibliotheque.partagees)
        let ouvert = choix.flatMap { bibliotheque.element($0)?.commun.supprimeLe == nil ? bibliotheque.element($0)?.id : nil }
        let masquee = ouvert != nil && seul
        Group {
            if cote {
                HStack(spacing: 0) {
                    NavigationStack(path: $pile) {
                        racine(groupes).navigationDestination(for: LieuBib.self) { page($0, groupes) }
                            .navigationDestination(for: String.self) { DetailElement(id: $0) }
                    }
                    .environment(\.choixCote, ChoixCote(id: ouvert) { choix = $0 })
                    .colonneDeLieu(ouvert == nil ? 1100 : .infinity)
                    .frame(minWidth: ouvert == nil ? nil : 360, maxWidth: ouvert == nil ? .infinity : 360)
                    // Masquée, elle garde sa largeur et sort par la gauche : rien n'y est refait, sa place et ses filtres restent.
                    .frame(width: masquee ? 0 : nil, alignment: .trailing)
                    .opacity(masquee ? 0 : 1).allowsHitTesting(!masquee).accessibilityHidden(masquee)
                    if let ouvert {
                        Rectangle().fill(Color.Contrat.line).frame(width: masquee ? 0 : 1).ignoresSafeArea()
                        NavigationStack {
                            DetailElement(id: ouvert)
                                .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).minY } action: { hautPage = $0 }
                                .navigationDestination(for: String.self) { DetailElement(id: $0) }
                                .toolbar {
                                    ToolbarItem(placement: .cancellationAction) {
                                        Button("Fermer", systemImage: "xmark") { choix = nil }
                                    }
                                    ToolbarItem(placement: .cancellationAction) {
                                        Button(seul ? "Montrer la liste" : "Masquer la liste",
                                               systemImage: seul ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right") {
                                            withAnimation(Mouvement.long) { seul.toggle() }
                                        }
                                    }
                                }
                        }
                        .modifier(SousLesOnglets(possible: ongletsEnHaut && !masquee, haut: hautPage))
                        .id(ouvert)
                    }
                }
            } else {
                NavigationStack(path: $chemin) {
                    racine(groupes)
                        .navigationDestination(for: LieuBib.self) { l in
                            page(l, groupes).onAppear { if !pile.contains(l) { pile.append(l) } }
                        }
                        .navigationDestination(for: String.self) { id in DetailElement(id: id).onAppear { choix = id } }
                }
            }
        }
        // Un iPad de 11 pouces passe de deux colonnes à une quand on le tourne : jamais sous une session ou un PDF (A2142).
        .mesureTenue(Bool.self, sousCouvert: true) { $0.size.width >= Self.deux } action: { large = $0 }
        // La barre latérale ne pousse plus la page : les onglets sont en haut.
        .mesureTenue(Bool.self, sousCouvert: true) { $0.frame(in: .global).minX < 100 } action: { ongletsEnHaut = $0 }
        .onChange(of: cote) { _, c in
            guard !c else { return }
            // De côté à parcours : le même lieu, et l'élément ouvert par-dessus.
            var p = NavigationPath()
            pile.forEach { p.append($0) }
            if let ouvert { p.append(ouvert) }
            chemin = p
        }
        // Un retour du système : les lieux refermés quittent la pile (les éléments sont toujours par-dessus).
        .onChange(of: chemin.count) { _, n in
            guard !cote else { return }
            if n < pile.count { pile.removeLast(pile.count - n) }
            if n <= pile.count { choix = nil }
        }
        .onChange(of: pile, initial: true) { _, p in
            guard collection == nil else { return }
            if case .biblio(let k)? = p.last { aig?.bibliothequeVue = k } else { aig?.bibliothequeVue = nil }
        }
        // `#collection=<id>`, `#bibliotheque=<id>` (U19) : le lieu s'ouvre, seul.
        .onChange(of: aig?.collection, initial: true) { _, c in
            guard collection == nil, let c else { return }
            aig?.collection = nil
            ouvrir(.collection(c))
        }
        .onChange(of: aig?.bibliothequeOuverte, initial: true) { _, k in
            guard collection == nil, let k, groupes.contains(where: { $0.cle == k }) else { return }
            aig?.bibliothequeOuverte = nil
            if groupes.count > 1 { ouvrir(.biblio(k)) }
        }
        // Une bibliothèque quittée pendant qu'on y est : retour à la racine (`renderCatalogue` : « bibliothèque disparue »).
        .onChange(of: groupes.map(\.cle)) { _, cles in
            if pile.contains(where: { if case .biblio(let k) = $0 { !cles.contains(k) } else { false } }) {
                pile = []; chemin = NavigationPath()
            }
        }
    }

    private func ouvrir(_ l: LieuBib) {
        choix = nil
        pile = [l]
        var p = NavigationPath(); p.append(l); chemin = p
    }

    @ViewBuilder private func racine(_ groupes: [GroupeBibliotheque]) -> some View {
        if let collection { ListeBibliotheque(contexte: Filtre(collection: collection)) }
        else if groupes.count == 1 { ListeBibliotheque(contexte: Filtre()) }
        else { RacineBibliotheques(groupes: groupes) }
    }

    @ViewBuilder private func page(_ l: LieuBib, _ groupes: [GroupeBibliotheque]) -> some View {
        if case .biblio(let k) = l, !groupes.contains(where: { $0.cle == k }) {
            CarteVide(titre: "Cette bibliothèque n’est plus sur l’appareil").carteVidePosee()
        } else { ListeBibliotheque(contexte: l.contexte) }
    }
}

/// En large, l'élément ouvert à côté de la liste, et de quoi en ouvrir un autre ; nil dans un parcours.
struct ChoixCote: Sendable {
    let id: String?
    let ouvrir: @MainActor (String) -> Void
    init(id: String?, _ ouvrir: @escaping @MainActor (String) -> Void) { self.id = id; self.ouvrir = ouvrir }
}

extension EnvironmentValues {
    @Entry var choixCote: ChoixCote? = nil
}

/// `libWho` : « vous seul » pour Perso ; pour une bibliothèque partagée, le rôle qu'on y a.
func sousLigne(_ g: GroupeBibliotheque) -> String {
    guard let r = g.role else { return "vous seul" }
    return "partagée\u{00A0}· " + r.mot.lowercased()
}

/// La page des bibliothèques (A1147) : « Tout », « À traiter », puis chacune, qui dit avec qui.
struct RacineBibliotheques: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(Synchronisation.self) private var synchro
    @Environment(Compte.self) private var compte
    let groupes: [GroupeBibliotheque]
    @State private var creation = EtatCreation()
    @State private var gererCategories = false
    @State private var gererBib: GroupeBibliotheque?
    @State private var mesCollections = false
    @State private var requete = ""

    var body: some View {
        let cherche = !requete.trimmingCharacters(in: .whitespaces).isEmpty
        List {
            if cherche {
                ResultatsRecherche(requete: requete, contexte: nil)
            } else {
                // Le compte arrive : ces nombres ne sont pas encore les bons (A2111).
                if synchro.arrive { LigneReception(vide: false).rangeeNue() }
                Section {
                    NavigationLink(value: LieuBib.tout(aTraiter: false)) {
                        RangeeBib(titre: "Tout", icone: "list.bullet", sous: "Aides et protocoles", n: groupes.reduce(0) { $0 + $1.nombre })
                    }
                    NavigationLink(value: LieuBib.tout(aTraiter: true)) {
                        RangeeBib(titre: "À traiter", icone: "checklist", sous: "À relire, à revérifier, brouillons",
                                  n: groupes.reduce(0) { $0 + $1.aTraiter })
                    }
                }
                .rangeePWA()
                Section {
                    ForEach(groupes) { g in
                        NavigationLink(value: LieuBib.biblio(g.cle)) {
                            RangeeBib(titre: g.nom, icone: g.partagee ? "person.2" : "person", sous: sousLigne(g), n: g.nombre)
                        }
                    }
                } header: { Intertitre("Vos bibliothèques").teteDeListe() }
                .rangeePWA()
            }
        }
        .listeDeLieu()
        .champPartout($requete)
        .hautDeLieu()
        .titreDeLieu("Bibliothèques")
        .toolbar {
            ToolbarItem(placement: .primaryAction) { BoutonCreer(etat: $creation) }
            #if os(iOS)
            ToolbarSpacer(.fixed, placement: .primaryAction)
            #endif
            ToolbarItem(placement: .primaryAction) {
                Menu("Plus", systemImage: "ellipsis") {
                    let partagees = groupes.filter(\.partagee)
                    if !partagees.isEmpty {
                        Menu("Gérer une bibliothèque", systemImage: "books.vertical") {
                            ForEach(partagees) { g in Button(g.nom) { gererBib = g } }
                        }
                    }
                    Button("Gérer les catégories", systemImage: "tag") { gererCategories = true }
                    Button("Mes collections", systemImage: "folder") { mesCollections = true }
                }
            }
        }
        .navigationDestination(isPresented: $mesCollections) { CollectionsView() }
        .sheet(isPresented: $gererCategories) { CategoriesView().couvreLaFenetre() }
        .sheet(item: $gererBib) { g in GererBibliothequeView(compte: compte, groupe: g) {}.couvreLaFenetre() }
        .modifier(PresenterCreation(etat: $creation))
    }
}

/// `ctgRowHtml` : l'icône, le nom, avec qui, et le nombre.
struct RangeeBib: View {
    let titre: String
    var icone: String
    var sous: String = ""
    var n: Int
    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icone).font(.system(size: 20)).foregroundStyle(Color.Contrat.act)
                .frame(width: 28).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(titre).font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
                if !sous.isEmpty { Text(sous).font(.ui(Mesure.tMeta, .regular)).foregroundStyle(Color.Contrat.ink2) }
            }
            .motsEntiers(titre, .ui(Mesure.tItem, .semibold))   // le nom et sa sous-ligne ensemble (A2111)
            .multilineTextAlignment(.leading)
            Text("\(n)").font(.mono(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2)
        }
        .padding(.vertical, 6)
        // Le nom seul en libellé (on le dit, on le vise) ; le compte et la sous-ligne en valeur.
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(titre)
        .accessibilityValue("\(n) élément\(n > 1 ? "s" : "")" + (sous.isEmpty ? "" : ", " + sous))
    }
}

/// Une rangée de la liste. UNE vue par élément, quelle que soit sa forme : avec un `if` directement dans la boucle, la liste
/// fabriquait toutes les rangées pour les compter, à chaque changement (A2136 ; la même cause qu'A2146 dans la recherche).
private struct RangeeDeListe: View {
    let element: Element
    let montrerCategorie: Bool
    let montrerBibliotheque: Bool
    /// En sélection, cochée ou non ; nil hors sélection.
    let choisie: Bool?
    let cote: ChoixCote?
    let basculer: @MainActor () -> Void

    var body: some View {
        let r = RangeeElement(element: element, montrerCategorie: montrerCategorie, montrerBibliotheque: montrerBibliotheque)
        let ici = choisie == nil && cote?.id == element.id
        HStack(spacing: 0) {
            if let choisie {
                Button(action: basculer) {
                    HStack(spacing: 12) {
                        Image(systemName: choisie ? "checkmark.circle.fill" : "circle").font(.system(size: 24))
                            .foregroundStyle(choisie ? Color.Contrat.act : Color.Contrat.ctlLine).accessibilityHidden(true)
                        r
                    }
                    .frame(maxWidth: .infinity, alignment: .leading).contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(choisie ? .isSelected : [])
            } else if let cote {
                Button { cote.ouvrir(element.id) } label: { r.frame(maxWidth: .infinity, alignment: .leading).contentShape(.rect) }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(ici ? .isSelected : [])
                    .glissable(element.id)
            } else {
                NavigationLink(value: element.id) { r }.glissable(element.id)
            }
        }
        .listRowBackground(ici ? Color.Contrat.act.opacity(0.12) : Color.Contrat.work)
        // En sélection, ni menu ni balayage.
        .actionsElement([element.id], actives: choisie == nil)
    }
}

/// LA LISTE D'UN LIEU : une bibliothèque, « Tout », une collection. En tête, ce qu'on montre (Tout · Aides · Protocoles) et
/// le bouton des filtres ; un filtre est toujours DIT, en puce qui se retire. Dans une bibliothèque, les catégories sont des
/// groupes qui se replient ; ailleurs, une liste où chaque rangée dit sa bibliothèque.
struct ListeBibliotheque: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(PartageApp.self) private var partage
    @Environment(Synchronisation.self) private var synchro
    @Environment(Compte.self) private var compte
    @Environment(Aiguillage.self) private var aig: Aiguillage?
    @Environment(\.choixCote) private var cote
    @Environment(\.dismiss) private var retour
    #if os(iOS)
    @Environment(\.horizontalSizeClass) private var classe
    private var etroit: Bool { classe == .compact }
    #else
    private let etroit = false
    #endif
    let contexte: Filtre
    @State private var filtre: Filtre
    @State private var avecTaches = false
    @State private var repliees: Set<String> = []
    @State private var requete = ""
    @State private var enSelection = false
    @State private var selection: Set<String> = []
    @State private var creation = EtatCreation()
    @State private var gererCategories = false
    @State private var gererBib: GroupeBibliotheque?
    @State private var exporter = false
    @State private var aSupprimer = false
    @State private var nouvelleCollection = false
    @State private var nomCollection = ""
    @State private var renommer = false
    @State private var supprimerCollection = false
    @State private var ongletsMasques = false
    @State private var mesCollections = false

    init(contexte: Filtre) {
        self.contexte = contexte
        _filtre = State(initialValue: Filtre(aTraiter: contexte.aTraiter))
    }

    // MARK: Le lieu

    private var une: Bool { bibliotheque.partagees.isEmpty }
    /// La seule bibliothèque EST la page du lieu (A2054) : titre sur la ligne des boutons, sans « Vous seul » dessous.
    private var estLieu: Bool { une && contexte == Filtre() }
    @Environment(\.dynamicTypeSize) private var tailleTexte
    private var laCollection: CollectionPerso? { bibliotheque.collection(contexte.collection) }
    /// La bibliothèque du lieu ("" = Perso) ; nil dans « Tout » et dans une collection.
    private var cle: String? { contexte.collection != nil ? nil : contexte.bibliotheque ?? (une ? "" : nil) }
    private var groupe: GroupeBibliotheque? {
        cle.flatMap { k in bibliotheque.catalogue.groupes(partagees: bibliotheque.partagees).first { $0.cle == k } }
    }
    private var titre: String {
        if contexte.collection != nil { return laCollection?.nom ?? "Collection" }
        return une ? "Bibliothèque" : groupe?.nom ?? "Tout"
    }
    private var avecQui: String {
        if let c = laCollection { return "Votre collection\u{00A0}· \(bibliotheque.catalogue.elements(de: c).count)" }
        return une ? "Vous seul" : groupe.map { sousLigne($0) } ?? "Toutes vos bibliothèques"
    }
    private var ecrit: Bool { cle.map { $0.isEmpty || bibliotheque.peutModifier($0) } ?? true }
    /// L'espace où « Créer » range : la bibliothèque du lieu si l'on peut y écrire ; sinon Perso.
    private var espaceCreer: String? { cle.flatMap { !$0.isEmpty && bibliotheque.peutModifier($0) ? $0 : nil } }

    private var applique: Filtre {
        Filtre(type: filtre.type, categorie: filtre.categorie, collection: contexte.collection, aTraiter: filtre.aTraiter,
               bibliotheque: contexte.bibliotheque)
    }
    private func porteTaches(_ e: Element) -> Bool { !bibliotheque.taches(de: e.id).isEmpty }
    private var filtree: Bool { filtre != Filtre() || avecTaches }

    // MARK: La page

    var body: some View {
        let _ = TraceEssai.active ? Self._printChanges() : ()
        questions(feuilles(liste))
    }

    private var liste: some View {
        let cat = bibliotheque.catalogue
        let tous = cat.liste(Filtre(collection: contexte.collection, bibliotheque: contexte.bibliotheque))
        let res = cat.liste(applique, tri: bibliotheque.tri).filter { !avecTaches || porteTaches($0.element) }
        let cherche = !requete.trimmingCharacters(in: .whitespaces).isEmpty
        let parCat = cle != nil && filtre.categorie == nil && bibliotheque.tri == .alphabetique
        let groupes = parCat ? cat.parCategorie(res) : []
        return List {
            if cherche {
                ResultatsRecherche(requete: requete, contexte: une ? nil : contexte.bibliotheque)
            } else {
                if synchro.arrive && !tous.isEmpty { LigneReception(vide: false).rangeeNue() }
                if !tous.isEmpty { filtres(tous.map(\.element)) }
                if res.isEmpty { vide(tous.isEmpty) }
                else if parCat {
                    ForEach(groupes, id: \.categorie?.id) { g in
                        let k = g.categorie?.id ?? ""
                        let plie = repliees.contains(k)
                        Section {
                            if !plie { ForEach(g.resultats) { rangee($0.element, sansCategorie: true) } }
                        } header: { enTete(g.categorie, g.resultats.count, k, plie) }
                        .rangeePWA()
                    }
                } else {
                    Section { ForEach(res) { rangee($0.element, sansCategorie: false) } }.rangeePWA()
                }
                absents(tous.count)
            }
        }
        .listeDeLieu()
        // Une même taille pour tous les noms de la liste (motsEntiers lit le mot le plus long de la LISTE).
        .environment(\.motsEntiersReference, MotsEntiersVue.plusLong(res.map(\.element.titre)))
        .champPartout($requete)
        .navigationTitle(enSelection ? (selection.isEmpty ? "Choisissez" : "\(selection.count) choisi\(selection.count > 1 ? "s" : "")") : titre)
        #if os(iOS)
        .toolbarTitleDisplayMode(enSelection ? .inline : estLieu && !tailleTexte.isAccessibilitySize ? .inlineLarge : .large)
        .contentMargins(.top, estLieu ? 8 : nil, for: .scrollContent)
        .navigationBarBackButtonHidden(enSelection)
        // En sélection, la barre d'onglets cède la place aux actes (comme Photos).
        .toolbar(enSelection && etroit ? .hidden : .automatic, for: .tabBar)
        #endif
        .navigationSubtitle(enSelection || estLieu ? "" : avecQui)
        .toolbar { barre(res, groupes.map { $0.categorie?.id ?? "" }) }
        .safeAreaInset(edge: .bottom, spacing: 0) { if enSelection { barreSelection } }
        .onChange(of: enSelection) { _, s in masquerOnglets(s) }
        .onDisappear { if enSelection { finirSelection() }; masquerOnglets(false) }
    }

    private func feuilles(_ v: some View) -> some View {
        v
        .navigationDestination(isPresented: $mesCollections) { CollectionsView() }
        .sheet(isPresented: $gererCategories) { CategoriesView(espace: cle).couvreLaFenetre() }
        .sheet(item: $gererBib) { g in GererBibliothequeView(compte: compte, groupe: g) { retour() }.couvreLaFenetre() }
        .modifier(PresenterCreation(etat: $creation))
        .modifier(ConfirmationSuppression(ids: Array(selection), presente: $aSupprimer) { finirSelection() })
        // A392 : l’export d’une sélection (aides et protocoles choisis).
        .modifier(ExportAides(ids: Array(selection), base: "aides-cognitives", presente: $exporter))
    }

    private func questions(_ v: some View) -> some View {
        v
        .alert("Nouvelle collection", isPresented: $nouvelleCollection) {
            TextField("Nom", text: $nomCollection)
            Button("Annuler", role: .cancel) { nomCollection = "" }
            Button("Créer") { bibliotheque.creerCollection(nomCollection, ids: Array(selection)); nomCollection = ""; finirSelection() }
        }
        .alert("Renommer la collection", isPresented: $renommer) {
            TextField("Nom", text: $nomCollection)
            Button("Annuler", role: .cancel) { nomCollection = "" }
            Button("Renommer") { if let c = laCollection { bibliotheque.renommerCollection(c.id, nomCollection) }; nomCollection = "" }
        }
        // U35 : supprimer une collection se confirme, comme la PWA, en la nommant.
        .alert("Supprimer la collection « \(laCollection?.nom ?? "") » ?", isPresented: $supprimerCollection) {
            Button("Supprimer", role: .destructive) { if let c = laCollection { retour(); bibliotheque.supprimerCollection(c.id) } }
            Button("Annuler", role: .cancel) {}
        } message: { Text("Les aides et les protocoles qu’elle range restent dans leur bibliothèque.") }
    }

    private func finirSelection() { enSelection = false; selection = [] }
    /// En sélection, la page prend la place des onglets : le bandeau de session se pose sous les actes.
    private func masquerOnglets(_ v: Bool) {
        guard v != ongletsMasques, let aig, etroit || !v else { return }
        ongletsMasques = v
        aig.sansOnglets = max(0, aig.sansOnglets + (v ? 1 : -1))
    }

    // MARK: Les filtres

    @ViewBuilder private func filtres(_ tous: [Element]) -> some View {
        @Bindable var b = bibliotheque
        let n = tous.filter { Revision.aTraiter($0.commun) }.count
        let t = tous.filter(porteTaches).count
        Section {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 10) {
                    Picker("Type", selection: $filtre.type) {
                        Text("Tout").tag(TypeMontre.tout)
                        Text("Aides").tag(TypeMontre.aides)
                        Text("Protocoles").tag(TypeMontre.protocoles)
                    }
                    .pickerStyle(.segmented).labelsHidden().controlSize(.large)
                    #if os(macOS)
                    .fixedSize()   // le segmenté du Mac ne s'étire pas : dans un cadre, il se centrait loin du filtre
                    #else
                    .frame(maxWidth: 480)   // trois mots : au-delà, un segment n'est plus qu'un aplat (A2056)
                    #endif
                    Menu {
                        Section("Montrer") {
                            Toggle("À traiter\u{00A0}· \(n)", isOn: $filtre.aTraiter)
                            Toggle("Avec des tâches\u{00A0}· \(t)", isOn: $avecTaches)
                            Picker("Catégorie", selection: $filtre.categorie) {
                                Text("Toutes les catégories").tag(String?.none)
                                ForEach(categoriesDuLieu(tous)) { c in Text(c.nom).tag(String?.some(c.id)) }
                                Text("Sans catégorie").tag(String?.some(""))
                            }
                            .pickerStyle(.menu)
                        }
                        Section("Trier") {
                            Picker("Trier", selection: $b.tri) {
                                Text(cle != nil && filtre.categorie == nil ? "Par catégorie" : "De A à Z").tag(Tri.alphabetique)
                                Text("Récentes d’abord").tag(Tri.recentes)
                            }
                            .pickerStyle(.inline).labelsHidden()
                        }
                    } label: {
                        Image(systemName: "line.3.horizontal.decrease").font(.system(size: 18, weight: .medium))
                            .foregroundStyle(filtree ? Color.Contrat.onPrimary : Color.Contrat.act)
                            .frame(width: 44, height: 44)
                            .background(filtree ? Color.Contrat.act : Color.Contrat.work, in: .circle)
                            .contentShape(.circle)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Filtrer et trier")
                    .accessibilityValue(filtree ? "filtres actifs" : "")
                }
                if filtre.aTraiter || avecTaches || filtre.categorie != nil {
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 8) { puces }
                        VStack(alignment: .leading, spacing: 8) { puces }
                    }
                }
            }
        }
        .listRowBackground(Color.clear)
        .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 0))
        .listRowSeparator(.hidden)
    }

    private func categoriesDuLieu(_ tous: [Element]) -> [Categorie] {
        let ids = Set(tous.map(\.commun.categorie))
        return bibliotheque.catalogue.categories.filter { ids.contains($0.id) }
    }

    @ViewBuilder private var puces: some View {
        if filtre.aTraiter { puce("À traiter") { filtre.aTraiter = false } }
        if avecTaches { puce("Avec des tâches") { avecTaches = false } }
        if let c = filtre.categorie {
            puce(c.isEmpty ? "Sans catégorie" : bibliotheque.categorie(c)?.nom ?? "Catégorie") { filtre.categorie = nil }
        }
    }

    private func puce(_ t: String, _ retirer: @escaping () -> Void) -> some View {
        Button(action: retirer) {
            HStack(spacing: 6) { Text(t); Image(systemName: "xmark").font(.system(size: 11, weight: .bold)) }
                .modifier(Puce(on: true))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Retirer le filtre « \(t) »")
    }

    // MARK: Les rangées

    private func enTete(_ c: Categorie?, _ n: Int, _ k: String, _ plie: Bool) -> some View {
        let nom = c?.nom ?? "Sans catégorie"
        return Button {
            withAnimation(Mouvement.moyen) { if plie { repliees.remove(k) } else { repliees.insert(k) } }
        } label: {
            HStack(spacing: 8) {
                if let c { PointCategorie(couleur: c.couleur).frame(width: 10, height: 10).accessibilityHidden(true) }
                Text(nom).font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink).multilineTextAlignment(.leading)
                Text("\(n)").font(.mono(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2)
                Spacer(minLength: 8)
                Image(systemName: "chevron.down").font(.system(size: 13, weight: .semibold)).foregroundStyle(Color.Contrat.ink2)
                    .rotationEffect(.degrees(plie ? -90 : 0)).accessibilityHidden(true)
            }
            .frame(minHeight: 44)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .textCase(nil)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(nom)
        .accessibilityValue("\(n) élément\(n > 1 ? "s" : ""), \(plie ? "replié" : "déplié")")
        .accessibilityAddTraits([.isHeader, .isButton])
    }

    private func rangee(_ e: Element, sansCategorie: Bool) -> some View {
        RangeeDeListe(element: e, montrerCategorie: !sansCategorie, montrerBibliotheque: cle == nil,
                      choisie: enSelection ? selection.contains(e.id) : nil, cote: cote) { selection.formSymmetricDifference([e.id]) }
    }

    /// Deux états vides séparés (A1107, A1149) : rien ne correspond, ou rien n'est encore là.
    @ViewBuilder private func vide(_ rien: Bool) -> some View {
        Section {
            if !rien {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Rien ne correspond à ces filtres.").foregroundStyle(Color.Contrat.ink2)
                    Button("Tout effacer") { filtre = Filtre(); avecTaches = false }
                        .buttonStyle(.plain).foregroundStyle(Color.Contrat.act).fontWeight(.semibold).frame(minHeight: 44)
                }
                .font(.ui(Mesure.tItem, .regular))
                .rangeePWA()
            } else if bibliotheque.bloques.contains("aides.json") {
                CarteVide(titre: "Déverrouillez l’appareil pour retrouver vos aides", phrase: "Rien n’est effacé.").rangeeNue()
            } else if synchro.arrive {
                LigneReception(vide: true).rangeeNue()   // le compte arrive : pas « Rien ici » (A2097)
            } else if contexte.collection != nil {
                CarteVide(titre: "Collection vide", phrase: "Maintenez une aide ou un protocole, puis « Collection ».")
                    .rangeeNue()
            } else {
                CarteVide(titre: "Rien ici pour l’instant",
                          phrase: ecrit ? "Créez une aide ou un protocole, ou importez un fichier." : "Ses éditeurs n’y ont encore rien rangé.") {
                    if ecrit { BoutonCreer(etat: $creation, bibliotheque: espaceCreer, mot: true).padding(.top, 8) }
                }
                .rangeeNue()
            }
        }
    }

    @ViewBuilder private func absents(_ presents: Int) -> some View {
        if let c = laCollection, c.ids.count > presents {
            let n = c.ids.count - presents
            Text("\(n) élément\(n > 1 ? "s" : "") indisponible\(n > 1 ? "s" : "") (supprimé\(n > 1 ? "s" : "") ou retiré\(n > 1 ? "s" : "")).")
                .font(.ui(Mesure.tMeta, .regular)).foregroundStyle(Color.Contrat.ink2)
                .rangeeNue()
        }
    }

    // MARK: Les barres

    @ToolbarContentBuilder private func barre(_ res: [Resultat], _ cats: [String]) -> some ToolbarContent {
        if enSelection {
            ToolbarItem(placement: .cancellationAction) { Button("Annuler") { finirSelection() } }
            ToolbarItem(placement: .primaryAction) {
                let tous = !res.isEmpty && res.allSatisfy { selection.contains($0.id) }
                Button(tous ? "Aucun" : "Tous") { selection = tous ? [] : Set(res.map(\.id)) }
            }
        } else {
            if ecrit {
                ToolbarItem(placement: .primaryAction) {
                    BoutonCreer(etat: $creation, categorie: bibliotheque.categoriePourCreer(filtre.categorie, dans: espaceCreer),
                                bibliotheque: espaceCreer)
                }
                #if os(iOS)
                ToolbarSpacer(.fixed, placement: .primaryAction)
                #endif
            }
            ToolbarItem(placement: .primaryAction) {
                Menu("Plus", systemImage: "ellipsis") { menuPlus(res, cats) }
            }
        }
    }

    @ViewBuilder private func menuPlus(_ res: [Resultat], _ cats: [String]) -> some View {
        Button("Choisir plusieurs éléments", systemImage: "checkmark.circle") { selection = []; enSelection = true }.disabled(res.isEmpty)
        if !cats.isEmpty {
            let ouvertes = cats.contains { !repliees.contains($0) }
            Button(ouvertes ? "Replier les catégories" : "Déplier les catégories", systemImage: "list.bullet.indent") {
                withAnimation(Mouvement.moyen) { repliees = ouvertes ? Set(cats) : [] }
            }
        }
        Divider()
        if let c = laCollection {
            Button(c.enTete ? "Ne plus garder en tête de l’accueil" : "Garder en tête de l’accueil", systemImage: c.enTete ? "pin.slash" : "pin") {
                bibliotheque.basculerEnTete(c.id)
            }
            Button("Renommer la collection…", systemImage: "pencil") { nomCollection = c.nom; renommer = true }
            Divider()
            Button("Supprimer la collection…", systemImage: "trash", role: .destructive) { supprimerCollection = true }.tint(Color.Contrat.crit)
        } else if cle != nil {
            if ecrit { Button("Gérer les catégories", systemImage: "tag") { gererCategories = true } }
            if let g = groupe, g.partagee {
                Button(g.role == .administrateur ? "Gérer la bibliothèque" : "Voir les membres", systemImage: "person.2") { gererBib = g }
            }
        }
        if une && contexte.collection == nil {
            Button("Mes collections", systemImage: "folder") { mesCollections = true }
        }
    }

    /// Les actes sur ce qu'on a choisi : Collection, Exporter, Plus. « Supprimer… » garde une étape de plus (A599).
    private var barreSelection: some View {
        let ids = Array(selection)
        return VStack(spacing: 0) {
            HStack(spacing: 0) {
                Menu {
                    // U17 : quand tous les éléments choisis y sont déjà, le geste RETIRE — le menu le dit.
                    ForEach(bibliotheque.collections) { c in
                        let tous = !ids.isEmpty && ids.allSatisfy(c.ids.contains)
                        Button(tous ? "Retirer de « \(c.nom) »" : c.nom, systemImage: tous ? "checkmark" : "folder") {
                            bibliotheque.basculer(ids, dans: c.id); finirSelection()
                        }
                    }
                    Divider()
                    Button("Nouvelle collection…", systemImage: "plus") { nouvelleCollection = true }
                } label: { acte("Collection", "folder.badge.plus") }
                Button { exporter = true } label: { acte("Exporter", "square.and.arrow.up") }
                Menu {
                    // Les seuls éléments modifiables se rangent ; ceux d'une bibliothèque en lecture seule sont dits écartés (U1).
                    let mod = bibliotheque.modifiables(ids)
                    if mod.count < ids.count {
                        Text("\(ids.count - mod.count) en lecture seule, laissé\(ids.count - mod.count > 1 ? "s" : "") à sa place")
                    }
                    if !mod.isEmpty {
                        Menu("Ranger dans une catégorie", systemImage: "tag") {
                            ForEach(bibliotheque.categoriesPourRanger(mod)) { c in
                                Button(c.nom) { bibliotheque.ranger(mod, dans: c.id); finirSelection() }
                            }
                            Divider()
                            Button("Sans catégorie") { bibliotheque.ranger(mod, dans: ""); finirSelection() }
                        }
                        Divider()
                        Button("Supprimer…", systemImage: "trash", role: .destructive) { aSupprimer = true }.tint(Color.Contrat.crit)
                    }
                } label: { acte("Plus", "ellipsis") }
                .accessibilityLabel("Autres actions")
            }
            .buttonStyle(.plain)
            .disabled(ids.isEmpty)
            .padding(.horizontal, 8)
            .glassEffect(.regular, in: .capsule)
            .frame(maxWidth: 480)
            .padding(.horizontal, 16).padding(.vertical, 8)
            if etroit && BandeauSession.utile(bibliotheque, partage) { BandeauFlottant() }
        }
        // Une barre : bornée, comme celles du système ; aucun mot coupé.
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }

    private func acte(_ mot: String, _ icone: String) -> some View {
        VStack(spacing: 3) {
            Image(systemName: icone).font(.system(size: 20)).frame(height: 24)
            Text(mot).font(.ui(Mesure.tCap, .regular))
        }
        .foregroundStyle(selection.isEmpty ? Color.Contrat.ink3 : Color.Contrat.act)
        .frame(maxWidth: .infinity, minHeight: 56)
        .contentShape(.rect)
    }
}

extension View {
    /// L'intertitre d'une liste, au bord des cartes comme sur une page : le système le rentrait au bord de leur texte.
    func teteDeListe() -> some View {
        textCase(nil).listRowInsets(EdgeInsets(top: 8, leading: 0, bottom: 10, trailing: 0))
    }
    /// Une liste de lieu : groupes en cartes, sur le fond de l'app. Pas de largeur bornée ICI sur iPad : le grand titre et le champ
    /// de recherche du système restent au bord de la page, et les cartes centrées s'en écartaient (maquettes iPad 01, 02). La borne
    /// d'une grande fenêtre se pose autour de la pile entière (`colonneDeLieu`, A2056).
    func listeDeLieu() -> some View {
        #if os(iOS)
        listStyle(.insetGrouped).listSectionSpacing(.compact).listePWA()
        #else
        listStyle(.inset).listePWA().largeurBornee()
        #endif
    }
    /// Une liste sous un titre de lieu commence à 8 pt, comme l'accueil : le système laissait 47 pt vides (A2054).
    func hautDeLieu() -> some View {
        #if os(iOS)
        contentMargins(.top, 8, for: .scrollContent)
        #else
        self
        #endif
    }
    /// Une rangée sans matière, au bord de la liste.
    func rangeeNue() -> some View {
        listRowBackground(Color.clear).listRowInsets(EdgeInsets()).listRowSeparator(.hidden)
    }
    /// « Rechercher partout », en large seulement : sur iPhone, la recherche a son onglet, au pouce.
    func champPartout(_ texte: Binding<String>) -> some View { modifier(ChampPartout(texte: texte)) }
}

private struct ChampPartout: ViewModifier {
    @Binding var texte: String
    #if os(iOS)
    @Environment(\.horizontalSizeClass) private var classe
    func body(content: Content) -> some View {
        if classe == .compact { content } else {
            content.searchable(text: $texte, placement: .navigationBarDrawer(displayMode: .always), prompt: "Rechercher partout")
        }
    }
    #else
    func body(content: Content) -> some View { content.searchable(text: $texte, prompt: "Rechercher partout") }
    #endif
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
                .enPartant(enregistrer)
        }
    }

    private func enregistrer() {
        let n = nom.trimmingCharacters(in: .whitespaces)
        guard !n.isEmpty, n != categorie.nom else { return }
        bibliotheque.modifierCategorie(categorie.id, nom: n)
    }
}
