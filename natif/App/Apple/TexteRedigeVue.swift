import SwiftUI
import AVKit
import PDFKit
import AidesModele
import AidesBibliotheque

// LE TEXTE RÉDIGÉ D'UN PROTOCOLE EN LECTURE (lot natif 5, A2009) — le rendu de `mdRender` à partir des blocs du noyau
// (`MiniMarkdown`) : titres à trois crans (A723, A828), paragraphes, listes imbriquées et reprises à leur numéro
// (A607, A1525), listes cochables, cochées sur l'appareil seulement (`bindProtoTasks`), encadrés typés à glyphe et mot
// (jamais une couleur seule, règle 8), code, filet, images et vidéos (à leur largeur écrite, A785 ; alignées, A819),
// tableaux (alignement, en-tête vide = pas d'en-tête, colonne d'en-tête en gras, `<br>`, images en vignettes, parts
// des colonnes) et liens vers un document à sa page (`att:ID#p12`). Le texte n'est jamais coupé.

/// Le texte d'un protocole, rendu.
struct TexteRedigeVue: View {
    let texte: String
    var images: [ImageJointe] = []
    var videos: [Video] = []
    var documents: [AidesModele.Document] = []
    @State private var coches: [Int: Bool] = [:]
    @State private var agrandie: Agrandie?
    @State private var ouvert: DocOuvert?

    private var blocs: [MiniMarkdown.Bloc] { MiniMarkdown.blocs(texte) }

    var body: some View {
        let b = blocs
        let taches = Self.numeros(b)
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(b.enumerated()), id: \.offset) { i, bloc in
                vue(bloc, premier: i == 0, taches: taches)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .environment(\.openURL, OpenURLAction { url in
            guard url.scheme == "aides-doc" else { return .systemAction }
            let id = url.host() ?? ""
            let page = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.first { $0.name == "p" }?.value.flatMap { Int($0) }
            ouvert = DocOuvert(id: id, nom: documents.first { $0.id == id }?.nom ?? "Document", page: page)
            return .handled
        })
        .agrandissement($agrandie)
        .sheet(item: $ouvert) { d in VisionneusePDF(doc: d) }
        .onChange(of: texte) { coches = [:] }   // le texte a changé : les coches repartent de l'état écrit
    }

    // MARK: Blocs

    @ViewBuilder private func vue(_ b: MiniMarkdown.Bloc, premier: Bool, taches: [String: Int]) -> some View {
        switch b {
        case .titre(let n, let t, let ln):
            titre(n, t, premier: premier).id("md-\(ln)")   // le sommaire y mène
        case .paragraphe(let l, _):
            Text(Self.attribue(l.joined(separator: "\n")))
                .lineSpacing(4).fixedSize(horizontal: false, vertical: true).textSelection(.enabled)
                .padding(.bottom, 8)
        case .liste(let l):
            liste(l, chemin: "\(l.ln ?? 0)", taches: taches).padding(.bottom, 8)
        case .citation(let k, let l, _):
            encadre(k, l).padding(.bottom, 10)
        case .code(let l, _):
            ScrollView(.horizontal) {
                Text(l.joined(separator: "\n")).font(.system(size: Mesure.tBody, design: .monospaced)).foregroundStyle(Color.Contrat.ink)
                    .textSelection(.enabled).padding(10)
            }
            .background(Color.Contrat.amb2, in: .rect(cornerRadius: Mesure.r2))
            .padding(.bottom, 10)
        case .filet:
            Rectangle().fill(Color.Contrat.line).frame(height: 1).padding(.vertical, 12)
        case .media(let m):
            media(m, dansListe: false).padding(.bottom, 10)
        case .tableau(let t):
            tableau(t).padding(.bottom, 12)
        }
    }

