import SwiftUI
import AidesModele
import AidesBibliotheque

// LES OUTILS D'ANNOTATION (A2045) — sous le pouce, sur deux rangées qui ne défilent pas : en haut les réglages de l'outil
// (ou de l'annotation choisie, ou ce qu'il faut faire), en bas les outils. Rien d'essentiel hors de l'écran ; la hauteur
// ne change pas d'un outil à l'autre, la page ne bouge donc pas sous le doigt.

struct PaletteAnnotations: View {
    enum Ajout { case photo, tampon(String), signature, nouvelleSignature }

    @Bindable var annot: AnnotateurPDF
    var pageDe: (Annotation) -> CGRect?
    let ajouter: (Ajout) -> Void
    @Environment(Bibliotheque.self) private var bib
    /// Les six couleurs à la place des autres réglages d'une annotation choisie, le temps d'en toucher une.
    @State private var couleurs = false
    @State private var portee: (id: String, pourMoi: Bool, n: Int)?

    private static let cote: CGFloat = 46

    var body: some View {
        VStack(spacing: 4) {
            Group {
                if let x = annot.choisie { choisie(x) } else { reglages }
            }
            .frame(maxWidth: .infinity, minHeight: Self.cote)
            Rectangle().fill(Color.Contrat.line).frame(height: 1).padding(.horizontal, 6)
            outils
        }
        .padding(8)
        .frame(maxWidth: 580)
        .verreDeLecture(RoundedRectangle(cornerRadius: 28))
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .padding(.horizontal, 12).padding(.bottom, 8)
        .onChange(of: annot.selection) { _, _ in couleurs = false }
        // A1522 : une note qui a des réponses prévient avant de changer d'espace.
        .alert(portee?.pourMoi == true ? "Garder cette note pour vous ?" : "Partager cette note avec l’équipe ?",
               isPresented: Binding(get: { portee != nil }, set: { if !$0 { portee = nil } }), presenting: portee) { c in
            Button(c.pourMoi ? "Garder pour moi" : "Partager", role: .destructive) { annot.changerPortee(c.id, pourMoi: c.pourMoi) }
            Button("Annuler", role: .cancel) {}
        } message: { c in
            Text(c.n > 1 ? "Ses \(c.n) réponses seront détachées : elles ne s’afficheront plus ici."
                         : "Sa réponse sera détachée : elle ne s’affichera plus ici.")
        }
    }

    // MARK: les outils

