import SwiftUI
import PhotosUI
import UniformTypeIdentifiers
import AidesModele
import AidesBibliotheque

// L'ÉDITEUR DE PROTOCOLE PAR BLOCS (A2044, renverse la page à deux champs d'A2010) — la page est celle de la lecture : on
// touche un passage, on l'écrit sur place. En bas, une seule barre, qui montre ce qui sert au bloc ouvert. « ＋ » ajoute,
// « Aa » met en forme, un appui long déplace. Le Markdown reste la source, et se modifie en entier par le plan.
// L'enregistrement suit celui de l'éditeur d'aide : à la pause de frappe, rien sans titre (A2001).

struct EditeurProtocoleView: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(\.dismiss) private var fermer
    @State private var ed: EditeurProtocole
    @State private var seance: SeanceBlocs
    @State private var glisser: GlisserBlocs
    @State private var fenetre = FenetreConnue.taille
    /// Une seule feuille à la fois ; en se fermant, elle rend le clavier au bloc ouvert.
    @State private var feuille: Feuille?
    @State private var suite: Feuille?
    @State private var photo: PhotosPickerItem?
    @State private var photos = false
    @State private var fichier: SorteFichier?
    @State private var but: ButMedia = .bloc
    @State private var refus: String?
    @State private var lien = false
    @State private var legende = false
    @State private var legendeTexte = ""
    @State private var quitterSansTitre = false
    @State private var titrePerdu = false
    @State private var quitter = false
    @State private var aSupprimer = false
    @State private var conv: Set<String> = []
    /// À côté de son PDF (A2211).
    private let depuis: DepartAtelier?
    private let prise: PriseEnAttente?
    @State private var cote = AtelierCote()
    @State private var commence = false
    @State private var changeEntreTemps = false
    @State private var repartir = false
    @State private var message: String?
    @State private var lu: DocOuvert?
    @AppStorage("partDuDocument") private var part = 0.5

    enum SorteFichier: Identifiable { case image, video, pdf; var id: Self { self } }
    /// Où va le média choisi : un bloc dessous, la puce du curseur, à la place d'une image, une case.
    enum ButMedia: Equatable { case bloc, puce, remplacer(Int), lien, atelier }
    enum Feuille: Identifiable {
        case ajout, plan, markdown, coller, reglages, relecture, tableau(FeuilleTableauCible, bloc: Int?), grille
        var id: String {
            switch self {
            case .ajout: "ajout"; case .plan: "plan"; case .markdown: "markdown"; case .coller: "coller"; case .reglages: "reglages"
            case .relecture: "relecture"; case .tableau(let c, _): c.id.uuidString; case .grille: "grille"
            }
        }
    }

    init(protocole: Protocole, neuf: Bool, bibliotheque: Bibliotheque, depuis: DepartAtelier? = nil, prise: PriseEnAttente? = nil) {
        self.depuis = depuis; self.prise = prise
        let e = EditeurProtocole(protocole, neuf: neuf, bibliotheque: bibliotheque), s = SeanceBlocs(e)
        _ed = State(initialValue: e)
        _seance = State(initialValue: s)
        _glisser = State(initialValue: GlisserBlocs(s))
    }

    /// Le plan reste à gauche quand la fenêtre le permet.
    private var large: Bool { fenetre.width >= 980 && !aCote }
    /// Le document et le texte côte à côte ; sinon l'un ou l'autre (un iPhone couché est large, pas assez haut).
    private var aCote: Bool { cote.document != nil && fenetre.width >= 900 && fenetre.height >= 560 }
    private var surLeDocument: Bool { cote.document != nil && !aCote && cote.devant }
    private var enAtelier: Bool { ed.aPart || cote.document != nil }

    var body: some View {
        NavigationStack {
            ecran
            .background(Color.Contrat.amb)
            .toolbar { outils }
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
        }
        .mesureTenue(CGSize.self) { $0.size } action: { fenetre = $0 }
        .tint(Color.Contrat.act)
        .interactiveDismissDisabled()
        .alert("Le titre est vide", isPresented: $titrePerdu) {
            if let t = bibliotheque.protocole(ed.brouillon.id)?.titre, !t.isEmpty {
                Button("Reprendre « \(t) »") { ed.modifier { $0.commun.titre = t }; ed.enregistrer(); fermer() }
            }
            Button("Revenir", role: .cancel) {}
        } message: { Text("Sans titre, vos derniers changements ne sont pas enregistrés. Donnez-lui un titre, ou reprenez l’ancien.") }
        .alert("Ce protocole n’a pas de titre", isPresented: $quitterSansTitre) {
            if gardee { Button("Garder en brouillon") { fermer() } }
            Button("Quitter sans le garder", role: .destructive) { ed.abandonner(); fermer() }
            Button("Lui donner un titre", role: .cancel) {}
        } message: {
            Text(gardee ? "Sans titre, il n’entre pas dans la bibliothèque. Gardé en brouillon, vous le retrouvez dans Travail."
                 : "Sans titre, rien n’est enregistré.")
        }
        .alert("Quitter sans enregistrer ?", isPresented: $quitter) {
            Button("Enregistrer et quitter") { enregistrer() }
            Button("Ne pas garder les changements", role: .destructive) { ed.rendreOrigine(); fermer() }
            Button("Continuer d’écrire", role: .cancel) {}
        } message: {
            Text(ed.neuf ? "Ce protocole ne sera pas gardé." : "Le protocole redevient comme à l’ouverture.")
        }
        .modifier(ConfirmationSuppression(ids: [ed.brouillon.id], presente: $aSupprimer, apres: { ed.abandonner(); fermer() }))
        .sheet(item: $feuille, onDismiss: apresFeuille) { f in contenu(f) }
        .alert("Lien web", isPresented: $lien) { ChampLien { url in lierWeb(url) } } message: { Text("L’adresse commence par https://") }
        .alert("Légende", isPresented: $legende) {
            TextField("Légende", text: $legendeTexte)
            Button("Annuler", role: .cancel) {}
            Button("Écrire") { reglerMedia { MD.reglerLegende($0, video: $1.video, id: $1.id, rang: 0, legendeTexte) } }
        }
        .alert("Fichier non ajouté", isPresented: Binding(get: { refus != nil }, set: { if !$0 { refus = nil } })) {
            Button("OK", role: .cancel) {}
        } message: { Text(refus ?? "") }
        .photosPicker(isPresented: $photos, selection: $photo, matching: .images)
        .onChange(of: photo) { _, item in
            guard let item else { return }
            Task { if let d = try? await item.loadTransferable(type: Data.self) { await ajouterImage(d) }; photo = nil }
        }
        .fileImporter(isPresented: Binding(get: { fichier != nil }, set: { if !$0 { fichier = nil } }),
                      allowedContentTypes: types(fichier)) { r in
            let sorte = fichier
            guard case .success(let url) = r, let sorte else { return }
            let acces = url.startAccessingSecurityScopedResource()
            defer { if acces { url.stopAccessingSecurityScopedResource() } }
            guard let d = try? Data(contentsOf: url) else { refus = "△ Ce fichier n’a pas pu être lu."; return }
            switch sorte {
            case .image: Task { await ajouterImage(d) }
            case .video: joindreVideo(d, nom: url.lastPathComponent)
            case .pdf: joindreDocument(d, nom: url.lastPathComponent)
            }
        }
        .modifier(QuestionsAtelier(message: $message, change: $changeEntreTemps, repartir: $repartir, lu: $lu,
                                   remplacer: { terminer(remplacer: true) }, repartirDuPublie: { seance.fermer(); ed.repartirDuPublie(); rangerLeDocument() }))
        .onAppear(perform: commencer)
        .onDisappear { noterLaPage(); ed.quitter() }
        .enPartant { noterLaPage(); ed.enregistrer() }
    }

    // MARK: - À côté de son PDF (A2211)

    private var ecran: some View {
        HStack(spacing: 0) {
            if aCote {
                volet(titreDuPDF).frame(width: fenetre.width * part)
                PoigneeDesVolets(part: $part, largeur: fenetre.width)
            }
            if large {
                PlanBlocs(seance: seance, markdown: { feuille = .markdown })
                    .finFondue()
                    .background(Color.Contrat.work, in: .rect(cornerRadius: Mesure.cardR))
                    .clipShape(.rect(cornerRadius: Mesure.cardR))
                    .frame(width: 320).padding(.leading, 12).padding(.bottom, 12)
            }
            PageBlocs(ed: ed, seance: seance, glisser: glisser, large: large, ajouter: { feuille = .ajout },
                      reglages: { feuille = .reglages }, relecture: { feuille = .relecture }, tableau: ouvrirTableau, conv: conv, atelier: pageAtelier) {
                BarreBlocs(seance: seance, glisser: glisser, plan: large ? nil : { feuille = .plan }, annule: cote.document != nil && !aCote, gestes: gestes)
            }
            .opacity(surLeDocument ? 0 : 1).allowsHitTesting(!surLeDocument).accessibilityHidden(surLeDocument)
        }
        .overlay { documentDevant }
    }
    /// Au téléphone, le document par-dessus la page : l'un et l'autre gardent leur place quand on va et vient.
    @ViewBuilder private var documentDevant: some View {
        if cote.document != nil, !aCote {
            volet(nil)
                .opacity(surLeDocument ? 1 : 0).allowsHitTesting(surLeDocument).accessibilityHidden(!surLeDocument)
        }
    }

    private var documents: [AidesModele.Document] { ed.brouillon.commun.documents }
    private var titreDuPDF: TitreDuPDF {
        TitreDuPDF(cote: cote, documents: documents, choisir: { d in if let d { ecrireACote(d) } else { choisirUnPDF() } }, ranger: rangerLeDocument)
    }
    private func volet(_ titre: TitreDuPDF?) -> some View {
        VoletPDF(cote: cote, seance: seance, titre: titre,
                        protocole: VersProtocole(ou: { (seance.cible.texte, seance.cibleModifiable) }, prendre: prendre),
                        annuler: { seance.annuler() }, versLigne: versLaLigne)
    }
    private var pageAtelier: PageAtelier {
        PageAtelier(aPart: ed.aPart, ouvert: cote.document != nil, documents: documents,
                    ecrire: { d in if let d { ecrireACote(d) } else { choisirUnPDF() } },
                    voir: voir, repartir: { repartir = true })
    }

    /// Ce qui ouvre l'éditeur à côté d'un document, ou le document laissé ouvert la dernière fois.
    private func commencer() {
        guard !commence else { return }
        commence = true
        switch depuis {
        case .document(let id):
            guard let d = documents.first(where: { $0.id == id }) else { break }
            ecrireACote(d, page: prise?.page)
            if let prise { cote.outil = prise.outil; prendre(prise.prise, prise.passage) }
        case .choisir: choisirUnPDF()
        case nil:
            if let a = bibliotheque.atelier(ed.brouillon.id), a.ouvert, bibliotheque.atelierRefuse == nil, let d = documents.first(where: { $0.id == a.document }) {
                ecrireACote(d); cote.devant = false
            }
        }
    }
    private func choisirUnPDF() {
        if let r = bibliotheque.atelierRefuse { message = r; return }
        seance.tenirLaCible(); seance.fermer(); seance.lacher()
        but = .atelier
        if let d = DocumentEssai.pdf { joindreDocument(d, nom: "Document d’essai.pdf") } else { apres { fichier = .pdf } }
    }
    private func ecrireACote(_ d: AidesModele.Document, page lue: Int? = nil) {
        if let r = bibliotheque.atelierRefuse { message = r; return }
        noterLaPage()
        seance.tenirLaCible(); seance.fermer(); seance.lacher()
        let a = bibliotheque.atelier(ed.brouillon.id), page = lue ?? (a?.document == d.id ? a!.page : 0)
        if seance.cibleTenue == nil, let a, !a.texte.isEmpty { seance.tenir(CibleAtelier(ligne: a.ligne, texte: a.texte, touchee: false)) }
        ed.commencerAtelier(document: d.id, page: page)
        cote.ouvrir(d, page: page)
        cote.devant = true
    }
    private func noterLaPage() {
        guard let d = cote.document else { return }
        let c = seance.cibleTenue
        bibliotheque.noterAtelier(ed.brouillon.id) { a in
            a.document = d.id; a.page = cote.page
            if let c { a.ligne = c.ligne; a.texte = String(c.texte.prefix(240)) }
        }
    }
    private func rangerLeDocument() {
        noterLaPage()
        cote.ranger()
        if bibliotheque.atelier(ed.brouillon.id) != nil { bibliotheque.noterAtelier(ed.brouillon.id) { $0.ouvert = false } }
    }
    private func versLeDocument() { seance.tenirLaCible(); seance.fermer(); seance.lacher(); cote.devant = true }
    private func versLeProtocole() { cote.devant = false; let n = seance.cible.ligne; if n >= 0 { seance.montrerLigne(n) } }
    private func prendre(_ k: EditeurProtocole.Prise, _ p: PassagePret) {
        let avant = seance.cible.texte
        cote.annulable = false
        guard let image = p.image else { dire(seance.prendre(k, p.texte, p.source), k, avant); return }
        Task {
            guard let r = await Task.detached(priority: .userInitiated, operation: { Reduction.reduire(image) }).value else {
                cote.annonce = "△ Ce dessin n’a pas pu être mis en image."; return
            }
            let n = p.texte.replacingOccurrences(of: ".pdf", with: "", options: .caseInsensitive)
            dire(seance.prendreImage(r.donnees, l: r.l, h: r.h, legende: n, p.source), k, avant)
        }
    }
    private func dire(_ r: EditeurProtocole.ResultatPrise, _ k: EditeurProtocole.Prise, _ avant: String) {
        switch r {
        case .posee(_, let sansSource):
            noterLaPage()
            Retour.jouer(.selection)
            if sansSource { cote.annonce = "Ce protocole garde déjà la source de 600 lignes\u{00A0}: le texte est posé, sans sa source." }
            else if !aCote {
                cote.annulable = true
                let court = avant.count > 40 ? String(avant.prefix(40)) + "…" : avant
                cote.annonce = k == .remplacer || k == .completer ? "Ligne mise à jour"
                    : avant.isEmpty ? "Ajouté au protocole" : "Ajouté après «\u{00A0}" + court + "\u{00A0}»"
            }
        case .imagesPleines: cote.annonce = "Image non ajoutée\u{00A0}: ce protocole a déjà \(ed.brouillon.commun.images.count) images, \(Images.maxNombre) ou \(Images.mo(Images.maxProtocole)) au plus."
        case .vide: cote.annonce = "Ce passage ne contient pas de texte à prendre."
        case .tropLong: cote.annonce = "Le texte dépasserait \(Migration.texteProtocoleMax.formatted()) caractères."
        }
    }
    /// Un crochet du document : sa ligne devient celle qu'on peut remplacer ou compléter.
    private func versLaLigne(_ o: OrigineLigne) {
        seance.fermer(); seance.lacher()
        seance.tenir(CibleAtelier(ligne: o.ligne, texte: o.texte, touchee: true))
        cote.devant = false
        seance.montrerLigne(seance.cible.ligne)
    }
    /// La page d'une ligne : son passage, à côté si l'on écrit à côté du document, sinon dans le lecteur (`srcVoir`).
    private func voir(_ o: OrigineLigne) {
        guard let d = documents.first(where: { $0.id == o.source.document }) else {
            message = "Ce document n’est plus joint au protocole." + (o.source.citation.map { " Il disait\u{00A0}: «\u{00A0}\($0.prefix(200))\u{00A0}»." } ?? "")
            return
        }
        if enAtelier, bibliotheque.atelierRefuse == nil {
            if cote.document?.id == d.id { versLeDocument() } else { ecrireACote(d) }
            cote.montrer(o.source)
        } else {
            seance.fermer(); seance.lacher()
            lu = DocOuvert(id: d.id, nom: Bibliotheque.nomPDF(d.nom), page: (o.source.page ?? 0) + 1, passage: o.source)
        }
    }
    private func terminer(remplacer: Bool = false) {
        seance.fermer(); seance.lacher()
        noterLaPage()
        switch ed.terminer(remplacer: remplacer) {
        case .fait: cote.ranger(); fermer()
        case .sansTitre: cote.devant = false; message = "Donnez un titre au protocole avant de terminer."
        case .change: changeEntreTemps = true
        case .interdit: message = "Vous n’écrivez plus dans cette bibliothèque. Votre mise à jour reste gardée sur cet appareil."
        }
    }

    // MARK: - Les feuilles

    @ViewBuilder private func contenu(_ f: Feuille) -> some View {
        switch f {
        case .ajout:
            FeuilleAjout(dessous: seance.ouvert != nil || !seance.choisis.isEmpty, choisir: choisir)
        case .plan:
            NavigationStack {
                PlanBlocs(seance: seance, markdown: { suite = .markdown; feuille = nil }, aller: { feuille = nil })
                    .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Fermer", systemImage: "xmark") { feuille = nil } } }
            }
            .presentationDetents([.medium, .large])
        case .markdown:
            FeuilleMarkdown(texte: ed.brouillon.texte, titre: "Markdown") { t in seance.corps(t, bloc: nil) }
        case .coller:
            FeuilleMarkdown(texte: "", titre: "Coller du Markdown") { t in
                if !t.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { seance.ajouter(texte: t, ouvrirLe: false); seance.choisis = [] }
            }
        case .reglages:
            ReglagesProtocole(ed: ed, relecture: { suite = .relecture; feuille = nil }, supprimer: { feuille = nil; aSupprimer = true })
        case .relecture:
            FeuilleRelectureProtocole(texte: ed.brouillon.texte, documents: ed.brouillon.commun.documents.map(\.id), conv: $conv) { r in
                seance.corps(r.texte, bloc: nil)
            }
        case .tableau(let c, let i):
            FeuilleTableau(depart: c.tableau, neuf: c.neuf) { t in
                let md = MD.markdown(t)
                if let i { seance.remplacer(i, md) } else { seance.ajouter(texte: md, ouvrirLe: false) }
            }
        case .grille:
            FeuilleGrille(passage: passageChoisi) { md in mettreEnGrille(md) }
        }
    }
    private func apresFeuille() {
        if let s = suite { suite = nil; feuille = s; return }
        if seance.ouvert != nil { seance.prendre() }
    }

    private func choisir(_ t: FeuilleAjout.Choix) {
        feuille = nil
        switch t {
        case .bloc(let g, let tache): seance.ajouter(g, tache: tache)
        case .encadre: seance.ajouterEncadre("WARNING")
        case .tableau: suite = .tableau(FeuilleTableauCible(tableau: .vide(colonnes: 2, rangees: 2), neuf: true), bloc: nil)
        case .photo:
            but = .bloc
            if DocumentEssai.imageDemandee { Task { await ajouterImage(DocumentEssai.image ?? Data()) } } else { apres { photos = true } }
        case .image: but = .bloc; apres { fichier = .image }
        case .video: but = .bloc; apres { fichier = .video }
        case .pdf: joindre()
        case .markdown: suite = .coller
        }
    }
    /// Une feuille ne s'ouvre pas pendant qu'une autre se ferme.
    private func apres(_ geste: @escaping () -> Void) {
        Task { @MainActor in try? await Task.sleep(for: .milliseconds(550)); geste() }
    }
    private func joindre() {
        but = .lien
        if let d = DocumentEssai.pdf { joindreDocument(d, nom: "Document d’essai.pdf") } else { apres { fichier = .pdf } }
    }

    private var gestes: GestesBarre {
        GestesBarre(
            ajouter: { seance.lacher(); feuille = .ajout },
            lienWeb: { seance.lacher(); lien = true },
            documents: ed.brouillon.commun.documents,
            lierDocument: { d in seance.lier("att:" + d.id, nom: d.nom) },
            joindre: joindre,
            imageDansLaPuce: { but = .puce; seance.lacher(); photos = true },
            tableau: { if let c = seance.choisi { ouvrirTableau(c.i) } },
            remplacerImage: { if let c = seance.choisi { but = .remplacer(c.i); photos = true } },
            legende: {
                if let c = seance.choisi, let m = MD.mediaRef(c.src) { legendeTexte = m.legende; legende = true }
            },
            aligner: { al in reglerMedia { MD.reglerAlignement($0, video: $1.video, id: $1.id, rang: 0, al) } },
            grille: { feuille = .grille },
            sortirImages: {
                let i = seance.apres; seance.fermer()
                let R = MD.plages(ed.brouillon.texte); guard R.indices.contains(i) else { return }
                let s = MD.source(ed.brouillon.texte, R[i])
                if R[i].genre == .tbl { if let r = MD.sortirDuTableau(s) { seance.remplacer(i, r.texte) } }
                else { seance.remplacer(i, MD.sortirDeListe(s).texte) }
            })
    }
    private func reglerMedia(_ f: (String, MD.MediaRef) -> String?) {
        guard let c = seance.choisi, let m = MD.mediaRef(c.src), let s = f(c.src, m) else { return }
        seance.remplacer(c.i, s)
    }
    private func ouvrirTableau(_ i: Int) {
        let R = MD.plages(ed.brouillon.texte)
        guard R.indices.contains(i), let t = MD.tableau(MD.source(ed.brouillon.texte, R[i]), a: 0) else { return }
        feuille = .tableau(FeuilleTableauCible(tableau: t, neuf: false), bloc: i)
    }
    private var passageChoisi: String {
        let R = MD.plages(ed.brouillon.texte)
        return seance.choisis.sorted().filter { R.indices.contains($0) }.map { MD.source(ed.brouillon.texte, R[$0]) }.joined(separator: "\n\n")
    }
    private func mettreEnGrille(_ md: String) {
        let ids = seance.choisis.sorted()
        guard let i = ids.first else { return }
        var t = ed.brouillon.texte
        for x in ids.dropFirst().reversed() { if let c = MD.supprimerBloc(t, x) { t = c.texte } }
        seance.plusieurs = false
        seance.corps(MD.remplacerBloc(t, i, md), bloc: i)
    }

    // MARK: - La barre du haut

    @ToolbarContentBuilder private var outils: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button("Fermer", systemImage: "xmark") {
                seance.fermer()
                // Quitter l'atelier ne demande rien : tout est gardé, et rien n'est publié avant « Terminer ».
                if ed.aPart || (cote.document != nil && ed.aUnTitre) { fermer(); return }
                if ed.change { quitter = true; return }
                if !gardee { ed.abandonner() }   // un brouillon rouvert puis refermé reste gardé
                fermer()
            }
        }
        if cote.document != nil, !aCote {
            ToolbarItem(placement: .principal) { SegmentAtelier(devant: cote.devant, document: versLeDocument, protocole: versLeProtocole) }
        }
        if surLeDocument {
            ToolbarItem(placement: .primaryAction) {
                TitreDuPDF(cote: cote, documents: documents, choisir: { d in if let d { ecrireACote(d) } else { choisirUnPDF() } }, ranger: rangerLeDocument, court: true)
            }
        }
        // Au téléphone, à côté d'un document, « annuler » est dans la barre du bas ; sur le document, les outils ont le leur.
        ToolbarItemGroup(placement: .primaryAction) {
            if !surLeDocument, cote.document == nil || aCote { Button { seance.annuler() } label: { Image(systemName: "arrow.uturn.backward") }
                .disabled(!ed.peutAnnuler).keyboardShortcut("z", modifiers: .command)
                .accessibilityLabel("Annuler le dernier geste") }
            if !surLeDocument, cote.document == nil || aCote {
                Button { seance.refaire() } label: { Image(systemName: "arrow.uturn.forward") }
                    .disabled(!ed.peutRefaire).keyboardShortcut("z", modifiers: [.command, .shift])
                    .accessibilityLabel("Rétablir")
            }
        }
        // « Terminer » est du côté du protocole.
        if !surLeDocument {
            ToolbarItem(placement: .confirmationAction) {
                Button { if enAtelier { terminer() } else { enregistrer() } } label: { Text(enAtelier ? "Terminer" : "Enregistrer").fontWeight(.semibold).foregroundStyle(Color.Contrat.onPrimary) }
                    .buttonStyle(.glassProminent).tint(Color.Contrat.act)
                    .keyboardShortcut("s", modifiers: .command)
            }
        }
    }

    /// Le protocole sans titre est gardé en brouillon sur l'appareil.
    private var gardee: Bool { bibliotheque.brouillons.gardes.contains { $0.id == ed.brouillon.id } }

    private func enregistrer() {
        seance.fermer(); seance.lacher()
        if !ed.aUnTitre {
            ed.enregistrer()   // garde le brouillon avant de poser la question
            if bibliotheque.protocole(ed.brouillon.id) == nil && (ed.peutAnnuler || gardee) { quitterSansTitre = true; return }
            // Audit U2 : un protocole existant dont on a vidé le titre perdait en silence tout ce qui suivait.
            if bibliotheque.protocole(ed.brouillon.id) != nil { titrePerdu = true; return }
        }
        ed.enregistrer()
        fermer()
    }

    // MARK: - Liens et médias

    private func lierWeb(_ url: String) {
        let u = url.trimmingCharacters(in: .whitespacesAndNewlines)
        guard u.lowercased().hasPrefix("https://") || u.lowercased().hasPrefix("http://") else { refus = "△ L’adresse doit commencer par https://"; return }
        if seance.ouvert == nil { seance.neuf(apres: seance.apres) }
        seance.lier(u, nom: u)
    }
    private func types(_ s: SorteFichier?) -> [UTType] {
        switch s {
        case .image: [.image]
        case .video: [.movie, .mpeg4Movie, .quickTimeMovie]
        case .pdf: [.pdf]
        case nil: []
        }
    }
    private func ajouterImage(_ d: Data) async {
        let r = await Task.detached(priority: .userInitiated) { Reduction.reduire(d) }.value
        guard let r else { refus = "△ Cette image n’a pas pu être lue."; return }
        var id: String?
        ed.modifier { id = $0.ajouterImage(r.donnees, l: r.l, h: r.h) }
        guard let id else {
            refus = ed.brouillon.commun.images.count >= Images.maxNombre
                ? "△ Image non ajoutée : la limite de \(Images.maxNombre) images est atteinte."
                : "△ Image non ajoutée : elle dépasserait \(Images.mo(Images.maxProtocole)) d’images pour ce protocole."
            return
        }
        switch but {
        case .remplacer(let i):
            // Une autre image : un autre identifiant, la même place, la même légende, la même largeur.
            let R = MD.plages(ed.brouillon.texte)
            guard R.indices.contains(i), case let s = MD.source(ed.brouillon.texte, R[i]), let m = MD.mediaRef(s) else { return }
            seance.remplacer(i, s.replacingOccurrences(of: "](" + (m.video ? "vid:" : "img:") + m.id + ")", with: "](img:" + id + ")"))
        case .puce: seance.ajouterMedia("![](img:\(id))", dansLaPuce: true)
        default: seance.ajouterMedia("![](img:\(id))")
        }
    }
    private func joindreVideo(_ d: Data, nom: String) {
        switch bibliotheque.joindreVideo(d, nom: nom, deja: ed.brouillon.videos.count) {
        case .success(let v):
            ed.modifier { $0.videos.append(v) }
            seance.ajouterMedia("![](vid:\(v.id))")
        case .failure(let e): refus = Self.motRefus(e, video: true)
        }
    }
    private func joindreDocument(_ d: Data, nom: String) {
        switch bibliotheque.joindreDocument(d, nom: nom, deja: ed.brouillon.commun.documents.count) {
        case .success(let doc):
            ed.modifier { $0.commun.documents.append(doc) }
            if but == .atelier { ecrireACote(doc); return }
            if seance.ouvert == nil { seance.neuf(apres: seance.apres) }
            seance.lier("att:" + doc.id, nom: doc.nom)
        case .failure(let e): refus = Self.motRefus(e, video: false)
        }
    }
    static func motRefus(_ e: Bibliotheque.RefusFichier, video: Bool) -> String {
        switch e {
        case .illisible: video ? "△ Ce fichier n’est pas une vidéo MP4, MOV ou WebM." : "△ Ce fichier n’est pas un PDF."
        case .tropLourd: video ? "△ Vidéo trop lourde : 30 Mo au plus." : "△ Document trop lourd : 15 Mo au plus."
        case .tropNombreux: video ? "△ \(Bibliotheque.maxVideos) vidéos au plus par protocole." : "△ \(Bibliotheque.maxDocuments) documents au plus par protocole."
        }
    }
}

