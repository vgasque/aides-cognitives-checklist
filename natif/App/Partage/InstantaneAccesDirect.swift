import Foundation

/// Ce que les widgets de l'écran d'accueil lisent (A2025) : l'Accès direct, et seulement le titre, la nature et
/// l'identifiant de chaque élément — comme l'index de Spotlight (A2024). Écrit par l'app dans le conteneur partagé du
/// groupe d'apps, lu par l'extension ; jamais de contenu d'aide, jamais de session, rien qui quitte l'appareil.
struct InstantaneAccesDirect: Codable, Sendable {
    struct Entree: Codable, Sendable, Hashable, Identifiable {
        var id: String
        var titre: String
        var aide: Bool
    }
    var entrees: [Entree]

    static let groupe = "group.fr.aidescognitives.app"
    static let genre = "fr.aidescognitives.acces-direct"
    static let max = 8

    private static var fichier: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: groupe)?
            .appendingPathComponent("acces-direct.json")
    }

    /// Lu par le widget ; illisible, absent ou hors bornes : vide (règle 5 — le fichier vient d'un autre processus).
    static func lire() -> InstantaneAccesDirect {
        guard let u = fichier, let d = try? Data(contentsOf: u), d.count <= 64_000,
              let x = try? JSONDecoder().decode(InstantaneAccesDirect.self, from: d) else {
            return InstantaneAccesDirect(entrees: [])
        }
        let propres = x.entrees.prefix(max).compactMap { e -> Entree? in
            guard !e.id.isEmpty, e.id.count <= 64, e.id.allSatisfy({ $0.isLetter || $0.isNumber || $0 == "_" || $0 == "-" }) else { return nil }
            return Entree(id: e.id, titre: String(e.titre.prefix(120)), aide: e.aide)
        }
        return InstantaneAccesDirect(entrees: propres)
    }

    /// Écrit par l'app ; rend vrai si le fichier a changé (le widget n'est rechargé qu'alors).
    @discardableResult
    func ecrire() -> Bool {
        guard let u = Self.fichier else { return false }
        let enc = JSONEncoder(); enc.outputFormatting = .sortedKeys
        guard let d = try? enc.encode(self) else { return false }
        if (try? Data(contentsOf: u)) == d { return false }
        return (try? d.write(to: u, options: .atomic)) != nil
    }
}
