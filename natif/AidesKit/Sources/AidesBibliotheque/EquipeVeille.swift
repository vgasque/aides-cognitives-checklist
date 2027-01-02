import Foundation
import AidesModele

/// « Lu » partagé avec la bibliothèque (A892, `vlu`) : l'état d'une parution pour les éditeurs d'une bibliothèque, et
/// l'heure. Jamais QUI : la table n'a pas de colonne pour cela.
public struct EquipeVeille: Sendable, Equatable {
    public struct Etat: Sendable, Equatable { public var s: EtatVeille.Issue; public var a: Double }
    public var st: [String: [String: Etat]] = [:]     // bibliothèque → parution → état
    /// Mes gestes à envoyer : « bibliothèque|parution ».
    public var aEnvoyer: Set<String> = []
    public var curseur = "", bibliotheques = ""
    public init() {}

    static let curseurRx = Apprendre.Rx(#"^[0-9T:.+Z-]{10,40}\z"#)
    public static func issue(_ s: String?) -> EtatVeille.Issue? { s.flatMap(EtatVeille.Issue.init).flatMap { $0 == .remise ? nil : $0 } }

    /// `sanitizeVlu`.
    public static func lu(_ x: JSON) -> EquipeVeille {
        var o = EquipeVeille()
        if let c = x["cu"].chaine, curseurRx.t(c) { o.curseur = c }
        o.bibliotheques = Apprendre.prefixe(x["libs"].texteJS, 6000)
        for (l, src) in (x["st"].objet ?? [:]).sorted(by: { $0.key < $1.key }).prefix(80) where GardeFous.idSur(l) && !GardeFous.cleInterdite(l) {
            guard let src = src.objet else { continue }
            var m: [String: Etat] = [:]
            for (k, v) in src where Veille.cle(k) {
                if let s = issue(v["s"].chaine) { m[k] = Etat(s: s, a: v["at"].nombre.map { $0.isFinite && $0 > 0 ? $0 : 0 } ?? 0) }
            }
            if m.count > 3000 { m = Dictionary(uniqueKeysWithValues: m.sorted { ($0.value.a, $0.key) > ($1.value.a, $1.key) }.prefix(3000).map { $0 }) }
            o.st[l] = m
        }
        for k in (x["d"].objet ?? [:]).keys.sorted().prefix(2000) { if let (l, p) = separer(k), o.st[l]?[p] != nil { o.aEnvoyer.insert(k) } }
        return o
    }
    public static func separer(_ k: String) -> (String, String)? {
        guard let i = k.firstIndex(of: "|"), i > k.startIndex else { return nil }
        return (String(k[..<i]), String(k[k.index(after: i)...]))
    }
    public var json: JSON {
        ["st": .object(st.mapValues { .object($0.mapValues { ["s": .string($0.s.rawValue), "at": .number($0.a)] }) }),
         "d": .object(Dictionary(uniqueKeysWithValues: aEnvoyer.map { ($0, JSON.number(1)) })), "cu": .string(curseur), "libs": .string(bibliotheques)]
    }

    /// `vluLibs` : les bibliothèques des éléments d'une parution ; nil dès qu'un élément est en « Perso » ou qu'il n'y en a aucun.
    static func bibliotheques(_ els: [ElementVeille]) -> [String]? {
        var l: [String] = []
        for e in els { guard let b = e.bibliotheque, !b.isEmpty else { return nil }; if !l.contains(b) { l.append(b) } }
        return l.isEmpty ? nil : l
    }
    /// `vluAgg` : ce que l'équipe a décidé ; nil tant qu'une des bibliothèques n'a pas statué.
    func decide(_ libs: [String]?, _ k: String) -> (s: EtatVeille.Issue, a: Double, lib: String)? {
        guard let libs else { return nil }
        var at = 0.0, vide = false, cf = false, ec = 0
        for l in libs {
            guard let r = st[l]?[k] else { return nil }
            at = max(at, r.a)
            switch r.s { case .rien, .remise: vide = true; case .confronter: cf = true; case .ecartee: ec += 1; case .lue: break }
        }
        return (vide ? .rien : cf ? .confronter : ec == libs.count ? .ecartee : .lue, at, libs[0])
    }
    /// `vluPart` : mon geste vaut aussi pour ces bibliothèques.
    mutating func noter(_ libs: [String], _ k: String, _ s: EtatVeille.Issue, _ a: Double) {
        for l in libs where GardeFous.idSur(l) && !GardeFous.cleInterdite(l) {
            st[l, default: [:]][k] = Etat(s: s == .remise ? .rien : s, a: a); aEnvoyer.insert(l + "|" + k)
        }
    }
}
