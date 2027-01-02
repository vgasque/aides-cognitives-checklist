import Foundation
import AidesModele

// LA VEILLE BIBLIOGRAPHIQUE (A852-A1523 de la PWA ; A2202 ici). Pour chaque élément validé que l'on peut modifier, ce qui est
// PARU depuis sa validation. Un calcul, pas un journal : (termes, date de validation) → une recherche PubMed. Port des
// fonctions `veille*` de la PWA, comparé à elle par `natif/outils/vecteurs-veille.mjs` : même titre, mêmes termes, même
// requête sur les deux clients. Ici, le PUR : mots, requêtes, réponses relues, rapprochements. L'état est dans
// `EtatVeille.swift`, la recherche dans `RechercheVeille.swift`.

/// Une société suivie : sa revue dans PubMed (`ta`, l'abréviation NLM) ou, à défaut, son site.
public struct SocieteVeille: Sendable, Hashable, Identifiable {
    public var id: String, nom: String, ta: String, url: String
    public init(id: String, nom: String, ta: String, url: String) { self.id = id; self.nom = nom; self.ta = ta; self.url = url }
    /// Ajoutée par l'utilisateur (A863).
    public var ajoutee: Bool { id.hasPrefix("x") }
}

/// L'importance d'une parution, d'après le type que PubMed lui donne (`VEILLE_TIERS`) : jamais une couleur de danger.
public enum RangVeille: String, Sendable, CaseIterable {
    case reco, meta, essai, etude, reste
    public var mot: String {
        switch self {
        case .reco: "Recommandations"
        case .meta: "Méta-analyses et revues"
        case .essai: "Essais"
        case .etude: "Autres études"
        case .reste: "Cas cliniques, lettres, éditoriaux"
        }
    }
}

public struct Parution: Sendable, Hashable {
    public var titre: String, revue: String, date: String      // « AAAA-MM », « AAAA » ou ""
    public var rang: RangVeille
    /// Le chemin d'une page de la HAS (`u`), quand il est sûr.
    public var chemin: String?
    public init(titre: String, revue: String, date: String, rang: RangVeille, chemin: String? = nil) {
        self.titre = titre; self.revue = revue; self.date = date; self.rang = rang; self.chemin = chemin
    }
}

/// Ce que la veille lit d'un élément.
public struct ElementVeille: Sendable, Hashable, Identifiable {
    public var id: String, titre: String
    public var sources: [String], valideLe: String
    public var bibliotheque: String?
    public var estAide: Bool, brouillon: Bool
    /// Les sujets d'un protocole (`veilleSujetsDe`) ; vide pour une aide.
    public var sujets: [String]
    public init(_ e: Element, sujets: [String]? = nil) {
        let c = e.commun
        id = c.id; titre = c.titre; sources = c.sources; valideLe = c.valideLe; bibliotheque = c.bibliotheque
        estAide = e.estAide; brouillon = c.statut == .brouillon
        if let sujets { self.sujets = sujets } else if case .protocole(let p) = e { self.sujets = Veille.sujets(p.texte) } else { self.sujets = [] }
    }
    public var nom: String { let t = Apprendre.trim(titre); return t.isEmpty ? "Sans titre" : t }
}

/// Un descripteur MeSH vérifié : son nom et ses numéros d'arbre.
public struct DescripteurMeSH: Sendable, Hashable {
    public var nom: String, noms: [String], tn: [String]
}

public enum Veille {
    typealias Rx = Apprendre.Rx
    public static let api = "https://eutils.ncbi.nlm.nih.gov/entrez/eutils/"
    public static let age = 7 * 864e5

    public static let societes: [SocieteVeille] = [
        .init(id: "sfmu", nom: "SFMU", ta: "", url: "https://www.sfmu.org/"),
        .init(id: "sfar", nom: "SFAR", ta: "Anaesth Crit Care Pain Med", url: "https://sfar.org/"),
        .init(id: "srlf", nom: "SRLF", ta: "Ann Intensive Care", url: "https://www.srlf.org/"),
        .init(id: "sfc", nom: "SFC", ta: "Arch Cardiovasc Dis", url: "https://www.sfcardio.fr/"),
        .init(id: "has", nom: "HAS", ta: "", url: "https://www.has-sante.fr/"),
        .init(id: "erc", nom: "ERC", ta: "Resuscitation", url: "https://www.erc.edu/"),
        .init(id: "esc", nom: "ESC", ta: "Eur Heart J", url: "https://www.escardio.org/"),
        .init(id: "aha", nom: "AHA", ta: "Circulation", url: "https://www.heart.org/"),
        .init(id: "eusem", nom: "EUSEM", ta: "Eur J Emerg Med", url: "https://www.eusem.org/"),
        .init(id: "esicm", nom: "ESICM", ta: "Intensive Care Med", url: "https://www.esicm.org/"),
    ]

    // MARK: - Petits outils

    static func lg(_ s: String) -> Int { s.utf16.count }
    static func captures(_ rx: Rx, _ s: String) -> [[String]] {
        let ns = s as NSString
        return rx.dans(s).map { m in (0..<m.numberOfRanges).map { m.range(at: $0).location == NSNotFound ? "" : ns.substring(with: m.range(at: $0)) } }
    }
    static func uniques(_ l: [String]) -> [String] { var vu = Set<String>(); return l.filter { vu.insert($0).inserted } }

