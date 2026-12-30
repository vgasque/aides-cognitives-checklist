import Foundation
import Testing
@testable import AidesModele

/// L'échange d'annotations entre la PWA et l'app, dans les deux sens, pour un PDF et pour une image de protocole
/// (`natif/outils/vecteurs-annotations-croisees.mjs`). `AC_CROISE=1` réécrit ce que l'app envoie, que la PWA lit ensuite.
@Suite struct AnnotationsCroiseesTests {
    typealias T = AnnotationsTests
    static let dossier = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
    static func lire(_ n: String) -> JSON { (try? Data(contentsOf: dossier.appendingPathComponent(n))).flatMap { JSON.lire($0) } ?? .null }

    static func place(_ st: EtatAnnotations, _ W: Double, _ H: Double) -> [(String, [Double])] {
        st.vives.filter { $0.t != "rep" }.sorted { $0.id < $1.id }.map { x in
            let b = Annotations.boite(x)
            return (x.id, [b[0] / W, (H - b[3]) / H, b[2] / W, (H - b[1]) / H])
        }
    }
    static func memePlace(_ st: EtatAnnotations, _ W: Double, _ H: Double, _ j: JSON) -> Bool {
        let a = place(st, W, H), b = j.tableau ?? []
        // La PWA arrondit au centième de point avant de diviser.
        return a.count == b.count && zip(a, b).allSatisfy { x, y in
            x.0 == y.tableau?[0].chaine && zip(x.1, y.tableau!.dropFirst()).allSatisfy { abs($0 - $1.nombre!) < 0.02 / min(W, H) }
        }
    }
    static func vues(_ st: EtatAnnotations, image: Bool, lib: String?, fp: String?) -> [String] {
        (image ? st.vues(image: lib) : st.vuesIci(fp)).map(\.id).sorted()
    }

    @Test("Ce que la PWA pose se lit dans l'app, à la même place, avec son histoire") func deLaPWA() {
        let cas = Self.lire("vecteurs-annotations-croisees.json")["sens1"].tableau ?? []
        #expect(cas.count == 2)
        for c in cas {
            let nom = c["nom"].chaine!, image = nom == "image", fp = c["fp"].chaine!
            // Le même fichier d'état : rien ne se perd, ni tombe ni histoire, et « annuler » rend le geste.
            var garde = EtatAnnotations.lu(c["garde"])
            #expect(T.proche(garde.json, c["garde"]), "\(nom) : l'état gardé")
            #expect(garde.h.count > 10)
            let n = garde.vives.count
            garde.annuler(ts: 1_767_000_100_000)
            #expect(garde.vives.count == n + 1, "\(nom) : la suppression s'annule")
            // Par le serveur, sur un autre appareil.
            let rows = T.lignes(c["rows"])
            var st = EtatAnnotations()
            st.fusion(rows)
            #expect(T.proche(st.json, c["relu"]), "\(nom) : les lignes du serveur")
            #expect(Set(st.vives.map(\.t)).isSuperset(of: ["pen", "mk", "rect", "ell", "line", "arr", "txt", "note", "rep", "img", "stp"]))
            #expect(Self.vues(st, image: image, lib: "L1", fp: fp) == (c["vues"].tableau ?? []).map { $0.chaine! })
            #expect(Self.vues(st, image: image, lib: "L9", fp: "autrefichier") == (c["ailleursLib"].tableau ?? []).map { $0.chaine! })
            #expect(Self.memePlace(st, c["W"].nombre!, c["H"].nombre!, c["place"]), "\(nom) : la place")
        }
    }

