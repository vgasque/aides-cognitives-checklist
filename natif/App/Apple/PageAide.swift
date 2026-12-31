import SwiftUI
import AidesBibliotheque
import AidesModele
import AidesMoteur

/// LA PAGE (A344, A391, A395, A2042) : l'aide entière sur une feuille A4, telle qu'on l'imprime et telle qu'on la
/// parcourt au doigt. Le cartouche, ce qu'il faut savoir avant, l'algorithme avec ses branches côte à côte et ses
/// boucles tracées, puis ce qu'on garde sous la main. En session, elle dit où l'on est ; elle ne coche rien.
struct PageAide: View {
    let aide: Aide
    let plan: Plan
    var session: Session? = nil
    var toucher: (String) -> Void = { _ in }
    @Environment(Bibliotheque.self) private var bibliotheque
    @State private var planche = Planche()

    private var categorie: String { bibliotheque.categorie(aide.commun.categorie)?.nom ?? "" }
    private func regler(_ ici: String?) {
        planche.depart = ici
        planche.toucher = session == nil ? nil : toucher
    }
    /// Ce dont dépend le dessin de la page.
    private struct Signature: Hashable { let aide: Aide; let bloc: String?; let passages: Int; let coches: Set<String> }

    var body: some View {
        let ici = session?.passageCourant?.bloc
        // Posé avant que la planche existe : sa première pose en dépend.
        let _ = regler(ici)
        PlancheVue(planche: planche, monBloc: ici,
                   signature: Signature(aide: aide, bloc: ici, passages: session?.chemin.count ?? 0, coches: session?.coches ?? [])) {
            FeuillesAide(aide: aide, plan: plan, categorie: categorie, session: session, planche: planche)
        }
    }
}

/// Partager la vue d'ensemble : la Page en PDF, à imprimer ou à enregistrer.
struct PartagePage: View {
    let aide: Aide
    let plan: Plan
    @Environment(Bibliotheque.self) private var bibliotheque
    @State private var pdf: URL?
    @State private var echec = false

    var body: some View {
        Group {
            if let pdf {
                ShareLink(item: pdf) { Label("Imprimer ou enregistrer…", systemImage: "square.and.arrow.up") }
            } else if echec {
                // U40 : l'échec dit, jamais un sablier sans fin.
                Label("PDF impossible à écrire", systemImage: "exclamationmark.triangle").foregroundStyle(Color.Contrat.warn)
            } else {
                ProgressView()
            }
        }
        // Le PDF s'écrit après l'arrivée de la feuille : il ne retarde pas ce qu'on regarde.
        .task(id: aide) {
            try? await Task.sleep(for: .milliseconds(600))
            guard !Task.isCancelled else { return }
            pdf = PDFPapier.ecrirePage(aide, plan: plan, categorie: bibliotheque.categorie(aide.commun.categorie)?.nom ?? "")
            echec = pdf == nil
        }
    }
}

// MARK: - L'arbre

/// Le plan (`Plan`, une suite d'entrées) relu en arbre, et les liens que la page trace.
struct ArbrePage {
    indirect enum Noeud {
        case bloc(String, renvoi: Renvoi?)
        case fourche(decision: String, branches: [Branche])
    }
    struct Renvoi: Hashable { let vers: String; let retour: Bool }
    struct Branche { let option: Int; let libelle: String; let corps: [Noeud]; let premier: String }
    enum Trait: Hashable {
        case suite(de: String, vers: String)
        case retour(de: String, vers: String, pastille: Bool)
        case fourche(decision: String, etroites: [String], larges: [String], bord: CGFloat)
        /// La fin d'une branche rejoint le tronc.
        case rejoint(de: String, vers: String)
    }

    private(set) var noeuds: [Noeud] = []
    private(set) var traits: [Trait] = []
    let aide: Aide

    init(_ plan: Plan, aide: Aide) {
        self.aide = aide
        var i = 0
        noeuds = Self.lire(plan.entrees, &i)
        tracer(noeuds, niveau: 0)
        // Une réponse qui remonte n'a pas de branche : son retour part de la question.
        for case let .lien(vers, depuis?, _, true) in plan.entrees where aide.bloc(depuis)?.nature == .decision {
            traits.append(.retour(de: depuis, vers: vers, pastille: false))
        }
    }

    private static func lire(_ e: [Plan.Entree], _ i: inout Int) -> [Noeud] {
        var out: [Noeud] = []
        while i < e.count {
            switch e[i] {
            case .finBranche:
                return out
            case .bloc(let id, _):
                i += 1
                var r: Renvoi?
                if i < e.count, case let .lien(vers, _, _, retour) = e[i] { r = Renvoi(vers: vers, retour: retour); i += 1 }
                out.append(.bloc(id, renvoi: r))
            case .branche(let d, _, _, _, _):
                var B: [Branche] = []
                while i < e.count, case let .branche(d2, o, l, _, _) = e[i], d2 == d {
                    i += 1
                    let corps = lire(e, &i)
                    if i < e.count, case .finBranche = e[i] { i += 1 }
                    // Une réponse qui ne fait que renvoyer se lit sur sa ligne, dans la question.
                    if case let .bloc(p, _)? = corps.first { B.append(Branche(option: o, libelle: l, corps: corps, premier: p)) }
                }
                if !B.isEmpty { out.append(.fourche(decision: d, branches: B)) }
            case .lien, .fin:
                i += 1
            }
        }
        return out
    }

    /// Deux branches côte à côte dans la largeur de la feuille ; dans une colonne, elles se suivent.
    static func etroites(_ b: [Branche], niveau: Int) -> Int { niveau == 0 && b.count >= 2 ? 2 : 0 }

    private mutating func tracer(_ L: [Noeud], niveau: Int) {
        for (k, n) in L.enumerated() {
            var suivant: String?
            if k + 1 < L.count, case let .bloc(id, _) = L[k + 1] { suivant = id }
            switch n {
            case .bloc(let id, let r):
                if let r, r.retour { traits.append(.retour(de: id, vers: r.vers, pastille: true)) }
                if let s = suivant, aide.bloc(id)?.suivant == s { traits.append(.suite(de: id, vers: s)) }
            case .fourche(let d, let B):
                let e = Self.etroites(B, niveau: niveau)
                traits.append(.fourche(decision: d, etroites: B.prefix(e).map(\.premier), larges: B.dropFirst(e).map(\.premier),
                                       bord: niveau == 0 ? 15 : 9))
                for b in B { tracer(b.corps, niveau: niveau + 1) }
                if let s = suivant {
                    // Sous des branches en pleine largeur, seule la dernière a la voie libre jusqu'au tronc.
                    for b in (B.count > e ? Array(B.suffix(1)) : B) {
                        if case let .bloc(de, r)? = b.corps.last, r?.vers == s { traits.append(.rejoint(de: de, vers: s)) }
                    }
                }
            }
        }
    }
}

// MARK: - Les repères

/// Où sont les parties de la page : les tracés et les touchers s'y rapportent.
enum ReperePage: Hashable {
    case numero(String), boite(String), renvoi(de: String, rang: Int, vers: String)
    case fourche(String), branche(String), partie(Int), feuille(Int)
}
private struct ReperesPage: PreferenceKey {
    static var defaultValue: [ReperePage: Anchor<CGRect>] { [:] }
    static func reduce(value: inout [ReperePage: Anchor<CGRect>], nextValue: () -> [ReperePage: Anchor<CGRect>]) {
        value.merge(nextValue()) { _, b in b }
    }
}
private extension View {
    func repere(_ r: ReperePage) -> some View {
        transformAnchorPreference(key: ReperesPage.self, value: .bounds) { d, a in d[r] = a }
    }
}

