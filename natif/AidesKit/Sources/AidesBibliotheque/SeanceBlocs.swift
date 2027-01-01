import Foundation
#if canImport(CoreGraphics)
import CoreGraphics
#endif
import Observation
import AidesModele

// ÉCRIRE UN PROTOCOLE PAR BLOCS (A2044) : la séance. Le Markdown du brouillon est la seule source ; un bloc s'ouvre sur
// place, les autres restent rendus comme en lecture. Tout calcul sur le texte est une fonction pure du noyau
// (`BlocsMarkdown`, `EcritureBloc`), comparée à la PWA ou testée.

public typealias MD = EditionMarkdown

/// Où est chaque chose d'un bloc fermé, dans la page (`named("ecrire")`) : le glisser y cherche sa place. Une classe que
/// rien n'observe, tenue par bloc.
@MainActor public final class ReleveBloc {
    public struct Puce {
        public var k: Int, rect: CGRect, derniere: Bool
        public init(k: Int, rect: CGRect, derniere: Bool) { self.k = k; self.rect = rect; self.derniere = derniere }
    }
    public var bloc: CGRect = .zero
    public var puces: [Int: Puce] = [:]
    public var medias: [MD.LieuMedia: CGRect] = [:]
    public var cases: [[Int]: CGRect] = [:]
}

@MainActor @Observable
public final class SeanceBlocs {
    /// Le bloc ouvert : ses lignes, et ce qui l'entoure. `rang` : celui qu'il a, ou qu'il aurait, parmi les blocs.
    public struct Ouvert {
        public var avant: [String], src: String, apres: [String], rang: Int
        public var habit: MD.Habit, champ: String
        /// La sélection à poser dans le champ, et le numéro de cette écriture (le champ ne la reprend qu'une fois).
        public var de = 0, a = 0
        public var ecriture = 0
        /// Où le doigt a touché : le curseur s'y pose à l'ouverture.
        public var point: CGPoint?
    }
    public struct Rangee: Identifiable, Equatable {
        public var id: String, i: Int, src: String, genre: MD.Genre, ouvert = false
    }

    public let ed: EditeurProtocole
    public private(set) var ouvert: Ouvert?
    /// Les blocs choisis : un média, un tableau ou un filet touché ; plusieurs, en sélection.
    public var choisis: Set<Int> = []
    public var plusieurs = false
    /// La mise en forme (« Aa ») ouverte au-dessus de la barre.
    public var forme = false
    /// La sélection en cours dans le champ (unités UTF-16 du champ), pour la barre.
    public private(set) var selDe = 0
    public private(set) var selA = 0
    /// Un numéro qui change demande au champ de prendre, ou de lâcher, le clavier.
    public private(set) var clavier = 0
    public private(set) var veutClavier = false
    /// La largeur qu'on tire d'une image, avant de l'écrire.
    public var essaiLargeur: (i: Int, pct: Int)?
    public var annonce: String?
    /// Le bloc à montrer (plan, relecture, ↶).
    public var montrer: String?

    @ObservationIgnored private var releves: [String: ReleveBloc] = [:]
    @ObservationIgnored private var cache: (cle: String, rangees: [Rangee])?

    /// À côté du PDF (A2210) : la ligne où va le prochain passage, quand aucun bloc n'est ouvert, et celle qu'on vient de montrer.
    public internal(set) var cibleTenue: CibleAtelier?
    public var eclair: Int?
    @ObservationIgnored var origines: (cle: String, par: [Int: [OrigineLigne]])?

    public init(_ ed: EditeurProtocole) { self.ed = ed }

    public var texte: String { ed.brouillon.texte }

    // MARK: - Les rangées

