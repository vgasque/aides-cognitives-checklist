import Foundation
import AidesModele

/// L'état de la veille (`sanitizeVeille`), au format de la PWA : il se synchronise avec elle (`user_state`, clé `veille`).
public struct EtatVeille: Sendable, Equatable {
    /// Ce qu'on a fait d'une parution : lue, à confronter, écartée, remise à lire à la main ; "" = rien.
    public enum Issue: String, Sendable { case rien = "", lue = "lu", confronter = "cf", ecartee = "ec", remise = "re" }
    public struct Marque: Sendable, Equatable {
        public var s: Issue = .rien, a: Double = 0, u: Double = 0, enAvant = false
        /// Une lecture d'office par l'IA (A893), gardée telle quelle : elle voyage avec la marque.
        var ia: JSON?
        /// Ce que la lecture d'office a dit (A893).
        public var lueParIA: IA.Verdict? { ia?["v"].chaine.flatMap(IA.Verdict.init) }
        public init() {}
        var classee: Bool { s != .rien || enAvant }
    }
    public enum Reglage: Sendable, Equatable {
        case pasDeVeille
        case aLaMain([String])
        /// Automatique, corrigé sujet par sujet : « - » ne pas suivre, « + » garder malgré une borne, « T:terme ». `n` : le nom de la
        /// section corrigée ; `r` : celle d'où la correction a été reportée.
        case sujets(d: [String: String], n: [String: String], r: [String: String])
    }
    /// Le terme d'un sujet de protocole.
    public struct Sujet: Sendable, Equatable {
        public var s: String, t: String, tn: [String]
        /// « inconnu » : le terme trouvé n'existe pas dans MeSH.
        public var inconnu = false
        public var d: Double = 0
    }
    /// Ce que la recherche a trouvé pour un élément (`ca`).
    public struct Trouve: Sendable, Equatable {
        public var at = 0.0, k = "", panne = false, ids: [String] = []
        public var a: [String] = [], ak = "", r = "", n = 0
        public var s: [Veille.Proposition] = [], sn = 0
        public var sk = "", so = "", ap = false, sa = 0.0, ta = 0.0, parIA = false, ad = 0.0, td = 0.0, sd = 0.0
        public var sj: [Sujet] = []
        public init() {}
    }

    public var active = false
    public var toutes = false                       // `scope` : « Toutes les revues »
    public var suivies: [String] = Veille.societes.map(\.id)
    public var ajoutees: [SocieteVeille] = []       // `socx`
    public var pause = ""                           // "", « inf » ou « AAAA-MM-JJ »
    public var at = 0.0, cu = 0.0
    public var reglages: [String: Reglage] = [:]    // `els`
    public var reglagesLe: [String: Double] = [:]   // `elu`
    public var marques: [String: Marque] = [:]      // `st`
    public var parutions: [String: Parution] = [:]  // `pub`
    public var trouves: [String: Trouve] = [:]      // `ca`
    public var flux: [String] = [], fluxLe = 0.0    // `fx`
    /// `lec` : les quarante dernières lectures d'office, entières, sur cet appareil (A893).
    public var lectures: [String: IA.Gardee] = [:]
    /// `tc` : cet appareil a déjà confronté ses termes à ceux du compte (A1523).
    public var confronte = false

    public init() {}

    public var societes: [SocieteVeille] { Veille.societes + ajoutees }
    public func enPause(_ jour: String) -> Bool { pause == "inf" || (!pause.isEmpty && pause >= jour) }

    /// Les RÉGLAGES qui se synchronisent en bloc (`veilleCfg`).
    public struct Reglages: Equatable { var a: Bool, b: [String], c: [SocieteVeille], d: String, e: [String: Reglage], f: Bool }
    public var bloc: Reglages { Reglages(a: toutes, b: suivies, c: ajoutees, d: pause, e: reglages, f: active) }

    // MARK: - Lire (entrée unique, règle 5)

