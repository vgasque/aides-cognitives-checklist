import Foundation
import Testing
@testable import AidesModele

/// Le mini-Markdown comparé à la PWA (`natif/outils/vecteurs-markdown.mjs`) : mêmes blocs, même rendu en ligne.
@Suite struct MiniMarkdownTests {
    nonisolated(unsafe) static let v: [String: Any] = {
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("vecteurs-markdown.json")
        return try! JSONSerialization.jsonObject(with: Data(contentsOf: url)) as! [String: Any]
    }()

    /// Un bloc sous la forme que `mdBlocks` rend, pour la comparaison.
    static func json(_ m: MiniMarkdown.Media, bloc: Bool) -> [String: Any] {
        var o: [String: Any] = ["caption": m.legende, "id": m.id, "ln": m.ln]
        if bloc { o["t"] = m.video ? "vid" : "img" } else if m.video { o["vid"] = true }
        if m.largeur > 0 { o["w"] = m.largeur }
        if bloc && !m.alignement.isEmpty { o["al"] = m.alignement }
        return o
    }
    static func json(_ l: MiniMarkdown.Liste) -> [String: Any] {
        var o: [String: Any] = ["t": l.ordonnee ? "ol" : "ul", "items": l.items.map { it -> [String: Any] in
            var x: [String: Any] = ["text": it.texte, "sub": it.sous.map(json) ?? NSNull(), "task": it.tache.map { ["done": $0] } ?? NSNull()]
            if !it.medias.isEmpty { x["imgs"] = it.medias.map { json($0, bloc: false) } }
            return x
        }]
        if let ln = l.ln { o["ln"] = ln }
        if let d = l.debut { o["de"] = d }
        return o
    }
    static func json(_ b: MiniMarkdown.Bloc) -> [String: Any] {
        switch b {
        case .titre(let n, let t, let ln): return ["t": "h\(n)", "text": t, "ln": ln]
        case .paragraphe(let l, let ln): return ["t": "p", "lines": l, "ln": ln]
        case .liste(let l): return json(l)
        case .citation(let k, let l, let ln): return ["t": "q", "kind": k, "lines": l, "ln": ln]
        case .code(let l, let ln): return ["t": "code", "lines": l, "ln": ln]
        case .filet(let ln): return ["t": "hr", "ln": ln]
        case .media(let m): return json(m, bloc: true)
        case .tableau(let t):
            var o: [String: Any] = ["t": "tbl", "align": t.alignements, "head": t.tete, "rows": t.rangees, "ln": t.ln]
            if let w = t.largeurs { o["w"] = w }
            return o
        }
    }

    @Test func blocs() {
        for c in Self.v["blocs"] as! [[String: Any]] {
            let e = c["entree"] as! String
            let a = MiniMarkdown.blocs(e).map(Self.json) as NSArray
            #expect(a.isEqual(c["sortie"] as! NSArray), "\(e.debugDescription)\n\(a)\n≠\n\(c["sortie"]!)")
        }
    }

    @Test func enLigne() {
        for c in Self.v["enLigne"] as! [[String: Any]] {
            let e = c["entree"] as! String
            #expect(MiniMarkdown.enLigneHTML(e) == c["sortie"] as! String, "\(e.debugDescription)")
        }
    }

    @Test func arbre() {
        typealias E = MiniMarkdown.EnLigne
        #expect(MiniMarkdown.enLigne("**gras avec *italique* dedans** & fin") == [.gras([.texte("gras avec "), .italique([.texte("italique")]), .texte(" dedans")]), .texte(" & fin")])
        #expect(MiniMarkdown.enLigne("[page](att:a1#p12) `<x>`") == [.lien(.document(id: "a1", page: 12), [.texte("page")]), .texte(" "), .code("<x>")])
        #expect(MiniMarkdown.enLigne("[l](https://x.org/?a=1&b=2)") == [.lien(.adresse("https://x.org/?a=1&b=2"), [.texte("l")])])
        #expect(MiniMarkdown.brut(MiniMarkdown.enLigne("==Dose== *max*")) == "Dose max")
    }
}
