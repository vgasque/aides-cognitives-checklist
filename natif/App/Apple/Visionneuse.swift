import SwiftUI
import PDFKit
import ImageIO
import UniformTypeIdentifiers
import AidesModele
import AidesBibliotheque
import AidesMoteur
import AidesCompte

// LIRE ET ANNOTER UN DOCUMENT OU UNE IMAGE (A2045) — un seul écran, comme dans la PWA (`openPdfViewer`, `openImgViewer`).
// Lire d'abord : la page occupe l'écran, « Annoter » et trois commandes flottent en bas, sous le pouce. En annotant, la
// tête ne garde que « Terminé » ; les outils prennent leur place, sur une rangée (`PiedDocument`, A2211). Un passage ou une
// annotation va de là au protocole, qui s'ouvre à côté, à la même page. En session, on lit seulement (A1491) et le temps qui
// mène se pose au-dessus de la rangée. Une image est une page de 600 points de large.

struct DocOuvert: Identifiable {
    let id: String
    let nom: String
    let page: Int?
    /// L'élément qui porte le document ; sans lui (éditeur), la lecture n'est pas retenue.
    var element: String? = nil
    /// Ouvert par la carte « Reprendre » : revenu à la première page, il n'a plus rien à reprendre (`_pvAtt.rep`).
    var reprise = false
    /// Une image (sa data-URL) au lieu d'un PDF.
    var image: String? = nil
    /// Ouvert depuis la source d'une ligne (A2211) : le passage, encadré un instant.
    var passage: Provenance? = nil
    /// Un PDF, ou l'image d'un protocole qu'on lit ; celle d'une aide se regarde seulement (A1563).
    var annotable: Bool { image == nil || (!id.isEmpty && element != nil) }
}

/// Un document PDF, ouvert à sa page (PDFKit), ou une image ; absent de l'appareil, il le dit. « Annoter » : le calque de la
/// PWA (A2011), jamais pendant une session ; une copie avec ou sans les annotations (A1490).
struct VisionneusePDF: View {
    let doc: DocOuvert
    @Environment(Bibliotheque.self) private var bib
    @Environment(Compte.self) private var compte
    @Environment(Synchronisation.self) private var synchro
    @Environment(\.dismiss) private var fermer
    @Environment(\.accessibilityReduceMotion) private var calme
    @Environment(\.scenePhase) private var phase
    #if os(iOS)
    @Environment(\.horizontalSizeClass) private var classe
    private var large: Bool { classe == .regular }
    #else
    private var large: Bool { true }
    #endif

    enum Feuille: String, Identifiable { case liste, pages; var id: String { rawValue } }

    @State private var envoyes = 0
    @State private var cherchant = false
    @State private var cherche = ""
    @FocusState private var chercheAuClavier: Bool
    /// La n-ième occurrence montrée (‹ ›), remise à la première quand le terme change (U14).
    @State private var rang = 0
    @State private var feuille: Feuille?
    /// Sur un grand écran, le sommaire et les pages sont une colonne à gauche, qui se replie.
    @State private var colonne = false
    @State private var allerA: SautPDF?
    @State private var charge: (pdf: PDFDocument, donnees: Data)?
    @State private var illisible = false
    @State private var annot: AnnotateurPDF?
    @State private var lien = LienPDF()
    @State private var copie: CopieDocument?
    /// « Au protocole » : l'éditeur, le document à côté, à la même page.
    @State private var aEditer: ProtocoleAEditer?
    /// Ouvert par la carte, ou repris depuis la proposition : revenir en haut retire la lecture (`_pvAtt.rep`).
    @State private var repris = false
    @State private var proposee: LectureAReprendre?

    private var surImage: Bool { doc.image != nil }
    /// Pendant une session, on lit le document et ses annotations, on n'annote pas (A1491).
    private var enSession: Bool { !bib.sessions.isEmpty }
    private var actif: Bool { annot?.actif == true }

