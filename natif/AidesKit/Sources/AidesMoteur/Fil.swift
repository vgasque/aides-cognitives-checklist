import AidesModele

/// LE FIL (`filModel`, A1206) : le parcours résumé sur une ligne — le chemin fait, ICI, les suites possibles. Il ne
/// calcule rien de neuf : numéros du `Plan`, passages, complétude d'un passage (`attendu`), suites écrites par
/// l'auteur, ancre d'une complication ; il les met dans l'ordre d'une ligne.
///
/// Unités du passé : une PASTILLE par passage ; une suite répétée (2 à 4 blocs, au moins deux fois, tous complets)
/// devient une BOUCLE « ↻ a→b ×n » ; au-delà des `garder` dernières unités, les unités complètes se resserrent en
/// POINTS. ⚠ Invariant R6 (A369) : un passage INCOMPLET ne se resserre jamais — le non-fait reste sous les yeux.
/// Vérifié contre la PWA (`natif/outils/vecteurs-fil.mjs`).
public struct Fil: Sendable, Hashable {
    public struct Pas: Sendable, Hashable {
        public var bloc: String
        /// Le numéro du plan, nil pour un bloc hors du parcours (une complication).
        public var numero: Int?
        public var decision: Bool
        public var complication: Bool { numero == nil }
        /// La place du passage dans le chemin (nil pour une suite, pas encore parcourue).
        public var index: Int?
        public var fait: Bool = false
        /// Pour une suite : la cible a déjà été parcourue (« ↺2 »).
        public var deja: Bool = false
    }

    public enum Unite: Sendable, Hashable {
        case passe(Pas)
        case boucle(de: Int?, a: Int?, fois: Int, passages: Int, index: Int)
        case points(passages: Int, index: Int)
        case ici(Pas, passage: Int, total: Int)
        case reprise(bloc: String, numero: Int?)
        case suite(Pas)
        case choix([Pas])
    }

    public var unites: [Unite]
    public var ici: Pas?

    public init(session s: Session, aide: Aide, plan: Plan? = nil, garder: Int = 3) {
        let plan = plan ?? Plan(aide)
        let nav = s.chemin
        guard let bout = nav.indices.last, aide.bloc(nav[bout].bloc) != nil else { unites = []; ici = nil; return }
        var topo: [String: Int] = [:]
        for (i, id) in plan.ordre.enumerated() { topo[id] = i + 1 }
        func pas(_ id: String, _ idx: Int?) -> Pas {
            Pas(bloc: id, numero: topo[id], decision: aide.bloc(id)?.nature == .decision, index: idx)
        }
        var passe: [Pas] = []
        for i in 0..<bout where aide.bloc(nav[i].bloc) != nil {
            var p = pas(nav[i].bloc, i)
            p.fait = Self.complet(s, aide: aide, index: i)
            passe.append(p)
        }
        // Les boucles : une suite de 2 à 4 passages répétée, tous complets.
        enum U { case p(Pas); case b(de: Int?, a: Int?, n: Int, m: Int, idx: Int) }
        var us: [U] = []
        var i = 0
        while i < passe.count {
            var best: (l: Int, r: Int)? = nil
            for l in 2...4 {
                var r = 1
                while i + (r + 1) * l <= passe.count && (0..<l).allSatisfy({ passe[i + r * l + $0].bloc == passe[i + $0].bloc }) { r += 1 }
                if r >= 2 && passe[i..<(i + r * l)].allSatisfy(\.fait) && (best == nil || r * l > best!.r * best!.l) { best = (l, r) }
            }
            if let b = best {
                let a = passe[i], z = passe[i + b.l - 1]
                us.append(.b(de: a.numero, a: z.numero, n: b.r, m: b.l * b.r, idx: a.index ?? 0))
                i += b.l * b.r
            } else { us.append(.p(passe[i])); i += 1 }
        }
        let coupe = max(0, us.count - max(0, garder))
        var out: [Unite] = []
        for (k, u) in us.enumerated() {
            let fait: Bool, m: Int, idx: Int
            switch u {
            case .p(let p): fait = p.fait; m = 1; idx = p.index ?? 0
            case .b(_, _, _, let mm, let ix): fait = true; m = mm; idx = ix
            }
            if k < coupe && fait {
                if case .points(let n, let ix)? = out.last { out[out.count - 1] = .points(passages: n + m, index: ix) }
                else { out.append(.points(passages: m, index: idx)) }
            } else {
                switch u {
                case .p(let p): out.append(.passe(p))
                case .b(let de, let a, let n, let mm, let ix): out.append(.boucle(de: de, a: a, fois: n, passages: mm, index: ix))
                }
            }
        }
        let id = nav[bout].bloc
        let total = nav.filter { $0.bloc == id }.count
        let rang = nav[...bout].filter { $0.bloc == id }.count
        let here = pas(id, bout)
        out.append(.ici(here, passage: rang, total: total))
        if let back = s.ancres[nav[bout].visite], aide.bloc(back) != nil {
            out.append(.reprise(bloc: back, numero: topo[back]))
        } else if let b = aide.bloc(id) {
            let cibles = b.nature == .decision ? (b.options ?? []).compactMap(\.cible) : (b.suivant.map { [$0] } ?? [])
            var vus = Set<String>(), opts: [Pas] = []
            for c in cibles where aide.bloc(c) != nil && vus.insert(c).inserted {
                var o = pas(c, nil)
                o.deja = nav.contains { $0.bloc == c }
                opts.append(o)
            }
            if opts.count == 1 { out.append(.suite(opts[0])) } else if !opts.isEmpty { out.append(.choix(opts)) }
        }
        unites = out
        ici = here
    }

    /// `instComplete` : un bloc d'étapes est complet quand tout ce que « Continuer » attend est coché pour CE passage ;
    /// une décision, quand elle a été RÉPONDUE (le passage suivant, hors excursion, est l'une de ses cibles).
    public static func complet(_ s: Session, aide: Aide, index i: Int) -> Bool {
        guard s.chemin.indices.contains(i) else { return false }
        let p = s.chemin[i]
        guard let b = aide.bloc(p.bloc) else { return false }
        if b.nature == .decision {
            guard let j = s.chemin.indices.first(where: { $0 > i && s.ancres[s.chemin[$0].visite] == nil }) else { return false }
            let nx = s.chemin[j].bloc
            return (b.options ?? []).contains { $0.cible == nx }
        }
        let a = s.attendu(dans: p, aide: aide)
        return a.faites >= a.total
    }
}
