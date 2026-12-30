import SwiftUI
import PhotosUI
import UniformTypeIdentifiers
import AidesModele
import AidesBibliotheque

// L'ÉDITEUR DE PROTOCOLE (lot natif 6, A2010) — le Markdown de la PWA, écrit à la main, avec la barre de la PWA (B I S,
// puis Titre, Liste, Encadré, Insérer : A452, A844, A1264) et l'aperçu au dessin de la lecture (`TexteRedigeVue`). Côte à
// côte quand la place le permet (l'établi d'A593), « Texte · Aperçu » au téléphone.
//
// Chaque geste est une fonction PURE du noyau (`EditionMarkdown`), comparée à la PWA : poser un type, entourer, un
// encadré, Entrée dans une liste, ⇤ ⇥, ⌥↑ ⌥↓, la grille d'un tableau, la mise en grille d'images, la relecture.
// L'enregistrement suit celui de l'éditeur d'aide : à la pause de frappe, rien sans titre (A2001).

/// La séance d'édition d'un protocole : le brouillon, ↶ ↷ par points de reprise, l'écriture à la pause.
@MainActor @Observable
final class EditeurProtocole {
    var brouillon: Protocole
    let neuf: Bool
    private(set) var enregistre: Protocole?
    private var avant: [Protocole] = []
    private var apres: [Protocole] = []
    private var ecriture: Task<Void, Never>?
    private let bibliotheque: Bibliotheque

    init(_ p: Protocole, neuf: Bool, bibliotheque: Bibliotheque) {
        brouillon = p; self.neuf = neuf; self.bibliotheque = bibliotheque
        enregistre = neuf ? nil : p
    }

    var aUnTitre: Bool { !brouillon.titre.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    var peutAnnuler: Bool { !avant.isEmpty }
    var peutRefaire: Bool { !apres.isEmpty }

    private var derniereCle: String?
    private var derniereT = Date.distantPast
    /// Un geste : un point de reprise, puis l'écriture à la pause. `cle` regroupe la frappe d'un même champ (titre, code,
    /// date) en un seul point, comme l'éditeur d'aide (U31) — sinon chaque lettre était un pas de ↶.
    func modifier(_ cle: String? = nil, t: Date = .now, _ geste: (inout Protocole) -> Void) {
        let a = brouillon
        geste(&brouillon)
        guard brouillon != a else { return }
        let regroupe = cle != nil && cle == derniereCle && t.timeIntervalSince(derniereT) < EditeurAide.regroupement
        if !regroupe { avant.append(a); if avant.count > 100 { avant.removeFirst() } }
        derniereCle = cle; derniereT = t
        apres = []
        planifier()
    }
    /// La frappe : un point de reprise par pause, pas par lettre.
    func frappe(_ texte: String, depuis ancien: Protocole) {
        guard texte != brouillon.texte else { return }
        if ecriture == nil || derniereCle != nil { avant.append(ancien); if avant.count > 100 { avant.removeFirst() } }
        derniereCle = nil
        brouillon.texte = texte
        apres = []
        planifier()
    }
    /// A1005 : une version gardée avant la première écriture d'une séance de modification (pas pour un protocole neuf).
    private var versionGardee = false
    /// Une version restaurée remplace le brouillon : ↶ repart de là, rien ne s'écrit de plus.
    func remplacer(_ p: Protocole) {
        ecriture?.cancel(); ecriture = nil
        brouillon = p; enregistre = p; avant = []; apres = []; derniereCle = nil
    }
    /// Le protocole part à la corbeille : plus rien ne s'écrit.
    func abandonner() { ecriture?.cancel(); ecriture = nil; abandonne = true; bibliotheque.oterBrouillon(brouillon.id) }
    private var abandonne = false
    func annuler() { guard let p = avant.popLast() else { return }; derniereCle = nil; apres.append(brouillon); brouillon = p; planifier() }
    func refaire() { guard let p = apres.popLast() else { return }; derniereCle = nil; avant.append(brouillon); brouillon = p; planifier() }

    private func planifier() {
        ecriture?.cancel()
        ecriture = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(800))
            guard !Task.isCancelled else { return }
            self?.enregistrer()
            self?.ecriture = nil
        }
    }
    /// Écrire maintenant, si le protocole a un titre (rien sans titre, comme la PWA).
    func enregistrer() {
        ecriture?.cancel(); ecriture = nil
        guard !abandonne else { return }
        // Sans titre, un protocole neuf n'entre pas : il est gardé en brouillon sur l'appareil (A2020, A1544).
        guard aUnTitre else { if bibliotheque.protocole(brouillon.id) == nil { bibliotheque.garderBrouillon(brouillon) }; return }
        guard brouillon != enregistre else { return }
        if !neuf && !versionGardee, let ancien = enregistre { bibliotheque.garderVersion(ancien); versionGardee = true }
        bibliotheque.enregistrer(brouillon)
        bibliotheque.noterEcrit(.protocole, brouillon.id)
        enregistre = bibliotheque.protocole(brouillon.id) ?? brouillon
    }
}

