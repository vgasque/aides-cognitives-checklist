import Foundation
import Observation
import AidesModele
import AidesMoteur

/// La bibliothèque locale : aides, protocoles, catégories, rangement personnel, corbeille et
/// sessions en cours, enregistrés sur l'appareil.
///
/// LOCAL-FIRST, comme la PWA : l'appareil est la source de vérité, la synchro (lot 8) se posera
/// par-dessus sans jamais bloquer l'usage hors ligne. Le stockage est le format v4 lui-même
/// (JSON), relu par `Migration` à chaque lancement (AGENTS.md, règle 5). Les règles (recherche,
/// tri, collections, corbeille) vivent dans `AidesBibliotheque`, testées contre la PWA ; cette
/// classe ne fait que tenir l'état et l'écrire.
@MainActor
@Observable
public final class Bibliotheque {
    public private(set) var aides: [Aide] = []
    public private(set) var protocoles: [Protocole] = []
    public private(set) var categories: [Categorie] = []
    public private(set) var sessions: [String: Session] = [:]   // une session vive par aide (A707)

    // Le rangement PERSONNEL (document perso de la PWA : `pins`, `colls`, `usage`).
    public private(set) var epingles: [String] = []
    public private(set) var collections: [CollectionPerso] = []
    public private(set) var usages: [String: Rangement.Usage] = [:]
    public var tri: Tri = .alphabetique { didSet { enregistrerPreferences() } }
    public private(set) var joursCorbeille = Corbeille.joursParDefaut

    private let dossier: URL

    public init(dossier: URL? = nil) {
        let base = dossier ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("AidesCognitives", isDirectory: true)
        self.dossier = base
        try? FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        charger()
        purgerCorbeille()
    }

    static var maintenant: Double { Date.now.timeIntervalSince1970 * 1000 }

    // MARK: - Lecture

    public func aide(_ id: String?) -> Aide? { id.flatMap { i in aides.first { $0.id == i } } }
    public func protocole(_ id: String?) -> Protocole? { id.flatMap { i in protocoles.first { $0.id == i } } }
    public func element(_ id: String?) -> Element? {
        if let a = aide(id) { return .aide(a) }
        return protocole(id).map(Element.protocole)
    }
    public func categorie(_ id: String) -> Categorie? { categories.first { $0.id == id } }
    public func collection(_ id: String?) -> CollectionPerso? { id.flatMap { i in collections.first { $0.id == i } } }

    /// Les règles du catalogue, sur l'état courant.
    public var catalogue: Catalogue {
        Catalogue(elements: aides.map(Element.aide) + protocoles.map(Element.protocole),
                  categories: categories.sorted { Texte.compare($0.nom, $1.nom) == .orderedAscending },
                  collections: collections, epingles: epingles, usages: usages)
    }

    /// Les aides visibles (sans les supprimées), triées par titre — pour la montre.
    public var visibles: [Aide] {
        aides.filter { $0.commun.supprimeLe == nil }.sorted { Texte.compare($0.titre, $1.titre) == .orderedAscending }
    }

    public func estEpingle(_ id: String) -> Bool { epingles.contains(id) }

    // MARK: - Usage

    /// Une ouverture compte pour le tri de RECHERCHE et la rangée « Récents » (`bumpUsage`).
    public func ouvert(_ id: String) {
        Rangement.ouvrir(id, dans: &usages, maintenant: Self.maintenant)
        enregistrerPreferences()
    }

    // MARK: - Accès direct

    /// Rend le message de refus, ou nil.
    @discardableResult
    public func basculerEpingle(_ id: String) -> String? {
        do {
            try Rangement.basculer(id, dans: &epingles, estBrouillon: element(id)?.commun.statut == .brouillon)
            enregistrerPreferences()
            return nil
        } catch {
            switch error {
            case .brouillon: return "Un brouillon ne s’épingle pas en accès direct : passez-le à « À relire » ou « Validée »."
            case .plein: return "50 éléments au plus en accès direct : retirez-en un d’abord."
            }
        }
    }

    // MARK: - Collections

    @discardableResult
    public func creerCollection(_ nom: String, ids: [String] = []) -> CollectionPerso? {
        guard collections.count < Rangement.collectionsMax else { return nil }
        let c = Rangement.nouvelle(nom, ids: ids)
        collections = Rangement.trier(collections + [c])
        enregistrerPreferences()
        return c
    }

    public func renommerCollection(_ id: String, _ nom: String) {
        let n = GardeFous.texte(nom, max: 60).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !n.isEmpty, let i = collections.firstIndex(where: { $0.id == id }) else { return }
        collections[i].nom = n
        collections = Rangement.trier(collections)
        enregistrerPreferences()
    }

    public func basculerEnTete(_ id: String) {
        guard let i = collections.firstIndex(where: { $0.id == id }) else { return }
        collections[i].enTete.toggle()
        enregistrerPreferences()
    }

    public func supprimerCollection(_ id: String) {
        collections.removeAll { $0.id == id }
        enregistrerPreferences()
    }

