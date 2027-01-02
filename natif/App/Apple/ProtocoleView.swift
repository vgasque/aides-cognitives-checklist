import SwiftUI
import AidesModele
import AidesBibliotheque
import AidesCompte

/// Un protocole en lecture (lot 5, A2009 ; au dessin d'iOS, A2043) : son nom, ce qu'il faut en savoir avant de s'y fier,
/// ses sections en puces, puis son texte rendu par `TexteRedigeVue`. La page défilée, le titre de la barre dit la section
/// lue et ouvre le sommaire (A728).
/// « Reprendre » (A1539-A1540) : la lecture arrêtée au milieu est relevée au départ et quand l'app passe en arrière-plan ;
/// ouvert par la carte de l'accueil, il revient à la ligne lue (« Vous étiez ici … · Revenir au début ») ; ouvert autrement,
/// il reste en haut et propose « Reprendre à … » — aucun saut non demandé.
struct ProtocoleView: View {
    let protocole: Protocole
    /// Ouvert par la carte « Reprendre » de l'accueil.
    var parCarte = false
    @Environment(\.dismiss) private var fermer
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(ServiceIA.self) private var service
    @Environment(\.scenePhase) private var phase
    #if os(iOS)
    @Environment(\.horizontalSizeClass) private var classe
    #endif
    @State private var nouvelleTache: ElementSuivi?
    @State private var exporter = false
    @State private var aEcrire: CibleEcriture?
    @State private var aEditer: ProtocoleAEditer?
    @State private var choixModifier = false
    @State private var choisi: FeuilleModifier.Choix?
    @State private var aSupprimer = false
    @State private var nouvelleCollection = false
    @State private var nomCollection = ""
    @State private var refusEpingle: String?
    /// La place de la page et des blocs : tenue hors de l'état, sinon chaque image du défilement relisait tout le texte.
    @State private var lu = EtatLecture()
    @State private var barre = EtatBarre()
    @State private var pdf: DocOuvert?
    @State private var pourquoi = false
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
    /// Ce que le seul titre de la barre lit : la largeur de la page, le nom passé sous la barre, la section lue (par sa ligne). Dans
    /// l'état de la page, chaque image de l'ouverture de la barre latérale et chaque section franchie refaisaient tout le texte (A2136).
    @Observable @MainActor final class EtatBarre { var largeur: CGFloat = 0; var passe = false; var section: Int? }
    #if os(iOS)
    private struct TitreDeBarre: View {
        let barre: EtatBarre
        let nom: String
        let som: Titres
        /// Le trombone et son nombre, quand le protocole a des documents (A2141).
        let trombone: Bool
        let aller: (Int) -> Void
        /// La place entre « ‹ » et « Modifier · ⋯ » : la barre ne la borne pas, un long nom passait dessous (A2113).
        private var place: CGFloat? { barre.largeur > 0 ? max(96, barre.largeur - (trombone ? 318 : 262)) : nil }
        var body: some View {
            if som.count > 1 {
                let ici = som.first { $0.ln == barre.section }?.texte
                Menu { Sommaire(barre: barre, som: som, aller: aller) } label: {
                    HStack(spacing: 5) {
                        Text(ici ?? nom).font(.headline).lineLimit(1)
                        Image(systemName: "chevron.down").font(.system(size: 12, weight: .bold)).foregroundStyle(Color.Contrat.ink2)
                    }
                    .foregroundStyle(Color.Contrat.ink).frame(width: place).frame(minHeight: 44).contentShape(.rect)
                }
                .accessibilityLabel("Sommaire")
                .accessibilityValue(ici ?? "")
                .opacity(barre.passe ? 1 : 0).disabled(!barre.passe).accessibilityHidden(!barre.passe)
            } else {
                Text(nom).font(.headline).lineLimit(1).frame(width: place).opacity(barre.passe ? 1 : 0).accessibilityHidden(true)
            }
        }
    }
    #endif
    private struct Sommaire: View {
        let barre: EtatBarre
        let som: Titres
        let aller: (Int) -> Void
        var body: some View {
            ForEach(som, id: \.ln) { t in
                Button { aller(t.ln) } label: {
                    let mot = (t.niveau == 2 ? "    " : "") + t.texte
                    if t.ln == barre.section { Label(mot, systemImage: "checkmark") } else { Text(mot) }
                }
            }
        }
    }
    @MainActor final class EtatLecture {
        var geo: GeoLecture?
        let reperes = ReperesLecture()
    }

