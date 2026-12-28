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

    /// `iaJour` : le jour LOCAL, AAAA-MM-JJ (A1105 — jamais la date UTC, qui datait de la veille un export de minuit).
    public static func jour(_ d: Date = .now, calendrier: Calendar = .current) -> String {
        let c = calendrier.dateComponents([.year, .month, .day], from: d)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    // MARK: - Export

    /// `exportData` (sans protocoles : l'app native ne les a pas encore). Les champs purement locaux partent
    /// (`dirty`, `ownerId`, `library`, `imgAttente` — A766 : une image dont le fichier n'est pas sur l'appareil ne voyage
    /// pas) ; `updatedAt` reste (le plus récent gagne). Catégories : celles que les aides emploient, sauf si on les donne.
    public static func exporter(_ aides: [Aide], categories: [Categorie], toutes: Bool = false,
                                origine: String = etiquette(espaceLocal)) -> JSON {
        let employees = Set(aides.map(\.commun.categorie))
        let cats = categories.filter { toutes || employees.contains($0.id) }
            .map { JSON.object(["id": .string($0.id), "name": .string($0.nom), "color": .string($0.couleur)]) }
        let fiches = aides.map { a -> JSON in
            guard var o = a.json.objet else { return a.json }
            for k in ["dirty", "ownerId", "library", "imgAttente"] { o.removeValue(forKey: k) }
            return .object(o)
        }
        return ["version": 3, "origin": .string(origine), "categories": .array(cats), "fiches": .array(fiches)]
    }

    /// `exportLeger` (A751) : « Sans les fichiers joints » — images (galerie et bloc) et documents retirés, rien qui
    /// pende à l'import.
    public static func leger(_ export: JSON) -> JSON {
        guard var o = export.objet else { return export }
        func nu(_ x: JSON) -> JSON {
            guard var c = x.objet else { return x }
            c["images"] = []; c["docs"] = []
            if c["videos"]?.tableau != nil { c["videos"] = [] }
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

    /// Ce que la question « Avec ou sans les fichiers joints ? » compte (A751) : images distinctes, documents distincts.
    public static func joints(_ aides: [Aide]) -> (images: Int, documents: Int) {
        let images = aides.reduce(0) { n, a in
            var d = Set(a.commun.images.map(\.donnees).filter { !$0.isEmpty })
            for b in a.blocs { if let im = b.image, !im.isEmpty { d.insert(im) } }
            return n + d.count
        }
        var vus = Set<String>()
        for a in aides { for doc in a.commun.documents { vus.insert(doc.id) } }
        return (images, vus.count)
    }

    /// « 2 images et 1 document PDF ».
    public static func jointsEnMots(_ j: (images: Int, documents: Int)) -> String {
        let parts = [j.images > 0 ? "\(j.images) image" + (j.images > 1 ? "s" : "") : nil,
                     j.documents > 0 ? "\(j.documents) document" + (j.documents > 1 ? "s" : "") + " PDF" : nil].compactMap { $0 }
        return parts.joined(separator: " et ")
    }

    /// L'octet du fichier : un .json, ou le .zip quand des PDF sont là (`documents/<id>.pdf`).
    public static func fichier(_ export: JSON, documents: [String: Data] = [:]) -> (donnees: Data, zip: Bool) {
        let json = export.ecrire(trie: true)
        guard !documents.isEmpty else { return (json, false) }
        var e = [Zip.Entree(nom: "donnees.json", donnees: json)]
        for id in documents.keys.sorted() { if let d = documents[id] { e.append(Zip.Entree(nom: "documents/" + id + ".pdf", donnees: d)) } }
        return (Zip.construire(e), true)
    }

    // MARK: - Import

    public enum Refus: String, Sendable, Error {
        case illisible, structure, vide
        /// `IMP_ERR`, en phrase.
        public var phrase: String {
            switch self {
            case .illisible: "Fichier illisible."
            case .structure: "Ce fichier n’est pas un export de l’application."
            case .vide: "Ce fichier ne contient aucune aide ni aucun protocole : rien à importer."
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
        var texte: String
        var documents: [String: Data] = [:]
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
                // Un export Notion (.md, .html) : des protocoles, que l'app native n'a pas encore (lots 5 et 6).
                return .failure(es.contains(where: { $0.nom.range(of: #"\.(md|html?)$"#, options: [.regularExpression, .caseInsensitive]) != nil })
                                ? .vide : .illisible)
            }
            texte = String(decoding: j.donnees, as: UTF8.self)
            for x in es {
                guard x.nom.hasPrefix("documents/"), x.nom.hasSuffix(".pdf") else { continue }
                let id = String(x.nom.dropFirst("documents/".count).dropLast(4))
                if GardeFous.idSur(id), id.utf16.count <= 64 { documents[id] = x.donnees }
            }
        } else {
            texte = String(decoding: donnees, as: UTF8.self)
        }
        guard let brut = JSON.lire(Data(sansClotures(texte).utf8)) else { return .failure(.illisible) }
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
        if fiches.isEmpty && protos.isEmpty { return .failure(.vide) }
        return .success(Lot(fiches: fiches, protocoles: protos, categories: imp["categories"].tableau ?? [],
                            memeEspace: imp["origin"].chaine == etiquette(espace), documents: documents))
    }
}
