import Foundation

/// Le disque de la bibliothèque (A2052) : lire, écrire, savoir si le fichier existe. Une seule porte, pour deux raisons.
///
/// 1. LA PROTECTION AU REPOS. Tout s'écrit en `completeFileProtectionUntilFirstUserAuthentication` (classe C d'Apple) :
///    chiffré tant que l'appareil n'a pas été déverrouillé une fois depuis son démarrage, lisible ensuite, verrouillé
///    compris. L'ancienne classe (`completeFileProtection`, A) fermait les fichiers à chaque verrouillage : une alarme
///    vitale arrêtée sur l'écran verrouillé n'était pas enregistrée, et une app relancée verrouillée par « Arrêter »
///    partait d'une bibliothèque vide qu'elle aurait écrite par-dessus la vraie au déverrouillage.
/// 2. LES ESSAIS. Les tests du noyau simulent un fichier présent mais illisible, puis rétabli, et une écriture refusée.
public protocol Disque: Sendable {
    func existe(_ u: URL) -> Bool
    /// Les noms d'un dossier, lus d'un coup ; nil s'il ne se lit pas (on demande alors fichier par fichier).
    func nomsDans(_ dossier: URL) -> Set<String>?
    /// Lève si le fichier ne peut pas être lu (protégé, verrouillé, erreur d'entrée-sortie).
    func lire(_ u: URL) throws -> Data
    func ecrire(_ d: Data, _ u: URL) throws
    /// Les données protégées sont-elles lisibles en ce moment ? Faux avant le premier déverrouillage : rien ne s'écrit
    /// alors (pas même un fichier neuf), tout attend `Bibliotheque.relire()`.
    var disponible: Bool { get }
    /// Remet la classe de protection sur les fichiers déjà là (écrits en classe A par une version antérieure).
    func proteger(_ dossier: URL)
}

public extension Disque {
    func nomsDans(_ dossier: URL) -> Set<String>? { (try? FileManager.default.contentsOfDirectory(atPath: dossier.path)).map(Set.init) }
}

public struct DisqueFichiers: Disque {
    private let estDisponible: @Sendable () -> Bool

    /// `disponible` : vrai par défaut, et l'app ne passe rien. `UIApplication.isProtectedDataAvailable` suit la classe A
    /// (faux à chaque verrouillage) et retiendrait des écritures que la classe C permet ; avant le premier
    /// déverrouillage, c'est la lecture ou l'écriture elle-même qui échoue, et la bibliothèque le traite (`bloques`,
    /// écritures retenues). Le paramètre sert aux essais.
    public init(disponible: @escaping @Sendable () -> Bool = { true }) { estDisponible = disponible }

    public var disponible: Bool { estDisponible() }

    public func existe(_ u: URL) -> Bool { FileManager.default.fileExists(atPath: u.path) }

    public func lire(_ u: URL) throws -> Data { try Data(contentsOf: u) }

    public func ecrire(_ d: Data, _ u: URL) throws {
        try FileManager.default.createDirectory(at: u.deletingLastPathComponent(), withIntermediateDirectories: true)
        try d.write(to: u, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }

    public func proteger(_ dossier: URL) {
        #if os(iOS) || os(watchOS) || os(visionOS)
        let fm = FileManager.default
        guard let e = fm.enumerator(at: dossier, includingPropertiesForKeys: nil) else { return }
        for case let u as URL in e {
            try? fm.setAttributes([.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication], ofItemAtPath: u.path)
        }
        #endif
    }
}

/// Ce que le disque a rendu pour un fichier.
enum LectureDisque {
    case absent       // premier lancement, ou jamais écrit
    case bloque       // présent mais pas lisible maintenant (protection, verrou) : ni réécrit, ni mis de côté
    case illisible    // lu, mais pas du JSON qu'on comprend (version future, fichier tronqué) : mis de côté
    case lu(Data)
}
