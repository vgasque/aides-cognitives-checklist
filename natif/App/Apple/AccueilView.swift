import SwiftUI
import AidesModele
import AidesBibliotheque
import AidesMoteur

/// L'ACCUEIL, un lanceur (A606, A911) — direction A (A1535), au dessin de la PWA : le grand titre, la recherche en tête
/// (A988), l'Accès direct en tuiles (A1128), les sessions en cours, les collections gardées en tête, les récents, puis
/// la rangée « Sessions » (historique). Aucun bandeau (A908). « ＋ Créer » à droite du titre ouvre l'éditeur (lot 4) ;
/// « Importer » vient avec le lot 7.
struct AccueilView: View {
    @Environment(\.dynamicTypeSize) private var tailleTexte
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(Horloge.self) private var horloge
    @State private var requete = ""
    @State private var neuve: Aide?
    @State private var repriseOuverte = false
    @State private var pdfRepris: DocOuvert?
    @State private var protoEdite: ProtocoleAEditer?
    @State private var listeBrouillons = false
    @State private var sessionATerminer: String?
    @State private var hauteurFin: CGFloat = 0
    @Environment(\.horizontalSizeClass) private var largeur
    @Environment(Aiguillage.self) private var aig: Aiguillage?
    @State private var chemin = NavigationPath()

