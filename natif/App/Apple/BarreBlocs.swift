import SwiftUI
import AidesModele
import AidesBibliotheque

// LA BARRE DE L'ÉDITEUR DE PROTOCOLE (A2044) : une seule, au pouce, qui montre ce qui sert au bloc ouvert. Rien d'ouvert :
// « Ajouter » et « Plan ».

struct GestesBarre {
    var ajouter: () -> Void
    var lienWeb: () -> Void
    var documents: [AidesModele.Document]
    var lierDocument: (AidesModele.Document) -> Void
    var joindre: () -> Void
    var imageDansLaPuce: () -> Void
    var tableau: () -> Void
    var remplacerImage: () -> Void
    var legende: () -> Void
    var aligner: (String) -> Void
    var grille: () -> Void
    var sortirImages: () -> Void
}

struct BarreBlocs: View {
    let seance: SeanceBlocs
    let glisser: GlisserBlocs
    /// Le plan en feuille ; nil quand il est déjà à gauche.
    let plan: (() -> Void)?
    /// Au téléphone, à côté d'un document, la barre du haut n'a pas la place d'« annuler » : il est ici.
    var annule = false
    /// « Terminer » est en haut de la même vue, en large : un seul bouton plein.
    var terminer = false
    let gestes: GestesBarre
    @Environment(\.accessibilityReduceMotion) private var calme

    var body: some View {
        VStack(spacing: 8) {
            if seance.plusieurs { selection }
            else if seance.ouvert != nil {
                if seance.forme { PanneauForme(seance: seance).transition(.opacity) }
                rangee { outilsTexte }
            } else if let c = seance.choisi {
                rangee { outilsBloc(c) }
            } else { repos }
        }
        .animation(Mouvement.ou(Mouvement.court, calme: calme), value: seance.forme)
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .background { raccourcis }
    }

    private var repos: some View {
        HStack(spacing: 10) {
            let ajout = Button(action: gestes.ajouter) { Label("Ajouter", systemImage: "plus").frame(maxWidth: .infinity) }
            if terminer { ajout.buttonStyle(.pwaContour) } else { ajout.buttonStyle(.pwaPlein) }
            if let plan { Button(action: plan) { Label("Plan", systemImage: "list.bullet").frame(maxWidth: .infinity) }.buttonStyle(.pwaContour) }
            if annule {
                Button { seance.annuler() } label: { Image(systemName: "arrow.uturn.backward") }.buttonStyle(.pwaContour)
                    .disabled(!seance.ed.peutAnnuler).keyboardShortcut("z", modifiers: .command).accessibilityLabel("Annuler le dernier geste")
            }
        }
        .background { Capsule().fill(Color.Contrat.amb).padding(-4) }
    }

    /// Les outils dans une capsule de verre, « Terminé » à part.
    private func rangee<C: View>(@ViewBuilder _ outils: () -> C) -> some View {
        HStack(spacing: 8) {
            HStack(spacing: 0) { outils() }
                .padding(.horizontal, 6).frame(height: 52).frame(maxWidth: .infinity)
                .flottantPWA(Capsule())
            Button { seance.termine() } label: {
                Image(systemName: "checkmark").font(.system(size: 19, weight: .bold)).foregroundStyle(Color.Contrat.onPrimary)
                    .frame(width: 52, height: 52).background(Color.Contrat.act, in: .circle)
            }
            .buttonStyle(.appui(0.95)).accessibilityLabel("Terminé")
        }
    }

