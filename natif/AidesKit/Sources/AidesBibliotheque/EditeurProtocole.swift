import Foundation
import Observation
import AidesModele

/// La séance d'édition d'un protocole : le brouillon, ↶ ↷ par points de reprise, l'écriture à la pause.
@MainActor @Observable
public final class EditeurProtocole {
    public var brouillon: Protocole
    public let neuf: Bool
    public private(set) var enregistre: Protocole?
    private var avant: [Protocole] = []
    private var apres: [Protocole] = []
    private var ecriture: Task<Void, Never>?
    private let bibliotheque: Bibliotheque

    public init(_ p: Protocole, neuf: Bool, bibliotheque: Bibliotheque) {
        brouillon = p; origine = p; self.neuf = neuf; self.bibliotheque = bibliotheque
        enregistre = neuf ? nil : p
        vu = p.commun.modifieLe
        ecritIci = bibliotheque.protocole(p.id) ?? p
    }
    /// La date du protocole dans la bibliothèque, à l'ouverture puis après chaque écriture d'ici.
    private var vu: Double = 0
    /// Le protocole tel qu'il y était alors : revenu avec une autre date, mais le même texte, c'est le nôtre (A2152).
    private var ecritIci: Protocole

    public var aUnTitre: Bool { !brouillon.titre.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    public var peutAnnuler: Bool { !avant.isEmpty }
    public var peutRefaire: Bool { !apres.isEmpty }

    private var derniereCle: String?
    private var derniereT = Date.distantPast
    /// Un geste : un point de reprise, puis l'écriture à la pause. `cle` regroupe la frappe d'un même champ (titre, code,
    /// date) en un seul point, comme l'éditeur d'aide (U31) — sinon chaque lettre était un pas de ↶.
    public func modifier(_ cle: String? = nil, t: Date = .now, _ geste: (inout Protocole) -> Void) {
        let a = brouillon
        geste(&brouillon)
        guard brouillon != a else { return }
        let regroupe = cle != nil && cle == derniereCle && t.timeIntervalSince(derniereT) < EditeurAide.regroupement
        if !regroupe { avant.append(a); if avant.count > 100 { avant.removeFirst() } }
        derniereCle = cle; derniereT = t; rafale = false
        apres = []
        planifier()
    }
    /// Une frappe est en cours. ↶, ↷ ou un autre geste la ferment : la lettre d'après a son point de reprise. Sans quoi,
    /// écrire aussitôt après ↶ puis ↶ sautait par-dessus l'état d'où l'on était reparti (A2083).
    private var rafale = false
    /// La frappe : un point de reprise par pause, pas par lettre.
    public func frappe(_ texte: String, depuis ancien: Protocole) {
        guard texte != brouillon.texte else { return }
        if ecriture == nil || !rafale { avant.append(ancien); if avant.count > 100 { avant.removeFirst() } }
        derniereCle = nil; rafale = true
        brouillon.texte = texte
        apres = []
        planifier()
    }
    /// A1005 : une version gardée avant la première écriture d'une séance de modification (pas pour un protocole neuf).
    private var versionGardee = false
    /// Une version restaurée remplace le brouillon : ↶ repart de là, rien ne s'écrit de plus.
    public func remplacer(_ p: Protocole) {
        ecriture?.cancel(); ecriture = nil
        brouillon = p; enregistre = p; origine = p; ecritIci = bibliotheque.protocole(p.id) ?? p; vu = ecritIci.commun.modifieLe; avant = []; apres = []; derniereCle = nil; rafale = false
    }
    /// Le protocole part à la corbeille : plus rien ne s'écrit.
    public func abandonner() { ecriture?.cancel(); ecriture = nil; abandonne = true; bibliotheque.oterBrouillon(brouillon.id) }
    private var abandonne = false
    /// Le protocole tel qu'il était à l'ouverture.
    private var origine: Protocole
    public var change: Bool { brouillon != origine }
    /// ✕ sans garder : l'état d'avant revient, même si l'écriture automatique l'avait déjà remplacé ; un protocole neuf déjà
    /// entré dans la bibliothèque part à la corbeille.
    public func rendreOrigine() {
        let ecrit = bibliotheque.protocole(brouillon.id) != nil && enregistre != origine
        abandonner()
        guard ecrit else { return }
        // Une autre version est arrivée après la nôtre : elle est en place, il n'y a plus rien à rendre.
        if bibliotheque.arrivee(brouillon.id, depuis: vu, ecrit: .protocole(ecritIci)) != nil { return }
        if neuf { bibliotheque.supprimer([brouillon.id]) } else { bibliotheque.enregistrer(origine) }
    }
    public func annuler() { guard let p = avant.popLast() else { return }; derniereCle = nil; rafale = false; apres.append(brouillon); brouillon = p; planifier() }
    public func refaire() { guard let p = apres.popLast() else { return }; derniereCle = nil; rafale = false; avant.append(brouillon); brouillon = p; planifier() }

    private func planifier() {
        ecriture?.cancel()
        ecriture = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(800))
            guard !Task.isCancelled else { return }
            self?.enregistrer()
            self?.ecriture = nil
        }
    }
    /// Écrire maintenant, si le protocole a un titre (rien sans titre, comme la PWA).
    public func enregistrer() {
        ecriture?.cancel(); ecriture = nil
        guard !abandonne else { return }
        // Sans titre, un protocole neuf n'entre pas : il est gardé en brouillon sur l'appareil (A2020, A1544).
        guard aUnTitre else { if bibliotheque.protocole(brouillon.id) == nil { bibliotheque.garderBrouillon(brouillon) }; return }
        guard brouillon != enregistre else { return }
        if !neuf && !versionGardee, let ancien = enregistre { bibliotheque.garderVersion(ancien); versionGardee = true }
        bibliotheque.garderCeQuiEstArrive(brouillon.id, depuis: vu, ecrit: .protocole(ecritIci))
        bibliotheque.enregistrer(brouillon)
        if let p = bibliotheque.protocole(brouillon.id) { vu = p.commun.modifieLe; ecritIci = p }
        bibliotheque.noterEcrit(.protocole, brouillon.id)
        enregistre = bibliotheque.protocole(brouillon.id) ?? brouillon
    }
}