    /// Les blocs à dessiner. Le bloc ouvert garde toujours l'identité « ouvert » : passer d'un bloc à l'autre garde le même
    /// champ, donc le clavier.
    public var rangees: [Rangee] {
        let o = ouvert
        let cle = o.map { "\($0.avant.count)|\($0.apres.count)|\($0.rang)|" } ?? "-"
        // Le bloc ouvert change à chaque frappe, les autres non : la clé porte ce qui l'entoure.
        let corps = o.map { $0.avant.joined(separator: "\n") + "\u{1}" + $0.apres.joined(separator: "\n") } ?? texte
        if let c = cache, c.cle == cle + corps { return c.rangees }
        var vus: [Int: Int] = [:], out: [Rangee] = []
        func poser(_ b: String, _ base: Int) {
            for (j, p) in MD.plages(b).enumerated() {
                let s = MD.source(b, p), h = s.hashValue
                vus[h, default: 0] += 1
                out.append(Rangee(id: "\(h)-\(vus[h]!)", i: base + j, src: s, genre: p.genre))
            }
        }
        if let o {
            poser(o.avant.joined(separator: "\n"), 0)
            out.append(Rangee(id: "ouvert", i: o.rang, src: "", genre: .p, ouvert: true))
            poser(o.apres.joined(separator: "\n"), o.rang + 1)
        } else { poser(texte, 0) }
        cache = (cle + corps, out)
        let ids = Set(out.map(\.id))
        releves = releves.filter { ids.contains($0.key) }
        return out
    }
    public func releve(_ id: String) -> ReleveBloc {
        if let r = releves[id] { return r }
        let r = ReleveBloc(); releves[id] = r; return r
    }

    // MARK: - Ouvrir, fermer

    /// Un bloc qui s'écrit s'ouvre ; un média, un tableau ou un filet se choisit (A1258).
    public func toucher(_ i: Int, point: CGPoint? = nil) {
        if plusieurs { basculer(i); return }
        let i = fermer(garde: i)
        let R = MD.plages(texte)
        guard R.indices.contains(i) else { return }
        let g = R[i].genre
        if g.media || g == .tbl || g == .hr { choisis = [i]; lacher(); return }
        ouvrir(i, point: point)
    }
    public func ouvrir(_ i: Int, _ de: Int? = nil, _ a: Int? = nil, point: CGPoint? = nil) {
        let R = MD.plages(texte), L = MD.decoupe(texte)
        guard R.indices.contains(i) else { return }
        choisis = []
        poser(avant: Array(L[0..<R[i].a]), MD.source(texte, R[i]), apres: Array(L[R[i].e...]), rang: i, de, a, point: point)
        prendre()
    }
    /// Un paragraphe neuf, sous le bloc `i` (-1 : en tête). Il n'est écrit que s'il porte quelque chose.
    public func neuf(apres i: Int, _ src: String = "") {
        fermer()
        let R = MD.plages(texte), L = MD.decoupe(texte), k = min(i, R.count - 1)
        let ln = k >= 0 ? R[k].e : 0
        poser(avant: Array(L[0..<ln]), src, apres: Array(L[ln...]), rang: k + 1, nil, nil)
        choisis = []
        if !src.isEmpty { ecrire(geste: true) }
        prendre()
    }
    private func poser(avant: [String], _ src: String, apres: [String], rang: Int, _ de: Int?, _ a: Int?, point: CGPoint? = nil) {
        let (h, c) = MD.ouvrir(src)
        // La source telle que le champ la rend (A2083). « > [!warn] texte » sur une ligne s'ouvre comme
        // « > [!warn] / > texte » : les places du curseur se comptent dans cette forme. Gardée telle quelle, « À la ligne »
        // sans avoir rien tapé coupait deux lettres trop loin, et fermait l'app à la fin du texte. Écrite au premier geste.
        let src = h.nature == .q ? h.source(c) : src
        let fin = src.utf16.count
        let x = h.versChamp(de ?? fin, c), y = h.versChamp(a ?? de ?? fin, c)
        ouvert = Ouvert(avant: avant, src: src, apres: apres, rang: rang, habit: h, champ: c, de: x, a: y,
                        ecriture: (ouvert?.ecriture ?? derniere) + 1, point: point)
        derniere = ouvert!.ecriture
        selDe = x; selA = y
    }
    @ObservationIgnored private var derniere = 0

