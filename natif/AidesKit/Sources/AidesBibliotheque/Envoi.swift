import Foundation
import AidesModele

/// Ce que la synchro retient sur l'appareil, dans l'espace du compte (lot 8, A2013) : ce que le serveur a déjà de chaque
/// élément, les tombes à envoyer, les curseurs de tirage, les bibliothèques du compte et leur rôle.
///
/// La PWA marque un élément « à envoyer » (`dirty`) à chaque écriture. Ici, rien n'est ajouté au modèle : l'appareil
/// retient la date de modification de la copie que le serveur a (`envoye`) ; un élément dont la date diffère est à
/// envoyer. Toute écriture date l'élément (`modifieLe`), donc rien ne peut être oublié par un chemin d'écriture neuf.
public struct EtatEnvoi: Sendable, Equatable {
    /// Une suppression définitive faite ici, que le serveur ne connaît pas encore.
    public struct Tombe: Sendable, Equatable {
        public var table: String          // `cognitive_aids` ou `protocols`
        public var bibliotheque: String?
        public var le: Double
        public init(table: String, bibliotheque: String?, le: Double) {
            self.table = table; self.bibliotheque = bibliotheque; self.le = le
        }
    }

    public var envoye: [String: Double] = [:]
    /// La date, AU SERVEUR, de la dernière version que l'appareil en connaît : reçue, ou la nôtre (`clamp_updated_at` peut
    /// l'avoir redatée). Une autre date là-bas au moment d'envoyer : quelqu'un a écrit entre-temps (A2109).
    public var vu: [String: Double] = [:]
    public var tombes: [String: Tombe] = [:]
    public var curseurs: [String: String] = [:]
    /// `ac-sync-init-<uid>` : la première synchro de ce compte sur cet appareil a eu lieu.
    public var initFait = false
    /// Les tables dont le Perso a été comparé au serveur (`revoirPerso`).
    public var persoRevu: Set<String> = []
    /// Les tables dont les sources ont été relues par une version qui les garde (A2152, `ac-src-relu`).
    public var srcRelues: Set<String> = []
    /// `ac-lib-roles` : le rang du rôle par bibliothèque, au dernier profil lu (A796).
    public var rangs: [String: Int] = [:]
    public var partagees: [BibliothequePartagee] = []
    /// Le document de rangement de chaque espace (`category_sets`, clé '' = Perso, sinon l'id de la bibliothèque) :
    /// l'empreinte de ce que le serveur a (`sig`), la date de la dernière modification connue (`maj`, `ac-cats-updated`),
    /// et le document reçu entier (`doc`), pour renvoyer intact ce que l'app ne lit pas (préférences de la PWA).
    public var catsSig: [String: String] = [:]
    public var catsMaj: [String: Double] = [:]
    public var catsDoc: [String: JSON] = [:]
    /// Les préférences posées tant que le document Perso n'a jamais été reçu ni envoyé (sans compte, ou avant la première
    /// synchro) : gardées à part, fusionnées dans le document du compte quand il arrive, puis envoyées. Les poser dans un
    /// document local aurait daté ce document et écrasé le rangement du compte (relecture, sonde des préférences).
    public var prefsAttente: [String: JSON] = [:]
    /// Les protocoles dont le texte reçu dépassait la borne (coupé à la lecture) : jamais renvoyés d'ici.
    public var coupes: Set<String> = []
    /// Le suivi (`aid_followups`) : la date de la copie que le serveur a de chaque note ou tâche, les suppressions faites
    /// ici à envoyer (`deleted: true`, la ligne entière gardée pour partir), le curseur de tirage (`ac-suivi-cursor`).
    public var suiviEnvoye: [String: Double] = [:]
    public var suiviTombes: [String: JSON] = [:]
    public var suiviCurseur = ""
    /// L'état personnel (`user_state`) : les clés à envoyer (`ac-etat-dirty`) et le curseur (`ac-etat-cursor`).
    public var etatSale: Set<String> = []
    /// Dans l’ordre où elles partent ; chacune à part, un serveur pas à jour refuse celles qu’il ne connaît pas (A2207).
    public static let clesEtat = ["veille", "ia", "repr", "lec", "appr"]
    /// Les lectures et la révision ont été relues une fois : une version d’avant passait le curseur sans savoir les lire.
    public var etatComplet = false
    public var etatCurseur = ""
    /// Les fichiers (PDF, vidéos) que le serveur a : l'id et son chemin dans le stockage (`remotePath`).
    public var fichiers: [String: String] = [:]
    /// `imgCarte` (A769) : ce qui est en fichier sur le serveur, par CHEMIN → empreinte (`imgFp`).
    public var imgCarte: [String: String] = [:]
    /// `ac-ann-sync` : le curseur des annotations et les bibliothèques pour lesquelles il vaut.
    public var annCurseur = ""
    public var annLibs = ""
    /// La dernière relecture entière du suivi et des annotations (`releverEnEntierSiDu`).
    public var releveLe: Double = 0
    /// L'historique de sessions (`sessions`, opt-in) : la version (`enregistreeLe`, en ms) que le serveur a de chaque
    /// session, les suppressions faites ici à envoyer (id → heure), le curseur de tirage (`ac-sync-cursor-sess`).
    public var sessEnvoye: [String: Double] = [:]
    public var sessTombes: [String: Double] = [:]
    public var sessCurseur = ""
    /// Une réception de fichiers arrêtée en route (A2111, A2131) : « images » ou « documents », et ce qui manquait.
    public var coupureQuoi = "", coupureReste = 0

