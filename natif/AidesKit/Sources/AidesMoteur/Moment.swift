import Foundation
import AidesModele

/// Le MOMENT d'une étape (A382, A1173, A1175) : quand elle se présente, et si elle retient « Continuer ».
///
/// Portage de `momentOf`, `momEvery`, `momGroup`, `momPass` et `visitNeed` de la PWA. Tout est PUR : la règle écrite
/// par l'auteur appliquée aux passages faits, aux coches et aux comptes. Rien n'est déduit ni recommandé — l'app dit
/// « C'est le moment » parce que l'auteur a écrit « un passage sur 2 », jamais d'après l'état d'un patient.
public struct Moment: Sendable, Hashable {
    public enum Etat: String, Sendable, Hashable {
        case attente     // `wait` : pas encore (case estompée, A474)
        case faite       // `gone` : une seule fois, déjà faite
        case maintenant  // `due`
        case auBesoin    // `need`
        case atteint     // `met` : le seuil de départ est atteint
    }
    public enum Pourquoi: String, Sendable, Hashable {
        case seuil = "from", echeance = "due", passage = "pass"
    }
    public var etat: Etat
    public var pourquoi: Pourquoi?
    /// L'étape retient « Continuer » (`req`).
    public var retient: Bool = false
    /// « un passage sur N » pas encore fait une seule fois : rien à dire (`first`).
    public var premier: Bool = false
    /// Passages depuis la dernière coche du groupe (`at`), quand on attend.
    public var depuis: Int?
    /// Le N de « un passage sur N ».
    public var n: Int?

    public init(_ etat: Etat, _ pourquoi: Pourquoi? = nil, retient: Bool = false, premier: Bool = false, depuis: Int? = nil, n: Int? = nil) {
        self.etat = etat; self.pourquoi = pourquoi; self.retient = retient; self.premier = premier; self.depuis = depuis; self.n = n
    }

    /// L'état d'un minuteur tel que le moment le lit (`momTm`).
    public enum EtatLu: Sendable, Hashable { case enMarche, echu, aucun }

    /// Le compte des passages d'un geste « un passage sur N » (`momPass`).
    public struct Passages: Sendable, Hashable {
        /// Le geste a été fait à un passage ANTÉRIEUR.
        public var deja: Bool
        /// Passages par un bloc du groupe depuis la dernière coche du groupe, celui visé compris.
        public var depuis: Int
        public init(deja: Bool, depuis: Int) { self.deja = deja; self.depuis = depuis }
    }

    /// `momEvery` : N borné à 2…9, 2 par défaut.
    public static func tousLes(_ it: Item) -> Int { Swift.max(2, Swift.min(9, it.tousLes ?? 2)) }

    /// `momTid` : le minuteur que relance la coche (lancé, ou via le compteur compté).
    public static func minuteurLie(_ it: Item, aide: Aide) -> String? {
        if let m = it.lance, !m.isEmpty { return m }
        guard let c = it.compte, let r = aide.compteurs.first(where: { $0.id == c })?.relance, !r.isEmpty else { return nil }
        return r
    }

    /// `momentOf`. `compte(id)` rend un compte ; `minuteur(id)` son état ; `dejaFaite` = cochée à un passage antérieur
    /// (pour « une fois ») ; `lie` = le minuteur que relance la coche ; `passages` = `momPass` pour « un passage sur N ».
    public static func de(_ it: Item, compte: (String) -> Int, minuteur: (String) -> EtatLu,
                          dejaFaite: Bool, lie: String?, passages: Passages?) -> Moment? {
        guard it.aPartirDe != nil || it.repetition != nil else { return nil }
        // A1173 : dès que le geste a été fait une fois dans la boucle, seul le compte des passages parle ; jamais de `req`.
        if it.repetition == .unPassageSurN, let ps = passages, ps.deja {
            let n = tousLes(it)
            return ps.depuis < n ? Moment(.attente, .passage, depuis: ps.depuis, n: n) : Moment(.maintenant, .passage, n: n)
        }
        // A2128 : cochée à un passage antérieur, elle est faite, AVANT même le seuil. La PWA lit le seuil d'abord : l'étape
        // paraissait encore à venir, puis « Déjà faite » au moment d'agir (question de V, 01/01).
        if it.repetition == .uneFois, dejaFaite { return Moment(.faite) }
        let fr = it.aPartirDe
        if let fr, compte(fr.compteur) < fr.n { return Moment(.attente, .seuil) }
        if it.repetition == .unPassageSurN {
            return fr != nil ? Moment(.atteint) : Moment(.maintenant, .passage, premier: true, n: tousLes(it))
        }
        if it.repetition == .aEcheance, let lie {   // sans minuteur : repli « à chaque passage »
            switch minuteur(lie) {
            case .enMarche: return Moment(.attente, .echeance)
            case .echu: return Moment(.maintenant, retient: true)
            case .aucun: break
            }
        }
        if it.repetition == .auBesoin { return Moment(.auBesoin) }
        return fr != nil ? Moment(.atteint, retient: true) : nil
    }

