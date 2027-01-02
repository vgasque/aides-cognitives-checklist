import Foundation
import AidesModele

/// Une clé branchée, telle que l'app la connaît : jamais la clé (`iaSrvKey`).
public struct CleIA: Sendable, Equatable, Identifiable {
    public var f: IA.Fournisseur, modele: String
    /// Ses quatre derniers caractères.
    public var fin: String
    /// Celle qui sert.
    public var active = false
    public var id: String { f.rawValue }
    public init(f: IA.Fournisseur, modele: String, fin: String, active: Bool = false) { self.f = f; self.modele = modele; self.fin = fin; self.active = active }

    private static let modeleRx = Apprendre.Rx(#"^[A-Za-z0-9._:/-]{1,80}\z"#)
    public static func nomDeModele(_ v: JSON) -> String { v.chaine.map { modeleRx.t($0) ? $0 : "" } ?? "" }
    static func fin(_ v: JSON) -> String { String(String.UnicodeScalarView((v.chaine ?? "").unicodeScalars.filter { (0x21...0x7E).contains($0.value) }.prefix(4))) }
    public static func lue(_ k: JSON) -> CleIA? {
        guard let f = (k["p"].chaine ?? k["provider"].chaine).flatMap(IA.Fournisseur.init) else { return nil }
        return CleIA(f: f, modele: nomDeModele(k["m"].estNul ? k["model"] : k["m"]), fin: fin(k["h"].estNul ? k["hint"] : k["h"]), active: k["a"] == .bool(true) || k["active"] == .bool(true))
    }
}

/// Ce que l'établissement permet (`iaEtabNorm`, A898). Tenu par le serveur : l'app le dit, et s'y range.
public struct RegleIA: Sendable, Equatable {
    public var niveau: EtatIA.Niveau = .soutenu, plafond = 60, clePersonnelle = true
    public var fournisseurs: [IA.Fournisseur] = []
    public var consignes: [IA.Tache: String] = [:]
    public var cle: CleIA?
    /// Au bout de combien d'échanges l'IA écrit sans nouvelle question (A1302) ; nil : deux.
    public var tours: Int?

    public static func lue(_ E: JSON) -> RegleIA? {
        guard E.objet != nil else { return nil }
        var r = RegleIA()
        r.niveau = EtatIA.Niveau(rawValue: E["niv"].chaine ?? "").flatMap { $0 == .perso ? nil : $0 } ?? .soutenu
        r.plafond = EtatIA.plafonds.first { Double($0) == E["cap"].nombreJS } ?? 60
        r.clePersonnelle = E["perso"] != .bool(false)
        r.fournisseurs = E["four"].tableau.map { Veille.uniques($0.compactMap(\.chaine)).compactMap(IA.Fournisseur.init) } ?? IA.Fournisseur.allCases
        for k in IA.Tache.allCases { let c = EtatIA.consigne(E["cons"][k.rawValue], coupe: false); if !c.isEmpty { r.consignes[k] = c } }
        r.tours = (1...5).first { Double($0) == E["tours"].nombreJS }
        let K = E["key"]
        if let f = K["provider"].chaine.flatMap(IA.Fournisseur.init) { r.cle = CleIA(f: f, modele: CleIA.nomDeModele(K["model"]), fin: CleIA.fin(K["hint"])) }
        return r
    }
    /// `iaEtabMax` : le plafond de demandes, et celui des lectures d'office, que le niveau le plus haut ouvre.
    public static func max(_ r: RegleIA?) -> (plafond: Int, office: Int) {
        let i = r?.niveau.rang ?? 2
        return (min(r?.plafond ?? 60, [15, 30, 60][i]), [0, 5, 20][i])
    }
    public static func ouvre(_ r: RegleIA?, _ n: EtatIA.Niveau) -> Bool { r.map { n.rang <= $0.niveau.rang && (n.jeu?.plafond ?? 0) <= $0.plafond } ?? true }
}

/// Les réglages de l'IA d'un compte (`sanitizeIa`), au format de la PWA : ils se synchronisent avec elle (`user_state`, clé `ia`).
public struct EtatIA: Sendable, Equatable {
    /// `IA_NIV` : un niveau est un NOM donné à un jeu de réglages ; il se calcule, il n'est gardé nulle part (A896).
    public enum Niveau: String, CaseIterable, Sendable, Identifiable {
        case limite = "lim", normal = "nor", soutenu = "sou", perso
        public var id: String { rawValue }
        public static let choix: [Niveau] = [.limite, .normal, .soutenu]
        public var nom: String { switch self { case .limite: "Limité"; case .normal: "Normal"; case .soutenu: "Soutenu"; case .perso: "Personnalisé" } }
        public var dit: String {
            switch self { case .limite: "Seulement quand vous le demandez"; case .normal: "Lit aussi les nouvelles recommandations"; case .soutenu: "Lit tout ce qui compte"; case .perso: "Vos propres réglages" }
        }
        var rang: Int { Self.choix.firstIndex(of: self) ?? 0 }
        struct Jeu { var taches: Set<IA.Tache>, office: Bool, n: Int, plafond: Int, ferme: Int }
        var jeu: Jeu? {
            switch self {
            case .limite: Jeu(taches: [.relire, .lire, .cas], office: false, n: 5, plafond: 15, ferme: 0)
            case .normal: Jeu(taches: Set(IA.Tache.allCases), office: true, n: 5, plafond: 30, ferme: 2)
            case .soutenu: Jeu(taches: Set(IA.Tache.allCases), office: true, n: 20, plafond: 60, ferme: 3)
            case .perso: nil
            }
        }
    }
    public static let plafonds = [15, 30, 60], offices = [3, 5, 10, 20]

