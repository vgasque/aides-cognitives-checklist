import SwiftUI
import AidesModele
import AidesMoteur
#if canImport(UIKit)
import UIKit
#else
import AppKit
#endif

/// Où en est un bloc dans la session, en mots (Liste, Schéma, colonne du parcours). Le bloc où l'on est n'est jamais « fait » :
/// il l'est quand on l'a quitté, tout ce qu'il attend étant coché (`Fil.complet`).
struct EtatBloc: Hashable {
    enum Sorte: Hashable { case jamais, ici, fait, incomplet }
    var sorte: Sorte = .jamais
    var passages = 0

    init(_ id: String, _ s: Session?, _ aide: Aide) {
        guard let s else { return }
        passages = s.chemin.filter { $0.bloc == id }.count
        if s.passageCourant?.bloc == id { sorte = .ici }
        else if let i = s.chemin.lastIndex(where: { $0.bloc == id }) { sorte = Fil.complet(s, aide: aide, index: i) ? .fait : .incomplet }
    }

    var mot: String? {
        switch sorte {
        case .jamais: nil
        case .ici: "Vous êtes ici" + (passages > 1 ? ", \(passages)ᵉ\u{00A0}passage" : "")
        case .fait: "Fait" + (passages > 1 ? ", \(passages)\u{00A0}passages" : "")
        case .incomplet: "Pas terminé"
        }
    }
    var encre: Color { sorte == .ici ? Color.Contrat.act : sorte == .fait ? Color.Contrat.ok : Color.Contrat.ink2 }
    /// Le fond du numéro, et son encre.
    var fond: Color { sorte == .ici ? Color.Contrat.act : sorte == .fait ? Color.Contrat.ok : Color.Contrat.amb2 }
    var chiffre: Color { sorte == .ici || sorte == .fait ? Color.Contrat.onPrimary : Color.Contrat.ink }
}

/// LA POSE DU SCHÉMA : les rangées du noyau (`Schema`), deux blocs de front au plus, pour que le parcours tienne dans la
/// largeur d'un téléphone sans être réduit. Un bloc ne montre que son numéro, son nom, sa question et où il en est : le
/// contenu se lit dans l'aperçu et sur la Page.
@MainActor
struct PoseSchema {
    struct Noeud {
        let id: String
        let numero: Int?
        let titre: String
        let question: String
        /// Les réponses qui remontent ou restent au même niveau : dites dans le bloc, leur trait n'a pas la place d'un mot.
        let renvois: [String]
        let etat: EtatBloc
        let decision: Bool
        let complication: Bool
        var mot: String? { etat.mot ?? (complication ? "À tout moment" : nil) }
        let large: Bool
    }
    struct Trait: Identifiable {
        let id: Int
        let points: [CGPoint]
        let retour: Bool
        let parcouru: Bool
        let libelle: String
        let place: CGRect
    }

    static let seul: CGFloat = 262, double: CGFloat = 150, ecart: CGFloat = 24, marge: CGFloat = 11, pastille: CGFloat = 26
    private(set) var noeuds: [Noeud] = []
    private(set) var cadres: [String: CGRect] = [:]
    private(set) var traits: [Trait] = []
    private(set) var taille: CGSize = .zero