    public init() {}

    public var json: JSON {
        var t: [String: JSON] = [:]
        for (k, v) in tombes { t[k] = ["t": .string(v.table), "l": v.bibliotheque.map(JSON.string) ?? .null, "at": .number(v.le)] }
        return ["envoye": .object(envoye.mapValues(JSON.number)), "vu": .object(vu.mapValues(JSON.number)), "tombes": .object(t),
                "curseurs": .object(curseurs.mapValues(JSON.string)), "init": .bool(initFait), "persoRevu": .array(persoRevu.sorted().map(JSON.string)),
                "srcRelues": .array(srcRelues.sorted().map(JSON.string)),
                "rangs": .object(rangs.mapValues { .number(Double($0)) }),
                "libs": .array(partagees.map(\.json)),
                "catsSig": .object(catsSig.mapValues(JSON.string)), "catsMaj": .object(catsMaj.mapValues(JSON.number)),
                "catsDoc": .object(catsDoc), "prefsAttente": .object(prefsAttente), "coupes": .array(coupes.sorted().map(JSON.string)),
                "suiviEnvoye": .object(suiviEnvoye.mapValues(JSON.number)), "suiviTombes": .object(suiviTombes),
                "suiviCurseur": .string(suiviCurseur),
                "etatSale": .array(etatSale.sorted().map(JSON.string)), "etatCurseur": .string(etatCurseur), "etatComplet": .bool(etatComplet),
                "fichiers": .object(fichiers.mapValues(JSON.string)), "imgCarte": .object(imgCarte.mapValues(JSON.string)),
                "annCu": .string(annCurseur), "annLibs": .string(annLibs), "releveLe": .number(releveLe),
                "sessEnvoye": .object(sessEnvoye.mapValues(JSON.number)), "sessTombes": .object(sessTombes.mapValues(JSON.number)),
                "sessCu": .string(sessCurseur), "coupure": .array([.string(coupureQuoi), .number(Double(coupureReste))])]
    }

