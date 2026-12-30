import Foundation
import AidesModele

/// Une lecture à reprendre (A1539-A1541, A1553) : un protocole arrêté au milieu (`k == .protocole` : la ligne de source, sa
/// hauteur sous l'en-tête, le titre de la section, le pourcentage du texte, l'empreinte du texte), ou un PDF (`k == .pdf` :
/// la page, le nombre de pages, l'élément qui porte le document). Aucun extrait du texte.
public struct LectureAReprendre: Sendable, Hashable {
    public enum Sorte: String, Sendable { case protocole = "p", pdf = "d" }
    public var k: Sorte
    public var id: String
    public var at: Double
    // Protocole.
    public var ln = 0, y = 0, hi = 0, pc = 1
    public var h = "", s = ""
    // PDF.
    public var p = 0, n = 0, e = ""

    public init(protocole id: String, at: Double = 0, ligne: Int, hauteur: Int, section: String, rang: Int, pourcent: Int, empreinte: String) {
        k = .protocole; self.id = id; self.at = at; ln = ligne; y = hauteur; h = section; hi = rang; pc = pourcent; s = empreinte
    }
    public init(pdf id: String, at: Double = 0, page: Int, pages: Int, element: String) {
        k = .pdf; self.id = id; self.at = at; p = page; n = pages; e = element
    }

    /// `k + ':' + id`.
    public var cle: String { k.rawValue + ":" + id }

    public var json: JSON {
        var o: [String: JSON] = ["k": .string(k.rawValue), "id": .string(id), "at": .number(at)]
        switch k {
        case .protocole:
            o["ln"] = .number(Double(ln)); o["y"] = .number(Double(y)); o["h"] = .string(h); o["hi"] = .number(Double(hi))
            o["pc"] = .number(Double(pc)); o["s"] = .string(s)
        case .pdf:
            o["p"] = .number(Double(p)); o["n"] = .number(Double(n)); o["e"] = .string(e)
        }
        return .object(o)
    }
}

/// « Reprendre » : les lectures arrêtées au milieu, quatre places, sept jours (A1539) ; ce qui a été retiré et quand, pour
/// qu'une lecture finie ici ne revienne pas d'un autre appareil (A1553). Port pur de la PWA, comparé par
/// `natif/outils/vecteurs-reprendre.mjs`. UNE AIDE N'Y ENTRE JAMAIS ; rien n'est écrit ni montré pendant une session.
public struct EtatReprendre: Sendable, Equatable {
    public static let places = 4
    public static let dureeMs: Double = 7 * 864e5

    public var lectures: [LectureAReprendre] = []
    public var retires: [String: Double] = [:]

    public init(lectures: [LectureAReprendre] = [], retires: [String: Double] = [:]) {
        self.lectures = lectures; self.retires = retires
    }

    /// Le document d'un compte (`reprDoc`) : `{L, x}`.
    public var json: JSON { .object(["L": .array(lectures.map(\.json)), "x": .object(retires.mapValues { .number($0) })]) }

    /// `{L, x}` lu, borné (`reprSan`, `reprXSan`).
    public static func lu(_ v: JSON, maintenant: Double) -> EtatReprendre {
        EtatReprendre(lectures: lues(v["L"], maintenant: maintenant), retires: retraits(v["x"], maintenant: maintenant))
    }

    // MARK: - Lecture bornée

    private static func rond(_ x: Double) -> Double { (x + 0.5).rounded(.down) }
    /// `n(x, a, b)` : un nombre fini, arrondi, borné ; sinon rien.
    private static func n(_ v: JSON, _ a: Double, _ b: Double) -> Int? {
        guard let x = v.nombre, x.isFinite else { return nil }
        return Int(max(a, min(b, rond(x))))
    }
    /// `sstr(v, max)` : `String(v)` coupé à `max` unités UTF-16.
    private static func sstr(_ v: JSON, _ max: Int) -> String {
        let s = v.texteJS
        let u = Array(s.utf16)
        return u.count <= max ? s : String(decoding: u.prefix(max), as: UTF16.self)
    }
    private static func idSur(_ s: String) -> Bool { GardeFous.idSur(s) && !GardeFous.cleInterdite(s) }

    /// `reprSan` : jeu fermé, bornes, une entrée par élément, les plus récentes d'abord, quatre au plus.
    public static func lues(_ v: JSON, maintenant now: Double) -> [LectureAReprendre] {
        let candidats: [(Int, [String: JSON], Double)] = (v.tableau ?? []).enumerated().compactMap { i, x in
            guard let o = x.objet, let k = o["k"]?.chaine, k == "p" || k == "d", let id = o["id"]?.chaine, idSur(id),
                  let at = o["at"]?.nombre, at.isFinite, at <= now + 864e5, now - at < dureeMs else { return nil }
            return (i, o, at)
        }
        // `Array.sort` de JavaScript est stable : à heure égale, l'ordre d'arrivée.
        let tries = candidats.sorted { $0.2 != $1.2 ? $0.2 > $1.2 : $0.0 < $1.0 }
        var vu = Set<String>(), out: [LectureAReprendre] = []
        for (_, o, at) in tries {
            let x = JSON.object(o), k = o["k"]!.chaine!, id = o["id"]!.chaine!, c = k + ":" + id
            if vu.contains(c) || out.count >= places { continue }
            let e: LectureAReprendre
            if k == "p" {
                guard let ln = n(x["ln"], 0, 1e6) else { continue }
                e = LectureAReprendre(protocole: id, at: at, ligne: ln, hauteur: n(x["y"], -1e5, 1e5) ?? 0, section: sstr(x["h"], 160),
                                      rang: n(x["hi"], 0, 1000) ?? 0, pourcent: n(x["pc"], 1, 99) ?? 1,
                                      empreinte: sstr(x["s"], 16))
            } else {
                guard let p = n(x["p"], 2, 9999), let nn = n(x["n"], 2, 9999), let brut = x["p"].nombre, brut >= 2, p < nn,
                      let el = x["e"].chaine, idSur(el) else { continue }
                e = LectureAReprendre(pdf: id, at: at, page: p, pages: nn, element: el)
            }
            vu.insert(c); out.append(e)
        }
        return out
    }