    /// Ajoute (ou retire, si tous y sont déjà) des éléments d'une collection.
    public func basculer(_ ids: [String], dans collectionId: String) {
        guard let i = collections.firstIndex(where: { $0.id == collectionId }) else { return }
        var c = collections[i]
        if ids.allSatisfy(c.ids.contains) { c.ids.removeAll(where: ids.contains) }
        else { for id in ids where !c.ids.contains(id) && c.ids.count < Rangement.idsParCollection { c.ids.append(id) } }
        collections[i] = c
        enregistrerPreferences()
    }

    // MARK: - Catégories

    /// La palette de la PWA (`PALETTE`) : douze teintes mates, aucune plus proche d'un registre
    /// que deux catégories entre elles (A408).
    public static let palette = ["#905a39", "#6f684a", "#4f6727", "#116b4c", "#226a71", "#1f6f96",
                                 "#45556b", "#0d5b56", "#5156b6", "#755a96", "#7a2f6b", "#95516c"]

    @discardableResult
    public func creerCategorie(_ nom: String) -> Categorie? {
        let n = GardeFous.texte(nom, max: 120).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !n.isEmpty else { return nil }
        let utilisees = Set(categories.map(\.couleur))
        let c = Categorie(nom: n, couleur: Self.palette.first { !utilisees.contains($0) } ?? Self.palette[categories.count % 12])
        categories.append(c)
        enregistrerCategories()
        return c
    }

    public func modifierCategorie(_ id: String, nom: String? = nil, couleur: String? = nil) {
        guard let i = categories.firstIndex(where: { $0.id == id }) else { return }
        if let nom {
            let n = GardeFous.texte(nom, max: 120).trimmingCharacters(in: .whitespacesAndNewlines)
            if !n.isEmpty { categories[i].nom = n }
        }
        if let couleur { categories[i].couleur = GardeFous.couleur(.string(couleur)) }
        enregistrerCategories()
    }

    /// Supprimer une catégorie ne supprime rien d'autre : ses éléments passent « sans catégorie ».
    public func supprimerCategorie(_ id: String) {
        categories.removeAll { $0.id == id }
        enregistrerCategories()
        ranger(aides.filter { $0.commun.categorie == id }.map(\.id) + protocoles.filter { $0.commun.categorie == id }.map(\.id), dans: "")
    }

    /// Déplace des éléments dans une catégorie ("" = sans catégorie).
    public func ranger(_ ids: [String], dans categorieId: String) {
        let s = Set(ids)
        modifierCommun(s) { $0.categorie = categorieId }
    }

    // MARK: - Corbeille (A1170)

    /// Supprimer = mettre à la corbeille ; l'élément sort de l'Accès direct.
    public func supprimer(_ ids: [String]) {
        let s = Set(ids), t = Self.maintenant
        modifierCommun(s) { $0.supprimeLe = t }
        for id in ids { terminerSiEnCours(id) }
    }

    public var corbeille: [Element] {
        let t = Self.maintenant
        return (aides.map(Element.aide) + protocoles.map(Element.protocole))
            .filter { Corbeille.contient(supprimeLe: $0.commun.supprimeLe, maintenant: t, jours: joursCorbeille) }
            .sorted { ($0.commun.supprimeLe ?? 0) > ($1.commun.supprimeLe ?? 0) }
    }

    public func quand(_ e: Element) -> String {
        Corbeille.quand(supprimeLe: e.commun.supprimeLe ?? 0, maintenant: Self.maintenant, jours: joursCorbeille)
    }

    /// Restaurer : la tombe repasse par la migration (règle 5) et perd sa date de suppression.
    public func restaurer(_ id: String) {
        if let i = aides.firstIndex(where: { $0.id == id }) {
            var a = Migration.aide(aides[i].json)
            a.commun.supprimeLe = nil; a.commun.modifieLe = Self.maintenant
            aides[i] = a; enregistrerAides()
        } else if let i = protocoles.firstIndex(where: { $0.id == id }) {
            var p = Migration.protocole(protocoles[i].json)
            p.commun.supprimeLe = nil; p.commun.modifieLe = Self.maintenant
            protocoles[i] = p; enregistrerProtocoles()
        }
    }

    /// Supprimer définitivement. Sans compte (lot 1), la copie de cet appareil part ; avec la
    /// synchro (lot 8), une tombe vidée de son contenu partira au serveur.
    public func effacer(_ ids: [String]) {
        let s = Set(ids)
        aides.removeAll { s.contains($0.id) && $0.commun.supprimeLe != nil }
        protocoles.removeAll { s.contains($0.id) && $0.commun.supprimeLe != nil }
        enregistrerAides(); enregistrerProtocoles()
    }

    public func viderCorbeille() { effacer(corbeille.map(\.id)) }

