import Foundation
import Testing
@testable import AidesModele

/// Un hasard rejouable (SplitMix64) : un échec se retrouve à la même graine.
struct Graine: RandomNumberGenerator {
    var e: UInt64
    mutating func next() -> UInt64 {
        e &+= 0x9E37_79B9_7F4A_7C15
        var z = e
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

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
    /// A2155 : un texte trop imbriqué est refusé, jamais confié au décodeur du système, qui y remplit la pile. Sur un fil
    /// secondaire, dont la pile est la plus courte.
    @Test func unTexteTropImbriqueEstRefuse() async {
        func nid(_ n: Int, _ dedans: String = "") -> Data {
            Data((String(repeating: "[", count: n) + dedans + String(repeating: "]", count: n)).utf8)
        }
        let lus = await Task.detached {
            [nid(90), nid(101), nid(510), nid(5000), nid(480, "1e999"), nid(90, "1e999"),
             Data(String(repeating: "{\"a\":", count: 5000).utf8),
             Data(("\"" + String(repeating: "[\\\"", count: 5000) + "\"").utf8)].map { JSON.lire($0) != nil }
        }.value
        #expect(lus == [true, false, false, false, false, false, false, true])
    }
    @Test(arguments: [1, 2026, 31_12, 987_654_321] as [UInt64]) func allerRetourAuHasard(graine: UInt64) throws {
        var g = Graine(e: graine)
        let sons = ["a", "é", "😀", "\"", "\\", "\n", "\t", "\u{1}", "\u{7f}", "/", "e\u{301}", "\u{2028}", "", "0", "👩‍⚕️", "🇫🇷", "µ", "\u{FEFF}", "\u{10FFFF}", "\r\n"]
        func texte() -> String { (0..<Int.random(in: 0...6, using: &g)).map { _ in sons.randomElement(using: &g)! }.joined() }
        func valeur(_ p: Int) -> JSON {
            switch Int.random(in: 0...(p > 3 ? 3 : 5), using: &g) {
            case 0: .null
            case 1: .bool(.random(using: &g))
            case 2: .number([0, 1.5, -3, 1e18, 0.1, 1_800_000_000_123, -2.5e-7, 9_007_199_254_740_993, -9_007_199_254_740_992, 1e15, 1e16, 1.7976931348623157e308, 5e-324, 2.2250738585072014e-308, 0.30000000000000004, .random(in: -1e6...1e6, using: &g)].randomElement(using: &g)!)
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
            // Dans l'autre sens : ce que le système écrit, notre lecteur le lit comme lui.
            let e = try JSONEncoder().encode(j)
            #expect(LecteurJSON.lire(e) == Self.duSysteme(e))
        }
    }
    /// Un octet abîmé : jamais une autre lecture que celle du système. (Une clé écrite deux fois : la dernière gagne, comme
    /// dans la PWA ; les clés d'ici ne peuvent pas se confondre à un octet près.)
    @Test func unOctetAbime() {
        var g = Graine(e: 7)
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