    init(_ aide: Aide, session: Session?) {
        var s = Schema(aide)
        s.rangees = s.rangees.flatMap { r in stride(from: 0, to: r.count, by: 2).map { Array(r[$0..<min($0 + 2, r.count)]) } }
        s.disposer(aide) { _ in (1, 1) }
        let plan = Plan(aide)
        var rang: [String: Int] = [:]
        for (k, r) in s.rangees.enumerated() { for id in r { rang[id] = k } }

        // Deux réponses qui mènent au même bloc : un seul trait, leurs deux mots.
        struct Lien { let de: String; let vers: String; var mots: [String]; let sorte: Schema.Arete.Sorte }
        var liens: [Lien] = []
        for a in s.aretes {
            if let i = liens.firstIndex(where: { $0.de == a.de && $0.vers == a.vers }) {
                if !a.libelle.isEmpty { liens[i].mots.append(a.libelle) }
            } else { liens.append(Lien(de: a.de, vers: a.vers, mots: a.libelle.isEmpty ? [] : [a.libelle], sorte: a.sorte)) }
        }
        let avant = liens.filter { $0.sorte == .avant }

        // Les blocs, à leur taille.
        var hauteurs: [String: CGFloat] = [:]
        for r in s.rangees {
            for id in r {
                guard let b = aide.bloc(id) else { continue }
                let decision = b.nature == .decision, seul = r.count == 1
                let renvois: [String] = liens.filter { $0.de == id && $0.sorte != .avant && !$0.mots.isEmpty }.map { l in
                    l.mots.joined(separator: " ou ") + "\u{00A0}: " + (l.sorte == .retour ? "revenir à " : "aller à ") + (plan.numero(l.vers).map(String.init) ?? "la complication")
                }
                let n = Noeud(id: id, numero: plan.numero(id), titre: b.titre.isEmpty ? (decision ? "Décision" : "Étapes") : b.titre,
                              question: decision ? Schema.sansGras(b.question ?? "") : "", renvois: renvois, etat: EtatBloc(id, session, aide),
                              decision: decision, complication: s.complications.contains(id), large: seul)
                noeuds.append(n)
                hauteurs[id] = Self.hauteur(n)
            }
        }

        // Les couloirs des boucles : à gauche pour ce qui est à gauche, sinon à droite.
        let retours = liens.filter { $0.sorte == .retour }
        func aGauche(_ id: String) -> Bool { rang[id].map { s.rangees[$0].count > 1 && s.rangees[$0].first == id } ?? false }
        func aDroite(_ id: String) -> Bool { rang[id].map { s.rangees[$0].count > 1 && s.rangees[$0].first != id } ?? false }
        let gauche = retours.filter { (aGauche($0.de) && !aDroite($0.vers)) || (aGauche($0.vers) && !aDroite($0.de)) }
        let droite = retours.filter { r in !gauche.contains { $0.de == r.de && $0.vers == r.vers } }
        func place(_ n: Int) -> CGFloat { n == 0 ? 10 : 24 + CGFloat(n - 1) * 14 }
        let W = s.rangees.contains { $0.count > 1 } ? Self.double * 2 + Self.ecart : Self.seul
        let g = place(gauche.count), axe = g + W / 2

        // Les rangées, de haut en bas : entre deux, la place du trait et de ses mots.
        func largeurMot(_ vers: String) -> CGFloat {
            let l = (rang[vers].map { s.rangees[$0].count == 1 } ?? true) ? Self.seul : Self.double
            return l / CGFloat(max(1, avant.filter { $0.vers == vers && !$0.mots.isEmpty }.count)) - 6
        }
        func tailleMot(_ l: Lien) -> CGSize {
            l.mots.isEmpty ? .zero : Self.mesure(l.mots.joined(separator: " ou "), 13, .semibold, largeurMot(l.vers) - 12)
        }
        var y: CGFloat = 8
        var bas: [CGFloat] = []
        for (k, r) in s.rangees.enumerated() {
            if k > 0 { y += 40 + (avant.filter { rang[$0.vers] == k }.map { tailleMot($0).height }.max() ?? 0) }
            let l = r.count == 1 ? Self.seul : Self.double
            var x = axe - (CGFloat(r.count) * l + CGFloat(r.count - 1) * Self.ecart) / 2
            var h: CGFloat = 0
            for id in r {
                cadres[id] = CGRect(x: x, y: y, width: l, height: hauteurs[id] ?? 48)
                h = max(h, hauteurs[id] ?? 48)
                x += l + Self.ecart
            }
            y += h
            bas.append(y)
        }
        taille = CGSize(width: g + W + place(droite.count), height: y + 8)

        // Les traits, à angle droit, sans traverser un bloc.
        let chemin = session?.chemin.map(\.bloc) ?? []
        let faits = Set(zip(chemin, chemin.dropFirst()).map { "\($0)>\($1)" })
        for l in liens {
            guard let p = cadres[l.de], let q = cadres[l.vers], let rp = rang[l.de], let rq = rang[l.vers] else { continue }
            var pts: [CGPoint] = [], cadre = CGRect.zero
            switch l.sorte {
            case .avant:
                func part(_ L: [Lien], _ cle: (Lien) -> String) -> CGFloat {
                    let t = L.sorted { (cadres[cle($0)]?.midX ?? 0) < (cadres[cle($1)]?.midX ?? 0) }
                    let i = t.firstIndex { $0.de == l.de && $0.vers == l.vers } ?? 0
                    return CGFloat(i + 1) / CGFloat(t.count + 1)
                }
                let x1 = p.minX + p.width * part(avant.filter { $0.de == l.de }) { $0.vers }
                let x2 = q.minX + q.width * part(avant.filter { $0.vers == l.vers }) { $0.de }
                let mot = tailleMot(l), y1 = bas[rp] + 12, y2 = q.minY - 16 - mot.height
                let entre = s.rangees[(rp + 1)..<max(rp + 1, rq)].flatMap { $0 }.compactMap { cadres[$0] }
                pts = [CGPoint(x: x1, y: p.maxY), CGPoint(x: x1, y: y1)]
                if entre.isEmpty { pts += [CGPoint(x: x2, y: y1)] } else {
                    let bords = entre.flatMap { [$0.minX - Self.ecart / 2, $0.maxX + Self.ecart / 2] }
                    let libres = ([x1, x2] + bords).filter { x in !entre.contains { x > $0.minX - 5 && x < $0.maxX + 5 } }
                    let x = libres.min { abs($0 - x1) + abs($0 - x2) < abs($1 - x1) + abs($1 - x2) } ?? x1
                    pts += [CGPoint(x: x, y: y1), CGPoint(x: x, y: y2 - 6), CGPoint(x: x2, y: y2 - 6)]
                }
                pts.append(CGPoint(x: x2, y: q.minY))
                if mot != .zero { cadre = CGRect(x: x2 - mot.width / 2 - 6, y: y2, width: mot.width + 12, height: mot.height) }
            case .retour:
                let k = gauche.firstIndex { $0.de == l.de && $0.vers == l.vers }
                let y1 = p.minY + p.height * 0.62, y2 = q.minY + q.height * 0.4
                if let k {
                    let x = g - 14 - CGFloat(k) * 14
                    pts = [CGPoint(x: p.minX, y: y1), CGPoint(x: x, y: y1), CGPoint(x: x, y: y2), CGPoint(x: q.minX, y: y2)]
                } else {
                    let x = g + W + 14 + CGFloat(droite.firstIndex { $0.de == l.de && $0.vers == l.vers } ?? 0) * 14
                    pts = [CGPoint(x: p.maxX, y: y1), CGPoint(x: x, y: y1), CGPoint(x: x, y: y2), CGPoint(x: q.maxX, y: y2)]
                }
            case .laterale:
                let versDroite = q.midX > p.midX, h = min(p.midY, q.midY)
                pts = [CGPoint(x: versDroite ? p.maxX : p.minX, y: h), CGPoint(x: versDroite ? q.minX : q.maxX, y: h)]
            }
            traits.append(Trait(id: traits.count, points: pts, retour: l.sorte == .retour, parcouru: faits.contains("\(l.de)>\(l.vers)"),
                                libelle: l.sorte == .avant ? l.mots.joined(separator: " ou ") : "", place: cadre))
        }
        // Le chemin parcouru se dessine en dernier : un trait gris ne le recouvre pas.
        traits.sort { !$0.parcouru && $1.parcouru }
    }

