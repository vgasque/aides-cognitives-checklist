import Foundation
import AidesModele

/// Un élément de la bibliothèque : une aide ou un protocole. La bibliothèque est UNIQUE, le type
/// est un FILTRE appliqué après avoir vu, jamais avant (R4, v5.0.0).
public enum Element: Sendable, Hashable, Identifiable {
    case aide(Aide)
    case protocole(Protocole)

    public var id: String { commun.id }
    public var commun: Commun {
        switch self { case .aide(let a): a.commun; case .protocole(let p): p.commun }
    }
    public var titre: String { commun.titre }
    public var json: JSON { switch self { case .aide(let a): a.json; case .protocole(let p): p.json } }
    public var estAide: Bool { if case .aide = self { true } else { false } }
}

/// Le type montré (`state.section`).
public enum TypeMontre: String, Sendable, CaseIterable, Codable { case tout, aides, protocoles }

/// Le tri de l'accueil (`homeSort`).
public enum Tri: String, Sendable, CaseIterable, Codable { case alphabetique = "alpha", recentes = "recent" }

/// Ce qui filtre une liste. Aucun filtre ne cache un résultat de recherche sans le dire : la vue
/// écrit toujours ce qui est actif.
public struct Filtre: Sendable, Hashable {
    public var type: TypeMontre = .tout
    public var categorie: String? = nil      // nil = toutes ; "" = sans catégorie
    public var collection: String? = nil
    public var aTraiter = false              // `CTG_ETATS.rev` : brouillon, à relire ou à revérifier
    public var bibliotheque: String? = nil   // `state.cnav.lib` / `F.lib` : nil = toutes ; "" = Perso
    public init(type: TypeMontre = .tout, categorie: String? = nil, collection: String? = nil, aTraiter: Bool = false,
                bibliotheque: String? = nil) {
        self.type = type; self.categorie = categorie; self.collection = collection; self.aTraiter = aTraiter
        self.bibliotheque = bibliotheque
    }
}

extension Calendar {
    /// Nos dates « AAAA-MM-JJ » sont grégoriennes, même sur un appareil réglé sur un autre calendrier (bouddhiste,
    /// japonais) : l'année y serait fausse, et partirait fausse vers les autres appareils.
    public var gregorien: Calendar {
        var g = Calendar(identifier: .gregorian)
        g.timeZone = timeZone
        return g
    }
}

public enum Revision {
    public static let delais = [12, 24, 36]   // A698
    private static let jour = RegexFixe(/(\d{4})-(\d{2})(?:-(\d{2}))?/), mois = RegexFixe(/^(\d{4})-(\d{2})/)

    /// `staleDate` (A1111) : l'échéance est une date du CALENDRIER (validation + n mois).
    public static func aReverifier(valideLe v: String, tousLes m: Int, maintenant: Date = .now, calendrier: Calendar = .current) -> Bool {
        guard !v.isEmpty, let e = Echeances.partage.date(v, m, calendrier) else { return false }
        return maintenant >= e
    }

    fileprivate static func echeance(_ v: String, _ m: Int, _ calendrier: Calendar) -> Date? {
        let mois = delais.contains(m) ? m : 24
        guard let x = v.wholeMatch(of: jour.r),
              let a = Int(x.output.1), let mo = Int(x.output.2) else { return nil }
        let j = x.output.3.flatMap { Int($0) } ?? 1
        var c = DateComponents(); c.year = a; c.month = mo - 1 + mois + 1; c.day = j
        return calendrier.gregorien.date(from: c)
    }

    /// `reviewDue` (A698) : la date de validation passée, QUEL QUE SOIT le statut — une aide « à relire » échue depuis deux
    /// ans disait seulement « à relire », et Suivi « Rien à faire » (A2153).
    public static func echue(_ c: Commun, maintenant: Date = .now) -> Bool {
        aReverifier(valideLe: c.valideLe, tousLes: c.revoirTousLes, maintenant: maintenant)
    }

    /// Ce que dit une RANGÉE (`dirStateHtml`, A1123) : un seul état, le plus pressant. Un brouillon n'est pas en usage, son
    /// échéance ne presse personne.
    public static func rangeeEchue(_ c: Commun, maintenant: Date = .now) -> Bool { c.statut != .brouillon && echue(c, maintenant: maintenant) }

    /// `reviewFrom` : « MM/AAAA », le mois à partir duquel l'élément est à revérifier.
    public static func aPartirDe(valideLe v: String, tousLes m: Int) -> String {
        guard let x = v.firstMatch(of: mois.r), let a = Int(x.output.1), let mo = Int(x.output.2) else { return "" }
        let k = a * 12 + mo - 1 + (delais.contains(m) ? m : 24)
        return String(format: "%02d/%d", k % 12 + 1, k / 12)
    }

