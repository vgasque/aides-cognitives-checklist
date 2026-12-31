import Foundation

// LES IMAGES D'UNE AIDE (galerie « Schémas & captures », image d'un bloc) — portées de la PWA :
// `imgOctets`, `imgDatas`, `imgsOctets`, `imgJauge`, `galDetach`, `galClick`, réconciliation `b.image` → `f.images[]`.
// Une image affichée dans un bloc est stockée DEUX fois (galerie + bloc) : elle compte deux fois (A759).

public enum Images {
    /// `MAX_IMG_TOTAL` : 10 Mo d'images enregistrées par aide (A759 ; un protocole en porte 20, A1091).
    public static let maxAide = 10 * 1024 * 1024
    /// `MAX_IMG_PROTO` (A1091) : un protocole porte 20 Mo d'images, l'aide garde 10.
    public static let maxProtocole = 20 * 1024 * 1024
    /// `MAX_IMG_PER_ENTITY`.
    public static let maxNombre = Migration.imagesMax
    /// `downscale` : plus grand côté et qualité JPEG d'une image ajoutée.
    public static let cote = 1180
    public static let qualite = 0.78

    /// Les octets d'une data-URL base64 (pour l'afficher). nil si ce n'en est pas une.
    public static func octets(_ dataURL: String) -> Data? {
        // En octets, jamais en caractères : une image de 250 Ko se décodait en 10 ms de plus, à chaque affichage (A2094).
        guard dataURL.hasPrefix("data:image/"), let k = dataURL.utf8.firstIndex(of: 0x2C) else { return nil }
        let corps = dataURL.utf8[dataURL.utf8.index(after: k)...]
        return Data(base64Encoded: Data(corps)) ?? Data(base64Encoded: Data(corps.filter { $0 != 0x20 && !(0x09...0x0D).contains($0) }))
    }

    /// La data-URL d'octets JPEG (ou PNG).
    public static func dataURL(_ d: Data, mime: String = "image/jpeg") -> String {
        "data:\(mime);base64," + d.base64EncodedString()
    }

