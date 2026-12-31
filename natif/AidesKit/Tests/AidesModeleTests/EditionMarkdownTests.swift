import Foundation
import Testing
@testable import AidesModele

/// Les gestes de l'éditeur de protocole comparés à la PWA (`natif/outils/vecteurs-md-edition.mjs`).
@Suite struct EditionMarkdownTests {
    nonisolated(unsafe) static let v: [String: Any] = {
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("vecteurs-md-edition.json")
        return try! JSONSerialization.jsonObject(with: Data(contentsOf: url)) as! [String: Any]
    }()
    static func cas(_ k: String) -> [[String: Any]] { v[k] as! [[String: Any]] }
    static func saisie(_ x: Any?) -> Saisie? {
        guard let o = x as? [String: Any] else { return nil }
        return Saisie(texte: o["v"] as! String, a: o["a"] as! Int, b: o["b"] as! Int)
    }

    @Test func lesGestesDansLeChamp() {
        for c in Self.cas("champ") {
            let e = c["entree"] as! [Any]
            let t = e[0] as! String, a = e[1] as! Int, b = e[2] as! Int, op = e[3] as! String, arg = e[4] as? String
            let r: Saisie?
            switch op {
            case "wrap": r = EditionMarkdown.entourer(t, a, b, marque: arg!)
            case "blk": r = EditionMarkdown.typeBloc(t, a, b, EditionMarkdown.TypeBloc(rawValue: arg!)!)
            case "callout": r = EditionMarkdown.encadre(t, a, b, mot: arg!)
            case "prefix": r = EditionMarkdown.prefixer(t, a, b, arg!)
            default: r = EditionMarkdown.entree(t, a, b)
            }
            #expect(r == Self.saisie(c["sortie"]), "\(op) « \(t) » [\(a),\(b)]")
        }
    }

    /// Gras puis italique, puis chacun retiré, dans les deux ordres : aucun quatrième astérisque (essai iPhone, 31/12).
    @Test func grasEtItaliqueSeRetirentChacun() {
        typealias E = EditionMarkdown
        #expect(E.entourer("un ***mot*** là", 6, 9, marque: "*") == Saisie(texte: "un **mot** là", a: 5, b: 8))
        #expect(E.entourer("un ***mot*** là", 6, 9, marque: "**") == Saisie(texte: "un *mot* là", a: 4, b: 7))
        #expect(E.entourer("un **mot** là", 5, 8, marque: "*").texte == "un ***mot*** là")
        #expect(E.entourer("un *mot* là", 4, 7, marque: "**").texte == "un ***mot*** là")
        // Les marques dans la sélection.
        #expect(E.entourer("***mot***", 0, 9, marque: "*").texte == "**mot**")
        #expect(E.entourer("**mot**", 0, 7, marque: "*").texte == "***mot***")
    }

    @Test func niveauEtDeplacement() {
        for c in Self.cas("niveau") {
            let e = c["entree"] as! [Any]
            let r = EditionMarkdown.niveau(e[0] as! String, e[1] as! Int, e[2] as! Int, sortir: e[3] as! Bool)
            #expect(r == Self.saisie(c["sortie"]), "niveau \(e)")
        }
        for c in Self.cas("deplacer") {
            let e = c["entree"] as! [Any]
            let r = EditionMarkdown.deplacer(e[0] as! String, e[1] as! Int, e[2] as! Int, e[3] as! Int)
            #expect(r == Self.saisie(c["sortie"]), "déplacer \(e)")
        }
    }