    var body: some View {
        NavigationStack {
            HStack(spacing: 0) {
                if large, colonne, let charge {
                    SommaireEtPages(pdf: charge.pdf, page: lien.page ?? 0) { allerA = SautPDF(page: $0) }
                        .frame(width: 280).background(Color.Contrat.amb)
                        .transition(.move(edge: .leading).combined(with: .opacity))
                    Rectangle().fill(Color.Contrat.line).frame(width: 1).ignoresSafeArea()
                }
                contenu.frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .background(Color.Contrat.amb2)
            .navigationTitle(titre)
            .navigationSubtitle(sousTitre)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar { barre }
        }
        // La touche de « Rechercher » (⌘F au Mac, ⇧⌘F à l'iPhone et à l'iPad) met le champ au clavier : les menus sont
        // grisés sous le lecteur, qui couvre la fenêtre (`couvert`), donc ce raccourci est le sien. Un bouton invisible.
        .background {
            if !surImage {
                Button("Chercher dans le document") { ouvrirRecherche() }
                    .keyboardShortcut("f", modifiers: CommandesApp.toucheChercher)
                    .opacity(0).frame(width: 0, height: 0).accessibilityHidden(true)
            }
        }
        // Ouvert avant que le fichier soit arrivé, ou pas encore lisible : relu tant qu'il manque (A2085). Rien ne disait
        // ici son arrivée, le lecteur restait sur « pas sur cet appareil », ou sur son attente, jusqu'à le rouvrir.
        .task(id: doc.id) {
            charger()
            while charge == nil, !illisible {
                try? await Task.sleep(for: .seconds(2))
                if Task.isCancelled { return }
                charger()
            }
        }
        .seRouvre(surImage ? nil : doc.element.map { EcranLaisse.Quoi.pdf(id: doc.id, element: $0) }) { [lien] in lien.page.map { $0 + 1 } }
        .onChange(of: cherche) { _, _ in rang = 0 }
        // Le stylet ouvre le mode sans passer par « Annoter » : la recherche se referme aussi, une fois la pointe levée (fermer
        // le clavier pendant le trait déplacerait la page sous elle).
        .onChange(of: actif) { _, a in
            guard a else { return }
            lien.lacher()
            Task { while annot?.auStylet == true { try? await Task.sleep(for: .milliseconds(80)) }; cherchant = false; chercheAuClavier = false }
        }
        // L'éditeur refermé, on retrouve le protocole : le document était à côté, il n'y a plus rien à y revenir.
        .modifier(PresenterEditeurProtocole(cible: $aEditer, apres: { fermer() }))
        .onDisappear {
            relever(); envoyerCeQuiAttend()
            if surImage { NotificationCenter.default.post(name: .annotationsFermees, object: doc.id) }
        }
        .onChange(of: phase) { _, p in if p != .active { relever(); envoyerCeQuiAttend() } }
        // A1504 : relevé à l'ouverture puis toutes les 45 s, app au premier plan seulement.
        .task(id: phase == .active && annot != nil && doc.annotable ? doc.id : nil) {
            guard phase == .active, annot != nil, doc.annotable else { return }
            while !Task.isCancelled {
                await releverAnnotations(envoyer: annot?.gestes != envoyes)
                try? await Task.sleep(for: .seconds(45))
            }
        }
        // Nos gestes partent 3 s après le dernier (`annPartSoon`) : trente traits, un envoi.
        .task(id: annot?.gestes ?? 0) {
            guard let annot, annot.gestes != envoyes else { return }
            try? await Task.sleep(for: .seconds(3))
            guard !Task.isCancelled else { return }
            await releverAnnotations(envoyer: true)
        }
        .onChange(of: bib.calquesRecus[doc.id]) { _, _ in annot?.relire() }
        .onChange(of: synchro.annotationsNeuves) { _, n in
            guard let n, n.att == doc.id, !enSession else { return }
            annot?.annonce = Annotations.neuvesTexte(n.a, n.r)
        }
        #if os(macOS)
        .frame(minWidth: 720, minHeight: 720)
        #endif
    }

    // MARK: la page

    @ViewBuilder private var contenu: some View {
        if let charge, let annot {
            VuePDF(pdf: charge.pdf, page: doc.page, cherche: cherchant ? cherche : "", rang: rang, allerA: allerA, annot: annot, lien: lien, entiere: surImage,
                   stylet: doc.annotable && !enSession)
                .ignoresSafeArea(edges: .bottom)
                .safeAreaInset(edge: .bottom, spacing: 0) { pied(charge.pdf, annot) }
                .overlay(alignment: .top) { messages(annot) }
                .overlay(alignment: .topLeading) {
                    if TemoinsEssai.actif {
                        Text("\(Int((lien.zoom * 100).rounded()))").font(.system(size: 1)).opacity(0.02).allowsHitTesting(false)
                            .accessibilityIdentifier("temoinZoom")
                    }
                }
                .sheet(item: $feuille) { f in
                    switch f {
                    case .liste:
                        ListeAnnotations(annot: annot, nombreDePages: charge.pdf.pageCount, ouvrir: { r in
                            if !enSession { annot.actif = true; annot.prendreOutil("sel"); annot.selection = r.x.id }
                            annot.visibles = true
                            if r.x.t == "note" { annot.noteOuverte = r.x.id }
                            allerA = SautPDF(page: r.x.p)
                        }, pageDe: { charge.pdf.page(at: $0.p)?.bounds(for: .cropBox) })
                        .modifier(AvecLeTemps())
                    case .pages:
                        NavigationStack {
                            SommaireEtPages(pdf: charge.pdf, page: lien.page ?? 0) { allerA = SautPDF(page: $0); feuille = nil }
                                .background(Color.Contrat.amb)
                                .navigationTitle("Document")
                                #if os(iOS)
                                .navigationBarTitleDisplayMode(.inline)
                                #endif
                                .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Fermer", systemImage: "xmark") { feuille = nil } } }
                        }
                        .presentationDetents([.medium, .large])
                        .modifier(AvecLeTemps())
                    }
                }
                .modifier(SaisiesAnnotation(annot: annot, lien: lien, lecture: enSession, occupe: feuille != nil))
                #if os(iOS)
                .sheet(item: $copie) { FeuilleDePartage(url: $0.url).presentationDetents([.medium, .large]) }
                #else
                .fileExporter(isPresented: Binding(get: { copie != nil }, set: { if !$0 { copie = nil } }),
                              document: copie, contentType: copie?.type ?? .pdf, defaultFilename: copie?.nom) { _ in }
                #endif
        } else if illisible || (!surImage && !bib.documentPresent(doc.id)) {
            CarteVide(titre: illisible ? "△ Ce fichier ne peut pas être lu" : synchro.enReception(doc.id) ? "↓ Document en réception" : "△ Document pas sur cet appareil",
                      phrase: illisible ? "Il est gardé tel quel." : synchro.enReception(doc.id) ? "Il s’ouvrira dès son arrivée." : "Il arrivera avec la synchronisation.") {}
                .padding(20)
        } else {
            ProgressView()
        }
    }

    private func charger() {
        guard charge == nil else { return }
        if let im = doc.image {
            guard let d = Images.octets(im), let pdf = DessinAnnotation.pageDImage(d) else { illisible = true; return }
            let a = AnnotateurPDF(attId: doc.id, empreinte: nil, bib: bib, moi: compte.session?.utilisateur, image: bib.element(doc.element), surImage: true)
            a.pdf = pdf
            charge = (pdf, d); annot = a
            return
        }
        guard let d = bib.document(doc.id) else { return }
        guard let pdf = PDFDocument(data: d) else { illisible = true; return }
        let a = AnnotateurPDF(attId: doc.id, empreinte: pdf.empreinteAnnotations(d), bib: bib, moi: compte.session?.utilisateur)
        a.pdf = pdf
        a.nom = doc.nom; a.offrir = versProtocole != nil
        charge = (pdf, d); annot = a
        if let s = doc.passage, a.memeFichier(s) {
            a.sources = SourcesSurPDF(cadre: s)
            Task { try? await Task.sleep(for: .seconds(3.2)); a.sources = nil }
        }
        repris = doc.reprise
        // Ouvert à son début alors qu'une page attend : la même proposition que pour un protocole (`reprPdfLigne`).
        if !doc.reprise, doc.page == nil, doc.element != nil { proposee = bib.lectureAReprendre(.pdf, doc.id) }
    }

    // MARK: la tête

    /// Une légende longue ne se coupe pas dans la tête : elle se lit en entier au pied.
    private var legendeLongue: Bool { surImage && doc.nom.count > 34 }
    private var titre: String { legendeLongue ? "Image" : doc.nom }
    private var sousTitre: String {
        if surImage { return legendeLongue || doc.nom == "Image" ? "" : "Image" }
        guard let n = charge?.pdf.pageCount, n > 0 else { return "" }
        return "Page \((lien.page ?? 0) + 1) sur \(n)"
    }

    @ToolbarContentBuilder private var barre: some ToolbarContent {
        if let annot, annot.actif {
            ToolbarItem(placement: .confirmationAction) { Button("Terminé") { bouger { annot.actif = false } } }
        } else {
            ToolbarItem(placement: .cancellationAction) {
                Button("Fermer", systemImage: enSession ? "xmark" : "chevron.backward") { fermer() }
            }
            if let annot, let charge, !enSession {
                ToolbarItemGroup(placement: .primaryAction) {
                    Menu("Partager une copie", systemImage: "square.and.arrow.up") {
                        if !annot.vues.isEmpty { Button("Avec les annotations", systemImage: "pencil.and.scribble") { partager(charge, avec: annot) } }
                        Button(annot.vues.isEmpty ? (surImage ? "L’image" : "Le document") : "Sans les annotations", systemImage: surImage ? "photo" : "doc") { partager(charge, avec: nil) }
                    }
                    if doc.annotable { menuPlus(annot) }
                }
            }
        }
    }

    private func menuPlus(_ annot: AnnotateurPDF) -> some View {
        @Bindable var a = annot
        return Menu("Plus", systemImage: "ellipsis") {
            Toggle("Montrer les annotations", systemImage: "eye", isOn: $a.visibles)
            #if os(iOS)
            // Seul un iPad a un Apple Pencil : ailleurs, le doigt annote toujours.
            if UIDevice.current.userInterfaceIdiom == .pad { Toggle("Annoter au doigt", systemImage: "hand.draw", isOn: $a.reglages.auDoigt) }
            #endif
        }
    }

    // MARK: le pied

    @ViewBuilder private func pied(_ pdf: PDFDocument, _ annot: AnnotateurPDF) -> some View {
        VStack(spacing: 8) {
            // Au-dessus de la rangée, comme dans la PWA (A1607) : « Annoter » et les commandes restent au même endroit.
            if enSession { TempsDeSession() }
            if legendeLongue {
                Text(doc.nom).font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 16).padding(.vertical, 10)
                    .frame(maxWidth: 580, alignment: .leading)
                    .verreDeLecture(RoundedRectangle(cornerRadius: 22))
                    .padding(.horizontal, 12)
            }
            if cherchant { barreRecherche }
            else {
                PiedDocument(annot: annot, lien: lien, lecture: enSession || !doc.annotable, protocole: versProtocole) { commandes(pdf, annot) }
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func commandes(_ pdf: PDFDocument, _ annot: AnnotateurPDF) -> some View {
        HStack(spacing: 12) {
            if doc.annotable, !enSession {
                Button { cherchant = false; annot.actif = true; premiereFois(annot) } label: {
                    Label("Annoter", systemImage: "pencil.tip")
                }
                .buttonStyle(.pwaPlein).controlSize(.small)
            }
            Spacer(minLength: 0)
            let n = doc.annotable ? annot.liste(.tout).count : 0
            let pages = pdf.pageCount > 1
            if pages || !surImage || n > 0 || large {
                HStack(spacing: 2) {
                    if pages { bouton("Sommaire et pages", "list.bullet") { if large { bouger { colonne.toggle() } } else { feuille = .pages } } }
                    if !surImage { bouton("Chercher", "magnifyingglass") { ouvrirRecherche() } }
                    if n > 0 {
                        bouton("Liste des annotations", "text.bubble") { feuille = .liste }
                            .overlay(alignment: .topTrailing) {
                                Text("\(n)").font(.system(size: 11, weight: .bold)).monospacedDigit().foregroundStyle(Color.Contrat.onPrimary)
                                    .padding(.horizontal, 5).frame(minWidth: 18, minHeight: 18).background(Color.Contrat.act, in: .capsule)
                                    .offset(x: -1, y: 1).allowsHitTesting(false).accessibilityHidden(true)
                            }
                            .accessibilityValue("\(n)")
                    }
                    if large {
                        bouton("Réduire", "minus.magnifyingglass") { lien.zoomer(1 / 1.4) }
                        bouton("Agrandir", "plus.magnifyingglass") { lien.zoomer(1.4) }
                    }
                }
                .padding(.horizontal, 6).padding(.vertical, 2)
                .verreDeLecture(Capsule())
            }
        }
        .padding(.horizontal, 4)
    }
    private func bouton(_ nom: String, _ symbole: String, _ agir: @escaping () -> Void) -> some View {
        Button(action: agir) {
            Image(systemName: symbole).font(.system(size: 19, weight: .medium)).foregroundStyle(Color.Contrat.ink)
                .frame(width: 46, height: 46).contentShape(.rect)
        }
        .buttonStyle(.appui()).accessibilityLabel(nom)
    }

    /// Dite une fois par lancement : ce que font un doigt et deux doigts ne se devine pas.
    private static var dit = false
    private func premiereFois(_ annot: AnnotateurPDF) {
        #if os(iOS)
        guard !Self.dit else { return }
        Self.dit = true
        annot.annonce = annot.reglages.auDoigt ? "Un doigt annote, deux doigts déplacent la page" : "L’Apple Pencil annote, le doigt déplace la page"
        #endif
    }

    // MARK: chercher

    private func ouvrirRecherche() {
        guard !actif else { return }
        bouger { cherchant = true }
        chercheAuClavier = true
    }
    /// La recherche tient au pied, au-dessus du clavier : le champ, le compte, l'occurrence suivante (`#pdfHlCount`,
    /// `#pdfHlPrev`). Une recherche sans résultat le dit (U14).
    private var barreRecherche: some View {
        let n = lien.trouves
        return HStack(spacing: 4) {
            Image(systemName: "magnifyingglass").foregroundStyle(Color.Contrat.ink2).accessibilityHidden(true)
            TextField("Chercher dans le document", text: $cherche)
                .textFieldStyle(.plain).focused($chercheAuClavier).submitLabel(.search).autocorrectionDisabled()
                .onSubmit { if let n, n > 1 { rang = (rang + 1) % n } }
                .frame(minHeight: 46)
            if let n {
                Text(n == 0 ? "aucun" : "\(rang % n + 1) sur \(n)").font(.ui(Mesure.tMeta, .medium)).monospacedDigit()
                    .foregroundStyle(Color.Contrat.ink2).fixedSize()
                    .accessibilityLabel(n == 0 ? "Aucun résultat" : "Occurrence \(rang % n + 1) sur \(n)")
                if n > 1 {
                    bouton("Occurrence précédente", "chevron.up") { rang = (rang + n - 1) % n }
                    bouton("Occurrence suivante", "chevron.down") { rang = (rang + 1) % n }
                }
            }
            bouton("Fermer la recherche", "xmark") { bouger { cherchant = false }; cherche = ""; chercheAuClavier = false }
        }
        .font(.ui(Mesure.tItem, .regular))
        .padding(.leading, 16).padding(.trailing, 6)
        .frame(maxWidth: 580)
        .verreDeLecture(RoundedRectangle(cornerRadius: 26))
        .rangeeDuPied()
    }

    // MARK: au protocole

    /// Le protocole qui porte ce document, quand on peut l'écrire ; jamais pendant une session.
    private var versProtocole: VersProtocole? {
        guard !surImage, bib.atelierRefuse == nil, !bib.protocolesFermes, let el = doc.element, let p = bib.protocole(el), bib.ecrit(el),
              !bib.protocoleCoupe(el), p.commun.documents.contains(where: { $0.id == doc.id }) else { return nil }
        return VersProtocole(ou: { (bib.atelier(el)?.texte ?? "", false) }) { k, passage in
            let suite = ProtocoleAEditer(protocole: p, neuf: false, depuis: .document(doc.id),
                                         prise: PriseEnAttente(prise: k, passage: passage, page: lien.page ?? 0, outil: actif ? annot?.enMain ?? "sel" : "sel"))
            // Sans glissement : la même page, au même endroit, le protocole en plus.
            var t = Transaction(); t.disablesAnimations = true
            withTransaction(t) { aEditer = suite }
        }
    }

    // MARK: partager

    private func partager(_ c: (pdf: PDFDocument, donnees: Data), avec annot: AnnotateurPDF?) {
        let vues = annot?.vues ?? []
        let fil: (String) -> [Annotation] = { annot?.fil($0) ?? [] }
        let nom = GardeFous.texte(doc.nom, max: 80).replacingOccurrences(of: "/", with: "-") + (annot == nil ? "" : " (annoté)")
        var d: Data? = c.donnees, type = UTType.pdf
        if surImage {
            type = annot == nil ? CGImageSourceCreateWithData(c.donnees as CFData, nil).flatMap(CGImageSourceGetType).flatMap { UTType($0 as String) } ?? .jpeg : .jpeg
            if annot != nil { d = DessinAnnotation.imageAvecAnnotations(c.donnees, vues, fil: fil) }
        } else if annot != nil {
            d = DessinAnnotation.pdfAvecAnnotations(c.pdf, vues, fil: fil)
        }
        guard let d, let k = CopieDocument(donnees: d, nom: nom, type: type) else {
            self.annot?.annonce = "△ La copie n’a pas pu être écrite."; return
        }
        copie = k
    }

    // MARK: messages, relève

    @ViewBuilder private func messages(_ annot: AnnotateurPDF) -> some View {
        VStack(spacing: 8) {
            if let e = proposee, !annot.actif, !enSession {
                Button { proposee = nil; repris = true; allerA = SautPDF(page: e.p - 1) } label: {
                    Label("Reprendre " + EtatReprendre.ou(e), systemImage: "arrow.down")
                        .font(.ui(Mesure.tBody, .semibold)).padding(.horizontal, 16).frame(minHeight: 44)
                        .verreDeLecture(Capsule())
                }
                .buttonStyle(.appui()).foregroundStyle(Color.Contrat.act)
            }
            AnnonceAnnotation(annot: annot)
        }
        .padding(.top, 8)
        .animation(Mouvement.calme, value: annot.annonce)
    }

    private func bouger(_ f: () -> Void) { withAnimation(calme ? Mouvement.calme : Mouvement.long, f) }

    /// `annReleve` : ce document seul ; ce qui arrive d'un autre compte se dit en une ligne (jamais pendant un soin).
    private func releverAnnotations(envoyer: Bool) async {
        guard compte.session != nil, let annot, doc.annotable else { return }
        let g = annot.gestes
        guard let n = await synchro.releverDocument(doc.id, envoyer: envoyer) else { return }
        if envoyer { envoyes = g }
        annot.relire()
        if n.a + n.r > 0, !enSession { annot.annonce = Annotations.neuvesTexte(n.a, n.r) }
    }
    /// Fermé (ou l'app quittée) avant le départ : ce qui attend part.
    private func envoyerCeQuiAttend() {
        guard compte.session != nil, let annot, annot.gestes != envoyes else { return }
        envoyes = annot.gestes
        let id = doc.id, s = synchro
        Task { _ = await s.releverDocument(id, envoyer: true) }
    }

    /// `reprPdf` : la page à l'écran, relevée au départ. À la dernière page, rien à reprendre ; à la première, rien (et la
    /// lecture reprise est retirée) ; ouvert à une page par un lien et refermé sans l'avoir quittée, il a été consulté, pas
    /// lu. Une image n'a rien à reprendre (A1563).
    private func relever() {
        guard !surImage, let el = doc.element, !bib.reprendreTait, let i = lien.page, lien.pages > 0 else { return }
        let n = lien.pages
        if i == n - 1 { bib.reprendreRetirer(.pdf, doc.id) }
        else if i == 0 { if repris { bib.reprendreRetirer(.pdf, doc.id) } }
        else if repris || i + 1 != doc.page { bib.reprendrePoser(LectureAReprendre(pdf: doc.id, page: i + 1, pages: n, element: el)) }
    }
}

// MARK: - Le temps d'une session

/// Le temps qui mène la session la plus récente, sous un document ouvert pendant un soin.
struct TempsDeSession: View {
    @Environment(Bibliotheque.self) private var bib
    var body: some View {
        if let (id, s) = bib.sessions.max(by: { $0.value.debut < $1.value.debut }), let a = bib.aideEnSession(id) { BandeTemps(aide: a, session: s) }
    }
}
/// Toute feuille ouverte en session garde le temps à son pied (A2038).
struct AvecLeTemps: ViewModifier {
    func body(content: Content) -> some View { content.safeAreaInset(edge: .bottom, spacing: 0) { TempsDeSession() } }
}

extension View {
    /// Le verre posé sur une page : assez teinté pour qu'une commande se lise quoi qu'il passe dessous.
    func verreDeLecture<S: Shape>(_ forme: S) -> some View {
        glassEffect(.regular.tint(Color.Contrat.work.opacity(0.72)), in: forme)
    }
}

// MARK: - Le sommaire et les pages

/// Le sommaire du document (A418 : seulement s'il a des signets, deux niveaux), où la page qu'on lit est marquée ; et ses
/// pages en vignettes.
struct SommaireEtPages: View {
    let pdf: PDFDocument
    let page: Int
    let aller: (Int) -> Void
    @State private var pages = false
    @State private var sommaire: [(niveau: Int, titre: String, page: Int)] = []

    var body: some View {
        ScrollViewReader { defile in
            ScrollView {
                VStack(spacing: 16) {
                    if !sommaire.isEmpty {
                        Picker("Voir", selection: $pages) { Text("Sommaire").tag(false); Text("Pages").tag(true) }
                            .pickerStyle(.segmented).labelsHidden()
                    }
                    if !pages, !sommaire.isEmpty { entrees } else { vignettes }
                }
                .padding(16)
            }
            .onAppear {
                sommaire = Self.lire(pdf)
                defile.scrollTo("p\(page)", anchor: .center)
            }
        }
    }

    /// La dernière entrée dont la page est passée.
    private var courante: Int? { sommaire.lastIndex { $0.page <= page } }

    private var entrees: some View {
        VStack(spacing: 0) {
            ForEach(Array(sommaire.enumerated()), id: \.offset) { i, e in
                let ici = i == courante
                Button { aller(e.page) } label: {
                    HStack(spacing: 12) {
                        Text(e.titre).font(.ui(Mesure.tItem, ici ? .semibold : .regular)).multilineTextAlignment(.leading)
                            .foregroundStyle(ici ? Color.Contrat.act : Color.Contrat.ink)
                            .padding(.leading, CGFloat(e.niveau) * 16)
                        Spacer(minLength: 0)
                        Text("\(e.page + 1)").font(.ui(Mesure.tBody, .regular)).monospacedDigit().foregroundStyle(Color.Contrat.ink2)
                    }
                    .padding(.horizontal, Mesure.cardPad).padding(.vertical, 10).frame(minHeight: 48)
                    .background(ici ? Color.Contrat.primarySoft : .clear)
                    .contentShape(.rect)
                }
                .buttonStyle(.appui(0.98))
                .accessibilityLabel("\(e.titre), page \(e.page + 1)")
                .accessibilityAddTraits(ici ? .isSelected : [])
                if i < sommaire.count - 1 { FiletRangee() }
            }
        }
        .clipShape(.rect(cornerRadius: Mesure.cardR))
        .carte()
    }

    private var vignettes: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: 14, alignment: .top)], spacing: 14) {
            ForEach(0..<pdf.pageCount, id: \.self) { i in
                Button { aller(i) } label: {
                    VStack(spacing: 6) {
                        VignettePage(pdf: pdf, i: i)
                            .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(i == page ? Color.Contrat.act : Color.Contrat.line, lineWidth: i == page ? 3 : 1))
                        Text("Page \(i + 1)").font(.ui(Mesure.tMeta, i == page ? .semibold : .regular))
                            .foregroundStyle(i == page ? Color.Contrat.act : Color.Contrat.ink2)
                    }
                }
                .buttonStyle(.appui()).id("p\(i)")
                .accessibilityLabel("Page \(i + 1)").accessibilityAddTraits(i == page ? .isSelected : [])
            }
        }
    }

    static func lire(_ pdf: PDFDocument) -> [(niveau: Int, titre: String, page: Int)] {
        var o: [(Int, String, Int)] = []
        func marche(_ n: PDFOutline, _ niv: Int) {
            for i in 0..<n.numberOfChildren {
                guard let c = n.child(at: i) else { continue }
                if let t = c.label, !t.isEmpty, let p = c.destination?.page { o.append((niv, t, pdf.index(for: p))) }
                if niv < 1 { marche(c, niv + 1) }
            }
        }
        if let r = pdf.outlineRoot { marche(r, 0) }
        return o
    }
}

