import Foundation
import AidesModele

/// L'EXERCICE GUIDÉ (`GUIDE_ETAPES`, A467, A963) : un exercice où l'application montre, une étape à la fois, les
/// gestes de la session — cocher, lire la capsule, répondre, une étape à son moment, la revue, une complication,
/// horodater, terminer. Le guide SUIT l'app : une étape se termine quand le geste a été fait pour de vrai dans la
/// session (lu dans son état), ou quand on la passe. Une étape sans objet pour cette aide est sautée. Rien n'est
/// coché à la place de l'utilisateur. Pur : l'interface fournit la session et les deux choses qu'elle seule voit
/// (le volet des minuteurs ouvert, la fenêtre de fin).
public struct Guide: Sendable, Hashable {
    public enum Etape: String, Sendable, Hashable, CaseIterable {
        case demarrer, cocher, capsule, decision, moment, revue, complication, horodater, terminer

        public var nom: String {
            switch self {
            case .demarrer: "Démarrer"
            case .cocher: "Cocher"
            case .capsule: "Lire le panneau"
            case .decision: "Répondre"
            case .moment: "Une étape à son moment"
            case .revue: "Ouvrir la revue"
            case .complication: "Ouvrir une complication"
            case .horodater: "Horodater"
            case .terminer: "Terminer"
            }
        }

        /// L'étape a un objet pour cette aide.
        func pour(_ aide: Aide) -> Bool {
            switch self {
            case .decision: aide.blocs.contains { $0.nature == .decision }
            case .moment: aide.items.contains { $0.aPartirDe != nil || $0.repetition != nil }
            case .revue: aide.blocs.contains { $0.nature == .revue }
            case .complication: !aide.excursions.isEmpty
            default: true
            }
        }
    }

    /// Ce qu'affiche la carte du guide.
    public struct Consigne: Sendable, Hashable {
        public var titre: String
        public var texte: String
        /// La consigne demande un geste (sinon un simple « Suivant » la termine).
        public var geste: Bool
    }

    public private(set) var etapes: [Etape]
    public private(set) var faites: Set<Etape> = []
    public private(set) var passees: Set<Etape> = []
    private var vu: Set<Etape> = []
    private var horodatagesAuDepart: Int?
    private var dansComplication = false
    private var voletOuvert = false
    public private(set) var fini = false

    public init(_ aide: Aide) { etapes = Etape.allCases.filter { $0.pour(aide) } }

    /// L'étape en cours, nil quand tout est fait.
    public var courante: Etape? { etapes.first { !faites.contains($0) && !passees.contains($0) } }
    public var rang: Int { (courante.flatMap { etapes.firstIndex(of: $0) } ?? etapes.count) + 1 }

    /// « Suivant » (une étape qui ne demande qu'une lecture) ou « Passer ».
    public mutating func suivant() { if let c = courante { if consigne(c, nil, nil).geste { passees.insert(c) } else { vu.insert(c); faites.insert(c) } } }

    /// Relit la session après chaque geste ; `volet` : le volet des minuteurs est ouvert ; `terminee` : la session a pris fin.
    public mutating func suivre(_ s: Session?, aide: Aide, volet: Bool = false, terminee: Bool = false) {
        if terminee { faites.insert(.terminer); fini = true; return }
        guard let s else { return }
        let n = s.journal.filter { if case .libre = $0.ref { return $0.annuleLe == nil } else { return false } }.count
        if horodatagesAuDepart == nil { horodatagesAuDepart = n }
        if volet { voletOuvert = true }
        if s.dansUneComplication { dansComplication = true }
        let revues = Set(aide.blocs.filter { $0.nature == .revue }.map(\.id))
        for e in etapes where !faites.contains(e) {
            let fait: Bool
            switch e {
            case .demarrer, .moment: fait = vu.contains(e)
            case .cocher: fait = s.coches.contains { k in !revues.contains { k.hasPrefix("\(Session.visiteRevue):\($0):") } }
            case .capsule: fait = vu.contains(e) || (voletOuvert && !volet)
            case .decision: fait = s.chemin.dropLast().contains { aide.bloc($0.bloc)?.nature == .decision }
            case .revue: fait = s.coches.contains { k in revues.contains { k.hasPrefix("\(Session.visiteRevue):\($0):") } }
            case .complication: fait = dansComplication && !s.dansUneComplication
            case .horodater: fait = n > (horodatagesAuDepart ?? n)
            case .terminer: fait = false
            }
            if fait { faites.insert(e) }
        }
    }