    private var outils: some View {
        HStack(spacing: 0) {
            outil(.sel, "Choisir", "cursorarrow")
            if !annot.surImage { outil(.hl, "Marquer le texte", ["hl": "highlighter", "ul": "underline", "st": "strikethrough"][annot.reglages.marque] ?? "highlighter") }
            outil(.pen, "Dessiner", annot.reglages.trait == "mk" ? "paintbrush.pointed" : "pencil.tip")
            outil(.txt, "Écrire", "textformat")
            outil(.note, "Note", "text.bubble")
            menuAjouter
            outil(.gom, "Gomme", "eraser")
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Outils")
    }
    private func outil(_ o: AnnotateurPDF.Outil, _ nom: String, _ symbole: String) -> some View {
        let on = annot.outil == o
        return Button { annot.selection = nil; annot.outil = o; Retour.jouer(.selection) } label: { dessinOutil(symbole, on) }
            .buttonStyle(.appui(0.94)).accessibilityLabel(nom).accessibilityAddTraits(on ? .isSelected : [])
    }
    private func dessinOutil(_ symbole: String, _ on: Bool) -> some View {
        Image(systemName: symbole).font(.system(size: 20, weight: .medium))
            .foregroundStyle(on ? Color.Contrat.onPrimary : Color.Contrat.ink)
            .frame(width: 46, height: Self.cote)
            .background(on ? Color.Contrat.act : .clear, in: .rect(cornerRadius: 16))
            .frame(maxWidth: .infinity).contentShape(.rect)
    }
    private static let symboleForme = ["rect": "rectangle", "ell": "oval", "line": "line.diagonal", "arr": "arrow.up.right"]
    /// Ce qui s'ajoute sans se tracer à la main : une forme (qui se tire), une image, sa signature, un tampon.
    private var menuAjouter: some View {
        Menu {
            Section("Une forme") {
                ForEach(Annotation.formes, id: \.self) { f in
                    Button(Annotation.nomForme[f] ?? f, systemImage: Self.symboleForme[f] ?? "rectangle") { annot.selection = nil; annot.reglages.forme = f; annot.outil = .shp }
                }
            }
            Section {
                Button("Une photo", systemImage: "photo") { ajouter(.photo) }
                if bib.signature == nil {
                    Button("Signature…", systemImage: "signature") { ajouter(.nouvelleSignature) }
                } else {
                    Button("Ma signature", systemImage: "signature") { ajouter(.signature) }
                    Button("Refaire ma signature…", systemImage: "arrow.counterclockwise") { ajouter(.nouvelleSignature) }
                }
            }
            Section("Un tampon") {
                ForEach(Annotation.tampons + [Annotation.tamponDuJour(.now)], id: \.self) { t in Button(t) { ajouter(.tampon(t)) } }
            }
        } label: {
            dessinOutil(annot.outil == .shp ? Self.symboleForme[annot.reglages.forme] ?? "rectangle" : "plus", annot.outil == .shp)
        }
        .menuOrder(.fixed).buttonStyle(.plain).tint(Color.Contrat.ink)
        .accessibilityLabel("Ajouter").accessibilityAddTraits(annot.outil == .shp ? .isSelected : [])
    }

    // MARK: les réglages de l'outil

    @ViewBuilder private var reglages: some View {
        HStack(spacing: 4) {
            switch annot.outil {
            case .hl:
                variante("hl", $annot.reglages.marque, "Surligner", "highlighter")
                variante("ul", $annot.reglages.marque, "Souligner", "underline")
                variante("st", $annot.reglages.marque, "Barrer", "strikethrough")
                trait; pastilles(annot.couleur) { annot.couleur = $0 }
            case .pen:
                variante("pen", $annot.reglages.trait, "Stylo", "pencil.tip")
                variante("mk", $annot.reglages.trait, "Marqueur", "paintbrush.pointed")
                trait; pastilles(annot.couleur) { annot.couleur = $0 }
                epaisseur(annot.epaisseur) { annot.epaisseur = $0 }
            case .shp:
                pastilles(annot.couleur) { annot.couleur = $0 }
                epaisseur(annot.epaisseur) { annot.epaisseur = $0 }
            case .txt:
                pastilles(annot.couleur) { annot.couleur = $0 }
                corps(annot.reglages.corps) { annot.reglages.corps = $0 }
            case .sel: consigne("Touchez une annotation pour la changer.")
            case .note: consigne("Touchez la page, là où la note doit aller.")
            case .gom: consigne("Passez sur un trait pour l’enlever en entier.")
            }
        }
    }
    private var trait: some View { Rectangle().fill(Color.Contrat.line).frame(width: 1, height: 26) }
    private func consigne(_ s: String) -> some View {
        Text(s).font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2)
            .multilineTextAlignment(.center).frame(maxWidth: .infinity)
    }
    private func variante(_ v: String, _ choix: Binding<String>, _ nom: String, _ symbole: String) -> some View {
        let on = choix.wrappedValue == v
        return Button { choix.wrappedValue = v } label: {
            Image(systemName: symbole).font(.system(size: 18, weight: .medium)).foregroundStyle(on ? Color.Contrat.act : Color.Contrat.ink2)
                .frame(width: 42, height: Self.cote)
                .background(on ? Color.Contrat.primarySoft : .clear, in: .rect(cornerRadius: 14)).contentShape(.rect)
        }
        .buttonStyle(.appui()).accessibilityLabel(nom).accessibilityAddTraits(on ? .isSelected : [])
    }
    private func pastilles(_ c: String, _ choisir: @escaping (String) -> Void) -> some View {
        HStack(spacing: 0) {
            ForEach(Annotation.couleurs, id: \.cle) { e in
                let on = e.cle == c
                Button { choisir(e.cle) } label: {
                    pastille(e.cle, 22).padding(4)
                        .overlay(Circle().strokeBorder(on ? Color.Contrat.act : .clear, lineWidth: 2.5))
                        .frame(maxWidth: .infinity, minHeight: Self.cote).contentShape(.rect)
                }
                .buttonStyle(.appui()).accessibilityLabel(e.nom).accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .frame(maxWidth: 300)
    }
    private func pastille(_ c: String, _ d: CGFloat) -> some View {
        Circle().fill(Color(cgColor: DessinAnnotation.couleur(c))).frame(width: d, height: d)
            .overlay(Circle().strokeBorder(Color.Contrat.ink3.opacity(0.6), lineWidth: 1))
    }
    /// Trois épaisseurs, un seul bouton : chaque toucher passe à la suivante.
    private func epaisseur(_ w: Int, _ choisir: @escaping (Int) -> Void) -> some View {
        Button { choisir((w + 1) % 3) } label: {
            Capsule().fill(Color.Contrat.ink).frame(width: 24, height: [2, 4, 8][min(max(w, 0), 2)])
                .frame(width: 44, height: Self.cote).contentShape(.rect)
        }
        .buttonStyle(.appui()).accessibilityLabel("Épaisseur").accessibilityValue(["fine", "moyenne", "forte"][min(max(w, 0), 2)])
    }
    private func corps(_ pt: Int, _ choisir: @escaping (Int) -> Void) -> some View {
        let C = Annotation.corps, i = C.lastIndex { $0 <= pt } ?? 0
        return HStack(spacing: 0) {
            pas("A−", "Texte plus petit", i > 0) { choisir(C[max(0, i - 1)]) }
            Text("\(pt)").font(.ui(Mesure.tBody, .regular)).monospacedDigit().foregroundStyle(Color.Contrat.ink2).frame(minWidth: 24)
                .accessibilityLabel("Taille \(pt) points")
            pas("A+", "Texte plus grand", i < C.count - 1) { choisir(C[min(C.count - 1, i + 1)]) }
        }
    }
    private func pas(_ s: String, _ nom: String, _ actif: Bool, _ agir: @escaping () -> Void) -> some View {
        Button(action: agir) {
            Text(s).font(.ui(Mesure.tItem, .semibold)).foregroundStyle(actif ? Color.Contrat.ink : Color.Contrat.ink3)
                .frame(width: 44, height: Self.cote).contentShape(.rect)
        }
        .buttonStyle(.appui()).disabled(!actif).accessibilityLabel(nom)
    }

    // MARK: l'annotation choisie

    /// Seulement ce que `annDroit` permet (U12) ; celle d'un autre dit de qui elle est.
    @ViewBuilder private func choisie(_ x: Annotation) -> some View {
        let d = annot.droit(x)
        HStack(spacing: 2) {
            if couleurs, d.modifier {
                pastilles(x.c) { annot.recolorer(x.id, $0); couleurs = false }
            } else {
                if !d.modifier {
                    Text(Self.nom(x) + " de " + annot.qui(x)).font(.ui(Mesure.tBody, .medium)).foregroundStyle(Color.Contrat.ink)
                        .lineLimit(2).frame(maxWidth: .infinity, alignment: .leading).padding(.leading, 8)
                } else {
                    if x.t != "img" {
                        Button { couleurs = true } label: { pastille(x.c, 24).frame(width: 46, height: Self.cote).contentShape(.rect) }
                            .buttonStyle(.appui()).accessibilityLabel("Couleur")
                            .accessibilityValue(Annotation.couleurs.first { $0.cle == x.c }?.nom ?? "")
                    }
                    if x.t == "txt" { corps(x.corps) { annot.changerCorps(x.id, $0) } }
                    else if x.ps != nil || x.g != nil { epaisseur(x.w) { annot.changerEpaisseur(x.id, $0) } }
                    Spacer(minLength: 0)
                }
                if x.t == "note" { geste("Ouvrir la note", "text.bubble") { annot.noteOuverte = x.id } }
                if d.modifier {
                    if x.t == "txt" { geste("Modifier le texte", "pencil") { annot.aEcrire = (x.p, CGPoint(x: x.r?[0] ?? 0, y: x.r?[3] ?? 0), x) } }
                    geste("Dupliquer", "plus.square.on.square") { annot.dupliquer(x.id, page: pageDe(x)) }.keyboardShortcut("d", modifiers: .command)
                    if annot.peutLib { menuPortee(x) }
                }
                if d.supprimer {
                    geste("Supprimer l’annotation", "trash", Color.Contrat.crit) { annot.supprimer(x.id) }.keyboardShortcut(.delete, modifiers: .command)
                }
            }
        }
    }
    private func geste(_ nom: String, _ symbole: String, _ encre: Color = Color.Contrat.ink, _ agir: @escaping () -> Void) -> some View {
        Button(action: agir) {
            Image(systemName: symbole).font(.system(size: 18, weight: .medium)).foregroundStyle(encre)
                .frame(width: 44, height: Self.cote).contentShape(.rect)
        }
        .buttonStyle(.appui()).accessibilityLabel(nom)
    }
    private func menuPortee(_ x: Annotation) -> some View {
        Menu {
            ChoixPortee(titre: "Cette annotation est", pourMoi: x.s == nil, equipe: annot.nomBibliotheque) { moi in
                let n = annot.reponsesDetachees(x.id)
                if n > 0 { portee = (x.id, moi, n) } else { annot.changerPortee(x.id, pourMoi: moi) }
            }
        } label: {
            Image(systemName: x.s == nil ? "person" : "person.2").font(.system(size: 18, weight: .medium)).foregroundStyle(Color.Contrat.ink)
                .frame(width: 44, height: Self.cote).contentShape(.rect)
        }
        .buttonStyle(.plain).accessibilityLabel("À qui va cette annotation").accessibilityValue(x.s == nil ? "Pour moi" : "Pour l’équipe")
    }

    static func nom(_ x: Annotation) -> String {
        let m = Annotation.mot[x.t] ?? "annotation"
        return x.sg == true ? "Signature" : m.prefix(1).uppercased() + m.dropFirst()
    }
}

/// « Pour l'équipe » ou « Pour moi » (`annScMenu`) : les deux mêmes rangées, pour ce qu'on pose et pour ce qui est posé.
struct ChoixPortee: View {
    let titre: String
    let pourMoi: Bool
    let equipe: String
    let choisir: (Bool) -> Void
    var body: some View {
        Section(titre) {
            Toggle(isOn: Binding(get: { !pourMoi }, set: { _ in if pourMoi { choisir(false) } })) {
                Label { Text("Pour l’équipe"); Text(equipe) } icon: { Image(systemName: "person.2") }
            }
            Toggle(isOn: Binding(get: { pourMoi }, set: { _ in if !pourMoi { choisir(true) } })) { Label("Pour moi", systemImage: "person") }
        }
    }
}

/// À qui va ce qu'on ajoute, dans la tête du mode « Annoter ».
struct MenuPortee: View {
    let annot: AnnotateurPDF
    var body: some View {
        let moi = annot.portee == nil
        Menu {
            ChoixPortee(titre: "Ce que j’ajoute est", pourMoi: moi, equipe: annot.nomBibliotheque) { annot.choisirPortee(pourMoi: $0) }
        } label: {
            Label(moi ? "Pour moi" : "Pour l’équipe", systemImage: moi ? "person" : "person.2").labelStyle(.titleAndIcon).font(.ui(Mesure.tBody, .semibold))
        }
        .fixedSize()
        .accessibilityLabel("Ce que vous ajoutez va").accessibilityValue(moi ? "Pour moi" : "Pour l’équipe « \(annot.nomBibliotheque) »")
    }
}

// MARK: - La liste

/// La liste des annotations (A1498) : Toutes · Les miennes · Équipe, dans l'ordre du document ; une rangée y mène.
struct ListeAnnotations: View {
    let annot: AnnotateurPDF
    let nombreDePages: Int
    let ouvrir: (EtatAnnotations.Rangee) -> Void
    /// La boîte de la page d'une annotation : l'étendue de chaque rangée se dit aux essais en part de la largeur de sa page.
    let pageDe: (Annotation) -> CGRect?
    @Environment(\.dismiss) private var fermer
    @State private var filtre: EtatAnnotations.Filtre = .tout

    var body: some View {
        NavigationStack {
            let L = annot.liste(filtre)
            ScrollView {
                VStack(spacing: Mesure.gapGroupe) {
                    if annot.liste(.lib).isEmpty == false {
                        Picker("Montrer", selection: $filtre) {
                            Text("Toutes").tag(EtatAnnotations.Filtre.tout)
                            Text("Les miennes").tag(EtatAnnotations.Filtre.moi)
                            Text("Équipe").tag(EtatAnnotations.Filtre.lib)
                        }
                        .pickerStyle(.segmented).labelsHidden()
                    }
                    if L.isEmpty {
                        Text("Aucune annotation ici.").font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2).padding(.vertical, 24)
                    } else {
                        VStack(spacing: 0) {
                            ForEach(L, id: \.x.id) { r in
                                rangee(r)
                                if r.x.id != L.last?.x.id { FiletRangee(retrait: Mesure.cardPad + 26) }
                            }
                        }
                        .carte()
                    }
                    if annot.ailleurs > 0 {
                        Text("△ \(annot.ailleurs) annotation\(annot.ailleurs > 1 ? "s ont été posées" : " a été posée") sur une autre version de ce fichier : gardée\(annot.ailleurs > 1 ? "s" : ""), pas montrée\(annot.ailleurs > 1 ? "s" : "").")
                            .font(.ui(Mesure.tMeta, .regular)).foregroundStyle(Color.Contrat.ink2).frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, Mesure.cardPad)
                    }
                }
                .padding(16)
            }
            .background(Color.Contrat.amb)
            .navigationTitle("Annotations")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Fermer", systemImage: "xmark") { fermer() } } }
        }
        .presentationDetents([.medium, .large])
        #if os(macOS)
        .frame(minWidth: 420, minHeight: 480)
        #endif
    }