struct VignettePage: View {
    let pdf: PDFDocument
    let i: Int
    @State private var image: ImagePlateforme?
    var body: some View {
        let b = pdf.page(at: i)?.bounds(for: .cropBox).size ?? CGSize(width: 3, height: 4)
        ZStack {
            Color.white
            if let image { Image(plateforme: image).resizable().scaledToFit() }
        }
        .aspectRatio(b.width > 0 && b.height > 0 ? b.width / b.height : 0.75, contentMode: .fit)
        .clipShape(.rect(cornerRadius: 8))
        .task { if image == nil { image = pdf.page(at: i)?.thumbnail(of: CGSize(width: 240, height: 340), for: .cropBox) } }
    }
}

// MARK: - La vue PDFKit

/// Ce que la visionneuse sait de la vue PDFKit : elle-même, sa page, et s'il y a du texte sélectionné.
@MainActor @Observable final class LienPDF {
    @ObservationIgnored weak var vue: PDFView?
    var texteChoisi = false
    /// La page à l'écran (0 pour la première), suivie au défilement : le titre la dit, « Reprendre » la relève (A1541).
    var page: Int?
    @ObservationIgnored var pages = 0
    /// Le nombre d'occurrences de la recherche en cours ; nil sans recherche (U14).
    var trouves: Int?

