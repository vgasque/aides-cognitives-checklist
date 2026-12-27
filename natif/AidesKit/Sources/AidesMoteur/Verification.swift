import Foundation
import AidesModele

/// « Relire à voix haute » — la seconde passe d'un bloc, à deux : l'un lit l'étape, l'autre confirme (Do-Verify,
/// AC 120-71B ; `ovVerify` de la PWA). « Constaté ✓ » coche la MÊME clé que la coche ordinaire, sans effet de lien
/// (A711) ; « △ Écart » passe SANS cocher et ne décoche jamais. La passe re-vérifie toutes les étapes, déjà cochées
/// comprises : une étape cochée avant la passe reste « à constater » tant qu'on ne l'a pas observée.
/// Rien n'est déduit de la trace (§ 2) : elle est recopiée au compte rendu, c'est tout.
extension Session {
    public enum Constat: Sendable, Hashable { case constate, ecart }

    /// Ce que la passe a dit de l'étape `index` du bloc courant ; nil si elle n'a rien dit.
    public func constat(_ index: Int) -> Constat? {
        guard let p = chemin.last else { return nil }
        let k = Self.cle(p, index)
        if verifiees[k] != nil { return .constate }
        if ecarts[k] != nil { return .ecart }
        return nil
    }

    /// « Constaté ✓ ».
    public mutating func constater(_ index: Int, aide: Aide, t: Date) {
        guard let p = chemin.last, let b = aide.bloc(p.bloc), b.nature != .decision else { return }
        let items = aide.items(du: b)
        guard items.indices.contains(index) else { return }
        let k = Self.cle(p, index)
        if !coches.contains(k) {
            coches.insert(k)
            sansLien.insert(k)
            textesEtapes[k] = EtapeArchivee(bloc: b.titre.isEmpty ? "Étapes" : b.titre, texte: Etape.texte(items[index]))
        }
        verifiees[k] = t
        ecarts[k] = nil
        enregistreeLe = t
    }

    /// « △ Écart ».
    public mutating func signalerEcart(_ index: Int, aide: Aide, t: Date) {
        guard let p = chemin.last, let b = aide.bloc(p.bloc), aide.items(du: b).indices.contains(index) else { return }
        let k = Self.cle(p, index)
        ecarts[k] = t
        verifiees[k] = nil
        enregistreeLe = t
    }
}
