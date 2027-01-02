import Foundation
import AidesModele

// LES CAS CLINIQUES FICTIFS ET LES QUESTIONS DE L'IA (A855, A891, A895, A904-A907, A1038, A1048-A1050 de la PWA ; A2203 ici).
// Ce fichier est le calcul : quel élément, quel lieu, quel chapitre, ce qui est gardé. L'envoi est dans `AidesCompte/ServiceIA`.

/// Ce qui fait d'un exercice un cas.
public struct InfoCas: Sendable, Hashable {
    public var lieu: IA.Lieu
    /// Hors des aides : l'IA a choisi le sujet et écrit la correction.
    public var libre = false
    /// La correction est ce que le texte dit de faire dans ce lieu (`Exercice.rep`).
    public var cible = false
    /// La phrase du document qui fonde chaque ligne de la correction, et ce qu'est ce document.
    public var phrases: [String] = [], source = ""
}

public struct Chapitre: Sendable, Hashable { public var t: String, md: String }

extension Apprendre {
    private static let titre1 = Rx(#"^#\s+(.+)\z"#), barriere = Rx(#"^\s*```"#)

    /// `apprChapitres` : les titres « # » d'un protocole qui en porte au moins deux, chacun d'au moins trois lignes.
    public static func chapitres(_ md: String) -> [Chapitre] {
        var out: [(t: String, L: [String])] = [], code = false
        for l in md.replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\r", with: "\n").components(separatedBy: "\n") {
            if barriere.t(l) { code.toggle() }
            if !code, let m = titre1.dans(l).first {
                let t = prefixe(texteNu((l as NSString).substring(with: m.range(at: 1))), 120)
                out.append((t.isEmpty ? "Sans titre" : t, []))
            } else if !out.isEmpty { out[out.count - 1].L.append(l) }
        }
        let C = out.map { Chapitre(t: $0.t, md: trim($0.L.joined(separator: "\n"))) }
            .filter { $0.md.components(separatedBy: "\n").filter { !texteNu($0).isEmpty }.count >= 3 }
        return C.count >= 2 ? C : []
    }
    /// `apprChapPropose` : pas joué récemment, sinon le plus anciennement joué.
    public static func chapitrePropose(_ C: [Chapitre], _ joues: [String]) -> Int {
        if let i = C.firstIndex(where: { !joues.contains($0.t) }) { return i }
        var best = 0, bi = Int.max
        for (k, c) in C.enumerated() { if let p = joues.firstIndex(of: c.t), p < bi { bi = p; best = k } }
        return best
    }
    /// `iaTexteMd` : un chapitre à la forme de `texte(_:)`.
    static func texteMd(_ titre: String, _ md: String) -> String {
        let L = [texteNu(titre), ""] + md.components(separatedBy: "\n").map { trim(nu($0)) }
        return prefixe(trim(troisLignes.rep(L.joined(separator: "\n"), "\n\n")), 24000)
    }
    /// `apprMdDeTexte` : le texte d'une aide, rendu en Markdown.
    public static func mdDeTexte(_ t: String) -> String {
        var out: [String] = [], vide = true
        for l in t.components(separatedBy: "\n").dropFirst() {
            let x = trim(l)
            if x.isEmpty { vide = true; out.append(""); continue }
            out.append(x.hasPrefix("- ") ? x : vide ? "## " + x : x); vide = false
        }
        return trim(out.joined(separator: "\n"))
    }
    /// `apprCasTexte` : tel que l'IA le reçoit, tel qu'on le dessine, et ligne à ligne.
    public static func casTexte(_ e: Element, _ c: Chapitre?) -> (texte: String, md: String, lignes: [String]) {
        let nom = nomDe(e), t = c.map { texteMd(nom + " — " + $0.t, $0.md) } ?? texte(e)
        let md: String = switch e { case .aide: mdDeTexte(t); case .protocole(let p): c?.md ?? p.texte }
        let L = t.components(separatedBy: "\n").dropFirst().map { trim($0.hasPrefix("- ") ? String($0.dropFirst(2)) : $0) }.filter { !$0.isEmpty }
        return (t, md, Array(L.prefix(60)))
    }
    public static func nomDe(_ e: Element) -> String { let t = trim(e.titre); return t.isEmpty ? "Sans titre" : t }
    /// `apprCasScore` : 0 = trop mince pour porter un cas.
    public static func richesse(_ e: Element) -> Int {
        let t = texte(e), L = t.components(separatedBy: "\n").filter { !trim($0).isEmpty }.count
        if long(t) < 300 || L < 6 { return 0 }
        var s = 1 + (L >= 14 ? 1 : 0) + (long(t) >= 1200 ? 1 : 0)
        if case .aide(let a) = e { s += 2 + (a.blocs.contains { $0.nature == .decision } ? 1 : 0) }
        return s
    }
    /// `apprCasChoix`. `L` : du plus riche au moins riche.
    public static func casChoix(_ L: [String], non: (String) -> Bool, vus: [String], tour: Int) -> String? {
        let C = L.filter { !non($0) }
        guard !C.isEmpty else { return nil }
        let haut = C.prefix(max(3, (C.count + 2) / 3)), frais = haut.filter { !vus.suffix(2).contains($0) }, P = frais.isEmpty ? Array(haut) : frais
        return P[((tour % P.count) + P.count) % P.count]
    }
    /// `apprCasSemaine` : un élément par lieu, sans répétition.
    public static func casSemaine(_ ids: [String], tour: Int) -> [(lieu: IA.Lieu, id: String)] {
        let n = ids.count, k = min(IA.Lieu.allCases.count, n)
        return (0..<k).map { (IA.Lieu.allCases[$0], ids[((tour * k + $0) % n + n) % n]) }
    }
    static func semaineEnNombres(_ w: String) -> (an: Int, n: Int) { let p = w.split(separator: "-").compactMap { Int($0) }; return p.count == 2 ? (p[0], p[1]) : (0, 0) }

