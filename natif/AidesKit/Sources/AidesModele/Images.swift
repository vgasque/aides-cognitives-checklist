import Foundation

// LES IMAGES D'UNE AIDE (galerie « Schémas & captures », image d'un bloc) — portées de la PWA :
// `imgOctets`, `imgDatas`, `imgsOctets`, `imgJauge`, `galDetach`, `galClick`, réconciliation `b.image` → `f.images[]`.
// Une image affichée dans un bloc est stockée DEUX fois (galerie + bloc) : elle compte deux fois (A759).

public enum Images {
    /// `MAX_IMG_TOTAL` : 10 Mo d'images enregistrées par aide (A759 ; un protocole en porte 20, A1091).
    public static let maxAide = 10 * 1024 * 1024
    /// `MAX_IMG_PER_ENTITY`.
    public static let maxNombre = Migration.imagesMax
    /// `downscale` : plus grand côté et qualité JPEG d'une image ajoutée.
    public static let cote = 1180
    public static let qualite = 0.78

    /// Les octets d'une data-URL base64 (pour l'afficher). nil si ce n'en est pas une.
    public static func octets(_ dataURL: String) -> Data? {
        guard dataURL.hasPrefix("data:image/"), let k = dataURL.firstIndex(of: ",") else { return nil }
        let corps = dataURL[dataURL.index(after: k)...].filter { !$0.isWhitespace }
        return Data(base64Encoded: String(corps))
    }

    /// La data-URL d'octets JPEG (ou PNG).
    public static func dataURL(_ d: Data, mime: String = "image/jpeg") -> String {
        "data:\(mime);base64," + d.base64EncodedString()
    }

    /// `imgOctets` : les octets réels d'une data-URL, sans la décoder.
    public static func poids(_ dataURL: String) -> Int {
        guard let k = dataURL.firstIndex(of: ",") else { return 0 }
        let n = dataURL.distance(from: dataURL.index(after: k), to: dataURL.endIndex)
        let pad = dataURL.hasSuffix("==") ? 2 : (dataURL.hasSuffix("=") ? 1 : 0)
        return max(0, n * 3 / 4 - pad)
    }

    /// `imgsOctets` : galerie + images de bloc (chaque copie compte), plus ce qui n'est pas encore arrivé.
    public static func poids(_ a: Aide) -> Int {
        var copies: [String: Int] = [:]
        for im in a.commun.images { copies[im.donnees, default: 0] += 1 }
        for b in a.blocs { if let d = b.image { copies[d, default: 0] += 1 } }
        return copies.reduce(0) { $0 + poids($1.key) * $1.value } + a.commun.imagesEnAttente.reduce(0) { $0 + $1.taille }
    }

    /// `imgJauge` : sous 80 % le poids seul ; de 80 à 100 % ambre ; au-delà, plein (aucun ajout).
    public enum Jauge: Equatable { case ok, proche, plein }
    public static func jauge(_ n: Int, max: Int = maxAide) -> Jauge {
        n > max ? .plein : (Double(n) >= Double(max) * 0.8 ? .proche : .ok)
    }

    /// `imgMo` : « 3,4 Mo ».
    public static func mo(_ n: Int) -> String {
        let v = (Double(Swift.max(0, n)) / 104_857.6).rounded() / 10
        return String(format: "%.1f", v).replacingOccurrences(of: ".", with: ",") + "\u{00A0}Mo"
    }
}

extension Aide {
    /// Réconciliation `b.image` → `images[]` (PWA, au rendu de l'éditeur) : une image de bloc absente de la galerie y
    /// entre, pour qu'on puisse la retrouver, la légender et la retirer. Idempotent.
    public mutating func reconcilierImages() {
        var vues = Set(commun.images.map(\.donnees))
        for b in blocs {
            guard let d = b.image, !vues.contains(d) else { continue }
            commun.images.append(ImageJointe(id: Identifiant.nouveau("i"), donnees: d, l: b.imageL, h: b.imageH, legende: "", echelle: 100))
            vues.insert(d)
        }
    }

    /// Le bloc qui affiche cette image (au plus un, comme le menu « Affichée dans » de la PWA).
    public func blocAffichant(_ im: ImageJointe) -> Bloc? { blocs.first { $0.image == im.donnees } }

    /// Ajouter une image à la galerie (et, au besoin, l'afficher dans un bloc). nil : nombre ou poids dépassé.
    @discardableResult
    public mutating func ajouterImage(_ dataURL: String, l: Int, h: Int, bloc: String? = nil) -> String? {
        guard commun.images.count < Images.maxNombre,
              Images.poids(self) + Images.poids(dataURL) * (bloc == nil ? 1 : 2) <= Images.maxAide else { return nil }
        let id = Identifiant.nouveau("i")
        commun.images.append(ImageJointe(id: id, donnees: dataURL, l: l, h: h, legende: "", echelle: 100))
        if let bloc { afficher(id, dans: bloc) }
        return id
    }

    public mutating func legender(_ id: String, _ texte: String) {
        guard let i = commun.images.firstIndex(where: { $0.id == id }) else { return }
        commun.images[i].legende = String(texte.prefix(300))
    }

    /// `galDetach` puis pose : l'image n'est affichée que dans `bloc` (nil : la galerie seulement).
    public mutating func afficher(_ id: String, dans bloc: String?) {
        guard let im = commun.images.first(where: { $0.id == id }) else { return }
        for k in blocs.indices where blocs[k].image == im.donnees { blocs[k].image = nil; blocs[k].imageL = 0; blocs[k].imageH = 0 }
        guard let bloc, let k = blocs.firstIndex(where: { $0.id == bloc }) else { return }
        blocs[k].image = im.donnees; blocs[k].imageL = im.l; blocs[k].imageH = im.h; blocs[k].imageRef = nil
    }

    /// « Remplacer… » : le bloc qui l'affiche suit.
    public mutating func remplacerImage(_ id: String, par dataURL: String, l: Int, h: Int) {
        guard let i = commun.images.firstIndex(where: { $0.id == id }) else { return }
        let ancienne = commun.images[i].donnees
        commun.images[i].donnees = dataURL; commun.images[i].l = l; commun.images[i].h = h
        for k in blocs.indices where blocs[k].image == ancienne { blocs[k].image = dataURL; blocs[k].imageL = l; blocs[k].imageH = h }
    }

    /// « Retirer de l'aide » : de la galerie ET du bloc qui l'affichait.
    public mutating func retirerImage(_ id: String) {
        guard let im = commun.images.first(where: { $0.id == id }) else { return }
        afficher(id, dans: nil)
        commun.images.removeAll { $0.id == im.id }
    }
}
