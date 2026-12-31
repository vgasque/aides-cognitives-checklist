import Foundation
import Testing
@testable import AidesBibliotheque
@testable import AidesModele

/// L'app native et la PWA devant les mêmes entrées tirées au hasard (`natif/outils/hasard.mjs`). Joué seulement quand
/// `VECTEURS_HASARD` nomme le fichier ; les écarts sont écrits à côté (`….ecarts.txt`).
@Suite("Au hasard, comparé à la PWA") struct SondesHasardPWA {
    static let fichier = ProcessInfo.processInfo.environment["VECTEURS_HASARD"]

    static func bloc(_ b: MiniMarkdown.Bloc) -> JSON {
        func n(_ x: Int) -> JSON { .number(Double(x)) }
        func t(_ L: [String]) -> JSON { .array(L.map { .string($0) }) }
        func media(_ m: MiniMarkdown.Media, bloc: Bool) -> JSON {
            var o: [String: JSON] = ["caption": .string(m.legende), "id": .string(m.id), "ln": n(m.ln)]
            if bloc { o["t"] = m.video ? "vid" : "img" } else if m.video { o["vid"] = true }
            if m.largeur > 0 { o["w"] = n(m.largeur) }
            if bloc && !m.alignement.isEmpty { o["al"] = .string(m.alignement) }
            return .object(o)
        }
        func liste(_ l: MiniMarkdown.Liste) -> JSON {
            var o: [String: JSON] = ["t": l.ordonnee ? "ol" : "ul", "items": .array(l.items.map { it in
                var x: [String: JSON] = ["text": .string(it.texte), "sub": it.sous.map(liste) ?? .null, "task": it.tache.map { ["done": .bool($0)] } ?? .null]
                if !it.medias.isEmpty { x["imgs"] = .array(it.medias.map { media($0, bloc: false) }) }
                return .object(x)
            })]
            if let ln = l.ln { o["ln"] = n(ln) }
            if let d = l.debut { o["de"] = n(d) }
            return .object(o)
        }
        switch b {
        case .titre(let k, let x, let ln): return ["t": .string("h\(k)"), "text": .string(x), "ln": n(ln)]
        case .paragraphe(let l, let ln): return ["t": "p", "lines": t(l), "ln": n(ln)]
        case .liste(let l): return liste(l)
        case .citation(let k, let l, let ln): return ["t": "q", "kind": .string(k), "lines": t(l), "ln": n(ln)]
        case .code(let l, let ln): return ["t": "code", "lines": t(l), "ln": n(ln)]
        case .filet(let ln): return ["t": "hr", "ln": n(ln)]
        case .media(let m): return media(m, bloc: true)
        case .tableau(let x):
            var o: [String: JSON] = ["t": "tbl", "align": t(x.alignements), "head": t(x.tete), "rows": .array(x.rangees.map(t)), "ln": n(x.ln)]
            if let w = x.largeurs { o["w"] = .array(w.map(n)) }
            return .object(o)
        }
    }

