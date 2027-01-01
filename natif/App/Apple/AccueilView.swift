import SwiftUI
import AidesModele
import AidesBibliotheque
import AidesCompte
import AidesMoteur

/// L'ACCUEIL, un lanceur (A606, A911 ; dessin d'iOS, A2040 ; contenu commun à l'iPhone, l'iPad, le Mac et la PWA, A2124) :
/// « Reprendre », l'Accès direct en tuiles, les collections et ce qu'on a ouvert récemment, les catégories, les sessions.
/// En large, la recherche et « Créer » sont en tête ; au téléphone, la recherche a son bouton rond. La session en cours a
/// son bandeau.
struct AccueilView: View {
    @Environment(\.dynamicTypeSize) private var tailleTexte
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(Horloge.self) private var horloge
    @Environment(Synchronisation.self) private var synchro
    @Environment(Compte.self) private var compte
    private var premiere: PremiereOuverture { .partage }
    /// La largeur de la page : les colonnes en dépendent (une fenêtre d'iPad ou de Mac se resserre).
    @State private var largeur: CGFloat = 0
    @State private var nouvelleCollection = false
    @State private var nomCollection = ""
    @State private var creation = EtatCreation()
    @State private var repriseOuverte = false
    @State private var pdfRepris: DocOuvert?
    @State private var listeBrouillons = false
    @State private var sessionATerminer: String?
    @State private var hauteurFin: CGFloat = 0
    #if os(iOS)
    @Environment(\.horizontalSizeClass) private var classe
    private var large: Bool { classe != .compact }
    #else
    private let large = true
    #endif
    @Environment(Aiguillage.self) private var aig: Aiguillage?
    @State private var chemin = NavigationPath()
    /// Au-delà de cinq, quatre et « Toutes les collections » (A598 : celles gardées en tête d'abord).
    static let collectionsMontrees = 5

    var body: some View {
        NavigationStack(path: Binding(get: { aig?.accueil ?? chemin }, set: { if let aig { aig.accueil = $0 } else { chemin = $0 } })) {
            page
                .navigationDestination(for: String.self) { DetailElement(id: $0) }
                .navigationDestination(for: CibleSessions.self) { _ in SessionsView() }
                .navigationDestination(for: CibleCollection.self) { ListeBibliotheque(contexte: Filtre(collection: $0.id)) }
                .navigationDestination(for: CibleCollections.self) { _ in CollectionsView() }
                .navigationDestination(for: CibleSeance.self) { SeanceView(cible: $0) }
                .navigationDestination(for: CibleCategorie.self) { ListeCategorie(cible: $0) }
                .navigationDestination(for: CibleReprise.self) { c in
                    if let p = bibliotheque.protocole(c.id) {
                        ProtocoleView(protocole: p, parCarte: true).id(p.id).seRouvre(.element(p.id))
                            .onAppear { bibliotheque.ouvert(p.id); bibliotheque.aLEcran.insert(p.id) }
                            .onDisappear { bibliotheque.aLEcran.remove(p.id) }
                    }
                }
        }
        .colonneDeLieu()
        .onChange(of: aig?.creer ?? false, initial: true) { _, v in if v { aig?.creer = false; creation.aide = .neuve() } }
        .onChange(of: aig?.pdfARouvrir?.id, initial: true) { _, id in
            if id != nil, let d = aig?.pdfARouvrir { aig?.pdfARouvrir = nil; pdfRepris = d }
        }
        .pleinEcranPDF(item: $pdfRepris)
        .modifier(PresenterCreation(etat: $creation))
        .alert("Nouvelle collection", isPresented: $nouvelleCollection) {
            TextField("Nom", text: $nomCollection)
            Button("Annuler", role: .cancel) { nomCollection = "" }
            Button("Créer") {
                if let c = bibliotheque.creerCollection(nomCollection) { ouvrirCollection(c.id) }
                nomCollection = ""
            }
        }
        .sheet(isPresented: $listeBrouillons) {
            ListeBrouillons { b in listeBrouillons = false; ouvrirBrouillon(b) }.couvreLaFenetre()
        }
        .sheet(item: Binding(get: { sessionATerminer.map(IdSession.init) }, set: { sessionATerminer = $0?.id })) { x in
            // L'aide telle que sa session la voit (minuteurs et compteurs ajoutés en session compris), comme SessionView.
            if let a = bibliotheque.aideEnSession(x.id), let s = bibliotheque.session(pour: a) {
                FinSession(aide: a, session: s, hauteur: { hauteurFin = $0 }) {
                    sessionATerminer = nil
                    horloge.retirer(a.id)
                    bibliotheque.terminer(a)
                    Alarmes.reconcilier(bibliotheque)
                    ActiviteEnDirect.suivre(bibliotheque)   // finit si c'était la sienne ; l'autre session vive garde la sienne
                }
                .presentationDetents([.height(max(240, hauteurFin)), .large])
                .presentationDragIndicator(.hidden)
            }
        }
    }

