import Foundation
import Observation
import AidesModele

/// La SÉANCE D'ÉDITION d'une aide (lot natif 4) : le brouillon, son anneau d'annulation et son enregistrement.
///
/// Comme la PWA (`edTouch`, `edCommit`, `versPoser`) :
/// - le brouillon est une COPIE ; ce qui est écrit sur l'appareil est sa forme normalisée (`publiable`, `edSnapshot`),
///   à la pause de frappe (`ED_SAVE_MS`, 420 ms) ou tout de suite pour un geste de structure ;
/// - sans titre, rien n'entre, et on le dit (`sansTitre`) ;
/// - l'état d'AVANT la séance est gardé comme version précédente, une fois, au premier enregistrement qui change
///   quelque chose (A1005) ;
/// - ↶ rend UN geste à la fois ; la frappe d'un même champ ne fait qu'un point de reprise tant qu'elle ne s'arrête pas
///   plus de 1,5 s (A1193).
@MainActor
@Observable
public final class EditeurAide {
    public enum Etat: Sendable, Equatable { case aJour, aEnregistrer, sansTitre, enregistre }

    public private(set) var brouillon: Aide
    public private(set) var etat: Etat = .aJour
    /// L'aide n'existait pas sur l'appareil à l'ouverture : la quitter sans titre ne laisse rien.
    public let neuve: Bool

    private let bibliotheque: Bibliotheque
    private let ouverture: Aide
    private var dernierEcrit: Aide
    private var versionGardee = false
    private var annulables: [Aide] = []
    private var refaisables: [Aide] = []
    private var derniereCle: String?
    private var derniereT = Date.distantPast
    private var attente: Task<Void, Never>?
    /// L'aide a été supprimée depuis l'éditeur : plus rien n'est écrit (une frappe en attente la ferait revenir).
    private var clos = false

    public static let pauseFrappe: Duration = .milliseconds(420)
    public static let regroupement: TimeInterval = 1.5
    public static let anneauMax = 100

    public init(_ aide: Aide, bibliotheque: Bibliotheque) {
        self.bibliotheque = bibliotheque
        brouillon = aide
        ouverture = aide
        dernierEcrit = aide
        neuve = bibliotheque.aide(aide.id) == nil
    }

    public var peutAnnuler: Bool { !annulables.isEmpty }
    public var peutRefaire: Bool { !refaisables.isEmpty }

    /// Un geste sur le brouillon. `cle` regroupe la frappe d'un même champ en un seul point de reprise ; `nil` = un geste
    /// de structure (ajout, suppression, déplacement, réglage), qui fait son propre point et s'enregistre sans attendre.
    public func modifier(_ cle: String? = nil, t: Date = .now, _ geste: (inout Aide) -> Void) {
        var d = brouillon
        geste(&d)
        guard d != brouillon else { return }
        let regroupe = cle != nil && cle == derniereCle && t.timeIntervalSince(derniereT) < Self.regroupement
        if !regroupe {
            annulables.append(brouillon)
            if annulables.count > Self.anneauMax { annulables.removeFirst(annulables.count - Self.anneauMax) }
        }
        refaisables.removeAll()
        derniereCle = cle
        derniereT = t
        brouillon = d
        planifier(maintenant: cle == nil)
    }

    /// ↶ : le brouillon revient d'un geste ; ↷ le refait.
    public func annuler() {
        guard let a = annulables.popLast() else { return }
        refaisables.append(brouillon)
        brouillon = a
        derniereCle = nil
        planifier(maintenant: true)
    }

    public func refaire() {
        guard let r = refaisables.popLast() else { return }
        annulables.append(brouillon)
        brouillon = r
        derniereCle = nil
        planifier(maintenant: true)
    }

    /// Remplacer tout le brouillon (une version restaurée depuis l'éditeur, A707) : l'anneau repart de zéro.
    public func remplacer(_ aide: Aide) {
        attente?.cancel()
        brouillon = aide
        dernierEcrit = aide
        annulables.removeAll(); refaisables.removeAll()
        derniereCle = nil
        etat = .aJour
    }

    /// `edCommit` : écrire maintenant ce qui a changé. Rend faux quand rien n'a pu entrer (sans titre).
    @discardableResult
    public func enregistrer() -> Bool {
        attente?.cancel(); attente = nil
        guard !clos else { return true }
        guard brouillon != dernierEcrit else {
            if etat == .aEnregistrer { etat = .enregistre }
            return true
        }
        let d: Aide
        do { d = try brouillon.publiable() } catch {
            etat = .sansTitre
            return false
        }
        if !neuve && !versionGardee { bibliotheque.garderVersion(ouverture); versionGardee = true }
        bibliotheque.enregistrer(d)
        dernierEcrit = brouillon
        etat = .enregistre
        return true
    }

    /// Quitter l'éditeur : ce qui attend est écrit. Rend faux quand une aide déjà enregistrée n'a pas pu l'être
    /// (son titre a été effacé) — l'appelant le dit ; une aide neuve laissée sans titre ne laisse simplement rien.
    @discardableResult
    public func fermer() -> Bool {
        let ok = enregistrer()
        return ok || (neuve && bibliotheque.aide(brouillon.id) == nil)
    }

    /// Supprimée depuis l'éditeur : ce qui attend n'est jamais écrit.
    public func abandonner() {
        attente?.cancel(); attente = nil
        clos = true
    }

    private func planifier(maintenant: Bool) {
        etat = .aEnregistrer
        attente?.cancel()
        if maintenant { enregistrer(); return }
        attente = Task { [weak self] in
            try? await Task.sleep(for: Self.pauseFrappe)
            guard !Task.isCancelled else { return }
            self?.enregistrer()
        }
    }
}
