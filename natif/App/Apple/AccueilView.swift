import SwiftUI
import AidesModele
import AidesBibliotheque
import AidesCompte
import AidesMoteur

/// L'ACCUEIL, un lanceur (A606, A911 ; dessin d'iOS, A2040) : la marque à côté du titre, « Reprendre », l'Accès direct en
/// tuiles, les collections, les récents, les sessions passées. La recherche a son onglet, la création sa place dans les
/// bibliothèques, la session en cours son bandeau : l'accueil ne porte que ce qui ouvre.
struct AccueilView: View {
    @Environment(\.dynamicTypeSize) private var tailleTexte
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(Horloge.self) private var horloge
    @Environment(Synchronisation.self) private var synchro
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
    /// Au-delà, « Toutes les collections » (A598 : celles gardées en tête d'abord).
    static let collectionsMontrees = 6

    var body: some View {
        NavigationStack(path: Binding(get: { aig?.accueil ?? chemin }, set: { if let aig { aig.accueil = $0 } else { chemin = $0 } })) {
            page
                .navigationDestination(for: String.self) { DetailElement(id: $0) }
                .navigationDestination(for: CibleSessions.self) { _ in SessionsView() }
                .navigationDestination(for: CibleCollection.self) { ListeBibliotheque(contexte: Filtre(collection: $0.id)) }
                .navigationDestination(for: CibleCollections.self) { _ in CollectionsView() }
                .navigationDestination(for: CibleSeance.self) { SeanceView(cible: $0) }
                .navigationDestination(for: CibleReprise.self) { c in
                    if let p = bibliotheque.protocole(c.id) {
                        ProtocoleView(protocole: p, parCarte: true).id(p.id)
                            .onAppear { bibliotheque.ouvert(p.id); bibliotheque.aLEcran.insert(p.id) }
                            .onDisappear { bibliotheque.aLEcran.remove(p.id) }
                    }
                }
        }
        .colonneDeLieu()
        .onChange(of: aig?.creer ?? false, initial: true) { _, v in if v { aig?.creer = false; creation.aide = .neuve() } }
        .pleinEcranPDF(item: $pdfRepris)
        .modifier(PresenterCreation(etat: $creation))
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
        let direct = cat.accesDirect
        let recents = cat.recents(12).filter { !bibliotheque.estEpingle($0.id) }.prefix(6)
        let repr = entreesReprise
        let bro = bibliotheque.brouillonCourant
        return ScrollView {
            VStack(alignment: .leading, spacing: Mesure.gapSection) {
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
                LigneReception(vide: bibliotheque.catalogue.visibles.isEmpty)
                // Une seule session : le bandeau du bas la porte. Plusieurs : on choisit laquelle, ici.
                if enCours.count > 1 {
                    groupe("Sessions en cours") { RangeesSessions(aides: enCours, aTerminer: $sessionATerminer) }
                }
                if !repr.isEmpty || bro != nil { reprendre(repr, bro) }
                if aidesBloquees {
                    // Pas une bibliothèque vide : elle est là, chiffrée jusqu'au déverrouillage.
                    CarteVide(titre: "Déverrouillez l’appareil pour retrouver vos aides",
                              phrase: "Elles y sont, protégées jusqu’au premier déverrouillage. Rien n’est effacé.") { EmptyView() }
                } else if bibliotheque.catalogue.visibles.isEmpty && synchro.arrive {
                    EmptyView()   // `LigneReception`, au-dessus, dit ce qui vient
                } else if bibliotheque.catalogue.visibles.isEmpty {
                    CarteVide(titre: "Votre bibliothèque est vide",
                              phrase: "Créez une aide ou un protocole, ou importez un fichier.") {
                        BoutonCreer(etat: $creation, mot: true).padding(.top, 8)
                        Button("Ajouter les 2 exemples") { bibliotheque.ajouterExemples() }.buttonStyle(.pwaContour)
                    }
                } else {
                    groupe("Accès direct") {
                        if direct.isEmpty {
                            Text("Gardez ici ce que vous ouvrez dans l’urgence : maintenez une aide ou un protocole, puis « Mettre en accès direct ».")
                                .font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2)
                                .padding(Mesure.cardPad)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .carte()
                        } else { tuiles(direct) }
                    }
                }
                if !bibliotheque.collections.isEmpty { collections }
                if !recents.isEmpty {
                    groupe("Récents") {
                        VStack(spacing: 0) {
                            ForEach(Array(recents.enumerated()), id: \.element.id) { i, e in
                                if i > 0 { FiletRangee() }
                                NavigationLink(value: e.id) {
                                    RangeeLien { RangeeElement(element: e, montrerBibliotheque: false) }
                                }
                                .buttonStyle(.appui())
                                .actionsElement([e.id])
                                .glissable(e.id)
                            }
                        }
                        .carte()
                    }
                }
                VStack(spacing: 0) {
                    let retard = bibliotheque.aFaire.enRetard.count + bibliotheque.aRevalider.count
                    if large && retard > 0 {
                        Button { aig?.lieu = .suivi } label: {
                            RangeeListe(titre: "À faire", icone: "checklist", valeur: "\(retard) en retard ou échu\(retard > 1 ? "s" : "")")
                        }
                        .buttonStyle(.appui())
                        FiletRangee(retrait: Mesure.cardPad + 36)
                    }
                    NavigationLink(value: CibleSessions()) { RangeeListe(titre: "Sessions passées", icone: "clock.arrow.circlepath") }
                        .buttonStyle(.appui())
                }
                .carte()
            }
            .padding(.horizontal, large ? 20 : 16)
            .padding(.top, 8)
            .padding(.bottom, 32)
            .frame(maxWidth: 1100)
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

    /// Les collections, en tuiles compactes : le dossier, le nom, le nombre. En large, elles sont aussi dans la barre
    /// latérale : un toucher y mène.
    private var collections: some View {
        let L = bibliotheque.collections.filter(\.enTete) + bibliotheque.collections.filter { !$0.enTete }
        let cat = bibliotheque.catalogue
        return groupe("Collections") {
            LazyVGrid(columns: grille, spacing: 12) {
                ForEach(L.prefix(Self.collectionsMontrees)) { c in
                    Button {
                        if large { aig?.lieu = .collection(c.id) } else { pousser(CibleCollection(id: c.id)) }
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "folder").font(.system(size: 17)).foregroundStyle(Color.Contrat.act).accessibilityHidden(true)
                            Text(c.nom).font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
                                .lineLimit(2).multilineTextAlignment(.leading)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            Text("\(cat.elements(de: c).count)").font(.mono(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2)
                        }
                        .padding(.horizontal, Mesure.cardPad).padding(.vertical, 12)
                        .frame(maxWidth: .infinity, minHeight: Mesure.rowH, maxHeight: .infinity)
                        .carte()
                        .contentShape(.rect)
                    }
                    .buttonStyle(.appui())
                    .accessibilityElement(children: .combine)
                }
            }
            if L.count > Self.collectionsMontrees {
                Button("Toutes les collections\u{00A0}· \(L.count)") { pousser(CibleCollections()) }
                    .font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.act)
                    .frame(minHeight: 44).padding(.horizontal, 4)
            }
        }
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

