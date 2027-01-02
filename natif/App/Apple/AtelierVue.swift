import SwiftUI
import PDFKit
import AidesModele
import AidesBibliotheque
import AidesCompte

// ÉCRIRE UN PROTOCOLE À CÔTÉ DE SON PDF (A2211) — l'atelier de la PWA (A1585-A1588) au dessin d'iOS. En grand, le document à gauche
// et la page de l'éditeur à droite ; au téléphone, l'un OU l'autre, « Document · Protocole » en tête. On sélectionne un
// passage ou une annotation, on dit ce qu'il devient : il va sous la ligne où l'on en est, avec sa page. Les outils du document sont
// ceux du lecteur, tous (`PiedDocument`). Jamais pendant une session (règle 11).

/// Ce qui ouvre l'éditeur à côté d'un document : celui-ci, ou un PDF à choisir dans ses fichiers.
enum DepartAtelier: Equatable { case document(String), choisir }
/// « Au protocole », touché dans le lecteur : ce que le passage devient, la page qu'on lisait, l'outil qu'on avait en main.
struct PriseEnAttente { let prise: EditeurProtocole.Prise; let passage: PassagePret; let page: Int; let outil: String }

/// Le document posé à côté du texte.
@MainActor @Observable final class AtelierCote {
    private(set) var document: AidesModele.Document?
    /// Au téléphone : le document est à l'écran, ou c'est le protocole.
    var devant = false
    private(set) var pdf: PDFDocument?
    private(set) var annot: AnnotateurPDF?
    private(set) var illisible = false
    var lien = LienPDF()
    /// La page où le document s'ouvre, et se rouvre quand la fenêtre change de forme (comptée de 0).
    var page = 0
    var annonce: String?
    /// L'annonce dit un passage posé : il s'annule de là.
    var annulable = false
    /// L'outil en main à l'ouverture du document.
    var outil = "sel"
    /// Un passage demandé avant que le document soit prêt.
    private var attend: Provenance?

    func ouvrir(_ d: AidesModele.Document, page p: Int) {
        guard document?.id != d.id else { return }
        document = d; page = p; pdf = nil; annot = nil; illisible = false; lien = LienPDF(); attend = nil
    }
    func ranger() { document = nil; devant = false; pdf = nil; annot = nil; lien = LienPDF(); attend = nil }

    /// Vrai quand il n'y a plus rien à attendre.
    func charger(_ bib: Bibliotheque, moi: String?) -> Bool {
        guard let d = document, pdf == nil, !illisible else { return true }
        guard let o = bib.document(d.id) else { return false }
        guard let p = PDFDocument(data: o) else { illisible = true; return true }
        let a = AnnotateurPDF(attId: d.id, empreinte: p.empreinteAnnotations(o), bib: bib, moi: moi)
        a.pdf = p
        a.sources = SourcesSurPDF()
        a.nom = d.nom; a.offrir = true
        a.prendreOutil(outil); a.actif = true
        annot = a; pdf = p
        return true
    }

    /// `atlVersPassage` : la page, le passage au tiers haut de l'écran, encadré un instant. D'un autre fichier que celui où il a
    /// été pris, sa place ne veut plus rien dire : la page seule.
    func montrer(_ s: Provenance) {
        guard let pdf, let v = lien.vue, let annot else { attend = s; return }
        attend = nil
        guard let n = s.page, let p = pdf.page(at: n) else { return }
        guard let g = s.places, annot.memeFichier(s) else { v.go(to: p); return }
        var r = CGRect.null
        for i in stride(from: 0, to: g.count - 1, by: 2) { r = r.union(CGRect(x: g[i], y: g[i + 1], width: 0, height: 0)) }
        if p.rotation == 0, v.scaleFactor > 0 {
            let haut = min(p.bounds(for: .cropBox).maxY, r.maxY + v.bounds.height * 0.3 / v.scaleFactor)
            v.go(to: PDFDestination(page: p, at: CGPoint(x: kPDFDestinationUnspecifiedValue, y: haut)))
        } else { v.go(to: r, on: p) }
        annot.sources?.cadre = s
        Task { [weak annot] in
            try? await Task.sleep(for: .seconds(2.4))
            if annot?.sources?.cadre == s { annot?.sources?.cadre = nil }
        }
    }
    /// Le document vient d'arriver à l'écran : ce qu'on attendait de lui.
    func estPret() { if let s = attend { montrer(s) } }
}

// MARK: - Le document