    /// Un bloc large porte son nom à côté du numéro ; un bloc étroit, dessous.
    private static func hauteur(_ n: Noeud) -> CGFloat {
        let l = (n.large ? seul : double) - 2 * marge
        var h = n.large ? max(pastille, mesure(n.titre, 15, .semibold, l - pastille - 8).height)
                        : pastille + 6 + mesure(n.titre, 15, .semibold, l).height
        if !n.question.isEmpty { h += 5 + mesure(n.question, 14, .regular, l).height }
        for r in n.renvois { h += 4 + mesure(r, 13, .regular, l).height }
        if let m = n.mot { h += 5 + mesure(m, 13, .semibold, l).height }
        return h + 2 * marge
    }

    private static func mesure(_ t: String, _ corps: CGFloat, _ poids: Font.Weight, _ l: CGFloat) -> CGSize {
        #if canImport(UIKit)
        let f = UIFont.systemFont(ofSize: corps, weight: poids == .semibold ? .semibold : .regular)
        #else
        let f = NSFont.systemFont(ofSize: corps, weight: poids == .semibold ? .semibold : .regular)
        #endif
        let r = (t as NSString).boundingRect(with: CGSize(width: max(20, l), height: .greatestFiniteMagnitude),
                                             options: [.usesLineFragmentOrigin, .usesFontLeading], attributes: [.font: f], context: nil)
        return CGSize(width: ceil(r.width) + 1, height: ceil(r.height) + 1)
    }
}