    private var page: some View {
        let cat = bibliotheque.catalogue
        let enCours = bibliotheque.visibles.filter { bibliotheque.session(pour: $0) != nil }
        let visibles = cat.visibles
        let repr = bibliotheque.aReprendre, entrees = entreesReprise(repr)
        let bro = bibliotheque.brouillonCourant
        return ScrollView {
            VStack(alignment: .leading, spacing: Mesure.gapSection) {
                if large { enTete }
                // Le disque a quelque chose à dire (seule exception au « aucun bandeau » d'A908 : un état du système, pas une annonce).
                if !bibliotheque.illisibles.isEmpty {
                    // Un fichier n'a pas pu être relu : il est gardé à part, jamais remplacé.
                    noticeDisque("Une partie de vos données n’a pas pu être relue (\(bibliotheque.illisibles.joined(separator: ", "))). Le fichier est gardé à part sur l’appareil, rien n’a été effacé.")
                }
                // A2052 : présents, mais pas encore lisibles. Rien n'est réécrit avant de les avoir relus.
                if !bibliotheque.bloques.isEmpty && !aidesBloquees {
                    noticeDisque("Une partie de vos données attend que l’appareil soit déverrouillé. Rien n’est effacé.")
                }
                if let mot = bibliotheque.alerteEcriture {
                    noticeDisque(mot.hasPrefix("△ ") ? String(mot.dropFirst(2)) : mot) { bibliotheque.alerteVue() }
                }
                // Un compte qui arrive se dit : ce n'est pas une bibliothèque vide (A2097).
                LigneReception(vide: visibles.isEmpty)
                // Une seule session : le bandeau du bas la porte. Plusieurs : on choisit laquelle, ici.
                if enCours.count > 1 {
                    groupe("Sessions en cours") { RangeesSessions(aides: enCours, large: large, aTerminer: $sessionATerminer) }
                }
                if !entrees.isEmpty || bro != nil { reprendre(entrees, bro) }
                if aidesBloquees {
                    // Pas une bibliothèque vide : elle est là, chiffrée jusqu'au déverrouillage.
                    CarteVide(titre: "Déverrouillez l’appareil pour retrouver vos aides",
                              phrase: "Elles y sont, protégées jusqu’au premier déverrouillage. Rien n’est effacé.") { EmptyView() }
                } else if visibles.isEmpty && synchro.arrive {
                    EmptyView()   // `LigneReception`, au-dessus, dit ce qui vient
                } else if visibles.isEmpty {
                    vide
                } else {
                    lanceur(cat, visibles, repr)
                }
            }
            .padding(.horizontal, large ? 20 : 16)
            .padding(.top, 8)
            .padding(.bottom, 32)
            .frame(maxWidth: 1100)
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { largeur = $0 }
            .frame(maxWidth: .infinity)
        }
        .background(Color.Contrat.amb)
        .titreDeLieu("Accueil")
        #if os(iOS)
        .toolbar {
            // En large, la marque est en tête de la barre latérale.
            if !large {
                ToolbarItem(placement: .primaryAction) {
                    LogoMarque(taille: 32).foregroundStyle(Color.Contrat.ink)
                }
                .sharedBackgroundVisibility(.hidden)   // une marque, pas un bouton : pas de verre
            }
        }
        #endif
    }

    private var aidesBloquees: Bool { bibliotheque.bloques.contains("aides.json") && bibliotheque.catalogue.visibles.isEmpty }