    var body: some View {
        NavigationStack(path: Binding(get: { aig?.accueil ?? chemin }, set: { if let aig { aig.accueil = $0 } else { chemin = $0 } })) {
            let cat = bibliotheque.catalogue
            let enCours = bibliotheque.visibles.filter { bibliotheque.session(pour: $0) != nil }
            let direct = cat.accesDirect
            let tete = bibliotheque.collections.filter(\.enTete)
            let recents = cat.recents().filter { !bibliotheque.estEpingle($0.id) }
            let cherche = !requete.trimmingCharacters(in: .whitespaces).isEmpty
            ScrollView {
                VStack(alignment: .leading, spacing: Mesure.gapGroupe) {
                    // Pendant une recherche, le titre dit « Recherche » (`srchTitre`, A1132).
                    // Centré sur le titre : à la ligne de base, la pilule descendait sous lui (essai iPhone).
                    HStack(alignment: .center) {
                        Text(cherche ? "Recherche" : "Accueil").font(.ui(34, .heavy, relativeTo: .largeTitle)).tracking(-0.68)
                            .foregroundStyle(Color.Contrat.ink)
                            // Très grand texte : « Recherch/e » se coupait à la lettre à côté de « ＋ Créer » (essai iPhone).
                            .motsEntiers(cherche ? "Recherche" : "Accueil", .ui(34, .heavy, relativeTo: .largeTitle))
                        Spacer(minLength: 8)
                        BoutonCreer { neuve = .neuve() }
                    }
                    .padding(.top, 8)
                    ChampRecherche(texte: $requete, demande: aig.map { $0.chercher > $0.chercherPris } ?? false,
                                   prise: { if let aig { aig.chercherPris = aig.chercher } })
                    if !bibliotheque.illisibles.isEmpty {
                        // Un fichier n'a pas pu être relu : il est gardé à part, jamais remplacé — l'app le dit (seule
                        // exception au « aucun bandeau » d'A908 : c'est un état du système, pas une annonce).
                        Label {
                            Text("Une partie de vos données n’a pas pu être relue (\(bibliotheque.illisibles.joined(separator: ", "))). Le fichier est gardé à part sur l’appareil, rien n’a été effacé.")
                        } icon: { Image(systemName: "exclamationmark.triangle.fill") }
                        .font(.ui(Mesure.tBody, .semibold))
                        .foregroundStyle(Color.Contrat.warn)
                        .padding(14)
                        .background(Color.Contrat.warnSoft, in: .rect(cornerRadius: Mesure.noticeR))
                        .overlay(RoundedRectangle(cornerRadius: Mesure.noticeR).strokeBorder(Color.Contrat.warnLine, lineWidth: 1))
                    }
                    if cherche {
                        resultats(cat)
                    } else {
                        if !enCours.isEmpty {
                            groupe("Sessions en cours", enCours.count) { RangeesSessions(aides: enCours, aTerminer: $sessionATerminer) }
                        }
                        let repr = bibliotheque.aReprendre
                        let bro = bibliotheque.brouillonCourant
                        if !repr.isEmpty || bro != nil { reprendre(repr, bro) }
                        groupe("Accès direct\u{00A0}· épinglés", direct.count) {
                            if direct.isEmpty {
                                Text("Épinglez une aide ou un protocole pour le retrouver ici d’un toucher : maintenez sa rangée, puis « Mettre en accès direct ».")
                                    .font(.ui(Mesure.tBody, .medium)).foregroundStyle(Color.Contrat.ink2)
                                    .padding(Mesure.cardPad)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .carte()
                            } else {
                                grille(direct)
                            }
                        }
                        ForEach(tete) { c in
                            let els = cat.elements(de: c)
                            groupe(c.nom, els.count) {
                                if els.isEmpty {
                                    Text("Collection vide").font(.ui(Mesure.tBody, .medium)).foregroundStyle(Color.Contrat.ink2)
                                } else { grille(els) }
                            }
                        }
                        if !recents.isEmpty {
                            groupe("Récents", min(6, recents.count)) { grille(Array(recents.prefix(6))) }
                        }
                        NavigationLink { SessionsView() } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "clock.arrow.circlepath").font(.system(size: 18, weight: .semibold))
                                    .foregroundStyle(Color.Contrat.act).frame(width: 24)
                                Text("Sessions").font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
                                Spacer()
                                Text("historique").font(.ui(Mesure.tBody, .medium)).foregroundStyle(Color.Contrat.ink2)
                                Image(systemName: "chevron.right").font(.system(size: 13, weight: .bold)).foregroundStyle(Color.Contrat.ink3)
                            }
                            .padding(.horizontal, Mesure.cardPad)
                            .frame(minHeight: Mesure.rowH)
                            .carte()
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 24)
                .frame(maxWidth: 820)
                .frame(maxWidth: .infinity)
            }
            .background(Color.Contrat.amb)
            .navigationDestination(for: String.self) { DetailElement(id: $0) }
            .navigationDestination(for: CibleSessions.self) { _ in SessionsView() }
            .onChange(of: aig?.creer ?? false, initial: true) { _, v in if v { aig?.creer = false; neuve = .neuve() } }
            .navigationDestination(for: CibleReprise.self) { c in
                if let p = bibliotheque.protocole(c.id) {
                    ProtocoleView(protocole: p, parCarte: true).id(p.id).onAppear { bibliotheque.ouvert(p.id); bibliotheque.aLEcran.insert(p.id) }.onDisappear { bibliotheque.aLEcran.remove(p.id) }
                }
            }
            .pleinEcranPDF(item: $pdfRepris)
            #if os(iOS)
            .toolbar(.hidden, for: .navigationBar)
            #endif
            .modifier(PresenterEditeur(aide: $neuve))
            .modifier(PresenterEditeurProtocole(cible: $protoEdite))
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
                        ActiviteEnDirect.finir()
                    }
                    .presentationDetents([.height(max(240, hauteurFin)), .large])
                    .presentationDragIndicator(.hidden)
                }
            }
        }
    }

    /// Un brouillon rouvre son éditeur : sans titre, depuis ce qui a été gardé (une aide ou un protocole neuf).
    private func ouvrirBrouillon(_ b: Brouillon) {
        switch b.k {
        case .aide:
            neuve = b.neuf ? bibliotheque.aideGardee(b.elementId) : bibliotheque.aide(b.elementId)
        case .protocole:
            if let p = b.neuf ? bibliotheque.protocoleGarde(b.elementId) : bibliotheque.protocole(b.elementId) {
                protoEdite = ProtocoleAEditer(protocole: p, neuf: b.neuf)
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

    /// « Reprendre » (A1539), avant l'Accès direct : les lectures arrêtées au milieu, la plus récente d'abord. Au téléphone
    /// une seule, les autres derrière « n autres » ; en large, trois côte à côte. Chacune se retire d'une croix.
    private func reprendre(_ L: [AReprendre], _ bro: Brouillon?) -> some View {
        let large = largeur != .compact
        let vus = repriseOuverte ? L.count : (large ? 3 : 1)
        let reste = L.count - (large ? 3 : 1)
        let now = Date.now.timeIntervalSince1970 * 1000
        return VStack(alignment: .leading, spacing: Mesure.gapLie) {
            HStack {
                Text("Reprendre").font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink2)
                Spacer()
                if reste > 0 {
                    Button(repriseOuverte ? "Replier" : (large ? "tout voir\u{00A0}· \(L.count)" : reste > 1 ? "\(reste) autres" : "1 autre")) {
                        withAnimation { repriseOuverte.toggle() }
                    }
                    .font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.act)
                }
            }
            .padding(.horizontal, Mesure.cardPad)
            VStack(spacing: 0) {
                ForEach(Array(L.prefix(vus).enumerated()), id: \.element.id) { i, x in
                    if i > 0 { Rectangle().fill(Color.Contrat.line).frame(height: 1) }
                    HStack(spacing: 0) {
                        Group {
                            if x.lecture.k == .protocole {
                                NavigationLink(value: CibleReprise(id: x.lecture.id)) { rangeeReprise(x, now) }
                            } else {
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
                            withAnimation { bibliotheque.reprendreRetirer(x.lecture.k, x.lecture.id) }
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
        VStack(alignment: .leading, spacing: 2) {
            Text(x.titre).font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink).lineLimit(2)
            Text(EtatReprendre.ou(x.lecture)).font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.act).lineLimit(2)
            if x.modifie {
                Text("△ Modifié depuis votre lecture").font(.ui(Mesure.tMeta, .semibold)).foregroundStyle(Color.Contrat.warn)
            } else {
                Text((x.lecture.k == .pdf ? "PDF" : "Protocole") + "\u{00A0}· " + EtatReprendre.quand(x.lecture.at, maintenant: now))
                    .font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink2)
            }
        }
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, minHeight: Mesure.rowH, alignment: .leading)
        .padding(.leading, Mesure.cardPad).padding(.vertical, 12)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    /// Un groupe de l'accueil : l'intertitre 13,5/600 et son compte à droite (`.gh-n`), puis son contenu.
    private func groupe<C: View>(_ titre: String, _ n: Int, @ViewBuilder _ contenu: () -> C) -> some View {
        VStack(alignment: .leading, spacing: Mesure.gapLie) {
            HStack {
                Text(titre).font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink2)
                Spacer()
                Text("\(n)").font(.ui(Mesure.tBody, .semibold)).monospacedDigit().foregroundStyle(Color.Contrat.ink2)
            }
            .padding(.horizontal, Mesure.cardPad)
            contenu()
        }
    }

    /// Les tuiles, deux par rangée au téléphone, à hauteur égale (A1355) ; une seule colonne en taille d'accessibilité,
    /// où deux tuiles de 150 pt coupaient les mots du titre.
    private func grille(_ els: [Element]) -> some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: tailleTexte.isAccessibilitySize ? 600 : 150), spacing: 12)], spacing: 12) {
            ForEach(els) { e in
                NavigationLink(value: e.id) { TuileElement(element: e) }
                    .buttonStyle(.plain)
                    .actionsElement([e.id])
                    .glissable(e.id)
            }
        }
    }

    private func resultats(_ cat: Catalogue) -> some View {
        let directs = cat.liste(Filtre(type: .tout), requete: requete)
        let correction = directs.isEmpty ? cat.correction(requete, filtre: Filtre(type: .tout)) : nil
        let res = correction.map { cat.liste(Filtre(type: .tout), requete: $0) } ?? directs
        return VStack(alignment: .leading, spacing: 8) {
            if let correction, !res.isEmpty {
                Text("Aucun résultat pour « \(requete) »\u{00A0}· affiché : « \(correction) »")
                    .font(.ui(Mesure.tBody, .medium)).foregroundStyle(Color.Contrat.ink2)
            }
            Text(res.isEmpty ? "Aucun résultat" : "\(res.count) résultat\(res.count > 1 ? "s" : "")")
                .font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink2)
                .padding(.horizontal, Mesure.cardPad)
            ForEach(res) { r in
                NavigationLink(value: r.id) {
                    RangeeElement(element: r.element, extrait: r.extrait)
                        .padding(.horizontal, Mesure.cardPad).padding(.vertical, 12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .carte()
                }
                .buttonStyle(.plain)
                .glissable(r.id)
                .actionsElement([r.id])
            }
        }
    }
}

