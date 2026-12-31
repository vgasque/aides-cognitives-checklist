import Foundation

/// Le conteneur `.zip` « avec documents » (v4.5.0, J192, J193), porté de `zipBuild` / `zipParse` de la PWA.
///
/// Écriture STORE seule (les PDF sont déjà compressés), horodatage DOS fixe au 1er janvier 1980 et noms en UTF-8 : un
/// export au contenu identique produit les MÊMES octets que la PWA (témoin `ZipTests`, contre un vecteur de la PWA).
/// Lecture STORE et DEFLATE (`Inflate`, en Swift pur, testé sous Linux), CRC vérifié : une archive endommagée est
/// rejetée d'un bloc, jamais importée à moitié. Les bornes anti-« zip bomb » sont celles de la PWA, toutes nécessaires
/// (le fichier circule sans contrôle), pour tout ce qui se DÉCOMPRESSE : 1 000 entrées lues au plus, 64 Mo par entrée (déclaré ET réel, décompression
/// arrêtée net au-delà), 256 Mo cumulés et partagés entre archives emboîtées, un en-tête local consommé une seule fois.
public enum Zip {
    public struct Entree: Sendable, Hashable {
        public var nom: String
        public var donnees: Data
        public init(nom: String, donnees: Data) { self.nom = nom; self.donnees = donnees }
    }

    public enum Erreur: Error, Equatable {
        case vide, repertoire, corrompue, tropVolumineuse, dupliquee, methode, endommagee
    }

    public static let maxEntree = 64 * 1024 * 1024
    public static let maxTotal = 256 * 1024 * 1024
    public static let maxEntrees = 1000

    /// Signature `PK\x03\x04` : un .zip se reconnaît à ses octets, jamais à son extension.
    public static func estZip(_ d: Data) -> Bool {
        let b = [UInt8](d.prefix(4))
        return b.count == 4 && b[0] == 0x50 && b[1] == 0x4B && b[2] == 3 && b[3] == 4
    }

    private static let table: [UInt32] = (0..<256).map { i -> UInt32 in
        var c = UInt32(i)
        for _ in 0..<8 { c = (c & 1) != 0 ? (0xEDB8_8320 ^ (c >> 1)) : (c >> 1) }
        return c
    }

    public static func crc32<S: Sequence>(_ octets: S) -> UInt32 where S.Element == UInt8 {
        var c: UInt32 = 0xFFFF_FFFF
        for b in octets { c = table[Int((c ^ UInt32(b)) & 0xFF)] ^ (c >> 8) }
        return c ^ 0xFFFF_FFFF
    }

    /// `zipBuild` : l'archive, au même octet près que la PWA.
    public static func construire(_ entrees: [Entree]) -> Data {
        var out = Data()
        out.reserveCapacity(entrees.reduce(22) { $0 + $1.donnees.count + 2 * $1.nom.utf8.count + 76 })
        try? ecrire(entrees.map { e in (e.nom, { e.donnees }) }) { out.append($0) }
        return out
    }

    /// La même archive, morceau par morceau : une seule pièce en mémoire à la fois (A2101).
    public static func ecrire(_ entrees: [(nom: String, donnees: () throws -> Data)], vers sortie: (Data) throws -> Void) throws {
        func u16(_ v: Int) -> [UInt8] { [UInt8(v & 255), UInt8((v >> 8) & 255)] }
        func u32(_ v: UInt32) -> [UInt8] { [UInt8(v & 255), UInt8((v >> 8) & 255), UInt8((v >> 16) & 255), UInt8((v >> 24) & 255)] }
        var central: [(nom: [UInt8], crc: UInt32, taille: Int, decalage: Int)] = []
        var ecrit = 0
        func pose(_ d: Data) throws { try sortie(d); ecrit += d.count }
        for e in entrees {
            let d = try e.donnees(), nom = Array(e.nom.utf8), crc = d.withUnsafeBytes { crc32($0) }, n = d.count
            central.append((nom, crc, n, ecrit))
            try pose(Data([0x50, 0x4B, 3, 4] + u16(20) + u16(0x0800) + u16(0) + u16(0) + u16(0x21) + u32(crc)
                          + u32(UInt32(n)) + u32(UInt32(n)) + u16(nom.count) + u16(0) + nom))
            try pose(d)
        }
        let debut = ecrit
        for c in central {
            try pose(Data([0x50, 0x4B, 1, 2] + u16(20) + u16(20) + u16(0x0800) + u16(0) + u16(0) + u16(0x21) + u32(c.crc)
                          + u32(UInt32(c.taille)) + u32(UInt32(c.taille)) + u16(c.nom.count) + u16(0) + u16(0) + u16(0) + u16(0)
                          + u32(0) + u32(UInt32(c.decalage)) + c.nom))
        }
        let longueur = ecrit - debut
        try pose(Data([0x50, 0x4B, 5, 6] + u16(0) + u16(0) + u16(central.count) + u16(central.count)
                      + u32(UInt32(longueur)) + u32(UInt32(debut)) + u16(0)))
    }

