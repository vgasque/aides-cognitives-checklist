import Foundation
import AidesModele

/// Les images à côté du JSON (A2094). En base64 dans `protocoles.json`, elles étaient TOUTES réécrites à chaque
/// enregistrement : 274 images reçues, 13 Go écrits pour 70 Mo, 37 s de fil principal. Ici chaque image a son fichier,
/// écrit une fois ; le JSON ne porte que son nom, `{"fichierImage": …, "n": …}`. Le modèle en mémoire ne change pas.
///
/// Rien ne se perd : l'image s'écrit AVANT le JSON qui la nomme ; si elle ne peut pas s'écrire, elle reste dans le JSON,
/// comme avant ; un fichier d'une version antérieure se lit tel quel et se convertit à son prochain enregistrement.
@MainActor final class MagasinImages {
    /// Ceux qui portent des images. Tous se lisent au chargement : `ranger` sait alors ce qui est nommé.
    static let fichiers: Set<String> = ["aides.json", "protocoles.json", "versions.json", "brouillons.json"]
    nonisolated static let dossierImages = "images"
    /// En dessous, un fichier à part coûterait plus que la place qu'il prend.
    static let seuil = 4096

    private struct Cle: Hashable { let n: Int, fin: [UInt8] }
    private let dossier: URL, disque: Disque
    /// Ce qui est sur le disque. Comparer deux fois la même chaîne ne lit pas ses octets (même mémoire) : aucune empreinte.
    private var noms: [Cle: [(texte: String, nom: String)]] = [:]
    private var lues: [String: String] = [:]

    init(dossier: URL, disque: Disque) {
        self.dossier = dossier.appendingPathComponent(Self.dossierImages, isDirectory: true)
        self.disque = disque
    }

    private func fichier(_ nom: String) -> URL { dossier.appendingPathComponent(nom) }
    private func cle(_ s: String) -> Cle { Cle(n: s.utf8.count, fin: Array(s.utf8.suffix(48))) }
    private func retenir(_ s: String, _ nom: String) { noms[cle(s), default: []].append((s, nom)); lues[nom] = s }

    /// Le nom du fichier d'une image, écrite si elle ne l'est pas ; nil si le disque refuse.
    private func ecrire(_ s: String) -> String? {
        let connu = noms[cle(s)]?.first { $0.texte == s }?.nom
        if let connu, disque.existe(fichier(connu)) { return connu }
        let nom = connu ?? UUID().uuidString.lowercased() + ".txt"
        guard disque.disponible, (try? disque.ecrire(Data(s.utf8), fichier(nom))) != nil else { return nil }
        if connu == nil { retenir(s, nom) }
        return nom
    }

    func sortir(_ j: JSON) -> JSON {
        switch j {
        case .string(let s):
            guard s.utf8.count > Self.seuil, s.hasPrefix("data:image/"), let nom = ecrire(s) else { return j }
            return ["fichierImage": .string(nom), "n": .number(Double(s.utf8.count))]
        case .array(let a): return .array(a.map(sortir))
        case .object(let o): return .object(o.mapValues(sortir))
        default: return j
        }
    }

    /// L'image est là mais ne se lit pas maintenant : le JSON entier attend, comme s'il était lui-même fermé (`bloques`).
    struct Fermee: Error {}

    /// Un nom à nous, et rien d'autre : jamais un chemin.
    private static func nom(_ j: JSON) -> String? {
        guard case .object(let o) = j, o.count == 2, let s = o["fichierImage"]?.chaine, s.hasSuffix(".txt"),
              UUID(uuidString: String(s.dropLast(4))) != nil else { return nil }
        return s
    }

    private func lire(_ nom: String, _ n: Int?) throws -> String? {
        if let s = lues[nom] { return s }
        guard disque.existe(fichier(nom)) else { return nil }
        guard let d = try? disque.lire(fichier(nom)) else { throw Fermee() }
        guard d.count == n, let s = String(data: d, encoding: .utf8) else { return nil }   // tronquée : comme absente
        retenir(s, nom)
        return s
    }

    func rentrer(_ j: JSON) throws -> JSON {
        switch j {
        case .array(let a): return .array(try a.map(rentrer))
        case .object(let o):
            if let nom = Self.nom(j) { return try lire(nom, j["n"].nombre.map { Int($0) }).map(JSON.string) ?? .null }
            var r = try o.mapValues(rentrer)
            // Une image dont le fichier manque redevient une image en attente : le serveur la rendra, et l'app le dit.
            if let ims = o["images"]?.tableau, let la = r["images"]?.tableau, la.contains(where: { $0.objet != nil && $0["data"].estNul }) {
                var perdues: [String: JSON] = [:]
                for (a, b) in zip(ims, la) where b["data"].estNul { if let n = Self.nom(a["data"]) { perdues[n] = b["id"] } }
                r["images"] = .array(la.filter { !$0["data"].estNul })
                r["imgAttente"] = .array((r["imgAttente"]?.tableau ?? []) + la.filter { $0.objet != nil && $0["data"].estNul })
                if let bs = o["blocks"]?.tableau, let rs = r["blocks"]?.tableau {
                    r["blocks"] = .array(zip(bs, rs).map { avant, apres in
                        guard var x = apres.objet, let n = Self.nom(avant["image"]), let id = perdues[n] else { return apres }
                        x["imageRef"] = id; return .object(x)
                    })
                }
            }
            return .object(r)
        default: return j
        }
    }

    /// Au lancement, quand tout a été lu : les fichiers que plus aucun JSON ne nomme s'en vont.
    func ranger() {
        guard let l = try? FileManager.default.contentsOfDirectory(atPath: dossier.path) else { return }
        for n in l where lues[n] == nil && Self.nom(["fichierImage": .string(n), "n": 0]) != nil {
            try? FileManager.default.removeItem(at: fichier(n))
        }
    }
}