    private func noticeDisque(_ mot: String, vu: (() -> Void)? = nil) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Label { Text(mot) } icon: { Image(systemName: "exclamationmark.triangle.fill") }
                .frame(maxWidth: .infinity, alignment: .leading)
            if let vu {
                Button("Masquer", systemImage: "xmark", action: vu).labelStyle(.iconOnly)
                    .frame(width: 44, height: 44).contentShape(.rect).padding(-10)
            }
        }
        .font(.ui(Mesure.tBody, .regular))
        .foregroundStyle(Color.Contrat.warn)
        .padding(Mesure.cardPad)
        .background(Color.Contrat.warnSoft, in: .rect(cornerRadius: Mesure.cardR))
    }

    // MARK: En tête (large)

    /// La recherche et « Créer », comme en tête de l'accueil de la PWA. Le champ est une porte : il ouvre la recherche, le
    /// curseur déjà dedans.
    private var enTete: some View {
        HStack(spacing: 12) {
            Button { aig?.lieu = .recherche; aig?.chercher += 1 } label: {
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass").font(.system(size: 16, weight: .medium)).accessibilityHidden(true)
                    Text("Rechercher une aide, un protocole…").font(.ui(Mesure.tItem, .regular)).lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .foregroundStyle(Color.Contrat.ink2)
                .padding(.horizontal, 18).frame(minHeight: Mesure.btnHS)
                .background(Color.Contrat.work, in: .capsule)
                .overlay(Capsule().strokeBorder(Color.Contrat.lineStrong, lineWidth: 1))
                .contentShape(.capsule)
            }
            .buttonStyle(.appui())
            BoutonCreer(etat: $creation, mot: true).controlSize(.small).fixedSize()
        }
    }

    // MARK: Ce que la bibliothèque contient

    @ViewBuilder private func lanceur(_ cat: Catalogue, _ visibles: [Element], _ repr: [AReprendre]) -> some View {
        let direct = cat.accesDirect
        // Ni ce qui est épinglé ni ce que « Reprendre » montre déjà (A1539).
        let deja = Set(repr.filter { $0.lecture.k == .protocole }.map(\.lecture.id)).union(direct.map(\.id))
        let recents = Array(cat.recents(deja.count + 5).filter { !deja.contains($0.id) }.prefix(large ? 4 : 5))
        let collections = bibliotheque.collections.filter(\.enTete) + bibliotheque.collections.filter { !$0.enTete }
        // Les catégories ne paraissent que si elles mènent ailleurs que l'écran (A1367).
        let categories = visibles.count > direct.count + recents.count ? cat.categoriesParNom : []
        let neuve = visibles.count <= 2 && collections.isEmpty

        accesDirect(direct, neuve: neuve)
        if large && largeur >= 560 && !tailleTexte.isAccessibilitySize && !collections.isEmpty && !recents.isEmpty {
            HStack(alignment: .top, spacing: 16) {
                groupeCollections(collections, cat).frame(maxWidth: .infinity)
                groupeRecents(recents).frame(maxWidth: .infinity)
            }
        } else {
            if !collections.isEmpty { groupeCollections(collections, cat) }
            if !recents.isEmpty { groupeRecents(recents) }
        }
        if categories.count > 1 { groupeCategories(categories) }
        if neuve {
            groupe("Faites-en votre bibliothèque") {
                portes {
                    porteCreer
                    porteImporter
                    PorteAccueil(titre: "Nouvelle collection", phrase: "Ranger ce que vous ouvrez ensemble", icone: "folder", haute: portesHautes) {
                        nouvelleCollection = true
                    }
                }
            }
            if !compte.connecte { rangeeCompte }
        }
        rangeeSessions
    }

    private var rangeeSessions: some View {
        NavigationLink(value: CibleSessions()) {
            // Étroit, les mots passent sous le titre : à droite, ils se coupaient (« historique, rejo… »).
            RangeeListe(titre: "Sessions", icone: "clock.arrow.circlepath", valeur: large ? "historique, rejoindre" : "",
                        resume: large ? "" : "historique, rejoindre").carte()
        }
        .buttonStyle(.appui())
    }

    @ViewBuilder private func accesDirect(_ direct: [Element], neuve: Bool) -> some View {
        let indice = "Maintenez une aide ou un protocole pour le garder ici."
        groupe("Accès direct", nombre: direct.count) {
            if direct.isEmpty {
                IndiceAccesDirect(mot: indice)
            } else {
                LazyVGrid(columns: grille, spacing: 12) {
                    ForEach(direct) { e in
                        NavigationLink(value: e.id) { TuileElement(element: e) }
                            .buttonStyle(.appui())
                            .actionsElement([e.id])
                            .glissable(e.id)
                    }
                    // La place libre de la rangée dit comment la remplir.
                    if neuve && large && direct.count < colonnesTuiles { IndiceAccesDirect(mot: indice) }
                }
            }
        }
    }

    private func groupeCollections(_ L: [CollectionPerso], _ cat: Catalogue) -> some View {
        let tropNombreuses = L.count > Self.collectionsMontrees
        return groupe("Collections") {
            VStack(spacing: 0) {
                ForEach(Array(L.prefix(tropNombreuses ? 4 : Self.collectionsMontrees).enumerated()), id: \.element.id) { i, c in
                    if i > 0 { FiletRangee(retrait: Mesure.cardPad + 36) }
                    Button { ouvrirCollection(c.id) } label: {
                        RangeeListe(titre: c.nom, icone: "folder", valeur: "\(cat.elements(de: c).count)")
                    }
                    .buttonStyle(.appui())
                }
                if tropNombreuses {
                    FiletRangee(retrait: Mesure.cardPad + 36)
                    Button { pousser(CibleCollections()) } label: {
                        RangeeListe(titre: "Toutes les collections", icone: "list.bullet", valeur: "\(L.count)")
                    }
                    .buttonStyle(.appui())
                }
            }
            .carte(bord: Color.Contrat.workLine)
        }
    }

    private func groupeRecents(_ L: [Element]) -> some View {
        groupe("Ouvertes récemment") {
            VStack(spacing: 0) {
                ForEach(Array(L.enumerated()), id: \.element.id) { i, e in
                    if i > 0 { FiletRangee(retrait: Mesure.cardPad + 36) }
                    NavigationLink(value: e.id) {
                        RangeeLien {
                            Image(systemName: e.estAide ? "checklist" : "doc.text").font(.system(size: 17)).foregroundStyle(Color.Contrat.ink2)
                                .frame(width: 26, alignment: .leading).accessibilityHidden(true)
                            RangeeElement(element: e, montrerBibliotheque: false)
                        }
                    }
                    .buttonStyle(.appui())
                    .actionsElement([e.id])
                    .glissable(e.id)
                }
            }
            .carte(bord: Color.Contrat.workLine)
        }
    }

    /// Les catégories par NOM, toutes bibliothèques réunies (A1150).
    private func groupeCategories(_ L: [GroupeCategorie]) -> some View {
        groupe("Par catégorie") {
            LazyVGrid(columns: grilleCategories, spacing: 12) {
                ForEach(L) { c in
                    NavigationLink(value: CibleCategorie(cle: c.id, nom: c.nom)) {
                        HStack(spacing: 8) {
                            Text(c.nom).font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink)
                                .lineLimit(2).multilineTextAlignment(.leading)
                                .motsEntiers(c.nom, .ui(Mesure.tBody, .semibold))
                            Text("\(c.nombre)").font(.mono(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2).fixedSize()
                        }
                        .padding(.horizontal, 14).padding(.vertical, 10)
                        .frame(maxWidth: .infinity, minHeight: 44, maxHeight: .infinity)
                        .carte(bord: Color.Contrat.workLine)
                        .contentShape(.rect)
                        .accessibilityElement(children: .combine)
                    }
                    .buttonStyle(.appui())
                }
            }
        }
    }

    // MARK: Rien encore

    private var vide: some View {
        VStack(spacing: 0) {
            DessinBibliotheque().padding(.top, large ? 24 : 8).padding(.bottom, 28)
            VStack(spacing: 8) {
                Text("Commencez votre bibliothèque").font(.titre(large ? 26 : 28)).foregroundStyle(Color.Contrat.ink)
                    .accessibilityAddTraits(.isHeader)
                Text("Vos aides et vos protocoles arriveront ici, prêts à s’ouvrir même sans réseau.")
                    .font(.ui(Mesure.tItem, .regular)).foregroundStyle(Color.Contrat.ink2)
                    .frame(maxWidth: 380)
            }
            .multilineTextAlignment(.center)
            .padding(.bottom, 28)
            portes {
                porteCreer
                porteImporter
                PorteAccueil(titre: "Ajouter les 2 exemples", phrase: "Anaphylaxie et arrêt cardiaque, à modifier", icone: "books.vertical", haute: portesHautes) {
                    bibliotheque.ajouterExemples()
                }
            }
            if !compte.connecte { rangeeCompte.padding(.top, Mesure.gapGroupe) }
            // Sans rien avoir encore, on peut déjà rejoindre la session d'un collègue (comme la PWA).
            rangeeSessions.padding(.top, Mesure.gapSection)
        }
        .frame(maxWidth: .infinity)
    }

    /// En large, trois portes côte à côte ; au téléphone et au très grand texte, l'une sous l'autre.
    private var portesHautes: Bool { large && largeur >= 620 && !tailleTexte.isAccessibilitySize }
    private func portes<C: View>(@ViewBuilder _ contenu: () -> C) -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: portesHautes ? 3 : 1), spacing: 10, content: contenu)
    }
    private var porteCreer: some View {
        PorteAccueil(titre: "Créer", phrase: "Une aide ou un protocole, pas à pas", icone: "plus", haute: portesHautes) {
            creation.demande = .init(categorie: nil, bibliotheque: nil)
        }
    }
    private var porteImporter: some View {
        PorteAccueil(titre: "Importer un fichier", phrase: "Un export, du Markdown ou une page Notion", icone: "square.and.arrow.down", haute: portesHautes) {
            creation.importer = true
        }
    }
    private var rangeeCompte: some View {
        Button { premiere.versCompte = true } label: {
            RangeeListe(titre: "Vous avez déjà un compte ?", icone: "person.crop.circle", valeur: large ? "Se connecter" : "",
                        resume: large ? "Retrouvez vos aides, vos collections et vos bibliothèques" : "Retrouvez vos aides ici")
                .carte(bord: Color.Contrat.workLine)
        }
        .buttonStyle(.appui())
    }

    // MARK: Gestes

    /// En large, une collection est aussi dans la barre latérale : un toucher y mène.
    private func ouvrirCollection(_ id: String) {
        if large { aig?.lieu = .collection(id) } else { pousser(CibleCollection(id: id)) }
    }

    private func pousser(_ v: some Hashable) {
        if let aig { aig.accueil.append(v) } else { chemin.append(v) }
    }

    /// Un brouillon rouvre son éditeur : sans titre, depuis ce qui a été gardé (une aide ou un protocole neuf).
    private func ouvrirBrouillon(_ b: Brouillon) {
        switch b.k {
        case .aide:
            creation.aide = b.neuf ? bibliotheque.aideGardee(b.elementId) : bibliotheque.aide(b.elementId)
        case .protocole:
            if let p = b.neuf ? bibliotheque.protocoleGarde(b.elementId) : bibliotheque.protocole(b.elementId) {
                creation.protocole = ProtocoleAEditer(protocole: p, neuf: b.neuf)
            }
        }
    }

    /// Les lectures et, à sa place dans le temps, la révision interrompue (A1552 ; A2201).
    private func entreesReprise(_ lectures: [AReprendre]) -> [EntreeReprise] {
        guard let v = bibliotheque.seanceInterrompue else { return lectures.map(EntreeReprise.lecture) }
        return (lectures.map(EntreeReprise.lecture) + [.seance(v.seance, v.a, v.element)]).sorted { $0.at > $1.at }
    }

    /// « Reprendre » (A1539), avant l'Accès direct : les lectures arrêtées au milieu, la révision interrompue et le dernier
    /// brouillon (A1546). En large, une carte chacun, côte à côte. Au téléphone (A2148, le dessin de la PWA) : l'entrée la plus
    /// récente, les autres derrière « n autres » ; la croix paraît dépliée, ou sur une entrée seule.
    @ViewBuilder private func reprendre(_ L: [EntreeReprise], _ bro: Brouillon?) -> some View {
        let now = Date.now.timeIntervalSince1970 * 1000
        if large {
            let montrees = bro == nil ? 3 : 2
            let vues = Array(L.prefix(repriseOuverte ? L.count : montrees))
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .firstTextBaseline) {
                    Intertitre("Reprendre")
                    if L.count > montrees {
                        Button(repriseOuverte ? "Replier" : "Tout voir\u{00A0}· \(L.count)") { basculerReprise() }
                            .buttonStyle(.plain)
                            .font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.act)
                    }
                }
                LazyVGrid(columns: colonnesReprise(vues.count + (bro == nil ? 0 : 1)), alignment: .leading, spacing: 12) {
                    ForEach(vues) { x in
                        ligneReprise(x, now, croix: true).frame(maxHeight: .infinity, alignment: .top).carte(bord: Color.Contrat.workLine)
                    }
                    if let bro {
                        VStack(spacing: 0) { ligneBrouillon(bro, now, croix: true); autresBrouillons }
                            .frame(maxHeight: .infinity, alignment: .top).carte(bord: Color.Contrat.workLine)
                    }
                }
            }
        } else {
            let toutes = (L + (bro.map { [EntreeReprise.brouillon($0)] } ?? [])).sorted { $0.at > $1.at }
            let vues = Array(toutes.prefix(repriseOuverte ? toutes.count : 1))
            let reste = toutes.count - 1
            groupe("Reprendre") {
                VStack(spacing: 0) {
                    ForEach(Array(vues.enumerated()), id: \.element.id) { i, e in
                        if i > 0 { FiletRangee(retrait: 0) }
                        ligneReprise(e, now, croix: repriseOuverte || reste == 0)
                        if e.estBrouillon { autresBrouillons }
                    }
                    if reste > 0 {
                        FiletRangee(retrait: 0)
                        Button { basculerReprise() } label: {
                            HStack(spacing: 6) {
                                // Sous un brouillon, « autres » se confondrait avec les autres brouillons.
                                Text(repriseOuverte ? "Replier" : vues.contains(where: \.estBrouillon) && toutes.allSatisfy { $0.estLecture || $0.estBrouillon }
                                     ? (reste > 1 ? "\(reste) lectures" : "1 lecture") : (reste > 1 ? "\(reste) autres" : "1 autre"))
                                Image(systemName: repriseOuverte ? "chevron.up" : "chevron.down").font(.system(size: 12, weight: .bold)).accessibilityHidden(true)
                            }
                            .font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.act)
                            .frame(maxWidth: .infinity, minHeight: 44).contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .carte(bord: Color.Contrat.workLine)
            }
        }
    }

    private func basculerReprise() { withAnimation(Mouvement.moyen) { repriseOuverte.toggle() } }

    private func colonnesReprise(_ n: Int) -> [GridItem] {
        let place = tailleTexte.isAccessibilitySize ? 1 : largeur >= 780 ? 3 : largeur >= 480 ? 2 : 1
        return Array(repeating: GridItem(.flexible(), spacing: 12), count: max(1, min(place, n)))
    }

    @ViewBuilder private func ligneReprise(_ x: EntreeReprise, _ now: Double, croix avecCroix: Bool) -> some View {
        switch x {
        case .lecture(let l): ligneLecture(l, now, croix: avecCroix)
        case .brouillon(let b): ligneBrouillon(b, now, croix: avecCroix)
        case .seance(let s, let a, let e):
            let nom = e.map { $0.titre.isEmpty ? "Sans titre" : $0.titre } ?? "Cas libre"
            HStack(alignment: large ? .top : .center, spacing: 0) {
                NavigationLink(value: CibleSeance.reprise) {
                    CarteReprise(icone: "graduationcap", titre: nom, ou: s.ouEnMots, sous: s.nature + "\u{00A0}· " + EtatReprendre.quand(a, maintenant: now),
                                 alerte: false, haut: large, chevron: !avecCroix)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("repriseLigne")
                if avecCroix { croix("Abandonner la séance") { bibliotheque.oublierSeance() } }
            }
        }
    }

    private func ligneLecture(_ x: AReprendre, _ now: Double, croix avecCroix: Bool) -> some View {
        let protocole = x.lecture.k == .protocole
        let vue = CarteReprise(icone: protocole ? "doc.text" : "doc.richtext", titre: x.titre, ou: EtatReprendre.ou(x.lecture),
                               sous: x.modifie ? "△\u{00A0}Modifié depuis votre lecture"
                                   : (protocole ? "Protocole" : "PDF") + "\u{00A0}· " + EtatReprendre.quand(x.lecture.at, maintenant: now),
                               alerte: x.modifie, haut: large, chevron: !avecCroix)
        return HStack(alignment: large ? .top : .center, spacing: 0) {
            Group {
                if protocole {
                    NavigationLink(value: CibleReprise(id: x.lecture.id)) { vue }
                } else {
                    Button {
                        if let d = x.document {
                            pdfRepris = DocOuvert(id: d.id, nom: Bibliotheque.nomPDF(d.nom), page: x.lecture.p, element: x.lecture.e, reprise: true)
                        }
                    } label: { vue }
                }
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("repriseLigne")   // l'essai vise la carte, pas la tuile récente du même nom
            if avecCroix { croix("Retirer «\u{a0}\(x.titre)\u{a0}» de Reprendre") { bibliotheque.reprendreRetirer(x.lecture.k, x.lecture.id) } }
        }
    }

    private func ligneBrouillon(_ b: Brouillon, _ now: Double, croix avecCroix: Bool) -> some View {
        HStack(alignment: large ? .top : .center, spacing: 0) {
            Button { ouvrirBrouillon(b) } label: {
                CarteReprise(icone: "square.and.pencil", titre: b.neuf ? (b.extrait.isEmpty ? "encore vide" : "«\u{a0}\(b.extrait)\u{a0}»") : b.titre,
                             ou: "Continuer à écrire", sous: ListeBrouillons.sous(b, now), alerte: false, haut: large, chevron: !avecCroix)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("brouillonLigne")
            if avecCroix { croix("Ne plus montrer ce brouillon ici") { bibliotheque.taireBrouillons() } }
        }
    }

    private func croix(_ nom: String, _ action: @escaping () -> Void) -> some View {
        Button { withAnimation { action() } } label: {
            Image(systemName: "xmark").font(.system(size: 14, weight: .semibold)).foregroundStyle(Color.Contrat.ink2)
                .frame(width: 44, height: 44).contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(nom)
    }

    @ViewBuilder private var autresBrouillons: some View {
        let n = bibliotheque.tousLesBrouillons.count - 1
        if n > 0 {
            FiletRangee(retrait: 0)
            Button { listeBrouillons = true } label: {
                HStack {
                    Text(n > 1 ? "\(n) autres brouillons" : "1 autre brouillon").font(.ui(Mesure.tBody, .semibold))
                        .foregroundStyle(Color.Contrat.act)
                    Spacer()
                    Image(systemName: "chevron.right").font(.system(size: 13, weight: .bold)).foregroundStyle(Color.Contrat.ink3)
                }
                .padding(.horizontal, Mesure.cardPad).frame(minHeight: 44).contentShape(.rect)
            }
            .buttonStyle(.plain)
        }
    }

    private func groupe<C: View>(_ titre: String, nombre: Int = 0, @ViewBuilder _ contenu: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Intertitre(titre, nombre: nombre)
            contenu()
        }
    }

    /// Trois colonnes en large, deux quand la fenêtre se resserre ; deux au téléphone ; une en très grand texte.
    private var colonnesTuiles: Int { largeur > 0 && largeur < 600 ? 2 : 3 }
    private var grille: [GridItem] {
        if tailleTexte.isAccessibilitySize { return [GridItem(.flexible())] }
        return large ? Array(repeating: GridItem(.flexible(), spacing: 12), count: colonnesTuiles) : [GridItem(.adaptive(minimum: 150), spacing: 12)]
    }
    private var grilleCategories: [GridItem] {
        if tailleTexte.isAccessibilitySize { return [GridItem(.flexible())] }
        let n = !large ? 2 : largeur >= 960 ? 6 : largeur >= 480 ? 3 : 2
        return Array(repeating: GridItem(.flexible(), spacing: large ? 12 : 10), count: n)
    }
}

/// Une lecture arrêtée ou un brouillon : son signe dans une pastille, son nom, où l'on en était, quand.
private struct CarteReprise: View {
    @Environment(\.dynamicTypeSize) private var tailleTexte
    let icone: String, titre: String, ou: String, sous: String
    let alerte: Bool
    /// En large, une carte chacune : l'icône et la croix en haut. Au téléphone, une rangée : tout au milieu.
    var haut = false
    /// Repliée, la rangée n'a pas de croix : un chevron dit qu'elle s'ouvre.
    var chevron = false
    var body: some View {
        HStack(alignment: haut ? .top : .center, spacing: 12) {
            if !tailleTexte.isAccessibilitySize { PastilleIcone(nom: icone, cote: 40, rayon: Mesure.r2) }
            VStack(alignment: .leading, spacing: 3) {
                Text(titre).font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink).lineLimit(2)
                Text(ou).font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.act).lineLimit(2)
                Text(sous).font(.ui(Mesure.tMeta, alerte ? .semibold : .medium)).foregroundStyle(alerte ? Color.Contrat.warn : Color.Contrat.ink2)
            }
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            if chevron { Image(systemName: "chevron.right").font(.system(size: 13, weight: .bold)).foregroundStyle(Color.Contrat.ink3).accessibilityHidden(true) }
        }
        .padding(.leading, Mesure.cardPad).padding(.trailing, chevron ? Mesure.cardPad : 0).padding(.vertical, 12)
        .frame(maxWidth: .infinity, minHeight: Mesure.rowH, alignment: haut ? .topLeading : .leading)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}

/// Le signe d'une porte ou d'une carte, sur bleu doux.
private struct PastilleIcone: View {
    let nom: String
    let cote: CGFloat
    var rayon: CGFloat = Mesure.r1
    var body: some View {
        Image(systemName: nom).font(.system(size: cote * 0.45, weight: .medium)).foregroundStyle(Color.Contrat.act)
            .frame(width: cote, height: cote)
            .background(Color.Contrat.primarySoft, in: .rect(cornerRadius: rayon))
            .accessibilityHidden(true)
    }
}

/// Une porte de l'accueil encore vide : ce qu'elle fait, en quelques mots. Haute et côte à côte en large, en rangée sinon.
private struct PorteAccueil: View {
    let titre: String, phrase: String, icone: String
    let haute: Bool
    let action: () -> Void
    var body: some View {
        let forme = haute ? AnyLayout(VStackLayout(alignment: .leading, spacing: 14)) : AnyLayout(HStackLayout(spacing: 14))
        Button(action: action) {
            forme {
                PastilleIcone(nom: icone, cote: 42)
                VStack(alignment: .leading, spacing: 3) {
                    Text(titre).font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
                    Text(phrase).font(.ui(Mesure.tMeta, .regular)).foregroundStyle(Color.Contrat.ink2)
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(Mesure.cardPad)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: haute ? .topLeading : .leading)
            .carte(bord: Color.Contrat.workLine)
            .contentShape(.rect)
            .accessibilityElement(children: .combine)
        }
        .buttonStyle(.appui())
    }
}

/// La place vide de l'Accès direct : une étoile et le geste qui la remplit, sur filet tireté (le dessin de `CarteVide`).
private struct IndiceAccesDirect: View {
    let mot: String
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: "star.fill").font(.system(size: 14)).foregroundStyle(Color.Contrat.ink3).accessibilityHidden(true)
            Text(mot).font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2).multilineTextAlignment(.leading)
        }
        .padding(Mesure.cardPad)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .overlay(RoundedRectangle(cornerRadius: Mesure.cardR)
            .strokeBorder(Color.Contrat.lineStrong, style: StrokeStyle(lineWidth: 1, dash: [4, 4])))
    }
}

