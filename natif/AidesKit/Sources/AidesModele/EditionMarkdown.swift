import Foundation

// LES GESTES DE L'ÉDITEUR DE PROTOCOLE (lot natif 6) — les fonctions PURES de l'éditeur Markdown de la PWA, portées à
// l'identique et comparées à elle (`natif/outils/vecteurs-md-edition.mjs`) : poser un type de bloc (`mdBlkType`, A1264),
// entourer d'une marque (`mdWrapSel`), poser un encadré (`mdCalloutLines`, A844), Entrée dans une liste (`mdListEnter`,
// A809), changer de niveau (`mdListLvl`, A809), déplacer des lignes (`mdLineMove`, A1266), lire et réécrire un tableau
// (`mdTableAt`, `mdTableMd`, A786), mettre des images en grille (`mdGrille`, A755), signaler les tableaux trop larges
// (`mdTblLarges`, A1528) et relire le texte (`mdLint`, `mdLintAll`, A459, A815, A821, A824).
//
// Tout se compte en unités UTF-16 et suit `slice`, `lastIndexOf` et `split` de JavaScript, quirks compris : un même
// geste doit donner le même texte des deux côtés, sinon un protocole changerait selon l'appareil qui l'a écrit.

/// Un texte et la sélection qui le suit (offsets UTF-16, `a <= b`).
public struct Saisie: Equatable, Sendable {
    public var texte: String
    public var a: Int
    public var b: Int
    public init(texte: String, a: Int, b: Int) { self.texte = texte; self.a = a; self.b = b }
}

public enum EditionMarkdown {
    typealias Rx = MiniMarkdown.Rx

    // MARK: - Chaînes à la manière de JavaScript