/// Les feuilles et leurs blocs, notés par la mise en page, pour couper le PDF entre deux blocs.
@MainActor final class CoupesPage { var cadres: [ReperePage: CGRect] = [:] }

// MARK: - Les feuilles

/// Le papier : l'A4 à 820 points de large, ses marges, l'écart entre deux feuilles.
enum FeuilleA4 {
    static let largeur: CGFloat = 820, hauteur: CGFloat = 1160, cote: CGFloat = 34, haut: CGFloat = 18, bas: CGFloat = 11, ecart: CGFloat = 18
}

struct FeuillesAide: View {
    let aide: Aide
    let plan: Plan
    var categorie = ""
    var session: Session? = nil
    var planche: Planche? = nil
    var coupes: CoupesPage? = nil

    var body: some View {
        MiseEnFeuilles {
            feuille(0)
            VStack(spacing: 0) {
                cartouche
                savoir
                AlgorithmePage(aide: aide, plan: plan, session: session, planche: planche)
            }
            // Sur le papier (`coupes`), chaque feuille porte son vrai rang, écrit après la coupe.
            Text(coupes == nil ? CoupePages.pied(1, sur: 2) : " ").frame(maxWidth: .infinity, alignment: .trailing)
                .font(.uiFixe(11.5, .regular)).foregroundStyle(Color.Contrat.ink2).accessibilityHidden(true)
            feuille(1)
            teteSuite.accessibilityHidden(true)
            SousLaMain(aide: aide, plan: plan)
            Text(pied).padding(.trailing, coupes == nil ? 0 : 110).frame(maxWidth: .infinity, alignment: .leading)
                .font(.uiFixe(11.5, .regular)).foregroundStyle(Color.Contrat.ink2)
        }
        .frame(width: FeuilleA4.largeur)
        .font(.uiFixe(13, .regular))
        .foregroundStyle(Color.Contrat.ink)
        // Une feuille de papier ne grossit pas avec le texte : on l'approche.
        .dynamicTypeSize(.large)
        .overlayPreferenceValue(ReperesPage.self) { r in
            GeometryReader { g in
                let _ = noter(r.mapValues { g[$0] })
                Color.clear
            }
            .allowsHitTesting(false).accessibilityHidden(true)
        }
    }

    private func noter(_ c: [ReperePage: CGRect]) {
        coupes?.cadres = c
        guard let planche else { return }
        var R: [Planche.Cible: CGRect] = [:]
        for (k, r) in c {
            switch k {
            case .boite(let id): R[.bloc(id)] = c[.numero(id)].map { r.union($0) } ?? r
            case .renvoi(let de, let n, let vers): R[.renvoi(de: de, rang: n, vers: vers)] = r
            case .partie(let n): R[.partie(n)] = r
            default: break
            }
        }
        planche.reperes = R
    }

    private func feuille(_ k: Int) -> some View {
        RoundedRectangle(cornerRadius: 3).fill(Color.Contrat.work)
            .shadow(color: Color.Contrat.ombre, radius: 10, y: 4)
            .overlay(RoundedRectangle(cornerRadius: 3).strokeBorder(Color.Contrat.line, lineWidth: 0.5))
            .repere(.feuille(k)).accessibilityHidden(true)
    }

    private var pied: String {
        let c = aide.commun
        return [c.statut.mot, c.code, [aide.titre, c.discriminant].filter { !$0.isEmpty }.joined(separator: ", "), validee]
            .filter { !$0.isEmpty }.joined(separator: "\u{00A0}· ")
    }
    private var validee: String { aide.commun.valideLe.isEmpty ? "" : AideView.valideeTxt(aide.commun.valideLe) }

    private var cartouche: some View {
        let n = plan.ordre.compactMap(aide.bloc).filter { $0.nature != .decision }.reduce(0) { $0 + aide.items(du: $1).count }
        func pl(_ n: Int, _ m: String) -> String { n == 0 ? "" : "\(n) \(m)\(n > 1 ? "s" : "")" }
        return VStack(spacing: 9) {
            HStack(alignment: .bottom, spacing: 24) {
                VStack(alignment: .leading, spacing: 1) {
                    Text((["Aide cognitive", categorie, aide.commun.discriminant].filter { !$0.isEmpty }).joined(separator: "\u{00A0}· "))
                        .fontWeight(.medium).foregroundStyle(Color.Contrat.ink2)
                    Text(aide.titre).font(.uiFixe(25, .bold)).tracking(-0.5).accessibilityAddTraits(.isHeader)
                }
                Spacer(minLength: 0)
                VStack(alignment: .trailing, spacing: 1) {
                    if !validee.isEmpty { Text(validee) }
                    Text([pl(n, "étape"), pl(aide.items(role: .repere).count, "posologie"), pl(aide.minuteurs.count, "minuteur")]
                        .filter { !$0.isEmpty }.joined(separator: "\u{00A0}· "))
                }
                .fontWeight(.medium).foregroundStyle(Color.Contrat.ink2).fixedSize()
            }
            Rectangle().fill(Color.Contrat.ink).frame(height: 2)
        }
        .padding(.bottom, 10)
    }

    private var teteSuite: some View {
        VStack(spacing: 9) {
            HStack(alignment: .bottom, spacing: 24) {
                Text("\(aide.titre), suite").font(.uiFixe(17, .bold))
                Spacer(minLength: 0)
                Text([aide.commun.discriminant, validee, coupes == nil ? "page 2 sur 2" : ""].filter { !$0.isEmpty }.joined(separator: "\u{00A0}· "))
                    .fontWeight(.medium).foregroundStyle(Color.Contrat.ink2).fixedSize()
            }
            Rectangle().fill(Color.Contrat.ink).frame(height: 2)
        }
        .padding(.bottom, 10)
    }

    /// Ce qu'il faut savoir avant de commencer, côte à côte.
    @ViewBuilder private var savoir: some View {
        let criteres = aide.items(role: .critere), ddx = aide.items(role: .differentiel), mem = aide.items.filter(\.memoire)
        if !criteres.isEmpty || !ddx.isEmpty || !mem.isEmpty {
            Colonnes(poids: [criteres.isEmpty ? nil : 1.22, ddx.isEmpty ? nil : 1, mem.isEmpty ? nil : 1].compactMap { $0 }, egales: true) {
                if !criteres.isEmpty { CartePage(titre: "Quand l’utiliser") { CriteresPage(items: criteres) }.repere(.partie(0)) }
                if !ddx.isEmpty { CartePage(titre: "Diagnostics différentiels") { LignesPage(items: ddx) }.repere(.partie(1)) }
                if !mem.isEmpty { CartePage(titre: "▲ À ne pas oublier", teinte: Color.Contrat.crit) { LignesPage(items: mem) }.repere(.partie(2)) }
            }
        }
    }
}

/// La pagination : tout sur une feuille si tout y tient ; sinon ce qu'on garde sous la main passe sur une seconde.
/// Enfants, dans l'ordre : feuille 1, haut, pied 1, feuille 2, tête 2, bas, pied.
private struct MiseEnFeuilles: Layout {
    private struct Mesures { var h1: CGFloat; var h2: CGFloat?; var haut, bas, tete, pied, pied1: CGFloat }

