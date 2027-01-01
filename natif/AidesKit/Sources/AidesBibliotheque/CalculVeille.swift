import Foundation
import AidesModele

/// Ce que l'état de la veille donne, une fois confronté aux éléments d'aujourd'hui : termes en vigueur, périmètre d'un
/// protocole, parutions à montrer. Un calcul refait à chaque changement ; ses résultats se gardent le temps d'un dessin.
public final class CalculVeille {
    public let v: EtatVeille
    /// Les gestes de mes bibliothèques ; nil sans compte.
    public let equipe: EquipeVeille?
    let maintenant: Date
    /// Les éléments validés que l'on peut modifier (`veilleEls`), les aides d'abord.
    public let els: [ElementVeille]
    private var revendique: [String: [Terme]] = [:]
    private var perimetres: [String: Perimetre?] = [:]

    public init(_ v: EtatVeille, _ els: [ElementVeille], equipe: EquipeVeille? = nil, maintenant: Date = .now) {
        self.v = v; self.els = els; self.equipe = equipe; self.maintenant = maintenant
    }

    public enum Mode: String, Sendable { case auto, main = "man", non = "off" }
    /// `veilleMode`.
    public func mode(_ id: String) -> Mode {
        switch v.reglages[id] { case .pasDeVeille: .non; case .aLaMain: .main; default: .auto }
    }
    public var suivis: [ElementVeille] { els.filter { mode($0.id) != .non } }

    // MARK: - Le périmètre d'un protocole

    struct Terme { var t: String, tn: [String], d: Double }
    public enum EtatSujet: String, Sendable { case ok, exclu, aucun, voisin, large }
    /// Un sujet, son terme, et pourquoi il est suivi ou non.
    public struct Rangee: Sendable, Equatable {
        public var s: String, k: String, t: String
        public var etat: EtatSujet
        public var inconnu: Bool, choisi: Bool
        /// Le voisin qui suit déjà ce terme, et le terme qui le fait retirer.
        public var voisin = "", par = ""
    }
    public struct Perimetre: Sendable, Equatable { public var rangees: [Rangee]; public var termes: [String] }

    static func corrections(_ r: EtatVeille.Reglage?) -> [String: String] { if case .sujets(let d, _, _) = r { d } else { [:] } }

    /// `veilleSjClaims` : ce qu'un élément suit déjà.
    private func claims(_ N: ElementVeille) -> [Terme] {
        if let c = revendique[N.id] { return c }
        let r: [Terme]
        switch v.reglages[N.id] {
        case .pasDeVeille: r = []
        case .aLaMain(let t): r = t.map { Terme(t: $0, tn: [], d: 0) }
        default:
            let d = Self.corrections(v.reglages[N.id])
            if let c = v.trouves[N.id], !c.sj.isEmpty, c.sk == Veille.cleSujets(N.sujets) {
                r = c.sj.compactMap { x in
                    let o = d[Veille.cleSujet(x.s)] ?? ""
                    if o == "-" { return nil }
                    if o.hasPrefix("T:") { return Terme(t: String(o.dropFirst(2)), tn: [], d: 0) }
                    return x.t.isEmpty ? nil : Terme(t: x.t, tn: x.tn, d: x.d)
                }
            } else { r = (v.trouves[N.id]?.a ?? []).map { Terme(t: $0, tn: [], d: v.trouves[N.id]?.ad ?? 0) } }
        }
        revendique[N.id] = r
        return r
    }

    /// `veilleSjEffOf` : les sujets d'un protocole après les corrections et les bornes ; nil quand il n'est pas suivi par sujets.
    public func perimetre(_ e: ElementVeille) -> Perimetre? {
        if let p = perimetres[e.id] { return p }
        let p: Perimetre?
        switch v.reglages[e.id] { case .pasDeVeille, .aLaMain: p = nil; default: p = perimetre(e, Self.corrections(v.reglages[e.id])) }
        perimetres[e.id] = .some(p)
        return p
    }
    /// Le même, avec des corrections en cours d'édition.
    public func perimetre(_ e: ElementVeille, _ d: [String: String]) -> Perimetre? {
        guard !e.sujets.isEmpty, let c = v.trouves[e.id], !c.sj.isEmpty, c.sk == Veille.cleSujets(e.sujets) else { return nil }
        let voisins = els.filter { $0.id != e.id && ($0.bibliotheque ?? "") == (e.bibliotheque ?? "") }.map { (id: $0.id, n: $0.nom, c: claims($0)) }.filter { !$0.c.isEmpty }
        return Self.bornes(c.sj, d, voisins, moi: e.id)
    }

