import Foundation

/// La lecture et l'écriture directes d'un `JSON`.
///
/// Par `JSONDecoder`, chaque valeur s'essayait en booléen, puis en nombre, puis en texte, une erreur levée à chaque essai :
/// 0,64 s pour lire 400 aides au lancement, 0,22 s pour les réécrire à chaque enregistrement, sur le fil principal (audit
/// du 31/12/2026). Ici chaque octet est lu une fois. La lecture est STRICTE : au moindre doute (octets invalides, nombre
/// hors bornes, plus de 100 niveaux), elle rend nil et `JSON.lire` demande au décodeur du système, seul juge — sauf d'un texte trop
/// imbriqué, refusé net : le décodeur du système y remplit la pile et l'app s'arrête (A2155).
struct LecteurJSON {
    private let b: UnsafeBufferPointer<UInt8>
    private var i = 0
    private static let profondeur = 100

    /// Plus de niveaux qu'aucune donnée de l'app n'en porte (une dizaine). Compté sans récursion, hors des textes.
    static func tropProfond(_ d: Data) -> Bool {
        var n = 0, dansTexte = false, echappe = false
        for c in d {
            if echappe { echappe = false; continue }
            switch c {
            case UInt8(ascii: "\\"): echappe = dansTexte
            case UInt8(ascii: "\""): dansTexte.toggle()
            case UInt8(ascii: "["), UInt8(ascii: "{"):
                if !dansTexte { n += 1; if n > profondeur { return true } }
            case UInt8(ascii: "]"), UInt8(ascii: "}"):
                if !dansTexte { n -= 1 }
            default: break
            }
        }
        return false
    }

    static func lire(_ d: Data) -> JSON? {
        d.withUnsafeBytes { brut in
            var l = LecteurJSON(b: brut.bindMemory(to: UInt8.self))
            l.blancs()
            guard let v = l.valeur(0) else { return nil }
            l.blancs()
            return l.i == l.b.count ? v : JSON?.none
        }
    }

    private init(b: UnsafeBufferPointer<UInt8>) { self.b = b }

    private mutating func blancs() {
        while i < b.count, b[i] == 0x20 || b[i] == 0x0A || b[i] == 0x0D || b[i] == 0x09 { i += 1 }
    }
    private mutating func mot(_ m: StaticString) -> Bool {
        let n = m.utf8CodeUnitCount
        guard i + n <= b.count, memcmp(b.baseAddress! + i, m.utf8Start, n) == 0 else { return false }
        i += n
        return true
    }

    private mutating func valeur(_ p: Int) -> JSON? {
        guard i < b.count, p < Self.profondeur else { return nil }
        switch b[i] {
        case UInt8(ascii: "{"):
            i += 1; blancs()
            var o: [String: JSON] = [:]
            if i < b.count, b[i] == UInt8(ascii: "}") { i += 1; return .object(o) }
            while true {
                blancs()
                guard i < b.count, b[i] == UInt8(ascii: "\""), let k = texte() else { return nil }
                blancs()
                guard i < b.count, b[i] == UInt8(ascii: ":") else { return nil }
                i += 1; blancs()
                guard let v = valeur(p + 1) else { return nil }
                o[k] = v
                blancs()
                guard i < b.count else { return nil }
                if b[i] == UInt8(ascii: ",") { i += 1; continue }
                guard b[i] == UInt8(ascii: "}") else { return nil }
                i += 1
                return .object(o)
            }
        case UInt8(ascii: "["):
            i += 1; blancs()
            var a: [JSON] = []
            if i < b.count, b[i] == UInt8(ascii: "]") { i += 1; return .array(a) }
            while true {
                blancs()
                guard let v = valeur(p + 1) else { return nil }
                a.append(v)
                blancs()
                guard i < b.count else { return nil }
                if b[i] == UInt8(ascii: ",") { i += 1; continue }
                guard b[i] == UInt8(ascii: "]") else { return nil }
                i += 1
                return .array(a)
            }
        case UInt8(ascii: "\""): return texte().map(JSON.string)
        // `JSON` se laisse écrire `nil` (= .null) : dans une ternaire, le refus se nomme.
        case UInt8(ascii: "t"): return mot("true") ? JSON?.some(.bool(true)) : JSON?.none
        case UInt8(ascii: "f"): return mot("false") ? JSON?.some(.bool(false)) : JSON?.none
        case UInt8(ascii: "n"): return mot("null") ? JSON?.some(.null) : JSON?.none
        default: return nombre()
        }
    }

    private mutating func nombre() -> JSON? {
        let de = i
        func chiffre(_ j: Int) -> Bool { j < b.count && (0x30...0x39).contains(b[j]) }
        if b[i] == UInt8(ascii: "-") { i += 1 }
        guard chiffre(i) else { return nil }
        if b[i] == 0x30 { i += 1 } else { while chiffre(i) { i += 1 } }
        let entier = i
        if i < b.count, b[i] == UInt8(ascii: ".") {
            i += 1
            guard chiffre(i) else { return nil }
            while chiffre(i) { i += 1 }
        }
        if i < b.count, b[i] == UInt8(ascii: "e") || b[i] == UInt8(ascii: "E") {
            i += 1
            if i < b.count, b[i] == UInt8(ascii: "+") || b[i] == UInt8(ascii: "-") { i += 1 }
            guard chiffre(i) else { return nil }
            while chiffre(i) { i += 1 }
        }
        if i == entier, i - de <= 15 {   // un entier court : exact en `Double`
            var n = 0, j = de
            let moins = b[de] == UInt8(ascii: "-")
            if moins { j += 1 }
            while j < i { n = n * 10 + Int(b[j] - 0x30); j += 1 }
            return .number(moins ? -Double(n) : Double(n))
        }
        guard let v = Double(String(decoding: b[de..<i], as: UTF8.self)), v.isFinite else { return nil }
        return .number(v)
    }