    /// Referme le bloc ouvert ; un bloc vide part. Rend le rang qu'a, après, le bloc de rang `i`.
    @discardableResult public func fermer(garde i: Int = 0) -> Int {
        guard let o = ouvert else { return i }
        defer { ed.suivreLesSources(fin: true) }   // A2210
        // Un titre, une puce ou un encadré sans rien d'écrit ne laisse pas son marqueur dans le texte.
        let vide = MD.sansTexte(o.src)
        if vide, !o.src.isEmpty { ed.frappe(MD.assembler(o.avant, "", o.apres).texte, depuis: ed.brouillon) }
        ouvert = nil; forme = false
        return vide && i > o.rang ? i - 1 : i
    }
    public func termine() { fermer(); choisis = []; plusieurs = false; lacher() }
    /// Le vide de la page, touché en `p` (repère « ecrire ») : il referme le bloc ouvert (A1252) — sauf un toucher tombé sur
    /// ce bloc, ou, tant qu'il est vide, à un demi-doigt de lui. Sa ligne ne fait qu'une vingtaine de points : visée d'un
    /// peu trop bas, elle disparaissait sous le doigt.
    public func toucherLeVide(_ p: CGPoint) {
        if let o = ouvert {
            let c = releve("ouvert").bloc, m: CGFloat = o.champ.isEmpty ? 24 : 0
            if !c.isEmpty, c.insetBy(dx: -m, dy: -m).contains(p) { prendre(); return }
        }
        termine()
    }
    public func prendre() { veutClavier = true; clavier += 1 }
    public func lacher() { veutClavier = false; clavier += 1 }

    private func basculer(_ i: Int) { if choisis.contains(i) { choisis.remove(i) } else { choisis.insert(i) } }

    // MARK: - Écrire

    /// La frappe dans le champ : le texte montré devient la source ; un « ## » ou un « - » tapé change l'habit du bloc.
    public func frappe(_ champ: String, de: Int, a: Int) {
        guard var o = ouvert, champ != o.champ else { choisir(de, a); return }
        let src = o.habit.source(champ)
        let (h, c) = MD.ouvrir(src)
        let pos = o.habit.versSource(a, champ)
        o.src = src
        if h != o.habit || c != champ {
            o.habit = h; o.champ = c; o.a = h.versChamp(pos, c); o.de = o.a
            o.ecriture += 1; derniere = o.ecriture
            selDe = o.a; selA = o.a
        } else { o.champ = champ; selDe = de; selA = a }
        ouvert = o
        ecrire(geste: false)
        // Plusieurs blocs collés d'un coup : celui du curseur reste ouvert, les autres se rendent.
        if MD.plages(src).count > 1 { recouper(pos) }
    }
    public func choisir(_ de: Int, _ a: Int) { if selDe != de || selA != a { selDe = de; selA = a } }

    private func ecrire(geste: Bool) {
        guard let o = ouvert else { return }
        let t = MD.assembler(o.avant, o.src, o.apres).texte
        if geste { ed.modifier { $0.texte = t } } else { ed.frappe(t, depuis: ed.brouillon) }
    }
    /// Le bloc ouvert en contient plusieurs : on rouvre celui où est le curseur.
    private func recouper(_ pos: Int) {
        guard let o = ouvert else { return }
        let r = MD.assembler(o.avant, o.src, o.apres)
        let avantCurseur = (o.src as NSString).substring(to: min(pos, (o.src as NSString).length))
        let ln = r.a + MD.decoupe(avantCurseur).count - 1
        let R = MD.plages(r.texte)
        guard let i = R.lastIndex(where: { $0.a <= ln }) else { return }
        ouvert = nil
        if R[i].genre.media || R[i].genre == .tbl || R[i].genre == .hr { choisis = [i]; lacher() } else { ouvrir(i) }
    }
    /// Un geste sur la source du bloc ouvert.
    public func appliquer(_ s: Saisie?) {
        guard let s, let o = ouvert else { return }
        poser(avant: o.avant, s.texte, apres: o.apres, rang: o.rang, s.a, s.b)
        ecrire(geste: true)
        if MD.plages(s.texte).count > 1 { recouper(s.a) }
    }
    /// La sélection, dans la source du bloc ouvert.
    public var bornes: (a: Int, b: Int) {
        guard let o = ouvert else { return (0, 0) }
        return (o.habit.versSource(min(selDe, selA), o.champ), o.habit.versSource(max(selDe, selA), o.champ))
    }
    /// Remplace tout le corps, puis rouvre ou choisit le bloc `i`.
    public func corps(_ t: String, bloc i: Int?, ouvrirLe: Bool = false) {
        ouvert = nil; forme = false
        ed.modifier { $0.texte = t }
        guard let i else { choisis = []; return }
        if ouvrirLe { ouvrir(i) } else { choisis = [i]; lacher() }
    }