/// Le dessin d'une bibliothèque encore vide : trois cartes, leurs lignes, leur catégorie. Rien à lire, rien à toucher.
private struct DessinBibliotheque: View {
    var body: some View {
        ZStack {
            carte("#7b2d6b").rotationEffect(.degrees(-6)).offset(x: -58, y: -4)
            carte("#0f5c55").rotationEffect(.degrees(6)).offset(x: 58, y: -6)
            carte("#6b4f97").offset(y: 10)
        }
        .frame(height: 112)
        .accessibilityHidden(true)
    }
    private func carte(_ teinte: String) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 0) {
                Capsule().fill(Color.Contrat.lineStrong).frame(width: 94, height: 8)
                Spacer(minLength: 0)
                Image(systemName: "star.fill").font(.system(size: 12)).foregroundStyle(Color.Contrat.act)
            }
            HStack(spacing: 7) {
                PointCategorie(couleur: teinte).frame(width: 9, height: 9)
                Capsule().fill(Color.Contrat.line).frame(width: 72, height: 7)
            }
        }
        .padding(14)
        .frame(width: 156, height: 74, alignment: .topLeading)
        .carte(rayon: Mesure.r3, bord: Color.Contrat.lineStrong)
    }
}

/// Une catégorie ouverte depuis l'accueil, par son NOM : deux bibliothèques qui ont « Urgences » s'y réunissent.
struct CibleCategorie: Hashable { let cle: String; let nom: String }

