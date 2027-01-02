import Foundation
import AidesModele

/// UNE SÉANCE DE RÉVISION (`_ap` de la PWA, A1552) : ses exercices, où l'on en est, ce qu'on a tapé, ce qu'on s'est donné.
public struct SeanceRevision: Sendable, Equatable {
    /// L'heure de départ (ms) : ce qui distingue deux séances.
    public var debut: Double
    public var el: String
    /// L'empreinte du texte au départ : modifié depuis, la séance n'est plus proposée.
    public var empreinte: String
    public var exercices: [Exercice]
    public var i = 0
    public var notes: [Jugement] = []
    /// Ce qu'on tape : une case par valeur manquante, ou la réponse ouverte.
    public var saisies: [String] = []
    /// L'ordre proposé, tant qu'on ne l'a pas fait vérifier et après.
    public var ordre: [Int] = []
    /// La correction est montrée.
    public var vu = false
    /// Un cas clinique : le lieu dont il est le cas de la semaine, le chapitre joué, et le sujet d'un cas libre (`el` est alors vide).
    public var semaine: IA.Lieu?
    public struct ChapitreJoue: Sendable, Equatable { public var i: Int, lieu: IA.Lieu, hebdo: Bool }
    public var chapitre: ChapitreJoue?
    public var sujet = ""
    /// Ce que l'IA a relu de la réponse montrée.
    public var relue: IA.Relecture?

    public init(debut: Double, el: String, empreinte: String, exercices: [Exercice]) {
        self.debut = debut; self.el = el; self.empreinte = empreinte; self.exercices = exercices
        preparer()
    }

    public var exercice: Exercice? { exercices.indices.contains(i) ? exercices[i] : nil }
    public var finie: Bool { i >= exercices.count }
    public var sues: Int { notes.filter { $0 == .ok }.count }

    mutating func preparer() {
        vu = false; relue = nil
        saisies = Array(repeating: "", count: exercice.map { $0.k == .trou ? $0.vals.count : 1 } ?? 0)
        ordre = exercice?.melange ?? []
    }

