import Foundation

// LE MINI-MARKDOWN DES PROTOCOLES (lot natif 5) — `mdBlocks` et `mdInline` de la PWA, portés à l'identique et comparés
// à elle (`natif/outils/vecteurs-markdown.mjs`). Le texte d'un protocole est écrit par l'un ou l'autre client : la même
// ligne doit donner le même bloc des deux côtés, sinon un tableau, une liste numérotée reprise à 3 ou un encadré
// « △ Attention » changerait de sens d'un appareil à l'autre.
//
// Trois écarts de moteur, neutralisés ici : `$` de JavaScript (sans drapeau m) ne vaut qu'en fin de chaîne, celui d'ICU
// aussi avant un retour final — d'où `\z` ; `\s` et `\d` de JavaScript ne sont pas ceux d'ICU — d'où les classes
// explicites `S` et `[0-9]` ; les longueurs (retrait, coupe à 50 000) se comptent en UTF-16, comme en JavaScript.

public enum MiniMarkdown {
    public static let maxCaracteres = 50_000, maxLignes = 8_000, maxProfondeur = 6
    public static let maxColonnes = 12, maxRangees = 200

    // MARK: - Expressions

    /// `\s` de JavaScript, exactement.
    static let S = #"[\t\n\u000B\f\r \u00A0\u1680\u2000-\u200A\u2028\u2029\u202F\u205F\u3000\uFEFF]"#
    static let nS = #"[^\t\n\u000B\f\r \u00A0\u1680\u2000-\u200A\u2028\u2029\u202F\u205F\u3000\uFEFF]"#

    struct Rx: @unchecked Sendable {
        let r: NSRegularExpression
        init(_ p: String) { r = try! NSRegularExpression(pattern: p.replacingOccurrences(of: "\\s", with: S).replacingOccurrences(of: "\\S", with: nS)) }
        func m(_ s: String) -> [String?]? {
            let ns = s as NSString
            guard let x = r.firstMatch(in: s, range: NSRange(location: 0, length: ns.length)) else { return nil }
            return (0..<x.numberOfRanges).map { let g = x.range(at: $0); return g.location == NSNotFound ? nil : ns.substring(with: g) }
        }
        func t(_ s: String) -> Bool { r.firstMatch(in: s, range: NSRange(location: 0, length: (s as NSString).length)) != nil }
        func rep(_ s: String, _ modele: String) -> String {
            r.stringByReplacingMatches(in: s, range: NSRange(location: 0, length: (s as NSString).length), withTemplate: modele)
        }
        /// Remplacement par fonction (le `replace(rx, fn)` de JavaScript, global).
        func rep(_ s: String, _ f: ([String?]) -> String) -> String {
            let ns = s as NSString
            var out = "", fin = 0
            for x in r.matches(in: s, range: NSRange(location: 0, length: ns.length)) {
                out += ns.substring(with: NSRange(location: fin, length: x.range.location - fin))
                out += f((0..<x.numberOfRanges).map { let g = x.range(at: $0); return g.location == NSNotFound ? nil : ns.substring(with: g) })
                fin = x.range.location + x.range.length
            }
            return out + ns.substring(from: fin)
        }
    }