    private func mesurer(_ s: Subviews) -> Mesures {
        let F = FeuilleA4.self, p = ProposedViewSize(width: F.largeur - 2 * F.cote, height: nil)
        let h = s.map { $0.sizeThatFits(p).height }
        let une = F.haut + h[1] + h[5] + h[6] + F.bas
        if une <= F.hauteur { return Mesures(h1: F.hauteur, h2: nil, haut: h[1], bas: h[5], tete: h[4], pied: h[6], pied1: h[2]) }
        return Mesures(h1: max(F.hauteur, F.haut + h[1] + h[2] + F.bas), h2: max(F.hauteur, F.haut + h[4] + h[5] + h[6] + F.bas),
                       haut: h[1], bas: h[5], tete: h[4], pied: h[6], pied1: h[2])
    }

    func sizeThatFits(proposal _: ProposedViewSize, subviews: Subviews, cache _: inout ()) -> CGSize {
        let m = mesurer(subviews)
        return CGSize(width: FeuilleA4.largeur, height: m.h1 + (m.h2.map { $0 + FeuilleA4.ecart } ?? 0))
    }

    func placeSubviews(in b: CGRect, proposal _: ProposedViewSize, subviews s: Subviews, cache _: inout ()) {
        let F = FeuilleA4.self, m = mesurer(s), w = F.largeur - 2 * F.cote, x = b.minX + F.cote
        func poser(_ k: Int, _ y: CGFloat, _ h: CGFloat) { s[k].place(at: CGPoint(x: x, y: b.minY + y), proposal: ProposedViewSize(width: w, height: h)) }
        s[0].place(at: b.origin, proposal: ProposedViewSize(width: F.largeur, height: m.h1))
        poser(1, F.haut, m.haut)
        if let h2 = m.h2 {
            let y = m.h1 + F.ecart
            poser(2, m.h1 - F.bas - m.pied1, m.pied1)
            s[3].place(at: CGPoint(x: b.minX, y: b.minY + y), proposal: ProposedViewSize(width: F.largeur, height: h2))
            poser(4, y + F.haut, m.tete)
            poser(5, y + F.haut + m.tete, m.bas)
            poser(6, y + h2 - F.bas - m.pied, m.pied)
        } else {
            poser(5, F.haut + m.haut, m.bas)
            poser(6, m.h1 - F.bas - m.pied, m.pied)
            // Sans seconde feuille, son fond, sa tête et le numéro de page ne se montrent pas.
            for k in [2, 3, 4] { s[k].place(at: CGPoint(x: b.minX - 20000, y: b.minY), proposal: ProposedViewSize(width: 10, height: 10)) }
        }
    }
}

/// Des colonnes de largeurs proportionnelles, écart 10 ; à hauteur égale si on le demande.
private struct Colonnes: Layout {
    var poids: [CGFloat]
    var ecart: CGFloat = 10
    var egales = false

    private func largeurs(_ w: CGFloat, _ n: Int) -> [CGFloat] {
        let P = (0..<n).map { $0 < poids.count ? poids[$0] : 1 }, t = max(0.001, P.reduce(0, +))
        return P.map { (w - ecart * CGFloat(max(0, n - 1))) * $0 / t }
    }
    func sizeThatFits(proposal p: ProposedViewSize, subviews s: Subviews, cache _: inout ()) -> CGSize {
        let w = p.width ?? 752, L = largeurs(w, s.count)
        return CGSize(width: w, height: zip(s, L).map { $0.sizeThatFits(ProposedViewSize(width: $1, height: nil)).height }.max() ?? 0)
    }
    func placeSubviews(in b: CGRect, proposal _: ProposedViewSize, subviews s: Subviews, cache _: inout ()) {
        var x = b.minX
        for (v, l) in zip(s, largeurs(b.width, s.count)) {
            v.place(at: CGPoint(x: x, y: b.minY), proposal: ProposedViewSize(width: l, height: egales ? b.height : nil))
            x += l + ecart
        }
    }
}

// MARK: - Les cartes et leurs lignes

private struct CartePage<C: View>: View {
    let titre: String
    var symbole: String? = nil
    var teinte: Color? = nil
    var encre: Color? = nil
    @ViewBuilder let contenu: () -> C

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                if let symbole { Image(systemName: symbole).font(.uiFixe(12, .semibold)).foregroundStyle(Color.Contrat.warn) }
                Text(titre).font(.uiFixe(13.5, .bold)).foregroundStyle(encre ?? teinte ?? Color.Contrat.ink)
            }
            .accessibilityAddTraits(.isHeader)
            contenu()
        }
        .padding(.vertical, 7).padding(.horizontal, 11)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(alignment: .leading) { if let teinte { teinte.frame(width: 4) } }
        .clipShape(.rect(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Color.Contrat.line, lineWidth: 1))
    }
}

private struct CasePage: View {
    var teinte: Color = Color.Contrat.ink3
    var cochee = false
    var body: some View {
        RoundedRectangle(cornerRadius: 3.5)
            .fill(cochee ? Color.Contrat.ok : .clear)
            .strokeBorder(cochee ? Color.Contrat.ok : teinte, lineWidth: 1.5)
            .overlay { if cochee { Image(systemName: "checkmark").font(.uiFixe(7.5, .heavy)).foregroundStyle(Color.Contrat.onPrimary) } }
            .frame(width: 12, height: 12)
            .accessibilityLabel(cochee ? "Cochée" : "")
            .accessibilityHidden(!cochee)
    }
}

/// Une ligne de papier : la case, puis le texte. Un filet la sépare de la précédente.
private struct LignePage<C: View>: View {
    var filet = true
    var teinte: Color = Color.Contrat.ink3
    var cochee = false
    @ViewBuilder let contenu: () -> C
    var body: some View {
        HStack(alignment: .top, spacing: 7) {
            CasePage(teinte: teinte, cochee: cochee).padding(.top, 2)
            contenu().frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, 2)
        .overlay(alignment: .top) { if filet { FiletPage() } }
    }
}

private struct FiletPage: View { var body: some View { Rectangle().fill(Color.Contrat.line).frame(height: 1) } }

private func texte(_ s: String, _ taille: CGFloat = 13, _ g: Font.Weight = .regular, _ c: Color = Color.Contrat.ink) -> Text {
    Text(TexteRedigeVue.attribue(Markdown.insecable(s), taille: taille, graisse: g, couleur: c, fixe: true))
}

private struct LignesPage: View {
    let items: [Item]
    var filetEnTete = false
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.element.id) { k, it in
                LignePage(filet: k > 0 || filetEnTete) {
                    VStack(alignment: .leading, spacing: 0) {
                        texte(it.faire)
                        if !it.attendu.isEmpty { texte(it.attendu, 13, .semibold) }
                    }
                }
                .accessibilityElement(children: .combine)
            }
        }
    }
}

private struct CriteresPage: View {
    let items: [Item]
    var body: some View {
        let E = Aide.groupes(items)
        VStack(alignment: .leading, spacing: 0) {
            if !E.hors.isEmpty { LignesPage(items: E.hors) }
            ForEach(Array(E.groupes.enumerated()), id: \.element.tete.id) { k, g in
                if k > 0 || !E.hors.isEmpty { Text("ou").fontWeight(.semibold).foregroundStyle(Color.Contrat.ink2).padding(.top, 3) }
                let regle = g.tete.groupe.map { Aide.regleEnMots($0, g.criteres.count) } ?? ""
                texte([g.tete.faire, regle].filter { !$0.isEmpty }.joined(separator: "\u{00A0}· "), 13, .semibold, Color.Contrat.ink2)
                    .padding(.top, 3).padding(.bottom, 1)
                LignesPage(items: g.criteres)
            }
        }
    }
}