    private func rangee(_ r: EtatAnnotations.Rangee) -> some View {
        let mot = Annotation.mot[r.x.t] ?? "annotation"
        let texte = r.x.qt ?? r.x.tx
        return Button { ouvrir(r); fermer() } label: {
            HStack(spacing: 12) {
                Circle().fill(r.x.t == "img" ? Color.Contrat.ink3 : Color(cgColor: DessinAnnotation.couleur(r.x.c))).frame(width: 14, height: 14)
                    .overlay(Circle().strokeBorder(Color.Contrat.ink3.opacity(0.6), lineWidth: 1))
                VStack(alignment: .leading, spacing: 3) {
                    Text(texte ?? PaletteAnnotations.nom(r.x)).font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
                        .lineLimit(3).multilineTextAlignment(.leading)
                    Text(sous(r, texte == nil ? nil : mot)).font(.ui(Mesure.tMeta, .regular)).foregroundStyle(Color.Contrat.ink2)
                        .multilineTextAlignment(.leading)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundStyle(Color.Contrat.rowChevC).accessibilityHidden(true)
            }
            .padding(.horizontal, Mesure.cardPad).padding(.vertical, 12).frame(minHeight: Mesure.rowH)
            .contentShape(.rect)
        }
        .buttonStyle(.appui(0.98))
        .accessibilityElement(children: .combine)
        .accessibilityValue(TemoinsEssai.actif ? etendue(r.x) : "")
    }
    /// « Surlignage de C. Martin, pour l'équipe, page 1, 1 réponse ».
    private func sous(_ r: EtatAnnotations.Rangee, _ mot: String?) -> String {
        var o = [r.x.s == nil ? "Pour vous seul" : "De \(annot.qui(r.x)), pour l’équipe"]
        if let mot { o.insert(mot.prefix(1).uppercased() + mot.dropFirst(), at: 0); o[1] = o[1].prefix(1).lowercased() + o[1].dropFirst() }
        if nombreDePages > 1 { o.append("page \(r.p + 1)") }
        if r.n > 0 { o.append("\(r.n) réponse\(r.n > 1 ? "s" : "")") }
        return o.joined(separator: ", ")
    }
    /// « étendue 42 % » : la largeur de l'annotation sur celle de sa page (ce que mesure l'essai d'un trait).
    private func etendue(_ x: Annotation) -> String {
        guard let r = pageDe(x), r.width > 0 else { return "" }
        let b = Annotations.boiteNue(x)
        guard b[2].isFinite, b[0].isFinite else { return "" }
        return "étendue \(Int((100 * (b[2] - b[0]) / Double(r.width)).rounded())) %"
    }
}

// MARK: - Une note et son fil

/// Une note et son fil (A1497) : la note, ses réponses, « Répondre… ». Une réponse commencée est gardée tant que le document
/// reste ouvert ; une note vide n'est pas posée. En session, elle se lit seulement.
struct FeuilleNote: View {
    let annot: AnnotateurPDF
    let id: String
    let lecture: Bool
    /// Figée à l'ouverture : une note neuve le reste jusqu'à ce que la feuille se ferme.
    @State private var neuve: Bool
    init(annot: AnnotateurPDF, id: String, lecture: Bool = false) {
        self.annot = annot; self.id = id; self.lecture = lecture
        _neuve = State(initialValue: annot.brouillonNote?.id == id)
    }
    @Environment(\.dismiss) private var fermer
    @State private var saisie = ""
    @State private var modif: String?
    @State private var texteModif = ""
    @State private var quitter = false
    @FocusState private var auClavier: Bool

