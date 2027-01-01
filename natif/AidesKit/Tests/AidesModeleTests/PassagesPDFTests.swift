import Foundation
import Testing
@testable import AidesModele

/// A1609 : le paragraphe sous le doigt, joué sur les MÊMES exemples que la PWA (`docs/formats/passages-pdf.json`).
@Suite("Le paragraphe sous le doigt · format commun") struct PassagesPDFTests {
    @Test func jamaisUnMotCoupe() throws {
        let u = (0..<5).reduce(URL(fileURLWithPath: #filePath)) { u, _ in u.deletingLastPathComponent() }.appendingPathComponent("docs/formats/passages-pdf.json")
        let l = try #require(JSON.lire(Data(contentsOf: u))?["mots"].tableau)
        #expect(l.count >= 6)
        for x in l {
            let L = (x["lignes"].tableau ?? []).compactMap(\.chaine), t = L.joined(separator: "\n") as NSString
            let place = { (k: String) -> Int in
                let p = (x[k].tableau ?? []).compactMap(\.nombre).map { Int($0) }
                return L[..<p[0]].reduce(0) { $0 + ($1 as NSString).length + 1 } + p[1]
            }
            let a = min(place("de"), place("a")), b = max(place("de"), place("a"))
            let r = PassagesPDF.entiers(t, [NSRange(location: a, length: b - a)])
            #expect(r.map { t.substring(with: $0) } == [x["texte"].chaine ?? ""], "\(x["dit"].chaine ?? "")")
        }
        #expect(PassagesPDF.entiers("0,5 mg", [NSRange(location: 0, length: 2), NSRange(location: 2, length: 1)]) == [NSRange(location: 0, length: 3)])
    }
    @Test func commeLaPWA() throws {
        let u = (0..<5).reduce(URL(fileURLWithPath: #filePath)) { u, _ in u.deletingLastPathComponent() }.appendingPathComponent("docs/formats/passages-pdf.json")
        let l = try #require(JSON.lire(Data(contentsOf: u))?["bloc"].tableau)
        #expect(l.count >= 13)
        for x in l {
            let L = (x["lignes"].tableau ?? []).map { PassagesPDF.Ligne(x0: $0["x0"].nombre ?? 0, x1: $0["x1"].nombre ?? 0, y: $0["y"].nombre ?? 0, h: $0["h"].nombre ?? 0, t: $0["t"].chaine ?? "") }
            let r = PassagesPDF.bloc(L, Int(x["touche"].nombre ?? -1))
            #expect((r.map { [Double($0.lowerBound), Double($0.upperBound)] } ?? []) == (x["garde"].tableau ?? []).compactMap(\.nombre), "\(x["dit"].chaine ?? "")")
        }
    }
}