/// Le texte, les points de conduite, puis la valeur au bout de la ligne ; à la ligne quand elle n'y tient pas. Jamais
/// de coupure : c'est la valeur qui descend.
private struct LigneConduite: Layout {
    private func surUneLigne(_ s: Subviews, _ w: CGFloat) -> Bool {
        let a = s[0].sizeThatFits(.unspecified), b = s[2].sizeThatFits(.unspecified)
        return a.width + b.width + 28 <= w
    }
    func sizeThatFits(proposal p: ProposedViewSize, subviews s: Subviews, cache _: inout ()) -> CGSize {
        let w = p.width ?? 600
        if surUneLigne(s, w) { return CGSize(width: w, height: max(s[0].sizeThatFits(.unspecified).height, s[2].sizeThatFits(.unspecified).height)) }
        let q = ProposedViewSize(width: w, height: nil)
        return CGSize(width: w, height: s[0].sizeThatFits(q).height + s[2].sizeThatFits(q).height)
    }
    func placeSubviews(in b: CGRect, proposal _: ProposedViewSize, subviews s: Subviews, cache _: inout ()) {
        if surUneLigne(s, b.width) {
            let a = s[0].dimensions(in: .unspecified), v = s[2].dimensions(in: .unspecified)
            let base = max(a[.firstTextBaseline], v[.firstTextBaseline])
            s[0].place(at: CGPoint(x: b.minX, y: b.minY + base - a[.firstTextBaseline]), proposal: .unspecified)
            s[2].place(at: CGPoint(x: b.maxX - v.width, y: b.minY + base - v[.firstTextBaseline]), proposal: .unspecified)
            s[1].place(at: CGPoint(x: b.minX + a.width + 7, y: b.minY + base - 1), proposal: ProposedViewSize(width: b.width - a.width - v.width - 14, height: 1.5))
        } else {
            let q = ProposedViewSize(width: b.width, height: nil)
            s[0].place(at: b.origin, proposal: q)
            s[2].place(at: CGPoint(x: b.minX, y: b.minY + s[0].sizeThatFits(q).height), proposal: q)
            s[1].place(at: b.origin, proposal: ProposedViewSize(width: 0, height: 0))
        }
    }
}

private struct PointsConduite: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        guard r.width > 4 else { return p }
        p.move(to: CGPoint(x: r.minX, y: r.midY)); p.addLine(to: CGPoint(x: r.maxX, y: r.midY))
        return p
    }
}
private func points(_ c: Color = Color.Contrat.ink3) -> some View {
    PointsConduite().stroke(c, style: StrokeStyle(lineWidth: 1.2, lineCap: .round, dash: [0.1, 3])).accessibilityHidden(true)
}

private struct PastillePage: View {
    enum Sorte { case suite, complication, retour }
    let sorte: Sorte
    let mot: String
    var body: some View {
        let c: Color = switch sorte { case .suite: Color.Contrat.warn; case .complication: Color.Contrat.ink2; case .retour: Color.Contrat.act }
        HStack(spacing: 5) {
            if sorte == .complication { Image(systemName: "bolt").font(.uiFixe(10, .semibold)) }
            if sorte == .retour { Image(systemName: "arrow.uturn.backward").font(.uiFixe(10, .bold)) }
            Text(mot)
        }
        .font(.uiFixe(12.5, .semibold))
        .foregroundStyle(c)
        .padding(.horizontal, sorte == .retour ? 9 : 8).padding(.vertical, sorte == .retour ? 3 : 1)
        .background(sorte == .retour ? Color.Contrat.primarySoft : Color.Contrat.work, in: .rect(cornerRadius: 9))
        .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(sorte == .suite ? Color.Contrat.warnLine : (sorte == .retour ? Color.Contrat.act : Color.Contrat.ink3),
                                                                style: StrokeStyle(lineWidth: sorte == .complication ? 1 : 1.5, dash: sorte == .retour ? [4, 3] : [])))
        .fixedSize()
    }
}

// MARK: - L'algorithme

private struct AlgorithmePage: View {
    let aide: Aide
    let plan: Plan
    let session: Session?
    let planche: Planche?

    var body: some View {
        let arbre = ArbrePage(plan, aide: aide)
        SuitePage(noeuds: arbre.noeuds, niveau: 0, aide: aide, plan: plan, session: session, planche: planche)
            .padding(.top, 11)
            .backgroundPreferenceValue(ReperesPage.self) { r in
                GeometryReader { g in
                    TracesPage(traits: arbre.traits, cadres: r.mapValues { g[$0] }, largeur: g.size.width)
                }
                .accessibilityHidden(true)
            }
    }
}

private struct SuitePage: View {
    let noeuds: [ArbrePage.Noeud]
    let niveau: Int
    let aide: Aide
    let plan: Plan
    let session: Session?
    let planche: Planche?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(noeuds.enumerated()), id: \.offset) { k, n in
                switch n {
                case .bloc(let id, let r):
                    if let b = aide.bloc(id) {
                        BlocPage(bloc: b, renvoi: r, aide: aide, plan: plan, session: session, planche: planche)
                            .padding(.bottom, k + 1 < noeuds.count || niveau == 0 ? 12 : 0)
                    }
                case .fourche(let d, let B):
                    let e = ArbrePage.etroites(B, niveau: niveau)
                    VStack(alignment: .leading, spacing: 0) {
                        if e > 0 { Colonnes(poids: [1, 1], ecart: 24) { ForEach(0..<e, id: \.self) { branche(B[$0]) } } }
                        ForEach(e..<B.count, id: \.self) { i in branche(B[i]).padding(.top, i == 0 ? 0 : (niveau == 0 ? 30 : 18)) }
                    }
                    .padding(.top, 16).padding(.bottom, 8)
                    .repere(.fourche(d))
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // Une branche porte une suite, qui peut porter des branches : le type s'efface ici.
    private func branche(_ b: ArbrePage.Branche) -> AnyView {
        AnyView(
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .firstTextBaseline, spacing: 7) {
                    Text("SI").font(.uiFixe(11.5, .bold)).tracking(0.3).padding(.horizontal, 6)
                        .background(Color.Contrat.warnSoft, in: .rect(cornerRadius: 6))
                        .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Color.Contrat.warnLine, lineWidth: 1))
                    texte(b.libelle, 13, .semibold, Color.Contrat.warn)
                }
                .foregroundStyle(Color.Contrat.warn)
                .padding(.leading, 36).padding(.bottom, 6)
                .accessibilityElement(children: .combine)
                SuitePage(noeuds: b.corps, niveau: niveau + 1, aide: aide, plan: plan, session: session, planche: planche)
            }
            .repere(.branche(b.premier))
        )
    }
}

private struct BlocPage: View {
    let bloc: Bloc
    let renvoi: ArbrePage.Renvoi?
    let aide: Aide
    let plan: Plan
    let session: Session?
    let planche: Planche?

    private enum Etat { case ici, fait, commence, aucun }
    /// Le dernier passage de la session sur ce bloc : ses coches et ce qu'il en reste.
    private var passage: Int? { session?.chemin.lastIndex { $0.bloc == bloc.id } }
    private var etat: Etat {
        guard let s = session else { return .aucun }
        if s.passageCourant?.bloc == bloc.id { return .ici }
        guard let i = passage else { return .aucun }
        return Fil.complet(s, aide: aide, index: i) ? .fait : .commence
    }
    private func cochee(_ k: Int) -> Bool {
        guard let s = session, let i = passage else { return false }
        return s.coches.contains(Session.cle(s.chemin[i], k))
    }