    public var active = false
    public var taches: Set<IA.Tache> = [.relire, .lire, .cas]
    public var consignes: [IA.Tache: String] = [:]
    /// `rev` : la révision, avec ou sans IA.
    public var revision = true
    /// Ce qui sert, tel que le serveur l'a dit en dernier ; ne voyage pas.
    public var cle: CleIA?
    public var cleEtablissement = false
    public var office = false, officeMax = 5
    /// Les lectures d'office du jour, sur cet appareil.
    public var officeJour = "", officeFaites = 0
    public var plafond = 15
    /// `bg` : ce que le serveur fait app fermée (A897) ; l'app native le garde tel quel.
    public var ferme = 0
    public var cu = 0.0
    /// Cet appareil a relu une fois l'état du compte : une version d'avant passait le curseur sans lire l'IA.
    public var confronte = false

    public init() {}

    private static let ctl = Apprendre.Rx("[\\u0000-\\u0008\\u000B\\u000C\\u000E-\\u001F]"), ctl7 = Apprendre.Rx("[\\u0000-\\u0008\\u000B\\u000C\\u000E-\\u001F\\u007F]")
    /// La consigne de l'utilisateur est coupée puis resserrée, celle de l'établissement l'inverse (les deux formes de la PWA).
    static func consigne(_ v: JSON, coupe: Bool) -> String {
        guard let s = v.chaine else { return "" }
        return coupe ? Apprendre.trim(Apprendre.prefixe(ctl7.rep(s, ""), 2000)) : Apprendre.prefixe(Apprendre.trim(ctl.rep(s, "")), 2000)
    }
    private static let jourRx = Apprendre.Rx(#"^[0-9]{4}-[0-9]{2}-[0-9]{2}\z"#)

    public static func lu(_ x: JSON) -> EtatIA {
        var o = EtatIA()
        func un(_ L: [Int], _ v: JSON) -> Int? { v.estNul ? nil : L.first { Double($0) == v.nombreJS } }
        let cap = un(plafonds, x["cap"]), neuf = x["on"] != .bool(true) && cap == nil
        o.active = x["on"] == .bool(true); o.revision = x["rev"] != .bool(false)
        if let k = CleIA.lue(x["srv"]) { o.cle = k; o.cle?.active = false; o.cleEtablissement = x["srv"]["e"] == .bool(true) }
        if let c = x["cu"].nombre, c.isFinite, c > 0 { o.cu = c }
        o.office = x["auto"]["on"] == .bool(true); o.officeMax = un(offices, x["auto"]["n"]) ?? 5
        let d = x["aj"]["d"].texteJS
        o.officeJour = jourRx.t(d) ? d : ""; o.officeFaites = Int(max(0, min(999, (x["aj"]["n"].nombreJS ?? 0).rounded(.down))))
        o.plafond = cap ?? (neuf ? 15 : 60)
        o.taches = Set(IA.Tache.allCases.filter { $0 == .quiz && neuf ? false : x["t"][$0.rawValue] != .bool(false) })
        for k in IA.Tache.allCases { let c = consigne(x["cons"][k.rawValue], coupe: true); if !c.isEmpty { o.consignes[k] = c } }
        o.ferme = x["bg"].nombre.flatMap { [0, 1, 2, 3].contains($0) ? Int($0) : nil } ?? o.niveauSansFerme.jeu?.ferme ?? 0
        o.confronte = x["tc"] == .bool(true)
        o.normer()
        return o
    }
    /// `iaBgNorm` : lire app fermée est une lecture d'office.
    mutating func normer() { if ferme > 1, !(office && taches.contains(.lire)) { ferme = 1 } }

    private func bloc() -> [String: JSON] {
        ["on": .bool(active), "rev": .bool(revision), "cap": .number(Double(plafond)), "bg": .number(Double(ferme)), "cu": .number(cu),
         "t": .object(Dictionary(uniqueKeysWithValues: IA.Tache.allCases.map { ($0.rawValue, .bool(taches.contains($0))) })),
         "cons": .object(Dictionary(uniqueKeysWithValues: IA.Tache.allCases.map { ($0.rawValue, .string(consignes[$0] ?? "")) })),
         "auto": ["on": .bool(office), "n": .number(Double(officeMax))]]
    }
    public var json: JSON {
        var o = bloc()
        if let cle {
            var s: [String: JSON] = ["p": .string(cle.f.rawValue), "m": .string(cle.modele), "h": .string(cle.fin)]
            if cleEtablissement { s["e"] = .bool(true) }
            o["srv"] = .object(s)
        } else { o["srv"] = .null }
        o["aj"] = ["d": .string(officeJour), "n": .number(Double(officeFaites))]
        if confronte { o["tc"] = .bool(true) }
        return .object(o)
    }
    /// `etatOut('ia')`.
    public var aEnvoyer: JSON { .object(bloc()) }
    /// Ce qui se synchronise (`iaCfg`) : le changer date l'état.
    public var reglages: JSON { var o = bloc(); o["cu"] = nil; return .object(o) }

    /// `iaNivSans`, `iaNiveau`, `iaNivPose`.
    var niveauSansFerme: Niveau {
        Niveau.choix.first { let P = $0.jeu!; return plafond == P.plafond && office == P.office && (!P.office || officeMax == P.n) && taches == P.taches } ?? .perso
    }
    public var niveau: Niveau { let k = niveauSansFerme; return k != .perso && ferme == k.jeu!.ferme ? k : .perso }
    public mutating func poser(_ n: Niveau) {
        guard let P = n.jeu else { return }
        taches = P.taches; office = P.office; if P.office { officeMax = P.n }
        plafond = P.plafond; ferme = P.ferme; active = true
    }
    /// `iaEtabBorne` : les réglages se rangent sous la règle de l'établissement.
    public mutating func borner(_ r: RegleIA?) {
        guard r != nil else { return }
        let M = RegleIA.max(r)
        if plafond > M.plafond { plafond = Self.plafonds.last { $0 <= M.plafond } ?? 15 }
        if M.office == 0 { office = false } else if officeMax > M.office { officeMax = Self.offices.last { $0 <= M.office } ?? 3 }
        normer()
    }
    /// `etatMerge('ia')` : les réglages vont en bloc, le plus récent gagne.
    public static func fusion(_ l: EtatIA, _ rem: JSON) -> (v: EtatIA, change: Bool, pousse: Bool) {
        let r = lu(rem)
        guard r.cu > l.cu else { return (l, false, l.cu > r.cu) }
        var v = l
        v.active = r.active; v.taches = r.taches; v.consignes = r.consignes; v.revision = r.revision; v.office = r.office; v.officeMax = r.officeMax; v.cu = r.cu
        if plafonds.contains(where: { Double($0) == rem["cap"].nombreJS }) { v.plafond = r.plafond }
        if let b = rem["bg"].nombre, [0, 1, 2, 3].contains(b) { v.ferme = r.ferme }
        return (v, true, false)
    }
}