    public static func lu(_ j: JSON) -> EtatEnvoi {
        var e = EtatEnvoi()
        for (k, v) in j["envoye"].objet ?? [:] where GardeFous.idSur(k) { if let n = v.nombre { e.envoye[k] = n } }
        for (k, v) in j["vu"].objet ?? [:] where GardeFous.idSur(k) { if let n = v.nombre { e.vu[k] = n } }
        for (k, v) in j["tombes"].objet ?? [:] where GardeFous.idSur(k) {
            guard let t = v["t"].chaine, Synchro.tables.contains(t), let at = v["at"].nombre else { continue }
            e.tombes[k] = Tombe(table: t, bibliotheque: v["l"].chaine.flatMap { GardeFous.idSur($0) ? $0 : nil }, le: at)
        }
        for (k, v) in j["curseurs"].objet ?? [:] { if let s = v.chaine { e.curseurs[k] = s } }
        e.initFait = j["init"] == .bool(true)
        e.persoRevu = Set((j["persoRevu"].tableau ?? []).compactMap(\.chaine).filter(Synchro.tables.contains))
        e.srcRelues = Set((j["srcRelues"].tableau ?? []).compactMap(\.chaine).filter(Synchro.tables.contains))
        for (k, v) in j["rangs"].objet ?? [:] where GardeFous.idSur(k) { if let n = v.nombre { e.rangs[k] = GardeFous.entierSur(n) } }
        e.partagees = (j["libs"].tableau ?? []).compactMap(BibliothequePartagee.lue)
        let cle: (String) -> Bool = { $0.isEmpty || (GardeFous.idSur($0) && !GardeFous.cleInterdite($0)) }
        for (k, v) in j["catsSig"].objet ?? [:] where cle(k) { if let s = v.chaine { e.catsSig[k] = s } }
        for (k, v) in j["catsMaj"].objet ?? [:] where cle(k) { if let n = v.nombre { e.catsMaj[k] = n } }
        for (k, v) in j["catsDoc"].objet ?? [:] where cle(k) && v.objet != nil { e.catsDoc[k] = v }
        for (k, v) in (j["prefsAttente"].objet ?? [:]).sorted(by: { $0.key < $1.key }).prefix(30)
            where !k.isEmpty && k.count <= 40 && !GardeFous.cleInterdite(k) { e.prefsAttente[k] = v }
        for (k, v) in j["suiviEnvoye"].objet ?? [:] where GardeFous.idSur(k) && !GardeFous.cleInterdite(k) { if let n = v.nombre { e.suiviEnvoye[k] = n } }
        for (k, v) in j["suiviTombes"].objet ?? [:] where GardeFous.idSur(k) && !GardeFous.cleInterdite(k) && v.objet != nil { e.suiviTombes[k] = v }
        e.suiviCurseur = j["suiviCurseur"].chaine ?? ""
        e.etatSale = Set((j["etatSale"].tableau ?? []).compactMap(\.chaine).filter(clesEtat.contains)); e.etatComplet = j["etatComplet"] == .bool(true)
        e.etatCurseur = j["etatCurseur"].chaine ?? ""
        for (k, v) in j["sessEnvoye"].objet ?? [:] where GardeFous.idSur(k) && !GardeFous.cleInterdite(k) { if let n = v.nombre { e.sessEnvoye[k] = n } }
        for (k, v) in j["sessTombes"].objet ?? [:] where GardeFous.idSur(k) && !GardeFous.cleInterdite(k) { if let n = v.nombre { e.sessTombes[k] = n } }
        e.sessCurseur = String((j["sessCu"].chaine ?? "").prefix(40))
        if let c = j["coupure"].tableau, c.count == 2, let q = c[0].chaine, ["images", "documents"].contains(q), let n = c[1].nombre {
            e.coupureQuoi = q; e.coupureReste = Swift.max(0, GardeFous.entierSur(n))
        }
        e.releveLe = j["releveLe"].nombre ?? 0
        e.annCurseur = String((j["annCu"].chaine ?? "").prefix(40)); e.annLibs = String((j["annLibs"].chaine ?? "").prefix(4000))
        for (k, v) in j["imgCarte"].objet ?? [:] where Synchro.cheminSur(k) { if let f = v.chaine { e.imgCarte[k] = f } }
        for (k, v) in j["fichiers"].objet ?? [:] where GardeFous.idSur(k) && !GardeFous.cleInterdite(k) {
            if let p = v.chaine, Synchro.cheminSur(p) { e.fichiers[k] = p }
        }
        e.coupes = Set((j["coupes"].tableau ?? []).compactMap { $0.chaine.flatMap { GardeFous.idSur($0) ? $0 : nil } })
        return e
    }
}

