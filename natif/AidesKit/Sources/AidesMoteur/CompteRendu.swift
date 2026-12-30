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
    }
    public struct EtapeFaite: Sendable, Hashable { public var bloc: String; public var texte: String }
    public struct Complication: Sendable, Hashable { public var heure: Date; public var titre: String; public var pendant: String? }
    public struct Instrument: Sendable, Hashable { public var libelle: String; public var valeur: String }

    public var titre: String
    public var exercice: Bool
    public var nom: String
    public var debut: Date
    public var duree: TimeInterval
    public var partiel: Bool
    /// La révision de l'aide lue pendant le soin (nil : non enregistrée).
    public var revision: Date?
    public var valideLe: String
    /// La tête de bilan : quatre compteurs au plus, ceux à zéro compris (« 0 choc » est une information).
    public var chiffres: [Chiffre]
    public var chronologie: [Ligne]
    public var etapes: [EtapeFaite]
    public var complications: [Complication]
    public var compteurs: [Instrument]
    public var minuteurs: [Instrument]

    public init(session s: Session, aide aideDonnee: Aide?, maintenant: Date) {
        // A1550 (PWA v6.67.1) : les compteurs et minuteurs ajoutés en session sont nommés partout — tableaux ET
        // chronologie —, quel que soit l'appelant (`avec` est idempotent).
        let aide = aideDonnee?.avec(s)
        titre = aide?.titre ?? (s.aideTitre.isEmpty ? "Aide" : s.aideTitre)
        exercice = s.exercice
        nom = s.nom
        debut = s.debut
        let fin = s.finLe ?? s.enregistreeLe
        duree = Swift.max(0, fin.timeIntervalSince(s.debut))
        partiel = s.finLe == nil && maintenant.timeIntervalSince(s.enregistreeLe) > 0
        revision = s.revisionAide > 0 ? Date(timeIntervalSince1970: s.revisionAide / 1000) : nil
        valideLe = aide?.commun.valideLe ?? ""
        let cps = aide?.compteurs ?? []
        chiffres = cps.prefix(4).map { Chiffre(libelle: $0.libelle.isEmpty ? "compteur" : $0.libelle, valeur: s.compteurs[$0.id] ?? 0) }

        let evs = s.journal.filter(\.estChronologique).sorted { $0.t < $1.t }
        var precedent: [String: Date] = [:], generiques = 0
        chronologie = evs.map { e in
            let k = e.cleDeSerie
            var ecart: TimeInterval?
            if let k, e.annuleLe == nil { ecart = precedent[k].map { e.t.timeIntervalSince($0) }; precedent[k] = e.t }
            var l = e.libelle ?? Self.libelle(e, aide: aide)
            if l == nil { generiques += 1; l = "Action \(generiques)" }
            let cycle: Bool = { switch e.ref { case .arretCycle, .repriseCycle: true; default: false } }()
            return Ligne(heure: e.t, ecoule: e.t.timeIntervalSince(s.debut), ecart: ecart, libelle: l!, retireLe: e.annuleLe, cycle: cycle)
        }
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
        compteurs = cps.map { Instrument(libelle: $0.libelle.isEmpty ? "Compteur" : $0.libelle, valeur: String(s.compteurs[$0.id] ?? 0)) }
        minuteurs = (aide?.minuteurs ?? []).map { m in
            let e = s.minuteurs[m.id] ?? EtatMinuteur()
            // Le nombre de cycles seulement pour un minuteur qui boucle : « 0 cycle » sur un minuteur simple ne disait rien
            // (essai iPhone).
            let v = m.nature == .cycle && m.boucle
                ? Duree.chrono(s.ecoule(m.id, t: fin)) + " · \(e.cycles) cycle" + (e.cycles > 1 ? "s" : "")
                : Duree.chrono(s.ecoule(m.id, t: fin))
            return Instrument(libelle: m.libelle.isEmpty ? (m.nature == .cycle ? "Minuteur" : "Chronomètre") : m.libelle, valeur: v)
        }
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
    /// Les repères de la chronologie : ceux du journal de la PWA (compteurs, cycle, heures notées). Les décisions et les
    /// complications ont leur propre lecture (le parcours, la section « Complications »).
    var estChronologique: Bool {
        switch ref { case .decision, .complication: false; default: true }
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
