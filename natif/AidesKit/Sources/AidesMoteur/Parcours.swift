import AidesModele

/// LE PARCOURS EN PETIT (A2063) : d'où l'on vient, où l'on est, où cela mène — un seul pas de chaque côté. L'aide entière
/// a son Schéma dans l'app ; ici, une page de montre ou une ligne d'écran verrouillé. Rien n'est déduit : le chemin de la
/// session, et les suites écrites par l'auteur. Aucune suite n'est mise en avant.
public struct Parcours: Codable, Hashable, Sendable {
    public struct Avant: Codable, Hashable, Sendable {
        public var titre: String
        /// Tout ce que « Continuer » attendait est coché (`Fil.complet`).
        public var fait: Bool
    }
    public struct Suite: Codable, Hashable, Sendable {
        /// La réponse qui y mène, vide hors d'une décision.
        public var reponse: String
        public var titre: String
        /// Déjà passé par là : on y retourne (« ↻ »).
        public var deja: Bool
        public init(reponse: String, titre: String, deja: Bool) { self.reponse = reponse; self.titre = titre; self.deja = deja }
    }

    public var avant: Avant?
    public var ici = ""
    /// Le rang de ce passage dans le bloc (2 : on y revient).
    public var passage = 1
    /// Combien de passages avant celui-ci.
    public var faits = 0
    public var suites: [Suite] = []
    /// Dans une complication : le bloc où « Reprendre » ramène.
    public var retour: String?

    /// Un bloc seul n'a pas de parcours à montrer.
    public var vide: Bool { avant == nil && suites.isEmpty && retour == nil }

    /// La suite en quelques mots : un bloc, « 3 réponses », ou le retour d'une complication.
    public var ensuite: String {
        if suites.count > 1 { return "\(suites.count) réponses possibles" }
        return suites.first.map { ($0.deja ? "↻ " : "") + $0.titre } ?? retour.map { "retour à " + $0 } ?? ""
    }

    public init(_ s: Session, aide: Aide) {
        let nav = s.chemin
        guard let bout = nav.indices.last, let b = aide.bloc(nav[bout].bloc) else { return }
        ici = b.titre
        passage = nav.filter { $0.bloc == b.id }.count
        faits = bout
        if bout > 0, let p = aide.bloc(nav[bout - 1].bloc) { avant = Avant(titre: p.titre, fait: Fil.complet(s, aide: aide, index: bout - 1)) }
        func suite(_ cible: String?, _ reponse: String) -> Suite? {
            guard let cible, let c = aide.bloc(cible) else { return nil }
            return Suite(reponse: reponse, titre: c.titre, deja: nav.contains { $0.bloc == cible })
        }
        suites = b.nature == .decision ? (b.options ?? []).compactMap { suite($0.cible, $0.libelle) } : [suite(b.suivant, "")].compactMap { $0 }
        // La règle des boutons : « Reprendre » s'offre à la fin d'une complication, ou devant une question qui s'y pose.
        if s.dansUneComplication, b.nature == .decision || suites.isEmpty { retour = s.retours.last.flatMap { aide.bloc($0.bloc) }?.titre }
    }
}