    /// `momGroup` : les étapes dont la coche fait la même chose (même minuteur lancé, même compteur compté) sont le même
    /// geste dans deux branches. Sans lien, l'étape est seule. Rend `[idBloc: [index]]`.
    public static func groupe(_ it: Item, aide: Aide) -> [String: [Int]] {
        func cle(_ x: Item) -> String {
            if let s = x.lance, !s.isEmpty { return "t" + s }
            if let c = x.compte, !c.isEmpty { return "n" + c }
            return ""
        }
        let k = cle(it)
        var g: [String: [Int]] = [:]
        for b in aide.blocs where b.nature == .faire {
            for (i, x) in aide.items(du: b).enumerated() where x.id == it.id || (!k.isEmpty && cle(x) == k) {
                g[b.id, default: []].append(i)
            }
        }
        return g
    }

    /// `momPass` : sur le chemin `chemin`, jusqu'au passage `visite` compris (nil : tout le chemin, aucun passage ajouté).
    public static func passages(_ it: Item, aide: Aide, chemin: [Session.Passage], coches: Set<String>, visite: Int?) -> Passages {
        let g = groupe(it, aide: aide)
        var p = chemin.count
        if let visite { p = chemin.firstIndex(where: { $0.visite == visite }) ?? (chemin.count - 1) }
        var deja = false, depuis = 0
        var v = 0
        while v <= p && v < chemin.count {
            defer { v += 1 }
            let pas = chemin[v]
            guard let ix = g[pas.bloc] else { continue }
            if v < p && ix.contains(where: { coches.contains(Session.cle(pas, $0)) }) { deja = true; depuis = 0 }
            else if deja || v == p { depuis += 1 }
        }
        return Passages(deja: deja, depuis: depuis)
    }
}

extension Session {
    /// L'état d'un minuteur pour le moment (`momTm`).
    public func etatLu(_ id: String, aide: Aide) -> Moment.EtatLu {
        guard let m = minuteurs[id] else { return .aucun }
        if estEchu(id, aide: aide) { return .echu }
        return m.enMarche ? .enMarche : .aucun
    }

    /// `stepMoment` : le moment de l'étape `index` du passage `p` (le courant par défaut).
    public func moment(_ index: Int, dans p: Passage? = nil, aide: Aide) -> Moment? {
        guard let p = p ?? passageCourant, let b = aide.bloc(p.bloc) else { return nil }
        let items = aide.items(du: b)
        guard items.indices.contains(index) else { return nil }
        let it = items[index]
        let ps = it.repetition == .unPassageSurN ? Moment.passages(it, aide: aide, chemin: chemin, coches: coches, visite: p.visite) : nil
        let suffixe = ":\(p.bloc):\(index)", prefixe = "\(p.visite):"
        let deja = it.repetition == .uneFois && coches.contains { $0.hasSuffix(suffixe) && !$0.hasPrefix(prefixe) }
        return Moment.de(it, compte: { compteurs[$0] ?? 0 }, minuteur: { etatLu($0, aide: aide) },
                         dejaFaite: deja, lie: Moment.minuteurLie(it, aide: aide), passages: ps)
    }

