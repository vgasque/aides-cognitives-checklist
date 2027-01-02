import Foundation
import AidesModele

// L'IA DU COMPTE, PAR L'API DE L'APPLICATION (A871-A899, A1038-A1050 de la PWA ; A2203 ici). Port pur : la demande est celle
// de la PWA (`ContratsIA.swift`, produit à partir d'elle) et la réponse passe par LE MÊME contrôle — format fermé, citations
// retrouvées mot pour mot, aucune valeur chiffrée écrite par l'IA. Comparé à la PWA par `natif/outils/vecteurs-ia.mjs`.
// L'app ne parle à aucun fournisseur : elle appelle la fonction `ia` du serveur, qui garde la clé (`AidesCompte/ServiceIA`).

public enum IA {
    public enum Tache: String, CaseIterable, Sendable, Identifiable {
        case relire, lire, cas, quiz
        public var id: String { rawValue }
        private var d: (nom: String, fait: String, ou: String, consigne: String) { ContratsIA.taches[rawValue]! }
        public var nom: String { d.nom }
        public var fait: String { d.fait }
        public var consigne: String { d.consigne }
        /// Les règles de l'application, montrées à côté de la consigne.
        public var regles: String {
            let r = ContratsIA.regles[rawValue]!
            return self == .cas ? r + "\n\nCAS LIBRE, HORS DE VOS AIDES\n" + ContratsIA.casLibre + "\n\nCAS LIBRE SUR UN DOCUMENT\n" + ContratsIA.casSource : r
        }
    }
    public enum Fournisseur: String, CaseIterable, Sendable, Identifiable {
        case claude, mistral, gemini, openai
        public var id: String { rawValue }
        public var nom: String { switch self { case .claude: "Claude"; case .mistral: "Mistral"; case .gemini: "Gemini"; case .openai: "ChatGPT" } }
        public var societe: String { switch self { case .claude: "Anthropic"; case .mistral: "Mistral AI"; case .gemini: "Google"; case .openai: "OpenAI" } }
        /// `IA_PDF_OK` : ceux qui lisent un PDF joint.
        public var litPDF: Bool { self != .mistral }
    }
    public enum Lieu: String, CaseIterable, Sendable, Identifiable {
        case urgences = "Urgences", regulation = "Régulation", smur = "SMUR"
        public var id: String { rawValue }
        /// « aux urgences », « en régulation », « en SMUR ».
        public var dans: String { switch self { case .urgences: "aux urgences"; case .regulation: "en régulation"; case .smur: "en SMUR" } }
        /// Dans une clé de réservation (`cas:2027-1:smur`).
        var court: String { switch self { case .urgences: "urg"; case .regulation: "reg"; case .smur: "smur" } }
    }
    /// LA RÉSERVATION (A2223) : le serveur la prend avant tout envoi ; tenue par un autre appareil, il répond « deja » et rien n’est payé.
    public static func cleLecture(_ parution: String) -> String { "lire:" + parution }
    public static func cleCas(_ l: Lieu, _ d: Date = .now) -> String { "cas:" + Apprendre.semaine(d) + ":" + l.court }
    public static func cleEcriture(_ id: String) -> String { "ecrire:" + id }

    // MARK: - Lire une réponse

    private static let fins = Apprendre.Rx("[*_=]"), blancs = Apprendre.Rx("\\s+"), guil = Apprendre.Rx("\" | \"")
    private static let controles = Apprendre.Rx("[\\u0000-\\u001F\\u007F]"), chiffre = Apprendre.Rx("[0-9]")

