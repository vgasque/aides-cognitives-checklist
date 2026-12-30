import Foundation
import AidesModele

/// La revue « à tout moment » (A396, A398) et la bande des repères du bloc (A397, A398).
///
/// Une coche d'hypothèse est un ENREGISTREMENT, jamais une inférence : l'app ne déduit rien de ce qui est coché ou non
/// et n'alerte pas sur une revue non faite (§ 2). La bande dit un mot venu de la coche et du moment, jamais d'un
/// minuteur : un repère est une référence, il ne vieillit pas.
extension Session {
    /// La visite des coches d'une revue : une par session (`REV_SEQ`, A398), la même partout où elle est posée.
    public static let visiteRevue = "r"

    public static func cleRevue(_ revue: String, _ index: Int) -> String { "\(visiteRevue):\(revue):\(index)" }

    /// `revState` : k hypothèses cochées sur n ; FAITE quand toutes le sont (la case se remplit d'elle-même).
    public func etatRevue(_ revue: String, aide: Aide) -> (cochees: Int, total: Int, faite: Bool) {
        guard let b = aide.bloc(revue), b.nature == .revue else { return (0, 0, false) }
        let n = aide.items(du: b).count
        let k = (0..<n).filter { coches.contains(Self.cleRevue(revue, $0)) }.count
        return (k, n, n > 0 && k == n)
    }

    public func estCochee(revue: String, _ index: Int) -> Bool { coches.contains(Self.cleRevue(revue, index)) }

    /// Cocher ou décocher une hypothèse. Rend le nouvel état.
    @discardableResult
    public mutating func basculer(revue: String, _ index: Int, aide: Aide, t: Date) -> Bool {
        guard let b = aide.bloc(revue), b.nature == .revue, aide.items(du: b).indices.contains(index) else { return false }
        let k = Self.cleRevue(revue, index)
        enregistreeLe = t
        if coches.remove(k) != nil { return false }
        coches.insert(k)
        return true
    }

    /// « Nouvelle revue » : remet la revue à zéro pour toute la session.
    public mutating func nouvelleRevue(_ revue: String, t: Date) {
        coches = coches.filter { !$0.hasPrefix("\(Self.visiteRevue):\(revue):") }
        enregistreeLe = t
    }

    /// Les revues de l'aide (`revBlocks`).
    public static func revues(_ aide: Aide) -> [Bloc] { aide.blocs.filter { $0.nature == .revue } }
}

/// Une ligne de la bande « Repères de ce bloc ».
public struct Repere: Sendable, Hashable, Identifiable {
    public enum Etat: String, Sendable, Hashable { case fait = "fait", aFaire = "à faire", aPreparer = "à préparer" }
    public var id: String
    /// Le nom, avant « : » (ex. « Adrénaline »), ou vide.
    public var nom: String
    /// La posologie (le reste).
    public var corps: String
    /// Le détail du repère (`item.note`) : préparation, dilution, administration.
    public var note: String
    public var etat: Etat

    /// `posoParts` : le texte sans son préfixe de registre, coupé au premier « : » ; le nom sans son gras.
    public static func parties(_ it: Item) -> (nom: String, corps: String) {
        let t = it.faire
        guard let r = t.range(of: " : "), r.lowerBound > t.startIndex else { return ("", t) }
        let nom = String(t[..<r.lowerBound]).replacingOccurrences(of: "**", with: "").trimmingCharacters(in: .whitespaces)
        return (nom, String(t[r.upperBound...]))
    }
}

extension Session {
    /// `posBandModel` : un repère par étape liée (`item.poso`), dans l'ordre des étapes, sans doublon. « fait » si
    /// l'étape est cochée (ou faite à un passage précédent, « une seule fois ») ; « à faire » pour l'étape à son tour ;
    /// « à préparer » pour les suivantes, et pour une étape qui attend son moment (elle ne retient pas les suivantes).
    public func reperes(_ aide: Aide) -> [Repere] {
        guard let p = passageCourant, let b = aide.bloc(p.bloc), b.nature != .decision else { return [] }
        let doses = Dictionary(aide.items.filter { $0.role == .repere }.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        var out: [Repere] = [], vus = Set<String>(), suivant = true
        for (i, it) in aide.items(du: b).enumerated() {
            let on = coches.contains(Self.cle(p, i))
            let mo = on ? nil : moment(i, aide: aide)
            let attend = mo?.etat == .attente, faite = mo?.etat == .faite
            let retient = !on && !attend && !faite && it.revue == nil && (mo == nil || mo!.retient)
            guard let id = it.repereLie, let d = doses[id], vus.insert(id).inserted else {
                if retient { suivant = false }
                continue
            }
            let parts = Repere.parties(d)
            out.append(Repere(id: d.id, nom: parts.nom, corps: parts.corps, note: d.note.trimmingCharacters(in: .whitespacesAndNewlines),
                              etat: (on || faite) ? .fait : ((attend || !suivant) ? .aPreparer : .aFaire)))
            if retient { suivant = false }
        }
        return out
    }
}