    // MARK: - Le clavier

    public enum Touche { case entree, aLaLigne, effacer, haut, bas, tab, tabArriere, echap, monterLigne, descendreLigne }
    /// Vrai : la touche est prise, le champ ne fait rien de plus.
    public func touche(_ t: Touche) -> Bool {
        guard let o = ouvert else { return false }
        let (a, b) = bornes
        switch t {
        case .entree:
            // Une ligne média (sa vignette) ne se coupe pas : la suite s'écrit après elle.
            switch MD.toucheEntree(o.src, a, b) {
            case .rien, .precedent: return true
            case .ecrire(let s): appliquer(s)
            case .couper(let c): couper(c)
            }
            return true
        case .aLaLigne:
            guard o.habit.nature != .h else { return true }
            let br = o.habit.nature == .list ? MD.alaLigne(o.src, a) : o.habit.nature == .q ? "\n> " : "\n"
            let s = (o.src as NSString).replacingCharacters(in: NSRange(location: a, length: b - a), with: br)
            appliquer(Saisie(texte: s, a: a + br.utf16.count, b: a + br.utf16.count))
            return true
        case .effacer:
            guard a == b, let k = MD.toucheEffacer(o.src, a) else { return false }
            switch k {
            case .ecrire(let s): appliquer(s)
            case .precedent: rejoindre()
            default: break
            }
            return true
        case .haut, .bas: return voisin(t == .haut ? -1 : 1)
        case .tab, .tabArriere:
            guard o.habit.nature == .list else { return t == .tab ? rattacher() : true }
            niveau(sortir: t == .tabArriere); return true
        case .echap: termine(); return true
        case .monterLigne, .descendreLigne:
            appliquer(MD.deplacer(o.src, a, b, t == .monterLigne ? -1 : 1)); return true
        }
    }
    private func couper(_ c: MD.Coupe) {
        guard let o = ouvert else { return }
        // Le bloc garde `garde`, `suite` s'ouvre dessous, `reste` redevient un bloc.
        let r = MD.assembler(o.avant, o.src, o.apres)
        let t = MD.scinder(r.texte, r.a, MD.decoupe(o.src).count, c)
        let L = MD.decoupe(t.texte), k = min(t.ln, L.count), e = c.suite.isEmpty ? k : k + MD.decoupe(c.suite).count
        poser(avant: Array(L[0..<k]), c.suite, apres: Array(L[e...]), rang: c.garde.isEmpty ? o.rang : o.rang + 1, 0, 0)
        ecrire(geste: true)
        prendre()
    }
    /// Effacer au début d'un paragraphe (A832) : un bloc vide part ; sinon il rejoint le précédent, sauf un média.
    private func rejoindre() {
        guard let o = ouvert else { return }
        let vide = o.src.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let pre = o.avant.joined(separator: "\n"), R = MD.plages(pre)
        guard let p = R.last else {
            if vide && !o.apres.allSatisfy({ $0.isEmpty }) { ecrire(geste: true); ouvert = nil; ouvrir(0, 0, 0) }
            return
        }
        let g = p.genre, i = R.count - 1
        if g.media || g == .tbl || g == .hr {
            if vide { ecrire(geste: true); ouvert = nil; choisis = [i]; lacher() }
            return
        }
        if vide {
            ecrire(geste: true); ouvert = nil; ouvrir(i)
        } else if let r = MD.rejoindre(MD.source(pre, p), o.src) {
            let L = MD.decoupe(pre)
            poser(avant: Array(L[0..<p.a]), r.lignes.joined(separator: "\n"), apres: o.apres, rang: i, r.a, r.a)
            ecrire(geste: true); prendre()
        }
    }
    /// ⇥ sur un paragraphe sous une liste : il devient la suite de sa dernière puce (A1241).
    private func rattacher() -> Bool {
        guard let o = ouvert, o.habit.nature == .p, !o.src.isEmpty else { return true }
        let pre = o.avant.joined(separator: "\n")
        guard let p = MD.plages(pre).last, p.genre.liste, let r = MD.rattacher(MD.source(pre, p), o.src) else { return true }
        poser(avant: Array(MD.decoupe(pre)[0..<p.a]), r.lignes.joined(separator: "\n"), apres: o.apres, rang: o.rang - 1, r.a, r.a)
        ecrire(geste: true)
        return true
    }
    /// D'un bloc au suivant avec ↑ et ↓ ; un média ou un tableau est sauté.
    private func voisin(_ d: Int) -> Bool {
        guard let o = ouvert else { return false }
        let vide = o.src.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let R = MD.plages(texte)
        var i = d < 0 ? o.rang - 1 : vide ? o.rang : o.rang + 1
        while R.indices.contains(i), R[i].genre.media || R[i].genre == .tbl || R[i].genre == .hr { i += d }
        guard R.indices.contains(i) else { return d < 0 }
        ouvrir(i, d < 0 ? nil : 0)
        return true
    }

