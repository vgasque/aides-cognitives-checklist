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
    /// La ligne du dernier bloc commencé à cette hauteur.
    func ligne(_ y: CGFloat) -> Int? { hauts.filter { $0.value <= y }.max { ($0.value, $0.key) < ($1.value, $1.key) }?.key }
    let pose = Pose()

    /// LE TEXTE SE POSE PAR TRANCHES : de quoi remplir l'écran à l'ouverture, la suite pendant qu'on lit (A2136). Ce qui est posé le
    /// reste : une page qui ne gardait que les blocs proches de l'écran changeait de hauteur en défilant, et saccadait.
    @Observable @MainActor final class Pose {
        static let pas = 6
        fileprivate(set) var n = 2
        func suite(_ total: Int) async {
            guard n < total else { return }
            try? await Task.sleep(for: .milliseconds(400))   // la page finit d'arriver
            while n < total, !Task.isCancelled { n += 1; try? await Task.sleep(for: .milliseconds(32)) }
        }
        /// Tout le texte est posé : avant, le bas de la page n'est pas la fin du texte.
        func entiere(_ texte: String) -> Bool { n * Self.pas >= BlocsLus.de(texte).rangs.count }
        /// Jusqu'à cette ligne comprise ; vrai s'il a fallu en poser.
        func jusqua(_ ligne: Int, _ texte: String) -> Bool {
            let k = (BlocsLus.de(texte).rangs.lastIndex { $0.bloc.ligne <= ligne } ?? 0) / Self.pas + 2
            guard n < k else { return false }
            n = k; return true
        }
    }
}

/// Les derniers textes découpés en blocs : la page lisait tout le texte deux fois à chaque changement de section (A2136).
@MainActor enum BlocsLus {
    struct Rang: Identifiable { let id: String; let i: Int; let bloc: MiniMarkdown.Bloc }
    struct Lu { let texte: String; let blocs: [MiniMarkdown.Bloc]; let rangs: [Rang]; let taches: [String: Int]; let sommaire: [(niveau: Int, texte: String, ln: Int)] }
    private static var gardes: [Lu] = []
    static func de(_ t: String) -> Lu {
        if let i = gardes.firstIndex(where: { $0.texte == t }) { return gardes[i] }
        let b = MiniMarkdown.blocs(t)
        var vus: Set<Int> = []
        // « md-ligne » : le sommaire et « Reprendre » y mènent.
        let rangs = b.enumerated().map { i, x in Rang(id: "md-\(x.ligne)" + (vus.insert(x.ligne).inserted ? "" : "-\(i)"), i: i, bloc: x) }
        let x = Lu(texte: t, blocs: b, rangs: rangs, taches: TexteRedigeVue.numeros(b), sommaire: TexteRedigeVue.sommaire(de: b))
        gardes.insert(x, at: 0); if gardes.count > 4 { gardes.removeLast() }
        return x
    }
    static func blocs(_ t: String) -> [MiniMarkdown.Bloc] { de(t).blocs }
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
    /// Une tranche du texte ; nil : la page, qui pose ses tranches, ou l'éditeur, qui rend un bloc.
    var tranche: Int? = nil
    @State private var coches: [Int: Bool] = [:]
    @State private var agrandie: Agrandie?
    @Environment(Bibliotheque.self) private var bib: Bibliotheque?
    @State private var ouvert: DocOuvert?

    private var blocs: [MiniMarkdown.Bloc] { BlocsLus.blocs(texte) }

    var body: some View {
        if let reperes, tranche == nil { page(reperes) } else { rendu }
    }

