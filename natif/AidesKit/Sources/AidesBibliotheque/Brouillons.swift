import Foundation
import AidesModele

/// Les brouillons (A1544-A1546, A2020) : une aide ou un protocole SANS TITRE n'entre pas dans la bibliothèque, mais il est
/// gardé ici, un par élément, données entières, sur l'appareil seulement ; un brouillon TITRÉ est dans la bibliothèque,
/// on retient seulement quand on l'a écrit ici. L'accueil n'en montre qu'UN, le dernier qu'on écrivait ; la croix tait
/// tout ce qui est antérieur, elle ne supprime rien. Rien de cet état ne quitte l'appareil.
public struct EtatBrouillons: Sendable, Equatable {
    public enum Sorte: String, Sendable { case aide = "f", protocole = "p" }

    /// Un élément sans titre, gardé tel quel (`_parks` de la PWA).
    public struct Garde: Sendable, Equatable {
        public var k: Sorte
        public var id: String
        public var at: Double
        public var donnees: JSON
    }
    /// Un brouillon titré écrit ici (`ac-bro`.L).
    public struct Ecrit: Sendable, Equatable {
        public var k: Sorte
        public var id: String
        public var at: Double
    }

    /// Les écritures retenues (`BRO_MAX`). Les brouillons gardés ne sont jamais plafonnés à l'écriture : ce serait
    /// jeter sans le dire un travail enregistré nulle part ailleurs (la PWA n'en plafonne aucun) ; la lecture borne
    /// seulement contre un fichier forgé (règle 5).
    public static let max = 20, gardesLus = 500

    public var gardes: [Garde] = []
    public var ecrits: [Ecrit] = []
    /// `x` : tout ce qui est antérieur se tait.
    public var tait: Double = 0

    public init() {}

    public var json: JSON {
        .object([
            "x": .number(tait),
            "L": .array(ecrits.map { .object(["k": .string($0.k.rawValue), "id": .string($0.id), "at": .number($0.at)]) }),
            "P": .array(gardes.map { .object(["k": .string($0.k.rawValue), "id": .string($0.id), "at": .number($0.at), "d": $0.donnees]) }),
        ])
    }

    private static func idSur(_ s: String?) -> String? {
        guard let s, GardeFous.idSur(s), !GardeFous.cleInterdite(s) else { return nil }
        return s
    }
    private static func at(_ v: JSON) -> Double? {
        guard let x = v.nombre, x.isFinite, x > 0 else { return nil }
        return x
    }

    /// `broSan` : jeu fermé, une entrée par élément, les plus récentes d'abord, vingt au plus.
    public static func lu(_ v: JSON) -> EtatBrouillons {
        var e = EtatBrouillons()
        e.tait = at(v["x"]) ?? 0
        var vu = Set<String>()
        for o in (v["L"].tableau ?? []).sorted(by: { (at($0["at"]) ?? 0) > (at($1["at"]) ?? 0) }) {
            guard let k = Sorte(rawValue: o["k"].chaine ?? ""), let id = idSur(o["id"].chaine), let t = at(o["at"]),
                  !vu.contains(id), e.ecrits.count < max else { continue }
            vu.insert(id); e.ecrits.append(Ecrit(k: k, id: id, at: t))
        }
        vu = []
        for o in (v["P"].tableau ?? []).sorted(by: { (at($0["at"]) ?? 0) > (at($1["at"]) ?? 0) }) {
            guard let k = Sorte(rawValue: o["k"].chaine ?? ""), let id = idSur(o["id"].chaine), let t = at(o["at"]),
                  o["d"].objet != nil, !vu.contains(id), e.gardes.count < gardesLus else { continue }
            vu.insert(id); e.gardes.append(Garde(k: k, id: id, at: t, donnees: o["d"]))
        }
        return e
    }

    public mutating func garder(_ k: Sorte, _ id: String, _ d: JSON, at t: Double) {
        gardes.removeAll { $0.id == id }
        gardes.insert(Garde(k: k, id: id, at: t, donnees: d), at: 0)
    }
    public mutating func noter(_ k: Sorte, _ id: String, at t: Double) {
        ecrits.removeAll { $0.id == id }
        ecrits.insert(Ecrit(k: k, id: id, at: t), at: 0)
        if ecrits.count > Self.max { ecrits.removeLast(ecrits.count - Self.max) }
    }
    public mutating func oter(_ id: String) {
        gardes.removeAll { $0.id == id }
        ecrits.removeAll { $0.id == id }
    }

    // MARK: - Ce qui distingue deux « Sans titre »

    static func court(_ t: String) -> String {
        let s = t.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        return s.count > 90 ? String(s.prefix(89)).trimmingCharacters(in: .whitespaces) + "…" : s
    }

    /// `broTexte` d'une aide : le premier titre de bloc qui n'est pas celui du modèle, sinon la première étape.
    public static func premiersMots(_ a: Aide) -> String {
        let titres = a.blocs.map(\.titre).filter { $0 != "Prise en charge" }
        let L = titres + a.items.map(\.faire)
        return court(L.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.first { !$0.isEmpty } ?? "")
            .replacingOccurrences(of: "**", with: "")
    }

