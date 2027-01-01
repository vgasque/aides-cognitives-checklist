import Foundation
import Testing
@testable import AidesModele

/// A1602 : le paragraphe sous le doigt, joué sur les MÊMES exemples que la PWA (`docs/formats/passages-pdf.json`).
@Suite("Le paragraphe sous le doigt · format commun") struct PassagesPDFTests {
    @Test func commeLaPWA() throws {
        let u = (0..<5).reduce(URL(fileURLWithPath: #filePath)) { u, _ in u.deletingLastPathComponent() }.appendingPathComponent("docs/formats/passages-pdf.json")
        let l = try #require(JSON.lire(Data(contentsOf: u))?["bloc"].tableau)
        #expect(l.count >= 12)
        for x in l {
            let L = (x["lignes"].tableau ?? []).map { PassagesPDF.Ligne(x0: $0["x0"].nombre ?? 0, x1: $0["x1"].nombre ?? 0, y: $0["y"].nombre ?? 0, h: $0["h"].nombre ?? 0, t: $0["t"].chaine ?? "") }
            let r = PassagesPDF.bloc(L, Int(x["touche"].nombre ?? -1))
            #expect((r.map { [Double($0.lowerBound), Double($0.upperBound)] } ?? []) == (x["garde"].tableau ?? []).compactMap(\.nombre), "\(x["dit"].chaine ?? "")")
        }
    }
}
