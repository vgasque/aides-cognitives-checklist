import Foundation
import AidesModele

/// A2200 — ce que la page « Suivi » de la PWA offrait et que l'app n'avait pas : le filtre Moi · Équipe · Tout, le
/// rangement par élément, les notes, les tâches « liées depuis d'autres éléments », « Revalider », et les collections qui
/// ressemblent à une liste de travail. Aucun format nouveau : les mêmes `aid_followups`.
public extension Suivi {
    /// À qui est la tâche (`_svv.who`) : à moi (`lib` nul), à l'équipe, ou les deux.
    enum Qui: String, Sendable, CaseIterable, Hashable {
        case moi, equipe, tout
        public func garde(_ lib: String?) -> Bool { self == .tout || (self == .moi) == (lib == nil) }
    }

    /// « Regrouper par élément » : les tâches ouvertes, un groupe par élément, dans l'ordre de la première de chacun.
    static func parElement(_ ouvertes: [ElementSuivi]) -> [(ent: String, taches: [ElementSuivi])] {
        var rang: [String: Int] = [:], out: [(ent: String, taches: [ElementSuivi])] = []
        for t in ouvertes {
            if let i = rang[t.ent] { out[i].taches.append(t) } else { rang[t.ent] = out.count; out.append((t.ent, [t])) }
        }
        return out
    }

    /// `SUIVI_CONV_RX`, `suiviConvType` : ce que le nom d'une collection dit du travail à faire, ou rien.
    static func conversion(_ nom: String) -> (type: ElementSuivi.TypeTache, prio: Int)? {
        let n = Texte.replie(nom), a = { (L: [String]) in L.contains { n.contains($0) } }
        guard a(["revoir", "relire", "fusion", "complet", "priorit", "a faire", "todo", "bosser", "finir", "travail"]) else { return nil }
        let type: ElementSuivi.TypeTache = a(["fusion"]) ? .fusion : a(["complet"]) ? .completer : a(["revoir", "relire"]) ? .revoir : .autre
        return (type, a(["priorit", "d'abord", "urgent", "premier"]) ? 1 : 2)
    }
}

public extension ElementSuivi {
    /// Une note neuve sur un élément : pour soi tant qu'on ne dit rien.
    static func note(ent: String, corps: String = "") -> ElementSuivi {
        var n = ElementSuivi(ent: ent, corps: corps)
        n.k = .note
        return n
    }
}

public extension Bibliotheque {
    func aFaire(_ qui: Suivi.Qui) -> Suivi.AFaire { Suivi.aFaire(suivi.filter { qui.garde($0.lib) }, existe: existe) }

    /// Les validations échues, la plus ancienne d'abord (`suiviDueEls(who)`).
    func aRevalider(_ qui: Suivi.Qui) -> [Element] {
        aRevalider.filter { qui.garde($0.commun.bibliotheque) }.sorted { $0.commun.valideLe < $1.commun.valideLe }
    }

    /// Le filtre ne sert qu'à qui a une équipe (`suiviEquipe`) : sans bibliothèque partagée, tout est à moi.
    var suiviEnEquipe: Bool {
        !envoi.partagees.isEmpty || suivi.contains { $0.lib != nil }
            || catalogue.elements.contains { $0.commun.supprimeLe == nil && $0.commun.bibliotheque != nil }
    }

    /// Ce qu'un élément porte : ses notes, la plus récente d'abord ; ses tâches faites ; celles d'AUTRES éléments qui le
    /// visent (A624 : la même tâche, pas une copie). Une ligne d'équipe ne se lit que sur un élément de SA bibliothèque.
    func notes(de ent: String) -> [ElementSuivi] { lignes(de: ent) { $0.k == .note }.sorted { $0.a > $1.a } }
    func faites(de ent: String) -> [ElementSuivi] { lignes(de: ent) { $0.k == .tache && $0.fait > 0 }.sorted { $0.fait > $1.fait } }
    func liees(a ent: String) -> [ElementSuivi] {
        let L = suivi.filter { $0.ouverte && $0.ref == ent && $0.ent != ent && existe($0.ent) }
        guard !L.isEmpty else { return [] }
        let lib = element(ent)?.commun.bibliotheque
        return L.filter { $0.lib == nil || $0.lib == lib }.sorted { $0.prio != $1.prio ? $0.prio < $1.prio : $0.a > $1.a }
    }
    private func lignes(de ent: String, _ garde: (ElementSuivi) -> Bool) -> [ElementSuivi] {
        let L = suivi.filter { $0.ent == ent && garde($0) }
        guard !L.isEmpty else { return [] }
        let lib = element(ent)?.commun.bibliotheque
        return L.filter { $0.lib == nil || $0.lib == lib }
    }

    /// « Revalider » (`suiviRevalider`, A1579) : la validation passe au mois courant. L'état d'avant reste dans « Versions
    /// précédentes ». Relu au moment d'écrire : une synchro a pu passer pendant la question. Rend le mois écrit.
    @discardableResult
    func revalider(_ id: String, maintenant: Date = .now) -> String? {
        guard let e = aRevalider.first(where: { $0.id == id }) else { return nil }
        let mois = String(Suivi.aujourdhui(maintenant).prefix(7))
        switch e {
        case .aide(var a):
            garderVersion(a)
            a.commun.valideLe = mois; a.commun.modifieLe = maintenant.timeIntervalSince1970 * 1000
            enregistrer(a)
        case .protocole(var p):
            garderVersion(p)
            p.commun.valideLe = mois
            enregistrer(p)
        }
        return mois
    }

    /// Les collections qui ressemblent à une liste de travail, et dont un élément au moins n'a pas encore sa tâche.
    var collectionsAConvertir: [CollectionPerso] { collections.filter { !aConvertir($0).isEmpty } }

    private func aConvertir(_ c: CollectionPerso) -> [ElementSuivi] {
        guard let v = Suivi.conversion(c.nom) else { return [] }
        return catalogue.elements(de: c).compactMap { e in
            let corps = v.type == .autre ? c.nom : ""
            let deja = suivi.contains { $0.ent == e.id && $0.lib == nil && $0.ouverte && $0.type == v.type && (v.type != .autre || $0.corps == corps) }
            return deja ? nil : ElementSuivi(ent: e.id, type: v.type, corps: corps, prio: v.prio)
        }
    }

    /// « Convertir en tâches » (`suiviConvert`) : une tâche par élément ; la collection reste. Rend le nombre de tâches nées.
    @discardableResult
    func convertir(_ c: CollectionPerso, par: String = "") -> Int {
        let L = aConvertir(c)
        for var t in L { t.auteur = GardeFous.texte(par, max: 160); ajouterTache(t) }
        return L.count
    }
}