    private var vide: Bool { saisie.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text(annot.note(id)?.s == nil ? "Pour vous seul." : lecture ? "Pour l’équipe." : "Pour l’équipe : chacun peut répondre.")
                        .font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2).padding(.horizontal, 4)
                    if !neuve {
                        ForEach(annot.fil(id), id: \.id) { message($0) }
                    }
                    if !lecture {
                        TextField(neuve ? "Écrire la note…" : "Répondre…", text: $saisie, axis: .vertical)
                            .lineLimit(3...8).focused($auClavier).champPWA()
                        LongueurMax(texte: saisie, max: 2000)
                        Button {
                            annot.ecrireNote(id, texte: saisie); saisie = ""; annot.garderEbauche(id, nil)
                            Retour.jouer(.succes)
                            if neuve { fermer() }
                        } label: { Text(neuve ? "Poser la note" : "Répondre").frame(maxWidth: .infinity) }
                            .buttonStyle(.pwaPlein).disabled(vide)
                    }
                }
                .padding(16)
            }
            .background(Color.Contrat.amb)
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(neuve ? "Nouvelle note" : "Note")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Fermer", systemImage: "xmark") { if neuve && !vide { quitter = true } else { fermer() } }
                }
            }
            // U11 : une réponse commencée reste pour ce fil ; une note neuve n'existe pas encore, on demande.
            .interactiveDismissDisabled(neuve && !vide)
            .onAppear {
                if neuve { auClavier = true } else if saisie.isEmpty { saisie = annot.ebauche(id) ?? "" }
            }
            .onChange(of: saisie) { _, v in if !neuve { annot.garderEbauche(id, v.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : v) } }
            // Un message qu'on modifiait est gardé aussi : rouvrir « Modifier » le retrouve.
            .onChange(of: texteModif) { _, v in if let m = modif { annot.garderEbauche("m:" + m, v == annot.note(m)?.tx ? nil : v) } }
            .alert("Poser cette note ?", isPresented: $quitter) {
                Button("Poser la note") { annot.ecrireNote(id, texte: saisie); fermer() }
                Button("Ne pas la poser", role: .destructive) { fermer() }
                Button("Continuer d’écrire", role: .cancel) {}
            }
        }
        .presentationDetents([.medium, .large])
        #if os(macOS)
        .frame(minWidth: 420, minHeight: 420)
        #endif
    }

    private func message(_ m: Annotation) -> some View {
        let d = annot.droit(m), qui = annot.qui(m)
        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Text(qui.prefix(1).uppercased() + qui.dropFirst()).font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink)
                Text(Date(timeIntervalSince1970: m.at / 1000).formatted(date: .abbreviated, time: .shortened))
                    .font(.ui(Mesure.tMeta, .regular)).foregroundStyle(Color.Contrat.ink2)
                Spacer(minLength: 0)
                if !lecture, d.modifier || d.supprimer, modif != m.id {
                    Menu {
                        if d.modifier { Button("Modifier", systemImage: "pencil") { texteModif = annot.ebauche("m:" + m.id) ?? m.tx ?? ""; modif = m.id } }
                        if d.supprimer {
                            Button(m.t == "note" ? "Supprimer la note" : "Supprimer la réponse", systemImage: "trash", role: .destructive) {
                                annot.supprimer(m.id); if m.t == "note" { fermer() }
                            }.tint(Color.Contrat.crit)
                        }
                    } label: {
                        Image(systemName: "ellipsis").font(.system(size: 17, weight: .semibold)).foregroundStyle(Color.Contrat.ink2)
                            .frame(width: 44, height: 44).contentShape(.rect)
                    }
                    .buttonStyle(.plain).padding(.vertical, -10).padding(.trailing, -12)
                    .accessibilityLabel(m.t == "note" ? "Plus, note" : "Plus, réponse")
                }
            }
            if modif == m.id {
                TextField("Message", text: $texteModif, axis: .vertical).lineLimit(2...8).champPWA()
                LongueurMax(texte: texteModif, max: 2000)
                HStack(spacing: 10) {
                    Button("Annuler") { modif = nil; annot.garderEbauche("m:" + m.id, nil) }.buttonStyle(.pwaContour).controlSize(.small)
                    Button("Enregistrer") { annot.modifierTexte(m.id, texteModif); modif = nil; annot.garderEbauche("m:" + m.id, nil) }
                        .buttonStyle(.pwaPlein).controlSize(.small)
                }
            } else {
                Text(m.tx ?? "").font(.ui(Mesure.tItem, .regular)).foregroundStyle(Color.Contrat.ink).textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Mesure.cardPad)
        .carte()
        .padding(.leading, m.t == "rep" ? 20 : 0)
    }
}