/// Le document à côté du texte : la page, les gestes près de ce qu'on sélectionne. `enTete` : son nom en haut du volet (en grand ;
/// au téléphone il est dans la barre).
struct VoletPDF: View {
    let cote: AtelierCote
    let seance: SeanceBlocs
    let titre: TitreDuPDF?
    let protocole: VersProtocole
    let annuler: () -> Void
    let versLigne: (OrigineLigne) -> Void
    @Environment(Bibliotheque.self) private var bib
    @Environment(Compte.self) private var compte
    @Environment(Synchronisation.self) private var synchro
    @Environment(\.accessibilityReduceMotion) private var calme

    var body: some View {
        VStack(spacing: 0) {
            if let titre { titre.padding(.vertical, 6) }
            page.frame(maxWidth: .infinity, maxHeight: .infinity).clipped()
        }
        .background(Color.Contrat.amb2)
        .background { SuiviDesPassages(seance: seance, cote: cote) }
        .task(id: cote.document?.id) {
            while !cote.charger(bib, moi: compte.session?.utilisateur) {
                try? await Task.sleep(for: .seconds(2))
                if Task.isCancelled { return }
            }
            cote.annot?.touchePassage = versLigne
        }
        .onChange(of: cote.lien.page) { _, p in if let p { cote.page = p } }
    }

    @ViewBuilder private var page: some View {
        if let pdf = cote.pdf, let annot = cote.annot {
            VuePDF(pdf: pdf, page: cote.page + 1, cherche: "", allerA: nil, annot: annot, lien: cote.lien, stylet: true)
                .id(ObjectIdentifier(pdf))
                .ignoresSafeArea(edges: .bottom)
                .safeAreaInset(edge: .bottom, spacing: 0) { PiedDocument(annot: annot, lien: cote.lien, protocole: protocole, aCote: true) { Color.clear } }
                .overlay(alignment: .top) { VStack(spacing: 8) { annonce; AnnonceAnnotation(annot: annot) }.padding(.top, 8) }
                .modifier(SaisiesAnnotation(annot: annot, lien: cote.lien))
                // La vue vient d'être faite : PDFKit ne sait aller à une place qu'une fois posé.
                .task(id: ObjectIdentifier(pdf)) { try? await Task.sleep(for: .milliseconds(350)); cote.estPret() }
        } else if cote.illisible {
            CarteVide(titre: "△ Ce fichier ne peut pas être lu", phrase: "Il est gardé tel quel.") {}.padding(20)
        } else if let d = cote.document, !bib.documentPresent(d.id) {
            let vient = synchro.enReception(d.id)
            CarteVide(titre: vient ? "↓ Document en réception" : "△ Document pas sur cet appareil",
                      phrase: vient ? "Il s’ouvrira dès son arrivée." : "Il arrivera avec la synchronisation.") {}.padding(20)
        } else { ProgressView() }
    }

    @ViewBuilder private var annonce: some View {
        if let a = cote.annonce {
            HStack(spacing: 4) {
                Text(a).font(.ui(Mesure.tBody, .medium)).foregroundStyle(Color.Contrat.ink).lineLimit(2).padding(.vertical, 10)
                if cote.annulable {
                    Button("Annuler") { cote.annonce = nil; annuler() }
                        .font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.act)
                        .padding(.horizontal, 10).frame(minHeight: 44).contentShape(.rect).buttonStyle(.appui())
                }
            }
                .padding(.leading, 18).padding(.trailing, cote.annulable ? 8 : 18)
                .verreDeLecture(RoundedRectangle(cornerRadius: 22)).padding(.horizontal, 16)
                .task(id: a) {
                    AccessibilityNotification.Announcement(a).post()
                    try? await Task.sleep(for: .seconds(cote.annulable ? 6 : 3.5)); if cote.annonce == a { cote.annonce = nil }
                }
        }
    }
}

/// Les passages déjà dans le protocole, tenus à jour dans la marge du document. À part : le volet ne se redessine pas à la frappe.
private struct SuiviDesPassages: View {
    let seance: SeanceBlocs
    let cote: AtelierCote
    var body: some View {
        let pris = cote.document.map { seance.passagesPris($0.id) } ?? []
        Color.clear
            .onChange(of: pris, initial: true) { _, p in cote.annot?.sources?.passages = p }
            .onChange(of: cote.pdf == nil) { _, _ in cote.annot?.sources?.passages = pris }
            .accessibilityHidden(true)
    }
}

/// Le nom du document et sa page ; un toucher en change, en joint un autre, ou le range.
struct TitreDuPDF: View {
    let cote: AtelierCote
    let documents: [AidesModele.Document]
    let choisir: (AidesModele.Document?) -> Void
    let ranger: () -> Void
    /// Au téléphone, une icône : la barre porte déjà « Document · Protocole ».
    var court = false