    /// `iaNorm` : la forme comparable d'un texte.
    public static func norme(_ s: String) -> String {
        var t = s.precomposedStringWithCompatibilityMapping.lowercased()
        t = String(String.UnicodeScalarView(t.unicodeScalars.map { c in
            switch c { case "’", "‘", "ʼ", "`": "'"; case "«", "»", "“", "”": "\""; default: c }
        }))
        return Apprendre.trim(guil.rep(blancs.rep(fins.rep(t, ""), " "), "\""))
    }
    static func place(_ a: String, dans b: String) -> Int? {
        let r = (b as NSString).range(of: a, options: .literal)
        return r.location == NSNotFound ? nil : r.location
    }
    /// `iaCite` : reçue seulement si elle est, mot pour mot, dans le texte.
    public static func citee(_ c: String, _ texte: String, min: Int = 8) -> Bool { citee(c, norme: norme(texte), min: min) }
    static func citee(_ c: String, norme t: String, min: Int = 8) -> Bool {
        let n = norme(c), l = Apprendre.long(n)
        return l >= min && l <= 320 && place(n, dans: t) != nil
    }
    /// `iaParse` : l'objet JSON d'une réponse, quoi qu'il y ait autour.
    public static func objet(_ brut: String) -> JSON? {
        let s = Apprendre.prefixe(brut, 60000)
        guard let a = s.firstIndex(of: "{"), let b = s.lastIndex(of: "}"), a < b,
              let o = JSON.lire(Data(s[a...b].utf8)), o.objet != nil else { return nil }
        return o
    }
    /// `iaStr`.
    static func ligne(_ v: JSON, _ n: Int) -> String {
        guard let s = v.chaine else { return "" }
        return Apprendre.prefixe(Apprendre.trim(blancs.rep(controles.rep(s, " "), " ")), n)
    }
    private static func liste(_ v: JSON) -> ArraySlice<JSON> { (v.tableau ?? []).prefix(24) }

    // MARK: Relire une réponse

    public struct Paire: Sendable, Hashable { public var vous: String, cite: String }
    public struct Relecture: Sendable, Equatable {
        public var acquis: [String] = [], partiel: [Paire] = [], manques: [String] = [], ecarts: [Paire] = [], hors: [String] = []
        public var rejets = 0
        public init() {}
        public var vide: Bool { acquis.isEmpty && partiel.isEmpty && manques.isEmpty && ecarts.isEmpty && hors.isEmpty }
        /// « 2 manquent · 1 diffère · 1 en partie ».
        public var mots: String {
            func m(_ n: Int, _ un: String, _ des: String) -> String? { n == 0 ? nil : "\(n)\u{a0}" + (n > 1 ? des : un) }
            let l = [m(manques.count, "manque", "manquent"), m(ecarts.count, "diffère", "diffèrent"), m(partiel.count, "en\u{a0}partie", "en\u{a0}partie")].compactMap { $0 }
            return l.isEmpty ? "rien ne manque ni ne diffère" : l.joined(separator: " · ")
        }
        public var json: JSON {
            func t(_ l: [String]) -> JSON { .array(l.map(JSON.string)) }
            func p(_ l: [Paire]) -> JSON { .array(l.map { ["vous": .string($0.vous), "cite": .string($0.cite)] }) }
            return ["acquis": t(acquis), "partiel": p(partiel), "manques": t(manques), "ecarts": p(ecarts), "hors": t(hors), "rej": .number(Double(rejets))]
        }
        /// Relue du stockage : rejouée par le même contrôle.
        static func relue(_ o: JSON, texte: String, reponse: String) -> Relecture {
            func c(_ k: String, _ n: String) -> JSON { .array((o[k].tableau ?? []).map { .object([n: $0]) }) }
            return relire(["acquis": c("acquis", "cite"), "manques": c("manques", "cite"), "partiel": o["partiel"], "ecarts": o["ecarts"], "hors": c("hors", "vous")], texte: texte, reponse: reponse)
        }
    }
    /// `iaRelire`.
    public static func relire(_ o: JSON, texte: String, reponse: String) -> Relecture {
        var r = Relecture()
        let T = norme(texte), R = norme(reponse)
        func cites(_ v: JSON, _ d: inout [String]) {
            for x in liste(v) {
                let c = ligne(x["cite"], 320)
                if c.isEmpty { continue }
                guard citee(c, norme: T) else { r.rejets += 1; continue }
                if d.count < 12, !d.contains(c) { d.append(c) }
            }
        }
        func paires(_ v: JSON, _ d: inout [Paire]) {
            for x in liste(v) {
                let c = ligne(x["cite"], 320), y = ligne(x["vous"], 320)
                if c.isEmpty || y.isEmpty { continue }
                guard citee(c, norme: T), citee(y, norme: R, min: 2) else { r.rejets += 1; continue }
                if d.count < 12 { d.append(Paire(vous: y, cite: c)) }
            }
        }
        var a: [String] = [], m: [String] = [], p: [Paire] = [], e: [Paire] = []
        cites(o["acquis"], &a); cites(o["manques"], &m); paires(o["partiel"], &p); paires(o["ecarts"], &e)
        r.acquis = a; r.manques = m; r.partiel = p; r.ecarts = e
        for x in liste(o["hors"]) {
            let v = ligne(x["vous"], 160)
            if v.isEmpty { continue }
            guard citee(v, norme: R, min: 2) else { r.rejets += 1; continue }
            if r.hors.count < 8, !r.hors.contains(v) { r.hors.append(v) }
        }
        return r
    }