    /// Ce qui manque avant le moment d'une étape qui attend un seuil : « 2 chocs délivrés » (`momRestLbl`, A570).
    public func resteAvant(_ it: Item, aide: Aide) -> String? {
        guard let fr = it.aPartirDe else { return nil }
        let c = aide.compteurs.first { $0.id == fr.compteur }
        let r = Swift.max(1, fr.n - (compteurs[fr.compteur] ?? c?.depart ?? 0))
        var nom = Libelle.parties(c?.libelle ?? "").nom
        if nom.isEmpty { nom = "compteur" }
        // « Chocs » → « chocs », mais un sigle (« CEE ») reste tel quel (A576).
        let l = Array(nom)
        if l.count > 1, l[0].isUppercase, l[1].isLowercase { nom = l[0].lowercased() + String(l.dropFirst()) }
        if r == 1 { nom = nom.split(separator: " ").map { $0.count > 3 && $0.hasSuffix("s") ? String($0.dropLast()) : String($0) }.joined(separator: " ") }
        return "\(r)\u{00A0}\(nom)"
    }

    /// « Pas faite » : une étape « une seule fois » cochée par erreur à un passage antérieur redevient à faire (A2128). Sans cela
    /// « Déjà faite » ne se corrigeait plus : on ne décoche que le passage en cours.
    public mutating func pasFaite(_ index: Int, aide: Aide, t: Date) {
        guard let p = passageCourant, let b = aide.bloc(p.bloc), aide.items(du: b).indices.contains(index) else { return }
        let it = aide.items(du: b)[index]
        for k in coches.filter({ $0.hasSuffix(":\(p.bloc):\(index)") }).sorted() {
            coches.remove(k)
            decocher(it, cle: k, aide: aide, t: t)
        }
        enregistreeLe = t
    }

    /// `visitNeed` : ce que « Continuer » attend du passage `p` (le courant par défaut). Une étape de revue se fait à
    /// côté et ne retient pas (A396) ; une étape cochée compte toujours.
    public func attendu(dans p: Passage? = nil, aide: Aide) -> (total: Int, faites: Int) {
        guard let p = p ?? passageCourant, let b = aide.bloc(p.bloc), b.nature != .decision else { return (0, 0) }
        var tot = 0, dn = 0
        for (i, it) in aide.items(du: b).enumerated() where it.revue == nil {
            let on = coches.contains(Self.cle(p, i))
            let mo = moment(i, dans: p, aide: aide)
            if on || mo == nil || mo!.retient { tot += 1; if on { dn += 1 } }
        }
        return (tot, dn)
    }

    /// « n étapes restantes » (A972, A1236) : ce qui retient encore « Continuer » sur le bloc courant.
    public func restantes(_ aide: Aide) -> Int { let a = attendu(aide: aide); return a.total - a.faites }

    /// `ovVoirSuivante` (A1236) : la première étape non cochée qui retient « Continuer ».
    public func suivanteARetenir(_ aide: Aide) -> Int? {
        guard let p = passageCourant, let b = aide.bloc(p.bloc), b.nature != .decision else { return nil }
        for (i, it) in aide.items(du: b).enumerated() where it.revue == nil && !coches.contains(Self.cle(p, i)) {
            let mo = moment(i, aide: aide)
            if mo == nil || mo!.retient { return i }
        }
        return nil
    }

    /// `stepsDone` : étapes cochées au DERNIER passage de chaque bloc, sur les étapes des blocs du parcours (A922) —
    /// ceux que `flowPlan` numérote : atteints depuis le départ, plus les orphelins qui ne sont ni une complication
    /// déclarée ni une revue. Une complication jamais atteinte par la séquence n'en fait pas partie.
    public func etapesFaites(_ aide: Aide) -> (faites: Int, total: Int) {
        var d = 0, t = 0
        let tronc = Self.blocsDuParcours(aide)
        for b in aide.blocs where b.nature != .decision && tronc.contains(b.id) {
            let n = aide.items(du: b).count
            t += n
            if let dernier = chemin.last(where: { $0.bloc == b.id }) {
                d += (0..<n).filter { coches.contains(Self.cle(dernier, $0)) }.count
            }
        }
        return (d, t)
    }