    func zoomer(_ k: CGFloat) {
        guard let v = vue else { return }
        let f = v.scaleFactorForSizeToFit
        guard f > 0 else { return }
        let n = min(max(v.scaleFactor * k, f * VuePDFZoom.plancher(v)), f * VuePDFZoom.plafond)
        v.autoScales = false
        v.scaleFactor = n
    }
    /// Le zoom, 1 à la largeur de la page (le témoin des essais).
    var zoom: CGFloat = 1
    // MARK: le texte choisi

    func lacher() { if texteChoisi { vue?.clearSelection(); texteChoisi = false }; teinter(nil) }
    /// Les occurrences de la recherche, teintées par PDFKit ; le paragraphe pris au toucher s'y ajoute.
    @ObservationIgnored var occurrences: [PDFSelection] = [] { didSet { peindre() } }
    @ObservationIgnored private var pris: PDFSelection?
    /// PDFKit ne montre une sélection que si un doigt l'a tirée : celle qu'on pose pour lui restait invisible.
    private func teinter(_ s: PDFSelection?) {
        guard s != nil || pris != nil else { return }
        pris = s?.copy() as? PDFSelection
        pris?.color = CouleurPlateforme(red: 0.09, green: 0.28, blue: 0.5, alpha: 0.24)
        peindre()
    }
    private func peindre() { let t = occurrences + (pris.map { [$0] } ?? []); vue?.highlightedSelections = t.isEmpty ? nil : t }
    /// La sélection a changé : la teinte ne reste que sur ce qui est encore pris.
    func suivre(_ texte: String?) { if let p = pris, p.string != texte { teinter(nil) } }
    /// Ce qu'on prend est toujours fait de mots entiers, et se voit : la sélection s'élargit au moment du geste, jamais sous les poignées.
    func entier() {
        guard let v = vue, let sel = v.currentSelection else { return }
        let e = sel.enMotsEntiers()
        if e.string != sel.string { v.setCurrentSelection(e, animate: false) }
    }
    /// Les lignes choisies : la page, la place, le texte.
    func lignes() -> [(page: Int, rect: CGRect, texte: String)] {
        guard let v = vue, let sel = v.currentSelection, let d = v.document else { return [] }
        return sel.selectionsByLine().flatMap { l in l.pages.map { (d.index(for: $0), l.bounds(for: $0), l.string ?? "") } }
    }
    /// Le passage choisi et sa source (`atlPrendre`) : la première page seulement, celle qu'on montrera.
    func passage(_ annot: AnnotateurPDF) -> PassagePret? {
        entier()
        guard let v = vue, let sel = v.currentSelection, let p = sel.pages.first, let n = v.document?.index(for: p) else { return nil }
        let L = lignes()
        let mots = L.map { $0.texte.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        let t = mots.isEmpty ? sel.string ?? "" : mots.joined(separator: "\n")
        guard !t.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        let g = L.filter { $0.page == n && $0.rect.width > 0.5 }.flatMap { l in
            Annotations.coins(l.rect.minX, l.rect.minY, l.rect.maxX, l.rect.maxY, quart: p.rotation / 90).map { ($0 * 100).rounded() / 100 }
        }
        return annot.source(page: n, places: g, citation: t).map { PassagePret(texte: t, source: $0) }
    }
    /// « Choisir » : un toucher prend le paragraphe (`PassagesPDF.bloc`) ; le même, retouché, le rend.
    func prendreParagraphe(_ q: CGPoint) {
        guard let v = vue, let d = v.document else { return }
        let rien = { v.clearSelection(); self.texteChoisi = false; self.teinter(nil) }
        guard let p = v.page(for: q, nearest: false) else { return rien() }
        let pt = v.convert(q, to: p)
        if texteChoisi, let s = v.currentSelection, s.pages.contains(p), s.selectionsByLine().contains(where: { $0.bounds(for: p).contains(pt) }) { return rien() }
        let quart = ((p.rotation / 90) % 4 + 4) % 4
        let L = (p.selection(for: p.bounds(for: .cropBox))?.selectionsByLine() ?? []).filter { $0.bounds(for: p).width > 0.5 }
        // La page remise droite : x vers la droite, y vers le bas, comme on la lit.
        func droit(_ r: CGRect) -> CGRect {
            switch quart {
            case 1: CGRect(x: r.minY, y: r.minX, width: r.height, height: r.width)
            case 2: CGRect(x: -r.maxX, y: r.minY, width: r.width, height: r.height)
            case 3: CGRect(x: -r.maxY, y: -r.maxX, width: r.height, height: r.width)
            default: CGRect(x: r.minX, y: -r.maxY, width: r.width, height: r.height)
            }
        }
        let lignes = L.map { l -> PassagesPDF.Ligne in
            let b = droit(l.bounds(for: p))
            let corps = (l.attributedString?.length ?? 0) > 0 ? (l.attributedString?.attribute(.font, at: 0, effectiveRange: nil) as? PolicePlateforme)?.pointSize : nil
            return .init(x0: b.minX, x1: b.maxX, y: b.maxY, h: corps.map { Double($0) } ?? Double(b.height) / 1.2, t: l.string ?? "")
        }
        guard let i = L.firstIndex(where: { $0.bounds(for: p).insetBy(dx: -4, dy: -3).contains(pt) }), let bloc = PassagesPDF.bloc(lignes, i) else { return rien() }
        let s = PDFSelection(document: d)
        for k in bloc { s.add(L[k]) }
        v.setCurrentSelection(s, animate: false)
        teinter(s)
        texteChoisi = true
    }
    /// Où est le texte choisi dans la vue.
    func cadreChoisi() -> CGRect? {
        guard let v = vue, let sel = v.currentSelection else { return nil }
        var r = CGRect.null
        for p in sel.pages { r = r.union(v.convert(sel.bounds(for: p), from: p)) }
        return r.isNull || !r.intersects(v.bounds) ? nil : r
    }
    /// Le texte choisi remonte s'il est sous la rangée du pied : on voit toujours ce qu'on a pris.
    func degager(_ bas: CGFloat) {
        #if canImport(UIKit)
        guard let v = vue, let c = cadreChoisi(), let s = VuePDF.defileurs(v).first(where: { $0.contentSize.height > $0.bounds.height }) else { return }
        let trop = min(c.maxY - (v.bounds.height - bas), c.minY - 60)
        guard trop > 0 else { return }
        let fin = s.contentSize.height + s.adjustedContentInset.bottom - s.bounds.height + bas
        s.setContentOffset(CGPoint(x: s.contentOffset.x, y: min(fin, s.contentOffset.y + trop + 12)), animated: true)
        #endif
    }

    /// Le milieu de ce qu'on regarde, au-dessus de la palette, en points de sa page.
    func centre() -> (page: Int, point: CGPoint)? {
        guard let v = vue, let d = v.document else { return nil }
        #if canImport(UIKit)
        let q = CGPoint(x: v.bounds.midX, y: v.bounds.height * 0.42)
        #else
        let q = CGPoint(x: v.bounds.midX, y: v.isFlipped ? v.bounds.height * 0.42 : v.bounds.height * 0.58)
        #endif
        guard let p = v.page(for: q, nearest: true) else { return nil }
        return (d.index(for: p), v.convert(q, to: p))
    }
}

/// Un saut demandé (sommaire, annotation, reprise) : chaque demande est neuve, même vers la même page (U13 — avec un
/// simple numéro, retoucher la même entrée après avoir défilé ne faisait rien).
struct SautPDF: Equatable {
    let page: Int
    let id = UUID()
}

#if canImport(UIKit)
typealias PolicePlateforme = UIFont
typealias GestePlateforme = UIGestureRecognizer
typealias GestePlateformeDelegue = UIGestureRecognizerDelegate
#else
typealias PolicePlateforme = NSFont
typealias GestePlateforme = NSGestureRecognizer
typealias GestePlateformeDelegue = NSGestureRecognizerDelegate
#endif

struct IdNote: Identifiable { let id: String }

extension View {
    /// Le document en plein écran sur iPhone et iPad, comme la PWA (essai iPhone : en feuille, le geste qui la ferme
    /// prenait le doigt — un trait arrêté à 30 points sur 160, la feuille qui glissait).
    @ViewBuilder func pleinEcranPDF(item: Binding<DocOuvert?>) -> some View {
        #if os(iOS)
        fullScreenCover(item: item) { d in VisionneusePDF(doc: d).couvreLaFenetre() }
        #else
        sheet(item: item) { d in VisionneusePDF(doc: d).couvreLaFenetre() }
        #endif
    }
}

/// Une copie à partager : écrite dans un dossier à elle, sous son vrai nom.
struct CopieDocument: FileDocument, Identifiable {
    static let readableContentTypes: [UTType] = [.pdf, .jpeg, .png, .webP]
    let id = UUID()
    let donnees: Data
    let nom: String
    let type: UTType
    let url: URL
    init?(donnees: Data, nom: String, type: UTType) {
        let d = FileManager.default.temporaryDirectory.appendingPathComponent("copie-" + UUID().uuidString, isDirectory: true)
        let u = d.appendingPathComponent(nom).appendingPathExtension(type.preferredFilenameExtension ?? "pdf")
        guard (try? FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)) != nil,
              (try? donnees.write(to: u, options: .atomic)) != nil else { return nil }
        self.donnees = donnees; self.nom = nom; self.type = type; url = u
    }
    init(configuration: ReadConfiguration) throws { throw CocoaError(.featureUnsupported) }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: donnees) }
}

