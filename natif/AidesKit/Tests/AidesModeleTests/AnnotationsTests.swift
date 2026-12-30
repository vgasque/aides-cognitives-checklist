import Foundation
import Testing
@testable import AidesModele

/// Les annotations d'un PDF comparées à la PWA (`natif/outils/vecteurs-annotations.mjs`).
@Suite struct AnnotationsTests {
    nonisolated(unsafe) static let v: JSON = {
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("vecteurs-annotations.json")
        return JSON.lire(try! Data(contentsOf: url))!
    }()
    static func k(_ c: String) -> [JSON] { v[c].tableau ?? [] }

    /// Égalité de deux valeurs JSON, les nombres à 1e-9 près (hypot, cos et sin ne rendent pas toujours le même dernier bit).
    static func proche(_ a: JSON, _ b: JSON) -> Bool {
        switch (a, b) {
        case (.number(let x), .null), (.null, .number(let x)): return !x.isFinite
        case (.number(let x), .number(let y)): return abs(x - y) <= 1e-9 * max(1, abs(x), abs(y))
        case (.array(let x), .array(let y)): return x.count == y.count && zip(x, y).allSatisfy { proche($0, $1) }
        case (.object(let x), .object(let y)):
            let kx = x.filter { !$0.value.estNul }, ky = y.filter { !$0.value.estNul }
            return Set(kx.keys) == Set(ky.keys) && kx.allSatisfy { proche($0.value, ky[$0.key]!) }
        default: return a == b
        }
    }
    static func ann(_ j: JSON) -> Annotation { Annotation.lue(j)! }
    static func lu(_ j: JSON) -> JSON { Annotation.lue(j)?.json ?? .null }
    static func nums(_ j: JSON) -> [Double] { (j.tableau ?? []).map { $0.nombre! } }
    static func n(_ a: [Double]) -> JSON { .array(a.map { .number($0) }) }

    @Test func laLectureBorne() {
        for (x, attendu) in zip(Self.k("lus"), Self.k("clean")) {
            #expect(Self.proche(Annotation.lue(x)?.json ?? .null, attendu), "\(x)")
        }
    }

