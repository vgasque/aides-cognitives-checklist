import Foundation
import AidesModele

/// L'HISTORIQUE DE SESSIONS AU FORMAT DE LA PWA (`snapshotSession` / `sanitizeSession`, table `sessions`, v4.54.0).
///
/// Une session archivée suit le compte entre l'app native et la PWA : l'une doit relire ce que l'autre écrit. Le
/// format est celui de la PWA (heures en millisecondes depuis 1970, clés de coche `visite:bloc:index`). Ce que la PWA
/// ne connaît pas voyage sous la clé `natif` (les réponses aux décisions et les entrées en complication du journal,
/// que la PWA lit ailleurs) : sa lecture est une LISTE GRISE, elle recopie les champs inconnus, si bien qu'une
/// session écrite ici, relue et réécrite par la PWA, revient entière.
///
/// La relecture est le point d'entrée d'une donnée distante (règle 5) : mêmes bornes que `sanitizeSession`.
public enum HistoriquePWA {
    public static let maxCoches = 4000
    public static let maxCompteurs = 500
    public static let maxMinuteurs = 200
    public static let maxAdHoc = 100
    public static let maxReperes = 5000
}

public extension Session {
    /// `snapshotSession` : l'enregistrement que la PWA écrirait pour cette session, à l'heure `t` de l'enregistrement.
    func enregistrementPWA(t: Date = Date()) -> JSON {
        let sauve = (estVive ? t : (finLe ?? enregistreeLe)).ms
        var o: [String: JSON] = [
            "id": .string(id), "ficheId": .string(aideId), "ficheTitle": .string(aideTitre),
            "aidRev": .number(revisionAide), "name": .string(nom),
            "savedAt": .number(sauve), "startedAt": .number(debut.ms),
            "live": .bool(estVive), "exercise": .bool(exercice),
        ]
        o["checked"] = .object(Dictionary(uniqueKeysWithValues: coches.map { ($0, JSON.bool(true)) }))
        o["verified"] = .object(verifiees.mapValues { ["t": .number($0.ms)] })
        o["vgaps"] = .object(ecarts.mapValues { ["t": .number($0.ms)] })
        o["stepTexts"] = .object(textesEtapes.mapValues { ["b": .string($0.bloc), "s": .string($0.texte)] })
        o["nav"] = .array(chemin.map { .string($0.bloc) })
        o["navSeq"] = .array(chemin.map { .number(Double($0.visite)) })
        // L'heure d'entrée d'une complication est dans le journal ici, dans l'ancre là-bas.
        o["cxBack"] = .object(Dictionary(uniqueKeysWithValues: ancres.map { (v, origine) in
            (String(v), JSON.object(["id": .string(origine), "t": .number(heureDEntree(visite: v, origine: origine)?.ms ?? 0)]))
        }))
        o["parc"] = .array([])
        o["counters"] = .object(compteurs.mapValues { .number(Double($0)) })
        o["timers"] = .object(minuteurs.mapValues { m in
            let enCours = m.enMarche ? (m.depuis.map { Swift.max(0, sauve - $0.ms) } ?? 0) : 0
            var x: [String: JSON] = ["elapsedMs": .number(m.ecouleMs + enCours), "cycles": .number(Double(m.cycles)),
                                     "running": .bool(m.enMarche), "stoppedAt": .number(m.arreteDepuis?.ms ?? 0)]
            if let f = m.premierLancement { x["firstAt"] = .number(f.ms) }
            if let d = m.debuts, !d.isEmpty { x["deb"] = .array(d.map { .array([.number(Double($0.n)), .number($0.t.ms)]) }) }
            return .object(x)
        })
        o["extraTimers"] = .array(adHoc.minuteurs.map {
            ["id": .string($0.id), "label": .string($0.libelle), "seconds": .number(Double($0.secondes)), "autoloop": .bool(false)]
        })
        o["extraCounters"] = .array(adHoc.compteurs.map { ["id": .string($0.id), "label": .string($0.libelle)] })
        o["linkArm"] = .object([:])
        o["events"] = .array(journal.filter(\.estChronologique).map(Self.repereJS))
        let rep = journal.filter { !$0.estChronologique }.map(Self.repereNatif)
        if !rep.isEmpty || algorithmeTermine {
            o["natif"] = ["rep": .array(rep), "fin": .bool(algorithmeTermine)]
        }
        return .object(o)
    }