/// Le zoom va de 25 à 400 % de la largeur, comme dans la PWA, aux boutons et au pincement (A2139) : il s'arrêtait à la
/// largeur, et une page haute ne se voyait jamais entière. Les bornes dépendent de la largeur de la vue : elles se reposent
/// quand elle change, et la part choisie est gardée (fenêtre du Mac, iPad tourné).
final class VuePDFZoom: PDFView {
    static let plafond: CGFloat = 4
    static func plancher(_ v: PDFView) -> CGFloat { (v as? VuePDFZoom)?.entiere == true ? 1 : 0.25 }
    /// Une image tient déjà entière dans l'écran : rien à gagner en dessous.
    var entiere = false
    private var ajustee: CGFloat = 0
    private func borner() {
        let f = scaleFactorForSizeToFit
        guard f > 0, f.isFinite, abs(f - ajustee) > f * 0.01 else { return }
        let auto = autoScales, part = ajustee > 0 && !auto ? scaleFactor / ajustee : 1
        ajustee = f
        // Poser une borne éteint `autoScales` : on le rend à qui n'a pas encore zoomé.
        minScaleFactor = f * Self.plancher(self); maxScaleFactor = f * Self.plafond
        scaleFactor = f * part
        if auto { autoScales = true }
    }
    #if canImport(UIKit)
    override func layoutSubviews() { super.layoutSubviews(); borner() }
    /// Le texte choisi n'a qu'un menu, la rangée du pied : celui du système s'ouvrait par-dessus, à une autre place.
    override func canPerformAction(_ action: Selector, withSender sender: Any?) -> Bool {
        sender is UIKeyCommand && super.canPerformAction(action, withSender: sender)   // ⌘C, au clavier
    }
    override func buildMenu(with builder: any UIMenuBuilder) {
        super.buildMenu(with: builder)
        if builder.system == .context { for m in [UIMenu.Identifier.standardEdit, .lookup, .learn, .share, .replace] { builder.remove(menu: m) } }
    }
    #else
    override func layout() { super.layout(); borner() }
    #endif
}