/// Une bibliothèque partagée dont le compte est membre (`myLibraries`).
public struct BibliothequePartagee: Sendable, Hashable, Identifiable {
    public enum Role: String, Sendable, CaseIterable {
        case lecteur = "viewer", editeur = "editor", administrateur = "admin"
        public var rang: Int { switch self { case .lecteur: 1; case .editeur: 2; case .administrateur: 3 } }
        public var mot: String { switch self { case .lecteur: "Lecteur"; case .editeur: "Éditeur"; case .administrateur: "Administrateur" } }
    }
    public var id: String
    public var nom: String
    public var role: Role
    /// « L'IA peut lire cette bibliothèque » éteint (A899).
    public var sansIA: Bool

    public init(id: String, nom: String, role: Role, sansIA: Bool = false) {
        self.id = id; self.nom = nom; self.role = role; self.sansIA = sansIA
    }

    public var peutModifier: Bool { role != .lecteur }

    public var json: JSON {
        var o: [String: JSON] = ["id": .string(id), "name": .string(nom), "role": .string(role.rawValue)]
        if sansIA { o["noia"] = .bool(true) }
        return .object(o)
    }

    public static func lue(_ j: JSON) -> BibliothequePartagee? {
        guard let id = j["id"].chaine, GardeFous.idSur(id) else { return nil }
        return BibliothequePartagee(id: id, nom: String((j["name"].chaine ?? "").prefix(120)),
                                    role: Role(rawValue: j["role"].chaine ?? "") ?? .lecteur, sansIA: j["noia"] == .bool(true))
    }
}

/// Les fonctions pures de la synchro de la PWA (`syncLot`, `syncDecoupe`, `pullMissedIds`, les conversions de ligne),
/// relues sur leurs sources de la PWA (aucun vecteur joué : `natif/outils` n'en a pas pour la synchro).
public enum Synchro {
    public static let tables: Set<String> = ["cognitive_aids", "protocols"]
    /// `SYNC_LOT_OCTETS`, `SYNC_LIGNE_MAX` (A760, A765, A1091).
    public static let lotOctets = 4 * 1024 * 1024
    public static let ligneMax = 19 * 1024 * 1024

    /// `syncLot` : la taille du lot suivant d'après le précédent — viser `cible` octets, entre 1 et `max` lignes, sans
    /// jamais plus que doubler.
    public static func lot(_ k: Int, taille: Int, cible: Int, max m: Int) -> Int {
        let k = Swift.max(1, k)
        guard taille > 0 else { return Swift.min(m, k * 2) }
        return Swift.max(1, Swift.min(m, k * 2, Int((Double(k) * Double(cible) / Double(taille)).rounded(.down))))
    }

    /// `syncDecoupe` : des lignes à envoyer, en lots bornés en octets et en nombre.
    public static func decoupe<T>(_ lignes: [T], cible: Int, max m: Int, taille: (T) -> Int) -> [[T]] {
        var out: [[T]] = [], cur: [T] = [], t = 0
        for r in lignes {
            let n = taille(r)
            if !cur.isEmpty && (t + n > cible || cur.count >= m) { out.append(cur); cur = []; t = 0 }
            cur.append(r); t += n
        }
        if !cur.isEmpty { out.append(cur) }
        return out
    }

    /// Une ligne de la page légère (`id,updated_at,deleted_at[,library_id]`).
    public struct Legere: Sendable, Equatable {
        public var id: String
        public var maj: Double          // `updated_at` en ms
        public var supprimee: Bool
        public var bibliotheque: String?
        public init(id: String, maj: Double, supprimee: Bool, bibliotheque: String? = nil) {
            self.id = id; self.maj = maj; self.supprimee = supprimee; self.bibliotheque = bibliotheque
        }
    }