/// LE SCHÉMA : l'organigramme, traits à angle droit, pleins vers le bas, en tirets pour une boucle ; le chemin parcouru à
/// l'encre et plus épais. Il se déplace et s'agrandit comme la Page (`Planche`, A2042). Toucher un bloc ouvre son aperçu.
struct SchemaAide: View {
    let aide: Aide
    let session: Session?
    let toucher: (String) -> Void
    @State private var planche = Planche()
    private struct Signature: Hashable { let aide: Aide; let bloc: String?; let chemin: [String]; let coches: Set<String> }

    var body: some View {
        let p = PoseSchema(aide, session: session), ici = session?.passageCourant?.bloc
        let _ = regler(p)
        PlancheVue(planche: planche, monBloc: ici,
                   signature: Signature(aide: aide, bloc: ici, chemin: session?.chemin.map(\.bloc) ?? [], coches: session?.coches ?? [])) {
            DessinSchema(pose: p, toucher: toucher).dynamicTypeSize(.large)
        }
    }

    /// Posé avant que la planche existe : sa première pose en dépend.
    private func regler(_ p: PoseSchema) {
        planche.ajusteMax = 1
        planche.entiereSiPossible = true
        planche.maximum = 4
        planche.lecture = { l, v in min(1.2, (v.width - 40) / max(1, l)) }
        planche.reperes = Dictionary(uniqueKeysWithValues: p.cadres.map { (Planche.Cible.bloc($0.key), $0.value) })
        planche.toucher = toucher
    }
}

struct DessinSchema: View {
    let pose: PoseSchema
    var toucher: ((String) -> Void)? = nil

    var body: some View {
        // Des tracés, pas un `Canvas` : agrandi sur iPhone, il dépassait la plus grande image du système et ne dessinait plus
        // rien (31/12, aucun trait entre les blocs).
        ZStack(alignment: .topLeading) {
            ForEach(pose.traits) { t in
                let c = t.parcouru ? Color.Contrat.ink : Color.Contrat.ink3
                TraitSchema(points: t.points)
                    .stroke(c, style: StrokeStyle(lineWidth: t.parcouru ? 3 : 1.6, lineCap: .butt, lineJoin: .round, dash: t.retour ? [5, 4] : []))
                PointeSchema(points: t.points).fill(c)
            }
            ForEach(pose.traits.filter { !$0.libelle.isEmpty }) { t in
                Text(t.libelle).font(.uiFixe(13, .semibold)).foregroundStyle(Color.Contrat.ink2)
                    .multilineTextAlignment(.center)
                    .frame(width: t.place.width, height: t.place.height)
                    .background(Color.Contrat.amb)
                    .offset(x: t.place.minX, y: t.place.minY)
            }
            ForEach(pose.noeuds, id: \.id) { n in
                if let r = pose.cadres[n.id] {
                    NoeudSchema(noeud: n)
                        .frame(width: r.width, height: r.height)
                        .offset(x: r.minX, y: r.minY)
                        .accessibilityAction { toucher?(n.id) }
                }
            }
        }
        .frame(width: pose.taille.width, height: pose.taille.height, alignment: .topLeading)
    }
}

struct TraitSchema: Shape {
    let points: [CGPoint]
    func path(in _: CGRect) -> Path {
        var p = Path()
        guard points.count > 1, let fin = points.last else { return p }
        // Le trait s'arrête au talon de la flèche.
        let d = PointeSchema.sens(points)
        p.addLines(points.dropLast() + [CGPoint(x: fin.x - d.dx * 7, y: fin.y - d.dy * 7)])
        return p
    }
}