    // MARK: - Une recommandation de PubMed, pour un cas libre (A1050)

    /// `apprPmQuery`.
    public static func requetePubMed(_ l: IA.Lieu, annee: Int) -> String {
        let q = switch l {
        case .urgences: #"("Emergency Service, Hospital"[mh] OR "emergency department"[tiab])"#
        case .regulation: #"("Emergency Medical Dispatch"[mh] OR "Emergency Medical Services"[mh] OR prehospital[tiab] OR "out-of-hospital"[tiab])"#
        case .smur: #"("Emergency Medical Services"[mh] OR prehospital[tiab] OR "out-of-hospital"[tiab])"#
        }
        return "(guideline[pt] OR practice guideline[pt] OR consensus[ti] OR recommendations[ti]) AND hasabstract AND \(q) AND \(annee - 8):3000[dp]"
    }

    // MARK: - La correction, marquée (`apprMarquer`, A905, A954-A955, A1048)

    public enum Marque: Int, Sendable { case ici, manque, partiel, differe
        public var mot: String { switch self { case .ici: ""; case .manque: "manque"; case .partiel: "≈ en partie"; case .differe: "△ diffère" } }
    }
    public struct LigneMarquee: Sendable, Hashable { public var md: String; public var marque: Marque? }
    public struct Rubrique: Sendable, Hashable, Identifiable {
        public var id: Int, titre: String, niveau: Int, lignes: [LigneMarquee]
        public var marquee: Bool { lignes.contains { $0.marque != nil } }
    }
    /// Ce qu'on montre sous la relecture, ou sous un cas ciblé : les rubriques, et ce qui n'a pas été retrouvé dans le texte.
    public struct Correction: Sendable, Equatable {
        public var rubriques: [Rubrique] = []
        /// Une remarque n'a pas pu être posée dans le texte : le détail s'ouvre de lui-même.
        public var perdu = false
        public var manquesPoses: Set<Int> = []
        public var marquee: Bool { rubriques.contains(where: \.marquee) }
    }
    private static let guillemets = Rx("[«»\"\u{201c}\u{201d}]"), barreRx = Rx(#"\s*\|\s*"#), finPonct = Rx(#"[\s.;:,]+\z"#), separateur = Rx(#"^\s*\|?[\s:|-]+\|?\s*\z"#)
    /// `apprNormCite`.
    public static func normeCitee(_ s: String) -> String {
        let t = String(String.UnicodeScalarView(texteNu(s).lowercased().unicodeScalars.map { ["\u{2018}", "\u{2019}", "\u{2bc}"].contains($0) ? "'" : $0 }))
        return trim(finPonct.rep(blancs.rep(barreRx.rep(guillemets.rep(t, ""), " "), " "), ""))
    }
    public static func correction(_ md: String, relecture r: IA.Relecture?, ici: [String]) -> Correction {
        var c = Correction(), R = [Rubrique(id: 0, titre: "", niveau: 0, lignes: [])]
        for l in decoupe(prefixe(sansMedias(md), 20000)) {
            if let m = titreRx.dans(l).first { R.append(Rubrique(id: R.count, titre: texteNu((l as NSString).substring(with: m.range(at: 2))), niveau: m.range(at: 1).length, lignes: [])) }
            else if !texteNu(l).isEmpty, !(l.contains("-") && l.contains("|") && separateur.t(l)) { R[R.count - 1].lignes.append(LigneMarquee(md: l, marque: nil)) }
        }
        let tx = R.map { $0.lignes.map { normeCitee(listeRx.rep($0.md, "")) } }
        func cherche(_ f: (String) -> Bool) -> (Int, Int)? {
            for (i, L) in tx.enumerated() { if let j = L.firstIndex(where: f) { return (i, j) } }
            return nil
        }
        func poser(_ cite: String, _ k: Marque) -> Bool {
            let n = normeCitee(cite)
            guard !n.isEmpty, let (i, j) = cherche({ !$0.isEmpty && IA.place(n, dans: $0) != nil }) ?? cherche({ long($0) >= 12 && IA.place($0, dans: n) != nil }) else { return false }
            if let d = R[i].lignes[j].marque, d.rawValue >= k.rawValue { return true }
            R[i].lignes[j].marque = k
            return true
        }
        if let r {
            for x in r.ecarts where !poser(x.cite, .differe) { c.perdu = true }
            for x in r.partiel where !poser(x.cite, .partiel) { c.perdu = true }
            for (i, x) in r.manques.enumerated() { if poser(x, .manque) { c.manquesPoses.insert(i) } else { c.perdu = true } }
        } else { for x in ici { _ = poser(x, .ici) } }
        c.rubriques = R.filter { !$0.lignes.isEmpty || !$0.titre.isEmpty }
        return c
    }
}

/// Un cas écrit cette semaine : rejoué sans nouvelle demande (A1038).
public struct CasEcrit: Sendable, Equatable {
    /// L'élément, ou « libre ».
    public var id: String, situation: String, question: String
    public var chapitre = "", lignes: [String] = [], sujet = "", phrases: [String] = [], source = ""
    /// Quand il a été écrit, et combien de fois un autre a été demandé à sa place : entre deux appareils, le plus grand `n`, puis le premier écrit.
    var at = 0.0, n = 0
}
public struct SemaineCas: Sendable, Equatable {
    public var w = "", faits: [IA.Lieu: String] = [:], ecrits: [IA.Lieu: CasEcrit] = [:]
    public init() {}
}
/// Le chapitre d'un cas ; `un` : « un chapitre à la fois », retenu pour cet élément.
public struct ChoixChapitre: Sendable, Equatable { public var un = false, joues: [String] = []; var u = 0.0; public init() {} }
public enum SourceLibre: String, CaseIterable, Sendable, Identifiable {
    case document = "doc", pubmed = "pm", aucune = ""
    public var id: String { rawValue }
    public var nom: String { switch self { case .document: "Un document"; case .pubmed: "Une recommandation de PubMed"; case .aucune: "Sans source" } }
    public var dit: String { switch self { case .document: "un PDF lu sur cet appareil · chaque ligne vérifiée"; case .pubmed: "récente, lue sur son résumé · chaque ligne vérifiée"; case .aucune: "correction non sourcée, à vérifier" } }
    /// Dans la rangée « Un sujet hors de vos aides ».
    public var court: String { switch self { case .document: "sur un document"; case .pubmed: "sur une recommandation de PubMed"; case .aucune: "non sourcé" } }
}

extension EtatApprendre {
    private static let ctl = Apprendre.Rx("[\\u0000-\\u0008\\u000B-\\u001F\\u007F]"), semRx = Apprendre.Rx(#"^[0-9]{4}-[0-9]{1,2}\z"#), pmRx = Apprendre.Rx(#"^[0-9]{1,9}\z"#)
    private static func id(_ v: JSON) -> String? { v.chaine.flatMap { GardeFous.idSur($0) && !GardeFous.cleInterdite($0) ? $0 : nil } }
    private static func t(_ v: JSON, _ n: Int) -> String { v.chaine.map { Apprendre.prefixe(Apprendre.trim(ctl.rep($0, " ")), n) } ?? "" }

    private static func num(_ v: JSON) -> Double { v.nombre.flatMap { $0.isFinite && $0 > 0 ? $0 : nil } ?? 0 }
    /// Une liste datée ; d'avant ce format, une simple chaîne prend son rang pour date.
    private static func dates(_ x: JSON, _ max: Int, _ lire: (JSON) -> String?) -> [Datee] {
        var m: [String: Double] = [:]
        for (i, e) in (x.tableau ?? []).enumerated() {
            guard let v = lire(e.chaine == nil ? e["v"] : e) else { continue }
            m[v] = Swift.max(m[v] ?? 0, e.chaine == nil ? num(e["at"]) : Double(i + 1))
        }
        return m.map { Datee(v: $0.key, at: $0.value) }.sorted { $0.at != $1.at ? $0.at < $1.at : EtatVeille.avant($0.v, $1.v) }.suffix(max)
    }

    mutating func lireIA(_ x: JSON) {
        modeIA = x["mode"].chaine == "ia"
        source = SourceLibre(rawValue: x["src"].chaine ?? "") ?? .aucune
        lieu = IA.Lieu(rawValue: x["lieu"].chaine ?? "") ?? .urgences
        for (k, v) in (x["ch"].objet ?? [:]).filter({ GardeFous.idSur($0.key) && !GardeFous.cleInterdite($0.key) && $0.value.objet != nil })
            .sorted(by: { let a = Self.num($0.value["u"]), b = Self.num($1.value["u"]); return a != b ? a > b : EtatVeille.avant($0.key, $1.key) }).prefix(EtatCompte.chapitresMax) {
            var c = ChoixChapitre(); c.u = Self.num(v["u"])
            c.un = v["t"].chaine == "c"
            c.joues = (v["j"].tableau ?? []).compactMap(\.chaine).filter { !Apprendre.trim($0).isEmpty }.map { Apprendre.prefixe($0, 120) }.suffix(4)
            chapitres[k] = c
        }
        horsLieu = Set((x["hl"].objet ?? [:]).keys.filter { k in
            let p = k.split(separator: "|", omittingEmptySubsequences: false).map(String.init)
            return p.count == 2 && GardeFous.idSur(p[0]) && !GardeFous.cleInterdite(p[0]) && IA.Lieu(rawValue: p[1]) != nil
        }.sorted(by: EtatVeille.avant).prefix(EtatCompte.horsLieuMax))
        libresDates = Self.dates(x["lib"], 12) { let s = Self.t($0, 80); return s.isEmpty ? nil : s }
        pubmedDates = Self.dates(x["pm"], 20) { $0.chaine.flatMap { Self.pmRx.t($0) ? $0 : nil } }
        casDates = Self.dates(x["cas"], 6, Self.id)
        let s = x["sem"], w = s["w"].texteJS
        guard Self.semRx.t(w) else { return }
        semaine.w = w
        for l in IA.Lieu.allCases {
            if let v = Self.id(s["f"][l.rawValue]) { semaine.faits[l] = v }
            let v = s["c"][l.rawValue]
            guard let i = Self.id(v["id"]) else { continue }
            var c = CasEcrit(id: i, situation: Self.t(v["s"], 1800), question: Self.t(v["q"], 240))
            c.lignes = (v["a"].tableau ?? []).map { Self.t($0, 320) }.filter { !$0.isEmpty }.prefix(12).map { $0 }
            if c.situation.isEmpty || c.question.isEmpty || i == "libre" && c.lignes.count < 2 { continue }
            c.chapitre = Self.t(v["ch"], 120); c.sujet = Self.t(v["sj"], 80); c.source = Self.t(v["o"], 240)
            c.at = Self.num(v["at"]); c.n = Int(min(999, Self.num(v["n"]).rounded(.down)))
            let r = (v["r"].tableau ?? []).map { Self.t($0, 320) }
            if r.count == c.lignes.count, r.allSatisfy({ !$0.isEmpty }) { c.phrases = r }
            semaine.ecrits[l] = c
        }
    }
    var jsonIA: [String: JSON] {
        func l(_ a: [String]) -> JSON { .array(a.map(JSON.string)) }
        func d(_ a: [Datee]) -> JSON { .array(a.map { ["v": .string($0.v), "at": .number($0.at)] }) }
        return ["mode": .string(modeIA ? "ia" : "sans"), "src": .string(source.rawValue), "lieu": .string(lieu.rawValue), "lib": d(libresDates), "pm": d(pubmedDates), "cas": d(casDates),
                "ch": .object(chapitres.mapValues { ["t": .string($0.un ? "c" : ""), "j": l($0.joues), "u": .number($0.u)] }),
                "hl": .object(Dictionary(uniqueKeysWithValues: horsLieu.map { ($0, .number(1)) })),
                "sem": ["w": .string(semaine.w), "f": .object(Dictionary(uniqueKeysWithValues: semaine.faits.map { ($0.key.rawValue, .string($0.value)) })),
                        "c": .object(Dictionary(uniqueKeysWithValues: semaine.ecrits.map { k, c in
                            (k.rawValue, ["id": .string(c.id), "s": .string(c.situation), "q": .string(c.question), "ch": .string(c.chapitre), "a": l(c.lignes), "sj": .string(c.sujet), "r": l(c.phrases), "o": .string(c.source), "at": .number(c.at), "n": .number(Double(c.n))])
                        }))]]
    }
    /// La semaine en cours, vidée quand elle change.
    mutating func ouvrirSemaine(_ w: String) { if semaine.w != w { semaine = SemaineCas(); semaine.w = w } }
}

extension Bibliotheque {
    // MARK: - Ce que l'IA peut lire