    /// Le dernier brouillon qu'on écrivait (A1546) : une rangée de la carte « Reprendre », les autres sur une ligne.
    @ViewBuilder private func rangeeBrouillon(_ b: Brouillon, _ now: Double) -> some View {
        let n = bibliotheque.tousLesBrouillons.count - 1
        HStack(spacing: 0) {
            Button { ouvrirBrouillon(b) } label: {
                VStack(alignment: .leading, spacing: 2) {
                    Text(b.neuf ? (b.extrait.isEmpty ? "encore vide" : "«\u{a0}\(b.extrait)\u{a0}»") : b.titre)
                        .font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink).lineLimit(2)
                    Text("Continuer à écrire").font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.act)
                    Text(ListeBrouillons.sous(b, now)).font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2)
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, minHeight: Mesure.rowH, alignment: .leading)
                .padding(.leading, Mesure.cardPad).padding(.vertical, 12)
                .contentShape(.rect)
                .accessibilityElement(children: .combine)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("brouillonLigne")
            Button {
                withAnimation { bibliotheque.taireBrouillons() }
            } label: {
                Image(systemName: "xmark").font(.system(size: 14, weight: .semibold)).foregroundStyle(Color.Contrat.ink2)
                    .frame(width: 44, height: 44).contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Ne plus montrer ce brouillon ici")
        }
        if n > 0 {
            Rectangle().fill(Color.Contrat.line).frame(height: 1)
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

    /// Les lectures et, à sa place dans le temps, la révision interrompue (A1552 ; A2201).
    private var entreesReprise: [EntreeReprise] {
        var L = bibliotheque.aReprendre.map(EntreeReprise.lecture)
        if let v = bibliotheque.seanceInterrompue { L.append(.seance(v.seance, v.a, v.element)) }
        return L.sorted { $0.at > $1.at }
    }

    /// « Reprendre » (A1539), avant l'Accès direct : les lectures arrêtées au milieu, la plus récente d'abord. Au téléphone
    /// une seule, les autres derrière « n autres » ; en large, trois côte à côte. Chacune se retire d'une croix.
    private func reprendre(_ L: [EntreeReprise], _ bro: Brouillon?) -> some View {
        let vus = repriseOuverte ? L.count : (large ? 3 : 1)
        let reste = L.count - (large ? 3 : 1)
        let now = Date.now.timeIntervalSince1970 * 1000
        return VStack(alignment: .leading, spacing: Mesure.gapLie) {
            HStack(alignment: .firstTextBaseline) {
                Intertitre("Reprendre")
                if reste > 0 {
                    Button(repriseOuverte ? "Replier" : (large ? "Tout voir\u{00A0}· \(L.count)" : reste > 1 ? "\(reste) autres" : "1 autre")) {
                        withAnimation(Mouvement.moyen) { repriseOuverte.toggle() }
                    }
                    .font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.act).frame(minHeight: 44)
                }
            }
            VStack(spacing: 0) {
                ForEach(Array(L.prefix(vus).enumerated()), id: \.element.id) { i, x in
                    if i > 0 { Rectangle().fill(Color.Contrat.line).frame(height: 1) }
                    HStack(spacing: 0) {
                        Group {
                            switch x {
                            case .seance(let s, let a, _):
                                NavigationLink(value: CibleSeance.reprise) {
                                    rangeeReprise(x.titre, s.ou, "Révision\u{00A0}· " + EtatReprendre.quand(a, maintenant: now))
                                }
                            case .lecture(let x) where x.lecture.k == .protocole:
                                NavigationLink(value: CibleReprise(id: x.lecture.id)) { rangeeReprise(x, now) }
                            case .lecture(let x):
                                Button {
                                    if let d = x.document {
                                        pdfRepris = DocOuvert(id: d.id, nom: Bibliotheque.nomPDF(d.nom), page: x.lecture.p,
                                                              element: x.lecture.e, reprise: true)
                                    }
                                } label: { rangeeReprise(x, now) }
                            }
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("repriseLigne")   // l'essai vise la carte, pas la tuile « Récents » du même nom
                        Button {
                            withAnimation {
                                switch x {
                                case .lecture(let x): bibliotheque.reprendreRetirer(x.lecture.k, x.lecture.id)
                                case .seance: bibliotheque.oublierSeance()
                                }
                            }
                        } label: {
                            Image(systemName: "xmark").font(.system(size: 14, weight: .semibold)).foregroundStyle(Color.Contrat.ink2)
                                .frame(width: 44, height: 44).contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Retirer «\u{a0}\(x.titre)\u{a0}» de Reprendre")
                    }
                }
                if let bro {
                    if !L.isEmpty { Rectangle().fill(Color.Contrat.line).frame(height: 1) }
                    rangeeBrouillon(bro, now)
                }
            }
            .carte()
        }
    }

    private func rangeeReprise(_ x: AReprendre, _ now: Double) -> some View {
        rangeeReprise(x.titre, EtatReprendre.ou(x.lecture),
                      (x.lecture.k == .pdf ? "PDF" : "Protocole") + "\u{00A0}· " + EtatReprendre.quand(x.lecture.at, maintenant: now), modifie: x.modifie)
    }

    private func rangeeReprise(_ titre: String, _ ou: String, _ meta: String, modifie: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(titre).font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink).lineLimit(2)
            Text(ou).font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.act).lineLimit(2)
            if modifie {
                Text("△ Modifié depuis votre lecture").font(.ui(Mesure.tMeta, .semibold)).foregroundStyle(Color.Contrat.warn)
            } else {
                Text(meta).font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2)
            }
        }
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, minHeight: Mesure.rowH, alignment: .leading)
        .padding(.leading, Mesure.cardPad).padding(.vertical, 12)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    private func groupe<C: View>(_ titre: String, @ViewBuilder _ contenu: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Intertitre(titre)
            contenu()
        }
    }

    /// Trois colonnes en large, sur toute la largeur (maquette iPad 01) ; deux au téléphone ; une en très grand texte.
    private var grille: [GridItem] {
        if tailleTexte.isAccessibilitySize { return [GridItem(.flexible())] }
        return large ? Array(repeating: GridItem(.flexible(), spacing: 12), count: 3) : [GridItem(.adaptive(minimum: 150), spacing: 12)]
    }

    /// Les tuiles de l'Accès direct : deux par rangée au téléphone, à hauteur égale ; une seule colonne en taille
    /// d'accessibilité, où deux tuiles de 150 pt coupaient les mots du titre.
    private func tuiles(_ els: [Element]) -> some View {
        LazyVGrid(columns: grille, spacing: 12) {
            ForEach(els) { e in
                NavigationLink(value: e.id) { TuileElement(element: e) }
                    .buttonStyle(.appui())
                    .actionsElement([e.id])
                    .glissable(e.id)
            }
        }
    }
}