    /// `veilleSjEff` : un terme déjà suivi par un voisin, ou plus large qu'un autre, est retiré — à un seul des deux (A1304).
    static func bornes(_ rows: [EtatVeille.Sujet], _ d: [String: String], _ voisins: [(id: String, n: String, c: [Terme])], moi: String) -> Perimetre {
        func eg(_ a: String, _ b: String) -> Bool { a.lowercased() == b.lowercased() }
        struct X { var r: Rangee; var o: String; var tn: [String]; var d: Double }
        let R = rows.map { r -> X in
            let k = Veille.cleSujet(r.s), o = d[k] ?? "", rep = o.hasPrefix("T:")
            return X(r: Rangee(s: r.s, k: k, t: rep ? String(o.dropFirst(2)) : r.t, etat: .ok, inconnu: r.inconnu, choisi: o == "+" || rep), o: o, tn: rep ? [] : r.tn, d: rep ? 0 : r.d)
        }
        func plusAncien(_ id: String, _ c: Terme, _ x: X) -> Bool { c.d != x.d ? c.d < x.d : !EtatVeille.avant(moi, id) }
        let out = R.enumerated().map { i, x -> Rangee in
            var y = x.r
            if x.o == "-" { y.etat = .exclu; return y }
            if y.t.isEmpty { y.etat = .aucun; return y }
            if y.choisi { return y }
            for V in voisins { for c in V.c where (eg(c.t, y.t) && plusAncien(V.id, c, x)) || Veille.englobe(x.tn, c.tn) {
                y.etat = .voisin; y.voisin = V.n; y.par = c.t; return y
            } }
            if let z = R.enumerated().first(where: { $0.offset != i && $0.element.o != "-" && !$0.element.r.t.isEmpty && Veille.englobe(x.tn, $0.element.tn) }) {
                y.etat = .large; y.par = z.element.r.t
            }
            return y
        }
        var termes: [String] = []
        for x in out where x.etat == .ok && !termes.contains(where: { eg($0, x.t) }) { termes.append(x.t) }
        return Perimetre(rangees: out, termes: Array(termes.prefix(12)))
    }

    // MARK: - Les termes en vigueur

    /// `veilleOu` : suivi par la réunion de ses sujets.
    public func parSujets(_ e: ElementVeille) -> Bool { !(perimetre(e)?.termes ?? []).isEmpty }
    /// `veilleTermsOf` ; vide : aucun terme encore (ou pas de veille).
    public func termes(_ e: ElementVeille) -> [String] {
        switch v.reglages[e.id] {
        case .pasDeVeille: return []
        case .aLaMain(let t): return t
        default:
            if let p = perimetre(e), !p.termes.isEmpty { return p.termes }
            return v.trouves[e.id]?.a ?? []
        }
    }
    public func requete(_ e: ElementVeille, _ t: [String]) -> String {
        Veille.requete(t, toutes: v.toutes, suivies: v.suivies, parmi: v.societes, ou: parSujets(e))
    }
    public func cleAuto(_ e: ElementVeille) -> String { Veille.cleAuto(titre: e.titre, sources: e.sources) }
    /// `veilleParIa` : le terme a été écrit par l'IA d'après le titre.
    public func ecritParIA(_ e: ElementVeille) -> Bool {
        guard let c = v.trouves[e.id] else { return false }
        return c.parIA && !c.a.isEmpty && mode(e.id) == .auto && !parSujets(e)
    }
    /// `veilleCause` : pourquoi un élément n'a pas de terme ; nil s'il n'y a rien à en dire.
    public func cause(_ e: ElementVeille) -> String? {
        guard let c = v.trouves[e.id], !parSujets(e), mode(e.id) == .auto, c.ak == cleAuto(e), c.a.isEmpty else { return nil }
        switch c.r {
        case "mots": return "son titre n’a pas de mot à chercher"
        case "rare": return "PubMed connaît trop peu d’articles avec les mots de son titre"
        case "flou": return "les articles trouvés d’après son titre parlent de sujets différents"
        default: return "aucun terme sûr trouvé d’après son titre"
        }
    }

    /// Les sections de la page « Éléments suivis » (`veilleElSec`).
    public enum Section: String, Sendable, CaseIterable {
        case aRegler, auto, main, non
        public var mot: String { switch self { case .aRegler: "À régler"; case .auto: "Automatique"; case .main: "À la main"; case .non: "Pas de veille" } }
    }
    public func section(_ e: ElementVeille) -> Section {
        let m = mode(e.id)
        if m == .non { return .non }
        if !termes(e).isEmpty { return m == .main ? .main : .auto }
        return m == .main || cause(e) != nil ? .aRegler : .auto
    }
    /// `veilleElSub`, sans la bibliothèque.
    public func detail(_ e: ElementVeille) -> String {
        let t = termes(e)
        switch section(e) {
        case .non: return e.estAide ? "Aide" : "Protocole"
        case .aRegler: return cause(e).map { $0.prefix(1).uppercased() + $0.dropFirst() } ?? "Aucun terme écrit"
        default: return t.isEmpty ? "À la prochaine recherche" : (parSujets(e) ? "Par sujets : " : ecritParIA(e) ? "Écrit par l’IA : " : "") + t.joined(separator: ", ")
        }
    }

    // MARK: - Les parutions

