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
    /// Ce dossier vient de naître : rien n'y avait été écrit avant ce lancement (A2120 : la première ouverture).
    public private(set) var premierLancement = false
    public private(set) var epingles: [String] = []
    public private(set) var collections: [CollectionPerso] = []
    public private(set) var usages: [String: Rangement.Usage] = [:]
    public var tri: Tri = .alphabetique { didSet { enregistrerPreferences(range: false) } }
    public private(set) var joursCorbeille = Corbeille.joursParDefaut
    /// Le suivi (A613) : les tâches posées sur une aide ou un protocole, pour moi (sans compte).
    public private(set) var suivi: [ElementSuivi] = []
    /// Les notes personnelles des aides (`notes`, table `aid_notes`) : id de l'aide → texte, date (ms), à envoyer.
    public private(set) var notes: [String: NotePerso] = [:]
    /// Les lectures arrêtées au milieu (A1539, A1553), quatre places, sept jours.
    public private(set) var reprendre = EtatReprendre()
    /// « Apprendre » (A2201) : les résultats de révision, sur l'appareil seulement.
    public internal(set) var apprendre = EtatApprendre()
    @ObservationIgnored let memoExercices = MemoExercices()
    /// La veille (A2202) : réglages, termes, parutions et ce qu'on en a fait ; elle suit le compte.
    public internal(set) var veille = EtatVeille()
    /// Les réglages de l'IA du compte (A2203).
    public internal(set) var ia = EtatIA()
    /// « À traiter » (A2205) : ce que l'IA écrit, sur l'appareil seulement.
    public internal(set) var ecritures: [EcritureIA] = []
    /// Ce que le compte en sait, et ce que cet appareil écrit lui-même (A2207).
    var fileEcritures = FileEcritures()
    /// Un texte fini sur un autre appareil : l’écriture en cours ici s’arrête.
    @ObservationIgnored public var surEcritureRetiree: ((String) -> Void)?
    /// « Lu » partagé avec les éditeurs d'une bibliothèque (A892).
    public internal(set) var equipeVeille = EquipeVeille()
    @ObservationIgnored let memoVeille = MemoVeille()
    /// Les brouillons (A2020) : sur l'appareil seulement.
    public internal(set) var brouillons = EtatBrouillons()
    /// Les protocoles qu'on écrit à côté de leur PDF, et les mises à jour gardées à part (A2210).
    public internal(set) var ateliers: [String: Atelier] = [:]
    /// Ce que la synchro retient (lot 8, A2013).
    /// Hors de l'observation (A2147) : chaque passage y écrit une dizaine de fois (curseurs, dates, chemins), et toute vue
    /// qui demande « puis-je modifier ? » se refaisait à chaque écriture. Les vues lisent `partagees` et `reflet`, qui ne
    /// changent que si ce qu'elles montrent change.
    @ObservationIgnored public internal(set) var envoi = EtatEnvoi() { didSet { refleter() } }
    /// Les bibliothèques partagées du compte, pour les vues.
    public private(set) var partagees: [BibliothequePartagee] = []
    /// Le reste de l'état d'envoi que des vues montrent : les préférences du compte, une réception coupée, les textes coupés.
    public struct Reflet: Sendable, Equatable {
        public var prefsAttente: [String: JSON] = [:], prefs: JSON = .null
        public var coupureQuoi = "", coupureReste = 0, coupes: Set<String> = []
    }
    public private(set) var reflet = Reflet()
    private func refleter() {
        if partagees != envoi.partagees { partagees = envoi.partagees }
        let r = Reflet(prefsAttente: envoi.prefsAttente, prefs: envoi.catsDoc[""]?["prefs"] ?? .null,
                       coupureQuoi: envoi.coupureQuoi, coupureReste: envoi.coupureReste, coupes: envoi.coupes)
        if r != reflet { reflet = r }
    }
    /// Ce que `synchro.json` contient déjà : un passage sans rien de neuf n'écrit pas.
    @ObservationIgnored private var envoiEcrit: EtatEnvoi?
    /// Une bibliothèque jetable d'« Essayer » (A2006) : rien n'y touche à ce que le système tient pour l'utilisateur.
    public private(set) var estEssai = false
    @ObservationIgnored private var _videosEcartees = 0

    public let dossier: URL
    @ObservationIgnored let disque: Disque
    @ObservationIgnored private let magasin: MagasinImages
    @ObservationIgnored private var serieImages: (aides: Bool, protocoles: Bool, a: Double) = (false, false, 0)

    /// Les fichiers présents mais pas lisibles au chargement (appareil pas encore déverrouillé depuis son démarrage,
    /// A2052) : leur contenu en mémoire n'est qu'une place vide, donc ils ne sont JAMAIS réécrits avant d'avoir été
    /// relus (`relire`, au déverrouillage et au retour au premier plan).
    public private(set) var bloques: Set<String> = []
    /// Aides ou protocoles pas encore relus : rien ne s'y crée, ne s'y importe ni ne s'y duplique avant (l'app ferme ces portes).
    /// Une session reste toujours possible.
    public var aidesFermees: Bool { bloques.contains("aides.json") }
    public var protocolesFermes: Bool { bloques.contains("protocoles.json") }
    /// Un des fichiers de la bibliothèque attend d'être relu : la synchro attend aussi. Ce qu'elle recevrait ne s'écrirait
    /// pas, et son curseur aurait avancé : les lignes ne reviendraient plus.
    public var attendLeDisque: Bool { !bloques.isDisjoint(with: Self.ordreChargement) }
    /// Les sessions vives sont connues : une activité ou une alarme sans session peut être retirée sans risque.
    public var sessionsLues: Bool { disque.disponible && !bloques.contains("sessions.json") }
    /// Les aides sont-elles vraiment sur le disque ? « Enregistré » ne se dit que si oui.
    public var aidesEcrites: Bool { !aidesFermees && !ecrituresRetenues.contains("aides.json") }
    public var protocolesEcrits: Bool { !protocolesFermes && !ecrituresRetenues.contains("protocoles.json") }
    /// Les fichiers dont la dernière écriture a échoué ou attend que l'appareil soit lisible : leur dernier état est
    /// gardé en mémoire et rejoué par `relire`.
    public private(set) var ecrituresRetenues: Set<String> = []
    @ObservationIgnored private var enAttente: [String: Data] = [:]
    /// Dit une fois par épisode (jusqu'à ce que tout soit écrit) : l'app le montre hors session, sans fenêtre (règle 11),
    /// puis appelle `alerteVue()`.
    public private(set) var alerteEcriture: String?
    @ObservationIgnored private var alerteDite = false
    public static let motEcritureRetenue = "△ Vos derniers gestes n’ont pas pu être enregistrés sur l’appareil. Ils sont gardés en mémoire ; nouvel essai au déverrouillage et au retour dans l’app."

    public init(dossier: URL? = nil, disque: Disque = DisqueFichiers()) {
        let base = dossier ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("AidesCognitives", isDirectory: true)
        self.dossier = base
        self.disque = disque
        magasin = MagasinImages(dossier: base, disque: disque)
        try? FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        if disque.disponible { disque.proteger(base) }
        charger()
        purgerCorbeille()
        rangerImages()
        MagasinImages.balayer(base)
    }

    /// Jamais au moindre doute : un fichier pas encore relu ou mis de côté nomme peut-être des images qu'on croirait oubliées.
    private func rangerImages() {
        guard bloques.isEmpty, enAttente.isEmpty, illisibles.isEmpty,
              let l = try? FileManager.default.contentsOfDirectory(atPath: dossier.path), !l.contains(where: { $0.contains(".illisible-") })
        else { return }
        rendreImages()
        magasin.ranger()
    }

    /// A2098 : les images attendues dont l'appareil a encore le fichier, sans que rien ne le nomme plus. L'élément repart
    /// vers le serveur, qui ne les a peut-être jamais reçues (l'image monte avant sa ligne).
    private func rendreImages() {
        func attend(_ j: JSON) -> Set<String> {
            switch j {
            case .array(let a): return a.reduce(into: []) { $0.formUnion(attend($1)) }
            case .object(let o):
                return o.reduce(into: Set((o["imgAttente"]?.tableau ?? []).compactMap { $0["fp"].chaine }.filter { !$0.isEmpty })) { $0.formUnion(attend($1.value)) }
            default: return []
            }
        }
        func attend(_ c: Commun) -> Set<String> { Set(c.imagesEnAttente.map(\.empreinte).filter { !$0.isEmpty }) }
        let bro = brouillons.json
        let ate = Atelier.json(ateliers)
        var tout = attend(bro).union(attend(ate))
        for c in aides.map(\.commun) + protocoles.map(\.commun) { tout.formUnion(attend(c)) }
        for v in versions { tout.formUnion(attend(v.donnees)) }
        let t = magasin.retrouver(tout)
        guard !t.isEmpty else { return }
        func aUne(_ s: Set<String>) -> Bool { s.contains { t[$0] != nil } }
        func repart(_ c: Commun) { if peutModifier(c.bibliotheque) { envoi.envoye[c.id] = nil } }
        for i in aides.indices where aUne(attend(aides[i].commun)) { aides[i] = Migration.aide(magasin.rendre(aides[i].json, t)); repart(aides[i].commun) }
        for i in protocoles.indices where aUne(attend(protocoles[i].commun)) {
            protocoles[i] = Migration.protocole(magasin.rendre(protocoles[i].json, t)); repart(protocoles[i].commun)
        }
        for i in versions.indices where aUne(attend(versions[i].donnees)) { versions[i].donnees = magasin.rendre(versions[i].donnees, t) }
        if aUne(attend(bro)) { brouillons = EtatBrouillons.lu(magasin.rendre(bro, t)); enregistrerBrouillons() }
        if aUne(attend(ate)) { ateliers = Atelier.lire(magasin.rendre(ate, t)); enregistrerAteliers() }
        enregistrerVersions(); enregistrerAides(); enregistrerProtocoles(); enregistrerEnvoi()
    }

    static var maintenant: Double { Date.now.timeIntervalSince1970 * 1000 }

    // MARK: - Suivi

    /// Un élément qui existe encore (ni absent, ni à la corbeille) : une tâche d'un élément supprimé ne s'affiche pas.
    public func existe(_ id: String) -> Bool {
        guard let e = element(id) else { return false }
        return e.commun.supprimeLe == nil
    }

    public var aFaire: Suivi.AFaire { Suivi.aFaire(suivi, existe: existe) }

    /// `suiviDueEls` : les éléments dont la revérification est échue, quel que soit leur statut (A698, A1111, A2153) — « À revalider ». Seulement ceux
    /// qu'on peut revalider (`canEditFiche`, A2135) : un lecteur les voyait en retard sans rien pouvoir y faire.
    public var aRevalider: [Element] {
        Texte.trier(catalogue.elements.filter { e in
            let c = e.commun
            return c.supprimeLe == nil && ecritDans(c.bibliotheque) && Revision.echue(c)
        }, \.titre)
    }

    /// Les tâches ouvertes d'un élément, dans l'ordre de `suiviOrd` (`suiviOpenOf`). Une tâche d'équipe ne se pose que sur un
    /// élément de SA bibliothèque (`suiviSurSaLib`, A673, A2135) : le serveur ne lie pas les deux.
    public func taches(de ent: String) -> [ElementSuivi] {
        // Chaque rangée d'une liste le demande : sans tâche, on ne cherche pas l'élément (A2137).
        let siennes = suivi.filter { $0.ent == ent && $0.ouverte }
        guard !siennes.isEmpty else { return [] }
        let j = Suivi.aujourdhui(), lib = element(ent)?.commun.bibliotheque
        return siennes.filter { $0.lib == nil || $0.lib == lib }.sorted { Suivi.ordre($0, $1, aujourdhui: j) }
    }

    /// Une tâche telle qu'on la lit : l'élément visé par son titre d'aujourd'hui.
    public func tete(_ t: ElementSuivi) -> String {
        t.tete(cible: t.ref.isEmpty ? nil : element(t.ref).map { $0.commun.titre.isEmpty ? "Sans titre" : $0.commun.titre })
    }

    /// La bibliothèque à qui une tâche de cet élément peut s'adresser (`libOk`) : celle où il est rangé, si on y écrit.
    public func equipe(de ent: String) -> String? {
        guard let l = element(ent)?.commun.bibliotheque, envoi.partagees.contains(where: { $0.id == l }), peutModifier(l) else { return nil }
        return l
    }

    public func ajouterTache(_ t: ElementSuivi) {
        guard existe(t.ent), suivi.count < 5000 else { return }
        var t = t
        t.corps = GardeFous.texte(t.corps, max: 2000)   // la borne de la table : au-delà, le serveur la refuserait toujours
        suivi.append(t); enregistrerSuivi()
    }

    public func modifierTache(_ t: ElementSuivi) {
        guard let i = suivi.firstIndex(where: { $0.id == t.id }) else { return }
        var t = t
        t.corps = GardeFous.texte(t.corps, max: 2000)
        t.a = max(Self.maintenant, suivi[i].a + 1)   // modifiée : elle repart, et gagne sur sa copie
        suivi[i] = t; enregistrerSuivi()
    }

    /// Fait / rouverte (`suiviDone`). `par` : l'adresse du compte, que l'équipe lit dans « Fait par … » (A2135).
    public func basculerFait(_ id: String, par: String = "", maintenant: Date = .now) {
        guard let i = suivi.firstIndex(where: { $0.id == id }), suivi[i].k == .tache else { return }
        suivi[i].fait = suivi[i].fait > 0 ? 0 : maintenant.timeIntervalSince1970 * 1000
        suivi[i].par = suivi[i].fait > 0 ? (par.isEmpty ? "moi" : GardeFous.texte(par, max: 160)) : ""
        suivi[i].a = max(Self.maintenant, suivi[i].a + 1)
        enregistrerSuivi()
    }

    public func supprimerSuivi(_ id: String) {
        if let x = suivi.first(where: { $0.id == id }), envoi.suiviEnvoye[id] != nil {
            // Le serveur la connaît : la suppression part (`deleted: true`), datée après sa dernière version.
            var y = x; y.a = max(Self.maintenant, x.a + 1)
            envoi.suiviTombes[id] = y.json; envoi.suiviEnvoye[id] = nil; enregistrerEnvoi()
        }
        suivi.removeAll { $0.id == id }; enregistrerSuivi()
    }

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
                  categories: Texte.trier(categories, \.nom),
                  collections: collections, epingles: epingles, usages: usages)
    }

    /// Les aides visibles (sans les supprimées), triées par titre — pour la montre.
    public var visibles: [Aide] {
        Texte.trier(aides.filter { $0.commun.supprimeLe == nil }, \.titre)
    }

    public func estEpingle(_ id: String) -> Bool { epingles.contains(id) }

    // MARK: - Usage

    /// Les éléments à l'écran (posés par l'app, jamais enregistrés) : une bibliothèque quittée ne les retire qu'une fois
    /// refermés (A2026).
    public var aLEcran: Set<String> = []
    /// Les dates des envois partis pendant ce lancement, par élément, dont la réponse a pu se perdre (A2109).
    @ObservationIgnored fileprivate var partis: [String: [Double]] = [:]

    /// Une ouverture compte pour le tri de RECHERCHE et la rangée « Récents » (`bumpUsage`).
    public func ouvert(_ id: String) {
        Rangement.ouvrir(id, dans: &usages, maintenant: Self.maintenant)
        enregistrerPreferences(range: false)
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
    public func creerCategorie(_ nom: String, bibliotheque lib: String? = nil) -> Categorie? {
        let n = GardeFous.texte(nom, max: 120).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !n.isEmpty, lib == nil || peutModifier(lib) else { return nil }
        let utilisees = Set(categories.map(\.couleur))
        let c = Categorie(nom: n, couleur: Self.palette.first { !utilisees.contains($0) } ?? Self.palette[categories.count % 12],
                          bibliotheque: lib)
        categories.append(c)
        enregistrerCategories()
        return c
    }

    /// La catégorie d'un élément qu'on crée depuis un lieu (A725) : seulement si elle est de l'espace où il est créé — un
    /// lecteur d'une bibliothèque crée dans Perso, jamais avec une catégorie de cette bibliothèque.
    public func categoriePourCreer(_ cat: String?, dans lib: String?) -> String? {
        guard let cat, !cat.isEmpty, let c = categorie(cat), c.bibliotheque == lib else { return nil }
        return cat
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
        ranger(aides.filter { $0.commun.categorie == id }.map(\.id) + protocoles.filter { $0.commun.categorie == id }.map(\.id), dans: "")
        categories.removeAll { $0.id == id }   // en dernier : jamais un élément rangé dans une catégorie disparue (A2084)
        enregistrerCategories()
    }

    /// Déplace des éléments dans une catégorie ("" = sans catégorie). Une catégorie appartient à une bibliothèque : chaque
    /// élément va dans celle du même nom de la sienne ; là où ce nom n'existe pas, il ne change pas (`selCatPlan`, A483).
    public func ranger(_ ids: [String], dans categorieId: String) {
        let c = categorie(categorieId)
        func chez(_ lib: String?) -> String? {
            guard let c, c.bibliotheque != lib else { return categorieId }
            let nom = Echange.slug(c.nom)
            return categories.first { $0.bibliotheque == lib && Echange.slug($0.nom) == nom }?.id
        }
        let par = Dictionary(ids.compactMap { id in element(id).flatMap { e in chez(e.commun.bibliotheque).map { (id, $0) } } },
                             uniquingKeysWith: { a, _ in a })
        modifierCommun(Set(par.keys)) { $0.categorie = par[$0.id] ?? $0.categorie }
    }

    /// Les catégories proposées pour ranger ces éléments : celles de leurs bibliothèques, une seule par nom.
    public func categoriesPourRanger(_ ids: [String]) -> [Categorie] {
        let libs = Set(ids.compactMap { element($0) }.map(\.commun.bibliotheque))
        var vus = Set<String>()
        return catalogue.categories.filter { libs.contains($0.bibliotheque) && vus.insert(Echange.slug($0.nom)).inserted }
    }

    /// Les catégories d'une bibliothèque (nil : Perso), pour le réglage d'un élément ; la sienne y reste quoi qu'il arrive.
    public func categories(de lib: String?, avec id: String) -> [Categorie] {
        catalogue.categories.filter { $0.bibliotheque == lib || $0.id == id }
    }

    // MARK: - Corbeille (A1170)

    /// Supprimer = mettre à la corbeille ; l'élément sort de l'Accès direct.
    public func supprimer(_ ids: [String]) {
        let ids = modifiables(ids)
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

    /// Restaurer : la tombe repasse par la migration (règle 5) et perd sa date de suppression. Si l'on n'écrit plus
    /// dans sa bibliothèque (rôle changé), elle revient dans Perso, sans catégorie (`trashRestore`) ; rend vrai alors.
    @discardableResult
    public func restaurer(_ id: String) -> Bool {
        var perso = false
        func repli(_ c: inout Commun) { if !ecritDans(c.bibliotheque) { c.bibliotheque = nil; c.categorie = ""; perso = true } }
        if let i = aides.firstIndex(where: { $0.id == id }) {
            var a = Migration.aide(aides[i].json)
            repli(&a.commun)
            a.commun.supprimeLe = nil; a.commun.modifieLe = max(Self.maintenant, aides[i].commun.modifieLe + 1)
            aides[i] = a; enregistrerAides()
        } else if let i = protocoles.firstIndex(where: { $0.id == id }) {
            var p = Migration.protocole(protocoles[i].json)
            repli(&p.commun)
            p.commun.supprimeLe = nil; p.commun.modifieLe = max(Self.maintenant, protocoles[i].commun.modifieLe + 1)
            protocoles[i] = p; enregistrerProtocoles()
        }
        return perso
    }

    /// Supprimer définitivement. Sans compte (lot 1), la copie de cet appareil part ; avec la
    /// synchro (lot 8), une tombe vidée de son contenu partira au serveur.
    public func effacer(_ ids: [String]) {
        let s = Set(ids)
        noterTombes(aides.map(Element.aide) + protocoles.map(Element.protocole)) { s.contains($0.id) && $0.supprimeLe != nil }
        aides.removeAll { s.contains($0.id) && $0.commun.supprimeLe != nil }
        protocoles.removeAll { s.contains($0.id) && $0.commun.supprimeLe != nil }
        enregistrerAides(); enregistrerProtocoles()
        for id in ids where ateliers[id] != nil && protocole(id) == nil { fermerAtelier(id) }
    }

    public func viderCorbeille() { effacer(corbeille.map(\.id)) }

    /// Au lancement : ce qui a passé sa durée en corbeille part (`trashPurge`).
    private func purgerCorbeille() {
        let t = Self.maintenant
        let part: (Commun) -> Bool = { c in c.supprimeLe != nil && !Corbeille.contient(supprimeLe: c.supprimeLe, maintenant: t, jours: self.joursCorbeille) }
        let na = aides.count, np = protocoles.count
        // A1170 : l'expiration n'envoie RIEN — le serveur purge de son côté, et l'élément a pu être restauré ailleurs
        // entre-temps : une tombe partie d'ici l'effacerait (relecture du lot 8).
        for e in aides.map(Element.aide) + protocoles.map(Element.protocole) where part(e.commun) { envoi.envoye[e.id] = nil }
        aides.removeAll { part($0.commun) }
        protocoles.removeAll { part($0.commun) }
        if aides.count != na { enregistrerAides() }
        if protocoles.count != np { enregistrerProtocoles() }
        if aides.count != na || protocoles.count != np { enregistrerEnvoi() }
    }

    // MARK: - Sessions

    public func session(pour aide: Aide) -> Session? { sessions[aide.id] }
    /// L'aide telle que sa session la voit, minuteurs et compteurs ad hoc compris (`Aide.avec`) : c'est elle que lisent
    /// l'écran de session, la Conduite, « Tout voir », l'horloge et le compte rendu.
    public func aideEnSession(_ id: String?) -> Aide? { aide(id).map { $0.avec(sessions[$0.id]) } }

    public func demarrer(_ aide: Aide, exercice: Bool = false, t: Date = .now) -> Session {
        if let s = sessions[aide.id] { return s }
        let s = Session(aide: aide, exercice: exercice, debut: t)
        sessions[aide.id] = s
        enregistrerSessions()
        return s
    }

    public func modifier(_ aide: Aide, _ geste: (inout Session) -> Void) {
        guard let avant = sessions[aide.id] else { return }
        var s = avant
        geste(&s)
        // Le pas de l'horloge (`avancer`, quatre fois par seconde) ne change presque jamais rien :
        // on n'écrit que ce qui a changé, au lieu de réécrire le fichier à chaque battement.
        guard s != avant else { return }
        sessions[aide.id] = s
        enregistrerSessions()
    }

    /// « Terminer » : la session est close et rejoint l'historique (son compte rendu reste lisible).
    public func terminer(_ aide: Aide, t: Date = .now) { terminerSiEnCours(aide.id, t: t) }

    /// Les sessions terminées, la plus récente en tête (`historiqueMax` au plus).
    public internal(set) var historique: [Session] = []
    /// Le calque d'un document a reçu des annotations de la synchro : le document ouvert se relit (son numéro change).
    public private(set) var calquesRecus: [String: Int] = [:]
    public static let historiqueMax = 200

    public func supprimerDeLHistorique(_ id: String) {
        historique.removeAll { $0.id == id }
        enregistrerHistorique()
        historiqueSupprime(id)
    }

    /// « Rouvrir » (`resumeSession`, audit U7) : une session terminée par erreur redevient la session vive de son aide —
    /// minuteurs arrêtés, coches et repères gardés. Refusé quand l'aide n'existe plus ou qu'une session y vit déjà
    /// (une session vive par aide, A707). Elle quitte l'historique sans tombe : terminée de nouveau, elle y revient
    /// sous le même identifiant, et la synchro la remplace au lieu d'en ajouter une seconde.
    @discardableResult
    public func rouvrir(_ id: String) -> Bool {
        guard let i = historique.firstIndex(where: { $0.id == id }) else { return false }
        var s = historique[i]
        guard aide(s.aideId) != nil, sessions[s.aideId] == nil else { return false }
        s.finLe = nil
        historique.remove(at: i)
        sessions[s.aideId] = s
        enregistrerSessions(); enregistrerHistorique()
        return true
    }

    /// Ce que « Rouvrir » refuserait, pour griser le bouton avant le toucher.
    public func peutRouvrir(_ s: Session) -> Bool { aide(s.aideId) != nil && sessions[s.aideId] == nil }

    private func terminerSiEnCours(_ id: String, t: Date = .now) {
        guard var s = sessions[id] else { return }
        s.terminer(t: t)
        sessions[id] = nil
        historique.removeAll { $0.id == s.id }
        historique.insert(s, at: 0)
        if historique.count > Self.historiqueMax { historique.removeLast(historique.count - Self.historiqueMax) }
        // L'historique D'ABORD (A2084) : app tuée entre les deux écritures, la session est dans les deux fichiers et le
        // lancement la rend vive ; dans l'autre ordre, elle n'était plus dans aucun.
        enregistrerHistorique(); enregistrerSessions()
    }

    // MARK: - Édition (lot natif 4)

    /// Écrire une aide publiée par l'éditeur (`persist`) : elle remplace celle du même identifiant, ou s'ajoute.
    public func enregistrer(_ aide: Aide) {
        if let i = aides.firstIndex(where: { $0.id == aide.id }) {
            var a = aide
            // Une image reçue pendant qu'on écrivait est ici, pas dans la copie de l'éditeur : elle reste (A2096).
            Self.porterImages(&a.commun, de: aides[i].commun); a.resoudreImages()
            a.completerProvenances(de: aides[i])   // ce que la copie écrite ne connaît pas n'efface rien (A2152)
            // La date ne recule jamais : sur une copie reçue d'un appareil en avance, ou déjà envoyée, ce geste perdrait
            // contre elle à la synchro suivante (LWW). Rendue telle que le serveur l'a, elle garde sa date.
            if a != aides[i], a.commun.modifieLe <= aides[i].commun.modifieLe, envoi.envoye[a.id] != a.commun.modifieLe {
                a.commun.modifieLe = aides[i].commun.modifieLe + 1
            }
            aides[i] = a
        } else { aides.append(aide) }
        enregistrerAides()
    }

    /// Écrire un protocole publié par son éditeur : il repasse par la migration (règle 5), remplace celui du même
    /// identifiant ou s'ajoute.
    public func enregistrer(_ protocole: Protocole) {
        var p = Migration.protocole(protocole.json)
        let i = protocoles.firstIndex { $0.id == p.id }
        if let i { p.completerProvenances(de: protocoles[i]) }   // A2152
        if let i { Self.porterImages(&p.commun, de: protocoles[i].commun) }   // reçue pendant l'édition (A2096)
        p.commun.modifieLe = max(Self.maintenant, i.map { protocoles[$0].commun.modifieLe + 1 } ?? 0)   // ne recule jamais
        if let i { protocoles[i] = p } else { protocoles.append(p) }
        enregistrerProtocoles()
    }

    /// Les plafonds d'un protocole (`MAX_ATT_PER_ENTITY`, `MAX_VID_PER_ENTITY`).
    public static let maxDocuments = 10, maxVideos = 20

    public enum RefusFichier: Error, Equatable { case illisible, tropLourd, tropNombreux }

    /// Joindre un PDF : reconnu à ses octets, 15 Mo au plus, gardé sur l'appareil. Rend sa fiche, que l'éditeur ajoute.
    public func joindreDocument(_ d: Data, nom: String, deja: Int) -> Result<Document, RefusFichier> {
        guard Self.estPDF(d) else { return .failure(.illisible) }
        guard d.count <= Self.maxPDF else { return .failure(.tropLourd) }
        guard deja < Self.maxDocuments else { return .failure(.tropNombreux) }
        let id = Identifiant.nouveau("a")
        guard ecrireDocument(id, d) else { return .failure(.illisible) }
        let n = GardeFous.nomDeFichier(.string(nom))
        return .success(Document(id: id, nom: n.isEmpty ? "document.pdf" : n, taille: d.count))
    }

    /// Joindre une vidéo (MP4, MOV, WebM, A757) : reconnue à ses octets, 30 Mo au plus.
    public func joindreVideo(_ d: Data, nom: String, deja: Int, largeur: Int? = nil, hauteur: Int? = nil) -> Result<Video, RefusFichier> {
        guard let mime = Echange.natureVideo(d) else { return .failure(.illisible) }
        guard d.count <= Self.maxVideo else { return .failure(.tropLourd) }
        guard deja < Self.maxVideos else { return .failure(.tropNombreux) }
        let id = Identifiant.nouveau("v")
        guard ecrireVideo(id, d) else { return .failure(.illisible) }
        let ext = ["video/webm": "webm", "video/quicktime": "mov"][mime] ?? "mp4"
        let n = GardeFous.nomDeFichier(.string(nom))
        return .success(Video(id: id, nom: n.isEmpty ? "video." + ext : n, taille: d.count, mime: mime, echelle: nil, l: largeur, h: hauteur, vignette: nil, duree: nil))
    }

    /// Une version précédente (A661, A1004) : l'état d'une aide gardé sur cet appareil, avec son origine.
    public struct Version: Sendable, Hashable, Identifiable {
        public enum Origine: String, Sendable { case edition = "edit", synchro = "sync", restauration = "rest" }
        public var id: String
        public var aide: String
        public var date: Double
        public var origine: Origine?
        public var donnees: JSON
        /// `versOrigine` : d'où vient la ligne, en mots ; rien quand on ne le sait pas (on n'invente pas une origine).
        /// La version relue par `migrate` (règle 5), pour « Comparer » ; nil si illisible.
        public var lue: Aide? {
            guard var d = donnees.objet else { return nil }
            d["id"] = .string(aide)
            return Migration.aide(.object(d))
        }
        /// La même chose pour un protocole (A1005 : ses versions vivent à côté de celles des aides, sous son identifiant).
        public var lueProtocole: Protocole? {
            guard var d = donnees.objet else { return nil }
            d["id"] = .string(aide)
            return Migration.protocole(.object(d))
        }
        public func origineTexte(partagee: Bool) -> String {
            switch origine {
            case .edition: "avant modification"
            case .synchro: partagee ? "remplacée par un coéquipier ou un autre appareil" : "remplacée par un autre appareil"
            case .restauration: "avant restauration"
            case nil: ""
            }
        }
    }
    /// `BACKUP_MAX` : cinq versions par élément, les plus anciennes partent.
    public static let versionsMax = 5
    public private(set) var versions: [Version] = []

    /// Les versions d'une aide, la plus récente en tête.
    public func versions(de id: String) -> [Version] {
        versions.filter { $0.aide == id }.sorted { $0.date > $1.date }
    }

    /// `versPoser` : garder l'état d'avant une séance de modification, sauf s'il est déjà la dernière version gardée.
    public func garderVersion(_ aide: Aide, origine: Version.Origine = .edition) {
        garderVersion(id: aide.id, json: aide.json, origine: origine)
    }
    /// A1005 : un protocole aussi garde l'état d'avant une séance de modification.
    public func garderVersion(_ p: Protocole, origine: Version.Origine = .edition) {
        garderVersion(id: p.id, json: p.json, origine: origine)
    }
    private func garderVersion(id: String, json j: JSON, origine: Version.Origine, ecrire: Bool = true) {
        if let der = versions(de: id).first, der.donnees == j { return }
        versions.append(Version(id: Identifiant.nouveau("bk"), aide: id, date: Self.maintenant, origine: origine, donnees: j))
        let memes = versions.filter { $0.aide == id }.sorted { $0.date < $1.date }
        if memes.count > Self.versionsMax {
            let jetees = Set(memes.prefix(memes.count - Self.versionsMax).map(\.id))
            versions.removeAll { jetees.contains($0.id) }
        }
        if ecrire { enregistrerVersions() }
    }

    /// Un éditeur va remplacer l'élément, ou le rendre tel qu'à l'ouverture. `vu` : sa date quand l'éditeur l'a lu ou écrit.
    /// Plus récent, c'est la version d'un autre appareil ou d'un collègue, reçue pendant qu'on écrivait : elle est gardée
    /// dans « Versions » avant de céder (A2096) — elle disparaissait sans un mot. Rend vrai s'il y en avait une.
    @discardableResult
    func garderCeQuiEstArrive(_ id: String, depuis vu: Double, ecrit: Element) -> Bool {
        guard let e = arrivee(id, depuis: vu, ecrit: ecrit) else { return false }
        garder(e)
        return true
    }
    /// La version d'un autre, en place sous l'éditeur ; nil si c'est la nôtre. Une autre DATE ne suffit pas (A2152) : le
    /// serveur redate notre propre texte (`clamp_updated_at`, une source remise), et la synchro nous le rend.
    func arrivee(_ id: String, depuis vu: Double, ecrit: Element) -> Element? {
        guard let e = element(id), e.commun.modifieLe != vu else { return nil }
        var n = ecrit
        switch (n, e) {
        case (.aide(var a), .aide(let l)): Self.porterImages(&a.commun, de: l.commun); a.resoudreImages(); n = .aide(a)
        case (.protocole(var p), .protocole(let l)): Self.porterImages(&p.commun, de: l.commun); n = .protocole(p)
        default: break
        }
        return Self.corps(n) == Self.corps(e) ? nil : e
    }

    /// Restaurer une version : l'état actuel est gardé à son tour (« avant restauration »), la version repasse par la
    /// migration (règle 5) et devient l'aide. Rend l'aide restaurée.
    @discardableResult
    public func restaurer(version v: Version) -> Aide? {
        guard var d = v.donnees.objet else { return nil }
        d["id"] = .string(v.aide)
        if let cur = aide(v.aide) { garderVersion(cur, origine: .restauration) }
        var a = Migration.aide(.object(d))
        a.commun.modifieLe = Self.maintenant
        enregistrer(a)
        return a
    }
    /// Restaurer une version d'un protocole (A1005), comme celle d'une aide : l'état actuel gardé « avant restauration »,
    /// la version repassée par `migrateProtocol` (règle 5).
    @discardableResult
    public func restaurerProtocole(version v: Version) -> Protocole? {
        guard var d = v.donnees.objet else { return nil }
        d["id"] = .string(v.aide)
        if let cur = protocole(v.aide) { garderVersion(cur, origine: .restauration) }
        var p = Migration.protocole(.object(d))
        p.commun.modifieLe = Self.maintenant
        enregistrer(p)
        return protocole(p.id) ?? p
    }

    /// Une aide se duplique quand on écrit dans son espace, ou qu'elle ne porte aucun document : un PDF appartient à un
    /// seul espace (A689), sa copie dans Perso pointerait vers un fichier d'une autre bibliothèque (relecture du lot 3).
    public func peutDupliquer(_ id: String) -> Bool {
        guard let a = aide(id) else { return false }
        return ecritDans(a.commun.bibliotheque) || a.commun.documents.isEmpty
    }
    /// « Dupliquer » (`dupToPerso`) : une copie sous un identifiant neuf, titrée « (copie) », en brouillon, dans Perso
    /// quand on n'est pas éditeur de sa bibliothèque — sans compte, la bibliothèque est gardée. Rend la copie.
    @discardableResult
    public func dupliquer(_ id: String) -> Aide? {
        guard !aidesFermees, let src = aide(id), peutDupliquer(id) else { return nil }
        guard var o = src.json.objet else { return nil }
        o["id"] = .string(Identifiant.nouveau("f"))
        o["title"] = .string(src.commun.titre + " (copie)")
        o["status"] = .string(Statut.brouillon.rawValue)
        o["order"] = .number(Self.maintenant)
        o["updatedAt"] = .number(Self.maintenant)
        o["deletedAt"] = .null
        if !ecritDans(src.commun.bibliotheque) { o["library"] = .null; o["category"] = .string("") }   // `dupToPerso`
        var a = Migration.aide(.object(o))
        if a.commun.bibliotheque != src.commun.bibliotheque { let la = Set(a.commun.documents.map(\.id)); a.suivreDocuments([]) { !la.contains($0) } }
        enregistrer(a)
        return a
    }

    /// Un protocole a-t-il des fichiers (PDF, vidéos) qui ne peuvent pas changer d'espace par une simple copie ?
    public func peutDupliquerProtocole(_ id: String) -> Bool {
        guard let p = protocole(id) else { return false }
        return ecritDans(p.commun.bibliotheque) || (p.commun.documents.isEmpty && p.videos.isEmpty)
    }
    /// Dupliquer un protocole (audit U16, `dupToPerso`) : la copie en brouillon, dans le même espace quand on y écrit,
    /// sinon dans Perso. Un fichier appartient à un seul espace (A689) : un protocole d'une bibliothèque en lecture seule
    /// qui porte des PDF ou des vidéos n'est pas copié (rien, plutôt qu'une copie aux liens morts).
    @discardableResult
    public func dupliquerProtocole(_ id: String) -> Protocole? {
        guard !protocolesFermes, let src = protocole(id), peutDupliquerProtocole(id), var o = src.json.objet else { return nil }
        o["id"] = .string(Identifiant.nouveau("p"))
        o["title"] = .string(src.commun.titre + " (copie)")
        o["status"] = .string(Statut.brouillon.rawValue)
        o["order"] = .number(Self.maintenant)
        o["updatedAt"] = .number(Self.maintenant)
        o["deletedAt"] = .null
        if !ecritDans(src.commun.bibliotheque) { o["library"] = .null; o["category"] = .string("") }
        var p = Migration.protocole(.object(o))
        if p.commun.bibliotheque != src.commun.bibliotheque { let la = Set(p.commun.documents.map(\.id)); p.suivreDocuments([]) { !la.contains($0) } }
        enregistrer(p)
        return protocole(p.id) ?? p
    }

    private func enregistrerVersions() {
        ecrire(.array(versions.map { v in
            var o: [String: JSON] = ["bid": .string(v.id), "ficheId": .string(v.aide), "at": .number(v.date), "data": v.donnees]
            if let s = v.origine { o["src"] = .string(s.rawValue) }
            return .object(o)
        }), "versions.json")
    }

    private func chargerVersions() {
        versions = (lire("versions.json")?.tableau ?? []).compactMap { x in
            guard let id = x["bid"].chaine, let f = x["ficheId"].chaine, GardeFous.idSur(f), x["data"].objet != nil else { return nil }
            return Version(id: id, aide: f, date: x["at"].nombre ?? 0, origine: x["src"].chaine.flatMap(Version.Origine.init), donnees: x["data"])
        }
    }

    // MARK: - Écriture commune

    private func modifierCommun(_ ids: Set<String>, _ geste: (inout Commun) -> Void) {
        // La date ne recule jamais : une copie reçue d'un appareil en avance doit perdre contre ce geste (LWW, A2013).
        let t = Self.maintenant
        var ta = false, tp = false
        // Filet : un geste local ne change jamais un élément d'une bibliothèque en lecture seule (la synchro n'y passe pas).
        for i in aides.indices where ids.contains(aides[i].id) && ecritDans(aides[i].commun.bibliotheque) { geste(&aides[i].commun); aides[i].commun.modifieLe = max(t, aides[i].commun.modifieLe + 1); ta = true }
        for i in protocoles.indices where ids.contains(protocoles[i].id) && ecritDans(protocoles[i].commun.bibliotheque) { geste(&protocoles[i].commun); protocoles[i].commun.modifieLe = max(t, protocoles[i].commun.modifieLe + 1); tp = true }
        if ta { enregistrerAides() }
        if tp { enregistrerProtocoles() }
    }

    // MARK: - Disque

    private func fichier(_ nom: String) -> URL { dossier.appendingPathComponent(nom) }

    /// Ce que le disque a rendu pour un fichier : absent (premier lancement), bloqué (pas lisible maintenant), illisible, ou lu.
    private enum Lecture { case absent, bloque, illisible, lu(JSON) }

    /// Le contenu d'un fichier ; illisible, il est mis de côté avant d'être réécrit par l'état vide.
    private func lire(_ nom: String) -> JSON? {
        switch lecture(nom) {
        case .lu(let j): return j
        case .illisible: mettreDeCote(nom); return nil
        case .absent, .bloque: return nil
        }
    }

    /// Les octets d'un fichier. Tant que les données protégées ne sont pas lisibles, tout est « bloqué », même un
    /// fichier absent : rien ne se décide (ni exemples, ni réglages par défaut écrits) avant d'avoir pu regarder.
    private func octets(_ nom: String) -> LectureDisque {
        let u = fichier(nom)
        guard disque.disponible else { bloques.insert(nom); return .bloque }
        guard disque.existe(u) else {
            if bloques.contains(nom) { bloques.remove(nom) }   // on a pu regarder : resté « bloqué », il ne se serait plus jamais écrit
            return .absent
        }
        guard let d = try? disque.lire(u) else { bloques.insert(nom); return .bloque }
        if bloques.contains(nom) { bloques.remove(nom) }   // une lecture ordinaire ne réveille pas les vues
        return .lu(d)
    }

    private func lecture(_ nom: String) -> Lecture {
        switch octets(nom) {
        case .absent: return .absent
        case .bloque, .illisible: return .bloque
        case .lu(let d):
            guard let j = JSON.lire(d) else { return .illisible }
            guard MagasinImages.fichiers.contains(nom) else { return .lu(j) }
            guard let r = try? magasin.rentrer(j) else { bloques.insert(nom); return .bloque }
            return .lu(r)
        }
    }

    /// Écrit un fichier, sauf s'il n'a pas été relu (`bloques`) ; un échec retient le dernier état (`relire` le rejoue).
    @discardableResult
    private func ecrireOctets(_ d: Data, _ nom: String) -> Bool {
        guard !bloques.contains(nom) else { return false }
        guard disque.disponible, (try? disque.ecrire(d, fichier(nom))) != nil else {
            enAttente[nom] = d
            ecrituresRetenues.insert(nom)
            if !alerteDite { alerteDite = true; alerteEcriture = Self.motEcritureRetenue }
            return false
        }
        if enAttente.removeValue(forKey: nom) != nil {
            ecrituresRetenues.remove(nom)
            if enAttente.isEmpty { alerteDite = false; alerteEcriture = nil }
        }
        return true
    }

    /// L'alerte a été montrée : elle se tait jusqu'à ce que tout soit écrit, puis pourra se redire.
    public func alerteVue() { alerteEcriture = nil }

    /// Au déverrouillage et au retour au premier plan : relit ce qui était bloqué, puis rejoue les écritures retenues.
    /// Ce qui a été fait pendant le blocage n'est pas perdu : les sessions et l'historique en mémoire sont fusionnés
    /// avec ceux relus (la mémoire gagne pour une même aide) ; ailleurs, ce qui a été créé s'ajoute à ce que le disque gardait.
    public func relire() {
        guard disque.disponible else { return }
        disque.proteger(dossier)
        let avant = bloques
        if !avant.isEmpty {
            let sessionsMem = sessions, historiqueMem = historique
            let aidesMem = aides, protocolesMem = protocoles, categoriesMem = categories, suiviMem = suivi, notesMem = notes
            let ebauchesMem = ebauches, gardesMem = brouillons.gardes, ateliersMem = ateliers, collectionsMem = collections, epinglesMem = epingles
            for nom in Self.ordreChargement where avant.contains(nom) { chargerFichier(nom) }
            // Bloqué au lancement, un fichier n'avait en mémoire que ce qui s'y est ajouté depuis : cela S'AJOUTE à ce que le
            // disque gardait, jamais par-dessus (la copie du disque gagne pour un même identifiant).
            func relu(_ nom: String) -> Bool { avant.contains(nom) && !bloques.contains(nom) }
            func ajoutes<T: Identifiable>(_ mem: [T], a disque: [T]) -> [T] {
                let la = Set(disque.map(\.id))
                return disque + mem.filter { !la.contains($0.id) }
            }
            if relu("categories.json"), !categoriesMem.isEmpty { categories = ajoutes(categoriesMem, a: categories); enregistrerCategories() }
            if relu("aides.json"), !aidesMem.isEmpty { aides = ajoutes(aidesMem, a: aides); enregistrerAides() }
            if relu("protocoles.json"), !protocolesMem.isEmpty { protocoles = ajoutes(protocolesMem, a: protocoles); enregistrerProtocoles() }
            if relu("suivi.json"), !suiviMem.isEmpty { suivi = ajoutes(suiviMem, a: suivi); enregistrerSuivi() }
            if relu("notes.json"), !notesMem.isEmpty {
                // Une note est un seul texte par aide : écrite des deux côtés, les deux textes se suivent.
                for (id, n) in notesMem {
                    guard let d = notes[id], !d.texte.isEmpty, d.texte != n.texte else { notes[id] = n; continue }
                    if !n.texte.isEmpty { notes[id] = NotePerso(texte: String((d.texte + "\n\n" + n.texte).prefix(10_000)), a: max(d.a, n.a) + 1, sale: true) }
                }
                enregistrerNotes()
            }
            if relu("ebauches.json"), !ebauchesMem.isEmpty { ebauches.merge(ebauchesMem) { d, _ in d }; enregistrerEbauches() }
            if relu("brouillons.json"), !gardesMem.isEmpty {
                let la = Set(brouillons.gardes.map(\.id))
                brouillons.gardes += gardesMem.filter { !la.contains($0.id) }
                enregistrerBrouillons()
            }
            if relu("ateliers.json"), !ateliersMem.isEmpty {
                // Un travail gardé à part sur le disque l'emporte sur une place notée pendant le blocage.
                ateliers.merge(ateliersMem) { d, m in d.aPart ? d : m }; enregistrerAteliers()
            }
            if relu("preferences.json"), !(collectionsMem.isEmpty && epinglesMem.isEmpty) {
                collections = Rangement.trier(ajoutes(collectionsMem, a: collections))
                epingles += epinglesMem.filter { !epingles.contains($0) }
                enregistrerPreferences()
            }
            if avant.contains("sessions.json") && !bloques.contains("sessions.json") && !sessionsMem.isEmpty {
                sessions.merge(sessionsMem) { _, m in m }
                enregistrerSessions()
            }
            if avant.contains("historique.json") && !bloques.contains("historique.json") && !historiqueMem.isEmpty {
                let lus = Set(historique.map(\.id))
                historique = historiqueMem.filter { !lus.contains($0.id) } + historique
                enregistrerHistorique()
            }
            rangerSessionsSansAide()
            if avant.contains("aides.json") && !bloques.contains("aides.json") { purgerCorbeille() }
        }
        for (nom, d) in enAttente.sorted(by: { $0.key < $1.key }) where enAttente[nom] != nil { ecrireOctets(d, nom) }
    }

    /// Les fichiers qu'on n'a pas pu relire au lancement, mis de côté sous un autre nom.
    /// Rien n'est jamais écrasé par-dessus : un fichier illisible (disque plein pendant une
    /// écriture, appareil verrouillé, version future) garde tout ce qu'il contenait.
    public private(set) var illisibles: [String] = []

    /// Met de côté un fichier illisible (`aides.illisible-<date>.json`) et le note.
    private func mettreDeCote(_ nom: String) {
        let f = DateFormatter(); f.dateFormat = "yyyyMMdd-HHmmss"; f.locale = Locale(identifier: "en_US_POSIX")
        let base = (nom as NSString).deletingPathExtension
        let dest = fichier("\(base).illisible-\(f.string(from: .now)).json")
        try? FileManager.default.copyItem(at: fichier(nom), to: dest)
        illisibles.append(nom)
    }

    @discardableResult private func ecrire(_ j: JSON, _ nom: String) -> Bool {
        guard !bloques.contains(nom) else { return false }
        return ecrireOctets((MagasinImages.fichiers.contains(nom) ? magasin.sortir(j) : j).ecrire(), nom)
    }

    /// Les catégories par défaut de la PWA (`defaultCats`), id déterministe `c-<slug>` (`detCatId`).
    static let categoriesParDefaut: [(String, String)] = [
        ("Anesthésie", "#226a71"), ("Cardiologie", "#95516c"), ("Pédiatrie", "#116b4c"),
        ("Réanimation", "#1f6f96"), ("Régulation", "#5156b6"), ("SMUR", "#905a39"),
        ("SSE", "#6f684a"), ("Urgences", "#7a2f6b")]

    static func slug(_ nom: String) -> String {
        let plie = nom.folding(options: [.diacriticInsensitive], locale: nil).lowercased()
        var r = "", tiret = false
        for c in plie.unicodeScalars {
            if ("a"..."z").contains(c) || ("0"..."9").contains(c) { r.unicodeScalars.append(c); tiret = false }
            else if !tiret && !r.isEmpty { r += "-"; tiret = true }
        }
        while r.hasSuffix("-") { r.removeLast() }
        return String(r.prefix(48))
    }

    /// Les deux exemples, « à relire », rangés comme dans la PWA.
    private func exemplesRanges() -> [Aide] {
        let rangement = [categorieParDefaut("Urgences"), categorieParDefaut("SMUR")]
        return Exemples.aInstaller().enumerated().map { i, a in
            var a = a
            a.commun.statut = .aRelire
            a.commun.categorie = rangement[min(i, rangement.count - 1)]
            return a
        }
    }

    /// « Ajouter les 2 exemples », depuis une bibliothèque vide (A2120) : les mêmes qu'au premier lancement, épinglés en tête.
    public func ajouterExemples() {
        let x = exemplesRanges()
        aides += x
        epingles = Array((x.map(\.id) + epingles).prefix(Rangement.epinglesMax))
        enregistrerAides(); enregistrerCategories(); enregistrerPreferences()
    }

    /// « Partir de zéro » (A2120) : les exemples posés au premier lancement s'en vont, sans corbeille. Jamais un exemple que
    /// l'utilisateur a modifié, ni une aide à lui.
    public func retirerExemples() {
        let part = Set(aides.filter { $0.commun.bibliotheque == nil && Exemples.intact($0.commun) && sessions[$0.id] == nil }.map(\.id))
        guard !part.isEmpty else { return }
        aides.removeAll { part.contains($0.id) }
        epingles.removeAll { part.contains($0) }
        enregistrerAides(); enregistrerPreferences()
    }

    /// La catégorie de ce nom, créée avec sa couleur par défaut si elle manque.
    private func categorieParDefaut(_ nom: String) -> String {
        if let c = categories.first(where: { Texte.compare($0.nom, nom) == .orderedSame }) { return c.id }
        let couleur = Self.categoriesParDefaut.first { $0.0 == nom }?.1 ?? Self.palette[0]
        let c = Categorie(id: "c-" + Self.slug(nom), nom: nom, couleur: couleur)
        categories.append(c)
        return c.id
    }

    /// L'ordre du chargement : les catégories avant les aides (premier lancement), les aides avant les sessions.
    static let ordreChargement = ["categories.json", "aides.json", "protocoles.json", "preferences.json", "suivi.json",
                                  "ebauches.json", "notes.json", "synchro.json", "brouillons.json", "ateliers.json", "reprendre.json", "apprendre.json",
                                  "veille.json", "veille-equipe.json", "ia.json", "ecritures.json",
                                  "sessions.json", "historique.json", "versions.json"]

    private func charger() {
        for nom in Self.ordreChargement { chargerFichier(nom) }
        // App tuée au milieu d'un « Terminer » ou d'un « Rouvrir » : la même session dans les deux fichiers. Elle est vive.
        let vives = Set(sessions.values.map(\.id))
        historique.removeAll { vives.contains($0.id) }
        rangerSessionsSansAide()
    }

    /// Une session dont l'aide a disparu ne peut plus se conduire, mais ce qui a été fait reste : elle se termine à son
    /// dernier geste et rejoint l'historique. Jamais tant que les aides ou l'historique n'ont pas pu être relus.
    private func rangerSessionsSansAide() {
        guard !bloques.contains("aides.json"), !bloques.contains("sessions.json"), !bloques.contains("historique.json") else { return }
        for (id, s) in sessions where aide(id) == nil { terminerSiEnCours(id, t: max(s.enregistreeLe, s.debut)) }
    }

    private func chargerFichier(_ nom: String) {
        switch nom {
        case "categories.json":
            switch lecture(nom) {
            case .lu(let j): categories = Migration.categories(j)
            case .illisible: mettreDeCote(nom)
            case .absent, .bloque: break
            }
        case "aides.json":
            switch lecture(nom) {
            case .lu(let j):
                aides = (j.tableau ?? []).map(Migration.aide)
            case .illisible:
                // Jamais d'exemples par-dessus : le fichier est gardé tel quel, et l'app le dit.
                mettreDeCote(nom)
            case .bloque: break
            case .absent:
                // Premier lancement : les deux exemples, épinglés (A911), « à relire » et rangés
                // comme dans la PWA (`addSeedFichesOnce` : Anaphylaxie → Urgences, ACR → SMUR).
                if categories.isEmpty && illisibles.isEmpty && !bloques.contains("categories.json") {
                    for (n, c) in Self.categoriesParDefaut { categories.append(Categorie(id: "c-" + Self.slug(n), nom: n, couleur: c)) }
                }
                premierLancement = true
                aides = exemplesRanges()
                enregistrerAides()
                enregistrerCategories()
                epingles = aides.map(\.id)
            }
        case "protocoles.json":
            switch lecture(nom) {
            case .lu(let j): protocoles = (j.tableau ?? []).map(Migration.protocole)
            case .illisible: mettreDeCote(nom)
            case .absent, .bloque: break
            }
        case "preferences.json":
            switch lecture(nom) {
            case .lu(let p):
                epingles = Rangement.epingles(p["pins"])
                collections = Rangement.collections(p["colls"])
                usages = Rangement.usages(p["usage"])
                joursCorbeille = Corbeille.jours(p["trashDays"].nombre.map { GardeFous.entierSur($0) })
                tri = Tri(rawValue: p["sort"].chaine ?? "") ?? .alphabetique   // en dernier : le poser réécrit le fichier
            case .bloque: break
            case .absent: enregistrerPreferences(range: false)
            case .illisible: mettreDeCote(nom)
            }
        case "suivi.json": if let j = lire(nom) { suivi = Suivi.lire(j) }
        case "ebauches.json": if let j = lire(nom) { ebauches = Self.ebauchesLues(j) }
        case "notes.json": if let j = lire(nom) { notes = NotePerso.lire(j) }
        case "synchro.json": if let j = lire(nom) { envoi = EtatEnvoi.lu(j) }
        case "brouillons.json": if let j = lire(nom) { brouillons = EtatBrouillons.lu(j) }
        case "ateliers.json": if let j = lire(nom) { ateliers = Atelier.lire(j) }
        case "reprendre.json": if let j = lire(nom) { reprendre = EtatReprendre.lu(j, maintenant: Date.now.timeIntervalSince1970 * 1000) }
        case "apprendre.json": if let j = lire(nom) { apprendre = EtatApprendre.lu(j) }
        case "veille.json": if let j = lire(nom) { veille = EtatVeille.lu(j) }
        case "ia.json": if let j = lire(nom) { ia = EtatIA.lu(j) }
        case "ecritures.json": if let j = lire(nom) { (ecritures, fileEcritures) = FileEcritures.lue(j) }
        case "veille-equipe.json": if let j = lire(nom) { equipeVeille = EquipeVeille.lu(j) }
        case "sessions.json":
            if case .lu(let d) = octets(nom) {
                if let s = try? JSONDecoder().decode([String: Session].self, from: d) {
                    sessions = s   // celles dont l'aide n'est plus là partent à l'historique (`rangerSessionsSansAide`)
                } else { mettreDeCote(nom) }
            }
        case "historique.json":
            if case .lu(let d) = octets(nom) {
                if let h = try? JSONDecoder().decode([Session].self, from: d) { historique = h } else { mettreDeCote(nom) }
            }
        case "versions.json": chargerVersions()
        default: break
        }
    }

    private func enregistrerAides() { ecrire(.array(aides.map(\.json)), "aides.json") }
    private func enregistrerProtocoles() { ecrire(.array(protocoles.map(\.json)), "protocoles.json") }
    private func enregistrerCategories() { ecrire(.array(categories.map(\.json)), "categories.json"); rangementTouche() }

    /// `trashDaysFetch` (A1170) : la durée de la corbeille réglée dans Administration › Règles, lue du serveur.
    public func poserJoursCorbeille(_ n: Double) {
        let j = Corbeille.jours(n.isFinite ? GardeFous.entierSur(n.rounded()) : nil)
        guard j != joursCorbeille else { return }
        joursCorbeille = j
        enregistrerPreferences(range: false)
    }

    /// `range` : faux pour ce qui n'est pas du rangement (une aide ouverte, le tri). Un rangement modifié hors ligne à 10 h et
    /// pas encore parti garde alors cette heure : redaté à chaque ouverture, il battait celui fait ailleurs à 11 h (A2084).
    private func enregistrerPreferences(range: Bool = true) {
        if range { rangementTouche() }
        ecrire(["pins": .array(epingles.map(JSON.string)), "colls": Rangement.json(collections),
                "usage": Rangement.json(usages), "sort": .string(tri.rawValue),
                "trashDays": .number(Double(joursCorbeille))], "preferences.json")
    }

    private func enregistrerEnvoi() {
        guard envoi != envoiEcrit else { return }
        envoiEcrit = ecrire(envoi.json, "synchro.json") ? envoi : nil
    }
    /// Une grosse réception coupée en route, gardée : relancée sans réseau, l'app ne disait plus qu'il manquait 176 images (A2131).
    public func noterCoupure(_ quoi: String?, reste: Int = 0) {
        guard envoi.coupureQuoi != (quoi ?? "") || envoi.coupureReste != reste else { return }
        envoi.coupureQuoi = quoi ?? ""; envoi.coupureReste = reste; enregistrerEnvoi()
    }
    func enregistrerEnvoiRangement() { enregistrerEnvoi() }
    func enregistrerEnvoiHistorique() { enregistrerEnvoi() }
    func enregistrerBrouillons() { ecrire(brouillons.json, "brouillons.json") }
    func enregistrerAteliers() { ecrire(Atelier.json(ateliers), "ateliers.json") }

    /// `voyage` : faux pour la séance en cours, qui reste ici.
    func enregistrerApprendre(voyage: Bool = true) { ecrire(apprendre.json, "apprendre.json"); if voyage { etatSali("appr") } }
    func enregistrerIA() { ecrire(ia.json, "ia.json") }
    func enregistrerEcritures() { ecrire(fileEcritures.json(ecritures), "ecritures.json") }
    func enregistrerVeille() { ecrire(veille.json, "veille.json") }
    func enregistrerEquipeVeille() { ecrire(equipeVeille.json, "veille-equipe.json") }
    private func enregistrerReprendre() { ecrire(reprendre.json, "reprendre.json") }

    private func enregistrerNotes() { ecrire(NotePerso.json(notes), "notes.json") }

    private func enregistrerSuivi() { ecrire(.array(suivi.map(\.json)), "suivi.json") }

    // MARK: - Textes commencés (A1545)

    /// Une tâche ou une note commencée (`ac-eb`) : gardée à chaque frappe, sur l'appareil seulement, jusqu'à « Ajouter » ou
    /// « Annuler » — le seul geste qui jette. La clé dit l'endroit : `s:<id>` pour un élément modifié, `s:<ent>.task` pour
    /// une tâche neuve.
    public struct Ebauche: Sendable, Equatable {
        public var tache: ElementSuivi
        public var a: Double      // ms, la dernière frappe
        public var debut: Double  // ms, la première
    }
    public private(set) var ebauches: [String: Ebauche] = [:]
    public static let ebauchesMax = 20

    public func ebauche(_ cle: String) -> Ebauche? { ebauches[cle] }

    public func garderEbauche(_ cle: String, _ t: ElementSuivi, maintenant: Double = Date.now.timeIntervalSince1970 * 1000) {
        guard !cle.isEmpty, cle.count <= 200 else { return }
        ebauches[cle] = Ebauche(tache: t, a: maintenant, debut: ebauches[cle]?.debut ?? maintenant)
        if ebauches.count > Self.ebauchesMax {
            for k in ebauches.sorted(by: { $0.value.a > $1.value.a }).dropFirst(Self.ebauchesMax).map(\.key) { ebauches[k] = nil }
        }
        enregistrerEbauches()
    }

    public func oterEbauche(_ cle: String) {
        guard ebauches[cle] != nil else { return }
        ebauches[cle] = nil; enregistrerEbauches()
    }

    /// Un texte commencé hors du Suivi (la réponse dans le fil d'une note, A1545) : au même endroit, sous sa clé `a:<id>`.
    public func texteCommence(_ cle: String) -> String? { ebauches[cle]?.tache.corps }
    public func garderTexte(_ cle: String, _ texte: String?, ent: String) {
        guard let texte else { oterEbauche(cle); return }
        guard ebauches[cle]?.tache.corps != texte, GardeFous.idSur(ent) else { return }
        garderEbauche(cle, ElementSuivi(ent: ent, corps: texte))
    }

    private func enregistrerEbauches() {
        ecrire(.array(ebauches.map { k, e in ["cle": .string(k), "at": .number(e.a), "t0": .number(e.debut), "t": e.tache.json] }), "ebauches.json")
    }

    /// `ebSan` : jeu fermé, bornes ; une entrée illisible est ignorée.
    static func ebauchesLues(_ j: JSON) -> [String: Ebauche] {
        var out: [String: Ebauche] = [:]
        for x in (j.tableau ?? []) {
            guard let k = x["cle"].chaine, k.count <= 200, let t = ElementSuivi(json: x["t"]), let a = x["at"].nombre, a.isFinite, a > 0 else { continue }
            let d = x["t0"].nombre.flatMap { $0.isFinite && $0 > 0 ? $0 : nil } ?? a
            out[k] = Ebauche(tache: t, a: a, debut: d)
        }
        if out.count > ebauchesMax {
            for k in out.sorted(by: { $0.value.a > $1.value.a }).dropFirst(ebauchesMax).map(\.key) { out[k] = nil }
        }
        return out
    }

    func enregistrerHistorique() {
        guard let d = try? JSONEncoder().encode(historique) else { return }
        ecrireOctets(d, "historique.json")
    }

    private func enregistrerSessions() {
        guard let d = try? JSONEncoder().encode(sessions) else { return }
        ecrireOctets(d, "sessions.json")
    }
}

/// « Essayer » (A390, A520, A2006) : le brouillon de l'éditeur déroulé comme une session, sans RIEN écrire dans la
/// bibliothèque de l'utilisateur. La PWA tient un runtime à part et ne persiste rien ; ici, une bibliothèque JETABLE,
/// dans un dossier temporaire, qui ne porte que la copie du brouillon (et les catégories, pour que la ligne
/// d'information dise la bonne). Sa session, ses minuteurs, son « Terminer » vivent et meurent avec elle : l'historique,
/// l'accès direct et les usages de l'utilisateur ne voient jamais l'essai.
extension Bibliotheque {
    public static func essai(_ aide: Aide, categories: [Categorie]) -> Bibliotheque {
        let d = FileManager.default.temporaryDirectory.appendingPathComponent("essai-" + UUID().uuidString, isDirectory: true)
        let b = Bibliotheque(dossier: d)
        // Le premier lancement d'un dossier vide pose les exemples : l'essai les remplace par le seul brouillon.
        b.aides = [aide]
        b.categories = categories
        b.epingles = []
        b.estEssai = true
        return b
    }

    /// L'essai fermé : son dossier part. Sans effet sur une vraie bibliothèque (garde par le nom et l'emplacement).
    public func effacerEssai() {
        guard estEssai, dossier.lastPathComponent.hasPrefix("essai-"),
              dossier.deletingLastPathComponent().standardizedFileURL == FileManager.default.temporaryDirectory.standardizedFileURL
        else { return }
        try? FileManager.default.removeItem(at: dossier)
    }
}

/// Ce que l'app écrit au dossier temporaire et n'a pas pu effacer (elle s'est arrêtée avant) : la session d'un AUTRE suivie
/// en invité, un essai, une copie partagée, un compte rendu en PDF, une vidéo. Le système vide ce dossier quand il veut ;
/// l'app le fait à chaque lancement. Le reste du dossier n'est jamais touché.
public enum Temporaires {
    /// Sur le Mac, ce dossier est celui de TOUTES les apps : un nom n'est à nous que s'il a exactement notre forme.
    static func aNous(_ nom: String) -> Bool {
        for p in ["essai-", "invite-", "copie-"] where nom.hasPrefix(p) { return UUID(uuidString: String(nom.dropFirst(p.count))) != nil }
        return nom.wholeMatch(of: /(compte-rendu|exercice)-\d{4}-\d\d-\d\d\.pdf/) != nil || nom.wholeMatch(of: /video-[A-Za-z0-9_-]+\.(mp4|mov|webm)/) != nil
    }
    /// Relevé AVANT que l'app n'écrive : `effacer` peut alors se faire en fond sans toucher à ce qui vient d'être créé.
    public static func restes(dans tmp: URL = FileManager.default.temporaryDirectory) -> [URL] {
        ((try? FileManager.default.contentsOfDirectory(at: tmp, includingPropertiesForKeys: nil)) ?? []).filter { aNous($0.lastPathComponent) }
    }
    public static func effacer(_ l: [URL]) { for u in l { try? FileManager.default.removeItem(at: u) } }
}

// MARK: - Import (lot natif 7, A2007)

/// Où va une aide importée (A159 réduit à l'appareil : l'app native n'a que « Perso » jusqu'au lot 8).
public enum DestinationImport: Hashable, Sendable {
    /// La catégorie du fichier, retrouvée par son NOM dans cette bibliothèque, créée à défaut (`IMP_KEEP`, J199).
    case garder
    case categorie(String)
    case aucune
}

/// Une rangée de l'atelier : l'élément tel qu'il sera écrit (migré une fois, ici — J194). `cle` : « f:i » ou « p:i »,
/// comme la PWA (`sel`).
public struct RangeeImport: Identifiable, Sendable {
    public let cle: String
    public let element: Element
    /// Même identifiant qu'un élément de l'appareil — n'a de sens que pour un fichier du même espace (A709).
    public let doublon: Bool
    /// Le nom de la catégorie du fichier, s'il en a une.
    public let categorieFichier: String?
    /// Un texte du fichier est trop long : la fin n'entrera pas (A754 ; la PWA ne le dit pas d'une étape).
    public var coupe = false
    public var id: String { cle }
}

public struct RapportImport: Sendable, Equatable {
    public var ajoutees: [String] = []
    public var aides = 0, protocoles = 0
    public var remplacees = 0
    /// Références écartées : binaire absent du fichier, illisible ou trop lourd (A660).
    public var documentsEcartes = 0
    public var videosEcartees = 0

    /// Le compte rendu de l'import, en une phrase (A660 : ce qui n'est pas entré se dit).
    public var phrase: String {
        func nb(_ n: Int, _ m: String) -> String { "\(n) \(m)\(n > 1 ? "s" : "")" }
        let quoi = [aides > 0 ? nb(aides, "aide") : nil, protocoles > 0 ? nb(protocoles, "protocole") : nil].compactMap { $0 }
        var p = quoi.isEmpty ? "Rien n’a été importé" : quoi.joined(separator: " et ") + (aides + protocoles > 1 ? " importés" : (aides == 1 ? " importée" : " importé"))
        if remplacees > 0 { p += remplacees == 1 ? ", dont 1 remplacé" : ", dont \(remplacees) remplacés" }
        if documentsEcartes > 0 { p += " · △ \(nb(documentsEcartes, "document")) PDF absent\(documentsEcartes > 1 ? "s" : "") du fichier, non importé\(documentsEcartes > 1 ? "s" : "")" }
        if videosEcartees > 0 { p += " · △ \(nb(videosEcartees, "vidéo")) non importée\(videosEcartees > 1 ? "s" : "")" }
        return p + "."
    }
}

extension Bibliotheque {
    public static let maxPDF = 15 * 1024 * 1024
    static func estPDF(_ d: Data) -> Bool { d.count >= 5 && d.prefix(5) == Data("%PDF-".utf8) }

    public static let maxVideo = 30 * 1024 * 1024

    /// Les rangées de l'atelier, dans l'ordre du fichier : les aides, puis les protocoles.
    public func rangeesImport(_ lot: Echange.Lot) -> [RangeeImport] {
        let cats = Migration.categories(.array(lot.categories))
        func nom(_ c: Commun) -> String? { cats.first { $0.id == c.categorie }?.nom }
        let idsA = Set(aides.map(\.id)), idsP = Set(protocoles.map(\.id))
        var vusA = Set<String>(), vusP = Set<String>()
        // A1008 : le même élément deux fois dans le fichier compte aussi comme doublon (`heurts`).
        let ra = lot.fiches.enumerated().map { i, x -> RangeeImport in
            let a = Migration.aide(x)
            return RangeeImport(cle: "f:\(i)", element: .aide(a), doublon: lot.memeEspace && (idsA.contains(a.id) || !vusA.insert(a.id).inserted), categorieFichier: nom(a.commun), coupe: Migration.coupera(x))
        }
        let rp = lot.protocoles.enumerated().map { i, x -> RangeeImport in
            let p = Migration.protocole(x)
            return RangeeImport(cle: "p:\(i)", element: .protocole(p), doublon: lot.memeEspace && (idsP.contains(p.id) || !vusP.insert(p.id).inserted), categorieFichier: nom(p.commun), coupe: Migration.coupera(x))
        }
        return ra + rp
    }

    /// `_importLots` : les rangées gardées, chacune à sa destination ; « Remplacer » (doublons) ou « Garder les deux » ;
    /// « Remplacer tout » met d'abord les éléments de l'appareil à la corbeille (A1170 : ils s'y reprennent). L'état entrant
    /// est préservé (A129) ; un fichier n'apporte jamais une suppression (A669). A2051 : `remplacer` dit rangée par rangée
    /// ce qui remplace (sinon `remplacerDoublons` pour toutes) ; ce qui est remplacé reste dans sa bibliothèque et laisse
    /// une version ; le reste entre dans `espace` (nil : la vôtre).
    public func importer(_ lot: Echange.Lot, garder: Set<String>, destinations: [String: DestinationImport] = [:],
                         remplacerDoublons: Bool = false, remplacerTout: Bool = false,
                         remplacer: Set<String>? = nil, espace: String? = nil) -> RapportImport {
        let espace = ecritDans(espace) ? espace : nil
        func remplace(_ cle: String, _ dansBib: String?) -> Bool {
            lot.memeEspace && (remplacer?.contains(cle) ?? remplacerDoublons) && ecritDans(dansBib)
        }
        var r = RapportImport()
        guard !garder.isEmpty else { return r }
        let avecProtos = garder.contains { $0.hasPrefix("p:") }
        if remplacerTout {
            // La bibliothèque de destination seule : jamais celles que d'autres partagent (A2051).
            supprimer(aides.filter { $0.commun.supprimeLe == nil && $0.commun.bibliotheque == espace }.map(\.id)
                      + (avecProtos ? protocoles.filter { $0.commun.supprimeLe == nil && $0.commun.bibliotheque == espace }.map(\.id) : []))
        }
        let catsFichier = Migration.categories(.array(lot.categories))
        var carte: [String: String] = [:]   // bibliothèque et id de catégorie du fichier → id ici
        func resoudre(_ id: String, _ bib: String?) -> String {
            let k = (bib ?? "") + "|" + id
            if let c = carte[k] { return c }
            guard let c = catsFichier.first(where: { $0.id == id }) else { carte[k] = ""; return "" }
            let s = Echange.slug(c.nom)
            if !s.isEmpty, let dej = categories.first(where: { Echange.slug($0.nom) == s && ($0.bibliotheque ?? "") == (bib ?? "") }) { carte[k] = dej.id; return dej.id }
            var nid = c.id
            if categories.contains(where: { $0.id == nid }) { nid = s.isEmpty ? Identifiant.nouveau("c") : "c-" + s }
            if categories.contains(where: { $0.id == nid }) { nid = Identifiant.nouveau("c") }
            categories.append(Categorie(id: nid, nom: c.nom, couleur: c.couleur, bibliotheque: bib))
            carte[k] = nid
            return nid
        }
        /// `sur` : l'élément remplacé, qui garde sa bibliothèque et son auteur.
        func poser(_ c: inout Commun, _ cle: String, sur: Commun?) {
            let bib = sur.map(\.bibliotheque) ?? espace
            c.supprimeLe = nil; c.bibliotheque = bib; c.proprietaire = sur?.proprietaire
            switch destinations[cle] ?? .garder {
            case .garder: c.categorie = c.categorie.isEmpty ? "" : resoudre(c.categorie, bib)
            case .categorie(let id): c.categorie = categories.contains { $0.id == id && ($0.bibliotheque ?? "") == (bib ?? "") } ? id : ""
            case .aucune: c.categorie = ""
            }
        }
        var remap: [String: Document?] = [:]   // A669 : un document cité deux fois entre une fois
        /// `importAtts` : d'un autre espace, seul ce dont le binaire est dans le fichier entre, sous un identifiant neuf ;
        /// du même espace, la référence reste et le binaire manquant est repris du fichier.
        func documents(_ c: inout Commun) -> [(String, String)] {
            var docs: [Document] = [], chg: [(String, String)] = []
            for d in c.documents {
                if lot.memeEspace {
                    if !documentPresent(d.id), let z = lot.documents[d.id], z.count <= Self.maxPDF, Self.estPDF(z) { ecrireDocument(d.id, z) }
                    docs.append(d)
                    continue
                }
                if let deja = remap[d.id] {
                    if let n = deja { docs.append(Document(id: n.id, nom: d.nom, taille: n.taille)); chg.append((d.id, n.id)) }
                    continue
                }
                var neuf: Document?
                if let z = lot.documents[d.id], z.count <= Self.maxPDF, Self.estPDF(z) {
                    let id = Identifiant.nouveau("a")
                    if ecrireDocument(id, z) { neuf = Document(id: id, nom: d.nom, taille: z.count) }
                }
                remap[d.id] = neuf
                if let neuf { docs.append(neuf); chg.append((d.id, neuf.id)) }
            }
            r.documentsEcartes += c.documents.count - docs.count
            c.documents = docs
            return chg
        }
        // A1557 : d'un autre espace, les ids neufs se décident d'abord ; ce que les éléments importés se citent entre eux
        // (« Voir aussi », complication qui ouvre une autre aide, protocole source) les suit. Un lien vers un élément
        // qui n'entre pas reste tel quel.
        var idsNeufs: [String: String] = [:], nid: [String: String] = [:]
        if !lot.memeEspace {
            for (cle, x, prefixe) in lot.fiches.enumerated().map({ ("f:\($0)", $1, "f") }) + lot.protocoles.enumerated().map({ ("p:\($0)", $1, "p") })
            where garder.contains(cle) {
                let n = Identifiant.nouveau(prefixe)
                nid[cle] = n
                if let id = GardeFous.reference(x["id"]), idsNeufs[id] == nil { idsNeufs[id] = n }
            }
        }
        func relier(_ c: inout Commun) {
            guard !idsNeufs.isEmpty else { return }
            var vus = Set([c.id])
            c.liens = c.liens.map { idsNeufs[$0] ?? $0 }.filter { vus.insert($0).inserted }
        }
        let t = Self.maintenant
        var existants = Set(aides.map(\.id))
        for (i, x) in lot.fiches.enumerated() where garder.contains("f:\(i)") {
            var a = Migration.aide(x)
            let sur = aides.first { $0.id == a.id }.flatMap { remplace("f:\(i)", $0.commun.bibliotheque) ? $0 : nil }
            // Importer est un geste d'ici (`persist`) : à la date du fichier, la synchro suivante déferait l'import.
            a.commun.modifieLe = max(t, (sur?.commun.modifieLe ?? 0) + 1)
            poser(&a.commun, "f:\(i)", sur: sur?.commun)
            let chg = documents(&a.commun)
            if !lot.memeEspace { a.suivreDocuments(chg) { _ in true } }   // pas venu : la source perd le lien (A669, A2152)
            if let sur, let j = aides.firstIndex(where: { $0.id == a.id }) {
                if sur.commun.supprimeLe == nil { garderVersion(id: sur.id, json: sur.json, origine: .edition, ecrire: false) }
                aides[j] = a; r.remplacees += 1
            } else {
                if existants.contains(a.id) || !lot.memeEspace { a.commun.id = nid["f:\(i)"] ?? Identifiant.nouveau("f") }
                relier(&a.commun)
                let siens = Set(a.blocs.map(\.id))
                for k in a.excursions.indices where !siens.contains(a.excursions[k].cible) {
                    a.excursions[k].cible = idsNeufs[a.excursions[k].cible] ?? a.excursions[k].cible
                }
                if let p = a.protocoleSource?.id, let n = idsNeufs[p] { a.protocoleSource?.id = n }
                a.modifierProvenances { if let n = $0.element.flatMap({ idsNeufs[$0] }) { $0.element = n } }
                if a.commun.ordre == 0 { a.commun.ordre = t }
                aides.append(a)
            }
            existants.insert(a.id)
            r.aides += 1
            if !r.ajoutees.contains(a.id) { r.ajoutees.append(a.id) }
        }
        var existantsP = Set(protocoles.map(\.id))
        for (i, x) in lot.protocoles.enumerated() where garder.contains("p:\(i)") {
            var p = Migration.protocole(x)
            let sur = protocoles.first { $0.id == p.id }.flatMap { remplace("p:\(i)", $0.commun.bibliotheque) ? $0 : nil }
            p.commun.modifieLe = max(t, (sur?.commun.modifieLe ?? 0) + 1)
            poser(&p.commun, "p:\(i)", sur: sur?.commun)
            let chg = documents(&p.commun)
            if !chg.isEmpty { p.texte = Echange.relier(p.texte, chg) }
            if !lot.memeEspace { p.suivreDocuments(chg) { _ in true } }
            videos(&p, lot)
            if let sur, let j = protocoles.firstIndex(where: { $0.id == p.id }) {
                if sur.commun.supprimeLe == nil { garderVersion(id: sur.id, json: sur.json, origine: .edition, ecrire: false) }
                protocoles[j] = p; r.remplacees += 1
            } else {
                if existantsP.contains(p.id) || !lot.memeEspace { p.commun.id = nid["p:\(i)"] ?? Identifiant.nouveau("p") }
                relier(&p.commun)
                p.modifierProvenances { if let n = $0.element.flatMap({ idsNeufs[$0] }) { $0.element = n } }
                if p.commun.ordre == 0 { p.commun.ordre = t }
                protocoles.append(p)
            }
            existantsP.insert(p.id)
            r.protocoles += 1
            if !r.ajoutees.contains(p.id) { r.ajoutees.append(p.id) }
        }
        r.videosEcartees = _videosEcartees; _videosEcartees = 0
        // A2108 : une seule fois, et avant ce qu'elles permettent de reprendre. Réécrites à chaque élément remplacé, elles
        // figeaient l'écran 1,2 s pour 169 éléments.
        if r.remplacees > 0 { enregistrerVersions() }
        enregistrerCategories()   // d'abord (A2084) : jamais un élément rangé dans une catégorie pas encore écrite
        enregistrerAides()
        if r.protocoles > 0 || (remplacerTout && avecProtos) { enregistrerProtocoles() }
        return r
    }

    /// `importVids` (A757) : du même espace, l'identifiant reste ; d'ailleurs, une vidéo n'entre qu'avec son binaire, sous
    /// un identifiant neuf. Ce qui n'entre pas laisse dans le texte une ligne qui le dit.
    private func videos(_ p: inout Protocole, _ lot: Echange.Lot) {
        guard !p.videos.isEmpty else { return }
        var gardees: [Video] = [], chg: [(String, String)] = [], hors: [String] = []
        for v in p.videos {
            let z = lot.videos[v.id]
            let mime = z.flatMap { $0.count <= Self.maxVideo ? Echange.natureVideo($0) : nil }
            guard let z, let mime else {
                if lot.memeEspace && (videoPresente(v.id) || (z == nil && lot.videos.isEmpty)) { gardees.append(v) } else { hors.append(v.id) }
                continue
            }
            let id = lot.memeEspace ? v.id : Identifiant.nouveau("v")
            guard ecrireVideo(id, z) else { hors.append(v.id); continue }
            var n = v; n.id = id; n.taille = z.count; n.mime = mime
            gardees.append(n)
            if id != v.id { chg.append((v.id, id)) }
        }
        p.videos = gardees
        p.texte = Echange.relier(p.texte, chg)
        for id in hors { p.texte = Echange.sansVideo(p.texte, id) }
        _videosEcartees += hors.count
    }

    // Les binaires des documents PDF, gardés sur l'appareil (`documents/<id>.pdf`) en attendant la visionneuse (lot 5).
    private var dossierDocuments: URL { dossier.appendingPathComponent("documents", isDirectory: true) }
    public func documentPresent(_ id: String) -> Bool {
        GardeFous.idSur(id) && FileManager.default.fileExists(atPath: dossierDocuments.appendingPathComponent(id + ".pdf").path)
    }
    /// Où est le fichier, pour le lire hors du fil principal (la vignette d'un PDF, A2141) ; `nil` s'il n'est pas là.
    public func adresseDocument(_ id: String) -> URL? {
        documentPresent(id) ? dossierDocuments.appendingPathComponent(id + ".pdf") : nil
    }
    public func document(_ id: String) -> Data? {
        guard GardeFous.idSur(id) else { return nil }
        return try? disque.lire(dossierDocuments.appendingPathComponent(id + ".pdf"))
    }
    // Les annotations d'un document (lot natif 6 bis, A2011) : à côté du fichier, jamais dedans (A1487) —
    // `annotations/<id>.json`, l'état de la PWA (`'ann:'+id`) : annotations, tombes, histoire, ce qui attend d'être envoyé.
    private var dossierAnnotations: URL { dossier.appendingPathComponent("annotations", isDirectory: true) }
    public func annotations(de id: String) -> EtatAnnotations {
        guard GardeFous.idSur(id) else { return EtatAnnotations() }
        // Un calque présent mais illisible n'est jamais remplacé par un calque vide : il reste bloqué jusqu'à une lecture réussie.
        guard case .lu(let d) = octets("annotations/\(id).json"), let j = JSON.lire(d) else { return EtatAnnotations() }
        return EtatAnnotations.lu(j)
    }
    /// Les documents qui ont un calque sur cet appareil.
    public var documentsAnnotes: [String] {
        ((try? FileManager.default.contentsOfDirectory(atPath: dossierAnnotations.path)) ?? [])
            .filter { $0.hasSuffix(".json") }.map { String($0.dropLast(5)) }.filter { GardeFous.idSur($0) && !GardeFous.cleInterdite($0) }.sorted()
    }
    public func calqueRecu(_ id: String) { calquesRecus[id, default: 0] &+= 1 }
    public func poserCurseurAnnotations(_ cu: String, libs: String) { envoi.annCurseur = cu; envoi.annLibs = libs; enregistrerEnvoi() }
    public func enregistrerAnnotations(_ st: EtatAnnotations, de id: String) {
        guard GardeFous.idSur(id) else { return }
        ecrireOctets(st.json.ecrire(), "annotations/\(id).json")
    }
    /// « Ma signature » (`ac-ann-sig`) : sur cet appareil seulement, jamais envoyée tant qu'elle n'est pas posée.
    public var signature: SignatureTracee? {
        // Par `Disque` comme tout le reste (A2052) ; une signature dont l'écriture attend se relit dans la file.
        get { (enAttente["signature.json"] ?? (try? disque.lire(fichier("signature.json")))).flatMap(JSON.lire).flatMap { SignatureTracee($0) } }
        set {
            if let v = newValue { ecrireOctets(v.json.ecrire(), "signature.json"); return }
            enAttente["signature.json"] = nil
            ecrituresRetenues.remove("signature.json")
            if enAttente.isEmpty { alerteDite = false; alerteEcriture = nil }
            try? FileManager.default.removeItem(at: fichier("signature.json"))
        }
    }
    private var dossierVideos: URL { dossier.appendingPathComponent("videos", isDirectory: true) }
    public func videoPresente(_ id: String) -> Bool {
        GardeFous.idSur(id) && FileManager.default.fileExists(atPath: dossierVideos.appendingPathComponent(id).path)
    }
    public func video(_ id: String) -> Data? {
        guard GardeFous.idSur(id) else { return nil }
        return try? disque.lire(dossierVideos.appendingPathComponent(id))
    }
    /// Le fichier que le lecteur du système ouvre : il exige une extension que la bibliothèque n'écrit pas. Un second nom
    /// pour les MÊMES octets, refait à chaque lecture : recopier la vidéo tenait le fil principal et sa taille en mémoire,
    /// et une copie interrompue restait, tronquée, pour toujours.
    public func videoALire(_ id: String, _ ext: String, dans tmp: URL = FileManager.default.temporaryDirectory) -> URL? {
        guard videoPresente(id) else { return nil }
        let u = tmp.appendingPathComponent("video-\(id).\(ext)"), fm = FileManager.default
        try? fm.removeItem(at: u)
        let source = dossierVideos.appendingPathComponent(id)
        if (try? fm.linkItem(at: source, to: u)) == nil, (try? fm.copyItem(at: source, to: u)) == nil { return nil }
        return u
    }
    @discardableResult
    func ecrireVideo(_ id: String, _ d: Data) -> Bool {
        guard GardeFous.idSur(id) else { return false }
        return (try? disque.ecrire(d, dossierVideos.appendingPathComponent(id))) != nil
    }

    @discardableResult
    func ecrireDocument(_ id: String, _ d: Data) -> Bool {
        guard GardeFous.idSur(id) else { return false }
        return (try? disque.ecrire(d, dossierDocuments.appendingPathComponent(id + ".pdf"))) != nil
    }

    /// L'export d'une sélection (ou de tout), décidé ici et écrit ailleurs (`ExportPret.ecrire`, `exportData`). « Sans les
    /// fichiers joints » l'allège (A751) ; avec, les PDF et les vidéos présents partent dans un .zip, les absents sont comptés.
    public func preparerExport(_ ids: [String]?, base: String, avecJoints: Bool, jour: String = Echange.jour()) -> ExportPret {
        let (la, lp) = elementsAExporter(ids)
        var x = ExportPret(json: Echange.exporter(la, protocoles: lp, categories: categories, toutes: ids == nil), nom: "")
        var vus = Set<String>()
        if avecJoints {
            for c in la.map(\.commun) + lp.map(\.commun) { for d in c.documents where vus.insert(d.id).inserted {
                if documentPresent(d.id) { x.documents[d.id] = dossierDocuments.appendingPathComponent(d.id + ".pdf") } else { x.manquants += 1 }
            } }
            for p in lp { for v in p.videos where vus.insert(v.id).inserted {
                if videoPresente(v.id) { x.videos[v.id] = (dossierVideos.appendingPathComponent(v.id), v.mime) } else { x.manquants += 1 }
            } }
            // A1559 : une image dont le fichier n'est pas encore reçu ne part pas ; une sauvegarde le dit.
            for c in la.map(\.commun) + lp.map(\.commun) { x.manquants += c.imagesEnAttente.count }
        } else {
            x.json = Echange.leger(x.json)
        }
        x.nom = base + "-" + jour + (x.zip ? ".zip" : ".json")
        return x
    }

    /// Les aides et les protocoles d'un export : les ids donnés, ou tout ce qui n'est pas à la corbeille.
    public func elementsAExporter(_ ids: [String]?) -> ([Aide], [Protocole]) {
        guard let ids else { return (aides.filter { $0.commun.supprimeLe == nil }, protocoles.filter { $0.commun.supprimeLe == nil }) }
        return (ids.compactMap { aide($0) }, ids.compactMap { protocole($0) })
    }
}

// MARK: - Reprendre (A1539-A1541, A1553)

/// Une lecture à reprendre dont l'élément est là, avec lui (`reprVivantes`).
public struct AReprendre: Sendable, Hashable, Identifiable {
    public var lecture: LectureAReprendre
    public var titre: String
    public var protocole: Protocole?
    public var element: Element?
    public var document: Document?
    /// Le texte du protocole a changé depuis la lecture : la section est cherchée par son nom.
    public var modifie: Bool
    public var id: String { lecture.cle }
}

extension Bibliotheque {
    private var maintenantMs: Double { Date.now.timeIntervalSince1970 * 1000 }

    /// `reprTait` : une session vive, et « Reprendre » se tait — rien n'est écrit ni montré.
    public var reprendreTait: Bool { !sessions.isEmpty }

    /// Les lectures dont l'élément est sur l'appareil ; un élément absent se tait, l'entrée expire seule.
    public var aReprendre: [AReprendre] {
        if reprendreTait { return [] }
        let now = maintenantMs
        return EtatReprendre.lu(reprendre.json, maintenant: now).lectures.compactMap { e in
            switch e.k {
            case .protocole:
                guard let p = protocole(e.id), p.commun.supprimeLe == nil else { return nil }
                return AReprendre(lecture: e, titre: p.commun.titre.isEmpty ? "Sans titre" : p.commun.titre, protocole: p,
                                  modifie: e.s != EtatReprendre.empreinte(p.texte))
            case .pdf:
                guard let el = element(e.e), el.commun.supprimeLe == nil,
                      let d = el.commun.documents.first(where: { $0.id == e.id }) else { return nil }
                return AReprendre(lecture: e, titre: Self.nomPDF(d.nom), element: el, document: d, modifie: false)
            }
        }
    }

    /// `pdfNom` : le nom d'un document sans son extension.
    public static func nomPDF(_ n: String) -> String {
        n.lowercased().hasSuffix(".pdf") ? String(n.dropLast(4)) : n
    }

    /// `reprPut`, quand aucune session ne tourne.
    public func reprendrePoser(_ e: LectureAReprendre) {
        guard !reprendreTait else { return }
        reprendre.poser(e, maintenant: maintenantMs)
        enregistrerReprendre(); etatSali("repr")
    }

    /// `reprOte`.
    public func reprendreRetirer(_ k: LectureAReprendre.Sorte, _ id: String) {
        guard reprendre.lecture(k, id) != nil else { return }
        reprendre.retirer(k, id, maintenant: maintenantMs)
        enregistrerReprendre(); etatSali("repr")
    }

    public func lectureAReprendre(_ k: LectureAReprendre.Sorte, _ id: String) -> LectureAReprendre? {
        reprendreTait ? nil : EtatReprendre.lu(reprendre.json, maintenant: maintenantMs).lecture(k, id)
    }
}

// MARK: - Synchro (lot 8, A2013)

extension Bibliotheque {
    /// Une suppression définitive d'un élément que le serveur connaît : la tombe partira, vidée de son contenu.
    fileprivate func noterTombes(_ els: [Element], _ quoi: (Commun) -> Bool) {
        var ch = false
        for e in els where quoi(e.commun) && envoi.envoye[e.id] != nil {
            envoi.tombes[e.id] = EtatEnvoi.Tombe(table: e.estAide ? "cognitive_aids" : "protocols",
                                                 bibliotheque: e.commun.bibliotheque,
                                                 le: max(Self.maintenant, e.commun.modifieLe + 1))   // gagne sur sa dernière version
            envoi.envoye[e.id] = nil; ch = true
        }
        if ch { enregistrerEnvoi() }
    }

    /// `canEditScope` : Perso toujours ; une bibliothèque, éditeur ou administrateur.
    public func peutModifier(_ bibliotheque: String?) -> Bool {
        guard let b = bibliotheque else { return true }
        return partagees.first { $0.id == b }?.peutModifier ?? false
    }

    /// Ce qu'un geste local peut changer (`canEditFiche`) : Perso, une bibliothèque où l'on est éditeur ; sans compte
    /// (aucune bibliothèque connue), ce qui est sur l'appareil reste à soi. Une bibliothèque en lecture seule ne se
    /// modifie pas ici : rien n'en partirait, et la copie divergerait en silence de celle de l'équipe (audit U1).
    public func ecritDans(_ bibliotheque: String?) -> Bool {
        guard let b = bibliotheque else { return true }
        return partagees.first { $0.id == b }?.peutModifier ?? partagees.isEmpty
    }

    public func ecrit(_ id: String) -> Bool { element(id).map { ecritDans($0.commun.bibliotheque) } ?? false }

    /// Parmi des éléments, ceux qu'un geste peut changer (sélection : agir sur ceux-là, dire combien sont écartés).
    public func modifiables(_ ids: [String]) -> [String] { ids.filter(ecrit) }

    public func nomBibliotheque(_ id: String?) -> String {
        guard let id else { return "Perso" }
        return partagees.first { $0.id == id }?.nom ?? ""
    }

    /// Ce qui est à envoyer : modifié depuis la copie du serveur, et dans un espace où l'on écrit. L'aide d'une session
    /// vive attend sa fin : une version plus récente du serveur n'a pas été reçue (`appliquerLignes`), elle serait écrasée.
    public var aEnvoyer: [Element] {
        (aides.map(Element.aide) + protocoles.map(Element.protocole)).filter { e in
            envoi.envoye[e.id] != e.commun.modifieLe && sessions[e.id] == nil && peutModifier(e.commun.bibliotheque) && !envoi.coupes.contains(e.id)
        }
    }

    /// Ce que l'appareil sait de chaque élément d'une table, pour le tirage.
    public func locales(_ table: String) -> [String: Synchro.Locale] {
        let els: [Element] = table == "protocols" ? protocoles.map(Element.protocole) : aides.map(Element.aide)
        var r: [String: Synchro.Locale] = [:]
        for e in els {
            r[e.id] = Synchro.Locale(maj: e.commun.modifieLe, supprime: e.commun.supprimeLe != nil,
                                     aEnvoyer: envoi.envoye[e.id] != e.commun.modifieLe)
        }
        for (id, t) in envoi.tombes where t.table == table && r[id] == nil {
            r[id] = Synchro.Locale(maj: t.le, supprime: true, aEnvoyer: true)
        }
        return r
    }

    /// Le serveur a maintenant ces copies (envoi réussi).
    /// `dates` : celles que le serveur leur a données.
    public func marquerEnvoyes(_ els: [Element], dates: [String: Double] = [:]) {
        for e in els { envoi.envoye[e.id] = e.commun.modifieLe; envoi.vu[e.id] = dates[e.id] ?? e.commun.modifieLe }
        enregistrerEnvoi()
        // Supprimé définitivement pendant qu'il partait : le serveur l'a maintenant, sa tombe part à son tour (A2084).
        let ici = Set(aides.map(\.id) + protocoles.map(\.id))
        noterTombes(els.filter { !ici.contains($0.id) }) { _ in true }
    }

    /// Des lignes du serveur à la date même de la copie d'ici : c'est la même version, elle n'est plus « à envoyer ». App
    /// tuée entre la copie reçue et sa note d'envoi (A2084), un lecteur voyait sinon chaque élément reçu recopié au Perso.
    public func dejaAuServeur(_ lignes: [(id: String, maj: Double)], table: String) {
        let els: [Element] = table == "protocols" ? protocoles.map(Element.protocole) : aides.map(Element.aide)
        let ici = Dictionary(els.map { ($0.id, $0.commun.modifieLe) }, uniquingKeysWith: { a, _ in a })
        var ch = false
        for l in lignes where ici[l.id] == l.maj && envoi.envoye[l.id] != l.maj { envoi.envoye[l.id] = l.maj; envoi.vu[l.id] = l.maj; ch = true }
        if ch { enregistrerEnvoi() }
    }

    public func tombesEnvoyees(_ ids: [String]) {
        for id in ids { envoi.tombes[id] = nil }
        enregistrerEnvoi()
    }

    /// Les lignes reçues d'une table, appliquées au dernier écrivain (LWW, `applyRow`) : plus récente que la copie
    /// locale, elle la remplace (la version locale gardée, A1004) ; une suppression distante retire l'élément, sauf
    /// une tombe d'ici pas encore envoyée et plus récente. Rend les titres des modifications locales écrasées.
    @discardableResult
    public func appliquerLignes(_ rows: [JSON], table: String) -> [String] {
        var conflits: [String] = []
        let estAide = table != "protocols"
        var ta = false, tp = false, gardees = false
        for row in rows {
            guard let d = Synchro.donnees(row), let id = d["id"].chaine else { continue }
            // L'aide d'une session vive ne change pas sous elle (règle 11) : la ligne reste plus récente que la copie
            // d'ici, le repêchage de complétude la reprend au premier passage après la session.
            if estAide, sessions[id] != nil { continue }
            let maj = d["updatedAt"].nombre ?? 0
            let local: Element? = estAide ? aide(id).map(Element.aide) : protocole(id).map(Element.protocole)
            let localAEnvoyer = local.map { envoi.envoye[$0.id] != $0.commun.modifieLe } ?? false
            if let t = envoi.tombes[id] {
                if maj <= t.le { continue }
                envoi.tombes[id] = nil
            }
            if d["deletedAt"].nombre != nil {
                // Plus ancienne que la copie d'ici (une restauration ici, `undel`) : ignorée.
                if let l = local, maj <= l.commun.modifieLe { continue }
                if let l = local, localAEnvoyer, l.commun.supprimeLe == nil {
                    garder(l, ecrire: false); gardees = true
                    conflits.append(l.commun.titre.isEmpty ? id : l.commun.titre)
                }
                // Supprimé ailleurs : gardé en corbeille ici (A1170) quand la ligne porte son contenu.
                if d["title"].chaine != nil || d["body"].chaine != nil {
                    if estAide { var a = Migration.aide(d); a.commun.modifieLe = maj; remplacer(a); ta = true }
                    else { var p = Migration.protocole(d); p.commun.modifieLe = maj; remplacer(p); tp = true }
                } else if local != nil {
                    if estAide { aides.removeAll { $0.id == id }; ta = true } else { protocoles.removeAll { $0.id == id }; tp = true }
                }
                envoi.envoye[id] = maj; envoi.vu[id] = maj
                continue
            }
            if let l = local {
                guard maj > l.commun.modifieLe || (l.commun.supprimeLe != nil && !localAEnvoyer) else { continue }
            }
            let neuf: Element
            if estAide {
                var a = Migration.aide(d); a.commun.modifieLe = maj
                if let l = local { Self.porterImages(&a.commun, de: l.commun); a.resoudreImages() }
                neuf = .aide(a)
            } else {
                var p = Migration.protocole(d); p.commun.modifieLe = maj
                if let l = local { Self.porterImages(&p.commun, de: l.commun) }
                // Un texte reçu plus long que la borne est coupé à la lecture : il ne repart jamais coupé (`_mdCoupes`).
                if (d["body"].chaine?.utf16.count ?? 0) > Migration.texteProtocoleMax { envoi.coupes.insert(id) } else { envoi.coupes.remove(id) }
                neuf = .protocole(p)
            }
            // La même à la date près (notre envoi, redaté par le serveur) : ni conflit, ni copie de plus (A2116).
            if let l = local, Self.corps(l) != Self.corps(neuf) {
                if localAEnvoyer { conflits.append(l.commun.titre.isEmpty ? id : l.commun.titre) }
                garder(l, ecrire: false); gardees = true
            }
            switch neuf {
            case .aide(let a): remplacer(a); ta = true
            case .protocole(let p): remplacer(p); tp = true
            }
            envoi.envoye[id] = maj; envoi.vu[id] = maj
        }
        if gardees { enregistrerVersions() }   // avant ce qui remplace : un arrêt ici ne perd aucune copie (A2149)
        if ta { enregistrerAides() }
        if tp { enregistrerProtocoles() }
        enregistrerEnvoi()
        return conflits
    }

    /// A2109. Ce que le serveur a changé depuis la version que l'on en connaissait, et qu'un envoi écraserait sans un mot :
    /// à relire avant d'envoyer. Une version écrite par nous dont la réponse s'est perdue n'en est pas une (`partis`).
    public func ecraserait(_ lignes: [Synchro.Legere], table: String) -> [String] {
        let L = locales(table)
        return lignes.filter { r in
            guard let l = L[r.id], l.aEnvoyer, sessions[r.id] == nil, !Self.memeDate(r.maj, l.maj) else { return false }
            return r.maj > l.maj || (!r.supprimee && !Self.memeDate(r.maj, envoi.vu[r.id] ?? envoi.envoye[r.id])
                                     && !(partis[r.id] ?? []).contains { Self.memeDate($0, r.maj) })
        }.map(\.id)
    }
    /// Le serveur reçoit des millisecondes entières, l'appareil en garde la fraction.
    private static func memeDate(_ a: Double, _ b: Double?) -> Bool { b.map { abs(a - $0) < 1 } ?? false }
    /// Ce qu'un élément DIT, sans sa date ni son rang, ni ce que le serveur réécrit lui-même : qui l'a enregistré
    /// (`stamp_updated_by`) et d'où viennent ses lignes (`src_garde`, A2152) — une version de plus n'y montrerait rien.
    private static func corps(_ e: Element) -> [String: JSON] {
        let j: JSON
        switch e {
        case .aide(let a): j = a.sansProvenances.json
        case .protocole(var p): p.lignes = nil; j = p.json
        }
        var o = j.objet ?? [:]
        for k in ["updatedAt", "updatedBy", "order"] { o[k] = nil }
        return o
    }

    /// Les sources d'éléments que la version d'avant avait reçus sans les garder (A2152, `_srcRelire`) : posées sur une copie
    /// de MÊME date, sans rien à envoyer, et seulement là où elle n'en connaît pas. Ni la date ni l'envoi ne bougent. Rend
    /// faux si l'aide d'une session vive a été laissée (règle 11) : la relecture se refera.
    @discardableResult
    public func completerProvenances(_ rows: [JSON], table: String) -> Bool {
        var tout = true, ta = false, tp = false
        for r in rows {
            guard let id = r["id"].chaine, let maj = r["updated_at"].chaine.flatMap(Horodatage.ms) else { continue }
            func bonne(_ c: Commun) -> Bool { Self.memeDate(maj, c.modifieLe) && envoi.envoye[id] == c.modifieLe && c.supprimeLe == nil }
            if table == "protocols" {
                guard let i = protocoles.firstIndex(where: { $0.id == id }), bonne(protocoles[i].commun) else { continue }
                var p = protocoles[i]
                p.completerProvenances(de: Migration.protocole(["id": .string(id), "lines": r["lines"]]))
                if p != protocoles[i] { protocoles[i] = p; tp = true }
            } else {
                guard let i = aides.firstIndex(where: { $0.id == id }), bonne(aides[i].commun) else { continue }
                if sessions[id] != nil { tout = false; continue }
                var a = aides[i]
                var d: [String: JSON] = ["id": .string(id)]
                for k in ["items", "blocks", "timers", "counters"] { if let t = r[k].tableau { d[k] = .array(t) } }
                a.completerProvenances(de: Migration.aide(.object(d)))
                if a != aides[i] { aides[i] = a; ta = true }
            }
        }
        if ta { enregistrerAides() }
        if tp { enregistrerProtocoles() }
        return tout
    }
    public func provenancesRelues(_ table: String) { if envoi.srcRelues.insert(table).inserted { enregistrerEnvoi() } }
    /// Les dates qu'un envoi emporte : si la réponse se perd, la ligne trouvée là-bas est la nôtre.
    public func partent(_ els: [Element]) { for e in els { partis[e.id, default: []].append(e.commun.modifieLe) } }

    /// Ces lignes, plus anciennes que la copie d'ici, vont céder (le plus récent gagne, comme dans la PWA) : chacune est
    /// gardée dans « Versions précédentes ». Rend les titres à dire ; une version qu'on n'a jamais connue (premier
    /// rattachement au compte) est gardée sans rien dire.
    public func garderAvantEnvoi(_ rows: [JSON], table: String) -> [String] {
        var dits: [String] = [], gardees = false
        for row in rows {
            guard let d = Synchro.donnees(row), let id = d["id"].chaine, d["deletedAt"].nombre == nil else { continue }
            let maj = d["updatedAt"].nombre ?? 0
            let avant = envoi.vu[id] ?? envoi.envoye[id]
            guard let l = table != "protocols" ? aide(id).map(Element.aide) : protocole(id).map(Element.protocole), maj < l.commun.modifieLe, !Self.memeDate(maj, avant) else { continue }
            let sien: Element
            if table != "protocols" { var a = Migration.aide(d); a.commun.modifieLe = maj; Self.porterImages(&a.commun, de: l.commun); a.resoudreImages(); sien = .aide(a) }
            else { var p = Migration.protocole(d); p.commun.modifieLe = maj; Self.porterImages(&p.commun, de: l.commun); sien = .protocole(p) }
            envoi.vu[id] = maj
            guard Self.corps(sien) != Self.corps(l) else { continue }
            garder(sien, ecrire: false); gardees = true
            if avant != nil { dits.append(l.commun.titre.isEmpty ? id : l.commun.titre) }
        }
        if gardees { enregistrerVersions() }   // une fois pour tout le lot (A2149)
        enregistrerEnvoi()
        return dits
    }

    /// `_reconcileTable` (A710, A796) : ce que le serveur ne me renvoie plus part de l'appareil — accès à une bibliothèque
    /// retiré, bibliothèque supprimée, élément repassé en brouillon pour un lecteur. `presents` : la liste ENTIÈRE des ids
    /// lisibles de la table (une lecture incomplète n'efface sur la foi de rien : l'appelant ne vient pas). Seulement les
    /// éléments d'une bibliothèque (le Perso est à moi), jamais une modification pas encore envoyée, jamais l'aide d'une
    /// session vive (règle 11). Rien ne part vers le serveur : ni tombe, ni corbeille — l'élément n'est plus à moi.
    @discardableResult
    public func retirerAbsents(table: String, presents: Set<String>) -> Int {
        // L'élément à l'écran attend la synchro suivante (la PWA aussi) : une aide ne se vide pas sous les yeux de qui la lit.
        func part(_ c: Commun) -> Bool {
            c.bibliotheque != nil && !presents.contains(c.id) && envoi.envoye[c.id] == c.modifieLe && sessions[c.id] == nil
                && !aLEcran.contains(c.id)
        }
        var n = 0
        if table == "protocols" {
            let partent = Set(protocoles.filter { part($0.commun) }.map(\.id))
            guard !partent.isEmpty else { return 0 }
            protocoles.removeAll { partent.contains($0.id) }; n = partent.count
            for id in partent { envoi.envoye[id] = nil }
            enregistrerProtocoles()
        } else {
            let partent = Set(aides.filter { part($0.commun) }.map(\.id))
            guard !partent.isEmpty else { return 0 }
            aides.removeAll { partent.contains($0.id) }; n = partent.count
            for id in partent { envoi.envoye[id] = nil }
            enregistrerAides()
        }
        enregistrerEnvoi()
        return n
    }

    /// La copie d'ici, écrasée par la synchro, est gardée (« Versions » d'une aide ; un protocole aussi).
    /// `ecrire` faux : un lot écrit les versions UNE fois, à sa fin — le fichier entier se réécrivait à chaque ligne
    /// reçue (A2149, 2,8 s de gel pour quarante protocoles).
    private func garder(_ l: Element, ecrire: Bool = true) {
        garderVersion(id: l.id, json: l.json, origine: .synchro, ecrire: ecrire)
    }

    /// `imgCarry` : une ligne revenue allégée (l'image en référence, son fichier sur le serveur) garde l'image que
    /// l'appareil a déjà, même identifiant — sinon elle disparaîtrait ici en attendant un fichier qui est déjà là.
    static func porterImages(_ c: inout Commun, de l: Commun) {
        guard !c.imagesEnAttente.isEmpty else { return }
        var restent: [ImageEnAttente] = []
        for r in c.imagesEnAttente {
            if let im = l.images.first(where: { $0.id == r.id }), !c.images.contains(where: { $0.id == r.id }),
               r.empreinte.isEmpty || Synchro.empreinteImage(im.donnees) == r.empreinte {   // mêmes octets seulement
                var x = im
                x.legende = r.legende; x.echelle = r.echelle
                c.images.append(x)
            } else { restent.append(r) }
        }
        c.imagesEnAttente = restent
    }

    /// L'état que laisse la version d'avant le lot des sources : les éléments sans elles, aucune relecture notée.
    func perdreProvenancesPourEssai() {
        for i in aides.indices { aides[i] = aides[i].sansProvenances }
        for i in protocoles.indices { protocoles[i].lignes = nil }
        envoi.srcRelues = []
    }
    public static func porterImagesPourEssai(_ c: inout Commun, de l: Commun) { porterImages(&c, de: l) }

    /// Le texte de ce protocole a été coupé à la réception : il ne se modifie pas ici (il repartirait coupé).
    public func protocoleCoupe(_ id: String) -> Bool { reflet.coupes.contains(id) }

    private func remplacer(_ a: Aide) {
        if let i = aides.firstIndex(where: { $0.id == a.id }) { aides[i] = a } else { aides.append(a) }
    }
    private func remplacer(_ p: Protocole) {
        if let i = protocoles.firstIndex(where: { $0.id == p.id }) { protocoles[i] = p } else { protocoles.append(p) }
    }

    // MARK: Droits perdus, identité prise (A2078)

    /// Ce qui a changé ici dans une bibliothèque où je n'écris plus, ou dont je ne suis plus membre. Jamais l'aide d'une
    /// session vive ni l'élément à l'écran : au passage suivant.
    public func retenus(_ table: String) -> [String] {
        let els: [Element] = table == "protocols" ? protocoles.map(Element.protocole) : aides.map(Element.aide)
        let ids = els.filter { e in
            e.commun.bibliotheque != nil && !peutModifier(e.commun.bibliotheque) && envoi.envoye[e.id] != e.commun.modifieLe
                && sessions[e.id] == nil && !aLEcran.contains(e.id) && !envoi.coupes.contains(e.id)
        }.map(\.id)
        return ids + envoi.tombes.filter { $0.value.table == table && !peutModifier($0.value.bibliotheque) }.map(\.key).sorted()
    }

    /// La version d'ici devient une copie au Perso (sauf une suppression, simplement annulée), PUIS celle du serveur prend
    /// sa place : au pire un doublon, jamais une modification effacée. Rend le titre à dire.
    public func rendre(_ id: String, table: String, ligne: JSON?) -> String? {
        let estAide = table != "protocols"
        let local: Element? = estAide ? aide(id).map(Element.aide) : protocole(id).map(Element.protocole)
        if let l = local, l.commun.supprimeLe == nil, var o = l.json.objet {
            o["id"] = .string(Identifiant.nouveau(estAide ? "f" : "p"))
            o["library"] = .null; o["category"] = .string("")
            o["updatedAt"] = .number(Self.maintenant)
            if estAide { remplacer(Migration.aide(.object(o))) } else { remplacer(Migration.protocole(.object(o))) }
        }
        envoi.tombes[id] = nil
        if estAide { aides.removeAll { $0.id == id } } else { protocoles.removeAll { $0.id == id } }
        envoi.envoye[id] = nil
        if let ligne, ligne["deleted_at"].chaine == nil { _ = appliquerLignes([ligne], table: table) }
        if estAide { enregistrerAides() } else { enregistrerProtocoles() }
        enregistrerEnvoi()
        guard let local else { return nil }
        return local.titre.isEmpty ? id : local.titre
    }

    /// `reassignFicheId` : un élément du Perso prend une identité neuve, et ce qui le cite suit (note, suivi, épingle,
    /// collections, usage, versions, historique). Rien pendant sa session ni sous les yeux de qui le lit.
    public func changerIdentite(_ id: String) -> Element? {
        guard sessions[id] == nil, !aLEcran.contains(id), let e = element(id), e.commun.bibliotheque == nil else { return nil }
        let n = Identifiant.nouveau(e.estAide ? "f" : "p"), t = Self.maintenant
        if let i = aides.firstIndex(where: { $0.id == id }) { aides[i].commun.id = n; enregistrerAides() }
        if let i = protocoles.firstIndex(where: { $0.id == id }) { protocoles[i].commun.id = n; enregistrerProtocoles() }
        envoi.envoye[id] = nil
        if let x = notes.removeValue(forKey: id) { notes[n] = NotePerso(texte: x.texte, a: max(t, x.a + 1), sale: true); enregistrerNotes() }
        if suivi.contains(where: { $0.ent == id }) {
            for i in suivi.indices where suivi[i].ent == id { suivi[i].ent = n; suivi[i].a = max(t, suivi[i].a + 1) }
            enregistrerSuivi()
        }
        if let i = epingles.firstIndex(of: id) { epingles[i] = n }
        for i in collections.indices { if let k = collections[i].ids.firstIndex(of: id) { collections[i].ids[k] = n } }
        if let u = usages.removeValue(forKey: id) { usages[n] = u }
        if var x = ateliers.removeValue(forKey: id) {
            if var o = x.travail?.objet { o["id"] = .string(n); x.travail = .object(o) }
            ateliers[n] = x; enregistrerAteliers()
        }
        enregistrerPreferences()
        if versions.contains(where: { $0.aide == id }) {
            for i in versions.indices where versions[i].aide == id { versions[i].aide = n }
            enregistrerVersions()
        }
        if historique.contains(where: { $0.aideId == id }) {
            for i in historique.indices where historique[i].aideId == id { historique[i].aideId = n }
            enregistrerHistorique()
        }
        enregistrerEnvoi()
        return element(n)
    }

    public func curseur(_ table: String) -> String? { envoi.curseurs[table] }
    public func poserCurseur(_ table: String, _ iso: String) { envoi.curseurs[table] = iso; enregistrerEnvoi() }

    /// `_initIfNeeded` : la première synchro de ce compte ici. Serveur vide : tout le Perso part (il est déjà « à
    /// envoyer ») ; sinon on adopte le serveur, et les exemples d'ici ne le polluent pas. Ce que l'utilisateur a écrit sans
    /// compte, ou avant ce premier passage, part toujours : la PWA le marque `dirty` dès l'écriture. Noté « envoyé » ici, il
    /// restait sur ce seul appareil, sans un mot.
    public func premiereSynchro(serveurVide: Bool) {
        if !serveurVide {
            for e in aides.map(Element.aide) + protocoles.map(Element.protocole) where e.commun.bibliotheque == nil && Exemples.intact(e.commun) {
                envoi.envoye[e.id] = e.commun.modifieLe
            }
        }
        envoi.initFait = true
        envoi.persoRevu = Set(Synchro.tables)
        enregistrerEnvoi()
    }

    /// A2143 : les exemples posés ici au premier lancement quittent un appareil relié à un compte déjà rempli. Le compte a les
    /// siens, ou s'en est passé ; gardés, chaque appareil neuf montrait deux aides d'exemple de plus. `presents` : tous les
    /// identifiants du serveur, lus en ENTIER. Reste ce qui a servi : à l'écran, session,
    /// compte rendu, note, suivi, collection, brouillon.
    public func retirerExemplesDIci(presents: Set<String>) {
        let servis = Set(collections.flatMap(\.ids)).union(suivi.flatMap { [$0.ent, $0.ref] }).union(historique.map(\.aideId))
            .union(notes.keys).union(sessions.keys).union(aLEcran).union(brouillons.gardes.map(\.id))
        let part = exemplesDIci.subtracting(presents).subtracting(servis).filter { id in !ebauches.keys.contains { $0.contains(id) } }
        guard !part.isEmpty else { return }
        aides.removeAll { part.contains($0.id) }
        epingles.removeAll { part.contains($0) }
        for id in part { envoi.envoye[id] = nil }
        enregistrerAides(); enregistrerPreferences(); enregistrerEnvoi()
    }

    /// Réparation, une fois par table : jusqu'au build 49cac56, la première synchro notait « envoyé » ce qui n'était jamais
    /// parti. Un élément vivant du Perso que la liste ENTIÈRE du serveur ne contient pas repart.
    public func revoirPerso(table: String, presents: Set<String>) {
        guard !envoi.persoRevu.contains(table) else { return }
        let els: [Element] = table == "protocols" ? protocoles.map(Element.protocole) : aides.map(Element.aide)
        for e in els where e.commun.bibliotheque == nil && e.commun.supprimeLe == nil && !presents.contains(e.id) && !Exemples.intact(e.commun) {
            envoi.envoye[e.id] = nil
        }
        envoi.persoRevu.insert(table)
        enregistrerEnvoi()
    }

    /// Le profil lu (`loadProfile`) : les bibliothèques du compte. Un rôle qui monte, ou une bibliothèque rejointe,
    /// remet les curseurs à zéro pour tout recevoir (A796). Rend vrai dans ce cas.
    @discardableResult
    public func poserBibliotheques(_ libs: [BibliothequePartagee]) -> Bool {
        let now = Dictionary(libs.map { ($0.id, $0.role.rang) }, uniquingKeysWith: max)
        let avant = envoi.rangs
        let monte = now.contains { k, r in (avant[k] ?? 0) < r } && !envoi.curseurs.isEmpty
        envoi.partagees = libs.sorted { Texte.compare($0.nom, $1.nom) == .orderedAscending }
        envoi.rangs = now
        // Les catégories d'une bibliothèque quittée partent avec elle (ses éléments, au tirage : `retirerAbsents`) ; rien
        // ne voyage, son document de rangement n'est plus lu ni écrit.
        if categories.contains(where: { $0.bibliotheque.map { now[$0] == nil } ?? false }) {
            categories.removeAll { $0.bibliotheque.map { now[$0] == nil } ?? false }
            ecrire(.array(categories.map(\.json)), "categories.json")
        }
        // Le suivi aussi : les notes et tâches d'une bibliothèque rejointe, écrites avant l'arrivée, viennent (relecture).
        if monte { for k in Synchro.tables { envoi.curseurs[k] = "1970-01-01T00:00:00.000Z" }; envoi.suiviCurseur = "" }
        enregistrerEnvoi()
        return monte
    }
}

// MARK: - Rangement par le serveur (lot 8, A2013 : `_syncCats`)

extension Bibliotheque {
    /// Les espaces dont le document de rangement voyage : Perso, puis chaque bibliothèque du compte.
    public var espacesRangement: [String] { [""] + envoi.partagees.map(\.id) }

    /// Le contenu d'un document tel que l'app le tient : les catégories de l'espace ; au Perso, Accès direct, collections
    /// et usage (par utilisateur, jamais imposés à une équipe).
    public func docRangement(_ cle: String) -> JSON {
        var d = Self.partiesRangement(cle, categories.filter { $0.bibliotheque == (cle.isEmpty ? nil : cle) }, epingles, collections, sans: cle.isEmpty ? exemplesDIci : [])
        if cle.isEmpty { d["usage"] = Rangement.json(usages) }
        return .object(d)
    }

    private static func partiesRangement(_ cle: String, _ cats: [Categorie], _ pins: [String], _ colls: [CollectionPerso],
                                         sans: Set<String> = []) -> [String: JSON] {
        let lib: String? = cle.isEmpty ? nil : cle
        var d: [String: JSON] = ["categories": .array(cats.map { c in
            ["id": .string(c.id), "name": .string(c.nom), "color": .string(c.couleur), "library": lib.map(JSON.string) ?? .null]
        })]
        if lib == nil {
            d["pins"] = .array(pins.filter { !sans.contains($0) }.map(JSON.string))
            d["colls"] = Rangement.json(sans.isEmpty ? colls : colls.map { c in var x = c; x.ids.removeAll { sans.contains($0) }; return x })
        }
        return d
    }

    /// Les exemples que ce compte n'aura jamais (`premiereSynchro`) : leur id n'existe que sur cet appareil. Épinglés, ils
    /// partaient quand même avec l'Accès direct, et vidaient celui d'un autre appareil (A2131).
    private var exemplesDIci: Set<String> {
        Set(aides.lazy.map(\.commun).filter { $0.bibliotheque == nil && Exemples.intact($0) && self.envoi.envoye[$0.id] != nil && self.envoi.vu[$0.id] == nil }.map(\.id))
    }

    /// L'empreinte de ce qui compte pour le serveur (l'usage change à chaque ouverture : il voyage, il ne rend pas sale).
    public func sigRangement(_ cle: String) -> String {
        var d = docRangement(cle).objet ?? [:]
        d["usage"] = nil
        return Self.empreinte(d)
    }
    private static func empreinte(_ d: [String: JSON]) -> String { String(decoding: JSON.object(d).ecrire(trie: true), as: UTF8.self) }

    /// Le CONTENU est-il celui de l'empreinte ? Écrite dans l'ordre d'un dictionnaire, que Swift tire au hasard, l'empreinte
    /// changeait d'un appel à l'autre (A2084) : le rangement passait toujours pour modifié, la moindre aide ouverte le redatait
    /// de maintenant, et les collections, épingles et catégories faites sur un autre appareil étaient défaites. Triée
    /// désormais ; une empreinte d'avant, dans un autre ordre, se compare par son contenu.
    private func rangementEgal(_ cle: String, _ sig: String?) -> Bool {
        guard let sig else { return false }
        let ici = sigRangement(cle)
        return sig == ici || (!sig.isEmpty && JSON.lire(Data(sig.utf8)) == JSON.lire(Data(ici.utf8)))
    }

    /// À chaque écriture du rangement : un espace qui diffère de ce que le serveur a devient « à envoyer », daté de
    /// maintenant (`ac-cats-dirty`, `ac-cats-updated`).
    func rangementTouche() {
        guard envoi.initFait else { return }
        var ch = false
        // Un espace jamais reçu ni envoyé n'est pas daté : sa date battrait celle du serveur, et le document de
        // l'appareil (exemples, catégories par défaut, liste vide d'une équipe) écraserait celui du compte (relecture).
        for k in espacesRangement where envoi.catsSig[k] != nil && !rangementEgal(k, envoi.catsSig[k]) {
            envoi.catsMaj[k] = max(Self.maintenant, (envoi.catsMaj[k] ?? 0) + 1); ch = true   // la date ne recule jamais
        }
        if ch { enregistrerEnvoiRangement() }
    }

    public func rangementSale(_ cle: String) -> Bool { !rangementEgal(cle, envoi.catsSig[cle]) }

    /// Le document à envoyer : celui reçu, mis à jour de ce que l'app tient (le reste, préférences de la PWA, intact).
    public func rangementAEnvoyer(_ cle: String) -> JSON {
        var d = envoi.catsDoc[cle]?.objet ?? [:]
        for (k, v) in docRangement(cle).objet ?? [:] { d[k] = v }
        if cle.isEmpty && !envoi.prefsAttente.isEmpty {
            var p = d["prefs"]?.objet ?? [:]
            for (k, v) in envoi.prefsAttente { p[k] = v }
            d["prefs"] = .object(p)
        }
        return .object(d)
    }

    /// `sig` : l'empreinte de ce qui est PARTI, prise avant l'envoi. Prise après (jusqu'à A2084), une épingle ou une
    /// collection faite pendant l'envoi passait pour envoyée : jamais partie, puis défaite au tirage suivant.
    public func rangementEnvoye(_ cle: String, doc: JSON, sig: String, le: Double) {
        envoi.catsDoc[cle] = doc; envoi.catsSig[cle] = sig
        envoi.catsMaj[cle] = sig == sigRangement(cle) ? le : max(Self.maintenant, le + 1)
        if cle.isEmpty { envoi.prefsAttente = envoi.prefsAttente.filter { doc["prefs"][$0.key] != $0.value } }   // celles parties
        enregistrerEnvoiRangement()
    }

    /// Un document reçu, plus récent que ce qui est ici : les catégories de l'espace remplacées ; au Perso, Accès direct
    /// et collections remplacés (un document sans le champ, d'un client antérieur, ne les efface pas), l'usage fusionné.
    public func rangementRecu(_ cle: String, doc: JSON, le: Double) {
        let lib: String? = cle.isEmpty ? nil : cle
        var entrants = Migration.categories(doc["categories"])
        for i in entrants.indices { entrants[i].bibliotheque = lib }
        let premier = lib == nil && envoi.catsSig[cle] == nil, avant = (categories.filter { $0.bibliotheque == nil }, collections, epingles)
        categories = categories.filter { $0.bibliotheque != lib } + entrants
        ecrire(.array(categories.map(\.json)), "categories.json")
        if lib == nil {
            if doc["pins"].tableau != nil { epingles = Rangement.epingles(doc["pins"]) }
            if doc["colls"].tableau != nil { collections = Rangement.collections(doc["colls"]) }
        }
        // Ce qui désigne un exemple d'ici n'est pas dans le document : il reste (A2131). Sauf à l'arrivée dans un compte déjà rangé.
        if lib == nil, !premier || epingles.isEmpty {
            let ex = exemplesDIci
            epingles += avant.2.filter { ex.contains($0) && !epingles.contains($0) }
            for c in avant.1 { if let i = collections.firstIndex(where: { $0.id == c.id }) { collections[i].ids += c.ids.filter { ex.contains($0) && !collections[i].ids.contains($0) } } }
        }
        let recu = lib == nil ? sigRangement(cle) : ""
        if premier { garderCeQuiEtaitIci(avant.0, avant.1, avant.2) }
        if lib == nil {
            if doc["usage"].objet != nil { usages = Rangement.fusionner(usages, Rangement.usages(doc["usage"])) }
            ecrire(["pins": .array(epingles.map(JSON.string)), "colls": Rangement.json(collections),
                    "usage": Rangement.json(usages), "sort": .string(tri.rawValue),
                    "trashDays": .number(Double(joursCorbeille))], "preferences.json")
        }
        envoi.catsDoc[cle] = doc; envoi.catsSig[cle] = sigRangement(cle); envoi.catsMaj[cle] = le
        // Les préférences posées ici s'y fusionneront à l'envoi, et le document repart (daté après lui).
        if lib == nil && !envoi.prefsAttente.isEmpty {
            envoi.catsSig[""] = ""
            envoi.catsMaj[""] = max(Self.maintenant, le + 1)
        }
        // Ce qui était ici s'y est ajouté : le document repart de même.
        if premier, recu != sigRangement(cle) { envoi.catsSig[""] = ""; envoi.catsMaj[""] = max(Self.maintenant, le + 1) }
        enregistrerEnvoiRangement()
    }

    /// Ce document a-t-il une base commune avec ce qui est ici ? Le dernier qu'on ait reçu ou envoyé.
    public func rangementABase(_ cle: String) -> Bool { envoi.catsSig[cle] != nil && envoi.catsDoc[cle] != nil }

    /// A2130 (A1571 de la PWA) : du rangement a changé ICI depuis le dernier accord. Le document partait, ou se recevait, en
    /// entier : rangé sur deux appareils entre deux synchros, l'un des deux rangements disparaissait. Les deux se joignent,
    /// élément par élément, d'après ce dernier accord : ce qu'un côté a ajouté, changé ou retiré vaut pour les deux.
    public func rangementJoint(_ cle: String, doc: JSON, le: Double) {
        let lib: String? = cle.isEmpty ? nil : cle
        let base = envoi.catsDoc[cle] ?? [:]
        func cats(_ d: JSON) -> [Categorie] { var c = Migration.categories(d["categories"]); for i in c.indices { c[i].bibliotheque = lib }; return c }
        // Un document sans le champ (client antérieur) n'a rien retiré : la base en tient lieu.
        func champ(_ k: String) -> JSON { doc[k].tableau != nil ? doc[k] : base[k] }
        let catsLa = cats(doc), pinsLa = Rangement.epingles(champ("pins")), collsLa = Rangement.collections(champ("colls"))
        let miennes = categories.filter { $0.bibliotheque == lib }
        let j = Rangement.joindre(base: cats(base), ici: miennes, la: catsLa) { _, ici, _ in ici }
        if j != miennes {
            categories = categories.filter { $0.bibliotheque != lib } + j
            ecrire(.array(categories.map(\.json)), "categories.json")
        }
        if lib == nil {
            let p = Array(Rangement.joindre(base: Rangement.epingles(base["pins"]), ici: epingles, la: pinsLa).prefix(Rangement.epinglesMax))
            let c = Rangement.trier(Array(Rangement.joindre(base: Rangement.collections(base["colls"]), ici: collections, la: collsLa) { b, ici, la in
                var x = ici
                if ici.nom == b?.nom { x.nom = la.nom }
                if ici.enTete == b?.enTete { x.enTete = la.enTete }
                x.ids = Array(Rangement.joindre(base: b?.ids ?? [], ici: ici.ids, la: la.ids).prefix(Rangement.idsParCollection))
                return x
            }.prefix(Rangement.collectionsMax)))
            if p != epingles { epingles = p }
            if c != collections { collections = c }
            if doc["usage"].objet != nil { usages = Rangement.fusionner(usages, Rangement.usages(doc["usage"])) }
            ecrire(["pins": .array(epingles.map(JSON.string)), "colls": Rangement.json(collections),
                    "usage": Rangement.json(usages), "sort": .string(tri.rawValue),
                    "trashDays": .number(Double(joursCorbeille))], "preferences.json")
            envoi.prefsAttente = envoi.prefsAttente.filter { doc["prefs"][$0.key] != $0.value }
        }
        envoi.catsDoc[cle] = doc
        envoi.catsSig[cle] = lib == nil && !envoi.prefsAttente.isEmpty ? "" : Self.empreinte(Self.partiesRangement(cle, catsLa, pinsLa, collsLa))
        envoi.catsMaj[cle] = rangementSale(cle) ? max(Self.maintenant, le + 1) : le
        enregistrerEnvoiRangement()
    }

    /// Le PREMIER document du compte arrive sur un appareil déjà rangé (A2084) : il ne remplace pas ce que l'utilisateur y
    /// a fait avant de se connecter, il s'y ajoute. Une catégorie ou une collection du même nom n'est pas doublée. Ce que
    /// l'app avait posé d'elle-même (catégories par défaut inutilisées, exemples intacts) ne va pas au compte.
    private func garderCeQuiEtaitIci(_ cats: [Categorie], _ colls: [CollectionPerso], _ pins: [String]) {
        let miens = (aides.map(Element.aide) + protocoles.map(Element.protocole)).filter { $0.commun.bibliotheque == nil && !Exemples.intact($0.commun) }
        let utilisees = Set(miens.map(\.commun.categorie)), defaut = Set(Self.categoriesParDefaut.map { "c-" + Self.slug($0.0) })
        var vers: [String: String] = [:], n = 0
        for c in cats where !categories.contains(where: { $0.id == c.id }) && (utilisees.contains(c.id) || !defaut.contains(c.id)) {
            if let k = categories.first(where: { $0.bibliotheque == nil && Texte.compare($0.nom, c.nom) == .orderedSame }) { vers[c.id] = k.id }
            else { categories.append(c); n += 1 }
        }
        if n > 0 { ecrire(.array(categories.map(\.json)), "categories.json") }
        if !vers.isEmpty {
            func change(_ c: inout Commun) {
                guard c.bibliotheque == nil, let v = vers[c.categorie] else { return }
                c.categorie = v; if !Exemples.intact(c) { c.modifieLe = max(Self.maintenant, c.modifieLe + 1) }
            }
            for i in aides.indices { change(&aides[i].commun) }
            for i in protocoles.indices { change(&protocoles[i].commun) }
            enregistrerAides(); enregistrerProtocoles()
        }
        for c in colls where !collections.contains(where: { $0.id == c.id }) {
            if let i = collections.firstIndex(where: { Texte.compare($0.nom, c.nom) == .orderedSame }) {
                collections[i].ids += c.ids.filter { !collections[i].ids.contains($0) }
            } else if collections.count < Rangement.collectionsMax { collections.append(c) }
        }
        collections = Rangement.trier(collections)
        let ici = Set(miens.map(\.id))
        epingles += pins.filter { ici.contains($0) && !epingles.contains($0) }
    }
}

// MARK: - Suivi par le serveur (lot 8, A2013 : `_syncSuivi`)

extension Bibliotheque {
    /// Notes et tâches modifiées ici, dans un espace où l'on écrit, et les suppressions à envoyer.
    public var suiviAEnvoyer: [(ElementSuivi, supprime: Bool)] {
        suivi.filter { envoi.suiviEnvoye[$0.id] != $0.a && peutModifier($0.lib) }.map { ($0, false) }
            + envoi.suiviTombes.values.compactMap { ElementSuivi(json: $0) }.filter { peutModifier($0.lib) }.map { ($0, true) }
    }

    public func suiviEnvoyes(_ xs: [(ElementSuivi, supprime: Bool)]) {
        for (x, sup) in xs {
            if sup { if envoi.suiviTombes[x.id]?["at"].nombre == x.a { envoi.suiviTombes[x.id] = nil } }
            else if let i = suivi.first(where: { $0.id == x.id }) { if i.a == x.a { envoi.suiviEnvoye[x.id] = x.a } }
            // Supprimée pendant qu'elle partait : le serveur l'a maintenant, la suppression part à son tour (A2084).
            else if envoi.suiviTombes[x.id] == nil { var y = x; y.a = max(Self.maintenant, x.a + 1); envoi.suiviTombes[x.id] = y.json }
        }
        enregistrerEnvoi()
    }

    /// `suiviMerge` : une ligne reçue remplace la copie d'ici si celle-ci n'est pas « à envoyer » et qu'elle est plus
    /// récente ; une suppression reçue retire. Puis ce qui appartient à une bibliothèque quittée part de l'appareil.
    public func suiviRecu(_ rows: [JSON]) {
        var ch = false
        for r in rows {
            guard let (x, sup) = Synchro.suiviLu(r) else { continue }
            if let t = envoi.suiviTombes[x.id], (t["at"].nombre ?? 0) >= x.a { continue }
            let i = suivi.firstIndex { $0.id == x.id }
            if let i {
                // La même version : la note d'envoi manquait (app tuée entre les deux écritures, A2084) ; sans elle, la
                // tâche d'une bibliothèque lue seulement ne se mettait plus jamais à jour.
                if x.a == suivi[i].a, !sup { if envoi.suiviEnvoye[x.id] != x.a { envoi.suiviEnvoye[x.id] = x.a; ch = true }; continue }
                let sale = envoi.suiviEnvoye[x.id] != suivi[i].a
                guard !sale, x.a > suivi[i].a else { continue }
                if sup { suivi.remove(at: i) } else { suivi[i] = x }
            } else if !sup { suivi.append(x) }
            envoi.suiviTombes[x.id] = nil
            if sup { envoi.suiviEnvoye[x.id] = nil } else { envoi.suiviEnvoye[x.id] = x.a }
            ch = true
        }
        let libs = Set(envoi.partagees.map(\.id))
        let n0 = suivi.count
        // Retirer « rien » réveillait quand même chaque vue du suivi, à chaque passage (A2147).
        if suivi.contains(where: { $0.lib.map { !libs.contains($0) } ?? false }) { suivi.removeAll { $0.lib.map { !libs.contains($0) } ?? false } }
        if ch || suivi.count != n0 { enregistrerSuivi(); enregistrerEnvoi() }
    }

    /// Une fois par jour, le suivi et les annotations se relisent en entier (A2084). Une ligne porte l'heure de l'appareil qui
    /// l'a écrite : écrite hors ligne à 10 h et envoyée à 11 h, elle arrive derrière le curseur des autres, qui ne la
    /// recevaient jamais.
    public func releverEnEntierSiDu() {
        let maintenant = Self.maintenant
        guard abs(maintenant - envoi.releveLe) > 86_400_000 else { return }
        envoi.suiviCurseur = ""; envoi.annCurseur = ""; envoi.releveLe = maintenant; enregistrerEnvoi()
    }

    public func poserCurseurSuivi(_ iso: String) { envoi.suiviCurseur = iso; enregistrerEnvoi() }
}

// MARK: - État personnel par le serveur (lot 8, A2013 : `_syncEtat`, clé `repr` seulement)

extension Bibliotheque {
    /// `etatMark` : la clé change ici, elle partira.
    public func etatSali(_ k: String) {
        guard envoi.initFait, !envoi.etatSale.contains(k) else { return }
        envoi.etatSale.insert(k); enregistrerEnvoi()
    }

    /// `etatVal` / `etatOut` de la clé `repr` : les lectures à reprendre et leurs retraits datés (A1553).
    public var etatReprendre: JSON { reprendre.json }

    /// `etatMerge` + `etatApply` : fusionné (`reprMerge`), appliqué s'il apporte, marqué s'il en sait moins qu'ici.
    public func etatReprendreRecu(_ d: JSON) {
        let m = EtatReprendre.fusion(reprendre.json, d, maintenant: maintenantMs)
        if m.change { reprendre = m.v; enregistrerReprendre() }
        if m.pousse { envoi.etatSale.insert("repr"); enregistrerEnvoi() }
    }

    public func etatEnvoye(_ k: String, _ envoye: JSON) {
        if etatDuCompte(k) == envoye { envoi.etatSale.remove(k); enregistrerEnvoi() }
    }
    /// `etatOut` : ce qui part sous cette clé.
    public func etatDuCompte(_ k: String) -> JSON {
        switch k {
        case "repr": reprendre.json
        case "ia": ia.aEnvoyer
        case "lec": EtatCompte.lecturesAEnvoyer(EtatVeille.lecturesJSON(veille.lectures))
        case "appr": EtatCompte.revisionAEnvoyer(apprendre.document)
        default: veille.aEnvoyer
        }
    }
    /// Ce que l’appareil a déjà, et que le compte n’a pas encore.
    func etatAContenu(_ k: String) -> Bool {
        switch k {
        case "repr": aDesLectures
        case "ia": ia.cu > 0
        case "lec": !veille.lectures.isEmpty
        case "appr": apprendre.document != EtatApprendre().document
        default: veille.aContenu
        }
    }
    public var etatCurseur: String { envoi.etatComplet && veille.confronte && ia.confronte ? envoi.etatCurseur : "" }
    public func etatRelu(vues: Set<String>) {
        for k in EtatEnvoi.clesEtat where !vues.contains(k) && etatAContenu(k) { etatSali(k) }
        if !envoi.etatComplet { envoi.etatComplet = true; enregistrerEnvoi() }
    }

    /// Les lectures de l’IA, d’un autre appareil du compte (A2207). Une donnée entrante : elle passe par l’entrée de la veille.
    public func lecturesRecues(_ d: JSON) {
        let m = EtatCompte.lectures(EtatVeille.lecturesJSON(veille.lectures), EtatVeille.lecturesJSON(EtatVeille.lecturesLues(d["L"])))
        if m.change { poserVeille(enregistre: true) { $0.lectures = EtatVeille.lecturesLues(m.v["L"]) } }
        if m.pousse { etatSali("lec") }
    }
    /// La révision et les cas de la semaine, d’un autre appareil ; la séance en cours reste à celui-ci.
    public func revisionRecue(_ d: JSON) {
        let m = EtatCompte.revisions(apprendre.document, EtatApprendre.lu(d).document, semaine: Apprendre.semaine())
        if m.change { var v = EtatApprendre.lu(m.v); v.seance = apprendre.seance; apprendre = v; enregistrerApprendre(voyage: false) }
        if m.pousse { etatSali("appr") }
    }

    public func poserCurseurEtat(_ iso: String) { envoi.etatCurseur = iso; enregistrerEnvoi() }

    public var aDesLectures: Bool { !reprendre.lectures.isEmpty }
}

// MARK: - Fichiers par le serveur (lot 8, A2013 : `_syncAttachments`, documents et vidéos)

extension Bibliotheque {
    /// Un fichier cité par au moins un élément (corbeille comprise : une tombe reste restaurable, A1170).
    public struct FichierCite: Sendable, Equatable {
        public var id: String
        public var mime: String?          // nil = document PDF
        public var espaces: [String?]     // les espaces des éléments qui le citent, Perso d'abord
        public var taille = 0
    }

    public var fichiersCites: [FichierCite] {
        var par: [String: FichierCite] = [:], ordre: [String] = []
        func cite(_ id: String, _ mime: String?, _ lib: String?, _ taille: Int) {
            guard GardeFous.idSur(id), !GardeFous.cleInterdite(id) else { return }
            if par[id] == nil { par[id] = FichierCite(id: id, mime: mime, espaces: [], taille: max(0, taille)); ordre.append(id) }
            if !par[id]!.espaces.contains(lib) { par[id]!.espaces.append(lib) }
        }
        for e in aides.map(Element.aide) + protocoles.map(Element.protocole) {
            for d in e.commun.documents { cite(d.id, nil, e.commun.bibliotheque, d.taille) }
            if case .protocole(let p) = e { for v in p.videos { cite(v.id, v.mime.isEmpty ? "video/mp4" : v.mime, e.commun.bibliotheque, v.taille) } }
        }
        return ordre.compactMap { id in
            par[id].map { var f = $0; f.espaces.sort { a, b in a == nil && b != nil }; return f }
        }
    }

    public func fichierPresent(_ f: FichierCite) -> Bool { f.mime == nil ? documentPresent(f.id) : videoPresente(f.id) }
    public func fichier(_ f: FichierCite) -> Data? { f.mime == nil ? document(f.id) : video(f.id) }

    /// Reçu du serveur : rangé sur l'appareil, et noté comme présent là-bas.
    public func fichierRecu(_ f: FichierCite, _ d: Data, chemin: String) {
        let ok = f.mime == nil ? ecrireDocument(f.id, d) : ecrireVideo(f.id, d)
        if ok { envoi.fichiers[f.id] = chemin; enregistrerEnvoi() }
    }

    public func fichierEnvoye(_ id: String, chemin: String) { envoi.fichiers[id] = chemin; enregistrerEnvoi() }

    /// `imgCarte` : le fichier d'une image est confirmé au serveur, à ce chemin et avec cette empreinte (A769).
    public func imageEnFichier(_ chemin: String, empreinte: String) { envoi.imgCarte[chemin] = empreinte; enregistrerEnvoi() }

    /// Les images que cite un élément, corbeille comprise, présentes ou en attente de leur fichier.
    public var imagesCitees: Set<String> {
        var r = Set<String>()
        for e in aides.map(Element.aide) + protocoles.map(Element.protocole) {
            for im in e.commun.images { r.insert(im.id) }
            for im in e.commun.imagesEnAttente { r.insert(im.id) }
        }
        return r
    }

    /// Fin de `_syncImages` : un chemin que plus aucun élément ne cite est oublié — son fichier a pu être effacé
    /// ailleurs, et une version qui le citerait de nouveau (restaurée) doit le renvoyer, pas le croire là-bas.
    /// Même chose pour les documents et les vidéos. Rend le nombre de chemins oubliés.
    @discardableResult
    public func oublierFichiersSansElement() -> Int {
        let im = imagesCitees, fi = Set(fichiersCites.map(\.id))
        let avant = envoi.imgCarte.count + envoi.fichiers.count
        envoi.imgCarte = envoi.imgCarte.filter { im.contains(Synchro.idDuChemin($0.key)) }
        envoi.fichiers = envoi.fichiers.filter { fi.contains($0.key) }
        let n = avant - envoi.imgCarte.count - envoi.fichiers.count
        if n > 0 { enregistrerEnvoi() }
        return n
    }

    /// `_attVu` (A767) : la liste d'un dossier du serveur, lue une fois par lancement. Ce qui est noté envoyé dans ce
    /// dossier et n'y est pas est oublié, donc renvoyé. Rend le nombre de chemins oubliés.
    @discardableResult
    public func verifierDossier(_ dossier: String, noms: Set<String>) -> Int {
        let la: (String) -> Bool = { c in !c.hasPrefix(dossier + "/") || noms.contains(String(c.dropFirst(dossier.count + 1))) }
        let avant = envoi.imgCarte.count + envoi.fichiers.count
        envoi.imgCarte = envoi.imgCarte.filter { la($0.key) }
        envoi.fichiers = envoi.fichiers.filter { la($0.value) }
        let n = avant - envoi.imgCarte.count - envoi.fichiers.count
        if n > 0 { enregistrerEnvoi() }
        return n
    }

    /// Les dossiers où l'appareil a noté des fichiers envoyés.
    public var dossiersEnvoyes: Set<String> {
        Set((Array(envoi.imgCarte.keys) + Array(envoi.fichiers.values)).compactMap { c in
            c.lastIndex(of: "/").map { String(c[..<$0]) }
        })
    }
}

// MARK: - Images en attente (lot 8, A2013 : `imgHydrate`, A766)

extension Bibliotheque {
    /// Une image qu'un élément cite sans ses octets (son fichier est sur le serveur).
    public struct ImageAttendue: Sendable, Equatable {
        public var element: String
        public var espace: String?
        public var image: ImageEnAttente
    }

    /// Ce qui attend, éléments vivants seulement (une tombe n'a pas besoin de ses images à l'écran).
    public var imagesAttendues: [ImageAttendue] { Self.attendues(aides.map(\.commun) + protocoles.map(\.commun)) }
    /// Celles de quelques éléments seulement (ce qui est ouvert).
    public func imagesAttendues(de ids: Set<String>) -> [ImageAttendue] { Self.attendues(ids.compactMap { element($0)?.commun }) }
    private static func attendues(_ cs: [Commun]) -> [ImageAttendue] {
        cs.filter { $0.supprimeLe == nil }.flatMap { c in
            c.imagesEnAttente.map { ImageAttendue(element: c.id, espace: c.bibliotheque, image: $0) }
        }
    }

    /// `imgKind` : les octets sont bien une image du jeu fermé (png, jpeg, gif, webp) ; rend son type.
    public static func typeImage(_ d: Data) -> String? {
        let b = [UInt8](d.prefix(12))
        if b.starts(with: [0x89, 0x50, 0x4E, 0x47]) { return "image/png" }
        if b.starts(with: [0xFF, 0xD8, 0xFF]) { return "image/jpeg" }
        if b.starts(with: [0x47, 0x49, 0x46, 0x38]) { return "image/gif" }
        if b.count >= 12, b.starts(with: [0x52, 0x49, 0x46, 0x46]), Array(b[8..<12]) == [0x57, 0x45, 0x42, 0x50] { return "image/webp" }
        return nil
    }

    /// Reçue : elle passe de l'attente à la galerie, le bloc qui la nommait l'affiche (`imgResolve`) ; ni date ni « à
    /// envoyer » — rien n'a changé pour le serveur. Rend faux si les octets ne sont pas une image sûre.
    @discardableResult
    public func imageRecue(_ x: ImageAttendue, _ d: Data, enSerie: Bool = false) -> Bool {
        guard let mime = Self.typeImage(d) else { return false }
        let url = "data:" + mime + ";base64," + d.base64EncodedString()
        guard GardeFous.image(.string(url)) != nil else { return false }
        func poser(_ c: inout Commun) -> Bool {
            guard let i = c.imagesEnAttente.firstIndex(where: { $0.id == x.image.id }) else { return false }
            let a = c.imagesEnAttente.remove(at: i)
            c.images.append(ImageJointe(id: a.id, donnees: url, l: a.l, h: a.h, legende: a.legende, echelle: a.echelle))
            return true
        }
        if let i = aides.firstIndex(where: { $0.id == x.element }) {
            guard poser(&aides[i].commun) else { return false }
            for k in aides[i].blocs.indices where aides[i].blocs[k].imageRef == x.image.id && aides[i].blocs[k].image == nil {
                aides[i].blocs[k].image = url; aides[i].blocs[k].imageL = x.image.l; aides[i].blocs[k].imageH = x.image.h
                aides[i].blocs[k].imageRef = nil
            }
            if !enSerie { enregistrerAides() } else { serieImages.aides = true; ecrireSerie() }
            return true
        }
        if let i = protocoles.firstIndex(where: { $0.id == x.element }) {
            guard poser(&protocoles[i].commun) else { return false }
            if !enSerie { enregistrerProtocoles() } else { serieImages.protocoles = true; ecrireSerie() }
            return true
        }
        return false
    }

    /// Des images reçues à la suite (A2094) s'enregistrent toutes les deux secondes, et `fin` à la dernière. App tuée entre
    /// deux : les images pas encore nommées dans le fichier se redemandent, rien d'autre n'attend.
    public func ecrireSerie(fin: Bool = false) {
        guard serieImages.aides || serieImages.protocoles, fin || Self.maintenant - serieImages.a >= 2000 else { return }
        if serieImages.aides { enregistrerAides() }
        if serieImages.protocoles { enregistrerProtocoles() }
        serieImages = (false, false, Self.maintenant)
    }
}

// MARK: - Notes personnelles (lot 8, A2013 : `saveNote`, `_syncNotes`)

/// La note personnelle d'une aide : jamais partagée, la même sur les appareils du compte (dernier écrivain gagnant ; une
/// note effacée garde son entrée vide, pour que l'effacement voyage).
public struct NotePerso: Sendable, Equatable {
    public var texte: String
    public var a: Double
    public var sale: Bool

    static func lire(_ j: JSON) -> [String: NotePerso] {
        var r: [String: NotePerso] = [:]
        for (id, v) in j.objet ?? [:] where GardeFous.idSur(id) && !GardeFous.cleInterdite(id) {
            r[id] = NotePerso(texte: String((v["t"].chaine ?? "").prefix(10_000)), a: v["at"].nombre ?? 0, sale: v["dirty"] == .bool(true))
        }
        return r
    }
    static func json(_ n: [String: NotePerso]) -> JSON {
        .object(n.mapValues { ["t": .string($0.texte), "at": .number($0.a), "dirty": .bool($0.sale)] })
    }
}

extension Bibliotheque {
    public func notePerso(_ id: String) -> String { notes[id]?.texte ?? "" }

    /// `saveNote` : jamais eu de note et rien d'écrit → rien ; sinon la note, datée, à envoyer.
    public func ecrireNote(_ id: String, _ texte: String, maintenant: Double = Date.now.timeIntervalSince1970 * 1000) {
        let t = GardeFous.texte(texte, max: 10_000)   // la borne de la table, qui compte les accents décomposés
        let vide = t.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        guard !(vide && notes[id] == nil), GardeFous.idSur(id), !GardeFous.cleInterdite(id) else { return }
        let a = max(maintenant, (notes[id]?.a ?? 0) + 1)
        notes[id] = NotePerso(texte: vide ? "" : t, a: a, sale: true)
        enregistrerNotes()
    }

    /// Le distant ne s'applique que plus récent que la copie d'ici. Une note en attente d'envoi ici et une autre, écrite
    /// PLUS TARD ailleurs : les deux textes se gardent, l'un sous l'autre. La plus ancienne partait et effaçait la plus
    /// récente partout, sans un mot (second audit, sonde de convergence).
    public func notesRecues(_ lignes: [(id: String, texte: String, a: Double)]) {
        var change = false
        for l in lignes where GardeFous.idSur(l.id) && !GardeFous.cleInterdite(l.id) {
            let loc = notes[l.id]
            if loc == nil || (loc!.sale == false && l.a > loc!.a) {
                notes[l.id] = NotePerso(texte: String(l.texte.prefix(10_000)), a: l.a, sale: false); change = true
            } else if let n = loc, n.sale, l.a > n.a, !l.texte.isEmpty, !n.texte.isEmpty, !n.texte.contains(l.texte) {
                let deux = l.texte.contains(n.texte) ? l.texte : l.texte + "\n\n" + n.texte
                // Trop long pour la table : la note d'ici gagne, comme avant (couper en perdrait une partie en silence).
                guard GardeFous.texte(deux, max: 10_000) == deux else { continue }
                notes[l.id] = NotePerso(texte: deux, a: l.a + 1, sale: true); change = true
            }
        }
        if change { enregistrerNotes() }
    }

    public var notesAEnvoyer: [(id: String, note: NotePerso)] { notes.filter(\.value.sale).map { ($0.key, $0.value) }.sorted { $0.id < $1.id } }

    /// Envoyées : seules les entrées restées identiques perdent leur marque (une frappe pendant l'envoi repartira).
    public func notesEnvoyees(_ lot: [(id: String, note: NotePerso)]) {
        for (id, n) in lot where notes[id]?.a == n.a { notes[id]?.sale = false }
        enregistrerNotes()
    }
}
