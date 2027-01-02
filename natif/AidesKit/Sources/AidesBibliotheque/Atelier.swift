import Foundation
import AidesModele

/// ÉCRIRE À CÔTÉ DE SON PDF (A1585-A1586 côté PWA, A2210 ici) : où l'on en est, par protocole. Un protocole déjà publié se
/// travaille À PART : sa mise à jour vit ici, entière, jusqu'à « Terminer ». Rien de cet état ne part dans un partage ni sur
/// la montre ; la synchro entre appareils (`atelier`, A1589) est un lot à part.
public struct Atelier: Sendable, Equatable {
    public var document = ""          // `d`
    public var page = 0               // `p`, comptée de 0
    public var ouvert = false         // `on`
    public var empreinte = ""         // `b` : le texte publié d'où part le travail à part
    public var ligne = -1             // `ln`
    public var texte = ""             // `t` : la dernière ligne posée
    public var le: Double = 0         // `at`
    public var travail: JSON?         // la mise à jour gardée à part
    public init() {}

    public var aPart: Bool { travail != nil }

    /// Cinquante places ; un travail gardé à part ne se retire jamais de lui-même.
    public static let max = 50, lus = 500

    /// `atlEmp` : le titre et le texte publiés.
    public static func empreinte(_ p: Protocole) -> String { EtatReprendre.empreinte(p.titre + "\n" + p.texte) }

    var json: JSON {
        var o: [String: JSON] = ["d": .string(document), "p": .number(Double(page)), "on": .bool(ouvert), "b": .string(empreinte),
                                 "ln": .number(Double(ligne)), "t": .string(texte), "at": .number(le)]
        if let travail { o["travail"] = travail }
        return .object(o)
    }
    /// Une donnée entrante (règle 5) ; le travail, lui, passe par la migration quand on le reprend.
    init?(_ v: JSON) {
        guard v.objet != nil else { return nil }
        func entier(_ j: JSON, _ de: Int, _ a: Int) -> Int? { j.nombre.flatMap { $0 == $0.rounded() && $0 >= Double(de) && $0 <= Double(a) ? Int($0) : nil } }
        document = GardeFous.reference(v["d"]) ?? ""
        page = entier(v["p"], 0, 9999) ?? 0
        ouvert = v["on"] == .bool(true)
        empreinte = String((v["b"].chaine ?? "").prefix(40))
        ligne = entier(v["ln"], -1, 1_000_000) ?? -1
        texte = String((v["t"].chaine ?? "").prefix(240))
        le = v["at"].nombre.flatMap { $0.isFinite && $0 > 0 ? $0 : nil } ?? 0
        travail = v["travail"].objet == nil ? nil : v["travail"]
    }

    static func json(_ m: [String: Atelier]) -> JSON { .object(m.mapValues(\.json)) }
    static func lire(_ j: JSON) -> [String: Atelier] {
        var out: [String: Atelier] = [:]
        for (id, v) in (j.objet ?? [:]) where out.count < lus {
            guard GardeFous.idSur(id), !GardeFous.cleInterdite(id), let a = Atelier(v) else { continue }
            out[id] = a
        }
        return out
    }
    static func borner(_ m: inout [String: Atelier]) {
        let libres = m.filter { !$0.value.aPart }
        guard libres.count > max else { return }
        for (id, _) in libres.sorted(by: { $0.value.le > $1.value.le }).dropFirst(max) { m[id] = nil }
    }
}

extension Bibliotheque {
    public func atelier(_ id: String) -> Atelier? { ateliers[id] }

    /// La mise à jour gardée à part, relue par la migration (règle 5), avec les images arrivées depuis ; nil si le protocole
    /// n'est plus là.
    public func travailAPart(_ id: String) -> Protocole? {
        guard let la = protocole(id), la.commun.supprimeLe == nil, let t = ateliers[id]?.travail else { return nil }
        var p = Migration.protocole(t)
        guard p.id == id else { return nil }
        p.commun.bibliotheque = la.commun.bibliotheque   // déplacé entre-temps : il reste où il est
        Self.porterImages(&p.commun, de: la.commun)
        return p
    }
    /// Les mises à jour gardées à part qu'on peut reprendre : le protocole publié est là, et l'on y écrit encore.
    public var misesAJour: [(protocole: Protocole, le: Double)] {
        ateliers.compactMap { id, a in
            guard a.aPart, let p = protocole(id), p.commun.supprimeLe == nil, ecrit(id) else { return nil }
            return (p, a.le)
        }
    }
    func garderAPart(_ p: Protocole) {
        noterAtelier(p.id) { a in
            if a.travail == nil { a.empreinte = self.protocole(p.id).map(Atelier.empreinte) ?? "" }
            a.travail = p.json
        }
    }
    public func noterAtelier(_ id: String, _ geste: (inout Atelier) -> Void) {
        var a = ateliers[id] ?? Atelier()
        geste(&a)
        if a == ateliers[id] { return }
        a.le = Date.now.timeIntervalSince1970 * 1000
        ateliers[id] = a
        Atelier.borner(&ateliers)
        enregistrerAteliers()
    }
    public func fermerAtelier(_ id: String) {
        guard ateliers.removeValue(forKey: id) != nil else { return }
        enregistrerAteliers()
    }
    /// Écrire à côté d'un PDF n'est pas pour pendant une session (règle 11).
    public var atelierRefuse: String? { sessions.isEmpty ? nil : "Terminez d’abord la session en cours." }
}
