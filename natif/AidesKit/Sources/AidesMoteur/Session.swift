import Foundation
import AidesModele

/// L'état VIVANT d'une aide utilisée en crise : où l'on est, ce qui est coché, les compteurs,
/// les minuteurs, le journal des actions horodatées.
///
/// Un type valeur sans horloge interne : chaque geste reçoit l'heure `t`. Le moteur est ainsi
/// déterministe, testable à la milliseconde, et le même sur l'iPhone, le Mac et la montre —
/// l'interface ne fait que l'appeler et le peindre. Rien ici ne calcule ni ne recommande : le
/// moteur recopie la structure écrite par l'auteur (statut non-dispositif-médical, § 2).
public struct Session: Sendable, Hashable, Identifiable, Codable {
    public var id: String
    public var aideId: String
    public var aideTitre: String
    public var nom: String
    public var debut: Date
    public var enregistreeLe: Date
    /// Un exercice : répétition sans patient, aucune trace clinique (A963).
    public var exercice: Bool
    /// La révision de l'aide lue pendant le soin (`aidRev` = `updatedAt`, en ms ; 0 = inconnue).
    public var revisionAide: Double
    /// La fin de la session (« Terminer »), nil tant qu'elle est vive.
    public var finLe: Date?
    /// Le texte de chaque étape cochée, archivé au geste (`stepTexts`) : le compte rendu dit ce qui a réellement été
    /// fait, même si l'aide a été modifiée depuis.
    public internal(set) var textesEtapes: [String: EtapeArchivee]

    /// Le chemin parcouru : chaque passage sur un bloc a son numéro de visite (`navSeq`), si bien
    /// qu'un bloc revu dans une boucle a des cases neuves sans effacer celles d'avant.
    public internal(set) var chemin: [Passage]
    /// Cases cochées, par clé `seq:idBloc:index` (format de la PWA).
    public internal(set) var coches: Set<String>
    public internal(set) var compteurs: [String: Int]
    public internal(set) var minuteurs: [String: EtatMinuteur]
    public internal(set) var journal: [Evenement]
    /// Les points de retour des complications « à tout moment » ouvertes (la plus récente en dernier).
    public internal(set) var retours: [Passage]
    /// L'ancre d'un passage d'EXCURSION (`cxBack`, A333) : visite du premier bloc d'une complication → bloc d'où l'on
    /// venait. Le fil y lit « Reprendre n » et saute ces passages pour dire si une décision a été répondue.
    public internal(set) var ancres: [Int: String] = [:]
    /// L'état d'avant d'un minuteur relancé par une coche, rendu si la coche est défaite dans les 10 s (`linkGrace`,
    /// A377, A440), par clé de coche.
    private var grace: [String: Grace]
    /// Les minuteurs de BLOC armés à l'entrée, et leur bloc (`linkArm`) : on les arrête quand on quitte leur boucle.
    private var armes: [String: String]
    var prochaineVisite: Int
    /// « Terminer l'algorithme ✓ » (`flowEnded`) : le dernier bloc est fait, la session reste ouverte pour la
    /// surveillance. Retombe dès qu'on entre dans un autre bloc.
    public internal(set) var algorithmeTermine: Bool = false
    /// « Relire à voix haute » (Do-Verify, v4.11.0 de la PWA) : la trace de la passe, par clé de coche — `verified`
    /// (« ✓✓ constaté ») et `vgaps` (« △ écart »). Un écart ne décoche jamais : la coche reste la trace de l'exécution.
    public internal(set) var verifiees: [String: Date] = [:]
    public internal(set) var ecarts: [String: Date] = [:]
    /// Les coches posées par « Constaté ✓ » sans effet de lien (`ckNoLink`, A711) : les décocher ne retire rien du
    /// compteur lié, puisqu'elles n'y ont rien ajouté.
    var sansLien: Set<String> = []
    /// Les minuteurs et compteurs ajoutés pendant la session (voir `AdHoc`).
    public internal(set) var adHoc = AdHoc()

    /// Le délai pendant lequel décocher rend le minuteur à son état d'avant (`LINK_GRACE_MS`).
    public static let delaiDeGrace: TimeInterval = 10

    struct Grace: Sendable, Hashable, Codable {
        var t: Date
        var minuteur: String
        var avant: EtatMinuteur
        var arme: String?          // le bloc qui avait armé ce minuteur, rendu avec lui
    }

    public struct EtapeArchivee: Sendable, Hashable, Codable {
        public var bloc: String
        public var texte: String
    }

    public struct Passage: Sendable, Hashable, Codable {
        public var bloc: String
        public var visite: Int
        public init(bloc: String, visite: Int) { self.bloc = bloc; self.visite = visite }
    }

    public init(aide: Aide, nom: String = "", exercice: Bool = false, debut t: Date) {
        id = Identifiant.nouveau(exercice ? "x" : "s")
        aideId = aide.id
        aideTitre = aide.titre
        self.nom = nom
        debut = t
        enregistreeLe = t
        self.exercice = exercice
        revisionAide = aide.commun.modifieLe
        finLe = nil
        textesEtapes = [:]
        chemin = []
        coches = []
        compteurs = Dictionary(aide.compteurs.map { ($0.id, $0.depart) }, uniquingKeysWith: { a, _ in a })
        minuteurs = Dictionary(aide.minuteurs.map { ($0.id, EtatMinuteur()) }, uniquingKeysWith: { a, _ in a })
        journal = []
        retours = []
        grace = [:]
        armes = [:]
        prochaineVisite = 1
        if let d = aide.depart { entrer(d, aide: aide, t: t) }
    }

    /// Une session VIERGE, à remplir champ par champ (relecture d'un enregistrement de la PWA, `Historique.swift`).
    init(vierge id: String, aideId: String, debut t: Date) {
        self.id = id; self.aideId = aideId; aideTitre = ""; nom = ""; debut = t; enregistreeLe = t
        exercice = false; revisionAide = 0; finLe = nil; textesEtapes = [:]; chemin = []; coches = []
        compteurs = [:]; minuteurs = [:]; journal = []; retours = []; grace = [:]; armes = [:]; prochaineVisite = 1
    }

    enum CodingKeys: String, CodingKey {
        case id, aideId, aideTitre, nom, debut, enregistreeLe, exercice, revisionAide, finLe, textesEtapes
        case chemin, coches, compteurs, minuteurs, journal, retours, ancres, grace, armes, prochaineVisite, algorithmeTermine
        case verifiees, ecarts, sansLien, adHoc
    }