    @ViewBuilder private func titre(_ n: Int, _ t: String, premier: Bool) -> some View {
        let a = Self.attribue(t, taille: n == 1 ? Mesure.tStepL : n == 2 ? Mesure.tStep : Mesure.tBody, graisse: .heavy)
        switch n {
        case 1:
            VStack(alignment: .leading, spacing: 0) {
                if !premier { Rectangle().fill(Color.Contrat.lineStrong).frame(height: 2).padding(.bottom, 16) }
                Text(a).accessibilityAddTraits(.isHeader)
            }
            .padding(.top, premier ? 0 : 32).padding(.bottom, 6)
        case 2:
            Text(a).padding(.top, premier ? 0 : 24).padding(.bottom, 6).accessibilityAddTraits(.isHeader)
        default:
            Text(MiniMarkdown.brut(MiniMarkdown.enLigne(t)).uppercased())
                .font(.ui(Mesure.tBody, .heavy, relativeTo: .headline)).tracking(Mesure.tBody * 0.07).foregroundStyle(Color.Contrat.ink)
                .frame(minHeight: 32, alignment: .leading)
                .padding(.top, premier ? 0 : 20).padding(.bottom, 6).accessibilityAddTraits(.isHeader)
        }
    }

    /// Le sommaire : les titres `#` et `##`, leur ligne pour y aller.
    static func sommaire(_ texte: String) -> [(niveau: Int, texte: String, ln: Int)] {
        MiniMarkdown.blocs(texte).compactMap { b in
            if case .titre(let n, let t, let ln) = b, n <= 2 { return (n, MiniMarkdown.brut(MiniMarkdown.enLigne(t)), ln) }
            return nil
        }
    }

    // MARK: Listes

    /// Les tâches numérotées dans l'ordre du document (préfixe), comme `data-task` de la PWA.
    static func numeros(_ b: [MiniMarkdown.Bloc]) -> [String: Int] {
        var n = 0, o: [String: Int] = [:]
        func marche(_ l: MiniMarkdown.Liste, _ chemin: String) {
            for (i, it) in l.items.enumerated() {
                let c = chemin + "/\(i)"
                if it.tache != nil { o[c] = n; n += 1 }
                if let s = it.sous { marche(s, c) }
            }
        }
        for x in b { if case .liste(let l) = x { marche(l, "\(l.ln ?? 0)") } }
        return o
    }