// MARK: - Le lien web

private struct ChampLien: View {
    let poser: (String) -> Void
    @State private var url = "https://"
    var body: some View {
        TextField("Adresse", text: $url, prompt: Text("Adresse").foregroundStyle(Color.Contrat.ink2))
            #if os(iOS)
            .keyboardType(.URL).textInputAutocapitalization(.never)
            #endif
            .autocorrectionDisabled()
        Button("Annuler", role: .cancel) {}
        Button("Lier") { poser(url) }
    }
}

// MARK: - La grille d'un tableau (A609, A786)

struct FeuilleTableauCible: Identifiable {
    let id = UUID()
    var tableau: EditionMarkdown.Tableau
    var neuf: Bool
}

/// La fenêtre « Tableau » : une case par champ, les rangées et colonnes ajoutées ou retirées, l'en-tête de ligne et de
/// colonne ; rien n'est écrit avant « Poser » (la PWA rend aussi le texte d'avant sur « Annuler »).
struct FeuilleTableau: View {
    @Environment(\.dismiss) private var fermer
    @State var t: EditionMarkdown.Tableau
    @State private var abandon = false
    /// Une case ne garde pas le clavier quand on ajoute une rangée ou une colonne : il recouvrait le menu « ⋯ ».
    @FocusState private var caseFocus: Bool
    let depart: EditionMarkdown.Tableau
    let neuf: Bool
    let poser: (EditionMarkdown.Tableau) -> Void