    @ViewBuilder private var outilsTexte: some View {
        let liste = seance.genre?.liste == true
        outil("Ajouter dessous", "plus", gestes.ajouter)
        Button { seance.forme.toggle() } label: {
            Text("Aa").font(.system(size: 19, weight: .semibold)).foregroundStyle(seance.forme ? Color.Contrat.act : Color.Contrat.ink)
                .frame(maxWidth: .infinity, minHeight: 44).contentShape(.rect)
        }
        .buttonStyle(.appui(0.92)).accessibilityLabel("Mise en forme").accessibilityAddTraits(seance.forme ? .isSelected : [])
        if liste {
            outil("Remonter d’un niveau", "decrease.indent") { seance.niveau(sortir: true) }
            outil("Descendre d’un niveau", "increase.indent") { seance.niveau(sortir: false) }
        } else {
            outil("Gras", "bold") { seance.entourer("**") }
            outil("Liste", "list.bullet") { seance.changer(.ul) }
        }
        Menu {
            ForEach(gestes.documents) { d in Button(d.nom, systemImage: "doc.richtext") { gestes.lierDocument(d) } }
            Button("Joindre un PDF…", systemImage: "paperclip", action: gestes.joindre)
            Button("Lien web…", systemImage: "globe", action: gestes.lienWeb)
        } label: { icone("link") }
        .accessibilityLabel("Lier")
        Menu {
            if annule { Button("Annuler le dernier geste", systemImage: "arrow.uturn.backward") { seance.annuler() }.disabled(!seance.ed.peutAnnuler) }
            deplacer
            Button("Dupliquer", systemImage: "plus.square.on.square") { seance.dupliquer() }
            if liste {
                Button("Image dans la puce…", systemImage: "photo.badge.plus", action: gestes.imageDansLaPuce)
                if seance.ouvert?.src.contains("](img:") == true || seance.ouvert?.src.contains("](vid:") == true {
                    Button("Sortir les images de la liste", systemImage: "rectangle.portrait.and.arrow.right", action: gestes.sortirImages)
                }
            }
            choisirPlusieurs
            Divider()
            supprimer
        } label: { icone("ellipsis") }
        .accessibilityLabel("Actions du bloc")
    }

    @ViewBuilder private func outilsBloc(_ c: (i: Int, src: String, genre: MD.Genre)) -> some View {
        outil("Ajouter dessous", "plus", gestes.ajouter)
        if c.genre.media {
            let al = MD.mediaRef(c.src).flatMap { MD.emplacement(c.src, video: $0.video, id: $0.id, rang: 0) }?.alignement ?? ""
            aligner("", "Aligner à gauche", "align.horizontal.left", al)
            aligner("center", "Centrer", "align.horizontal.center", al)
            aligner("right", "Aligner à droite", "align.horizontal.right", al)
        } else if c.genre == .tbl {
            Button(action: gestes.tableau) {
                Text("Modifier").font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink).frame(maxWidth: .infinity, minHeight: 44).contentShape(.rect)
            }
            .buttonStyle(.appui(0.95)).accessibilityLabel("Modifier le tableau")
        } else { Spacer(minLength: 0) }
        Menu {
            deplacer
            Button("Dupliquer", systemImage: "plus.square.on.square") { seance.dupliquer() }
            if c.genre.media {
                Button("Légende…", systemImage: "text.below.photo", action: gestes.legende)
                if c.genre == .img { Button("Remplacer l’image…", systemImage: "arrow.triangle.2.circlepath", action: gestes.remplacerImage) }
            }
            if c.genre == .tbl, c.src.contains("](img:") || c.src.contains("](vid:") {
                Button("Sortir les images du tableau", systemImage: "rectangle.portrait.and.arrow.right", action: gestes.sortirImages)
            }
            choisirPlusieurs
            Divider()
            supprimer
        } label: { icone("ellipsis") }
        .accessibilityLabel("Actions du bloc")
    }

    private func aligner(_ k: String, _ mot: String, _ ic: String, _ al: String) -> some View {
        Button { gestes.aligner(k) } label: { icone(ic, choisi: al == k) }
            .buttonStyle(.appui(0.92)).accessibilityLabel(mot).accessibilityAddTraits(al == k ? .isSelected : [])
    }
    private var selection: some View {
        let n = seance.choisis.count
        return HStack(spacing: 0) {
            Text(n == 0 ? "Touchez les blocs" : n > 1 ? "\(n) blocs" : "1 bloc").font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink)
                .lineLimit(1).padding(.leading, 12)
            Spacer(minLength: 8)
            HStack(spacing: 0) {
                outil("Déplacer", "arrow.up.and.down") { glisser.tenir(.blocs(seance.choisis.sorted())) }.frame(width: 48)
                outil("Mettre en grille", "square.grid.2x2", gestes.grille).frame(width: 48)
                outil("Supprimer", "trash", encre: Color.Contrat.crit) { seance.supprimer() }.frame(width: 48)
            }
            .disabled(n == 0).opacity(n == 0 ? 0.4 : 1)
            Button("Terminé") { seance.termine() }.font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.act)
                .buttonStyle(.appui()).padding(.horizontal, 12).frame(minHeight: 44)
        }
        .padding(.horizontal, 6).frame(height: 56).flottantPWA(Capsule())
    }

    private var deplacer: some View {
        Button("Déplacer…", systemImage: "arrow.up.and.down") {
            let i = seance.fermer(garde: seance.apres); seance.lacher()
            glisser.tenir(.blocs([i]))
        }
    }
    private var choisirPlusieurs: some View {
        Button("Sélectionner des blocs…", systemImage: "checkmark.circle") {
            let i = seance.apres; seance.fermer(); seance.lacher(); seance.plusieurs = true; seance.choisis = [i]
        }
    }
    private var supprimer: some View {
        Button("Supprimer", systemImage: "trash", role: .destructive) { seance.supprimer() }.tint(Color.Contrat.crit)
    }

    private func icone(_ n: String, choisi: Bool = false, encre: Color = Color.Contrat.ink) -> some View {
        Image(systemName: n).font(.system(size: 18, weight: .medium)).foregroundStyle(choisi ? Color.Contrat.act : encre)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background { if choisi { Capsule().fill(Color.Contrat.primarySoft).padding(.vertical, 4) } }
            .contentShape(.rect)
    }
    private func outil(_ mot: String, _ n: String, encre: Color = Color.Contrat.ink, _ geste: @escaping () -> Void) -> some View {
        Button(action: geste) { icone(n, encre: encre) }.buttonStyle(.appui(0.92)).accessibilityLabel(mot).help(mot)
    }

    /// Les raccourcis du clavier (A1264), seulement quand un bloc est ouvert.
    @ViewBuilder private var raccourcis: some View {
        if seance.ouvert != nil {
            Group {
                Button("Gras") { seance.entourer("**") }.keyboardShortcut("b")
                Button("Italique") { seance.entourer("*") }.keyboardShortcut("i")
                Button("Lien") { seance.lienWeb() }.keyboardShortcut("k")
                Button("Texte") { if seance.genre != .p { seance.changer(.p) } }.keyboardShortcut("0", modifiers: [.command, .option])
                Button("Grand titre") { seance.changer(.h1) }.keyboardShortcut("1", modifiers: [.command, .option])
                Button("Titre") { seance.changer(.h2) }.keyboardShortcut("2", modifiers: [.command, .option])
                Button("Sous-titre") { seance.changer(.h3) }.keyboardShortcut("3", modifiers: [.command, .option])
                Button("Liste à puces") { seance.changer(.ul) }.keyboardShortcut("8", modifiers: [.command, .shift])
                Button("Liste numérotée") { seance.changer(.ol) }.keyboardShortcut("7", modifiers: [.command, .shift])
            }
            .opacity(0).frame(width: 0, height: 0).accessibilityHidden(true)
        }
    }
}