    /// Une parution et les éléments qu'elle concerne ; elle n'apparaît qu'une fois.
    public struct Ligne: Sendable, Identifiable {
        public var id: String, p: Parution, els: [ElementVeille], flux: Veille.Flux?
    }

    /// `veilleFxPour` : parue depuis la validation, et son titre rejoint celui de l'élément.
    func rejoint(_ e: ElementVeille, _ k: String, _ p: Parution) -> Bool {
        let depuis = String(Veille.depuis(e.valideLe, maintenant: maintenant).prefix(7)).replacingOccurrences(of: "/", with: "-")
        let d = p.date.count == 4 ? p.date + "-12" : p.date
        if !d.isEmpty && d < depuis { return false }
        if k.hasPrefix("fx:has:") { return Veille.rejointFr(Veille.motsFrancais(e.titre), p.titre) }
        let t = termes(e)
        return (parSujets(e) ? t : Array(t.prefix(1))).contains { Veille.rejointEn($0, p.titre) }
    }

    /// `veilleItems(tous)` : par importance, la plus récente d'abord.
    public private(set) lazy var toutes: [Ligne] = {
        var par: [String: Ligne] = [:]
        for e in suivis { for k in v.trouves[e.id]?.ids ?? [] {
            guard let p = v.parutions[k] else { continue }
            par[k, default: Ligne(id: k, p: p, els: [], flux: nil)].els.append(e)
        } }
        for k in v.flux where par[k] == nil {
            guard let p = v.parutions[k], let f = Veille.Flux.de(k), v.suivies.contains(f.societe) else { continue }
            par[k] = Ligne(id: k, p: p, els: suivis.filter { rejoint($0, k, p) }, flux: f)
        }
        let rangs = Dictionary(uniqueKeysWithValues: RangVeille.allCases.enumerated().map { ($1, $0) })
        return par.values.sorted { a, b in
            let x = rangs[a.p.rang]!, y = rangs[b.p.rang]!
            if x != y { return x < y }
            return a.p.date != b.p.date ? a.p.date > b.p.date : EtatVeille.avant(a.id, b.id)
        }
    }()
    /// Celles qu'un élément rejoint.
    public var lignes: [Ligne] { toutes.filter { !$0.els.isEmpty } }

    /// La source écrite sur la parution (`veilleSrc`).
    public func source(_ l: Ligne) -> String {
        if let f = l.flux { return f.nom }
        return v.societes.first { !$0.ta.isEmpty && $0.ta == l.p.revue }?.nom ?? "PubMed"
    }

    // MARK: - Ce qu'on en a fait

    /// L'état effectif (`veilleEff`) : le geste le plus récent, le mien ou celui de l'équipe. `lib` : décidé par un éditeur de
    /// cette bibliothèque — on dit où, jamais qui.
    public struct Effectif: Sendable, Equatable { public var s: EtatVeille.Issue; public var a: Double; public var enAvant: Bool; public var lib: String? }
    public func effectif(_ l: Ligne) -> Effectif {
        let m = v.marques[l.id] ?? .init()
        if let e = equipe?.decide(EquipeVeille.bibliotheques(l.els), l.id), e.a > m.a { return Effectif(s: e.s, a: e.a, enAvant: m.enAvant, lib: e.lib) }
        return Effectif(s: m.s, a: m.a, enAvant: m.enAvant, lib: nil)
    }
    public enum Onglet: String, Sendable, CaseIterable { case lire, enAvant = "star", lues, ecartees = "ecart" }
    /// `veilleTab`. « Le reste » (lettre, éditorial, cas clinique) est écarté d'office, et retrouvable.
    public func dans(_ l: Ligne, _ o: Onglet) -> Bool {
        let s = effectif(l)
        switch o {
        case .enAvant: return s.enAvant && s.s != .ecartee
        case .lues: return s.s == .lue || s.s == .confronter
        case .ecartees: return s.s == .ecartee || (s.s == .rien && l.p.rang == .reste)
        case .lire: return s.s == .remise || (s.s == .rien && l.p.rang != .reste)
        }
    }
    /// Les parutions d'un onglet ; `de` : celles d'un seul élément. « À lire » ne montre que ce qu'un élément rejoint (`veilleFiltre`).
    public func liste(_ o: Onglet, de id: String? = nil) -> [Ligne] {
        (o == .lire ? lignes : toutes).filter { l in dans(l, o) && (id.map { i in l.els.contains { $0.id == i } } ?? true) }
    }
    /// « HAS, autres sujets » (A948) : ce qu'aucun élément ne rejoint, à lire, par source.
    public func autresSujets(_ f: Veille.Flux) -> [Ligne] { toutes.filter { $0.flux == f && $0.els.isEmpty && dans($0, .lire) } }
    /// `veilleN` : zéro tant que la veille est éteinte ou en pause.
    public var aLire: Int { v.active && !v.enPause(Suivi.aujourdhui(maintenant)) ? liste(.lire).count : 0 }

    public var regles: [ElementVeille] { suivis.filter { !termes($0).isEmpty } }
}