    /// Ce que l'appareil sait d'un élément, pour décider.
    public struct Locale: Sendable, Equatable {
        public var maj: Double
        public var supprime: Bool
        public var aEnvoyer: Bool
        public init(maj: Double, supprime: Bool, aEnvoyer: Bool) { self.maj = maj; self.supprime = supprime; self.aEnvoyer = aEnvoyer }
    }

    /// `pullMissedIds` : les lignes que le tirage incrémental ne ramènera jamais (révélées par une adhésion, horloge en
    /// retard, tombe locale restaurée ailleurs, suppression que la corbeille doit garder — `corb`).
    public static func manquees(_ lignes: [Legere], locales: [String: Locale], corb: ((Legere) -> Bool)?) -> [String] {
        var out: [String] = []
        for r in lignes where GardeFous.idSur(r.id) && !GardeFous.cleInterdite(r.id) {
            let l = locales[r.id]
            if r.supprimee, let corb {
                if let l { if r.maj > l.maj { out.append(r.id) } } else if corb(r) { out.append(r.id) }
                continue
            }
            if let l {
                if r.maj > l.maj || (!r.supprimee && l.supprime && !l.aEnvoyer) { out.append(r.id) }
            } else if !r.supprimee { out.append(r.id) }
        }
        return out
    }

    // MARK: Lignes

    /// `toRow` : l'élément entier dans `data`, les colonnes qui font foi à côté.
    public static func ligne(_ e: Element, proprietaire: String) -> JSON {
        var d = e.json.objet ?? [:]
        d["dirty"] = nil; d["undel"] = nil
        let c = e.commun
        return ["id": .string(c.id), "owner": .string(proprietaire), "library_id": c.bibliotheque.map(JSON.string) ?? .null,
                "data": .object(d), "updated_at": .string(Horodatage.iso(c.modifieLe > 0 ? c.modifieLe : Date.now.timeIntervalSince1970 * 1000)),
                "deleted_at": c.supprimeLe.map { .string(Horodatage.iso($0)) } ?? .null]
    }

    /// Les images d'un élément : leur type, leur chemin au stockage et leur empreinte (`imgStrip`).
    public static let typesImage: [String: String] = ["image/webp": "webp", "image/jpeg": "jpg", "image/png": "png", "image/gif": "gif"]
    public static func typeImage(_ dataURL: String) -> String? {
        guard dataURL.hasPrefix("data:"), let f = dataURL.firstIndex(of: ";") else { return nil }
        let m = String(dataURL[dataURL.index(dataURL.startIndex, offsetBy: 5)..<f]).lowercased()
        let n = m == "image/jpg" ? "image/jpeg" : m
        return typesImage[n] != nil ? n : nil
    }

    /// `imgStrip` : la ligne allégée — une image dont le fichier est CONFIRMÉ au serveur (même chemin, même empreinte)
    /// part en référence (`{id,w,h,caption,scale,mime,size,fp}`), le bloc qui l'affiche en `imageRef` ; les autres
    /// restent dans la ligne. Rien ne s'allège sur la foi d'un envoi non confirmé.
    public static func ligne(_ e: Element, proprietaire: String, carte: [String: String]) -> JSON {
        var r = ligne(e, proprietaire: proprietaire)
        guard var d = r["data"].objet, !(e.commun.images.isEmpty && e.commun.imagesEnAttente.isEmpty) else { return r }
        var meta: [JSON] = [], enLigne: [JSON] = [], parDonnees: [String: String] = [:]
        for im in e.commun.images {
            let brut: JSON = ["id": .string(im.id), "data": .string(im.donnees), "w": .number(Double(im.l)), "h": .number(Double(im.h)),
                              "caption": .string(im.legende), "scale": .number(Double(im.echelle))]
            guard let mime = typeImage(im.donnees), let ext = typesImage[mime] else { enLigne.append(brut); continue }
            let fp = empreinteImage(im.donnees)
            let c = chemin(espace: e.commun.bibliotheque, moi: proprietaire, id: im.id, ext: ext)
            guard carte[c] == fp else { enLigne.append(brut); continue }
            meta.append(["id": .string(im.id), "w": .number(Double(im.l)), "h": .number(Double(im.h)), "caption": .string(im.legende),
                         "scale": .number(Double(im.echelle)), "mime": .string(mime), "size": .number(Double(Images.poids(im.donnees))),
                         "fp": .string(fp)])
            parDonnees[im.donnees] = im.id
        }
        // Comme la PWA, l'attente part en référence dans `images` même quand rien d'autre ne s'allège (A2094).
        for a in d["imgAttente"]?.tableau ?? [] where !meta.contains(where: { $0["id"] == a["id"] }) { meta.append(a) }
        guard !meta.isEmpty else { return r }
        d["images"] = .array(enLigne + meta); d["imgAttente"] = nil
        if let bl = d["blocks"]?.tableau {
            d["blocks"] = .array(bl.map { b in
                guard var o = b.objet, let im = o["image"]?.chaine, let id = parDonnees[im] else { return b }
                o["image"] = .null; o["imageRef"] = .string(id); return .object(o)
            })
        }
        r = .object((r.objet ?? [:]).merging(["data": .object(d)]) { _, n in n })
        return r
    }