    /// L'ensemble des blocs que `flowPlan` range dans le parcours (l'ordre n'importe pas ici).
    static func blocsDuParcours(_ aide: Aide) -> Set<String> {
        guard let premier = aide.blocs.first else { return [] }
        var vus = Set<String>()
        func suivre(_ id: String) {
            var pile = [id]
            while let x = pile.popLast() {
                guard let b = aide.bloc(x), vus.insert(x).inserted else { continue }
                if b.nature == .decision { pile += (b.options ?? []).compactMap(\.cible) }
                else if let s = b.suivant { pile.append(s) }
            }
        }
        suivre(aide.bloc(aide.depart)?.id ?? premier.id)
        let complications = Set(aide.excursions.map(\.cible))
        for b in aide.blocs where !vus.contains(b.id) && !complications.contains(b.id) && b.nature != .revue { suivre(b.id) }
        return vus
    }

    /// A1174 : sur une DÉCISION, les gestes « un passage sur N » déjà commencés dont c'est le prochain passage.
    public func auProchainPassage(_ aide: Aide) -> [Item] {
        guard let b = blocCourant(aide), b.nature == .decision else { return [] }
        let cibles = Set((b.options ?? []).compactMap(\.cible))
        var vus = Set<String>(), out: [Item] = []
        for x in aide.blocs where cibles.contains(x.id) && x.nature != .decision {
            for it in aide.items(du: x) where it.repetition == .unPassageSurN {
                let k = it.lance.map { "t" + $0 } ?? it.compte.map { "n" + $0 } ?? "i" + it.id
                guard vus.insert(k).inserted else { continue }
                let ps = Moment.passages(it, aide: aide, chemin: chemin, coches: coches, visite: nil)
                if ps.deja && Moment.tousLes(it) - ps.depuis <= 1 { out.append(it) }
            }
        }
        return out
    }
}

/// L'étiquette d'un moment (`momTag`, A570, A1175) : un mot, et son registre. Une couleur n'est jamais seule : le mot
/// porte toujours le sens (règle 8).
public struct Etiquette: Sendable, Hashable {
    public enum Registre: Sendable, Hashable {
        case neutre     // « Pas encore », un seuil à atteindre, « À l'échéance » en attente
        case atteint    // le seuil est atteint : c'est à faire
        case moment     // « C'est le moment »
        case faite      // « Déjà faite » : la seule qui porte une coche (A2128)
        case besoin     // « Au besoin »
    }
    public var mot: String
    public var registre: Registre
    /// L'étape attend son moment : case estompée, pointillée, sans registre CRITIQUE/VIGILANCE (A398).
    public var enAttente: Bool

    public init(mot: String, registre: Registre, enAttente: Bool) {
        self.mot = mot; self.registre = registre; self.enAttente = enAttente
    }

    public static func de(_ it: Item, moment mo: Moment?, aide: Aide) -> Etiquette? {
        guard let mo else { return nil }
        func seuil() -> String {
            guard let fr = it.aPartirDe else { return "" }
            let nom = Libelle.parties(aide.compteurs.first { $0.id == fr.compteur }?.libelle ?? "").nom
            return (nom.isEmpty ? "Compteur" : nom) + " ≥ \(fr.n)"
        }
        if mo.pourquoi == .passage {
            if mo.premier { return nil }
            return mo.etat == .maintenant ? Etiquette(mot: "C’est le moment", registre: .moment, enAttente: false)
                                          : Etiquette(mot: "Pas encore", registre: .neutre, enAttente: true)
        }
        switch mo.etat {
        case .attente: return Etiquette(mot: mo.pourquoi == .echeance ? "À l’échéance" : seuil(), registre: .neutre, enAttente: true)
        case .atteint: return Etiquette(mot: seuil(), registre: .atteint, enAttente: false)
        case .maintenant: return Etiquette(mot: "C’est le moment", registre: .moment, enAttente: false)
        case .faite: return Etiquette(mot: "Déjà faite", registre: .faite, enAttente: false)
        case .auBesoin: return Etiquette(mot: "Au besoin", registre: .besoin, enAttente: false)
        }
    }
}