/// « Aa » : le type du bloc, le style du texte, la liste, l'encadré. Ce qui est en place est coché en bleu.
private struct PanneauForme: View {
    let seance: SeanceBlocs

    var body: some View {
        VStack(spacing: 8) {
            groupe {
                titre(.h1, "Grand titre", 17, .bold)
                titre(.h2, "Titre", 16, .bold)
                titre(.h3, "Sous-titre", 15, .semibold)
                titre(.p, "Texte", 15, .regular)
            }
            HStack(spacing: 8) {
                groupe {
                    style("Gras", "bold", "**"); style("Italique", "italic", "*"); style("Barré", "strikethrough", "~~"); style("Surligné", "highlighter", "==")
                }
                groupe {
                    case_("Liste à puces", seance.genre == .ul && !seance.taches) { seance.changer(.ul) } vue: { Image(systemName: "list.bullet") }
                    case_("Liste numérotée", seance.genre == .ol) { seance.changer(.ol) } vue: { Image(systemName: "list.number") }
                    case_("Cases à cocher", seance.taches) { seance.changer(.ul, tache: true) } vue: { Image(systemName: "checklist") }
                }
            }
            groupe {
                ForEach(RegistreEncadre.tous) { r in
                    let on = seance.genre == .q && RegistreEncadre.de(seance.ouvert?.habit.registre)?.marque == r.marque
                    case_("Encadré " + r.mot, on) { seance.habiller(r.marque) } vue: {
                        VStack(spacing: 3) {
                            Image(systemName: r.icone).font(.system(size: 15, weight: .semibold))
                            Text(r.mot).font(.system(size: 11, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.8)
                        }
                        .foregroundStyle(r.encre)
                    }
                }
            }
        }
        .padding(10)
        .flottantPWA(.rect(cornerRadius: Mesure.cardR))
    }
    private func groupe<C: View>(@ViewBuilder _ c: () -> C) -> some View {
        HStack(spacing: 2) { c() }.padding(3).background(Color.Contrat.amb2.opacity(0.7), in: .rect(cornerRadius: 14))
    }
    private func titre(_ g: MD.Genre, _ mot: String, _ t: CGFloat, _ w: Font.Weight) -> some View {
        case_(mot, seance.genre == g) { seance.changer(g) } vue: { Text(mot).font(.system(size: t, weight: w)).lineLimit(1).minimumScaleFactor(0.7) }
    }
    private func style(_ mot: String, _ icone: String, _ m: String) -> some View {
        case_(mot, false) { seance.entourer(m) } vue: { Image(systemName: icone) }
    }
    private func case_<C: View>(_ mot: String, _ on: Bool, _ geste: @escaping () -> Void, @ViewBuilder vue: () -> C) -> some View {
        Button(action: geste) {
            vue().font(.system(size: 17, weight: .medium)).foregroundStyle(on ? Color.Contrat.act : Color.Contrat.ink)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background { if on { RoundedRectangle(cornerRadius: 11).fill(Color.Contrat.work) } }
                .contentShape(.rect)
        }
        .buttonStyle(.appui(0.95)).accessibilityLabel(mot).accessibilityAddTraits(on ? .isSelected : [])
    }
}

// MARK: - Ajouter

struct FeuilleAjout: View {
    enum Choix { case bloc(MD.Genre, tache: Bool), encadre, tableau, photo, image, video, pdf, markdown }
    @Environment(\.dismiss) private var fermer
    let dessous: Bool
    let choisir: (Choix) -> Void