    /// La ligne d'une suppression définitive : une tombe vidée de son contenu (le serveur garde la colonne `data` non nulle).
    public static func ligneTombe(id: String, _ t: EtatEnvoi.Tombe, proprietaire: String) -> JSON {
        ["id": .string(id), "owner": .string(proprietaire), "library_id": t.bibliotheque.map(JSON.string) ?? .null,
         "data": ["id": .string(id)], "updated_at": .string(Horodatage.iso(t.le)),
         // `TRASH_GONE` : daté de 1970, la tombe n'entre dans aucune corbeille (sans contenu, elle y serait sans titre).
         "deleted_at": .string(Horodatage.iso(1))]
    }

    /// `fromRow` + `imgSplit` : la ligne reçue, relue par la migration (règle 5). Une image sans binaire attend son fichier.
    public static func donnees(_ row: JSON) -> JSON? {
        guard let id = row["id"].chaine, GardeFous.idSur(id), !GardeFous.cleInterdite(id) else { return nil }
        var d = row["data"].objet ?? [:]
        let ims = d["images"]?.tableau ?? []
        let sans = ims.filter { $0.objet != nil && ($0["data"].chaine ?? "").isEmpty }
        if !sans.isEmpty {
            d["imgAttente"] = .array(sans + (d["imgAttente"]?.tableau ?? []))
            d["images"] = .array(ims.filter { !($0["data"].chaine ?? "").isEmpty })
        }
        d["id"] = .string(id)
        d["updatedAt"] = .number(row["updated_at"].chaine.flatMap(Horodatage.ms) ?? Date.now.timeIntervalSince1970 * 1000)
        d["deletedAt"] = row["deleted_at"].chaine.flatMap(Horodatage.ms).map(JSON.number) ?? .null
        d["ownerId"] = row["owner"].chaine.map(JSON.string) ?? .null
        d["library"] = row["library_id"].chaine.map(JSON.string) ?? .null
        return .object(d)
    }

    /// `syncLigneTrop` : au-delà, le serveur refuserait la ligne (20 Mo) — elle attend ses fichiers.
    public static func tropLourde(_ ligne: JSON) -> Bool { ligne["data"].ecrire().count > ligneMax }
}

/// Les horodatages du serveur (`timestamptz` de PostgreSQL) et ceux de la PWA (`toISOString`).
public enum Horodatage {
    // Le calendrier se calcule (A2147) : un `DateFormatter` neuf par date, des centaines par passage, arrêtait l'écran.

