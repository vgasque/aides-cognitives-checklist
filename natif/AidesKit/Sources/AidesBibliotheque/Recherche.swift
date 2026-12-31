import Foundation
import AidesModele

/// La recherche de la bibliothèque, portée de la PWA (A735-A739) : requête nettoyée (`qTerms`),
/// pertinence (`qScore`), pluriel replié (`qStems`), graphies soudées (`hayPlus`), tolérance
/// orthographique (`spellFix`) et extrait (`searchSnippet`).
///
/// Déterministe, sans dictionnaire livré ni apprentissage : la même frappe rend le même ordre.
public enum Recherche {

    // MARK: - La requête (`qTerms`, A736)

    static let motsVides: Set<String> = ["le", "la", "les", "un", "une", "des", "du", "de", "au", "aux",
                                         "et", "ou", "en", "dans", "sur", "pour", "par", "avec"]

    private static let elision = RegexFixe(/(^|[^\p{L}\p{N}])(?:[ldnsjmtc]|qu)['’‘ʼ](?=\p{L})/.ignoresCase())

    /// Les termes CHERCHÉS : chaînes repliées (`Texte.replie`), sans doublon, dans l'ordre de la frappe.
    /// Un article élidé (l', d', qu'…) tombe ; un mot vide n'est pas exigé, sauf tapé tout en
    /// capitales (« LES » est aussi un sigle) ou si la requête n'a que cela.
    public static func termes(_ q: String) -> [String] {
        let sansElision = q.replacing(elision.r) { String($0.output.1) }
        var tous: [String] = [], sujet: [String] = []
        for w in Texte.mots(sansElision) {
            let n = Texte.replie(w)
            guard !n.isEmpty else { continue }
            tous.append(n)
            let sigle = w.count > 1 && w == w.uppercased() && w != w.lowercased()
            if sigle || !(motsVides.contains(n) || w == "à" || w == "À") { sujet.append(n) }
        }
        var vus = Set<String>()
        return (sujet.isEmpty ? tous : sujet).filter { vus.insert($0).inserted }
    }

    /// `qStems` (A738) : « s »/« x » final retiré, « -aux » → « -al ». Ne vaut qu'en FIN de mot.
    public static func racines(_ t: String) -> [String] {
        var a: [String] = []
        let c = Array(t)
        if c.count >= 4, let d = c.last, d == "s" || d == "x" { a.append(String(c.dropLast())) }
        if c.count >= 6, t.hasSuffix("aux"), c[c.count - 4] != "e" { a.append(String(c.dropLast(3)) + "al") }
        return a
    }

    // MARK: - Où tombe un terme (`qHit`)

    /// 3 = mot entier, 2 = début de mot, 1 = fragment, 0 = absent. `fin` : n'admettre que les
    /// occurrences en fin de mot. Borné à 400 occurrences.
    public static func touche(_ texte: String, _ terme: String, fin: Bool = false) -> Int {
        touche(Array(texte.unicodeScalars), Array(terme.unicodeScalars), fin: fin)
    }

    static func touche(_ n: [Unicode.Scalar], _ t: [Unicode.Scalar], fin: Bool) -> Int {
        guard !n.isEmpty, !t.isEmpty, t.count <= n.count else { return 0 }
        var meilleur = 0, k = 0, i = 0
        while i <= n.count - t.count {
            if n[i] == t[0] && n[i..<(i + t.count)].elementsEqual(t) {
                k += 1
                if k > 400 { break }
                let d = i == 0 || !Texte.estLettreOuChiffre(n[i - 1])
                let f = i + t.count >= n.count || !Texte.estLettreOuChiffre(n[i + t.count])
                if d && f { return 3 }
                if !fin || f { if d { meilleur = 2 } else if meilleur == 0 { meilleur = 1 } }
            }
            i += 1
        }
        return meilleur
    }

    /// `qHitT` : le terme, ou à défaut une de ses formes repliées en fin de mot.
    public static func toucheOuRacine(_ texte: String, _ terme: String) -> Int {
        let n = Array(texte.unicodeScalars)
        var v = touche(n, Array(terme.unicodeScalars), fin: false)
        if v < 3 {
            for r in racines(terme) { v = max(v, touche(n, Array(r.unicodeScalars), fin: true)) }
        }
        return v
    }

    /// `hayMatch` : chaque terme est présent quelque part (ET logique).
    public static func correspond(_ meule: String, _ termes: [String]) -> Bool {
        termes.allSatisfy { t in
            meule.contains(t) || racines(t).contains { touche(meule, $0, fin: true) > 0 }
        }
    }

    // MARK: - La meule (`ficheHaystack`, `protocolHaystack`)

    /// `hayPlus` (A738) : on AJOUTE la forme soudée des mots à trait d'union et des « nombre unité ».
    /// Lu octet par octet : en expressions régulières, cette lecture prenait la moitié du temps d'une première recherche.
    public static func avecGraphiesSoudees(_ h: String) -> String {
        let u = Array(h.utf8), n = u.count
        func chiffre(_ i: Int) -> Bool { i < n && (48...57).contains(u[i]) }
        func min(_ i: Int) -> Bool { i < n && (97...122).contains(u[i]) }
        func mot(_ i: Int) -> Bool { chiffre(i) || min(i) }
        func finMot(_ i: Int) -> Int { var j = i; while mot(j) { j += 1 }; return j }
        func texte(_ a: Int, _ b: Int) -> String { String(decoding: u[a..<b], as: UTF8.self) }
        var x: [String] = [], unites: [String] = [], i = 0
        // [a-z0-9]+(-[a-z0-9]+)+
        while i < n {
            guard mot(i) else { i += 1; continue }
            var j = finMot(i), traits = false
            while j < n, u[j] == 45, mot(j + 1) { j = finMot(j + 1); traits = true }
            if traits { x.append(texte(i, j).replacingOccurrences(of: "-", with: "")) }
            i = j
        }
        // (\d+([.,]\d+)?)[blanc]([a-zµ]{1,3})(?![a-z0-9])
        func unite(_ d: Int, _ f: Int) -> Int? {   // le nombre est d..<f ; rend la fin de l'unité
            var k = f
            if k < n, u[k] == 32 { k += 1 } else if k + 1 < n, u[k] == 0xC2, u[k + 1] == 0xA0 { k += 2 }
            else if k + 2 < n, u[k] == 0xE2, u[k + 1] == 0x80, u[k + 2] == 0xAF { k += 3 } else { return nil }
            var fins: [Int] = [], j = k
            while fins.count < 3 {
                if min(j) { j += 1 } else if j + 1 < n, u[j] == 0xC2, u[j + 1] == 0xB5 { j += 2 } else { break }
                fins.append(j)
            }
            guard let e = fins.last(where: { !mot($0) }) else { return nil }
            unites.append(texte(d, f) + texte(k, e))
            return e
        }
        i = 0
        while i < n {
            guard chiffre(i) else { i += 1; continue }
            var f = i
            while chiffre(f) { f += 1 }
            var g = f
            if f < n, u[f] == 46 || u[f] == 44, chiffre(f + 1) { g = f + 1; while chiffre(g) { g += 1 } }
            if g > f, let e = unite(i, g) { i = e } else if let e = unite(i, f) { i = e } else { i = f }
        }
        x += unites
        guard !x.isEmpty else { return h }
        var vus = Set<String>()
        return h + " " + x.filter { vus.insert($0).inserted }.joined(separator: " ")
    }

    /// Tout le texte d'une aide qu'une recherche peut trouver, replié. Le nom de catégorie est
    /// fourni par l'appelant (il ne vit pas sur l'aide, qui n'en porte que l'identifiant).
    public static func meule(_ a: Aide, categorie: String = "") -> String {
        let txt = Etape.texte
        var p: [String] = [a.titre, a.commun.discriminant, a.commun.code, a.local]
        p += a.items(role: .critere).map(txt)
        p += a.items(role: .surveiller).map(txt)
        p += a.items(role: .repere).map(txt)
        p += a.items(role: .faire).filter(\.memoire).map(txt)
        p += a.items(role: .differentiel).map(txt)
        p += a.commun.sources
        for b in a.blocs {
            p.append(b.titre); p.append(b.question ?? "")
            p += a.items(du: b).map(txt)
            p += (b.options ?? []).map(\.libelle)
        }
        // `ficheSnipPlus` (A738) : notes, phases, jalons, complications, minuteurs, compteurs, documents, légendes
        p += a.items.map(\.note)
        for b in a.blocs { p.append(b.phase); p.append(b.libelleSuivant ?? ""); p += b.jalons.map(\.texte) }
        p += a.excursions.map(\.libelle)
        for m in a.minuteurs { p.append(m.libelle); p.append(m.aEcheance) }
        p += a.compteurs.map(\.libelle)
        p += a.commun.documents.map(\.nom)
        p += a.commun.images.map(\.legende)
        let corps = avecGraphiesSoudees(Texte.replie(Texte.sansGras(p.filter { !$0.isEmpty }.joined(separator: " "))))
        return corps + " " + Texte.replie(categorie)
    }

    public static func meule(_ pr: Protocole, categorie: String = "", nu: String? = nil) -> String {
        var p: [String] = [pr.titre, pr.commun.discriminant, pr.commun.code, nu ?? TexteRedige.sansBalises(pr.texte)]
        p += pr.commun.sources
        p += pr.commun.documents.map(\.nom)
        p += pr.commun.images.map(\.legende)
        return avecGraphiesSoudees(Texte.replie(p.filter { !$0.isEmpty }.joined(separator: " "))) + " " + Texte.replie(categorie)
    }

    // MARK: - La pertinence (`qScore`, A735)

    static let poidsTitre = [0, 50, 80, 100], poidsDiscriminant = [0, 30, 45, 60],
               poidsCategorie = [0, 15, 25, 30], poidsCorps = [0, 8, 15, 20]

    /// `qSq` : replié, mots séparés d'une seule espace.
    static func serre(_ s: String) -> String { Texte.mots(Texte.replie(s)).joined(separator: " ") }

    /// Une SOMME PAR TERME, du meilleur lieu où il tombe (titre et code > discriminant > catégorie
    /// > contenu ; mot entier > début de mot > fragment), plus trois primes : tous les termes dans
    /// le titre, la requête d'un seul tenant dans le titre, le titre ÉGAL à la requête.
    public static func score(titre: String, code: String, discriminant: String, categorie: String,
                             requete q: String, meule: String) -> Int {
        let T = termes(q)
        guard !T.isEmpty else { return 0 }
        let ti = serre(titre), co = serre(code), di = serre(discriminant), ca = serre(categorie)
        var s = 0, nTi = 0
        for t in T {
            let a = toucheOuRacine(ti, t)
            if a > 0 { nTi += 1 }
            let v = max(poidsTitre[a], poidsTitre[toucheOuRacine(co, t)],
                        poidsDiscriminant[toucheOuRacine(di, t)], poidsCategorie[toucheOuRacine(ca, t)])
            s += v > 0 ? v : poidsCorps[toucheOuRacine(meule, t)]
        }
        let ph = serre(q)
        if T.count > 1 && nTi == T.count { s += 200 }
        if !ph.isEmpty && ti == ph { s += 400 }
        else if ph.contains(" ") {
            if (" " + ti + " ").contains(" " + ph + " ") { s += 100 } else if meule.contains(ph) { s += 30 }
        }
        return s
    }

    // MARK: - La tolérance orthographique (`spellFix`, A739)

    static let longueurMin = 4

    /// Damerau-Levenshtein BORNÉE (sortie dès que la ligne dépasse le budget) ; transposition = 1.
    public static func distance(_ a: String, _ b: String, max: Int) -> Int {
        let x = Array(a.unicodeScalars), y = Array(b.unicodeScalars)
        let m = x.count, n = y.count
        if abs(m - n) > max { return max + 1 }
        var p2: [Int]? = nil, p1 = Array(0...n), cu = [Int](repeating: 0, count: n + 1)
        guard m > 0 else { return n }
        for i in 1...m {
            cu[0] = i
            var meilleur = i
            if n > 0 {
                for j in 1...n {
                    let c = x[i - 1] == y[j - 1] ? 0 : 1
                    var v = Swift.min(cu[j - 1] + 1, p1[j] + 1, p1[j - 1] + c)
                    if let p2, i > 1, j > 1, x[i - 1] == y[j - 2], x[i - 2] == y[j - 1] { v = Swift.min(v, p2[j - 2] + 1) }
                    cu[j] = v
                    meilleur = Swift.min(meilleur, v)
                }
            }
            if meilleur > max { return max + 1 }
            let t = p2
            p2 = p1; p1 = cu; cu = t ?? [Int](repeating: 0, count: n + 1)
        }
        return p1[n]
    }

    /// Le vocabulaire de VOTRE bibliothèque (`libVocab`) : mots de 4 lettres et plus des titres,
    /// codes, discriminants, et des noms fournis (catégories).
    public static func vocabulaire(_ textes: [String]) -> [String] {
        var s = Set<String>()
        for v in textes {
            for w in Texte.replie(v).split(whereSeparator: { !($0.isASCII && ($0.isLetter || $0.isNumber)) })
            where w.count >= longueurMin { s.insert(String(w)) }
        }
        return s.sorted()
    }

    /// Le vocabulaire du CONTENU (`libVocabCorps`) : les mots des meules, 4 à 24 lettres, sans
    /// nombre pur, 4000 par élément au plus.
    public static func vocabulaireDuContenu(_ meules: [String]) -> [String] {
        var s = Set<String>()
        for h in meules {
            var u = Set<String>()
            for w in h.split(whereSeparator: { !($0.isASCII && ($0.isLetter || $0.isNumber)) }) {
                let m = String(w)
                if m.count >= longueurMin && m.count <= 24 && !m.allSatisfy(\.isNumber) {
                    u.insert(m)
                    if u.count >= 4000 { break }
                }
            }
            s.formUnion(u)
        }
        return s.sorted()
    }

    static func plusProche(_ t: String, _ vocab: [String], max: Int) -> (mot: String, d: Int)? {
        var best: String? = nil, bd = max + 1
        for w in vocab {
            let d = distance(t, w, max: max)
            if d < bd || (d == bd && best != nil && w < best!) { bd = d; best = w }
        }
        if let best, bd <= max { return (best, bd) }
        return nil
    }

    /// La requête CORRIGÉE, ou nil. Quatre bornes (J16) : ne sert que sur ZÉRO résultat (à
    /// l'appelant) ; candidats de votre bibliothèque seulement ; se déclare ; ne réécrit jamais le
    /// champ. Un fragment d'un mot connu n'est jamais corrigé (frappe en cours). Le contenu ne
    /// l'emporte sur un titre que s'il est STRICTEMENT plus proche, à budget plus strict.
    public static func corriger(_ q: String, vocabulaire V: [String], contenu C: [String] = []) -> String? {
        let T = termes(q)
        guard !T.isEmpty, !(V.isEmpty && C.isEmpty) else { return nil }
        var touchee = false
        let out = T.map { t -> String in
            let l = t.count
            if l < longueurMin { return t }
            if V.contains(where: { $0.contains(t) }) || C.contains(where: { $0.contains(t) }) { return t }
            let a = plusProche(t, V, max: l <= 5 ? 1 : l <= 8 ? 2 : 3)
            let b = plusProche(t, C, max: l <= 8 ? 1 : 2)
            let r: (mot: String, d: Int)?
            if let a, let b { r = b.d < a.d ? b : a } else { r = a ?? b }
            if let r { touchee = true; return r.mot }
            return t
        }
        return touchee ? out.joined(separator: " ") : nil
    }

    // MARK: - L'extrait (`searchSnippet`, A737)

    /// Un extrait : le texte, et les plages à mettre en gras (relief par la GRAISSE seule — la
    /// couleur est un registre, jamais un relief).
    public struct Extrait: Sendable, Equatable {
        public var texte: String
        public var gras: [Range<String.Index>]
    }

    /// La ligne qui répond le mieux (un terme présent compte, mieux en mot entier), la première à
    /// égalité ; une fenêtre d'environ 120 caractères autour du premier terme, coupée aux mots.
    public static func extrait(_ lignes: [String], requete q: String) -> Extrait? { extrait(lignes.compactMap(Ligne.init), requete: q) }

    /// Une ligne prête à être cherchée : telle qu'on la montre, et repliée.
    struct Ligne: Sendable {
        let texte: String, repliee: String
        init?(_ brut: String) {
            texte = Texte.sansGras(brut).precomposedStringWithCanonicalMapping.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !texte.isEmpty else { return nil }
            repliee = Texte.replie(texte)
        }
    }

    static func extrait(_ lignes: [Ligne], requete q: String) -> Extrait? {
        let T = termes(q)
        guard !T.isEmpty else { return nil }
        let H = T + T.flatMap(racines)
        var best: String? = nil, bs = 0
        for l in lignes {
            var sc = 0
            for t in T where correspond(l.repliee, [t]) { let v = toucheOuRacine(l.repliee, t); if v > 0 { sc += 10 + v } }
            if sc > bs { bs = sc; best = l.texte }
        }
        guard let s = best else { return nil }
        let (n, carte) = repliAvecCarte(s)
        let chars = Array(s)
        var premier: Int? = nil
        for t in H { if let r = n.range(of: t) { let i = carte[n.distance(from: n.startIndex, to: r.lowerBound)]; premier = Swift.min(premier ?? i, i) } }
        guard let p = premier else { return nil }
        var a = Swift.max(0, p - 36), b = Swift.min(chars.count, p + 90)
        if a > 0, let sp = chars[a...].firstIndex(of: " "), sp < p { a = sp + 1 }
        if b < chars.count, let sp = chars[...b].lastIndex(of: " "), sp > p { b = sp }   // `lastIndexOf(" ", b)` inclut b
        let morceau = String(chars[a..<b])
        var texte = (a > 0 ? "… " : "") + morceau + (b < chars.count ? " …" : "")
        texte = texte.precomposedStringWithCanonicalMapping
        return Extrait(texte: texte, gras: plagesEnGras(texte, H))
    }

    /// `txNormMap` : la forme repliée et, pour chacun de ses caractères, l'indice du caractère
    /// d'origine (en caractères).
    static func repliAvecCarte(_ s: String) -> (String, [Int]) {
        var n = "", carte: [Int] = []
        for (i, c) in s.enumerated() {
            let r = Texte.replie(String(c))
            for _ in r { carte.append(i) }
            n += r
        }
        carte.append(s.count)
        return (n, carte)
    }

    /// `markQTerms` : les occurrences des termes, intervalles fusionnés, rapportés au texte d'origine.
    public static func plagesEnGras(_ s: String, _ termes: [String]) -> [Range<String.Index>] {
        let (n, carte) = repliAvecCarte(s)
        let nc = Array(n)
        var iv: [(Int, Int)] = []
        for t in termes where !t.isEmpty {
            let tc = Array(t)
            var i = 0
            while i + tc.count <= nc.count {
                if Array(nc[i..<(i + tc.count)]) == tc { iv.append((carte[i], carte[i + tc.count - 1] + 1)); i += tc.count } else { i += 1 }
            }
        }
        iv.sort { $0.0 < $1.0 }
        var m: [(Int, Int)] = []
        for (a, b) in iv { if let l = m.last, a <= l.1 { m[m.count - 1].1 = Swift.max(l.1, b) } else { m.append((a, b)) } }
        return m.map { s.index(s.startIndex, offsetBy: $0.0)..<s.index(s.startIndex, offsetBy: $0.1) }
    }

    /// Les lignes d'où tirer l'extrait d'une aide (le TITRE exclu : la carte le montre déjà).
    public static func lignes(_ a: Aide) -> [String] {
        let txt = Etape.texte
        var p: [String] = [a.commun.discriminant, a.commun.code, a.local]
        p += a.items.map(txt) + a.items.map(\.note)
        for b in a.blocs { p.append(b.titre); p.append(b.question ?? ""); p += (b.options ?? []).map(\.libelle); p += b.jalons.map(\.texte) }
        p += a.excursions.map(\.libelle) + a.minuteurs.map(\.libelle) + a.compteurs.map(\.libelle)
        p += a.commun.sources + a.commun.documents.map(\.nom)
        return p.flatMap { $0.split(separator: "\n").map(String.init) }
    }

    /// `protoSnipParts` (A1526) : ligne à ligne.
    /// `nu` : le texte déjà débarrassé de sa syntaxe (ligne à ligne, donc les mêmes lignes).
    public static func lignes(_ p: Protocole, nu: String? = nil) -> [String] {
        [p.commun.code] + (nu ?? TexteRedige.sansBalises(p.texte)).split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
            + p.commun.documents.map(\.nom) + p.commun.sources + p.commun.images.map(\.legende)
    }
}

/// Ce que la recherche lit d'un élément (sa meule, ses lignes), préparé une fois et gardé tant que l'élément ne change pas :
/// refait à chaque lettre tapée, il occupait le fil principal. Un élément gardé tel quel partage ses tampons : le comparer
/// à lui-même ne coûte rien.
final class MeulesPretes: @unchecked Sendable {
    struct Prete: Sendable { let element: Element, categorie: String, meule: String, lignes: [Recherche.Ligne] }
    static let partagees = MeulesPretes()
    private let verrou = NSLock()
    private var par: [String: Prete] = [:]

    func prete(_ e: Element, categorie: String) -> Prete {
        if let p = verrou.withLock({ par[e.id] }), p.categorie == categorie, p.element == e { return p }
        let m: String, l: [String]
        switch e {
        case .aide(let a): m = Recherche.meule(a, categorie: categorie); l = Recherche.lignes(a)
        case .protocole(let p):
            let nu = TexteRedige.sansBalises(p.texte)
            m = Recherche.meule(p, categorie: categorie, nu: nu); l = Recherche.lignes(p, nu: nu)
        }
        let p = Prete(element: e, categorie: categorie, meule: m, lignes: l.compactMap(Recherche.Ligne.init))
        verrou.withLock { par[e.id] = p }
        return p
    }

    /// Le vocabulaire du contenu, refait seulement quand la bibliothèque change.
    private var vocab: (elements: [Element], mots: [String])?
    func vocabulaire(_ els: [Element], _ faire: () -> [String]) -> [String] {
        if let v = verrou.withLock({ vocab }), v.elements == els { return v.mots }
        let m = faire()
        verrou.withLock { vocab = (els, m) }
        return m
    }

    /// Les éléments partis ne restent pas en mémoire.
    func menage(_ gardes: [Element]) {
        verrou.withLock {
            guard par.count > gardes.count + 20 else { return }
            let ids = Set(gardes.map(\.id))
            par = par.filter { ids.contains($0.key) }
        }
    }
}

/// Le texte d'un protocole sans sa syntaxe, pour chercher (`mdStrip`, simplifié : le parseur
/// complet du mini-Markdown arrive au lot 5).
public enum TexteRedige {
    /// Chaque expression ne tourne que si la ligne porte un signe qu'elle cherche : une ligne de prose n'en coûte aucune.
    public static func sansBalises(_ src: String) -> String {
        src.split(separator: "\n", omittingEmptySubsequences: false).map { l -> String in
            var x = String(l), signe = false, chiffre = false
            for c in x.utf8 {
                switch c {
                case UInt8(ascii: "-"), UInt8(ascii: "`"), UInt8(ascii: "*"), UInt8(ascii: "{"), UInt8(ascii: "|"), UInt8(ascii: "<"),
                     UInt8(ascii: "#"), UInt8(ascii: ">"), UInt8(ascii: "["), UInt8(ascii: "_"), UInt8(ascii: "="), UInt8(ascii: "~"): signe = true
                case UInt8(ascii: "0")...UInt8(ascii: "9"): chiffre = true
                default: break
                }
            }
            guard signe || chiffre else { return x }
            // Les expressions régulières ne tournent que là où elles peuvent mordre : à 300 protocoles, elles faisaient de la
            // première recherche une attente de plusieurs secondes (A2080).
            if signe {
                if x.contains("---") || x.contains("***") || (x.contains("|") && x.contains("-")),
                   x.utf8.allSatisfy({ [45, 42, 124, 58, 32, 9, 13].contains($0) || $0 >= 0x80 }) {
                    if x.wholeMatch(of: R.separation.r) != nil || x.wholeMatch(of: R.filet.r) != nil { return "" }
                }
                if x.hasPrefix("```") { return "" }
                if x.contains("{width") || x.contains("{align") { x = x.replacing(R.attribut.r) { _ in "" } }
                // Une rangée de tableau seulement (`MD_TROW`) : un « | » dans une phrase reste.
                if x.contains("|"), x.wholeMatch(of: R.rangee.r) != nil { x = MiniMarkdown.casesToutes(x).filter { !$0.isEmpty }.joined(separator: " ") }
                if x.contains("<") { x = x.replacing(R.br.r) { _ in " " } }
                if x.hasPrefix("#") { x = x.replacing(R.titre.r) { _ in "" } }
                if x.hasPrefix(">") { x = x.replacing(R.citation.r) { _ in "" } }
                if x.hasPrefix("[") { x = x.replacing(R.registre.r) { _ in "" } }
                if let c = premier(x), c == "-" || c == "*" { x = x.replacing(R.puce.r) { _ in "" } }
            }
            if chiffre, let c = premier(x), ("0"..."9").contains(c) { x = x.replacing(R.numero.r) { _ in "" } }
            guard signe else { return x }
            if x.contains("[") {
                if x.hasPrefix("[") { x = x.replacing(R.case_.r) { _ in "" } }
                if x.contains("](") {
                    if x.contains("![") { x = x.replacing(R.media.r) { String($0.output.1) } }
                    x = x.replacing(R.lien.r) { String($0.output.1) }
                }
            }
            // A2080 : les marques tombent comme à la lecture (`mdEmph`) : « `code` » et « *italique* » gardaient les leurs dans
            // un résultat de recherche, et un « == » de comparaison disparaissait.
            guard ["*", "`", "~~", "=="].contains(where: { x.contains($0) }) else { return x }
            return marquesSimples(x) ?? MiniMarkdown.brut(MiniMarkdown.enLigne(x))
        }.joined(separator: "\n")
    }

    /// Le premier signe qui n'est pas un blanc.
    private static func premier(_ s: String) -> Unicode.Scalar? { s.unicodeScalars.first { !$0.properties.isWhitespace } }

    /// Le cas courant, sans passer par la lecture : des marques bien formées, jamais emboîtées (« **mot en gras** », « ==retenir== »).
    /// Rend nil au moindre doute (marque seule, blanc ou signe collé à une marque) : la lecture tranche.
    static func marquesSimples(_ s: String) -> String? {
        guard s.utf8.count < 4000 else { return nil }
        let u = Array(s.unicodeScalars)
        func lettre(_ i: Int) -> Bool { u.indices.contains(i) && (u[i].properties.isAlphabetic || (48...57).contains(u[i].value)) }
        func bord(_ i: Int) -> Bool { !u.indices.contains(i) || " .,:;".unicodeScalars.contains(u[i]) }
        func marque(_ i: Int) -> Int {   // longueur de la marque qui commence là ; 0 : aucune, -1 : douteuse
            let c = u[i]
            guard "*=~`_".unicodeScalars.contains(c) else { return 0 }
            var n = 1
            while i + n < u.count, u[i + n] == c { n += 1 }
            switch c {
            case "*": return n <= 2 ? n : -1
            case "=", "~": return n == 2 ? 2 : n == 1 ? 0 : -1
            default: return -1
            }
        }
        var out = String.UnicodeScalarView(), i = 0
        while i < u.count {
            let n = marque(i)
            if n == 0 { out.append(u[i]); i += 1; continue }
            guard n > 0, bord(i - 1), lettre(i + n) else { return nil }
            var j = i + n
            while j < u.count, marque(j) == 0 { j += 1 }
            guard j < u.count, u[j] == u[i], marque(j) == n, lettre(j - 1), bord(j + n) else { return nil }
            out.append(contentsOf: u[(i + n)..<j]); i = j + n
        }
        return String(out)
    }

    private enum R {
        static let separation = RegexFixe(/\s*\|?(?:\s*:?-{1,}:?\s*\|)+\s*:?-{0,}:?\s*/)
        static let filet = RegexFixe(/(---+|\*\*\*+)\s*/)
        static let attribut = RegexFixe(/\{(?:width|widths|align)=[^}]*\}/)
        static let rangee = RegexFixe(/\s*\|.*\|\s*/)
        static let br = RegexFixe(/<br\s*\/?>/.ignoresCase())
        static let titre = RegexFixe(/^#{1,3}\s+/)
        static let citation = RegexFixe(/^>\s?/)
        static let registre = RegexFixe(/^\[!\s*[A-Za-zÀ-ÿ]{2,12}\s*\]\s*/)
        static let puce = RegexFixe(/^\s*[-*]\s+/)
        static let numero = RegexFixe(/^\s*\d{1,3}[.)]\s+/)
        static let case_ = RegexFixe(/^\[[ xX]\]\s+/)
        static let media = RegexFixe(/!\[([^\]]*)\]\([^()]*\)/)
        static let lien = RegexFixe(/\[([^\]\n]{1,200})\]\([^()\s]{1,500}\)/)
    }
}
