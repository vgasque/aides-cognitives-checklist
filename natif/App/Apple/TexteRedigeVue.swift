import SwiftUI
import AVKit
import PDFKit
import UniformTypeIdentifiers
import AidesModele
import AidesBibliotheque
import AidesCompte

// LE TEXTE RÉDIGÉ D'UN PROTOCOLE EN LECTURE (lot natif 5, A2009) — le rendu de `mdRender` à partir des blocs du noyau
// (`MiniMarkdown`) : titres à trois crans (A723, A828), paragraphes, listes imbriquées et reprises à leur numéro
// (A607, A1525), listes cochables, cochées sur l'appareil seulement (`bindProtoTasks`), encadrés typés à glyphe et mot
// (jamais une couleur seule, règle 8), code, filet, images et vidéos (à leur largeur écrite, A785 ; alignées, A819),
// tableaux (alignement, en-tête vide = pas d'en-tête, colonne d'en-tête en gras, `<br>`, images en vignettes, parts
// des colonnes) et liens vers un document à sa page (`att:ID#p12`). Le texte n'est jamais coupé.

/// Où est chaque bloc du texte, dans la page : relevé par le rendu, lu par « Reprendre » et par le titre de la barre.
@MainActor final class ReperesLecture {
    var hauts: [Int: CGFloat] = [:]
}

/// Le texte d'un protocole, rendu.
struct TexteRedigeVue: View {
    let texte: String
    var images: [ImageJointe] = []
    var videos: [Video] = []
    var documents: [AidesModele.Document] = []
    /// L'élément qui porte les documents : un PDF lu au milieu se retrouve dans « Reprendre » (A1541).
    var element: String? = nil
    /// Le haut de chaque bloc dans la page (`named("lecture")`), par sa ligne de source : la lecture relevée (A1539).
    /// Une classe que rien n'observe : une page de cent blocs ne se redessine pas cent fois à l'ouverture.
    var reperes: ReperesLecture? = nil
    /// Dans l'éditeur par blocs : un seul bloc rendu, qui n'est pas forcément le premier de la page (l'air au-dessus d'un
    /// titre), et la place de ses puces, images et cases pour le glisser (A2044).
    var premierDeLaPage = true
    var releve: ReleveBloc? = nil
    @State private var coches: [Int: Bool] = [:]
    @State private var agrandie: Agrandie?
    @State private var ouvert: DocOuvert?

    private var blocs: [MiniMarkdown.Bloc] { MiniMarkdown.blocs(texte) }

    var body: some View {
        let b = blocs
        let taches = Self.numeros(b)
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(b.enumerated()), id: \.offset) { i, bloc in
                vue(bloc, premier: i == 0 && premierDeLaPage, taches: taches)
                    .id("md-\(bloc.ligne)")   // le sommaire et « Reprendre » y mènent
                    .onGeometryChange(for: CGFloat.self) { $0.frame(in: .named("lecture")).minY } action: { y in
                        reperes?.hauts[bloc.ligne] = y
                    }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .environment(\.openURL, OpenURLAction { url in
            guard url.scheme == "aides-doc" else { return .systemAction }
            let id = url.host() ?? ""
            let page = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.first { $0.name == "p" }?.value.flatMap { Int($0) }
            ouvert = DocOuvert(id: id, nom: documents.first { $0.id == id }?.nom ?? "Document", page: page, element: element)
            return .handled
        })
        .agrandissement($agrandie)
        .pleinEcranPDF(item: $ouvert)
        .onChange(of: texte) { coches = [:] }   // le texte a changé : les coches repartent de l'état écrit
    }

    // MARK: Blocs

    @ViewBuilder private func vue(_ b: MiniMarkdown.Bloc, premier: Bool, taches: [String: Int]) -> some View {
        switch b {
        case .titre(let n, let t, _):
            titre(n, t, premier: premier)
        case .paragraphe(let l, _):
            Text(Self.attribue(l.joined(separator: "\n")))
                .lineSpacing(5).fixedSize(horizontal: false, vertical: true).textSelection(.enabled)
                .padding(.bottom, 10)
        case .liste(let l):
            liste(l, chemin: "\(l.ln ?? 0)", taches: taches).padding(.bottom, 12)
        case .citation(let k, let l, _):
            encadre(k, l).padding(.top, 4).padding(.bottom, 14)
        case .code(let l, _):
            ScrollView(.horizontal) {
                Text(l.joined(separator: "\n")).font(.mono(Mesure.tBody, .semibold)).foregroundStyle(Color.Contrat.ink)
                    .textSelection(.enabled).padding(Mesure.cardPad)
            }
            .carte()
            .padding(.bottom, 10)
        case .filet:
            Rectangle().fill(Color.Contrat.line).frame(height: 1).padding(.vertical, 12)
        case .media(let m):
            media(m, dansListe: false).padding(.bottom, 10)
        case .tableau(let t):
            tableau(t).padding(.bottom, 12)
        }
    }