    private var types: [(mot: String, icone: String, c: Choix)] {
        [("Texte", "text.alignleft", .bloc(.p, tache: false)), ("Grand titre", "textformat.size.larger", .bloc(.h1, tache: false)),
         ("Titre", "textformat.size", .bloc(.h2, tache: false)), ("Sous-titre", "textformat.size.smaller", .bloc(.h3, tache: false)),
         ("Liste", "list.bullet", .bloc(.ul, tache: false)), ("Numéros", "list.number", .bloc(.ol, tache: false)),
         ("Cases", "checklist", .bloc(.ul, tache: true)), ("Encadré", "exclamationmark.bubble", .encadre),
         ("Tableau", "tablecells", .tableau), ("Photo", "photo", .photo), ("Image d’un fichier", "folder", .image),
         ("Vidéo", "film", .video), ("PDF", "doc.richtext", .pdf), ("Séparateur", "minus", .bloc(.hr, tache: false))]
    }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Mesure.gapGroupe) {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: 10)], spacing: 10) {
                        ForEach(types, id: \.mot) { t in
                            Button { choisir(t.c) } label: {
                                VStack(spacing: 8) {
                                    Image(systemName: t.icone).font(.system(size: 22, weight: .medium)).foregroundStyle(Color.Contrat.act).frame(height: 28)
                                    Text(t.mot).font(.ui(Mesure.tMeta, .semibold)).foregroundStyle(Color.Contrat.ink).multilineTextAlignment(.center)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                                .frame(maxWidth: .infinity, minHeight: 84).padding(6).carte(rayon: Mesure.r3)
                            }
                            .buttonStyle(.appui(0.97))
                        }
                    }
                    Button { choisir(.markdown) } label: {
                        RangeeListe(titre: "Coller du Markdown", icone: "doc.on.clipboard", resume: "D’une autre note, ou de votre IA")
                            .padding(.horizontal, Mesure.cardPad).frame(minHeight: Mesure.rowH).carte()
                    }
                    .buttonStyle(.appui())
                }
                .padding(16)
            }
            .background(Color.Contrat.amb)
            .navigationTitle(dessous ? "Ajouter dessous" : "Ajouter à la fin")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Fermer", systemImage: "xmark") { fermer() } } }
        }
        .presentationDetents([.medium, .large])
        #if os(macOS)
        .frame(minWidth: 460, minHeight: 480)
        #endif
    }
}

// MARK: - Le plan

/// La structure lue d'un coup d'œil : toucher y mène, la poignée déplace.
struct PlanBlocs: View {
    let seance: SeanceBlocs
    let markdown: () -> Void
    var aller: () -> Void = {}