    /// `zipParse` : les entrées, lues depuis le répertoire central. `budget` est PARTAGÉ entre archives emboîtées (A670).
    public static func lire(_ donnees: Data, budget: inout Int) throws -> [Entree] {
        try parcourir(donnees, budget: &budget, libre: false)
    }

    /// L'archive elle-même (`zipLire`, A1555). Ses pièces écrites sans compression sont des morceaux du fichier, jamais
    /// des copies : elles ne pèsent rien de plus que lui, et les bornes anti-« zip bomb » ne valent que pour ce qui se
    /// décompresse. Sans cela, l'app refusait ses propres exports de plus de 256 Mo, et en perdait la fin au-delà de
    /// 1 000 fichiers.
    public static func lire(_ donnees: Data) throws -> [Entree] {
        var b = maxTotal
        return try parcourir(donnees, budget: &b, libre: true)
    }

    private static func parcourir(_ donnees: Data, budget: inout Int, libre: Bool) throws -> [Entree] {
        try donnees.withUnsafeBytes { try parcourir($0, donnees, budget: &budget, libre: libre) }
    }

    private static func parcourir(_ u8: UnsafeRawBufferPointer, _ donnees: Data, budget: inout Int, libre: Bool) throws -> [Entree] {
        guard u8.count >= 22 else { throw Erreur.vide }
        func rd16(_ o: Int) throws -> Int {
            guard o >= 0, o + 2 <= u8.count else { throw Erreur.corrompue }
            return Int(u8[o]) | Int(u8[o + 1]) << 8
        }
        func rd32(_ o: Int) throws -> Int {
            guard o >= 0, o + 4 <= u8.count else { throw Erreur.corrompue }
            return Int(u8[o]) | Int(u8[o + 1]) << 8 | Int(u8[o + 2]) << 16 | Int(u8[o + 3]) << 24
        }
        func sig(_ o: Int, _ a: UInt8, _ b: UInt8) -> Bool {
            o >= 0 && o + 4 <= u8.count && u8[o] == 0x50 && u8[o + 1] == 0x4B && u8[o + 2] == a && u8[o + 3] == b
        }
        var e = -1
        var i = u8.count - 22
        let min = Swift.max(0, u8.count - 22 - 65535)
        while i >= min { if sig(i, 5, 6) { e = i; break }; i -= 1 }
        guard e >= 0 else { throw Erreur.repertoire }
        // Au-delà de la borne, une archive étrangère est lue en partie, comme dans la PWA ; la nôtre l'est en entier.
        let n = libre ? try rd16(e + 10) : Swift.min(try rd16(e + 10), maxEntrees)
        var o = try rd32(e + 16)
        var total = 0, brut = 0, gonflees = 0
        var vus = Set<Int>()
        var out: [Entree] = []
        for _ in 0..<n {
            guard sig(o, 1, 2) else { throw Erreur.corrompue }
            let methode = try rd16(o + 10), crc = UInt32(try rd32(o + 16)), csize = try rd32(o + 20), usize = try rd32(o + 24)
            let nl = try rd16(o + 28), xl = try rd16(o + 30), cl = try rd16(o + 32), lo = try rd32(o + 42)
            let nue = libre && methode == 0
            if !nue {
                if csize > maxEntree || usize > maxEntree { throw Erreur.tropVolumineuse }
                if total + usize > maxTotal || usize > budget { throw Erreur.tropVolumineuse }
                gonflees += 1
                if gonflees > maxEntrees { throw Erreur.tropVolumineuse }
            }
            guard o + 46 + nl <= u8.count else { throw Erreur.corrompue }
            let nom = String(decoding: u8[(o + 46)..<(o + 46 + nl)], as: UTF8.self)
            guard sig(lo, 3, 4) else { throw Erreur.corrompue }
            guard vus.insert(lo).inserted else { throw Erreur.dupliquee }
            // Longueurs nom et extra relues dans l'EN-TÊTE LOCAL (elles peuvent différer du central).
            let ds = lo + 30 + (try rd16(lo + 26)) + (try rd16(lo + 28))
            guard ds + csize <= u8.count else { throw Erreur.corrompue }
            let data: Data
            switch methode {
            case 0:
                // Des pièces qui se recouvrent pèseraient ensemble plus que le fichier : ce n'est pas une archive honnête.
                brut += csize
                guard csize == usize, brut <= u8.count else { throw Erreur.endommagee }
                let d = donnees.startIndex + ds
                data = donnees[d..<(d + csize)]
            case 8: data = Data(try Inflate.decompresser(Array(u8[ds..<(ds + csize)]), limite: usize))
            default: throw Erreur.methode
            }
            guard data.count == usize, data.withUnsafeBytes({ crc32($0) }) == crc else { throw Erreur.endommagee }
            if !nue { total += data.count; budget -= data.count }
            out.append(Entree(nom: nom, donnees: data))
            o += 46 + nl + xl + cl
        }
        return out
    }
}