    /// Une session enregistrée par une version antérieure se relit : tout champ ajouté depuis a sa valeur par défaut.
    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        aideId = try c.decode(String.self, forKey: .aideId)
        aideTitre = try c.decodeIfPresent(String.self, forKey: .aideTitre) ?? ""
        nom = try c.decodeIfPresent(String.self, forKey: .nom) ?? ""
        debut = try c.decode(Date.self, forKey: .debut)
        enregistreeLe = try c.decodeIfPresent(Date.self, forKey: .enregistreeLe) ?? debut
        exercice = try c.decodeIfPresent(Bool.self, forKey: .exercice) ?? false
        revisionAide = try c.decodeIfPresent(Double.self, forKey: .revisionAide) ?? 0
        finLe = try c.decodeIfPresent(Date.self, forKey: .finLe)
        textesEtapes = try c.decodeIfPresent([String: EtapeArchivee].self, forKey: .textesEtapes) ?? [:]
        chemin = try c.decodeIfPresent([Passage].self, forKey: .chemin) ?? []
        coches = try c.decodeIfPresent(Set<String>.self, forKey: .coches) ?? []
        compteurs = try c.decodeIfPresent([String: Int].self, forKey: .compteurs) ?? [:]
        minuteurs = try c.decodeIfPresent([String: EtatMinuteur].self, forKey: .minuteurs) ?? [:]
        journal = try c.decodeIfPresent([Evenement].self, forKey: .journal) ?? []
        retours = try c.decodeIfPresent([Passage].self, forKey: .retours) ?? []
        ancres = try c.decodeIfPresent([Int: String].self, forKey: .ancres) ?? [:]
        grace = try c.decodeIfPresent([String: Grace].self, forKey: .grace) ?? [:]
        armes = try c.decodeIfPresent([String: String].self, forKey: .armes) ?? [:]
        prochaineVisite = try c.decodeIfPresent(Int.self, forKey: .prochaineVisite) ?? ((chemin.map(\.visite).max() ?? 0) + 1)
        algorithmeTermine = try c.decodeIfPresent(Bool.self, forKey: .algorithmeTermine) ?? false
        verifiees = try c.decodeIfPresent([String: Date].self, forKey: .verifiees) ?? [:]
        ecarts = try c.decodeIfPresent([String: Date].self, forKey: .ecarts) ?? [:]
        sansLien = try c.decodeIfPresent(Set<String>.self, forKey: .sansLien) ?? []
        adHoc = try c.decodeIfPresent(AdHoc.self, forKey: .adHoc) ?? AdHoc()
    }

    // MARK: - Où l'on est

    public var passageCourant: Passage? { chemin.last }
    public func blocCourant(_ aide: Aide) -> Bloc? { aide.bloc(chemin.last?.bloc) }
    public var dansUneComplication: Bool { !retours.isEmpty }

    /// Nombre de passages déjà faits sur un bloc (jalons « au n-ième passage »).
    public func passages(sur bloc: String) -> Int { chemin.filter { $0.bloc == bloc }.count }

    // MARK: - Cocher

    public static func cle(_ p: Passage, _ index: Int) -> String { "\(p.visite):\(p.bloc):\(index)" }

    public func estCochee(_ index: Int, dans p: Passage? = nil) -> Bool {
        guard let p = p ?? chemin.last else { return false }
        return coches.contains(Self.cle(p, index))
    }

    /// Coche ou décoche l'étape `index` du bloc courant (`applyCheck` puis `linkOnCheck`, A377, A440).
    ///
    /// La coche d'une étape qui LANCE un minuteur le relance depuis zéro ; celle qui COMPTE un geste ajoute un au
    /// compteur, pose son repère au journal et relance le minuteur que le compteur relance. Décocher défait le compte
    /// (le repère est barré, jamais effacé) et, dans les 10 s, rend au minuteur son état d'avant. Une coche n'est pas
    /// un repère du journal : elle vit dans les cases, comme dans la PWA.
    @discardableResult
    public mutating func basculer(_ index: Int, aide: Aide, t: Date) -> Bool {
        guard let p = chemin.last, let bloc = aide.bloc(p.bloc), bloc.nature != .decision else { return false }
        let items = aide.items(du: bloc)
        guard items.indices.contains(index) else { return false }
        let k = Self.cle(p, index)
        let it = items[index]
        enregistreeLe = t
        if coches.contains(k) {
            coches.remove(k)
            decocher(it, cle: k, aide: aide, t: t)
            return false
        }
        coches.insert(k)
        textesEtapes[k] = EtapeArchivee(bloc: bloc.titre.isEmpty ? "Étapes" : bloc.titre, texte: Etape.texte(it))
        if let m = it.lance, minuteurs[m] != nil {
            grace[k] = Grace(t: t, minuteur: m, avant: minuteurs[m]!, arme: armes[m])
            relancer(m, t: t)
            armes[m] = nil   // lancé par un geste, plus par son bloc (`linkArm(…, '')`) : quitter la boucle ne l'arrête plus (A2084)
        } else if let id = it.compte, let c = aide.compteurs.first(where: { $0.id == id }) {
            if !c.relance.isEmpty, let avant = minuteurs[c.relance] { grace[k] = Grace(t: t, minuteur: c.relance, avant: avant) }
            incrementer(id, aide: aide, t: t, coche: k)
        }
        return true
    }

    mutating func decocher(_ it: Item, cle k: String, aide: Aide, t: Date) {
        var rendu = false
        if let g = grace.removeValue(forKey: k), t.timeIntervalSince(g.t) < Self.delaiDeGrace, minuteurs[g.minuteur] != nil {
            minuteurs[g.minuteur] = g.avant
            rendu = true
            if it.lance != nil { armes[g.minuteur] = g.arme }
        }
        if sansLien.remove(k) != nil { return }
        guard it.lance == nil, let id = it.compte, let c = aide.compteurs.first(where: { $0.id == id }) else { return }
        // Son repère a déjà été retiré du journal (et la case est revenue par le partage) : le compte est déjà rendu.
        let siens = journal.filter { $0.coche == k && $0.ref == .compteur(id) }
        if !siens.isEmpty, siens.allSatisfy({ $0.annuleLe != nil }) { return }
        let avant = compteurs[id] ?? c.depart
        compteurs[id] = Swift.max(0, avant - c.pas)
        // Le repère de cette coche ; repli : le dernier repère vivant à cette valeur.
        let vivants = journal.indices.reversed().filter { journal[$0].annuleLe == nil && journal[$0].ref == .compteur(id) }
        if let i = vivants.first(where: { journal[$0].coche == k }) ?? vivants.first(where: { journal[$0].valeur == avant }) {
            journal[i].annuleLe = t
            // A2128 : passé dix secondes, le minuteur courait toujours depuis un geste qui n'a pas eu lieu (« Pas encore », puis
            // « Délai écoulé »). Il revient au geste qui reste, comme quand on retire la ligne du journal (A1196) ; relancé
            // ou mis en pause à la main depuis, il n'est pas touché.
            if !rendu, courtDepuis(i, compteur: c, aide: aide) { recaler(i, compteur: c, aide: aide, t: t, sien: true) }
        }
    }

    /// Le minuteur que ce compteur relance court-il (ou s'est-il arrêté) depuis CE geste ? Corriger son heure ne déplace pas le
    /// minuteur, mais un retour depuis un autre geste le pose à l'heure corrigée : les deux heures sont les siennes (A2133, A2134).
    /// Échu, sans heure d'arrêt (A1549) : le sien.
    private func courtDepuis(_ i: Int, compteur c: Compteur, aide: Aide) -> Bool {
        guard let m = minuteurs[c.relance], let def = aide.minuteurs.first(where: { $0.id == c.relance }) else { return false }
        let periode = Double(def.secondes), heures = [journal[i].t, journal[i].tOrigine ?? journal[i].t]
        let depart = m.enMarche ? m.depuis?.addingTimeInterval(-m.ecouleMs / 1000)
            : m.ecouleMs >= periode * 1000 ? m.arreteDepuis?.addingTimeInterval(-periode) ?? heures[0] : nil
        guard let depart else { return false }
        return heures.contains { abs(depart.timeIntervalSince($0)) < 1 }
    }

    /// Étapes cochées / étapes du bloc courant.
    public func progression(_ aide: Aide) -> (faites: Int, total: Int) {
        guard let p = chemin.last, let b = aide.bloc(p.bloc), b.nature != .decision else { return (0, 0) }
        let n = aide.items(du: b).count
        return ((0..<n).filter { coches.contains(Self.cle(p, $0)) }.count, n)
    }

    // MARK: - Avancer

    /// « Continuer » : le bloc suivant écrit par l'auteur. Rien s'il n'y en a pas.
    @discardableResult
    public mutating func continuer(aide: Aide, t: Date) -> Bool {
        guard let b = blocCourant(aide), b.nature == .faire, let s = b.suivant, aide.bloc(s) != nil else {
            // Fin d'une complication : on revient où l'on était.
            if let b = blocCourant(aide), b.suivant == nil, !retours.isEmpty { return reprendre(aide: aide, t: t) }
            return false
        }
        quitterLesBoucles(vers: s, aide: aide, t: t)
        entrer(s, aide: aide, t: t)
        return true
    }

    /// « Terminer l'algorithme ✓ » : sur un bloc final, hors complication, toutes les étapes nécessaires faites
    /// (`data-ovend`). Rien n'est fermé : minuteurs et compteurs continuent, la session reste à terminer.
    @discardableResult
    public mutating func terminerAlgorithme(aide: Aide, t: Date) -> Bool {
        guard let b = blocCourant(aide), b.nature != .decision, b.suivant == nil, retours.isEmpty,
              restantes(aide) == 0, !algorithmeTermine else { return false }
        algorithmeTermine = true
        enregistreeLe = t
        return true
    }

    /// Répondre à une décision.
    @discardableResult
    public mutating func choisir(_ option: Int, aide: Aide, t: Date) -> Bool {
        guard let b = blocCourant(aide), b.nature == .decision, let opts = b.options, opts.indices.contains(option),
              let cible = opts[option].cible, aide.bloc(cible) != nil else { return false }
        noter(.decision(bloc: b.id, option: option), t: t)
        quitterLesBoucles(vers: cible, aide: aide, t: t)
        entrer(cible, aide: aide, t: t)
        return true
    }

    /// Entrer dans une complication « à tout moment » : on garde le passage interrompu.
    @discardableResult
    public mutating func ouvrirComplication(_ cible: String, aide: Aide, t: Date) -> Bool {
        // On y est déjà (A918 : la rangée « ICI », inerte) : rien. La rouvrir empilait un second passage vide, et il
        // fallait deux « Reprendre » pour revenir (essai iPhone). Avancé d'un bloc DANS la complication, on n'y est plus :
        // elle se rouvre, comme dans la PWA (`curId === target` seulement).
        guard aide.excursions.contains(where: { $0.cible == cible }), aide.bloc(cible) != nil, let p = chemin.last,
              p.bloc != cible else { return false }
        retours.append(p)
        noter(.complication(cible: cible), t: t, bloc: p.bloc)
        entrer(cible, aide: aide, t: t)
        if p.bloc != cible, let v = chemin.last?.visite { ancres[v] = p.bloc }
        return true
    }

    /// « Reprendre » : retour au passage interrompu par la dernière complication (`cxResume` → `navRestore`, A333).
    /// On REVIENT sur ce passage — même visite, mêmes coches — et il redevient le bout du fil ; la carte ⚡ reste juste
    /// avant lui. Rien ne repart : ni le minuteur du bloc, ni ceux des étapes déjà cochées. Un passage neuf seulement si
    /// l'ancien est introuvable. Avant, `entrer` créait un passage neuf : les coches du bloc interrompu disparaissaient
    /// (« passage 2 », 1/16 → 0/16) et l'ancien restait derrière, « pas terminé » (essai iPhone).
    @discardableResult
    public mutating func reprendre(aide: Aide, t: Date) -> Bool {
        guard let r = retours.popLast() else { return false }
        if let k = chemin.lastIndex(of: r), k < chemin.count - 1 {
            chemin.append(chemin.remove(at: k))
            algorithmeTermine = false
            enregistreeLe = t
        } else if chemin.last != r {
            entrer(r.bloc, aide: aide, t: t)
        }
        return true
    }

    /// « Aller à ce bloc » depuis l'aperçu (`peekGo`, A1207) : un passage de plus au bout du fil, comme une réponse.
    /// Rien pour le bloc courant, une revue ou un bloc inconnu.
    @discardableResult
    public mutating func allerA(_ bloc: String, aide: Aide, t: Date) -> Bool {
        guard let b = aide.bloc(bloc), b.nature != .revue, passageCourant?.bloc != bloc else { return false }
        // Une complication rejointe par son aperçu s'ouvre comme par la touche ⚡ : le passage interrompu est gardé
        // et « Reprendre » y ramène (A1538, les deux apps). Une SUITE DIRECTE du bloc en cours (`blkSucc` : son suivant,
        // les réponses d'une décision) reste une avancée ordinaire, même listée aussi en complication (`peekEstCx`).
        let ici = passageCourant.flatMap { aide.bloc($0.bloc) }
        let suites: [String] = ici.map { $0.nature == .decision ? ($0.options ?? []).compactMap(\.cible) : ($0.suivant.map { [$0] } ?? []) } ?? []
        if aide.excursions.contains(where: { $0.cible == bloc }) && !suites.contains(bloc) { return ouvrirComplication(bloc, aide: aide, t: t) }
        aller(bloc, aide: aide, t: t)
        return true
    }

    /// `hasFlow` : plus d'un bloc, ou une décision.
    public static func aUnParcours(_ aide: Aide) -> Bool { aide.blocs.count > 1 || aide.blocs.contains { $0.nature == .decision } }

    /// « Recommencer le parcours » (`restartCourse`) : le chemin parcouru s'efface, on rentre dans le bloc de départ. L'heure
    /// de la session, les compteurs, les minuteurs et le journal restent ; les numéros de visite continuent, donc aucune
    /// coche d'avant ne revient sur un passage neuf. Seul le minuteur du bloc de départ repart, comme à toute entrée (A377).
    public mutating func recommencer(aide: Aide, t: Date) {
        guard let d = aide.depart, aide.bloc(d) != nil else { return }
        chemin = []; retours = []; ancres = [:]
        aller(d, aide: aide, t: t)
    }

    /// Le bouton d'arrêt d'un cycle (« RACS », A1180, A1185) : note l'heure, arrête le minuteur et, si l'auteur l'a écrit
    /// (`haltTo`), mène à ce bloc comme une réponse à la décision — un passage de plus au bout du fil.
    public mutating func arreterCycle(_ minuteur: String, aide: Aide, t: Date) {
        guard let def = aide.minuteurs.first(where: { $0.id == minuteur }), def.arret != nil else { return }
        noter(.arretCycle(minuteur: minuteur), t: t)
        pause(minuteur, t: t)
        if let to = def.arretVers, let b = aide.bloc(to), b.nature != .revue, passageCourant?.bloc != to { aller(to, aide: aide, t: t) }
    }

    /// La reprise d'un cycle arrêté (« Nouvel arrêt ») : note l'heure, le cycle repart, un de plus. Si l'on est encore
    /// sur le bloc de l'arrêt, mène à `resumeTo`, à défaut au bloc d'où l'on venait.
    public mutating func reprendreCycle(_ minuteur: String, aide: Aide, t: Date) {
        guard let def = aide.minuteurs.first(where: { $0.id == minuteur }), def.arret != nil else { return }
        noter(.repriseCycle(minuteur: minuteur), t: t)
        minuteurs[minuteur]?.cycles += 1
        relancer(minuteur, t: t)
        guard let to = def.arretVers, aide.bloc(to) != nil, passageCourant?.bloc == to else { return }
        let ok: (String?) -> String? = { id in id.flatMap { aide.bloc($0) }.flatMap { $0.nature != .revue ? $0.id : nil } }
        let precedent = chemin.count >= 2 ? chemin[chemin.count - 2].bloc : nil
        if let va = ok(def.repriseVers) ?? ok(precedent) { aller(va, aide: aide, t: t) }
    }

    /// `tmHalted` : le cycle est arrêté par « RACS » — le dernier repère d'arrêt ou de reprise vivant est un arrêt, et le
    /// minuteur ne tourne pas. Retirer le repère défait donc l'état.
    public func cycleArrete(_ minuteur: String, aide: Aide) -> Bool {
        guard aide.minuteurs.first(where: { $0.id == minuteur })?.arret != nil, minuteurs[minuteur]?.enMarche == false else { return false }
        let dernier = journal.last { e in
            guard e.annuleLe == nil else { return false }
            switch e.ref { case .arretCycle(let m), .repriseCycle(let m): return m == minuteur; default: return false }
        }
        if case .arretCycle = dernier?.ref { return true }
        return false
    }

    /// La dernière reprise du cycle (« Nouvel arrêt à 10:19:58 », tête de la Conduite).
    public func derniereReprise(_ minuteur: String) -> Date? {
        let dernier = journal.last { e in
            guard e.annuleLe == nil else { return false }
            switch e.ref { case .arretCycle(let m), .repriseCycle(let m): return m == minuteur; default: return false }
        }
        if case .repriseCycle = dernier?.ref { return dernier?.t }
        return nil
    }

    /// « Cycle suivant » : un cycle de plus, le minuteur repart de zéro.
    public mutating func cycleSuivant(_ minuteur: String, t: Date) {
        guard minuteurs[minuteur] != nil else { return }
        minuteurs[minuteur]?.cycles += 1
        relancer(minuteur, t: t)
    }

    /// Une porte de conduite (`linkEnter` puis `navAdvance`) : on quitte les boucles, on entre.
    private mutating func aller(_ bloc: String, aide: Aide, t: Date) {
        quitterLesBoucles(vers: bloc, aide: aide, t: t)
        entrer(bloc, aide: aide, t: t)
    }

    private mutating func entrer(_ bloc: String, aide: Aide, t: Date) {
        algorithmeTermine = false
        chemin.append(Passage(bloc: bloc, visite: prochaineVisite))
        prochaineVisite += 1
        // Le bloc MINUTE à chaque entrée (A377) : son minuteur repart de zéro.
        if let m = aide.bloc(bloc)?.minuteur, minuteurs[m] != nil { relancer(m, t: t); armes[m] = bloc }
        enregistreeLe = t
    }

    /// `loopExitStops` : en allant vers `cible`, on arrête le minuteur d'un bloc qui boucle et qu'on ne peut plus
    /// atteindre — on a quitté sa boucle. Échu, il se tait (l'alarme n'a plus d'objet).
    private mutating func quitterLesBoucles(vers cible: String, aide: Aide, t: Date) {
        guard !armes.isEmpty else { return }
        let vus = Self.atteints(depuis: cible, aide: aide)
        for (m, b) in armes where !vus.contains(b) && Self.dansUneBoucle(b, aide: aide) {
            if minuteurs[m]?.enMarche == true { pause(m, t: t) } else { minuteurs[m]?.vu = true }
            armes[m] = nil
        }
    }

    static func successeurs(_ id: String, aide: Aide) -> [String] {
        guard let b = aide.bloc(id) else { return [] }
        if b.nature == .decision { return (b.options ?? []).compactMap(\.cible).filter { aide.bloc($0) != nil } }
        return b.suivant.flatMap { aide.bloc($0) != nil ? [$0] : nil } ?? []
    }

    /// `blkReach` : les blocs atteignables depuis `id`, lui compris.
    static func atteints(depuis id: String, aide: Aide) -> Set<String> {
        var vus = Set<String>(), pile = [id]
        while let x = pile.popLast() { if vus.insert(x).inserted { pile += successeurs(x, aide: aide) } }
        return vus
    }

    /// `blkInLoop`.
    public static func dansUneBoucle(_ id: String, aide: Aide) -> Bool {
        successeurs(id, aide: aide).contains { atteints(depuis: $0, aide: aide).contains(id) }
    }

    // MARK: - Jalons

    /// Les jalons atteints sur le bloc courant (au n-ième passage, ou au compte d'un compteur).
    public func jalonsAtteints(_ aide: Aide) -> [Jalon] {
        guard let b = blocCourant(aide) else { return [] }
        return b.jalons.filter { j in
            switch j.mesure {
            case .passage: return passages(sur: b.id) >= j.n
            case .compte: return (compteurs[j.compteur] ?? 0) >= j.n
            }
        }
    }

    /// Les jalons de l'aide, avec où l'on en est (la ligne « Jalons » de la Conduite : « ○○● 1/3 ») — recopie de la
    /// règle écrite par l'auteur et d'un compte, jamais une déduction (§ 2).
    public struct JalonSuivi: Sendable, Hashable, Identifiable {
        public var id: String
        public var jalon: Jalon
        public var valeur: Int
        public var atteint: Bool { valeur >= jalon.n }
    }

    public func jalonsSuivis(_ aide: Aide) -> [JalonSuivi] {
        var vus = Set<String>(), out: [JalonSuivi] = []
        for b in aide.blocs {
            for (k, j) in b.jalons.enumerated() {
                let v = j.mesure == .compte ? (compteurs[j.compteur] ?? 0) : passages(sur: b.id)
                let cle = j.mesure == .compte ? "c:\(j.compteur):\(j.n):\(j.texte)" : "p:\(b.id):\(k)"
                if vus.insert(cle).inserted { out.append(JalonSuivi(id: cle, jalon: j, valeur: v)) }
            }
        }
        return out
    }

    // MARK: - Compteurs

    /// Le « ＋ » d'un compteur (`cnBump`) : le compte, son repère au journal, et la relance de son minuteur.
    public mutating func incrementer(_ id: String, aide: Aide, t: Date) { incrementer(id, aide: aide, t: t, coche: nil) }

    private mutating func incrementer(_ id: String, aide: Aide, t: Date, coche: String?) {
        guard let c = aide.compteurs.first(where: { $0.id == id }) else { return }
        compteurs[id, default: c.depart] += c.pas
        journal.append(Evenement(id: Identifiant.nouveau("e"), t: t, ref: .compteur(id), coche: coche, valeur: compteurs[id]))
        enregistreeLe = t
        if !c.relance.isEmpty, minuteurs[c.relance] != nil { relancer(c.relance, t: t) }
    }

    public mutating func decrementer(_ id: String, aide: Aide) {
        guard let c = aide.compteurs.first(where: { $0.id == id }) else { return }
        compteurs[id] = Swift.max(0, (compteurs[id] ?? c.depart) - c.pas)
    }

    // MARK: - Minuteurs

    public mutating func demarrer(_ id: String, t: Date) {
        guard var m = minuteurs[id], !m.enMarche else { return }
        m.enMarche = true; m.depuis = t; m.arreteDepuis = nil; m.vu = false   // `t.ack=false` : l'échéance suivante redemande « Vu »
        if m.premierLancement == nil { m.premierLancement = t }
        minuteurs[id] = m
    }

    public mutating func pause(_ id: String, t: Date) {
        guard var m = minuteurs[id], m.enMarche, let d = m.depuis else { return }
        m.ecouleMs += t.timeIntervalSince(d) * 1000
        m.enMarche = false; m.depuis = nil; m.arreteDepuis = t; m.vu = false
        minuteurs[id] = m
    }

    /// « ✓ Vu » : l'échéance d'un minuteur est acquittée, son alarme se tait.
    public mutating func acquitter(_ id: String) { minuteurs[id]?.vu = true }

    /// `tmRestart` : relancer depuis zéro, même s'il tournait.
    public mutating func relancer(_ id: String, t: Date) {
        guard var m = minuteurs[id] else { return }
        m.ecouleMs = 0; m.enMarche = true; m.depuis = t; m.arreteDepuis = nil; m.vu = false; m.toursSeuls = nil
        if m.premierLancement == nil { m.premierLancement = t }
        minuteurs[id] = m
    }

    /// `resetTimer` : arrêté, à zéro, sans trace de l'échéance d'avant.
    public mutating func remettre(_ id: String) {
        guard var m = minuteurs[id] else { return }
        m.ecouleMs = 0; m.enMarche = false; m.depuis = nil; m.arreteDepuis = nil; m.vu = false; m.toursSeuls = nil   // `cycles` reste : il nomme les échéances (alarmes, plan)
        minuteurs[id] = m
    }

    /// Fait avancer les minuteurs jusqu'à `t` : un cycle qui boucle compte un cycle et repart ;
    /// un cycle simple s'arrête à son échéance et reste ÉCHU. Rend les minuteurs arrivés à échéance
    /// pendant ce pas (pour l'alarme). L'interface l'appelle à chaque image ; la montre aussi.
    @discardableResult
    public mutating func avancer(aide: Aide, t: Date) -> [String] {
        var echus: [String] = []
        for def in aide.minuteurs where def.nature == .cycle && def.secondes > 0 {
            guard var m = minuteurs[def.id], m.enMarche, let d = m.depuis else { continue }
            let periode = Double(def.secondes) * 1000
            var e = m.ecouleMs + t.timeIntervalSince(d) * 1000
            guard e >= periode else {
                if def.boucle, m.noterDebut(periode: Double(def.secondes)) { minuteurs[def.id] = m }
                continue
            }
            echus.append(def.id)
            if def.boucle {
                // Borné : un temps ou un départ démesuré, relu d'un fichier ou reçu d'un appareil, arrêterait l'app ici.
                let n = Int(min(e / periode, 1_000_000))
                m.cycles += n
                m.toursSeuls = Swift.min(1_000_000, (m.toursSeuls ?? 0) + n)
                e = e.isFinite ? max(0, n == 1_000_000 ? e.truncatingRemainder(dividingBy: periode) : e - Double(n) * periode) : 0
                m.ecouleMs = e; m.depuis = t
                m.noterDebut(periode: Double(def.secondes))
            } else {
                // A1549 (PWA v6.67.1) : l'arrêt se date de l'ÉCHÉANCE, pas du pas qui la constate — une app suspendue
                // qui revient plus tard raccourcissait « arrêté depuis ».
                let echeance = d.addingTimeInterval((periode - m.ecouleMs) / 1000)
                m.ecouleMs = periode; m.enMarche = false; m.depuis = nil; m.arreteDepuis = echeance
                m.cycles += 1
            }
            minuteurs[def.id] = m
        }
        return echus
    }

    /// L'empreinte de l'état d'un minuteur, telle qu'un geste distant l'a vue (A2021). Elle ne bouge pas quand l'horloge
    /// fait seulement avancer un cycle qui boucle (le départ recule d'une période, le compte de cycles monte d'un) : elle
    /// change quand quelqu'un a lancé, arrêté, remis, relancé ou acquitté. Arrondie au centième de seconde.
    public func empreinte(minuteur id: String, aide: Aide) -> String {
        guard let m = minuteurs[id] else { return "-" }
        let per = Double(aide.minuteurs.first { $0.id == id }.map { $0.nature == .cycle && $0.boucle ? $0.secondes : 0 } ?? 0) * 1000
        func c(_ x: Double) -> Int64 { x.isFinite ? Int64((min(max(x, -1e15), 1e15) / 10).rounded()) : 0 }
        let vu = m.vu ? "v" : ""
        if m.enMarche, let d = m.depuis {
            return "m\(c(d.timeIntervalSince1970 * 1000 - m.ecouleMs - Double(m.cycles) * per))" + vu
        }
        return "a\(c(m.ecouleMs)):\(m.cycles):\(c((m.arreteDepuis?.timeIntervalSince1970 ?? 0) * 1000))" + vu
    }

    /// A2080 : un geste du poignet reçu en retard se juge à l'heure où il a été fait. Un cycle qui boucle a pu repartir
    /// depuis : son départ est alors APRÈS le geste, et l'écoulé devenait négatif (« RACS » fait hors de portée, reçu 5 min
    /// plus tard : −5 min, donc 5 min de silence de plus à la reprise). On rend la phase du cycle où l'on était.
    /// `numero` : rendre aussi le numéro du cycle. Seulement si le geste en ajoute un (« Cycle suivant ») : ailleurs, un
    /// numéro déjà sonné reviendrait, et son alarme passerait pour déjà faite.
    public mutating func revenirAuCycle(de id: String, aide: Aide, t: Date, numero: Bool) {
        guard var m = minuteurs[id], m.enMarche, let d = m.depuis, d > t,
              let def = aide.minuteurs.first(where: { $0.id == id }), def.nature == .cycle, def.boucle, def.secondes > 0 else { return }
        let periode = Double(def.secondes) * 1000, e = m.ecouleMs + t.timeIntervalSince(d) * 1000
        guard e < 0, e.isFinite else { return }
        let n = min((-e / periode).rounded(.up), 1_000_000)
        m.ecouleMs = Swift.max(0, e + n * periode); m.depuis = t
        if numero {
            m.cycles = Swift.max(0, m.cycles - Int(n))
            m.toursSeuls = m.toursSeuls.flatMap { $0 > Int(n) ? $0 - Int(n) : nil }
        }
        minuteurs[id] = m
    }

    /// Rend à un minuteur un état lu juste avant (un geste plus ancien ne ramène pas en arrière une relance plus récente).
    public mutating func rendre(_ id: String, _ m: EtatMinuteur) { if minuteurs[id] != nil { minuteurs[id] = m } }

    /// Un repère noté à une heure déjà passée se range à sa place.
    public mutating func rangerSiEnRetard(_ t: Date) {
        guard journal.count > 1, journal[journal.count - 2].t > journal[journal.count - 1].t else { return }
        rangerJournal(Swift.max(enregistreeLe, journal[journal.count - 2].t))
    }

    /// La copie pour le poignet (A2021) : sans aucun texte libre (libellé d'un repère nommé à la main, repère libre),
    /// sans les textes archivés des étapes, le journal borné aux derniers repères. La montre n'affiche rien de plus.
    public func pourLePoignet(journalMax: Int = 200) -> Session {
        var s = self
        s.textesEtapes = [:]
        s.journal = journal.suffix(journalMax).map { e in
            var e = e
            e.libelle = nil
            if case .libre = e.ref { e.ref = .libre(nil) }
            return e
        }
        return s
    }

    /// Le temps écoulé d'un minuteur à `t` (dans le cycle courant pour un cycle).
    public func ecoule(_ id: String, t: Date) -> TimeInterval {
        guard let m = minuteurs[id] else { return 0 }
        return (m.ecouleMs + (m.enMarche ? (m.depuis.map { t.timeIntervalSince($0) * 1000 } ?? 0) : 0)) / 1000
    }

    /// Le temps restant d'un cycle à `t` (jamais négatif).
    public func restant(_ id: String, aide: Aide, t: Date) -> TimeInterval? {
        guard let def = aide.minuteurs.first(where: { $0.id == id }), def.nature == .cycle else { return nil }
        // Borné à la durée : une horloge de vue un peu en retard sur l'heure d'une relance donnait « 02:01 » un instant
        // avant « 02:00 » (essai iPhone, « Nouvel arrêt »).
        return Swift.min(Double(def.secondes), Swift.max(0, Double(def.secondes) - ecoule(id, t: t)))
    }

    /// `tmIsDue` : un cycle simple arrivé au bout et arrêté.
    public func estEchu(_ id: String, aide: Aide) -> Bool {
        guard let def = aide.minuteurs.first(where: { $0.id == id }), def.nature == .cycle, def.secondes > 0,
              let m = minuteurs[id] else { return false }
        return !m.enMarche && m.ecouleMs >= Double(def.secondes) * 1000
    }

    // MARK: - Journal

    public mutating func horodater(_ libelle: String? = nil, t: Date) { noter(.libre(libelle), t: t) }

    /// Renommer un repère : le libellé donné à la main est souverain (une chaîne vide rend le libellé dérivé).
    public mutating func renommer(_ evenement: String, _ libelle: String) {
        guard let i = journal.firstIndex(where: { $0.id == evenement }) else { return }
        let l = libelle.trimmingCharacters(in: .whitespacesAndNewlines)
        journal[i].libelle = l.isEmpty ? nil : String(l.prefix(120))
    }

    /// Corriger l'heure d'un repère noté en retard (J118, A2039). Rien n'est perdu : la toute première heure reste dans
    /// `tOrigine`, on peut y revenir. La même seconde n'est pas une correction. Seul le repère change : aucun minuteur ne
    /// bouge. Le journal reste dans l'ordre des heures.
    public mutating func corrigerHeure(_ evenement: String, a t: Date, maintenant: Date) {
        guard let i = journal.firstIndex(where: { $0.id == evenement }), t <= maintenant,
              t.timeIntervalSince1970.rounded(.down) != journal[i].t.timeIntervalSince1970.rounded(.down) else { return }
        let origine = journal[i].tOrigine ?? journal[i].t
        journal[i].t = t
        journal[i].tOrigine = t.timeIntervalSince1970.rounded(.down) == origine.timeIntervalSince1970.rounded(.down) ? nil : origine
        rangerJournal(maintenant)
    }

    /// Revenir à l'heure notée au départ.
    public mutating func retablirHeure(_ evenement: String, maintenant: Date) {
        guard let i = journal.firstIndex(where: { $0.id == evenement }), let o = journal[i].tOrigine else { return }
        journal[i].t = o; journal[i].tOrigine = nil
        rangerJournal(maintenant)
    }

    private mutating func rangerJournal(_ t: Date) {
        journal = journal.enumerated().sorted { ($0.element.t, $0.offset) < ($1.element.t, $1.offset) }.map(\.element)
        enregistreeLe = t
    }

    /// Une heure et une minute choisies, au jour (la veille, le jour même, le lendemain) qui les met au plus près de
    /// `origine` (`tkNearDay`, A661) : 00:03 corrigé en 23:58, c'est la veille. La minute d'origine garde ses secondes.
    public static func heureProche(_ origine: Date, heure h: Int, minute m: Int, calendrier: Calendar = .current) -> Date {
        let o = calendrier.dateComponents([.hour, .minute], from: origine)
        if o.hour == h, o.minute == m { return origine }
        let jours: [Date] = [0, -1, 1].compactMap { d in
            calendrier.date(byAdding: .day, value: d, to: origine).flatMap { calendrier.date(bySettingHour: h, minute: m, second: 0, of: $0) }
        }
        return jours.min { abs($0.timeIntervalSince(origine)) < abs($1.timeIntervalSince(origine)) } ?? origine
    }

    /// Retirer (ou rétablir) un repère (`evRetire`, J125, A1177, A1196) : la ligne n'est jamais effacée, elle est
    /// barrée. Celui d'un compteur rend aussi son compte, et le minuteur que ce geste avait relancé (un cycle simple)
    /// repart du geste qui reste — ou revient à l'arrêt s'il n'en reste aucun. Rétablir est l'inverse exact.
    public mutating func annuler(_ evenement: String, aide: Aide? = nil, t: Date) {
        guard let i = journal.firstIndex(where: { $0.id == evenement }) else { return }
        let retire = journal[i].annuleLe == nil
        journal[i].annuleLe = retire ? t : nil
        // Le repère d'une coche (A1177) : la case suit, sinon la décocher ensuite rendrait le geste une seconde fois.
        if let k = journal[i].coche {
            if retire { coches.remove(k); sansLien.remove(k); grace[k] = nil } else { coches.insert(k) }
        }
        guard let aide, case .compteur(let id) = journal[i].ref, let c = aide.compteurs.first(where: { $0.id == id }) else { return }
        compteurs[id] = Swift.max(0, (compteurs[id] ?? c.depart) + (retire ? -c.pas : c.pas))
        recaler(i, compteur: c, aide: aide, t: t, sien: retire && courtDepuis(i, compteur: c, aide: aide))
    }

    /// Le minuteur simple qu'un geste relance repart du dernier geste VIVANT, ou revient à l'arrêt s'il n'en reste aucun.
    private mutating func recaler(_ i: Int, compteur c: Compteur, aide: Aide, t: Date, sien: Bool = false) {
        let id = c.id
        guard let def = aide.minuteurs.first(where: { $0.id == c.relance }), def.nature == .cycle, !def.boucle,
              var m = minuteurs[def.id] else { return }
        guard let dernier = journal.last(where: { $0.annuleLe == nil && $0.ref == .compteur(id) }) else {
            let cy = m.cycles; m = EtatMinuteur(); m.cycles = cy; m.premierLancement = minuteurs[def.id]?.premierLancement
            minuteurs[def.id] = m; return
        }
        if !sien, journal[i].t < dernier.t { return }   // un geste plus ancien : le minuteur tient déjà au plus récent
        let t0 = Swift.min(t, dernier.t), periode = Double(def.secondes)
        m.vu = false
        if periode > 0, t.timeIntervalSince(t0) >= periode {   // déjà échu : posé échu, sans sonner
            m.enMarche = false; m.ecouleMs = periode * 1000; m.depuis = nil; m.arreteDepuis = t0.addingTimeInterval(periode)
        } else {
            m.ecouleMs = 0; m.enMarche = true; m.depuis = t0; m.arreteDepuis = nil
        }
        minuteurs[def.id] = m
    }

    /// Les derniers repères vivants, du plus récent au plus ancien (« Journal » de la Conduite, A1177 : quatre).
    /// Une réponse à une décision ou une entrée en complication n'est pas un geste de l'équipe (`annex` de la PWA, écartés
    /// aussi du compte rendu) : elle s'affichait « Heure notée » et prenait l'une des quatre places.
    public func derniersReperes(_ n: Int = 4) -> [Evenement] {
        Array(journal.filter { $0.annuleLe == nil && $0.estChronologique }.suffix(n).reversed())
    }

    /// « Terminer » : la session est close, ses minuteurs s'arrêtent.
    public mutating func terminer(t: Date) {
        for id in minuteurs.keys where minuteurs[id]?.enMarche == true { pause(id, t: t) }
        finLe = t
        enregistreeLe = t
    }

    public var estVive: Bool { finLe == nil }

    private mutating func noter(_ ref: Evenement.Reference, t: Date, bloc: String? = nil) {
        journal.append(Evenement(id: Identifiant.nouveau("e"), t: t, ref: ref, bloc: bloc))
        enregistreeLe = t
    }
}