    /// Y a-t-il quelque chose à reprendre ? (`apprRunVaut`) Rien de répondu ni de tapé : non.
    public var vaut: Bool {
        guard !finie, let x = exercice else { return false }
        if x.cas != nil { return !vu }   // un cas dont la correction est montrée est fini (A1038)
        return x.ia || i > 0 || vu || x.k == .ordre && ordre != x.melange || saisies.contains { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }

    // MARK: - La correction

    public var verdicts: [Verdict] {
        guard let x = exercice, x.k == .trou else { return [] }
        return x.vals.enumerated().map { Apprendre.compare(attendu: $1, donne: saisies.indices.contains($0) ? saisies[$0] : "") }
    }

    /// L'étape montrée à cette place est-elle la bonne ? Deux étapes au même texte se valent.
    public func aSaPlace(_ place: Int) -> Bool {
        guard let x = exercice, ordre.indices.contains(place), x.etapes.indices.contains(ordre[place]) else { return false }
        return x.etapes[ordre[place]] == x.etapes[place]
    }

    /// Ce que vaut une réponse que l'app corrige elle-même (texte à trous, ordre) ; une question ouverte se juge soi-même.
    public var jugement: Jugement? {
        guard let x = exercice else { return nil }
        switch x.k {
        case .trou: let v = verdicts; return v.allSatisfy { $0 == .ok } ? .ok : v.contains { $0 != .non } ? .part : .no
        case .ordre: let n = ordre.indices.filter(aSaPlace).count; return n == ordre.count ? .ok : n * 2 >= ordre.count ? .part : .no
        case .libre: return nil
        }
    }

    /// Passer à la suite (`apprNote`).
    public mutating func noter(_ j: Jugement) {
        guard !finie else { return }
        notes = Array(notes.prefix(i)) + [j]
        i += 1
        preparer()
    }

    public mutating func deplacer(_ de: Int, _ vers: Int) {
        guard !vu, ordre.indices.contains(de), ordre.indices.contains(vers), de != vers else { return }
        ordre.insert(ordre.remove(at: de), at: vers)
    }

    // MARK: - Gardée sur l'appareil

    /// Un exercice n'est gardé que par son identifiant : il se refait depuis l'élément.
    func json(a: Double) -> JSON {
        var o: [String: JSON] = ["r": .number(debut), "el": .string(el), "sg": .string(empreinte), "i": .number(Double(i)), "at": .number(a), "vu": .bool(vu),
                 "sco": .array(notes.map { .string($0.rawValue) }), "dr": .array(saisies.map(JSON.string)), "ord": .array(ordre.map { .number(Double($0)) }),
                 "sem": .string(semaine?.rawValue ?? ""), "w": .string(Apprendre.semaine()), "sj": .string(sujet),
                 "X": .array(exercices.map(Self.json))]
        if let c = chapitre { o["ch"] = ["i": .number(Double(c.i)), "l": .string(c.lieu.rawValue), "hebdo": .bool(c.hebdo)] }
        if let relue { o["ia"] = relue.json }
        return .object(o)
    }
    /// Un exercice tiré du texte n'est gardé que par son identifiant ; ce qu'une IA a écrit l'est en entier.
    private static func json(_ x: Exercice) -> JSON {
        func t(_ l: [String]) -> JSON { .array(l.map(JSON.string)) }
        if let c = x.cas {
            return ["k": "c", "lieu": .string(c.lieu.rawValue), "ctx": .string(x.ctx), "q": .string(x.q), "libre": .bool(c.libre), "cible": .bool(c.cible),
                    "rep": t(c.libre || c.cible ? x.rep : []), "src": t(c.phrases), "so": .string(c.source)]
        }
        if x.ia { return ["k": "q", "q": .string(x.q), "rep": t(x.rep)] }
        return ["id": .string(x.id), "mix": .array(x.melange.map { .number(Double($0)) })]
    }

    /// `apprRunIn` : la séance prête à jouer, ou rien — périmée (sept jours), malformée, texte changé, exercice disparu.
    static func lue(_ o: JSON, element: Element?, maintenant now: Double) -> (seance: SeanceRevision, a: Double)? {
        let libre = o["el"].chaine == ""
        guard let at = o["at"].nombre, at <= now + 864e5, now - at < EtatReprendre.dureeMs, let r = o["r"].nombre, r.isFinite,
              libre || element.map({ o["el"].chaine == $0.id && $0.commun.supprimeLe == nil && o["sg"].chaine == empreinte($0) }) == true,
              let X = o["X"].tableau, (1...8).contains(X.count), let id = o["i"].nombre, id >= 0, id < Double(X.count), id == id.rounded(),
              let sco = o["sco"].tableau, sco.count == Int(id) else { return nil }
        let notes = sco.compactMap { $0.chaine.flatMap(Jugement.init) }
        guard notes.count == sco.count else { return nil }
        func perm(_ j: JSON, _ n: Int) -> [Int]? {
            let l = (j.tableau ?? []).compactMap { $0.nombre.map { Int(max(-1, min(99, $0))) } }
            return l.sorted() == Array(0..<n) ? l : nil
        }
        if libre, X.count != 1 || X[0]["k"] != "c" || X[0]["libre"] != .bool(true) { return nil }
        let e = libre ? nil : element, w = o["w"].chaine == Apprendre.semaine()
        let C: [Chapitre] = if case .protocole(let p)? = e { Apprendre.chapitres(p.texte) } else { [] }
        var chap: ChapitreJoue?
        if !C.isEmpty, let l = IA.Lieu(rawValue: o["ch"]["l"].chaine ?? "") {
            let i = o["ch"]["i"].nombre.flatMap { n in C.indices.first { Double($0) == n } }
            chap = .init(i: i ?? -1, lieu: l, hebdo: o["ch"]["hebdo"] == .bool(true) && w)
        }
        func txt(_ v: JSON) -> [String] { (v.tableau ?? []).compactMap(\.chaine).filter { !Apprendre.trim($0).isEmpty }.prefix(60).map { Apprendre.prefixe($0, 400) } }
        let par = Dictionary((e.map(Apprendre.exercices) ?? []).map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        var exos: [Exercice] = []
        for (j, x) in X.enumerated() {
            if x["k"] == "q" || x["k"] == "c" {
                let q = Apprendre.prefixe(x["q"].chaine ?? "", 2400), rep = txt(x["rep"])
                if Apprendre.trim(q).isEmpty { return nil }
                if x["k"] == "q" {
                    if rep.isEmpty { return nil }
                    var y = Exercice(k: .libre, id: "qia\(j)", ctx: "Question écrite par votre IA")
                    y.ia = true; y.q = q; y.rep = rep; y.md = rep.map { "- " + $0 }.joined(separator: "\n")
                    exos.append(y); continue
                }
                guard let l = IA.Lieu(rawValue: x["lieu"].chaine ?? "") else { return nil }
                let cible = x["cible"] == .bool(true)
                if (libre || cible) && rep.isEmpty { return nil }
                var y = Exercice(k: .libre, id: "cas", ctx: Apprendre.prefixe(x["ctx"].chaine ?? "", 240)), c = InfoCas(lieu: l)
                y.q = q
                if let e {
                    let t = Apprendre.casTexte(e, chap.flatMap { C.indices.contains($0.i) ? C[$0.i] : nil })
                    c.cible = cible; y.rep = cible ? rep : t.lignes; y.md = t.md
                } else {
                    let s = txt(x["src"])
                    c.libre = true; c.phrases = s.count == rep.count ? s : []; c.source = Apprendre.prefixe(x["so"].chaine ?? "", 240); y.rep = rep
                }
                y.cas = c; exos.append(y); continue
            }
            guard var y = x["id"].chaine.flatMap({ par[$0] }) else { return nil }
            if y.k == .ordre { guard let m = perm(x["mix"], y.etapes.count) else { return nil }; y.melange = m }
            exos.append(y)
        }
        var s = SeanceRevision(debut: r, el: e?.id ?? "", empreinte: e.map(empreinte) ?? "", exercices: exos)
        s.i = Int(id); s.notes = notes; s.preparer()
        let dr = (o["dr"].tableau ?? []).map { Apprendre.prefixe($0.chaine ?? "", 2000) }
        if dr.count == s.saisies.count { s.saisies = dr }
        if s.exercice?.k == .ordre, let m = perm(o["ord"], s.ordre.count) { s.ordre = m }
        s.vu = o["vu"] == .bool(true)
        s.semaine = w ? IA.Lieu(rawValue: o["sem"].chaine ?? "") : nil; s.chapitre = chap; s.sujet = Apprendre.prefixe(o["sj"].chaine ?? "", 80)
        // La relecture d'une IA est recontrôlée contre le texte.
        if s.vu, o["ia"].objet != nil, let x = s.exercice { s.relue = .relue(o["ia"], texte: x.rep.joined(separator: "\n"), reponse: s.saisies.first ?? "") }
        return (s, at)
    }

    public static func empreinte(_ e: Element) -> String {
        if case .protocole(let p) = e { return EtatReprendre.empreinte(p.texte) }
        return EtatReprendre.empreinte(Apprendre.texte(e))
    }

    /// « exercice 3 sur 8 », ou « question 2 sur 4 » quand il n'y a que des questions ouvertes.
    public var ou: String { (exercices.allSatisfy { $0.k == .libre } ? "question " : "exercice ") + "\(i + 1) sur\u{a0}\(exercices.count)" }
}

/// Ce que l'appareil retient de la révision (`ac-appr`, A853, A891) : les résultats par exercice, les séances finies, ce qu'on
/// ne veut plus se voir proposer, et la séance interrompue. Il suit le compte au format commun (`EtatCompte`, A2207), sauf la séance.
public struct EtatApprendre: Sendable, Equatable {
    public struct Resultat: Sendable, Equatable { public var r: Jugement; public var a: Double }
    public struct Faite: Sendable, Hashable { public var el: String; public var a: Double; public var n: Int; public var ok: Int }

    /// `idElement|idExercice`.
    public var resultats: [String: Resultat] = [:]
    public var faites: [Faite] = []
    public var ecartes: Set<String> = []
    /// `nou` : quand on a écarté, ou proposé de nouveau.
    var ecartesLe: [String: Double] = [:]
    /// `cu` : quand la façon, le lieu ou la source ont changé.
    var cu = 0.0
    /// La façon de réviser retenue : avec votre IA (A1484).
    public var modeIA = false
    /// Les derniers cas joués, ceux de la semaine, les chapitres, ce qu'un texte ne dit pas d'un lieu (`id|lieu`).
    var casDates: [Datee] = [], horsLieu: Set<String> = []
    public internal(set) var semaine = SemaineCas(), chapitres: [String: ChoixChapitre] = [:]
    /// Les cas libres : leurs sujets, leur source, les recommandations déjà jouées ; et le lieu retenu.
    var libresDates: [Datee] = [], pubmedDates: [Datee] = []
    public internal(set) var source = SourceLibre.aucune, lieu = IA.Lieu.urgences
    /// La séance gardée, telle qu'écrite : relue contre le texte d'aujourd'hui au moment de la proposer.
    var seance: JSON?

    public var casJoues: [String] { casDates.map(\.v) }
    public var sujetsLibres: [String] { libresDates.map(\.v) }
    public var pubmedJoues: [String] { pubmedDates.map(\.v) }
    /// Une valeur et la dernière fois qu'elle a servi.
    struct Datee: Sendable, Equatable { var v: String, at: Double }
    /// Une fois chacune, à sa dernière date, la plus récente en dernier.
    static func jouer(_ L: inout [Datee], _ v: String, _ max: Int) {
        let at = Bibliotheque.tic(L.map(\.at).max() ?? 0)
        L = (L.filter { $0.v != v } + [Datee(v: v, at: at)]).suffix(max)
    }

    public init() {}

    /// Le document du format commun, et la séance, qui reste ici.
    var json: JSON {
        guard let seance, var o = document.objet else { return document }
        o["run"] = seance
        return .object(o)
    }
    var document: JSON {
        let o: [String: JSON] = [
            "res": .object(resultats.mapValues { ["r": .string($0.r.rawValue), "at": .number($0.a)] }),
            "his": .array(faites.map { ["el": .string($0.el), "at": .number($0.a), "n": .number(Double($0.n)), "ok": .number(Double($0.ok))] }),
            "non": .object(Dictionary(uniqueKeysWithValues: ecartes.map { ($0, .number(1)) })), "nou": .object(ecartesLe.mapValues(JSON.number)), "cu": .number(cu)]
        return .object(o.merging(jsonIA) { a, _ in a })
    }

    private static func idSur(_ s: String) -> Bool { GardeFous.idSur(s) && !GardeFous.cleInterdite(s) }
    private static func heure(_ v: JSON) -> Double { v.nombre.flatMap { $0.isFinite && $0 > 0 ? $0 : nil } ?? 0 }

    /// `sanitizeAppr`, pour ce qui existe ici.
    static func lu(_ x: JSON) -> EtatApprendre {
        var o = EtatApprendre()
        for (k, v) in x["res"].objet ?? [:] {
            let c = k.split(separator: "|", omittingEmptySubsequences: false).map(String.init)
            guard c.count == 2, idSur(c[0]), !c[1].isEmpty, c[1].utf8.count <= 80, let r = v["r"].chaine.flatMap(Jugement.init) else { continue }
            o.resultats[k] = Resultat(r: r, a: heure(v["at"]))
        }
        o.borner()
        for h in (x["his"].tableau ?? []).suffix(30) {
            guard let el = h["el"].chaine, idSur(el) else { continue }
            func n(_ v: JSON) -> Int { Int(max(0, min(99, (v.nombre ?? 0).rounded(.down)))) }
            o.faites.append(Faite(el: el, a: heure(h["at"]), n: n(h["n"]), ok: n(h["ok"])))
        }
        let nou = (x["nou"].objet ?? [:]).filter { idSur($0.key) }.mapValues(heure).filter { $0.value > 0 }, non = Set((x["non"].objet ?? [:]).keys.filter(idSur))
        let K = Set(non.union(nou.keys).sorted { let a = nou[$0] ?? 0, b = nou[$1] ?? 0; return a != b ? a > b : EtatVeille.avant($0, $1) }.prefix(EtatCompte.ecartesMax))
        o.ecartes = non.intersection(K); o.ecartesLe = nou.filter { K.contains($0.key) }; o.cu = heure(x["cu"])
        if x["run"].objet != nil { o.seance = x["run"] }
        o.lireIA(x)
        return o
    }

    /// Quatre mille résultats au plus, les plus récents.
    mutating func borner() {
        guard resultats.count > 4000 else { return }
        for k in resultats.sorted(by: { $0.value.a != $1.value.a ? $0.value.a > $1.value.a : EtatVeille.avant($0.key, $1.key) }).dropFirst(4000).map(\.key) { resultats[k] = nil }
    }

    public func resultats(de el: String) -> [String: Resultat] {
        var o: [String: Resultat] = [:]
        for (k, v) in resultats where k.hasPrefix(el + "|") { o[String(k.dropFirst(el.count + 1))] = v }
        return o
    }
}

/// Les exercices d'un élément, gardés tant qu'il n'a pas changé (A856) : la page les demande plusieurs fois par dessin.
@MainActor final class MemoExercices {
    private var par: [String: (a: Double, n: Int, x: [Exercice])] = [:]
    func de(_ e: Element) -> [Exercice] {
        let n: Int = switch e { case .aide(let a): a.items.count; case .protocole(let p): p.texte.utf8.count }
        if let m = par[e.id], m.a == e.commun.modifieLe, m.n == n { return m.x }
        let x = Apprendre.exercices(e)
        par[e.id] = (e.commun.modifieLe, n, x)
        return x
    }
    private var riches: [String: (a: Double, n: Int, r: Int)] = [:]
    func richesse(_ e: Element) -> Int {
        let n: Int = switch e { case .aide(let a): a.items.count; case .protocole(let p): p.texte.utf8.count }
        if let m = riches[e.id], m.a == e.commun.modifieLe, m.n == n { return m.r }
        let r = Apprendre.richesse(e)
        riches[e.id] = (e.commun.modifieLe, n, r)
        return r
    }
}

extension Bibliotheque {
    private var ms: Double { Date.now.timeIntervalSince1970 * 1000 }

    /// Une session tourne : la révision attend (règle 11).
    public var apprendreAttend: Bool { !sessions.isEmpty }

    public func exercices(de e: Element) -> [Exercice] { memoExercices.de(e) }

    /// `apprEls` : ce que l'on peut LIRE, hors brouillons, et qui porte au moins deux exercices.
    public var revisables: [Element] {
        catalogue.visibles.filter { $0.commun.statut != .brouillon && exercices(de: $0).count >= 2 }.sorted { Apprendre.avantDansLOrdre($0.id, $1.id) }
    }

    /// Le sujet de la semaine, le même pour toute l'équipe.
    public func sujetDeLaSemaine(parmi L: [Element], _ d: Date = .now) -> Element? {
        let id = Apprendre.sujet(L.map(\.id), ecartes: apprendre.ecartes, semaine: Apprendre.semaine(d))
        return L.first { $0.id == id }
    }

    /// `apprARevoir` (A1581) : les éléments dont un point a été manqué à la dernière réponse, le plus récent d'abord.
    public func aRevoir(parmi L: [Element]) -> [(element: Element, n: Int)] {
        var par: [String: [String: EtatApprendre.Resultat]] = [:]
        for (k, v) in apprendre.resultats where v.r != .ok {
            guard let b = k.firstIndex(of: "|") else { continue }
            par[String(k[..<b]), default: [:]][String(k[k.index(after: b)...])] = v
        }
        return L.compactMap { e -> (Element, Int, Double)? in
            guard !apprendre.ecartes.contains(e.id), let R = par[e.id] else { return nil }
            let m = exercices(de: e).compactMap { R[$0.id] }
            return m.isEmpty ? nil : (e, m.count, m.map(\.a).max() ?? 0)
        }
        .sorted { $0.2 > $1.2 }.map { ($0.0, $0.1) }
    }

    /// La dernière séance finie sur un élément.
    public func derniereRevision(de id: String) -> EtatApprendre.Faite? { apprendre.faites.last { $0.el == id } }

    /// Une séance neuve (`apprStartTexte`) : huit exercices au plus, ce qui a été manqué d'abord.
    /// `ouvertes` : seulement des questions ouvertes, que l'IA relira (A866).
    public func seance(sur id: String, ouvertes: Bool = false, _ d: Date = .now) -> SeanceRevision? {
        guard !apprendreAttend, let e = element(id), e.commun.supprimeLe == nil else { return nil }
        let x = Apprendre.seance(tirage(e, ouvertes: ouvertes), resultats: apprendre.resultats(de: id).mapValues(\.r), graine: Apprendre.semaine(d) + id)
        return x.isEmpty ? nil : SeanceRevision(debut: ms, el: id, empreinte: SeanceRevision.empreinte(e), exercices: x)
    }

    /// `apprRunVive` : la séance interrompue à proposer, et quand on l'a laissée.
    public var seanceInterrompue: (seance: SeanceRevision, a: Double, element: Element?)? {
        guard !apprendreAttend, let o = apprendre.seance else { return nil }
        let e = element(o["el"].chaine)
        guard let r = SeanceRevision.lue(o, element: e, maintenant: ms), r.seance.vaut else { return nil }
        return (r.seance, r.a, e)
    }

    /// `apprRunGarde` : après chaque geste. L'heure ne bouge que si la séance a bougé.
    public func garderSeance(_ s: SeanceRevision) {
        guard !apprendreAttend else { return }
        guard s.vaut else { oublierSeance(s.debut); return }
        if let o = apprendre.seance, let at = o["at"].nombre, o == s.json(a: at) { return }
        apprendre.seance = s.json(a: ms); enregistrerApprendre(voyage: false)
    }

    /// Abandonner la séance gardée (celle-ci, ou n'importe laquelle).
    public func oublierSeance(_ debut: Double? = nil) {
        guard let o = apprendre.seance, debut == nil || o["r"].nombre == debut else { return }
        apprendre.seance = nil; enregistrerApprendre(voyage: false)
    }

    /// Juger l'exercice en cours : le résultat est gardé, et la séance avance ; finie, elle entre dans « Mes séances ».
    public func juger(_ s: inout SeanceRevision, _ j: Jugement) {
        guard let x = s.exercice else { return }
        // Une question ou un cas écrits par l'IA ne reviennent jamais : leur résultat n'est pas gardé (A878).
        if !x.ia, x.cas == nil { let k = s.el + "|" + x.id; apprendre.resultats[k] = .init(r: j, a: Self.tic(apprendre.resultats[k]?.a ?? 0)); apprendre.borner() }
        s.noter(j)
        if s.finie {
            if x.cas == nil { apprendre.faites = (apprendre.faites + [.init(el: s.el, a: Self.tic(0), n: s.exercices.count, ok: s.sues)]).suffix(30) }   // un cas n'est pas une révision de l'élément (A855)
            if apprendre.seance?["r"].nombre == s.debut { apprendre.seance = nil }
        }
        enregistrerApprendre()
        garderSeance(s)
    }

    /// « Ne plus me le proposer », réversible (A891).
    public func ecarter(_ id: String, _ oui: Bool) {
        if oui { apprendre.ecartes.insert(id) } else { apprendre.ecartes.remove(id) }
        apprendre.ecartesLe[id] = Self.tic(apprendre.ecartesLe[id] ?? 0)
        enregistrerApprendre()
    }
}
