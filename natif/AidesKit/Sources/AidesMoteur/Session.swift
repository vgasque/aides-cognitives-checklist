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

    /// Le chemin parcouru : chaque passage sur un bloc a son numéro de visite (`navSeq`), si bien
    /// qu'un bloc revu dans une boucle a des cases neuves sans effacer celles d'avant.
    public private(set) var chemin: [Passage]
    /// Cases cochées, par clé `seq:idBloc:index` (format de la PWA).
    public private(set) var coches: Set<String>
    public private(set) var compteurs: [String: Int]
    public private(set) var minuteurs: [String: EtatMinuteur]
    public private(set) var journal: [Evenement]
    /// Les points de retour des complications « à tout moment » ouvertes (la plus récente en dernier).
    public private(set) var retours: [Passage]
    private var prochaineVisite: Int

    public struct Passage: Sendable, Hashable, Codable {
        public var bloc: String
        public var visite: Int
    }

    public init(aide: Aide, nom: String = "", debut t: Date) {
        id = Identifiant.nouveau("s")
        aideId = aide.id
        aideTitre = aide.titre
        self.nom = nom
        debut = t
        enregistreeLe = t
        chemin = []
        coches = []
        compteurs = Dictionary(aide.compteurs.map { ($0.id, $0.depart) }, uniquingKeysWith: { a, _ in a })
        minuteurs = Dictionary(aide.minuteurs.map { ($0.id, EtatMinuteur()) }, uniquingKeysWith: { a, _ in a })
        journal = []
        retours = []
        prochaineVisite = 1
        if let d = aide.depart { entrer(d, aide: aide, t: t) }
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

    /// Coche ou décoche l'étape `index` du bloc courant. La coche d'une étape qui LANCE un minuteur
    /// le lance ; celle qui COMPTE un geste incrémente son compteur (et relance le minuteur qu'il
    /// relance). Décocher ne défait rien : le geste a eu lieu, le journal le garde (retrait explicite).
    @discardableResult
    public mutating func basculer(_ index: Int, aide: Aide, t: Date) -> Bool {
        guard let p = chemin.last, let bloc = aide.bloc(p.bloc), bloc.nature != .decision else { return false }
        let items = aide.items(du: bloc)
        guard items.indices.contains(index) else { return false }
        let k = Self.cle(p, index)
        if coches.contains(k) { coches.remove(k); return false }
        coches.insert(k)
        let it = items[index]
        noter(.etape(bloc: bloc.id, index: index), t: t)
        if let m = it.lance { demarrer(m, t: t) }
        if let c = it.compte { incrementer(c, aide: aide, t: t, noter: false) }
        return true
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
        entrer(s, aide: aide, t: t)
        return true
    }

    /// Répondre à une décision.
    @discardableResult
    public mutating func choisir(_ option: Int, aide: Aide, t: Date) -> Bool {
        guard let b = blocCourant(aide), b.nature == .decision, let opts = b.options, opts.indices.contains(option),
              let cible = opts[option].cible, aide.bloc(cible) != nil else { return false }
        noter(.decision(bloc: b.id, option: option), t: t)
        entrer(cible, aide: aide, t: t)
        return true
    }

    /// Entrer dans une complication « à tout moment » : on garde le passage interrompu.
    @discardableResult
    public mutating func ouvrirComplication(_ cible: String, aide: Aide, t: Date) -> Bool {
        guard aide.excursions.contains(where: { $0.cible == cible }), aide.bloc(cible) != nil, let p = chemin.last else { return false }
        retours.append(p)
        noter(.complication(cible: cible), t: t)
        entrer(cible, aide: aide, t: t)
        return true
    }

    /// « Reprendre » : retour au passage interrompu par la dernière complication.
    @discardableResult
    public mutating func reprendre(aide: Aide, t: Date) -> Bool {
        guard let r = retours.popLast() else { return false }
        entrer(r.bloc, aide: aide, t: t)
        return true
    }

    /// Le bouton d'arrêt d'un cycle (« RACS ») : arrête le minuteur, note l'heure, mène au bloc écrit.
    public mutating func arreterCycle(_ minuteur: String, aide: Aide, t: Date) {
        guard let def = aide.minuteurs.first(where: { $0.id == minuteur }), def.arret != nil else { return }
        pause(minuteur, t: t)
        noter(.arretCycle(minuteur: minuteur), t: t)
        if let b = def.arretVers, aide.bloc(b) != nil { entrer(b, aide: aide, t: t) }
    }

    /// La reprise d'un cycle arrêté (« Nouvel arrêt ») : relance le cycle, note l'heure.
    public mutating func reprendreCycle(_ minuteur: String, aide: Aide, t: Date) {
        guard let def = aide.minuteurs.first(where: { $0.id == minuteur }), def.arret != nil else { return }
        remettre(minuteur); demarrer(minuteur, t: t)
        noter(.repriseCycle(minuteur: minuteur), t: t)
        if let b = def.repriseVers, aide.bloc(b) != nil { entrer(b, aide: aide, t: t) }
    }

    private mutating func entrer(_ bloc: String, aide: Aide, t: Date) {
        chemin.append(Passage(bloc: bloc, visite: prochaineVisite))
        prochaineVisite += 1
        // Le bloc MINUTE à chaque entrée (A377) : son minuteur repart de zéro.
        if let m = aide.bloc(bloc)?.minuteur, minuteurs[m] != nil { remettre(m); demarrer(m, t: t) }
        enregistreeLe = t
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

    // MARK: - Compteurs

    public mutating func incrementer(_ id: String, aide: Aide, t: Date) { incrementer(id, aide: aide, t: t, noter: true) }

    private mutating func incrementer(_ id: String, aide: Aide, t: Date, noter n: Bool) {
        guard let c = aide.compteurs.first(where: { $0.id == id }) else { return }
        compteurs[id, default: c.depart] += c.pas
        if n { noter(.compteur(id), t: t) }
        if !c.relance.isEmpty, minuteurs[c.relance] != nil { remettre(c.relance); demarrer(c.relance, t: t) }
    }

    public mutating func decrementer(_ id: String, aide: Aide) {
        guard let c = aide.compteurs.first(where: { $0.id == id }) else { return }
        compteurs[id] = Swift.max(0, (compteurs[id] ?? c.depart) - c.pas)
    }

    // MARK: - Minuteurs

    public mutating func demarrer(_ id: String, t: Date) {
        guard var m = minuteurs[id], !m.enMarche else { return }
        m.enMarche = true; m.depuis = t; m.arreteDepuis = nil
        if m.premierLancement == nil { m.premierLancement = t }
        minuteurs[id] = m
    }

    public mutating func pause(_ id: String, t: Date) {
        guard var m = minuteurs[id], m.enMarche, let d = m.depuis else { return }
        m.ecouleMs += t.timeIntervalSince(d) * 1000
        m.enMarche = false; m.depuis = nil; m.arreteDepuis = t
        minuteurs[id] = m
    }

    public mutating func remettre(_ id: String) {
        guard var m = minuteurs[id] else { return }
        m.ecouleMs = 0; m.enMarche = false; m.depuis = nil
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
            guard e >= periode else { continue }
            echus.append(def.id)
            if def.boucle {
                let n = Int(e / periode)
                m.cycles += n
                e -= Double(n) * periode
                m.ecouleMs = e; m.depuis = t
            } else {
                m.ecouleMs = periode; m.enMarche = false; m.depuis = nil; m.arreteDepuis = t
                m.cycles += 1
            }
            minuteurs[def.id] = m
        }
        return echus
    }

    /// Le temps écoulé d'un minuteur à `t` (dans le cycle courant pour un cycle).
    public func ecoule(_ id: String, t: Date) -> TimeInterval {
        guard let m = minuteurs[id] else { return 0 }
        return (m.ecouleMs + (m.enMarche ? (m.depuis.map { t.timeIntervalSince($0) * 1000 } ?? 0) : 0)) / 1000
    }

    /// Le temps restant d'un cycle à `t` (jamais négatif).
    public func restant(_ id: String, aide: Aide, t: Date) -> TimeInterval? {
        guard let def = aide.minuteurs.first(where: { $0.id == id }), def.nature == .cycle else { return nil }
        return Swift.max(0, Double(def.secondes) - ecoule(id, t: t))
    }

    /// `tmIsDue` : un cycle simple arrivé au bout et arrêté.
    public func estEchu(_ id: String, aide: Aide) -> Bool {
        guard let def = aide.minuteurs.first(where: { $0.id == id }), def.nature == .cycle, def.secondes > 0,
              let m = minuteurs[id] else { return false }
        return !m.enMarche && m.ecouleMs >= Double(def.secondes) * 1000
    }

    // MARK: - Journal

    public mutating func horodater(_ libelle: String? = nil, t: Date) { noter(.libre(libelle), t: t) }

    /// Annuler un repère : la ligne reste, barrée (réversible).
    public mutating func annuler(_ evenement: String, t: Date) {
        guard let i = journal.firstIndex(where: { $0.id == evenement }) else { return }
        journal[i].annuleLe = journal[i].annuleLe == nil ? t : nil
    }

    private mutating func noter(_ ref: Evenement.Reference, t: Date) {
        journal.append(Evenement(id: Identifiant.nouveau("e"), t: t, ref: ref))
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
    public init() {}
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
}