/// Le champ de recherche de la PWA : blanc, bordé (il se vise : filet de contrôle 1,5), 48 pt, loupe à gauche.
struct ChampRecherche: View {
    @Binding var texte: String
    var invite = "Rechercher une aide, un protocole…"
    /// Une demande de clavier (⌘F) en attente : le champ la prend, en apparaissant comme quand elle arrive, après la
    /// bascule d'onglet (un focus posé sur une vue pas encore à l'écran est perdu), puis la dit prise.
    var demande = false
    var prise: () -> Void = {}
    @FocusState private var focus: Bool
    @Environment(\.dynamicTypeSize) private var tailleTexte
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass").font(.system(size: 16, weight: .semibold)).foregroundStyle(Color.Contrat.ink2)
            // L'invite au gris de la PWA (`--ink-2`), plus le gris pâle du système.
            // En très grand texte, l'invite longue se coupait (« Recherch/er ») : un mot court, qui rétrécit au besoin.
            let inv = tailleTexte.isAccessibilitySize ? "Chercher" : invite
            TextField(text: $texte, prompt: Text(inv).foregroundStyle(Color.Contrat.ink2)) { Text(invite) }
                .font(.ui(16, .medium))
                .ligneAuPlancher(16)
                .foregroundStyle(Color.Contrat.ink)
                .submitLabel(.search)
                #if os(iOS)
                .textInputAutocapitalization(.never)
                #endif
                .autocorrectionDisabled()
                .focused($focus)
                .task(id: demande) {
                    guard demande else { return }
                    try? await Task.sleep(for: .milliseconds(350))
                    guard !Task.isCancelled else { return }
                    focus = true
                    prise()
                }
            if !texte.isEmpty {
                Button { texte = "" } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(Color.Contrat.ink3)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Effacer")
            }
        }
        .padding(.horizontal, 14)
        .frame(minHeight: 48)
        .background(Color.Contrat.work, in: .rect(cornerRadius: Mesure.fieldR))
        .overlay(RoundedRectangle(cornerRadius: Mesure.fieldR).strokeBorder(Color.Contrat.ctlLine, lineWidth: Mesure.fieldBdW))
    }
}

