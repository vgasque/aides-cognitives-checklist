import Foundation
import Observation
import AidesModele
import AidesMoteur

/// La bibliothèque locale : les aides, les sessions en cours, et leur enregistrement sur l'appareil.
///
/// LOCAL-FIRST, comme la PWA : l'appareil est la source de vérité, la synchro (lot 8) se posera
/// par-dessus sans jamais bloquer l'usage hors ligne. Le stockage est le format v4 lui-même
/// (JSON), relu par `Migration` à chaque lancement (AGENTS.md, règle 5).
@MainActor
@Observable
public final class Bibliotheque {
    public private(set) var aides: [Aide] = []
    public private(set) var categories: [Categorie] = []
    public private(set) var sessions: [String: Session] = [:]   // une session vive par aide (A707)

    private let dossier: URL

    public init(dossier: URL? = nil) {
        let base = dossier ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("AidesCognitives", isDirectory: true)
        self.dossier = base
        try? FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        charger()
    }

    // MARK: - Lecture

    public func aide(_ id: String?) -> Aide? { id.flatMap { i in aides.first { $0.id == i } } }
    public func categorie(_ id: String) -> Categorie? { categories.first { $0.id == id } }

    /// Les aides visibles (sans les supprimées), triées par titre.
    public var visibles: [Aide] {
        aides.filter { $0.commun.supprimeLe == nil }
            .sorted { $0.titre.localizedStandardCompare($1.titre) == .orderedAscending }
    }

    // MARK: - Sessions

    public func session(pour aide: Aide) -> Session? { sessions[aide.id] }

    public func demarrer(_ aide: Aide, t: Date = .now) -> Session {
        if let s = sessions[aide.id] { return s }
        let s = Session(aide: aide, debut: t)
        sessions[aide.id] = s
        enregistrerSessions()
        return s
    }

    public func modifier(_ aide: Aide, _ geste: (inout Session) -> Void) {
        guard var s = sessions[aide.id] else { return }
        geste(&s)
        sessions[aide.id] = s
        enregistrerSessions()
    }

    public func terminer(_ aide: Aide) {
        sessions[aide.id] = nil
        enregistrerSessions()
    }

    // MARK: - Disque

    private var fichierAides: URL { dossier.appendingPathComponent("aides.json") }
    private var fichierCategories: URL { dossier.appendingPathComponent("categories.json") }
    private var fichierSessions: URL { dossier.appendingPathComponent("sessions.json") }

    private func charger() {
        if let d = try? Data(contentsOf: fichierAides), let j = JSON.lire(d) {
            aides = (j.tableau ?? []).map(Migration.aide)
        } else {
            aides = Exemples.aInstaller()   // premier lancement : les deux exemples
            enregistrerAides()
        }
        if let d = try? Data(contentsOf: fichierCategories), let j = JSON.lire(d) {
            categories = Migration.categories(j)
        }
        if let d = try? Data(contentsOf: fichierSessions),
           let s = try? JSONDecoder().decode([String: Session].self, from: d) {
            sessions = s.filter { aide($0.key) != nil }
        }
    }

    private func enregistrerAides() {
        try? JSON.array(aides.map(\.json)).ecrire().write(to: fichierAides, options: [.atomic, .completeFileProtection])
    }

    private func enregistrerSessions() {
        guard let d = try? JSONEncoder().encode(sessions) else { return }
        try? d.write(to: fichierSessions, options: [.atomic, .completeFileProtection])
    }
}
