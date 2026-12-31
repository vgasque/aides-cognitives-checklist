import Foundation
import AidesModele

/// Le COMPTE RENDU d'une session (`exportSessionReport`), en données : l'interface le peint, le PDF l'imprime.
///
/// Support du débriefing, pas un dossier patient : aucune donnée patient, rien de déduit. Un repère retiré reste dans la
/// chronologie, barré, avec l'heure du retrait — le taire rendrait le compte rendu muet sur une décision prise.
public struct CompteRendu: Sendable, Hashable {
    public struct Chiffre: Sendable, Hashable { public var libelle: String; public var valeur: Int }
    public struct Ligne: Sendable, Hashable {
        public var heure: Date
        /// Depuis le début de la session.
        public var ecoule: TimeInterval
        /// Depuis le repère précédent du même compteur ou du même minuteur (`evDeltas`), nil sinon.
        public var ecart: TimeInterval?
        public var libelle: String
        public var retireLe: Date?
        /// L'arrêt ou la reprise du cycle (en gras).
        public var cycle: Bool
        /// L'arrêt ou la reprise dont `ecart` part (« RACS »), nil pour un compteur : là, c'est le précédent du même nom.
        public var apres: String?
        /// L'entrée dans une complication, à son heure (A2055).
        public var complication = false
        /// Le bloc où l'on était en y entrant.
        public var pendant: String?
    }
    /// La frise (A700) : des heures recopiées, en part de la durée. Rien n'est calculé d'autre, rien n'est jugé.
    public struct Frise: Sendable, Hashable {
        public struct Couloir: Sendable, Hashable { public var libelle: String; public var points: [Double]; public var complication: Bool }
        /// Entre l'arrêt et la reprise du cycle (ou la fin), sous le mot que l'auteur a donné à l'arrêt.
        public struct Zone: Sendable, Hashable { public var libelle: String; public var de: Double; public var a: Double }
        public struct Graduation: Sendable, Hashable { public var place: Double; public var libelle: String }
        public var couloirs: [Couloir]
        public var zones: [Zone]
        public var graduations: [Graduation]
    }
    public struct EtapeFaite: Sendable, Hashable { public var bloc: String; public var texte: String }
    public struct Complication: Sendable, Hashable { public var heure: Date; public var titre: String; public var pendant: String? }
    public struct Instrument: Sendable, Hashable {
        public var libelle: String
        public var valeur: String
        public init(libelle: String, valeur: String) { self.libelle = libelle; self.valeur = valeur }
    }

    public var titre: String
    public var discriminant: String
    public var exercice: Bool
    public var nom: String
    public var debut: Date
    public var duree: TimeInterval
    public var fin: Date
    public var partiel: Bool
    /// La révision de l'aide lue pendant le soin (nil : non enregistrée).
    public var revision: Date?
    public var valideLe: String
    /// La tête de bilan : quatre compteurs au plus, ceux à zéro compris (« 0 choc » est une information).
    public var chiffres: [Chiffre]
    /// Tout ce qui a une heure, dans l'ordre, complications comprises.
    public var chronologie: [Ligne]
    /// nil : sans durée, ou rien à tracer. Une frise vide se lirait « rien n'a été fait ».
    public var frise: Frise?
    public var etapes: [EtapeFaite]
    public var complications: [Complication]
    /// Les compteurs que la tête de bilan (quatre au plus) ne dit pas déjà.
    public var compteurs: [Instrument]
    public var minuteurs: [Instrument]