    /// `ctgRelire` : ce qui est « à traiter ».
    public static func aTraiter(_ c: Commun, maintenant: Date = .now) -> Bool {
        c.statut != .validee || aReverifier(valideLe: c.valideLe, tousLes: c.revoirTousLes, maintenant: maintenant)
    }
}

/// Les échéances déjà calculées : chaque rangée et chaque compte la relisaient à chaque dessin (3 ms pour 500, A2137).
private final class Echeances: @unchecked Sendable {
    static let partage = Echeances()
    private struct Cle: Hashable { let v: String, m: Int, zone: TimeZone }
    private let verrou = NSLock()
    private var par: [Cle: Date?] = [:]
    func date(_ v: String, _ m: Int, _ c: Calendar) -> Date? {
        let k = Cle(v: v, m: m, zone: c.timeZone)
        return verrou.withLock {
            if let d = par[k] { return d }
            let d = Revision.echeance(v, m, c)
            if par.count > 5000 { par = [:] }
            par[k] = .some(d)
            return d
        }
    }
}

/// Une bibliothèque de l'onglet (`bibGroups`) : Perso (clé "") puis chaque bibliothèque partagée, avec ses éléments.
public struct GroupeBibliotheque: Sendable, Identifiable, Hashable {
    public var cle: String                  // "" = Perso
    public var nom: String
    public var role: BibliothequePartagee.Role?   // nil = Perso
    public var nombre: Int
    public var aTraiter: Int
    public var id: String { cle }
    public var partagee: Bool { role != nil }
}

/// Une catégorie d'une bibliothèque (`ctgCatRows`) : id "" = « Sans catégorie ».
public struct GroupeCategorie: Sendable, Identifiable, Hashable {
    public var id: String
    public var nom: String
    public var couleur: String?
    public var nombre: Int
}

/// Un résultat de liste : l'élément, son score de recherche (0 hors recherche), son extrait.
public struct Resultat: Sendable, Identifiable {
    public var element: Element
    public var score: Int
    /// Ce que l'extrait relira : il se calcule quand sa rangée se dessine. Pour tous les résultats, il faisait l'essentiel
    /// du temps d'une lettre tapée.
    var lignes: [Recherche.Ligne] = []
    var requete = ""
    public var extrait: Recherche.Extrait? { lignes.isEmpty ? nil : Recherche.extrait(lignes, requete: requete) }
    public var id: String { element.id }
}

/// Le catalogue : filtrer, chercher, trier. PUR (testé) — l'app lui passe l'état.
public struct Catalogue: Sendable {
    public var elements: [Element]
    public var categories: [Categorie]
    public var collections: [CollectionPerso]
    public var epingles: [String]
    public var usages: [String: Rangement.Usage]

    public init(elements: [Element], categories: [Categorie] = [], collections: [CollectionPerso] = [],
                epingles: [String] = [], usages: [String: Rangement.Usage] = [:]) {
        self.elements = elements; self.categories = categories; self.collections = collections
        self.epingles = epingles; self.usages = usages
    }

    public func nomCategorie(_ id: String) -> String { categories.first { $0.id == id }?.nom ?? "" }
    public func estEpingle(_ id: String) -> Bool { epingles.contains(id) }

    /// Visibles : ni supprimés, ni dans la corbeille.
    public var visibles: [Element] { elements.filter { $0.commun.supprimeLe == nil } }

    /// `bibGroups(vis, true)` : Perso puis les bibliothèques partagées par nom, VIDES comprises (on doit pouvoir y créer).
    /// Le contenu d'une bibliothèque qu'on ne connaît plus part de l'appareil à la synchro (A2026), SAUF une modification
    /// jamais envoyée (ou une session vive) : elle reste, et ne paraît que dans « Tout » — pas de file orpheline (A2027).
    public func groupes(partagees: [BibliothequePartagee], maintenant: Date = .now) -> [GroupeBibliotheque] {
        var par: [String: [Element]] = [:]
        for e in visibles { par[e.commun.bibliotheque ?? "", default: []].append(e) }
        func g(_ cle: String, _ nom: String, _ r: BibliothequePartagee.Role?, _ l: [Element]) -> GroupeBibliotheque {
            GroupeBibliotheque(cle: cle, nom: nom, role: r, nombre: l.count,
                               aTraiter: l.filter { Revision.aTraiter($0.commun, maintenant: maintenant) }.count)
        }
        var out = [g("", "Perso", nil, par[""] ?? [])]
        let connues = Texte.trier(partagees, \.nom)
        for p in connues { out.append(g(p.id, p.nom.isEmpty ? "Bibliothèque partagée" : p.nom, p.role, par[p.id] ?? [])) }
        return out
    }