    // MARK: - La barre

    public var genre: MD.Genre? {
        guard let o = ouvert else { return nil }
        switch o.habit.nature {
        case .h:
            let k = o.habit.tete.prefix { $0 == "#" }.count
            return k == 1 ? .h1 : k == 2 ? .h2 : .h3
        case .list: return o.src.range(of: #"^\s*[0-9]"#, options: .regularExpression) != nil ? .ol : .ul
        case .q: return .q
        case .code: return .code
        default: return .p
        }
    }
    public var taches: Bool { genre == .ul && ouvert?.src.range(of: #"^\s*[-*+]\s+\[[ xX]\]"#, options: .regularExpression) != nil }

    public func changer(_ g: MD.Genre, tache: Bool = false) {
        guard let o = ouvert else { return }
        let depuisLaFin = (o.champ as NSString).length - selA
        let s = MD.changerType(o.src, g, tache: tache)
        let (h, c) = MD.ouvrir(s)
        let p = h.versSource(max(0, (c as NSString).length - depuisLaFin), c)
        appliquer(Saisie(texte: s, a: p, b: p))
        prendre()
    }
    public func habiller(_ registre: String) {
        guard let o = ouvert else { return }
        let s = MD.habiller(o.src, registre: registre), n = s.utf16.count
        appliquer(Saisie(texte: s, a: n, b: n)); prendre()
    }
    public func entourer(_ m: String) {
        guard let o = ouvert else { return }
        let (a, b) = bornes
        appliquer(MD.entourer(o.src, a, b, marque: m)); prendre()
    }
    public func lienWeb() {
        guard let o = ouvert else { return }
        let (a, b) = bornes
        appliquer(MD.lien(o.src, a, b)); prendre()
    }
    public func lier(_ cible: String, nom: String) {
        guard let o = ouvert else { return }
        let (a, b) = bornes, t = o.src as NSString
        let lib = a < b ? t.substring(with: NSRange(location: a, length: b - a)) : nom
        let md = "[" + lib.split(whereSeparator: \.isNewline).joined(separator: " ").replacingOccurrences(of: "[", with: "(").replacingOccurrences(of: "]", with: ")") + "](" + cible + ")"
        appliquer(Saisie(texte: t.replacingCharacters(in: NSRange(location: a, length: b - a), with: md), a: a + md.utf16.count, b: a + md.utf16.count))
        prendre()
    }
    public func niveau(sortir: Bool) {
        guard let o = ouvert, o.habit.nature == .list else { return }
        let (a, b) = bornes
        appliquer(MD.niveau(o.src, a, b, sortir: sortir)); prendre()
    }

    // MARK: - Les blocs

    /// Le rang où l'on ajoute : sous le bloc ouvert ou choisi, sinon à la fin.
    public var apres: Int { ouvert?.rang ?? choisis.max() ?? MD.plages(texte).count - 1 }
    /// Un paragraphe vide ouvert est la place où l'on ajoute, pas un bloc de plus.
    private func rangAjout() -> Int {
        if let o = ouvert, o.src.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { fermer(); return o.rang - 1 }
        let k = apres; fermer(); return k
    }
    public func ajouter(texte t: String, ouvrirLe: Bool) {
        let k = rangAjout(), c = MD.insererBloc(texte, apres: k, t)
        corps(c.texte, bloc: c.i, ouvrirLe: ouvrirLe)
    }
    /// Un bloc vide d'un type : il s'ouvre, et n'est écrit que rempli (un titre ou une liste vide ne laisse rien).
    public func ajouter(_ g: MD.Genre, tache: Bool = false) {
        switch g {
        case .hr: ajouter(texte: "---", ouvrirLe: false)
        default:
            let k = rangAjout()
            neuf(apres: k)
            if g != .p { changer(g, tache: tache) }
        }
    }
    public func ajouterEncadre(_ registre: String) { neuf(apres: rangAjout()); habiller(registre) }

    /// Un média : dans la puce du curseur (A772), sinon en bloc dessous.
    public func ajouterMedia(_ ref: String, dansLaPuce: Bool = false) {
        if dansLaPuce, let o = ouvert, o.habit.nature == .list {
            let ln = MD.decoupe((o.src as NSString).substring(to: bornes.a)).count - 1
            if let r = MD.mediaDansElement(o.src, ln, [ref]) {
                let n = r.texte.utf16.count
                appliquer(Saisie(texte: r.texte, a: n, b: n)); prendre()
                return
            }
        }
        ajouter(texte: ref, ouvrirLe: false)
    }
    public func supprimer() {
        if ouvert != nil {
            let k = ouvert!.rang
            poser(avant: ouvert!.avant, "", apres: ouvert!.apres, rang: k, 0, 0)
            ecrire(geste: true); fermer(); lacher()
        } else {
            var t = texte
            for i in choisis.sorted(by: >) { if let c = MD.supprimerBloc(t, i) { t = c.texte } }
            corps(t, bloc: nil)
        }
        plusieurs = false
        annonce = "Supprimé. ↶ pour le reprendre"
    }
    public func dupliquer() {
        let i = apres; fermer()
        guard let c = MD.dupliquerBloc(texte, i) else { return }
        corps(c.texte, bloc: c.i)
    }
    /// Le seul bloc choisi, et sa source.
    public var choisi: (i: Int, src: String, genre: MD.Genre)? {
        guard ouvert == nil, !plusieurs, choisis.count == 1, let i = choisis.first else { return nil }
        let R = MD.plages(texte); guard R.indices.contains(i) else { return nil }
        return (i, MD.source(texte, R[i]), R[i].genre)
    }
    public func remplacer(_ i: Int, _ src: String) {
        ed.modifier { $0.texte = MD.remplacerBloc($0.texte, i, src) }
        choisis = MD.plages(texte).indices.contains(i) ? [i] : []
    }

    // MARK: - ↶ ↷

    public func annuler() { reprendre { ed.annuler() } }
    public func refaire() { reprendre { ed.refaire() } }
    private func reprendre(_ geste: () -> Void) {
        let rang = ouvert?.rang
        ouvert = nil; choisis = []; forme = false
        geste()
        guard let rang else { return }
        let R = MD.plages(texte), i = min(rang, R.count - 1)
        if i >= 0, !(R[i].genre.media || R[i].genre == .tbl || R[i].genre == .hr) { ouvrir(i) } else { lacher() }
    }

    // MARK: - Déposer

    public func deposer(_ p: MD.Prise, _ d: MD.Depot) {
        guard let r = MD.deposer(texte, p, d) else { return }
        let n = { if case .blocs(let ids) = p { return ids.count }; return 1 }()
        ed.modifier { $0.texte = r.texte }
        let R = MD.plages(r.texte)
        if let i = R.lastIndex(where: { $0.a <= r.ligne }) {
            if case .entre = d { choisis = Set(i..<min(R.count, i + n)) } else { choisis = [i] }
            plusieurs = plusieurs && choisis.count > 1
        }
        annonce = r.mot
    }
}
