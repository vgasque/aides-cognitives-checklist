import Foundation

/// L'ÉDITEUR PAR BLOCS (A2044) — les gestes de la PWA sur le Markdown d'un protocole, fonctions pures : découper en
/// blocs, déplacer, scinder à Entrée, rejoindre à Effacer, déplacer une puce, poser une image dans une puce ou dans une
/// case de tableau. Le Markdown reste la seule source : aucun modèle de bloc n'est enregistré. Comparées à la PWA
/// (`natif/outils/vecteurs-blocs.mjs`).
public extension EditionMarkdown {
    enum Genre: String, Sendable { case h1, h2, h3, p, ul, ol, q, code, hr, img, vid, tbl
        public var liste: Bool { self == .ul || self == .ol }
        public var titre: Bool { self == .h1 || self == .h2 || self == .h3 }
        public var media: Bool { self == .img || self == .vid }
    }
    /// Les lignes [a, e) d'un bloc, blancs de fin exclus (`mdBlockRanges`).
    struct Plage: Equatable, Sendable {
        public var a: Int, e: Int, genre: Genre
        public init(a: Int, e: Int, genre: Genre) { self.a = a; self.e = e; self.genre = genre }
    }
    /// Un corps réécrit, et le bloc (`i`) où l'on est après.
    struct Corps: Equatable, Sendable {
        public var texte: String, i: Int
        public init(texte: String, i: Int) { self.texte = texte; self.i = i }
    }

    static func genre(_ b: MiniMarkdown.Bloc) -> (Genre, Int?) {
        switch b {
        case .titre(let n, _, let ln): (n == 1 ? .h1 : n == 2 ? .h2 : .h3, ln)
        case .paragraphe(_, let ln): (.p, ln)
        case .liste(let l): (l.ordonnee ? .ol : .ul, l.ln)
        case .citation(_, _, let ln): (.q, ln)
        case .code(_, let ln): (.code, ln)
        case .filet(let ln): (.hr, ln)
        case .media(let m): (m.video ? .vid : .img, m.ln)
        case .tableau(let t): (.tbl, t.ln)
        }
    }
    static func plages(_ body: String) -> [Plage] {
        let L = lignes(body)
        let B = MiniMarkdown.blocs(body).compactMap { b -> (Genre, Int)? in let g = genre(b); return g.1.map { (g.0, $0) } }
        return B.indices.map { i in
            var e = i + 1 < B.count ? B[i + 1].1 : L.count
            while e > B[i].1 + 1 && vide(L[e - 1]) { e -= 1 }
            return Plage(a: B[i].1, e: e, genre: B[i].0)
        }
    }
    static func source(_ body: String, _ p: Plage) -> String { lignes(body)[p.a..<p.e].joined(separator: "\n") }

    internal static func coller(_ parts: [[String]]) -> [String] {
        var out: [String] = []
        for x in parts where !x.isEmpty {
            if let d = out.last, !vide(d), !vide(x[0]) { out.append("") }
            out += x
        }
        return out
    }
    internal static func tr(_ L: [String], _ a: Int, _ e: Int? = nil) -> [String] {
        let y = min(e ?? L.count, L.count); return a < y ? Array(L[max(0, a)..<y]) : []
    }

    // MARK: - Un bloc entier