struct ListeCategorie: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    let cible: CibleCategorie
    var body: some View {
        let L = bibliotheque.catalogue.elements(categorieNommee: cible.cle)
        List {
            if L.isEmpty {
                CarteVide(titre: "Plus rien dans « \(cible.nom) ».").rangeeNue()
            }
            Section {
                ForEach(L) { e in
                    NavigationLink(value: e.id) { RangeeElement(element: e, montrerCategorie: false, montrerBibliotheque: true) }
                        .actionsElement([e.id])
                        .glissable(e.id)
                }
            }
            .rangeePWA()
        }
        .listeDeLieu()
        .navigationTitle(cible.nom)
    }
}

/// Une collection ouverte depuis l'accueil (iPhone), et la page de toutes.
struct CibleCollection: Hashable { let id: String }
struct CibleCollections: Hashable {}
/// Ce que la carte « Reprendre » propose : une lecture, la révision interrompue, ou le dernier brouillon.
private enum EntreeReprise: Identifiable {
    case lecture(AReprendre), seance(SeanceRevision, Double, Element?), brouillon(Brouillon)
    var id: String {
        switch self { case .lecture(let x): "l:" + x.id; case .seance: "seance"; case .brouillon(let b): "b:" + b.id }
    }
    var at: Double {
        switch self { case .lecture(let x): x.lecture.at; case .seance(_, let a, _): a; case .brouillon(let b): b.at }
    }
    var estBrouillon: Bool { if case .brouillon = self { true } else { false } }
    var estLecture: Bool { if case .lecture = self { true } else { false } }
}