    public func iaLit(_ e: Element) -> Bool { bibliothequeOuverteIA(e.commun.bibliotheque) }
    /// `libIaOk` : fermée à l'IA par son administrateur, aucun de ses éléments ne part (A899).
    public func bibliothequeOuverteIA(_ id: String?) -> Bool { envoi.partagees.first { $0.id == id }?.sansIA != true }

    /// `iaSave` : un réglage qui voyage date l'état.
    public func reglerIA(_ f: (inout EtatIA) -> Void) {
        var v = ia; f(&v); v.normer()
        if v.reglages != ia.reglages { v.cu = Self.tic(v.cu); etatSali("ia") }
        guard v != ia else { return }
        ia = v; enregistrerIA()
    }
    public func iaRecue(_ d: JSON) {
        let m = EtatIA.fusion(ia, d)
        if m.change { ia = m.v; enregistrerIA() }
        if m.pousse { etatSali("ia") }
    }
    public func iaConfrontee() { if !ia.confronte { ia.confronte = true; enregistrerIA() } }

    // MARK: - Quel cas ?

    /// Un cas de la semaine, tel que la page le montre.
    public struct CasHebdo: Sendable, Identifiable {
        public enum Etat: Sendable { case neuf, ecrit, fait }
        public var lieu: IA.Lieu, element: Element?, etat: Etat
        public var id: String { lieu.rawValue }
    }

