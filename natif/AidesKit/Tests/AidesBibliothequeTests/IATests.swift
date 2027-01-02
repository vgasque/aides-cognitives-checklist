import Foundation
import Testing
import AidesModele
@testable import AidesBibliotheque

/// L'IA (A2203), comparée aux vecteurs de la PWA (`natif/outils/vecteurs-ia.mjs`).
@Suite("L’IA, comme la PWA")
struct IATests {
    static let v: JSON = JSON.lire(try! Data(contentsOf: Bundle.module.url(forResource: "vecteurs-ia", withExtension: "json")!))!
    var v: JSON { Self.v }
    func l(_ a: [String]) -> JSON { .array(a.map(JSON.string)) }
    func s(_ k: String) -> String { v[k].chaine! }

    @Test func lesCitations() {
        for c in v["norm"].tableau! { #expect(IA.norme(c["s"].chaine!) == c["r"].chaine) }
        for c in v["cite"].tableau! { let m = Int(c["m"].nombre!); #expect(IA.citee(c["c"].chaine!, c["t"].chaine!, min: m == 0 ? 8 : m) == (c["r"] == .bool(true)), "\(c["c"])") }
        for c in v["parse"].tableau! { #expect(IA.objet(c["s"].chaine!) ?? .null == c["r"], "\(c["s"])") }
        for c in v["typo"].tableau! { #expect(IA.typo(c["s"].chaine!) == c["r"].chaine) }
        for c in v["nc"].tableau! { #expect(Apprendre.normeCitee(c["s"].chaine!) == c["r"].chaine) }
        for c in v["art"].tableau! { let r = IA.article(c["s"].chaine!); #expect(["t": .string(r.texte), "coupe": .bool(r.coupe)] == c["r"]) }
    }

    @Test func leControleDesReponses() {
        for c in v["relire"].tableau! { let r = IA.relire(c["o"], texte: s("T"), reponse: s("rep")); #expect(r.json == c["r"]); #expect(IA.Relecture.relue(r.json, texte: s("T"), reponse: s("rep")).acquis == r.acquis) }
        for c in v["lire"].tableau! {
            let r = IA.lire(c["o"], texte: s("T"), source: s("abs"), article: c["art"] == .bool(true))
            #expect(r.json == c["r"])
            #expect(IA.verdict(r).rawValue == c["v"].chaine)
            #expect(IA.note(r, titre: " Une parution ", ref: r.article ? "" : "J · 2026") == c["note"].chaine)
        }
        for c in v["cas"].tableau! {
            let src: IA.SourceCas = switch c["l"].chaine { case "": .element(c["t"].chaine!); case "src": .document(c["t"].chaine!); default: .aucune }
            let r = IA.cas(c["o"], src)
            switch r {
            case .lieu: #expect(c["r"]["err"] == "lieu")
            case .dose: #expect(c["r"]["err"] == "dose")
            case .forme: #expect(c["r"].estNul, "\(c["o"])")
            case .cas(let k):
                #expect(k.situation == c["r"]["situation"].chaine ); #expect(k.question == c["r"]["question"].chaine)
                #expect(k.sujet == c["r"]["sujet"].chaine ?? "")
                #expect(l(k.cite) == (c["r"]["cite"].estNul ? [] : c["r"]["cite"]))
                #expect(l(k.attendus) == (c["r"]["att"].estNul ? [] : c["r"]["att"]))
                #expect(l(k.sources) == (c["r"]["src"].estNul ? [] : c["r"]["src"]))
            }
        }
        for c in v["quiz"].tableau! { #expect(IA.quiz(c["o"], texte: s("T")).map { .array($0.map { ["q": .string($0.q), "rep": l($0.rep)] }) } ?? .null == c["r"]) }
        for c in v["mesh"].tableau! { #expect(IA.mesh(c["o"], Int(c["n"].nombre!)).map(l) ?? .null == c["r"]) }
        for c in v["gardees"].tableau! {
            let g = IA.Gardee.lue(c["x"])
            guard !c["r"].estNul else { #expect(g == nil); continue }
            #expect(g?.json == c["r"])
        }
    }

    @Test func lesDemandes() {
        let d = v["demandes"], T = s("T")
        #expect(IA.demandeRelire(question: "Que faire ?", texte: T, reponse: s("rep")) == d["relire"].chaine)
        #expect(IA.demandeRelire(question: "Q", texte: T, reponse: s("rep"), consigne: "  Ma consigne ") == d["relireC"].chaine)
        #expect(IA.demandeLire(parution: "Titre\nJ", texte: T, article: false) == d["lire"].chaine)
        #expect(IA.demandeLire(parution: "Titre\nJ", texte: T, article: true) == d["lireArt"].chaine)
        #expect(IA.demandeCas(.smur, texte: T) == d["cas"].chaine)
        #expect(IA.demandeCasLibre(.smur, vus: []) == d["libre"].chaine)
        #expect(IA.demandeCasLibre(.urgences, vus: ["a", "b"]) == d["libreV"].chaine)
        #expect(IA.demandeCasLibre(.regulation, vus: [], document: s("abs")) == d["src"].chaine)
        #expect(IA.demandeQuiz(texte: T) == d["quiz"].chaine)
        #expect(IA.demandeMesh(titre: " Trauma ", sujets: ["Cheville", "Poignet"]) == d["mesh"].chaine)
    }

    @Test func lesRefusSeDisent() {
        for c in v["err"].tableau! where c["r"].chaine?.contains("copier-coller") == false { #expect(IA.message(c["e"].chaine!, .mistral, max: Int(c["m"].nombre!)) == c["r"].chaine, "\(c["e"])") }
    }

    @Test func lesReglages() {
        for c in v["ia"].tableau! {
            let e = EtatIA.lu(c["x"])
            #expect(e.json == c["v"], "\(c["x"])")
            #expect(EtatIA.lu(e.json) == e)
            #expect(e.niveau.rawValue == c["n"].chaine)
            for (n, r) in zip(EtatIA.Niveau.choix, c["pose"].tableau!) { var x = e; x.poser(n); #expect(x.json == r, "\(n)") }
            for (E, r) in zip(v["etab"].tableau!, c["borne"].tableau!) { var x = e; x.borner(RegleIA.lue(E["E"])); #expect(x.json == r) }
        }
        for c in v["fusion"].tableau! {
            let m = EtatIA.fusion(.lu(c["a"]), c["r"])
            #expect(m.change == (c["m"]["change"] == .bool(true)) && m.pousse == (c["m"]["pousse"] == .bool(true)))
            #expect(m.v.json == c["m"]["v"])
        }
    }

    @Test func laRegleDeLEtablissement() {
        for c in v["etab"].tableau! {
            let r = RegleIA.lue(c["E"]), w = c["r"]
            #expect((r == nil) == w.estNul)
            let m = RegleIA.max(r)
            #expect(["cap": .number(Double(m.plafond)), "auto": .number(Double(m.office))] == c["max"])
            #expect(.array(EtatIA.Niveau.choix.map { .bool(RegleIA.ouvre(r, $0)) }) == c["ouvre"])
            guard let r else { continue }
            #expect(r.niveau.rawValue == w["niv"].chaine && Double(r.plafond) == w["cap"].nombre && r.clePersonnelle == (w["perso"] == .bool(true)))
            #expect(l(r.fournisseurs.map(\.rawValue)) == w["four"])
            #expect(r.consignes[.relire] ?? "" == w["cons"]["relire"].chaine)
            #expect(r.cle.map { ["p": .string($0.f.rawValue), "m": .string($0.modele), "h": .string($0.fin)] } ?? .null == w["key"])
        }
    }

    @Test func lesCas() {
        func t(_ x: (texte: String, md: String, lignes: [String])) -> JSON { ["texte": .string(x.texte), "md": .string(x.md), "L": l(x.lignes)] }
        for c in v["els"].tableau! {
            let e = ApprendreTests.element(c["e"])
            let C: [Chapitre] = if case .protocole(let p) = e { Apprendre.chapitres(p.texte) } else { [] }
            #expect(.array(C.map { ["t": .string($0.t), "md": .string($0.md)] }) == c["C"], "\(e.titre)")
            #expect(Double(Apprendre.richesse(e)) == c["score"].nombre, "\(e.titre)")
            #expect(t(Apprendre.casTexte(e, nil)) == c["tout"], "\(e.titre)")
            for (x, r) in zip(C, c["ch"].tableau!) { #expect(t(Apprendre.casTexte(e, x)) == r, "\(x.t)") }
            // Un texte aux lignes « \r\n » : la PWA n'y reconnaît pas les titres, le noyau si.
            if case .protocole(let p) = e, p.texte.contains("\r\n") { continue }
            for o in c["ou"].tableau! { #expect(IA.ou(e, o["c"].chaine!) == o["r"].chaine, "\(e.titre) \(o["c"])") }
        }
        let ids = ["a", "b", "c", "d", "e", "f", "g", "h", "i", "j", "k"]
        for c in v["propose"].tableau! { #expect(Double(Apprendre.chapitrePropose(["A", "B", "C"].map { Chapitre(t: $0, md: "") }, c["j"].tableau!.map { $0.chaine! })) == c["r"].nombre) }
        for c in v["choix"].tableau! {
            let non = c["non"].tableau!.map { $0.chaine! }
            #expect(Apprendre.casChoix(Array(ids.prefix(Int(c["n"].nombre!))), non: non.contains, vus: c["vus"].tableau!.map { $0.chaine! }, tour: Int(c["t"].nombre!)) == c["r"].chaine)
        }
        for c in v["semaine"].tableau! { #expect(.array(Apprendre.casSemaine(Array(ids.prefix(Int(c["n"].nombre!))), tour: Int(c["t"].nombre!)).map { ["l": .string($0.lieu.rawValue), "id": .string($0.id)] }) == c["r"]) }
        for c in v["pm"].tableau! { #expect(Apprendre.requetePubMed(IA.Lieu(rawValue: c["l"].chaine!)!, annee: 2027) == c["r"].chaine) }
    }

    @Test func lEtatDApprendre() {
        for c in v["apr"].tableau! {
            let e = EtatApprendre.lu(c["x"]), j = e.json, r = c["r"]
            for k in ["mode", "src", "hl"] { #expect(j[k] == r[k], "\(k)") }
            // Depuis A2207 les listes, les chapitres et les cas portent leur date : les valeurs d'avant se relisent, à leur rang.
            for k in ["lib", "pm", "cas"] { #expect(j[k].tableau!.map { $0["v"] }.suffix(r[k].tableau!.count) == r[k].tableau![...], "\(k)") }
            func sans(_ v: JSON, _ ks: [String]) -> JSON { .object((v.objet ?? [:]).mapValues { x in .object(x.objet!.filter { !ks.contains($0.key) }) }) }
            #expect(sans(j["ch"], ["u"]) == r["ch"])
            #expect(r["lieu"] == "" ? j["lieu"] == "Urgences" : j["lieu"] == r["lieu"])
            #expect(j["sem"]["w"] == r["sem"]["w"] && j["sem"]["f"] == r["sem"]["f"])
            #expect(sans(j["sem"]["c"], ["at", "n"]) == r["sem"]["c"])
            #expect(EtatApprendre.lu(j).json == j)
        }
    }

    // MARK: - Les séances écrites par l'IA

    @MainActor func biblio() -> Bibliotheque { Bibliotheque(dossier: FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)) }
    var proto: Protocole { Migration.protocole(v["els"].tableau![2]["e"]) }

    @Test @MainActor func unCasDeLaSemaineSEcritUneFoisPuisSeRejoue() throws {
        let b = biblio(), e = Element.protocole(proto)
        b.enregistrer(proto)
        let C = b.chapitres(de: e)
        #expect(C.count == 3)
        #expect(b.chapitrePour(e, .retenue) == nil && b.chapitrePour(e, .chapitre(1)) == 1)
        var c = IA.Cas(situation: "Situation", question: "Que faites-vous ?"); c.cite = ["Ligne 2 assez longue"]
        let s = b.casRecu(c, sur: e, lieu: .smur, portee: .chapitre(0), chapitre: 0, hebdo: true)
        #expect(s.exercice?.cas?.cible == true && s.exercice?.rep == ["Ligne 2 assez longue"] && s.chapitre?.i == 0)
        #expect(b.chapitrePour(e, .retenue) == 1, "« un chapitre à la fois » est retenu, et propose le suivant")
        let g = try #require(b.casGarde(.smur, e.id))
        #expect(b.rejouer(g, sur: e, lieu: .smur)?.exercice == s.exercice)
        #expect(b.casGarde(.urgences, e.id) == nil)
        // Repris après une fermeture, jusqu'à ce que la correction soit montrée.
        var t = s; t.saisies = ["Ma réponse"]
        b.garderSeance(t)
        let r = try #require(b.seanceInterrompue)
        #expect(r.seance.exercice == s.exercice && r.seance.semaine == .smur && r.seance.saisies == ["Ma réponse"])
        t.vu = true; b.garderSeance(t); b.casMontre(t)
        #expect(b.seanceInterrompue == nil && b.apprendre.semaine.faits[.smur] == e.id)
        b.casHorsLieu(e.id, .smur)
        #expect(EtatApprendre.lu(b.apprendre.json).horsLieu == [e.id + "|SMUR"])
    }
    @Test @MainActor func unCasLibreEtDesQuestionsSeReprennent() throws {
        let b = biblio()
        b.enregistrer(proto)
        var c = IA.Cas(situation: "Situation", question: "Que faites-vous ?"); c.sujet = "Choc"; c.attendus = ["Première ligne", "Seconde ligne"]; c.sources = ["first", "second"]
        let s = b.casLibreRecu(c, lieu: .regulation, source: "PMID 12 · Titre", pmid: "12", hebdo: true)
        #expect(s.exercice?.ctx == "Cas libre · écrit par une IA d’après PubMed · Régulation")
        b.garderSeance(s)
        #expect(b.seanceInterrompue?.seance.exercice == s.exercice && b.seanceInterrompue?.element == nil && b.seanceInterrompue?.seance.sujet == "Choc")
        #expect(b.rejouerLibre(try #require(b.casGarde(.regulation, nil)), lieu: .regulation).exercice == s.exercice)
        let q = b.seance(questions: [.init(q: "Quel est le premier geste ?", rep: ["Ligne 1 assez longue"]), .init(q: "Et ensuite, que fait-on ?", rep: ["Ligne 2"])], sur: .protocole(proto))
        b.garderSeance(q)
        #expect(b.seanceInterrompue?.seance.exercices == q.exercices, "une question écrite par l'IA se garde, même sans réponse")
    }
    @Test func laCorrectionMarquee() {
        let md = "# Gestes\n- Oxygène à haut débit\n- Adrénaline\n\n# Ensuite\n- Surveiller six heures\n- Autre\n# Rien\nx"
        var r = IA.Relecture(); r.manques = ["Oxygène à haut débit", "introuvable ici"]; r.ecarts = [.init(vous: "4 h", cite: "Surveiller six heures")]
        let c = Apprendre.correction(md, relecture: r, ici: [])
        #expect(c.rubriques.map(\.titre) == ["Gestes", "Ensuite", "Rien"])
        #expect(c.rubriques[0].lignes.map(\.marque) == [.manque, nil] && c.rubriques[1].lignes[0].marque == .differe)
        #expect(c.perdu && c.manquesPoses == [0] && !c.rubriques[2].marquee)
        #expect(!Apprendre.correction(md, relecture: nil, ici: []).marquee)
        #expect(Apprendre.correction(md, relecture: nil, ici: ["Adrénaline"]).rubriques[0].lignes[1].marque == .ici)
    }
    @Test @MainActor func lesReglagesSeDatentEtSeRecoivent() {
        let b = biblio()
        b.reglerIA { $0.poser(.normal) }
        let cu = b.ia.cu
        #expect(cu > 0 && b.ia.niveau == .normal && b.ia.active)
        b.reglerIA { $0.officeFaites = 3 }
        #expect(b.ia.cu == cu, "le compte du jour ne voyage pas")
        b.iaRecue(["on": false, "cu": .number(cu + 10)])
        #expect(!b.ia.active && b.ia.cu == cu + 10)
    }

    /// `apprPmParse` : le résumé de l'article, jamais celui d'un texte traduit ou d'une référence citée.
    @Test func lesResumesDePubMed() throws {
        let long = String(repeating: "Give <i>oxygen</i> &amp; fluids early. ", count: 30)
        func art(_ id: String, _ r: String, _ date: String) -> String {
            """
            <PubmedArticle><MedlineCitation Status="MEDLINE"><PMID Version="1">\(id)</PMID><Article PubModel="Print"><Journal><ISSN>1</ISSN><JournalIssue><PubDate>\(date)</PubDate></JournalIssue><Title>The Long Journal</Title><ISOAbbreviation>Long J</ISOAbbreviation></Journal><ArticleTitle>Sepsis &amp; <b>shock</b>: a guideline.</ArticleTitle><Abstract><AbstractText Label="BACKGROUND" NlmCategory="X">\(r)</AbstractText><AbstractText>End.</AbstractText></Abstract></Article><CommentsCorrectionsList><CommentsCorrections><PMID Version="1">999</PMID></CommentsCorrections></CommentsCorrectionsList><OtherAbstract><AbstractText>Autre langue.</AbstractText></OtherAbstract></MedlineCitation></PubmedArticle>
            """
        }
        let d = "<?xml version=\"1.0\"?><PubmedArticleSet>" + art("123", long, "<Year>2025</Year><Month>Jan</Month>") + art("124", long, "<MedlineDate>2024 Nov-Dec</MedlineDate>") + art("125", "Court.", "<Year>2025</Year>") + "</PubmedArticleSet>"
        let L = Veille.resumes(Data(d.utf8))
        try #require(L.count == 2)
        #expect(L.map(\.pmid) == ["123", "124"] && L.map(\.annee) == ["2025", "2024"])
        #expect(L[0].source == "PMID 123 · Sepsis & shock: a guideline. · Long J, 2025")
        #expect(L[0].resume.hasPrefix("BACKGROUND: Give oxygen & fluids early.") && L[0].resume.hasSuffix("early.\nEnd."))
    }
}