    init(depart: EditionMarkdown.Tableau, neuf: Bool, poser: @escaping (EditionMarkdown.Tableau) -> Void) {
        _t = State(initialValue: depart); self.depart = depart; self.neuf = neuf; self.poser = poser
    }
    private var change: Bool { t != depart }

    private var colonnes: Int { max(1, t.tete.count) }

    var body: some View {
        NavigationStack {
            ScrollView([.horizontal, .vertical]) {
                Grid(alignment: .leading, horizontalSpacing: 6, verticalSpacing: 6) {
                    if t.avecTete {
                        GridRow {
                            ForEach(0..<colonnes, id: \.self) { c in
                                TextField("En-tête \(c + 1)", text: Binding(get: { c < t.tete.count ? t.tete[c] : "" }, set: { if c < t.tete.count { t.tete[c] = $0 } }), prompt: Text("En-tête \(c + 1)").foregroundStyle(Color.Contrat.ink2), axis: .vertical)
                                    .font(.ui(Mesure.tBody, .bold)).frame(width: 150).champPWA()
                                    .focused($caseFocus)
                            }
                        }
                    }
                    ForEach(t.rangees.indices, id: \.self) { r in
                        GridRow {
                            ForEach(0..<colonnes, id: \.self) { c in
                                TextField("", text: Binding(get: { r < t.rangees.count && c < t.rangees[r].count ? t.rangees[r][c] : "" },
                                                            set: { if r < t.rangees.count && c < t.rangees[r].count { t.rangees[r][c] = $0 } }), axis: .vertical)
                                    .font(.ui(Mesure.tBody, c == 0 && t.colonneTete ? .bold : .regular)).frame(width: 150).champPWA()
                                    .accessibilityLabel("Case \(r + 1), \(c + 1)")
                                    .focused($caseFocus)
                            }
                        }
                    }
                }
                .padding()
            }
            .safeAreaInset(edge: .bottom) {
                VStack(alignment: .leading, spacing: 8) {
                    if colonnes > MiniMarkdown.maxColonnes {
                        Text(EditionMarkdown.texteLarges([(0, colonnes)])).foregroundStyle(Color.Contrat.warn)
                    }
                    // P2-16 : une ligne qui tient au téléphone — deux ajouts et « ⋯ » pour les retraits et les en-têtes ;
                    // la grille entière quand la place le permet (A792).
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 12) {
                            Toggle("Ligne d’en-tête", isOn: Binding(get: { t.avecTete }, set: { t.basculerTete($0) })).fixedSize()
                            Toggle("Colonne d’en-tête", isOn: $t.colonneTete).fixedSize()
                            ajouts
                            Button("Retirer la dernière rangée", role: .destructive) { retirerRangee() }
                                .disabled(t.rangees.count <= 1).fixedSize()
                            Button("Retirer la dernière colonne", role: .destructive) { retirerColonne() }
                                .disabled(colonnes <= 1).fixedSize()
                        }
                        HStack(spacing: 12) {
                            ajouts
                            Spacer(minLength: 0)
                            Menu {
                                Toggle("Ligne d’en-tête", isOn: Binding(get: { t.avecTete }, set: { t.basculerTete($0) }))
                                Toggle("Colonne d’en-tête", isOn: $t.colonneTete)
                                Divider()
                                Button("Retirer la dernière rangée", role: .destructive) { retirerRangee() }.disabled(t.rangees.count <= 1)
                                Button("Retirer la dernière colonne", role: .destructive) { retirerColonne() }.disabled(colonnes <= 1)
                            } label: {
                                Image(systemName: "ellipsis").frame(minWidth: 44, minHeight: 32)
                            }
                            .simultaneousGesture(TapGesture().onEnded { caseFocus = false })
                            .accessibilityLabel("Plus d’outils du tableau")
                        }
                    }
                    .buttonStyle(.pwaContour).controlSize(.small)
                }
                .font(.ui(Mesure.tBody, .semibold))
                .padding()
                .background(Color.Contrat.work)
                .overlay(alignment: .top) { Rectangle().fill(Color.Contrat.line).frame(height: 1) }
            }
            .navigationTitle(neuf ? "Nouveau tableau" : "Tableau")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                // U10 : comme `mdToolQuit`, on ne jette pas un tableau modifié sans demander.
                ToolbarItem(placement: .cancellationAction) { Button("Annuler") { if change { abandon = true } else { fermer() } } }
                ToolbarItem(placement: .confirmationAction) { Button("Poser") { poser(t); fermer() }.font(.ui(Mesure.tBody, .bold)) }
            }
            .interactiveDismissDisabled(change)
            .alert("Abandonner les modifications du tableau ?", isPresented: $abandon) {
                Button("Abandonner", role: .destructive) { fermer() }
                Button("Revenir au tableau", role: .cancel) {}
            }
        }
    }

    private var ajouts: some View {
        Group {
            Button("＋ Rangée") { caseFocus = false; t.rangees.append(Array(repeating: "", count: colonnes)) }.fixedSize()
            Button("＋ Colonne") { caseFocus = false; ajouterColonne() }.fixedSize()
        }
    }
    private func retirerRangee() { if t.rangees.count > 1 { t.rangees.removeLast() } }

    private func ajouterColonne() {
        t.tete.append(""); t.alignements.append("")
        for i in t.rangees.indices { t.rangees[i].append("") }
        t.largeurs = nil
    }
    private func retirerColonne() {
        guard colonnes > 1 else { return }
        t.tete.removeLast()
        if !t.alignements.isEmpty { t.alignements.removeLast() }
        for i in t.rangees.indices where !t.rangees[i].isEmpty { t.rangees[i].removeLast() }
        t.largeurs = nil
    }
}