public struct EtatMinuteur: Sendable, Hashable, Codable {
    public var ecouleMs: Double = 0
    public var cycles: Int = 0
    public var enMarche: Bool = false
    public var depuis: Date?
    public var premierLancement: Date?
    public var arreteDepuis: Date?
    /// L'échéance a été vue (`ack`) : l'alarme se tait.
    public var vu: Bool = false
    /// Arrêté en cours de route. Remis à zéro, rien n'est en pause : « Démarrer », comme `timerStarted` de la PWA (A2118).
    public var entame: Bool { !enMarche && ecouleMs > 0 }
    /// L'heure de début de chaque cycle d'un minuteur qui boucle (`deb`, A1234) : la Frise y lit le passé. Locale, comme
    /// `premierLancement` : le partage ne la transmet pas (règle 15). Facultative : une session d'avant n'en a pas.
    public var debuts: [DebutCycle]?
    /// Combien de tours sont repartis SEULS depuis la dernière relance (A2104) : l'échéance est passée, personne n'a encore dit
    /// « ✓ Analyse ». Écrit, jamais déduit : le temps écoulé gardé par une pause ressemblait à celui d'un tour reparti seul,
    /// et l'analyse ne comptait pas le cycle. Facultatif : une session d'avant n'en a pas.
    public var toursSeuls: Int?
    public init() {}

