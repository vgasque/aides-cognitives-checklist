import Foundation

/// Les garde-fous d'entrée, portés de la PWA à l'identique (mêmes bornes, même grammaire).
///
/// L'app native lit et écrit EXACTEMENT le format v4 de la PWA : les deux clients partagent
/// la même base Supabase et les mêmes fichiers d'export. Un garde-fou plus laxiste ici
/// rouvrirait une porte que la PWA a fermée ; plus strict, il effacerait des données qu'elle
/// accepte. D'où des tests qui figent chaque borne.
public enum GardeFous {
    /// `SAFE_ID` : 1 à 64 caractères parmi `[A-Za-z0-9_-]`.
    public static func idSur(_ s: String) -> Bool {
        guard !s.isEmpty, s.utf8.count <= 64 else { return false }
        return s.utf8.allSatisfy { c in
            (c >= 0x30 && c <= 0x39) || (c >= 0x41 && c <= 0x5A) || (c >= 0x61 && c <= 0x7A) || c == 0x5F || c == 0x2D
        }
    }

    /// Clés interdites comme clés d'objet (pollution de prototype côté web, A664). L'app native
    /// n'a pas de prototype, mais elle n'écrit jamais une donnée que la PWA refuserait de lire.
    static let clesInterdites: Set<String> = [
        "__proto__", "constructor", "prototype", "toString", "valueOf", "hasOwnProperty",
        "isPrototypeOf", "propertyIsEnumerable", "toLocaleString", "__defineGetter__",
        "__defineSetter__", "__lookupGetter__", "__lookupSetter__",
    ]
    public static func cleInterdite(_ s: String) -> Bool { clesInterdites.contains(s) }

    /// `safeId` : l'identifiant s'il est sûr, sinon un neuf.
    public static func id(_ v: JSON, prefixe: String = "f") -> String {
        if let s = v.chaine, idSur(s), !cleInterdite(s) { return s }
        return Identifiant.nouveau(prefixe)
    }

    /// `safeCatRef` / `safeMetaId` : une RÉFÉRENCE n'est jamais régénérée — invalide, elle disparaît.
    public static func reference(_ v: JSON) -> String? {
        if let s = v.chaine, idSur(s), !cleInterdite(s) { return s }
        return nil
    }

    /// `sstr` : coerce en chaîne, coupe à `max` unités UTF-16 (comme `String.prototype.slice`),
    /// sans jamais couper une paire de substitution en deux.
    public static func texte(_ v: JSON, max: Int = 5000) -> String {
        texte(v.texteJS, max: max)
    }

    public static func texte(_ s: String, max: Int) -> String {
        if s.utf16.count <= max { return s }
        var n = 0
        var fin = s.startIndex
        for i in s.indices {
            let l = s[i].utf16.count
            if n + l > max { break }
            n += l
            fin = s.index(after: i)
        }
        return String(s[..<fin])
    }

    /// `sarr` : un tableau de chaînes, borné.
    public static func textes(_ v: JSON, max: Int = 1000, maxCar: Int = 4000) -> [String] {
        (v.tableau ?? []).prefix(max).map { texte($0, max: maxCar) }
    }

    /// `safeColor` : #rgb, #rgba, #rrggbb ou #rrggbbaa ; sinon l'ardoise par défaut.
    public static let couleurParDefaut = "#45556b"
    public static func couleur(_ v: JSON) -> String {
        guard let s = v.chaine, s.hasPrefix("#") else { return couleurParDefaut }
        let h = s.dropFirst()
        guard [3, 4, 6, 8].contains(h.count), h.allSatisfy(\.isHexDigit) else { return couleurParDefaut }
        return s
    }

    /// 0 pour un octet admis dans une data-URL en base64 (blancs compris), 1 sinon.
    private static let base64OuBlanc: [UInt8] = (0..<256).map { c in
        (0x30...0x39).contains(c) || (0x41...0x5A).contains(c) || (0x61...0x7A).contains(c) || [0x2B, 0x2F, 0x3D, 0x20].contains(c) || (0x09...0x0D).contains(c) ? 0 : 1
    }

    /// `safeImg` : une data-URL d'image (png, jpeg, gif, webp) en base64, 6 000 000 caractères au plus.
    public static func image(_ v: JSON) -> String? {
        guard let d = v.chaine else { return nil }
        let entetes = ["png", "jpg", "jpeg", "gif", "webp"].map { "data:image/\($0);base64," }
        let bas = d.prefix(32).lowercased()
        guard let e = entetes.first(where: { bas.hasPrefix($0) }) else { return nil }
        guard d.utf8.count - e.utf8.count <= 6_000_000 else { return nil }
        // Toutes les images du compte passent ici à l'ouverture : une table, lue sur place (A2094).
        let lire: (UnsafeBufferPointer<UInt8>) -> Bool = { u in
            base64OuBlanc.withUnsafeBufferPointer { t in
                var non: UInt8 = 0
                for i in e.utf8.count..<u.count { non |= t[Int(u[i])] }
                return non == 0
            }
        }
        let ok = d.utf8.withContiguousStorageIfAvailable(lire) ?? Array(d.utf8).withUnsafeBufferPointer(lire)
        return ok ? d : nil
    }