    /// Ce que dit la carte pour l'étape `e`, d'après l'état de la session (mots de la PWA).
    public func consigne(_ e: Etape, _ s: Session?, _ aide: Aide?) -> Consigne {
        switch e {
        case .demarrer:
            return Consigne(titre: "L’exercice a démarré", texte: "Comme une vraie session : le chrono tourne, les minuteurs sont prêts. Le bandeau le dit, « Exercice » : rien n’est enregistré comme soin. Devant un patient, « Démarrer » lance la session.", geste: false)
        case .cocher:
            return Consigne(titre: "Cochez une étape", texte: "Touchez la case quand le geste est fait : l’heure part au journal. Toucher de nouveau décoche.", geste: true)
        case .capsule:
            return Consigne(titre: "Le chrono et les minuteurs", texte: "Le panneau du bas montre le temps qui mène et ce qui presse. Tirez-le vers le haut, ou touchez-le : c’est la Conduite, avec les gestes à compter et le journal.", geste: false)
        case .decision:
            if let s, let aide, let b = s.blocCourant(aide), b.nature == .decision {
                let q = (b.question ?? "").isEmpty ? b.titre : b.question!
                return Consigne(titre: "Répondez à la question", texte: "« \(q) » : chaque réponse ouvre sa branche. Choisissez-en une.", geste: true)
            }
            if let s, let aide, s.restantes(aide) == 0 {
                return Consigne(titre: "Passez au bloc suivant", texte: "« Continuer » est prêt : il mène au bloc suivant.", geste: true)
            }
            let n = s.flatMap { s in aide.map { s.restantes($0) } } ?? 0
            return Consigne(titre: "Cochez les étapes restantes", texte: "« Continuer » apparaîtra quand " + (n > 1 ? "les \(n) cases seront cochées" : "la dernière case sera cochée") + " : il mène au bloc suivant.", geste: true)
        case .moment:
            return Consigne(titre: "Une étape à son moment", texte: "Certaines étapes ne se présentent qu’à un compte ou à une échéance : leur condition est écrite au-dessus, en petit, et elles ne retiennent pas « Continuer ».", geste: false)
        case .revue:
            let t = aide?.blocs.first { $0.nature == .revue }?.titre ?? "La revue"
            return Consigne(titre: "Une revue, à tout moment", texte: "« \(t) » se relit pendant tout le bloc : elle ne retient pas « Continuer » et se coche d’elle-même quand tout est vu. Ouvrez-la et cochez une ligne.", geste: true)
        case .complication:
            if let s, s.dansUneComplication {
                return Consigne(titre: "Vous êtes dans une complication", texte: "Ses étapes sont ici, et le bloc que vous quittez vous attend, coches gardées. La touche verte « Retour », en bas, vous y ramène.", geste: true)
            }
            let l = aide?.excursions ?? []
            return Consigne(titre: "La situation change ?", texte: (l.count == 1 ? "« \(l[0].libelle) » s’ouvre" : "Les complications s’ouvrent") + " à tout moment par sa touche, en bas à gauche. Essayez.", geste: true)
        case .horodater:
            return Consigne(titre: "Un geste imprévu ?", texte: "« Horodater » note l’heure tout de suite ; on le nomme ensuite. Essayez.", geste: true)
        case .terminer:
            return Consigne(titre: "Terminer", texte: "« Terminer la session » est dans le menu ⋯, en haut. Essayez.", geste: true)
        }
    }
}
