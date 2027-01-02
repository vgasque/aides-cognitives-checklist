import Foundation
import AidesModele

/// CE QU'ON LIT D'UN COUP D'ŒIL (A2060) : le temps qui mène, ce qui arrive au bout, les gestes comptés. L'activité en
/// direct et l'Apple Watch le peignent ; ni l'une ni l'autre ne décide de rien.
///
/// Il ne porte que des HEURES (`fin`, `depuis`, `dernier`), jamais un temps restant qui vieillit : le système compte à
/// rebours tout seul, même quand l'app dort. Rien n'est calculé d'un patient : ce sont les mots, les durées et les rythmes
/// écrits par l'auteur de l'aide.
public struct CoupDOeil: Codable, Hashable, Sendable {
    public enum Phase: String, Codable, Sendable {
        /// aucun minuteur dans cette aide
        case sans
        /// jamais lancé
        case pret
        case marche, pause
        /// un minuteur simple arrivé au bout
        case echu
        /// le cycle arrêté par son bouton (« RACS »)
        case arrete
        /// un chronomètre qui tourne : il monte
        case chrono
    }

    /// Un geste compté : « Adrénaline · 2 · maintenant ».
    public struct Geste: Codable, Hashable, Sendable, Identifiable {
        public var id: String
        public var nom: String
        public var compte: Int
        public var dernier: Date?
        /// L'aide dit que c'est le moment (`Session.etatGeste`).
        public var pret: Bool
        /// La fin du délai écrit par l'auteur, quand il court et que le temps qui mène n'est pas déjà lui.
        public var attendu: Date?
    }

    public var phase: Phase = .sans
    public var minuteur: String?
    /// « Cycle 3 », ou le nom du minuteur.
    public var tete = ""
    /// Ce qui arrive au bout (« Analyse du rythme »), vide si l'auteur ne l'a pas écrit. Entier : qui manque de place lit `motBref`.
    public var mot = ""
    public var motBref: String { Conduite.motBref(mot) }
    /// La suite du mot (« relais du masseur »), pour l'écran d'échéance de la montre.
    public var suite = ""
    /// Une échéance déjà vue (« Vu ») : elle reste dite, sans crier.
    public var vu = false
    public var boucle = false
    /// Le cycle en cours (1, 2, …), 0 sans cycle.
    public var cycle = 0
    /// La durée écrite, en secondes (0 pour un chronomètre).
    public var duree: TimeInterval = 0
    /// Quand le temps en marche finit.
    public var fin: Date?
    /// Depuis quand : échéance passée, cycle arrêté, départ d'un chronomètre.
    public var depuis: Date?
    /// Le temps figé d'un minuteur prêt ou en pause.
    public var fige: TimeInterval = 0
    /// Le mot du bouton d'arrêt et celui de reprise (« RACS », « Nouvel arrêt »).
    public var arret = ""
    public var reprise = ""
    public var bloc = ""
    public var gestes: [Geste] = []
    public var exercice = false
    /// Le parcours en une ligne, seulement pour une aide qui ne compte aucun geste : ailleurs, la place est aux « ＋ »
    /// (A2063). Deux nombres et un mot, pas le détail : une activité en direct ne porte que 4 Ko.
    public var passes = 0
    public var ensuite = ""

    public init() {}

    /// Le minuteur qui mène : une échéance pas encore vue, sinon le cycle, sinon celui qui finit le premier (la règle du
    /// panneau de session, A2038).
    public static func meneur(_ s: Session, aide: Aide, t: Date) -> Minuteur? {
        if let a = aide.minuteurs.first(where: { s.estEchu($0.id, aide: aide) && s.minuteurs[$0.id]?.vu != true }) { return a }
        if let c = Conduite.cycle(aide) { return c }
        let enMarche = aide.minuteurs.filter { s.minuteurs[$0.id]?.enMarche == true }
        func r(_ m: Minuteur) -> TimeInterval { s.restant(m.id, aide: aide, t: t) ?? .infinity }
        return enMarche.min { r($0) < r($1) } ?? aide.minuteurs.first { $0.nature == .cycle } ?? aide.minuteurs.first
    }

    public init(_ s: Session, aide: Aide, t: Date) {
        bloc = s.blocCourant(aide)?.titre ?? ""
        exercice = s.exercice
        let m = Self.meneur(s, aide: aide, t: t)
        if let m {
            let e = s.minuteurs[m.id] ?? EtatMinuteur()
            minuteur = m.id
            boucle = m.nature == .cycle && m.boucle
            cycle = boucle ? e.cycles + 1 : 0
            tete = boucle ? "Cycle \(cycle)" : (m.court ?? Libelle.parties(m.libelle).nom)
            mot = Conduite.motEcheanceEntier(m)
            suite = Conduite.mots(m.aEcheance).reste
            arret = Conduite.mots(m.arret).premier
            reprise = Conduite.mots(m.reprise).premier
            duree = m.nature == .cycle ? Double(m.secondes) : 0
            vu = e.vu
            if s.cycleArrete(m.id, aide: aide) {
                phase = .arrete; depuis = e.arreteDepuis
            } else if s.estEchu(m.id, aide: aide) {
                phase = .echu; depuis = e.arreteDepuis
            } else if e.enMarche {
                if m.nature == .cycle, m.secondes > 0 {
                    phase = .marche
                    fin = t.addingTimeInterval(s.restant(m.id, aide: aide, t: t) ?? 0)
                } else {
                    phase = .chrono; depuis = t.addingTimeInterval(-s.ecoule(m.id, t: t))
                }
            } else {
                phase = e.entame ? .pause : .pret
                fige = s.restant(m.id, aide: aide, t: t) ?? s.ecoule(m.id, t: t)
            }
        }
        if aide.compteurs.isEmpty { let p = Parcours(s, aide: aide); passes = p.faits; ensuite = p.ensuite }
        gestes = aide.compteurs.map { c in
            var attendu: Date?
            if case .apresUnDelai(let d) = Conduite.rythme(c, aide: aide), d.id != m?.id, s.minuteurs[d.id]?.enMarche == true,
               let r = s.restant(d.id, aide: aide, t: t) { attendu = t.addingTimeInterval(r) }
            return Geste(id: c.id, nom: c.court ?? Libelle.parties(c.libelle).nom, compte: s.compteurs[c.id] ?? c.depart,
                         dernier: s.dernierGeste(c.id), pret: s.etatGeste(c.id, aide: aide)?.pret ?? false, attendu: attendu)
        }
    }
}
