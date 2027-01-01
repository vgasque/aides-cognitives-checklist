import Foundation
import AidesModele

/// L'EXPORT ET L'IMPORT (lot natif 7, A2007) — les règles de `exportData`, `exportLeger`, `_importParse`,
/// `normalizeImport` et `_importLots` de la PWA, en fonctions pures, comparées à la PWA (`vecteurs-echange.mjs`).
///
/// Le fichier est celui de la PWA, au champ près : `{version: 3, origin, categories, fiches}` (enveloppe v3, contenu au
/// modèle v4), seul ou dans un .zip « avec documents » (`donnees.json` + `documents/<id>.pdf`). Une aide exportée par
/// l'app native s'importe dans la PWA, et l'inverse ; le JSON du .zip est STRICTEMENT le même fichier.
public enum Echange {
    /// `spaceTag` : l'empreinte de l'espace qui exporte (FNV-1a 32 bits, base 36). L'app native n'a pas encore de compte
    /// (lot 8) : son espace est celui de la PWA sans compte, la chaîne vide.
    public static func etiquette(_ espace: String) -> String {
        var h: UInt32 = 0x811C_9DC5
        for u in espace.utf16 { h ^= UInt32(u); h = h &* 0x0100_0193 }
        return "sp" + String(h, radix: 36)
    }
    public static let espaceLocal = ""