    var body: some View {
        let dec = bloc.nature == .decision, e = etat
        let bord = e == .ici ? Color.Contrat.act : (dec ? Color.Contrat.warnLine : Color.Contrat.line)
        VStack(alignment: .leading, spacing: 7) {
            VStack(alignment: .leading, spacing: 0) {
                tete(dec, e)
                if dec { question } else { etapes }
            }
            .padding(.top, 6).padding(.bottom, 4).padding(.horizontal, 11)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(dec ? Color.Contrat.warnSoft : Color.Contrat.work, in: .rect(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(bord, lineWidth: e == .ici ? 2.5 : 1))
            .overlay {
                if planche?.eclat == bloc.id { RoundedRectangle(cornerRadius: 13).strokeBorder(Color.Contrat.act, lineWidth: 4).padding(-4) }
            }
            .repere(.boite(bloc.id))
            if let r = renvoi {
                PastillePage(sorte: r.retour ? .retour : .suite, mot: motRenvoi(r)).repere(.renvoi(de: bloc.id, rang: -1, vers: r.vers))
                    .accessibilityAddTraits(.isButton).accessibilityAction { planche?.aller(r.vers) }
            }
        }
        .padding(.leading, 36)
        .overlay(alignment: .topLeading) { numero(dec, e).padding(.top, 5) }
    }

    private func numero(_ dec: Bool, _ e: Etat) -> some View {
        let fond: Color = switch e { case .ici: Color.Contrat.act; case .fait: Color.Contrat.ok; default: dec ? Color.Contrat.warn : Color.Contrat.ink }
        return Text(plan.numero(bloc.id).map(String.init) ?? "·")
            .font(.uiFixe(14, .bold)).monospacedDigit().foregroundStyle(e == .ici || e == .fait ? Color.Contrat.onPrimary : Color.Contrat.work)
            .frame(width: 27, height: 27)
            .background(fond, in: .rect(topLeadingRadius: 9, bottomLeadingRadius: dec ? 3 : 9, bottomTrailingRadius: 9, topTrailingRadius: dec ? 3 : 9))
            .repere(.numero(bloc.id))
            .accessibilityLabel("Bloc \(plan.numero(bloc.id) ?? 0)")
    }

    @ViewBuilder private func tete(_ dec: Bool, _ e: Etat) -> some View {
        let n = bloc.nature == .decision ? 0 : aide.items(du: bloc).filter { $0.revue == nil }.count
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(bloc.titre.isEmpty ? (dec ? "Décision" : "Étapes") : bloc.titre).font(.uiFixe(15, .bold))
                .foregroundStyle(dec ? Color.Contrat.warn : Color.Contrat.ink)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityAddTraits(session == nil ? .isHeader : [.isHeader, .isButton])
                .accessibilityAction { planche?.toucher?(bloc.id) }
            switch e {
            case .ici:
                Text("Vous êtes ici").font(.uiFixe(12, .semibold)).foregroundStyle(Color.Contrat.onPrimary)
                    .padding(.horizontal, 8).padding(.vertical, 1).background(Color.Contrat.act, in: .rect(cornerRadius: 9)).fixedSize()
            case .fait: Text("Fait").font(.uiFixe(12, .semibold)).foregroundStyle(Color.Contrat.ok).fixedSize()
            case .commence: Text("Pas terminé").font(.uiFixe(12, .semibold)).foregroundStyle(Color.Contrat.ink2).fixedSize()
            case .aucun: EmptyView()
            }
            if dec { Text("?").fontWeight(.semibold).foregroundStyle(Color.Contrat.warn).accessibilityHidden(true) }
            else if n > 0 {
                let f = Array(aide.items(du: bloc).enumerated()).filter { $0.element.revue == nil && cochee($0.offset) }.count
                Text(session == nil ? "\(n)" : "\(f)/\(n)").fontWeight(.semibold).monospacedDigit().foregroundStyle(Color.Contrat.ink2)
                    .accessibilityLabel(session == nil ? "\(n) étape\(n > 1 ? "s" : "")" : "\(f) sur \(n)")
            }
        }
        .padding(.bottom, 3)
    }

    // MARK: Une question

    @ViewBuilder private var question: some View {
        if let q = bloc.question, !q.isEmpty { texte(q, 14, .semibold).padding(.bottom, 5) }
        ForEach(Array((bloc.options ?? []).enumerated()), id: \.offset) { i, o in
            ligneSi(o.libelle.isEmpty ? "Option \(i + 1)" : o.libelle, Color.Contrat.warn, Color.Contrat.ink) {
                if let c = o.cible, aide.bloc(c) != nil {
                    PastillePage(sorte: .suite, mot: allerA(c)).repere(.renvoi(de: bloc.id, rang: i, vers: c))
                        .accessibilityAddTraits(.isButton).accessibilityAction { planche?.aller(c) }
                } else {
                    Text("■ Fin").font(.uiFixe(12.5, .semibold)).foregroundStyle(Color.Contrat.ink2)
                }
            }
        }
        jalons
    }

    /// « Continuer ↓ 3 », « Revenir ↑ 2 » : le sens est celui de la numérotation.
    private func allerA(_ c: String) -> String {
        guard let n = plan.numero(c) else { return aide.bloc(c)?.titre ?? "" }
        return n < (plan.numero(bloc.id) ?? 0) ? "Revenir ↑\u{00A0}\(n)" : "Continuer ↓\u{00A0}\(n)"
    }