    /// `imgOctets` : les octets réels d'une data-URL, sans la décoder.
    public static func poids(_ dataURL: String) -> Int {
        let u = dataURL.utf8
        guard let k = u.firstIndex(of: 0x2C) else { return 0 }
        let n = u.distance(from: u.index(after: k), to: u.endIndex)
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

    /// Le poids des images d'un protocole, plus ce qui n'est pas encore arrivé.
    public static func poids(_ p: Protocole) -> Int {
        p.commun.images.reduce(0) { $0 + poids($1.donnees) } + p.commun.imagesEnAttente.reduce(0) { $0 + $1.taille }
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

// MARK: - La compression proposée au-delà de la limite (A759, `imgPlan`)

extension Images {
    /// `IMG_PALIERS` : du plus doux au plus fort — d'abord la qualité à taille gardée, ensuite la taille.
    public static let paliers: [(cote: Int, qualite: Double)] = [(1180, 0.78), (1180, 0.7), (1180, 0.62), (1000, 0.6), (860, 0.55)]

    public struct Recodage: Sendable, Hashable {
        public let donnees: String
        public let l: Int, h: Int
        public let palier: Int
        public let avant: Int, apres: Int
    }

    public struct Plan: Sendable {
        /// Ancienne data-URL → son recodage.
        public var recodages: [String: Recodage] = [:]
        public var avant = 0, apres = 0
        public var ok = true
        public var n = 0

        /// `imgPlanDit` : combien réencodées à taille gardée (qualité la plus basse et la plus haute), combien réduites
        /// (la plus petite taille), combien inchangées.
        public var reencodees: [Recodage] { recodages.values.filter { Images.paliers[$0.palier].cote >= 1180 } }
        public var reduites: [Recodage] { recodages.values.filter { Images.paliers[$0.palier].cote < 1180 } }
        public var inchangees: Int { n - recodages.count }

        /// Ce que le plan dit, ligne à ligne, au féminin des images.
        public var lignes: [String] {
            var L: [String] = []
            let q = reencodees
            if !q.isEmpty {
                let qs = q.map { Int((Images.paliers[$0.palier].qualite * 100).rounded()) }
                let lo = qs.min()!, hi = qs.max()!
                L.append("\(q.count) image\(q.count > 1 ? "s" : "") réencodée\(q.count > 1 ? "s" : "") à taille gardée (qualité " + (lo == hi ? "\(lo)" : "\(lo) à \(hi)") + "\u{00A0}%)")
            }
            let t = reduites
            if !t.isEmpty {
                let d = t.map { Images.paliers[$0.palier].cote }.min()!
                L.append("\(t.count) image\(t.count > 1 ? "s" : "") réduite\(t.count > 1 ? "s" : "") (jusqu’à \(d)\u{00A0}px de côté)")
            }
            if inchangees > 0 { L.append("\(inchangees) inchangée\(inchangees > 1 ? "s" : "")") }
            return L
        }
    }

    /// `imgPlan` : la compression la plus DOUCE qui suffit. Les images les plus lourdes d'abord (une image affichée dans
    /// un bloc compte deux fois), palier par palier, en s'arrêtant dès que le total tient ; un recodage qui ne gagne pas
    /// 3 % est ignoré. `encodeur(data, côté, qualité)` rend la nouvelle data-URL et ses dimensions.
    public static func plan(_ a: Aide, budget: Int = maxAide,
                            encodeur: @Sendable (String, Int, Double) async -> (String, Int, Int)?) async -> Plan {
        var copies: [String: Int] = [:]
        for im in a.commun.images where !im.donnees.isEmpty { copies[im.donnees, default: 0] += 1 }
        for b in a.blocs { if let d = b.image, !d.isEmpty { copies[d, default: 0] += 1 } }
        let attente = a.commun.imagesEnAttente.reduce(0) { $0 + $1.taille }
        let items = copies.map { (data: $0.key, k: $0.value, o: poids($0.key)) }
        var p = Plan()
        p.n = items.count
        p.avant = items.reduce(attente) { $0 + $1.o * $1.k }
        var tot = p.avant
        guard tot > budget else { p.apres = tot; return p }
        let ordre = items.sorted { $0.o * $0.k > $1.o * $1.k }
        for (i, P) in paliers.enumerated() where tot > budget {
            for it in ordre {
                if tot <= budget { break }
                let cur = p.recodages[it.data]?.apres ?? it.o
                guard let r = await encodeur(it.data, P.cote, P.qualite) else { continue }
                let b = poids(r.0)
                if Double(b) < Double(cur) * 0.97 {
                    tot -= (cur - b) * it.k
                    p.recodages[it.data] = Recodage(donnees: r.0, l: r.1, h: r.2, palier: i, avant: it.o, apres: b)
                }
            }
        }
        p.apres = tot
        p.ok = tot <= budget
        return p
    }
}

extension Aide {
    /// `imgApply` : le plan posé sur la galerie ET sur les images de bloc, qui partagent la même data. Rend le nombre
    /// d'images changées.
    @discardableResult
    public mutating func appliquer(_ plan: Images.Plan) -> Int {
        var n = 0
        for i in commun.images.indices {
            if let r = plan.recodages[commun.images[i].donnees] {
                commun.images[i].donnees = r.donnees; commun.images[i].l = r.l; commun.images[i].h = r.h; n += 1
            }
        }
        for i in blocs.indices {
            if let d = blocs[i].image, let r = plan.recodages[d] { blocs[i].image = r.donnees; blocs[i].imageL = r.l; blocs[i].imageH = r.h }
        }
        return n
    }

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

    /// `imgResolve` : le bloc qui nomme une image retrouve ses octets dès que la galerie les a. Sans cela, l'aide modifiée
    /// par un collègue revenait avec sa galerie entière et ses blocs sans image (A2096).
    public mutating func resoudreImages() {
        for k in blocs.indices {
            guard let r = blocs[k].imageRef, let im = commun.images.first(where: { $0.id == r }) else { continue }
            if blocs[k].image == nil { blocs[k].image = im.donnees; blocs[k].imageL = im.l; blocs[k].imageH = im.h }
            blocs[k].imageRef = nil
        }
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

extension Protocole {
    /// Ajouter une image au protocole ; son texte la cite par `![légende](img:id)`. nil : nombre ou poids dépassé.
    @discardableResult
    public mutating func ajouterImage(_ dataURL: String, l: Int, h: Int, legende: String = "") -> String? {
        guard commun.images.count < Images.maxNombre, Images.poids(self) + Images.poids(dataURL) <= Images.maxProtocole else { return nil }
        let id = Identifiant.nouveau("i")
        commun.images.append(ImageJointe(id: id, donnees: dataURL, l: l, h: h, legende: String(legende.prefix(300)), echelle: 100))
        return id
    }
    /// Les images que le texte ne cite plus (`miUses`) : proposées au retrait, jamais retirées d'office.
    public var imagesNonCitees: [ImageJointe] { commun.images.filter { !texte.contains("(img:\($0.id))") } }
}
