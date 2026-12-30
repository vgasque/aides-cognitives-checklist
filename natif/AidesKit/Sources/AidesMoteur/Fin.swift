import Foundation
import AidesModele

/// CE QUI RESTE OUVERT au moment de terminer (`endSessOpenTxt`, P2 v5.7) : des FAITS COMPTÉS, jamais un jugement —
/// ni score, ni pourcentage. On ne compte que les blocs VISITÉS : hors du chemin n'est pas « oublié » (J59).
public struct ResteOuvert: Sendable, Hashable {
    /// Étapes CRITIQUES non cochées sur les blocs parcourus, et le titre du premier bloc qui en porte.
    public var critiques: Int
    public var ou: String
    /// Minuteurs qui tournent encore.
    public var minuteurs: Int
    public var vide: Bool { critiques == 0 && minuteurs == 0 }
}

extension Session {
    public func resteOuvert(_ aide: Aide) -> ResteOuvert {
        var vus = Set<String>(), crit = 0, ou = ""
        for p in chemin {
            guard let b = aide.bloc(p.bloc), b.nature != .decision, vus.insert("\(p.visite):\(p.bloc)").inserted else { continue }
            for (i, it) in aide.items(du: b).enumerated() where it.niveau == .critique && it.revue == nil {
                if !coches.contains(Self.cle(p, i)) {
                    crit += 1
                    if ou.isEmpty { ou = b.titre.trimmingCharacters(in: .whitespaces) }
                }
            }
        }
        let n = minuteurs.values.filter(\.enMarche).count
        return ResteOuvert(critiques: crit, ou: ou, minuteurs: n)
    }
}

extension Session {
    /// Le nombre d'heures notées par « Horodater » et non retirées (`tkKey` : « Horodater · n »).
    public var horodatages: Int {
        journal.filter { if case .libre = $0.ref { return $0.annuleLe == nil } else { return false } }.count
    }
}