    private func page(_ r: ReperesLecture) -> some View {
        let n = BlocsLus.de(texte).rangs.count, pas = ReperesLecture.Pose.pas, total = (n + pas - 1) / pas, posees = min(total, r.pose.n)
        return VStack(alignment: .leading, spacing: 0) {
            ForEach(0..<posees, id: \.self) { k in
                TexteRedigeVue(texte: texte, images: images, videos: videos, documents: documents, element: element, reperes: r, tranche: k).equatable()
            }
            if posees < total { Color.clear.frame(height: CGFloat(n - posees * pas) * 64) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .task(id: total) { await r.pose.suite(total) }
    }

    private var rendu: some View {
        let lu = BlocsLus.de(texte), pas = ReperesLecture.Pose.pas
        let l = tranche.map { Array(lu.rangs.dropFirst($0 * pas).prefix(pas)) } ?? lu.rangs
        return VStack(alignment: .leading, spacing: 0) { rangs(l, lu.taches) }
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

    private func rangs(_ l: [BlocsLus.Rang], _ taches: [String: Int]) -> some View {
        ForEach(l) { x in
            vue(x.bloc, premier: x.i == 0 && premierDeLaPage, taches: taches)
                .frame(maxWidth: .infinity, alignment: .leading)
                .onGeometryChange(for: CGFloat.self) { $0.frame(in: .named("lecture")).minY } action: { y in
                    reperes?.hauts[x.bloc.ligne] = y
                }
        }
    }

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
        BlocsLus.de(texte).sommaire
    }
    fileprivate static func sommaire(de b: [MiniMarkdown.Bloc]) -> [(niveau: Int, texte: String, ln: Int)] {
        b.compactMap { b in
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
        let P = puces
        return AnyView(VStack(alignment: .leading, spacing: 7) {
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
                    if let k = P[c] { r.puces[k] = .init(k: k, rect: cadre, derniere: i == l.items.count - 1) }
                }
                .ancrerPuce(P[c])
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
                Button { agrandie = Agrandie(donnees: im.donnees, legende: m.legende.isEmpty ? im.legende : m.legende, imageId: im.id, element: element) } label: {
                    VueImage(donnees: im.donnees, l: im.l, h: im.h)
                        .overlay { if element != nil { CalqueImage(id: im.id, lib: bib?.element(element)?.commun.bibliotheque) } }
                        .clipShape(.rect(cornerRadius: 14))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(m.legende.isEmpty ? "Image" : m.legende).accessibilityHint("Agrandir")
            } else {
                Receptacle(attendu: m.id)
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

    /// Un tableau défile en travers quand il dépasse ; plus étroit que la colonne, sa carte prend SA largeur (A2056).
    private struct CarteTableau<C: View>: View {
        @ViewBuilder let contenu: C
        @State private var large: CGFloat = 0
        var body: some View {
            ScrollView(.horizontal) {
                contenu.onGeometryChange(for: CGFloat.self) { $0.size.width } action: { if abs(large - $0) > 0.5 { large = $0 } }
            }
            .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
            .frame(maxWidth: large > 0 ? large : .infinity)
            .carte(rayon: Mesure.r3).clipShape(.rect(cornerRadius: Mesure.r3))
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    @ViewBuilder private func tableau(_ t: MiniMarkdown.Tableau) -> some View {
        let tete = !t.tete.allSatisfy(\.isEmpty)
        let n = t.tete.count
        let parts = t.largeurs.flatMap { $0.count == n ? $0 : nil }
        let total = CGFloat(parts?.reduce(0, +) ?? 0)
        CarteTableau {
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
        }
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
                Receptacle(l: video.l ?? 16, h: video.h ?? 9, mots: "△ Vidéo pas sur cet appareil", attendu: video.id)
            }
        }
        .clipShape(.rect(cornerRadius: Mesure.r2))
        .onDisappear { lecteur?.pause() }
    }

    private func lancer() {
        let ext = video.mime.contains("webm") ? "webm" : video.mime.contains("quicktime") ? "mov" : "mp4"
        guard let url = bib.videoALire(video.id, ext) else { return }
        let p = AVPlayer(url: url)
        lecteur = p
        p.play()
    }
}

/// Une tranche déjà posée n'est pas refaite quand la suivante arrive.
extension TexteRedigeVue: Equatable {
    nonisolated static func == (a: Self, b: Self) -> Bool {
        a.texte == b.texte && a.images == b.images && a.videos == b.videos && a.documents == b.documents && a.element == b.element
            && a.reperes === b.reperes && a.premierDeLaPage == b.premierDeLaPage && a.tranche == b.tranche
    }
}

/// Le cadre d'un média : sa largeur est une part de la place offerte, jamais d'une largeur supposée ; la hauteur suit la proportion
/// du média (U15). Calculée à la pose, sans mesure gardée : la hauteur est juste d'emblée, la page ne saute pas (A2136).
struct CadreMedia: Layout {
    let part: CGFloat
    let align: Alignment
    private func taille(_ p: ProposedViewSize, _ v: Subviews) -> CGSize {
        guard let m = v.first else { return .zero }
        guard let l = p.width, l.isFinite else { return m.sizeThatFits(.unspecified) }
        return m.sizeThatFits(.init(width: min(l, max(80, l * part)), height: nil))
    }
    func sizeThatFits(proposal p: ProposedViewSize, subviews v: Subviews, cache: inout ()) -> CGSize {
        let t = taille(p, v)
        return CGSize(width: p.width.flatMap { $0.isFinite ? $0 : nil } ?? t.width, height: t.height)
    }
    func placeSubviews(in b: CGRect, proposal p: ProposedViewSize, subviews v: Subviews, cache: inout ()) {
        let t = taille(.init(width: b.width, height: nil), v)
        let x = align == .center ? b.midX - t.width / 2 : align == .trailing ? b.maxX - t.width : b.minX
        v.first?.place(at: CGPoint(x: x, y: b.minY), proposal: .init(t))
    }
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