    /// Ce qui peut porter un cas, du plus riche au moins riche (`apprCasEls`).
    public func casPossibles(parmi L: [Element]) -> [Element] {
        L.filter(iaLit).map { ($0, richesse($0)) }.filter { $0.1 > 0 }.sorted { $0.1 != $1.1 ? $0.1 > $1.1 : Apprendre.avantDansLOrdre($0.0.id, $1.0.id) }.map(\.0)
    }
    private func richesse(_ e: Element) -> Int { memoExercices.richesse(e) }
    private func casNon(_ id: String) -> Bool { apprendre.ecartes.contains(id) || apprendre.horsLieu.contains(id + "|" + apprendre.lieu.rawValue) }
    /// Le cas proposé (`apprCasSujet`).
    public func casPropose(_ C: [Element], _ d: Date = .now) -> Element? {
        let w = Apprendre.semaineEnNombres(Apprendre.semaine(d))
        let id = Apprendre.casChoix(C.map(\.id), non: casNon, vus: apprendre.casJoues, tour: w.an * 53 + w.n + apprendre.casJoues.count)
        return C.first { $0.id == id }
    }
    public func casAuHasard(_ C: [Element]) -> Element? {
        let P = C.filter { !casNon($0.id) }
        return (P.filter { $0.id != apprendre.casJoues.last }.randomElement()) ?? P.randomElement()
    }
    /// `apprCasHebdo` : le même tirage pour toute l'équipe.
    public func casDeLaSemaine(_ C: [Element], _ d: Date = .now) -> [CasHebdo] {
        let w = Apprendre.semaine(d), n = Apprendre.semaineEnNombres(w)
        var R = Apprendre.Tirage("cas\(n.an)")
        let ids = R.melange(C.filter { !apprendre.ecartes.contains($0.id) }.sorted { Apprendre.avantDansLOrdre($0.id, $1.id) }.map(\.id))
        return Apprendre.casSemaine(ids, tour: n.n).map { c in
            let libre = apprendre.horsLieu.contains(c.id + "|" + c.lieu.rawValue), id = libre ? "libre" : c.id, s = apprendre.semaine
            let etat: CasHebdo.Etat = s.w != w ? .neuf : s.faits[c.lieu] == id ? .fait : s.ecrits[c.lieu]?.id == id ? .ecrit : .neuf
            return CasHebdo(lieu: c.lieu, element: libre ? nil : C.first { $0.id == c.id }, etat: etat)
        }
    }
    public func casGarde(_ l: IA.Lieu, _ id: String?) -> CasEcrit? {
        let s = apprendre.semaine
        return s.w == Apprendre.semaine() ? s.ecrits[l].flatMap { $0.id == id ?? "libre" ? $0 : nil } : nil
    }