    var body: some View {
        Menu {
            if documents.count > 1 {
                Picker("Document", selection: Binding(get: { cote.document?.id ?? "" }, set: { id in choisir(documents.first { $0.id == id }) })) {
                    ForEach(documents) { Text(Bibliotheque.nomPDF($0.nom)).tag($0.id) }
                }
                .pickerStyle(.inline)
            }
            Section(court ? Self.page(cote) : "") {
                Button("Un autre PDF…", systemImage: "plus") { choisir(nil) }
                Button("Ranger le PDF", systemImage: "xmark.rectangle", action: ranger)
            }
        } label: {
            if court { Image(systemName: "doc.on.doc") } else { nom }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Document à côté\u{00A0}: " + Bibliotheque.nomPDF(cote.document?.nom ?? "") + ", " + Self.page(cote))
    }
    private var nom: some View {
            HStack(spacing: 8) {
                VStack(spacing: 0) {
                    Text(Bibliotheque.nomPDF(cote.document?.nom ?? "")).font(.ui(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink).lineLimit(1)
                    Text(Self.page(cote)).font(.ui(Mesure.tMeta, .regular)).monospacedDigit().foregroundStyle(Color.Contrat.ink2)
                }
                Image(systemName: "chevron.down").font(.system(size: 11, weight: .bold)).foregroundStyle(Color.Contrat.ink2).accessibilityHidden(true)
            }
            .dynamicTypeSize(...DynamicTypeSize.xLarge)
            .frame(maxWidth: 260, minHeight: 44).contentShape(.rect)
    }
    static func page(_ c: AtelierCote) -> String {
        guard let n = c.pdf?.pageCount else { return "PDF" }
        return "Page \(min(c.page + 1, n)) sur \(n)"
    }
}

// MARK: - Au téléphone

/// « Document · Protocole », en tête : l'un ou l'autre, à sa place quand on y revient.
struct SegmentAtelier: View {
    let devant: Bool
    let document: () -> Void
    let protocole: () -> Void
    var body: some View {
        Picker("Montrer", selection: Binding(get: { devant }, set: { $0 ? document() : protocole() })) {
            Text("Document").tag(true); Text("Protocole").tag(false)
        }
        .pickerStyle(.segmented).labelsHidden().frame(width: 148)
        .dynamicTypeSize(...DynamicTypeSize.large)
    }
}

/// La poignée entre les deux volets.
struct PoigneeDesVolets: View {
    @Binding var part: Double
    let largeur: CGFloat
    @State private var depart: Double?
    static let bornes = 0.35...0.62
    var body: some View {
        Capsule().fill(Color.Contrat.ctlLine).frame(width: 5, height: 56)
            .frame(width: 14).frame(maxHeight: .infinity)
            .contentShape(Rectangle().inset(by: -10))
            .gesture(DragGesture(minimumDistance: 1, coordinateSpace: .global)
                .onChanged { v in
                    let d = depart ?? part; if depart == nil { depart = d }
                    part = borner(d + v.translation.width / max(1, largeur))
                }
                .onEnded { _ in depart = nil })
            .accessibilityElement()
            .accessibilityLabel("Largeur du document").accessibilityValue("\(Int((part * 100).rounded())) %")
            .accessibilityAdjustableAction { d in part = borner(part + (d == .increment ? 0.05 : -0.05)) }
    }
    private func borner(_ x: Double) -> Double { min(Self.bornes.upperBound, max(Self.bornes.lowerBound, x)) }
}

/// Les questions de l'atelier, et le lecteur ouvert sur un passage. À part du corps de l'éditeur, déjà long à compiler.
struct QuestionsAtelier: ViewModifier {
    @Binding var message: String?
    @Binding var change: Bool
    @Binding var repartir: Bool
    @Binding var lu: DocOuvert?
    let remplacer: () -> Void
    let repartirDuPublie: () -> Void
    func body(content: Content) -> some View {
        content
            .alert("À côté du PDF", isPresented: Binding(get: { message != nil }, set: { if !$0 { message = nil } })) {
                Button("OK", role: .cancel) {}
            } message: { Text(message ?? "") }
            .alert("Ce protocole a changé entre-temps", isPresented: $change) {
                Button("Remplacer", role: .destructive, action: remplacer)
                Button("Continuer d’écrire", role: .cancel) {}
            } message: { Text("Le remplacer par votre version\u{00A0}? L’autre reste dans «\u{00A0}Versions précédentes\u{00A0}».") }
            .alert("Repartir de la version enregistrée\u{00A0}?", isPresented: $repartir) {
                Button("Repartir", role: .destructive, action: repartirDuPublie)
                Button("Continuer d’écrire", role: .cancel) {}
            } message: { Text("La mise à jour en cours ne sera pas gardée.") }
            .pleinEcranPDF(item: $lu)
    }
}

// MARK: - Dans la page de l'éditeur

/// Ce que la page de l'éditeur montre de l'atelier.
struct PageAtelier {
    var aPart: Bool
    /// Un document est à côté du texte : on marque où ira le prochain passage.
    var ouvert: Bool
    var documents: [AidesModele.Document]
    /// Écrire à côté de ce document ; nil : un autre, à choisir.
    var ecrire: (AidesModele.Document?) -> Void
    var voir: (OrigineLigne) -> Void
    var repartir: () -> Void
}

/// Sous le titre : la mise à jour gardée à part, et la porte vers le document.
struct TeteAtelier: View {
    let atelier: PageAtelier
    var body: some View {
        if atelier.aPart {
            Menu {
                Button("Repartir de la version enregistrée…", systemImage: "arrow.counterclockwise", role: .destructive, action: atelier.repartir).tint(Color.Contrat.crit)
            } label: {
                rangee("Mise à jour gardée à part jusqu’à «\u{00A0}Terminer\u{00A0}»", "tray.full", Color.Contrat.ink2, chevron: true)
            }
            .buttonStyle(.plain)
        }
        if !atelier.ouvert {
            if atelier.documents.isEmpty {
                Button { atelier.ecrire(nil) } label: { rangee("Écrire à côté d’un PDF…", "doc.richtext", Color.Contrat.act, chevron: false) }
                    .buttonStyle(.appui())
            } else {
                Menu {
                    ForEach(atelier.documents) { d in Button(Bibliotheque.nomPDF(d.nom), systemImage: "doc.richtext") { atelier.ecrire(d) } }
                    Button("Un autre PDF…", systemImage: "plus") { atelier.ecrire(nil) }
                } label: { rangee("Écrire à côté d’un PDF…", "doc.richtext", Color.Contrat.act, chevron: true) }
                .buttonStyle(.plain)
            }
        }
    }
    private func rangee(_ t: String, _ icone: String, _ c: Color, chevron: Bool) -> some View {
        HStack(spacing: 7) {
            Image(systemName: icone).font(.system(size: 14, weight: .medium)).accessibilityHidden(true)
            Text(t).font(.ui(Mesure.tBody, .medium)).multilineTextAlignment(.leading)
            if chevron { Image(systemName: "chevron.down").font(.system(size: 11, weight: .bold)).accessibilityHidden(true) }
        }
        .foregroundStyle(c).frame(minHeight: 44).contentShape(.rect)
    }
}

/// La place de chaque puce dans son bloc, pour poser dans la marge ce qui s'y rapporte.
struct AncresPuces: PreferenceKey {
    static var defaultValue: [Int: Anchor<CGRect>] { [:] }
    static func reduce(value: inout [Int: Anchor<CGRect>], nextValue: () -> [Int: Anchor<CGRect>]) { value.merge(nextValue()) { a, _ in a } }
}
extension View {
    @ViewBuilder func ancrerPuce(_ k: Int?) -> some View {
        if let k { transformAnchorPreference(key: AncresPuces.self, value: .bounds) { v, a in v[k] = a } } else { self }
    }
}

/// La marge d'un bloc fermé (`srcPeins`) : la page d'où vient chaque ligne, et le trait de celle où ira le prochain passage.
struct MargeDuBloc: View {
    let origines: [OrigineLigne]
    /// nil : la cible n'est pas ici ; sinon la puce, ou le bloc entier.
    let cible: (oui: Bool, puce: Int?)
    let haut: CGFloat
    let ancres: [Int: Anchor<CGRect>]
    let voir: (OrigineLigne) -> Void

    /// La place que la marge prend à droite du texte.
    static func largeur(_ o: [OrigineLigne]) -> CGFloat { o.isEmpty ? 0 : o.contains(where: \.reformulee) ? 84 : 64 }

    private struct Groupe: Identifiable { let id: Int; var o: [OrigineLigne] }
    /// Une pastille par ligne : plusieurs sources se choisissent dans son menu.
    private var groupes: [Groupe] {
        var G: [Groupe] = []
        for o in origines {
            let k = o.puce.flatMap { ancres[$0] == nil ? nil : $0 } ?? -1
            if let i = G.firstIndex(where: { $0.id == k }) { G[i].o.append(o) } else { G.append(Groupe(id: k, o: [o])) }
        }
        return G
    }

    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .topTrailing) {
                Color.clear.allowsHitTesting(false)
                ForEach(groupes) { x in
                    pastille(x.o).offset(y: (ancres[x.id].map { g[$0].minY } ?? haut) - 3)
                }
            }
            if cible.oui {
                let r = cible.puce.flatMap { ancres[$0] }.map { g[$0] } ?? CGRect(x: 0, y: haut, width: g.size.width, height: max(20, g.size.height - haut - 8))
                Capsule().fill(Color.Contrat.act).frame(width: 3, height: max(18, r.height)).offset(x: -11, y: r.minY)
                    .allowsHitTesting(false).accessibilityElement().accessibilityLabel("Le prochain passage ira après cette ligne")
            }
        }
    }

    @ViewBuilder private func pastille(_ o: [OrigineLigne]) -> some View {
        let un = o[0], reformulee = o.contains(where: \.reformulee)
        let vue = VStack(alignment: .trailing, spacing: 0) {
            Text(court(un) + (o.count > 1 ? "\u{00A0}+\(o.count - 1)" : "")).font(.ui(Mesure.tMeta, .semibold)).monospacedDigit().foregroundStyle(Color.Contrat.act)
                .padding(.horizontal, 9).frame(minHeight: 27).background(Color.Contrat.primarySoft, in: .capsule)
            if reformulee { Text("reformulée").font(.ui(Mesure.tMeta, .regular)).foregroundStyle(Color.Contrat.ink2).padding(.trailing, 2) }
        }
        .fixedSize().padding(.leading, 12).contentShape(.rect)
        .dynamicTypeSize(...DynamicTypeSize.large)
        Group {
            if o.count == 1 { Button { voir(un) } label: { vue } } else {
                Menu { ForEach(o) { x in Button(auMenu(x)) { voir(x) } } } label: { vue }
            }
        }
        .buttonStyle(.appui())
        .accessibilityLabel(dit(un, reformulee))
    }
    private func auMenu(_ x: OrigineLigne) -> String {
        guard let n = x.source.nom else { return x.mot }
        return x.mot + ", " + Bibliotheque.nomPDF(n)
    }
    private func dit(_ o: OrigineLigne, _ reformulee: Bool) -> String {
        let nom = Bibliotheque.nomPDF(o.source.nom ?? "son document")
        let d = o.source.page.map { "Page \($0 + 1) de \(nom)" } ?? "Vient de \(nom)"
        return d + (reformulee ? ", reformulée" : "") + "\u{00A0}: voir le passage"
    }
    private func court(_ o: OrigineLigne) -> String { o.source.page.map { "p.\u{00A0}\($0 + 1)" } ?? "PDF" }
}