    static func dupliquerBloc(_ body: String, _ i: Int) -> Corps? {
        let R = plages(body); guard R.indices.contains(i) else { return nil }
        let L = lignes(body), r = R[i]
        return Corps(texte: coller([tr(L, 0, r.e), [""], tr(L, r.a, r.e), tr(L, r.e)]).joined(separator: "\n"), i: i + 1)
    }
    static func supprimerBloc(_ body: String, _ i: Int) -> Corps? {
        let R = plages(body); guard R.indices.contains(i) else { return nil }
        let L = lignes(body), r = R[i]
        var pre = tr(L, 0, r.a), post = tr(L, r.e)
        if let d = pre.last, vide(d), let f = post.first, vide(f) { post.removeFirst() }
        else if let d = pre.last, !vide(d), let f = post.first, !vide(f) { pre.append("") }   // A709
        if pre.allSatisfy(vide) { pre = [] }
        return Corps(texte: (pre + post).joined(separator: "\n"), i: min(i, R.count - 2))
    }
    /// Insère `texte` après le bloc `i` (-1 : en tête).
    static func insererBloc(_ body: String, apres i: Int, _ texte: String) -> Corps {
        let R = plages(body), L = lignes(body), T = lignes(texte)
        if R.isEmpty { return Corps(texte: texte, i: 0) }
        let at = i < 0 ? 0 : R[min(i, R.count - 1)].e
        let v = coller([tr(L, 0, at), [""], T, tr(L, at)]).joined(separator: "\n")
        return Corps(texte: Rx(#"^\n+"#).rep(v, ""), i: i < 0 ? 0 : min(i, R.count - 1) + 1)
    }
    /// Remplace la source du bloc `i` (vide : le bloc part).
    static func remplacerBloc(_ body: String, _ i: Int, _ src: String) -> String {
        let R = plages(body); guard R.indices.contains(i) else { return body }
        if vide(src) { return supprimerBloc(body, i)?.texte ?? body }
        let L = lignes(body)
        return (tr(L, 0, R[i].a) + lignes(src) + tr(L, R[i].e)).joined(separator: "\n")
    }
    /// A612 : `ids` se posent ENSEMBLE, dans l'ordre du document, avant le bloc `vers` (nombre de blocs : à la fin).
    static func deplacerBlocs(_ body: String, _ ids: [Int], vers: Int) -> Corps? {
        let R = plages(body), L = lignes(body), k = R.count
        let S = Set(ids).filter { $0 >= 0 && $0 < k }.sorted()
        guard !S.isEmpty, vers >= 0, vers <= k else { return nil }
        let reste = R.indices.filter { !S.contains($0) }
        let pos = vers - S.filter { $0 < vers }.count
        let ordre = Array(reste.prefix(pos)) + S + Array(reste.dropFirst(pos))
        if ordre == Array(R.indices) { return nil }
        let tete = tr(L, 0, R[0].a), pied = tr(L, R[k - 1].e)
        let morceaux = [tete.contains { !vide($0) } ? tete : []] + ordre.map { tr(L, R[$0].a, R[$0].e) } + [pied.contains { !vide($0) } ? pied : []]
        return Corps(texte: coller(morceaux).joined(separator: "\n"), i: pos)
    }

    // MARK: - Écrire : Entrée et Effacer

    /// La nature du bloc ouvert, d'après sa première ligne (`mdBlkKind`).
    enum Nature: String, Sendable { case h, code, q, list, other, p }
    static func nature(_ src: String) -> Nature {
        let l = lignes(src).first ?? ""
        if Rx(#"^#{1,6}\s"#).t(l) { return .h }
        if Rx(#"^\s*```"#).t(l) { return .code }
        if Rx(#"^\s*>"#).t(l) { return .q }
        if listeRx.t(l) { return .list }
        if MiniMarkdown.rangee.t(l) || Rx(#"^\s*!\["#).t(l) || MiniMarkdown.filet.t(l) { return .other }
        return .p
    }
    /// Ce qu'une Entrée fait d'un bloc : le bloc garde `garde`, `suite` s'ouvre dessous, `reste` redevient un bloc.
    struct Coupe: Equatable, Sendable {
        public var garde: String, suite: String, reste: String
        public init(garde: String, suite: String, reste: String = "") { self.garde = garde; self.suite = suite; self.reste = reste }
    }
    enum Entree: Equatable, Sendable { case rien, ligne, coupe(Coupe) }

    /// `mdLiveEnter` (A829) : hors d'une liste et d'un encadré.
    static func entreeBloc(_ v: String, _ a: Int, _ b: Int) -> Entree {
        let k = nature(v), pre = sl(v, 0, a), post = sl(v, b)
        func fin(_ s: String) -> String { finBlancs.rep(s, "") }
        if k == .h || k == .p {
            let dit = k == .h ? Rx(#"^#{1,6}[ \t]*"#).rep(pre, "") : pre
            if vide(dit) { return .rien }
            return .coupe(Coupe(garde: Rx(#"\n+\z"#).rep(Rx(#"[ \t]+\z"#).rep(pre, ""), ""), suite: Rx(#"^[ \t]+"#).rep(Rx(#"^\n+"#).rep(post, ""), "")))
        }
        if a != b || !vide(post) { return .ligne }
        let L = lignes(pre), cl = L.last ?? ""
        if k == .code {
            if L.count > 1 && Rx(#"^\s*```\s*\z"#).t(cl) { return .coupe(Coupe(garde: fin(pre), suite: "")) }
            if L.count > 2 && vide(cl) && vide(L[L.count - 2]) { return .coupe(Coupe(garde: fin(pre), suite: "")) }
            return .ligne
        }
        return k == .other ? .coupe(Coupe(garde: fin(pre), suite: "")) : .ligne
    }
    /// `mdLiveExit` : la ligne du curseur est devenue vide, on sort de la liste ou de l'encadré.
    static func sortieBloc(_ v: String, _ a: Int, _ k: Nature) -> Coupe? {
        let ls = dernierNL(v, a - 1) + 1
        var le = prochainNL(v, a); if le < 0 { le = n(v) }
        if a == 0 && ls > 0 { return nil }
        guard vide(sl(v, ls, le)) else { return nil }
        let reste = le < n(v) ? Rx(#"^\s*\n"#).rep(sl(v, le + 1), "") : ""
        if k == .q && !vide(reste) { return nil }
        return Coupe(garde: finBlancs.rep(sl(v, 0, ls), ""), suite: "", reste: vide(reste) ? "" : finBlancs.rep(reste, ""))
    }
    /// `mdLiveSplit` : le corps après une coupe ; `ln` : la ligne où commence (ou viendra s'insérer) la suite.
    static func scinder(_ body: String, _ a: Int, _ nb: Int, _ x: Coupe) -> (texte: String, ln: Int) {
        let L = lignes(body)
        var out = tr(L, 0, a); let post = tr(L, a + nb)
        func add(_ part: [String]) -> Int {
            if part.isEmpty { return -1 }
            if let d = out.last, !vide(d), !vide(part[0]) { out.append("") }
            let at = out.count; out += part; return at
        }
        _ = add(x.garde.isEmpty ? [] : lignes(x.garde))
        let at = x.suite.isEmpty ? out.count : add(lignes(x.suite))
        _ = add(x.reste.isEmpty ? [] : lignes(x.reste))
        if let f = post.first, !vide(f), let d = out.last, !vide(d) { out.append("") }
        out += post
        return (out.joined(separator: "\n"), at)
    }
    internal static func encadreTete(_ src: String) -> Bool { Rx(#"^\s*>\s*\[!"#).t(lignes(src).first ?? "") }
    /// `mdLiveConv` (A832) : Effacer au début d'un titre ou d'une citation rend un paragraphe.
    static func enParagraphe(_ v: String, _ a: Int) -> String? {
        switch nature(v) {
        case .h:
            let m = Rx(#"^#{1,6}[ \t]*"#).m(v)?[0] ?? ""
            return a == 0 || a == n(m) ? sl(v, n(m)) : nil
        case .q where !encadreTete(v):
            let rx = Rx(#"^[ \t]*>[ \t]?"#), m = rx.m(v)?[0] ?? ""
            return a == 0 || a == n(m) ? lignes(v).map { rx.rep($0, "") }.joined(separator: "\n") : nil
        default: return nil
        }
    }
    /// `mdLiveMerge` (A832) : le paragraphe `cur` rejoint la fin du bloc `prev` ; nil devant un média, un tableau, un encadré.
    static func rejoindre(_ prev0: String, _ cur: String) -> (lignes: [String], a: Int)? {
        let prev = finBlancs.rep(prev0, ""), k = nature(prev)
        guard !vide(prev), k == .p || k == .h || k == .list || (k == .q && !encadreTete(prev)) else { return nil }
        let P = lignes(prev), C = lignes(cur), last = P[P.count - 1], head = tr(P, 0, P.count - 1), joint = last + C[0], rest = tr(C, 1)
        let at = (head.isEmpty ? 0 : n(head.joined(separator: "\n")) + 1) + n(last)
        switch k {
        case .p: return (head + [joint] + rest, at)
        case .q: return (head + [joint] + rest.map { "> " + $0 }, at)
        case .list:
            let pad = esp(P.last { listeRx.t($0) }.flatMap { listeRx.m($0)?[0] }.map(n) ?? 2)
            return (head + [joint] + rest.map { vide($0) ? $0 : pad + trim($0) }, at)
        default: return (head + [joint] + (rest.isEmpty ? [] : [""] + rest), at)
        }
    }
    /// `mdLiveAttach` (A1241) : le paragraphe rattaché à la ligne sous la dernière puce de `prev`.
    static func rattacher(_ prev0: String, _ cur: String) -> (lignes: [String], a: Int)? {
        let prev = finBlancs.rep(prev0, ""), P = lignes(prev)
        let C = lignes(cur).map(trim).filter { !$0.isEmpty }
        guard let it = P.last(where: { listeRx.t($0) }), !C.isEmpty else { return nil }
        let pad = esp(n(listeRx.m(it)?[0] ?? ""))
        return (P + C.map { pad + $0 }, n(prev) + 1 + n(pad))
    }
    /// `mdBrSeg` (A1241) : « à la ligne » dans le même paragraphe ou le même élément.
    static func alaLigne(_ v: String, _ a: Int) -> String {
        elementA(v, lignes(sl(v, 0, a)).count - 1).map { "\n" + esp($0.indent) } ?? "\n"
    }
    /// `mdMedAt` (A830) : un média inséré depuis un bloc ouvert ne coupe jamais une ligne.
    static func placeMedia(_ v: String, _ a: Int) -> Int {
        let ls = a <= 0 ? 0 : dernierNL(v, a - 1) + 1
        var le = prochainNL(v, a); if le < 0 { le = n(v) }
        let l = sl(v, ls, le)
        if vide(l) || listeRx.t(l) || mediaItemRx.t(l) || MiniMarkdown.rangee.t(l) { return a }
        let bloc = Rx(#"^\s*(#{1,6}\s|>|```|!\[)"#)
        var e = le
        while e < n(v) {
            let ne = prochainNL(v, e + 1), nl = sl(v, e + 1, ne < 0 ? n(v) : ne)
            if vide(nl) || listeRx.t(nl) || MiniMarkdown.rangee.t(nl) || bloc.t(nl) { break }
            e = ne < 0 ? n(v) : ne
        }
        return e
    }

    // MARK: - Les puces (A1241, A1242, A1257)

    struct Element: Equatable, Sendable { public var ln: Int, rang: Int, indent: Int, texte: String, fin: Int }
    /// `mdListItemAt` : l'élément qui porte la ligne `ln`.
    static func elementA(_ src: String, _ ln: Int) -> Element? {
        let L = lignes(src)
        guard let i = itemA(L, ln), let m = itemRx.m(L[i]) else { return nil }
        let own = n(m[1] ?? ""), tete = n(m[0] ?? "")
        let a = plages(src).first { $0.a <= i && i < $0.e }?.a ?? i
        var fin = i
        while fin + 1 < L.count, let x = suiteRx.m(L[fin + 1]), n(x[1] ?? "") > own, !itemRx.t(L[fin + 1]) { fin += 1 }
        return Element(ln: i, rang: L[min(a, i)...i].filter { itemRx.t($0) }.count, indent: tete, texte: trim(sl(L[i], tete)), fin: fin)
    }
    /// `mdListMediaIns` : les lignes média sous l'élément de la ligne `ln`.
    static func mediaDansElement(_ src: String, _ ln: Int, _ refs: [String]) -> (texte: String, ln: Int)? {
        let R = refs.filter { !$0.isEmpty }
        guard let it = elementA(src, ln), !R.isEmpty else { return nil }
        var L = lignes(src)
        L.insert(contentsOf: R.map { esp(it.indent) + $0 }, at: it.fin + 1)
        return (L.joined(separator: "\n"), it.fin + R.count)
    }
    /// `mdListNth` : la ligne du k-ième élément, toutes profondeurs, dans l'ordre du texte ; nil s'il n'existe pas.
    static func ligneElement(_ src: String, _ k: Int) -> Int? {
        let I = lignes(src).enumerated().filter { itemRx.t($0.element) }.map(\.offset)
        return I.indices.contains(k) ? I[k] : nil
    }
    /// `mdListMedOte` : retire la ligne média `ln` d'un élément.
    static func oterMediaElement(_ src: String, _ ln: Int) -> (texte: String, media: MediaRef)? {
        var L = lignes(src)
        guard L.indices.contains(ln), mediaItemRx.t(L[ln]), let r = mediaRef(L[ln]) else { return nil }
        var a = ln, e = ln + 1
        while a > 0 && vide(L[a - 1]) { a -= 1 }
        while e < L.count && vide(L[e]) { e += 1 }
        L.removeSubrange(a..<e)
        return (L.joined(separator: "\n"), r)
    }
    /// `mdLiSpan`, public : l'étendue d'une puce avec ses suites, ses médias et ses sous-puces.
    static func etenduePuce(_ body: String, _ ln: Int) -> (a: Int, e: Int, ind: Int)? { etendue(lignes(body), ln) }

    enum Puces: Equatable, Sendable { case non(Genre), lignes([String], n: Int) }
    /// `mdPuces` (A1257) : des blocs écrits en puces ; `.non` dit le premier bloc qui ne va pas dans une liste.
    static func enPuces(_ body: String, _ ids: [Int]) -> Puces? {
        let R = plages(body), L = lignes(body)
        var out: [String] = [], nb = 0
        for i in Set(ids).sorted() {
            guard R.indices.contains(i) else { return nil }
            let r = R[i], S = tr(L, r.a, r.e)
            if r.genre == .p, !S.contains(where: { itemRx.t($0) }) {
                for (k, l) in S.enumerated() { out.append((k > 0 ? "  " : "- ") + trim(l)) }
                nb += 1
            } else if r.genre.liste, itemRx.t(S[0]), ind(S[0]) == 0 {
                for l in S { out.append(l); if itemRx.t(l) && ind(l) == 0 { nb += 1 } }
            } else if r.genre.media, S.count == 1, !out.isEmpty { out.append("  " + trim(S[0])) }
            else { return .non(r.genre) }
        }
        return nb == 0 ? .non(.img) : .lignes(out, n: nb)
    }
    struct Retrait: Equatable, Sendable {
        public var a: Int, e: Int, bloc: Bool
        public init(a: Int, e: Int, bloc: Bool) { self.a = a; self.e = e; self.bloc = bloc }
    }
    struct PosePuce: Equatable, Sendable {
        public var ligne: Int, retrait: Int, marqueur: String?, aPart: Bool
        public init(ligne: Int, retrait: Int = 0, marqueur: String? = nil, aPart: Bool = false) {
            self.ligne = ligne; self.retrait = retrait; self.marqueur = marqueur; self.aPart = aPart
        }
    }
    /// `mkDe` : le marqueur d'une ligne de liste (« - », « 3. »).
    static func marqueur(_ l: String) -> String {
        guard let m = listeRx.m(l) else { return "-" }
        return m[2] != nil ? "-" : (m[3] ?? "1") + (m[4] ?? ".")
    }
    /// `mdLiPose` (A1257) : retire `rm`, pose `pay` ; les listes numérotées touchées se renumérotent.
    static func poserPuces(_ body: String, retirer rm0: [Retrait], _ pay: [String], _ dst: PosePuce) -> (texte: String, ln: Int)? {
        let L = lignes(body), rm = rm0.sorted { $0.a < $1.a }, at0 = dst.ligne
        guard !pay.isEmpty, at0 >= 0, at0 <= L.count, !rm.contains(where: { at0 > $0.a && at0 < $0.e }) else { return nil }
        let pad = esp(dst.aPart ? 0 : dst.retrait), mkRx = Rx(#"^(?:[-*+]|[0-9]{1,3}[.)])"#)
        let P = pay.map { l -> String in
            if vide(l) { return "" }
            if let mk = dst.marqueur, ind(l) == 0, itemRx.t(l) { return pad + mk + sl(l, n(mkRx.m(l)?[0] ?? "")) }
            return pad + l
        }
        var out: [String] = [], T: [Int] = [], besoin = false, t0 = -1, fin = false
        func push(_ l: String) {
            if besoin { besoin = false; if !vide(l), let d = out.last, !vide(d) { out.append("") } }
            out.append(l)
        }
        var i = 0
        while i <= L.count {
            if i == at0 {
                if dst.aPart { besoin = false; while let d = out.last, vide(d) { out.removeLast() }; if !out.isEmpty { out.append("") } }
                for (k, l) in P.enumerated() { if k == 0 { push(l); t0 = out.count - 1 } else { out.append(l) } }
                besoin = dst.aPart; T += [t0, out.count]
            }
            if i == L.count { break }
            if let r = rm.first(where: { $0.a == i }) {
                T.append(out.count)
                let pb = out.last.map(vide) ?? true
                var j = r.e
                if j >= L.count { fin = true }
                else if pb && vide(L[j]) && at0 != j { j += 1 }
                else if r.bloc && !pb && !vide(L[j]) { besoin = true }
                i = j; continue
            }
            push(L[i]); i += 1
        }
        if fin && at0 != L.count { while let d = out.last, vide(d) { out.removeLast() } }
        var k0 = 0
        if !vide(L[0]) { while k0 < out.count && vide(out[k0]) { k0 += 1 } }
        var O = tr(out, k0)
        renumeroter(&O, T.map { $0 - k0 })
        let v = O.joined(separator: "\n")
        return v == body ? nil : (v, max(0, t0 - k0))
    }

    // MARK: - Un média à son emplacement (A785, A819)

    struct MediaRef: Equatable, Sendable {
        public var ref: String, video: Bool, id: String, legende: String
        /// Sans largeur ni alignement : dans une case, un média est une vignette (`mdRefNet`).
        public var nette: String { "![" + legende + "](" + (video ? "vid:" : "img:") + id + ")" }
        public static func neuve(id: String, video: Bool = false, legende: String = "") -> MediaRef {
            let l = EditionMarkdown.legendeNette(legende)
            return MediaRef(ref: "![" + l + "](" + (video ? "vid:" : "img:") + id + ")", video: video, id: id, legende: l)
        }
    }
    internal static let refRx = Rx(#"^!\[([^\]]{0,300})\]\((img|vid):([A-Za-z0-9_-]{1,64})\)"# + MiniMarkdown.mediaAttr + #"\z"#)   // MD_CMED_RX
    static func mediaRef(_ l: String) -> MediaRef? {
        let t = trim(l)
        guard let m = refRx.m(t) else { return nil }
        return MediaRef(ref: t, video: m[2] == "vid", id: m[3] ?? "", legende: m[1] ?? "")
    }
    static func legendeNette(_ t: String) -> String {
        sl(trim(Rx(#"\s+"#).rep(Rx(#"[\]\r\n\t]+"#).rep(t, " "), " ")), 0, 300)
    }
    struct Emplacement: Equatable, Sendable { public var ln: Int, de: Int, a: Int, largeur: Int, alignement: String, legDe: Int, legA: Int, legende: String }
    /// `mdMedFind` : le `rang`-ième passage du média, dans l'ordre de lecture, hors code.
    static func emplacement(_ src: String, video: Bool, id: String, rang: Int) -> Emplacement? {
        guard Rx(#"^[A-Za-z0-9_-]{1,64}\z"#).t(id) else { return nil }
        let q = "](" + (video ? "vid:" : "img:") + id + ")", attrRx = Rx(#"^"# + MiniMarkdown.mediaAttr)
        var nb = 0, code = false, o = 0
        for (i, l) in lignes(src).enumerated() {
            if MiniMarkdown.cloture.t(l) { code.toggle() }
            else if !code {
                let ns = l as NSString
                var de = 0
                while true {
                    let r = ns.range(of: q, options: .literal, range: NSRange(location: de, length: ns.length - de))
                    if r.location == NSNotFound { break }
                    if nb == rang {
                        let e = r.location + r.length, m = attrRx.m(ns.substring(from: e))?[1] ?? ""
                        let a = MiniMarkdown.attr(m)
                        let b = ns.range(of: "![", options: [.literal, .backwards], range: NSRange(location: 0, length: r.location)).location
                        let ok = b != NSNotFound
                        return Emplacement(ln: i, de: o + e, a: o + e + n(m), largeur: a.w, alignement: a.al, legDe: ok ? o + b + 2 : -1, legA: o + r.location,
                                           legende: ok ? ns.substring(with: NSRange(location: b + 2, length: r.location - b - 2)) : "")
                    }
                    nb += 1; de = r.location + r.length
                }
            }
            o += n(l) + 1
        }
        return nil
    }
    internal static func attribut(_ w0: Int, _ al: String) -> String {
        let w = MiniMarkdown.pct(w0)
        let p = [w > 0 ? "width=\(w)%" : "", al == "center" || al == "right" ? "align=" + al : ""].filter { !$0.isEmpty }
        return p.isEmpty ? "" : "{" + p.joined(separator: " ") + "}"
    }
    static func reglerLargeur(_ src: String, video: Bool, id: String, rang: Int, _ pct: Int) -> String? {
        guard let f = emplacement(src, video: video, id: id, rang: rang) else { return nil }
        return sl(src, 0, f.de) + attribut(pct, f.alignement) + sl(src, f.a)
    }
    static func reglerAlignement(_ src: String, video: Bool, id: String, rang: Int, _ al: String) -> String? {
        guard let f = emplacement(src, video: video, id: id, rang: rang) else { return nil }
        return sl(src, 0, f.de) + attribut(f.largeur, al) + sl(src, f.a)
    }
    static func reglerLegende(_ src: String, video: Bool, id: String, rang: Int, _ txt: String) -> String? {
        guard let f = emplacement(src, video: video, id: id, rang: rang), f.legDe >= 0 else { return nil }
        var c = legendeNette(txt)
        if MiniMarkdown.rangee.t(lignes(src)[f.ln]) {
            c = Rx(#"\\?\|"#).rep(c, #"\\|"#)
            while n(c) > 300 { c = Rx(#"\\\z"#).rep(sl(c, 0, -1), "") }
        }
        return sl(src, 0, f.legDe) + c + sl(src, f.legA)
    }

    // MARK: - Une image dans une case, ou hors d'elle (A773, A847, A848)

    /// `mdCellSplit` : une case est son texte, puis ses médias, chacun seul sur sa ligne.
    static func caseSeparee(_ v: String) -> (texte: String, medias: [MediaRef]) {
        var t: [String] = [], m: [MediaRef] = []
        for l in lignes(v) { if let r = mediaRef(l) { m.append(r) } else { t.append(l) } }
        return (finBlancs.rep(t.joined(separator: "\n"), ""), m)
    }
    static func caseRecollee(_ txt: String, _ refs: [String]) -> String {
        let t = finBlancs.rep(txt, ""), r = refs.filter { !$0.isEmpty }
        return r.isEmpty ? t : (t.isEmpty ? "" : t + "\n") + r.joined(separator: "\n")
    }
    internal static func grilleDe(_ t: Tableau) -> [[String]] { t.avecTete ? [t.tete] + t.rangees : t.rangees }
    internal static func ecrire(_ t: Tableau, _ g: [[String]], _ src: String) -> String {
        var x = t
        x.tete = t.avecTete ? g[0] : g[0].map { _ in "" }
        x.rangees = t.avecTete ? Array(g.dropFirst()) : g
        return sl(src, 0, t.de) + markdown(x) + sl(src, t.a)
    }
    enum Ajout: String, Sendable { case row, col }
    /// `mdTblPlace` : le premier dans la case (r, c), les suivants dans les cases sans média qui suivent.
    static func placerDansTableau(_ src: String, _ r0: Int, _ c0: Int, _ refs: [MediaRef], ajout: Ajout? = nil) -> String? {
        guard var t = tableau(src, a: 0), !refs.isEmpty else { return nil }
        var g = grilleDe(t); guard !g.isEmpty else { return nil }
        var k = g[0].count, r = r0, c = c0
        let h0 = t.avecTete ? 1 : 0
        func ligne() -> Int { g.append(Array(repeating: "", count: k)); return g.count - 1 }
        if ajout == .row { r = ligne(); c = 0 }
        else if ajout == .col { for i in g.indices { g[i].append("") }; k += 1; c = k - 1; r = g.count > h0 ? h0 : ligne() }
        guard g.indices.contains(r), c >= 0, c < k else { return nil }
        func poser(_ i: Int, _ j: Int, _ x: MediaRef) {
            let s = caseSeparee(g[i][j])
            g[i][j] = caseRecollee(s.texte.isEmpty ? trim(x.legende) : s.texte, s.medias.map(\.ref) + [x.nette])
        }
        poser(r, c, refs[0])
        var i = r, j = c
        for x in refs.dropFirst() {
            repeat { j += 1; if j >= k { j = 0; i += 1 }; if i >= g.count { _ = ligne() } } while i < h0 || !caseSeparee(g[i][j]).medias.isEmpty
            poser(i, j, x)
        }
        t.alignements = ajuste(t.alignements, k)
        if ajout == .col { t.largeurs = nil }
        return ecrire(t, g, src)
    }
    /// `mdTblCellOte` : le tableau sans le i-ième média de la case (r, c).
    static func oterDeCase(_ src: String, _ r: Int, _ c: Int, _ i: Int) -> (texte: String, media: MediaRef)? {
        guard let t = tableau(src, a: 0) else { return nil }
        var g = grilleDe(t)
        guard g.indices.contains(r), g[r].indices.contains(c) else { return nil }
        var s = caseSeparee(g[r][c]); guard s.medias.indices.contains(i) else { return nil }
        let m = s.medias.remove(at: i)
        g[r][c] = caseRecollee(s.texte, s.medias.map(\.ref))
        return (ecrire(t, g, src), m)
    }
    /// `mdTblSortir` : tous les médias du tableau en blocs sous lui ; un tableau sans texte disparaît.
    static func sortirDuTableau(_ src: String) -> (texte: String, n: Int)? {
        guard let t = tableau(src, a: 0) else { return nil }
        var out: [String] = []
        let g = grilleDe(t).map { $0.map { v -> String in let s = caseSeparee(v); out += s.medias.map(\.ref); return s.texte } }
        guard !out.isEmpty else { return nil }
        let h0 = t.avecTete ? 1 : 0
        func plein(_ r: [String]) -> Bool { r.contains { !vide($0) } }
        var G = g.enumerated().filter { $0.offset < h0 || plein($0.element) }.map(\.element)
        var tb = ""
        if g.contains(where: plein) {
            if G.count <= h0 { G.append(g[0].map { _ in "" }) }
            tb = ecrire(t, G, sl(src, t.de, t.a).isEmpty ? "" : src)
            tb = sl(tb, t.de, n(tb) - (n(src) - t.a))
        }
        let v = sl(src, 0, t.de) + (tb.isEmpty ? "" : tb + "\n\n") + out.joined(separator: "\n\n") + sl(src, t.a)
        return (Rx(#"^\n+"#).rep(v, ""), out.count)
    }
    /// `mdMedOte` : retire UNE occurrence du média hors des lignes `garde`.
    static func oterMedia(_ body: String, video: Bool, id: String, garde: Range<Int>? = nil) -> (texte: String, ok: Bool) {
        guard Rx(#"^[A-Za-z0-9_-]{1,64}\z"#).t(id) else { return (body, false) }
        let k = video ? "vid" : "img", q = "](" + k + ":" + id + ")"
        let motif = #"!\[[^\]\n]{0,300}\]\("# + k + ":" + id + #"\)"# + MiniMarkdown.mediaAttr
        let rl = Rx(#"^\s*(?:[-*+]\s+|[0-9]{1,3}[.)]\s+)?"# + motif + #"\s*\z"#), rc = Rx(motif), puce = Rx(#"^\s*(?:[-*+]|[0-9]{1,3}[.)])\s"#)
        let L = lignes(body)
        var out: [String] = [], ok = false, code = false, i = 0
        while i < L.count {
            defer { i += 1 }
            let l = L[i]
            if MiniMarkdown.cloture.t(l) { code.toggle() }
            let libre = !ok && !code && !(garde?.contains(i) ?? false) && l.contains(q), tr = MiniMarkdown.rangee.t(l)
            if libre && !tr && rl.t(l) && !puce.t(l) {
                ok = true
                if out.last.map(vide) ?? true, i + 1 < L.count, vide(L[i + 1]) { i += 1 }
                continue
            }
            if libre && tr, let m = rc.m(l)?[0] {
                ok = true
                let ns = l as NSString, r = ns.range(of: m)
                var x = ns.replacingCharacters(in: r, with: "")
                x = Rx(#"(?:<br>\s*){2,}"#).rep(x, "<br>"); x = Rx(#"<br>\s*\|"#).rep(x, " |"); x = Rx(#"\|\s*<br>"#).rep(x, "| ")
                out.append(x); continue
            }
            out.append(l)
        }
        return (out.joined(separator: "\n"), ok)
    }
    /// `mdLinesIns` : pose `refs` avant la ligne `k`, en blocs à part.
    static func poserLignes(_ v: String, _ k0: Int, _ refs: [String]) -> (texte: String, ln: Int)? {
        let R = refs.filter { !$0.isEmpty }; guard !R.isEmpty else { return nil }
        if v.isEmpty { return (R.joined(separator: "\n\n"), (R.count - 1) * 2) }
        let L = lignes(v), k = max(0, min(k0, L.count)), pre = tr(L, 0, k), post = tr(L, k)
        var mid: [String] = []
        for (i, r) in R.enumerated() { if i > 0 { mid.append("") }; mid.append(r) }
        let lead = pre.last.map { !vide($0) } ?? false ? 1 : 0
        if lead == 1 { mid.insert("", at: 0) }
        if let f = post.first, !vide(f) { mid.append("") }
        return ((pre + mid + post).joined(separator: "\n"), pre.count + lead + (R.count - 1) * 2)
    }
    /// `mdUnlistImgs` : les images d'une liste passent après elle, en blocs.
    static func sortirDeListe(_ src: String) -> (texte: String, n: Int) {
        let L = lignes(src); guard itemRx.t(L[0]) else { return (src, 0) }
        let im = L.filter { mediaItemRx.t($0) }.map(trim); if im.isEmpty { return (src, 0) }
        var r = L.filter { !mediaItemRx.t($0) }.joined(separator: "\n")
        r = Rx(#"\n[ \t]*\n(?:[ \t]*\n)+"#).rep(r, "\n\n")
        r = Rx(#"\n\s*\n(?=\s*(?:[-*]|[0-9]{1,3}[.)])\s)"#).rep(r, "\n")
        return (finBlancs.rep(r, "") + "\n\n" + im.joined(separator: "\n\n"), im.count)
    }
}