    /// Un temps écoulé lu dehors (historique, partage), en millisecondes : jamais négatif, infini ni au-delà de 1 000 heures.
    static func tempsLu(_ ms: Double) -> Double { ms.isFinite ? min(max(0, ms), 3.6e9) : 0 }

    static let maxDebuts = 500
    /// `tmDebNote` : notée au pas de l'horloge, une fois par numéro (une pause ne la déplace pas) ; les cycles passés app
    /// suspendue sont rattrapés à leur durée. Rend vrai quand elle a écrit.
    @discardableResult mutating func noterDebut(periode: Double) -> Bool {
        guard enMarche, let depuis else { return false }
        var d = debuts ?? []
        let n = cycles + 1, a = depuis.addingTimeInterval(-ecouleMs / 1000)
        if d.last?.n == n { return false }
        if let der = d.last, n < der.n { d = [] }
        if let der = d.last, periode > 0, n - der.n <= Self.maxDebuts {
            for k in stride(from: der.n + 1, to: n, by: 1) {
                let tk = a.addingTimeInterval(-Double(n - k) * periode)
                if tk > d[d.count - 1].t { d.append(DebutCycle(n: k, t: tk)) }
            }
        }
        d.append(DebutCycle(n: n, t: Swift.max(a, d.last.map { $0.t.addingTimeInterval(0.001) } ?? a)))
        debuts = Array(d.suffix(Self.maxDebuts))
        return true
    }

