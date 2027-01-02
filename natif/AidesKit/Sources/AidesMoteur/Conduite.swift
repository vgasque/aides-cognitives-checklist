import Foundation
import AidesModele

/// La Conduite (A1176-A1182, A1204) : une rangée par geste compté, le cycle, le journal.
///
/// Ce qu'elle dit de chaque geste n'est que la RÈGLE DE L'AIDE appliquée aux passages et à l'horloge : « un passage sur
/// N » → le cycle où il revient, son heure approchée ; « après un délai » → la fin du minuteur que le geste relance.
/// Aucun paramètre du patient, aucune suggestion : un geste « quand on veut » n'a pas d'échéance.
public enum Conduite {
    private static let finDeMot = RegexFixe(/\s+[—–-]\s+|[.:;]/), tiret = RegexFixe(/\s+[—–-]\s+/)
    /// `cdHas` : la Conduite existe pour une aide qui compte un geste.
    public static func disponible(_ aide: Aide) -> Bool { !aide.compteurs.isEmpty }

    /// `cdCycle` : le minuteur qui boucle (le cycle de la Conduite).
    public static func cycle(_ aide: Aide) -> Minuteur? {
        aide.minuteurs.first { $0.nature == .cycle && $0.boucle && $0.secondes > 0 }
    }

    /// `gstStep` : l'étape « un passage sur N » qui compte ce geste (la première dans l'ordre de l'aide).
    public static func etapeDuGeste(_ compteur: String, aide: Aide) -> Item? {
        for b in aide.blocs where b.nature == .faire {
            if let it = aide.items(du: b).first(where: { $0.compte == compteur && $0.repetition == .unPassageSurN }) { return it }
        }
        return nil
    }

    /// Le rythme d'un geste (`cnRythme`) : réglé sur son compteur.
    public enum Rythme: Sendable, Hashable {
        case quandOnVeut
        case unPassageSur(Int)
        case apresUnDelai(Minuteur)

        /// `cnRythmeTxt`.
        public var texte: String {
            switch self {
            case .quandOnVeut: "quand on veut"
            case .unPassageSur(let n): "un passage sur \(n)"
            case .apresUnDelai(let m): m.secondes > 0 ? "après " + Duree.texte(m.secondes) : "après un délai"
            }
        }
    }

    public static func rythme(_ c: Compteur, aide: Aide) -> Rythme {
        if let it = etapeDuGeste(c.id, aide: aide) { return .unPassageSur(Moment.tousLes(it)) }
        if let m = aide.minuteurs.first(where: { $0.id == c.relance }), m.nature == .cycle, !m.boucle { return .apresUnDelai(m) }
        return .quandOnVeut
    }

    /// Le mot d'échéance d'un minuteur (`tmDueMot`) : la première partie de son action, 32 caractères au plus.
    public static func motEcheance(_ m: Minuteur) -> String {
        let x = motEcheanceEntier(m)
        return x.count > 32 ? String(x.prefix(31)).trimmingCharacters(in: .whitespaces) + "…" : x
    }

    /// Le même, sans la coupe (A2151) : la montre le met sur plusieurs lignes, et la voix le lit en entier.
    public static func motEcheanceEntier(_ m: Minuteur) -> String {
        m.aEcheance.replacingOccurrences(of: "**", with: "")
            .split(separator: finDeMot.r, maxSplits: 1, omittingEmptySubsequences: false).first.map(String.init)?
            .trimmingCharacters(in: .whitespaces) ?? ""
    }

    /// Le mot d'échéance là où la place manque : au-delà de 32 caractères, ce qui précède sa parenthèse ou sa virgule,
    /// jamais une parenthèse laissée ouverte ni un mot coupé.
    public static func motBref(_ mot: String) -> String {
        guard mot.count > 32 else { return mot }
        let nom = Libelle.parties(mot).nom
        return nom.count > 32 ? nom.split(separator: ", ").first.map(String.init) ?? nom : nom
    }

    /// Le mot d'échéance des écrans de l'app et des alarmes (A2160) : jamais coupé en son milieu.
    public static func motCourt(_ m: Minuteur) -> String { motBref(motEcheanceEntier(m)) }

    /// `tmMot1` / `tmMot2` : « RACS — pouls repris » → (« RACS », « pouls repris »).
    public static func mots(_ s: String?) -> (premier: String, reste: String) {
        let p = (s ?? "").replacingOccurrences(of: "**", with: "").split(separator: tiret.r).map { $0.trimmingCharacters(in: .whitespaces) }
        return (p.first ?? "", p.dropFirst().joined(separator: " — "))
    }
}

/// Les durées écrites comme la PWA (`durTxt`, `fmtMs`).
public enum Duree {
    /// `durTxt` : « 2 min », « 45 s », « 1 min 30 s » (nombre et unité insécables, A391) ; jamais d'heures.
    public static func texte(_ s: Int) -> String {
        if s % 60 == 0 { return "\(s / 60)\u{00A0}min" }
        if s < 60 { return "\(s)\u{00A0}s" }
        return "\(s / 60)\u{00A0}min \(s % 60)\u{00A0}s"
    }

    /// L'écart au début de la session : « +04:12 », « −04:45 » pour une heure corrigée AVANT lui (jamais « +00:00 »).
    public static func signee(_ intervalle: TimeInterval) -> String {
        intervalle <= -1 ? "−" + chrono(-intervalle) : "+" + chrono(intervalle)
    }