struct PointeSchema: Shape {
    let points: [CGPoint]
    static func sens(_ pts: [CGPoint]) -> CGVector {
        guard let b = pts.last, let a = pts.dropLast().last(where: { abs($0.x - b.x) + abs($0.y - b.y) > 0.5 }) else { return CGVector(dx: 0, dy: 1) }
        return abs(b.x - a.x) > abs(b.y - a.y) ? CGVector(dx: b.x > a.x ? 1 : -1, dy: 0) : CGVector(dx: 0, dy: b.y > a.y ? 1 : -1)
    }
    func path(in _: CGRect) -> Path {
        var p = Path()
        guard let f = points.last else { return p }
        let d = Self.sens(points)
        p.move(to: f)
        p.addLine(to: CGPoint(x: f.x - d.dx * 9 - d.dy * 5, y: f.y - d.dy * 9 + d.dx * 5))
        p.addLine(to: CGPoint(x: f.x - d.dx * 9 + d.dy * 5, y: f.y - d.dy * 9 - d.dx * 5))
        p.closeSubpath()
        return p
    }
}

struct NoeudSchema: View {
    let noeud: PoseSchema.Noeud

    var body: some View {
        let e = noeud.etat, ici = e.sorte == .ici
        let r: CGFloat = 18, petit: CGFloat = noeud.decision ? 5 : 18
        let forme = UnevenRoundedRectangle(topLeadingRadius: r, bottomLeadingRadius: petit, bottomTrailingRadius: r, topTrailingRadius: petit)
        let pose = noeud.large ? AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 8)) : AnyLayout(VStackLayout(alignment: .leading, spacing: 6))
        VStack(alignment: .leading, spacing: 5) {
            pose {
                Group {
                    if let n = noeud.numero { Text("\(n)").monospacedDigit() } else { Image(systemName: "bolt.fill") }
                }
                .font(.uiFixe(14, .bold)).foregroundStyle(noeud.complication && e.sorte == .jamais ? Color.Contrat.warn : e.chiffre)
                .frame(width: PoseSchema.pastille, height: PoseSchema.pastille)
                .background(noeud.complication && e.sorte == .jamais ? Color.Contrat.warnSoft : e.fond, in: .rect(cornerRadius: 8))
                Text(noeud.titre).font(.uiFixe(15, .semibold)).foregroundStyle(Color.Contrat.ink).fixedSize(horizontal: false, vertical: true)
            }
            if !noeud.question.isEmpty {
                Text(noeud.question).font(.uiFixe(14, .regular)).foregroundStyle(Color.Contrat.ink2).fixedSize(horizontal: false, vertical: true)
            }
            ForEach(noeud.renvois, id: \.self) { t in
                Text(t).font(.uiFixe(13, .regular)).foregroundStyle(Color.Contrat.ink2).fixedSize(horizontal: false, vertical: true)
            }
            if let m = noeud.mot { Text(m).font(.uiFixe(13, .semibold)).foregroundStyle(e.encre).fixedSize(horizontal: false, vertical: true) }
        }
        .multilineTextAlignment(.leading)
        .padding(PoseSchema.marge)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(ici ? Color.Contrat.primarySoft : Color.Contrat.work, in: forme)
        .overlay {
            if ici { forme.strokeBorder(Color.Contrat.act, lineWidth: 3) }
            else if noeud.complication { forme.strokeBorder(Color.Contrat.warnLine, style: StrokeStyle(lineWidth: 1.5, dash: [4, 3])) }
            else { forme.strokeBorder(Color.Contrat.lineStrong, lineWidth: 1) }
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityHint("Voir l’aperçu")
    }
}

/// Le schéma entier, réduit à la largeur donnée : on le regarde, un toucher ouvre la vue d'ensemble.
struct SchemaReduit: View {
    let aide: Aide
    @State private var place: CGFloat = 0
    var body: some View {
        let p = PoseSchema(aide, session: nil), t = p.taille
        let z = place > 0 ? min(1, place / max(1, t.width)) : 0.8
        Color.clear
            .frame(maxWidth: .infinity).frame(height: t.height * z)
            .overlay(alignment: .top) {
                DessinSchema(pose: p).scaleEffect(z, anchor: .topLeading)
                    .frame(width: t.width * z, height: t.height * z, alignment: .topLeading)
            }
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { place = $0 }
            .allowsHitTesting(false)
    }
}
