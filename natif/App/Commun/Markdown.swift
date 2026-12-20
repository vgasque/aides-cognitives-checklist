import Foundation

/// Le gras de l'auteur (`**ADRÉNALINE**`) : le Markdown en ligne du système, sans rien d'autre.
enum Markdown {
    static func attribue(_ s: String) -> AttributedString {
        (try? AttributedString(markdown: s, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)))
            ?? AttributedString(s)
    }
}