    /// Minuscules, sans accent, lettres seules (le reste : une espace).
    static func plat0(_ s: String, oe: Bool) -> String {
        var o = String.UnicodeScalarView()
        var x = s.lowercased()
        if oe { x = x.replacingOccurrences(of: "œ", with: "oe") }
        for c in x.decomposedStringWithCanonicalMapping.unicodeScalars {
            switch c.value {
            case 0x300...0x36F: continue
            case 0x61...0x7A: o.append(c)
            default: o.append(" ")
            }
        }
        return String(o)
    }
    static func motsDe(_ plat: String) -> [String] { plat.split(separator: " ").map(String.init) }
    /// `veillePlat`, en mots.
    static func plat(_ s: String) -> [String] { motsDe(plat0(s, oe: true)) }

    /// `veilleTerm` : lettres, chiffres, espace, tiret, apostrophe — rien qui puisse ouvrir ou fermer une clause PubMed.
    public static func terme(_ s: String) -> String {
        Apprendre.trim(Apprendre.blancs.rep(horsTerme.rep(Apprendre.prefixe(s, 60), " "), " "))
    }
    static let horsTerme = Rx("[^A-Za-zÀ-ÿ0-9 '’-]")

    public static func termes(_ v: JSON) -> [String] {
        Array(uniques((v.tableau ?? []).map { terme($0.texteJS) }.filter { lg($0) >= 2 }).prefix(6))
    }

    /// `veilleTier` : le niveau d'importance d'après les types de publication ; le plus fort gagne.
    public static func rang(_ types: [String]) -> RangVeille {
        let s = types.joined(separator: "|").lowercased()
        func a(_ l: String...) -> Bool { l.contains { s.contains($0) } }
        if a("guideline", "consensus development") { return .reco }
        if a("meta-analysis", "systematic review") { return .meta }
        if a("randomized controlled trial", "clinical trial") { return .essai }
        if a("case reports", "letter", "editorial", "comment", "news", "erratum", "biography", "historical article") { return .reste }
        return .etude
    }