    static let mediaAttr = #"(\{(?:width=[0-9]{1,3}%|align=(?:left|center|right))(?: (?:width=[0-9]{1,3}%|align=(?:left|center|right)))?\})?"#
    static let imgRx = Rx(#"^(\s*)!\[([^\]]{0,300})\]\(img:([A-Za-z0-9_-]{1,64})\)"# + mediaAttr + #"\s*\z"#)
    static let vidRx = Rx(#"^(\s*)!\[([^\]]{0,300})\]\(vid:([A-Za-z0-9_-]{1,64})\)"# + mediaAttr + #"\s*\z"#)
    static let liRx = Rx(#"^(\s*)(?:[-*]|([0-9]{1,3})[.)])\s+(.*)\z"#)
    static let ligneVide = Rx(#"^\s*\z"#)
    static let cloture = Rx(#"^```"#)
    static let rangee = Rx(#"^\s*\|.*\|\s*\z"#)
    static let separation = Rx(#"^\s*\|(?:\s*:?-{1,}:?\s*\|)+\s*\z"#)
    static let largeurs = Rx(#"^\s*\{widths="([0-9]{1,3}(?: [0-9]{1,3}){0,11})"\}\s*\z"#)
    static let titre = Rx(#"^(#{1,3})\s+(.*)\z"#)
    static let filet = Rx(#"^(---+|\*\*\*+)\s*\z"#)
    static let citation = Rx(#"^>\s?(.*)\z"#)
    static let suite = Rx(#"^(\s+)(\S.*)\z"#)
    static let finBlancs = Rx(#"\s+\z"#)
    static let tache = Rx(#"^\[( |x|X)\](?:\s+|\z)"#)
    static let registreMot = Rx(#"^\s*\[!\s*([A-Za-zÀ-ÿ]{2,12})\s*\]\s*(.*)\z"#)
    static let registreGlyphe = Rx(#"^\s*(⚠️|⚠|△|ℹ️|ℹ|✓|✔)\s*(.*)\z"#)
    static let attrLargeur = Rx(#"width=([0-9]{1,3})%"#)
    static let attrAlign = Rx(#"align=(left|center|right)"#)

    /// `MD_CALL` : le registre d'un encadré, jeu FERMÉ (crit, vig, info, ok).
    public static let registres: [String: String] = [
        "caution": "crit", "alerte": "crit", "alert": "crit", "danger": "crit", "⚠": "crit", "⚠️": "crit", "!": "crit",
        "warning": "vig", "attention": "vig", "△": "vig",
        "note": "info", "info": "info", "important": "info", "ℹ": "info", "ℹ️": "info",
        "tip": "ok", "ok": "ok", "astuce": "ok", "✓": "ok", "✔": "ok",
    ]
    /// `MD_CALL_LBL`.
    public static let libellesRegistre = ["crit": "Alerte", "vig": "Attention", "info": "Information", "ok": "Confirmation"]

    // MARK: - Petits outils purs

    /// `sstr(v, max)` : coupe en unités UTF-16, comme `slice`.
    static func coupe(_ s: String, _ n: Int) -> String {
        guard s.utf16.count > n else { return s }
        return (s as NSString).substring(to: n)
    }
    static func long(_ s: String) -> Int { s.utf16.count }

    static func blanc(_ c: Character) -> Bool { c.unicodeScalars.allSatisfy { Rx.blancs.contains($0) } }
    static func trim(_ s: String) -> String {
        var t = Substring(s)
        while let c = t.first, blanc(c) { t.removeFirst() }
        while let c = t.last, blanc(c) { t.removeLast() }
        return String(t)
    }

    /// `mdWPct` : un cran de 5 % entre 5 et 100 (les tiers restent des tiers), ou 0.
    public static func pct(_ n: Int) -> Int { n > 0 && n <= 100 ? (n == 33 || n == 66 ? n : max(5, Int((Double(n) / 5).rounded()) * 5)) : 0 }

    /// `mdAttr` : la largeur et l'alignement d'un emplacement (`al` : "", "center" ou "right").
    public static func attr(_ s: String?) -> (w: Int, al: String) {
        let t = s ?? ""
        let w = attrLargeur.m(t)?[1].flatMap { Int($0) }.map(pct) ?? 0
        let a = attrAlign.m(t)?[1] ?? ""
        return (w, a == "left" ? "" : a)
    }

    /// `mdTask`.
    public static func tache(_ texte: String) -> (fait: Bool, texte: String)? {
        guard let m = tache.m(texte), let m0 = m[0] else { return nil }
        return (m[1] != " ", (texte as NSString).substring(from: long(m0)))
    }

    /// `mdCallout` : le registre lu sur la PREMIÈRE ligne d'une citation.
    public static func registre(_ ligne: String) -> (kind: String, texte: String) {
        if let m = registreMot.m(ligne) {
            if let k = registres[(m[1] ?? "").lowercased()] { return (k, m[2] ?? "") }
            return ("", ligne)
        }
        if let m = registreGlyphe.m(ligne), let k = registres[m[1] ?? ""] { return (k, m[2] ?? "") }
        return ("", ligne)
    }

    /// `mdCellsAll` : les cases d'une rangée, le « \| » échappé gardé.
    public static func casesToutes(_ ligne: String) -> [String] {
        var s = trim(ligne)
        if s.hasPrefix("|") { s.removeFirst() }
        if s.hasSuffix("|") { s.removeLast() }
        var out: [String] = [], cur = ""
        var it = Array(s), i = 0
        while i < it.count {
            let c = it[i]
            if c == "\\", i + 1 < it.count, it[i + 1] == "|" { cur.append("|"); i += 2; continue }
            if c == "|" { out.append(trim(cur)); cur = ""; i += 1; continue }
            cur.append(c); i += 1
        }
        out.append(trim(cur))
        it = []
        return out
    }
    public static func cases(_ ligne: String) -> [String] { Array(casesToutes(ligne).prefix(maxColonnes)) }

    /// `mdTWidths`.
    public static func parts(_ ligne: String) -> [Int]? {
        largeurs.m(ligne)?[1].map { $0.split(separator: " ").compactMap { Int($0) } }
    }

    // MARK: - Les blocs

    /// Un média : image ou vidéo, en bloc ou dans un élément de liste (A642, A757).
    public struct Media: Equatable, Sendable {
        public var legende: String
        public var id: String
        public var ln: Int
        public var video: Bool
        public var largeur: Int          // 0 : la taille du modèle (A785)
        public var alignement: String    // "", "center", "right" (bloc seulement, A819)
        public init(legende: String, id: String, ln: Int, video: Bool, largeur: Int, alignement: String) {
            self.legende = legende; self.id = id; self.ln = ln; self.video = video; self.largeur = largeur; self.alignement = alignement
        }
    }
    public struct Item: Equatable, Sendable {
        public var texte: String         // ses lignes de continuation séparées par "\n" (A1241)
        public var sous: Liste?
        public var tache: Bool?          // nil : pas une tâche ; sinon cochée ou non
        public var medias: [Media]
    }
    public struct Liste: Equatable, Sendable {
        public var ordonnee: Bool
        public var items: [Item]
        public var debut: Int?           // A1525 : le premier numéro, quand il ne vaut pas 1
        public var ln: Int?              // nil pour une sous-liste
    }
    public struct Tableau: Equatable, Sendable {
        public var alignements: [String] // "", "l", "c", "r"
        public var tete: [String]
        public var rangees: [[String]]
        public var largeurs: [Int]?
        public var ln: Int
    }
    public enum Bloc: Equatable, Sendable {
        case titre(niveau: Int, texte: String, ln: Int)
        case paragraphe(lignes: [String], ln: Int)
        case liste(Liste)
        case citation(registre: String, lignes: [String], ln: Int)
        case code(lignes: [String], ln: Int)
        case filet(ln: Int)
        case media(Media)
        case tableau(Tableau)
    }

    private final class L {
        var ordonnee: Bool, items: [I] = [], debut: Int?, ln: Int?
        init(_ o: Bool, _ ln: Int? = nil) { ordonnee = o; self.ln = ln }
        var gele: Liste { Liste(ordonnee: ordonnee, items: items.map(\.gele), debut: debut, ln: ln) }
    }
    private final class I {
        var texte: String, sous: L?, tache: Bool?, medias: [Media] = []
        init(_ t: String) {
            if let tk = MiniMarkdown.tache(t) { texte = tk.texte; tache = tk.fait } else { texte = t }
        }
        var gele: Item { Item(texte: texte, sous: sous?.gele, tache: tache, medias: medias) }
    }

    /// `MD_QLI_RX` : une ligne qui ouvre un élément de liste (« - », « * », « 1. », « 1) », un espace, un texte).
    static let qliRx = Rx(#"^\s*(?:[-*]|[0-9]{1,3}[.)])\s+\S"#)

    /// `qBody` (A726 encadré, A788 case) : des lignes dont l'une ouvre un élément de liste se rendent en paragraphes et
    /// listes ; nil si aucune ne le fait, ou si un autre bloc paraît — le texte se rend alors ligne à ligne, comme avant.
    /// Le retrait d'une case s'écrit en espaces insécables ou `&nbsp;` (A732) : il fait le sous-niveau, comme des espaces.
    public static func corpsListe(_ lignes: [String]) -> [Bloc]? {
        let L = lignes.map { l -> String in
            var t = Substring(l), pre = ""
            while true {
                if t.hasPrefix("&nbsp;") { pre += " "; t = t.dropFirst(6) }
                else if t.hasPrefix("\u{00A0}") { pre += " "; t = t.dropFirst() }
                else if t.hasPrefix(" ") { pre += " "; t = t.dropFirst() }
                else { break }
            }
            return pre + t
        }
        guard L.contains(where: { qliRx.t($0) }) else { return nil }
        let b = blocs(L.joined(separator: "\n"))
        guard !b.isEmpty, b.allSatisfy({ if case .paragraphe = $0 { true } else if case .liste = $0 { true } else { false } }) else { return nil }
        return b
    }

    /// `mdBlocks` : la découpe ligne à ligne.
    public static func blocs(_ src: String) -> [Bloc] {
        let lignes = Array((coupe(src, maxCaracteres) as NSString).components(separatedBy: "\n").prefix(maxLignes))   // NSString : « \r\n » se coupe aussi (un `Character` Swift le tient en un)
        var out: [Bloc] = []
        var list: L?, lstk: [(ind: Int, lst: L)] = []
        var para: [String] = [], paraLn = 0
        var quote: (kind: String, lignes: [String], ln: Int)?
        var code: (lignes: [String], ln: Int)?
        var blank = false, lastImg = false
        func flushPara() { if !para.isEmpty { out.append(.paragraphe(lignes: para, ln: paraLn)); para = [] } }
        func flushList() { if let l = list { out.append(.liste(l.gele)); list = nil } }
        func flushQuote() { if let q = quote { out.append(.citation(registre: q.kind, lignes: q.lignes, ln: q.ln)); quote = nil } }
        func flushAll() { flushPara(); flushList(); flushQuote() }
        func olDe(_ l: L, _ n: String?) -> L { if let n, let v = Int(n), v != 1 { l.debut = v }; return l }
        func media(_ l: String) -> (m: [String?], video: Bool)? {
            if let m = imgRx.m(l) { return (m, false) }
            if let m = vidRx.m(l) { return (m, true) }
            return nil
        }

        var i = 0
        while i < lignes.count {
            defer { i += 1 }
            let l = lignes[i]
            if code != nil {
                if cloture.t(l) { out.append(.code(lignes: code!.lignes, ln: code!.ln)); code = nil } else { code!.lignes.append(l) }
                continue
            }
            if ligneVide.t(l) {
                if list != nil, para.isEmpty, quote == nil { blank = true; continue }
                flushAll(); continue
            }
            if blank {
                blank = false
                let im = media(l)
                if !((im.map { long($0.m[1] ?? "") > 0 } ?? false) || (lastImg && liRx.t(l))) { flushList() }
            }
            if list != nil, let md = media(l), long(md.m[1] ?? "") > 0 {
                let ind = long(md.m[1] ?? "")
                var k = lstk.count - 1
                while k > 0 && lstk[k].ind >= ind { k -= 1 }
                if let it = lstk[k].lst.items.last {
                    lstk.removeSubrange((k + 1)...)
                    it.medias.append(Media(legende: md.m[2] ?? "", id: md.m[3] ?? "", ln: i, video: md.video, largeur: attr(md.m[4]).w, alignement: ""))
                    lastImg = true
                    continue
                }
            }
            if cloture.t(l) { flushAll(); code = ([], i); continue }
            if rangee.t(l), i + 1 < lignes.count, separation.t(lignes[i + 1]) {
                flushAll()
                let align = cases(lignes[i + 1]).map { c -> String in
                    let g = c.hasPrefix(":"), d = c.hasSuffix(":")
                    return g && d ? "c" : d ? "r" : g ? "l" : ""
                }
                let head = cases(l)
                var rows: [[String]] = [], j = i + 2
                while j < lignes.count, rangee.t(lignes[j]), !separation.t(lignes[j]), rows.count < maxRangees { rows.append(cases(lignes[j])); j += 1 }
                let n = max(1, min(head.count, maxColonnes))
                func fit(_ r: [String]) -> [String] { var o = Array(r.prefix(n)); while o.count < n { o.append("") }; return o }
                var tb = Tableau(alignements: Array(align.prefix(n)), tete: fit(head), rangees: rows.map(fit), largeurs: nil, ln: i)
                if j < lignes.count, let w = parts(lignes[j]) { tb.largeurs = w; j += 1 }
                out.append(.tableau(tb))
                i = j - 1
                continue
            }
            if let m = titre.m(l) { flushAll(); out.append(.titre(niveau: long(m[1] ?? "#"), texte: m[2] ?? "", ln: i)); continue }
            if filet.t(l) { flushAll(); out.append(.filet(ln: i)); continue }
            if let md = media(l) {
                flushAll()
                let a = attr(md.m[4])
                out.append(.media(Media(legende: md.m[2] ?? "", id: md.m[3] ?? "", ln: i, video: md.video, largeur: a.w, alignement: a.al)))
                continue
            }
            if let m = citation.m(l) {
                flushPara(); flushList()
                let t = m[1] ?? ""
                if quote == nil {
                    let c = registre(t)
                    quote = (c.kind, [], i)
                    if !c.kind.isEmpty { if !c.texte.isEmpty { quote!.lignes.append(c.texte) } } else { quote!.lignes.append(t) }
                } else { quote!.lignes.append(t) }
                continue
            }
            if let m = liRx.m(l), long(m[1] ?? "") == 0 || list != nil || para.isEmpty {
                flushPara(); flushQuote()
                let ind = long(m[1] ?? ""), ol = m[2] != nil
                if list == nil || (ind == 0 && list!.ordonnee != ol) {
                    flushList()
                    let nl = olDe(L(ol, i), m[2])
                    list = nl
                    lstk = [(ind, nl)]
                }
                var top = lstk[lstk.count - 1]
                if ind > top.ind, let last = top.lst.items.last, lstk.count < maxProfondeur {
                    if last.sous == nil { last.sous = olDe(L(ol), m[2]) }
                    top = (ind, last.sous!)
                    lstk.append(top)
                } else {
                    while lstk.count > 1 && ind < top.ind { lstk.removeLast(); top = lstk[lstk.count - 1] }
                }
                top.lst.items.append(I(m[3] ?? ""))
                lastImg = false
                continue
            }
            if list != nil, let m = suite.m(l) {
                let ind = long(m[1] ?? "")
                var k = lstk.count - 1
                while k > 0 && lstk[k].ind >= ind { k -= 1 }
                if let it = lstk[k].lst.items.last, ind > lstk[k].ind {
                    lstk.removeSubrange((k + 1)...)
                    it.texte += "\n" + finBlancs.rep(m[2] ?? "", "")
                    lastImg = false
                    continue
                }
            }
            flushList(); flushQuote()
            if para.isEmpty { paraLn = i }
            para.append(l)
        }
        if let c = code { out.append(.code(lignes: c.lignes, ln: c.ln)) }
        flushAll()
        return out
    }

    // MARK: - En ligne

    public enum Cible: Equatable, Sendable {
        case adresse(String)                  // https, http, tel:, mailto:
        case document(id: String, page: Int?) // att:ID, att:ID#p12
    }
    public indirect enum EnLigne: Equatable, Sendable {
        case texte(String)
        case gras([EnLigne])
        case italique([EnLigne])
        case barre([EnLigne])
        case surligne([EnLigne])
        case code(String)
        case lien(Cible, [EnLigne])
    }

    static let codeRx = Rx(#"(`[^`\n]+`)"#)
    static let lienRx = Rx(#"\[([^\]\n]{1,200})\]\(([^()\s]{1,500})\)"#)
    static let webRx = try! NSRegularExpression(pattern: #"^https?://"# + nS + #"+\z"#, options: .caseInsensitive)
    static let telRx = try! NSRegularExpression(pattern: #"^tel:\+?[0-9][0-9.\-]{1,24}\z"#, options: .caseInsensitive)
    static let mailRx = try! NSRegularExpression(pattern: #"^mailto:[A-Za-z0-9._%+\-]{1,64}@[A-Za-z0-9.\-]{1,190}\z"#, options: .caseInsensitive)
    static let attRx = Rx(#"^att:([A-Za-z0-9_-]{1,64})(?:#p([0-9]{1,4}))?\z"#)
    static let jetonRx = Rx("\u{0000}([0-9]+)\u{0000}")
    static func vrai(_ r: NSRegularExpression, _ s: String) -> Bool { r.firstMatch(in: s, range: NSRange(location: 0, length: long(s))) != nil }

    static let b4 = Rx(#"\*{4,}([^*\n]+?)\*{4,}"#)
    static let b4o = Rx(#"\*{4}([^*\n]+?)\*\*([^*\n]*?)\*\*(?!\*)"#)
    static let b4f = Rx(#"(^|[^*])\*\*([^*\n]*?)\*\*([^*\n]+?)\*{4}"#)
    static let bi = Rx(#"\*\*\*([^*\n]+)\*\*\*"#)
    static let gras = Rx(#"\*\*((?:[^*\n]|\*[^*\n]+\*)+?)\*\*"#)
    static let ital = Rx(#"(^|[^*])\*((?:[^*\n<\s]|<b>[^<]*</b>)(?:(?:[^*\n<]|<b>[^<]*</b>)*(?:[^*\n<\s]|<b>[^<]*</b>))?)\*(?!\*)"#)
    static let barre = Rx(#"~~([^~\n]+)~~"#)
    static let surligne = Rx(#"==([^=\n\s](?:[^=\n]*[^=\n\s])?)=="#)
    static let soixanteQuatre = Rx(#"\*{64}"#)

    /// `esc`.
    public static func esc(_ s: String) -> String {
        var o = ""
        o.reserveCapacity(s.count)
        for c in s.unicodeScalars {
            switch c {
            case "&": o += "&amp;"
            case "<": o += "&lt;"
            case ">": o += "&gt;"
            case "\"": o += "&quot;"
            case "'": o += "&#39;"
            default: o.unicodeScalars.append(c)
            }
        }
        return o
    }

    /// `mdEmph`.
    static func emph(_ x0: String) -> String {
        if long(x0) > 4000 && soixanteQuatre.t(x0) { return x0 }
        var x = b4.rep(x0, "<b>$1</b>")
        x = b4o.rep(x, "<b>$1$2</b>")
        x = b4f.rep(x, "$1<b>$2$3</b>")
        x = bi.rep(x, "<b><i>$1</i></b>")
        x = gras.rep(x, "<b>$1</b>")
        x = ital.rep(x, "$1<i>$2</i>")
        x = barre.rep(x, "<s>$1</s>")
        return surligne.rep(x, "<mark class=\"md-mk\">$1</mark>")
    }

    /// `mdInline`, au HTML près : la forme que la PWA rend, gardée pour la comparaison.
    public static func enLigneHTML(_ s: String) -> String {
        let h = esc(coupe(s, maxCaracteres)).replacingOccurrences(of: "\u{0000}", with: "")
        let ns = h as NSString
        var segs: [String] = [], fin = 0
        for x in codeRx.r.matches(in: h, range: NSRange(location: 0, length: ns.length)) {
            segs.append(ns.substring(with: NSRange(location: fin, length: x.range.location - fin)))
            segs.append(ns.substring(with: x.range))
            fin = x.range.location + x.range.length
        }
        segs.append(ns.substring(from: fin))
        return segs.map { seg -> String in
            if long(seg) > 2, seg.hasPrefix("`"), seg.hasSuffix("`") {
                return "<code class=\"md-ci\">" + String(seg.dropFirst().dropLast()) + "</code>"
            }
            var jetons: [String] = []
            func jeton(_ html: String) -> String { jetons.append(html); return "\u{0000}\(jetons.count - 1)\u{0000}" }
            let x = lienRx.rep(seg) { m in
                let txt = m[1] ?? "", href = m[2] ?? ""
                if vrai(webRx, href) {
                    let net = href.filter { !"\"'<>`".contains($0) }
                    return jeton("<a href=\"\(net)\" target=\"_blank\" rel=\"noopener noreferrer\">" + emph(txt) + "</a>")
                }
                if vrai(telRx, href) || vrai(mailRx, href) { return jeton("<a href=\"\(href)\">" + emph(txt) + "</a>") }
                if let am = attRx.m(href), let id = am[1], !GardeFous.cleInterdite(id) {
                    return jeton("<a href=\"#\" data-mdatt=\"\(id)\"" + (am[2].map { " data-mdpage=\"\($0)\"" } ?? "") + ">" + emph(txt) + "</a>")
                }
                return m[0] ?? ""
            }
            return jetonRx.rep(emph(x)) { m in m[1].flatMap { Int($0) }.flatMap { $0 < jetons.count ? jetons[$0] : nil } ?? "" }
        }.joined()
    }

    /// `mdInline`, en arbre : ce que l'app dessine. Le HTML ne contient que les balises posées ci-dessus (tout `<` du
    /// texte est échappé), il se relit donc sans ambiguïté.
    public static func enLigne(_ s: String) -> [EnLigne] {
        let h = Array(enLigneHTML(s).unicodeScalars)
        var i = 0
        func attribut(_ tag: String, _ nom: String) -> String? {
            guard let r = tag.range(of: nom + "=\"") else { return nil }
            let reste = tag[r.upperBound...]
            return reste.firstIndex(of: "\"").map { String(reste[..<$0]) }
        }
        func lire(jusqua fin: String?) -> [EnLigne] {
            var out: [EnLigne] = [], texte = ""
            func pousse() { if !texte.isEmpty { out.append(.texte(desEsc(texte))); texte = "" } }
            while i < h.count {
                if h[i] == "<" {
                    var j = i
                    while j < h.count, h[j] != ">" { j += 1 }
                    var tag = ""; tag.unicodeScalars.append(contentsOf: h[i...min(j, h.count - 1)])
                    i = j + 1
                    if tag.hasPrefix("</") { if let fin, tag == "</" + fin + ">" { pousse(); return out }; continue }
                    pousse()
                    if tag == "<b>" { out.append(.gras(lire(jusqua: "b"))) }
                    else if tag == "<i>" { out.append(.italique(lire(jusqua: "i"))) }
                    else if tag == "<s>" { out.append(.barre(lire(jusqua: "s"))) }
                    else if tag.hasPrefix("<mark") { out.append(.surligne(lire(jusqua: "mark"))) }
                    else if tag.hasPrefix("<code") {
                        var c = ""
                        while i < h.count, h[i] != "<" { c.unicodeScalars.append(h[i]); i += 1 }
                        while i < h.count, h[i] != ">" { i += 1 }
                        i += 1
                        out.append(.code(desEsc(c)))
                    } else if tag.hasPrefix("<a") {
                        let cible: Cible
                        if let id = attribut(tag, "data-mdatt") { cible = .document(id: id, page: attribut(tag, "data-mdpage").flatMap { Int($0) }) }
                        else { cible = .adresse(desEsc(attribut(tag, "href") ?? "")) }
                        out.append(.lien(cible, lire(jusqua: "a")))
                    }
                    continue
                }
                texte.unicodeScalars.append(h[i]); i += 1
            }
            pousse()
            return out
        }
        return lire(jusqua: nil)
    }

    static func desEsc(_ s: String) -> String {
        guard s.contains("&") else { return s }
        return s.replacingOccurrences(of: "&lt;", with: "<").replacingOccurrences(of: "&gt;", with: ">")
            .replacingOccurrences(of: "&quot;", with: "\"").replacingOccurrences(of: "&#39;", with: "'")
            .replacingOccurrences(of: "&amp;", with: "&")
    }

    /// Le texte nu d'un arbre en ligne (lecture à voix haute, recherche, titre du sommaire).
    public static func brut(_ n: [EnLigne]) -> String {
        n.map { e -> String in
            switch e {
            case .texte(let t), .code(let t): return t
            case .gras(let c), .italique(let c), .barre(let c), .surligne(let c), .lien(_, let c): return brut(c)
            }
        }.joined()
    }
}

extension MiniMarkdown.Rx {
    static let blancs: Set<Unicode.Scalar> = Set([0x09, 0x0A, 0x0B, 0x0C, 0x0D, 0x20, 0xA0, 0x1680, 0x2028, 0x2029, 0x202F, 0x205F, 0x3000, 0xFEFF]
        .compactMap(Unicode.Scalar.init) + (0x2000...0x200A).compactMap(Unicode.Scalar.init))
}