    public init(session s: Session, aide aideDonnee: Aide?, maintenant: Date) {
        // A1550 (PWA v6.67.1) : les compteurs et minuteurs ajoutés en session sont nommés partout — tableaux ET
        // chronologie —, quel que soit l'appelant (`avec` est idempotent).
        let aide = aideDonnee?.avec(s)
        titre = aide?.titre ?? (s.aideTitre.isEmpty ? "Aide" : s.aideTitre)
        discriminant = aide?.commun.discriminant ?? ""
        exercice = s.exercice
        nom = s.nom
        debut = s.debut
        let fin = Swift.max(s.debut, s.finLe ?? s.enregistreeLe)
        self.fin = fin
        duree = Swift.max(0, fin.timeIntervalSince(s.debut))
        partiel = s.finLe == nil && maintenant.timeIntervalSince(s.enregistreeLe) > 0
        revision = s.revisionAide > 0 ? Date(timeIntervalSince1970: s.revisionAide / 1000) : nil
        valideLe = aide?.commun.valideLe ?? ""
        let cps = aide?.compteurs ?? []
        chiffres = cps.prefix(4).map { Chiffre(libelle: $0.libelle.isEmpty ? "Compteur" : $0.libelle, valeur: s.compteurs[$0.id] ?? 0) }

        func estComplication(_ e: Evenement) -> Bool { if case .complication = e.ref { true } else { false } }
        // À la même heure, l'ordre du journal.
        let evs = s.journal.filter { $0.estChronologique || estComplication($0) }.enumerated()
            .sorted { ($0.element.t, $0.offset) < ($1.element.t, $1.offset) }.map(\.element)
        var precedent: [String: (t: Date, libelle: String?)] = [:], generiques = 0
        chronologie = evs.map { e in
            if case .complication(let c) = e.ref {
                return Ligne(heure: e.t, ecoule: e.t.timeIntervalSince(s.debut), ecart: nil, libelle: aide?.bloc(c)?.titre ?? "Complication",
                             retireLe: e.annuleLe, cycle: false, complication: true, pendant: e.bloc.flatMap { aide?.bloc($0)?.titre })
            }
            let k = e.cleDeSerie
            var ecart: TimeInterval?, apres: String?
            var l = e.libelle ?? Self.libelle(e, aide: aide)
            if let k, e.annuleLe == nil {
                if let p = precedent[k] { ecart = e.t.timeIntervalSince(p.t); if e.estCycle { apres = p.libelle } }
                precedent[k] = (e.t, l)
            }
            if l == nil { generiques += 1; l = "Action \(generiques)" }
            return Ligne(heure: e.t, ecoule: e.t.timeIntervalSince(s.debut), ecart: ecart, libelle: l!, retireLe: e.annuleLe, cycle: e.estCycle, apres: apres)
        }
        frise = Self.frise(evs, debut: s.debut, fin: fin, aide: aide)
        etapes = s.coches.sorted { Self.ordre($0) < Self.ordre($1) }.compactMap { k in
            if let a = s.textesEtapes[k] { return EtapeFaite(bloc: a.bloc, texte: a.texte) }
            let p = k.split(separator: ":").map(String.init)
            guard p.count == 3, let aide, let b = aide.bloc(p[1]), let i = Int(p[2]) else { return nil }
            let its = aide.items(du: b)
            return its.indices.contains(i) ? EtapeFaite(bloc: b.titre.isEmpty ? "Étapes" : b.titre, texte: Etape.texte(its[i])) : nil
        }
        complications = s.journal.compactMap { e in
            guard case .complication(let c) = e.ref else { return nil }
            return Complication(heure: e.t, titre: aide?.bloc(c)?.titre ?? "Complication",
                                pendant: e.bloc.flatMap { aide?.bloc($0)?.titre })
        }
        compteurs = cps.dropFirst(4).map { Instrument(libelle: $0.libelle.isEmpty ? "Compteur" : $0.libelle, valeur: String(s.compteurs[$0.id] ?? 0)) }
        minuteurs = (aide?.minuteurs ?? []).map { m in
            let e = s.minuteurs[m.id] ?? EtatMinuteur()
            // Le nombre de cycles seulement pour un minuteur qui boucle : « 0 cycle » sur un minuteur simple ne disait rien
            // (essai iPhone).
            // Jamais lancé, il le dit : « 00:00 · 0 cycle » se lisait comme un minuteur lancé puis arrêté.
            let jamais = e.premierLancement == nil && !e.enMarche && e.ecouleMs <= 0 && e.cycles == 0
            let v = jamais ? "Pas lancé" : m.nature == .cycle && m.boucle
                ? Duree.chrono(s.ecoule(m.id, t: fin)) + " · \(e.cycles) cycle" + (e.cycles > 1 ? "s" : "")
                : Duree.chrono(s.ecoule(m.id, t: fin))
            return Instrument(libelle: m.libelle.isEmpty ? (m.nature == .cycle ? "Minuteur" : "Chronomètre") : m.libelle, valeur: v)
        }
    }