    private mutating func texte() -> String? {
        i += 1
        let de = i
        while i < b.count, b[i] != UInt8(ascii: "\""), b[i] != UInt8(ascii: "\\") {
            guard b[i] >= 0x20 else { return nil }
            i += 1
        }
        guard i < b.count else { return nil }
        if b[i] == UInt8(ascii: "\"") {
            defer { i += 1 }
            return String(validating: b[de..<i], as: UTF8.self)
        }
        var o = [UInt8](b[de..<i])
        while i < b.count {
            let c = b[i]
            if c == UInt8(ascii: "\"") { i += 1; return String(validating: o, as: UTF8.self) }
            guard c >= 0x20 else { return nil }
            guard c == UInt8(ascii: "\\") else { o.append(c); i += 1; continue }
            guard i + 1 < b.count else { return nil }
            i += 2
            switch b[i - 1] {
            case UInt8(ascii: "\""): o.append(0x22)
            case UInt8(ascii: "\\"): o.append(0x5C)
            case UInt8(ascii: "/"): o.append(0x2F)
            case UInt8(ascii: "b"): o.append(0x08)
            case UInt8(ascii: "f"): o.append(0x0C)
            case UInt8(ascii: "n"): o.append(0x0A)
            case UInt8(ascii: "r"): o.append(0x0D)
            case UInt8(ascii: "t"): o.append(0x09)
            case UInt8(ascii: "u"):
                guard var u = hexa() else { return nil }
                if (0xD800..<0xDC00).contains(u) {
                    guard i + 1 < b.count, b[i] == UInt8(ascii: "\\"), b[i + 1] == UInt8(ascii: "u") else { return nil }
                    i += 2
                    guard let bas = hexa(), (0xDC00..<0xE000).contains(bas) else { return nil }
                    u = 0x10000 + (u - 0xD800) << 10 + (bas - 0xDC00)
                }
                guard let s = Unicode.Scalar(u) else { return nil }
                o.append(contentsOf: Array(String(Character(s)).utf8))
            default: return nil
            }
        }
        return nil
    }

    private mutating func hexa() -> UInt32? {
        guard i + 4 <= b.count else { return nil }
        var u: UInt32 = 0
        for c in b[i..<(i + 4)] {
            switch c {
            case 0x30...0x39: u = u << 4 | UInt32(c - 0x30)
            case 0x41...0x46: u = u << 4 | UInt32(c - 0x37)
            case 0x61...0x66: u = u << 4 | UInt32(c - 0x57)
            default: return nil
            }
        }
        i += 4
        return u
    }
}

enum EcrivainJSON {
    static func ecrire(_ j: JSON) -> Data {
        var o: [UInt8] = []
        o.reserveCapacity(4096)
        valeur(j, &o)
        return Data(o)
    }

    private static func valeur(_ j: JSON, _ o: inout [UInt8]) {
        switch j {
        case .null: o.append(contentsOf: "null".utf8)
        case .bool(let b): o.append(contentsOf: (b ? "true" : "false").utf8)
        case .number(let n):
            // Un nombre infini n'existe pas en JSON : il s'écrit null (`JSON.stringify`), sans emporter le reste du fichier.
            if !n.isFinite { o.append(contentsOf: "null".utf8) }
            else if n == n.rounded(), abs(n) < 9e15 { o.append(contentsOf: String(Int64(n)).utf8) }
            else { o.append(contentsOf: n.description.utf8) }
        case .string(let s): texte(s, &o)
        case .array(let a):
            o.append(UInt8(ascii: "["))
            var premier = true
            for x in a { if premier { premier = false } else { o.append(UInt8(ascii: ",")) }; valeur(x, &o) }
            o.append(UInt8(ascii: "]"))
        case .object(let d):
            o.append(UInt8(ascii: "{"))
            var premier = true
            for (k, x) in d {
                if premier { premier = false } else { o.append(UInt8(ascii: ",")) }
                texte(k, &o); o.append(UInt8(ascii: ":")); valeur(x, &o)
            }
            o.append(UInt8(ascii: "}"))
        }
    }

    private static let hex = Array("0123456789abcdef".utf8)
    private static func texte(_ s: String, _ o: inout [UInt8]) {
        o.append(0x22)
        var s = s
        s.withUTF8 { u in
            var de = 0
            for k in u.indices where u[k] < 0x20 || u[k] == 0x22 || u[k] == 0x5C {
                o.append(contentsOf: u[de..<k]); de = k + 1
                o.append(0x5C)
                switch u[k] {
                case 0x22, 0x5C: o.append(u[k])
                case 0x08: o.append(UInt8(ascii: "b"))
                case 0x0C: o.append(UInt8(ascii: "f"))
                case 0x0A: o.append(UInt8(ascii: "n"))
                case 0x0D: o.append(UInt8(ascii: "r"))
                case 0x09: o.append(UInt8(ascii: "t"))
                default: o.append(contentsOf: [UInt8(ascii: "u"), 0x30, 0x30, hex[Int(u[k] >> 4)], hex[Int(u[k] & 15)]])
                }
            }
            o.append(contentsOf: u[de...])
        }
        o.append(0x22)
    }
}