#if canImport(UIKit)
/// La feuille de partage du système : AirDrop, Fichiers, Imprimer.
struct FeuilleDePartage: UIViewControllerRepresentable {
    let url: URL
    func makeUIViewController(context: Context) -> UIActivityViewController { UIActivityViewController(activityItems: [url], applicationActivities: nil) }
    func updateUIViewController(_ v: UIActivityViewController, context: Context) {}
}

struct VuePDF: UIViewRepresentable {
    let pdf: PDFDocument
    let page: Int?
    let cherche: String
    var rang = 0
    let allerA: SautPDF?
    var annot: AnnotateurPDF? = nil
    var lien: LienPDF? = nil
    /// Une image tient entière dans l'écran, centrée ; un document remplit la largeur.
    var entiere = false
    /// L'Apple Pencil annote ici (jamais en session).
    var stylet = false
    func makeUIView(context: Context) -> PDFView { let v = VuePDFZoom(); v.entiere = entiere; regler(v, context.coordinator); return v }
    func updateUIView(_ v: PDFView, context: Context) {
        surligner(v, cherche, context.coordinator); aller(v, context.coordinator)
        // Un outil qui dessine prend un doigt ; deux doigts défilent et zooment (A1489).
        // « Annoter au doigt » éteint : un doigt défile. L'Apple Pencil annote, jamais pris par le défilement (`GesteStylet`).
        let dessine = annot?.actif == true && annot?.outil.dessine == true, doigt = annot?.reglages.auDoigt != false
        context.coordinator.pointe?.isEnabled = stylet
        annot?.styletPermis = stylet
        for g in Self.defileurs(v) {
            g.panGestureRecognizer.minimumNumberOfTouches = dessine && doigt ? 2 : 1
            g.panGestureRecognizer.allowedTouchTypes = (stylet ? [UITouch.TouchType.direct, .indirectPointer] : [.direct, .indirectPointer, .pencil]).map { NSNumber(value: $0.rawValue) }
        }
    }
    static func defileurs(_ v: UIView) -> [UIScrollView] {
        (v as? UIScrollView).map { [$0] } ?? v.subviews.flatMap(defileurs)
    }
    func makeCoordinator() -> Suivi { Suivi() }
}
#else
struct VuePDF: NSViewRepresentable {
    let pdf: PDFDocument
    let page: Int?
    let cherche: String
    var rang = 0
    let allerA: SautPDF?
    var annot: AnnotateurPDF? = nil
    var lien: LienPDF? = nil
    /// Une image tient entière dans l'écran, centrée ; un document remplit la largeur.
    var entiere = false
    var stylet = false
    func makeNSView(context: Context) -> PDFView { let v = VuePDFZoom(); v.entiere = entiere; regler(v, context.coordinator); return v }
    func updateNSView(_ v: PDFView, context: Context) { surligner(v, cherche, context.coordinator); aller(v, context.coordinator) }
    func makeCoordinator() -> Suivi { Suivi() }
}
#endif