    /// `sessFrise` : un couloir par compteur touché, dans l'ordre de l'aide, les heures notées, les complications. Un repère
    /// annulé n'a pas de point : il reste, barré, dans la chronologie.
    static func frise(_ evs: [Evenement], debut: Date, fin: Date, aide: Aide?) -> Frise? {
        let duree = fin.timeIntervalSince(debut)
        guard duree > 0 else { return nil }
        func place(_ t: Date) -> Double { Swift.min(1, Swift.max(0, t.timeIntervalSince(debut) / duree)) }
        var parCompteur: [String: [Double]] = [:], ordre: [String] = (aide?.compteurs ?? []).map(\.id)
        var notees: [Double] = [], cx: [Double] = [], zones: [Frise.Zone] = [], arrets: [String: (Double, String)] = [:]
        for e in evs where e.annuleLe == nil {
            switch e.ref {
            case .compteur(let id):
                if !ordre.contains(id) { ordre.append(id) }
                parCompteur[id, default: []].append(place(e.t))
            case .complication: cx.append(place(e.t))
            case .arretCycle(let m): if arrets[m] == nil { arrets[m] = (place(e.t), e.libelle ?? libelle(e, aide: aide) ?? "") }
            case .repriseCycle(let m): if let a = arrets.removeValue(forKey: m) { zones.append(.init(libelle: a.1, de: a.0, a: place(e.t))) }
            case .decision: break
            case .etape, .libre: notees.append(place(e.t))
            }
        }
        zones += arrets.values.map { .init(libelle: $0.1, de: $0.0, a: 1) }
        zones = zones.filter { $0.a > $0.de }.sorted { $0.de < $1.de }
        var couloirs = ordre.compactMap { id -> Frise.Couloir? in
            guard let p = parCompteur[id] else { return nil }
            let nom = Libelle.parties(aide?.compteurs.first { $0.id == id }?.libelle ?? "").nom
            return .init(libelle: nom.isEmpty ? "Compteur" : nom, points: p, complication: false)
        }
        if !notees.isEmpty { couloirs.append(.init(libelle: "Heures notées", points: notees, complication: false)) }
        if !cx.isEmpty { couloirs.append(.init(libelle: cx.count > 1 ? "Complications" : "Complication", points: cx, complication: true)) }
        guard !couloirs.isEmpty || !zones.isEmpty else { return nil }
        // Des graduations rondes, à leur place vraie ; la dernière est la fin. Celle qui la toucherait ne s'écrit pas.
        let pas = [5.0, 10, 15, 30, 60, 120, 300, 600, 900, 1800, 3600, 7200, 14400].first { duree / $0 <= 5 } ?? 86400
        var g = [Frise.Graduation(place: 0, libelle: "0")]
        for i in 1..<6 where Double(i) * pas / duree < 0.8 {
            let t = Double(i) * pas
            g.append(.init(place: t / duree, libelle: t < 3600 ? Duree.texte(Int(t)) : Duree.courte(t)))
        }
        g.append(.init(place: 1, libelle: Duree.courte(duree)))
        return Frise(couloirs: couloirs, zones: zones, graduations: g)
    }

    /// L'ordre d'une clé de coche : la visite, puis l'index ; une revue (`r:`) à la fin.
    static func ordre(_ k: String) -> (Int, String, Int) {
        let p = k.split(separator: ":")
        return (Int(p.first ?? "") ?? Int.max, p.count > 1 ? String(p[1]) : "", p.count > 2 ? Int(p[2]) ?? 0 : 0)
    }

    /// `tagLabel` : « Adrénaline n° 2 », le mot d'arrêt du cycle, le nom d'un minuteur. nil : un repère générique.
    public static func libelle(_ e: Evenement, aide: Aide?) -> String? {
        switch e.ref {
        case .compteur(let id):
            let base = aide?.compteurs.first { $0.id == id }?.libelle ?? "Compteur"
            return e.valeur.map { "\(base.isEmpty ? "Compteur" : base) n° \($0)" } ?? base
        case .arretCycle(let m):
            return aide?.minuteurs.first { $0.id == m }?.arret.flatMap { $0.isEmpty ? nil : $0 } ?? "Arrêt du cycle"
        case .repriseCycle(let m):
            let w = Conduite.mots(aide?.minuteurs.first { $0.id == m }?.reprise).premier
            return w.isEmpty ? "Reprise du cycle" : w
        case .etape(let b, let i):
            guard let aide, let bl = aide.bloc(b) else { return nil }
            let its = aide.items(du: bl)
            return its.indices.contains(i) ? Etape.challengeReponse(its[i].faire).challenge : nil
        case .libre(let l): return l.flatMap { $0.isEmpty ? nil : $0 }
        case .decision, .complication: return nil
        }
    }
}

extension Evenement {
    /// Les repères de la chronologie : ceux du journal de la PWA (compteurs, cycle, heures notées). Les décisions se
    /// lisent dans le parcours ; le compte rendu y ajoute les complications (A2055).
    var estChronologique: Bool {
        switch ref { case .decision, .complication: false; default: true }
    }
    var estCycle: Bool {
        switch ref { case .arretCycle, .repriseCycle: true; default: false }
    }
    /// La série d'un repère pour l'écart (`evDeltas`) : même compteur ou même minuteur.
    var cleDeSerie: String? {
        switch ref {
        case .compteur(let id): "counter:" + id
        case .arretCycle(let m), .repriseCycle(let m): "timer:" + m
        default: nil
        }
    }
}