// MARK: - Les documents joints (U24, `attFieldsetHtml`)

/// Renommer ou retirer un PDF joint. Retirer ne touche pas au fichier d'un autre élément ; un lien du texte qui y menait
/// est dit avant (il ne mènera plus nulle part), jamais réécrit en silence.
struct FeuilleDocumentsProtocole: View {
    @Environment(\.dismiss) private var fermer
    let ed: EditeurProtocole
    @State private var aRetirer: AidesModele.Document?

    private func cite(_ d: AidesModele.Document) -> Bool { ed.brouillon.texte.contains("(att:" + d.id) }

    var body: some View {
        NavigationStack {
            List {
                Group {
                if ed.brouillon.commun.documents.isEmpty {
                    Text("Aucun document joint. « Ajouter », puis « PDF », en joint un.")
                        .foregroundStyle(Color.Contrat.ink2)
                }
                ForEach(ed.brouillon.commun.documents) { d in
                    HStack {
                        Image(systemName: "doc.richtext").foregroundStyle(Color.Contrat.ink3).accessibilityHidden(true)
                        TextField("Nom du document", text: Binding(
                            get: { ed.brouillon.commun.documents.first { $0.id == d.id }?.nom ?? "" },
                            set: { v in ed.modifier("doc-" + d.id) { p in
                                if let i = p.commun.documents.firstIndex(where: { $0.id == d.id }) { p.commun.documents[i].nom = String(uneLigne(v).prefix(120)) }
                            } }), prompt: Text("Nom du document").foregroundStyle(Color.Contrat.ink2))
                        Button("Retirer", role: .destructive) { aRetirer = d }.foregroundStyle(Color.Contrat.crit)
                            .buttonStyle(.borderless)
                    }
                }
            }
                .rangeePWA()
            }
            .listePWA()
            .navigationTitle("Documents joints")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Terminé") { fermer() } } }
            .alert(aRetirer.map { "Retirer « \($0.nom) » ?" } ?? "", isPresented: Binding(get: { aRetirer != nil }, set: { if !$0 { aRetirer = nil } }),
                   presenting: aRetirer) { d in
                Button("Retirer", role: .destructive) { ed.modifier { $0.commun.documents.removeAll { $0.id == d.id } } }
                Button("Garder", role: .cancel) {}
            } message: { d in
                Text(cite(d) ? "Le texte y renvoie : ce lien ne mènera plus nulle part. La relecture le signalera."
                     : "Il ne sera plus joint à ce protocole.")
            }
        }
    }
}