    /// « 1:05 », « 1:02:05 » : à lire sur une page immobile, sans zéro de tête (le compte rendu).
    public static func courte(_ intervalle: TimeInterval) -> String {
        let t = Swift.max(0, GardeFous.entierSur(intervalle.rounded(.down)))
        return t >= 3600 ? String(format: "%d:%02d:%02d", t / 3600, (t % 3600) / 60, t % 60) : String(format: "%d:%02d", t / 60, t % 60)
    }

    /// « 24 min 30 s », « 1 h 02 min 05 s » : la durée d'une session, en unités.
    public static func enUnites(_ intervalle: TimeInterval) -> String {
        let t = Swift.max(0, GardeFous.entierSur(intervalle.rounded(.down)))
        return t < 3600 ? texte(t).replacing(" ", with: "\u{00A0}")
            : "\(t / 3600)\u{00A0}h\u{00A0}" + String(format: "%02d\u{00A0}min\u{00A0}%02d\u{00A0}s", (t % 3600) / 60, t % 60)
    }

    /// `fmtMs` : « mm:ss », « h:mm:ss » au-delà d'une heure ; borné à zéro.
    public static func chrono(_ intervalle: TimeInterval) -> String {
        let t = Swift.max(0, GardeFous.entierSur(intervalle.rounded(.down)))
        let h = t / 3600, m = (t % 3600) / 60, s = t % 60
        return h > 0 ? String(format: "%d:%02d:%02d", h, m, s) : String(format: "%02d:%02d", m, s)
    }
}

extension Session {
    /// L'état d'un geste (`gstTag`) : « C'est le moment » / « Pas encore » d'après l'étape « un passage sur N » qui le
    /// compte ; sinon « Délai écoulé » / « Pas encore » d'après le minuteur qu'il relance. `pret` = le registre vert.
    public func etatGeste(_ compteur: String, aide: Aide) -> (pret: Bool, mot: String)? {
        if let it = Conduite.etapeDuGeste(compteur, aide: aide) {
            let ps = Moment.passages(it, aide: aide, chemin: chemin, coches: coches, visite: nil)
            guard ps.deja else { return nil }
            return ps.depuis >= Moment.tousLes(it) ? (true, "C’est le moment") : (false, "Pas encore")
        }
        guard let c = aide.compteurs.first(where: { $0.id == compteur }), let def = aide.minuteurs.first(where: { $0.id == c.relance }),
              def.nature == .cycle, !def.boucle else { return nil }
        if estEchu(def.id, aide: aide) { return (true, "Délai écoulé") }
        return minuteurs[def.id]?.enMarche == true ? (false, "Pas encore") : nil
    }

    /// Quand le geste reviendra (`gstNext`) : `dans` le temps d'ici là s'il se chiffre, `cycle` le numéro du cycle,
    /// `approche` vrai pour « vers » (le cycle peut s'allonger), `passages` le nombre de passages restants sinon.
    public struct Prochain: Sendable, Hashable {
        public var dans: TimeInterval?
        public var cycle: Int?
        public var approche: Bool
        public var passages: Int?
    }

    public func prochain(_ compteur: String, aide: Aide, t: Date) -> Prochain? {
        if let it = Conduite.etapeDuGeste(compteur, aide: aide) {
            let ps = Moment.passages(it, aide: aide, chemin: chemin, coches: coches, visite: nil)
            guard ps.deja else { return nil }
            let r = Moment.tousLes(it) - ps.depuis
            guard r > 0 else { return nil }   // c'est le moment : l'étiquette le dit
            if let cy = Conduite.cycle(aide), minuteurs[cy.id]?.enMarche == true, !cycleArrete(cy.id, aide: aide),
               let reste = restant(cy.id, aide: aide, t: t) {
                return Prochain(dans: reste + Double((r - 1) * cy.secondes), cycle: (minuteurs[cy.id]?.cycles ?? 0) + 1 + r, approche: true)
            }
            return Prochain(dans: nil, cycle: nil, approche: false, passages: r)
        }
        guard let c = aide.compteurs.first(where: { $0.id == compteur }), let def = aide.minuteurs.first(where: { $0.id == c.relance }),
              def.nature == .cycle, !def.boucle, minuteurs[def.id]?.enMarche == true else { return nil }
        return Prochain(dans: restant(def.id, aide: aide, t: t), cycle: nil, approche: false)
    }

    /// L'heure du dernier geste vivant d'un compteur (« il y a mm:ss »).
    public func dernierGeste(_ compteur: String) -> Date? {
        journal.last { $0.annuleLe == nil && $0.ref == .compteur(compteur) }?.t
    }

    /// Le bouton d'un geste dans la Conduite (A1176) : il coche l'étape du bloc courant qui compte ce geste, encore à
    /// cocher (un geste, une trace) ; à défaut, il compte seul.
    public mutating func noterGeste(_ compteur: String, aide: Aide, t: Date) {
        if let p = passageCourant, let b = aide.bloc(p.bloc), b.nature != .decision,
           let i = aide.items(du: b).indices.first(where: { aide.items(du: b)[$0].compte == compteur && !coches.contains(Self.cle(p, $0)) }) {
            basculer(i, aide: aide, t: t)
        } else {
            incrementer(compteur, aide: aide, t: t)
        }
    }
}