/// DEFLATE brut (RFC 1951) en Swift pur — `DecompressionStream('deflate-raw')` de la PWA, borné comme son
/// `inflateBounded` : la décompression s'arrête net au-delà de `limite` octets produits (la taille annoncée par le
/// fichier peut mentir). Décodage canonique de Huffman à la manière de `puff` (zlib) : lent mais court, et les
/// archives de l'app sont écrites en STORE ; seul un .zip refait à la main passe par ici.
enum Inflate {
    struct Erreur: Error {}

    private struct Huffman {
        var compte = [Int](repeating: 0, count: 16)
        var symbole: [Int]
        init(_ longueurs: [Int]) {
            symbole = [Int](repeating: 0, count: longueurs.count)
            for l in longueurs { compte[l] += 1 }
            compte[0] = 0
            var decal = [Int](repeating: 0, count: 16)
            for l in 1..<15 { decal[l + 1] = decal[l] + compte[l] }
            for (s, l) in longueurs.enumerated() where l != 0 { symbole[decal[l]] = s; decal[l] += 1 }
        }
    }

    private struct Lecteur {
        let o: [UInt8]
        var pos = 0, tampon = 0, nb = 0
        mutating func bits(_ n: Int) throws -> Int {
            var v = tampon
            while nb < n {
                guard pos < o.count else { throw Erreur() }
                v |= Int(o[pos]) << nb; pos += 1; nb += 8
            }
            tampon = v >> n; nb -= n
            return v & ((1 << n) - 1)
        }
        mutating func decoder(_ h: Huffman) throws -> Int {
            var code = 0, premier = 0, index = 0
            for l in 1...15 {
                code |= try bits(1)
                let c = h.compte[l]
                if code - c < premier { return h.symbole[index + (code - premier)] }
                index += c; premier += c; premier <<= 1; code <<= 1
            }
            throw Erreur()
        }
    }