    static let cleRx = Rx(#"^(?:pm:[0-9]{1,9}|fx:(?:has|afmu):[A-Za-z0-9_.]{3,24})\z"#)
    /// Une clé de parution : PubMed, la HAS, ou la revue de la SFMU.
    public static func cle(_ k: String) -> Bool { cleRx.t(k) }

    static let urlRx = Rx(#"^https://[a-z0-9.-]+\.[a-z]{2,}(?:/[^\s"'<>]*)?\z"#, .caseInsensitive)
    public static func adresse(_ s: String) -> Bool { urlRx.t(s) }

    // MARK: - Ce que les sources et le titre disent

    static let pmidRx = Rx(#"(?:PMID\s*:?\s*|pubmed\.ncbi\.nlm\.nih\.gov/)([0-9]{5,9})"#, .caseInsensitive)
    /// `veillePmids` : les numéros d'article cités dans les sources, cinq au plus.
    public static func pmids(_ sources: [String]) -> [String] {
        Array(uniques(sources.flatMap { captures(pmidRx, $0).map { $0[1] } }).prefix(5))
    }

    static let motsOutils = Rx(#"^(de|du|des|la|le|les|un|une|et|en|au|aux|sous|sur|par|pour|chez|avec|sans|dans|ou|the|of|and|or|not|prise|charge|conduite|tenir|protocole|aide)\z"#)
    static let sigleRx = Rx("(?:^|[^A-Za-zÀ-ÿ])[A-ZÀ-Ý]{2,6}(?![A-Za-zÀ-ÿ])")

    /// `veilleMotsTitre` : sans accent, sans chiffre, quatre lettres au moins — ou un sigle en capitales —, quatre mots au plus.
    public static func motsDuTitre(_ s: String) -> [String] {
        let sig = Set(captures(sigleRx, s).map { motsDe(plat0($0[0], oe: false)).joined(separator: " ") })
        return Array(uniques(motsDe(plat0(s, oe: false))).filter { ($0.count >= 4 || ($0.count >= 2 && sig.contains($0))) && !motsOutils.t($0) }.prefix(4))
    }

    /// `VEILLE_SIGLES` : les sigles d'urgence sans ambiguïté et leur descripteur, vérifié dans PubMed (A885).
    static let sigles: [String: String] = [
        "acr": "Heart Arrest", "rcp": "Cardiopulmonary Resuscitation", "mce": "Heart Massage", "cee": "Electric Countershock", "ecmo": "Extracorporeal Membrane Oxygenation",
        "avc": "Stroke", "ait": "Ischemic Attack Transient", "hsa": "Subarachnoid Hemorrhage", "htic": "Intracranial Hypertension", "tc": "Craniocerebral Trauma", "eme": "Status Epilepticus",
        "sca": "Acute Coronary Syndrome", "idm": "Myocardial Infarction", "fa": "Atrial Fibrillation", "acfa": "Atrial Fibrillation", "tv": "Tachycardia Ventricular",
        "fv": "Ventricular Fibrillation", "bav": "Atrioventricular Block", "hta": "Hypertension",
        "oap": "Pulmonary Edema", "ep": "Pulmonary Embolism", "tvp": "Venous Thrombosis", "bpco": "Pulmonary Disease Chronic Obstructive", "aag": "Status Asthmaticus", "sdra": "Respiratory Distress Syndrome",
        "iot": "Intubation Intratracheal", "isr": "Rapid Sequence Induction and Intubation", "vni": "Noninvasive Ventilation", "hpp": "Postpartum Hemorrhage", "acd": "Diabetic Ketoacidosis", "avp": "Accidents Traffic",
    ]
    static let horsLettres = Rx("[^A-Za-z]")
    static func clesDeSigles(_ s: String) -> [String] { captures(sigleRx, s).map { horsLettres.rep($0[0], "").lowercased() } }
    /// `veilleSigles` : deux termes au plus, dans l'ordre du titre.
    public static func siglesDuTitre(_ s: String) -> [String] { Array(uniques(clesDeSigles(s).compactMap { sigles[$0] }).prefix(2)) }

    static let partiesRx = Rx(#"\s+-\s+|\s*[–—:|]\s*"#), bas = Rx("[a-zà-ÿ]")
    /// `veillePartsTitre` (A1143) : les parties d'un titre à préfixe, la dernière d'abord ; une étiquette en capitales n'en est pas une.
    public static func partiesDuTitre(_ s: String) -> [String] {
        let P = partiesRx.rep(s, "\u{1}").components(separatedBy: "\u{1}").map(Apprendre.trim).filter { !$0.isEmpty }
        guard P.count >= 2 else { return [] }
        let min = bas.t(s)
        return Array(P.filter { !motsDuTitre($0).isEmpty && !(min && !bas.t($0)) }.reversed().prefix(3))
    }

    static let parentheses = Rx(#"\([^)]*\)"#)
    /// `veilleExprTitre` (A1089) : le titre entier en expression, de deux à huit mots.
    public static func expression(_ s: String) -> String {
        var t = motsDe(plat0(parentheses.rep(s, " "), oe: false))
        func bord(_ w: String) -> Bool { w.count < 2 || motsOutils.t(w) }
        while let f = t.first, bord(f) { t.removeFirst() }
        while let f = t.last, bord(f) { t.removeLast() }
        return (2...8).contains(t.count) ? t.joined(separator: " ") : ""
    }

    static let cleTitre = "t3:"
    /// `veilleAutoCle` : ce dont part le réglage automatique — les numéros d'article, à défaut les mots du titre.
    public static func cleAuto(titre: String, sources: [String]) -> String {
        let pm = pmids(sources)
        if !pm.isEmpty { return pm.joined(separator: ",") }
        return cleTitre + motsDuTitre(titre).joined(separator: " ") + partiesDuTitre(titre).map { "|" + motsDuTitre($0).joined(separator: " ") }.joined()
    }

    static let meshPasse = Rx(#"^(humans|animals|male|female|adult|aged|middle aged|young adult|adolescent|child|infant|aged, 80 and over|child, preschool|infant, newborn|acute disease|diagnosis, differential|emergencies|severity of illness index|drug therapy, combination|practice guidelines as topic|guideline adherence|treatment outcome|risk factors|time factors|retrospective studies|prospective studies|follow-up studies|prognosis|algorithms|societies, medical)\z"#, .caseInsensitive)

    private static func parCompte(_ c: [String: Int]) -> [String] {
        c.keys.sorted { c[$0]! != c[$1]! ? c[$0]! > c[$1]! : avant($0, $1) }
    }
    /// Comme `localeCompare` : à lettres égales, « b » passe avant « B ».
    static func avant(_ a: String, _ b: String) -> Bool {
        let r = Texte.compare(a, b)
        return r == .orderedSame ? b.utf16.lexicographicallyPrecedes(a.utf16) : r == .orderedAscending
    }

    /// `veilleTitreTermes` : le terme qu'un lot d'articles désigne sans ambiguïté (60 % des articles, trois au moins).
    public static func termesSurs(_ presence: [String: Int], _ n: Int) -> [String] {
        guard n >= 3 else { return [] }
        let L = parCompte(presence), seuil = Int((Double(n) * 0.6).rounded(.up))
        guard let a = L.first, presence[a]! >= seuil else { return [] }
        if L.count > 1, presence[L[1]]! >= seuil, Double(presence[L[1]]!) >= Double(presence[a]!) * 0.75 { return [a, L[1]] }
        return [a]
    }

    /// Un terme proposé et le nombre d'articles qui le portent.
    public struct Proposition: Sendable, Hashable { public var terme: String; public var n: Int }
    /// `veilleSugg` (A1041) : quand rien n'est sûr, les cinq descripteurs les plus fréquents, portés par deux articles au moins.
    public static func propositions(_ presence: [String: Int], _ n: Int) -> [Proposition] {
        guard n >= 3 else { return [] }
        return parCompte(presence.filter { $0.value >= 2 }).prefix(5).map { Proposition(terme: $0, n: presence[$0]!) }
    }

    // MARK: - Les requêtes

    static let reco = "(Practice Guideline[pt] OR Guideline[pt] OR Consensus Development Conference[pt])"
    /// `veilleQuery` : chaque terme comme descripteur et dans le titre ou le résumé ; bornée aux revues suivies, ou aux types
    /// qui comptent. `ou` : les sujets d'un protocole se réunissent.
    public static func requete(_ termes: [String], toutes: Bool, suivies: [String], parmi: [SocieteVeille], ou: Bool) -> String {
        var T = termes.map { "(\"\($0)\"[MeSH Terms] OR \"\($0)\"[Title/Abstract])" }.joined(separator: ou ? " OR " : " AND ")
        if ou && termes.count > 1 { T = "(" + T + ")" }
        let J = toutes ? [] : parmi.filter { !$0.ta.isEmpty && suivies.contains($0.id) }.map { "\"\($0.ta)\"[ta]" }
        return J.isEmpty ? T + " AND (Practice Guideline[pt] OR Guideline[pt] OR Consensus Development Conference[pt] OR Meta-Analysis[pt] OR Systematic Review[pt] OR Randomized Controlled Trial[pt])"
            : T + " AND (" + J.joined(separator: " OR ") + ")"
    }
    /// `veilleRecoQuery` (A882) : les recommandations, dans tout PubMed, le terme en étant le sujet.
    public static func requeteReco(_ termes: [String], ou: Bool) -> String {
        let T = termes.map { "(\"\($0)\"[MeSH Major Topic] OR \"\($0)\"[Title])" }.joined(separator: ou ? " OR " : " AND ")
        return (ou && termes.count > 1 ? "(" + T + ")" : T) + " AND " + reco
    }
    public static func cleRecherche(_ q: String, _ depuis: String) -> String { q + "|" + depuis + "|r2" }

    static let moisRx = Rx(#"^([0-9]{4})-([0-9]{2})"#)
    /// `veilleSince` : la date de validation, « AAAA/MM/01 » ; sans date, les douze derniers mois.
    public static func depuis(_ valideLe: String, maintenant: Date = .now, calendrier: Calendar = .current) -> String {
        if let m = captures(moisRx, valideLe).first { return m[1] + "/" + m[2] + "/01" }
        let c = calendrier.gregorien.dateComponents([.year, .month], from: maintenant.addingTimeInterval(-365 * 86400))
        return String(format: "%d/%02d/01", c.year ?? 0, c.month ?? 1)
    }

    /// `encodeURIComponent`.
    public static func enc(_ s: String) -> String {
        s.addingPercentEncoding(withAllowedCharacters: permis) ?? ""
    }
    private static let permis = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_.!~*'()")

    /// `veilleWebUrl` : la même recherche sur le site de PubMed — la veille se vérifie sans faire confiance à l'app.
    public static func lienDeRecherche(_ q: String, _ depuis: String) -> String {
        "https://pubmed.ncbi.nlm.nih.gov/?term=" + enc(q + " AND (\"" + depuis + "\"[Date - Entry] : \"3000\"[Date - Entry])") + "&sort=date"
    }

    /// `veilleLien` : l'adresse d'une parution, reconstruite de sa clé. Aucune adresse reçue n'est suivie.
    public static func lien(_ k: String, _ p: Parution?) -> String {
        if k.hasPrefix("pm:") { return "https://pubmed.ncbi.nlm.nih.gov/" + k.dropFirst(3) + "/" }
        if k.hasPrefix("fx:has:") { return "https://www.has-sante.fr/jcms/" + k.dropFirst(7) + (p?.chemin.map { "/fr/" + $0 } ?? "") }
        return "https://doi.org/10.1684/afmu." + k.dropFirst(8)
    }

    // MARK: - Les sujets d'un protocole (A1044)

    static let rubrique = Rx(#"^(introduction|preambule|generalites?|definitions?|epidemiologie|physiopathologie|rappels?( anatomiques?)?|anatomie|clinique|diagnostics?( positif| differentiels?)?|examens?( cliniques?| complementaires| paracliniques)?|interrogatoire|signes?( de gravite| cliniques)?|criteres?( de gravite)?|gravite|bilans?( biologiques?| paracliniques?| initial)?|imagerie|radiographies?|biologie|traitements?( medical)?|therapeutiques?|prise en charge.*|conduite a tenir.*|cat|orientation|hospitalisation|surveillance|evolution|complications?|prevention|education|sortie|consignes?( de sortie)?|ordonnances?|references?|bibliographie|sources?|annexes?|resume|points? cles?|a retenir|messages? cles?|objectifs?|algorithmes?|arbres? decisionnels?|contacts?|numeros? utiles|medicaments?|posologies?|doses?|materiel|indications?|contre indications?|antalgie|analgesie|immobilisation|suivi|reevaluation|cotations?|scores?|tableaux?|figures?|notes?)\z"#)
    /// `veilleSujKey`.
    public static func cleSujet(_ s: String) -> String { Apprendre.prefixe(plat(s).joined(separator: " "), 60) }

    static let titre12 = Rx(#"^#{1,2}\s+(.+)\z"#), cloture = Rx(#"^\s*```"#)
    static let numero = Rx(#"^(?:[0-9]+|[IVXLC]+|[A-Za-z])(?:[.)]|\s*[-–—:])\s*"#), finTitre = Rx(#"[\s:–—-]+\z"#)
    /// `veilleSujets` : les titres « # » et « ## » d'un protocole, hors rubriques passe-partout ; deux au moins, douze au plus.
    public static func sujets(_ md: String) -> [String] {
        var out: [String] = [], cles = Set<String>(), code = false
        for l in md.replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\r", with: "\n").components(separatedBy: "\n") {
            guard l.utf8.first == 0x23 || l.contains("```") else { continue }
            if cloture.t(l) { code.toggle() }
            guard !code, out.count < 12, let m = captures(titre12, l).first else { continue }
            let t = Apprendre.prefixe(Apprendre.trim(finTitre.rep(numero.rep(Apprendre.texteNu(m[1]), ""), "")), 80), k = cleSujet(t)
            if k.count >= 4, !rubrique.t(k), cles.insert(k).inserted { out.append(t) }
        }
        return out.count >= 2 ? out : []
    }
    public static func cleSujets(_ S: [String]) -> String { "p1:" + S.map(cleSujet).joined(separator: "|") }

    static let arbreRx = Rx(#"^[A-Z][0-9]{2}(?:\.[0-9]{3}){0,12}\z"#)
    public static func arbre(_ v: JSON) -> [String] { Array((v.tableau ?? []).compactMap(\.chaine).filter(arbreRx.t).prefix(12)) }
    /// Un terme de `a` est un ancêtre d'un terme de `b`.
    public static func englobe(_ a: [String], _ b: [String]) -> Bool { a.contains { x in b.contains { $0.hasPrefix(x + ".") } } }

    /// `veilleMots`.
    static func motsDeSujet(_ s: String) -> Set<String> { Set(plat(s).filter { $0.count >= 3 && !motsOutils.t($0) }) }

    /// `veilleSjReport` (A1047) : une correction suit sa section renommée — la moitié des mots en commun, sinon la même place.
    public static func reporter(_ avant: [String], _ apres: [String], _ d: [String: String]) -> (d: [String: String], deplaces: [(de: String, vers: String)]) {
        var out = d, moved: [(String, String)] = []
        let nk = apres.map(cleSujet), ok = avant.map(cleSujet)
        var pris = Set(nk.filter { out[$0] != nil })
        let neufs = apres.enumerated().filter { !ok.contains(nk[$0.offset]) }.map { (x: $0.element, k: nk[$0.offset], i: $0.offset) }
        func sim(_ a: String, _ b: String) -> Double {
            let A = motsDeSujet(a), B = motsDeSujet(b)
            guard !A.isEmpty, !B.isEmpty else { return 0 }
            let n = A.intersection(B).count
            return Double(n) / Double(A.count + B.count - n)
        }
        for (i, o) in avant.enumerated() {
            let k = ok[i]
            guard out[k] != nil, !nk.contains(k) else { continue }
            var best: (x: String, k: String, i: Int)?, bs = 0.0
            for n in neufs where !pris.contains(n.k) { let v = sim(o, n.x); if v > bs { bs = v; best = n } }
            if best == nil || bs < 0.5 {
                let lieu = neufs.first { $0.i == i && !pris.contains($0.k) }
                best = lieu.flatMap { sim(o, $0.x) > 0 ? $0 : nil }
            }
            guard let b = best else { continue }
            out[b.k] = out[k]; out[k] = nil; pris.insert(b.k); moved.append((o, b.x))
        }
        return (out, moved)
    }

    // MARK: - Lire PubMed

    /// Le texte d'un titre reçu (`veilleTxt`) : balises retirées, entités lues, 220 caractères.
    public static func texteRecu(_ s: String) -> String {
        Apprendre.trim(Apprendre.blancs.rep(Apprendre.prefixe(entites(balises.rep(s, "")), 220), " "))
    }
    static let balises = Rx(#"<(?:/?[A-Za-z][^>]*|!--.*?--|![^>]*|\?[^>]*)>"#, .dotMatchesLineSeparators)
    static let entiteRx = Rx(#"&(?:#([0-9]{1,7})|#[xX]([0-9A-Fa-f]{1,6})|([A-Za-z][A-Za-z0-9]{1,9}));"#)
    static let nommees: [String: String] = [
        "amp": "&", "lt": "<", "gt": ">", "quot": "\"", "apos": "'", "nbsp": "\u{a0}", "ndash": "–", "mdash": "—", "hellip": "…",
        "lsquo": "‘", "rsquo": "’", "ldquo": "“", "rdquo": "”", "laquo": "«", "raquo": "»", "deg": "°", "plusmn": "±", "times": "×",
        "micro": "µ", "middot": "·", "le": "≤", "ge": "≥", "alpha": "α", "beta": "β", "gamma": "γ", "delta": "δ", "kappa": "κ", "mu": "μ", "omega": "ω",
        "eacute": "é", "egrave": "è", "ecirc": "ê", "euml": "ë", "agrave": "à", "acirc": "â", "ccedil": "ç", "icirc": "î", "iuml": "ï", "ocirc": "ô", "ouml": "ö",
        "ugrave": "ù", "ucirc": "û", "uuml": "ü", "aacute": "á", "iacute": "í", "oacute": "ó", "uacute": "ú", "ntilde": "ñ", "auml": "ä", "szlig": "ß", "oelig": "œ",
        "Eacute": "É", "Egrave": "È", "Agrave": "À", "Ccedil": "Ç", "OElig": "Œ", "reg": "®", "trade": "™", "copy": "©",
    ]
    static func entites(_ s: String) -> String {
        guard s.contains("&") else { return s }
        let ns = s as NSString
        var o = "", p = 0
        for m in entiteRx.dans(s) {
            o += ns.substring(with: NSRange(location: p, length: m.range.location - p)); p = m.range.location + m.range.length
            func g(_ i: Int) -> String? { m.range(at: i).location == NSNotFound ? nil : ns.substring(with: m.range(at: i)) }
            let code = g(1).flatMap { UInt32($0) } ?? g(2).flatMap { UInt32($0, radix: 16) }
            o += code.flatMap(Unicode.Scalar.init).map { String(Character($0)) } ?? g(3).flatMap { nommees[$0] } ?? ns.substring(with: m.range)
        }
        return o + ns.substring(from: p)
    }

    /// Les identifiants d'une réponse `esearch`, et le nombre total annoncé.
    public static func identifiants(_ d: Data, max: Int, chiffres: Int = 9) -> (ids: [String], n: Int) {
        let r = (JSON.lire(d) ?? .null)["esearchresult"]
        let ids = (r["idlist"].tableau ?? []).map(\.texteJS).filter { (1...chiffres).contains($0.utf8.count) && $0.utf8.allSatisfy { (0x30...0x39).contains($0) } }
        return (Array(ids.prefix(max)), Swift.max(0, Swift.min(999_999, GardeFous.entierSur((r["count"].nombreJS ?? 0).rounded(.down)))))
    }

    static let triDate = Rx(#"^([0-9]{4})/([0-9]{2})"#)
    /// Les fiches d'une réponse `esummary` de PubMed.
    public static func fiches(_ d: Data, _ ids: [String]) -> [String: Parution] {
        let R = (JSON.lire(d) ?? .null)["result"]
        var o: [String: Parution] = [:]
        for id in ids {
            let v = R[id]
            guard v.objet != nil else { continue }
            let j = v["source"].texteJS.isEmpty ? v["fulljournalname"] : v["source"]
            o[id] = Parution(titre: texteRecu(v["title"].texteJS), revue: Apprendre.prefixe(j.texteJS, 90),
                             date: captures(triDate, v["sortpubdate"].texteJS).first.map { $0[1] + "-" + $0[2] } ?? "",
                             rang: rang((v["pubtype"].tableau ?? []).map(\.texteJS)))
        }
        return o
    }

    static let articleRx = Rx(#"<PubmedArticle(?:\s[^>]*)?>(.*?)</PubmedArticle>"#, .dotMatchesLineSeparators)
    static let meshRx = Rx(#"<MeshHeading(?:\s[^>]*)?>\s*<DescriptorName([^>]*)>(.*?)</DescriptorName>"#, .dotMatchesLineSeparators)
    /// Les descripteurs d'une réponse `efetch` : par article, le nom et s'il est majeur.
    static func descripteurs(_ d: Data) -> [[(t: String, majeur: Bool)]] {
        let s = String(decoding: d, as: UTF8.self)
        return captures(articleRx, s).map { a in
            captures(meshRx, a[1]).compactMap { m in
                let t = terme(entites(m[2]))
                return lg(t) < 2 || meshPasse.t(t) ? nil : (t, m[1].contains("MajorTopicYN=\"Y\""))
            }
        }
    }
    /// `veilleMesh`, d'après des articles cités : les deux descripteurs qui pèsent le plus (un majeur compte triple).
    public static func termesCites(_ d: Data) -> [String] {
        var c: [String: Int] = [:]
        for a in descripteurs(d) { for x in a { c[x.t, default: 0] += x.majeur ? 3 : 1 } }
        return Array(parCompte(c).prefix(2))
    }
    /// `veilleMesh`, d'après un titre : le terme sûr, le nombre d'articles indexés, les propositions.
    public static func termesDuLot(_ d: Data) -> (a: [String], n: Int, s: [Proposition]) {
        var pres: [String: Int] = [:], n = 0
        for a in descripteurs(d) where !a.isEmpty { n += 1; for t in Set(a.map(\.t)) { pres[t, default: 0] += 1 } }
        return (termesSurs(pres, n), n, propositions(pres, n))
    }

    /// Un article et son résumé, tels que PubMed les donne.
    public struct Resume: Sendable, Equatable {
        public var pmid: String, titre: String, revue: String, annee: String, resume: String
        /// Ce sur quoi les phrases d'un cas sont vérifiées, et la ligne « Source : ».
        public var texte: String { titre + "\n\n" + resume }
        public var source: String { "PMID " + pmid + " · " + titre + (revue.isEmpty ? "" : " · " + revue) + (annee.isEmpty ? "" : ", " + annee) }
    }
    private static let parasites = Rx(#"<(CommentsCorrectionsList|ReferenceList)\b.*?</\1>"#, .dotMatchesLineSeparators)
    private static let resumeRx = Rx(#"<Abstract(?:\s[^>]*)?>(.*?)</Abstract>"#, .dotMatchesLineSeparators)
    private static let partieRx = Rx(#"<AbstractText([^>]*)>(.*?)</AbstractText>"#, .dotMatchesLineSeparators)
    private static let etiquetteRx = Rx(#"\bLabel="([^"]*)""#), anneeRx = Rx("[0-9]{4}"), numeroRx = Rx(#"^[0-9]{1,9}\z"#)
    /// `apprPmParse` : sous 600 caractères de résumé, il n'y a pas de quoi corriger un cas.
    public static func resumes(_ d: Data) -> [Resume] {
        func net(_ s: String) -> String { Apprendre.trim(Apprendre.blancs.rep(entites(balises.rep(s, "")), " ")) }
        func bloc(_ n: String, _ s: String) -> String { captures(Rx("<\(n)(?:\\s[^>]*)?>(.*?)</\(n)>", .dotMatchesLineSeparators), s).first?[1] ?? "" }
        return captures(articleRx, String(decoding: d, as: UTF8.self)).compactMap { m in
            let a = parasites.rep(m[1], ""), j = bloc("Journal", a), pd = bloc("PubDate", bloc("JournalIssue", j))
            let r = captures(partieRx, captures(resumeRx, a).first?[1] ?? "").map { p in
                let e = entites(captures(etiquetteRx, p[1]).first?[1] ?? "")
                return (e.isEmpty ? "" : e + ": ") + net(p[2])
            }.joined(separator: "\n")
            let an = net(bloc("Year", pd)), jr = net(bloc("ISOAbbreviation", j))
            let x = Resume(pmid: net(bloc("PMID", a)), titre: Apprendre.prefixe(net(bloc("ArticleTitle", a)), 300), revue: jr.isEmpty ? net(bloc("Title", j)) : jr,
                           annee: an.isEmpty ? captures(anneeRx, bloc("MedlineDate", pd)).first?[0] ?? "" : an, resume: Apprendre.prefixe(r, 12000))
            return numeroRx.t(x.pmid) && !x.titre.isEmpty && Apprendre.long(x.resume) >= 600 ? x : nil
        }
    }

    private static func descripteur(_ id: String, _ v: JSON) -> Bool {
        let ui = v["ds_meshui"].texteJS
        return ui.isEmpty ? uid.t(id) : du.t(ui)
    }
    private static let uid = Rx(#"^68[0-9]+\z"#), du = Rx(#"^D[0-9]+\z"#)
    /// `veilleMeshFiches` : les fiches d'une réponse `esummary` de la base MeSH.
    public static func fichesMeSH(_ d: Data, _ ids: [String]) -> [DescripteurMeSH] {
        let R = (JSON.lire(d) ?? .null)["result"]
        return ids.compactMap { id in
            let v = R[id]
            let T = (v["ds_meshterms"].tableau ?? []).prefix(80).compactMap(\.chaine).map(terme).filter { lg($0) >= 2 }
            guard v.objet != nil, let nom = T.first, descripteur(id, v) else { return nil }
            return DescripteurMeSH(nom: nom, noms: T.map { $0.lowercased() }, tn: arbre(.array((v["ds_idxlinks"].tableau ?? []).map { $0["treenum"] })))
        }
    }
    /// `veilleMeshDe` : le descripteur dont c'est le nom, ou un synonyme.
    public static func reconnu(_ F: [DescripteurMeSH], _ n: String) -> DescripteurMeSH? {
        let k = n.lowercased()
        return F.first { $0.nom.lowercased() == k } ?? F.first { $0.noms.contains(k) }
    }
    /// `veilleMeshNoms` : les noms à proposer à la recherche d'un terme, huit au plus.
    public static func nomsMeSH(_ d: Data, _ ids: [String]) -> [String] {
        let R = (JSON.lire(d) ?? .null)["result"]
        return Array(uniques(ids.compactMap { id in
            let v = R[id], nom = terme(v["ds_meshterms"].tableau?.first?.texteJS ?? "")
            return v.objet != nil && descripteur(id, v) && lg(nom) >= 2 ? nom : nil
        }).prefix(8))
    }

    // MARK: - La HAS et la revue de la SFMU (A889)

    /// Une source lue à part de PubMed.
    public enum Flux: String, Sendable, CaseIterable {
        case has, afmu
        public var societe: String { self == .has ? "has" : "sfmu" }
        public var nom: String { self == .has ? "HAS" : "SFMU" }
        static func de(_ k: String) -> Flux? { k.hasPrefix("fx:") ? Flux(rawValue: k.split(separator: ":").dropFirst().first.map(String.init) ?? "") : nil }
    }
    static let adresseHAS = "https://www.has-sante.fr/feed/Rss2.jsp?id=p_3081452"
    static func adresseAFMU(_ annee: Int) -> String {
        "https://api.crossref.org/journals/2108-6591/works?rows=60&sort=published&order=desc&select=DOI,title,published&filter=from-pub-date:\(annee - 2)"
    }

    public struct Recue: Sendable, Equatable { public var k: String; public var p: Parution }

    static let itemRx = Rx(#"<item(?:\s[^>]*)?>(.*?)</item>"#, .dotMatchesLineSeparators)
    static let hasId = Rx(#"^https://www\.has-sante\.fr/jcms/([a-z]{1,6}_[0-9]{1,10})(?:/|\z)"#)
    static let hasChemin = Rx(#"^https://www\.has-sante\.fr/jcms/[a-z]{1,6}_[0-9]{1,10}/fr/([a-z0-9-]{1,200})\z"#)
    static let ponctuation = Rx(" ([:;?!])")
    /// `veilleFxHas` : le flux « Recommandations et guides » de la HAS.
    public static func lireHAS(_ d: Data) -> [Recue] {
        let s = String(decoding: d, as: UTF8.self)
        var out: [Recue] = []
        for it in captures(itemRx, s) where out.count < 80 {
            func g(_ n: String) -> String {
                guard let m = captures(Rx("<\(n)(?:\\s[^>]*)?>(.*?)</\(n)>", .dotMatchesLineSeparators), it[1]).first else { return "" }
                let x = Apprendre.trim(m[1])
                if x.hasPrefix("<![CDATA["), x.hasSuffix("]]>") { return String(x.dropFirst(9).dropLast(3)) }
                return entites(x)
            }
            let l = g("link").isEmpty ? g("guid") : g("link"), lk = Apprendre.trim(l)
            let t = ponctuation.rep(texteRecu(g("title")), "\u{a0}$1")
            guard let m = captures(hasId, lk).first, !t.isEmpty else { continue }
            out.append(Recue(k: "fx:has:" + m[1], p: Parution(titre: t, revue: "HAS", date: moisRSS(g("pubDate")), rang: .reco, chemin: captures(hasChemin, lk).first?[1])))
        }
        return out
    }
    private static func moisRSS(_ s: String) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX"); f.timeZone = TimeZone(identifier: "UTC")
        for m in ["EEE, d MMM yyyy HH:mm:ss zzz", "EEE, d MMM yyyy HH:mm:ss Z", "d MMM yyyy HH:mm:ss Z", "yyyy-MM-dd'T'HH:mm:ssXXXXX", "yyyy-MM-dd"] {
            f.dateFormat = m
            if let d = f.date(from: Apprendre.trim(s)) { f.dateFormat = "yyyy-MM"; return f.string(from: d) }
        }
        return ""
    }

    static let doiRx = Rx(#"^10\.1684/afmu\.([0-9]{4}\.[0-9]{3,6})\z"#)
    static func rangDuTitre(_ t: String) -> RangVeille {
        if rReco.t(t) { return .reco }
        if rMeta.t(t) { return .meta }
        if rEssai.t(t) { return .essai }
        return rReste.t(t) ? .reste : .etude
    }
    private static let rReco = Rx("guideline|recommendation|consensus|position (?:paper|statement)", .caseInsensitive), rMeta = Rx("meta-?analysis|systematic review", .caseInsensitive)
    private static let rEssai = Rx(#"randomi[sz]ed|(?<![A-Za-z0-9_])trial(?![A-Za-z0-9_])"#, .caseInsensitive), rReste = Rx(#"case report|(?<![A-Za-z0-9_])letter(?![A-Za-z0-9_])|editorial|erratum"#, .caseInsensitive)
    /// `veilleFxCrossref` : les Annales françaises de médecine d'urgence, décrites par Crossref.
    public static func lireAFMU(_ d: Data) -> [Recue] {
        ((JSON.lire(d) ?? .null)["message"]["items"].tableau ?? []).prefix(80).compactMap { x in
            let t = texteRecu(x["title"].tableau?.first?.texteJS ?? "")
            guard let m = captures(doiRx, x["DOI"].texteJS).first, !t.isEmpty else { return nil }
            let dp = x["published"]["date-parts"].tableau?.first?.tableau ?? [], y = dp.first?.nombreJS ?? 0, mo = dp.count > 1 ? dp[1].nombreJS ?? 0 : 0
            let date = (1990...2100).contains(y) ? "\(Int(y))" + ((1...12).contains(mo) ? String(format: "-%02d", Int(mo)) : "") : ""
            return Recue(k: "fx:afmu:" + m[1], p: Parution(titre: t, revue: "Ann Fr Med Urgence", date: date, rang: rangDuTitre(t)))
        }
    }

    // MARK: - Le rapprochement, sur l'appareil

    static let faibleFr = Rx(#"^(adulte|adultes|enfant|enfants|aigu|aigue|aigus|aigues|grave|graves|severe|severes|urgence|urgences|patient|patients|traitement|gestion|initiale|initial|hospitalier|hospitaliere|prehospitalier|prehospitaliere|recommandation|recommandations|guide|fiche|memo)\z"#)
    static let siglesFr: [String: String] = [
        "acr": "arret cardiaque", "rcp": "reanimation cardiopulmonaire", "avc": "accident vasculaire cerebral", "ait": "accident ischemique transitoire", "hsa": "hemorragie meningee",
        "htic": "hypertension intracranienne", "tc": "traumatisme cranien", "eme": "etat epileptique",
        "sca": "syndrome coronarien", "idm": "infarctus myocarde", "fa": "fibrillation atriale", "acfa": "fibrillation atriale", "oap": "oedeme pulmonaire", "ep": "embolie pulmonaire",
        "tvp": "thrombose veineuse profonde", "bpco": "bronchopneumopathie chronique obstructive", "aag": "asthme",
        "sdra": "detresse respiratoire", "iot": "intubation", "isr": "intubation sequence rapide", "vni": "ventilation invasive", "hpp": "hemorragie post partum", "acd": "acidocetose diabetique", "hta": "hypertension arterielle",
    ]
    static let faibleEn = Rx(#"^(acute|disease|diseases|syndrome|therapy|management|emergency|emergencies|intratracheal|induction|rapid|sequence|with)\z"#)
    static let synonymesEn: [String: [String]] = [
        "heart": ["cardiac"], "hemorrhage": ["bleeding", "haemorrhage"], "edema": ["oedema"], "craniocerebral": ["head", "brain", "cranial"], "pulmonary": ["lung", "copd"],
        "chronic": ["copd"], "obstructive": ["copd"], "hyperkalemia": ["hyperkalaemia"], "anaphylaxi": ["anaphylactic"], "asthmaticu": ["asthma"], "thrombosi": ["thromboembolism"], "embolism": ["thromboembolism"],
    ]
    static func singulier(_ w: String) -> String { w.count > 4 && (w.hasSuffix("s") || w.hasSuffix("x")) ? String(w.dropLast()) : w }

    /// `veilleFrMots` : les mots français qu'un titre donne à rapprocher (un sigle connu vaut ses mots).
    public static func motsFrancais(_ titre: String) -> [String] {
        let sg = clesDeSigles(titre).compactMap { siglesFr[$0] }
        return Array(uniques(plat(sg.isEmpty ? titre : sg.joined(separator: " ")).filter { $0.count >= 4 && !motsOutils.t($0) && !faibleFr.t($0) }.map(singulier)).prefix(4))
    }
    /// `veilleFxMatchFr` : un mot seul, les deux mots, ou tous sauf un.
    public static func rejointFr(_ mots: [String], _ titre: String) -> Bool {
        guard !mots.isEmpty else { return false }
        let W = Set(plat(titre).map(singulier))
        return mots.filter(W.contains).count >= (mots.count <= 2 ? mots.count : mots.count - 1)
    }
    /// `veilleFxMatchEn`.
    public static func rejointEn(_ terme: String, _ titre: String) -> Bool {
        let m = plat(terme).filter { $0.count >= 4 && !faibleEn.t($0) }.map(singulier)
        guard !m.isEmpty else { return false }
        let W = Set(plat(titre).map(singulier))
        return m.allSatisfy { W.contains($0) || (synonymesEn[$0] ?? []).contains { W.contains(singulier($0)) } }
    }

    /// `veilleDate` : « 03/2026 ».
    public static func moisAnnee(_ d: String) -> String {
        guard d.count >= 4 else { return "" }
        let p = d.split(separator: "-").map(String.init)
        return p.count > 1 ? p[1] + "/" + p[0] : p[0]
    }
}
