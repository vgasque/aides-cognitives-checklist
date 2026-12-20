import Foundation

/// Lecture d'une étape écrite en texte (format v3, import d'une IA, collage d'une liste) :
/// préfixe de registre (« ⚠ » ou « ! » = CRITIQUE, « △ » = VIGILANCE), puis
/// « challenge :: réponse attendue » (première occurrence seulement).
public enum Etape {
    /// `STEP_CRIT_RX` = /^\s*(?:⚠️?|!)\s*/, `STEP_VIG_RX` = /^\s*△\s*/.
    public static func niveau(_ s: String) -> Niveau {
        if s.firstMatch(of: /^\s*(?:⚠\x{FE0F}?|!)\s*/) != nil { return .critique }
        if s.firstMatch(of: /^\s*△\s*/) != nil { return .vigilance }
        return .ordinaire
    }

    /// `stepText` : le texte sans son préfixe de registre.
    public static func sansPrefixe(_ s: String) -> String {
        s.replacing(/^\s*(?:⚠\x{FE0F}?|!)\s*/, with: "", maxReplacements: 1)
         .replacing(/^\s*△\s*/, with: "", maxReplacements: 1)
    }

    /// `stepCR` : challenge et réponse ; une moitié vide → pas de réponse.
    public static func challengeReponse(_ s: String) -> (challenge: String, reponse: String?) {
        guard let r = s.range(of: "::") else { return (s.trimmingCharacters(in: .whitespacesAndNewlines), nil) }
        let c = s[..<r.lowerBound].trimmingCharacters(in: .whitespacesAndNewlines)
        let a = s[r.upperBound...].trimmingCharacters(in: .whitespacesAndNewlines)
        if !c.isEmpty, !a.isEmpty { return (c, a) }
        return (c.isEmpty ? a : c, nil)
    }

    /// `v4MakeItem`.
    public static func depuisTexte(_ brut: String, id: String = Identifiant.nouveau("i"), role: Role, memoire: Bool = false) -> Item {
        let cr = challengeReponse(sansPrefixe(brut))
        return Item(id: id, role: role, faire: cr.challenge, attendu: cr.reponse ?? "", niveau: niveau(brut), memoire: memoire)
    }

    /// `v4ItemToStr` : la chaîne v3, dans l'ordre où v3 la lit.
    public static func texte(_ it: Item) -> String {
        let pref = it.niveau == .critique ? "⚠ " : (it.niveau == .vigilance ? "△ " : "")
        return pref + it.faire + (it.attendu.isEmpty ? "" : " :: " + it.attendu)
    }
}
