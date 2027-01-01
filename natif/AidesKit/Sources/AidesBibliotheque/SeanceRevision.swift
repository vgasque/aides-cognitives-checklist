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

    public init(debut: Double, el: String, empreinte: String, exercices: [Exercice]) {
        self.debut = debut; self.el = el; self.empreinte = empreinte; self.exercices = exercices
        preparer()
    }

    public var exercice: Exercice? { exercices.indices.contains(i) ? exercices[i] : nil }
    public var finie: Bool { i >= exercices.count }
    public var sues: Int { notes.filter { $0 == .ok }.count }

    mutating func preparer() {
        vu = false
        saisies = Array(repeating: "", count: exercice.map { $0.k == .trou ? $0.vals.count : 1 } ?? 0)
        ordre = exercice?.melange ?? []
    }

    /// Y a-t-il quelque chose à reprendre ? (`apprRunVaut`) Rien de répondu ni de tapé : non.
    public var vaut: Bool {
        guard !finie, let x = exercice else { return false }
        return i > 0 || vu || x.k == .ordre && ordre != x.melange || saisies.contains { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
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
        .object(["r": .number(debut), "el": .string(el), "sg": .string(empreinte), "i": .number(Double(i)), "at": .number(a), "vu": .bool(vu),
                 "sco": .array(notes.map { .string($0.rawValue) }), "dr": .array(saisies.map(JSON.string)), "ord": .array(ordre.map { .number(Double($0)) }),
                 "X": .array(exercices.map { ["id": .string($0.id), "mix": .array($0.melange.map { .number(Double($0)) })] })])
    }

    /// `apprRunIn` : la séance prête à jouer, ou rien — périmée (sept jours), malformée, texte changé, exercice disparu.
    static func lue(_ o: JSON, element: Element?, maintenant now: Double) -> (seance: SeanceRevision, a: Double)? {
        guard let e = element, let at = o["at"].nombre, at <= now + 864e5, now - at < EtatReprendre.dureeMs, let r = o["r"].nombre, r.isFinite,
              o["el"].chaine == e.id, e.commun.supprimeLe == nil, o["sg"].chaine == empreinte(e),
              let X = o["X"].tableau, (1...8).contains(X.count), let id = o["i"].nombre, id >= 0, id < Double(X.count), id == id.rounded(),
              let sco = o["sco"].tableau, sco.count == Int(id) else { return nil }
        let notes = sco.compactMap { $0.chaine.flatMap(Jugement.init) }
        guard notes.count == sco.count else { return nil }
        func perm(_ j: JSON, _ n: Int) -> [Int]? {
            let l = (j.tableau ?? []).compactMap { $0.nombre.map { Int(max(-1, min(99, $0))) } }
            return l.sorted() == Array(0..<n) ? l : nil
        }
        let par = Dictionary(Apprendre.exercices(e).map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        var exos: [Exercice] = []
        for x in X {
            guard var y = x["id"].chaine.flatMap({ par[$0] }) else { return nil }
            if y.k == .ordre { guard let m = perm(x["mix"], y.etapes.count) else { return nil }; y.melange = m }
            exos.append(y)
        }
        var s = SeanceRevision(debut: r, el: e.id, empreinte: empreinte(e), exercices: exos)
        s.i = Int(id); s.notes = notes; s.preparer()
        let dr = (o["dr"].tableau ?? []).map { Apprendre.prefixe($0.chaine ?? "", 2000) }
        if dr.count == s.saisies.count { s.saisies = dr }
        if s.exercice?.k == .ordre, let m = perm(o["ord"], s.ordre.count) { s.ordre = m }
        s.vu = o["vu"] == .bool(true)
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
/// ne veut plus se voir proposer, et la séance interrompue. Jamais envoyé.
public struct EtatApprendre: Sendable, Equatable {
    public struct Resultat: Sendable, Equatable { public var r: Jugement; public var a: Double }
    public struct Faite: Sendable, Hashable { public var el: String; public var a: Double; public var n: Int; public var ok: Int }

    /// `idElement|idExercice`.
    public var resultats: [String: Resultat] = [:]
    public var faites: [Faite] = []
    public var ecartes: Set<String> = []
    /// La séance gardée, telle qu'écrite : relue contre le texte d'aujourd'hui au moment de la proposer.
    var seance: JSON?

    public init() {}

    var json: JSON {
        var o: [String: JSON] = [
            "res": .object(resultats.mapValues { ["r": .string($0.r.rawValue), "at": .number($0.a)] }),
            "his": .array(faites.map { ["el": .string($0.el), "at": .number($0.a), "n": .number(Double($0.n)), "ok": .number(Double($0.ok))] }),
            "non": .object(Dictionary(uniqueKeysWithValues: ecartes.map { ($0, .number(1)) }))]
        if let seance { o["run"] = seance }
        return .object(o)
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
        o.ecartes = Set((x["non"].objet ?? [:]).keys.filter(idSur).prefix(500))
        if x["run"].objet != nil { o.seance = x["run"] }
        return o
    }

    /// Quatre mille résultats au plus, les plus récents.
    mutating func borner() {
        guard resultats.count > 4000 else { return }
        for k in resultats.sorted(by: { ($0.value.a, $0.key) > ($1.value.a, $1.key) }).dropFirst(4000).map(\.key) { resultats[k] = nil }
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
    public func seance(sur id: String, _ d: Date = .now) -> SeanceRevision? {
        guard !apprendreAttend, let e = element(id), e.commun.supprimeLe == nil else { return nil }
        let x = Apprendre.seance(exercices(de: e), resultats: apprendre.resultats(de: id).mapValues(\.r), graine: Apprendre.semaine(d) + id)
        return x.isEmpty ? nil : SeanceRevision(debut: ms, el: id, empreinte: SeanceRevision.empreinte(e), exercices: x)
    }

    /// `apprRunVive` : la séance interrompue à proposer, et quand on l'a laissée.
    public var seanceInterrompue: (seance: SeanceRevision, a: Double, element: Element)? {
        guard !apprendreAttend, let o = apprendre.seance, let e = element(o["el"].chaine), let r = SeanceRevision.lue(o, element: e, maintenant: ms), r.seance.vaut else { return nil }
        return (r.seance, r.a, e)
    }

    /// `apprRunGarde` : après chaque geste. L'heure ne bouge que si la séance a bougé.
    public func garderSeance(_ s: SeanceRevision) {
        guard !apprendreAttend else { return }
        guard s.vaut else { oublierSeance(s.debut); return }
        if let o = apprendre.seance, let at = o["at"].nombre, o == s.json(a: at) { return }
        apprendre.seance = s.json(a: ms); enregistrerApprendre()
    }

    /// Abandonner la séance gardée (celle-ci, ou n'importe laquelle).
    public func oublierSeance(_ debut: Double? = nil) {
        guard let o = apprendre.seance, debut == nil || o["r"].nombre == debut else { return }
        apprendre.seance = nil; enregistrerApprendre()
    }

    /// Juger l'exercice en cours : le résultat est gardé, et la séance avance ; finie, elle entre dans « Mes séances ».
    public func juger(_ s: inout SeanceRevision, _ j: Jugement) {
        guard let x = s.exercice else { return }
        apprendre.resultats[s.el + "|" + x.id] = .init(r: j, a: ms); apprendre.borner()
        s.noter(j)
        if s.finie {
            apprendre.faites = (apprendre.faites + [.init(el: s.el, a: ms, n: s.exercices.count, ok: s.sues)]).suffix(30)
            if apprendre.seance?["r"].nombre == s.debut { apprendre.seance = nil }
        }
        enregistrerApprendre()
        garderSeance(s)
    }

    /// « Ne plus me le proposer », réversible (A891).
    public func ecarter(_ id: String, _ oui: Bool) {
        if oui { apprendre.ecartes.insert(id) } else { apprendre.ecartes.remove(id) }
        enregistrerApprendre()
    }
}
