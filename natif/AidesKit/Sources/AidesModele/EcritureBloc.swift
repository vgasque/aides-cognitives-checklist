import Foundation

/// ÉCRIRE DANS UN BLOC, ET DÉPOSER CE QU'ON GLISSE (A2044) — ce que l'éditeur par blocs de l'app ajoute aux gestes de la
/// PWA (`BlocsMarkdown`). Le Markdown reste la seule source : le bloc ouvert se montre SANS ses marqueurs de ligne (`##`,
/// `>`), une puce s'y lit « • », une case « ○ » ou « ✓ », et tout se réécrit à l'identique. Fonctions pures, testées.
public extension EditionMarkdown {
    // MARK: - Le bloc ouvert, tel qu'on l'écrit

    /// Ce qui entoure le texte d'un bloc ouvert : `tete` (« ## », « > [!WARNING] ») et le préfixe de chaque ligne (« > »).
    struct Habit: Equatable, Sendable {
        public var tete: String, ligne: String, registre: String?, nature: Nature
        /// Un tableau ou un média n'a pas d'habit : il ne s'ouvre pas en texte.
        public init(tete: String = "", ligne: String = "", registre: String? = nil, nature: Nature = .p) {
            self.tete = tete; self.ligne = ligne; self.registre = registre; self.nature = nature
        }

        /// La source du bloc, d'après ce qu'on lit dans le champ.
        public func source(_ champ: String) -> String {
            let t = nature == .list ? EditionMarkdown.pucesEcrites(champ) : champ
            return tete + (ligne.isEmpty ? t : lignes(t).map { $0.isEmpty ? trimFin(ligne) : ligne + $0 }.joined(separator: "\n"))
        }
        /// Une place dans le champ, rendue à la source ; et l'inverse.
        public func versSource(_ a: Int, _ champ: String) -> Int {
            let avant = lignes(sl(champ, 0, a))
            guard !ligne.isEmpty else { return n(tete) + a }
            let L = lignes(champ)
            var o = n(tete)
            for i in 0..<(avant.count - 1) { o += n(L[i].isEmpty ? trimFin(ligne) : ligne + L[i]) + 1 }
            let der = avant.count - 1
            return o + (L[der].isEmpty ? n(trimFin(ligne)) : n(ligne)) + n(avant[der])
        }
        public func versChamp(_ a: Int, _ champ: String) -> Int {
            // Le champ est court (un bloc) : on cherche la plus grande place dont la source ne dépasse pas `a`.
            var bas = 0, haut = n(champ)
            while bas < haut { let m = (bas + haut + 1) / 2; if versSource(m, champ) <= a { bas = m } else { haut = m - 1 } }
            return bas
        }
        private func trimFin(_ s: String) -> String { finBlancs.rep(s, "") }
        private func lignes(_ s: String) -> [String] { EditionMarkdown.lignes(s) }
        private func sl(_ s: String, _ a: Int, _ b: Int) -> String { EditionMarkdown.sl(s, a, b) }
        private func n(_ s: String) -> Int { EditionMarkdown.n(s) }
    }