/// `tmLabelParts` : « Adrénaline (1 mg) » → nom « Adrénaline », précision « 1 mg ».
public enum Libelle {
    private static let precision = RegexFixe(/(.*\S)\s*\(([^()]{2,})\)/), parenthese = RegexFixe(/\s*\([^()]*\)\s*$/), elide = RegexFixe(/([ld])['’].*/)
    public static func parties(_ libelle: String) -> (nom: String, precision: String) {
        let t = libelle.trimmingCharacters(in: .whitespacesAndNewlines)
        if t.hasSuffix(")"), let m = t.wholeMatch(of: precision.r) { return (String(m.1), String(m.2)) }
        return (t, "")
    }

    /// Le nom sur deux lignes, coupé entre deux mots là où elles sont le plus égales ; un mot seul reste entier.
    public static func deuxLignes(_ nom: String) -> String {
        let L = nom.split(separator: " ").map(String.init)
        let coupes = (1..<max(L.count, 1)).map { (L[..<$0].joined(separator: " "), L[$0...].joined(separator: " ")) }
        guard let c = coupes.min(by: { max($0.0.count, $0.1.count) < max($1.0.count, $1.1.count) }) else { return nom }
        return c.0 + "\n" + c.1
    }

    /// Budgets du nom court d'office (`SHORT_TM`, `SHORT_CX`).
    public static let budgetMinuteur = 14, budgetComplication = 20
    private static let mots_vides: Set<String> = ["après", "avant", "de", "du", "des", "la", "le", "les", "en", "pour",
                                                  "sur", "avec", "et", "au", "aux", "à", "par", "d", "l"]

    /// `shortCut` : « Réévaluation » → « Rééval. » — coupe après la première consonne qui suit la 5ᵉ lettre.
    static func coupe(_ w: String) -> String {
        let c = Array(w), voyelles = Set("aeiouyàâäéèêëîïôöùûü")
        var i = 4
        while i < c.count - 2, voyelles.contains(Character(c[i].lowercased())) { i += 1 }
        return String(c.prefix(i + 1)) + "."
    }

    /// `autoShort` : le nom court d'office d'un MINUTEUR, qui se distingue par son dernier mot (« Réévaluation après
    /// adrénaline » → « Rééval. adrén. ») — pur, stable d'un rendu à l'autre (la capsule s'y fie).
    public static func court(_ nom: String, max: Int = budgetMinuteur) -> String {
        let plein = nom.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        var s = plein.replacing(parenthese.r, with: "").trimmingCharacters(in: .whitespaces)
        if s.isEmpty { s = plein }
        if s.count <= max { return s }
        var ws = s.split(separator: " ").map(String.init).enumerated().filter { i, x in
            if i == 0 { return true }
            var k = x.lowercased()
            if let m = k.wholeMatch(of: elide.r) { k = String(m.1) }
            return !mots_vides.contains(k)
        }.map(\.element)
        s = ws.joined(separator: " "); if s.count <= max { return s }
        if ws.count > 1 {
            for i in 0..<(ws.count - 1) where ws[i].count > 6 {
                ws[i] = coupe(ws[i]); s = ws.joined(separator: " "); if s.count <= max { return s }
            }
        }
        let l = ws.count - 1
        if ws[l].count > 6 { ws[l] = coupe(ws[l]); s = ws.joined(separator: " "); if s.count <= max { return s } }
        // Au-delà : le premier (la nature) et le dernier (le discriminant).
        while ws.count > 2, ws.joined(separator: " ").count > max { ws.remove(at: 1) }
        return ws.joined(separator: " ")
    }

    /// `autoShortHead` : une COMPLICATION se nomme par son premier mot — on retire les derniers, jamais on ne l'abrège.
    public static func courtTete(_ nom: String, max: Int = budgetComplication) -> String {
        var ws = nom.split(whereSeparator: \.isWhitespace).map(String.init)
        while ws.count > 1, ws.joined(separator: " ").count > max { ws.removeLast() }
        return ws.joined(separator: " ")
    }
}

extension Aide {
    /// `jalonCondLbl` : la condition d'un jalon en mots — « Chocs délivrés ≥ 3 » (le nom sans l'unité, A1225), ou
    /// « à partir du 2ᵉ passage ».
    public func conditionJalon(_ j: Jalon) -> String {
        if j.mesure == .compte {
            let c = compteurs.first { $0.id == j.compteur }
            let nom = c.map { Libelle.parties($0.libelle).nom } ?? ""
            return (nom.isEmpty ? "compteur" : nom) + " ≥ \(j.n)"
        }
        return "à partir du " + (j.n == 1 ? "1ᵉʳ" : "\(j.n)ᵉ") + " passage"
    }

}