    // MARK: - Jouer

    public func chapitres(de e: Element) -> [Chapitre] { if case .protocole(let p) = e { Apprendre.chapitres(p.texte) } else { [] } }
    /// Le chapitre sur lequel portera un cas : `nil` = tout le protocole.
    public enum PorteeCas: Sendable, Equatable { case retenue, tout, chapitre(Int) }
    public func chapitrePour(_ e: Element, _ p: PorteeCas) -> Int? {
        let C = chapitres(de: e)
        switch p {
        case .tout: return nil
        case .chapitre(let i): return C.indices.contains(i) ? i : nil
        case .retenue: return C.isEmpty || apprendre.chapitres[e.id]?.un != true ? nil : Apprendre.chapitrePropose(C, apprendre.chapitres[e.id]?.joues ?? [])
        }
    }
    public func seance(cas c: IA.Cas, sur e: Element, lieu l: IA.Lieu, chapitre ci: Int?, hebdo: Bool) -> SeanceRevision {
        let C = chapitres(de: e), ch = ci.flatMap { C.indices.contains($0) ? C[$0] : nil }, t = Apprendre.casTexte(e, ch)
        var x = Exercice(k: .libre, id: "cas", ctx: "Cas fictif écrit par une IA · " + l.rawValue + (C.isEmpty ? "" : " · " + (ch?.t ?? "tout le protocole")))
        x.q = IA.typo(c.situation) + "\n\n" + IA.typo(c.question); x.rep = c.cite.isEmpty ? t.lignes : c.cite; x.md = t.md
        x.cas = InfoCas(lieu: l, cible: !c.cite.isEmpty)
        var s = SeanceRevision(debut: Self.maintenant, el: e.id, empreinte: SeanceRevision.empreinte(e), exercices: [x])
        s.semaine = hebdo ? l : nil
        if !C.isEmpty { s.chapitre = .init(i: ch == nil ? -1 : ci!, lieu: l, hebdo: hebdo) }
        return s
    }
    /// Un cas vient d'être écrit : il est retenu, puis joué.
    public func casRecu(_ c: IA.Cas, sur e: Element, lieu l: IA.Lieu, portee p: PorteeCas, chapitre ci: Int?, hebdo: Bool) -> SeanceRevision {
        EtatApprendre.jouer(&apprendre.casDates, e.id, 6)
        if hebdo { apprendre.ouvrirSemaine(Apprendre.semaine()) }
        let avant = hebdo ? apprendre.semaine.ecrits[l] : nil
        // Un autre appareil l'a écrit entre-temps : c'est le sien qu'on joue, le même partout.
        if p == .retenue, let avant, avant.id == e.id, let s = rejouer(avant, sur: e, lieu: l) { enregistrerApprendre(); return s }
        let C = chapitres(de: e), ch = ci.flatMap { C.indices.contains($0) ? C[$0].t : nil }
        if !C.isEmpty {
            var k = apprendre.chapitres[e.id] ?? .init()
            if p == .tout { k.un = false } else if case .chapitre = p { k.un = true }
            if let ch { k.joues = (k.joues.filter { $0 != ch } + [ch]).suffix(4) }
            k.u = Self.tic(k.u); apprendre.chapitres[e.id] = k
        }
        if hebdo {
            var g = CasEcrit(id: e.id, situation: c.situation, question: c.question); g.chapitre = ch ?? ""; g.lignes = c.cite
            g.at = Self.tic(0); g.n = avant.map { $0.n + 1 } ?? 0   // en remplacer un, c'est en demander un autre
            apprendre.semaine.ecrits[l] = g
        }
        enregistrerApprendre()
        return seance(cas: c, sur: e, lieu: l, chapitre: ci, hebdo: hebdo)
    }
    /// Un cas gardé cette semaine se rejoue ; rien si son chapitre n'existe plus.
    public func rejouer(_ g: CasEcrit, sur e: Element, lieu l: IA.Lieu) -> SeanceRevision? {
        var ci: Int?
        if !g.chapitre.isEmpty { guard let i = chapitres(de: e).firstIndex(where: { $0.t == g.chapitre }) else { return nil }; ci = i }
        var c = IA.Cas(situation: g.situation, question: g.question); c.cite = g.lignes
        return seance(cas: c, sur: e, lieu: l, chapitre: ci, hebdo: true)
    }
    /// L'IA a dit que le texte ne dit rien de ce lieu (A1048).
    public func casHorsLieu(_ id: String, _ l: IA.Lieu) { apprendre.horsLieu.insert(id + "|" + l.rawValue); enregistrerApprendre() }