    var body: some View {
        let t = seance.texte, R = seance.rangees
        List {
            Section {
                ForEach(R) { r in
                    Button { seance.montrer = r.id; if !r.ouvert { seance.toucher(r.i) }; seance.lacher(); aller() } label: {
                        HStack(spacing: 10) {
                            Image(systemName: Self.icone(r.ouvert ? seance.genre ?? .p : r.genre)).font(.system(size: 14, weight: .medium))
                                .foregroundStyle(Color.Contrat.ink2).frame(width: 20).accessibilityHidden(true)
                            let nom = r.ouvert ? MD.nomBloc(seance.ouvert?.src ?? "", 0) : MD.nomBloc(t, rang(r, t))
                            Text(nom.isEmpty ? "Vide" : nom).font(.ui(Mesure.tBody, r.genre.titre ? .bold : .regular)).foregroundStyle(Color.Contrat.ink)
                                .lineLimit(1).frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .frame(minHeight: 32).contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .listRowBackground(r.ouvert || seance.choisis.contains(r.i) ? Color.Contrat.primarySoft : Color.Contrat.work)
                }
                .onMove { de, vers in
                    seance.fermer()
                    seance.deposer(.blocs(Array(de)), .entre(vers))
                }
            } header: { Text("Touchez pour y aller, tirez la poignée pour déplacer.").font(.ui(Mesure.tMeta, .regular)).textCase(nil) }
            Section {
                Button(action: markdown) { Label("Modifier en Markdown", systemImage: "chevron.left.forwardslash.chevron.right") }
                    .listRowBackground(Color.Contrat.work)
            }
        }
        .overlay { if R.isEmpty { ContentUnavailableView("Rien d’écrit", systemImage: "list.bullet", description: Text("Le plan suit ce que vous écrivez.")) } }
        .scrollContentBackground(.hidden)
        #if os(iOS)
        .environment(\.editMode, .constant(.active))
        #endif
        .navigationTitle("Plan")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }
    /// Un bloc vide ouvert n'est pas encore dans le texte : les suivants y sont un rang plus haut.
    private func rang(_ r: SeanceBlocs.Rangee, _ t: String) -> Int {
        guard let o = seance.ouvert, r.i > o.rang, o.src.isEmpty else { return r.i }
        return r.i - 1
    }
    static func icone(_ g: MD.Genre) -> String {
        switch g {
        case .h1, .h2, .h3: "textformat"
        case .p: "text.alignleft"
        case .ul: "list.bullet"
        case .ol: "list.number"
        case .q: "exclamationmark.bubble"
        case .code: "curlybraces"
        case .hr: "minus"
        case .img: "photo"
        case .vid: "film"
        case .tbl: "tablecells"
        }
    }
}

// MARK: - Le Markdown entier

struct FeuilleMarkdown: View {
    @Environment(\.dismiss) private var fermer
    @State var texte: String
    let titre: String
    let poser: (String) -> Void
    private let depart: String
    @State private var abandon = false
    @FocusState private var actif: Bool

    init(texte: String, titre: String, poser: @escaping (String) -> Void) {
        _texte = State(initialValue: texte); depart = texte; self.titre = titre; self.poser = poser
    }
    var body: some View {
        NavigationStack {
            TextEditor(text: $texte)
                .font(.ui(Mesure.tBody, .regular)).scrollContentBackground(.hidden)
                .padding(.horizontal, 12).background(Color.Contrat.work)
                .autocorrectionDisabled()
                .focused($actif)
                .accessibilityLabel("Texte du protocole, en Markdown")
                .safeAreaInset(edge: .bottom) {
                    Text("Le même texte, tel qu’il est écrit. Les images et les tableaux y restent.")
                        .font(.ui(Mesure.tMeta, .regular)).foregroundStyle(Color.Contrat.ink2)
                        .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 16).padding(.vertical, 10).background(Color.Contrat.amb)
                }
                .navigationTitle(titre)
                #if os(iOS)
                .navigationBarTitleDisplayMode(.inline)
                #endif
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Annuler") { if texte != depart { abandon = true } else { fermer() } } }
                    ToolbarItem(placement: .confirmationAction) { Button("Utiliser") { poser(texte); fermer() }.disabled(texte == depart) }
                }
                .interactiveDismissDisabled(texte != depart)
                .alert("Abandonner ces modifications ?", isPresented: $abandon) {
                    Button("Abandonner", role: .destructive) { fermer() }
                    Button("Revenir au texte", role: .cancel) {}
                }
                .onAppear { if depart.isEmpty { actif = true } }
        }
        #if os(macOS)
        .frame(minWidth: 620, minHeight: 560)
        #endif
    }
}