/// Une tuile de l'accueil (A1128) : le titre sur trois lignes, puis « ● catégorie » et l'état — une teinte n'est jamais
/// seule, la pastille porte le nom de la catégorie.
struct TuileElement: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(Horloge.self) private var horloge
    let element: Element

    private var enSession: Bool {
        if case .aide(let a) = element { return bibliotheque.session(pour: a) != nil }
        return false
    }

    var body: some View {
        let c = element.commun
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                if !element.estAide {
                    Image(systemName: "doc.text").font(.system(size: 13)).foregroundStyle(Color.Contrat.ink2).accessibilityLabel("Protocole")
                }
                Text(element.titre.isEmpty ? "Sans titre" : element.titre)
                    .font(.ui(Mesure.tItem, .semibold, relativeTo: .body)).foregroundStyle(Color.Contrat.ink)
                    .lineLimit(3).multilineTextAlignment(.leading)
            }
            // Une session vive dit, sur sa tuile, l'échéance qui sonne : l'horloge commune sonne où que l'on soit, et sans
            // ce mot on entendait une alarme sur l'accueil sans savoir laquelle (essai TestFlight). Sur la tuile, jamais en
            // bandeau (A908) ; un glyphe et un mot, jamais la couleur seule (règle 8).
            if case .aide(let a) = element, let s = bibliotheque.session(pour: a) {
                ForEach(AlarmesHorsSession.lignes(bibliotheque, horloge, aide: a.id), id: \.id) { l in
                    Text(l.mot)
                        .font(.ui(Mesure.tBody, .heavy, relativeTo: .subheadline))
                        .foregroundStyle(Color.Contrat.crit)
                        .lineLimit(2).multilineTextAlignment(.leading)
                }
                HStack(spacing: 4) {
                    Circle().fill(Color.Contrat.ok).frame(width: 6, height: 6).accessibilityHidden(true)
                    Text(s.exercice ? "Exercice en cours" : "Session en cours")
                        .font(.ui(Mesure.tMeta, .bold, relativeTo: .caption)).foregroundStyle(Color.Contrat.ok)
                }
            }
            Spacer(minLength: 0)
            VStack(alignment: .leading, spacing: 1) {
                if let cat = bibliotheque.categorie(c.categorie) {
                    PastilleCategorie(categorie: cat)
                }
                // Un état par tuile (A1123) : une session vive est déjà dite plus haut, avec son mot d'exercice (U6).
                if !enSession { Etat(element: element) }
            }
            .font(.ui(Mesure.tMeta, .medium, relativeTo: .caption))
            .foregroundStyle(Color.Contrat.ink2)
        }
        .padding(.horizontal, Mesure.cardPad).padding(.vertical, 14)
        .frame(maxWidth: .infinity, minHeight: 112, alignment: .topLeading)
        .carte()
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}

/// Un protocole en lecture (lot 5, A2009) : sa tête, puis son texte rendu par `TexteRedigeVue` — titres, listes,
/// encadrés, tableaux, images, vidéos, liens vers ses documents ; le sommaire dans la barre quand il a des titres.
/// « Reprendre » (A1539-A1540) : la lecture arrêtée au milieu est relevée au départ et quand l'app passe en arrière-plan ;
/// ouvert par la carte de l'accueil, il revient à la ligne lue (« Vous étiez ici … · Revenir au début ») ; ouvert autrement,
/// il reste en haut et propose « Reprendre à … » — aucun saut non demandé.
struct ProtocoleView: View {
    let protocole: Protocole
    /// Ouvert par la carte « Reprendre » de l'accueil.
    var parCarte = false
    @Environment(\.dismiss) private var fermer
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(\.scenePhase) private var phase
    @State private var nouvelleTache: ElementSuivi?
    @State private var exporter = false
    @State private var aEditer: ProtocoleAEditer?
    @State private var aSupprimer = false
    @State private var nouvelleCollection = false
    @State private var nomCollection = ""
    @State private var refusEpingle: String?
    @State private var reperes: [Int: CGFloat] = [:]
    @State private var geo: GeoLecture?
    @State private var proposee: LectureAReprendre?
    @State private var bande: LectureAReprendre?
    @State private var bandeY: CGFloat?
    /// La place de la bande au-dessus de la ligne lue (essai iPhone : la bande en surimpression couvrait le paragraphe
    /// où l'on reprend). Posée à l'arrivée et GARDÉE quand la bande s'en va : la page ne saute pas sous le doigt.
    @State private var marge: CGFloat = 0
    @State private var perdu: String?
    @State private var revenuParCarte = false
    /// La transition de navigation est finie (`FinDeTransition`).
    @State private var apparue = false