    struct Pose {
        let nom: String, att: String, w: Double, h: Double, f: String?, fp: String
        var st = EtatAnnotations(), t = 1_767_100_000_000.0, k = 0
        mutating func faire(_ c: [GesteAnnotation.Changement]) {
            t += 1500
            st.faire(c, ts: t); st.sale(GesteAnnotation(t: t, c: c), ts: t)
        }
        @discardableResult mutating func pose(_ type: String, c: String = "jaune", w: Int = 1, lib: String? = nil, _ regle: (inout Annotation) -> Void) -> Annotation {
            k += 1
            var x = Annotation(id: "\(nom.prefix(1))n\(k)", t: type, p: nom == "image" ? 0 : 2, c: c, w: w, at: t)
            x.by = "moi"; x.f = f; x.s = lib
            regle(&x)
            faire([.init(id: x.id, b: nil, x: x)])
            return x
        }
        mutating func tout() {
            let trait = pose("pen", c: "rouge") { $0.ps = [Annotations.simplifier([10, 10, 50.123, 60.456, 90.5, 20], 0.5)] }
            pose("mk", w: 2, lib: "L1") { $0.ps = [[100, 100, 300, 100]] }
            for g in ["rect", "ell", "line", "arr"] { pose(g, c: "bleu", lib: g == "ell" ? "L1" : nil) { $0.g = Annotations.contrainte(g, [20, 30], [220.4, 120.6]) } }
            let texte = pose("txt", c: "noir", lib: "L1") { $0.pt = 18; $0.r = [40, 200, 240, 260]; $0.tx = "Voie IO « tibia »\nœdème : à refaire" }
            let note = pose("note", lib: "L1") { $0.r = [300, 300, 318, 318]; $0.tx = "Repère à 2 cm ?" }
            pose("rep", lib: "L1") { $0.pa = note.id; $0.tx = "Oui, sous la tubérosité" }
            pose("img") { $0.r = [400, 50, 500, 110]; $0.im = "data:image/png;base64,iVBORw0KGgo=" }
            pose("stp", c: "rouge", lib: "L1") { $0.r = [420, 380, 560, 420]; $0.tx = "Validé le 29/12/2025" }
            pose("pen") { $0.sg = true; $0.ps = SignatureTracee(ps: [[0, 0, 40, 30, 80, 5]], w: 80, h: 30)!.traits(x: 30, y: 420, largeur: 120) }
            if f != nil { for g in ["hl", "ul", "st"] { pose(g) { $0.q = [10, 720, 90, 720, 10, 708, 90, 708]; $0.qt = "Adrénaline" } } }
            faire([.init(id: trait.id, b: trait, x: Annotations.deplacer(trait, 12.345, -4.2))])
            var t2 = texte; t2.tx = "Voie IO"; t2.pt = 24
            faire([.init(id: texte.id, b: texte, x: t2)])
            let jetee = pose("line") { $0.g = [0, 0, 60, 60] }
            faire([.init(id: jetee.id, b: jetee, x: nil)])
        }
        var envoi: JSON {
            let e = st.envoi(att: att, moi: "moi") { $0 == "L1" ? "editor" : nil }
            let rows: [JSON] = e.rows.map { r in
                ["id": .string(r.id), "lib": r.library.map(JSON.string) ?? .null, "owner": "moi", "author": r.library == nil ? .null : "moi@exemple.fr",
                 "del": .bool(r.deleted), "at": .number(st.d[r.id]!), "data": r.data]
            }
            return ["nom": .string(nom), "att": .string(att), "w": .number(w), "h": .number(h), "fp": .string(fp), "garde": st.json, "rows": .array(rows)]
        }
    }
    static func natives() -> [JSON] {
        [Pose(nom: "image", att: "i-photo1", w: 4032, h: 3024, f: nil, fp: "@L1"),
         Pose(nom: "pdf", att: "doc1", w: 595, h: 842, f: "abcdef0123456789", fp: "abcdef0123456789")].map { p in
            var q = p; q.tout(); return q.envoi
        }
    }

    @Test("Ce que l'app pose se lit dans la PWA, à la même place, et en revient inchangé") func versLaPWA() throws {
        let natives = Self.natives()
        if ProcessInfo.processInfo.environment["AC_CROISE"] != nil {
            try JSON.array(natives).ecrire().write(to: Self.dossier.appendingPathComponent("annotations-natives.json"))
            return
        }
        // Ce que la PWA a lu est bien ce que l'app envoie AUJOURD'HUI : sinon le vecteur est périmé, à refaire.
        #expect(T.proche(Self.lire("annotations-natives.json"), .array(natives)), "annotations-natives.json est à réécrire")
        let relus = Self.lire("vecteurs-annotations-croisees.json")["sens2"].tableau ?? []
        #expect(relus.count == 2)
        for (c, pwa) in zip(natives, relus) {
            let nom = c["nom"].chaine!, image = nom == "image"
            let rows = T.lignes(c["rows"])
            #expect(T.proche(pwa["norm"], c["garde"]), "\(nom) : la PWA garde tout l'état")
            var st = EtatAnnotations()
            #expect(Double(st.fusion(rows)) == pwa["n"].nombre, "\(nom)")
            #expect(T.proche(st.json, pwa["st"]), "\(nom) : la PWA lit chaque ligne comme l'app")
            #expect(Self.vues(st, image: image, lib: "L1", fp: c["fp"].chaine) == (pwa["vues"].tableau ?? []).map { $0.chaine! })
            #expect(Self.memePlace(st, 600, image ? 600 * c["h"].nombre! / c["w"].nombre! : 849, pwa["place"]), "\(nom) : la place")
            // Renvoyée par la PWA, chaque ligne porte les mêmes données : un aller-retour n'use rien.
            let renvoi = Dictionary(uniqueKeysWithValues: (pwa["renvoi"].tableau ?? []).map { ($0["id"].chaine!, $0) })
            for r in rows where !r.del {
                #expect(renvoi[r.id].map { T.proche($0["data"], r.data) && $0["library_id"].chaine == r.lib } == true, "\(nom) \(r.id)")
            }
        }
    }
}