// MARK: - Mettre en grille (A755)

struct FeuilleGrille: View {
    @Environment(\.dismiss) private var fermer
    let passage: String
    let poser: (String) -> Void
    @State private var colonnes = 0

    var body: some View {
        let essai = EditionMarkdown.grille(passage, colonnes: 2)
        NavigationStack {
            Form {
                Group {
                if let essai {
                    Section {
                        Picker("Colonnes", selection: $colonnes) { ForEach(2...4, id: \.self) { Text("\($0) colonnes").tag($0) } }
                            .pickerStyle(.segmented)
                    } footer: { Text("\(essai.images) images, chacune avec son libellé au-dessus s’il y en a un. Rien d’autre ne change.") }
                } else {
                    Text("Choisissez le passage à mettre en grille : au moins deux images, chacune avec son libellé au-dessus (facultatif).")
                        .foregroundStyle(Color.Contrat.ink2)
                }
            }
                .rangeePWA()
            }
            .listePWA()
            .navigationTitle("Mettre en grille")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Annuler") { fermer() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Mettre en grille") {
                        if let r = EditionMarkdown.grille(passage, colonnes: colonnes) { poser(r.md) }
                        fermer()
                    }
                    .disabled(essai == nil)
                }
            }
            .onAppear { colonnes = EditionMarkdown.colonnesConseillees(essai?.images ?? 2) }
        }
    }
}