    @Test func lHistoireSeRejoueEtSEnregistre() {
        let im = "data:image/png;base64,iVBORw0KGgo="
        var A = Annotation(id: "h1", t: "pen", p: 0, c: "rouge", at: 1); A.ps = [[0, 0, 10, 10]]
        var B = Annotation(id: "h2", t: "img", p: 1, at: 2); B.r = [0, 0, 20, 20]; B.im = im
        var st = EtatAnnotations(), etapes: [JSON] = []
        st.faire([.init(id: "h1", b: nil, x: A)], ts: 10); etapes.append(st.json)
        st.faire([.init(id: "h2", b: nil, x: B)], ts: 20); etapes.append(st.json)
        st.faire([.init(id: "h2", b: B, x: Annotations.deplacer(B, 5, 5))], ts: 30); etapes.append(st.json)
        st.faire([.init(id: "h1", b: A, x: nil)], ts: 40); etapes.append(st.json)
        st.annuler(ts: 50); etapes.append(st.json)
        st.annuler(ts: 60); etapes.append(st.json)
        st.retablir(ts: 70); etapes.append(st.json)
        st.faire([.init(id: "h1", b: A, x: nil)], ts: 80); etapes.append(st.json)
        st.h = []; st.r = []; etapes.append(st.json)
        st.d = ["h1": 90]; st.pourMoi = true; etapes.append(st.json)
        for (i, (e, attendu)) in zip(etapes, Self.k("histoire")).enumerated() { #expect(Self.proche(e, attendu), "étape \(i)") }
        for (raw, attendu) in zip(Self.k("raws"), Self.k("norm")) {
            #expect(Self.proche(EtatAnnotations.lu(raw).json, attendu), "\(raw)")
        }
    }

    static func lignes(_ j: JSON) -> [LigneAnnotation] {
        (j.tableau ?? []).map { r in
            LigneAnnotation(id: r["id"].chaine ?? "", lib: r["lib"].chaine, owner: r["owner"].chaine, author: r["author"].chaine,
                            del: r["del"].booleen ?? false, at: r["at"].nombre ?? 0, data: r["data"])
        }
    }
    static func base() -> EtatAnnotations {
        var st = EtatAnnotations.lu(["v": 1, "a": ["f1": ["id": "f1", "t": "pen", "p": 0, "ps": [[0, 0, 1, 1]], "at": 1],
                                                    "f2": ["id": "f2", "t": "note", "p": 0, "r": [0, 0, 18, 18], "tx": "n", "s": "L1", "by": "u2"]]])
        st.d = ["f1": 500]
        return st
    }

    @Test func laFusionEtCeQuiArrive() {
        for c in Self.k("fusions") {
            var st = Self.base()
            let rows = Self.lignes(c["rows"])
            let n = st.fusion(rows)
            #expect(Double(n) == c["n"].nombre, "\(c["rows"])")
            #expect(Self.proche(st.json, c["st"]), "\(c["rows"])")
            let nv = st.neuves(rows, avant: ["f1"], moi: "u3")
            #expect(Double(nv.a) == c["neuves"]["a"].nombre && Double(nv.r) == c["neuves"]["r"].nombre)
        }
    }

    @Test func lEnvoi() {
        var st = EtatAnnotations.lu(["v": 1, "a": [
            "e1": ["id": "e1", "t": "pen", "p": 0, "ps": [[0, 0]]],
            "e2": ["id": "e2", "t": "pen", "p": 0, "ps": [[0, 0]], "s": "L1", "by": "moi"],
            "e3": ["id": "e3", "t": "pen", "p": 0, "ps": [[0, 0]], "s": "L1", "by": "autre", "del": 9],
            "e4": ["id": "e4", "t": "rep", "p": 0, "pa": "e9", "tx": "r", "s": "L2", "by": "moi"],
            "e5": ["id": "e5", "t": "pen", "p": 0, "ps": [[0, 0]], "by": "autre"],
            "e6": ["id": "e6", "t": "pen", "p": 0, "ps": [[0, 0]], "s": "L2", "by": "moi"]]])
        st.d = ["e1": 1767000000000, "e2": 1767000000500, "e3": 1767000001000, "e4": 1767000002000, "e5": 3, "e6": 4, "e7": 5]
        for c in Self.k("envois") {
            let roles = c["roles"].objet ?? [:]
            let r = st.envoi(att: "att1", moi: "moi") { roles[$0]?.chaine }
            let attendu = (c["rows"].tableau ?? []).sorted { $0["id"].chaine! < $1["id"].chaine! }
            #expect(r.rows.count == attendu.count)
            for (x, y) in zip(r.rows, attendu) {
                #expect(x.id == y["id"].chaine && x.att == y["att_id"].chaine && x.library == y["library_id"].chaine)
                #expect(Self.proche(x.data, y["data"]) && x.deleted == y["deleted"].booleen && x.updatedAt == y["updated_at"].chaine, "\(x.id)")
            }
            #expect(r.drop == (c["drop"].tableau ?? []).map { $0.chaine! })
        }
    }

    @Test func lesDroitsLeFilEtLaListe() {
        for c in Self.k("droits") {
            var o = c["x"].objet!; o["id"] = "d"; o["p"] = 0
            switch o["t"] { case "rep": o["pa"] = "n"; o["tx"] = "r"; default: o["ps"] = [[0, 0]] }
            let x = Self.ann(.object(o)), roles = c["roles"].objet ?? [:]
            let d = Annotations.droit(x, moi: "moi") { roles[$0]?.chaine }
            #expect(d.modifier == c["d"]["mod"].booleen && d.supprimer == c["d"]["sup"].booleen, "\(c)")
        }
        let st = EtatAnnotations.lu(["v": 1, "a": [
            "n1": ["id": "n1", "t": "note", "p": 1, "r": [10, 700, 28, 718], "tx": "note"],
            "r1": ["id": "r1", "t": "rep", "p": 1, "pa": "n1", "tx": "b", "at": 20],
            "r2": ["id": "r2", "t": "rep", "p": 1, "pa": "n1", "tx": "a", "at": 10],
            "r3": ["id": "r3", "t": "rep", "p": 1, "pa": "n1", "tx": "c", "at": 10, "del": 3],
            "l1": ["id": "l1", "t": "pen", "p": 0, "ps": [[0, 100, 10, 200]], "by": "autre"],
            "l2": ["id": "l2", "t": "rect", "p": 0, "g": [0, 300, 50, 350], "s": "L"],
            "l3": ["id": "l3", "t": "hl", "p": 1, "q": [0, 800, 10, 800, 0, 790, 10, 790], "f": "ancienfp1"],
            "l4": ["id": "l4", "t": "txt", "p": 0, "r": [0, 300, 40, 320], "tx": "x", "by": "moi"]]])
        #expect(st.fil("n1").map(\.id) == Self.k("fil").map { $0.chaine! })
        for f in EtatAnnotations.Filtre.allCases {
            for fp in [nil, "nouveaufp"] as [String?] {
                let L = st.liste(f, moi: "moi", fp: fp).map { JSON.array([.string($0.x.id), .number(Double($0.p)), .number($0.y), .number(Double($0.n))]) }
                #expect(Self.proche(.array(L), Self.v["listes"]["\(f.rawValue):\(fp ?? "null")"]), "\(f) \(fp ?? "-")")
            }
        }
        #expect([st.ailleurs(nil), st.ailleurs("nouveaufp"), st.ailleurs("ancienfp1")].map(Double.init) == Self.k("ailleurs").map { $0.nombre! })
    }

    @Test func laGeometrie() {
        let pts = Self.k("pts").map(Self.nums)
        for c in Self.k("geo") {
            let x = Self.ann(c["x"]), nom = x.id
            #expect(Self.proche(Self.n(Annotations.boite(x)), c["box"]), "box \(nom)")
            #expect(Self.proche(Self.n(Annotations.boiteNue(x)), c["boite"]), "boite \(nom)")
            #expect(Annotations.sorte(x)?.rawValue == c["sorte"].chaine, "sorte \(nom)")
            for (pt, h) in zip(pts, c["hit"].tableau!) {
                #expect(Annotations.touche(x, pt[0], pt[1], tol: 2) == h[0].booleen && Annotations.touche(x, pt[0], pt[1], tol: 2, plein: true) == h[1].booleen, "hit \(nom) \(pt)")
            }
            #expect(Self.proche(Self.lu(Annotations.deplacer(x, 3, -4).json), Self.lu(c["move"])), "move \(nom)")
            func pj(_ L: [Annotations.Poignee]) -> JSON { .array(L.map { ["h": .string($0.h), "x": .number($0.x), "y": .number($0.y)] }) }
            #expect(Self.proche(pj(Annotations.poignees(x)), c["poignees"]) && Self.proche(pj(Annotations.poignees(x, cotes: true)), c["cotes"]), "poignées \(nom)")
            if x.t == "arr" { #expect(Self.proche(.array(Annotations.tete(x).map(Self.n)), c["tete"])) }
        }
        let G = Self.k("G").map(Self.ann)
        for c in Self.k("redim") {
            let x = G[Int(c["i"].nombre!)], y = Annotations.redimensionner(x, c["h"].chaine!, Self.nums(c["pt"]), maj: c["maj"].booleen!)
            #expect(Self.proche(Self.lu(y.json), Self.lu(c["y"])), "redim \(x.id) \(c["h"]) \(c["pt"]) \(c["maj"])")
            #expect(Annotations.motRedim(x, y) == c["mot"].chaine, "mot \(x.id) \(c["h"])")
        }
        for c in Self.k("formes") {
            let t = Self.nums(c["t"])
            #expect(Self.proche(Annotations.droite(t, tol: 2).map(Self.n) ?? .null, c["droite"]), "droite \(t)")
            let f = Annotations.forme(t, tol: 2)
            #expect(Self.proche(f.map { ["t": .string($0.t), "g": Self.n($0.g)] } ?? .null, c["forme"]), "forme \(t)")
            #expect(Self.proche(Self.n(Annotations.simplifier(t, 30)), c["simple"]))
        }
        for c in Self.k("contraintes") {
            #expect(Self.proche(Self.n(Annotations.contrainte(c["t"].chaine!, [5, 5], Self.nums(c["pt"]))), c["g"]), "\(c)")
        }
        for c in Self.k("coupes") { #expect(Annotations.couper(c[0].chaine!, 12) == c[1].tableau!.map { $0.chaine! }, "\(c[0])") }
        for c in Self.k("tours") { #expect(Self.proche(Self.n(Annotations.tour([1, 2, 0, -3], Int(c[0].nombre!))), c[1])) }
        for c in Self.k("neuvesTxt") { #expect(Annotations.neuvesTexte(Int(c[0].nombre!), Int(c[1].nombre!)) == c[2].chaine) }
    }

    @Test func leTexteDuDocument() {
        let runs = Self.k("runs").map { r in
            MorceauTexte(x: r["x"].nombre!, y: r["y"].nombre!, w: r["w"].nombre!, h: r["h"].nombre!, n: Int(r["n"].nombre!), str: r["str"].chaine!)
        }
        let fr: (Int, Int) -> Double = { i, k in runs[i].n != 0 ? Double(k) / Double(runs[i].n) : 0 }
        func pt(_ j: JSON) -> PointTexte { PointTexte(i: Int(j["i"].nombre!), k: Int(j["k"].nombre!)) }
        func pj(_ p: PointTexte) -> JSON { ["i": .number(Double(p.i)), "k": .number(Double(p.k))] }
        for c in Self.k("texte") {
            let q = Annotations.quads(runs, pt(c["a"]), pt(c["b"]), fr)
            #expect(Self.proche(Self.n(q), c["q"]), "quads \(c["a"]) \(c["b"])")
            #expect(Annotations.passage(runs, pt(c["a"]), pt(c["b"])) == c["t"].chaine, "passage")
            let bo = Annotations.bouts(runs, fr, q)
            #expect(Self.proche(bo.map { ["a": pj($0.a), "b": pj($0.b)] } ?? .null, c["bouts"]), "bouts")
        }
        for c in Self.k("sous") {
            let p = Self.nums(c[0]), r = Annotations.morceauSous(runs, p[0], p[1])
            #expect(Double(r.i) == c[1]["i"].nombre && Self.proche(.number(r.d), c[1]["d"]))
        }
        let et = Self.k("etendre"), base = et.last!
        let x = Self.ann(base["x"]), bo = Annotations.bouts(runs, fr, x.q!)
        for c in et.dropLast() {
            let y = Annotations.etendre(runs, fr, x, bo, c["h"].chaine!, Self.nums(c["pt"]))
            #expect(Self.proche(y.json, c["y"]), "étendre \(c["h"]) \(c["pt"])")
        }
        for c in Self.k("mots") {
            #expect(Double(Annotations.bordDuMot(c[0].chaine!, Int(c[1].nombre!), fin: c[2].booleen!)) == c[3].nombre)
        }
    }
}

fileprivate extension JSON {
    subscript(_ i: Int) -> JSON { if let a = tableau, i < a.count { return a[i] }; return .null }
}

@Suite struct EmpreinteTests {
    @Test func commePdfJs() {
        #expect(Annotations.hexa(Annotations.md5([])) == "d41d8cd98f00b204e9800998ecf8427e")
        #expect(Annotations.hexa(Annotations.md5(Array("abc".utf8))) == "900150983cd24fb0d6963f7d28e17f72")
        let long = Array(String(repeating: "0123456789", count: 8).utf8)
        #expect(Annotations.hexa(Annotations.md5(long)) == "0faef1f4cb01d560d59016a2d5e91da6")
        let id: [UInt8] = [0xde, 0xad, 0xbe, 0xef] + [UInt8](repeating: 1, count: 12)
        #expect(Annotations.empreinte(identifiant: id, debut: Data()) == "deadbeef010101010101010101010101")
        // un identifiant nul ou de mauvaise longueur : le MD5 des 1 024 premiers octets
        let d = Data((0..<3000).map { UInt8($0 % 251) })
        let attendu = Annotations.hexa(Annotations.md5(Array(d.prefix(1024))))
        #expect(Annotations.empreinte(identifiant: [UInt8](repeating: 0, count: 16), debut: d) == attendu)
        #expect(Annotations.empreinte(identifiant: [1, 2], debut: d) == attendu)
        #expect(Annotation.empreinte(attendu))
    }

    @Test("La signature : lue, bornée, posée au coin demandé, l'axe des y retourné")
    func signature() throws {
        let s = try #require(SignatureTracee(["ps": [[10, 20, 110, 70]], "w": 200, "h": 100]))
        #expect(SignatureTracee(s.json) == s)
        #expect(SignatureTracee(["ps": [[1, 2, 3]], "w": 200, "h": 100]) == nil)
        #expect(SignatureTracee(["ps": [], "w": 200, "h": 100]) == nil)
        let r = s.rognee
        #expect(r.w == 100 && r.h == 50)
        #expect(r.traits(x: 50, y: 300, largeur: 200) == [[50, 300, 250, 200]])
    }
}