    public func seanceLibre(_ c: IA.Cas, lieu l: IA.Lieu, source: String, hebdo: Bool) -> SeanceRevision {
        let src = !c.sources.isEmpty && c.sources.count == c.attendus.count
        var x = Exercice(k: .libre, id: "cas", ctx: "Cas libre · écrit " + (src ? "par une IA d’après " + (source.hasPrefix("PMID") ? "PubMed" : "un document") : "et corrigé par une IA") + " · " + l.rawValue)
        x.q = IA.typo(c.situation) + "\n\n" + IA.typo(c.question); x.rep = Array(c.attendus.prefix(10))
        x.cas = InfoCas(lieu: l, libre: true, phrases: src ? Array(c.sources.prefix(10)) : [], source: src ? source : "")
        var s = SeanceRevision(debut: Self.maintenant, el: "", empreinte: "", exercices: [x])
        s.sujet = c.sujet; s.semaine = hebdo ? l : nil
        return s
    }
    public func casLibreRecu(_ c: IA.Cas, lieu l: IA.Lieu, source: String, pmid: String?, hebdo: Bool) -> SeanceRevision {
        EtatApprendre.jouer(&apprendre.libresDates, c.sujet, 12)
        if let pmid { EtatApprendre.jouer(&apprendre.pubmedDates, pmid, 20) }
        if hebdo {
            apprendre.ouvrirSemaine(Apprendre.semaine())
            var g = CasEcrit(id: "libre", situation: c.situation, question: c.question)
            g.lignes = c.attendus; g.sujet = c.sujet; g.phrases = c.sources; g.source = source
            g.at = Self.tic(0); g.n = apprendre.semaine.ecrits[l].map { $0.n + 1 } ?? 0
            apprendre.semaine.ecrits[l] = g
        }
        enregistrerApprendre()
        return seanceLibre(c, lieu: l, source: source, hebdo: hebdo)
    }
    public func rejouerLibre(_ g: CasEcrit, lieu l: IA.Lieu) -> SeanceRevision {
        var c = IA.Cas(situation: g.situation, question: g.question)
        c.attendus = g.lignes; c.sources = g.phrases; c.sujet = g.sujet
        return seanceLibre(c, lieu: l, source: g.source, hebdo: true)
    }
    /// Le cas de la semaine est fait dès que sa correction est montrée (A1038).
    public func casMontre(_ s: SeanceRevision) {
        guard let l = s.semaine, let x = s.exercice, let c = x.cas else { return }
        apprendre.ouvrirSemaine(Apprendre.semaine())
        apprendre.semaine.faits[l] = c.libre ? "libre" : s.el
        enregistrerApprendre()
    }

