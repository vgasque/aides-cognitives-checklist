import Foundation
import AidesModele

/// Les images à côté du JSON (A2094). En base64 dans `protocoles.json`, elles étaient TOUTES réécrites à chaque
/// enregistrement : 274 images reçues, 13 Go écrits pour 70 Mo, 37 s de fil principal. Ici chaque image a son fichier,
/// écrit une fois ; le JSON ne porte que son nom, dans la liste des images en attente (`imgAttente`). Le modèle en mémoire ne change pas.
///
/// Rien ne se perd : l'image s'écrit AVANT le JSON qui la nomme ; si elle ne peut pas s'écrire, elle reste dans le JSON,
/// comme avant ; un fichier d'une version antérieure se lit tel quel et se convertit à son prochain enregistrement.
@MainActor final class MagasinImages {
    /// Ceux qui portent des images. Tous se lisent au chargement : `ranger` sait alors ce qui est nommé.
    static let fichiers: Set<String> = ["aides.json", "protocoles.json", "versions.json", "brouillons.json", "ateliers.json"]
    nonisolated static let dossierImages = "images"
    /// En dessous, un fichier à part coûterait plus que la place qu'il prend.
    static let seuil = 4096

    private struct Cle: Hashable { let n: Int, fin: [UInt8] }
    private struct Rangee { let texte: String, nom: String, mime: String, fp: String, poids: Int }
    private let dossier: URL, disque: Disque
    /// Ce qui est sur le disque. Comparer deux fois la même chaîne ne lit pas ses octets (même mémoire) : aucune empreinte.
    private var noms: [Cle: [Rangee]] = [:]
    private var lues: [String: String] = [:]
    /// Ce que le dossier contient, relu UNE fois par enregistrement (A2157) : demandé fichier par fichier, 1 660 images à chaque
    /// lot reçu, c'était le plus gros des blocages de la synchro. Un fichier disparu se réécrit toujours.
    private var presents: Set<String>?

    init(dossier: URL, disque: Disque) {
        self.dossier = dossier.appendingPathComponent(Self.dossierImages, isDirectory: true)
        self.disque = disque
    }

    private func fichier(_ nom: String) -> URL { dossier.appendingPathComponent(nom) }
    private func cle(_ s: String) -> Cle { Cle(n: s.utf8.count, fin: Array(s.utf8.suffix(48))) }
    private func retenir(_ r: Rangee) { noms[cle(r.texte), default: []].append(r); lues[r.nom] = r.texte }

    /// Le fichier d'une image et ce qu'il faut en dire, écrit s'il ne l'est pas ; nil si le disque refuse.
    private func ecrire(_ s: String) -> Rangee? {
        let c = cle(s)
        let connu = noms[c]?.first { $0.texte == s }
        if let connu, presents?.contains(connu.nom) ?? disque.existe(fichier(connu.nom)) { return connu }
        guard let mime = Synchro.typeImage(s) else { return nil }
        let r = connu ?? Rangee(texte: s, nom: UUID().uuidString.lowercased() + ".txt", mime: mime, fp: Synchro.empreinteImage(s), poids: Images.poids(s))
        guard disque.disponible, (try? disque.ecrire(Data(s.utf8), fichier(r.nom))) != nil else { return nil }
        if connu == nil { retenir(r) }
        presents?.insert(r.nom)
        return r
    }

    /// Chaque élément (aide ou protocole, où qu'il soit dans le fichier) : ses images passent en ATTENTE, avec leur fichier
    /// local en plus. Une version antérieure de l'app, réinstallée par-dessus, lit donc des images à redemander au serveur
    /// — jamais un protocole sans images, qu'elle renverrait vidé (mesuré : 38 images perdues au serveur).
    func sortir(_ j: JSON) -> JSON {
        presents = disque.nomsDans(dossier)
        return sortirUn(j)
    }
    private func sortirUn(_ j: JSON) -> JSON {
        switch j {
        case .array(let a): return .array(a.map(sortirUn))
        case .object(var o):
            guard let ims = o["images"]?.tableau else { return .object(o.mapValues(sortirUn)) }
            var restent: [JSON] = [], sortent: [JSON] = [], refs: [String: String] = [:]
            for (i, im) in ims.enumerated() {
                guard var x = im.objet, let s = x["data"]?.chaine, s.utf8.count > Self.seuil, let id = x["id"]?.chaine, let r = ecrire(s)
                else { restent.append(im); continue }
                x["data"] = nil
                x["mime"] = .string(r.mime); x["fp"] = .string(r.fp); x["size"] = .number(Double(r.poids))
                x["fichier"] = .string(r.nom); x["n"] = .number(Double(s.utf8.count)); x["rang"] = .number(Double(i))
                sortent.append(.object(x)); refs[r.nom] = id
            }
            guard !sortent.isEmpty else { return j }
            o["images"] = .array(restent)
            o["imgAttente"] = .array((o["imgAttente"]?.tableau ?? []) + sortent)
            if let bs = o["blocks"]?.tableau {
                o["blocks"] = .array(bs.map { b in
                    guard var x = b.objet, let s = x["image"]?.chaine, let r = noms[cle(s)]?.first(where: { $0.texte == s }), let id = refs[r.nom]
                    else { return b }
                    x["image"] = .null; x["imageRef"] = .string(id); return .object(x)
                })
            }
            return .object(o)
        default: return j
        }
    }