    /// `broTexte` d'un protocole : la première ligne de texte, sans ses marques.
    public static func premiersMots(_ p: Protocole) -> String {
        for l in p.texte.split(separator: "\n", omittingEmptySubsequences: true) {
            var s = l.trimmingCharacters(in: .whitespaces)
            if s.hasPrefix("![") || s.hasPrefix("|") || s.hasPrefix("```") || s.allSatisfy({ "-*_ ".contains($0) }) { continue }
            while let c = s.first, "#>-*+ ".contains(c) { s.removeFirst() }
            if let r = s.range(of: #"^\d{1,3}[.)] "#, options: .regularExpression) { s.removeSubrange(r) }
            if s.hasPrefix("[ ] ") || s.hasPrefix("[x] ") { s.removeFirst(4) }
            let t = court(MiniMarkdown.brut(MiniMarkdown.enLigne(s)))
            if !t.isEmpty { return t }
        }
        return ""
    }
}

/// Un brouillon prêt à montrer (`broTous`) : sans titre (`neuf`, gardé), ou titré et en cours d'écriture.
public struct Brouillon: Sendable, Identifiable, Hashable {
    public var k: EtatBrouillons.Sorte
    public var elementId: String
    public var at: Double
    public var neuf: Bool
    /// Le titre, ou « Aide sans titre » / « Protocole sans titre ».
    public var titre: String
    /// Les premiers mots d'un sans-titre (`''` quand il est encore vide).
    public var extrait: String
    public var id: String { k.rawValue + ":" + elementId }
}

extension Bibliotheque {
    private var nowMs: Double { Date.now.timeIntervalSince1970 * 1000 }

    /// Une aide sans titre quittée : gardée, sauf si elle est encore vierge (rien écrit, aucune image, aucun document,
    /// aucune vidéo).
    public func garderBrouillon(_ a: Aide) {
        guard aide(a.id) == nil else { return }
        if EtatBrouillons.premiersMots(a).isEmpty && a.commun.images.isEmpty && a.commun.documents.isEmpty { oterBrouillon(a.id); return }
        brouillons.garder(.aide, a.id, a.json, at: nowMs); enregistrerBrouillons()
    }
    public func garderBrouillon(_ p: Protocole) {
        guard protocole(p.id) == nil else { return }
        if EtatBrouillons.premiersMots(p).isEmpty && p.commun.images.isEmpty && p.commun.documents.isEmpty && p.videos.isEmpty {
            oterBrouillon(p.id); return
        }
        brouillons.garder(.protocole, p.id, p.json, at: nowMs); enregistrerBrouillons()
    }
    /// Un élément titré vient d'être écrit ici : son brouillon sans titre part, l'écriture est notée.
    public func noterEcrit(_ k: EtatBrouillons.Sorte, _ id: String) {
        brouillons.gardes.removeAll { $0.id == id }
        brouillons.noter(k, id, at: nowMs); enregistrerBrouillons()
    }
    /// « Quitter sans la garder », supprimer : plus de brouillon pour cet élément.
    public func oterBrouillon(_ id: String) {
        guard brouillons.gardes.contains(where: { $0.id == id }) || brouillons.ecrits.contains(where: { $0.id == id }) else { return }
        brouillons.oter(id); enregistrerBrouillons()
    }
    /// La croix de la carte : tout ce qui est antérieur se tait jusqu'à la prochaine écriture.
    public func taireBrouillons() { brouillons.tait = nowMs; enregistrerBrouillons() }

    /// L'aide gardée, relue par la migration (règle 5), ou nil.
    public func aideGardee(_ id: String) -> Aide? {
        brouillons.gardes.first { $0.id == id && $0.k == .aide }.map { Migration.aide($0.donnees) }
    }
    public func protocoleGarde(_ id: String) -> Protocole? {
        brouillons.gardes.first { $0.id == id && $0.k == .protocole }.map { Migration.protocole($0.donnees) }
    }

    /// Tous les brouillons, sans titre d'abord, puis les titrés (écrits ici, ou de Perso), du plus récent au plus ancien.
    public var tousLesBrouillons: [Brouillon] {
        let neufs = brouillons.gardes.compactMap { g -> Brouillon? in
            switch g.k {
            case .aide:
                guard aide(g.id) == nil else { return nil }
                return Brouillon(k: .aide, elementId: g.id, at: g.at, neuf: true, titre: "Aide sans titre",
                                 extrait: EtatBrouillons.premiersMots(Migration.aide(g.donnees)))
            case .protocole:
                guard protocole(g.id) == nil else { return nil }
                return Brouillon(k: .protocole, elementId: g.id, at: g.at, neuf: true, titre: "Protocole sans titre",
                                 extrait: EtatBrouillons.premiersMots(Migration.protocole(g.donnees)))
            }
        }
        let quand = Dictionary(brouillons.ecrits.map { ($0.id, $0.at) }, uniquingKeysWith: { a, _ in a })
        func titre(_ c: Commun) -> String { c.titre.trimmingCharacters(in: .whitespaces).isEmpty ? "Sans titre" : c.titre }
        func garde(_ c: Commun, _ id: String) -> Bool {
            c.statut == .brouillon && c.supprimeLe == nil && peutModifier(c.bibliotheque) && (quand[id] != nil || c.bibliotheque == nil)
        }
        let titres = aides.filter { garde($0.commun, $0.id) }.map {
            Brouillon(k: .aide, elementId: $0.id, at: quand[$0.id] ?? 0, neuf: false, titre: titre($0.commun), extrait: "")
        } + protocoles.filter { garde($0.commun, $0.id) }.map {
            Brouillon(k: .protocole, elementId: $0.id, at: quand[$0.id] ?? 0, neuf: false, titre: titre($0.commun), extrait: "")
        }
        return neufs.sorted { $0.at > $1.at } + titres.sorted { $0.at != $1.at ? $0.at > $1.at : Texte.compare($0.titre, $1.titre) == .orderedAscending }
    }

    /// `broCourant` : le dernier qu'on écrivait, s'il n'a pas été tu. Jamais pendant une session.
    public var brouillonCourant: Brouillon? {
        guard !reprendreTait else { return nil }
        return tousLesBrouillons.filter { $0.at > brouillons.tait }.max { $0.at < $1.at }
    }
}