    /// `new Date(ms).toISOString()` : « 2026-12-28T13:05:00.000Z ».
    public static func iso(_ ms: Double) -> String {
        let s = (ms / 1000).rounded(.down), frac = GardeFous.entierSur(ms - s * 1000, borne: 999)
        let n = s.isFinite ? Int(min(max(s, -62_135_596_800), 253_402_300_799)) : 0   // de l'an 1 à l'an 9999
        let j = Int((Double(n) / 86400).rounded(.down)), r = n - j * 86400
        // Jours depuis le 1er mars de l'an 0 : le jour bissextile tombe en fin d'année.
        let z = j + 719_468, ere = (z >= 0 ? z : z - 146_096) / 146_097, de = z - ere * 146_097
        let ae = (de - de / 1460 + de / 36_524 - de / 146_096) / 365
        let da = de - (365 * ae + ae / 4 - ae / 100), mp = (5 * da + 2) / 153
        let mois = mp < 10 ? mp + 3 : mp - 9, an = ae + ere * 400 + (mois <= 2 ? 1 : 0)
        func p(_ v: Int, _ l: Int) -> String { let t = String(v); return String(repeating: "0", count: max(0, l - t.count)) + t }
        return p(an, 4) + "-" + p(mois, 2) + "-" + p(da - (153 * mp + 2) / 5 + 1, 2)
            + "T" + p(r / 3600, 2) + ":" + p(r / 60 % 60, 2) + ":" + p(r % 60, 2) + "." + p(frac, 3) + "Z"
    }

    /// `Date.parse` d'un `timestamptz` : « 2026-12-28T13:05:00.123456+00:00 », « …Z », ou sans fraction ; au millième.
    public static func ms(_ s: String) -> Double? {
        let u = Array(s.trimmingCharacters(in: .whitespaces).utf8)
        guard u.count >= 19 else { return nil }
        func nb(_ i: Int, _ l: Int) -> Int? {
            var v = 0
            for k in i..<(i + l) { guard (48...57).contains(u[k]) else { return nil }; v = v * 10 + Int(u[k] - 48) }
            return v
        }
        guard u[4] == 45, u[7] == 45, u[10] == 84 || u[10] == 32, u[13] == 58, u[16] == 58,
              let an = nb(0, 4), let mois = nb(5, 2), let jour = nb(8, 2), let h = nb(11, 2), let mi = nb(14, 2), let se = nb(17, 2),
              an >= 1, (1...12).contains(mois), h < 24, mi < 60, se < 60 else { return nil }
        let bis = an % 4 == 0 && (an % 100 != 0 || an % 400 == 0)
        guard jour >= 1, jour <= [31, bis ? 29 : 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31][mois - 1] else { return nil }
        var i = 19, frac = 0.0
        if i < u.count, u[i] == 46 {
            i += 1; var poids = 100.0
            while i < u.count, (48...57).contains(u[i]) { frac += Double(u[i] - 48) * poids.rounded(.down); poids /= 10; i += 1 }
        }
        var decal = 0.0
        if i == u.count || (i == u.count - 1 && u[i] == 90) { decal = 0 }
        else if u[i] == 43 || u[i] == 45 {
            let c = u[(i + 1)...].filter { (48...57).contains($0) }.map { Double($0 - 48) }
            guard c.count >= 2 else { return nil }
            let m = c.count >= 4 ? c[2] * 10 + c[3] : 0
            decal = ((c[0] * 10 + c[1]) * 60 + m) * 60_000 * (u[i] == 43 ? 1 : -1)
        } else { return nil }
        let a = mois <= 2 ? an - 1 : an, ere = a / 400, ae = a - ere * 400
        let da = (153 * (mois > 2 ? mois - 3 : mois + 9) + 2) / 5 + jour - 1
        let avant: Int = ae * 365 + ae / 4 - ae / 100 + da
        let j: Int = ere * 146_097 + avant - 719_468
        let secondes: Int = j * 86400 + h * 3600 + mi * 60 + se   // à part : en une expression, le compilateur renonçait
        return Double(secondes) * 1000 + frac - decal
    }
}

extension Synchro {
    /// `attStoragePath` : `u/<compte>/<id>.<ext>` au Perso, `l/<bibliothèque>/<id>.<ext>` dans une bibliothèque.
    public static func chemin(espace: String?, moi: String, id: String, ext: String) -> String {
        (espace.map { "l/" + $0 } ?? "u/" + moi) + "/" + id + "." + ext
    }

