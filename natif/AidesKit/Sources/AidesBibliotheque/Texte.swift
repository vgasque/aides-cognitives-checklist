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

    /// La lettre de rangement A→Z (`azLetter`) : hors A-Z → « # ».
    public static func lettre(_ titre: String) -> String {
        var t = replie1(titre.trimmingCharacters(in: .whitespacesAndNewlines))
        if t.hasPrefix("œ") { t = "o" } else if t.hasPrefix("æ") { t = "a" }
        guard let c = t.unicodeScalars.first, ("a"..."z").contains(c) else { return "#" }
        return String(c).uppercased()
    }
}