// MARK: - La relecture (A459, A815, A821, A824)

/// Une rangée par remarque ; « Corriger » pose le correctif affiché ; « Tout corriger » dès deux points du même genre
/// (A824, protocole seulement). Jamais bloquant, rien sans le geste.
struct FeuilleRelectureProtocole: View {
    @Environment(\.dismiss) private var fermer
    let texte: String
    let documents: [String]
    @Binding var conv: Set<String>
    let appliquer: (Saisie) -> Void
    @State private var courant = ""

    var body: some View {
        let P = EditionMarkdown.relecture(courant, documents: documents, conv: conv)
        let nDose = P.filter { $0.genre == "dose" && $0.correctif != nil }.count, nTitre = P.filter { $0.genre == "titre" }.count
        NavigationStack {
            List {
                Group {
                if nTitre > 1 || nDose > 1 {
                    Section {
                        if nTitre > 1 { Button("Tout convertir en titres (\(nTitre))") { tout("titre") } }
                        if nDose > 1 { Button("Tout corriger l’écriture des doses (\(nDose))") { tout("dose") } }
                    }
                }
                Section {
                    ForEach(Array(P.enumerated()), id: \.offset) { _, p in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(p.cible).font(.ui(Mesure.tItem, .semibold))
                            Text(p.detail).font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2)
                            Text("Ligne \(p.ln + 1)").font(.ui(Mesure.tMeta, .medium)).foregroundStyle(Color.Contrat.ink3)
                            if let fx = p.correctif {
                                Button(p.genre == "titre" ? "En faire un titre" : "Corriger") { corriger(p, fx) }
                                    .buttonStyle(.pwaContour).controlSize(.small)
                                    .accessibilityHint("Écrit « \(fx) »")
                            }
                        }
                        .padding(.vertical, 4)
                    }
                } footer: { Text("Jamais le contenu clinique : aucune valeur n’est jugée ni calculée.") }
            }
                .rangeePWA()
            }
            .listePWA()
            .overlay { if P.isEmpty { ContentUnavailableView("Rien à signaler", systemImage: "checkmark.circle") } }
            .navigationTitle(P.count > 1 ? "\(P.count) remarques" : "Relecture")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Terminé") { fermer() } } }
            .onAppear { courant = texte }
        }
    }

    private func corriger(_ p: EditionMarkdown.Point, _ fx: String) {
        let t = courant as NSString
        guard p.a <= t.length, t.substring(with: NSRange(location: p.de, length: p.a - p.de)) == p.avant else { return }
        courant = t.replacingCharacters(in: NSRange(location: p.de, length: p.a - p.de), with: fx)
        if p.genre == "titre", let n = p.niveau, let g = p.gras { conv.insert("\(n)|\(g)") }
        let fin = p.de + (fx as NSString).length
        appliquer(Saisie(texte: courant, a: fin, b: fin))
    }
    private func tout(_ genre: String) {
        let r = EditionMarkdown.toutCorriger(courant, documents: documents, genre: genre, conv: conv)
        courant = r.texte
        conv.formUnion(r.conv)
        appliquer(Saisie(texte: courant, a: 0, b: 0))
    }
}