// MARK: - « Modifier » propose une source

/// En lecture, un protocole qui porte un PDF : le texte seul, ou le document à côté.
struct FeuilleModifier: View {
    enum Choix { case texte, cote(DepartAtelier) }
    let protocole: Protocole
    let choisir: (Choix) -> Void
    @Environment(\.dismiss) private var fermer

    var body: some View {
        NavigationStack {
            List {
                Section { rangee("Le texte seul", "L’éditeur, sur toute la largeur", "text.alignleft", .texte) }.rangeePWA()
                Section {
                    ForEach(protocole.commun.documents) { d in
                        rangee(Bibliotheque.nomPDF(d.nom), "Déjà joint", "doc.richtext", .cote(.document(d.id)))
                    }
                    rangee("Un autre PDF…", "Il sera joint à ce protocole", "plus", .cote(.choisir))
                } header: { Text("Avec un PDF à côté") } footer: {
                    if protocole.commun.statut != .brouillon { Text("Le protocole enregistré ne change pas avant «\u{00A0}Terminer\u{00A0}».") }
                }
                .rangeePWA()
            }
            .pageDeReglages("Modifier")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Fermer", systemImage: "xmark") { fermer() } } }
        }
        .tint(Color.Contrat.act)
        .presentationDetents([.medium, .large])
    }
    private func rangee(_ t: String, _ sous: String, _ icone: String, _ c: Choix) -> some View {
        Button { choisir(c) } label: {
            HStack(spacing: 14) {
                Image(systemName: icone).font(.system(size: 20)).foregroundStyle(Color.Contrat.act).frame(width: 30).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(t).font(.ui(Mesure.tItem, .semibold)).foregroundStyle(Color.Contrat.ink)
                    Text(sous).font(.ui(Mesure.tBody, .regular)).foregroundStyle(Color.Contrat.ink2)
                }
                .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .frame(minHeight: 52).contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(t).accessibilityHint(sous)
    }
}