    static func n(_ s: String) -> Int { s.utf16.count }
    /// `String.prototype.slice`, indices négatifs compris.
    static func sl(_ s: String, _ a: Int, _ b: Int? = nil) -> String {
        let L = n(s)
        func pos(_ x: Int) -> Int { x < 0 ? max(0, L + x) : min(x, L) }
        let x = pos(a), y = pos(b ?? L)
        return y > x ? (s as NSString).substring(with: NSRange(location: x, length: y - x)) : ""
    }
    /// `s.lastIndexOf('\n', from)` : `from` négatif vaut 0.
    static func dernierNL(_ s: String, _ from: Int) -> Int {
        let u = Array(s.utf16)
        var i = min(max(from, 0), u.count - 1)
        while i >= 0 { if u[i] == 10 { return i }; i -= 1 }
        return -1
    }
    static func prochainNL(_ s: String, _ from: Int) -> Int {
        let u = Array(s.utf16)
        var i = max(from, 0)
        while i < u.count { if u[i] == 10 { return i }; i += 1 }
        return -1
    }
    static func lignes(_ s: String) -> [String] { s.components(separatedBy: "\n") }
    static func trim(_ s: String) -> String { MiniMarkdown.trim(s) }
    static func vide(_ s: String) -> Bool { trim(s).isEmpty }
    static func esp(_ k: Int) -> String { String(repeating: " ", count: max(0, k)) }
    static let lead = Rx(#"^\s*"#)
    static func ind(_ l: String) -> Int { n(lead.m(l)?[0] ?? "") }
    static func splice(_ v: String, _ from: Int, _ to: Int, _ seg: String, _ sa: Int? = nil, _ sb: Int? = nil) -> Saisie {
        let c = from + n(seg)
        return Saisie(texte: sl(v, 0, from) + seg + sl(v, to), a: sa ?? c, b: sb ?? (sa ?? c))
    }
    static func bornes(_ v: String, _ a: Int, _ b: Int) -> (Int, Int) {
        let L = n(v)
        let x = min(max(a, 0), L), y = min(max(b, 0), L)
        return x > y ? (y, x) : (x, y)
    }

    // MARK: - Expressions (celles de la PWA, `\d` écrit [0-9])

    static let listeRx = Rx(#"^(\s*)(?:([-*+])|([0-9]{1,3})([.)]))\s+(\[[ xX]\]\s+)?"#)   // MD_LIST_RX
    static let itemRx = Rx(#"^(\s*)(?:[-*+]|[0-9]{1,3}[.)])\s+(?:\[[ xX]\]\s+)?"#)        // MD_LITEM_RX
    static let mediaItemRx = Rx(#"^(\s+)!\[[^\]]{0,300}\]\((?:img|vid):[A-Za-z0-9_-]{1,64}\)(?:\{(?:width=[0-9]{1,3}%|align=(?:left|center|right))(?: (?:width=[0-9]{1,3}%|align=(?:left|center|right)))?\})?\s*\z"#)   // MD_LMED_RX
    static let tacheRx = Rx(#"^\[( |x|X)\](?:\s+|\z)"#)
    static let suiteRx = Rx(#"^(\s+)\S"#)
    static let finBlancs = Rx(#"\s+\z"#)
    static let debutBlancs = Rx(#"^\s+"#)

    // MARK: - Marques en ligne et types de bloc

    /// `mdWrapSel` : entourer la sélection d'une marque (`**`, `*`, `~~`, `==`, `` ` ``) ; la retirer si elle y est.
    public static func entourer(_ v: String, _ a0: Int, _ b0: Int, marque mark: String) -> Saisie {
        let (a, b) = bornes(v, a0, b0), L = n(mark), sel = sl(v, a, b)
        let un = L == 1 && mark == "*"
        let u = Array(v.utf16)
        func car(_ i: Int) -> UInt16? { i >= 0 && i < u.count ? u[i] : nil }
        // Autour de la sélection, les astérisques qui se suivent disent ce qui est posé : 1 l'italique, 2 le gras, 3 les deux.
        // L'italique ne se retire que d'un nombre impair. La PWA (`mdWrapSel`) ne connaît pas le cas de trois : elle en
        // ajoute un quatrième (« ****mot**** »), que la lecture ne comprend plus. Écart voulu (A2010).
        func suite(_ i: Int, _ pas: Int) -> Int { var k = 0; while car(i + k * pas) == 42 { k += 1 }; return k }
        func italique(_ g: Int, _ d: Int) -> Bool { !un || min(g, d) % 2 == 1 }
        if sl(v, a - L, a) == mark && sl(v, b, b + L) == mark && italique(suite(a - 1, -1), suite(b, 1)) {
            return splice(v, a - L, b + L, sel, a - L, b - L)
        }
        if n(sel) > 2 * L && sel.hasPrefix(mark) && sel.hasSuffix(mark) && italique(suite(a, 1), suite(b - 1, -1)) {
            return splice(v, a, b, sl(sel, L, -L), a, b - 2 * L)
        }
        return splice(v, a, b, mark + sel + mark, a + L, b + L)
    }

    /// ⌘K (`mdTool('link')`, A1250) pose ET retire, comme ⌘B : le curseur dans un lien encore sans adresse
    /// (« [texte](https://) », le gabarit abandonné en route) rend le texte nu ; sinon la sélection devient
    /// « [sélection](https://) », l'adresse « https:// » sélectionnée pour être remplacée.
    public static func lien(_ v: String, _ a0: Int, _ b0: Int) -> Saisie {
        let (a, b) = bornes(v, a0, b0)
        for m in tous(Rx(#"\[([^\]\n]{0,200})\]\(https://\)"#), v) {
            let w = m.g[0] ?? ""
            guard a >= m.index && b <= m.index + n(w) else { continue }
            let t = m.g[1] == "texte" ? "" : (m.g[1] ?? "")
            return splice(v, m.index, m.index + n(w), t, m.index, m.index + n(t))
        }
        let t = a < b ? sl(v, a, b) : "texte"
        return splice(v, a, b, "[" + t + "](https://)", a + n(t) + 3, a + n(t) + 11)
    }

    /// Les types qu'on pose sur les lignes du curseur (`mdBlkType`).
    public enum TypeBloc: String, Sendable, CaseIterable { case p, h1, h2, h3, ul, ol }

    /// `mdBlkType` (A1264) : les marques de bloc tombent, la nouvelle se pose ; une liste reposée sur la même liste la
    /// défait. Rien à changer : nil.
    public static func typeBloc(_ v: String, _ a0: Int, _ b0: Int, _ k0: TypeBloc) -> Saisie? {
        let (a, b) = bornes(v, a0, b0)
        let ls = dernierNL(v, a - 1) + 1
        var end = prochainNL(v, b); if end < 0 { end = n(v) }
        let L = lignes(sl(v, ls, end))
        let ul = Rx(#"^\s*[-*+]\s+(?!\[[ xX]\])"#), ol = Rx(#"^\s*[0-9]{1,3}[.)]\s+"#)
        var k = k0
        let lis: Rx? = k == .ul ? ul : k == .ol ? ol : nil
        if let lis, L.filter({ !vide($0) }).allSatisfy({ lis.t($0) }) { k = .p }
        var num = 0
        let marque = Rx(#"^\s*(?:[-*+]|[0-9]{1,3}[.)])\s"#)
        let seg = L.map { l -> String in
            if vide(l) { return l }
            let i = marque.t(l) && (k == .ul || k == .ol) ? (lead.m(l)?[0] ?? "") : ""
            var t = Rx(#"^\s*#{1,3}\s+"#).rep(l, "")
            t = Rx(#"^\s*>\s?"#).rep(t, "")
            t = Rx(#"^\s*(?:[-*+]|[0-9]{1,3}[.)])\s+"#).rep(t, "")
            t = tacheRx.rep(t, "")
            switch k {
            case .p: return t
            case .h1: return "# " + t
            case .h2: return "## " + t
            case .h3: return "### " + t
            case .ul: return i + "- " + t
            case .ol: num += 1; return i + "\(num). " + t
            }
        }.joined(separator: "\n")
        return seg == sl(v, ls, end) ? nil : splice(v, ls, end, seg)
    }

    /// `mdPrefixLines` pour la liste cochable (`- [ ] `) et la citation (`> `) : les marques de même nature sont
    /// remplacées, jamais empilées.
    public static func prefixer(_ v: String, _ a0: Int, _ b0: Int, _ prefixe: String) -> Saisie {
        let (a, b) = bornes(v, a0, b0)
        let ls = dernierNL(v, a - 1) + 1
        var end = prochainNL(v, b); if end < 0 { end = n(v) }
        let tete = prefixe.hasPrefix("#"), cit = prefixe.hasPrefix(">"), tsk = prefixe.hasPrefix("- [")
        func net(_ l: String) -> String {
            if tete { return Rx(#"^#{1,3}\s+"#).rep(l, "") }
            if cit { return Rx(#"^\[!\s*[A-Za-zÀ-ÿ]{2,12}\s*\]\s*"#).rep(Rx(#"^>\s?"#).rep(l, ""), "") }
            if tsk { return tacheRx.rep(Rx(#"^\s*(?:[-*]|[0-9]{1,3}[.)])\s+"#).rep(l, ""), "") }
            return l
        }
        let seg = lignes(sl(v, ls, end)).map { prefixe + net($0) }.joined(separator: "\n")
        return splice(v, ls, end, seg)
    }

    /// `mdCalloutLines` (A844) : un encadré typé, marqueur seul sur sa ligne ; dans un encadré, tout le bloc `>` change.
    public static func encadre(_ v: String, _ a0: Int, _ b0: Int, mot: String) -> Saisie {
        let (a, b) = bornes(v, a0, b0)
        var ls = dernierNL(v, a - 1) + 1
        var end = prochainNL(v, b); if end < 0 { end = n(v) }
        let qt = Rx(#"^[ \t]*>"#)
        if qt.t(sl(v, ls, end)) {
            while ls > 0 { let q = dernierNL(v, ls - 2) + 1; if q >= ls || !qt.t(sl(v, q, ls - 1)) { break }; ls = q }
            while end < n(v) { var e2 = prochainNL(v, end + 1); if e2 < 0 { e2 = n(v) }; if !qt.t(sl(v, end + 1, e2)) { break }; end = e2 }
        }
        let brut = lignes(sl(v, ls, end)).map { Rx(#"^\[!\s*[A-Za-zÀ-ÿ]{2,12}\s*\]\s*"#).rep(Rx(#"^>\s?"#).rep($0, ""), "") }
        let corps = brut.filter { brut.count == 1 || !vide($0) }.map { "> " + $0 }.joined(separator: "\n")
        return splice(v, ls, end, "> [!" + mot + "]\n" + (corps.isEmpty ? "> " : corps))
    }

    /// `mdInsertAt` : insérer au curseur ; `bloc` : sur sa propre ligne.
    public static func inserer(_ v: String, _ a0: Int, _ texte: String, bloc: Bool) -> Saisie {
        let (a, _) = bornes(v, a0, a0)
        return splice(v, a, a, (bloc && a > 0 && sl(v, a - 1, a) != "\n" ? "\n" : "") + texte)
    }

    // MARK: - Listes

    public enum SuiteListe: Equatable, Sendable { case suivant(String), fin }

    /// `mdListCont` : ce qu'Entrée fait au bout d'une ligne.
    public static func suiteListe(_ ligne: String) -> SuiteListe? {
        if let q = Rx(#"^>\s?"#).m(ligne) {
            return vide(sl(ligne, n(q[0] ?? ""))) ? .fin : .suivant("> ")
        }
        guard let m = listeRx.m(ligne) else { return nil }
        if vide(sl(ligne, n(m[0] ?? ""))) { return .fin }
        let marque = m[2] ?? "\((Int(m[3] ?? "0") ?? 0) + 1)\(m[4] ?? "")"
        return .suivant((m[1] ?? "") + marque + " " + (m[5] != nil ? "[ ] " : ""))
    }

    static func arret(_ l: String) -> Bool { !vide(l) && !(l.first.map(MiniMarkdown.blanc) ?? false) && !listeRx.t(l) }
    static func niveauDe(_ L: [String], _ i: Int) -> Int {
        var cur = ind(L[i]), k = 1, j = i - 1
        while j >= 0 && cur > 0 {
            let l = L[j]
            if listeRx.t(l) { let d = ind(l); if d < cur { k += 1; cur = d } } else if arret(l) { break }
            j -= 1
        }
        return k
    }
    static func sortir(_ L: [String], _ i: Int) -> Int {
        let d = ind(L[i]); if d == 0 { return -1 }
        var j = i - 1
        while j >= 0 {
            let l = L[j]
            if listeRx.t(l) { let e = ind(l); if e < d { return e } } else if arret(l) { break }
            j -= 1
        }
        return 0
    }
    static func entrer(_ L: [String], _ i: Int) -> Int? {
        let d = ind(L[i]); if niveauDe(L, i) >= MiniMarkdown.maxProfondeur { return nil }
        var cand = Int.max, j = i - 1
        while j >= 0 {
            let l = L[j]
            if listeRx.t(l) {
                let e = ind(l)
                if e < d { return nil }
                if e == d { return cand < Int.max ? cand : d + 4 }
                cand = min(cand, e)
            } else if arret(l) { return nil }
            j -= 1
        }
        return nil
    }

    /// `mdListLvl` (A809) : ⇥ / ⇤ sur les lignes de la sélection ; nil si rien ne change.
    public static func niveau(_ v: String, _ a0: Int, _ b0: Int, sortir out: Bool) -> Saisie? {
        let (a, b) = bornes(v, a0, b0)
        let ls = dernierNL(v, a - 1) + 1, L = lignes(v), i0 = lignes(sl(v, 0, ls)).count - 1
        var end = prochainNL(v, b); if end < 0 { end = n(v) }
        var i1 = i0 + lignes(sl(v, ls, end)).count - 1
        guard listeRx.t(L[i0]) else { return nil }
        func pend(_ l: String) -> Bool { suiteRx.t(l) && !listeRx.t(l) }
        for i in i0...i1 where !listeRx.t(L[i]) && !pend(L[i]) { return nil }
        do {
            var k = i1; while k > i0 && !listeRx.t(L[k]) { k -= 1 }
            let own = ind(L[k])
            while i1 + 1 < L.count && pend(L[i1 + 1]) && ind(L[i1 + 1]) > own { i1 += 1 }
        }
        var N = Array(L[i0...i1]), col = 0
        for i in i0...i1 {
            let l = L[i]
            guard let m = listeRx.m(l) else {
                if col != 0 { N[i - i0] = esp(ind(l) + col) + debutBlancs.rep(l, "") }
                continue
            }
            let d = n(m[1] ?? ""), m0 = n(m[0] ?? "")
            guard let t = out ? sortir(L, i) : entrer(L, i) else { col = 0; continue }
            N[i - i0] = t < 0 ? sl(l, m0) : esp(t) + sl(l, d)
            col = (t < 0 ? 0 : t - d + m0) - m0
        }
        let old = L[i0...i1].joined(separator: "\n"), seg = N.joined(separator: "\n")
        if seg == old { return nil }
        let to = ls + n(old)
        if a == b { let c = max(ls, a + n(N[0]) - n(L[i0])); return splice(v, ls, to, seg, c, c) }
        return splice(v, ls, to, seg, ls, ls + n(seg))
    }

    /// `mdListEmptyUp` : Entrée sur une sous-puce vide la remonte d'un niveau.
    static func remonterVide(_ v: String, _ a: Int) -> (Int, Int, String)? {
        let ls = dernierNL(v, a - 1) + 1, L = lignes(v), i = lignes(sl(v, 0, ls)).count - 1, l = L[i]
        guard let m = listeRx.m(l), vide(sl(l, n(m[0] ?? ""))), n(m[1] ?? "") > 0 else { return nil }
        let t = sortir(L, i); if t < 0 { return nil }
        var seg = esp(t) + finBlancs.rep(sl(l, n(m[1] ?? "")), "") + " "
        var j = i - 1
        while j >= 0 {
            let x = L[j]
            if listeRx.t(x) {
                let e = ind(x); if e < t { break }
                if e == t { if case .suivant(let s)? = suiteListe(x) { seg = s }; break }
            } else if arret(x) { break }
            j -= 1
        }
        return (ls, ls + n(l), seg)
    }

    /// `mdListEnter` : Entrée dans une liste ou un encadré. nil : un retour à la ligne ordinaire.
    public static func entree(_ v: String, _ a0: Int, _ b0: Int) -> Saisie? {
        let (a, b) = bornes(v, a0, b0)
        guard a == b else { return nil }
        let ls = dernierNL(v, a - 1) + 1
        guard let c = suiteListe(sl(v, ls, a)) else { return nil }
        switch c {
        case .fin:
            let nl = prochainNL(v, a)
            if !vide(sl(v, a, nl < 0 ? n(v) : nl)) { return nil }
            if let u = remonterVide(v, a) { return splice(v, u.0, u.1, u.2) }
            return splice(v, ls, a, "")
        case .suivant(let s):
            return splice(v, a, a, "\n" + s)
        }
    }

    // MARK: - Déplacer des lignes (A1266)

    static func itemA(_ L: [String], _ ln: Int) -> Int? {
        guard ln >= 0 && ln < L.count else { return nil }
        var i = ln, need = Int.max
        while i >= 0 {
            if let mi = itemRx.m(L[i]) { if n(mi[1] ?? "") < need { break }; i -= 1; continue }
            guard let x = suiteRx.m(L[i]) else { return nil }
            need = min(need, n(x[1] ?? "")); i -= 1
        }
        return i < 0 ? nil : i
    }
    static func etendue(_ L: [String], _ ln: Int) -> (a: Int, e: Int, ind: Int)? {
        guard ln >= 0 && ln < L.count, let m = itemRx.m(L[ln]) else { return nil }
        let own = n(m[1] ?? "")
        var e = ln + 1
        while e < L.count {
            var j = e; while j < L.count && vide(L[j]) { j += 1 }
            if j >= L.count || ind(L[j]) <= own || (j > e && !itemRx.t(L[j]) && !mediaItemRx.t(L[j])) { break }
            e = j + 1
        }
        return (ln, e, own)
    }
    /// `mdOlFix` : les listes numérotées touchées se renumérotent.
    static func renumeroter(_ L: inout [String], _ T: [Int]) {
        func dans(_ l: String) -> Bool { itemRx.t(l) || suiteRx.t(l) || vide(l) }
        var vu = Set<Int>()
        let rx = Rx(#"^(\s*)(?:([-*+])|([0-9]{1,3})([.)]))\s+"#)
        for t in T { for s in [t - 1, t] {
            if s < 0 || s >= L.count || vu.contains(s) || vide(L[s]) || !dans(L[s]) { continue }
            var a = s, e = s
            while a > 0 && dans(L[a - 1]) { a -= 1 }
            while e + 1 < L.count && dans(L[e + 1]) { e += 1 }
            var cnt: [Int: Int] = [:]
            for i in a...e {
                vu.insert(i)
                guard let m = rx.m(L[i]) else { continue }
                let d = n(m[1] ?? "")
                for k in cnt.keys where k > d { cnt[k] = nil }
                if m[2] != nil { cnt[d] = nil; continue }
                let lu = Int(m[3] ?? "0") ?? 0
                let nb = cnt[d].map { $0 + 1 } ?? lu
                cnt[d] = nb
                if nb != lu && nb < 1000 { L[i] = (m[1] ?? "") + "\(nb)" + sl(L[i], d + n(m[3] ?? "")) }
            }
        } }
    }

    /// `mdLineMove` (A1266) : ⌥↑ (d < 0) ⌥↓ (d > 0) ; une puce part avec ses suites et ne passe que sa sœur.
    public static func deplacer(_ v: String, _ a0: Int, _ b0: Int, _ d: Int) -> Saisie? {
        let (a, b) = bornes(v, a0, b0)
        let L = lignes(v)
        func lnDe(_ c: Int) -> Int { lignes(sl(v, 0, c)).count - 1 }
        var la = lnDe(a)
        let lb = lnDe(b > a && sl(v, b - 1, b) == "\n" ? b - 1 : b)
        if let i = itemA(L, la) { la = i }
        let s0 = la
        var e0 = lb + 1
        var sib: (a: Int, e: Int)
        if itemRx.t(L[la]) {
            guard let sp = etendue(L, la) else { return nil }
            var e = sp.e
            while e <= lb { guard let q = etendue(L, e), q.ind == sp.ind else { return nil }; e = q.e }
            e0 = e
            if d > 0 {
                var j = e0; while j < L.count && vide(L[j]) { j += 1 }
                guard j < L.count, itemRx.t(L[j]), let q = etendue(L, j), q.ind == sp.ind else { return nil }
                sib = (e0, q.e)
            } else {
                var k = la - 1
                while k >= 0 && (vide(L[k]) || ind(L[k]) > sp.ind) { k -= 1 }
                guard k >= 0, itemRx.t(L[k]), let q = etendue(L, k), q.ind == sp.ind else { return nil }
                if q.e < la && L[q.e..<la].contains(where: { !vide($0) }) { return nil }
                sib = (k, la)
            }
        } else if d > 0 {
            if e0 >= L.count { return nil }
            sib = (e0, e0 + 1)
        } else {
            if la <= 0 { return nil }
            sib = (la - 1, la)
        }
        let U = Array(L[s0..<e0]), S = Array(L[sib.a..<sib.e]), lo = min(s0, sib.a), hi = max(e0, sib.e)
        let M = d < 0 ? U + S : S + U
        var N = Array(L[..<lo]) + M + Array(L[hi...])
        let u0 = d < 0 ? lo : lo + S.count
        do {
            let rx = Rx(#"^(\s*)([0-9]{1,3})([.)]\s)"#)
            if let m0 = rx.m(L[lo]), let m1 = rx.m(N[lo]), m0[1] == m1[1] {
                N[lo] = (m1[1] ?? "") + (m0[2] ?? "") + sl(N[lo], n(m1[1] ?? "") + n(m1[2] ?? ""))
            }
        }
        renumeroter(&N, [u0, d < 0 ? lo + U.count : lo])
        func c0(_ x: Int) -> Int { x > 0 ? n(N[..<x].joined(separator: "\n")) + 1 : 0 }
        func o0(_ x: Int) -> Int { x > 0 ? n(L[..<x].joined(separator: "\n")) + 1 : 0 }
        let sh = c0(u0) - o0(s0)
        return Saisie(texte: N.joined(separator: "\n"), a: a + sh, b: b + sh)
    }

    // MARK: - Tableaux

    /// Un tableau lu (`mdTableAt`) : la grille qu'on modifie, et la plage du texte qu'il occupe.
    public struct Tableau: Equatable, Sendable {
        public var de: Int
        public var a: Int
        public var tete: [String]
        public var alignements: [String]
        public var rangees: [[String]]
        public var avecTete: Bool
        public var colonneTete: Bool
        public var largeurs: [Int]?
        public init(de: Int = 0, a: Int = 0, tete: [String], alignements: [String] = [], rangees: [[String]], avecTete: Bool = true, colonneTete: Bool = false, largeurs: [Int]? = nil) {
            self.de = de; self.a = a; self.tete = tete; self.alignements = alignements; self.rangees = rangees
            self.avecTete = avecTete; self.colonneTete = colonneTete; self.largeurs = largeurs
        }
        /// Cocher ou décocher « Ligne d'en-tête » (la grille de la PWA, `w.hh`) : la rangée de tête devient une rangée
        /// ordinaire, en premier, et l'inverse — jamais de texte perdu. Avant, décocher puis « Poser » vidait la tête.
        public mutating func basculerTete(_ avec: Bool) {
            guard avec != avecTete else { return }
            let k = max(1, tete.count)
            if avec {
                if rangees.isEmpty { tete = Array(repeating: "", count: k) }
                else { let r = rangees.removeFirst(); tete = (r + Array(repeating: "", count: max(0, k - r.count))).prefix(k).map { $0 } }
                if rangees.isEmpty { rangees = [Array(repeating: "", count: k)] }
            } else {
                if !tete.allSatisfy({ $0.trimmingCharacters(in: .whitespaces).isEmpty }) { rangees.insert(tete, at: 0) }
                tete = Array(repeating: "", count: k)
            }
            avecTete = avec
        }
        /// Un tableau neuf, vide : `col` colonnes, `rang` rangées.
        public static func vide(colonnes col: Int, rangees rang: Int) -> Tableau {
            Tableau(tete: Array(repeating: "", count: col), alignements: Array(repeating: "", count: col),
                    rangees: Array(repeating: Array(repeating: "", count: col), count: rang))
        }
    }

    static let grasCase = Rx(#"^\*\*(?!\*)([\s\S]+?)\*\*\z"#)
    static func ajuste(_ r: [String], _ k: Int) -> [String] { var o = Array(r.prefix(k)); while o.count < k { o.append("") }; return o }
    static func alignDe(_ c: String) -> String {
        let g = c.hasPrefix(":"), d = c.hasSuffix(":")
        return g && d ? "c" : d ? "r" : g ? "l" : ""
    }
    static func brEnLigne(_ c: String) -> String { Rx(#"(?i)<br\s*/?>"#).rep(c, "\n") }

    /// `mdTblCw` : les parts d'une ligne `{widths}` ramenées à 100 % (99 avec un tiers), au cran de 5 %.
    public static func parts(_ p: [Int]?, _ k: Int) -> [Int]? {
        guard let p, p.count == k, k >= 1 else { return nil }
        let S = p.reduce(0) { $0 + max($1, 0) }
        guard S > 0 else { return nil }
        let raw = p.map { Double(max($0, 0)) / Double(S) * 100 }
        func tiers(_ v: Double) -> Int { abs(v - 100.0 / 3) < 1 ? 33 : abs(v - 200.0 / 3) < 1 ? 66 : 0 }
        var o = raw.map { tiers($0) != 0 ? tiers($0) : max(5, Int(($0 / 5).rounded(.down)) * 5) }
        let libre = raw.enumerated().map { ($0.element - Double(o[$0.offset]), $0.offset) }
            .filter { tiers(raw[$0.1]) == 0 }
            .enumerated().sorted { $0.element.0 != $1.element.0 ? $0.element.0 > $1.element.0 : $0.offset < $1.offset }.map(\.element)
        let but = o.indices.contains { tiers(raw[$0]) != 0 } ? 99 : 100
        var sum = o.reduce(0, +), k2 = 0
        while sum + 5 <= but && !libre.isEmpty && k2 < 100 { o[libre[k2 % libre.count].1] += 5; sum += 5; k2 += 1 }
        while sum > but { let i = o.firstIndex(of: o.max()!)!; if o[i] <= 5 { break }; o[i] -= 5; sum -= 5 }
        return o
    }

    /// `mdTableAt` : le tableau sous la position `pos`, ou nil.
    public static func tableau(_ v: String, a pos: Int) -> Tableau? {
        let L = lignes(v)
        var o = 0, i = 0
        while i < L.count { if pos <= o + n(L[i]) { break }; o += n(L[i]) + 1; i += 1 }
        guard i < L.count, MiniMarkdown.rangee.t(L[i]) else { return nil }
        var a = i, b = i
        while a > 0 && MiniMarkdown.rangee.t(L[a - 1]) { a -= 1 }
        while b + 1 < L.count && MiniMarkdown.rangee.t(L[b + 1]) { b += 1 }
        guard b >= a + 1, MiniMarkdown.separation.t(L[a + 1]), b - a - 1 <= MiniMarkdown.maxRangees else { return nil }
        let tete = MiniMarkdown.cases(L[a]).map(brEnLigne)
        let rangs = L[(a + 2)..<(b + 1)].map { MiniMarkdown.cases($0).map(brEnLigne) }
        let k = max(tete.count, rangs.map(\.count).max() ?? 0)
        let de = n(L[..<a].joined(separator: "\n")) + (a > 0 ? 1 : 0)
        let hc: Bool = {
            guard rangs.contains(where: { $0.count > 1 }) else { return false }
            let f = rangs.map { trim($0.first ?? "") }.filter { !$0.isEmpty }
            return !f.isEmpty && f.allSatisfy { grasCase.t($0) && !sl($0, 2, -2).contains("**") }
        }()
        let pw = b + 1 < L.count ? MiniMarkdown.parts(L[b + 1]) : nil
        let e = pw != nil ? b + 2 : b + 1
        return Tableau(de: de, a: de + n(L[a..<e].joined(separator: "\n")), tete: ajuste(tete, k),
                       alignements: ajuste(MiniMarkdown.cases(L[a + 1]).map(alignDe), k),
                       rangees: rangs.map { r0 in
                           var r = ajuste(r0, k)
                           if hc && !vide(r[0]) { r[0] = grasCase.rep(trim(r[0]), "$1") }
                           return r
                       },
                       avecTete: !tete.allSatisfy(vide), colonneTete: hc, largeurs: parts(pw, k))
    }

    /// `mdTableMd` : le tableau écrit en Markdown, colonnes alignées, sa ligne `{widths}` s'il en a une.
    public static func markdown(_ t: Tableau) -> String {
        let k = max(1, t.tete.count)
        func cell(_ c: String) -> String {
            // Un saut final (ou initial) ne devient pas un « <br> » pendant : on le retire avant (la PWA l'écrivait).
            var s = Rx(#"[ \t]*\r?\n[ \t]*"#).rep(trim(c), "<br>")
            s = Rx(#"\s+"#).rep(s, " ")
            return Rx(#"\\?\|"#).rep(trim(s), #"\\|"#)
        }
        let H = !t.avecTete ? Array(repeating: "", count: k) : ajuste(t.tete, k).map(cell)
        let R = t.rangees.map { r in ajuste(r, k).enumerated().map { i, c0 -> String in
            let c = cell(c0)
            return t.colonneTete && i == 0 && !c.isEmpty && !grasCase.t(c) ? "**" + c + "**" : c
        } }
        let al = ajuste(t.alignements, k)
        let w = H.indices.map { i in max(3, n(H[i]), R.map { n($0[i]) }.max() ?? 0) }
        func ligne(_ r: [String]) -> String { "| " + r.enumerated().map { $0.element + esp(w[$0.offset] - n($0.element)) }.joined(separator: " | ") + " |" }
        let sep = "|" + w.enumerated().map { i, x in
            ((al[i] == "l" || al[i] == "c") ? ":" : "-") + String(repeating: "-", count: x) + ((al[i] == "r" || al[i] == "c") ? ":" : "-")
        }.joined(separator: "|") + "|"
        var out = [ligne(H), sep] + R.map(ligne)
        if let cw = t.largeurs, cw.count == k { out.append("{widths=\"" + cw.map { "\(MiniMarkdown.pct($0) > 0 ? MiniMarkdown.pct($0) : 5)" }.joined(separator: " ") + "\"}") }
        return out.joined(separator: "\n")
    }

    /// `mdTblLarges` (A1528) : les tableaux de plus de 12 colonnes remplies, hors code.
    public static func tableauxLarges(_ body: String) -> [(ln: Int, n: Int)] {
        let L = lignes(body)
        var out: [(Int, Int)] = [], code = false, i = 0
        while i < L.count {
            defer { i += 1 }
            if MiniMarkdown.cloture.t(L[i]) { code.toggle(); continue }
            if code || !MiniMarkdown.rangee.t(L[i]) || i + 1 >= L.count || !MiniMarkdown.separation.t(L[i + 1]) { continue }
            let H = MiniMarkdown.casesToutes(L[i]).count
            var k = 0, j = i
            while j < L.count && MiniMarkdown.rangee.t(L[j]) {
                if H > MiniMarkdown.maxColonnes && j != i + 1 {
                    let c = MiniMarkdown.casesToutes(L[j])
                    var q = min(c.count, H)
                    while q > k && c[q - 1].isEmpty { q -= 1 }
                    k = max(k, q)
                }
                j += 1
            }
            if k > MiniMarkdown.maxColonnes { out.append((i, k)) }
            i = j - 1
        }
        return out
    }
    /// `mdTblLargeTxt` : la phrase unique du collage, de l'atelier et de la grille.
    public static func texteLarges(_ T: [(ln: Int, n: Int)]) -> String {
        guard let p = T.first else { return "" }
        let m = MiniMarkdown.maxColonnes
        return "△ " + (T.count > 1 ? "\(T.count) tableaux de plus de \(m) colonnes" : "tableau de \(p.n) colonnes") + " : seules les \(m) premières s’affichent"
    }

    /// `mdGrille` (A755) : des images à la suite mises dans un tableau de `n` colonnes, leur libellé au-dessus.
    public static func grille(_ src: String, colonnes c0: Int) -> (md: String, images: Int, rangees: Int)? {
        let c = max(2, min(4, c0 == 0 ? 3 : c0))   // `Math.round(n)||3`
        let img = Rx(#"^\s*!\[[^\]]{0,300}\]\((?:img|vid):[A-Za-z0-9_-]{1,64}\)(?:\{(?:width=[0-9]{1,3}%|align=(?:left|center|right))(?: (?:width=[0-9]{1,3}%|align=(?:left|center|right)))?\})?\s*\z"#)
        func net(_ t: String) -> String {
            var s = Rx(#"^#{1,6}\s+"#).rep(t, "")
            s = Rx(#"^(?:[-*]|[0-9]{1,3}[.)])\s+"#).rep(s, "")
            return trim(s.replacingOccurrences(of: "|", with: "\\|"))
        }
        var items: [(lab: String, md: String)] = [], avant: [String] = [], lab: [String] = []
        for l in lignes(src) {
            if img.t(l) { items.append((lab.map(net).filter { !$0.isEmpty }.joined(separator: " "), trim(l))); lab = []; continue }
            let t = trim(l); if t.isEmpty { continue }
            if items.isEmpty && lab.count >= 1 { avant.append(lab.removeFirst()) }
            lab.append(t)
        }
        guard items.count >= 2 else { return nil }
        var rows: [[(lab: String, md: String)]] = []
        var i = 0; while i < items.count { rows.append(Array(items[i..<min(i + c, items.count)])); i += c }
        func ligne(_ x: [String]) -> String { "| " + x.joined(separator: " | ") + " |" }
        let tbl = [ligne(Array(repeating: "", count: c)), ligne(Array(repeating: "---", count: c))]
            + rows.map { r in ligne((0..<c).map { j in j < r.count ? (r[j].lab.isEmpty ? r[j].md : r[j].lab + "<br>" + r[j].md) : "" }) }
        let md = (avant.isEmpty ? "" : avant.joined(separator: "\n\n") + "\n\n") + tbl.joined(separator: "\n") + (lab.isEmpty ? "" : "\n\n" + lab.joined(separator: "\n\n"))
        return (md, items.count, rows.count)
    }
    /// `mdGrilleN` : les colonnes conseillées — 3 si le compte s'y prête (la grille de Notion), sinon 2.
    public static func colonnesConseillees(_ k: Int) -> Int { k % 3 == 0 ? 3 : k % 2 == 0 ? 2 : k >= 3 ? 3 : 2 }

    // MARK: - Relecture (A459, A815, A821, A824, A1250, A1528)

    /// Un point de la relecture : sa ligne, ce qu'il dit, et — s'il se corrige — le texte remplacé et son remplacement.
    public struct Point: Equatable, Sendable {
        public var genre: String
        public var ln: Int
        public var cible: String
        public var detail: String
        public var de: Int
        public var a: Int
        public var avant: String
        public var correctif: String?
        public var gras: String?
        public var niveau: Int?
    }

    static let grasSeulRx = Rx(#"^\*\*([^*\n]{1,80}?)\s*:?\s*\*\*\s*:?\s*\z"#)
    /// `mdGrasSeul` (A815) : la ligne faite seulement de gras, proposée comme titre ; sinon "".
    public static func grasSeul(_ l: String) -> String {
        guard let m = grasSeulRx.m(l) else { return "" }
        let g = trim(m[1] ?? "")
        return !g.isEmpty && !finPhrase.t(g) && !g.contains(":") ? g : ""
    }
    /// `mdTitreNiv` (A821) : le niveau proposé suit la section.
    public static func niveauTitre(_ L: [String], _ ln: Int, conv: Set<String>) -> Int {
        var H: [(i: Int, n: Int, t: String)] = [], code = false
        let rx = Rx(#"^(#{1,3})\s+(.*?)\s*\z"#)
        for (i, l) in L.enumerated() {
            if MiniMarkdown.cloture.t(l) { code.toggle(); continue }
            if code { continue }
            if let m = rx.m(l) { H.append((i, n(m[1] ?? ""), m[2] ?? "")) }
        }
        let ps = H.filter { $0.i < ln }
        guard let P = ps.last else { return 2 }
        func cv(_ h: (i: Int, n: Int, t: String)) -> Bool { conv.contains("\(h.n)|\(h.t)") }
        if cv(P) { return P.n }
        if !conv.isEmpty {
            let a = ps.last(where: { $0.n < P.n })?.i ?? -1
            let z = H.first(where: { $0.i > P.i && $0.n < P.n })?.i ?? Int.max
            if H.contains(where: { $0.i > a && $0.i < z && $0.i != P.i && $0.n == P.n && cv($0) }) { return P.n }
        }
        return min(P.n + 1, 3)
    }

    static let unite = "(?:mg|µg|mcg|ng|g|kg|mL|ml|L|UI|mmol|µmol|mEq)"
    static let doses: [(Rx, @Sendable ([String?]) -> String, String, String)] = [
        (Rx("(^|[^0-9.,])([.,][0-9]+)(?=\\s?" + unite + "(?![A-Za-zµ]))"), { "0," + sl($0[2] ?? "", 1) }, "Zéro manquant devant la virgule", "« .5 » se lit « 5 »"),
        (Rx("(^|[^0-9.,])([0-9]{1,12}[.,][0-9]{0,12}?0{1,12})(?=\\s?" + unite + "(?![A-Za-zµ]))"), { Rx(#"[.,]?0+\z"#).rep($0[2] ?? "", "") }, "Zéro superflu après la virgule", "« 5,0 » peut se lire « 50 »"),
        (Rx(#"([0-9]\s?)(ug)(?![A-Za-zµ])"#), { _ in "µg" }, "« ug » à écrire « µg »", "se confond avec « mg »"),
        (Rx(#"([0-9]\s?)(U)(?![A-Za-zÀ-ÿ0-9µ])"#), { _ in "unités" }, "« U » à écrire en toutes lettres", "« U » se lit « 0 » ou « 4 »"),
        (Rx(#"([0-9]\s?)(cc)(?![A-Za-z])"#), { _ in "mL" }, "« cc » à écrire « mL »", "« cc » se lit « 00 »"),
    ]

    // Les motifs de la relecture, compilés une fois : elle passe à chaque frappe, sur chaque ligne du texte.
    static let codeEnLigne = Rx("`[^`\\n]*`")
    static let lienDoc = Rx(#"\[([^\]\n]{1,200})\]\(att:([A-Za-z0-9_-]{1,64})(?:#p[0-9]{1,4})?\)"#)
    static let lienVide = Rx(#"\[([^\]\n]{0,200})\]\(https?://\)"#)
    static let titreDebut = Rx(#"^(#{1,3})\s"#)
    static let encadreSeul = Rx(#"^>\s?\[!\s*[A-Za-zÀ-ÿ]{2,12}\s*\]\s*\z"#)
    static let citationPleine = Rx(#"^>\s?\S"#)
    static let finPhrase = Rx(#"[.!?…:]\z"#)

    static func tous(_ rx: Rx, _ s: String) -> [(index: Int, g: [String?])] {
        let ns = s as NSString
        return rx.r.matches(in: s, range: NSRange(location: 0, length: ns.length)).map { x in
            (x.range.location, (0..<x.numberOfRanges).map { let r = x.range(at: $0); return r.location == NSNotFound ? nil : ns.substring(with: r) })
        }
    }

    /// `mdLint` : la relecture d'un protocole — liens, tableaux, structure, lignes en gras seules, écriture des doses.
    /// Jamais le contenu clinique : aucune valeur n'est jugée ni calculée (§ 2).
    public static func relecture(_ body: String, documents: [String], conv: Set<String> = []) -> [Point] {
        var out: [Point] = []
        let ids = Set(documents), L = lignes(body)
        let large = Dictionary(tableauxLarges(body).map { ($0.ln, $0.n) }, uniquingKeysWith: { a, _ in a })
        var off = 0, code = false, lastH = 0, cols = 0
        for (ln, l) in L.enumerated() {
            let o = off; off += n(l) + 1
            if MiniMarkdown.cloture.t(l) { code.toggle(); continue }
            if code { continue }
            let t = codeEnLigne.rep(l) { esp(n($0[0] ?? "")) }
            func add(_ k: String, _ cible: String, _ sub: String, _ i: Int, _ was: String, _ fix: String? = nil) {
                out.append(Point(genre: k, ln: ln, cible: cible, detail: sub, de: o + i, a: o + i + n(was), avant: was, correctif: fix))
            }
            for m in tous(lienDoc, t) where !ids.contains(m.g[2] ?? "") {
                add("link", "Document lié introuvable", "« \(m.g[1] ?? "") » ne vise aucun document joint", m.index, m.g[0] ?? "")
            }
            for m in tous(lienVide, t) {
                add("link", "Lien sans adresse", "« \(m.g[1] ?? "") » ne mène nulle part", m.index, m.g[0] ?? "")
            }
            if MiniMarkdown.rangee.t(t) && !MiniMarkdown.separation.t(t) {
                if ln + 1 < L.count && MiniMarkdown.separation.t(L[ln + 1]) {
                    cols = MiniMarkdown.casesToutes(t).count
                    if let k = large[ln] { add("tcol", "Tableau de \(k) colonnes", "seules les \(MiniMarkdown.maxColonnes) premières s’affichent : partagez-le en deux tableaux", 0, l) }
                } else if cols > 0 {
                    let k = MiniMarkdown.casesToutes(t).count
                    if k != cols { add("tbl", "Ligne de tableau " + (k < cols ? "incomplète" : "trop longue"), "\(k) cellule" + (k > 1 ? "s" : "") + " pour \(cols) colonnes", 0, l) }
                }
            } else if !MiniMarkdown.separation.t(t) { cols = 0 }
            if let h = titreDebut.m(t) {
                let k = n(h[1] ?? "")
                if k == 3 && lastH < 2 { add("struct", "Sous-titre sans titre au-dessus", "« ### » sous un « # » ou en tête : posez d’abord un « ## »", 0, h[1] ?? "") }
                lastH = k
            }
            let g = grasSeul(l)
            if !g.isEmpty {
                let k = niveauTitre(L, ln, conv: conv), fx = String(repeating: "#", count: k) + " " + g
                add("titre", "Ligne en gras seule : un titre ?", "→ « \(fx) », dans le Plan et le sommaire", 0, l, fx)
                out[out.count - 1].gras = g; out[out.count - 1].niveau = k
            }
            if encadreSeul.t(t) && !citationPleine.t(ln + 1 < L.count ? L[ln + 1] : "") {
                add("struct", "Encadré vide", "le marqueur est seul, sans texte dessous", 0, l)
            }
            for (re, fx, cible, sub) in doses {
                for m in tous(re, t) { add("dose", cible, sub, m.index + n(m.g[1] ?? ""), m.g[2] ?? "", fx(m.g)) }
            }
        }
        return out.enumerated().sorted { $0.element.de != $1.element.de ? $0.element.de < $1.element.de : $0.offset < $1.offset }.map(\.element)
    }

    /// `mdLintAll` (A824) : « Tout corriger » les doses, ou convertir toutes les lignes en gras seules en titres.
    public static func toutCorriger(_ body: String, documents: [String], genre: String, conv: Set<String> = []) -> (texte: String, conv: [String]) {
        var v = body, C = conv, ajout: [String] = []
        if genre == "dose" {
            for x in relecture(v, documents: documents).filter({ $0.genre == "dose" && $0.correctif != nil }).sorted(by: { $0.de > $1.de })
            where sl(v, x.de, x.a) == x.avant { v = sl(v, 0, x.de) + x.correctif! + sl(v, x.a) }
        } else if genre == "titre" {
            for _ in 0..<500 {
                guard let x = relecture(v, documents: documents, conv: C).first(where: { $0.genre == "titre" }) else { break }
                v = sl(v, 0, x.de) + (x.correctif ?? "") + sl(v, x.a)
                let key = "\(x.niveau ?? 2)|\(x.gras ?? "")"
                C.insert(key); ajout.append(key)
            }
        }
        return (v, ajout)
    }

    /// Le compte du plafond (A754) : caractères UTF-16, comme la PWA.
    public static func longueur(_ texte: String) -> Int { n(texte) }

    /// `mdNb` : un nombre écrit à la française (`toLocaleString('fr-FR')`, espace fine insécable).
    public static func nombre(_ k: Int) -> String {
        var s = String(abs(k)), out = ""
        while s.count > 3 { out = "\u{202F}" + s.suffix(3) + out; s.removeLast(3) }
        return (k < 0 ? "-" : "") + s + out
    }
    /// `mdLenTxt` (A754) : rien sous 80 % du plafond, le compte ensuite, l'ambre (△ et mots) à 95 %, et au-delà ce qui
    /// ne sera pas enregistré.
    public static func compte(_ k0: Int) -> (alerte: Bool, texte: String)? {
        let k = max(0, k0), M = MiniMarkdown.maxCaracteres, f = nombre
        if Double(k) < Double(M) * 0.8 { return nil }
        if k > M {
            let d = k - M
            return (true, "△ \(f(k)) / \(f(M)) caractères : " + (d > 1 ? "les \(f(d)) derniers ne seront pas enregistrés" : "le dernier ne sera pas enregistré") + ". Raccourcissez le texte, ou partagez-le en deux protocoles.")
        }
        if Double(k) >= Double(M) * 0.95 { return (true, "△ \(f(k)) / \(f(M)) caractères — la limite approche.") }
        return (false, "\(f(k)) / \(f(M)) caractères")
    }
}