// MARK: - Ouvrir l'éditeur

/// L'éditeur par-dessus l'écran : plein écran sur iPhone et iPad, feuille sur Mac (comme l'éditeur d'aide).
struct PresenterEditeurProtocole: ViewModifier {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Binding var cible: ProtocoleAEditer?
    var apres: (() -> Void)? = nil

    func body(content: Content) -> some View {
        #if os(iOS)
        content.fullScreenCover(item: $cible, onDismiss: apres) { c in editeur(c).couvreLaFenetre() }
        #else
        content.sheet(item: $cible, onDismiss: apres) { c in editeur(c).couvreLaFenetre().fenetreEntiere() }
        #endif
    }

    /// Un texte reçu plus long que la borne a été coupé à la lecture : modifié ici, il repartirait coupé et perdrait sa
    /// fin partout (`_mdCoupes`, lot 8). Il se modifie là où il est entier.
    @ViewBuilder private func editeur(_ c: ProtocoleAEditer) -> some View {
        if bibliotheque.protocolesFermes {
            DisqueFerme { cible = nil }
        } else if !c.neuf && bibliotheque.protocoleCoupe(c.protocole.id) {
            NavigationStack {
                ContentUnavailableView("Texte trop long pour être modifié ici", systemImage: "text.badge.xmark",
                                       description: Text("Ce protocole dépasse \(Migration.texteProtocoleMax.formatted()) caractères : cet appareil n’en lit que le début. Modifiez-le dans l’application web, où il est entier."))
                    .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Terminé") { cible = nil } } }
            }
        } else {
            EditeurProtocoleView(protocole: c.protocole, neuf: c.neuf, bibliotheque: bibliotheque, depuis: c.depuis, prise: c.prise)
        }
    }
}

struct ProtocoleAEditer: Identifiable {
    let protocole: Protocole
    let neuf: Bool
    /// À côté d'un PDF (A2211) : celui-ci, ou un à choisir.
    var depuis: DepartAtelier? = nil
    /// Un passage à y poser d'emblée (« Au protocole », dans le lecteur).
    var prise: PriseEnAttente? = nil
    var id: String { protocole.id }
    /// Un protocole neuf (`blankProtocol`), en brouillon, dans la catégorie ouverte (A725).
    static func neuf(categorie: String? = nil, bibliotheque: String? = nil) -> ProtocoleAEditer {
        var p = Protocole.vierge()
        p.commun.statut = .brouillon
        if let c = categorie { p.commun.categorie = c }
        p.commun.bibliotheque = bibliotheque
        return ProtocoleAEditer(protocole: p, neuf: true)
    }
}
