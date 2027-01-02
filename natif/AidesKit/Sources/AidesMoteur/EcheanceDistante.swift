import Foundation
import AidesModele

// L'ÉCHÉANCE VUE HORS DE L'APP (A2064) : la carte de l'écran verrouillé et l'alarme du système vivent pendant que l'app dort.
// La session, elle, n'a pas avancé : on la fait avancer d'abord, on juge ensuite.

extension Session {
    /// « Vu » touché sur la carte, ou « Arrêter » sur l'alarme du système. Un cycle qui repart seul n'est jamais échu : il a
    /// avancé, il n'y a rien à acquitter. `echeance` : l'heure affichée au toucher ; une autre échéance venue depuis ne se
    /// tait pas. Rend vrai si une échéance vient d'être marquée vue.
    @discardableResult
    public mutating func vuADistance(_ minuteur: String, echeance: Date? = nil, aide: Aide, t: Date) -> Bool {
        avancer(aide: aide, t: t)
        guard estEchu(minuteur, aide: aide), let m = minuteurs[minuteur], !m.vu else { return false }
        if let echeance, let a = m.arreteDepuis, abs(a.timeIntervalSince(echeance)) > 1.5 { return false }
        acquitter(minuteur)
        return true
    }

    /// L'heure de la dernière échéance d'un cycle, à lire après `avancer` : le début du tour en cours s'il repart seul, son
    /// arrêt sinon. C'est elle qui date une alarme, jamais le pas qui la constate : une app rouverte ou relancée plus tard
    /// disait « Analyse du rythme » en plein cycle suivant (A2087).
    public func derniereEcheance(_ id: String, aide: Aide) -> Date? {
        guard let def = aide.minuteurs.first(where: { $0.id == id }), def.nature == .cycle, let m = minuteurs[id], m.cycles > 0 else { return nil }
        if def.boucle { return m.enMarche ? m.depuis?.addingTimeInterval(-m.ecouleMs / 1000) : nil }
        return estEchu(id, aide: aide) ? m.arreteDepuis : nil
    }

    /// Le cycle vient de repartir SEUL et personne n'a encore dit « ✓ Analyse » : c'est là qu'on analyse et qu'un pouls peut
    /// être repris. Un quart du cycle, trente secondes au plus (A2089). C'est `avancer` qui l'écrit (`toursSeuls`,
    /// A2104) : une pause puis « Relancer » n'en font pas un tour reparti seul.
    public func analyseAttendue(_ id: String, aide: Aide, t: Date) -> Bool {
        guard let def = aide.minuteurs.first(where: { $0.id == id }), def.nature == .cycle, def.boucle,
              let m = minuteurs[id], m.enMarche, (m.toursSeuls ?? 0) > 0 else { return false }
        return ecoule(id, t: t) < Swift.min(30, Double(def.secondes) / 4)
    }

    /// « ✓ Analyse du rythme ». Avant l'échéance : un cycle de plus (`cycleSuivant`, comme la PWA). Juste après, le cycle suivant
    /// est déjà compté : son temps repart d'ici, son numéro ne bouge pas (la PWA en compte un second, de quelques secondes).
    ///
    /// A2099 : le bouton prend la place de « Démarrer », et reste sous le doigt après lui-même. Moins d'une seconde après un
    /// départ, c'est le second appui d'un doigt pressé, pas un cycle : rien ne change.
    public mutating func analyseFaite(_ id: String, aide: Aide, t: Date) {
        guard !secondAppui(id, aide: aide, t: t) else { return }
        if analyseAttendue(id, aide: aide, t: t) { relancer(id, t: t) } else { cycleSuivant(id, t: t) }
    }
    public func secondAppui(_ id: String, aide: Aide, t: Date) -> Bool {
        guard let m = minuteurs[id], m.enMarche, let d = m.depuis, !analyseAttendue(id, aide: aide, t: t) else { return false }
        return (0..<1).contains(t.timeIntervalSince(d))
    }
}

/// Un cycle qui repart seul n'est jamais échu : ce qu'il vient de finir se dit quinze secondes, comptées de l'échéance, et
/// plus du tout si l'app ne le constate qu'après (A2087). Le système, lui, a déjà prévenu à l'heure.
public enum AnnonceCycle {
    public static let duree: TimeInterval = 15
    public static func vive(_ echeance: Date?, t: Date) -> Bool { echeance.map { t.timeIntervalSince($0) < duree } ?? false }
}

extension CoupDOeil {
    /// Un cycle qui repart seul, relu après son échéance par une carte que personne n'a mise à jour : le cycle où l'on est
    /// vraiment, et sa fin. Même calcul que `Session.avancer` : la phase ne bouge pas.
    public func rattrape(_ t: Date) -> CoupDOeil {
        guard phase == .marche, boucle, duree > 0, let fin, t >= fin else { return self }
        var o = self
        let n = Int(min((t.timeIntervalSince(fin) / duree).rounded(.down), 1_000_000)) + 1
        o.fin = fin.addingTimeInterval(Double(n) * duree)
        o.cycle += n
        o.tete = "Cycle \(o.cycle)"
        return o
    }

    /// Les échéances qui suivent celle que le temps compte, pour une carte que personne ne redessinera (A2170). Sous une
    /// minute, des heures sans secondes se répéteraient : rien.
    public func echeancesSuivantes(_ n: Int = 3) -> [Date] {
        guard phase == .marche, boucle, duree >= 60, let fin else { return [] }
        return (1...max(1, n)).map { fin.addingTimeInterval(Double($0) * duree) }
    }

    /// Le cycle tourne, et l'auteur lui a écrit un bouton d'arrêt (« RACS »).
    public var peutArreter: Bool { phase == .marche && boucle && !arret.isEmpty }

    /// Le minuteur qui mène n'a jamais été lancé : « Démarrer » (A2068).
    public var peutDemarrer: Bool { phase == .pret && minuteur != nil }
}

/// « RACS » EN DEUX TOUCHERS sur l'écran verrouillé (A2065), où rien ne se maintient : le premier demande, le second, ailleurs
/// sur la carte, confirme. Moins d'une seconde après, c'est un doigt qui tremble. La demande s'efface au bout de huit,
/// mais c'est iOS qui redessine, parfois bien plus tard : tant que « Confirmer » se voit, il confirme (A2067).
public enum DemandeArret {
    public static let duree: TimeInterval = 8
    public static func vive(_ d: Date?, t: Date) -> Bool { d.map { t.timeIntervalSince($0) >= 0 && t.timeIntervalSince($0) < duree } ?? false }
    public enum Reponse: Sendable { case oui, tropTot, deja }
    /// `affichee` : la demande que montrait la carte touchée ; `close` : la dernière annulée ou confirmée.
    public static func reponse(affichee: Date, close: Date?, t: Date) -> Reponse {
        // Une date fait l'aller-retour par la carte : au centième près.
        if let close, affichee.timeIntervalSince(close) < 0.01 { return .deja }
        return t.timeIntervalSince(affichee) >= 1 ? .oui : .tropTot
    }
}
