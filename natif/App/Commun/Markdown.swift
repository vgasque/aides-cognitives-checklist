import Foundation

/// Le gras de l'auteur (`**ADRÉNALINE**`) : le Markdown en ligne du système, sans rien d'autre.
enum Markdown {
    static func attribue(_ s0: String) -> AttributedString {
        let s = insecable(s0)
        return (try? AttributedString(markdown: s, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)))
            ?? AttributedString(s)
    }

    /// La typographie d'un texte de l'APP : rien ne commence une ligne par « : », « ? », « ! », « ; » ou « » » (A2159).
    static func typo(_ t: String) -> String {
        t.replacingOccurrences(of: #" (?=[:;?!»])"#, with: "\u{00A0}", options: .regularExpression).replacingOccurrences(of: "« ", with: "«\u{00A0}")
    }

    /// Une valeur et son unité restent ensemble (essai iPad : « 0,01 / mg/kg », « 20 mL/ / kg », « IV/ / IO ») :
    /// espace insécable entre un nombre et l'unité qui le suit, aucune coupure autour d'une barre oblique ni dans
    /// « 3–5 ». Rien d'autre n'est changé — le texte reste celui de l'auteur.
    static func insecable(_ t: String) -> String {
        // A621 : « · » collé à ce qui le précède, jamais en tête de ligne (« · tamponnade », Page sur iPad).
        var s = t.replacingOccurrences(of: " · ", with: "\u{00A0}· ")
        s = s.replacingOccurrences(of: #"(\d) (?=[A-Za-zµμ%°])"#, with: "$1\u{00A0}", options: .regularExpression)
        // Entre deux lettres seulement (« mg/kg », « IV/IO ») ; jamais dans une adresse : un lien Markdown porté par la
        // même chaîne aurait sa cible cassée.
        if !s.contains("://"), !s.contains("](") {
            s = s.replacingOccurrences(of: #"(?<=[A-Za-zµμ])/(?=[A-Za-zµμ])"#, with: "\u{2060}/\u{2060}", options: .regularExpression)
        }
        s = s.replacingOccurrences(of: #"(\d)([–-])(\d)"#, with: "$1\u{2060}$2\u{2060}$3", options: .regularExpression)
        return s
    }
}