    @ViewBuilder private var jalons: some View {
        if !bloc.jalons.isEmpty {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(bloc.jalons.enumerated()), id: \.offset) { i, j in
                    ligneSi([aide.conditionJalon(j), j.texte].filter { !$0.isEmpty }.joined(separator: "\u{00A0}: "), Color.Contrat.ink2, Color.Contrat.ink2) {
                        if let c = aide.bloc(j.renvoi) {
                            PastillePage(sorte: .complication, mot: aide.excursions.first { $0.cible == c.id }.map { $0.court ?? $0.libelle } ?? c.titre)
                                .repere(.renvoi(de: bloc.id, rang: 100 + i, vers: c.id))
                                .accessibilityAddTraits(.isButton).accessibilityAction { planche?.aller(c.id) }
                        }
                    }
                }
            }
            .padding(.top, 5)
            .overlay(alignment: .top) {
                PointsConduite().stroke(bloc.nature == .decision ? Color.Contrat.warnLine : Color.Contrat.lineStrong, style: StrokeStyle(lineWidth: 1, dash: [3, 2])).frame(height: 1)
            }
            .padding(.top, 4)
        }
    }

    private func ligneSi<V: View>(_ t: String, _ si: Color, _ encre: Color, @ViewBuilder _ bout: () -> V) -> some View {
        LigneConduite {
            HStack(alignment: .firstTextBaseline, spacing: 7) {
                Text("SI").font(.uiFixe(11.5, .bold)).tracking(0.3).foregroundStyle(si)
                texte(t, 13, .regular, encre)
            }
            points(si == Color.Contrat.warn ? Color.Contrat.warnLine : Color.Contrat.ink3)
            HStack(spacing: 0) { bout() }
        }
        .padding(.vertical, 2)
    }

    // MARK: Des étapes

    /// Les étapes de suite qui attendent le même seuil se lisent sous un seul « SI ».
    private var groupes: [(seuil: Seuil?, lignes: [(k: Int, it: Item)])] {
        var G: [(seuil: Seuil?, lignes: [(k: Int, it: Item)])] = []
        for (k, it) in aide.items(du: bloc).enumerated() {
            if let d = G.last, d.seuil == it.aPartirDe { G[G.count - 1].lignes.append((k, it)) } else { G.append((it.aPartirDe, [(k, it)])) }
        }
        return G
    }

    @ViewBuilder private var etapes: some View {
        let G = groupes
        ForEach(Array(G.enumerated()), id: \.offset) { g, x in
            if let s = x.seuil {
                VStack(alignment: .leading, spacing: 0) {
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text("SI").font(.uiFixe(11.5, .bold)).tracking(0.3)
                        texte("\(aide.compteurs.first { $0.id == s.compteur }.map { Libelle.parties($0.libelle).nom } ?? "compteur") ≥ \(s.n)", 13, .regular, Color.Contrat.ink2)
                    }
                    .foregroundStyle(Color.Contrat.ink2).padding(.top, 3).padding(.bottom, 1)
                    .overlay(alignment: .top) { if g > 0 { FiletPage() } }
                    lignes(x.lignes, filetEnTete: false)
                        .padding(.leading, 9)
                        .overlay(alignment: .leading) { Rectangle().fill(Color.Contrat.line).frame(width: 2) }
                        .padding(.leading, 5)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else { lignes(x.lignes, filetEnTete: g > 0) }
        }
        jalons
        if bloc.suivant.flatMap(aide.bloc) == nil && bloc.nature == .faire {
            HStack(spacing: 7) {
                Rectangle().fill(Color.Contrat.ink2).frame(width: 8, height: 8)
                Text("Fin de l’algorithme").font(.uiFixe(12, .bold))
            }
            .foregroundStyle(Color.Contrat.ink2).padding(.top, 4).padding(.bottom, 2)
            .frame(maxWidth: .infinity, alignment: .leading)
            .overlay(alignment: .top) { FiletPage() }
        }
    }

    private func lignes(_ L: [(k: Int, it: Item)], filetEnTete: Bool) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(L.enumerated()), id: \.element.it.id) { n, x in
                if let rv = x.it.revue {
                    let t = x.it.faire.isEmpty ? (aide.bloc(rv)?.titre ?? "") : x.it.faire
                    HStack(alignment: .firstTextBaseline, spacing: 7) {
                        Image(systemName: "arrow.turn.down.right").font(.uiFixe(9.5, .semibold)).foregroundStyle(Color.Contrat.ink2).frame(width: 12)
                        texte(t)
                    }
                    .padding(.vertical, 2).frame(maxWidth: .infinity, alignment: .leading)
                    .overlay(alignment: .top) { if n > 0 || filetEnTete { FiletPage() } }
                } else {
                    etape(x.it, x.k, filet: n > 0 || filetEnTete)
                }
            }
        }
    }

    private func etape(_ it: Item, _ k: Int, filet: Bool) -> some View {
        let fort = it.niveau != .ordinaire
        let bordCase: Color = switch it.niveau { case .critique: Color.Contrat.crit; case .vigilance: Color.Contrat.warnLine; case .ordinaire: Color.Contrat.ink3 }
        return LignePage(filet: filet, teinte: bordCase, cochee: cochee(k)) {
            VStack(alignment: .leading, spacing: 0) {
                LigneConduite {
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        if fort {
                            Text(it.niveau == .critique ? "▲" : "△").font(.uiFixe(11, .bold)).foregroundStyle(it.niveau.teinte)
                                .accessibilityLabel(it.niveau.mot ?? "")
                        }
                        texte(it.faire, 13, fort ? .bold : .regular, it.niveau.teinte)
                    }
                    points().opacity(it.attendu.isEmpty ? 0 : 1)
                    texte(it.attendu, 13, .semibold)
                }
                let s = sous(it)
                if !s.isEmpty { Text(Markdown.insecable(s)).font(.uiFixe(12, .regular)).foregroundStyle(Color.Contrat.ink2) }
            }
        }
        .accessibilityElement(children: .combine)
    }

    /// Ce que l'étape fait et quand elle revient, recopié de ses réglages.
    private func sous(_ it: Item) -> String {
        func min(_ id: String?) -> Minuteur? { id.flatMap { i in aide.minuteurs.first { $0.id == i } } }
        func nom(_ m: Minuteur) -> String { "«\u{00A0}\(m.libelle)\u{00A0}»" + (m.nature == .cycle && m.secondes > 0 ? " (\(dureePage(m.secondes)))" : "") }
        let c = it.compte.flatMap { i in aide.compteurs.first { $0.id == i } }
        var L: [String] = []
        if it.doubleControle { L.append("double contrôle") }
        switch it.repetition {
        case .unPassageSurN: L.append("un passage sur \(it.tousLes ?? 2)")
        case .uneFois: L.append("si pas déjà faite")
        case .auBesoin: L.append("au besoin")
        case .aEcheance: L.append("à l’échéance du minuteur")
        case nil: break
        }
        if let m = min(it.lance) { L.append("lance " + nom(m)) }
        if let c { L.append("+\(Swift.max(1, c.pas)) " + Libelle.parties(c.libelle).nom) }
        if let m = min(c?.relance) { L.append("relance " + nom(m)) }
        if !it.note.isEmpty { L.append(it.note) }
        return L.joined(separator: "\u{00A0}· ")
    }

    private func motRenvoi(_ r: ArbrePage.Renvoi) -> String {
        guard let n = plan.numero(r.vers) else { return aide.bloc(r.vers)?.titre ?? "" }
        if !r.retour { return "Suite ↓\u{00A0}\(n)" }
        // La cadence n'est dite que si le minuteur du bloc visé, ou le seul minuteur qui se relance, la porte.
        let relances = aide.minuteurs.filter { $0.boucle && $0.secondes > 0 }
        let m = aide.bloc(r.vers)?.minuteur.flatMap { id in aide.minuteurs.first { $0.id == id && $0.secondes > 0 } } ?? (relances.count == 1 ? relances[0] : nil)
        return "Revenir à \(n)\u{00A0}· " + (m.map { "toutes les \(dureePage($0.secondes))" } ?? aide.bloc(r.vers)?.titre ?? "")
    }
}

private func dureePage(_ s: Int) -> String {
    s % 60 == 0 ? "\(s / 60)\u{00A0}min" : (s < 60 ? "\(s)\u{00A0}s" : "\(s / 60)\u{00A0}min\u{00A0}\(s % 60)")
}

// MARK: - Les tracés

/// Traits pleins vers le bas, retours bleus en tirets par la gouttière de gauche. Ils se lisent sans la couleur : le
/// tireté et la pastille « Revenir » disent la boucle.
private struct TracesPage: View {
    let traits: [ArbrePage.Trait]
    let cadres: [ReperePage: CGRect]
    let largeur: CGFloat

    var body: some View {
        // Le tracé déborde dans les marges de la feuille : 34 pt de part et d'autre.
        Canvas { ctx, _ in
            ctx.translateBy(x: 34, y: 0)
            tracer(ctx)
        }
        .padding(.horizontal, -34)
    }

