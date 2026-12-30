import Foundation
import Testing
@testable import AidesModele

/// L'éditeur par blocs comparé à la PWA (`natif/outils/vecteurs-blocs.mjs`, A2044).
@Suite struct BlocsMarkdownTests {
    typealias E = EditionMarkdown
    nonisolated(unsafe) static let cas: [[String: Any]] = {
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("vecteurs-blocs.json")
        return try! JSONSerialization.jsonObject(with: Data(contentsOf: url)) as! [[String: Any]]
    }()
    /// Une sortie écrite à plat, pour comparer sans type.
    static func plat(_ x: Any?) -> String {
        guard let x, !(x is NSNull) else { return "null" }
        return String(decoding: try! JSONSerialization.data(withJSONObject: x, options: [.sortedKeys, .fragmentsAllowed]), as: UTF8.self)
    }
    static func jouer(_ f: String, _ a: [Any]) -> Any? {
        let s = a[0] as! String
        func i(_ k: Int) -> Int { a[k] as! Int }
        func t(_ k: Int) -> String { a[k] as! String }
        func l(_ k: Int) -> [String] { a[k] as! [String] }
        func refs(_ k: Int) -> [E.MediaRef] { l(k).compactMap { E.mediaRef($0) } }
        func media(_ m: E.MediaRef, _ v: String) -> Any { ["v": v, "ref": m.ref, "k": m.video ? "vid" : "img", "id": m.id, "cap": m.legende] }
        func corps(_ c: E.Corps?) -> Any? { c.map { ["v": $0.texte, "i": $0.i] } }
        switch f {
        case "plages": return E.plages(s).map { ["a": $0.a, "e": $0.e, "t": $0.genre.rawValue] as [String: Any] }
        case "dup": return corps(E.dupliquerBloc(s, i(1)))
        case "del": return corps(E.supprimerBloc(s, i(1)))
        case "ins": return corps(E.insererBloc(s, apres: i(1), t(2)))
        case "move": return corps(E.deplacerBlocs(s, a[1] as! [Int], vers: i(2)))
        case "puces":
            switch E.enPuces(s, a[1] as! [Int]) {
            case nil: return nil
            case .non(let g): return ["non": g.rawValue]
            case .lignes(let L, let n): return ["lines": L, "n": n] as [String: Any]
            }
        case "item": return E.elementA(s, i(1)).map { ["ln": $0.ln, "n": $0.rang, "indent": $0.indent, "text": $0.texte, "end": $0.fin] as [String: Any] }
        case "medIns": return E.mediaDansElement(s, i(1), l(2)).map { ["v": $0.texte, "ln": $0.ln] as [String: Any] }
        case "medOte": return E.oterMediaElement(s, i(1)).map { media($0.media, $0.texte) }
        case "span": return E.etenduePuce(s, i(1)).map { ["a": $0.a, "e": $0.e, "ind": $0.ind] }
        case "lignes": return E.poserLignes(s, i(1), l(2)).map { ["v": $0.texte, "ln": $0.ln] as [String: Any] }
        case "pose":
            let rm = (a[1] as! [[String: Any]]).map { E.Retrait(a: $0["a"] as! Int, e: $0["e"] as! Int, bloc: $0["blk"] as! Bool) }
            let d = a[3] as! [String: Any]
            return E.poserPuces(s, retirer: rm, l(2), .init(ligne: d["at"] as! Int, retrait: d["ind"] as? Int ?? 0, marqueur: d["mk"] as? String, aPart: d["sep"] != nil))
                .map { ["v": $0.texte, "ln": $0.ln] as [String: Any] }
        case "w": return E.reglerLargeur(s, video: t(1) == "vid", id: t(2), rang: i(3), i(4))
        case "al": return E.reglerAlignement(s, video: t(1) == "vid", id: t(2), rang: i(3), t(4))
        case "cap": return E.reglerLegende(s, video: t(1) == "vid", id: t(2), rang: i(3), t(4))
        case "ote":
            let r = E.oterMedia(s, video: t(1) == "vid", id: t(2), garde: (a[3] as? [Int]).map { $0[0]..<$0[1] })
            return ["v": r.texte, "ok": r.ok] as [String: Any]
        case "enter":
            switch E.entreeBloc(s, i(1), i(2)) {
            case .rien: return ["noop": true]
            case .ligne: return nil
            case .coupe(let c): return ["cur": c.garde, "nxt": c.suite]
            }
        case "exit": return E.sortieBloc(s, i(1), E.Nature(rawValue: t(2))!).map { ["cur": $0.garde, "nxt": $0.suite, "rest": $0.reste] }
        case "conv": return E.enParagraphe(s, i(1)).map { ["v": $0, "c": 0] as [String: Any] }
        case "medAt": return E.placeMedia(s, i(1))
        case "br": return E.alaLigne(s, i(1))
        case "merge": return E.rejoindre(s, t(1)).map { ["lines": $0.lignes, "at": $0.a] as [String: Any] }
        case "attach": return E.rattacher(s, t(1)).map { ["lines": $0.lignes, "at": $0.a] as [String: Any] }
        case "unlist": return E.sortirDeListe(s).texte
        case "place": return E.placerDansTableau(s, i(1), i(2), refs(3), ajout: (a[4] as? String).flatMap(E.Ajout.init(rawValue:)))
        case "celOte": return E.oterDeCase(s, i(1), i(2), i(3)).map { media($0.media, $0.texte) }
        case "sortir": return E.sortirDuTableau(s).map { ["v": $0.texte, "n": $0.n] as [String: Any] }
        case "split":
            let x = a[3] as! [String: String]
            let r = E.scinder(s, i(1), i(2), .init(garde: x["cur"]!, suite: x["nxt"]!, reste: x["rest"] ?? ""))
            return ["v": r.texte, "at": r.ln] as [String: Any]
        default: Issue.record("inconnu \(f)"); return nil
        }
    }
    @Test func commeLaPWA() {
        var rouges: [String: Int] = [:]
        for c in Self.cas {
            let f = c["f"] as! String, a = c["args"] as! [Any]
            let r = c["r"]
            let lu = Self.plat(Self.jouer(f, a)), dit = Self.plat(r)
            if lu != dit {
                rouges[f, default: 0] += 1
                if rouges[f]! <= 2 { Issue.record("\(f) \(Self.plat(a))\n lu  \(lu)\n dit \(dit)") }
            }
        }
        #expect(rouges.isEmpty, "\(rouges)")
        #expect(Self.cas.count > 1000)
    }
}