    private static let lbase = [3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 15, 17, 19, 23, 27, 31, 35, 43, 51, 59, 67, 83, 99, 115, 131, 163, 195, 227, 258]
    private static let lext = [0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4, 4, 5, 5, 5, 5, 0]
    private static let dbase = [1, 2, 3, 4, 5, 7, 9, 13, 17, 25, 33, 49, 65, 97, 129, 193, 257, 385, 513, 769, 1025, 1537, 2049, 3073,
                                4097, 6145, 8193, 12289, 16385, 24577]
    private static let dext = [0, 0, 0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 7, 8, 8, 9, 9, 10, 10, 11, 11, 12, 12, 13, 13]
    private static let fixeL = Huffman((0..<288).map { $0 < 144 ? 8 : $0 < 256 ? 9 : $0 < 280 ? 7 : 8 })
    private static let fixeD = Huffman([Int](repeating: 5, count: 30))

    static func decompresser(_ entree: [UInt8], limite: Int) throws -> [UInt8] {
        var r = Lecteur(o: entree)
        var out: [UInt8] = []
        out.reserveCapacity(Swift.min(limite, 1 << 20))
        var dernier = 0
        repeat {
            dernier = try r.bits(1)
            switch try r.bits(2) {
            case 0:
                r.tampon = 0; r.nb = 0
                guard r.pos + 4 <= entree.count else { throw Erreur() }
                let len = Int(entree[r.pos]) | Int(entree[r.pos + 1]) << 8
                let nlen = Int(entree[r.pos + 2]) | Int(entree[r.pos + 3]) << 8
                guard len == (~nlen & 0xFFFF) else { throw Erreur() }
                r.pos += 4
                guard r.pos + len <= entree.count, out.count + len <= limite else { throw Erreur() }
                out.append(contentsOf: entree[r.pos..<(r.pos + len)]); r.pos += len
            case 1: try bloc(&r, &out, fixeL, fixeD, limite)
            case 2:
                let nlen = try r.bits(5) + 257, ndist = try r.bits(5) + 1, ncode = try r.bits(4) + 4
                guard nlen <= 286, ndist <= 30 else { throw Erreur() }
                let ordre = [16, 17, 18, 0, 8, 7, 9, 6, 10, 5, 11, 4, 12, 3, 13, 2, 14, 1, 15]
                var lg = [Int](repeating: 0, count: 19)
                for k in 0..<ncode { lg[ordre[k]] = try r.bits(3) }
                let hl = Huffman(lg)
                var longueurs: [Int] = []
                while longueurs.count < nlen + ndist {
                    let s = try r.decoder(hl)
                    if s < 16 { longueurs.append(s); continue }
                    var rep = 0, val = 0
                    switch s {
                    case 16: guard let p = longueurs.last else { throw Erreur() }; val = p; rep = 3 + (try r.bits(2))
                    case 17: rep = 3 + (try r.bits(3))
                    default: rep = 11 + (try r.bits(7))
                    }
                    guard longueurs.count + rep <= nlen + ndist else { throw Erreur() }
                    longueurs += [Int](repeating: val, count: rep)
                }
                guard longueurs[256] != 0 else { throw Erreur() }
                try bloc(&r, &out, Huffman(Array(longueurs[0..<nlen])), Huffman(Array(longueurs[nlen...])), limite)
            default: throw Erreur()
            }
        } while dernier == 0
        return out
    }

    private static func bloc(_ r: inout Lecteur, _ out: inout [UInt8], _ hl: Huffman, _ hd: Huffman, _ limite: Int) throws {
        while true {
            let s = try r.decoder(hl)
            if s < 256 {
                guard out.count < limite else { throw Erreur() }
                out.append(UInt8(s))
            } else if s == 256 {
                return
            } else {
                let k = s - 257
                guard k < 29 else { throw Erreur() }
                let len = lbase[k] + (try r.bits(lext[k]))
                let d = try r.decoder(hd)
                guard d < 30 else { throw Erreur() }
                let dist = dbase[d] + (try r.bits(dext[d]))
                guard dist <= out.count, out.count + len <= limite else { throw Erreur() }
                let debut = out.count - dist
                for j in 0..<len { out.append(out[debut + j]) }
            }
        }
    }
}
