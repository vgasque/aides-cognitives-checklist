import SwiftUI
import AidesModele
import AidesBibliotheque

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
        .pageSansOnglets()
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