    /// Les cycles PASSÉS, du plus ancien au plus récent : chacun jusqu'au début du suivant, borné à sa durée si une pause ou un
    /// arrêt les sépare. Le cycle arrêté (« RACS ») est passé lui aussi, jusqu'à son arrêt.
    public func cyclesPasses(periode: Double, t: Date) -> [(n: Int, de: Date, a: Date)] {
        let n0 = cycles + 1
        let enCours = depuis?.addingTimeInterval(-ecouleMs / 1000)
        let d = (debuts ?? []).filter { $0.t < t && ($0.n < n0 || !enMarche) }
        return d.enumerated().map { i, x in
            var z = i + 1 < d.count ? d[i + 1].t : (enMarche ? enCours ?? t : arreteDepuis ?? t)
            if periode > 0, z.timeIntervalSince(x.t) > 1.5 * periode { z = x.t.addingTimeInterval(periode) }
            return (x.n, x.t, Swift.max(z, x.t))
        }
    }
}

public struct DebutCycle: Sendable, Hashable, Codable {
    public var n: Int
    public var t: Date
    public init(n: Int, t: Date) { self.n = n; self.t = t }
}

/// Un repère du journal. La RÉFÉRENCE voyage (partage de session) ; le libellé libre jamais
/// (AGENTS.md, règle 15) : `libre` garde son texte sur l'appareil qui l'a écrit.
public struct Evenement: Sendable, Hashable, Codable, Identifiable {
    public enum Reference: Sendable, Hashable, Codable {
        case etape(bloc: String, index: Int)
        case decision(bloc: String, option: Int)
        case compteur(String)
        case complication(cible: String)
        case arretCycle(minuteur: String)
        case repriseCycle(minuteur: String)
        case libre(String?)
    }
    public var id: String
    public var t: Date
    public var ref: Reference
    public var annuleLe: Date?
    /// L'heure notée au départ, quand elle a été corrigée (`origT`).
    public var tOrigine: Date?
    /// La clé de la coche qui a posé ce repère (`ck`), pour la défaire.
    public var coche: String?
    /// La valeur du compteur après ce geste (`ref.v`).
    public var valeur: Int?
    /// Le bloc où l'on était (l'entrée d'une complication : « pendant … »).
    public var bloc: String?
    /// Le libellé donné à la main (renommage) : souverain sur le libellé dérivé.
    public var libelle: String?
    public init(id: String, t: Date, ref: Reference, annuleLe: Date? = nil, coche: String? = nil, valeur: Int? = nil, bloc: String? = nil) {
        self.id = id; self.t = t; self.ref = ref; self.annuleLe = annuleLe; self.coche = coche; self.valeur = valeur; self.bloc = bloc
    }
}