    /// L'identifiant d'un chemin du stockage : le nom du fichier sans son extension.
    public static func idDuChemin(_ c: String) -> String {
        let nom = c.split(separator: "/").last.map(String.init) ?? c
        return nom.split(separator: ".").first.map(String.init) ?? nom
    }

    /// `attPathSpace` : la forme d'un chemin du stockage (rien d'autre ne s'écrit ni ne se lit).
    public static func cheminSur(_ p: String) -> Bool {
        p.wholeMatch(of: /[ul]\/[A-Za-z0-9_-]{1,64}\/[A-Za-z0-9_-]{1,64}\.(?:pdf|mp4|webm|mov|webp|jpg|png|gif)/) != nil
    }

    /// `attExt` : l'extension d'après le type (`VID_EXT`), un document est un PDF.
    public static func extension_(_ mime: String?) -> String {
        switch mime { case "video/mp4": "mp4"; case "video/webm": "webm"; case "video/quicktime": "mov"; case nil: "pdf"; default: "mp4" }
    }

    /// `imgFp` : l'empreinte d'une data-URL (longueur en base 36, FNV-1a sur 64 caractères répartis et les 16 derniers).
    public static func empreinteImage(_ d: String) -> String {
        // Une data-URL est en ASCII : ses octets se lisent sur place, sans la recopier (A2094).
        if d.utf8.count == d.utf16.count, let r = d.utf8.withContiguousStorageIfAvailable({ empreinte($0) }) { return r }
        return empreinte(Array(d.utf16))
    }
    private static func empreinte<C: RandomAccessCollection>(_ u: C) -> String where C.Element: FixedWidthInteger, C.Index == Int {
        guard let v = u.firstIndex(of: 44) else { return "" }
        let k = v + 1, n = u.count - k
        guard n > 0 else { return "" }
        var h: UInt32 = 2166136261
        let pas = max(1, n / 64)
        func mix(_ c: C.Element) { h ^= UInt32(truncatingIfNeeded: c); h = h &* 16777619 }
        var i = k
        while i < u.count { mix(u[i]); i += pas }
        for j in max(k, u.count - 16)..<u.count { mix(u[j]) }
        return String(n, radix: 36) + "." + String(h, radix: 36)
    }

    /// Une ligne d'`aid_followups` relue au format du suivi (`sanitizeSuivi`), avec son drapeau de suppression.
    public static func suiviLu(_ r: JSON) -> (ElementSuivi, supprime: Bool)? {
        let j: JSON = ["id": r["id"], "lib": r["library_id"], "ent": r["entity_id"], "k": r["kind"], "body": r["body"],
                       "t": r["task"], "author": r["author"],
                       "at": .number(r["updated_at"].chaine.flatMap(Horodatage.ms) ?? 0)]
        guard let id = r["id"].chaine, !GardeFous.cleInterdite(id), let x = ElementSuivi(json: j) else { return nil }
        return (x, r["deleted"] == .bool(true))
    }

    /// La ligne envoyée (`_syncSuivi`) : une tâche porte `task`, une note non.
    /// Datée de l'ENVOI, jamais de l'écriture : le curseur des autres appareils a pu la dépasser (A2084). Qui a raison entre
    /// deux versions est déjà tranché, le tirage précède l'envoi.
    public static func suiviLigne(_ x: ElementSuivi, supprime: Bool = false) -> JSON {
        ["id": .string(x.id), "library_id": x.lib.map(JSON.string) ?? .null, "entity_id": .string(x.ent),
         "kind": .string(x.k.rawValue), "body": .string(x.corps), "task": x.k == .tache ? x.json["t"] : .null,
         "author": .string(x.auteur), "deleted": .bool(supprime),
         "updated_at": .string(Horodatage.iso(max(x.a, Date.now.timeIntervalSince1970 * 1000)))]
    }
}