    @Test func tableaux() {
        for c in Self.cas("tableau") {
            let e = c["entree"] as! [Any]
            let t = EditionMarkdown.tableau(e[0] as! String, a: e[1] as! Int)
            guard let o = c["sortie"] as? [String: Any] else { #expect(t == nil, "\(e)"); continue }
            guard let t else { Issue.record("tableau attendu : \(e)"); continue }
            #expect(t.de == o["from"] as! Int && t.a == o["to"] as! Int, "\(e)")
            #expect(t.tete == o["head"] as! [String] && t.alignements == o["align"] as! [String], "\(e)")
            #expect(t.rangees == o["rows"] as! [[String]], "\(e)")
            #expect(t.avecTete == o["hh"] as! Bool && t.colonneTete == o["hc"] as! Bool, "\(e)")
            #expect(t.largeurs == o["cw"] as? [Int], "\(e)")
            #expect(EditionMarkdown.markdown(t) == c["md"] as! String, "\(e)")
        }
        for c in Self.cas("tableauNeuf") {
            let o = c["entree"] as! [String: Any]
            let t = EditionMarkdown.Tableau(tete: o["head"] as! [String], alignements: o["align"] as! [String], rangees: o["rows"] as! [[String]],
                                            avecTete: o["hh"] as! Bool, colonneTete: o["hc"] as! Bool, largeurs: o["cw"] as? [Int])
            #expect(EditionMarkdown.markdown(t) == c["md"] as! String)
        }
        for c in Self.cas("larges") {
            let r = EditionMarkdown.tableauxLarges(c["entree"] as! String)
            let att = (c["sortie"] as! [[String: Int]]).map { ($0["ln"]!, $0["n"]!) }
            #expect(r.map(\.ln) == att.map(\.0) && r.map(\.n) == att.map(\.1))
            #expect(EditionMarkdown.texteLarges(r) == c["txt"] as! String)
        }
        for c in Self.cas("parts") {
            let e = c["entree"] as! [Any]
            #expect(EditionMarkdown.parts(e[0] as? [Int], e[1] as! Int) == c["sortie"] as? [Int], "\(e)")
        }
    }

    @Test func grilleDImages() {
        for c in Self.cas("grille") {
            let e = c["entree"] as! [Any]
            let r = EditionMarkdown.grille(e[0] as! String, colonnes: e[1] as! Int)
            guard let o = c["sortie"] as? [String: Any] else { #expect(r == nil); continue }
            #expect(r?.md == o["md"] as? String && r?.images == o["k"] as? Int && r?.rangees == o["rows"] as? Int, "\(e)")
        }
        for x in Self.v["grilleN"] as! [[Int]] { #expect(EditionMarkdown.colonnesConseillees(x[0]) == x[1]) }
    }

    static func compare(_ r: [EditionMarkdown.Point], _ att: [[String: Any]], _ ctx: String) {
        #expect(r.count == att.count, "\(ctx) : \(r.map(\.cible)) ≠ \(att.map { $0["cible"]! })")
        for (p, o) in zip(r, att) {
            #expect(p.genre == o["k"] as! String && p.ln == o["ln"] as! Int && p.cible == o["cible"] as! String && p.detail == o["sub"] as! String, "\(ctx) \(p)")
            #expect(p.de == o["from"] as! Int && p.a == o["to"] as! Int && p.avant == o["was"] as! String, "\(ctx) \(p)")
            #expect(p.correctif == o["fix"] as? String && p.gras == o["g"] as? String && p.niveau == o["niv"] as? Int, "\(ctx) \(p)")
        }
    }

    @Test func relecture() {
        for c in Self.cas("relecture") {
            let e = c["entree"] as! [Any]
            Self.compare(EditionMarkdown.relecture(e[0] as! String, documents: e[1] as! [String]), c["sortie"] as! [[String: Any]], e[0] as! String)
        }
        for c in Self.cas("relectureConv") {
            let e = c["entree"] as! [Any]
            Self.compare(EditionMarkdown.relecture(e[0] as! String, documents: [], conv: Set(e[1] as! [String])), c["sortie"] as! [[String: Any]], e[0] as! String)
        }
        for c in Self.cas("toutCorriger") {
            let e = c["entree"] as! [Any], o = c["sortie"] as! [String: Any]
            let r = EditionMarkdown.toutCorriger(e[0] as! String, documents: [], genre: e[1] as! String)
            #expect(r.texte == o["v"] as! String && r.conv == o["conv"] as! [String], "\(e)")
        }
    }

    @Test func compteDuPlafond() {
        for x in Self.v["longueur"] as! [[Any]] {
            let r = EditionMarkdown.compte(x[0] as! Int), o = x[1] as? [String: Any]
            #expect(r?.texte == o?["txt"] as? String && r?.alerte == o?["warn"] as? Bool, "\(x[0])")
        }
    }

    @Test func suiteDeListe() {
        for c in Self.cas("suite") {
            let r = EditionMarkdown.suiteListe(c["entree"] as! String)
            let o = c["sortie"] as? [String: Any]
            let att: EditionMarkdown.SuiteListe? = o == nil ? nil : (o!["end"] as? Bool == true ? .fin : .suivant(o!["next"] as! String))
            #expect(r == att, "\(c["entree"]!)")
        }
    }

    /// Décocher « Ligne d'en-tête » puis « Poser » ne perd aucun texte ; recocher rend la tête (comme `w.hh` de la PWA).
    @Test func laLigneDEnTeteSeDecocheSansPerte() {
        var t = EditionMarkdown.Tableau(tete: ["Médicament", "Dose"], alignements: ["", ""], rangees: [["Adrénaline", "1 mg"]])
        t.basculerTete(false)
        #expect(!t.avecTete && t.rangees.first == ["Médicament", "Dose"] && t.rangees.count == 2)
        let md = EditionMarkdown.markdown(t)
        #expect(md.contains("Médicament") && md.contains("Adrénaline"))
        let relu = EditionMarkdown.tableau(md, a: 0)!
        #expect(!relu.avecTete && relu.rangees.contains(["Médicament", "Dose"]))
        t.basculerTete(true)
        #expect(t.avecTete && t.tete == ["Médicament", "Dose"] && t.rangees == [["Adrénaline", "1 mg"]])
    }

    /// Un saut de ligne dans une case devient « <br> » et ne casse jamais le tableau ; un saut final est retiré.
    @Test func unSautDansUneCaseDevientBr() {
        let t = EditionMarkdown.Tableau(tete: ["Sepsis\n", "A"], rangees: [["ligne 1\nligne 2", "x | y"]])
        let md = EditionMarkdown.markdown(t)
        let L = md.components(separatedBy: "\n")
        #expect(L.count == 3)
        #expect(L[0].hasPrefix("| Sepsis ") && !L[0].contains("<br>"))
        #expect(L[2].contains("ligne 1<br>ligne 2") && L[2].contains(#"x \| y"#))
        let relu = EditionMarkdown.tableau(md, a: 0)!
        #expect(relu.tete.first == "Sepsis" && relu.rangees.first?.count == 2)
    }

    @Test func cmdKPoseEtRetireLeLien() {
        let p = EditionMarkdown.lien("Voir la SFAR ici", 8, 12)
        #expect(p.texte == "Voir la [SFAR](https://) ici" && p.a == 15 && p.b == 23)
        let r = EditionMarkdown.lien(p.texte, p.a, p.b)
        #expect(r.texte == "Voir la SFAR ici" && r.a == 8 && r.b == 12)
        let vide = EditionMarkdown.lien("ab", 1, 1)
        #expect(vide.texte == "a[texte](https://)b")
        #expect(EditionMarkdown.lien(vide.texte, 3, 3).texte == "ab")
        // Un lien qui a une adresse n'est pas retiré : la sélection devient un lien de plus, comme dans la PWA.
        #expect(EditionMarkdown.lien("[a](https://x.fr)", 1, 2).texte == "[[a](https://)](https://x.fr)")
    }
}
