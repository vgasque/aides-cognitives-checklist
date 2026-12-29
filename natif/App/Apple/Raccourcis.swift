import SwiftUI
import WidgetKit
import AppIntents
import CoreSpotlight
import AidesBibliotheque

// Lot 13 (A2024) : Spotlight et l'app Raccourcis. Une aide ou un protocole se trouve dans la recherche du système
// et s'ouvre par Siri ou un raccourci — par le MÊME chemin qu'un lien `aidescognitives://a=<id>` (`suivre`), donc
// avec les mêmes refus : jamais par-dessus une session (règle 11), jamais par-dessus un éditeur ouvert.
// L'index ne porte que le titre et la nature : il reste sur l'appareil, et il est refait à chaque bascule d'espace
// (un compte ne trouve jamais les éléments d'un autre).

/// Le relais entre une intention (exécutée dans l'app) et l'écran : la bibliothèque à lire, le lien à suivre.
@MainActor @Observable
final class Raccourcis {
    static let partage = Raccourcis()
    var lien: URL?
    @ObservationIgnored weak var bibliotheque: Bibliotheque?
}

struct ElementEntite: AppEntity, IndexedEntity, Sendable {
    static var typeDisplayRepresentation: TypeDisplayRepresentation { "Aide ou protocole" }
    static var defaultQuery: RequeteElements { RequeteElements() }

    let id: String
    let titre: String
    let sorte: String

    init(id: String, titre: String, sorte: String) { self.id = id; self.titre = titre; self.sorte = sorte }
    init(_ e: Element) { self.init(id: e.id, titre: e.titre.isEmpty ? "Sans titre" : e.titre, sorte: e.estAide ? "Aide" : "Protocole") }

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(titre)", subtitle: "\(sorte)")
    }
}

struct RequeteElements: EntityStringQuery {
    init() {}

    @MainActor func entities(for identifiers: [String]) async throws -> [ElementEntite] {
        // Lancement à froid : la bibliothèque n'est pas encore là ; l'id suffit pour ouvrir, `suivre` dira s'il manque.
        guard let b = Raccourcis.partage.bibliotheque else {
            return identifiers.map { ElementEntite(id: $0, titre: "Aide ou protocole", sorte: "") }
        }
        return identifiers.compactMap { id in
            guard let e = b.element(id), e.commun.supprimeLe == nil else { return nil }
            return ElementEntite(e)
        }
    }

    @MainActor func entities(matching string: String) async throws -> [ElementEntite] {
        guard let b = Raccourcis.partage.bibliotheque else { return [] }
        return b.catalogue.liste(requete: string).prefix(20).map { ElementEntite($0.element) }
    }

    /// L'Accès direct puis les récents, sinon l'ordre alphabétique : ce que l'accueil montre en premier.
    @MainActor func suggestedEntities() async throws -> [ElementEntite] {
        guard let b = Raccourcis.partage.bibliotheque else { return [] }
        let c = b.catalogue
        var vus = Set<String>(), r: [Element] = []
        for e in c.accesDirect + c.recents(10) + c.liste().map(\.element) where vus.insert(e.id).inserted {
            r.append(e)
            if r.count == 30 { break }
        }
        return r.map(ElementEntite.init)
    }
}

/// Ouvrir une aide ou un protocole : depuis Spotlight (un résultat touché), Siri ou un raccourci.
struct OuvrirElement: OpenIntent {
    static var title: LocalizedStringResource { "Ouvrir une aide ou un protocole" }
    static var description: IntentDescription { IntentDescription("Ouvre l’aide ou le protocole choisi. Rien ne s’ouvre par-dessus une session en cours.") }

    @Parameter(title: "Aide ou protocole") var target: ElementEntite

    init() {}

    @MainActor func perform() async throws -> some IntentResult {
        Raccourcis.partage.lien = URL(string: "\(LienApp.schema)://a=\(target.id)")
        return .result()
    }
}

struct RaccourcisApp: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: OuvrirElement(),
                    phrases: ["Ouvrir une aide dans \(.applicationName)", "Ouvrir un protocole dans \(.applicationName)"],
                    shortTitle: "Ouvrir une aide", systemImageName: "cross.case")
    }
}

/// L'index de Spotlight suit la bibliothèque : refait quelques secondes après un changement de titre, d'élément ou
/// d'espace. Une bibliothèque d'« Essayer » n'est jamais indexée.
struct IndexSpotlight: ViewModifier {
    @Environment(Bibliotheque.self) private var bibliotheque

    private var signature: Int {
        var h = Hasher()
        h.combine(bibliotheque.dossier)
        for e in bibliotheque.catalogue.visibles { h.combine(e.id); h.combine(e.titre); h.combine(e.estAide) }
        for e in bibliotheque.catalogue.accesDirect { h.combine(e.id) }
        return h.finalize()
    }

    func body(content: Content) -> some View {
        content.task(id: signature) {
            Raccourcis.partage.bibliotheque = bibliotheque
            // Le widget « Accès direct » (A2025) : les épinglés, titres seuls ; « Essayer » n'y écrit rien.
            if !bibliotheque.estEssai {
                let x = InstantaneAccesDirect(entrees: bibliotheque.catalogue.accesDirect.prefix(InstantaneAccesDirect.max)
                    .map { .init(id: $0.id, titre: $0.titre, aide: $0.estAide) })
                if x.ecrire() { WidgetCenter.shared.reloadTimelines(ofKind: InstantaneAccesDirect.genre) }
            }
            try? await Task.sleep(for: .seconds(3))
            guard !Task.isCancelled else { return }
            let ents = bibliotheque.estEssai ? [] : bibliotheque.catalogue.visibles.map(ElementEntite.init)
            await FileSpotlight.partage.passer(ents)
        }
    }
}

/// Les passages de l'index EN FILE : un passage attend le précédent, et ne s'exécute que s'il est toujours le dernier
/// demandé — relu avant d'effacer et avant d'écrire. Sans cela, l'indexation du compte A partie avant la bascule
/// pouvait finir après l'effacement du compte B, et ses titres restaient dans Spotlight.
actor FileSpotlight {
    static let partage = FileSpotlight()
    private var dernier: Task<Void, Never>?
    private var tour = 0

    func passer(_ ents: [ElementEntite]) async {
        tour += 1
        let t = tour, avant = dernier
        let tache = Task {
            await avant?.value
            let idx = CSSearchableIndex.default()
            guard await self.estDernier(t) else { return }
            try? await idx.deleteAllSearchableItems()
            guard !ents.isEmpty, await self.estDernier(t) else { return }
            try? await idx.indexAppEntities(ents)
        }
        dernier = tache
        await tache.value
    }

    private func estDernier(_ t: Int) -> Bool { t == tour }
}

extension View {
    /// Glisser une aide ou un protocole vers une autre app (iPad, Mac) : son lien `aidescognitives://a=<id>`, rien de
    /// son contenu (A586 : le lien ne transporte aucune donnée).
    func glissable(_ id: String) -> some View {
        draggable(URL(string: "\(LienApp.schema)://a=\(id)") ?? URL(string: "\(LienApp.schema)://")!)
    }

    func indexSpotlight() -> some View { modifier(IndexSpotlight()) }
}