    private static func num(_ v: JSON) -> Double { v.nombre.flatMap { $0.isFinite && $0 > 0 ? $0 : nil } ?? 0 }
    private static func ref(_ s: String) -> Bool { GardeFous.idSur(s) && !GardeFous.cleInterdite(s) }
    private static func sstr(_ v: JSON, _ n: Int) -> String { Apprendre.prefixe(v.texteJS, n) }
    private static let jourRx = Apprendre.Rx(#"^[0-9]{4}-[0-9]{2}-[0-9]{2}\z"#), moisRx = Apprendre.Rx(#"^[0-9]{4}(?:-[0-9]{2})?\z"#)
    private static let socxRx = Apprendre.Rx(#"^x[a-z0-9]{1,12}\z"#), cheminRx = Apprendre.Rx(#"^[a-z0-9-]{1,200}\z"#)

    /// `veilleAvantOn` : un état d'avant le champ `on` vaut « activée » dès qu'il a servi.
    static func avantOn(_ x: JSON) -> Bool {
        func k(_ v: JSON) -> Bool { !(v.objet ?? [:]).isEmpty }
        return x["socs"].tableau != nil || num(x["at"]) > 0 || num(x["cu"]) > 0 || k(x["ca"]) || k(x["st"]) || k(x["els"]) || k(x["pub"])
            || num(x["fx"]["at"]) > 0 || !x["pause"].texteJS.isEmpty || x["scope"].chaine == "all" || !(x["socx"].tableau ?? []).isEmpty
    }

    public static func lu(_ x: JSON) -> EtatVeille {
        var o = EtatVeille()
        var ok = Veille.societes.map(\.id)
        for v in (x["socx"].tableau ?? []).prefix(20) {
            let id = v["id"].texteJS, nom = Apprendre.trim(sstr(v["n"], 40)), ta = Veille.terme(sstr(v["ta"], 80))
            let url = Veille.adresse(v["url"].texteJS) ? sstr(v["url"], 200) : ""
            guard socxRx.t(id), !nom.isEmpty, !ta.isEmpty || !url.isEmpty, !ok.contains(id) else { continue }
            o.ajoutees.append(SocieteVeille(id: id, nom: nom, ta: ta, url: url)); ok.append(id)
        }
        o.active = x["on"] == .bool(true) || (x["on"] != .bool(false) && avantOn(x))
        o.toutes = x["scope"].chaine == "all"
        o.suivies = x["socs"].tableau.map { Veille.uniques($0.compactMap(\.chaine).filter(ok.contains)) } ?? ok
        let p = x["pause"].texteJS
        o.pause = p == "inf" || jourRx.t(p) ? p : ""
        o.at = num(x["at"]); o.cu = num(x["cu"])

        for (k, v) in (x["els"].objet ?? [:]).sorted(by: { $0.key < $1.key }).suffix(600) where ref(k) && v.objet != nil {
            switch v["m"].chaine {
            case "off": o.reglages[k] = .pasDeVeille
            case "sj":
                var d: [String: String] = [:]
                for (q, z) in (v["d"].objet ?? [:]).sorted(by: { $0.key < $1.key }).prefix(24) {
                    let kk = Veille.cleSujet(q)
                    guard Veille.lg(kk) >= 4, !GardeFous.cleInterdite(kk), let z = z.chaine else { continue }
                    if z == "-" || z == "+" { d[kk] = z }
                    else if z.hasPrefix("T:") { let t = Veille.terme(String(z.dropFirst(2))); if Veille.lg(t) >= 2 { d[kk] = "T:" + t } }
                }
                func noms(_ s: JSON) -> [String: String] {
                    var m: [String: String] = [:]
                    for (q, z) in (s.objet ?? [:]).sorted(by: { $0.key < $1.key }).prefix(24) {
                        let kk = Veille.cleSujet(q)
                        if d[kk] != nil, let t = z.chaine, !Apprendre.trim(t).isEmpty { m[kk] = Apprendre.prefixe(t, 80) }
                    }
                    return m
                }
                if !d.isEmpty { o.reglages[k] = .sujets(d: d, n: noms(v["n"]), r: noms(v["r"])) }
            default: let t = Veille.termes(v["t"]); if !t.isEmpty { o.reglages[k] = .aLaMain(t) }
            }
        }
        for (k, v) in x["elu"].objet ?? [:] where ref(k) { let u = num(v); if u > 0 { o.reglagesLe[k] = u } }
        if o.reglagesLe.count > 1200 { o.reglagesLe = Dictionary(uniqueKeysWithValues: o.reglagesLe.sorted { ($0.value, $0.key) > ($1.value, $1.key) }.prefix(1200).map { $0 }) }

        for (k, v) in x["st"].objet ?? [:] where v.objet != nil && Veille.cle(k) {
            var m = Marque()
            m.s = Issue(rawValue: v["s"].chaine ?? "") ?? .rien; m.a = num(v["at"]); m.u = num(v["u"]) > 0 ? num(v["u"]) : m.a
            m.enAvant = v["star"] == .bool(true)
            if let e = v["ia"]["e"].chaine, ref(e), let w = v["ia"]["v"].chaine, ["contredit", "nuance", "confirme", "rien", "vide"].contains(w) {
                m.ia = ["e": .string(e), "v": .string(w), "at": .number(num(v["ia"]["at"]))]
            }
            if m.classee || m.u > 0 { o.marques[k] = m }
        }
        if o.marques.count > 3000 { o.marques = Dictionary(uniqueKeysWithValues: o.marques.sorted { ($0.value.u, $0.key) > ($1.value.u, $1.key) }.prefix(3000).map { $0 }) }

        let fx = Array((x["fx"]["ids"].tableau ?? []).compactMap(\.chaine).filter { $0.hasPrefix("fx:") && Veille.cle($0) }.prefix(200))
        let ca = (x["ca"].objet ?? [:]).filter { $0.value.objet != nil }.sorted { $0.key < $1.key }.suffix(600)
        var cite = Set(fx)
        for (_, v) in ca { for i in (v["ids"].tableau ?? []).prefix(50) { if let s = i.chaine { cite.insert(s) } } }
        let pub = x["pub"].objet ?? [:]
        for k in cite.sorted() where o.parutions.count < 3000 && Veille.cle(k) {
            guard let v = pub[k], v.objet != nil else { continue }
            let d = v["d"].texteJS, u = v["u"].texteJS
            o.parutions[k] = Parution(titre: sstr(v["t"], 220), revue: sstr(v["j"], 90), date: moisRx.t(d) ? d : "",
                                      rang: RangVeille(rawValue: v["ty"].chaine ?? "") ?? .etude, chemin: cheminRx.t(u) ? u : nil)
        }
        o.fluxLe = num(x["fx"]["at"]); o.flux = Veille.uniques(fx.filter { o.parutions[$0] != nil })
        for (k, v) in ca where ref(k) {
            var t = Trouve()
            t.at = num(v["at"]); t.k = sstr(v["k"], 1200); t.panne = v["e"].chaine == "net"
            t.ids = Array((v["ids"].tableau ?? []).compactMap(\.chaine).filter { o.parutions[$0] != nil }.prefix(50))
            t.a = Veille.termes(v["a"]); t.ak = sstr(v["ak"], 80); t.n = GardeFous.entierSur(num(v["n"]))
            let r = v["r"].chaine ?? ""; t.r = ["mots", "rare", "flou"].contains(r) ? r : ""
            for p in v["s"].tableau ?? [] where t.s.count < 5 {
                guard let a = p.tableau, let c = a.first?.chaine else { continue }
                let w = Veille.terme(c), n = GardeFous.entierSur((a.count > 1 ? a[1].nombreJS ?? 0 : 0).rounded(.down))
                if Veille.lg(w) >= 2, n > 0, n < 1000, !t.s.contains(where: { $0.terme == w }) { t.s.append(.init(terme: w, n: n)) }
            }
            t.sn = Swift.min(99, GardeFous.entierSur(num(v["sn"]))); t.sk = sstr(v["sk"], 1200)
            let so = v["so"].chaine ?? ""; t.so = ["ia", "tt"].contains(so) ? so : ""
            t.ap = v["ap"].nombreJS.map { $0 != 0 } ?? true
            t.sa = num(v["sa"]); t.ta = num(v["ta"]); t.parIA = v["to"].chaine == "ia"; t.ad = num(v["ad"]); t.td = num(v["td"]); t.sd = num(v["sd"])
            t.sj = (v["sj"].tableau ?? []).prefix(12).compactMap { y in
                guard let s = y["s"].chaine else { return nil }
                return Sujet(s: Apprendre.prefixe(s, 80), t: Veille.terme(y["t"].texteJS), tn: Veille.arbre(y["tn"]), inconnu: y["r"].chaine == "inconnu", d: num(y["d"]))
            }
            o.trouves[k] = t
        }
        o.confronte = x["tc"].nombre == 1
        o.lectures = lecturesLues(x["lec"])
        return o
    }

    mutating func bornerLectures() {
        while lectures.count > EtatCompte.lecturesMax, let k = lectures.min(by: { $0.value.a != $1.value.a ? $0.value.a < $1.value.a : Self.avant($1.key, $0.key) })?.key { lectures[k] = nil }
    }
    static func lecturesLues(_ x: JSON) -> [String: IA.Gardee] {
        var o = EtatVeille()
        for (k, v) in x.objet ?? [:] where Veille.cle(k) { if let g = IA.Gardee.lue(v) { o.lectures[k] = g } }
        o.bornerLectures()
        return o.lectures
    }
    /// La clé `lec` du compte.
    static func lecturesJSON(_ l: [String: IA.Gardee]) -> JSON { ["L": .object(l.mapValues(\.json))] }

    // MARK: - Écrire

    private static func t(_ l: [String]) -> JSON { .array(l.map(JSON.string)) }
    private static func m(_ d: [String: String]) -> JSON { .object(d.mapValues(JSON.string)) }
    private static func j(_ r: Reglage) -> JSON {
        switch r {
        case .pasDeVeille: ["m": "off", "t": .array([])]
        case .aLaMain(let l): ["m": "man", "t": t(l)]
        case .sujets(let d, let n, let r): ["m": "sj", "t": .array([]), "d": m(d), "n": m(n), "r": m(r)]
        }
    }
    static func j(_ x: Marque) -> JSON {
        var o: [String: JSON] = ["s": .string(x.s.rawValue), "at": .number(x.a), "u": .number(x.u)]
        if x.enAvant { o["star"] = .bool(true) }
        if let ia = x.ia { o["ia"] = ia }
        return .object(o)
    }
    private static func j(_ p: Parution) -> JSON {
        var o: [String: JSON] = ["t": .string(p.titre), "j": .string(p.revue), "d": .string(p.date), "ty": .string(p.rang.rawValue)]
        if let u = p.chemin { o["u"] = .string(u) }
        return .object(o)
    }
    private static func j(_ s: [Veille.Proposition]) -> JSON { .array(s.map { .array([.string($0.terme), .number(Double($0.n))]) }) }
    private static func j(_ s: [Sujet]) -> JSON {
        .array(s.map { ["s": .string($0.s), "t": .string($0.t), "tn": t($0.tn), "r": .string($0.inconnu ? "inconnu" : ""), "d": .number($0.d)] })
    }
    private static func j(_ c: Trouve) -> JSON {
        ["at": .number(c.at), "k": .string(c.k), "e": .string(c.panne ? "net" : ""), "ids": t(c.ids), "a": t(c.a), "ak": .string(c.ak), "n": .number(Double(c.n)), "r": .string(c.r),
         "s": j(c.s), "sn": .number(Double(c.sn)), "sk": .string(c.sk), "so": .string(c.so), "ap": .number(c.ap ? 1 : 0), "sa": .number(c.sa), "ta": .number(c.ta),
         "to": .string(c.parIA ? "ia" : ""), "ad": .number(c.ad), "td": .number(c.td), "sd": .number(c.sd), "sj": j(c.sj)]
    }
    private var reglagesJSON: [String: JSON] {
        ["on": .bool(active), "scope": .string(toutes ? "all" : "soc"), "socs": Self.t(suivies), "pause": .string(pause), "cu": .number(cu),
         "socx": .array(ajoutees.map { ["id": .string($0.id), "n": .string($0.nom), "ta": .string($0.ta), "url": .string($0.url)] }),
         "els": .object(reglages.mapValues(Self.j)), "elu": .object(reglagesLe.mapValues(JSON.number)), "st": .object(marques.mapValues(Self.j))]
    }
    public var json: JSON {
        var o = reglagesJSON
        o["at"] = .number(at); o["pub"] = .object(parutions.mapValues(Self.j)); o["ca"] = .object(trouves.mapValues(Self.j))
        o["fx"] = ["at": .number(fluxLe), "ids": Self.t(flux)]
        if confronte { o["tc"] = .number(1) }
        if !lectures.isEmpty { o["lec"] = .object(lectures.mapValues(\.json)) }
        return .object(o)
    }

    // MARK: - Ce qui voyage (A875, A1523)

    /// `etatLg` : la taille telle que Postgres l'écrit, une espace après chaque « , » et « : ».
    static func taille(_ v: JSON) -> Int {
        let s = String(decoding: v.ecrire(), as: UTF8.self)
        return s.utf16.count + s.utf8.reduce(0) { $0 + ($1 == 0x2C || $1 == 0x3A ? 1 : 0) }
    }
    static let tailleMax = 370_000

    /// `veilleCaOut` : pour chaque élément ses termes et leurs dates ; et les parutions classées, avec les éléments qui les citent.
    func termesAEnvoyer(_ max: Int) -> [String: JSON] {
        var ca: [String: [String: JSON]] = [:], pub: [String: JSON] = [:], fx: [String] = [], cite: [String: [String]] = [:], reste = max
        for id in trouves.keys.sorted(by: Self.avant) {
            let x = trouves[id]!
            var o: [String: JSON] = [:]
            if !x.ak.isEmpty, !x.ap {
                o = ["ak": .string(x.ak), "a": Self.t(x.a), "ad": .number(x.ad), "td": .number(x.td), "to": .string(x.parIA ? "ia" : ""), "r": .string(x.r), "ta": .number(x.ta)]
                if x.a.isEmpty { o["s"] = Self.j(x.s); o["sn"] = .number(Double(x.sn)) }
            }
            if !x.sk.isEmpty, !x.sj.isEmpty {
                o["sk"] = .string(x.sk); o["so"] = .string(x.so); o["sd"] = .number(x.sd); o["sa"] = .number(x.sa); o["sj"] = Self.j(x.sj)
            }
            if !o.isEmpty { let n = Self.taille(.object(o)) + Veille.lg(id) + 8; if n <= reste { reste -= n; ca[id] = o } }
            for k in x.ids where parutions[k] != nil && marques[k]?.classee == true { cite[k, default: []].append(id) }
        }
        for k in flux where parutions[k] != nil && marques[k]?.classee == true && cite[k] == nil { cite[k] = [] }
        let L = cite.keys.sorted { let a = marques[$0]!.a, b = marques[$1]!.a; return a != b ? a > b : Self.avant($0, $1) }
        for k in L.prefix(500) {
            let p = Self.j(parutions[k]!), n = Self.taille(p) + Veille.lg(k) + 8 + cite[k]!.count * (Veille.lg(k) + 80)
            guard n <= reste else { continue }
            reste -= n; pub[k] = p
            if k.hasPrefix("fx:") { fx.append(k) }
            for id in cite[k]! { var o = ca[id] ?? [:]; o["ids"] = .array((o["ids"]?.tableau ?? []) + [.string(k)]); ca[id] = o }
        }
        return ["ca": .object(ca.mapValues(JSON.object)), "pub": .object(pub), "fx": ["ids": Self.t(fx)]]
    }
    static func avant(_ a: String, _ b: String) -> Bool { a.utf16.lexicographicallyPrecedes(b.utf16) }

    /// `etatOut('veille')`.
    public var aEnvoyer: JSON {
        let o = reglagesJSON
        return .object(o.merging(termesAEnvoyer(Swift.max(0, Self.tailleMax - Self.taille(.object(o))))) { _, n in n })
    }
    /// `etatAContenu('veille')`.
    public var aContenu: Bool { cu > 0 || !marques.isEmpty || !reglages.isEmpty }

    // MARK: - La fusion (`etatMerge`, `veilleElsMerge`, `veilleCaMerge`)

    private static func tx(_ x: Trouve) -> String {
        var l: [JSON] = [t(x.a), .string(x.parIA ? "ia" : ""), .string(x.r), .number(x.ad), .number(x.td)]
        if x.a.isEmpty { l += [j(x.s), .number(Double(x.sn))] }
        return String(decoding: JSON.array(l).ecrire(), as: UTF8.self)
    }
    private static func sx(_ x: Trouve) -> String {
        String(decoding: JSON.array([.string(x.so), .number(x.sd),
                                     .array(x.sj.map { .array([.string($0.s), .string($0.t), t($0.tn), .string($0.inconnu ? "inconnu" : ""), .number($0.d)]) })]).ecrire(), as: UTF8.self)
    }
    /// `veilleTGagne` : qui garde ses termes trouvés d'après le titre, de deux appareils ?
    static func titreGagne(_ r: Trouve, _ l: Trouve) -> Bool {
        if r.ak.isEmpty || r.ap || l.ap { return false }
        if l.ak.isEmpty { return true }
        let a = r.td > 0 ? r.td : r.ad, b = l.td > 0 ? l.td : l.ad
        if r.ak != l.ak { return a != b ? a > b : avant(r.ak, l.ak) }
        if r.a.isEmpty != l.a.isEmpty { return !r.a.isEmpty }
        return a != b ? a < b : avant(tx(r), tx(l))
    }
    /// `veilleSGagne`.
    static func sujetsGagnent(_ r: Trouve, _ l: Trouve) -> Bool {
        if r.sk.isEmpty || r.sj.isEmpty { return false }
        if l.sk.isEmpty || l.sj.isEmpty { return true }
        func h(_ x: Trouve) -> Double { x.sd > 0 ? x.sd : x.sj.map(\.d).max() ?? 0 }
        let a = h(r), b = h(l)
        if r.sk != l.sk { return a != b ? a > b : avant(r.sk, l.sk) }
        if (r.so == "ia") != (l.so == "ia") { return r.so == "ia" }
        return a != b ? a < b : avant(sx(r), sx(l))
    }

    public struct Fusion: Sendable { public var v: EtatVeille; public var change: Bool; public var pousse: Bool; public var recherche: Bool }

    /// `loc` : l'état de l'appareil ; `rem` : ce que rend le compte, une donnée entrante.
    public static func fusion(_ l: EtatVeille, _ rem: JSON) -> Fusion {
        let r = lu(rem)
        var v = l, change = false, pousse = false, rech = false
        if r.cu > l.cu { v.toutes = r.toutes; v.suivies = r.suivies; v.ajoutees = r.ajoutees; v.pause = r.pause; v.cu = r.cu; change = true }
        else if l.cu > r.cu { pousse = true }
        // Les choix par élément, un par un : le plus récent gagne ; datés nulle part, on garde ce qui existe.
        v.reglages = [:]; v.reglagesLe = [:]
        for id in Set(l.reglages.keys).union(r.reglages.keys).union(l.reglagesLe.keys).union(r.reglagesLe.keys) {
            let a = l.reglagesLe[id] ?? 0, b = r.reglagesLe[id] ?? 0
            let deR = a > 0 || b > 0 ? b > a : l.reglages[id] == nil
            let e = deR ? r.reglages[id] : l.reglages[id], u = deR ? b : a
            if let e { v.reglages[id] = e }
            if u > 0 { v.reglagesLe[id] = u }
            if e != l.reglages[id] || u != a { change = true }
            if e != r.reglages[id] || u != b { pousse = true }
        }
        if r.active && !l.active { v.active = true; change = true } else if l.active && !r.active { pousse = true }
        for (k, b) in r.marques where l.marques[k].map({ b.u > $0.u }) ?? true { v.marques[k] = b; change = true }
        if !pousse { pousse = v.marques.contains { k, m in r.marques[k].map { m.u > $0.u } ?? true } }

        // Les termes trouvés et les parutions classées (A1523), après les lectures, qui disent ce qui est classé.
        for (id, x) in r.trouves {
            let l0 = v.trouves[id] ?? Trouve()
            var n = l0, c = false
            if titreGagne(x, l0) {
                if x.a != l0.a { rech = true }
                n.ak = x.ak; n.a = x.a; n.ad = x.ad; n.td = x.td; n.parIA = x.parIA; n.r = x.r; n.s = x.s; n.sn = x.sn; n.ap = false; c = true
            }
            if sujetsGagnent(x, l0) {
                if x.sj.map({ [$0.s, $0.t] }) != l0.sj.map({ [$0.s, $0.t] }) { rech = true }
                n.sk = x.sk; n.sj = x.sj; n.so = x.so; n.sd = x.sd; c = true
            }
            if n.ak == x.ak, !n.ap, x.ta > n.ta { n.ta = x.ta; c = true }
            if !n.sk.isEmpty, n.sk == x.sk, x.sa > n.sa { n.sa = x.sa; c = true }
            let plus = x.ids.filter { v.marques[$0]?.classee == true && !n.ids.contains($0) }.prefix(Swift.max(0, 50 - n.ids.count))
            if !plus.isEmpty { n.ids += plus; for k in plus where v.parutions[k] == nil { v.parutions[k] = r.parutions[k] }; c = true }
            if c { v.trouves[id] = n; change = true }
        }
        let fx = r.flux.filter { v.marques[$0]?.classee == true && !v.flux.contains($0) }.prefix(Swift.max(0, 200 - v.flux.count))
        if !fx.isEmpty { v.flux += fx; for k in fx where v.parutions[k] == nil { v.parutions[k] = r.parutions[k] }; change = true }

        // Le compte a-t-il tout ce que cet appareil lui enverrait ?
        if !pousse {
            let o = v.aEnvoyer, p = JSON.object(r.termesAEnvoyer(.max))
            func sans(_ x: JSON) -> JSON { var d = x.objet ?? [:]; d["ids"] = nil; return .object(d) }
            func ids(_ x: JSON) -> Set<String> { Set((x["ids"].tableau ?? []).compactMap(\.chaine)) }
            pousse = (o["ca"].objet ?? [:]).contains { id, a in
                guard let b = p["ca"].objet?[id] else { return true }
                return sans(a) != sans(b) || !ids(a).isSubset(of: ids(b))
            } || (o["pub"].objet ?? [:]).keys.contains { p["pub"].objet?[$0] == nil }
        }
        return Fusion(v: v, change: change, pousse: pousse, recherche: rech)
    }
}