    static func jouer(_ op: String, _ a: [JSON]) -> JSON? {
        func s(_ i: Int) -> String { a[i].chaine ?? "" }
        func k(_ i: Int) -> Int { Int(a[i].nombre ?? 0) }
        func n(_ x: Int) -> JSON { .number(Double(x)) }
        func t(_ L: [String]) -> JSON { .array(L.map { .string($0) }) }
        func sa(_ x: Saisie?) -> JSON { x.map { .array([.string($0.texte), n($0.a), n($0.b)]) } ?? .null }
        typealias E = EditionMarkdown
        switch op {
        case "blocs": return .array(MiniMarkdown.blocs(s(0)).map(bloc))
        case "enLigne":
            // Le raccourci de la recherche ne dit jamais autre chose que la lecture.
            if let r = TexteRedige.marquesSimples(s(0)) { #expect(r == MiniMarkdown.brut(MiniMarkdown.enLigne(s(0))), "raccourci : \(s(0))") }
            return .string(MiniMarkdown.enLigneHTML(s(0)))
        case "wrap": return sa(E.entourer(s(0), k(1), k(2), marque: s(3)))
        case "blk": return sa(E.typeBloc(s(0), k(1), k(2), E.TypeBloc(rawValue: s(3))!))
        case "callout": return sa(E.encadre(s(0), k(1), k(2), mot: s(3)))
        case "prefix": return sa(E.prefixer(s(0), k(1), k(2), s(3)))
        case "enter": return sa(E.entree(s(0), k(1), k(2)))
        case "niveau": return sa(E.niveau(s(0), k(1), k(2), sortir: a[3] == .bool(true)))
        case "deplacer": return sa(E.deplacer(s(0), k(1), k(2), k(3)))
        case "tableau": return E.tableau(s(0), a: k(1)).map { .array([n($0.de), n($0.a), .string(E.markdown($0))]) } ?? .null
        case "grille": return E.grille(s(0), colonnes: k(1)).map { .array([.string($0.md), n($0.images), n($0.rangees)]) } ?? .null
        case "relecture": return .array(E.relecture(s(0), documents: ["a1"]).map {
            .array([.string($0.genre), n($0.ln), .string($0.cible), n($0.de), n($0.a), .string($0.avant), $0.correctif.map { .string($0) } ?? .null]) })
        case "toutCorriger": let r = E.toutCorriger(s(0), documents: [], genre: s(1)); return .array([.string(r.texte), t(r.conv)])
        case "strip": return .string(TexteRedige.sansBalises(s(0)).split(whereSeparator: \.isWhitespace).joined(separator: " "))   // la PWA joint les lignes d'un blanc
        case "replie": return .string(Texte.replie(s(0)))
        case "termes": return t(Recherche.termes(s(0)))
        case "soudees": return .string(Recherche.avecGraphiesSoudees(s(0)))
        case "racines": return t(Recherche.racines(s(0)))
        case "touche": return .array([n(Recherche.touche(s(0), s(1))), n(Recherche.touche(s(0), s(1), fin: true))])
        case "migrer": return Migration.aide(a[0]).json
        case "migrerP": return Migration.protocole(a[0]).json
        case "annot": return EtatAnnotations.lu(a[0]).json
        case "extrait": return Recherche.extrait(a[1].tableau!.compactMap(\.chaine), requete: s(0)).map { x in
            .array([.string(x.texte), .array(x.gras.map { .string(String(x.texte[$0])) })]) } ?? .null
        case "score":
            let x = aides[k(0)]
            return n(Recherche.score(titre: x.titre, code: x.commun.code, discriminant: x.commun.discriminant, categorie: "", requete: s(1), meule: meules[k(0)]))
        case "corriger": return Recherche.corriger(s(0), vocabulaire: vocab, contenu: corps).map { .string($0) } ?? .null
        default: return nil
        }
    }
    static let aides = Exemples.aides(), meules = aides.map { Recherche.meule($0) }
    static let vocab = Recherche.vocabulaire(aides.flatMap { [$0.titre, $0.commun.code, $0.commun.discriminant] })
    static let corps = Recherche.vocabulaireDuContenu(meules)

    /// Ce que les deux apps écrivent différemment sans que rien n'en dépende : un champ absent et un champ nul, l'heure du jour.
    static func net(_ j: JSON) -> JSON {
        switch j {
        case .object(let o):
            var r: [String: JSON] = [:]
            for (c, v) in o where !v.estNul { r[c] = net(v) }
            return .object(r)
        case .array(let L): return .array(L.map(net))
        // L'heure et les identifiants que chaque app tire elle-même quand l'entrée n'en a pas.
        case .number(let x) where x > 1.79e12 && x < 1.9e12: return 0
        case .string(let s) where s.wholeMatch(of: /[a-z]m[y-z][a-z0-9]{13,18}/) != nil: return "id neuf"
        default: return j
        }
    }
    static func ecart(_ x: JSON, _ y: JSON, _ ch: String = "") -> String? {
        if x == y { return nil }
        if case .number(let a) = x, case .number(let b) = y, abs(a - b) <= 1e-9 * max(abs(a), abs(b)) { return nil }
        if let a = x.objet, let b = y.objet {
            for k in Set(a.keys).union(b.keys).sorted() { if let e = ecart(a[k] ?? .null, b[k] ?? .null, ch + "." + k) { return e } }
        }
        if let a = x.tableau, let b = y.tableau, a.count == b.count {
            for i in a.indices { if let e = ecart(a[i], b[i], ch + "[\(i)]") { return e } }
            return nil
        }
        if let a = x.objet, let b = y.objet, a.keys == b.keys { return nil }
        return "\(ch) : \(x.tableau?.count ?? 0)/\(y.tableau?.count ?? 0) natif \(String(x.texte.prefix(260))) ≠ PWA \(String(y.texte.prefix(260)))"
    }

    @Test(.enabled(if: fichier != nil)) func memesReponses() throws {
        let cas = JSON.lire(try Data(contentsOf: URL(fileURLWithPath: Self.fichier!)))?.tableau ?? []
        #expect(!cas.isEmpty)
        var n: [String: Int] = [:], faux: [String: Int] = [:], out: [String] = []
        for c in cas {
            let op = c.tableau![0].chaine!, a = c.tableau![1].tableau!, att = c.tableau![2]
            n[op, default: 0] += 1
            guard let r = Self.jouer(op, a) else { continue }
            if let e = Self.ecart(Self.net(r), Self.net(att)) {
                faux[op, default: 0] += 1
                if faux[op]! <= (op.hasPrefix("migrer") ? 60 : 12) { out.append("\(op) \(op.hasPrefix("migrer") ? "" : String(JSON.array(a).texte.prefix(500)))\n    \(e)") }
            }
        }
        let bilan = n.keys.sorted().map { "\($0) \(faux[$0] ?? 0)/\(n[$0]!)" }.joined(separator: " · ")
        try ([bilan] + out).joined(separator: "\n").write(toFile: Self.fichier! + ".ecarts.txt", atomically: true, encoding: .utf8)
        #expect(faux.isEmpty, "\(bilan)")
    }
}

private extension JSON { var texte: String { String(decoding: (try? JSONEncoder().encode(self)) ?? Data(), as: UTF8.self) } }
