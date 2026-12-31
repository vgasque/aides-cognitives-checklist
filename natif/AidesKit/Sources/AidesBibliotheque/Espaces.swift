import Foundation
import AidesModele

/// Un espace local PAR COMPTE (`currentSpace`, `dbNameFor`) : les données d'un compte ne se mêlent jamais à celles d'un
/// autre sur le même appareil. Sans compte, le dossier de base ; avec un compte, `comptes/<id>`. À la PREMIÈRE
/// connexion d'un compte sur cet appareil, ce qui avait été fait sans compte devient le sien (`moveLocalDataTo`) :
/// rien ne se perd en se connectant. Se déconnecter rouvre l'espace sans compte (vide après ce passage) — les données
/// du compte restent sur l'appareil et reviennent à la reconnexion (lot 8, A2013).
public enum Espaces {
    public static var racine: URL {
        if let e = racineEssai { return e }
        return FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("AidesCognitives", isDirectory: true)
    }

    /// Les essais de l'interface, dans le simulateur seulement : une racine à part (le dossier temporaire), posée avant
    /// tout accès — jamais le dossier réel des aides.
    nonisolated(unsafe) public static var racineEssai: URL?

    static let sousDossier = "comptes"

    /// Le dossier d'un compte (son identifiant passe par le garde-fou : jamais un chemin).
    public static func dossier(_ utilisateur: String?, racine: URL = Espaces.racine) -> URL {
        guard let u = utilisateur, GardeFous.idSur(u), !GardeFous.cleInterdite(u) else { return racine }
        return racine.appendingPathComponent(sousDossier, isDirectory: true).appendingPathComponent(u, isDirectory: true)
    }

    /// Avant d'ouvrir l'espace d'un compte : s'il n'existe pas encore ici, ce qui est sans compte y passe. Rend vrai si
    /// des données ont été adoptées.
    @discardableResult
    public static func preparer(_ utilisateur: String?, racine: URL = Espaces.racine) -> Bool {
        let fm = FileManager.default
        let cible = dossier(utilisateur, racine: racine)
        guard cible != racine, !fm.fileExists(atPath: cible.path) else { return false }
        // Le nom définitif en dernier : interrompu, le passage reprend au lancement suivant. Avant, le dossier du compte
        // existait déjà, et ce qui n'était pas passé restait sans compte pour toujours (A2102).
        let route = cible.appendingPathExtension("en-cours")
        try? fm.createDirectory(at: route, withIntermediateDirectories: true)
        let items = (try? fm.contentsOfDirectory(atPath: racine.path)) ?? []
        var adopte = false
        // Les images d'abord (A2094) : interrompu ici, aucun fichier n'est passé sans celles qu'il nomme.
        for n in items.sorted(by: { a, b in a == MagasinImages.dossierImages && b != a }) where n != sousDossier {
            if (try? fm.moveItem(at: racine.appendingPathComponent(n), to: route.appendingPathComponent(n))) != nil { adopte = true }
        }
        try? fm.moveItem(at: route, to: cible)
        return adopte
    }

    /// L'espace à ouvrir au LANCEMENT : celui du compte, sauf si le dernier ouvert (`dernier`, "" sans compte) garde une
    /// session vive. Le compte a pu changer pendant la session (l'app attend sa fin pour basculer) puis l'app être fermée.
    @MainActor public static func aOuvrir(_ utilisateur: String?, dernier: String?, racine: URL = Espaces.racine) -> URL {
        let cible = dossier(utilisateur, racine: racine)
        guard let dernier else { return cible }
        let avant = dossier(dernier.isEmpty ? nil : dernier, racine: racine)
        guard avant != cible, FileManager.default.fileExists(atPath: avant.appendingPathComponent("sessions.json").path) else { return cible }
        return Bibliotheque(dossier: avant).sessions.isEmpty ? cible : avant
    }
}