/// Une collection ouverte depuis l'accueil (iPhone), et la page de toutes.
struct CibleCollection: Hashable { let id: String }
struct CibleCollections: Hashable {}
/// Ce que la carte « Reprendre » propose : une lecture, ou la révision interrompue.
enum EntreeReprise: Identifiable {
    case lecture(AReprendre), seance(SeanceRevision, Double, Element)
    var id: String { if case .lecture(let x) = self { return x.id }; return "seance" }
    var at: Double { switch self { case .lecture(let x): x.lecture.at; case .seance(_, let a, _): a } }
    var titre: String { switch self { case .lecture(let x): x.titre; case .seance(_, _, let e): e.titre.isEmpty ? "Sans titre" : e.titre } }
}
/// La carte « Reprendre » ouvre un protocole à la ligne lue (et non en haut, comme une ouverture ordinaire).
struct CibleReprise: Hashable { let id: String }

/// L'intertitre d'un groupe de CONTENU (A2037) : 20/700, à l'encre. (Celui d'un groupe de réglages reste petit et gris.)
struct Intertitre: View {
    let texte: String
    init(_ t: String) { texte = t }
    var body: some View {
        Text(texte).font(.ui(Mesure.tStep, .bold)).foregroundStyle(Color.Contrat.ink)
            .frame(maxWidth: .infinity, alignment: .leading)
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
    let element: Element

    var body: some View {
        let c = element.commun
        VStack(alignment: .leading, spacing: 6) {
            Text(element.titre.isEmpty ? "Sans titre" : element.titre)
                .font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
                .lineLimit(corps.isAccessibilitySize ? 8 : 3).multilineTextAlignment(.leading)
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
                // L'état suit la catégorie sur sa ligne, comme dans les listes ; dessous seulement quand la tuile est étroite.
                let cat = bibliotheque.categorie(c.categorie)
                ViewThatFits(in: .horizontal) {
                    if let cat, Etat.dit(c) {
                        HStack(alignment: .firstTextBaseline, spacing: 0) {
                            categorie(cat)
                            Text("\u{00A0}·\u{00A0}")
                            Etat(element: element)
                        }
                        .lineLimit(1).fixedSize()
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        if let cat { categorie(cat) }
                        Etat(element: element)
                    }
                }
                .font(.ui(Mesure.tMeta, .regular)).foregroundStyle(Color.Contrat.ink2)
            }
        }
        .motsEntiers(element.titre, .ui(Mesure.tItem, .semibold))   // la tuile entière (A2111)
        .padding(Mesure.cardPad)
        .frame(maxWidth: .infinity, minHeight: 104, maxHeight: .infinity, alignment: .topLeading)
        .carte()
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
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
/// Rien n'est présenté d'ici : la session s'ouvre depuis la racine, la question de fin depuis l'accueil, deux vues qui
/// restent quand la dernière rangée part.
private struct RangeesSessions: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(Horloge.self) private var horloge
    @Environment(Aiguillage.self) private var aig: Aiguillage?
    let aides: [Aide]
    @Binding var aTerminer: String?

    var body: some View {
        VStack(spacing: 8) {
            ForEach(aides) { a in rangee(a) }
        }
    }

    private func rangee(_ a: Aide) -> some View {
        let s = bibliotheque.session(pour: a)
        return VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 4) {
                Text(a.titre.isEmpty ? "Sans titre" : a.titre)
                    .font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
                    .lineLimit(3).multilineTextAlignment(.leading)
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Circle().fill(Color.Contrat.ok).frame(width: 9, height: 9).accessibilityHidden(true)
                    if let s {
                        TimelineView(.periodic(from: s.debut, by: 1)) { c in
                            Text((s.exercice ? "Exercice en cours" : "Session en cours") + " · " + mmss(c.date.timeIntervalSince(s.debut)))
                        }
                    }
                }
                .font(.mono(Mesure.tMeta, .semibold)).foregroundStyle(Color.Contrat.ok)
                ForEach(SessionsVives.alarmes(bibliotheque, horloge, aide: a.id), id: \.id) { l in
                    Text(l.mot).font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.warn)
                }
            }
            let ouvrir = Button("Reprendre") { horloge.retirer(a.id); aig?.reprendreSession = a.id }.buttonStyle(.pwaContour)
            let finir = Button("Terminer…") { aTerminer = a.id }.buttonStyle(.pwaContour)
            // Côte à côte s'ils tiennent entiers, sinon l'un sous l'autre (très grand texte).
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) { ouvrir.fixedSize(); finir.fixedSize() }
                VStack(alignment: .leading, spacing: 8) { ouvrir; finir }
            }
        }
        .padding(Mesure.cardPad)
        .frame(maxWidth: .infinity, alignment: .leading)
        .carte()
        .accessibilityElement(children: .contain)
    }
}

private struct IdSession: Identifiable { let id: String }