    /// `stripJsonFences` : une réponse d'IA enrobée de clôtures Markdown, ou précédée d'un BOM, reste lisible.
    public static func sansClotures(_ texte: String) -> String {
        var s = texte
        if s.hasPrefix("\u{FEFF}") { s.removeFirst() }
        s = s.trimmingCharacters(in: .whitespacesAndNewlines)
        guard s.utf16.count >= 6, s.hasPrefix("```"), s.hasSuffix("```") else { return s }
        var i = s.index(s.startIndex, offsetBy: 3)
        while i < s.endIndex, let a = s[i].unicodeScalars.first, s[i].unicodeScalars.count == 1,
              a.isASCII, a.properties.isAlphabetic || ("0"..."9").contains(a) || a == "-" { i = s.index(after: i) }
        let fin = s.index(s.endIndex, offsetBy: -3)
        guard i <= fin else { return s }
        return String(s[i..<fin]).trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// `catSlug` : le nom d'une catégorie sans casse ni accents — la clé de réconciliation à l'import (v5.10.9, J199).
    public static func slug(_ nom: String) -> String {
        let nfd = nom.decomposedStringWithCanonicalMapping.unicodeScalars.filter { !(0x300...0x36F).contains($0.value) }
        let bas = String(String.UnicodeScalarView(nfd)).lowercased()
        var r = "", tiret = false
        for c in bas.unicodeScalars {
            if ("a"..."z").contains(c) || ("0"..."9").contains(c) { r.unicodeScalars.append(c); tiret = false }
            else if !tiret { r += "-"; tiret = true }
        }
        if r.hasPrefix("-") { r.removeFirst() }
        if r.hasSuffix("-") { r.removeLast() }
        return String(r.prefix(48))
    }

    /// `fileSlug` : le nom d'un fichier d'export (40 caractères, « fiche » à défaut).
    public static func nomDeFichier(_ titre: String) -> String {
        let s = String(slug(titre).prefix(40))
        return s.isEmpty ? "fiche" : s
    }

    /// Le nom d'un PDF : le TITRE du document, comme la PWA (A393), sans ce qu'un nom de fichier refuse.
    public static func nomDuPapier(_ titre: String) -> String {
        let s = String(titre.replacingOccurrences(of: "**", with: "").map { "/\\:".contains($0) ? "-" : $0 })
            .components(separatedBy: CharacterSet.whitespacesAndNewlines.union(.controlCharacters)).filter { !$0.isEmpty }.joined(separator: " ")
        let c = String(s.drop { $0 == "." }.prefix(80)).trimmingCharacters(in: .whitespaces)
        return c.isEmpty ? "aide" : c
    }

    /// `iaJour` : le jour LOCAL, AAAA-MM-JJ (A1105 — jamais la date UTC, qui datait de la veille un export de minuit).
    public static func jour(_ d: Date = .now, calendrier: Calendar = .current) -> String {
        let c = calendrier.gregorien.dateComponents([.year, .month, .day], from: d)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    // MARK: - Export

    /// `exportData`. Les champs purement locaux partent (`dirty`, `ownerId`, `library`, `imgAttente` — A766 : une image
    /// dont le fichier n'est pas sur l'appareil ne voyage pas) ; `updatedAt` reste (le plus récent gagne). Catégories :
    /// celles que les éléments emploient (A392 : un export de protocoles seuls aussi), sauf si on les donne toutes.
    public static func exporter(_ aides: [Aide], protocoles: [Protocole] = [], categories: [Categorie], toutes: Bool = false,
                                origine: String = etiquette(espaceLocal)) -> JSON {
        let employees = Set(aides.map(\.commun.categorie) + protocoles.map(\.commun.categorie))
        let cats = categories.filter { toutes || employees.contains($0.id) }
            .map { JSON.object(["id": .string($0.id), "name": .string($0.nom), "color": .string($0.couleur)]) }
        func net(_ j: JSON) -> JSON {
            guard var o = j.objet else { return j }
            for k in ["dirty", "ownerId", "library", "imgAttente"] { o.removeValue(forKey: k) }
            return .object(o)
        }
        var out: JSON = ["version": 3, "origin": .string(origine), "categories": .array(cats), "fiches": .array(aides.map { net($0.json) })]
        if !protocoles.isEmpty, case .object(var o) = out { o["protocols"] = .array(protocoles.map { net($0.json) }); out = .object(o) }
        return out
    }

    // `exportLeger` : les lignes d'image ou de vidéo du texte rédigé, celles des cases de tableau, les liens vers un PDF.
    private static let mediaAttr = #"(?:\{(?:width=\d{1,3}%|align=(?:left|center|right))(?: (?:width=\d{1,3}%|align=(?:left|center|right)))?\})?"#
    private static let ligneMedia = try! NSRegularExpression(pattern: #"^\s*!\[[^\]]{0,300}\]\((?:img|vid):[A-Za-z0-9_-]{1,64}\)"# + mediaAttr + #"\s*$"#)
    private static let mediaCase = try! NSRegularExpression(pattern: #"!\[[^\]\n]{0,300}\]\((?:img|vid):[A-Za-z0-9_-]{1,64}\)"# + mediaAttr)
    private static let ligneTableau = try! NSRegularExpression(pattern: #"^\s*\|.*\|\s*$"#)
    private static let lienPDF = try! NSRegularExpression(pattern: #"\[([^\]\n]{1,200})\]\(att:[A-Za-z0-9_-]{1,64}(?:#p\d{1,4})?\)"#)
    static func trouve(_ r: NSRegularExpression, _ s: String) -> Bool { r.firstMatch(in: s, range: NSRange(s.startIndex..., in: s)) != nil }
    static func remplace(_ r: NSRegularExpression, _ s: String, _ par: String) -> String {
        r.stringByReplacingMatches(in: s, range: NSRange(s.startIndex..., in: s), withTemplate: par)
    }
    /// Le texte rédigé « sans les fichiers joints » (A751, A755, A757).
    public static func texteLeger(_ body: String) -> String {
        let lignes = body.components(separatedBy: "\n").filter { !trouve(ligneMedia, $0) }
            .map { trouve(ligneTableau, $0) ? remplace(mediaCase, $0, "") : $0 }
        return remplace(lienPDF, lignes.joined(separator: "\n"), "$1")
    }

    /// `exportLeger` (A751) : « Sans les fichiers joints » — images (galerie et bloc) et documents retirés, rien qui
    /// pende à l'import.
    public static func leger(_ export: JSON) -> JSON {
        guard var o = export.objet else { return export }
        func nu(_ x: JSON) -> JSON {
            guard var c = x.objet else { return x }
            c["images"] = []; c["docs"] = []
            if c["videos"]?.tableau != nil { c["videos"] = [] }
            if case .string(let b)? = c["body"] { c["body"] = .string(texteLeger(b)) }
            if let bs = c["blocks"]?.tableau {
                c["blocks"] = .array(bs.map { b in
                    guard var bo = b.objet, let im = bo["image"], !im.estNul, im != false, im != "" else { return b }
                    bo["image"] = .null; bo["imageW"] = .null; bo["imageH"] = .null
                    return .object(bo)
                })
            }
            return .object(c)
        }
        o["fiches"] = .array((export["fiches"].tableau ?? []).map(nu))
        if let p = export["protocols"].tableau { o["protocols"] = .array(p.map(nu)) }
        return .object(o)
    }

    public struct Joints: Sendable, Equatable { public init() {}; public var images = 0, documents = 0, videos = 0; public var total: Int { images + documents + videos } }

    /// Ce que la question « Avec ou sans les fichiers joints ? » compte (A751) : images, documents et vidéos distincts.
    public static func joints(_ aides: [Aide], _ protocoles: [Protocole] = []) -> Joints {
        var j = Joints()
        for a in aides {
            var d = Set(a.commun.images.map(\.donnees).filter { !$0.isEmpty })
            for b in a.blocs { if let im = b.image, !im.isEmpty { d.insert(im) } }
            j.images += d.count
        }
        for p in protocoles { j.images += Set(p.commun.images.map(\.donnees).filter { !$0.isEmpty }).count }
        var docs = Set<String>(), vids = Set<String>()
        for c in aides.map(\.commun) + protocoles.map(\.commun) { for d in c.documents { docs.insert(d.id) } }
        for p in protocoles { for v in p.videos { vids.insert(v.id) } }
        // Celles dont le fichier n'est pas encore reçu comptent : la question se pose, et l'export dira ce qui manque (A1559).
        for c in aides.map(\.commun) + protocoles.map(\.commun) { j.images += c.imagesEnAttente.count }
        j.documents = docs.count; j.videos = vids.count
        return j
    }

    /// « 2 images, 1 document PDF et 1 vidéo ».
    public static func jointsEnMots(_ j: Joints) -> String {
        let parts = [j.images > 0 ? "\(j.images) image" + (j.images > 1 ? "s" : "") : nil,
                     j.documents > 0 ? "\(j.documents) document" + (j.documents > 1 ? "s" : "") + " PDF" : nil,
                     j.videos > 0 ? "\(j.videos) vidéo" + (j.videos > 1 ? "s" : "") : nil].compactMap { $0 }
        guard parts.count > 1 else { return parts.first ?? "" }
        return parts.dropLast().joined(separator: ", ") + " et " + parts.last!
    }

    public static let extensionsVideo = ["video/mp4": "mp4", "video/webm": "webm", "video/quicktime": "mov"]

    /// `vidKind` : la nature d'une vidéo, à ses octets.
    public static func natureVideo(_ d: Data) -> String? {
        let u = [UInt8](d.prefix(12))
        guard u.count >= 12 else { return nil }
        if u[0] == 0x1A && u[1] == 0x45 && u[2] == 0xDF && u[3] == 0xA3 { return "video/webm" }
        guard u[4] == 0x66 && u[5] == 0x74 && u[6] == 0x79 && u[7] == 0x70 else { return nil }
        let br = String(decoding: u[8..<12], as: UTF8.self)
        if br == "qt  " { return "video/quicktime" }
        let mp4 = ["isom", "mp41", "mp42", "avc1", "M4V ", "M4VP", "dash", "mmp4", "MSNV", "3gp4", "3gp5", "3gp6", "3g2a"]
        if mp4.contains(br) || (br.hasPrefix("iso") && ("2"..."9").contains(br.suffix(1))) { return "video/mp4" }
        return nil
    }

    /// `vidRetire` : une vidéo qui n'entre pas laisse une ligne qui le dit.
    public static func sansVideo(_ body: String, _ id: String) -> String {
        let s = id.filter { $0.isLetter && $0.isASCII || $0.isNumber && $0.isASCII || $0 == "_" || $0 == "-" }
        guard let r = try? NSRegularExpression(pattern: #"!\[[^\]\n]{0,300}\]\(vid:"# + s + #"\)"# + mediaAttr) else { return body }
        return remplace(r, body, "*[Vidéo absente du fichier]*")
    }

    /// `attRelink` : les liens du texte rédigé suivent un document ou une vidéo réidentifiés.
    public static func relier(_ body: String, _ chg: [(String, String)]) -> String {
        var b = body
        for (o, n) in chg {
            b = b.replacingOccurrences(of: "](att:" + o + ")", with: "](att:" + n + ")")
                .replacingOccurrences(of: "](att:" + o + "#", with: "](att:" + n + "#")
                .replacingOccurrences(of: "](vid:" + o + ")", with: "](vid:" + n + ")")
        }
        return b
    }

    // MARK: - Import

    public enum Refus: String, Sendable, Error {
        case illisible, structure, vide, melange, suite
        /// `IMP_ERR`, en phrase.
        public var phrase: String {
            switch self {
            case .illisible: "Fichier illisible."
            case .structure: "Ce fichier n’est pas un export de l’application."
            case .vide: "Ce fichier ne contient aucune aide ni aucun protocole : rien à importer."
            case .melange: "Ces fichiers ne viennent pas du même export : importez-les un par un."
            case .suite: "Ce fichier est la suite d’un export en plusieurs fichiers. Choisissez tous ses fichiers d’un même geste."
            }
        }
    }

    /// Un fichier lu, sans rien écrire ni rien demander (`_importParse`).
    public struct Lot: Sendable {
        public var fiches: [JSON]
        public var protocoles: [JSON]
        public var categories: [JSON]
        /// Même espace : les identifiants sont gardés (restauration), donc un doublon est possible.
        public var memeEspace: Bool
        /// Les PDF du .zip, par identifiant de document.
        public var documents: [String: Data]
        /// Les vidéos du .zip (A757), par identifiant.
        public var videos: [String: Data] = [:]
        /// L'export en plusieurs fichiers dont celui-ci fait partie (A1555).
        public var serie: Serie? = nil
    }

    /// `serie` de `donnees.json` (A1555) : un élément trop lourd pour un fichier a des pièces dans les suivants ; `ou` dit
    /// dans lequel est chacune.
    public struct Serie: Sendable, Hashable {
        public var id: String
        public var n: Int
        public var ou: [String: Int]
        /// `impSerie` : relue sans confiance.
        static func lue(_ j: JSON) -> Serie? {
            guard let id = j["id"].chaine, sur(id), let n = j["n"].nombre, n > 1, n < 1000 else { return nil }
            var ou: [String: Int] = [:]
            for (k, v) in (j["ou"].objet ?? [:]).prefix(1000) {
                if sur(k), let i = v.nombre, i >= 1, i <= n { ou[k] = Int(i) }
            }
            return Serie(id: id, n: Int(n), ou: ou)
        }
        private static func sur(_ s: String) -> Bool {
            (1...64).contains(s.utf8.count) && s.utf8.allSatisfy { (48...57).contains($0) || (65...90).contains($0) || (97...122).contains($0) || $0 == 95 || $0 == 45 }
        }
    }

    /// Plusieurs fichiers choisis d'un même geste (`impReunir`) : ceux d'un même export se complètent, dans n'importe quel
    /// ordre. `manque` : les fichiers de cet export qui n'ont pas été choisis et dont une pièce est attendue.
    public static func lire(fichiers: [Data]) -> Result<(lot: Lot, manque: [Int]), Refus> {
        var lots: [Lot] = []
        for d in fichiers {
            switch lire(d) {
            case .failure(let e): return .failure(e)
            case .success(let l): lots.append(l)
            }
        }
        guard var tout = lots.first else { return .failure(.vide) }
        if lots.count > 1 {
            guard let s = tout.serie, lots.allSatisfy({ $0.serie?.id == s.id }) else { return .failure(.melange) }
            for l in lots.dropFirst() {
                let cats = Set(tout.categories.compactMap { $0["id"].chaine })
                // Deux fois le même fichier (« export (1).zip ») ne fait pas deux éléments.
                tout.fiches += l.fiches.filter { !tout.fiches.contains($0) }
                tout.protocoles += l.protocoles.filter { !tout.protocoles.contains($0) }
                tout.categories += l.categories.filter { !cats.contains($0["id"].chaine ?? "") }
                tout.documents.merge(l.documents) { a, _ in a }
                tout.videos.merge(l.videos) { a, _ in a }
                tout.serie?.ou.merge(l.serie?.ou ?? [:]) { a, _ in a }
            }
        }
        if tout.fiches.isEmpty && tout.protocoles.isEmpty { return .failure(.suite) }
        let manque = Set((tout.serie?.ou ?? [:]).filter { tout.documents[$0.key] == nil && tout.videos[$0.key] == nil }.values)
        return .success((tout, manque.sorted()))
    }
    /// `impManqueOk` : « Il manque les fichiers 2 et 3 sur 4 de cet export. »
    public static func manqueEnMots(_ m: [Int], sur n: Int) -> String {
        let l = m.map(String.init), noms = l.count > 1 ? l.dropLast().joined(separator: ", ") + " et " + l.last! : l.first ?? ""
        return "Il manque " + (m.count == 1 ? "le fichier " : "les fichiers ") + noms + " sur \(n) de cet export. Choisissez tous ses fichiers d’un même geste."
    }
    /// Un fichier à importer, sans le charger en mémoire : 2 Go au plus (`IMP_FIC_MAX`).
    public static func ouvrir(_ url: URL) -> Data? {
        guard let t = (try? FileManager.default.attributesOfItem(atPath: url.path))?[.size] as? Int, t <= 2 << 30 else { return nil }
        return try? Data(contentsOf: url, options: .mappedIfSafe)
    }

    /// `normalizeImport` : `aids` lu comme `fiches` ; une entrée vide ou qui n'est pas un objet écartée (A709) ; une
    /// « fiche » de type référence va aux protocoles.
    public static func normaliser(_ j: JSON) -> JSON {
        guard var o = j.objet else { return ["fiches": [], "categories": []] }
        if o["fiches"]?.tableau == nil, let a = o["aids"]?.tableau { o["fiches"] = .array(a) }
        o.removeValue(forKey: "aids")
        func plein(_ x: JSON) -> Bool { (x.objet?.isEmpty == false) }
        if let p = o["protocols"]?.tableau { o["protocols"] = .array(p.filter(plein)) }
        guard let f = o["fiches"]?.tableau else { return .object(o) }
        let pleines = f.filter(plein)
        let refs = pleines.filter { $0["kind"].chaine == "reference" }
        o["fiches"] = .array(pleines.filter { $0["kind"].chaine != "reference" })
        if !refs.isEmpty { o["protocols"] = .array((o["protocols"]?.tableau ?? []) + refs) }
        return .object(o)
    }

    /// `_importParse` : .zip reconnu à sa signature (un niveau d'archive emboîtée, A562), JSON objet ou tableau.
    /// `ia` (A660) : venu de « Créer › avec une IA » — un élément sans état devient brouillon.
    public static func lire(_ donnees: Data, ia: Bool = false, espace: String = espaceLocal) -> Result<Lot, Refus> {
        var json: Data
        var documents: [String: Data] = [:], videos: [String: Data] = [:]
        if Zip.estZip(donnees) {
            guard var es = try? Zip.lire(donnees) else { return .failure(.illisible) }
            if !es.contains(where: { $0.nom.range(of: #"\.(json|md|html?)$"#, options: [.regularExpression, .caseInsensitive]) != nil }) {
                var b = Zip.maxTotal, dedans: [Zip.Entree] = []
                for x in es where x.nom.lowercased().hasSuffix(".zip") && Zip.estZip(x.donnees) {
                    guard let i = try? Zip.lire(x.donnees, budget: &b) else { return .failure(.illisible) }
                    dedans += i
                }
                if !dedans.isEmpty { es = dedans }
            }
            guard let j = es.first(where: { $0.nom == "donnees.json" || $0.nom.hasSuffix("/donnees.json") })
                    ?? es.first(where: { $0.nom.lowercased().hasSuffix(".json") }) else {
                // Un export Notion (.md, .html) : son import vient avec l'éditeur de protocole (lot 6).
                return .failure(es.contains(where: { $0.nom.range(of: #"\.(md|html?)$"#, options: [.regularExpression, .caseInsensitive]) != nil })
                                ? .vide : .illisible)
            }
            json = j.donnees
            for x in es {
                guard x.nom.hasPrefix("documents/"), x.nom.hasSuffix(".pdf") else { continue }
                let id = String(x.nom.dropFirst("documents/".count).dropLast(4))
                if GardeFous.idSur(id), id.utf16.count <= 64 { documents[id] = x.donnees }
            }
            for x in es where x.nom.hasPrefix("videos/") {
                let f = x.nom.dropFirst("videos/".count)
                guard let point = f.lastIndex(of: "."), ["mp4", "webm", "mov"].contains(String(f[f.index(after: point)...])) else { continue }
                let id = String(f[..<point])
                if GardeFous.idSur(id), id.utf16.count <= 64 { videos[id] = x.donnees }
            }
        } else {
            json = donnees
        }
        // Un fichier de l'app se lit tel quel : chercher d'abord des clôtures dans son texte coûtait 3 s à 110 Mo (A2101).
        guard let brut = JSON.lireNet(json) ?? JSON.lire(Data(sansClotures(String(decoding: json, as: UTF8.self)).utf8)) else { return .failure(.illisible) }
        let imp = normaliser(brut.tableau != nil ? ["fiches": brut, "categories": []] : brut)
        if imp["fiches"].tableau == nil && imp["protocols"].tableau == nil { return .failure(.structure) }
        var fiches = imp["fiches"].tableau ?? [], protos = imp["protocols"].tableau ?? []
        if ia {
            func brouillon(_ x: JSON) -> JSON {
                guard var o = x.objet, o["status"]?.chaine == nil else { return x }
                o["status"] = "draft"; return .object(o)
            }
            fiches = fiches.map(brouillon); protos = protos.map(brouillon)
        }
        let serie = Serie.lue(brut["serie"])
        if fiches.isEmpty && protos.isEmpty && serie == nil { return .failure(.vide) }
        return .success(Lot(fiches: fiches, protocoles: protos, categories: imp["categories"].tableau ?? [],
                            memeEspace: imp["origin"].chaine == etiquette(espace), documents: documents, videos: videos, serie: serie))
    }
}

/// Un export décidé, pas encore écrit : il ne tient que les noms des fichiers joints, jamais leurs octets.
public struct ExportPret: Sendable {
    var json: JSON
    var documents: [String: URL] = [:]
    var videos: [String: (url: URL, mime: String)] = [:]
    public internal(set) var nom: String
    public internal(set) var manquants = 0

    /// Un .json, ou un .zip quand des PDF ou des vidéos sont là (`documents/<id>.pdf`, `videos/<id>.<ext>`).
    public var zip: Bool { !documents.isEmpty || !videos.isEmpty }

    /// Le fichier, dans un dossier à lui (à effacer ensuite). Hors du fil principal, une pièce à la fois : tout tenir en
    /// mémoire pesait deux fois l'export et figeait l'écran (A2101).
    public func ecrire(dans tmp: URL = FileManager.default.temporaryDirectory) throws -> URL {
        let fm = FileManager.default, d = tmp.appendingPathComponent("export-" + UUID().uuidString, isDirectory: true)
        try fm.createDirectory(at: d, withIntermediateDirectories: true)
        let u = d.appendingPathComponent(nom)
        do {
            guard zip else { try json.ecrire(trie: true).write(to: u); return u }
            try Data().write(to: u)
            let f = try FileHandle(forWritingTo: u)
            defer { try? f.close() }
            func lu(_ url: URL) -> () throws -> Data { { try Data(contentsOf: url, options: .mappedIfSafe) } }
            var e: [(nom: String, donnees: () throws -> Data)] = [("donnees.json", { json.ecrire(trie: true) })]
            for id in documents.keys.sorted() { e.append(("documents/" + id + ".pdf", lu(documents[id]!))) }
            for id in videos.keys.sorted() {
                if let v = videos[id], let ext = Echange.extensionsVideo[v.mime] { e.append(("videos/" + id + "." + ext, lu(v.url))) }
            }
            try Zip.ecrire(e) { try f.write(contentsOf: $0) }
            return u
        } catch {
            try? fm.removeItem(at: d)
            throw error
        }
    }

    /// L'export écrit : son dossier s'en va.
    public static func effacer(_ u: URL) { try? FileManager.default.removeItem(at: u.deletingLastPathComponent()) }
}