    /// `reprXSan` : les clés `p:id` / `d:id` sûres, datées dans les sept jours, les 40 plus récentes.
    public static func retraits(_ v: JSON, maintenant now: Double) -> [String: Double] {
        guard let o = v.objet else { return [:] }
        let ok = o.compactMap { c, val -> (String, Double)? in
            let u = Array(c.utf16)
            guard u.count > 2, c.hasPrefix("p:") || c.hasPrefix("d:") else { return nil }
            let id = String(c.dropFirst(2))
            guard !id.contains(":"), idSur(id), let t = val.nombre, t.isFinite, t <= now + 864e5, now - t < dureeMs else { return nil }
            return (c, t)
        }
        return Dictionary(uniqueKeysWithValues: ok.sorted { $0.1 != $1.1 ? $0.1 > $1.1 : $0.0 < $1.0 }.prefix(40).map { $0 })
    }

    // MARK: - Gestes

    /// `reprPut` : la lecture posée en tête, datée après son dernier retrait.
    public mutating func poser(_ e: LectureAReprendre, maintenant now: Double) {
        var e = e
        e.at = max(now, (retires[e.cle] ?? 0) + 1)
        lectures = Self.lues(.array([e.json] + lectures.filter { $0.cle != e.cle }.map(\.json)), maintenant: e.at)
    }

    /// `reprOte` : retirée, et le retrait daté (pour l'autre appareil).
    public mutating func retirer(_ k: LectureAReprendre.Sorte, _ id: String, maintenant now: Double) {
        guard let e = lectures.first(where: { $0.k == k && $0.id == id }) else { return }
        lectures.removeAll { $0 == e }
        retires[e.cle] = max(now, e.at)
        retires = Self.retraits(.object(retires.mapValues { .number($0) }), maintenant: now)
    }

    public func lecture(_ k: LectureAReprendre.Sorte, _ id: String) -> LectureAReprendre? {
        lectures.first { $0.k == k && $0.id == id }
    }

    /// `reprMerge` : deux appareils mis d'accord. `change` : l'autre apporte quelque chose ; `pousse` : ici en sait plus.
    public static func fusion(_ local: JSON, _ distant: JSON, maintenant now: Double) -> (v: EtatReprendre, change: Bool, pousse: Bool) {
        let l = lu(local, maintenant: now), r = lu(distant, maintenant: now)
        var x = l.retires
        for (c, t) in r.retires { x[c] = max(x[c] ?? 0, t) }
        let gardees = (l.lectures + r.lectures).filter { !((x[$0.cle] ?? -.infinity) >= $0.at) }
        let v = EtatReprendre(lectures: lues(.array(gardees.map(\.json)), maintenant: now),
                              retires: retraits(.object(x.mapValues { .number($0) }), maintenant: now))
        return (v, v != l, v != r)
    }

    // MARK: - Mots

    /// `reprQuand` : « aujourd’hui, 14 h 05 », « hier, 22 h 40 », « mardi », « il y a 7 jours » ; `court` sans l'heure d'hier.
    public static func quand(_ at: Double, maintenant now: Double, court: Bool = false, calendrier: Calendar = .current) -> String {
        let d = Date(timeIntervalSince1970: at / 1000)
        let j = max(0, Corbeille.joursCalendrier(de: at, a: now, calendrier: calendrier))
        let c = calendrier.dateComponents([.hour, .minute, .weekday], from: d)
        let t = "\(c.hour ?? 0)\u{a0}h\u{a0}" + String(format: "%02d", c.minute ?? 0)
        if j == 0 { return (court ? "à " : "aujourd’hui, ") + t }
        if j == 1 { return "hier" + (court ? "" : ", " + t) }
        if j < 7 { return ["dimanche", "lundi", "mardi", "mercredi", "jeudi", "vendredi", "samedi"][(c.weekday ?? 1) - 1] }
        return "il y a \(j) jours"
    }

    /// `reprOu` : « page 3 sur 40 », « à « Section » », « à 30 % du texte ».
    public static func ou(_ e: LectureAReprendre) -> String {
        if e.k == .pdf { return "page\u{a0}\(e.p) sur\u{a0}\(e.n)" }
        return e.h.isEmpty ? "à \(e.pc)\u{a0}% du texte" : "à «\u{a0}\(e.h)\u{a0}»"
    }

    /// `protoSig` : l'empreinte d'un texte (FNV-1a sur les unités UTF-16, en base 36) — dit si le protocole a changé.
    public static func empreinte(_ t: String) -> String {
        var h: UInt32 = 0x811c9dc5
        for u in t.utf16 { h ^= UInt32(u); h = h &* 0x01000193 }
        return String(h, radix: 36)
    }
}