    /// `ctgCatRows` : les catégories d'une bibliothèque qui ont des éléments (la courante aussi, même vide), par nom,
    /// puis « Sans catégorie » (id "") s'il y en a — un élément rangé dans une catégorie d'un autre espace y compte,
    /// comme dans `passe`.
    public func categories(de cle: String, courante: String? = nil) -> [GroupeCategorie] {
        let l = visibles.filter { ($0.commun.bibliotheque ?? "") == cle }
        let siennes = categories.filter { ($0.bibliotheque ?? "") == cle }
        let ids = Set(siennes.map(\.id))
        var n: [String: Int] = [:]; var sans = 0
        for e in l { if ids.contains(e.commun.categorie) { n[e.commun.categorie, default: 0] += 1 } else { sans += 1 } }
        var out = siennes.filter { n[$0.id] != nil || $0.id == courante }
            .map { GroupeCategorie(id: $0.id, nom: $0.nom, couleur: $0.couleur, nombre: n[$0.id] ?? 0) }
        if sans > 0 || courante == "" { out.append(GroupeCategorie(id: "", nom: "Sans catégorie", couleur: nil, nombre: sans)) }
        return out
    }

    /// « Par catégorie » de l'accueil (A1150) : par NOM, toutes bibliothèques réunies ; `id` = le nom replié. Ce qui n'a pas
    /// de catégorie n'y est pas.
    public var categoriesParNom: [GroupeCategorie] {
        let noms = Dictionary(categories.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        var par: [String: GroupeCategorie] = [:]
        for e in visibles {
            guard let c = noms[e.commun.categorie], !c.nom.isEmpty else { continue }
            let k = Texte.replie(c.nom)
            par[k, default: GroupeCategorie(id: k, nom: c.nom, couleur: c.couleur, nombre: 0)].nombre += 1
        }
        return par.values.sorted { Texte.compare($0.nom, $1.nom) == .orderedAscending }
    }

    /// Ce que mène une de ces catégories, par titre.
    public func elements(categorieNommee cle: String) -> [Element] {
        let ids = Set(categories.filter { Texte.replie($0.nom) == cle }.map(\.id))
        return visibles.filter { ids.contains($0.commun.categorie) }.sorted { Texte.compare($0.titre, $1.titre) == .orderedAscending }
    }

    public func passe(_ e: Element, _ f: Filtre, maintenant: Date = .now) -> Bool {
        switch f.type {
        case .tout: break
        case .aides: guard e.estAide else { return false }
        case .protocoles: guard !e.estAide else { return false }
        }
        if let c = f.categorie {
            if c.isEmpty {
                // « Sans catégorie » : aucune, ou une catégorie qui n'est pas de cette bibliothèque (`ctgCatRows`).
                let k = e.commun.categorie
                if !k.isEmpty && categories.contains(where: { $0.id == k && (f.bibliotheque == nil || ($0.bibliotheque ?? "") == f.bibliotheque) }) { return false }
            } else if e.commun.categorie != c { return false }
        }
        if let l = f.bibliotheque, (e.commun.bibliotheque ?? "") != l { return false }
        if let k = f.collection {
            guard let col = collections.first(where: { $0.id == k }), col.ids.contains(e.id) else { return false }
        }
        if f.aTraiter && !Revision.aTraiter(e.commun, maintenant: maintenant) { return false }
        return true
    }

    /// `homeCmp` : épinglés d'abord, puis l'usage (en recherche seulement), puis le titre. Les clés se lisent une fois par
    /// élément et l'on trie des RANGS : un élément entier, ses étapes et ses textes, ne se déplace plus à chaque échange (A2137).
    private func ordre(_ l: [Element], scores: [Int]? = nil, tri: Tri, maintenant: Double) -> [Int] {
        struct Cle { let score: Int, epingle: Bool, usage: Double, date: String, rang: Int, i: Int }
        let ep = Set(epingles), rangs = Texte.rangs(l.map(\.titre))
        return l.indices.map { i in
            Cle(score: scores?[i] ?? 0, epingle: ep.contains(l[i].id),
                usage: scores == nil ? 0 : Double(Rangement.frequence(usages[l[i].id], maintenant: maintenant)),
                date: tri == .recentes ? l[i].commun.valideLe : "", rang: rangs[i], i: i)
        }.sorted { a, b in
            if a.score != b.score { return a.score > b.score }
            if a.epingle != b.epingle { return a.epingle }
            if a.usage != b.usage { return a.usage > b.usage }
            if a.date != b.date { return b.date.compare(a.date) == .orderedAscending }
            return a.rang != b.rang ? a.rang < b.rang : a.i < b.i
        }.map(\.i)
    }

    public func meule(_ e: Element) -> String {
        MeulesPretes.partagees.prete(e, categorie: nomCategorie(e.commun.categorie)).meule
    }

    /// Préparer ce que la recherche lira, hors du fil principal et sans presser : à 300 longs protocoles, la première lettre
    /// tapée gelait l'écran plusieurs secondes.
    public func preparer() async {
        let t = Task.detached(priority: .utility) {
            for e in visibles {
                if Task.isCancelled { return }
                // Les chaînes de passage du système partent à chaque élément, au lieu de s'empiler jusqu'à la fin.
                #if canImport(ObjectiveC)
                autoreleasepool { _ = meule(e) }
                #else
                _ = meule(e)
                #endif
            }
            // Une recherche à blanc : les types et les expressions que Swift prépare à leur premier usage (une seconde
            // mesurée à la première lettre tapée, A2119), et le vocabulaire des corrections.
            guard !Task.isCancelled, let t = visibles.first?.titre else { return }
            _ = liste(requete: t).first?.extrait
            _ = correction(t)
        }
        await withTaskCancellationHandler { await t.value } onCancel: { t.cancel() }
    }

    /// La liste montrée. Avec une requête : seuls les éléments qui portent chaque terme, classés
    /// par pertinence (l'épingle et l'usage ne font que départager, A735), chacun avec son extrait.
    public func liste(_ f: Filtre = Filtre(), tri: Tri = .alphabetique, requete: String = "",
                      maintenant: Date = .now) -> [Resultat] {
        let ms = maintenant.timeIntervalSince1970 * 1000
        let base = visibles.filter { passe($0, f, maintenant: maintenant) }
        let T = Recherche.termes(requete)
        guard !T.isEmpty else {
            return ordre(base, tri: tri, maintenant: ms).map { Resultat(element: base[$0], score: 0) }
        }
        MeulesPretes.partagees.menage(elements)
        let trouves = base.compactMap { e -> Resultat? in
            let prete = MeulesPretes.partagees.prete(e, categorie: nomCategorie(e.commun.categorie)), h = prete.meule
            guard Recherche.correspond(h, T) else { return nil }
            let c = e.commun
            let s = Recherche.score(titre: c.titre, code: c.code, discriminant: c.discriminant,
                                    categorie: nomCategorie(c.categorie), requete: requete, meule: h)
            return Resultat(element: e, score: s, lignes: prete.lignes, requete: requete)
        }
        return ordre(trouves.map(\.element), scores: trouves.map(\.score), tri: tri, maintenant: ms).map { trouves[$0] }
    }

    /// Une recherche sans résultat propose une requête corrigée (jamais appliquée au champ).
    public func correction(_ requete: String, filtre f: Filtre = Filtre()) -> String? {
        let els = visibles.filter { passe($0, f) }
        let v = Recherche.vocabulaire(els.flatMap { [$0.titre, $0.commun.code, $0.commun.discriminant] } + categories.map(\.nom))
        let c = MeulesPretes.partagees.vocabulaire(els) { Recherche.vocabulaireDuContenu(els.map(meule)) }
        return Recherche.corriger(requete, vocabulaire: v, contenu: c)
    }

    /// L’Accès direct : les épinglés, dans l’ordre de l’épinglage, sans les supprimés (un brouillon ne
    /// s’épingle pas, mais un élément repassé en brouillon reste désépinglable).
    public var accesDirect: [Element] {
        let par = Dictionary(visibles.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        return epingles.compactMap { par[$0] }
    }

    /// Les éléments ouverts le plus récemment (le bas du lanceur, A606) : 5 au plus.
    public func recents(_ n: Int = 5) -> [Element] {
        let par = Dictionary(visibles.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        return usages.filter { $0.value.t > 0 && par[$0.key] != nil }
            .sorted { $0.value.t > $1.value.t }.prefix(n).compactMap { par[$0.key] }
    }

    /// Les éléments d'une collection qui existent (les autres sont « indisponibles »).
    public func elements(de c: CollectionPerso) -> [Element] {
        let par = Dictionary(visibles.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        return c.ids.compactMap { par[$0] }
    }

    /// Les groupes par catégorie, dans l'ordre alphabétique des noms ; « Sans catégorie » à la fin.
    public func parCategorie(_ r: [Resultat]) -> [(categorie: Categorie?, resultats: [Resultat])] {
        var g: [String: [Resultat]] = [:]
        for x in r { g[x.element.commun.categorie, default: []].append(x) }
        var out: [(Categorie?, [Resultat])] = Texte.trier(categories, \.nom)
            .compactMap { c in g[c.id].map { (c, $0) } }
        let connues = Set(categories.map(\.id))
        let orphelins = g.filter { !connues.contains($0.key) }.flatMap(\.value)
        if !orphelins.isEmpty { out.append((nil, orphelins)) }
        return out
    }
}