    /// `sanitizeSession` puis la session : nil si l'enregistrement n'a pas d'identité (ni id, ni aide).
    init?(enregistrementPWA d: JSON) {
        guard let o = d.objet, let id = GardeFous.reference(o["id"] ?? .null) else { return nil }
        let aide = GardeFous.id(o["ficheId"] ?? .null, prefixe: "f")
        let demarre = Partage.nombre(o["startedAt"], 0), sauve = Partage.nombre(o["savedAt"], 0)
        let debut = Date(ms: demarre > 0 ? demarre : sauve)
        self.init(vierge: id, aideId: aide, debut: debut)
        aideTitre = GardeFous.texte(o["ficheTitle"] ?? .null, max: 300)
        nom = GardeFous.texte(o["name"] ?? .null, max: 160)
        revisionAide = Partage.nombre(o["aidRev"], 0)
        exercice = Partage.vrai(o["exercise"])
        enregistreeLe = sauve > 0 ? Date(ms: sauve) : debut
        // A643 : seul le booléen `true` dit une session vive (« "false" », chaîne, n'en est pas une).
        finLe = o["live"]?.booleen == true ? nil : enregistreeLe

        func cles(_ k: String) -> [String: JSON] {
            var r: [String: JSON] = [:]
            for (c, v) in (o[k]?.objet ?? [:]) where r.count < HistoriquePWA.maxCoches {
                if let c = Partage.cle(.string(c)) { r[c] = v }
            }
            return r
        }
        coches = Set(cles("checked").filter { Partage.vrai($0.value) }.keys)
        func trace(_ v: JSON) -> Date? {
            let t = v.objet.map { Partage.nombre($0["t"], 0) } ?? Partage.nombre(v, 0)
            return t > 0 ? Date(ms: t) : nil
        }
        verifiees = cles("verified").compactMapValues(trace)
        ecarts = cles("vgaps").compactMapValues(trace)
        textesEtapes = cles("stepTexts").compactMapValues { v in
            guard let w = v.objet, let s = w["s"]?.chaine, !s.isEmpty else { return nil }
            return EtapeArchivee(bloc: GardeFous.texte(w["b"] ?? .null, max: 300), texte: GardeFous.texte(s, max: 5000))
        }

        if let nv = Partage.chemin(o["nav"], o["navSeq"]) {
            chemin = zip(nv.nav, nv.seq).map { Passage(bloc: $0, visite: $1) }
            prochaineVisite = (nv.seq.max() ?? 0) + 1
            ancres = Partage.ancres(o["cxBack"], nv.seq).mapValues(\.id)
        }

        for (k, v) in (o["counters"]?.objet ?? [:]) where compteurs.count < HistoriquePWA.maxCompteurs {
            guard GardeFous.idSur(k), !GardeFous.cleInterdite(k) else { continue }
            compteurs[k] = GardeFous.entierSur(Partage.arrondi(Partage.nombre(v, 0)))
        }
        for (k, v) in (o["timers"]?.objet ?? [:]) where minuteurs.count < HistoriquePWA.maxMinuteurs {
            guard GardeFous.idSur(k), !GardeFous.cleInterdite(k) else { continue }
            let w = v.objet ?? [:]
            var e = EtatMinuteur()
            e.ecouleMs = EtatMinuteur.tempsLu(Partage.nombre(w["elapsedMs"], 0))
            e.cycles = Swift.max(0, GardeFous.entierSur(Partage.nombre(w["cycles"], 0)))
            // Un minuteur se relit EN PAUSE (comme la PWA) : l'heure de son départ n'est pas enregistrée.
            let arret = Partage.nombre(w["stoppedAt"], 0)
            e.arreteDepuis = arret > 0 ? Date(ms: arret) : nil
            let premier = Partage.nombre(w["firstAt"], 0)
            e.premierLancement = premier > 0 ? Date(ms: premier) : nil
            // `tmDebFrom` : des numéros et des heures qui montent, sinon écartés.
            var deb: [DebutCycle] = []
            for x in (w["deb"]?.tableau ?? []).suffix(EtatMinuteur.maxDebuts) {
                guard let y = x.tableau, y.count >= 2, let n0 = y[0].nombre, let t0 = y[1].nombre,
                      n0.isFinite, t0.isFinite, n0 >= 1, n0 <= 1e6, t0 > 0, t0 < 1e14 else { continue }
                let d = DebutCycle(n: Int(n0), t: Date(ms: t0))
                if let p = deb.last, d.n <= p.n || d.t <= p.t { continue }
                deb.append(d)
            }
            e.debuts = deb.isEmpty ? nil : deb
            minuteurs[k] = e
        }
        adHoc.minuteurs = (o["extraTimers"]?.tableau ?? []).prefix(HistoriquePWA.maxAdHoc).compactMap { x in
            guard let w = x.objet else { return nil }
            return AdHoc.M(id: GardeFous.id(w["id"] ?? .null, prefixe: "t"), libelle: GardeFous.texte(w["label"] ?? .null, max: 120),
                           secondes: Swift.max(0, GardeFous.entierSur(Partage.nombre(w["seconds"], 0))))
        }
        adHoc.compteurs = (o["extraCounters"]?.tableau ?? []).prefix(HistoriquePWA.maxAdHoc).compactMap { x in
            guard let w = x.objet else { return nil }
            return AdHoc.C(id: GardeFous.id(w["id"] ?? .null, prefixe: "n"), libelle: GardeFous.texte(w["label"] ?? .null, max: 120))
        }

        var j = (o["events"]?.tableau ?? []).prefix(HistoriquePWA.maxReperes).compactMap(Self.repere(js:))
        let nat = o["natif"]?.objet ?? [:]
        j += (nat["rep"]?.tableau ?? []).prefix(HistoriquePWA.maxReperes).compactMap(Self.repere(natif:))
        journal = j.sorted { $0.t < $1.t }
        algorithmeTermine = Partage.vrai(nat["fin"])
    }
}

