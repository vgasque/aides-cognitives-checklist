import Foundation

/// LE POINT D'ENTRÉE de toute donnée (AGENTS.md, règle 5) : chargement, import, duplication et
/// synchro passent par ici, jamais à côté. Portage fidèle de `migrate()`, `migrateProtocol()` et
/// `sanitizeCats()` de la PWA — mêmes bornes, mêmes renommages, même politique : garder ce qui
/// est sûr, écarter le reste, ne jamais régénérer une RÉFÉRENCE.
public enum Migration {
    // Bornes (constantes de la PWA).
    public static let poolMax = 5000                // V4_POOL_MAX (A668)
    public static let itemsParBlocMax = 500         // V4_BLOCK_ITEMS_MAX
    public static let blocsMax = 400
    public static let minuteursMax = 40
    public static let compteursMax = 40
    public static let excursionsMax = 8
    public static let jalonsMax = 3
    public static let optionsMax = 40
    public static let imagesMax = 200               // MAX_IMG_PER_ENTITY
    public static let documentsMax = 10             // MAX_ATT_PER_ENTITY
    public static let videosMax = 20                // MAX_VID_PER_ENTITY
    public static let texteProtocoleMax = 50_000    // MD_MAX_CHARS
    public static let pdfMax = 15 * 1024 * 1024
    public static let videoMax = 30 * 1024 * 1024
    public static let imageMaxOctets = 25 * 1024 * 1024
    public static let budgetImages = 32_000_000     // anti-DoS de lecture (A1091)
    public static let echelles = [25, 33, 50, 66, 75, 100]
    public static let delaisRevision = [12, 24, 36]
    public static let signauxAvant = [5, 10, 15, 20, 30]
    public static let typesVideo = ["video/mp4": "mp4", "video/webm": "webm", "video/quicktime": "mov"]
    public static let typesImage = ["image/webp", "image/jpeg", "image/png", "image/gif"]

    /// Renommages internes du chantier v5 (format intermédiaire de l'étape B) — conversion EN PLACE.
    static let renommages: [(String, String)] = [
        ("localInfo", "local"), ("related", "links"), ("attachments", "docs"), ("complications", "excursions"),
        ("references", "sources"), ("validation", "validatedAt"), ("libraryId", "library"),
    ]

    // MARK: - Aide