/// La carte « Reprendre » ouvre un protocole à la ligne lue (et non en haut, comme une ouverture ordinaire).
struct CibleReprise: Hashable { let id: String }

/// L'intertitre d'un groupe de CONTENU (A2037) : 20/700, à l'encre. (Celui d'un groupe de réglages reste petit et gris.)
struct Intertitre: View {
    let texte: String
    let nombre: Int
    init(_ t: String, nombre n: Int = 0) { texte = t; nombre = n }
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(texte).font(.ui(Mesure.tStep, .bold)).foregroundStyle(Color.Contrat.ink)
            if nombre > 0 { Text("\(nombre)").font(.mono(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2) }
        }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
            .padding(.horizontal, 4)
            .accessibilityAddTraits(.isHeader)
    }
}

/// Une rangée qui mène quelque part, dans une carte : son contenu, puis le chevron.
struct RangeeLien<C: View>: View {
    @ViewBuilder let contenu: () -> C
    var body: some View {
        HStack(spacing: 10) {
            contenu()
            Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundStyle(Color.Contrat.rowChevC)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, Mesure.cardPad).padding(.vertical, 6)
        .frame(minHeight: Mesure.rowH)
        .contentShape(.rect)
    }
}

/// Une tuile de l'accueil (A1128) : le titre, puis « ● catégorie » — ou, à sa place, ce qui demande un regard : l'alarme
/// d'une session, la session, l'échéance de revérification. Une teinte n'est jamais seule.
struct TuileElement: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(Horloge.self) private var horloge
    @Environment(\.dynamicTypeSize) private var corps
    @Environment(\.horizontalSizeClass) private var largeurClasse
    let element: Element

    var body: some View {
        let c = element.commun
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(element.titre.isEmpty ? "Sans titre" : element.titre)
                    .font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
                    .lineLimit(corps.isAccessibilitySize ? 8 : 3).multilineTextAlignment(.leading)
                    .motsEntiers(element.titre, .ui(Mesure.tItem, .semibold))
                // Au téléphone, l'étoile coupait le titre (« anaphylactiq… ») ; l'intertitre « Accès direct » dit déjà la même chose.
                if !corps.isAccessibilitySize && largeurClasse != .compact {
                    Image(systemName: "star.fill").font(.system(size: 13)).foregroundStyle(Color.Contrat.ink3).accessibilityHidden(true)
                }
            }
            Spacer(minLength: 0)
            if case .aide(let a) = element, let s = bibliotheque.session(pour: a) {
                // L'échéance qui sonne : l'horloge commune sonne où que l'on soit, et sans ce mot on entendait une alarme
                // sur l'accueil sans savoir laquelle (essai TestFlight).
                ForEach(SessionsVives.alarmes(bibliotheque, horloge, aide: a.id), id: \.id) { l in
                    Text(l.mot).font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.warn)
                        .lineLimit(2).multilineTextAlignment(.leading)
                }
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Circle().fill(Color.Contrat.ok).frame(width: 9, height: 9).accessibilityHidden(true)
                    Text(s.exercice ? "Exercice en cours" : "Session en cours")
                }
                .font(.ui(Mesure.tMeta, .semibold)).foregroundStyle(Color.Contrat.ok)
            } else {
                // Catégorie et état sur une ligne ; l'état dessous seulement quand la tuile est étroite.
                let cat = bibliotheque.categorie(c.categorie)
                let etat = Etat.dit(c) || Self.validee(element) != nil
                ViewThatFits(in: .horizontal) {
                    if let cat, etat {
                        HStack(alignment: .firstTextBaseline, spacing: 0) {
                            categorie(cat)
                            Text("\u{00A0}·\u{00A0}")
                            sonEtat
                        }
                        .lineLimit(1).fixedSize()
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        if let cat { categorie(cat) }
                        if etat { sonEtat }
                    }
                }
                .font(.ui(Mesure.tMeta, .regular)).foregroundStyle(Color.Contrat.ink2)
            }
        }
        .padding(Mesure.cardPad)
        .frame(maxWidth: .infinity, minHeight: 104, maxHeight: .infinity, alignment: .topLeading)
        .carte(bord: Color.Contrat.workLine)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private var sonEtat: some View {
        if Etat.dit(element.commun) { Etat(element: element) } else if let v = Self.validee(element) { Text(v) }
    }

    /// « Validée 09/2026 » : la date sur laquelle on s'appuie, comme sur la tuile de la PWA.
    static func validee(_ e: Element) -> String? {
        let d = e.commun.valideLe.split(separator: "-")
        guard e.commun.statut == .validee, d.count >= 2 else { return nil }
        return "\(e.estAide ? "Validée" : "Validé")\u{00A0}\(d[1])/\(d[0])"
    }

    private func categorie(_ cat: Categorie) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            PointCategorie(couleur: cat.couleur).frame(width: 9, height: 9).accessibilityHidden(true)
            Text(cat.nom).lineLimit(2).multilineTextAlignment(.leading)
        }
    }
}

