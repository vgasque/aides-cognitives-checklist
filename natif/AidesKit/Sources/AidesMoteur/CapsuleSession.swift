/// LA CAPSULE DE SESSION choisit ce qu'elle montre PAR CALCUL (`rtsFit`, `krRang`, A916, A970) : l'app mesure chaque
/// tuile sans la construire, ce noyau dit quelle rangée tient. Avant, `ViewThatFits` construisait et mesurait chaque
/// variante (jusqu'à 2 × (m+1) × (c+1) rangées) : 0,45 s du profil de « Démarrer » (essai iPhone).
public enum CapsuleSession {
    /// `m` minuteurs, `c` compteurs, la session `s` ou non ; ce qui ne tient pas part dans le « +n ».
    public struct Variante: Hashable, Sendable {
        public let m: Int, c: Int, s: Bool
        public init(m: Int, c: Int, s: Bool) { self.m = m; self.c = c; self.s = s }
    }

    /// L'ordre de préférence : la session d'abord, avec ce qui tient ; sans elle seulement si rien d'autre ne tient. Dans
    /// chaque moitié, comme `rtsFit` : le premier minuteur (le cycle de RCP est vital), puis le premier compteur, le
    /// deuxième compteur, le deuxième minuteur (`krRang`) ; à rang égal, le plus d'instruments.
    public static func variantes(minuteurs nm: Int, compteurs nc: Int) -> [Variante] {
        func moitie(_ sess: Bool) -> [Variante] {
            var v: [Variante] = []
            for m in stride(from: nm, through: 0, by: -1) { for c in stride(from: nc, through: 0, by: -1) { v.append(.init(m: m, c: c, s: sess)) } }
            func rang(_ x: Variante) -> Int {
                (x.m >= 1 ? 32 : 0) + (x.c >= 1 ? 16 : 0) + (x.c >= 2 ? 8 : 0) + (x.m >= 2 ? 4 : 0) + min(x.c + x.m, 3)
            }
            return v.sorted { rang($0) != rang($1) ? rang($0) > rang($1) : ($0.m + $0.c) > ($1.m + $1.c) }
        }
        return moitie(true) + moitie(false)
    }

    /// La largeur d'une rangée : les tuiles montrées, le « +n » s'il en reste, `espace` entre deux.
    public static func largeur(_ v: Variante, session: Double, minuteurs: [Double], compteurs: [Double],
                               plus: (Int) -> Double, espace: Double) -> Double {
        let cache = (minuteurs.count - v.m) + (compteurs.count - v.c)
        var l: [Double] = []
        if v.s { l.append(session) }
        l += minuteurs.prefix(v.m)
        l += compteurs.prefix(v.c)
        if cache > 0 { l.append(plus(cache)) }
        return l.reduce(0, +) + espace * Double(max(0, l.count - 1))
    }

    /// La première variante qui tient dans `dispo` ; à défaut la dernière (le seul « +n »), comme `ViewThatFits`.
    public static func choisir(session: Double, minuteurs: [Double], compteurs: [Double],
                               plus: (Int) -> Double, espace: Double, dispo: Double) -> Variante {
        let toutes = variantes(minuteurs: minuteurs.count, compteurs: compteurs.count)
        return toutes.first { largeur($0, session: session, minuteurs: minuteurs, compteurs: compteurs, plus: plus, espace: espace) <= dispo }
            ?? toutes[toutes.count - 1]
    }

    /// La largeur d'un nom borné qui passe à la ligne aux mots (`Borne` de la capsule) : sous la borne, sa largeur ;
    /// au-delà, celle de la plus longue ligne, jamais plus que la borne. « Chocs délivrés » borné à 72 prend 45 pt sur
    /// deux lignes, pas 72 : compté à 72, le compteur partait dans le « +n » de l'ACR (essai iPhone, 39c6b28).
    public static func largeurCoupee(_ texte: String, borne: Double, largeur: (String) -> Double) -> Double {
        let entier = largeur(texte)
        if entier <= borne { return entier }
        var plus = 0.0, ligne = ""
        for mot in texte.split(whereSeparator: { $0 == " " }) {
            let essai = ligne.isEmpty ? String(mot) : ligne + " " + mot
            if ligne.isEmpty || largeur(essai) <= borne { ligne = essai } else { plus = max(plus, largeur(ligne)); ligne = String(mot) }
        }
        if !ligne.isEmpty { plus = max(plus, largeur(ligne)) }
        return min(plus, borne)
    }
}