    private func liste(_ l: MiniMarkdown.Liste, chemin: String, taches: [String: Int]) -> AnyView {
        AnyView(VStack(alignment: .leading, spacing: 4) {
            ForEach(Array(l.items.enumerated()), id: \.offset) { i, it in
                let c = chemin + "/\(i)"
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    marqueur(l, i, it, taches[c])
                    VStack(alignment: .leading, spacing: 4) {
                        Text(Self.attribue(it.texte, barre: it.tache == true && coche(taches[c], it)))
                            .lineSpacing(3).fixedSize(horizontal: false, vertical: true).textSelection(.enabled)
                        ForEach(Array(it.medias.enumerated()), id: \.offset) { _, m in media(m, dansListe: true) }
                        if let s = it.sous { liste(s, chemin: c, taches: taches) }
                    }
                }
            }
        })
    }

    private func coche(_ n: Int?, _ it: MiniMarkdown.Item) -> Bool { n.flatMap { coches[$0] } ?? (it.tache ?? false) }

    @ViewBuilder private func marqueur(_ l: MiniMarkdown.Liste, _ i: Int, _ it: MiniMarkdown.Item, _ n: Int?) -> some View {
        if it.tache != nil, let n {
            let on = coche(n, it)
            Button { coches[n] = !on } label: {
                Image(systemName: on ? "checkmark.square.fill" : "square").font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(on ? Color.Contrat.ok : Color.Contrat.ink3)
                    .frame(minWidth: 32, minHeight: 24)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(on ? "Cochée" : "Non cochée")
            .accessibilityAddTraits(.isToggle)
        } else if l.ordonnee {
            Text("\((l.debut ?? 1) + i).").font(.ui(Mesure.tItem, .bold, relativeTo: .body)).foregroundStyle(Color.Contrat.ink2)
                .monospacedDigit().frame(minWidth: 22, alignment: .trailing)
        } else {
            Text("•").font(.ui(Mesure.tItem, .heavy, relativeTo: .body)).foregroundStyle(Color.Contrat.ink2).frame(minWidth: 12)
        }
    }

    // MARK: Encadrés

    @ViewBuilder private func encadre(_ k: String, _ lignes: [String]) -> some View {
        let (fond, bord, encre, glyphe): (Color, Color, Color, String) = switch k {
        case "crit": (Color.Contrat.critSoft, Color.Contrat.critLine, Color.Contrat.crit, "exclamationmark.triangle.fill")
        case "vig": (Color.Contrat.warnSoft, Color.Contrat.warnLine, Color.Contrat.warn, "exclamationmark.triangle")
        case "info": (Color.Contrat.primarySoft, Color.Contrat.act, Color.Contrat.act, "info.circle")
        case "ok": (Color.Contrat.okSoft, Color.Contrat.doneLine, Color.Contrat.ok, "checkmark")
        default: (Color.clear, Color.Contrat.lineStrong, Color.Contrat.ink2, "")
        }
        HStack(alignment: .top, spacing: 0) {
            Rectangle().fill(bord).frame(width: k.isEmpty ? 3 : 4)
            VStack(alignment: .leading, spacing: 4) {
                if let lbl = MiniMarkdown.libellesRegistre[k] {
                    Label(lbl, systemImage: glyphe).font(.ui(Mesure.tCap, .heavy, relativeTo: .caption)).foregroundStyle(encre)
                }
                Text(Self.attribue(lignes.joined(separator: "\n"), couleur: k.isEmpty ? Color.Contrat.ink2 : Color.Contrat.ink))
                    .lineSpacing(3).fixedSize(horizontal: false, vertical: true).textSelection(.enabled)
            }
            .padding(.vertical, 6).padding(.leading, 12).padding(.trailing, k.isEmpty ? 0 : 12)
            Spacer(minLength: 0)
        }
        .background(fond, in: .rect(cornerRadius: k.isEmpty ? 0 : Mesure.r1))
        .accessibilityElement(children: .combine)
    }

    // MARK: Médias

    @ViewBuilder private func media(_ m: MiniMarkdown.Media, dansListe: Bool) -> some View {
        let part = m.largeur > 0 ? CGFloat(m.largeur) / 100 : (dansListe ? 1 : CGFloat(echelle(m)) / 100)
        let align: Alignment = m.alignement == "center" ? .center : m.alignement == "right" ? .trailing : .leading
        GeometryReader { g in
            figure(m).frame(width: max(80, g.size.width * part)).frame(maxWidth: .infinity, alignment: align)
        }
        .frame(height: hauteur(m, part: part))
        .frame(maxWidth: .infinity)
    }

    private func echelle(_ m: MiniMarkdown.Media) -> Int {
        m.video ? (videos.first { $0.id == m.id }?.echelle ?? 100) : (images.first { $0.id == m.id }?.echelle ?? 100)
    }
    /// La hauteur réservée, à la proportion connue (anti-saut) ; plafonnée aux deux tiers d'un écran (A727).
    private func hauteur(_ m: MiniMarkdown.Media, part: CGFloat) -> CGFloat {
        let (w, h): (Int, Int) = m.video ? (videos.first { $0.id == m.id }.map { ($0.l ?? 16, $0.h ?? 9) } ?? (16, 9))
                                        : (images.first { $0.id == m.id }.map { ($0.l, $0.h) } ?? (4, 3))
        let r = w > 0 && h > 0 ? CGFloat(h) / CGFloat(w) : 0.75
        return min(520, 700 * part * r) + (m.legende.isEmpty ? 0 : 22)
    }

    @ViewBuilder private func figure(_ m: MiniMarkdown.Media) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            if m.video {
                if let v = videos.first(where: { $0.id == m.id }) { LecteurVideo(video: v) } else { Receptacle(mots: "△ Vidéo absente") }
            } else if let im = images.first(where: { $0.id == m.id }) {
                Button { agrandie = Agrandie(donnees: im.donnees, legende: m.legende.isEmpty ? im.legende : m.legende) } label: {
                    VueImage(donnees: im.donnees, l: im.l, h: im.h).clipShape(.rect(cornerRadius: Mesure.r2))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(m.legende.isEmpty ? "Image" : m.legende).accessibilityHint("Agrandir")
            } else {
                Receptacle(mots: "△ Pas sur cet appareil")
            }
            if !m.legende.isEmpty {
                Text(m.legende).font(.ui(Mesure.tCap, .medium, relativeTo: .caption)).foregroundStyle(Color.Contrat.ink2).lineLimit(1)
            }
        }
    }

    // MARK: Tableaux

    @ViewBuilder private func tableau(_ t: MiniMarkdown.Tableau) -> some View {
        let tete = !t.tete.allSatisfy(\.isEmpty)
        let n = t.tete.count
        let parts = t.largeurs.flatMap { $0.count == n ? $0 : nil }
        let total = CGFloat(parts?.reduce(0, +) ?? 0)
        ScrollView(.horizontal) {
            Grid(alignment: .topLeading, horizontalSpacing: 0, verticalSpacing: 0) {
                if tete {
                    GridRow { ForEach(0..<n, id: \.self) { c in cellule(t.tete[c], t, c, entete: true, largeur: largeur(parts, total, c)) } }
                    Rectangle().fill(Color.Contrat.lineStrong).frame(height: 1).gridCellUnsizedAxes(.horizontal)
                }
                ForEach(Array(t.rangees.enumerated()), id: \.offset) { _, r in
                    GridRow { ForEach(0..<n, id: \.self) { c in cellule(c < r.count ? r[c] : "", t, c, entete: false, largeur: largeur(parts, total, c)) } }
                    Rectangle().fill(Color.Contrat.line).frame(height: 1).gridCellUnsizedAxes(.horizontal)
                }
            }
            .frame(minWidth: 440, alignment: .leading)
        }
        .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
    }

    private func largeur(_ parts: [Int]?, _ total: CGFloat, _ c: Int) -> CGFloat? {
        guard let parts, total > 0 else { return nil }
        return max(64, 680 * CGFloat(parts[c]) / total)
    }

    private static let caseImage = try! NSRegularExpression(pattern: #"^\s*!\[([^\]]{0,300})\]\((img|vid):([A-Za-z0-9_-]{1,64})\)(\{[^}]*\})?\s*$"#)

    @ViewBuilder private func cellule(_ s: String, _ t: MiniMarkdown.Tableau, _ c: Int, entete: Bool, largeur: CGFloat?) -> some View {
        // A609 : une 1ʳᵉ case entièrement en gras = un en-tête de rangée ; `<br>` = retour à la ligne.
        let segs = s.components(separatedBy: "<br>")
        let al = t.alignements.indices.contains(c) ? t.alignements[c] : ""
        VStack(alignment: al == "c" ? .center : al == "r" ? .trailing : .leading, spacing: 4) {
            ForEach(Array(segs.enumerated()), id: \.offset) { _, seg in
                if let x = Self.caseImage.firstMatch(in: seg, range: NSRange(location: 0, length: (seg as NSString).length)),
                   let id = Range(x.range(at: 3), in: seg).map({ String(seg[$0]) }) {
                    let video = Range(x.range(at: 2), in: seg).map { seg[$0] == "vid" } ?? false
                    figure(MiniMarkdown.Media(legende: Range(x.range(at: 1), in: seg).map { String(seg[$0]) } ?? "", id: id, ln: 0, video: video, largeur: 0, alignement: ""))
                        .frame(maxWidth: 200)
                } else {
                    Text(Self.attribue(seg, taille: Mesure.tBody, graisse: entete ? .heavy : .medium))
                        .fixedSize(horizontal: false, vertical: true).textSelection(.enabled)
                }
            }
        }
        .padding(.vertical, 8).padding(.horizontal, 10)
        .frame(width: largeur, alignment: al == "c" ? .center : al == "r" ? .trailing : .leading)
        .frame(minWidth: 64, alignment: .leading)
    }

    // MARK: En ligne

    /// L'arbre en ligne du noyau en texte attribué : gras, italique, barré, surligné (achromatique), code, liens.
    static func attribue(_ s: String, taille: CGFloat = Mesure.tItem, graisse: Font.Weight = .medium,
                         couleur: Color = Color.Contrat.ink, barre: Bool = false) -> AttributedString {
        var out = AttributedString()
        func ajoute(_ n: [MiniMarkdown.EnLigne], g: Font.Weight, it: Bool, ba: Bool, su: Bool, lien: URL?) {
            for e in n {
                switch e {
                case .texte(let t):
                    var a = AttributedString(t)
                    var f = Font.ui(taille, g, relativeTo: .body)
                    if it { f = f.italic() }
                    a.font = f
                    a.foregroundColor = lien == nil ? couleur : Color.Contrat.act
                    if ba || barre { a.strikethroughStyle = .single }
                    if su { a.backgroundColor = Color.Contrat.line }
                    if let lien { a.link = lien; a.underlineStyle = .single }
                    out += a
                case .code(let t):
                    var a = AttributedString(t)
                    a.font = .system(size: taille * 0.92, design: .monospaced)
                    a.foregroundColor = couleur
                    a.backgroundColor = Color.Contrat.amb2
                    out += a
                case .gras(let c): ajoute(c, g: .heavy, it: it, ba: ba, su: su, lien: lien)
                case .italique(let c): ajoute(c, g: g, it: true, ba: ba, su: su, lien: lien)
                case .barre(let c): ajoute(c, g: g, it: it, ba: true, su: su, lien: lien)
                case .surligne(let c): ajoute(c, g: g, it: it, ba: ba, su: true, lien: lien)
                case .lien(let cible, let c):
                    let u: URL? = switch cible {
                    case .adresse(let a): URL(string: a)
                    case .document(let id, let p): URL(string: "aides-doc://\(id)" + (p.map { "?p=\($0)" } ?? ""))
                    }
                    ajoute(c, g: g, it: it, ba: ba, su: su, lien: u)
                }
            }
        }
        // Une ligne de continuation d'élément (A1241) ou une ligne de paragraphe : chaque ligne lue à part.
        for (i, l) in s.components(separatedBy: "\n").enumerated() {
            if i > 0 { out += AttributedString("\n") }
            ajoute(MiniMarkdown.enLigne(l), g: graisse, it: false, ba: false, su: false, lien: nil)
        }
        return out
    }
}

