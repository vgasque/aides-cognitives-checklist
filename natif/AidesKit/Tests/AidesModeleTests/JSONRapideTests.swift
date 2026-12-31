import Foundation
import Testing
@testable import AidesModele

/// La lecture et l'écriture directes disent la même chose que celles du système.
@Suite("JSON direct") struct JSONRapideTests {
    static func duSysteme(_ d: Data) -> JSON? { try? JSONDecoder().decode(JSON.self, from: d) }

    @Test func casNets() {
        for s in ["{}", "[]", " [1, 2 ,3]\n", "true", "null", "\"é 😀 \\u00e9 \\ud83d\\ude00 \\n\\/\\\"\"", "{\"a\":{\"b\":[null,false,-0.5e-3]}}",
                  "123456789012345678", "-0", "0.1", "1e21", "[1.0,2.50]", "\"\""] {
            let d = Data(s.utf8)
            #expect(LecteurJSON.lire(d) != nil, "\(s)")
            #expect(LecteurJSON.lire(d) == Self.duSysteme(d), "\(s)")
        }
    }
    @Test func cequiNEstPasDuJSONEstRefuse() {
        for s in ["", " ", "{", "[1,]", "{\"a\":1,}", "{\"a\" 1}", "01", "1.", ".5", "+1", "tru", "\"a", "\"\\x\"", "\"\\ud800\"", "\"a\nb\"", "[1] 2",
                  "1e999", "NaN", "{\"colls\":[{\"id\":", String(repeating: "[", count: 5000)] {
            #expect(LecteurJSON.lire(Data(s.utf8)) == nil, "\(s.prefix(20))")
        }
        #expect(LecteurJSON.lire(Data([0x22, 0xFF, 0x22])) == nil)
    }
    @Test func allerRetourAuHasard() {
        var g = SystemRandomNumberGenerator()
        let sons = ["a", "é", "😀", "\"", "\\", "\n", "\t", "\u{1}", "\u{7f}", "/", "e\u{301}", "\u{2028}", "", "0"]
        func texte() -> String { (0..<Int.random(in: 0...6, using: &g)).map { _ in sons.randomElement(using: &g)! }.joined() }
        func valeur(_ p: Int) -> JSON {
            switch Int.random(in: 0...(p > 3 ? 3 : 5), using: &g) {
            case 0: .null
            case 1: .bool(.random(using: &g))
            case 2: .number([0, 1.5, -3, 1e18, 0.1, 1_800_000_000_123, -2.5e-7, .random(in: -1e6...1e6, using: &g)].randomElement(using: &g)!)
            case 3: .string(texte())
            case 4: .array((0..<Int.random(in: 0...4, using: &g)).map { _ in valeur(p + 1) })
            default: .object(Dictionary((0..<Int.random(in: 0...4, using: &g)).map { _ in (texte(), valeur(p + 1)) }, uniquingKeysWith: { a, _ in a }))
            }
        }
        for _ in 0..<1500 {
            let j = valeur(0), d = j.ecrire()
            #expect(LecteurJSON.lire(d) == j)
            #expect(Self.duSysteme(d) == j)
            #expect(LecteurJSON.lire(j.ecrire(trie: true)) == j)
        }
    }
    /// Un octet abîmé : jamais une autre lecture que celle du système. (Une clé écrite deux fois : la dernière gagne, comme
    /// dans la PWA ; les clés d'ici ne peuvent pas se confondre à un octet près.)
    @Test func unOctetAbime() {
        var g = SystemRandomNumberGenerator()
        let base = Array(Exemples.aides()[0].json.ecrire().prefix(3000))
        let entier = Array(JSON.object(["titre": "é\"\\", "nombres": [1.5, -2, true, nil], "objet": ["k": "v"]]).ecrire())
        for k in 0..<1500 {
            var d = k % 10 == 0 ? base : entier
            d[Int.random(in: 0..<d.count, using: &g)] = UInt8.random(in: 0...255, using: &g)
            if let l = LecteurJSON.lire(Data(d)) { #expect(l == Self.duSysteme(Data(d)), "\(String(decoding: d, as: UTF8.self).prefix(80))") }
        }
    }
    @Test func unNombreInfiniNEmportePasLeFichier() {
        #expect(JSON.lire(JSON.object(["a": .number(.infinity), "b": "gardé"]).ecrire()) == ["a": nil, "b": "gardé"])
    }
}