    // MARK: Lire une parution

    public enum Effet: String, Sendable {
        case confirme, nuance, contredit
        public var mot: String { switch self { case .confirme: "Confirme"; case .nuance: "Nuance"; case .contredit: "Remet en question" } }
        public var signe: String { switch self { case .confirme: "✓"; case .nuance: "≈"; case .contredit: "△" } }
    }
    public struct Point: Sendable, Hashable { public var cite: String, effet: Effet, src: String, grade: String, note: String }
    public struct Lecture: Sendable, Hashable {
        /// Lue sur l'article joint (sinon : sur le résumé de PubMed) ; le PDF est parti avec.
        public var article = false, pdf = false
        public var niveau = ""
        public var points: [Point] = [], absents: [String] = []
        /// Points écartés faute de citation vraie ; notes retirées parce qu'elles portaient un chiffre.
        public var rejets = 0, chiffres = 0
        public init() {}
        /// « recommandations », « méta-analyses et revues »… selon l'IA.
        public var type: String? { RangVeille(rawValue: niveau)?.mot.lowercased() }
        public var json: JSON {
            var o: [String: JSON] = ["acces": .string(article ? "texte" : "resume"), "niveau": .string(niveau), "srv": .bool(true), "rej": .number(Double(rejets)), "chif": .number(Double(chiffres)),
                                     "absents": .array(absents.map(JSON.string)),
                                     "points": .array(points.map { ["cite": .string($0.cite), "effet": .string($0.effet.rawValue), "grade": .string($0.grade), "note": .string($0.note), "src": .string($0.src)] })]
            if article { o["art"] = .bool(true) }
            if pdf { o["pdf"] = .bool(true) }
            return .object(o)
        }
    }
    private static let gradeRx = Apprendre.Rx(#"^[\p{L}0-9\s+\-.,:’'()/]+\z"#), lettre = Apprendre.Rx(#"\p{L}"#)
    private static let niveaux = ["reco", "meta", "essai", "etude"]
    /// `iaGrade` : tel que l'IA dit l'avoir lu ; jamais une quantité.
    public static func grade(_ v: JSON) -> String {
        let g = ligne(v, 40)
        return !g.isEmpty && Apprendre.long(g) <= 32 && gradeRx.t(g) && lettre.t(g) && Apprendre.valeurs(g).isEmpty ? g : ""
    }
    /// `iaLire`, par la voie du serveur : `source` est le résumé rendu, ou le texte de l'article joint.
    public static func lire(_ o: JSON, texte: String, source: String, article: Bool) -> Lecture {
        var r = Lecture()
        r.article = article
        let n = o["niveau"].chaine ?? ""
        r.niveau = niveaux.contains(n) ? n : ""
        let T = norme(texte), S = norme(source)
        func note(_ v: JSON) -> String {
            let n = ligne(v, 280)
            if chiffre.t(n) { r.chiffres += 1; return "" }
            return n
        }
        for x in liste(o["points"]) {
            let c = ligne(x["cite"], 320)
            if c.isEmpty { continue }
            let src = ligne(x["src"], 320)
            guard citee(c, norme: T), !src.isEmpty, citee(src, norme: S, min: 10) else { r.rejets += 1; continue }
            var g = grade(x["grade"])
            if !g.isEmpty, place(norme(g), dans: S) == nil { g = "" }
            if r.points.count < 12 { r.points.append(Point(cite: c, effet: Effet(rawValue: x["effet"].chaine ?? "") ?? .nuance, src: src, grade: g, note: note(x["note"]))) }
        }
        for a in liste(o["absents"]) { let t = note(a); if !t.isEmpty, r.absents.count < 8 { r.absents.append(t) } }
        return r
    }
    /// `iaVerdict` : ce qu'une lecture dit, en un mot.
    public enum Verdict: String, Sendable {
        case contredit, nuance, confirme, rien, vide
        /// La ligne d'une parution lue d'office.
        public var mot: String {
            switch self {
            case .contredit: "△ un passage de votre texte est remis en question"
            case .nuance: "≈ un passage de votre texte est nuancé"
            case .confirme: "✓ votre texte est confirmé"
            case .rien: "aucun passage de votre texte n’est désigné"
            case .vide: "la parution n’a pas pu être lue"
            }
        }
    }
    public static func verdict(_ r: Lecture?) -> Verdict {
        guard let r else { return .vide }
        return r.points.contains { $0.effet == .contredit } ? .contredit : r.points.contains { $0.effet == .nuance } ? .nuance : r.points.isEmpty ? .rien : .confirme
    }
    /// Une lecture gardée avec la veille (`veille.lec`, `veilleLecOk`) ; elle suit le compte (`lec`, A2207).
    public struct Gardee: Sendable, Equatable {
        public var el: String, a: Double, titre: String, ref: String, lecture: Lecture
        /// Vous l’avez demandée ; sinon elle a été faite d’office.
        public var demandee = false
        static func lue(_ x: JSON) -> Gardee? {
            guard let e = x["e"].chaine, GardeFous.idSur(e), !GardeFous.cleInterdite(e), x["r"].objet != nil else { return nil }
            let r = x["r"]
            func sansChiffre(_ v: JSON) -> String { let t = ligne(v, 280); return chiffre.t(t) ? "" : t }
            func n(_ v: JSON) -> Int { Int(max(0, min(99, (v.nombreJS ?? 0).rounded(.down)))) }
            var l = Lecture()
            l.article = r["art"] == .bool(true); l.pdf = l.article && r["pdf"] == .bool(true)
            l.niveau = niveaux.contains(r["niveau"].chaine ?? "") ? r["niveau"].chaine! : ""
            l.rejets = n(r["rej"]); l.chiffres = n(r["chif"])
            for q in (r["points"].tableau ?? []).prefix(12) {
                let c = ligne(q["cite"], 320), s = ligne(q["src"], 320), g = ligne(q["grade"], 32)
                if c.isEmpty || s.isEmpty { continue }
                l.points.append(Point(cite: c, effet: Effet(rawValue: q["effet"].chaine ?? "") ?? .nuance, src: s, grade: gradeRx.t(g) && lettre.t(g) ? g : "", note: sansChiffre(q["note"])))
            }
            l.absents = (r["absents"].tableau ?? []).prefix(8).map(sansChiffre).filter { !$0.isEmpty }
            let at = x["at"].nombre ?? 0
            return Gardee(el: e, a: at.isFinite && at > 0 ? at : 0, titre: ligne(x["t"], 220), ref: ligne(x["ref"], 200), lecture: l, demandee: x["m"].chaine == "d")
        }
        var json: JSON {
            var o: [String: JSON] = ["e": .string(el), "at": .number(a), "t": .string(titre), "ref": .string(ref), "r": lecture.json]
            if demandee { o["m"] = "d" }
            return .object(o)
        }
    }
    /// `iaLireNote` : la lecture en note du suivi (A862).
    public static func note(_ r: Lecture, titre: String, ref: String) -> String {
        let tete = "Lecture par une IA de «\u{a0}" + Apprendre.trim(titre) + "\u{a0}»" + (ref.isEmpty ? "" : " (" + ref + ")") + ". "
            + (r.article ? "Lu sur l’article joint" + (r.pdf ? " (PDF transmis à l’IA)" : "") + "." : "Lu sur le résumé de PubMed.")
        let L = [tete] + r.points.map { p in
            p.effet.signe + " " + p.effet.mot + " : «\u{a0}" + p.cite + "\u{a0}»" + (p.src.isEmpty ? "" : " — parution : «\u{a0}" + p.src + "\u{a0}»")
                + (p.grade.isEmpty ? "" : " [" + p.grade + "]") + (p.note.isEmpty ? "" : " — selon l’IA : " + p.note)
        } + r.absents.map { "Non traité par votre texte, selon l’IA : " + $0 }
        return Apprendre.prefixe(L.joined(separator: "\n"), 2000)
    }
    private static let titreRx = Apprendre.Rx(#"^#{1,3}\s+(.+)\z"#)
    /// `iaOu` : le bloc d'une aide, la section d'un protocole, où se trouve un extrait.
    public static func ou(_ e: Element, _ cite: String) -> String {
        let n = norme(cite)
        if n.isEmpty { return "" }
        switch e {
        case .aide(let a):
            for b in a.blocs {
                let l = [b.titre, b.question ?? ""] + (b.options ?? []).map(\.libelle) + a.items(du: b).map { Apprendre.texteNu($0.faire) + " : " + Apprendre.texteNu($0.attendu) }
                if place(n, dans: norme(l.map(Apprendre.texteNu).joined(separator: "\n"))) != nil { return Apprendre.texteNu(b.titre.isEmpty ? b.question ?? "" : b.titre) }
            }
        case .protocole(let p):
            var titre = ""
            for l in Apprendre.decoupe(p.texte) {
                if let m = titreRx.dans(l).first { titre = Apprendre.texteNu((l as NSString).substring(with: m.range(at: 1))); continue }
                if place(n, dans: norme(Apprendre.nu(l))) != nil { return titre }
            }
        }
        return ""
    }

    // MARK: Un cas clinique, des questions, des descripteurs

    public struct Cas: Sendable, Equatable {
        public var situation: String, question: String
        /// Sur un élément : ce que le texte dit de faire dans ce lieu.
        public var cite: [String] = []
        /// Libre : le sujet, la correction, et la phrase du document de chaque ligne.
        public var sujet = "", attendus: [String] = [], sources: [String] = [], rejets = 0
    }
    public enum ReponseCas: Sendable, Equatable {
        case cas(Cas)
        /// Le texte ne dit rien de ce lieu.
        case lieu
        /// Une dose ou un volume : le cas entier est refusé.
        case dose
        case forme
    }
    public enum SourceCas: Sendable, Equatable { case element(String), document(String), aucune }
    private static let doseRx = Apprendre.Rx(#"^(?:mg|µg|μg|mcg|mL|ml|UI|J)(?:\z|/(?:kg|h|min))|^g\z"#), nombreTete = Apprendre.Rx(#"^[0-9.,\sà–-]+"#)
    private static let ctl2 = Apprendre.Rx("[\\u0000-\\u0008\\u000B-\\u001F\\u007F]"), esp = Apprendre.Rx("[ \\t\\u00A0]+"), fdl = Apprendre.Rx(" ?\\n ?")
    static func dose(_ t: String) -> Bool { Apprendre.valeurs(t).contains { doseRx.t(nombreTete.rep($0.v, "")) } }

    /// `iaCas`.
    public static func cas(_ o: JSON, _ source: SourceCas) -> ReponseCas {
        if source != .aucune, o["hors"] == .bool(true) { return .lieu }
        let brut = o["situation"].chaine ?? ""
        let sit = Apprendre.prefixe(Apprendre.trim(Apprendre.troisLignes.rep(fdl.rep(esp.rep(ctl2.rep(brut, " "), " "), "\n"), "\n\n")), 1800)
        let q0 = ligne(o["question"], 240), q = q0.isEmpty ? "Que faites-vous\u{a0}?" : q0
        guard Apprendre.long(sit) >= 80 else { return .forme }
        if dose(sit + " " + q) { return .dose }
        var c = Cas(situation: sit, question: q)
        switch source {
        case .aucune, .document:
            c.sujet = ligne(o["sujet"], 80)
            for a in liste(o["attendus"]) {
                if case .document(let doc) = source {
                    let t = ligne(a["t"], 240), s = ligne(a["src"], 320)
                    if Apprendre.long(t) < 8 || c.attendus.contains(t) || c.attendus.count >= 10 { continue }
                    if s.isEmpty || !citee(s, doc) { c.rejets += 1 } else { c.attendus.append(t); c.sources.append(s) }
                } else {
                    let t = ligne(a, 240)
                    if Apprendre.long(t) >= 8, !c.attendus.contains(t), c.attendus.count < 10 { c.attendus.append(t) }
                }
            }
            guard !c.sujet.isEmpty, c.attendus.count >= 2 else { return .forme }
            return c.attendus.contains(where: dose) ? .dose : .cas(c)
        case .element(let texte):
            let T = norme(texte)
            for v in (o["cite"].tableau ?? [o["cite"]]).prefix(24) {
                let x = ligne(v, 320)
                if !x.isEmpty, citee(x, norme: T), !c.cite.contains(x), c.cite.count < 12 { c.cite.append(x) }
            }
            guard !c.cite.isEmpty else { return .forme }
            c.cite = c.cite.enumerated().map { ($1, place(norme($1), dans: T) ?? 0, $0) }.sorted { ($0.1, $0.2) < ($1.1, $1.2) }.map(\.0)
            return .cas(c)
        }
    }

    public struct Question: Sendable, Equatable { public var q: String, rep: [String] }
    /// `iaQuiz` : nil sous deux questions reçues.
    public static func quiz(_ o: JSON, texte: String) -> [Question]? {
        let T = norme(texte)
        var out: [Question] = []
        for x in liste(o["questions"]) {
            let q = ligne(x["q"], 240)
            if Apprendre.long(q) < 12 || chiffre.t(q) || out.count >= 6 || out.contains(where: { $0.q == q }) { continue }
            var rep: [String] = []
            for v in (x["cite"].tableau ?? [x["cite"]]).prefix(8) {
                let c = ligne(v, 320)
                if !c.isEmpty, citee(c, norme: T), !rep.contains(c), rep.count < 6 { rep.append(c) }
            }
            if !rep.isEmpty { out.append(Question(q: q, rep: rep)) }
        }
        return out.count >= 2 ? out : nil
    }
    /// `iaMeshParse` : autant de noms que de sujets, sinon rien.
    public static func mesh(_ o: JSON, _ n: Int) -> [String]? {
        guard let t = o["t"].tableau, t.count == n else { return nil }
        return t.map { $0.chaine.map(Veille.terme) ?? "" }
    }

    // MARK: - La demande (`iaPrompt`, par la voie du serveur)

    static func section(_ t: String, _ v: String) -> String { "=== " + t + " ===\n" + Apprendre.trim(v) }
    static func demande(_ k: Tache, _ cons: String, _ regles: String, _ S: [String]) -> String {
        let c = Apprendre.trim(cons)
        return ([c.isEmpty ? k.consigne : c, regles] + S).joined(separator: "\n\n")
    }
    public static func demandeRelire(question: String, texte: String, reponse: String, consigne: String = "") -> String {
        demande(.relire, consigne, ContratsIA.regles["relire"]!, [section("QUESTION", question), section("TEXTE", texte), section("RÉPONSE", reponse)])
    }
    public static func demandeLire(parution: String, texte: String, article: Bool, consigne: String = "") -> String {
        demande(.lire, consigne, article ? ContratsIA.lireArticle : ContratsIA.lireResume, [section("PARUTION", parution), section("TEXTE", texte)])
    }
    public static func demandeCas(_ l: Lieu, texte: String, consigne: String = "") -> String {
        demande(.cas, consigne, ContratsIA.regles["cas"]!, [section("LIEU", l.rawValue), section("TEXTE", texte)])
    }
    public static func demandeCasLibre(_ l: Lieu, vus: [String], document: String? = nil, consigne: String = "") -> String {
        demande(.cas, consigne, document == nil ? ContratsIA.casLibre : ContratsIA.casSource,
                [section("LIEU", l.rawValue), section("SUJETS DES DERNIERS CAS LIBRES", vus.isEmpty ? "aucun" : vus.joined(separator: "\n"))] + (document.map { [section("DOCUMENT", $0)] } ?? []))
    }
    public static func demandeQuiz(texte: String, consigne: String = "") -> String {
        demande(.quiz, consigne, ContratsIA.regles["quiz"]!, [section("TEXTE", texte)])
    }
    public static func demandeMesh(titre: String, sujets: [String]) -> String {
        [ContratsIA.meshConsigne, ContratsIA.mesh, section("TITRE DU PROTOCOLE", titre),
         "=== SUJETS ===\n" + sujets.enumerated().map { "\($0.offset + 1). " + $0.element }.joined(separator: "\n")].joined(separator: "\n\n")
    }

    // MARK: - L'article joint (A1043)

    public static let articleMax = 90_000, articleMin = 200, pdfMax = 10 * 1024 * 1024, pdfPages = 100
    private static let ctl3 = Apprendre.Rx("[\\u0000-\\u0008\\u000B\\u000C\\u000E-\\u001F\\u007F]")
    /// `artTexte` : tel qu'il part, et tel que les citations y sont cherchées.
    public static func article(_ s: String) -> (texte: String, coupe: Bool) {
        let t = s.replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\r", with: "\n")
        let u = Apprendre.trim(Apprendre.troisLignes.rep(fdl.rep(esp.rep(ctl3.rep(t, " "), " "), "\n"), "\n\n"))
        return (Apprendre.prefixe(u, articleMax), Apprendre.long(u) > articleMax)
    }

    /// `iaTypo` : la ponctuation double ne commence jamais une ligne ; à l'affichage seulement.
    public static func typo(_ s: String) -> String { typoRx.rep(s, "\u{a0}$1").replacingOccurrences(of: "« ", with: "«\u{a0}") }
    private static let typoRx = Apprendre.Rx(" ([?!:;»])")

    // MARK: - Les mots d'un refus (`iaErrMsg`)

    public static func message(_ err: String, _ f: Fournisseur?, max: Int = 0) -> String {
        let n = f?.nom ?? "une IA"
        switch err {
        case "cle": return n + " refuse votre clé, ou elle est à ressaisir : ouvrez «\u{a0}Veille et IA\u{a0}»."
        case "modele": return "Aucun modèle n’est choisi, ou " + n + " ne le connaît plus : ouvrez «\u{a0}Veille et IA\u{a0}»."
        case "plafond": return "Le plafond du jour est atteint" + (max > 0 ? " (\(max) demandes)" : "") + ". Il repart demain."
            + (max > 0 && max < 60 ? " Un niveau d’usage plus haut le relève\u{a0}: ouvrez «\u{a0}Veille et IA\u{a0}»." : "")
        case "resume": return "PubMed ne donne pas de résumé pour cette parution, ou n’a pas répondu. Ouvrez-la vous-même."
        case "art": return "Le serveur de l’application ne sait pas encore lire un article joint (sa fonction « ia » est à mettre à jour). Lisez le résumé."
        case "debit": return n + " refuse pour l’instant : trop de demandes, ou crédit épuisé chez lui."
        case "refus": return n + " a décliné cette demande."
        case "coupe": return "La réponse a été coupée avant sa fin."
        case "demande": return n + " n’a pas accepté cette demande : elle est peut-être trop longue pour ce modèle."
        case "fournisseur": return n + " n’a pas répondu."
        case "delai": return n + " n’a pas répondu à temps. Réessayez."
        case "refuse": return "Cet envoi n’est pas permis depuis cet appareil ou ce compte."
        case "regle": return "Votre établissement ne permet pas de brancher cette clé."
        case "niveau": return "Votre établissement ne permet pas cette lecture d’office."
        case "deja": return "Cette demande est déjà en cours, peut-être depuis un autre appareil\u{a0}: rien n’est parti d’ici. Son résultat arrivera tout seul."
        case "change": return "Votre IA a été changée depuis un autre appareil : rien n’est parti. Vérifiez ci-dessus chez qui part la demande, puis réessayez."
        case "config": return "L’IA branchée n’est pas encore installée sur le serveur de l’application."
        case "forme": return "La réponse de " + n + " n’a pas la forme attendue."
        case "bad_request": return "Cette demande n’a pas été acceptée par le serveur de l’application."
        case "dose": return "Ce cas cite une dose ou un volume : il n’est pas affiché. Réessayez."
        default: return "Pas de réponse du serveur de l’application. Vérifiez la connexion."
        }
    }
}