struct EditeurProtocoleView: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(\.dismiss) private var fermer
    #if os(iOS)
    @Environment(\.horizontalSizeClass) private var classe
    #endif
    @State private var ed: EditeurProtocole
    @State private var sel: TextSelection?
    /// Le texte lâche le clavier quand une feuille d'outil s'ouvre par-dessus, et le reprend à sa fermeture (essai iPhone :
    /// derrière « Nouveau tableau », il reprenait le focus et son clavier couvrait le menu « ⋯ »).
    @FocusState private var texteFocus: Bool
    @State private var rendreFocus = false
    @State private var dernier: (a: Int, b: Int) = (0, 0)
    @State private var parLApp = false
    @State private var vue: VueEdition = .texte
    @State private var relecture = false
    @State private var tableau: FeuilleTableauCible?
    @State private var grille = false
    @State private var lien = false
    @State private var photo: PhotosPickerItem?
    @State private var photos = false
    @State private var fichier: SorteFichier?
    @State private var refus: String?
    @State private var quitterSansTitre = false
    @State private var titrePerdu = false
    @State private var aSupprimer = false
    @State private var documents = false
    @State private var versions = false
    @State private var conv: Set<String> = []

    enum VueEdition: String, CaseIterable { case texte = "Texte", apercu = "Aperçu" }
    enum SorteFichier: Identifiable { case image, video, pdf; var id: Self { self } }

    init(protocole: Protocole, neuf: Bool, bibliotheque: Bibliotheque) {
        _ed = State(initialValue: EditeurProtocole(protocole, neuf: neuf, bibliotheque: bibliotheque))
    }

    private var coteACote: Bool {
        #if os(iOS)
        classe == .regular
        #else
        true
        #endif
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                identite
                barre
                Divider()
                if coteACote {
                    HStack(spacing: 0) {
                        editeur
                        Divider()
                        apercu
                    }
                } else {
                    Picker("Vue", selection: $vue) { ForEach(VueEdition.allCases, id: \.self) { Text($0.rawValue).tag($0) } }
                        .pickerStyle(.segmented).padding(.horizontal).padding(.vertical, 6)
                    if vue == .texte { editeur } else { apercu }
                }
                pied
            }
            .background(Color.Contrat.amb)
            .navigationTitle(ed.brouillon.titre.isEmpty ? "Nouveau protocole" : ed.brouillon.titre)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar { outils }
        }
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
            Text(gardee ? "Sans titre, il n’entre pas dans la bibliothèque. Gardé en brouillon, vous le retrouvez sur l’accueil."
                 : "Sans titre, rien n’est enregistré.")
        }
        .modifier(ConfirmationSuppression(ids: [ed.brouillon.id], presente: $aSupprimer, apres: { ed.abandonner(); fermer() }))
        .sheet(isPresented: $documents) { FeuilleDocumentsProtocole(ed: ed) }
        .sheet(isPresented: $versions) { VersionsProtocole(ed: ed) }
        .sheet(isPresented: $relecture) {
            FeuilleRelectureProtocole(texte: ed.brouillon.texte, documents: ed.brouillon.commun.documents.map(\.id), conv: $conv) { r in
                ecrire(r.texte, a: r.a, b: r.b)
            }
        }
        .sheet(item: $tableau, onDismiss: { if rendreFocus { rendreFocus = false; texteFocus = true } }) { c in
            FeuilleTableau(depart: c.tableau, neuf: c.neuf) { t in poserTableau(t, cible: c) }
        }
        .sheet(isPresented: $grille) { FeuilleGrille(passage: passage()) { md in remplacerSelection(md) } }
        .alert("Lien web", isPresented: $lien) { ChampLien { url in lierWeb(url) } } message: { Text("L’adresse commence par https://") }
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
        .onDisappear { ed.enregistrer() }
    }

    // MARK: - Identité

    private var identite: some View {
        VStack(alignment: .leading, spacing: 8) {
            ChampUneLigne(invite: "Nom du protocole", texte: Binding(
                get: { ed.brouillon.commun.titre },
                set: { v in ed.modifier("titre") { $0.commun.titre = String(uneLigne(v).prefix(200)) } }), focusAuDebut: ed.neuf)
                .font(.ui(Mesure.tStep, .bold))
            // Sur une ligne quand elle tient ; sinon en deux rangées, à taille normale (essai iPhone : « Sans caté-gorie »,
            // « Brouil lon » coupés, « Validé le » rétréci à 60 % par la règle commune).
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 10) { champCode; choixCategorie; choixEtat; champValide }
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 10) { champCode; champValide }
                    HStack(spacing: 10) { choixCategorie; choixEtat; Spacer(minLength: 0) }
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(1)
            .font(.ui(Mesure.tBody, .medium))
        }
        .padding(.horizontal).padding(.vertical, 10)
    }

    private var champCode: some View {
        TextField("Code", text: Binding(get: { ed.brouillon.commun.code }, set: { v in ed.modifier("code") { $0.commun.code = String(v.prefix(24)) } }), prompt: Text("Code").foregroundStyle(Color.Contrat.ink2))
            .frame(minWidth: 80, maxWidth: 120)
            #if os(iOS)
            .textInputAutocapitalization(.characters)
            #endif
    }
    private var choixCategorie: some View {
        Picker("Catégorie", selection: Binding(get: { ed.brouillon.commun.categorie }, set: { v in ed.modifier { $0.commun.categorie = v } })) {
            Text("Sans catégorie").tag("")
            ForEach(bibliotheque.categories) { c in Text(c.nom).tag(c.id) }
        }
        .fixedSize()
    }
    private var choixEtat: some View {
        Picker("État", selection: Binding(get: { ed.brouillon.commun.statut }, set: { v in ed.modifier { $0.commun.statut = v } })) {
            ForEach([Statut.brouillon, .aRelire, .validee], id: \.self) { Text($0.mot).tag($0) }
        }
        .fixedSize()
    }
    private var champValide: some View {
        TextField("Validé le (AAAA-MM)", text: Binding(get: { ed.brouillon.commun.valideLe }, set: { v in ed.modifier("valide") { $0.commun.valideLe = String(v.prefix(10)) } }), prompt: Text("Validé le (AAAA-MM)").foregroundStyle(Color.Contrat.ink2))
            .frame(minWidth: 150, maxWidth: 170)
            #if os(iOS)
            .keyboardType(.numbersAndPunctuation)
            #endif
    }

    // MARK: - La barre (A452, A844, A1264)

    private var barre: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 4) {
                bouton("Gras", "bold", "b") { entourer("**") }
                bouton("Italique", "italic", "i") { entourer("*") }
                bouton("Barré", "strikethrough", nil) { entourer("~~") }
                bouton("Surligné", "highlighter", nil) { entourer("==") }
                // ⌘K pose « [sélection](https://) », l'adresse sélectionnée ; redit dans un lien encore sans adresse, il le
                // retire (A1250). « Insérer › Lien web… » reste pour qui a l'adresse en main.
                bouton("Lien (⌘K)", "link", "k") { let (a, b) = bornes(); appliquer(EditionMarkdown.lien(ed.brouillon.texte, a, b)) }
                Divider().frame(height: 24)
                Menu {
                    Button("Texte") { typer(.p) }.keyboardShortcut("0", modifiers: [.command, .option])
                    Button("Grand titre  #") { typer(.h1) }.keyboardShortcut("1", modifiers: [.command, .option])
                    Button("Titre  ##") { typer(.h2) }.keyboardShortcut("2", modifiers: [.command, .option])
                    Button("Sous-titre  ###") { typer(.h3) }.keyboardShortcut("3", modifiers: [.command, .option])
                } label: { etiquette("Titre", "textformat.size") }
                Menu {
                    Button("Liste à puces", systemImage: "list.bullet") { typer(.ul) }.keyboardShortcut("8", modifiers: [.command, .shift])
                    Button("Liste numérotée", systemImage: "list.number") { typer(.ol) }.keyboardShortcut("7", modifiers: [.command, .shift])
                    Button("Liste cochable", systemImage: "checklist") { prefixer("- [ ] ") }
                    Button("Citation", systemImage: "text.quote") { prefixer("> ") }
                } label: { etiquette("Liste", "list.bullet") }
                bouton("Remonter d’un niveau", "decrease.indent", "[") { niveau(sortir: true) }
                bouton("Descendre d’un niveau", "increase.indent", "]") { niveau(sortir: false) }
                Menu {
                    ForEach(Self.registres, id: \.marque) { r in
                        Button(r.mot, systemImage: r.icone) { encadre(r.marque) }
                    }
                } label: { etiquette("Encadré", "exclamationmark.triangle") }
                Menu {
                    Button("Image…", systemImage: "photo") { photos = true }
                    Button("Image d’un fichier…", systemImage: "doc.richtext") { fichier = .image }
                    Button("Vidéo…", systemImage: "film") { fichier = .video }
                    Divider()
                    Button("Tableau…", systemImage: "tablecells") { ouvrirTableau() }
                    Button("Mettre en grille…", systemImage: "square.grid.2x2") { grille = true }
                    Button("Filet", systemImage: "minus") { insererBloc("---") }
                    Divider()
                    Menu("Lien vers un document", systemImage: "link") {
                        ForEach(ed.brouillon.commun.documents) { d in Button(d.nom) { lierDocument(d) } }
                        Button("Joindre un PDF…", systemImage: "paperclip") {
                            if let d = DocumentEssai.pdf { joindreDocument(d, nom: "Document d’essai.pdf") } else { fichier = .pdf }
                        }
                    }
                    Button("Lien web…", systemImage: "globe") { lien = true }
                } label: { etiquette("Insérer", "plus") }
                Divider().frame(height: 24)
                bouton("Monter la ligne", "arrow.up", nil, .option) { deplacer(-1) }
                bouton("Descendre la ligne", "arrow.down", nil, .option) { deplacer(1) }
            }
            .padding(.horizontal).padding(.vertical, 6)
        }
        // Fondu aux bords : la barre coupée net à droite ne disait pas qu'elle défile (essai iPhone).
        .mask {
            HStack(spacing: 0) {
                LinearGradient(colors: [.clear, .black], startPoint: .leading, endPoint: .trailing).frame(width: 14)
                Color.black
                LinearGradient(colors: [.black, .clear], startPoint: .leading, endPoint: .trailing).frame(width: 20)
            }
        }
        .font(.ui(Mesure.tBody, .semibold))
        .background(Color.Contrat.work)
    }

    private func bouton(_ nom: String, _ icone: String, _ touche: Character?, _ mod: EventModifiers = .command, action: @escaping () -> Void) -> some View {
        let b = Button(action: action) { Image(systemName: icone).frame(minWidth: 36, minHeight: 36) }
            .buttonStyle(.plain).foregroundStyle(Color.Contrat.ink)
            .accessibilityLabel(nom).help(nom)
        return Group {
            if let touche { b.keyboardShortcut(KeyEquivalent(touche), modifiers: mod) }
            else if icone == "arrow.up" { b.keyboardShortcut(.upArrow, modifiers: mod) }
            else if icone == "arrow.down" { b.keyboardShortcut(.downArrow, modifiers: mod) }
            else { b }
        }
    }
    private func etiquette(_ mot: String, _ icone: String) -> some View {
        Label(mot, systemImage: icone).labelStyle(.titleAndIcon).padding(.horizontal, 8).frame(minHeight: 36)
            .foregroundStyle(Color.Contrat.ink)
    }

    /// Les quatre registres (A407) : le mot de la PWA, le marqueur que GitHub rend (`mdCalloutLines`).
    static let registres: [(mot: String, marque: String, icone: String)] = [
        ("Alerte", "CAUTION", "exclamationmark.octagon"), ("Attention", "WARNING", "exclamationmark.triangle"),
        ("Information", "NOTE", "info.circle"), ("Confirmation", "TIP", "checkmark.circle"),
    ]

    // MARK: - Le texte et l'aperçu

    private var editeur: some View {
        TextEditor(text: Binding(get: { ed.brouillon.texte }, set: { saisir($0) }), selection: $sel)
            .font(.ui(Mesure.tItem, .regular))
            .scrollContentBackground(.hidden)
            .padding(.horizontal, 10)
            .background(Color.Contrat.cardBg)
            .accessibilityLabel("Texte du protocole, en Markdown")
            .focused($texteFocus)
            .onChange(of: sel) { _, _ in dernier = bornes() }
    }

    private var apercu: some View {
        ScrollView {
            Group {
                if ed.brouillon.texte.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Text("L’aperçu paraît ici, au dessin de la lecture.").foregroundStyle(Color.Contrat.ink3)
                        .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    TexteRedigeVue(texte: ed.brouillon.texte, images: ed.brouillon.commun.images, videos: ed.brouillon.videos,
                                   documents: ed.brouillon.commun.documents)
                }
            }
            .padding()
            .frame(maxWidth: 738, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .accessibilityLabel("Aperçu")
    }

    /// Le pied : le compte du plafond (A754), les tableaux trop larges (A1528), la relecture.
    private var pied: some View {
        let t = ed.brouillon.texte
        let c = EditionMarkdown.compte(EditionMarkdown.longueur(t))
        let larges = EditionMarkdown.texteLarges(EditionMarkdown.tableauxLarges(t))
        let n = EditionMarkdown.relecture(t, documents: ed.brouillon.commun.documents.map(\.id), conv: conv).count
        return HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                if let c { Text(c.texte).foregroundStyle(c.alerte ? Color.Contrat.warn : Color.Contrat.ink2) }
                if !larges.isEmpty { Text(larges).foregroundStyle(Color.Contrat.warn) }
            }
            Spacer()
            if n > 0 {
                Button { relecture = true } label: {
                    Label(n > 1 ? "\(n) remarques" : "1 remarque", systemImage: "list.bullet").labelStyle(.titleAndIcon)
                }
                .accessibilityHint("La relecture du texte")
            }
        }
        .font(.ui(Mesure.tMeta, .semibold))
        .padding(.horizontal).padding(.vertical, (c == nil && larges.isEmpty && n == 0) ? 0 : 8)
    }

    @ToolbarContentBuilder
    private var outils: some ToolbarContent {
        ToolbarItem(placement: .confirmationAction) {
            Button("Terminé") { terminer() }.font(.ui(Mesure.tBody, .bold))
        }
        ToolbarItemGroup(placement: .primaryAction) {
            Button { ed.annuler() } label: { Image(systemName: "arrow.uturn.backward") }
                .disabled(!ed.peutAnnuler).keyboardShortcut("z", modifiers: .command)
                .accessibilityLabel("Annuler le dernier geste")
            Button { ed.refaire() } label: { Image(systemName: "arrow.uturn.forward") }
                .disabled(!ed.peutRefaire).keyboardShortcut("z", modifiers: [.command, .shift])
                .accessibilityLabel("Rétablir")
            Menu {
                // U24 : ce que l'éditeur de la PWA règle aussi (`reviewEvery`, `attFieldsetHtml`).
                Picker("Revérifier tous les", selection: Binding(get: { ed.brouillon.commun.revoirTousLes },
                                                                 set: { v in ed.modifier { $0.commun.revoirTousLes = v } })) {
                    ForEach(EditeurOutils.avec([12, 24, 36], ed.brouillon.commun.revoirTousLes), id: \.self) { Text("\($0) mois").tag($0) }
                }
                .pickerStyle(.menu)
                Button(ed.brouillon.commun.documents.isEmpty ? "Documents joints" : "Documents joints\u{00A0}· \(ed.brouillon.commun.documents.count)",
                       systemImage: "doc.on.doc") { documents = true }
                if !ed.neuf || bibliotheque.protocole(ed.brouillon.id) != nil {
                    let nc = ed.brouillon.imagesNonCitees.count
                    if nc > 0 {
                        Button(nc > 1 ? "Retirer \(nc) images que le texte ne cite plus" : "Retirer l’image que le texte ne cite plus", systemImage: "photo.badge.minus") {
                            let ids = Set(ed.brouillon.imagesNonCitees.map(\.id))
                            ed.modifier { $0.commun.images.removeAll { ids.contains($0.id) } }
                        }
                    }
                    Button("Versions précédentes…", systemImage: "clock.arrow.circlepath") { versions = true }
                    Divider()
                    Button("Supprimer…", systemImage: "trash", role: .destructive) { aSupprimer = true }
                }
            } label: { Image(systemName: "ellipsis") }
            .accessibilityLabel("Plus d’actions")
        }
    }

    /// Le protocole sans titre est gardé en brouillon sur l'appareil.
    private var gardee: Bool { bibliotheque.brouillons.gardes.contains { $0.id == ed.brouillon.id } }

    private func terminer() {
        if !ed.aUnTitre {
            ed.enregistrer()   // garde le brouillon avant de poser la question
            if bibliotheque.protocole(ed.brouillon.id) == nil && (ed.peutAnnuler || gardee) { quitterSansTitre = true; return }
            // Audit U2 : un protocole existant dont on a vidé le titre perdait en silence tout ce qui suivait.
            if bibliotheque.protocole(ed.brouillon.id) != nil { titrePerdu = true; return }
        }
        ed.enregistrer()
        fermer()
    }

    // MARK: - La sélection, en unités UTF-16 (celles du noyau et de la PWA)

    private func bornes() -> (a: Int, b: Int) {
        let t = ed.brouillon.texte
        guard let s = sel else { return (t.utf16.count, t.utf16.count) }
        switch s.indices {
        case .selection(let r):
            let a = min(r.lowerBound, t.endIndex), b = min(r.upperBound, t.endIndex)
            return (a.utf16Offset(in: t), b.utf16Offset(in: t))
        default:
            return (t.utf16.count, t.utf16.count)
        }
    }
    private func poserSelection(_ a: Int, _ b: Int, dans t: String) {
        let n = t.utf16.count
        let x = String.Index(utf16Offset: min(max(a, 0), n), in: t), y = String.Index(utf16Offset: min(max(b, 0), n), in: t)
        sel = TextSelection(range: x..<y)
        dernier = (a, b)
    }

    /// Écrire le résultat d'un geste : le texte, puis la sélection qui le suit.
    private func ecrire(_ texte: String, a: Int, b: Int) {
        parLApp = true
        ed.modifier { $0.texte = texte }
        poserSelection(a, b, dans: texte)
        parLApp = false
    }
    private func appliquer(_ s: Saisie?) { if let s { ecrire(s.texte, a: s.a, b: s.b) } }

    /// La frappe. Entrée dans une liste ou un encadré passe par `mdListEnter` (A809) : la puce suivante, ou la sortie.
    private func saisir(_ v: String) {
        let ancien = ed.brouillon
        let old = ancien.texte
        if !parLApp, v.utf16.count == old.utf16.count + 1 {
            let (a, b) = dernier
            let ou: Int? = {
                if a == b, a <= old.utf16.count, Self.insere(old, v, a) { return a }
                // la sélection n'a pas encore suivi : le premier écart
                let u = Array(old.utf16), w = Array(v.utf16)
                var p = 0; while p < u.count && u[p] == w[p] { p += 1 }
                return Self.insere(old, v, p) ? p : nil
            }()
            if let ou, let r = EditionMarkdown.entree(old, ou, ou) {
                appliquer(r)
                return
            }
        }
        ed.frappe(v, depuis: ancien)
    }
    /// `v` est `old` avec un retour à la ligne inséré en `a` ?
    static func insere(_ old: String, _ v: String, _ a: Int) -> Bool {
        let u = Array(old.utf16), w = Array(v.utf16)
        guard a <= u.count, w.count == u.count + 1, w[a] == 10 else { return false }
        return Array(w[..<a]) == Array(u[..<a]) && Array(w[(a + 1)...]) == Array(u[a...])
    }

    // MARK: - Les gestes

    private func entourer(_ m: String) { let (a, b) = bornes(); appliquer(EditionMarkdown.entourer(ed.brouillon.texte, a, b, marque: m)) }
    private func typer(_ k: EditionMarkdown.TypeBloc) { let (a, b) = bornes(); appliquer(EditionMarkdown.typeBloc(ed.brouillon.texte, a, b, k)) }
    private func prefixer(_ p: String) { let (a, b) = bornes(); appliquer(EditionMarkdown.prefixer(ed.brouillon.texte, a, b, p)) }
    private func encadre(_ mot: String) { let (a, b) = bornes(); appliquer(EditionMarkdown.encadre(ed.brouillon.texte, a, b, mot: mot)) }
    private func niveau(sortir: Bool) { let (a, b) = bornes(); appliquer(EditionMarkdown.niveau(ed.brouillon.texte, a, b, sortir: sortir)) }
    private func deplacer(_ d: Int) { let (a, b) = bornes(); appliquer(EditionMarkdown.deplacer(ed.brouillon.texte, a, b, d)) }
    private func insererBloc(_ ligne: String) {
        let (a, _) = bornes()
        appliquer(EditionMarkdown.inserer(ed.brouillon.texte, a, ligne + "\n", bloc: true))
    }
    /// Le passage sélectionné (pour « Mettre en grille ») ; sans sélection, tout le texte.
    private func passage() -> String {
        let (a, b) = bornes(), t = ed.brouillon.texte as NSString
        return a < b ? t.substring(with: NSRange(location: a, length: b - a)) : ed.brouillon.texte
    }
    private func remplacerSelection(_ md: String) {
        let (a0, b0) = bornes(), t = ed.brouillon.texte as NSString
        let (a, b) = a0 < b0 ? (a0, b0) : (0, t.length)
        let v = t.replacingCharacters(in: NSRange(location: a, length: b - a), with: md)
        ecrire(v, a: a + (md as NSString).length, b: a + (md as NSString).length)
    }
    private func lierDocument(_ d: AidesModele.Document) {
        let (a, b) = bornes(), t = ed.brouillon.texte as NSString
        let lib = a < b ? t.substring(with: NSRange(location: a, length: b - a)) : d.nom
        let md = "[" + uneLigne(lib).replacingOccurrences(of: "]", with: ")") + "](att:" + d.id + ")"
        let v = t.replacingCharacters(in: NSRange(location: a, length: b - a), with: md)
        ecrire(v, a: a + (md as NSString).length, b: a + (md as NSString).length)
    }
    private func lierWeb(_ url: String) {
        let u = url.trimmingCharacters(in: .whitespacesAndNewlines)
        guard u.lowercased().hasPrefix("https://") || u.lowercased().hasPrefix("http://") else { refus = "△ L’adresse doit commencer par https://"; return }
        let (a, b) = bornes(), t = ed.brouillon.texte as NSString
        let lib = a < b ? t.substring(with: NSRange(location: a, length: b - a)) : u
        let md = "[" + uneLigne(lib).replacingOccurrences(of: "]", with: ")") + "](" + u + ")"
        let v = t.replacingCharacters(in: NSRange(location: a, length: b - a), with: md)
        ecrire(v, a: a + (md as NSString).length, b: a + (md as NSString).length)
    }

    // MARK: - Tableau (A609, A786, A1528)

    private func ouvrirTableau() {
        rendreFocus = texteFocus
        texteFocus = false
        let (a, _) = bornes()
        if let t = EditionMarkdown.tableau(ed.brouillon.texte, a: a) {
            tableau = FeuilleTableauCible(tableau: t, neuf: false)
        } else {
            tableau = FeuilleTableauCible(tableau: .vide(colonnes: 3, rangees: 2), neuf: true)
        }
    }
    private func poserTableau(_ t: EditionMarkdown.Tableau, cible: FeuilleTableauCible) {
        let md = EditionMarkdown.markdown(t)
        if cible.neuf {
            insererBloc(md)
        } else {
            let v = (ed.brouillon.texte as NSString).replacingCharacters(in: NSRange(location: cible.tableau.de, length: cible.tableau.a - cible.tableau.de), with: md)
            let fin = cible.tableau.de + (md as NSString).length
            ecrire(v, a: fin, b: fin)
        }
    }

    // MARK: - Médias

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
        insererBloc("![](img:\(id))")
    }
    private func joindreVideo(_ d: Data, nom: String) {
        switch bibliotheque.joindreVideo(d, nom: nom, deja: ed.brouillon.videos.count) {
        case .success(let v):
            ed.modifier { $0.videos.append(v) }
            insererBloc("![](vid:\(v.id))")
        case .failure(let e): refus = Self.motRefus(e, video: true)
        }
    }
    private func joindreDocument(_ d: Data, nom: String) {
        switch bibliotheque.joindreDocument(d, nom: nom, deja: ed.brouillon.commun.documents.count) {
        case .success(let doc):
            ed.modifier { $0.commun.documents.append(doc) }
            lierDocument(doc)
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
                    Text("Aucun document joint. « Insérer › Lien vers un document › Joindre un PDF… » en ajoute un.")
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

    func body(content: Content) -> some View {
        #if os(iOS)
        content.fullScreenCover(item: $cible) { c in editeur(c).couvreLaFenetre() }
        #else
        content.sheet(item: $cible) { c in editeur(c).couvreLaFenetre().frame(minWidth: 900, minHeight: 680) }
        #endif
    }

    /// Un texte reçu plus long que la borne a été coupé à la lecture : modifié ici, il repartirait coupé et perdrait sa
    /// fin partout (`_mdCoupes`, lot 8). Il se modifie là où il est entier.
    @ViewBuilder private func editeur(_ c: ProtocoleAEditer) -> some View {
        if !c.neuf && bibliotheque.protocoleCoupe(c.protocole.id) {
            NavigationStack {
                ContentUnavailableView("Texte trop long pour être modifié ici", systemImage: "text.badge.xmark",
                                       description: Text("Ce protocole dépasse \(Migration.texteProtocoleMax.formatted()) caractères : cet appareil n’en lit que le début. Modifiez-le dans l’application web, où il est entier."))
                    .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Terminé") { cible = nil } } }
            }
        } else {
            EditeurProtocoleView(protocole: c.protocole, neuf: c.neuf, bibliotheque: bibliotheque)
        }
    }
}

struct ProtocoleAEditer: Identifiable {
    let protocole: Protocole
    let neuf: Bool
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