    private func trait(_ ctx: GraphicsContext, _ P: [CGPoint], fleche: Bool, retour: Bool = false) {
        guard let d = P.last, P.count > 1 else { return }
        let c = retour ? Color.Contrat.act : Color.Contrat.ink3
        var p = Path()
        p.addLines(P)
        ctx.stroke(p, with: .color(c), style: StrokeStyle(lineWidth: retour ? 1.6 : 2, lineCap: .butt, lineJoin: .round, dash: retour ? [4, 3] : []))
        guard fleche else { return }
        let a = P[P.count - 2], l = max(0.001, hypot(d.x - a.x, d.y - a.y)), u = CGVector(dx: (d.x - a.x) / l, dy: (d.y - a.y) / l)
        var t = Path()
        t.move(to: CGPoint(x: d.x + u.dx * 2, y: d.y + u.dy * 2))
        t.addLine(to: CGPoint(x: d.x - u.dx * 6 - u.dy * 4, y: d.y - u.dy * 6 + u.dx * 4))
        t.addLine(to: CGPoint(x: d.x - u.dx * 6 + u.dy * 4, y: d.y - u.dy * 6 - u.dx * 4))
        t.closeSubpath()
        ctx.fill(t, with: .color(c))
    }

    private func tracer(_ ctx: GraphicsContext) {
        func num(_ id: String) -> CGRect? { cadres[.numero(id)] }
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }
        func bas(_ B: [String]) -> CGFloat { B.compactMap { cadres[.branche($0)]?.maxY }.max() ?? 0 }
        var retours: [String: [(source: CGRect, sous: CGFloat)]] = [:]
        // Le bas des colonnes où vit une source : un retour passe sous la plus longue des deux.
        var colonnes: [(CGRect, CGFloat)] = []
        for case let .fourche(_, etroites, _, _) in traits where !etroites.isEmpty {
            for b in etroites { if let r = cadres[.branche(b)] { colonnes.append((r, bas(etroites))) } }
        }
        for t in traits {
            switch t {
            case .suite(let de, let vers):
                guard let a = num(de), let b = num(vers) else { continue }
                trait(ctx, [pt(a.midX, a.maxY), pt(a.midX, b.minY - 3)], fleche: true)
            case .rejoint(let de, let vers):
                guard let a = num(de), let b = num(vers) else { continue }
                if abs(a.midX - b.midX) < 1 { trait(ctx, [pt(a.midX, a.maxY), pt(a.midX, b.minY - 3)], fleche: true) }
                else { trait(ctx, [pt(a.midX, a.maxY), pt(a.midX, b.minY - 11), pt(b.midX, b.minY - 11), pt(b.midX, b.minY - 3)], fleche: true) }
            case .fourche(let d, let E, let L, let bord):
                guard let n = num(d), let f = cadres[.fourche(d)] else { continue }
                let y = f.minY + 7
                if E.isEmpty {
                    // Une branche sous l'autre : la première tout droit, les autres par la droite.
                    guard let p = L.first.flatMap(num) else { continue }
                    trait(ctx, [pt(n.midX, n.maxY), pt(p.midX, p.minY - 3)], fleche: true)
                }
                let larges = E.isEmpty ? Array(L.dropFirst()) : L
                let X = E.compactMap(num)
                let droite = f.maxX + bord
                if larges.isEmpty {
                    if let u = X.last { trait(ctx, [pt(n.midX, n.maxY), pt(n.midX, y), pt(u.midX, y), pt(u.midX, u.minY - 3)], fleche: true) }
                } else { trait(ctx, [pt(n.midX, n.maxY), pt(n.midX, y), pt(droite, y)], fleche: false) }
                for r in (larges.isEmpty ? Array(X.dropLast()) : X) { trait(ctx, [pt(r.midX, y), pt(r.midX, r.minY - 3)], fleche: true) }
                for b in larges {
                    guard let r = num(b), let c = cadres[.branche(b)] else { continue }
                    trait(ctx, [pt(droite, y), pt(droite, c.minY - 6), pt(r.midX, c.minY - 6), pt(r.midX, r.minY - 3)], fleche: true)
                }
            case .retour(let de, let vers, let pastille):
                let source = pastille ? cadres[.renvoi(de: de, rang: -1, vers: vers)] : cadres[.boite(de)]
                guard let r = source, let n = num(de) else { continue }
                if pastille { trait(ctx, [pt(n.midX, n.maxY), pt(n.midX, r.midY), pt(r.minX, r.midY)], fleche: false) }
                let sous = colonnes.filter { $0.0.insetBy(dx: -1, dy: -1).contains(CGPoint(x: r.midX, y: r.midY)) }.map(\.1).max() ?? r.maxY
                retours[vers, default: []].append((r, max(sous, r.maxY)))
            }
        }
        // Les retours vers un même bloc se rejoignent, puis remontent ensemble par la gauche.
        for (rang, vers) in retours.keys.sorted().enumerated() {
            guard let n = num(vers), let S = retours[vers] else { continue }
            let gauche: CGFloat = -13 - CGFloat(rang % 3) * 6
            for (_, G) in Dictionary(grouping: S, by: { $0.sous }) {
                let y = G[0].sous + 9 + CGFloat(rang % 3) * 3
                for g in G { trait(ctx, [pt(g.source.minX + 18, g.source.maxY), pt(g.source.minX + 18, y)], fleche: false, retour: true) }
                let loin = (G.map(\.source.minX).max() ?? 0) + 18
                trait(ctx, [pt(loin, y), pt(gauche, y), pt(gauche, n.midY), pt(n.minX - 3, n.midY)], fleche: true, retour: true)
            }
        }
    }
}

// MARK: - Sous la main

/// Ce qu'on garde sous la main : à vérifier, les minuteurs, les complications, la revue, les posologies.
private struct SousLaMain: View {
    let aide: Aide
    let plan: Plan