// MARK: - Les réglages

/// Ce qui n'est pas le texte : où il est rangé, son état, ses documents, ses versions.
struct ReglagesProtocole: View {
    @Environment(Bibliotheque.self) private var bibliotheque
    @Environment(\.dismiss) private var fermer
    let ed: EditeurProtocole
    let relecture: () -> Void
    let supprimer: () -> Void
    @State private var documents = false
    @State private var versions = false

    var body: some View {
        let c = ed.brouillon.commun
        let existe = !ed.neuf || bibliotheque.protocole(ed.brouillon.id) != nil
        NavigationStack {
            Form {
                Group {
                    Section {
                        Picker("Catégorie", selection: Binding(get: { c.categorie }, set: { v in ed.modifier { $0.commun.categorie = v } })) {
                            Text("Sans catégorie").tag("")
                            ForEach(bibliotheque.categories(de: c.bibliotheque, avec: c.categorie)) { k in Text(k.nom).tag(k.id) }
                        }
                        LabeledContent("Code") {
                            TextField("Code", text: Binding(get: { ed.brouillon.commun.code }, set: { v in ed.modifier("code") { $0.commun.code = String(v.prefix(24)) } }), prompt: Text("Facultatif").foregroundStyle(Color.Contrat.ink2)).accessibilityLabel("Code")
                                .multilineTextAlignment(.trailing)
                                #if os(iOS)
                                .textInputAutocapitalization(.characters)
                                #endif
                        }
                    }
                    Section {
                        Picker("État", selection: Binding(get: { c.statut }, set: { v in ed.modifier { $0.commun.statut = v } })) {
                            ForEach([Statut.brouillon, .aRelire, .validee], id: \.self) { Text($0.mot).tag($0) }
                        }
                        LabeledContent("Validé le") {
                            TextField("Validé le (AAAA-MM)", text: Binding(get: { ed.brouillon.commun.valideLe }, set: { v in ed.modifier("valide") { $0.commun.valideLe = String(v.prefix(10)) } }), prompt: Text("AAAA-MM").foregroundStyle(Color.Contrat.ink2)).accessibilityLabel("Validé le, année et mois")
                                .multilineTextAlignment(.trailing)
                                #if os(iOS)
                                .keyboardType(.numbersAndPunctuation)
                                #endif
                        }
                        Picker("Revérifier tous les", selection: Binding(get: { c.revoirTousLes }, set: { v in ed.modifier { $0.commun.revoirTousLes = v } })) {
                            ForEach(EditeurOutils.avec([12, 24, 36], c.revoirTousLes), id: \.self) { Text("\($0) mois").tag($0) }
                        }
                        RangeeVeilleEditeur(id: ed.brouillon.id)
                    }
                    Section {
                        Button { documents = true } label: { LabeledContent("Documents joints", value: c.documents.isEmpty ? "Aucun" : "\(c.documents.count)") }
                        Button("Relire le texte", action: relecture)
                        let nc = ed.brouillon.imagesNonCitees
                        if existe, !nc.isEmpty {
                            Button(nc.count > 1 ? "Retirer \(nc.count) images que le texte ne cite plus" : "Retirer l’image que le texte ne cite plus") {
                                let ids = Set(nc.map(\.id))
                                ed.modifier { $0.commun.images.removeAll { ids.contains($0.id) } }
                            }
                        }
                        if existe { Button("Versions précédentes…") { versions = true } }
                    }
                    if existe { Section { Button("Supprimer le protocole…", role: .destructive, action: supprimer).foregroundStyle(Color.Contrat.crit) } }
                }
                .rangeePWA()
            }
            .formStyle(.grouped)
            .listePWA()
            .navigationTitle("Réglages du protocole")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Terminé") { fermer() } } }
            .sheet(isPresented: $documents) { FeuilleDocumentsProtocole(ed: ed) }
            .sheet(isPresented: $versions) { VersionsProtocole(ed: ed) }
        }
        #if os(macOS)
        .frame(minWidth: 480, minHeight: 520)
        #endif
    }
}
