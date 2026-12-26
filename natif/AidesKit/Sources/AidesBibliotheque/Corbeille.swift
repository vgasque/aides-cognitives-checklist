import Foundation

/// La corbeille (A1170, A1172) : un élément supprimé se reprend pendant 30 jours (1 à 365,
/// réglable par l'administrateur). Les jours sont ceux du CALENDRIER local, pas des tranches de 24 h.
public enum Corbeille {
    public static let joursParDefaut = 30, joursMin = 1, joursMax = 365
    /// Une tombe « définitive » (contenu vidé) porte cette date : elle n'est jamais dans la corbeille.
    public static let definitive: Double = 1

    /// `trashDaysNorm`.
    public static func jours(_ v: Int?) -> Int {
        guard let v, (joursMin...joursMax).contains(v) else { return joursParDefaut }
        return v
    }

    /// `trashIn` : supprimé, pas définitivement, et depuis moins de `jours`.
    public static func contient(supprimeLe d: Double?, maintenant: Double, jours: Int) -> Bool {
        guard let d, d.isFinite, d > definitive else { return false }
        return maintenant - d < Double(jours) * 86_400_000
    }

    /// `trashJc` : l'écart en jours de calendrier local de `a` à `b` (ms).
    public static func joursCalendrier(de a: Double, a b: Double, calendrier: Calendar = .current) -> Int {
        let x = calendrier.startOfDay(for: Date(timeIntervalSince1970: a / 1000))
        let y = calendrier.startOfDay(for: Date(timeIntervalSince1970: b / 1000))
        return calendrier.dateComponents([.day], from: x, to: y).day ?? 0
    }

    /// `trashLeft` : jours restants jusqu'au jour où l'effacement tombe, 1 au moins.
    public static func restants(supprimeLe at: Double, maintenant: Double, jours: Int, calendrier: Calendar = .current) -> Int {
        max(1, min(jours, joursCalendrier(de: maintenant, a: at + Double(jours) * 86_400_000, calendrier: calendrier)))
    }

    /// `trashQuand` : « supprimé hier · effacé dans 29 jours ».
    public static func quand(supprimeLe at: Double, maintenant: Double, jours: Int, calendrier: Calendar = .current) -> String {
        let j = max(0, joursCalendrier(de: at, a: maintenant, calendrier: calendrier))
        let r = restants(supprimeLe: at, maintenant: maintenant, jours: jours, calendrier: calendrier)
        let depuis = j == 0 ? "aujourd’hui" : j == 1 ? "hier" : "il y a \(j) jours"
        return "supprimé \(depuis) · effacé dans \(r) jour\(r > 1 ? "s" : "")"
    }
}