    var body: some View {
        let verifier = aide.items(role: .surveiller), reperes = aide.items(role: .repere)
        let cx = aide.excursions.compactMap { e in aide.bloc(e.cible).map { (e, $0) } }
        let revues = aide.blocs.filter { $0.nature == .revue }
        let outils = !aide.minuteurs.isEmpty || !aide.compteurs.isEmpty
        let un = !verifier.isEmpty || outils, deux = !cx.isEmpty, trois = !revues.isEmpty || !aide.local.isEmpty
        VStack(alignment: .leading, spacing: 0) {
            if un || deux || trois {
                Colonnes(poids: []) {
                    if un {
                        VStack(spacing: 10) {
                            if !verifier.isEmpty { CartePage(titre: "△ À vérifier", teinte: Color.Contrat.warnLine, encre: Color.Contrat.warn) { LignesPage(items: verifier) }.repere(.partie(3)) }
                            if outils { CartePage(titre: "Minuteurs et compteurs", teinte: Color.Contrat.act) { instruments }.repere(.partie(4)) }
                        }
                    }
                    if deux {
                        VStack(spacing: 10) {
                            ForEach(Array(cx.enumerated()), id: \.offset) { _, x in complication(x.0, x.1) }
                        }
                    }
                    if trois {
                        VStack(spacing: 10) {
                            ForEach(revues) { b in
                                CartePage(titre: "À tout moment\u{00A0}: \(b.titre)") { revue(b) }.repere(.boite(b.id))
                            }
                            if !aide.local.isEmpty { CartePage(titre: "Contexte local") { texte(aide.local) }.repere(.partie(5)) }
                        }
                    }
                }
                .padding(.top, 11)
            }
            if !reperes.isEmpty {
                VStack(alignment: .leading, spacing: 5) {
                    Rectangle().fill(Color.Contrat.ink).frame(height: 2)
                    Text("Repères posologiques").font(.uiFixe(13.5, .bold)).accessibilityAddTraits(.isHeader)
                    let m = (reperes.count + 1) / 2
                    Colonnes(poids: [1, 1], ecart: 24) {
                        doses(Array(reperes.prefix(m)))
                        doses(Array(reperes.dropFirst(m)))
                    }
                }
                .padding(.top, 10).repere(.partie(6))
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.bottom, 8)
    }

    @ViewBuilder private func complication(_ e: Excursion, _ b: Bloc) -> some View {
        let nom = b.titre.isEmpty ? e.libelle : b.titre
        if let n = plan.numero(b.id) {
            // Elle est déjà dans l'algorithme : la page y mène, elle ne la redit pas.
            CartePage(titre: nom, symbole: "bolt", teinte: Color.Contrat.ink2, encre: Color.Contrat.ink) {
                PastillePage(sorte: .complication, mot: "Bloc \(n)").repere(.renvoi(de: "cx", rang: n, vers: b.id))
            }
        } else {
            CartePage(titre: nom, symbole: "bolt", teinte: Color.Contrat.ink2, encre: Color.Contrat.ink) {
                VStack(alignment: .leading, spacing: 0) {
                    if let q = b.question, !q.isEmpty { texte(q, 13, .semibold) }
                    ForEach(Array((b.options ?? []).enumerated()), id: \.offset) { _, o in
                        texte("SI " + o.libelle + (o.cible.flatMap(aide.bloc).map { "\u{00A0}: " + (plan.numero($0.id).map { "bloc \($0)" } ?? $0.titre) } ?? ""))
                    }
                    LignesPage(items: aide.items(du: b))
                }
            }
            .repere(.boite(b.id))
        }
    }

    private func revue(_ b: Bloc) -> some View {
        let L = aide.items(du: b), m = (L.count + 1) / 2
        return Group {
            if L.contains(where: { $0.faire.count > 28 || !$0.attendu.isEmpty }) { LignesPage(items: L) }
            else {
                // Rangée par rangée, comme on lit une liste sur deux colonnes.
                VStack(spacing: 0) {
                    ForEach(0..<m, id: \.self) { r in
                        Colonnes(poids: [1, 1], ecart: 6) {
                            LignesPage(items: [L[2 * r]], filetEnTete: r > 0)
                            if 2 * r + 1 < L.count { LignesPage(items: [L[2 * r + 1]], filetEnTete: r > 0) } else { Color.clear.frame(height: 1) }
                        }
                    }
                }
            }
        }
    }

    private var instruments: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(aide.minuteurs.enumerated()), id: \.element.id) { k, m in
                instrument(Image(systemName: m.nature == .cycle ? "timer" : "stopwatch"), m.libelle, m.nature == .cycle ? minutesPage(m.secondes) : "chronomètre", filet: k > 0)
            }
            ForEach(Array(aide.compteurs.enumerated()), id: \.element.id) { k, c in
                let p = Libelle.parties(c.libelle)
                instrument(Image(systemName: "number"), p.nom, "+\u{00A0}\(max(1, c.pas))" + (p.precision.isEmpty ? "" : "\u{00A0}" + p.precision), filet: k > 0 || !aide.minuteurs.isEmpty)
            }
        }
    }
    private func minutesPage(_ s: Int) -> String { "\(s / 60):" + (s % 60 < 10 ? "0" : "") + "\(s % 60)" }
    private func instrument(_ i: Image, _ nom: String, _ v: String, filet: Bool) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            i.font(.uiFixe(11, .semibold)).foregroundStyle(Color.Contrat.ink2).frame(width: 14)
            Text(nom)
            Spacer(minLength: 4)
            Text(v).fontWeight(.semibold).monospacedDigit()
        }
        .padding(.vertical, 2)
        .overlay(alignment: .top) { if filet { FiletPage() } }
        .accessibilityElement(children: .combine)
    }

    private func doses(_ L: [Item]) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(L) { it in
                texte("△ " + it.faire + (it.attendu.isEmpty ? "" : "\u{00A0}: "), 13, .bold).frame(maxWidth: .infinity, alignment: .leading)
                if !it.attendu.isEmpty { texte(it.attendu) }
                if !it.note.isEmpty { texte(it.note, 12, .regular, Color.Contrat.ink2) }
            }
        }
    }
}

// MARK: - Le PDF

extension PDFPapier {
    /// La Page sur papier : la même feuille, en clair, sans la session. Une feuille plus longue que l'A4 est coupée
    /// ENTRE deux blocs ; à peine plus longue, elle est réduite.
    @MainActor
    static func ecrirePage(_ aide: Aide, plan: Plan, categorie: String) -> URL? {
        let papier = CGSize(width: 595, height: 842), F = FeuilleA4.self
        let k = papier.width / F.largeur, pleine = papier.height / k
        let coupes = CoupesPage()
        let rendu = ImageRenderer(content: FeuillesAide(aide: aide, plan: plan, categorie: categorie, coupes: coupes).environment(\.colorScheme, .light))
        // Un dossier à nous, reconnu par le ménage du lancement (`Temporaires`, A2084) : le nom seul ne l'est pas.
        let d = FileManager.default.temporaryDirectory.appendingPathComponent("copie-" + UUID().uuidString, isDirectory: true)
        guard (try? FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)) != nil else { return nil }
        let url = d
            .appendingPathComponent(Echange.nomDeFichier(aide.commun.code.isEmpty ? "aide" : aide.commun.code) + ".pdf")
        var boite = CGRect(origin: .zero, size: papier)
        guard let ctx = CGContext(url as CFURL, mediaBox: &boite, nil) else { return nil }
        let validee = aide.commun.valideLe.isEmpty ? "" : AideView.valideeTxt(aide.commun.valideLe)
        let nom = [aide.titre, aide.commun.discriminant].filter { !$0.isEmpty }.joined(separator: ", ")
        rendu.render { taille, dessiner in
            let C = coupes.cadres
            // Le PDF se trace hors du bord de la vue : une feuille rangée à gauche n'est pas une page.
            var cadres = [C[.feuille(0)], C[.feuille(1)]].compactMap { $0 }.filter { $0.minX > -100 && $0.width > 100 }
            if cadres.isEmpty { cadres = [CGRect(origin: .zero, size: taille)] }
            let blocs: [CGRect] = C.compactMap { c, r in
                switch c { case .boite, .partie: r; default: nil }
            }
            let tete: CGFloat = 44
            // Les feuilles qui sortent de l'imprimante, numérotées après la coupe : mélangées, chacune dit son aide et son rang.
            for f in CoupePages.feuilles(cadres.map { (Double($0.minY), Double($0.maxY)) }, blocs: blocs.map { (Double($0.minY), Double($0.maxY)) },
                                         page: Double(pleine), tete: Double(tete), marge: 26) {
                let s = k * CGFloat(f.reduit), dx = (papier.width - F.largeur * s) / 2, h = CGFloat(f.bas - f.haut) * s, haut = f.suite ? tete * s : 0
                ctx.beginPDFPage(nil)
                ctx.saveGState()
                ctx.clip(to: CGRect(x: 0, y: papier.height - haut - h, width: papier.width, height: h))
                ctx.translateBy(x: dx, y: papier.height - haut - (taille.height - CGFloat(f.haut)) * s)
                ctx.scaleBy(x: s, y: s)
                dessiner(ctx)
                ctx.restoreGState()
                let x = dx + F.cote * s, l = F.largeur - 2 * F.cote
                if f.suite { bandeau(nom, validee, largeur: l, corps: 13, filet: true, ctx: ctx, x: x, haut: papier.height - F.haut * s, echelle: s) }
                bandeau("", f.pied, largeur: l, corps: 11.5, ctx: ctx, x: x, bas: F.bas * s, echelle: s)
                ctx.endPDFPage()
            }
        }
        ctx.closePDF()
        return url
    }
}