    var body: some View {
        let som = TexteRedigeVue.sommaire(protocole.texte)
        ScrollViewReader { defile in
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(nom).font(.ui(Mesure.tLieu, .bold)).foregroundStyle(Color.Contrat.ink)
                            .motsEntiers(nom, .ui(Mesure.tLieu, .bold))
                            .accessibilityAddTraits(.isHeader)
                        if !info.isEmpty {
                            Text(info).font(.ui(Mesure.tItem, .regular)).monospacedDigit().foregroundStyle(Color.Contrat.ink2)
                                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                        }
                    }
                    .padding(.horizontal, 4)
                    .id("haut")
                    etat
                    miseAJour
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
                            .padding(.horizontal, Mesure.cardPad).padding(.vertical, 8).frame(minHeight: Mesure.rowH)
                            .carte(rayon: Mesure.r3, fond: Color.Contrat.primarySoft)   // bleu doux, comme la PWA : elle se touche (A2146)
                        }
                        .buttonStyle(.appui())
                    }
                    if som.count > 1 { puces(som, defile) }
                    documentsJoints
                    TexteRedigeVue(texte: protocole.texte, images: protocole.commun.images, videos: protocole.videos,
                                   documents: protocole.commun.documents, element: protocole.id, reperes: lu.reperes)
                        .padding(.horizontal, 4)
                    annexes
                }
                .padding(.horizontal, 16).padding(.top, 4).padding(.bottom, 24)
                .frame(maxWidth: 738, alignment: .leading)   // la largeur de lecture de la PWA (A1524)
                .frame(maxWidth: .infinity)
                .coordinateSpace(.named("lecture"))
            }
            .onScrollGeometryChange(for: GeoLecture.self) { g in
                GeoLecture(haut: g.contentOffset.y + g.contentInsets.top,
                           visible: g.containerSize.height - g.contentInsets.top - g.contentInsets.bottom,
                           contenu: g.contentSize.height)
            } action: { _, n in
                lu.geo = n
                if barre.passe != (n.haut > 44) { withAnimation(Mouvement.court) { barre.passe = n.haut > 44 } }
                let s = lu.reperes.ligne(n.haut + 24).flatMap { l in som.last { $0.ln <= l }?.ln }
                if barre.section != s { barre.section = s }
                // La bande s'en va dès qu'on reprend la lecture (160 points).
                if bande != nil, let y0 = bandeY, abs(n.haut - y0) > 160 { bande = nil }
            }
            .safeAreaInset(edge: .top, spacing: 0) { Color.clear.frame(height: marge) }
            .overlay(alignment: .top) {
                if let e = bande {
                    HStack(spacing: 12) {
                        let change: Bool = e.s != EtatReprendre.empreinte(protocole.texte)
                        Text(bandeMot(e.at, change))
                            .font(.ui(Mesure.tBody, .semibold)).foregroundStyle(change ? Color.Contrat.warn : Color.Contrat.ink2)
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
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { barre.largeur = $0 }
            .background { FinDeTransition { apparue = true }.frame(width: 0, height: 0) }
            .task(id: protocole.id) { await arriver(defile) }
            .toolbar {
                #if os(iOS)
                ToolbarItem(placement: .principal) {
                    TitreDeBarre(barre: barre, nom: nom, som: som, trombone: !protocole.commun.documents.isEmpty) { versSection($0, defile) }
                }
                #else
                ToolbarItem(placement: .primaryAction) {
                    if som.count > 1 { Menu("Sommaire", systemImage: "list.bullet.indent") { Sommaire(barre: barre, som: som) { versSection($0, defile) } } }
                }
                #endif
            }
        }
        .background(Color.Contrat.amb.ignoresSafeArea())
        .pleinEcranPDF(item: $pdf)
        .pageSansOnglets()
        .onDisappear { relever() }
        .onChange(of: phase) { _, p in if p != .active { relever() } }
        .navigationTitle(protocole.titre)
        #if !os(macOS)
        .navigationBarTitleDisplayMode(.inline)
        .modifier(BordDeBarre())
        #endif
        .toolbar {
            // « Modifier » dans l'en-tête (A1001) ; la suppression, au menu, va à la corbeille (A1170). Lecture seule : ni
            // l'un ni l'autre, et on le dit (`canEditFiche`, audit U1).
            let ecrit = bibliotheque.ecrit(protocole.id)
            if ecrit {
                ToolbarItem(placement: .primaryAction) {
                    // Au téléphone, un crayon : le trombone prend la place du mot (A2141).
                    #if os(iOS)
                    if classe == .compact { Button("Modifier", systemImage: "pencil") { modifier() } } else { Button("Modifier") { modifier() } }
                    #else
                    Button("Modifier") { modifier() }
                    #endif
                }
                #if os(iOS)
                ToolbarSpacer(.fixed, placement: .primaryAction)
                #endif
            }
            if !protocole.commun.documents.isEmpty {
                ToolbarItem(placement: .primaryAction) { BoutonDocuments(documents: protocole.commun.documents, element: protocole.id, pdf: $pdf) }
            }
            ToolbarItem(placement: .primaryAction) {
                Menu("Plus", systemImage: "ellipsis") {
                    if !ecrit {
                        Text("Lecture seule dans « \(bibliotheque.nomBibliotheque(protocole.commun.bibliotheque)) »")
                    }
                    // U16 : ce que le menu d'une aide offre aussi (PWA : collection, dupliquer dans Perso, lien direct).
                    if bibliotheque.peutDupliquerProtocole(protocole.id) {
                        Button("Dupliquer", systemImage: "plus.square.on.square") {
                            if let c = bibliotheque.dupliquerProtocole(protocole.id) { aEditer = ProtocoleAEditer(protocole: c, neuf: false) }
                        }
                    }
                    if service.peutEcrire, bibliotheque.peutEcrireAide(depuis: protocole) {
                        Button("Faire une aide avec l’IA…", systemImage: "sparkles") {
                            let b = protocole.commun.bibliotheque, ici = bibliotheque.ecritDans(b)
                            aEcrire = CibleEcriture(sources: .init(.aide, protocole: protocole.id, bibliotheque: ici ? b : nil, categorie: ici ? bibliotheque.categorie(protocole.commun.categorie)?.id : nil, depuisProtocole: true))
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
                        Button("Supprimer…", systemImage: "trash", role: .destructive) { aSupprimer = true }.tint(Color.Contrat.crit)
                    }
                }
            }
        }
        .sheet(item: $nouvelleTache) { t in FeuilleTache(tache: t, neuve: true).couvreLaFenetre() }
        .modifier(ExportAides(ids: [protocole.id], presente: $exporter))
        // Le choix attend la fermeture de la feuille : un plein écran ne se présente pas par-dessus elle.
        .sheet(isPresented: $choixModifier, onDismiss: {
            defer { choisi = nil }
            switch choisi { case .texte: editer(nil); case .cote(let d): editer(d); case nil: break }
        }) { FeuilleModifier(protocole: protocole) { choisi = $0; choixModifier = false } }
        .modifier(PresenterEditeurProtocole(cible: $aEditer))
        .modifier(PresenterEcriture(cible: $aEcrire))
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

    // MARK: Tête, sommaire, annexes

    private var nom: String { protocole.titre.isEmpty ? "Sans titre" : protocole.titre }

    /// « Urgences · Réanimation, garde · validé en 01/2025 ».
    private var info: String {
        let c = protocole.commun
        var m = [bibliotheque.categorie(c.categorie)?.nom ?? "", c.bibliotheque == nil ? "" : bibliotheque.nomBibliotheque(c.bibliotheque), c.code]
        if c.statut == .validee, !c.valideLe.isEmpty { m.append(AideView.valideeTxt(c.valideLe, masculin: true)) }
        return m.filter { !$0.isEmpty }.joined(separator: "\u{00A0}· ")
    }

    private var aReverifier: Bool {
        Revision.echue(protocole.commun)
    }

    /// L'état, dit une fois et seulement s'il change la confiance (`protoEtatHtml`, A1000) : l'ambre pour ce qu'il faut
    /// relire, le gris pour un brouillon (A933). « Pourquoi ? » l'explique et mène à l'éditeur.
    @ViewBuilder private var etat: some View {
        let s = protocole.commun.statut
        if s != .validee || aReverifier {
            let brouillon = s == .brouillon
            Button { pourquoi = true } label: {
                HStack(spacing: 8) {
                    Text(brouillon ? "○" : "△").accessibilityHidden(true)
                    Text(brouillon ? "Brouillon, pas encore validé" : s == .aRelire ? "À relire" : "À revérifier")
                        .frame(maxWidth: .infinity, alignment: .leading).multilineTextAlignment(.leading)
                    Text("Pourquoi\u{00A0}?").font(.ui(Mesure.tBody, .regular))
                }
                .font(.ui(Mesure.tBody, .semibold)).foregroundStyle(brouillon ? Color.Contrat.ink2 : Color.Contrat.warn)
                .padding(.horizontal, Mesure.cardPad).padding(.vertical, 10).frame(minHeight: 48)
                .background(brouillon ? Color.Contrat.amb2 : Color.Contrat.warnSoft, in: .rect(cornerRadius: Mesure.r3))
            }
            .buttonStyle(.appui())
            .alert(brouillon ? "Brouillon" : s == .aRelire ? "À relire" : "À revérifier", isPresented: $pourquoi) {
                if bibliotheque.ecrit(protocole.id) { Button("Modifier…") { modifier() } }
                Button("OK", role: .cancel) {}
            } message: { Text(raison) }
        }
    }

    private var raison: String {
        let c = protocole.commun
        let ia = c.parIA && c.statut != .validee ? " Il a été mis en forme par une IA." : ""
        switch c.statut {
        case .brouillon: return "Ce protocole n’est pas encore validé pour l’usage clinique." + ia
        case .aRelire: return "Il a été signalé à relire avant validation." + (aReverifier ? " Sa dernière validation, " + AideView.valideeTxt(c.valideLe).dropFirst("validée ".count) + ", a dépassé son délai." : "") + ia
        case .validee: return "Il a été " + AideView.valideeTxt(c.valideLe, masculin: true) + ", et devait être revérifié à partir de " + Revision.aPartirDe(valideLe: c.valideLe, tousLes: c.revoirTousLes) + "."
        }
    }

    /// Un PDF joint : le texte seul, ou le document à côté (A2211). Une mise à jour commencée se reprend sans rien demander.
    private func modifier() {
        if protocole.commun.documents.isEmpty || enCours || bibliotheque.atelierRefuse != nil || bibliotheque.protocoleCoupe(protocole.id) { editer(nil) } else { choixModifier = true }
    }
    private func editer(_ d: DepartAtelier?) { aEditer = ProtocoleAEditer(protocole: protocole, neuf: false, depuis: d) }
    private var enCours: Bool { bibliotheque.atelier(protocole.id)?.aPart == true }

    /// La mise à jour gardée à part : ce qu'on lit ici est toujours le protocole enregistré.
    @ViewBuilder private var miseAJour: some View {
        if enCours, bibliotheque.ecrit(protocole.id), bibliotheque.atelierRefuse == nil {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Une mise à jour est en cours").font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink)
                    Text("Gardée à part jusqu’à «\u{00A0}Terminer\u{00A0}»").font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2)
                }
                .frame(maxWidth: .infinity, alignment: .leading).fixedSize(horizontal: false, vertical: true)
                Button("Reprendre") { editer(nil) }.buttonStyle(.pwaPlein).controlSize(.small)
            }
            .padding(.horizontal, Mesure.cardPad).padding(.vertical, 12)
            .background(Color.Contrat.primarySoft, in: .rect(cornerRadius: Mesure.r3))
        }
    }

    typealias Titres = [(niveau: Int, texte: String, ln: Int)]

    private func versSection(_ ln: Int, _ defile: ScrollViewProxy) {
        let attendre = lu.reperes.pose.jusqua(ln, protocole.texte)
        Task {
            if attendre { try? await Task.sleep(for: .milliseconds(60)) }
            withAnimation { defile.scrollTo("md-\(ln)", anchor: .top) }
        }
    }

    /// Les sections en puces, d'un bord à l'autre : on voit de quoi parle le protocole, et on y va d'un toucher.
    private func puces(_ som: Titres, _ defile: ScrollViewProxy) -> some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(som, id: \.ln) { t in
                    Button { versSection(t.ln, defile) } label: {
                        Text(t.texte).font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.act).lineLimit(1)
                            .padding(.horizontal, 16).frame(minHeight: 44).background(Color.Contrat.work, in: .capsule).contentShape(.capsule)
                    }
                    .buttonStyle(.appui())
                    .accessibilityHint("Aller à cette section")
                }
            }
            .padding(.horizontal, 16)
        }
        .scrollIndicators(.hidden)
        // La rangée continue sous ses bords : elle s'y fond, elle n'est plus coupée net au bord de la colonne (A2136).
        .mask {
            HStack(spacing: 0) {
                LinearGradient(colors: [.clear, .black], startPoint: .leading, endPoint: .trailing).frame(width: 16)
                Color.black
                LinearGradient(colors: [.black, .clear], startPoint: .leading, endPoint: .trailing).frame(width: 32)
            }
        }
        .padding(.horizontal, -16)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Sections")
    }

    /// Les PDF joints, AVANT le texte, comme dans la PWA (A2138) : sous un long protocole, on ne les trouvait qu'en
    /// faisant défiler toute la page.
    @ViewBuilder private var documentsJoints: some View {
        let docs = protocole.commun.documents
        if !docs.isEmpty {
            groupe("Documents") {
                RangeesPDF(documents: docs) { pdf = DocOuvert(id: $0.id, nom: Bibliotheque.nomPDF($0.nom), page: nil, element: protocole.id) }
            }
            .padding(.bottom, 12)
        }
    }

    /// Ce que le texte ne porte pas forcément : les liens croisés, les références ; et le protocole vide, qui le dit.
    @ViewBuilder private var annexes: some View {
        let c = protocole.commun
        let liens = c.liens.compactMap { bibliotheque.element($0) }.filter { $0.commun.supprimeLe == nil }
        let sources = c.sources.filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        if !liens.isEmpty {
            groupe("Voir aussi") {
                ForEach(Array(liens.enumerated()), id: \.element.id) { k, e in
                    if k > 0 { FiletRangee() }
                    NavigationLink(value: e.id) { RangeeLien { RangeeElement(element: e) } }.buttonStyle(.appui())
                }
            }
        }
        if !sources.isEmpty {
            groupe("Références") {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(Array(sources.enumerated()), id: \.offset) { k, t in
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Text("\(k + 1).").monospacedDigit().foregroundStyle(Color.Contrat.ink2)
                            Text(Markdown.attribue(t)).foregroundStyle(Color.Contrat.ink).textSelection(.enabled)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .font(.ui(Mesure.tBody, .regular))
                    }
                }
                .padding(Mesure.cardPad).frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        if c.documents.isEmpty && protocole.texte.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            VStack(spacing: 6) {
                Text("Protocole vide").font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
                Text("Ajoutez un PDF ou un texte avec «\u{00A0}Modifier\u{00A0}».").font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity).padding(.vertical, 40)
        }
        BlocSuivi(ent: protocole.id).padding(.top, 12)
    }

    private func groupe<C: View>(_ titre: String, @ViewBuilder _ contenu: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Intertitre(titre)
            VStack(spacing: 0) { contenu() }.carte()
        }
        .padding(.top, 12)
    }

    // MARK: Reprendre

    /// Le mot de la bande, hors du corps : en une seule expression, Xcode renonçait à en deviner le type.
    private func bandeMot(_ at: Double, _ change: Bool) -> String {
        if change { return "△ " + modifTxt }
        let quand: String = EtatReprendre.quand(at, maintenant: Date.now.timeIntervalSince1970 * 1000, court: true)
        return "Vous étiez ici " + quand
    }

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
        _ = lu.reperes.pose.jusqua(ln, protocole.texte)
        defile.scrollTo("md-\(ln)", anchor: .top)
        Task { try? await Task.sleep(for: .milliseconds(60)); defile.scrollTo("md-\(ln)", anchor: .top) }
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
        let avant = lu.geo?.haut ?? 0
        aller(e, defile)
        bande = e
        // Le repère se prend une fois la page ARRIVÉE et posée, pas après une durée devinée : sur un appareil lent, il était
        // pris encore en haut, et le saut d'arrivée passait pour une lecture reprise, la bande s'en allait (A2148).
        var pose = avant
        for _ in 0..<100 {
            try? await Task.sleep(for: .milliseconds(100))
            guard !Task.isCancelled, bande != nil else { return }
            let y = lu.geo?.haut ?? 0
            if abs(y - avant) > 44, abs(y - pose) < 1 { bandeY = y; return }
            pose = y
        }
    }

    /// `reprRelever` : allé au bout, rien à reprendre ; resté en haut, rien ; au milieu, la ligne lue, la section, la part.
    private func relever() {
        guard !bibliotheque.reprendreTait, let g = lu.geo, !lu.reperes.hauts.isEmpty, bibliotheque.protocole(protocole.id) != nil else { return }
        if lu.reperes.pose.entiere(protocole.texte), g.haut + g.visible >= g.contenu - 8 { bibliotheque.reprendreRetirer(.protocole, protocole.id); return }
        if g.haut < g.visible / 2 {
            if revenuParCarte { bibliotheque.reprendreRetirer(.protocole, protocole.id) }
            return
        }
        guard let ligne = lu.reperes.ligne(g.haut + 1), let y = lu.reperes.hauts[ligne] else { return }
        // Les sections se suivent dans l'ordre du texte : la ligne lue suffit à dire la sienne.
        let T = titres, seuil = lu.reperes.ligne(g.haut + g.visible / 4) ?? ligne
        let cur = T.last { $0.ln <= seuil }
        let h = cur?.texte ?? ""
        let hi = cur.map { c in T.filter { $0.texte == c.texte }.firstIndex { $0.ln == c.ln } ?? 0 } ?? 0
        let haut = lu.reperes.hauts.min { $0.key < $1.key }?.value ?? 0
        let pc = Int((100 * (g.haut - haut) / max(1, g.contenu - haut)).rounded())
        bibliotheque.reprendrePoser(LectureAReprendre(protocole: protocole.id, ligne: ligne, hauteur: Int((y - g.haut).rounded()),
                                                       section: h, rang: hi, pourcent: pc, empreinte: EtatReprendre.empreinte(protocole.texte)))
    }
}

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