// MARK: - Vidéo

/// Une vidéo du protocole : la vignette et « Lire », puis le lecteur du système. Le fichier vit dans la bibliothèque
/// (`videos/<id>`) ; absent, son réceptacle le dit (A781).
struct LecteurVideo: View {
    let video: Video
    @Environment(Bibliotheque.self) private var bib
    @State private var lecteur: AVPlayer?

    var body: some View {
        ZStack {
            if let lecteur {
                VideoPlayer(player: lecteur)
            } else if bib.videoPresente(video.id) {
                Button { lancer() } label: {
                    ZStack {
                        if let p = video.vignette, !p.isEmpty { VueImage(donnees: p, remplir: true) } else { Color.Contrat.amb2 }
                        Label("Lire la vidéo", systemImage: "play.fill").font(.ui(Mesure.tBody, .bold, relativeTo: .body))
                            .padding(.horizontal, 14).frame(minHeight: 44).background(.thinMaterial, in: .capsule)
                    }
                }
                .buttonStyle(.plain)
            } else {
                Receptacle(l: video.l ?? 16, h: video.h ?? 9, mots: "△ Vidéo pas sur cet appareil")
            }
        }
        .clipShape(.rect(cornerRadius: Mesure.r2))
        .onDisappear { lecteur?.pause() }
    }