    /// `safeFileName` : borné à 150, sans séparateur de chemin ni caractère de contrôle.
    public static func nomDeFichier(_ v: JSON) -> String {
        let s = texte(v, max: 150)
        let filtre = s.unicodeScalars.filter { u in
            !(u == "/" || u == "\\" || u.value <= 0x1F || u.value == 0x7F)
        }
        return String(String.UnicodeScalarView(filtre)).trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// `Math.max(0, Math.min(hi, Math.round(Number(v)) || 0))`.
    public static func entier(_ v: JSON, min lo: Int = 0, max hi: Int) -> Int {
        guard let n = v.nombreJS else { return Swift.max(lo, Swift.min(hi, 0)) }
        let r = arrondiJS(n)
        return Swift.max(lo, Swift.min(hi, r))
    }

    /// `Math.round` de JavaScript (demi vers +∞), borné à l'entier 64 bits.
    /// Un nombre reçu devenu `Int` sans jamais arrêter l'app : `Int(1e300)` ou `Int(.nan)` est un arrêt net (relecture).
    /// Tronqué vers zéro comme `Int(_:)`, borné à ±`borne`, 0 si non fini. Toute conversion d'un nombre lu passe par ici.
    public static func entierSur(_ v: Double, borne: Double = 1e15) -> Int {
        guard v.isFinite else { return 0 }
        return Int(Swift.max(-borne, Swift.min(borne, v.rounded(.towardZero))))
    }

    public static func arrondiJS(_ n: Double) -> Int {
        guard n.isFinite else { return 0 }
        let r = (n + 0.5).rounded(.down)
        if r > Double(Int.max / 2) { return Int.max / 2 }
        if r < Double(Int.min / 2) { return Int.min / 2 }
        return Int(r)
    }

    private static let moisISO = RegexFixe(/\d{4}-(0[1-9]|1[0-2])/)

    /// `parseValidation` : « AAAA-MM » à partir de ce qu'on a tapé (« 02/2026 », « 202602 », « février 2026 »…).
    public static func dateDeValidation(_ v: JSON) -> String {
        let s = v.texteJS.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.isEmpty { return "" }
        func fmt(_ y: Int, _ m: Int) -> String { String(format: "%04d-%02d", y, m) }
        if s.wholeMatch(of: moisISO.r) != nil { return s }
        if s.wholeMatch(of: /\d{6}/) != nil {
            let c = Array(s)
            let y1 = Int(String(c[0..<4]))!, m1 = Int(String(c[4..<6]))!
            let y2 = Int(String(c[2..<6]))!, m2 = Int(String(c[0..<2]))!
            if (1900...2999).contains(y1), (1...12).contains(m1) { return fmt(y1, m1) }
            if (1900...2999).contains(y2), (1...12).contains(m2) { return fmt(y2, m2) }
            return ""
        }
        var mo = moisDuNom(s)
        var y = 0
        if let m = s.firstMatch(of: /(?:19|20|21)\d{2}/) { y = Int(m.output)! }
        if mo == 0 {
            for m in s.matches(of: /\d{1,4}/) where m.output.count <= 2 {
                let v = Int(m.output)!
                if (1...12).contains(v) { mo = v; break }
            }
        }
        if y == 0 {
            let deux = s.matches(of: /\d{1,2}/).map { Int($0.output)! }
            var c = deux.first(where: { $0 > 12 })
            if c == nil, mo != 0 { c = deux.first(where: { $0 != mo }) }
            if let c { y = 2000 + c }
        }
        return (1...12).contains(mo) && (1900...2999).contains(y) ? fmt(y, mo) : ""
    }

    /// `FR_MONTHS` de la PWA, dans le même ordre (le premier mois qui correspond gagne).
    static let moisFrancais: [[String]] = [
        ["janvier", "janv", "jan"], ["février", "fevrier", "févr", "fevr", "fév", "fev"], ["mars", "mar"],
        ["avril", "avr"], ["mai"], ["juin"], ["juillet", "juil", "jul"], ["août", "aout", "aoû", "aou"],
        ["septembre", "sept", "sep"], ["octobre", "octo", "oct"], ["novembre", "nove", "nov"],
        ["décembre", "decembre", "déc", "dec"],
    ]

    static func moisDuNom(_ s: String) -> Int {
        let t = s.lowercased()
        for (i, formes) in moisFrancais.enumerated() where formes.contains(where: { t.contains($0) }) {
            return i + 1
        }
        return 0
    }
}

/// Les identifiants, au format de la PWA : préfixe + horodatage base 36 + 8 caractères aléatoires.
public enum Identifiant {
    public static func nouveau(_ prefixe: String = "f") -> String {
        let t = String(UInt64(Date().timeIntervalSince1970 * 1000), radix: 36)
        var g = SystemRandomNumberGenerator()
        let a = String(UInt32.random(in: .min ... .max, using: &g), radix: 36)
        let b = String(UInt32.random(in: .min ... .max, using: &g), radix: 36)
        let r = (a + b + "00000000").prefix(8)
        return prefixe + t + r
    }
}