    /// Au lancement : ce qui a passé sa durée en corbeille part (`trashPurge`).
    private func purgerCorbeille() {
        let t = Self.maintenant
        let part: (Commun) -> Bool = { c in c.supprimeLe != nil && !Corbeille.contient(supprimeLe: c.supprimeLe, maintenant: t, jours: self.joursCorbeille) }
        let na = aides.count, np = protocoles.count
        aides.removeAll { part($0.commun) }
        protocoles.removeAll { part($0.commun) }
        if aides.count != na { enregistrerAides() }
        if protocoles.count != np { enregistrerProtocoles() }
    }

    // MARK: - Sessions

    public func session(pour aide: Aide) -> Session? { sessions[aide.id] }

    public func demarrer(_ aide: Aide, exercice: Bool = false, t: Date = .now) -> Session {
        if let s = sessions[aide.id] { return s }
        let s = Session(aide: aide, exercice: exercice, debut: t)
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

    /// « Terminer » : la session est close et rejoint l'historique (son compte rendu reste lisible).
    public func terminer(_ aide: Aide, t: Date = .now) { terminerSiEnCours(aide.id, t: t) }

    /// Les sessions terminées, la plus récente en tête (`historiqueMax` au plus).
    public private(set) var historique: [Session] = []
    public static let historiqueMax = 200

    public func supprimerDeLHistorique(_ id: String) {
        historique.removeAll { $0.id == id }
        enregistrerHistorique()
    }

    private func terminerSiEnCours(_ id: String, t: Date = .now) {
        guard var s = sessions[id] else { return }
        s.terminer(t: t)
        sessions[id] = nil
        historique.insert(s, at: 0)
        if historique.count > Self.historiqueMax { historique.removeLast(historique.count - Self.historiqueMax) }
        enregistrerSessions(); enregistrerHistorique()
    }

    // MARK: - Écriture commune

    private func modifierCommun(_ ids: Set<String>, _ geste: (inout Commun) -> Void) {
        let t = Self.maintenant
        var ta = false, tp = false
        for i in aides.indices where ids.contains(aides[i].id) { geste(&aides[i].commun); aides[i].commun.modifieLe = t; ta = true }
        for i in protocoles.indices where ids.contains(protocoles[i].id) { geste(&protocoles[i].commun); protocoles[i].commun.modifieLe = t; tp = true }
        if ta { enregistrerAides() }
        if tp { enregistrerProtocoles() }
    }

    // MARK: - Disque

    private func fichier(_ nom: String) -> URL { dossier.appendingPathComponent(nom) }

    private func lire(_ nom: String) -> JSON? {
        (try? Data(contentsOf: fichier(nom))).flatMap(JSON.lire)
    }

    private func ecrire(_ j: JSON, _ nom: String) {
        try? j.ecrire().write(to: fichier(nom), options: [.atomic, .completeFileProtection])
    }

    private func charger() {
        if let j = lire("aides.json") {
            aides = (j.tableau ?? []).map(Migration.aide)
        } else {
            aides = Exemples.aInstaller()   // premier lancement : les deux exemples, épinglés (A911)
            enregistrerAides()
            epingles = aides.map(\.id)
        }
        protocoles = (lire("protocoles.json")?.tableau ?? []).map(Migration.protocole)
        if let j = lire("categories.json") { categories = Migration.categories(j) }
        if let p = lire("preferences.json") {
            epingles = Rangement.epingles(p["pins"])
            collections = Rangement.collections(p["colls"])
            usages = Rangement.usages(p["usage"])
            tri = Tri(rawValue: p["sort"].chaine ?? "") ?? .alphabetique
            joursCorbeille = Corbeille.jours(p["trashDays"].nombre.map { Int($0) })
        } else {
            enregistrerPreferences()
        }
        if let d = try? Data(contentsOf: fichier("sessions.json")),
           let s = try? JSONDecoder().decode([String: Session].self, from: d) {
            sessions = s.filter { aide($0.key) != nil }
        }
        if let d = try? Data(contentsOf: fichier("historique.json")),
           let h = try? JSONDecoder().decode([Session].self, from: d) {
            historique = h
        }
    }

    private func enregistrerAides() { ecrire(.array(aides.map(\.json)), "aides.json") }
    private func enregistrerProtocoles() { ecrire(.array(protocoles.map(\.json)), "protocoles.json") }
    private func enregistrerCategories() { ecrire(.array(categories.map(\.json)), "categories.json") }

    private func enregistrerPreferences() {
        ecrire(["pins": .array(epingles.map(JSON.string)), "colls": Rangement.json(collections),
                "usage": Rangement.json(usages), "sort": .string(tri.rawValue),
                "trashDays": .number(Double(joursCorbeille))], "preferences.json")
    }

    private func enregistrerHistorique() {
        guard let d = try? JSONEncoder().encode(historique) else { return }
        try? d.write(to: fichier("historique.json"), options: [.atomic, .completeFileProtection])
    }

    private func enregistrerSessions() {
        guard let d = try? JSONEncoder().encode(sessions) else { return }
        try? d.write(to: fichier("sessions.json"), options: [.atomic, .completeFileProtection])
    }
}
