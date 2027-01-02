import Foundation

/// Une valeur JSON quelconque.
///
/// Toute donnée qui ENTRE (fichier, import, synchro) est d'abord lue comme `JSON`, puis
/// assainie par `Migration` en types Swift. Jamais l'inverse : un `Decodable` strict
/// refuserait un fichier entier pour un champ douteux, quand la règle de l'app est de
/// garder ce qui est sûr et d'écarter le reste (AGENTS.md, règle 5).
public enum JSON: Sendable, Hashable {
    case null
    case bool(Bool)
    case number(Double)
    case string(String)
    case array([JSON])
    case object([String: JSON])
}

public extension JSON {
    subscript(_ cle: String) -> JSON {
        if case .object(let o) = self { return o[cle] ?? .null }
        return .null
    }

    var objet: [String: JSON]? { if case .object(let o) = self { return o }; return nil }
    var tableau: [JSON]? { if case .array(let a) = self { return a }; return nil }
    var chaine: String? { if case .string(let s) = self { return s }; return nil }
    var nombre: Double? { if case .number(let n) = self { return n }; return nil }
    var booleen: Bool? { if case .bool(let b) = self { return b }; return nil }
    var estNul: Bool { if case .null = self { return true }; return false }

    /// Lecture « à la JavaScript » d'un nombre : `Number(x)`. Une chaîne numérique compte,
    /// un booléen vaut 0 ou 1, le reste n'est pas un nombre (NaN → nil).
    var nombreJS: Double? {
        switch self {
        case .number(let n): return n.isFinite ? n : nil
        case .string(let s):
            let t = s.trimmingCharacters(in: .whitespacesAndNewlines)
            if t.isEmpty { return 0 }
            return Double(t).flatMap { $0.isFinite ? $0 : nil }
        case .bool(let b): return b ? 1 : 0
        case .null: return 0
        default: return nil
        }
    }

    /// Lecture « à la JavaScript » d'une chaîne : `String(x)`, `null`/absent → "".
    var texteJS: String {
        switch self {
        case .null: return ""
        case .string(let s): return s
        case .bool(let b): return b ? "true" : "false"
        case .number(let n):
            if n == n.rounded(), abs(n) < 1e15 { return String(Int64(n)) }
            return String(n)
        case .array(let a): return a.map { $0.estNul ? "" : $0.texteJS }.joined(separator: ",")
        case .object: return "[object Object]"
        }
    }
}

// MARK: - Codable

extension JSON: Codable {
    public init(from decoder: Decoder) throws {
        let c = try decoder.singleValueContainer()
        if c.decodeNil() { self = .null }
        else if let b = try? c.decode(Bool.self) { self = .bool(b) }
        else if let n = try? c.decode(Double.self) { self = .number(n) }
        else if let s = try? c.decode(String.self) { self = .string(s) }
        else if let a = try? c.decode([JSON].self) { self = .array(a) }
        else { self = .object(try c.decode([String: JSON].self)) }
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.singleValueContainer()
        switch self {
        case .null: try c.encodeNil()
        case .bool(let b): try c.encode(b)
        case .number(let n):
            if n == n.rounded(), abs(n) < 9e15 { try c.encode(Int64(n)) } else { try c.encode(n) }
        case .string(let s): try c.encode(s)
        case .array(let a): try c.encode(a)
        case .object(let o): try c.encode(o)
        }
    }
}

public extension JSON {
    /// Lit des octets JSON. Une donnée illisible n'est pas une erreur fatale : elle devient `.null`
    /// et l'appelant décide (un import le dit, un chargement l'ignore).
    static func lire(_ donnees: Data) -> JSON? {
        LecteurJSON.lire(donnees) ?? (LecteurJSON.tropProfond(donnees) ? nil : try? JSONDecoder().decode(JSON.self, from: donnees))
    }

    /// Les octets d'un JSON bien formé, sans rien réparer ; nil au moindre doute.
    static func lireNet(_ donnees: Data) -> JSON? { LecteurJSON.lire(donnees) }

    func ecrire(trie: Bool = false) -> Data {
        guard trie else { return EcrivainJSON.ecrire(self) }
        let e = JSONEncoder()
        e.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        return (try? e.encode(self)) ?? Data("null".utf8)
    }

    /// Taille sérialisée en caractères (pour borner les champs inconnus, A695).
    var tailleSerialisee: Int { String(decoding: ecrire(), as: UTF8.self).count }
}

extension JSON: ExpressibleByStringLiteral, ExpressibleByIntegerLiteral, ExpressibleByBooleanLiteral,
                ExpressibleByArrayLiteral, ExpressibleByDictionaryLiteral, ExpressibleByNilLiteral,
                ExpressibleByFloatLiteral {
    public init(stringLiteral v: String) { self = .string(v) }
    public init(integerLiteral v: Int) { self = .number(Double(v)) }
    public init(floatLiteral v: Double) { self = .number(v) }
    public init(booleanLiteral v: Bool) { self = .bool(v) }
    public init(arrayLiteral e: JSON...) { self = .array(e) }
    public init(dictionaryLiteral e: (String, JSON)...) { self = .object(Dictionary(e, uniquingKeysWith: { $1 })) }
    public init(nilLiteral: ()) { self = .null }
}