    /// Des questions écrites par l'IA (A878).
    public func seance(questions Q: [IA.Question], sur e: Element) -> SeanceRevision {
        let X = Q.prefix(4).enumerated().map { i, q in
            var x = Exercice(k: .libre, id: "qia\(i)", ctx: "Question écrite par votre IA")
            x.ia = true; x.q = q.q; x.rep = q.rep; x.md = q.rep.map { "- " + $0 }.joined(separator: "\n")
            return x
        }
        return SeanceRevision(debut: Self.maintenant, el: e.id, empreinte: SeanceRevision.empreinte(e), exercices: X)
    }
    /// Les exercices que la façon retenue tire du texte (`apprTirage`).
    public func tirage(_ e: Element, ouvertes: Bool) -> [Exercice] { ouvertes ? exercices(de: e).filter { $0.k == .libre } : exercices(de: e) }

    public func choisirFacon(ia oui: Bool) { if apprendre.modeIA != oui { apprendre.modeIA = oui; apprendre.cu = Self.tic(apprendre.cu); enregistrerApprendre() } }
    public func choisirLieu(_ l: IA.Lieu) { if apprendre.lieu != l { apprendre.lieu = l; apprendre.cu = Self.tic(apprendre.cu); enregistrerApprendre() } }
    public func choisirSource(_ s: SourceLibre) { if apprendre.source != s { apprendre.source = s; apprendre.cu = Self.tic(apprendre.cu); enregistrerApprendre() } }
}