    internal static let registreRx = Rx(#"^[ \t]*>[ \t]*(\[!\s*([A-Za-zÀ-ÿ]{2,12})\s*\])[ \t]*(.*)\z"#)
    internal static let chevronRx = Rx(#"^[ \t]*>[ \t]?"#)

    /// Ouvrir un bloc : son habit, et le texte à montrer dans le champ.
    static func ouvrir(_ src: String) -> (habit: Habit, champ: String) {
        let k = nature(src)
        switch k {
        case .h:
            let m = Rx(#"^#{1,6}[ \t]*"#).m(src)?[0] ?? ""
            return (Habit(tete: m, nature: .h), sl(src, n(m)))
        case .q:
            var L = lignes(src)
            if let m = registreRx.m(L[0]) {
                let reste = trim(m[3] ?? "")
                L.removeFirst()
                let corps = (reste.isEmpty ? [] : [reste]) + L.map { chevronRx.rep($0, "") }
                return (Habit(tete: "> " + (m[1] ?? "") + "\n", ligne: "> ", registre: (m[2] ?? "").uppercased(), nature: .q), corps.joined(separator: "\n"))
            }
            return (Habit(ligne: "> ", nature: .q), L.map { chevronRx.rep($0, "") }.joined(separator: "\n"))
        case .list: return (Habit(nature: .list), pucesLues(src))
        default: return (Habit(nature: k), src)
        }
    }

    /// Les puces montrées dans le champ, une unité pour une unité : « - » → « • », « [ ] » → « [○] », « [x] » → « [✓] »,
    /// et le « ! » d'une image d'élément → le caractère d'une pièce jointe (sa vignette s'y dessine).
    static func pucesLues(_ v: String) -> String {
        lignes(v).map { l in
            if mediaItemRx.t(l) { return Rx(#"^(\s+)!"#).rep(l, "$1\u{FFFC}") }
            guard let m = listeRx.m(l) else { return l }
            let tete = m[0] ?? "", b = m[1] ?? "", reste = sl(l, n(tete))
            var t = sl(tete, n(b))
            if m[2] != nil { t = "•" + sl(t, 1) }
            if m[5] != nil { t = t.replacingOccurrences(of: "[ ]", with: "[○]").replacingOccurrences(of: "[x]", with: "[✓]").replacingOccurrences(of: "[X]", with: "[✓]") }
            return b + t + reste
        }.joined(separator: "\n")
    }
    static func pucesEcrites(_ v: String) -> String {
        lignes(v).map { l in
            var x = Rx(#"^(\s+)\x{FFFC}!?\["#).rep(l, "$1![")
            x = Rx(#"^(\s*)•(\s)"#).rep(x, "$1-$2")
            x = Rx(#"^(\s*(?:[-*+]|[0-9]{1,3}[.)])\s+)\[○\]"#).rep(x, "$1[ ]")
            return Rx(#"^(\s*(?:[-*+]|[0-9]{1,3}[.)])\s+)\[✓\]"#).rep(x, "$1[x]")
        }.joined(separator: "\n").replacingOccurrences(of: "\u{FFFC}", with: "")
    }

    // MARK: - Les marques, pour dessiner le texte pendant qu'on l'écrit

    enum StyleMarque: String, Sendable { case gras, italique, barre, surligne, code, lien, media, puce, tache }
    /// Un passage stylé : `de..<a`, dont `ouvre` unités de tête et `ferme` unités de fin sont des marqueurs.
    struct Marque: Equatable, Sendable {
        public var style: StyleMarque, de: Int, a: Int, ouvre: Int, ferme: Int
        /// Pour un lien, sa cible ; pour un média, son identifiant.
        public var cible: String
    }
    internal static let mCode = Rx(#"`([^`\n]+)`"#), mLien = Rx(#"\[([^\]\n]{1,200})\]\(([^()\s]{0,500})\)"#)
    internal static let mGras = Rx(#"\*\*((?:[^*\n]|\*[^*\n]+\*)+?)\*\*"#), mItal = Rx(#"(?<!\*)\*(?=[^*\s])([^*\n]*[^*\s])\*(?!\*)"#)
    internal static let mBarre = Rx(#"~~([^~\n]+)~~"#), mSurl = Rx(#"==([^=\n]+)=="#)
    internal static let mMedia = Rx(#"^(\s+)\x{FFFC}\[[^\]]{0,300}\]\((?:img|vid):([A-Za-z0-9_-]{1,64})\).*\z"#)

    /// Les marques du texte montré dans le champ (`ouvrir`), dans l'ordre des lignes.
    static func marques(_ champ: String, liste: Bool = false) -> [Marque] {
        var out: [Marque] = [], o = 0
        for l in lignes(champ) {
            let k = n(l)
            defer { o += k + 1 }
            if k == 0 { continue }
            let ns = l as NSString, tout = NSRange(location: 0, length: k)
            if liste, let m = mMedia.r.firstMatch(in: l, range: tout) {
                out.append(Marque(style: .media, de: o + m.range(at: 1).length, a: o + k, ouvre: 1, ferme: k - m.range(at: 1).length - 1, cible: ns.substring(with: m.range(at: 2))))
                continue
            }
            if liste, let m = Rx(#"^(\s*)((?:•|[-*+]|[0-9]{1,3}[.)])\s+)(\[[○✓]\]\s+)?"#).r.firstMatch(in: l, range: tout) {
                let t = m.range(at: 3)
                out.append(Marque(style: .puce, de: o + m.range(at: 1).length, a: o + NSMaxRange(m.range(at: 2)), ouvre: 0, ferme: 0, cible: ""))
                if t.location != NSNotFound { out.append(Marque(style: .tache, de: o + t.location, a: o + NSMaxRange(t), ouvre: 1, ferme: t.length - 2, cible: ns.substring(with: NSRange(location: t.location + 1, length: 1)))) }
            }
            var code: [NSRange] = []
            func libre(_ r: NSRange) -> Bool { !code.contains { NSIntersectionRange($0, r).length > 0 } }
            func suis(_ rx: Rx, _ s: StyleMarque, _ marque: Int) {
                for m in rx.r.matches(in: l, range: tout) where libre(m.range) {
                    out.append(Marque(style: s, de: o + m.range.location, a: o + NSMaxRange(m.range), ouvre: marque, ferme: marque, cible: ""))
                    if s == .code { code.append(m.range) }
                }
            }
            suis(mCode, .code, 1)
            for m in mLien.r.matches(in: l, range: tout) where libre(m.range) {
                out.append(Marque(style: .lien, de: o + m.range.location, a: o + NSMaxRange(m.range), ouvre: 1, ferme: m.range.length - 1 - m.range(at: 1).length, cible: ns.substring(with: m.range(at: 2))))
                code.append(NSRange(location: NSMaxRange(m.range(at: 1)), length: NSMaxRange(m.range) - NSMaxRange(m.range(at: 1))))
            }
            suis(mGras, .gras, 2); suis(mItal, .italique, 1); suis(mBarre, .barre, 2); suis(mSurl, .surligne, 2)
        }
        return out
    }

    // MARK: - Les touches, sur la source du bloc ouvert

    enum Touche: Equatable, Sendable { case rien, ecrire(Saisie), couper(Coupe), precedent }
    /// Entrée (A829, A809) : la suite d'une liste, la sortie d'une puce vide, ou le bloc suivant.
    static func toucheEntree(_ v: String, _ a: Int, _ b: Int) -> Touche {
        let k = nature(v)
        if k == .list || k == .q {
            if let s = entree(v, a, b) {
                if let x = sortieBloc(s.texte, s.a, k) { return .couper(x) }
                return .ecrire(s)
            }
            return .ecrire(splice(v, min(a, b), max(a, b), k == .q ? "\n> " : "\n"))
        }
        switch entreeBloc(v, a, b) {
        case .rien: return .rien
        case .ligne: return .ecrire(splice(v, min(a, b), max(a, b), "\n"))
        case .coupe(let c): return .couper(c)
        }
    }
    /// Effacer au début d'une ligne (A832) : une puce remonte d'un niveau, un titre redevient un paragraphe ; au début d'un
    /// paragraphe, on rejoint le bloc d'avant. nil : l'effacement ordinaire.
    static func toucheEffacer(_ v: String, _ a: Int) -> Touche? {
        let k = nature(v)
        if k == .list {
            let ls = a == 0 ? 0 : dernierNL(v, a - 1) + 1
            var le = prochainNL(v, ls); if le < 0 { le = n(v) }
            guard let m = listeRx.m(sl(v, ls, le)), a == 0 || a - ls == n(m[0] ?? "") else { return nil }
            return niveau(v, ls + n(m[0] ?? ""), ls + n(m[0] ?? ""), sortir: true).map(Touche.ecrire)
        }
        if let p = enParagraphe(v, a) { return .ecrire(Saisie(texte: p, a: 0, b: 0)) }
        return a == 0 && (vide(v) || k == .p) ? .precedent : nil
    }
    /// Le registre d'un encadré ouvert, changé ou posé ; le même registre rend le texte à un paragraphe.
    static func habiller(_ src: String, registre: String) -> String {
        let (h, champ) = ouvrir(src)
        if h.nature == .q, h.registre == registre { return champ }
        let t = h.nature == .list ? src : champ
        return "> [!" + registre + "]\n" + lignes(t).map { $0.isEmpty ? ">" : "> " + $0 }.joined(separator: "\n")
    }
    /// Un autre type pour tout le bloc ; le même type le rend à un paragraphe.
    static func changerType(_ src: String, _ g: Genre, tache: Bool = false) -> String {
        let (h, champ) = ouvrir(src)
        let L = lignes(src).filter { !vide($0) }
        let estTache = !L.isEmpty && L.allSatisfy { !listeRx.t($0) || listeRx.m($0)?[5] != nil }
        func net(_ l: String) -> String { listeRx.m(l).map { sl(l, n($0[0] ?? "")) } ?? l }
        let actuel: Genre = h.nature == .h ? (n(finBlancs.rep(h.tete, "")) == 1 ? .h1 : n(finBlancs.rep(h.tete, "")) == 2 ? .h2 : .h3)
            : h.nature == .list ? (listeRx.m(L.first ?? "")?[2] != nil ? .ul : .ol) : .p
        if g.liste {
            if h.nature == .list {
                if actuel == g && estTache == tache { return L.map(net).map(trim).joined(separator: "\n") }
                var no: [Int: Int] = [:]
                return L.map { l in
                    guard let m = listeRx.m(l) else { return l }
                    let d = n(m[1] ?? ""); no[d, default: 0] += 1
                    for k in no.keys where k > d { no[k] = 0 }
                    let fait = m[5].map { trim($0).lowercased() == "[x]" } ?? false
                    return (m[1] ?? "") + (g == .ol ? "\(no[d]!). " : "- ") + (tache ? (fait ? "[x] " : "[ ] ") : "") + sl(l, n(m[0] ?? ""))
                }.joined(separator: "\n")
            }
            let T = lignes(champ).filter { !vide($0) }
            return (T.isEmpty ? [""] : T).enumerated().map { (g == .ol ? "\($0.offset + 1). " : "- ") + (tache ? "[ ] " : "") + trim($0.element) }.joined(separator: "\n")
        }
        let texte = h.nature == .list ? L.map(net).map(trim) : lignes(champ)
        if g.titre && !(h.nature == .h && actuel == g) {
            let un = texte.map(trim).filter { !$0.isEmpty }.joined(separator: " ")
            return (g == .h1 ? "# " : g == .h2 ? "## " : "### ") + un
        }
        return texte.joined(separator: "\n")
    }

    /// Le bloc ne porte que ses marqueurs (« ## », « - », « > [!NOTE] ») : rien d'écrit.
    static func sansTexte(_ src: String) -> Bool {
        let (h, c) = ouvrir(src)
        return lignes(c).allSatisfy { l in vide(h.nature == .list ? sl(l, n(Rx(#"^\s*(?:•|[-*+]|[0-9]{1,3}[.)])\s*(\[[○✓]\]\s*)?"#).m(l)?[0] ?? "")) : l) }
    }
    /// Le corps autour d'un bloc ouvert, recollé ; `a` : la ligne où le bloc commence.
    static func assembler(_ avant: [String], _ src: String, _ apres: [String]) -> (texte: String, a: Int) {
        var pre = avant; while let d = pre.last, vide(d) { pre.removeLast() }
        var post = apres; while let f = post.first, vide(f) { post.removeFirst() }
        if vide(src) { return (coller([pre, post.isEmpty || pre.isEmpty ? [] : [""], post]).joined(separator: "\n"), pre.isEmpty ? 0 : pre.count + 1) }
        let a = pre.isEmpty ? 0 : pre.count + 1
        return ((pre.isEmpty ? [] : pre + [""]) + lignes(src) + (post.isEmpty ? [] : [""] + post)).joined(separator: "\n").asCouple(a)
    }
    static func decoupe(_ body: String) -> [String] { lignes(body) }

    // MARK: - Glisser (A1246, A1257, A612, A847, A848, A1239, A1242)

    enum LieuMedia: Hashable, Sendable { case puce(ligne: Int), cellule(r: Int, c: Int, i: Int) }
    enum Prise: Hashable, Sendable { case blocs([Int]), puce(bloc: Int, k: Int), media(bloc: Int, LieuMedia) }
    enum Depot: Hashable, Sendable {
        case entre(Int)                                  // avant le bloc n (nombre de blocs : à la fin)
        case puce(bloc: Int, k: Int, apres: Bool)        // une ligne de pose entre deux puces
        case dansPuce(bloc: Int, k: Int)                 // un média sous le texte d'une puce
        case dansCase(bloc: Int, r: Int, c: Int)
    }
    /// Une vraie liste : elle commence par un élément sans retrait.
    static func estListe(_ body: String, _ p: Plage) -> Bool {
        let l = lignes(body)[p.a]; return p.genre.liste && itemRx.t(l) && ind(l) == 0
    }
    /// Ce que l'objet pris peut viser : des puces (`mdPuces`), l'intérieur d'une puce ou d'une case (un média).
    static func vise(_ body: String, _ prise: Prise) -> (puces: Bool, dedans: Bool) {
        switch prise {
        case .puce: return (true, false)
        case .media: return (false, true)
        case .blocs(let ids):
            let R = plages(body)
            let tousMedias = !ids.isEmpty && ids.allSatisfy { R.indices.contains($0) && R[$0].genre.media && mediaRef(source(body, R[$0])) != nil }
            if tousMedias { return (false, true) }
            if case .lignes? = enPuces(body, ids) { return (true, false) }
            return (false, false)
        }
    }
    /// Déposer : le corps d'après, la ligne où l'objet est posé, et le mot à dire. nil : rien ne change.
    static func deposer(_ body: String, _ prise: Prise, _ depot: Depot) -> (texte: String, ligne: Int, mot: String)? {
        let R = plages(body), L = lignes(body)
        func remplacer(_ b: String, _ i: Int, _ src: String) -> String {
            let R = plages(b), L = lignes(b)
            return (tr(L, 0, R[i].a) + lignes(src) + tr(L, R[i].e)).joined(separator: "\n")
        }
        func ligneBloc(_ b: String, _ i: Int) -> Int { let P = plages(b); return P.isEmpty ? 0 : P[min(max(i, 0), P.count - 1)].a }
        func rendu(_ b: String, _ ln: Int, _ mot: String) -> (texte: String, ligne: Int, mot: String)? { b == body ? nil : (b, ln, mot) }

        func puces(_ rm: [Retrait], _ pay: [String], _ nb: Int, _ i: Int, _ k: Int, _ apres: Bool, _ mot: String) -> (texte: String, ligne: Int, mot: String)? {
            guard R.indices.contains(i), let l = ligneElement(source(body, R[i]), k), let sp = etenduePuce(body, R[i].a + l) else { return nil }
            return poserPuces(body, retirer: rm, pay, PosePuce(ligne: apres ? sp.e : sp.a, retrait: sp.ind, marqueur: marqueur(L[R[i].a + l]))).map { ($0.texte, $0.ln, mot) }
        }

        switch prise {
        case .blocs(let ids0):
            let ids = Set(ids0).filter { R.indices.contains($0) }.sorted()
            guard !ids.isEmpty else { return nil }
            switch depot {
            case .entre(let k):
                return deplacerBlocs(body, ids, vers: k).flatMap { rendu($0.texte, ligneBloc($0.texte, $0.i), ids.count > 1 ? "\(ids.count) blocs déplacés" : "Déplacé") }
            case .puce(let i, let k, let ap):
                guard !ids.contains(i), case .lignes(let pay, let nb)? = enPuces(body, ids) else { return nil }
                return puces(ids.map { Retrait(a: R[$0].a, e: R[$0].e, bloc: true) }, pay, nb, i, k, ap, nb > 1 ? "\(nb) puces posées dans la liste" : "Posé en puce dans la liste")
            case .dansPuce, .dansCase:
                let refs = ids.compactMap { mediaRef(source(body, R[$0])) }
                guard refs.count == ids.count else { return nil }
                let i: Int, src: String?, mot: String
                if case .dansPuce(let b, let k) = depot {
                    guard R.indices.contains(b), !ids.contains(b), let l = ligneElement(source(body, R[b]), k) else { return nil }
                    i = b; src = mediaDansElement(source(body, R[b]), l, refs.map(\.ref))?.texte; mot = " dans la liste"
                } else if case .dansCase(let b, let r, let c) = depot {
                    guard R.indices.contains(b), !ids.contains(b), R[b].genre == .tbl else { return nil }
                    i = b; src = placerDansTableau(source(body, R[b]), r, c, refs); mot = " dans le tableau"
                } else { return nil }
                guard let src else { return nil }
                var v = remplacer(body, i, src)
                for x in ids.reversed() { if let d = supprimerBloc(v, x) { v = d.texte } }
                return rendu(v, ligneBloc(v, i - ids.filter { $0 < i }.count), (ids.count > 1 ? "\(ids.count) médias déplacés" : "Déplacé") + mot)
            }
        case .puce(let i, let k):
            guard R.indices.contains(i), let l = ligneElement(source(body, R[i]), k), let sp = etenduePuce(body, R[i].a + l) else { return nil }
            let pay = tr(L, sp.a, sp.e).map { vide($0) ? "" : sl($0, min(sp.ind, ind($0))) }
            let rm = [Retrait(a: sp.a, e: sp.e, bloc: sp.a == R[i].a && sp.e >= R[i].e)]
            switch depot {
            case .puce(let j, let q, let ap): return puces(rm, pay, 1, j, q, ap, "Puce déplacée")
            case .entre(let kb):
                let dst: PosePuce
                if R.indices.contains(kb - 1), estListe(body, R[kb - 1]) { dst = PosePuce(ligne: R[kb - 1].e, marqueur: marqueur(L[R[kb - 1].a])) }
                else if R.indices.contains(kb), estListe(body, R[kb]) { dst = PosePuce(ligne: R[kb].a, marqueur: marqueur(L[R[kb].a])) }
                else { dst = PosePuce(ligne: kb < R.count ? R[kb].a : R[R.count - 1].e, aPart: true) }
                return poserPuces(body, retirer: rm, pay, dst).map { ($0.texte, $0.ln, dst.aPart ? "Puce sortie de sa liste" : "Puce déplacée") }
            default: return nil
            }
        case .media(let i, let lieu):
            guard R.indices.contains(i) else { return nil }
            let s = source(body, R[i]), hors: (texte: String, media: MediaRef)?, liste: Bool
            switch lieu {
            case .puce(let ln): hors = oterMediaElement(s, ln); liste = true
            case .cellule(let r, let c, let q): hors = oterDeCase(s, r, c, q); liste = false
            }
            guard let hors else { return nil }
            let v = remplacer(body, i, hors.texte), P = plages(v)
            switch depot {
            case .entre(let kb):
                let c = insererBloc(v, apres: kb - 1, hors.media.ref)
                return rendu(c.texte, ligneBloc(c.texte, c.i), liste ? "Sortie de la liste" : "Sortie du tableau")
            case .dansPuce(let b, let k):
                guard P.indices.contains(b), let l = ligneElement(source(v, P[b]), k), let x = mediaDansElement(source(v, P[b]), l, [hors.media.ref]) else { return nil }
                return rendu(remplacer(v, b, x.texte), P[b].a, "Déplacé dans la liste")
            case .dansCase(let b, let r, let c):
                guard P.indices.contains(b), P[b].genre == .tbl, let x = placerDansTableau(source(v, P[b]), r, c, [hors.media]) else { return nil }
                return rendu(remplacer(v, b, x), P[b].a, "Déplacé dans le tableau")
            case .puce: return nil
            }
        }
    }

    /// Ce que la pose écrira, dit avant de lâcher (A1257).
    static func motDepot(_ body: String, _ prise: Prise, _ depot: Depot) -> String {
        let R = plages(body), L = lignes(body)
        func court(_ s: String) -> String { let t = MiniMarkdown.brut(MiniMarkdown.enLigne(trim(s))); return t.count > 34 ? String(t.prefix(33)) + "…" : t }
        switch depot {
        case .entre(let k):
            if case .puce = prise {
                let l = (R.indices.contains(k - 1) && estListe(body, R[k - 1])) || (R.indices.contains(k) && estListe(body, R[k]))
                return l ? "Ici · dans la liste" : "Ici · nouvelle liste"
            }
            if k <= 0 { return "En tête" }
            let m = court(nomBloc(body, k - 1)); return m.isEmpty ? "Ici" : "Ici · après « \(m) »"
        case .puce(let i, let k, _):
            guard R.indices.contains(i), let l = ligneElement(source(body, R[i]), k) else { return "Ici" }
            let sous = niveauDe(lignes(source(body, R[i])), l) > 1
            if case .puce = prise { return "Ici · " + (sous ? "en sous-puce" : "dans la liste") }
            var nb = 1
            if case .blocs(let ids) = prise, case .lignes(_, let q)? = enPuces(body, ids) { nb = q }
            return "Ici · en " + (nb > 1 ? "\(nb) " : "") + (sous ? "sous-puce" : "puce") + (nb > 1 ? "s" : "")
        case .dansPuce(let i, let k):
            guard R.indices.contains(i), let l = ligneElement(source(body, R[i]), k) else { return "Dans la puce" }
            return "Dans « \(court(sl(L[R[i].a + l], n(itemRx.m(L[R[i].a + l])?[0] ?? "")))) »"
        case .dansCase(let i, let r, let c):
            guard R.indices.contains(i), let t = tableau(source(body, R[i]), a: 0) else { return "Dans la case" }
            let nom = t.avecTete && t.tete.indices.contains(c) ? court(t.tete[c]) : ""
            return "Dans la case, " + (t.avecTete && r == 0 ? "en-tête" : "ligne \(t.avecTete ? r : r + 1)") + (nom.isEmpty ? ", colonne \(c + 1)" : ", " + nom)
        }
    }
    /// Un bloc en quelques mots, pour le plan et le bandeau du glisser.
    static func nomBloc(_ body: String, _ i: Int) -> String {
        let R = plages(body); guard R.indices.contains(i) else { return "" }
        let s = source(body, R[i]), l = lignes(s)
        func net(_ t: String) -> String { MiniMarkdown.brut(MiniMarkdown.enLigne(trim(t))) }
        switch R[i].genre {
        case .hr: return "Séparateur"
        case .tbl: let t = tableau(s, a: 0); return "Tableau, \(t?.rangees.count ?? 0) ligne" + ((t?.rangees.count ?? 0) > 1 ? "s" : "")
        case .img, .vid: let c = mediaRef(s)?.legende ?? ""; return c.isEmpty ? (R[i].genre == .vid ? "Vidéo" : "Image") : c
        case .code: return net(l.dropFirst().first ?? "Code")
        case .ul, .ol: return net(listeRx.m(l[0]).map { sl(l[0], n($0[0] ?? "")) } ?? l[0])
        case .h1, .h2, .h3, .p, .q: let c = ouvrir(s).champ; return net(lignes(c).first { !vide($0) } ?? "")
        }
    }
    static func nomPrise(_ body: String, _ p: Prise) -> String {
        let R = plages(body)
        switch p {
        case .blocs(let ids): return ids.count > 1 ? "\(ids.count) blocs" : nomBloc(body, ids.first ?? 0)
        case .puce(let i, let k):
            guard R.indices.contains(i), let l = ligneElement(source(body, R[i]), k) else { return "Puce" }
            let t = lignes(source(body, R[i]))[l]; return MiniMarkdown.brut(MiniMarkdown.enLigne(sl(t, n(listeRx.m(t)?[0] ?? ""))))
        case .media: return "Image"
        }
    }
}

private extension String { func asCouple(_ a: Int) -> (texte: String, a: Int) { (self, a) } }