    struct GeoLecture: Equatable { var haut: CGFloat; var visible: CGFloat; var contenu: CGFloat }

    var body: some View {
        let som = TexteRedigeVue.sommaire(protocole.texte)
        ScrollViewReader { defile in
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text(protocole.titre.isEmpty ? "Sans titre" : protocole.titre).font(.ui(Mesure.tVal, .bold, relativeTo: .largeTitle))
                        .id("haut")
                    HStack(spacing: 8) {
                        if !protocole.commun.code.isEmpty { Text(protocole.commun.code).font(.mono(Mesure.tMeta, .semibold)) }
                        Text(protocole.commun.statut.mot)
                        if !protocole.commun.valideLe.isEmpty { Text("· \(AideView.valideeTxt(protocole.commun.valideLe))") }
                    }
                    .font(.ui(Mesure.tBody, .medium, relativeTo: .subheadline)).foregroundStyle(Color.Contrat.ink2)
                    if let perdu {
                        Label(perdu, systemImage: "exclamationmark.triangle.fill")
                            .font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.warn)
                    }
                    if let e = proposee {
                        Button { proposee = nil; aller(e, defile) } label: {
                            HStack(spacing: 12) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Reprendre " + EtatReprendre.ou(e)).font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.act)
                                    if e.s != EtatReprendre.empreinte(protocole.texte) {
                                        Text("△ " + modifTxt).font(.ui(Mesure.tMeta, .semibold)).foregroundStyle(Color.Contrat.warn)
                                    }
                                }
                                Spacer(minLength: 0)
                                Image(systemName: "arrow.down").font(.system(size: 15, weight: .bold)).foregroundStyle(Color.Contrat.act)
                            }
                            .padding(.horizontal, Mesure.cardPad).frame(minHeight: 44)
                            .carte()
                        }
                        .buttonStyle(.plain)
                    }
                    TexteRedigeVue(texte: protocole.texte, images: protocole.commun.images, videos: protocole.videos,
                                   documents: protocole.commun.documents, element: protocole.id, reperes: $reperes)
                        .padding(.top, 8)
                }
                .padding()
                .frame(maxWidth: 738, alignment: .leading)   // la largeur de lecture de la PWA (A1524)
                .frame(maxWidth: .infinity)
                .coordinateSpace(.named("lecture"))
            }
            .onScrollGeometryChange(for: GeoLecture.self) { g in
                GeoLecture(haut: g.contentOffset.y + g.contentInsets.top,
                           visible: g.containerSize.height - g.contentInsets.top - g.contentInsets.bottom,
                           contenu: g.contentSize.height)
            } action: { _, n in
                geo = n
                // La bande s'en va dès qu'on reprend la lecture (160 points).
                if bande != nil, let y0 = bandeY, abs(n.haut - y0) > 160 { bande = nil }
            }
            .safeAreaInset(edge: .top, spacing: 0) { Color.clear.frame(height: marge) }
            .overlay(alignment: .top) {
                if let e = bande {
                    HStack(spacing: 12) {
                        Text(e.s != EtatReprendre.empreinte(protocole.texte) ? "△ " + modifTxt
                             : "Vous étiez ici " + EtatReprendre.quand(e.at, maintenant: Date.now.timeIntervalSince1970 * 1000, court: true))
                            .font(.ui(Mesure.tBody, .semibold)).foregroundStyle(e.s != EtatReprendre.empreinte(protocole.texte) ? Color.Contrat.warn : Color.Contrat.ink2)
                        Spacer(minLength: 0)
                        Button("Revenir au début") {
                            bande = nil
                            bibliotheque.reprendreRetirer(.protocole, protocole.id)
                            withAnimation { marge = 0; defile.scrollTo("haut", anchor: .top) }
                        }
                        .font(.ui(Mesure.tBody, .semibold))
                    }
                    .padding(.horizontal, Mesure.cardPad).frame(minHeight: 44)
                    .flottantPWA(RoundedRectangle(cornerRadius: Mesure.r2))
                    .padding(.horizontal).padding(.top, 4)
                    .accessibilityElement(children: .contain)
                }
            }
            .background { FinDeTransition { apparue = true }.frame(width: 0, height: 0) }
            .task(id: protocole.id) { await arriver(defile) }
            .toolbar {
                if som.count > 1 {
                    ToolbarItem(placement: .primaryAction) {
                        Menu("Sommaire", systemImage: "list.bullet.indent") {
                            ForEach(som, id: \.ln) { t in
                                Button((t.niveau == 2 ? "    " : "") + t.texte) { withAnimation { defile.scrollTo("md-\(t.ln)", anchor: .top) } }
                            }
                        }
                    }
                }
            }
        }
        .onDisappear { relever() }
        .onChange(of: phase) { _, p in if p != .active { relever() } }
        .navigationTitle(protocole.titre)
        #if !os(macOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Menu("Plus", systemImage: "ellipsis") {
                    // « Modifier » en tête (A1001, A1120) ; la suppression va à la corbeille (A1170). Lecture seule : ni l'un
                    // ni l'autre, et on le dit (`canEditFiche`, audit U1).
                    let ecrit = bibliotheque.ecrit(protocole.id)
                    if ecrit {
                        Button("Modifier", systemImage: "pencil") { aEditer = ProtocoleAEditer(protocole: protocole, neuf: false) }
                    } else {
                        Text("Lecture seule dans « \(bibliotheque.nomBibliotheque(protocole.commun.bibliotheque)) »")
                    }
                    // U16 : ce que le menu d'une aide offre aussi (PWA : collection, dupliquer dans Perso, lien direct).
                    if bibliotheque.peutDupliquerProtocole(protocole.id) {
                        Button("Dupliquer", systemImage: "plus.square.on.square") {
                            if let c = bibliotheque.dupliquerProtocole(protocole.id) { aEditer = ProtocoleAEditer(protocole: c, neuf: false) }
                        }
                    }
                    Divider()
                    Button(bibliotheque.estEpingle(protocole.id) ? "Retirer de l’accès direct" : "Mettre en accès direct",
                           systemImage: bibliotheque.estEpingle(protocole.id) ? "star.slash" : "star") {
                        refusEpingle = bibliotheque.basculerEpingle(protocole.id)
                    }
                    MenuCollections(ids: [protocole.id], nouvelle: $nouvelleCollection)
                    if ecrit { MenuCategories(ids: [protocole.id]) }
                    Button("Exporter…", systemImage: "square.and.arrow.up") { exporter = true }
                    if let u = URL(string: LienApp.ouvrir(protocole.id).adresse) {
                        ShareLink(item: u, subject: Text(protocole.titre)) { Label("Lien direct…", systemImage: "link") }
                    }
                    Divider()
                    Button("Ajouter une tâche…", systemImage: "checklist") { nouvelleTache = ElementSuivi(ent: protocole.id, corps: "") }
                    if ecrit {
                        Button("Supprimer…", systemImage: "trash", role: .destructive) { aSupprimer = true }
                    }
                }
            }
        }
        .sheet(item: $nouvelleTache) { t in FeuilleTache(tache: t, neuve: true).couvreLaFenetre() }
        .modifier(ExportAides(ids: [protocole.id], base: Echange.nomDeFichier(protocole.titre), presente: $exporter))
        .modifier(PresenterEditeurProtocole(cible: $aEditer))
        .modifier(ConfirmationSuppression(ids: [protocole.id], presente: $aSupprimer, apres: { fermer() }))
        .alert("Accès direct", isPresented: Binding(get: { refusEpingle != nil }, set: { if !$0 { refusEpingle = nil } })) {
            Button("OK", role: .cancel) {}
        } message: { Text(refusEpingle ?? "") }
        .alert("Nouvelle collection", isPresented: $nouvelleCollection) {
            TextField("Nom", text: $nomCollection)
            Button("Annuler", role: .cancel) { nomCollection = "" }
            Button("Créer") { bibliotheque.creerCollection(nomCollection, ids: [protocole.id]); nomCollection = "" }
        }
        .onChange(of: protocole.commun.supprimeLe) { _, v in if v != nil { fermer() } }
    }

    // MARK: Reprendre

    /// `reprModTxt`.
    private var modifTxt: String {
        let par = protocole.commun.modifiePar.split(separator: "@").first.map(String.init) ?? ""
        return "Modifié" + (par.isEmpty ? "" : " par " + par) + " depuis votre lecture"
    }

    /// Les titres `#` et `##` du texte, dans l'ordre (`reprTitres`).
    private var titres: [(ln: Int, texte: String)] {
        TexteRedigeVue.sommaire(protocole.texte).map { ($0.ln, $0.texte.trimmingCharacters(in: .whitespacesAndNewlines)) }
    }

    /// Où aller : texte inchangé, le bloc de la ligne lue ; texte changé, le titre de la section retrouvé par son nom.
    private func cible(_ e: LectureAReprendre) -> Int? {
        if e.s == EtatReprendre.empreinte(protocole.texte) {
            return MiniMarkdown.blocs(protocole.texte).map(\.ligne).filter { $0 <= e.ln }.last
        }
        guard !e.h.isEmpty else { return nil }
        let memes = titres.filter { String($0.texte.utf16.prefix(160)) == e.h }
        return (e.hi < memes.count ? memes[e.hi] : memes.first)?.ln
    }

    private func aller(_ e: LectureAReprendre, _ defile: ScrollViewProxy) {
        guard let ln = cible(e) else { return }
        defile.scrollTo("md-\(ln)", anchor: .top)
    }

    /// L'arrivée (`reprTransition`) : par la carte, la ligne lue ; autrement, la proposition en haut.
    private func arriver(_ defile: ScrollViewProxy) async {
        guard let e = bibliotheque.lectureAReprendre(.protocole, protocole.id) else { return }
        guard parCarte else {
            if cible(e) != nil || e.s == EtatReprendre.empreinte(protocole.texte) { proposee = e }
            return
        }
        revenuParCarte = true
        guard cible(e) != nil else {
            perdu = modifTxt + " : " + (e.h.isEmpty ? "l’endroit ne se retrouve plus" : "la section «\u{a0}\(e.h)\u{a0}» n’y est plus") + ". Vous êtes au début."
            return
        }
        // Une fois la transition de navigation finie plutôt qu'après une durée devinée : `FinDeTransition` dit quand la
        // page est apparue ; une seconde et demie au plus, pour le Mac et le cas sans retour.
        let fin = Date.now.addingTimeInterval(1.5)
        while !apparue && Date.now < fin { try? await Task.sleep(for: .milliseconds(40)) }
        guard !Task.isCancelled else { return }
        marge = 56   // la bande (44) et son air : la ligne lue se pose dessous
        try? await Task.sleep(for: .milliseconds(30))
        aller(e, defile)
        bande = e
        try? await Task.sleep(for: .milliseconds(400))
        bandeY = geo?.haut
    }

    /// `reprRelever` : allé au bout, rien à reprendre ; resté en haut, rien ; au milieu, la ligne lue, la section, la part.
    private func relever() {
        guard !bibliotheque.reprendreTait, let g = geo, !reperes.isEmpty, bibliotheque.protocole(protocole.id) != nil else { return }
        if g.haut + g.visible >= g.contenu - 8 { bibliotheque.reprendreRetirer(.protocole, protocole.id); return }
        if g.haut < g.visible / 2 {
            if revenuParCarte { bibliotheque.reprendreRetirer(.protocole, protocole.id) }
            return
        }
        let blocs = reperes.sorted { $0.value < $1.value }
        guard let an = blocs.last(where: { $0.value <= g.haut + 1 }) else { return }
        let seuil = g.haut + g.visible / 4
        let T = titres.compactMap { t in reperes[t.ln].map { (t.ln, t.texte, $0) } }
        let cur = T.last { $0.2 <= seuil }
        let h = cur?.1 ?? ""
        let hi = cur.map { c in T.filter { $0.1 == c.1 }.firstIndex { $0.0 == c.0 } ?? 0 } ?? 0
        let haut = blocs.first?.value ?? 0
        let pc = Int((100 * (g.haut - haut) / max(1, g.contenu - haut)).rounded())
        bibliotheque.reprendrePoser(LectureAReprendre(protocole: protocole.id, ligne: an.key, hauteur: Int((an.value - g.haut).rounded()),
                                                       section: h, rang: hi, pourcent: pc, empreinte: EtatReprendre.empreinte(protocole.texte)))
    }
}

