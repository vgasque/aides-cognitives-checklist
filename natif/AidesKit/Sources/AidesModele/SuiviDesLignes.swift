import Foundation

// UNE LIGNE ET SA SOURCE, PENDANT QU'ON ÉCRIT (A1583 et A1585 côté PWA, A2210 ici) — portés à l'identique et comparés à elle
// (`docs/formats/sources-lignes.json`, `natif/outils/vecteurs-atelier.mjs`). Le texte d'un protocole ne porte aucune marque :
// une source se retrouve par le texte de sa ligne (`retrouver`), et suit ce texte quand on l'écrit (`suivre`). Une ligne
// perdue garde son entrée tant que l'éditeur est ouvert (↶, couper puis coller) ; `purger` la retire à la sortie.

public extension EditionMarkdown {
    /// Une ligne nue : sans sa mise en forme, les blancs joints, 240 caractères au plus (`srcNue`).
    static func nue(_ l: String) -> String {
        let t = trim(blancs.rep(deshabille(l), " "))
        return trim(sl(t, 0, 240))
    }
    internal static let blancs = Rx(#"\s+"#)
    /// `mdStrip`, pour une ligne.
    internal static func deshabille(_ l: String) -> String {
        typealias M = MiniMarkdown
        // Sans aucun signe de Markdown, rien à ôter : quinze expressions par ligne, sur deux mille lignes, se sentaient.
        if !l.utf8.contains(where: { signes.contains($0) }) { return l }
        var x = mediaPartout.rep(l, "$1")
        x = filetEntier.rep(clotureEntiere.rep(x, ""), "")
        x = M.largeurs.rep(M.separation.rep(x, ""), "")
        if M.rangee.t(x) { x = attrPartout.rep(brPartout.rep(M.casesToutes(x).joined(separator: " "), " "), "") }
        x = registreTete.rep(chevronTete.rep(dieses.rep(x, ""), ""), "")
        x = M.tache.rep(numeroTete.rep(puceTete.rep(x, ""), ""), "")
        x = mediaSeul.rep(x, "$1")
        x = lienPartout.rep(x, "$1")
        x = M.b4f.rep(M.b4o.rep(M.b4.rep(x, "$1"), "$1$2"), "$1$2$3")
        x = M.ital.rep(M.gras.rep(M.bi.rep(x, "$1"), "$1"), "$1$2")
        x = M.surligne.rep(M.barre.rep(x, "$1"), "$1")
        return codePartout.rep(x, "$1")
    }
    private static let signes = Set("*_`~=[]!|#>-{}<.)$".utf8)
    private static let attr = #"(?:\{(?:width=[0-9]{1,3}%|align=(?:left|center|right))(?: (?:width=[0-9]{1,3}%|align=(?:left|center|right)))?\})"#
    private static let mediaPartout = Rx(#"!\[([^\]]{0,300})\]\((?:img|vid):[A-Za-z0-9_-]{1,64}\)"# + attr + "?")
    private static let clotureEntiere = Rx(#"^```.*\z"#), filetEntier = Rx(#"^(---+|\*\*\*+)\s*\z"#)
    private static let brPartout = Rx(#"(?i)<br\s*/?>"#), attrPartout = Rx(attr)
    private static let dieses = Rx(#"^#{1,3}\s+"#), chevronTete = Rx(#"^>\s?"#)
    private static let registreTete = Rx(#"^\[!\s*[A-Za-zÀ-ÿ]{2,12}\s*\]\s*"#)
    private static let puceTete = Rx(#"^\s*[-*]\s+"#), numeroTete = Rx(#"^\s*[0-9]{1,3}[.)]\s+"#)
    private static let mediaSeul = Rx(#"^\s*!\[([^\]]*)\]\([^()]*\)"# + attr + #"?\s*\z"#)
    private static let lienPartout = Rx(#"\[([^\]\n]{1,200})\]\([^()\s]{1,500}\)"#)
    private static let codePartout = Rx(#"`([^`\n]+)`"#)

    /// Une ligne qui porte du texte : son rang, son texte nu, le titre au-dessus d'elle.
    struct LigneNue: Equatable, Sendable { public var ln: Int, texte: String, section: String }
    /// `srcLignes`.
    static func lignesNues(_ body: String) -> [LigneNue] {
        var out: [LigneNue] = [], h = ""
        for (ln, l) in lignes(body).enumerated() {
            let t = nue(l)
            if t.isEmpty { continue }
            let titre = titreDebut.t(l)
            out.append(LigneNue(ln: ln, texte: t, section: titre ? "" : h))
            if titre { h = trim(sl(t, 0, 120)) }
        }
        return out
    }
    /// `srcPli` : accents et casse repliés, blancs joints.
    internal static func pli(_ s: String) -> String {
        var u = String.UnicodeScalarView()
        for c in s.decomposedStringWithCanonicalMapping.unicodeScalars where !(0x300...0x36F).contains(c.value) { u.append(c) }
        return trim(blancs.rep(String(u).lowercased(), " "))
    }
    /// Une ligne préparée pour être comparée : ses paires de lettres, comptées une fois.
    internal struct Paires {
        let pli: String, n: Int, nb: [UInt32: Int]
        init(_ s: String) {
            pli = EditionMarkdown.pli(s)
            let u = Array(pli.utf16); n = u.count
            var m: [UInt32: Int] = [:]
            if u.count > 1 { for i in 0..<u.count - 1 { m[UInt32(u[i]) << 16 | UInt32(u[i + 1]), default: 0] += 1 } }
            nb = m
        }
        /// De 0 à 1 : la part de leurs paires de lettres qu'elles ont en commun.
        func comme(_ b: Paires) -> Double {
            if pli == b.pli { return 1 }
            if n < 2 || b.n < 2 { return 0 }
            let (p, g) = nb.count < b.nb.count ? (nb, b.nb) : (b.nb, nb)
            return 2 * Double(p.reduce(0) { $0 + min($1.value, g[$1.key] ?? 0) }) / Double(n + b.n - 2)
        }
    }
    /// `srcSim`.
    static func ressemblance(_ a: String, _ b: String) -> Double { Paires(a).comme(Paires(b)) }

    /// `srcLoc` : la ligne du texte où est chaque source. À l'identique d'abord (même section, puis ailleurs), par
    /// ressemblance ensuite ; une ligne ne sert qu'une fois.
    static func retrouver(_ body: String, _ sources: [LigneSourcee]?) -> [String: Int] {
        guard let S = sources, !S.isEmpty else { return [:] }
        let R = lignesNues(body)
        var loc: [String: Int] = [:], pris = Set<Int>(), T: [String: [LigneNue]] = [:]
        for r in R { T[r.texte, default: []].append(r) }
        for memeSection in [true, false] {
            for l in S where loc[l.id] == nil {
                if let r = T[l.texte]?.first(where: { !pris.contains($0.ln) && (!memeSection || $0.section == (l.section ?? "")) }) { loc[l.id] = r.ln; pris.insert(r.ln) }
            }
        }
        if loc.count == S.count { return loc }
        let P = R.map { Paires($0.texte) }
        for l in S where loc[l.id] == nil {
            let q = Paires(l.texte)
            var b: LigneNue?, bs = 0.0
            for (k, r) in R.enumerated() where !pris.contains(r.ln) {
                let v = q.comme(P[k])
                if v >= (r.section == (l.section ?? "") ? 0.6 : 0.8), v > bs { b = r; bs = v }
            }
            if let b { loc[l.id] = b.ln; pris.insert(b.ln) }
        }
        return loc
    }

    /// `srcSuivre` : le texte est passé de `avant` à `apres`, les sources suivent leurs lignes.
    static func suivre(_ sources: [LigneSourcee]?, _ avant: String, _ apres: String) -> [LigneSourcee]? {
        guard let S = sources, !S.isEmpty, avant != apres else { return sources }
        let a = lignes(avant), b = lignes(apres)
        var i = 0, j = 0
        while i < a.count, i < b.count, a[i] == b[i] { i += 1 }
        while j < a.count - i, j < b.count - i, a[a.count - 1 - j] == b[b.count - 1 - j] { j += 1 }
        let loc = retrouver(avant, S), nues = lignesNues(apres)
        let R = Dictionary(nues.map { ($0.ln, $0) }, uniquingKeysWith: { a, _ in a })
        var vers: [String: Int] = [:], pris: [Int: String] = [:], zone: [(l: LigneSourcee, n: Int)] = []
        func met(_ l: LigneSourcee, _ ln: Int) { vers[l.id] = ln; pris[ln] = l.id }
        for l in S {
            guard let n = loc[l.id] else { continue }
            if n < i { met(l, n) } else if n >= a.count - j { met(l, n + b.count - a.count) } else { zone.append((l, n)) }
        }
        let Z = nues.filter { $0.ln >= i && $0.ln < b.count - j }
        func libre(_ r: LigneNue) -> Bool { pris[r.ln] == nil }
        func reste(_ f: (LigneSourcee, Int) -> Void) { zone.removeAll { vers[$0.l.id] != nil }; for x in zone { f(x.l, x.n) } }
        reste { l, n in let t = nue(a[n]); if let r = Z.first(where: { libre($0) && $0.texte == t }) { met(l, r.ln) } }
        if a.count == b.count {
            reste { l, n in if let r = R[n], libre(r), ressemblance(nue(a[n]), r.texte) >= 0.3 { met(l, n) } }
        }
        reste { l, n in
            let t = Paires(nue(a[n]))
            var m: LigneNue?, ms = 0.5
            for r in Z where libre(r) { let v = t.comme(Paires(r.texte)); if v >= ms, m == nil || v > ms { m = r; ms = v } }
            if let m { met(l, m.ln) }
        }
        // ↶, ou une ligne coupée puis collée.
        for l in S where loc[l.id] == nil { if let r = Z.first(where: { libre($0) && $0.texte == l.texte }) { met(l, r.ln) } }
        // Deux lignes recollées : la seconde donne ses sources à celle qui a pris son texte.
        var ote = Set<String>(), plus: [String: [Provenance]] = [:]
        reste { l, n in
            let t = pli(nue(a[n]))
            if Self.n(t) >= 8, let r = Z.first(where: { !libre($0) && pli($0.texte).contains(t) }), let k = pris[r.ln] {
                plus[k, default: []] += l.provenances; ote.insert(l.id)
            }
        }
        return S.filter { !ote.contains($0.id) }.map { l in
            guard let ln = vers[l.id], let r = R[ln] else { return l }
            var o = l
            o.texte = r.texte; o.section = r.section.isEmpty ? nil : r.section
            if let x = plus[l.id] { o.provenances = Array((l.provenances + x).prefix(Provenance.parLigneMax)) }
            return o
        }
    }

    /// `srcMet` : note la source de la ligne `ln`, ajoutée à celles qu'elle a ou à leur place (`seule`). nil : liste pleine.
    static func noter(_ body: String, _ sources: [LigneSourcee]?, ligne ln: Int, _ p: Provenance, seule: Bool) -> [LigneSourcee]? {
        guard let r = lignesNues(body).first(where: { $0.ln == ln }) else { return nil }
        var A = sources ?? []
        let loc = retrouver(body, A), k = A.firstIndex { loc[$0.id] == ln }
        if k == nil, A.count >= LigneSourcee.lignesMax { return nil }
        let avant = seule ? [] : k.map { Array(A[$0].provenances.prefix(Provenance.parLigneMax - 1)) } ?? []
        let o = LigneSourcee(id: k.map { A[$0].id } ?? Identifiant.nouveau("l"), texte: r.texte, section: r.section.isEmpty ? nil : r.section, provenances: avant + [p])
        if let k { A[k] = o } else { A.append(o) }
        return A
    }
    /// `srcPurge` : ce que plus aucune ligne ne porte s'en va ; la liste vide RESTE, elle dit « retirées exprès ».
    static func purger(_ body: String, _ sources: [LigneSourcee]?) -> [LigneSourcee]? {
        guard let S = sources, !S.isEmpty else { return sources }
        let loc = retrouver(body, S)
        return S.filter { loc[$0.id] != nil }
    }
    /// `srcFidele` : la ligne dit-elle encore ce que disait le document ? Sinon elle est « reformulée ».
    static func fidele(_ ligne: String, _ citation: String) -> Bool {
        func net(_ s: String) -> String { String(String.UnicodeScalarView(pli(s).unicodeScalars.filter { $0.properties.isAlphabetic || $0.properties.numericType != nil })) }
        let a = net(ligne), b = net(citation)
        return !a.isEmpty && !b.isEmpty && (a == b || a.contains(b) || b.contains(a))
    }

    // MARK: - Prendre un passage (A1585)

    enum PriseDePassage: String, CaseIterable, Sendable { case titre, texte, puce, attention }
    struct PassagePose: Equatable, Sendable { public var texte: String, lignes: [Int] }

    private static let pucePDF = Rx(#"^\s*[•\x{25cf}\x{25cb}\x{25e6}\x{2023}\x{25aa}\x{25ab}\x{25a0}\x{25a1}\x{27a2}\x{27a4}\x{25ba}–—·-]\s+"#)
    private static let invisibles = Rx(#"[\x{00ad}\x{200b}]"#)
    private static let cesure = Rx(#"(\p{L}+)[-‐]\s*\n\s*(?=\p{Ll})"#)
    private static let prefixe = Rx(#"(?i)^(sous|sus|non|post|pr[ée]|semi|demi|quasi|mi|ex|anti|extra|intra|inter|contre|au|ci|peut|celui|celle|ceux|l[àa])\z"#)

    /// `atlTexte` : un passage remis en une ligne. Les retours deviennent des espaces, la césure se recolle
    /// (« réani-↵mation »), sauf après un préfixe qui garde son trait d'union (« sous-↵cutané »).
    static func passage(_ brut: String) -> String {
        let t = cesure.rep(invisibles.rep(brut, "")) { g in let w = g[1] ?? ""; return prefixe.t(w) ? w + "-" : w }
        return trim(pucePDF.rep(blancs.rep(t, " "), ""))
    }
    /// `atlPuces` : plusieurs puces du document restent plusieurs puces.
    static func passages(_ brut: String) -> [String] {
        let L = lignes(brut).filter { !vide($0) }
        if L.filter(pucePDF.t).count < 2 { return [passage(brut)].filter { !$0.isEmpty } }
        var out: [String] = []
        for l in L { if pucePDF.t(l) || out.isEmpty { out.append(l) } else { out[out.count - 1] += "\n" + l } }
        return out.map(passage).filter { !$0.isEmpty }
    }
    /// `atlPose` : pose un passage après la ligne `ln` (-1 : en tête). Après une puce, sous elle (ses sous-puces comprises),
    /// au même niveau ; un paragraphe, un encadré, un tableau ne se coupent pas.
    static func poserPassage(_ body: String, apres ln0: Int, _ sorte: PriseDePassage, _ brut: String) -> PassagePose? {
        let T = sorte == .puce ? passages(brut) : [passage(brut)].filter { !$0.isEmpty }
        guard !T.isEmpty else { return nil }
        let L = vide(body) ? [] : lignes(body)
        var at = 0, mk = "- ", pad = "", liste = false, av1 = false
        if !L.isEmpty, ln0 >= 0 {
            let ln = min(ln0, L.count - 1)
            if let it = elementA(body, ln) {
                var i = it.ln
                if sorte != .puce {
                    while ind(L[i]) > 0 {
                        let p = ind(L[i])
                        var k = i - 1
                        while k >= 0, !(itemRx.t(L[k]) && ind(L[k]) < p) { k -= 1 }
                        if k < 0 { break }
                        i = k
                    }
                }
                let n = ind(L[i])
                at = i + 1
                while at < L.count, !vide(L[at]), ind(L[at]) > n { at += 1 }
                if sorte == .puce {
                    liste = true; pad = esp(n)
                    if let m = marque.m(L[i]) { mk = (m[1] ?? "\((Int(m[2] ?? "") ?? 0) + 1)" + (m[3] ?? ".")) + (m[4] != nil ? " [ ]" : "") + " " }
                }
            } else if let r = plages(body).first(where: { ln < $0.e }) { at = ln < r.a ? ln + 1 : r.e } else { at = L.count }
        }
        var post = Array(L[at...])
        // Juste au-dessus d'une liste : la puce la rejoint, avec sa marque.
        if sorte == .puce, !liste, let k = post.firstIndex(where: { !vide($0) }), let m = marqueNue.m(post[k]) {
            av1 = true; liste = true; post = Array(post[k...])
            mk = (m[1] ?? (m[2] ?? "") + (m[3] ?? "")) + " "
        }
        let X: [String]
        switch sorte {
        case .titre: X = ["## " + T[0]]
        case .attention: X = ["> [!WARNING]", "> " + T[0]]
        case .puce: X = T.map { pad + mk + $0 }
        case .texte: X = T
        }
        let pre = Array(L[0..<at])
        let av = !pre.isEmpty && !vide(pre[pre.count - 1]) && (!liste || av1) ? [""] : []
        let ap = !post.isEmpty && !vide(post[0]) && !liste ? [""] : []
        var out = pre + av + X + ap + post
        let d = pre.count + av.count + (sorte == .attention ? 1 : 0)
        if liste { renumeroter(&out, [d, d + T.count]) }
        return PassagePose(texte: out.joined(separator: "\n"), lignes: T.indices.map { d + $0 })
    }
    /// `atlPoseBloc` : des lignes telles quelles (un média), posées comme un texte.
    static func poserBloc(_ body: String, apres ln: Int, _ T: [String]) -> PassagePose? {
        guard !T.isEmpty, let r = poserPassage(body, apres: ln, .texte, "zone") else { return nil }
        var L = lignes(r.texte); let i = r.lignes[0]
        L.replaceSubrange(i...i, with: T)
        return PassagePose(texte: L.joined(separator: "\n"), lignes: T.indices.map { i + $0 })
    }
    /// La ligne montre un média : son texte n'est que sa légende.
    static func estUnMedia(_ l: String) -> Bool { mediaOuvrant.t(l) }
    private static let marque = Rx(#"^\s*(?:([-*+])|([0-9]{1,3})([.)]))(\s+\[[ xX]\])?"#)
    private static let marqueNue = Rx(#"^(?:([-*+])|([0-9]{1,3})([.)]))\s"#)

    /// `atlChange` : remplace le texte de la ligne `ln` (sa marque reste : puce, titre, case, encadré) ou le complète.
    /// nil : la ligne n'est pas du texte simple.
    static func changerLigne(_ body: String, _ ln: Int, _ brut: String, completer: Bool) -> PassagePose? {
        var L = lignes(body)
        let t = passage(brut)
        guard L.indices.contains(ln), !t.isEmpty else { return nil }
        let l = L[ln]
        guard !nue(l).isEmpty, !MiniMarkdown.rangee.t(l), !mediaOuvrant.t(l), !MiniMarkdown.cloture.t(l), let m = teteEtTexte.m(l) else { return nil }
        let dit = finBlancs.rep(m[2] ?? "", "")
        L[ln] = (m[1] ?? "") + (completer ? dit + (ponctuation.t(dit) ? " " : "\u{00A0}; ") + t : t)
        return PassagePose(texte: L.joined(separator: "\n"), lignes: [ln])
    }
    private static let mediaOuvrant = Rx(#"!\[[^\]]*\]\("#), ponctuation = Rx(#"[.!?:;,…]\z"#)
    private static let teteEtTexte = Rx(#"^(\s*(?:[-*+]|[0-9]{1,3}[.)])\s+(?:\[[ xX]\]\s+)?|#{1,3}\s+|>\s?|\s*)([\s\S]*)\z"#)
}