// MARK: - Le texte sur la page

/// Le texte posé sur la page (outil « Écrire ») : écrit, modifié ; vidé, il est retiré.
struct FeuilleTexteAnnotation: View {
    let annot: AnnotateurPDF
    let page: Int
    let point: CGPoint
    let ancienne: Annotation?
    @Environment(\.dismiss) private var fermer
    @State private var texte = ""
    @FocusState private var auClavier: Bool
    private var vide: Bool { texte.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    var body: some View {
        NavigationStack {
            ScrollView {
                TextField("Texte", text: $texte, axis: .vertical).lineLimit(3...12).focused($auClavier).champPWA().padding(16)
                LongueurMax(texte: texte, max: 2000).padding(.horizontal, 16)
            }
            .background(Color.Contrat.amb)
            .navigationTitle(ancienne == nil ? "Écrire sur la page" : "Modifier le texte")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Annuler", systemImage: "xmark") { fermer() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(ancienne == nil ? "Poser" : "Enregistrer") { annot.ecrire(texte, page: page, point: point, ancienne: ancienne); fermer() }
                        .disabled(ancienne == nil && vide)
                }
            }
            .interactiveDismissDisabled(!vide && texte != ancienne?.tx)
            .onAppear { texte = ancienne?.tx ?? ""; auClavier = true }
        }
        .presentationDetents([.height(280), .large])
        #if os(macOS)
        .frame(minWidth: 380, minHeight: 240)
        #endif
    }
}