    private func lancer() {
        guard let d = bib.video(video.id) else { return }
        let ext = video.mime.contains("webm") ? "webm" : video.mime.contains("quicktime") ? "mov" : "mp4"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("video-\(video.id).\(ext)")
        if !FileManager.default.fileExists(atPath: url.path) { try? d.write(to: url) }
        let p = AVPlayer(url: url)
        lecteur = p
        p.play()
    }
}

// MARK: - Document PDF

struct DocOuvert: Identifiable {
    let id: String
    let nom: String
    let page: Int?
}

/// Un document PDF du protocole, ouvert à sa page (PDFKit) ; absent de l'appareil, il le dit.
struct VisionneusePDF: View {
    let doc: DocOuvert
    @Environment(Bibliotheque.self) private var bib
    @Environment(\.dismiss) private var fermer
    @State private var cherche = ""
    @State private var allerA: Int?

    var body: some View {
        NavigationStack {
            Group {
                if let d = bib.document(doc.id), let pdf = PDFDocument(data: d) {
                    VuePDF(pdf: pdf, page: doc.page, cherche: cherche, allerA: allerA)
                        .toolbar {
                            let som = Self.sommaire(pdf)
                            if !som.isEmpty {
                                ToolbarItem(placement: .primaryAction) {
                                    Menu("Sommaire", systemImage: "list.bullet.indent") {
                                        ForEach(Array(som.enumerated()), id: \.offset) { _, e in
                                            Button(String(repeating: "    ", count: e.niveau) + e.titre) { allerA = e.page }
                                        }
                                    }
                                }
                            }
                        }
                } else {
                    ContentUnavailableView("△ Document pas sur cet appareil", systemImage: "doc",
                                           description: Text("Il arrivera avec la synchronisation."))
                }
            }
            .navigationTitle(doc.nom)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .searchable(text: $cherche, prompt: "Chercher dans le document")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Terminé") { fermer() } } }
        }
        #if os(macOS)
        .frame(minWidth: 640, minHeight: 720)
        #endif
    }