/// Tous les brouillons (`broListe`, A1546) : sans titre d'abord, puis ceux de la bibliothèque ; un toucher rouvre l'éditeur.
struct ListeBrouillons: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(\.dismiss) private var fermer
    let ouvrir: (Brouillon) -> Void

    static func sous(_ b: Brouillon, _ now: Double) -> String {
        let nat = b.k == .protocole ? "Protocole" : "Aide"
        let base = b.neuf ? b.titre : nat + "\u{00A0}· Brouillon"
        return b.at > 0 ? base + "\u{00A0}· " + EtatReprendre.quand(b.at, maintenant: now) : base
    }

    var body: some View {
        let L = bibliotheque.tousLesBrouillons
        let now = Date.now.timeIntervalSince1970 * 1000
        NavigationStack {
            List {
                Group {
                ForEach([(true, "Sans titre"), (false, "Dans la bibliothèque")], id: \.1) { neuf, titre in
                    let T = L.filter { $0.neuf == neuf }
                    if !T.isEmpty {
                        Section {
                            ForEach(T) { b in
                                Button { ouvrir(b) } label: {
                                    HStack(spacing: 12) {
                                        Image(systemName: b.k == .protocole ? "doc.text" : "list.bullet")
                                            .font(.system(size: 16, weight: .semibold)).foregroundStyle(Color.Contrat.act).frame(width: 22)
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(b.neuf ? (b.extrait.isEmpty ? "encore vide" : b.extrait) : b.titre)
                                                .font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink).lineLimit(2)
                                            Text(Self.sous(b, now)).font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2)
                                        }
                                    }
                                    .frame(minHeight: 44, alignment: .leading)
                                    .contentShape(.rect)
                                }
                                .buttonStyle(.plain)
                            }
                        } header: {
                            Text("\(titre)\u{00A0}· \(T.count)").font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink2)
                                .textCase(nil)
                        }
                    }
                }
            }
                .rangeePWA()
            }
            .listePWA()
            .navigationTitle("Brouillons")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Fermer", systemImage: "xmark") { fermer() } } }
        }
        .presentationDetents([.medium, .large])
    }
}