// MARK: - La signature

/// Tracée une fois au doigt, gardée sur cet appareil seulement, posée ensuite d'un toucher (A1499).
struct FeuilleSignature: View {
    let garder: (SignatureTracee) -> Void
    @Environment(\.dismiss) private var fermer
    @State private var traits: [[CGPoint]] = []
    @State private var enCours: [CGPoint] = []
    private static let taille = CGSize(width: 320, height: 150)

    private var signature: SignatureTracee? {
        guard traits.reduce(0, { $0 + $1.count }) > 2 else { return nil }
        return SignatureTracee(ps: traits.map { l in l.flatMap { [Double($0.x), Double($0.y)] } }, w: Self.taille.width, h: Self.taille.height)?.rognee
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Canvas { c, t in
                    var ligne = Path()
                    ligne.move(to: CGPoint(x: 20, y: t.height * 0.78)); ligne.addLine(to: CGPoint(x: t.width - 20, y: t.height * 0.78))
                    c.stroke(ligne, with: .color(Color(white: 0.8)), lineWidth: 1)
                    for l in traits + [enCours] where !l.isEmpty {
                        var p = Path(); p.addLines(l.count == 1 ? [l[0], CGPoint(x: l[0].x + 0.5, y: l[0].y)] : l)
                        c.stroke(p, with: .color(Color(white: 0.13)), style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                    }
                }
                .frame(width: Self.taille.width, height: Self.taille.height)
                .background(.white, in: .rect(cornerRadius: Mesure.cardR))
                .overlay(RoundedRectangle(cornerRadius: Mesure.cardR).strokeBorder(Color.Contrat.fieldBd, lineWidth: 1))
                .contentShape(.rect)
                .gesture(DragGesture(minimumDistance: 0)
                    .onChanged { enCours.append(CGPoint(x: min(max($0.location.x, 0), Self.taille.width), y: min(max($0.location.y, 0), Self.taille.height))) }
                    .onEnded { _ in if traits.count < 60 { traits.append(Array(enCours.prefix(2900))) }; enCours = [] })
                .accessibilityLabel("Cadre de signature").accessibilityAddTraits(.allowsDirectInteraction)
                Text("Tracée une fois, gardée sur cet appareil seulement.").font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2)
                VStack(spacing: 10) {
                    Button { if let s = signature { garder(s); fermer() } } label: { Text("Poser sur la page").frame(maxWidth: .infinity) }
                        .buttonStyle(.pwaPlein).disabled(signature == nil)
                    Button { traits = [] } label: { Text("Recommencer").frame(maxWidth: .infinity) }
                        .buttonStyle(.pwaContour).disabled(traits.isEmpty)
                }
                .frame(maxWidth: 420)
                Spacer(minLength: 0)
            }
            .padding(16)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.Contrat.amb)
            .navigationTitle("Ma signature")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Fermer", systemImage: "xmark") { fermer() } } }
        }
        // Un trait vers le bas ne tire jamais la feuille (A1511).
        .interactiveDismissDisabled()
        .presentationDetents([.height(440)])
        #if os(macOS)
        .frame(width: 440, height: 440)
        #endif
    }
}