    /// L'image est là mais ne se lit pas maintenant : le JSON entier attend, comme s'il était lui-même fermé (`bloques`).
    struct Fermee: Error {}

    /// Un nom à nous, et rien d'autre : jamais un chemin.
    private static func nom(_ j: JSON) -> String? {
        guard let s = j.chaine, s.hasSuffix(".txt"), UUID(uuidString: String(s.dropLast(4))) != nil else { return nil }
        return s
    }

    private func lire(_ nom: String, _ j: JSON) throws -> String? {
        if let s = lues[nom] { return s }
        guard disque.existe(fichier(nom)) else { return nil }
        guard let d = try? disque.lire(fichier(nom)) else { throw Fermee() }
        guard Double(d.count) == j["n"].nombre, let s = String(data: d, encoding: .utf8) else { return nil }   // tronquée : comme absente
        retenir(Rangee(texte: s, nom: nom, mime: j["mime"].chaine ?? "image/webp", fp: j["fp"].chaine ?? "",
                        poids: j["size"].nombre.map { GardeFous.entierSur($0) } ?? 0))
        return s
    }

    /// L'inverse de `sortir`. Une image dont le fichier manque reste en attente : le serveur la rendra, et l'app le dit.
    func rentrer(_ j: JSON) throws -> JSON {
        try rentrer(j) { m in try Self.nom(m["fichier"]).flatMap { try self.lire($0, m) } }
    }

    private func rentrer(_ j: JSON, _ texte: (JSON) throws -> String?) throws -> JSON {
        switch j {
        case .array(let a): return .array(try a.map { try rentrer($0, texte) })
        case .object(var o):
            guard o["images"]?.tableau != nil, let att = o["imgAttente"]?.tableau else { return .object(try o.mapValues { try rentrer($0, texte) }) }
            var ims = o["images"]?.tableau ?? [], restent: [JSON] = [], donnees: [String: String] = [:]
            for m in att {   // écrites dans l'ordre des rangs : chacune se remet à sa place
                guard var x = m.objet, let s = try texte(m) else { restent.append(m); continue }
                let rang = m["rang"].nombre.map { GardeFous.entierSur($0) } ?? ims.count
                for k in ["mime", "fp", "size", "fichier", "n", "rang"] { x[k] = nil }
                x["data"] = .string(s)
                ims.insert(.object(x), at: min(max(rang, 0), ims.count))
                if let id = m["id"].chaine { donnees[id] = s }
            }
            o["images"] = .array(ims)
            o["imgAttente"] = restent.isEmpty ? nil : .array(restent)
            if !donnees.isEmpty, let bs = o["blocks"]?.tableau {
                o["blocks"] = .array(bs.map { b in
                    guard var x = b.objet, let id = x["imageRef"]?.chaine, let s = donnees[id] else { return b }
                    x["image"] = .string(s); x["imageRef"] = nil; return .object(x)
                })
            }
            return .object(o)
        default: return j
        }
    }

    /// Les fichiers que plus aucun JSON ne nomme (tout ayant été lu).
    private var oublies: [String] {
        ((try? FileManager.default.contentsOfDirectory(atPath: dossier.path)) ?? []).filter { lues[$0] == nil && Self.nom(.string($0)) != nil }
    }

    /// A2098 : une version antérieure, réinstallée par-dessus, réécrit le JSON sans les noms de fichiers. Une image encore
    /// jamais envoyée n'existe alors PLUS QUE dans son fichier oublié : elle revient à l'élément qui l'attend, par son
    /// empreinte. `attendues` : ce que quelqu'un attend encore ; vide (le cas de tous les jours), rien ne se lit.
    func retrouver(_ attendues: Set<String>) -> [String: String] {
        guard !attendues.isEmpty else { return [:] }
        var r: [String: String] = [:]
        for n in oublies {
            guard let d = try? disque.lire(fichier(n)), let s = String(data: d, encoding: .utf8), GardeFous.image(.string(s)) != nil else { continue }
            let fp = Synchro.empreinteImage(s)
            guard attendues.contains(fp), r[fp] == nil else { continue }
            r[fp] = s
            retenir(Rangee(texte: s, nom: n, mime: Synchro.typeImage(s) ?? "image/webp", fp: fp, poids: Images.poids(s)))
        }
        return r
    }

    /// `j`, ses images attendues remises d'après `retrouver`.
    func rendre(_ j: JSON, _ t: [String: String]) -> JSON { (try? rentrer(j) { m in m["fp"].chaine.flatMap { t[$0] } }) ?? j }

    /// Au lancement, quand tout a été lu : les fichiers que plus aucun JSON ne nomme s'en vont.
    func ranger() { for n in oublies { try? FileManager.default.removeItem(at: fichier(n)) } }

    /// A2098 : une app tuée PENDANT une écriture laisse la copie de travail du système (« ….sb-… », jusqu'au poids d'une
    /// vidéo), que rien ne relit ni n'efface. Vieille de dix minutes, elle n'est plus l'écriture de personne.
    nonisolated static func balayer(_ base: URL, avant: Date = .now.addingTimeInterval(-600)) {
        guard let e = FileManager.default.enumerator(at: base, includingPropertiesForKeys: [.contentModificationDateKey]) else { return }
        for case let u as URL in e where u.lastPathComponent.contains(".sb-") {
            if let q = (try? u.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate, q < avant { try? FileManager.default.removeItem(at: u) }
        }
    }
}
