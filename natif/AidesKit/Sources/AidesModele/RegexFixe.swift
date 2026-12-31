/// Une expression compilée une seule fois. Écrite en littéral dans une fonction (`s.wholeMatch(of: /…/)`), Swift la
/// recompile à CHAQUE appel : 20 à 90 µs mesurés, douze fois le prix de la recherche elle-même (audit du 31/12/2026 — la
/// recherche dans la bibliothèque y passait des secondes par frappe). Immuable, elle se partage entre fils sans risque.
public struct RegexFixe<Sortie>: @unchecked Sendable {
    public let r: Regex<Sortie>
    public init(_ r: Regex<Sortie>) { self.r = r }
}