    public static func aide(_ entree: JSON) -> Aide {
        var f = sansPiege(entree).objet ?? [:]
        for (a, b) in renommages {
            if let v = f[a], f[b] == nil { f[b] = v }
            f[a] = nil
        }
        // Le bloc v3 : `type` 'steps'/'decision' → `kind`.
        var blocsBruts: [[String: JSON]]? = nil
        if let t = f["blocks"]?.tableau {
            blocsBruts = t.compactMap { j -> [String: JSON]? in
                guard var b = j.objet else { return nil }
                if b["kind"] == nil { b["kind"] = .string(b["type"]?.chaine == "decision" ? "decision" : "do") }
                b["type"] = nil
                return b
            }
        }
        let commun = Migration.commun(f, prefixe: "f")
        let local = GardeFous.texte(f["local"] ?? .null, max: 4000)
        let sources = GardeFous.textes(f["sources"] ?? .null, max: 500)
        var source: ProtocoleSource? = nil
        if let sp = f["srcP"]?.objet, let id = GardeFous.reference(sp["id"] ?? .null),
           let h = sp["h"]?.chaine, h.wholeMatch(of: /[0-9a-z]{1,16}/) != nil {
            let at = sp["at"]?.nombreJS ?? 0
            source = ProtocoleSource(id: id, empreinte: h, date: at > 0 ? GardeFous.entierSur(at.rounded(.down)) : 0)
        }

        // ═══ LE POOL D'ITEMS
        var pool: [Item] = []
        if let t = f["items"]?.tableau, !t.isEmpty {
            pool = t.prefix(poolMax).map { item($0) }
        } else {
            let listes: [(String, Role, Bool)] = [
                ("confirmation", .critere, false), ("notForget", .faire, true), ("verify", .surveiller, false),
                ("posology", .repere, false), ("differentials", .differentiel, false),
            ]
            for (cle, role, memoire) in listes {
                for x in (f[cle]?.tableau ?? []).prefix(500) {
                    if role == .critere, let o = x.objet, o["groupe"] != nil || o["regle"] != nil {
                        guard let g = regle(["r": o["regle"] ?? .null, "n": o["n"] ?? .null, "s": o["seuil"] ?? .null]) else { continue }
                        var it = Item(role: .critere)
                        it.faire = GardeFous.texte(o["groupe"] ?? .null, max: 500).trimmingCharacters(in: .whitespacesAndNewlines)
                        it.groupe = g
                        pool.append(it); continue
                    }
                    if let o = x.objet {
                        let brut = o["text"].flatMap { $0.estNul ? nil : $0 } ?? o["do"] ?? .null
                        let t = GardeFous.texte(brut, max: 4000).trimmingCharacters(in: .whitespacesAndNewlines)
                        if t.isEmpty { continue }
                        let id = GardeFous.reference(o["id"] ?? .null) ?? Identifiant.nouveau("i")
                        var it = Etape.depuisTexte(t, id: id, role: role, memoire: memoire)
                        it.note = GardeFous.texte(o["note"] ?? .null, max: 500)
                        pool.append(it); continue
                    }
                    let t = GardeFous.texte(x, max: 4000).trimmingCharacters(in: .whitespacesAndNewlines)
                    if !t.isEmpty { pool.append(Etape.depuisTexte(t, role: role, memoire: memoire)) }
                }
            }
        }

        // COMPLICATIONS « à tout moment »
        let excursions: [Excursion] = (f["excursions"]?.tableau ?? []).prefix(excursionsMax).compactMap { c in
            guard let o = c.objet else { return nil }
            let libelle = GardeFous.texte(o["label"] ?? .null, max: 120)
            let cible = GardeFous.reference(o["target"] ?? .null) ?? ""
            guard !libelle.isEmpty, !cible.isEmpty else { return nil }
            return Excursion(libelle: libelle, cible: cible, court: court(o))
        }

        // BLOCS — une ancienne fiche sans blocs reçoit un bloc d'étapes.
        var bruts = blocsBruts ?? [[
            "id": .string(Identifiant.nouveau("b")), "kind": "do",
            "title": .string(GardeFous.texte(f["title"].flatMap { $0.texteJS.isEmpty ? nil : $0 } ?? "Prise en charge", max: 300)),
            "items": [], "image": nil, "next": nil,
        ]]
        bruts = Array(bruts.prefix(blocsMax))
        // Remappage des ids de blocs : sûrs conservés, dangereux ou en double régénérés.
        var table: [String: String] = [:]
        var pris = Set<String>()
        var ids: [String] = []
        for b in bruts {
            var n = GardeFous.id(b["id"] ?? .null, prefixe: "b")
            while pris.contains(n) { n = Identifiant.nouveau("b") }
            pris.insert(n)
            table[(b["id"] ?? .null).texteJS] = n
            ids.append(n)
        }
        func cibleDe(_ v: JSON?) -> String? { table[(v ?? .null).texteJS] }

        var idsPool = Set(pool.map(\.id))
        for x in f["items"]?.tableau ?? [] { if let i = x["id"].chaine, !i.isEmpty { idsPool.insert(i) } }

        var blocs: [Bloc] = []
        for (i, b) in bruts.enumerated() {
            let kind = b["kind"]?.chaine
            var bloc = Bloc(id: ids[i], nature: kind == "decision" ? .decision : (kind == "review" ? .revue : .faire))
            bloc.titre = GardeFous.texte(b["title"] ?? .null, max: 300)
            bloc.phase = GardeFous.texte(b["phase"] ?? .null, max: 40)
            bloc.image = GardeFous.image(b["image"] ?? .null)
            bloc.imageL = dimension(b["imageW"])
            bloc.imageH = dimension(b["imageH"])
            if let r = b["imageRef"], bloc.image == nil, let s = GardeFous.reference(r) { bloc.imageRef = s }
            let minuteur = GardeFous.reference(b["timer"] ?? .null)
            switch bloc.nature {
            case .decision:
                bloc.question = GardeFous.texte(b["question"] ?? .null, max: 1000)
                bloc.options = (b["options"]?.tableau ?? []).prefix(optionsMax).map { o in
                    Option(libelle: GardeFous.texte(o["label"], max: 300), cible: cibleDe(o["target"]))
                }
                bloc.suivant = nil
                // A695 : seules des RÉFÉRENCES au pool survivent sur une décision.
                if let its = b["items"] {
                    let ok = Set(pool.map(\.id))
                    bloc.items = (its.tableau ?? []).prefix(itemsParBlocMax).compactMap { $0.chaine }.filter { ok.contains($0) }
                } else { bloc.items = nil }
                bloc.libelleSuivant = b["nextLbl"].map { GardeFous.texte($0, max: 120) }
                bloc.minuteur = minuteur
            case .faire, .revue:
                var refs: [String] = []
                for x in (b["items"]?.tableau ?? []).prefix(itemsParBlocMax) {
                    if x.objet != nil {
                        if pool.count >= poolMax { continue }
                        let it = item(x); pool.append(it); refs.append(it.id); continue
                    }
                    let t = x.texteJS
                    if idsPool.contains(t) { refs.append(t); continue }
                    if t.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { continue }
                    if pool.count >= poolMax { continue }
                    let it = Etape.depuisTexte(t, role: .faire)
                    pool.append(it); idsPool.insert(it.id); refs.append(it.id)
                }
                bloc.items = refs
                if bloc.nature == .revue {
                    bloc.suivant = nil; bloc.libelleSuivant = nil; bloc.minuteur = nil
                } else {
                    bloc.suivant = cibleDe(b["next"])
                    bloc.libelleSuivant = GardeFous.texte(b["nextLbl"] ?? .null, max: 120)
                    bloc.minuteur = minuteur
                }
            }
            bloc.provenances = Provenance.champ(b["src"])
            bloc.extra = inconnus(b, connus: clesBloc)
            blocs.append(bloc)
        }
        let depart = cibleDe(f["start"]) ?? blocs.first?.id

        // Un id, un item : le DERNIER gagne (A695).
        var vus = Set<String>()
        var unique: [Item] = []
        for it in pool.reversed() where !vus.contains(it.id) { vus.insert(it.id); unique.append(it) }
        pool = unique.reversed()

        // MINUTEURS ET COMPTEURS — ids uniques par famille, le premier garde le sien.
        func uniques(_ t: ArraySlice<JSON>, _ p: String) -> [String] {
            var u = Set<String>()
            return t.map { x in
                var n = GardeFous.id(x["id"], prefixe: p)
                while u.contains(n) { n = Identifiant.nouveau(p) }
                u.insert(n); return n
            }
        }
        let tm = (f["timers"]?.tableau ?? []).prefix(minuteursMax)
        let tmIds = uniques(tm, "t")
        var minuteurs: [Minuteur] = zip(tm, tmIds).map { t, id in
            let cycle = t["type"].chaine == "interval"
            var m = Minuteur(id: id, libelle: GardeFous.texte(t["label"], max: 120), nature: cycle ? .cycle : .chronometre,
                             secondes: GardeFous.entier(t["seconds"], max: 86400), boucle: t["autoloop"].vraiJS,
                             aEcheance: GardeFous.texte(t["onDue"], max: 120), court: court(t.objet ?? [:]))
            let pre = GardeFous.arrondiJS(t["pre"].nombreJS ?? 0)
            let metro = GardeFous.arrondiJS(t["metro"].nombreJS ?? 0)
            if cycle, signauxAvant.contains(pre) { m.signalAvant = pre }
            if cycle, m.boucle, (60...160).contains(metro) { m.metronome = metro }
            // Strictement `true` (comme la PWA : `t.vital === true`) ; un minuteur de cycle seulement.
            if cycle, case .bool(true) = t["vital"] { m.vital = true }
            if cycle, m.boucle {
                let h = GardeFous.texte(t["halt"], max: 24).trimmingCharacters(in: .whitespacesAndNewlines)
                if !h.isEmpty {
                    m.arret = h
                    let r = GardeFous.texte(t["resume"], max: 48).trimmingCharacters(in: .whitespacesAndNewlines)
                    if !r.isEmpty { m.reprise = r }
                    m.arretVers = GardeFous.reference(t["haltTo"])
                    m.repriseVers = GardeFous.reference(t["resumeTo"])
                }
            }
            m.provenances = Provenance.champ(t["src"])
            return m
        }
        let cn = (f["counters"]?.tableau ?? []).prefix(compteursMax)
        let cnIds = uniques(cn, "n")
        let compteurs: [Compteur] = zip(cn, cnIds).map { c, id in
            Compteur(id: id, libelle: GardeFous.texte(c["label"], max: 120),
                     pas: pasDe(c["step"]),
                     depart: Swift.max(0, Swift.min(1_000_000_000, GardeFous.arrondiJS(c["start"].nombreJS ?? 0))),
                     relance: GardeFous.reference(c["timerId"]) ?? "", court: court(c.objet ?? [:]), provenances: Provenance.champ(c["src"]))
        }

        // JALONS — après compteurs et excursions, seul point où leurs ids finaux existent.
        let compteursConnus = Set(compteurs.map(\.id))
        let ciblesExcursion = Set(excursions.map(\.cible))
        // Tous les blocs, décisions comprises : l'analyse du rythme de l'ACR porte un jalon.
        for i in blocs.indices {
            let src = bruts[i]["milestones"]?.tableau ?? []
            blocs[i].jalons = src.prefix(jalonsMax).compactMap { j -> Jalon? in
                guard let o = j.objet else { return nil }
                let mesure: Jalon.Mesure = o["at"]?.chaine == "count" ? .compte : .passage
                let n = GardeFous.arrondiJS(o["n"]?.nombreJS ?? 0)
                guard n >= 1 else { return nil }
                var compteur = ""
                if mesure == .compte, let c = o["counter"]?.chaine, compteursConnus.contains(c) { compteur = c }
                if mesure == .compte, compteur.isEmpty { return nil }
                let texte = GardeFous.texte(o["text"] ?? .null, max: 140)
                if texte.isEmpty { return nil }
                let go = o["go"]?.chaine.flatMap { ciblesExcursion.contains($0) ? $0 : nil } ?? ""
                return Jalon(mesure: mesure, n: Swift.min(99, n), compteur: compteur, texte: texte, renvoi: go)
            }
        }
        // Liens résolus : une référence pendante est retirée.
        let minuteursConnus = Set(minuteurs.map(\.id))
        for i in blocs.indices where blocs[i].minuteur.map({ !minuteursConnus.contains($0) }) ?? false { blocs[i].minuteur = nil }
        let blocsNonRevue = Set(blocs.filter { $0.nature != .revue }.map(\.id))
        for i in minuteurs.indices {
            if let c = minuteurs[i].arretVers, !blocsNonRevue.contains(c) { minuteurs[i].arretVers = nil }
            if let c = minuteurs[i].repriseVers, !blocsNonRevue.contains(c) { minuteurs[i].repriseVers = nil }
            if minuteurs[i].arretVers == nil { minuteurs[i].repriseVers = nil }
        }
        let revues = Dictionary(blocs.filter { $0.nature == .revue }.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        var aide = Aide(commun: commun, local: local, protocoleSource: source, items: pool, excursions: excursions,
                        minuteurs: minuteurs, compteurs: compteurs, depart: depart, blocs: blocs)
        aide.commun.sources = sources
        let reperes = Set(aide.items(role: .repere).map(\.id))
        for i in aide.items.indices {
            if let s = aide.items[i].lance, !minuteursConnus.contains(s) { aide.items[i].lance = nil }
            if let c = aide.items[i].compte, !compteursConnus.contains(c) { aide.items[i].compte = nil }
            if aide.items[i].lance != nil { aide.items[i].compte = nil }
            if let fr = aide.items[i].aPartirDe, !compteursConnus.contains(fr.compteur) { aide.items[i].aPartirDe = nil }
            if let r = aide.items[i].revue {
                if let b = revues[r] { aide.items[i].faire = GardeFous.texte(b.titre, max: 500); aide.items[i].attendu = "" }
                else { aide.items[i].revue = nil }
            }
            if let p = aide.items[i].repereLie, !reperes.contains(p) { aide.items[i].repereLie = nil }
        }
        aide.extra = inconnus(f, connus: clesAide)
        aide.resoudreImages()   // une aide écrite par une version d’avant se répare à l’ouverture (A2096)
        return aide
    }

    /// Un texte de ce contenu dépasse ce que la relecture garde : elle le coupe, l'import doit le dire (A2085). `x` : l'élément
    /// tel que le fichier le porte.
    public static func coupera(_ x: JSON) -> Bool {
        func long(_ v: JSON, _ max: Int) -> Bool { (v.chaine?.utf16.count ?? 0) > max }
        if long(x["body"], texteProtocoleMax) { return true }
        return (x["items"].tableau ?? []).contains { long($0["do"], 500) || long($0["expect"], 200) || long($0["note"], 500) }
    }

    // MARK: - Item

    /// `v4SanItem`.
    static func item(_ x: JSON) -> Item {
        let o = x.objet ?? [:]
        let lv = Swift.max(1, Swift.min(3, GardeFous.arrondiJS((o["level"]?.nombreJS).flatMap { $0 == 0 ? nil : $0 } ?? 1)))
        var it = Item(id: GardeFous.reference(o["id"] ?? .null) ?? Identifiant.nouveau("i"),
                      role: Role(rawValue: o["role"]?.chaine ?? "") ?? .faire,
                      faire: GardeFous.texte(o["do"] ?? .null, max: 500),
                      attendu: GardeFous.texte(o["expect"] ?? .null, max: 200),
                      niveau: Niveau(rawValue: lv) ?? .ordinaire,
                      memoire: (o["memory"] ?? .null).vraiJS, doubleControle: (o["dual"] ?? .null).vraiJS,
                      note: GardeFous.texte(o["note"] ?? .null, max: 500))
        if let s = GardeFous.reference(o["starts"] ?? .null) { it.lance = s }
        else if let c = GardeFous.reference(o["counts"] ?? .null) { it.compte = c }
        if let fr = o["from"]?.objet, let c = GardeFous.reference(fr["counter"] ?? .null) {
            let n = GardeFous.arrondiJS(fr["n"]?.nombreJS ?? 0)
            if n >= 1 { it.aPartirDe = Seuil(compteur: c, n: Swift.min(99, n)) }
        }
        if let r = o["repeat"]?.chaine, let rep = Repetition(rawValue: r) { it.repetition = rep }
        if it.repetition == .unPassageSurN {
            let e = GardeFous.arrondiJS(o["every"]?.nombreJS ?? 0)
            it.tousLes = Swift.max(2, Swift.min(9, e == 0 ? 2 : e))
        }
        if let r = GardeFous.reference(o["review"] ?? .null) { it.revue = r }
        if let q = GardeFous.reference(o["poso"] ?? .null) { it.repereLie = q }
        if it.role == .critere, let g = o["grp"]?.objet { it.groupe = regle(g) }
        it.provenances = Provenance.champ(o["src"])
        return it
    }

    /// `entryGrpSan` : jeu fermé, bornes.
    static func regle(_ g: [String: JSON]) -> RegleGroupe? {
        switch g["r"]?.chaine {
        case "tous": return .tous
        case "un": return .unSeul
        case "tranche": return .selonTranche
        case "n":
            let n = GardeFous.arrondiJS(g["n"]?.nombreJS ?? 0)
            return .auMoins(Swift.max(1, Swift.min(20, n == 0 ? 2 : n)))
        case "score":
            let s = GardeFous.texte(g["s"] ?? .null, max: 60).trimmingCharacters(in: .whitespacesAndNewlines)
            return .score(seuil: s.isEmpty ? nil : s)
        default: return nil
        }
    }

    // MARK: - Protocole

    public static func protocole(_ entree: JSON) -> Protocole {
        var p = sansPiege(entree).objet ?? [:]
        for (a, b) in renommages {
            if let v = p[a], p[b] == nil { p[b] = v }
            p[a] = nil
        }
        var commun = Migration.commun(p, prefixe: "p")
        commun.sources = GardeFous.textes(p["sources"] ?? .null, max: 500)
        var vus = Set<String>()
        let videos: [Video] = (p["videos"]?.tableau ?? []).compactMap(video).filter { vus.insert($0.id).inserted }.prefix(videosMax).map { $0 }
        var proto = Protocole(commun: commun, texte: GardeFous.texte(p["body"] ?? .null, max: texteProtocoleMax), videos: videos)
        proto.lignes = LigneSourcee.champ(p["lines"])
        proto.extra = inconnus(p, connus: clesProtocole)
        return proto
    }

    static func video(_ v: JSON) -> Video? {
        guard let o = v.objet, let id = GardeFous.reference(o["id"] ?? .null),
              let mime = o["mime"]?.chaine, let ext = typesVideo[mime] else { return nil }
        let nom = GardeFous.nomDeFichier(o["name"] ?? .null)
        var r = Video(id: id, nom: nom.isEmpty ? "video.\(ext)" : nom, taille: GardeFous.entier(o["size"] ?? .null, max: videoMax), mime: mime)
        if let s = o["scale"], !s.estNul { let sc = GardeFous.arrondiJS(s.nombreJS ?? 0); if [25, 33, 50, 66, 75].contains(sc) { r.echelle = sc } }
        let w = GardeFous.arrondiJS(o["w"]?.nombreJS ?? 0), h = GardeFous.arrondiJS(o["h"]?.nombreJS ?? 0)
        if w > 0, h > 0, w <= 20000, h <= 20000 { r.l = w; r.h = h }
        if let po = o["poster"]?.chaine, po.utf16.count <= 60000,
           po.hasPrefix("data:image/jpeg;base64,") || po.hasPrefix("data:image/webp;base64,") || po.hasPrefix("data:image/png;base64,"),
           let ok = GardeFous.image(.string(po)) { r.vignette = ok }
        let d = GardeFous.arrondiJS(o["dur"]?.nombreJS ?? 0)
        if (1...86400).contains(d) { r.duree = d }
        return r
    }

    // MARK: - Catégories

    public static func categories(_ j: JSON) -> [Categorie] {
        (sansPiege(j).tableau ?? []).prefix(400).map { c in
            Categorie(id: GardeFous.id(c["id"], prefixe: "c"), nom: GardeFous.texte(c["name"], max: 120),
                      couleur: GardeFous.couleur(c["color"]), bibliotheque: GardeFous.reference(c["library"]))
        }
    }

    // MARK: - Tronc commun (`sanitizeEntityCommon`)

    static func commun(_ x: [String: JSON], prefixe: String) -> Commun {
        let nul = JSON.null
        let ordre = x["order"]?.nombre.flatMap { $0.isFinite ? $0 : nil } ?? maintenantMs()
        var budget = budgetImages
        let images: [ImageJointe] = (x["images"]?.tableau ?? []).prefix(imagesMax).compactMap { im in
            guard let d = GardeFous.image(im["data"]) else { return nil }
            budget -= d.utf16.count
            guard budget >= 0 else { return nil }
            return ImageJointe(id: GardeFous.id(im["id"], prefixe: "i"), donnees: d, l: dimension(im["w"]), h: dimension(im["h"]),
                               legende: GardeFous.texte(im["caption"], max: 300), echelle: echelle(im["scale"]))
        }
        var presentes = Set(images.map(\.id))
        let attente: [ImageEnAttente] = (x["imgAttente"]?.tableau ?? []).prefix(imagesMax).compactMap { m in
            guard m.objet != nil else { return nil }
            let id = GardeFous.id(m["id"], prefixe: "i")
            guard presentes.insert(id).inserted else { return nil }
            let fp = m["fp"].chaine.flatMap { $0.wholeMatch(of: /[0-9a-z.]{1,40}/) != nil ? $0 : nil } ?? ""
            let mime = m["mime"].chaine.flatMap { typesImage.contains($0) ? $0 : nil } ?? "image/webp"
            return ImageEnAttente(id: id, l: dimension(m["w"]), h: dimension(m["h"]), legende: GardeFous.texte(m["caption"], max: 300),
                                  echelle: echelle(m["scale"]), mime: mime, taille: GardeFous.entier(m["size"], max: imageMaxOctets), empreinte: fp)
        }
        let docs: [Document] = (x["docs"]?.tableau ?? []).prefix(documentsMax).compactMap { a in
            guard a.objet != nil, let id = GardeFous.reference(a["id"]) else { return nil }
            var nom = GardeFous.nomDeFichier(a["name"])
            if nom.isEmpty { nom = "document.pdf" }
            if nom.range(of: ".pdf", options: [.caseInsensitive, .anchored, .backwards]) == nil {
                nom = GardeFous.texte(nom, max: 146) + ".pdf"
            }
            return Document(id: id, nom: nom, taille: GardeFous.entier(a["size"], max: pdfMax))
        }
        let statut: Statut = x["status"]?.chaine == "draft" ? .brouillon : (x["status"]?.chaine == "review" ? .aRelire : .validee)
        let valide = GardeFous.dateDeValidation(x["validatedAt"] ?? nul)
        let revoir = GardeFous.arrondiJS(x["reviewEvery"]?.nombreJS ?? 0)
        let modifie = x["updatedAt"]?.nombre.flatMap { $0.isFinite ? $0 : nil } ?? ordre
        return Commun(
            id: GardeFous.id(x["id"] ?? nul, prefixe: prefixe),
            titre: GardeFous.texte(x["title"] ?? nul, max: 300),
            discriminant: GardeFous.texte(x["discriminant"] ?? nul, max: 60),
            code: GardeFous.texte(x["code"] ?? nul, max: 40),
            categorie: GardeFous.reference(x["category"] ?? nul) ?? "",
            statut: statut,
            valideLe: valide.isEmpty ? GardeFous.texte(x["validatedAt"] ?? nul, max: 16) : valide,
            revoirTousLes: delaisRevision.contains(revoir) ? revoir : 24,
            ordre: ordre,
            images: images, imagesEnAttente: attente, documents: docs,
            liens: (x["links"]?.tableau ?? []).prefix(20).compactMap { $0.chaine }.filter { GardeFous.idSur($0) && !GardeFous.cleInterdite($0) },
            sources: [],
            modifiePar: GardeFous.texte(x["updatedBy"] ?? nul, max: 160),
            modifieLe: modifie,
            supprimeLe: x["deletedAt"]?.nombre.flatMap { $0.isFinite ? $0 : nil },
            proprietaire: GardeFous.reference(x["ownerId"] ?? nul),
            bibliotheque: GardeFous.reference(x["library"] ?? nul),
            parIA: x["ai"]?.booleen == true)
    }

    // MARK: - Outils

    /// `Math.max(1, Math.min(9999, Math.round(Number(step)) || 1))`.
    static func pasDe(_ v: JSON?) -> Int {
        let s = GardeFous.arrondiJS((v ?? .null).nombreJS ?? 0)
        return Swift.max(1, Swift.min(9999, s == 0 ? 1 : s))
    }

    static func maintenantMs() -> Double { (Date().timeIntervalSince1970 * 1000).rounded(.down) }
    static func dimension(_ v: JSON?) -> Int { GardeFous.entier(v ?? .null, max: 20000) }
    static func echelle(_ v: JSON?) -> Int {
        let n = GardeFous.arrondiJS((v ?? .null).nombreJS ?? .nan)
        return echelles.contains(n) ? n : 100
    }
    static func court(_ o: [String: JSON]) -> String? {
        let v = GardeFous.texte(o["short"] ?? .null, max: 24).trimmingCharacters(in: .whitespacesAndNewlines)
        return v.isEmpty ? nil : v
    }

    /// `sansPiege` : retire récursivement les clés `toString` et `valueOf` (A1113).
    static func sansPiege(_ j: JSON, profondeur: Int = 0) -> JSON {
        guard profondeur <= 40 else { return j }
        switch j {
        case .array(let a): return .array(a.map { sansPiege($0, profondeur: profondeur + 1) })
        case .object(let o):
            var r: [String: JSON] = [:]
            for (k, v) in o where k != "toString" && k != "valueOf" { r[k] = sansPiege(v, profondeur: profondeur + 1) }
            return .object(r)
        default: return j
        }
    }

    // A695 — les clés inconnues passent, mais bornées.
    static let inconnusMaxCles = 16, inconnusMaxCar = 2000
    static let clesBloc: Set<String> = ["id", "kind", "title", "phase", "image", "imageW", "imageH", "imageRef", "items", "next", "nextLbl",
                                        "timer", "milestones", "question", "options", "steps", "type", "src"]
    static let clesCommunes: Set<String> = ["id", "title", "discriminant", "code", "category", "status", "validatedAt", "reviewEvery",
                                            "order", "images", "imgAttente", "docs", "links", "sources", "updatedBy", "updatedAt",
                                            "deletedAt", "ownerId", "library", "ai", "dirty", "v", "kind"]
    static let clesAide: Set<String> = clesCommunes.union(["local", "srcP", "items", "excursions", "timers", "counters", "start", "blocks",
                                                           "steps", "confirmation", "verify", "notForget", "differentials", "posology", "body"])
        .union(renommages.map(\.0))
    static let clesProtocole: Set<String> = clesCommunes.union(["body", "videos", "lines", "local", "excursions", "timers", "counters", "items", "blocks"])
        .union(renommages.map(\.0))

    static func inconnus(_ o: [String: JSON], connus: Set<String>) -> [String: JSON] {
        var r: [String: JSON] = [:]
        var n = 0
        for k in o.keys.sorted() where !connus.contains(k) {
            guard GardeFous.idSur(k), !GardeFous.cleInterdite(k), let v = o[k], v.tailleSerialisee <= inconnusMaxCar else { continue }
            n += 1
            if n > inconnusMaxCles { break }
            r[k] = v
        }
        return r
    }
}

extension Optional where Wrapped == JSON {
    var texteJS: String { (self ?? .null).texteJS }
    var nombreJS: Double? { (self ?? .null).nombreJS }
    var chaine: String? { self?.chaine }
    var vraiJS: Bool { (self ?? .null).vraiJS }
    subscript(_ k: String) -> JSON { (self ?? .null)[k] }
}

extension JSON {
    /// `!!x` de JavaScript.
    var vraiJS: Bool {
        switch self {
        case .null: return false
        case .bool(let b): return b
        case .number(let n): return n != 0 && !n.isNaN
        case .string(let s): return !s.isEmpty
        case .array, .object: return true
        }
    }
}