    /// Le sommaire du PDF (A418) : ses signets, deux niveaux, chacun vers sa page.
    static func sommaire(_ pdf: PDFDocument) -> [(niveau: Int, titre: String, page: Int)] {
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

#if canImport(UIKit)
struct VuePDF: UIViewRepresentable {
    let pdf: PDFDocument
    let page: Int?
    let cherche: String
    let allerA: Int?
    func makeUIView(context: Context) -> PDFView { let v = PDFView(); regler(v); return v }
    func updateUIView(_ v: PDFView, context: Context) { surligner(v, cherche); aller(v, context.coordinator) }
    func makeCoordinator() -> Suivi { Suivi() }
}
#else
struct VuePDF: NSViewRepresentable {
    let pdf: PDFDocument
    let page: Int?
    let cherche: String
    let allerA: Int?
    func makeNSView(context: Context) -> PDFView { let v = PDFView(); regler(v); return v }
    func updateNSView(_ v: PDFView, context: Context) { surligner(v, cherche); aller(v, context.coordinator) }
    func makeCoordinator() -> Suivi { Suivi() }
}
#endif

extension VuePDF {
    func regler(_ v: PDFView) {
        v.document = pdf
        v.autoScales = true
        v.displayMode = .singlePageContinuous
        if let page, page >= 1, let p = pdf.page(at: min(page, pdf.pageCount) - 1) { v.go(to: p) }
    }
    /// Le sommaire mène à sa page une fois par choix ; on défile ensuite librement.
    final class Suivi { var fait: Int? }
    func aller(_ v: PDFView, _ s: Suivi) {
        guard let allerA, allerA != s.fait, let p = pdf.page(at: allerA) else { return }
        s.fait = allerA
        v.go(to: p)
    }
    /// La recherche plein texte : les occurrences surlignées, la première montrée.
    func surligner(_ v: PDFView, _ q: String) {
        let t = q.trimmingCharacters(in: .whitespaces)
        guard t.count >= 2 else { v.highlightedSelections = nil; return }
        if v.highlightedSelections?.first?.string?.lowercased() == t.lowercased() { return }   // déjà cherché
        let r = pdf.findString(t, withOptions: [.caseInsensitive, .diacriticInsensitive])
        v.highlightedSelections = r
        if let p = r.first { v.go(to: p) }
    }
}