/// La carte « Reprendre » ouvre un protocole à la ligne lue (et non en haut, comme une ouverture ordinaire).
struct CibleReprise: Hashable { let id: String }

/// L'instant où la page a fini d'apparaître : `viewDidAppear` vient APRÈS l'animation de navigation (iOS). Sur le Mac,
/// pas de transition à attendre : dès l'apparition.
#if os(iOS)
struct FinDeTransition: UIViewControllerRepresentable {
    let action: () -> Void
    func makeUIViewController(context: Context) -> Temoin { Temoin(action: action) }
    func updateUIViewController(_ vc: Temoin, context: Context) { vc.action = action }
    final class Temoin: UIViewController {
        var action: () -> Void
        init(action: @escaping () -> Void) { self.action = action; super.init(nibName: nil, bundle: nil) }
        required init?(coder: NSCoder) { fatalError() }
        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            if let c = transitionCoordinator ?? parent?.transitionCoordinator {
                c.animate(alongsideTransition: nil) { [weak self] _ in self?.action() }
            } else { action() }
        }
    }
}
#else
struct FinDeTransition: View {
    let action: () -> Void
    var body: some View { Color.clear.onAppear(perform: action) }
}
#endif

/// `onDisappear` à la vraie fermeture seulement. Sur iOS, une vue recouverte par un `fullScreenCover` reçoit
/// `onDisappear` — ce qui coupait, en ouvrant la Conduite ou un document, ce qui devait vivre jusqu'à la fin (le
/// métronome, l'écran allumé, l'essai). Ici, une seule fois : quand la vue quitte l'arbre (`dismantleUIViewController`
/// — remplacée par le compte rendu, ou fermée ; jamais sous un plein écran), ou après la disparition d'un contrôleur
/// ancêtre réellement fermé ou retiré de sa pile (`viewDidDisappear` : une fermeture annulée ne compte pas). Mac :
/// `onDisappear`.
extension View {
    func aLaFermeture(_ action: @escaping () -> Void) -> some View {
        #if os(iOS)
        background { FinDeVie(action: action).frame(width: 0, height: 0) }
        #else
        onDisappear(perform: action)
        #endif
    }
}

