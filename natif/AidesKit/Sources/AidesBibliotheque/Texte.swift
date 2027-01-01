import Foundation
import AidesModele

/// Le repli du texte pour chercher, porté de `txNorm1` / `txNorm` (A661).
///
/// Insensible aux accents et à la casse ; les ligatures et les apostrophes se replient aussi
/// (« oedeme » trouve « œdème », « l'adrénaline » tapé au clavier trouve « l’adrénaline » rédigé).
public enum Texte {
    /// `txNorm1` : décomposé (NFD), accents retirés, en minuscules. Forme des CLÉS stockées.
    public static func replie1(_ s: String) -> String {
        var u = String.UnicodeScalarView()
        for c in s.decomposedStringWithCanonicalMapping.unicodeScalars where !(0x300...0x36F).contains(c.value) {
            u.append(c)
        }
        return String(u).lowercased()
    }

    /// `txNorm` : `replie1`, puis œ → oe, æ → ae, ’ ‘ ʼ → '. Forme de toute COMPARAISON.
    public static func replie(_ s: String) -> String {
        var out = String.UnicodeScalarView()
        for c in replie1(s).unicodeScalars {
            switch c {
            case "œ": out.append("o"); out.append("e")
            case "æ": out.append("a"); out.append("e")
            case "\u{2019}", "\u{2018}", "\u{02BC}": out.append("'")
            default: out.append(c)
            }
        }
        return String(out)
    }

    /// `\p{L}` ou `\p{N}` : une lettre ou un chiffre, au sens Unicode.
    public static func estLettreOuChiffre(_ c: Unicode.Scalar) -> Bool {
        switch c.properties.generalCategory {
        case .uppercaseLetter, .lowercaseLetter, .titlecaseLetter, .modifierLetter, .otherLetter,
             .decimalNumber, .letterNumber, .otherNumber:
            return true
        default:
            return false
        }
    }

    public static func estLettre(_ c: Unicode.Scalar) -> Bool {
        switch c.properties.generalCategory {
        case .uppercaseLetter, .lowercaseLetter, .titlecaseLetter, .modifierLetter, .otherLetter: return true
        default: return false
        }
    }

    /// Découpe sur tout ce qui n'est ni lettre ni chiffre (`Q_SEP`), sans morceau vide.
    public static func mots(_ s: String) -> [String] {
        var out: [String] = [], cur = String.UnicodeScalarView()
        for c in s.unicodeScalars {
            if estLettreOuChiffre(c) { cur.append(c) } else if !cur.isEmpty { out.append(String(cur)); cur = .init() }
        }
        if !cur.isEmpty { out.append(String(cur)) }
        return out
    }

    /// `stripBold` : `**gras**` devient `gras`.
    public static func sansGras(_ s: String) -> String {
        s.contains("**") ? s.replacing(gras.r) { String($0.output.1) } : s
    }
    private static let gras = RegexFixe(/\*\*([^*\n]+)\*\*/)

    /// Compare deux titres comme la PWA (`Intl.Collator('fr', {sensitivity:'base', numeric:true})`) :
    /// accents et casse ignorés, « Bloc 2 » avant « Bloc 10 ».
    public static func compare(_ a: String, _ b: String) -> ComparisonResult {
        a.compare(b, options: [.caseInsensitive, .diacriticInsensitive, .numeric, .widthInsensitive],
                  range: nil, locale: Locale(identifier: "fr_FR"))
    }

    /// Trier par nom, dans l'ordre de `compare`. Une comparaison du système coûte quelques microsecondes : un iPad de 500
    /// éléments retriait ses titres deux fois par dessin, 36 ms pour une image de 8 (A2137). L'ordre des noms déjà vus se garde.
    public static func trier<T>(_ l: [T], _ nom: (T) -> String) -> [T] {
        guard l.count > 1 else { return l }
        let r = rangs(l.map(nom))
        return l.indices.sorted { r[$0] != r[$1] ? r[$0] < r[$1] : $0 < $1 }.map { l[$0] }
    }

    /// Le rang de chaque nom : deux noms que `compare` dit égaux ont le même.
    static func rangs(_ noms: [String]) -> [Int] { OrdreDesNoms.partage.rangs(noms) }

    /// La lettre de rangement A→Z (`azLetter`) : hors A-Z → « # ».
    public static func lettre(_ titre: String) -> String {
        var t = replie1(titre.trimmingCharacters(in: .whitespacesAndNewlines))
        if t.hasPrefix("œ") { t = "o" } else if t.hasPrefix("æ") { t = "a" }
        guard let c = t.unicodeScalars.first, ("a"..."z").contains(c) else { return "#" }
        return String(c).uppercased()
    }
}

/// Les noms déjà vus, rangés. Un nom neuf s'insère à sa place ; l'ordre repart de rien quand il en a trop vu.
final class OrdreDesNoms: @unchecked Sendable {
    static let partage = OrdreDesNoms()
    private let verrou = NSLock()
    private var ordre: [[String]] = []      // par rang, les noms égaux ensemble
    private var rang: [String: Int] = [:]
    static let max = 20_000

    func rangs(_ noms: [String]) -> [Int] {
        verrou.withLock {
            var neufs = Array(Set(noms.filter { rang[$0] == nil }))
            if !neufs.isEmpty {
                if rang.count + neufs.count > Self.max { ordre = []; rang = [:]; neufs = Array(Set(noms)) }
                if neufs.count > 32 {
                    let tous = (ordre.flatMap { $0 } + neufs).sorted { Texte.compare($0, $1) == .orderedAscending }
                    ordre = []
                    for n in tous {
                        if let d = ordre.last?.first, Texte.compare(d, n) == .orderedSame { ordre[ordre.count - 1].append(n) } else { ordre.append([n]) }
                    }
                } else {
                    for n in neufs {
                        var a = 0, b = ordre.count, egal = false
                        while a < b {
                            let m = (a + b) / 2
                            switch Texte.compare(ordre[m][0], n) {
                            case .orderedAscending: a = m + 1
                            case .orderedDescending: b = m
                            case .orderedSame: a = m; b = m; egal = true
                            }
                        }
                        if egal { ordre[a].append(n) } else { ordre.insert([n], at: a) }
                    }
                }
                rang = [:]
                for (i, g) in ordre.enumerated() { for n in g { rang[n] = i } }
            }
            return noms.map { rang[$0] ?? 0 }
        }
    }
}
