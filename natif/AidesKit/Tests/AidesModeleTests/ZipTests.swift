import Foundation
import Testing
@testable import AidesModele

@Suite struct ZipTests {
    /// `zipBuild` de la PWA, sur les mêmes entrées (vecteur produit par la PWA elle-même).
    static let pwa = "UEsDBBQAAAgAAAAAIQC9RYUEFAAAABQAAAAMAAAAZG9ubmVlcy5qc29ueyJ2ZXJzaW9uIjozLCLDqSI6MX1QSwMEFAAACAAAAAAhAO78vDosAQAALAEAAA8AAABkb2N1bWVudHMveC5wZGYAAQIDBAUGBwgJCgsMDQ4PEBESExQVFhcYGRobHB0eHyAhIiMkJSYnKCkqKywtLi8wMTIzNDU2Nzg5Ojs8PT4/QEFCQ0RFRkdISUpLTE1OT1BRUlNUVVZXWFlaW1xdXl9gYWJjZGVmZ2hpamtsbW5vcHFyc3R1dnd4eXp7fH1+f4CBgoOEhYaHiImKi4yNjo+QkZKTlJWWl5iZmpucnZ6foKGio6SlpqeoqaqrrK2ur7CxsrO0tba3uLm6u7y9vr/AwcLDxMXGx8jJysvMzc7P0NHS09TV1tfY2drb3N3e3+Dh4uPk5ebn6Onq6+zt7u/w8fLz9PX29/j5+vv8/f7/AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8gISIjJCUmJygpKitQSwECFAAUAAAIAAAAACEAvUWFBBQAAAAUAAAADAAAAAAAAAAAAAAAAAAAAAAAZG9ubmVlcy5qc29uUEsBAhQAFAAACAAAAAAhAO78vDosAQAALAEAAA8AAAAAAAAAAAAAAAAAPgAAAGRvY3VtZW50cy94LnBkZlBLBQYAAAAAAgACAHcAAACXAQAAAAA="
    /// Une archive DEFLATE écrite par `zipfile` (Python) : ce qu'un .zip refait à la main donnerait.
    static let deflate = "UEsDBBQAAAAIALBhnF0ydYF0NQAAAOkHAAAMAAAAZG9ubmVlcy5qc29uq1YqSy0qzszPU7Iy1lFKy0zOSC1WsoqOrVUoOryy4PDKksMrR1mjrFHWKGuUNcoaZQ1VFgBQSwMEFAAAAAgAsGGcXcsiAmc+AQAAABQAAA8AAABkb2N1bWVudHMvYS5wZGZjYGRiZmFlY+fg5OLm4eXjFxAUEhYRFROXkJSSlpGVk1dQVFJWUVVT19DU0tbR1dM3MDQyNjE1M7ewtLK2sbWzd3B0cnZxdXP38PTy9vH18w8IDAoOCQ0Lj4iMio6JjYtPSExKTklNS8/IzMrOyc3LLygsKi4pLSuvqKyqrqmtq29obGpuaW1r7+js6u7p7eufMHHS5ClTp02fMXPW7Dlz581fsHDR4iVLly1fsXLV6jVr163fsHHT5i1bt23fsXPX7j179+0/cPDQ4SNHjx0/cfLU6TNnz52/cPHS5StXr12/cfPW7Tt3791/8PDR4ydPnz1/8fLV6zdv373/8PHT5y9fv33/8fPX7z9///1nGPX/qP9H/T/q/1H/j/p/1P+j/h/1/6j/R/0/6v9R/4/6f9T/o/4f9f+o/4ex/wFQSwECFAMUAAAACACwYZxdMnWBdDUAAADpBwAADAAAAAAAAAAAAAAAgAEAAAAAZG9ubmVlcy5qc29uUEsBAhQDFAAAAAgAsGGcXcsiAmc+AQAAABQAAA8AAAAAAAAAAAAAAIABXwAAAGRvY3VtZW50cy9hLnBkZlBLBQYAAAAAAgACAHcAAADKAQAAAAA="

    @Test func memesOctetsQueLaPWA() throws {
        let e = [Zip.Entree(nom: "donnees.json", donnees: Data("{\"version\":3,\"é\":1}".utf8)),
                 Zip.Entree(nom: "documents/x.pdf", donnees: Data((0..<300).map { UInt8($0 % 256) }))]
        let z = Zip.construire(e)
        #expect(z.base64EncodedString() == Self.pwa)
        #expect(Zip.estZip(z))
        #expect(try Zip.lire(z) == e)
        #expect(Zip.crc32(Array("Aides cognitives".utf8)) == 1473556368)
    }

    @Test func litUneArchiveDeflate() throws {
        let es = try Zip.lire(try #require(Data(base64Encoded: Self.deflate)))
        #expect(es.map(\.nom) == ["donnees.json", "documents/a.pdf"])
        let txt = String(decoding: es[0].donnees, as: UTF8.self)
        #expect(txt == "{\"version\":3,\"fiches\":[]}" + String(repeating: " répété", count: 200))
        #expect(es[1].donnees == Data(Array(0...255).map(UInt8.init) + Array(repeating: Array(0...255).map(UInt8.init), count: 19).flatMap { $0 }))
    }

    @Test func refuseUneArchiveEndommagee() throws {
        var z = try #require(Data(base64Encoded: Self.pwa))
        z[60] ^= 0xFF   // un octet du contenu : le CRC ne tient plus
        #expect(throws: Zip.Erreur.endommagee) { try Zip.lire(z) }
        #expect(throws: Zip.Erreur.vide) { try Zip.lire(Data([1, 2, 3])) }
    }

    @Test func leBudgetEstPartage() throws {
        let z = try #require(Data(base64Encoded: Self.pwa))
        var b = 100   // moins que la seconde entrée (300 octets)
        #expect(throws: Zip.Erreur.tropVolumineuse) { try Zip.lire(z, budget: &b) }
    }
}