extension Session {
    /// L'heure d'entrée de l'excursion ouverte à la visite `v` depuis `origine` : le repère de complication du journal.
    func heureDEntree(visite v: Int, origine: String) -> Date? {
        guard let cible = chemin.first(where: { $0.visite == v })?.bloc else { return nil }
        return journal.last { e in
            if case .complication(let c) = e.ref { return c == cible && (e.bloc == nil || e.bloc == origine) }
            return false
        }?.t
    }

    /// Un repère du journal tel que la PWA l'écrit : la référence du partage, le libellé seulement s'il a été donné.
    static func repereJS(_ e: Evenement) -> JSON {
        var x: [String: JSON] = ["id": .string(e.id), "t": .number(e.t.ms)]
        var lib = e.libelle ?? ""
        if case .libre(let l) = e.ref, lib.isEmpty { lib = l ?? "" }
        x["label"] = .string(lib)
        let r = PliPartage.ref(de: e)
        if !r.estNul { x["ref"] = r }
        if let o = e.tOrigine { x["origT"] = .number(o.ms) }
        if let c = e.coche { x["ck"] = .string(c) }
        if let a = e.annuleLe { x["voidAt"] = .number(a.ms) }
        if let b = e.bloc { x["bloc"] = .string(b) }
        return .object(x)
    }

    /// Une décision ou une entrée en complication, sous `natif.rep`.
    static func repereNatif(_ e: Evenement) -> JSON {
        var x: [String: JSON] = ["id": .string(e.id), "t": .number(e.t.ms)]
        switch e.ref {
        case .decision(let b, let opt): x["k"] = "d"; x["b"] = .string(b); x["o"] = .number(Double(opt))
        case .complication(let c): x["k"] = "c"; x["c"] = .string(c)
        default: break
        }
        if let b = e.bloc { x["bloc"] = .string(b) }
        if let a = e.annuleLe { x["voidAt"] = .number(a.ms) }
        return .object(x)
    }

    static func horodatage(_ w: [String: JSON]) -> (String, Date, Date?, String?)? {
        let t = Partage.nombre(w["t"], 0)
        guard t > 0 else { return nil }
        let v = Partage.nombre(w["voidAt"], 0)
        return (GardeFous.id(w["id"] ?? .null, prefixe: "e"), Date(ms: t), v > 0 ? Date(ms: v) : nil,
                GardeFous.reference(w["bloc"] ?? .null))
    }

    static func repere(js x: JSON) -> Evenement? {
        guard let w = x.objet, case let (id, t, annule, bloc)? = horodatage(w) else { return nil }
        let lib = GardeFous.texte(w["label"] ?? .null, max: 200)
        let r = Partage.reference(w["ref"])
        var ref: Evenement.Reference = .libre(lib.isEmpty ? nil : lib)
        var valeur: Int?
        switch r["type"].chaine {
        case "step"?: if let b = r["b"].chaine, let i = r["i"].nombre { ref = .etape(bloc: b, index: GardeFous.entierSur(i)) }
        case "counter"?: if let c = r["id"].chaine { ref = .compteur(c); valeur = r["v"].nombre.map { GardeFous.entierSur($0) } }
        case "timer"?:
            if let m = r["id"].chaine, let h = r["h"].nombre { ref = h == 1 ? .arretCycle(minuteur: m) : .repriseCycle(minuteur: m) }
        default: break
        }
        var e = Evenement(id: id, t: t, ref: ref, annuleLe: annule, coche: Partage.cle(w["ck"]), valeur: valeur, bloc: bloc)
        let origine = Partage.nombre(w["origT"], 0)
        if origine > 0 { e.tOrigine = Date(ms: origine) }
        if case .libre = ref {} else if !lib.isEmpty { e.libelle = lib }
        return e
    }

    static func repere(natif x: JSON) -> Evenement? {
        guard let w = x.objet, case let (id, t, annule, bloc)? = horodatage(w) else { return nil }
        switch w["k"]?.chaine {
        case "d"?:
            guard let b = GardeFous.reference(w["b"] ?? .null) else { return nil }
            let o = GardeFous.entierSur(Partage.nombre(w["o"], 0))
            return Evenement(id: id, t: t, ref: .decision(bloc: b, option: Swift.max(0, o)), annuleLe: annule, bloc: bloc)
        case "c"?:
            guard let c = GardeFous.reference(w["c"] ?? .null) else { return nil }
            return Evenement(id: id, t: t, ref: .complication(cible: c), annuleLe: annule, bloc: bloc)
        default: return nil
        }
    }
}

public extension Session {
    /// Ce qui ne voyage pas (`SESS_LOCAL`) : la trace de vérification et le texte archivé des étapes, repris de la
    /// copie d'ici quand une session revient du serveur.
    mutating func garderLocal(de l: Session) {
        if verifiees.isEmpty { verifiees = l.verifiees }
        if ecarts.isEmpty { ecarts = l.ecarts }
        if textesEtapes.isEmpty { textesEtapes = l.textesEtapes }
    }
}