extension VuePDF {
    func regler(_ v: PDFView, _ s: Suivi) {
        if let annot {   // le fournisseur des calques, posé AVANT le document
            s.calques.annot = annot
            v.pageOverlayViewProvider = s.calques
            // « Choisir » : le calque ne prend que les touchers posés sur une annotation. Ailleurs, le toucher rend l'annotation
            // choisie, sinon prend le paragraphe.
            #if canImport(UIKit)
            let vide = UITapGestureRecognizer(target: s, action: #selector(Suivi.vide(_:)))
            vide.cancelsTouchesInView = false
            #else
            let vide = NSClickGestureRecognizer(target: s, action: #selector(Suivi.vide(_:)))
            vide.delaysPrimaryMouseButtonEvents = false
            #endif
            vide.delegate = s
            v.addGestureRecognizer(vide)
            #if canImport(UIKit)
            let pointe = GesteStylet(s.calques)
            s.pointe = pointe
            v.addGestureRecognizer(pointe)
            #endif
        }
        v.document = pdf
        v.displayMode = entiere ? .singlePage : .singlePageContinuous
        v.autoScales = true
        v.backgroundColor = CouleurPlateforme(Color.Contrat.amb2)
        if let page, page >= 1, let p = pdf.page(at: min(page, pdf.pageCount) - 1) { v.go(to: p) }
        if let lien {
            lien.vue = v
            s.lien = lien
            let n = pdf.pageCount, i = page.map { min(max($0, 1), max(n, 1)) - 1 } ?? 0
            Task { @MainActor in if lien.page == nil { lien.page = i; lien.pages = n } }
            NotificationCenter.default.addObserver(s, selector: #selector(Suivi.selection(_:)), name: .PDFViewSelectionChanged, object: v)
            NotificationCenter.default.addObserver(s, selector: #selector(Suivi.pageChangee(_:)), name: .PDFViewPageChanged, object: v)
            if TemoinsEssai.actif { NotificationCenter.default.addObserver(s, selector: #selector(Suivi.echelle(_:)), name: .PDFViewScaleChanged, object: v) }
        }
    }
    /// Le sommaire mène à sa page une fois par choix ; on défile ensuite librement.
    @MainActor final class Suivi: NSObject, GestePlateformeDelegue {
        var fait: UUID?
        /// Le terme déjà cherché (tel que tapé : « arret » trouve « arrêt », les deux chaînes ne sont jamais égales) et
        /// ses occurrences ; la recherche n'est refaite que si le terme change (U14).
        var terme: String?
        var trouves: [PDFSelection] = []
        var montre: Int?
        let calques = FournisseurCalques()
        weak var lien: LienPDF?
        #if canImport(UIKit)
        weak var pointe: GesteStylet?
        #endif
        @objc func vide(_ g: GestePlateforme) {
            guard let a = calques.annot, let v = g.view as? PDFView else { return }
            if a.choisie != nil { a.quitterLeChoix(); return }
            guard !a.surImage else { return }
            a.offre = nil
            let q = g.location(in: v)
            // Après PDFKit, qui efface la sélection au même toucher.
            Task { @MainActor [weak self] in try? await Task.sleep(for: .milliseconds(60)); self?.lien?.prendreParagraphe(q) }
        }
        private func estVide(_ q: CGPoint, _ v: PDFView) -> Bool {
            guard let a = calques.annot, a.actif, !a.outil.dessine else { return false }
            guard let p = v.page(for: q, nearest: true), let c = calques.calque(p) else { return true }
            return !c.prend(c.convert(q, from: v))
        }
        #if canImport(UIKit)
        func gestureRecognizer(_ g: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
            (g.view as? PDFView).map { estVide(touch.location(in: $0), $0) } ?? false
        }
        func gestureRecognizer(_ g: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith autre: UIGestureRecognizer) -> Bool { true }
        #else
        func gestureRecognizer(_ g: NSGestureRecognizer, shouldAttemptToRecognizeWith event: NSEvent) -> Bool {
            (g.view as? PDFView).map { estVide($0.convert(event.locationInWindow, from: nil), $0) } ?? false
        }
        func gestureRecognizer(_ g: NSGestureRecognizer, shouldRecognizeSimultaneouslyWith autre: NSGestureRecognizer) -> Bool { true }
        #endif
        @objc func selection(_ n: Notification) {
            let s = (n.object as? PDFView)?.currentSelection?.string, t = s?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            lien?.suivre(s)
            lien?.texteChoisi = !t.isEmpty
        }
        @objc func echelle(_ n: Notification) {
            guard let v = n.object as? PDFView, v.scaleFactorForSizeToFit > 0 else { return }
            let z = v.scaleFactor / v.scaleFactorForSizeToFit
            Task { @MainActor [weak self] in self?.lien?.zoom = z }
        }
        @objc func pageChangee(_ n: Notification) {
            guard let v = n.object as? PDFView, let d = v.document, let p = v.currentPage else { return }
            let i = d.index(for: p)
            if lien?.page != i { lien?.page = i }
            lien?.pages = d.pageCount
        }
    }
    func aller(_ v: PDFView, _ s: Suivi) {
        guard let allerA, allerA.id != s.fait, let p = pdf.page(at: allerA.page) else { return }
        s.fait = allerA.id
        v.go(to: p)
    }
    /// La recherche plein texte : les occurrences surlignées, celle du rang montrée (la première au départ).
    func surligner(_ v: PDFView, _ q: String, _ s: Suivi) {
        let t = q.trimmingCharacters(in: .whitespaces)
        guard t.count >= 2 else {
            if s.terme != nil { s.terme = nil; s.trouves = []; s.montre = nil; teinter(v, []); publier(nil) }
            return
        }
        if s.terme != t {
            s.terme = t
            s.trouves = pdf.findString(t, withOptions: [.caseInsensitive, .diacriticInsensitive])
            s.montre = nil
            teinter(v, s.trouves)
            publier(s.trouves.count)
        }
        guard !s.trouves.isEmpty else { return }
        let i = rang % s.trouves.count
        guard i != s.montre else { return }
        s.montre = i
        v.go(to: s.trouves[i])   // sans la sélectionner : la barre « texte choisi » ne doit pas s'ouvrir
    }
    private func teinter(_ v: PDFView, _ l: [PDFSelection]) {
        if let lien { lien.occurrences = l } else { v.highlightedSelections = l.isEmpty ? nil : l }
    }
    /// Hors de la mise à jour de la vue : SwiftUI n'admet pas qu'un état change pendant qu'il dessine.
    private func publier(_ n: Int?) {
        guard let lien else { return }
        Task { @MainActor in if lien.trouves != n { lien.trouves = n } }
    }
}