/// La bande de session de l'accueil (A590, `homeSessRowHtml`) : une rangée par session vive, « Reprendre » qui rouvre
/// la session d'un toucher et « Terminer… » qui pose la question de fin — plus l'écran d'entrée de l'aide (audit U5).
/// La carte sombre de la PWA (A2148) : le seul aplat sombre de l'accueil, sa rareté la fait voir ; elle dit le bloc en cours.
/// Rien n'est présenté d'ici : la session s'ouvre depuis la racine, la question de fin depuis l'accueil, deux vues qui
/// restent quand la dernière rangée part.
private struct RangeesSessions: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(Horloge.self) private var horloge
    @Environment(Aiguillage.self) private var aig: Aiguillage?
    @Environment(\.dynamicTypeSize) private var tailleTexte
    let aides: [Aide]
    let large: Bool
    @Binding var aTerminer: String?

    var body: some View {
        VStack(spacing: 8) {
            ForEach(aides) { a in rangee(a) }
        }
    }

    private func rangee(_ a: Aide) -> some View {
        let s = bibliotheque.session(pour: a)
        let forme = large && !tailleTexte.isAccessibilitySize ? AnyLayout(HStackLayout(spacing: 16)) : AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
        return forme {
            VStack(alignment: .leading, spacing: 4) {
                Text(a.titre.isEmpty ? "Sans titre" : a.titre)
                    .font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.sessInk)
                    .lineLimit(3).multilineTextAlignment(.leading)
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Circle().fill(Color.Contrat.sessOk).frame(width: 9, height: 9).accessibilityHidden(true)
                    if let s {
                        TimelineView(.periodic(from: s.debut, by: 1)) { c in
                            Text((s.exercice ? "Exercice" : "Session") + " " + mmss(c.date.timeIntervalSince(s.debut)))
                        }
                    }
                }
                .font(.mono(Mesure.tMeta, .semibold)).foregroundStyle(Color.Contrat.sessOk)
                if let b = s?.blocCourant(a) {
                    Text((Plan(a).numero(b.id).map { "\($0) · " } ?? "") + b.titre)
                        .font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.sessInk2).lineLimit(2)
                }
                ForEach(SessionsVives.alarmes(bibliotheque, horloge, aide: a.id), id: \.id) { l in
                    Text(l.mot).font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.sessWarn)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            // Côte à côte s'ils tiennent entiers, sinon l'un sous l'autre (très grand texte).
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) { ouvrir(a); finir(a) }
                VStack(spacing: 8) { ouvrir(a); finir(a).frame(maxWidth: .infinity) }
            }
            .fixedSize(horizontal: large && !tailleTexte.isAccessibilitySize, vertical: false)
        }
        .padding(Mesure.cardPad)
        .frame(maxWidth: .infinity, alignment: .leading)
        .carte(fond: Color.Contrat.sess, bord: Color.Contrat.sessBord)
        .accessibilityElement(children: .contain)
    }

    private func ouvrir(_ a: Aide) -> some View {
        Button { horloge.retirer(a.id); aig?.reprendreSession = a.id } label: { Text("Reprendre").lineLimit(1).fixedSize().frame(maxWidth: .infinity) }
            .buttonStyle(BoutonSession(plein: true))
    }

    private func finir(_ a: Aide) -> some View {
        Button { aTerminer = a.id } label: { Text("Terminer…").lineLimit(1).fixedSize() }.buttonStyle(BoutonSession(plein: false))
    }
}

/// Les deux boutons de la carte sombre : « Reprendre » plein clair, « Terminer… » en contour, jamais rouge (A590).
private struct BoutonSession: ButtonStyle {
    let plein: Bool
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.ui(Mesure.tItem, .semibold))
            .foregroundStyle(plein ? Color.Contrat.sessSurClair : Color.Contrat.sessInk)
            .padding(.horizontal, Mesure.btnPx)
            .frame(minHeight: Mesure.btnHS)
            .background(plein ? Color.Contrat.sessInk : .clear, in: .capsule)
            .overlay { if !plein { Capsule().strokeBorder(Color.Contrat.sessCtl, lineWidth: 1.5) } }
            .opacity(configuration.isPressed ? 0.75 : 1)
            .contentShape(.capsule)
            .animation(Mouvement.court, value: configuration.isPressed)
    }
}

private struct IdSession: Identifiable { let id: String }