#if os(iOS)
struct FinDeVie: UIViewControllerRepresentable {
    let action: () -> Void
    func makeUIViewController(context: Context) -> Temoin { Temoin(action: action) }
    func updateUIViewController(_ vc: Temoin, context: Context) { vc.action = action }
    static func dismantleUIViewController(_ vc: Temoin, coordinator: ()) { vc.finir() }
    final class Temoin: UIViewController {
        var action: () -> Void
        private var fait = false
        init(action: @escaping () -> Void) { self.action = action; super.init(nibName: nil, bundle: nil) }
        required init?(coder: NSCoder) { fatalError() }
        func finir() { guard !fait else { return }; fait = true; action() }
        override func viewWillDisappear(_ animated: Bool) {
            super.viewWillDisappear(animated)
            var c: UIViewController? = self
            fermeture = false
            while let v = c { if v.isBeingDismissed || v.isMovingFromParent { fermeture = true; break }; c = v.parent }
        }
        private var fermeture = false
        override func viewDidDisappear(_ animated: Bool) {
            super.viewDidDisappear(animated)
            if fermeture { finir() }
        }
        override func viewWillAppear(_ animated: Bool) { super.viewWillAppear(animated); fermeture = false }
    }
}
#endif

/// Le témoin lu par l'essai (lancé avec `-temoins`) : le métronome bat-il, combien de sessions à l'écran.
struct TemoinsEssai: ViewModifier {
    @Environment(Aiguillage.self) private var aig: Aiguillage?
    static let actif = ProcessInfo.processInfo.arguments.contains("-temoins")
    func body(content: Content) -> some View {
        if Self.actif {
            content.overlay(alignment: .topLeading) {
                TimelineView(.periodic(from: .now, by: 0.5)) { _ in
                    Text("témoin")
                        .accessibilityIdentifier("temoinSession")
                        .accessibilityValue("métronome \(Son.partage.metronome == nil ? "arrêté" : "en marche")\u{00A0}· sessions \(aig?.enSession ?? -1)")
                }
                .font(.system(size: 2)).opacity(0.02).frame(width: 2, height: 2).allowsHitTesting(false)
            }
        } else { content }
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
                    .font(.ui(Mesure.tItem, .semibold, relativeTo: .body)).foregroundStyle(Color.Contrat.ink)
                    .lineLimit(3).multilineTextAlignment(.leading)
                HStack(spacing: 4) {
                    Circle().fill(Color.Contrat.ok).frame(width: 6, height: 6).accessibilityHidden(true)
                    Text(s?.exercice == true ? "Exercice en cours" : "Session en cours")
                        .font(.ui(Mesure.tMeta, .bold, relativeTo: .caption)).foregroundStyle(Color.Contrat.ok)
                    if let s {
                        TimelineView(.periodic(from: s.debut, by: 1)) { c in
                            Text("· " + mmss(c.date.timeIntervalSince(s.debut))).font(.mono(Mesure.tMeta, .semibold))
                                .foregroundStyle(Color.Contrat.ink2)
                        }
                    }
                }
                ForEach(AlarmesHorsSession.lignes(bibliotheque, horloge, aide: a.id), id: \.id) { l in
                    Text(l.mot).font(.ui(Mesure.tBody, .heavy, relativeTo: .subheadline)).foregroundStyle(Color.Contrat.crit)
                }
            }
            HStack(spacing: 8) {
                Button("Reprendre") { horloge.retirer(a.id); aig?.reprendreSession = a.id }.buttonStyle(.pwaPlein)
                Button("Terminer…") { aTerminer = a.id }.buttonStyle(.pwaContour)
            }
        }
        .padding(Mesure.cardPad)
        .frame(maxWidth: .infinity, alignment: .leading)
        .carte(bord: Color.Contrat.doneLine)
        .accessibilityElement(children: .contain)
    }
}

private struct IdSession: Identifiable { let id: String }
