import Foundation
import AidesModele

/// Les minuteurs et compteurs AD HOC (« ＋ Minuteur », « ＋ Compteur » de la Conduite) : ajoutés à la SESSION, jamais
/// à l'aide (`extraTimers`, `adhocCounters` de la PWA). Ils vivent dans la session, voyagent avec elle au compte rendu,
/// et disparaissent avec elle. L'interface lit l'aide AUGMENTÉE (`Aide.avec(_:)`) : le moteur, qui cherche ses
/// définitions dans l'aide, les traite alors comme les autres — alarme, journal, Conduite.
public struct AdHoc: Sendable, Hashable, Codable {
    public struct M: Sendable, Hashable, Codable { public var id: String; public var libelle: String; public var secondes: Int }
    public struct C: Sendable, Hashable, Codable { public var id: String; public var libelle: String }
    public var minuteurs: [M] = []
    public var compteurs: [C] = []
    public var vide: Bool { minuteurs.isEmpty && compteurs.isEmpty }
}

extension Aide {
    /// L'aide telle que la session la voit : ses minuteurs et compteurs, puis ceux ajoutés pendant la session.
    public func avec(_ s: Session?) -> Aide {
        guard let s, !s.adHoc.vide else { return self }
        var a = self
        // Idempotent : une aide déjà augmentée ne reçoit pas deux fois les mêmes instruments.
        let dejaM = Set(minuteurs.map(\.id)), dejaC = Set(compteurs.map(\.id))
        a.minuteurs += s.adHoc.minuteurs.filter { !dejaM.contains($0.id) }.map { Minuteur(adHoc: $0.id, libelle: $0.libelle, secondes: $0.secondes) }
        a.compteurs += s.adHoc.compteurs.filter { !dejaC.contains($0.id) }.map { Compteur(adHoc: $0.id, libelle: $0.libelle) }
        return a
    }
}

extension Session {
    /// Les durées proposées par « ＋ Minuteur » (`TM_DUREES`).
    public static let dureesAdHoc = [60, 120, 180, 300, 600, 900]
    public static let maxAdHoc = 20

    /// « ＋ Minuteur » puis une durée : le minuteur naît nommé par sa durée (« 3 min ») et démarre aussitôt.
    @discardableResult
    public mutating func ajouterMinuteur(secondes: Int, t: Date) -> String? {
        guard adHoc.minuteurs.count < Self.maxAdHoc else { return nil }
        let sec = Swift.max(30, Swift.min(3600, secondes))
        let id = Identifiant.nouveau("t")
        adHoc.minuteurs.append(.init(id: id, libelle: sec % 60 == 0 ? "\(sec / 60) min" : "\(sec) s", secondes: sec))
        minuteurs[id] = EtatMinuteur()
        demarrer(id, t: t)
        enregistreeLe = t
        return id
    }

    /// Nommer un minuteur ou un compteur ajouté pendant la session (« nommer », A86) : le nom reste sur
    /// l'appareil. Vide, rien ne change.
    public mutating func nommerAdHoc(_ id: String, _ nom: String, t: Date) {
        let l = String(nom.trimmingCharacters(in: .whitespacesAndNewlines).prefix(120))
        guard !l.isEmpty else { return }
        if let i = adHoc.minuteurs.firstIndex(where: { $0.id == id }) { adHoc.minuteurs[i].libelle = l }
        else if let i = adHoc.compteurs.firstIndex(where: { $0.id == id }) { adHoc.compteurs[i].libelle = l }
        else { return }
        enregistreeLe = t
    }

    /// « ＋ Compteur » : créé À 1, jamais à 0 — on appuie parce que l'évènement vient d'avoir lieu ; ce premier
    /// geste pose son repère horodaté comme tout « ＋ ».
    @discardableResult
    public mutating func ajouterCompteur(aide: Aide, t: Date) -> String? {
        guard adHoc.compteurs.count < Self.maxAdHoc else { return nil }
        let id = Identifiant.nouveau("c")
        // Le premier numéro libre : après un retrait, « le nombre + 1 » donnait deux fois le même nom.
        let pris = Set(adHoc.compteurs.map(\.libelle))
        let n = (1...).first { !pris.contains("Compteur \($0)") } ?? adHoc.compteurs.count + 1
        adHoc.compteurs.append(.init(id: id, libelle: "Compteur \(n)"))
        compteurs[id] = 0
        incrementer(id, aide: aide.avec(self), t: t)
        return id
    }

    /// Retirer un minuteur ou un compteur ad hoc (✕). Le journal garde ses repères.
    public mutating func retirerAdHoc(_ id: String, t: Date) {
        // Le compteur parti, plus rien ne dirait ce que ses repères comptaient : ils gardent son nom.
        if let c = adHoc.compteurs.first(where: { $0.id == id }) {
            for i in journal.indices where journal[i].ref == .compteur(id) && journal[i].libelle == nil {
                journal[i].libelle = c.libelle + (journal[i].valeur.map { " n° \($0)" } ?? "")
            }
        }
        adHoc.minuteurs.removeAll { $0.id == id }
        adHoc.compteurs.removeAll { $0.id == id }
        minuteurs[id] = nil
        enregistreeLe = t
    }
}