    /// Trois crans (A723, A828) : l'air au-dessus fait la section, plus de filet (le langage d'iOS, A2043).
    private func titre(_ n: Int, _ t: String, premier: Bool) -> some View {
        Text(Self.attribue(t, taille: n == 1 ? 24 : n == 2 ? Mesure.tStep : Mesure.tItem, graisse: n == 3 ? .semibold : .bold))
            .fixedSize(horizontal: false, vertical: true)
            .padding(.top, premier ? 0 : n == 1 ? 30 : n == 2 ? 24 : 14)
            .padding(.bottom, n == 3 ? 4 : 8)
            .accessibilityAddTraits(.isHeader)
    }

    /// Le sommaire : les titres `#` et `##`, leur ligne pour y aller.
    static func sommaire(_ texte: String) -> [(niveau: Int, texte: String, ln: Int)] {
        MiniMarkdown.blocs(texte).compactMap { b in
            if case .titre(let n, let t, let ln) = b, n <= 2 { return (n, MiniMarkdown.brut(MiniMarkdown.enLigne(t)), ln) }
            return nil
        }
    }

    // MARK: Listes

    /// Le rang de chaque puce dans l'ordre du texte, toutes profondeurs (`mdListNth`) ; seulement pour le glisser.
    private var puces: [String: Int] {
        guard releve != nil else { return [:] }
        var n = 0, o: [String: Int] = [:]
        func marche(_ l: MiniMarkdown.Liste, _ chemin: String) {
            for (i, it) in l.items.enumerated() {
                let c = chemin + "/\(i)"
                o[c] = n; n += 1
                if let s = it.sous { marche(s, c) }
            }
        }
        for x in blocs { if case .liste(let l) = x { marche(l, "\(l.ln ?? 0)") } }
        return o
    }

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
        AnyView(VStack(alignment: .leading, spacing: 7) {
            ForEach(Array(l.items.enumerated()), id: \.offset) { i, it in
                let c = chemin + "/\(i)"
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    marqueur(l, i, it, taches[c], chemin)
                    VStack(alignment: .leading, spacing: 7) {
                        Text(Self.attribue(it.texte, barre: it.tache == true && coche(taches[c], it)))
                            .lineSpacing(3).fixedSize(horizontal: false, vertical: true).textSelection(.enabled)
                        ForEach(Array(it.medias.enumerated()), id: \.offset) { _, m in
                            media(m, dansListe: true).relever(releve) { $0.medias[.puce(ligne: m.ln)] = $1 }
                        }
                        if let s = it.sous { liste(s, chemin: c, taches: taches) }
                    }
                }
                .relever(releve) { r, cadre in
                    if let k = puces[c] { r.puces[k] = .init(k: k, rect: cadre, derniere: i == l.items.count - 1) }
                }
            }
        })
    }

    private func coche(_ n: Int?, _ it: MiniMarkdown.Item) -> Bool { n.flatMap { coches[$0] } ?? (it.tache ?? false) }

    @ViewBuilder private func marqueur(_ l: MiniMarkdown.Liste, _ i: Int, _ it: MiniMarkdown.Item, _ n: Int?, _ chemin: String) -> some View {
        if it.tache != nil, let n {
            let on = coche(n, it)
            Button { coches[n] = !on } label: {
                Image(systemName: on ? "checkmark.circle.fill" : "circle").font(.system(size: 22, weight: .regular))
                    .foregroundStyle(on ? Color.Contrat.ok : Color.Contrat.ctlLine)
                    .frame(width: 28, height: 28)
                    .contentShape(Rectangle().inset(by: -8))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(on ? "Cochée" : "Non cochée")
            .accessibilityAddTraits(.isToggle)
        } else if l.ordonnee {
            Text("\((l.debut ?? 1) + i).").font(.ui(Mesure.tItem, .bold, relativeTo: .body)).foregroundStyle(Color.Contrat.ink2)
                .monospacedDigit().frame(minWidth: 22, alignment: .trailing)
        } else {
            // La puce suit la hauteur du texte ; creuse dans une sous-liste, pour lire le niveau sans compter les retraits.
            Text(chemin.contains("/") ? "◦" : "•").font(.ui(Mesure.tItem, .bold, relativeTo: .body)).foregroundStyle(Color.Contrat.ink3).frame(minWidth: 14)
        }
    }

    // MARK: Encadrés

    /// Une carte teintée, son glyphe et son mot (règle 8) ; une citation sans registre reste en carte blanche.
    private func encadre(_ k: String, _ lignes: [String]) -> some View {
        let (fond, encre, glyphe): (Color, Color, String) = switch k {
        case "crit": (Color.Contrat.critSoft, Color.Contrat.crit, "exclamationmark.triangle.fill")
        case "vig": (Color.Contrat.warnSoft, Color.Contrat.warn, "exclamationmark.triangle")
        case "info": (Color.Contrat.primarySoft, Color.Contrat.act, "info.circle")
        case "ok": (Color.Contrat.okSoft, Color.Contrat.ok, "checkmark")
        default: (Color.Contrat.work, Color.Contrat.ink2, "")
        }
        return VStack(alignment: .leading, spacing: 5) {
            if let lbl = MiniMarkdown.libellesRegistre[k] {
                Label(lbl, systemImage: glyphe).font(.ui(Mesure.tBody, .bold)).foregroundStyle(encre)
            }
            let couleur = k.isEmpty ? Color.Contrat.ink2 : Color.Contrat.ink
            if let b = MiniMarkdown.corpsListe(lignes) { corpsSerre(b, taille: Mesure.tItem, graisse: .regular, couleur: couleur) }
            else {
                Text(Self.attribue(lignes.joined(separator: "\n"), couleur: couleur))
                    .lineSpacing(4).fixedSize(horizontal: false, vertical: true).textSelection(.enabled)
            }
        }
        .padding(Mesure.cardPad)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(fond, in: .rect(cornerRadius: Mesure.r3))
        .accessibilityElement(children: .combine)
    }

    /// `qBody` (A726, A788) : paragraphes et listes serrés — ni marge haute ni basse, 4 entre un libellé et sa liste.
    private func corpsSerre(_ b: [MiniMarkdown.Bloc], taille: CGFloat, graisse: Font.Weight, couleur: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(Array(b.enumerated()), id: \.offset) { _, x in
                switch x {
                case .paragraphe(let l, _):
                    Text(Self.attribue(l.joined(separator: "\n"), taille: taille, graisse: graisse, couleur: couleur))
                        .lineSpacing(3).fixedSize(horizontal: false, vertical: true).textSelection(.enabled)
                case .liste(let l): listeSerree(l, taille: taille, graisse: graisse, couleur: couleur)
                default: EmptyView()
                }
            }
        }
    }

    private func listeSerree(_ l: MiniMarkdown.Liste, taille: CGFloat, graisse: Font.Weight, couleur: Color) -> AnyView {
        AnyView(VStack(alignment: .leading, spacing: 2) {
            ForEach(Array(l.items.enumerated()), id: \.offset) { i, it in
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(l.ordonnee ? "\((l.debut ?? 1) + i)." : "•").font(.ui(taille, .bold, relativeTo: .body))
                        .foregroundStyle(Color.Contrat.ink2).monospacedDigit().frame(minWidth: l.ordonnee ? 18 : 10, alignment: .trailing)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(Self.attribue(it.texte, taille: taille, graisse: graisse, couleur: couleur))
                            .lineSpacing(3).fixedSize(horizontal: false, vertical: true).textSelection(.enabled)
                        if let sl = it.sous { listeSerree(sl, taille: taille, graisse: graisse, couleur: couleur) }
                    }
                }
            }
        })
    }

    // MARK: Médias

    @ViewBuilder private func media(_ m: MiniMarkdown.Media, dansListe: Bool) -> some View {
        let part = m.largeur > 0 ? CGFloat(m.largeur) / 100 : (dansListe ? 1 : CGFloat(echelle(m)) / 100)
        let align: Alignment = m.alignement == "center" ? .center : m.alignement == "right" ? .trailing : .leading
        // U15 : la place suit la largeur réelle (la hauteur réservée pour 700 pt laissait 270 pt de vide au téléphone) ;
        // l'image garde sa proportion et plafonne à 520 pt (A727), la légende passe à la ligne.
        CadreMedia(part: part, align: align) { figure(m) }
    }

    private func echelle(_ m: MiniMarkdown.Media) -> Int {
        m.video ? (videos.first { $0.id == m.id }?.echelle ?? 100) : (images.first { $0.id == m.id }?.echelle ?? 100)
    }
    /// La proportion connue d'un média (anti-saut : la place est réservée avant que l'image arrive).
    private func proportion(_ m: MiniMarkdown.Media) -> CGFloat {
        let (w, h): (Int, Int) = m.video ? (videos.first { $0.id == m.id }.map { ($0.l ?? 16, $0.h ?? 9) } ?? (16, 9))
                                        : (images.first { $0.id == m.id }.map { ($0.l, $0.h) } ?? (4, 3))
        return w > 0 && h > 0 ? CGFloat(w) / CGFloat(h) : 4 / 3
    }

    @ViewBuilder private func figure(_ m: MiniMarkdown.Media) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Group {
            if m.video {
                if let v = videos.first(where: { $0.id == m.id }) { LecteurVideo(video: v) } else { Receptacle(mots: "△ Vidéo absente") }
            } else if let im = images.first(where: { $0.id == m.id }) {
                Button { agrandie = Agrandie(donnees: im.donnees, legende: m.legende.isEmpty ? im.legende : m.legende) } label: {
                    VueImage(donnees: im.donnees, l: im.l, h: im.h).clipShape(.rect(cornerRadius: 14))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(m.legende.isEmpty ? "Image" : m.legende).accessibilityHint("Agrandir")
            } else {
                Receptacle(mots: "△ Pas sur cet appareil")
            }
            }
            .aspectRatio(proportion(m), contentMode: .fit)
            .frame(maxHeight: 520)
            if !m.legende.isEmpty {
                Text(m.legende).font(.ui(Mesure.tCap, .medium, relativeTo: .caption)).foregroundStyle(Color.Contrat.ink2)
                    .fixedSize(horizontal: false, vertical: true)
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
                    GridRow { ForEach(0..<n, id: \.self) { c in cellule(t.tete[c], t, 0, c, entete: true, largeur: largeur(parts, total, c)) } }
                    Rectangle().fill(Color.Contrat.lineStrong).frame(height: 1).gridCellUnsizedAxes(.horizontal)
                }
                ForEach(Array(t.rangees.enumerated()), id: \.offset) { i, r in
                    GridRow { ForEach(0..<n, id: \.self) { c in cellule(c < r.count ? r[c] : "", t, i + (tete ? 1 : 0), c, entete: false, largeur: largeur(parts, total, c)) } }
                    if i < t.rangees.count - 1 { Rectangle().fill(Color.Contrat.line).frame(height: 1).gridCellUnsizedAxes(.horizontal) }
                }
            }
            .frame(minWidth: 440, alignment: .leading)
        }
        .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
        .carte().clipShape(.rect(cornerRadius: Mesure.r3))
    }

    private func largeur(_ parts: [Int]?, _ total: CGFloat, _ c: Int) -> CGFloat? {
        guard let parts, total > 0 else { return nil }
        return max(64, 680 * CGFloat(parts[c]) / total)
    }

    private static let caseImage = try! NSRegularExpression(pattern: #"^\s*!\[([^\]]{0,300})\]\((img|vid):([A-Za-z0-9_-]{1,64})\)(\{[^}]*\})?\s*$"#)

    @ViewBuilder private func cellule(_ s: String, _ t: MiniMarkdown.Tableau, _ r: Int, _ c: Int, entete: Bool, largeur: CGFloat?) -> some View {
        // A609 : une 1ʳᵉ case entièrement en gras = un en-tête de rangée ; `<br>` = retour à la ligne.
        let segs = s.components(separatedBy: "<br>")
        let al = t.alignements.indices.contains(c) ? t.alignements[c] : ""
        VStack(alignment: al == "c" ? .center : al == "r" ? .trailing : .leading, spacing: 4) {
            let M = Self.morceaux(segs)
            ForEach(Array(M.enumerated()), id: \.offset) { j, m in
                if case .liste(let b) = m { corpsSerre(b, taille: Mesure.tBody, graisse: entete ? .semibold : .regular, couleur: entete ? Color.Contrat.ink2 : Color.Contrat.ink) }
                else if case .seg(let seg) = m, let x = Self.caseImage.firstMatch(in: seg, range: NSRange(location: 0, length: (seg as NSString).length)),
                   let id = Range(x.range(at: 3), in: seg).map({ String(seg[$0]) }) {
                    let video = Range(x.range(at: 2), in: seg).map { seg[$0] == "vid" } ?? false
                    figure(MiniMarkdown.Media(legende: Range(x.range(at: 1), in: seg).map { String(seg[$0]) } ?? "", id: id, ln: 0, video: video, largeur: 0, alignement: ""))
                        .frame(maxWidth: 200)
                        .relever(releve) { $0.medias[.cellule(r: r, c: c, i: Self.rangMedia(M, j))] = $1 }
                } else if case .seg(let seg) = m {
                    Text(Self.attribue(seg, taille: Mesure.tBody, graisse: entete ? .semibold : .regular, couleur: entete ? Color.Contrat.ink2 : Color.Contrat.ink))
                        .fixedSize(horizontal: false, vertical: true).textSelection(.enabled)
                }
            }
        }
        .padding(.vertical, 10).padding(.horizontal, 14)
        .frame(width: largeur, alignment: al == "c" ? .center : al == "r" ? .trailing : .leading)
        .frame(minWidth: 64, alignment: .leading)
        .relever(releve) { $0.cases[[r, c]] = $1 }
    }
    /// Le rang d'un média dans sa case.
    private static func rangMedia(_ M: [Morceau], _ j: Int) -> Int {
        M.prefix(j).filter { if case .seg(let s) = $0 { return caseImage.firstMatch(in: s, range: NSRange(location: 0, length: (s as NSString).length)) != nil }; return false }.count
    }

    enum Morceau { case seg(String), liste([MiniMarkdown.Bloc]) }

    /// A788 : les segments de texte d'une case entre deux médias, lus ensemble — une liste s'y rend en liste ; sinon
    /// chaque segment reste une ligne.
    static func morceaux(_ segs: [String]) -> [Morceau] {
        var out: [Morceau] = [], run: [String] = []
        func vide() {
            if let b = MiniMarkdown.corpsListe(run) { out.append(.liste(b)) } else { out += run.map { .seg($0) } }
            run = []
        }
        for seg in segs {
            if caseImage.firstMatch(in: seg, range: NSRange(location: 0, length: (seg as NSString).length)) != nil { vide(); out.append(.seg(seg)) }
            else { run.append(seg) }
        }
        vide()
        return out
    }

    // MARK: En ligne

    /// L'arbre en ligne du noyau en texte attribué : gras, italique, barré, surligné (achromatique), code, liens.
    static func attribue(_ s: String, taille: CGFloat = Mesure.tItem, graisse: Font.Weight = .regular,
                         couleur: Color = Color.Contrat.ink, barre: Bool = false,
                         fixe: Bool = false) -> AttributedString {
        var out = AttributedString()
        func ajoute(_ n: [MiniMarkdown.EnLigne], g: Font.Weight, it: Bool, ba: Bool, su: Bool, lien: URL?) {
            for e in n {
                switch e {
                case .texte(let t):
                    var a = AttributedString(t)
                    var f = fixe ? Font.uiFixe(taille, g) : Font.ui(taille, g, relativeTo: .body)
                    if it { f = f.italic() }
                    a.font = f
                    a.foregroundColor = lien == nil ? couleur : Color.Contrat.act
                    if ba || barre { a.strikethroughStyle = .single }
                    if su { a.backgroundColor = Color.Contrat.line }
                    if let lien { a.link = lien; a.underlineStyle = .single }
                    out += a
                case .code(let t):
                    var a = AttributedString(t)
                    a.font = fixe ? .uiFixe(taille * 0.92, .semibold).monospaced() : .mono(taille * 0.92, .semibold)
                    a.foregroundColor = couleur
                    a.backgroundColor = Color.Contrat.amb2
                    out += a
                case .gras(let c): ajoute(c, g: .bold, it: it, ba: ba, su: su, lien: lien)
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

extension View {
    /// Relève la place d'une partie de bloc dans la page de l'éditeur ; rien en lecture.
    @ViewBuilder func relever(_ r: ReleveBloc?, _ poser: @escaping (ReleveBloc, CGRect) -> Void) -> some View {
        if let r {
            onGeometryChange(for: CGRect.self) { $0.frame(in: .named("ecrire")) } action: { poser(r, $0) }
        } else { self }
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
                            .padding(.horizontal, 14).frame(minHeight: 44).flottantPWA(Capsule())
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
    /// L'élément qui porte le document ; sans lui (éditeur), la lecture n'est pas retenue.
    var element: String? = nil
    /// Ouvert par la carte « Reprendre » : revenu à la première page, il n'a plus rien à reprendre (`_pvAtt.rep`).
    var reprise = false
}

extension MiniMarkdown.Bloc {
    /// La ligne de source du bloc.
    var ligne: Int {
        switch self {
        case .titre(_, _, let ln), .paragraphe(_, let ln), .citation(_, _, let ln), .code(_, let ln), .filet(let ln): ln
        case .liste(let l): l.ln ?? 0
        case .media(let m): m.ln
        case .tableau(let t): t.ln
        }
    }
}

/// Un document PDF du protocole, ouvert à sa page (PDFKit) ; absent de l'appareil, il le dit. « Annoter » (lot natif
/// 6 bis, A2011) : le calque de la PWA, jamais pendant une session (A1491) ; « Enregistrer une copie » avec ou sans les
/// annotations (A1490).
struct VisionneusePDF: View {
    let doc: DocOuvert
    @Environment(Bibliotheque.self) private var bib
    @Environment(Compte.self) private var compte
    @Environment(Synchronisation.self) private var synchro
    @Environment(\.dismiss) private var fermer
    @State private var envoyes = 0
    @State private var cherche = ""
    @FocusState private var chercheAuClavier: Bool
    @State private var listeOuverte = false
    @State private var allerA: SautPDF?
    /// La n-ième occurrence montrée (‹ ›), remise à la première quand le terme change (U14).
    @State private var rang = 0
    @State private var charge: (pdf: PDFDocument, donnees: Data)?
    @State private var annot: AnnotateurPDF?
    @State private var lien = LienPDF()
    @State private var copie: FichierPDF?
    /// Ouvert par la carte, ou repris depuis la proposition : revenir en haut retire la lecture (`_pvAtt.rep`).
    @State private var repris = false
    @State private var proposee: LectureAReprendre?
    @Environment(\.scenePhase) private var phase

    var body: some View {
        NavigationStack {
            Group {
                if let charge, let annot {
                    VuePDF(pdf: charge.pdf, page: doc.page, cherche: cherche, rang: rang, allerA: allerA, annot: annot, lien: lien)
                        .ignoresSafeArea(edges: .bottom)
                        .safeAreaInset(edge: .bottom, spacing: 0) {
                            VStack(spacing: 0) {
                                if let n = lien.trouves { barreRecherche(n) }
                                if lien.texteChoisi { barreTexte(annot) }
                                if annot.actif {
                                    BarreAnnotations(annot: annot, pageDe: { x in charge.pdf.page(at: x.p)?.bounds(for: .mediaBox) },
                                                     aller: { allerA = SautPDF(page: $0.p) })
                                }
                            }
                        }
                        .toolbar { outils(charge.pdf, annot) }
                        .sheet(isPresented: $listeOuverte) {
                            ListeAnnotations(annot: annot, aller: { allerA = SautPDF(page: $0.p) },
                                             pageDe: { x in charge.pdf.page(at: x.p)?.bounds(for: .mediaBox) })
                        }
                        // Par l'élément, et le brouillon vidé à la fermeture réelle (essai iPhone : vidé par `onDisappear`
                        // dès l'ouverture, la note neuve s'ouvrait en « Répondre… »).
                        .sheet(item: Binding(get: { annot.noteOuverte.map(IdNote.init) }, set: { if $0 == nil { annot.fermerNote() } }),
                               onDismiss: { annot.fermerNote() }) { n in
                            FeuilleNote(annot: annot, id: n.id)
                        }
                        .sheet(isPresented: Binding(get: { annot.aEcrire != nil }, set: { if !$0 { annot.aEcrire = nil } })) {
                            if let e = annot.aEcrire { FeuilleTexteAnnotation(annot: annot, page: e.page, point: e.point, ancienne: e.ancienne) }
                        }
                        .overlay(alignment: .top) {
                            if let e = proposee {
                                Button {
                                    proposee = nil; repris = true; allerA = SautPDF(page: e.p - 1)
                                } label: {
                                    Label("Reprendre " + EtatReprendre.ou(e), systemImage: "arrow.down")
                                        .font(.ui(Mesure.tBody, .semibold)).padding(.horizontal, 14).frame(minHeight: 44)
                                        .flottantPWA(Capsule())
                                }
                                .buttonStyle(.plain).foregroundStyle(Color.Contrat.act).padding(.top, 8)
                            }
                        }
                        .overlay(alignment: .top) {
                            if let a = annot.annonce {
                                Text(a).font(.ui(Mesure.tMeta, .medium)).padding(.horizontal, 14).padding(.vertical, 8)
                                    .flottantPWA(Capsule()).padding(.top, 8)
                                    .task(id: a) { try? await Task.sleep(for: .seconds(3)); if annot.annonce == a { annot.annonce = nil } }
                            }
                        }
                } else if bib.documentPresent(doc.id) {
                    ProgressView()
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
            .searchFocused($chercheAuClavier)
            // La touche de « Rechercher » (⌘F au Mac, ⇧⌘F à l'iPhone et à l'iPad) met le champ au clavier : les menus sont
            // grisés sous le lecteur, qui couvre la fenêtre (`couvert`), donc ce raccourci est le sien. Un bouton invisible.
            .background {
                Button("Chercher dans le document") { chercheAuClavier = true }
                    .keyboardShortcut("f", modifiers: CommandesApp.toucheChercher)
                    .opacity(0).frame(width: 0, height: 0).accessibilityHidden(true)
            }
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Terminé") { fermer() } } }
            .fileExporter(isPresented: Binding(get: { copie != nil }, set: { if !$0 { copie = nil } }),
                          document: copie, contentType: .pdf, defaultFilename: copie?.nom) { _ in }
        }
        .task(id: doc.id) {
            guard charge == nil, let d = bib.document(doc.id), let pdf = PDFDocument(data: d) else { return }
            charge = (pdf, d)
            annot = AnnotateurPDF(attId: doc.id, empreinte: pdf.empreinteAnnotations(d), bib: bib, moi: compte.session?.utilisateur)
            repris = doc.reprise
            // Ouvert à son début alors qu'une page attend : la même proposition que pour un protocole (`reprPdfLigne`).
            if !doc.reprise, doc.page == nil, doc.element != nil { proposee = bib.lectureAReprendre(.pdf, doc.id) }
        }
        .onChange(of: cherche) { _, _ in rang = 0 }
        .onDisappear { relever(); envoyerCeQuiAttend() }
        .onChange(of: phase) { _, p in if p != .active { relever(); envoyerCeQuiAttend() } }
        // A1504 : relevé à l'ouverture puis toutes les 45 s, app au premier plan seulement.
        .task(id: phase == .active && annot != nil ? doc.id : nil) {
            guard phase == .active, annot != nil else { return }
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
        .frame(minWidth: 640, minHeight: 720)
        #endif
    }

    /// `annReleve` : ce document seul ; ce qui arrive d'un autre compte se dit en une ligne (jamais pendant un soin).
    private func releverAnnotations(envoyer: Bool) async {
        guard compte.session != nil, let annot else { return }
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
    /// lecture reprise est retirée) ; ouvert à une page par un lien et refermé sans l'avoir quittée, il a été consulté, pas lu.
    private func relever() {
        guard let el = doc.element, !bib.reprendreTait, let i = lien.page, lien.pages > 0 else { return }
        let n = lien.pages
        if i == n - 1 { bib.reprendreRetirer(.pdf, doc.id) }
        else if i == 0 { if repris { bib.reprendreRetirer(.pdf, doc.id) } }
        else if repris || i + 1 != doc.page { bib.reprendrePoser(LectureAReprendre(pdf: doc.id, page: i + 1, pages: n, element: el)) }
    }

    /// Pendant une session, on lit le document et ses annotations, on n'annote pas (A1491).
    private var enSession: Bool { !bib.sessions.isEmpty }

    @ToolbarContentBuilder private func outils(_ pdf: PDFDocument, _ annot: AnnotateurPDF) -> some ToolbarContent {
        ToolbarItemGroup(placement: .primaryAction) {
            let som = Self.sommaire(pdf)
            if !som.isEmpty {
                Menu("Sommaire", systemImage: "list.bullet.indent") {
                    ForEach(Array(som.enumerated()), id: \.offset) { _, e in
                        Button(String(repeating: "    ", count: e.niveau) + e.titre) { allerA = SautPDF(page: e.page) }
                    }
                }
            }
            if !enSession {
                Button(annot.actif ? "Terminer d’annoter" : "Annoter", systemImage: annot.actif ? "pencil.tip.crop.circle.fill" : "pencil.tip.crop.circle") {
                    annot.actif.toggle()
                }
            }
            // La liste dans la barre du document, en lecture aussi, avec son compte, dès qu'il y a une annotation
            // (`#pdfLstB`, `annLstSync`) — elle ne part plus avec « Terminer d’annoter ».
            let n = annot.liste(.tout).count
            if n > 0 {
                Button { listeOuverte = true } label: {
                    HStack(spacing: 4) { Image(systemName: "list.bullet.rectangle"); Text("\(n)").monospacedDigit() }
                }
                .accessibilityLabel("Liste des annotations").accessibilityValue("\(n)")
            }
            Menu("Enregistrer une copie", systemImage: "square.and.arrow.up") {
                Button("Sans les annotations") { copie = FichierPDF(donnees: charge?.donnees ?? Data(), nom: doc.nom) }
                Button("Avec les annotations") {
                    copie = DessinAnnotation.pdfAvecAnnotations(pdf, annot.vues).map { FichierPDF(donnees: $0, nom: doc.nom + " (annoté)") }
                    if copie == nil { annot.annonce = "△ La copie annotée n’a pas pu être écrite." }
                }
                .disabled(annot.vues.isEmpty)
            }
        }
    }

    /// Le compte de la recherche et le passage d'une occurrence à l'autre (`#pdfHlCount`, `#pdfHlPrev`) : une recherche
    /// sans résultat le dit, au lieu de laisser l'écran muet (U14).
    @ViewBuilder private func barreRecherche(_ n: Int) -> some View {
        HStack(spacing: 8) {
            if n == 0 {
                Text("Aucun résultat").foregroundStyle(Color.Contrat.ink2)
            } else {
                Text(n == 1 ? "1 occurrence" : "\(rang % n + 1) sur \(n) occurrences").monospacedDigit()
            }
            Spacer(minLength: 0)
            if n > 1 {
                Button { rang = (rang + n - 1) % n } label: { Image(systemName: "chevron.left").frame(minWidth: 44, minHeight: 40) }
                    .accessibilityLabel("Occurrence précédente")
                Button { rang = (rang + 1) % n } label: { Image(systemName: "chevron.right").frame(minWidth: 44, minHeight: 40) }
                    .accessibilityLabel("Occurrence suivante")
            }
        }
        .font(.ui(Mesure.tBody, .semibold))
        .padding(.horizontal)
        .background(Color.Contrat.work)
        .overlay(alignment: .top) { Rectangle().fill(Color.Contrat.line).frame(height: 1) }
    }

    /// Le texte sélectionné dans le document : le surligner, le souligner, le barrer (A1500).
    private func barreTexte(_ annot: AnnotateurPDF) -> some View {
        HStack(spacing: 16) {
            Button("Surligner") { marquer("hl", annot) }
            Button("Souligner") { marquer("ul", annot) }
            Button("Barrer") { marquer("st", annot) }
        }
        .buttonStyle(.pwaContour).controlSize(.small)
        .padding(8)
        .frame(maxWidth: .infinity)
        .background(Color.Contrat.work)
        .overlay(alignment: .top) { Rectangle().fill(Color.Contrat.line).frame(height: 1) }
        .disabled(enSession)
    }
    private func marquer(_ t: String, _ annot: AnnotateurPDF) {
        guard let v = lien.vue, let sel = v.currentSelection, let d = v.document else { return }
        var lignes: [(page: Int, rect: CGRect)] = []
        for l in sel.selectionsByLine() { for p in l.pages { lignes.append((d.index(for: p), l.bounds(for: p))) } }
        annot.marquer(t, lignes: lignes, passage: sel.string ?? "")
        v.clearSelection()
        lien.texteChoisi = false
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

/// Ce que la visionneuse sait de la vue PDFKit : elle-même, et s'il y a du texte sélectionné.
@MainActor @Observable final class LienPDF {
    @ObservationIgnored weak var vue: PDFView?
    var texteChoisi = false
    /// La page à l'écran (0 pour la première) et le nombre de pages, suivis au défilement : relevés au départ (A1541).
    @ObservationIgnored var page: Int?
    @ObservationIgnored var pages = 0
    /// Le nombre d'occurrences de la recherche en cours ; nil sans recherche (U14).
    var trouves: Int?
}

/// Un saut demandé (sommaire, annotation, reprise) : chaque demande est neuve, même vers la même page (U13 — avec un
/// simple numéro, retoucher la même entrée après avoir défilé ne faisait rien).
struct SautPDF: Equatable {
    let page: Int
    let id = UUID()
}

struct IdNote: Identifiable { let id: String }

extension View {
    /// Le document en plein écran sur iPhone et iPad, comme la PWA (essai iPhone : en feuille, le geste qui la ferme
    /// prenait le doigt — un trait arrêté à 30 points sur 160, la feuille qui glissait). Sa fermeture : « Terminé ».
    @ViewBuilder func pleinEcranPDF(item: Binding<DocOuvert?>) -> some View {
        #if os(iOS)
        fullScreenCover(item: item) { d in VisionneusePDF(doc: d).couvreLaFenetre() }
        #else
        sheet(item: item) { d in VisionneusePDF(doc: d).couvreLaFenetre() }
        #endif
    }
}

struct FichierPDF: FileDocument {
    static let readableContentTypes: [UTType] = [.pdf]
    var donnees: Data
    var nom: String
    init(donnees: Data, nom: String) { self.donnees = donnees; self.nom = nom }
    init(configuration: ReadConfiguration) throws { donnees = configuration.file.regularFileContents ?? Data(); nom = "document" }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: donnees) }
}

#if canImport(UIKit)
struct VuePDF: UIViewRepresentable {
    let pdf: PDFDocument
    let page: Int?
    let cherche: String
    var rang = 0
    let allerA: SautPDF?
    var annot: AnnotateurPDF? = nil
    var lien: LienPDF? = nil
    func makeUIView(context: Context) -> PDFView { let v = PDFView(); regler(v, context.coordinator); return v }
    func updateUIView(_ v: PDFView, context: Context) {
        surligner(v, cherche, context.coordinator); aller(v, context.coordinator)
        // Un outil qui dessine prend un doigt ; deux doigts défilent et zooment (A1489).
        let deux = annot?.actif == true && annot?.outil.dessine == true
        for g in Self.defileurs(v) { g.panGestureRecognizer.minimumNumberOfTouches = deux ? 2 : 1 }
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
    func makeNSView(context: Context) -> PDFView { let v = PDFView(); regler(v, context.coordinator); return v }
    func updateNSView(_ v: PDFView, context: Context) { surligner(v, cherche, context.coordinator); aller(v, context.coordinator) }
    func makeCoordinator() -> Suivi { Suivi() }
}
#endif

extension VuePDF {
    func regler(_ v: PDFView, _ s: Suivi) {
        if let annot {   // le fournisseur des calques, posé AVANT le document
            s.calques.annot = annot
            v.pageOverlayViewProvider = s.calques
        }
        v.document = pdf
        v.autoScales = true
        v.displayMode = .singlePageContinuous
        if let page, page >= 1, let p = pdf.page(at: min(page, pdf.pageCount) - 1) { v.go(to: p) }
        if let lien {
            lien.vue = v
            s.lien = lien
            NotificationCenter.default.addObserver(s, selector: #selector(Suivi.selection(_:)), name: .PDFViewSelectionChanged, object: v)
            NotificationCenter.default.addObserver(s, selector: #selector(Suivi.pageChangee(_:)), name: .PDFViewPageChanged, object: v)
        }
    }
    /// Le sommaire mène à sa page une fois par choix ; on défile ensuite librement.
    @MainActor final class Suivi: NSObject {
        var fait: UUID?
        /// Le terme déjà cherché (tel que tapé : « arret » trouve « arrêt », les deux chaînes ne sont jamais égales) et
        /// ses occurrences ; la recherche n'est refaite que si le terme change (U14).
        var terme: String?
        var trouves: [PDFSelection] = []
        var montre: Int?
        let calques = FournisseurCalques()
        weak var lien: LienPDF?
        @objc func selection(_ n: Notification) {
            let t = (n.object as? PDFView)?.currentSelection?.string?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            lien?.texteChoisi = !t.isEmpty
        }
        @objc func pageChangee(_ n: Notification) {
            guard let v = n.object as? PDFView, let d = v.document, let p = v.currentPage else { return }
            lien?.page = d.index(for: p); lien?.pages = d.pageCount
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
            if s.terme != nil { s.terme = nil; s.trouves = []; s.montre = nil; v.highlightedSelections = nil; publier(nil) }
            return
        }
        if s.terme != t {
            s.terme = t
            s.trouves = pdf.findString(t, withOptions: [.caseInsensitive, .diacriticInsensitive])
            s.montre = nil
            v.highlightedSelections = s.trouves
            publier(s.trouves.count)
        }
        guard !s.trouves.isEmpty else { return }
        let i = rang % s.trouves.count
        guard i != s.montre else { return }
        s.montre = i
        v.go(to: s.trouves[i])   // sans la sélectionner : la barre « texte choisi » ne doit pas s'ouvrir
    }
    /// Hors de la mise à jour de la vue : SwiftUI n'admet pas qu'un état change pendant qu'il dessine.
    private func publier(_ n: Int?) {
        guard let lien else { return }
        Task { @MainActor in if lien.trouves != n { lien.trouves = n } }
    }
}


/// Le cadre d'un média : sa largeur est une part de la place réelle (mesurée), jamais d'une largeur supposée ; la
/// hauteur suit la proportion du média (U15).
struct CadreMedia<Contenu: View>: View {
    let part: CGFloat
    let align: Alignment
    @ViewBuilder let contenu: Contenu
    @State private var largeur: CGFloat = 0

    var body: some View {
        contenu
            .frame(width: largeur > 0 ? max(80, largeur * part) : nil)
            .frame(maxWidth: .infinity, alignment: align)
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { largeur = $0 }
    }
}
