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
        // Une mise à jour gardée à part se reprend là où elle en est, quel que soit le chemin qui ouvre l'éditeur (A2210).
        let garde = neuf ? nil : bibliotheque.travailAPart(p.id), q = garde ?? p
        brouillon = q; origine = q; self.neuf = neuf; self.bibliotheque = bibliotheque
        enregistre = neuf ? nil : q
        aPart = garde != nil
        vu = p.commun.modifieLe
        ecritIci = bibliotheque.protocole(p.id) ?? p
    }
    /// Un protocole déjà publié, travaillé à part : rien de ce que lisent les autres ne change avant « Terminer » (A2210).
    public private(set) var aPart = false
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
        suivreLesSources()
        let a = brouillon
        geste(&brouillon)
        guard brouillon != a else { return }
        if brouillon.lignes != a.lignes { base = nil }   // le geste a réglé lui-même les sources
        else if brouillon.texte != a.texte {
            if base == nil { brouillon.lignes = MD.suivre(a.lignes, a.texte, brouillon.texte) } else { suivreLesSources() }
        }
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
        if ecriture == nil || !rafale {
            suivreLesSources()
            avant.append(ancien.texte == brouillon.texte ? brouillon : ancien); if avant.count > 100 { avant.removeFirst() }
        }
        if base == nil, brouillon.lignes?.isEmpty == false { base = (brouillon.texte, brouillon.lignes) }
        derniereCle = nil; rafale = true
        brouillon.texte = texte
        apres = []
        planifier()
    }
    // MARK: - Les sources suivent le texte (A2210)

    /// Le texte et ses sources quand la frappe a commencé. On compare à lui, pas à la lettre d'avant : une ligne effacée puis
    /// récrite garde sa source. Compté à la pause et aux gestes, jamais à chaque lettre.
    @ObservationIgnored private var base: (texte: String, lignes: [LigneSourcee]?)?
    /// `fin` : le bloc se referme, la frappe suivante repartira d'ici.
    public func suivreLesSources(fin: Bool = false) {
        guard let b = base else { return }
        if fin { base = nil }
        let l = b.texte == brouillon.texte ? b.lignes : MD.suivre(b.lignes, b.texte, brouillon.texte)
        if l != brouillon.lignes { brouillon.lignes = l }
    }

    public enum Prise: Sendable, Equatable { case poser(MD.PriseDePassage), remplacer, completer }
    public enum ResultatPrise: Equatable, Sendable {
        /// Les lignes posées ; `sansSource` : la liste des sources est pleine, le texte est posé sans elle.
        case posee(lignes: [Int], sansSource: Bool)
        case vide, tropLong
        /// Le protocole ne prend plus d'image : leur nombre, ou leur poids.
        case imagesPleines
    }
    /// Un passage du document posé dans le texte, sa source notée (`atlPrendre`) : un seul pas de ↶. « Compléter » ajoute la
    /// source à celles de la ligne, le reste les remplace.
    public func prendre(_ prise: Prise, _ brut: String, _ source: Provenance, a ln: Int) -> ResultatPrise {
        suivreLesSources(fin: true)
        let avant = brouillon.texte
        let pose: MD.PassagePose? = switch prise {
        case .poser(let k): MD.poserPassage(avant, apres: ln, k, brut)
        case .remplacer: MD.changerLigne(avant, ln, brut, completer: false)
        case .completer: MD.changerLigne(avant, ln, brut, completer: true)
        }
        guard let pose else { return .vide }
        guard pose.texte.utf16.count <= Migration.texteProtocoleMax else { return .tropLong }
        var L = MD.suivre(brouillon.lignes, avant, pose.texte), plein = false
        for l in pose.lignes { if let n = MD.noter(pose.texte, L, ligne: l, source, seule: prise != .completer) { L = n } else { plein = true } }
        modifier { $0.texte = pose.texte; $0.lignes = L }
        return .posee(lignes: pose.lignes, sansSource: plein)
    }

    /// Un dessin fait sur le document, en image avec son trait (A1607) : l'image entre dans le protocole, citée à sa place, sa source
    /// notée. Un seul pas de ↶ rend le tout.
    public func prendreImage(_ donnees: String, l: Int, h: Int, legende: String, _ source: Provenance, a ln: Int) -> ResultatPrise {
        suivreLesSources(fin: true)
        var p = brouillon
        guard let id = p.ajouterImage(donnees, l: l, h: h) else { return .imagesPleines }
        let dit = String(legende.map { "[]()|".contains($0) ? " " : $0 }).split(whereSeparator: \.isWhitespace).joined(separator: " ")
        guard let pose = MD.poserBloc(p.texte, apres: ln, ["![\(dit)](img:\(id))"]) else { return .vide }
        guard pose.texte.utf16.count <= Migration.texteProtocoleMax else { return .tropLong }
        var L = MD.suivre(p.lignes, p.texte, pose.texte), plein = false
        if let n = MD.noter(pose.texte, L, ligne: pose.lignes[0], source, seule: true) { L = n } else { plein = true }
        p.texte = pose.texte; p.lignes = L
        modifier { $0 = p }
        return .posee(lignes: pose.lignes, sansSource: plein)
    }

    /// A1005 : une version gardée avant la première écriture d'une séance de modification (pas pour un protocole neuf).
    private var versionGardee = false
    /// Une version restaurée remplace le brouillon : ↶ repart de là, rien ne s'écrit de plus.
    public func remplacer(_ p: Protocole) {
        ecriture?.cancel(); ecriture = nil
        brouillon = p; enregistre = p; origine = p; ecritIci = bibliotheque.protocole(p.id) ?? p; vu = ecritIci.commun.modifieLe; avant = []; apres = []; derniereCle = nil; rafale = false; base = nil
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
    public func annuler() { suivreLesSources(fin: true); guard let p = avant.popLast() else { return }; derniereCle = nil; rafale = false; apres.append(brouillon); brouillon = p; planifier() }
    public func refaire() { suivreLesSources(fin: true); guard let p = apres.popLast() else { return }; derniereCle = nil; rafale = false; avant.append(brouillon); brouillon = p; planifier() }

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
        suivreLesSources()
        if aPart {
            if brouillon != enregistre { bibliotheque.garderAPart(brouillon); enregistre = brouillon }
            return
        }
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

    /// On quitte l'éditeur : la source d'une ligne disparue part. La liste vide reste, elle dit « retirées exprès ».
    public func quitter() {
        guard !abandonne else { return }
        suivreLesSources(fin: true)
        // Seulement si l'on a écrit ici : ouvrir puis refermer ne change rien.
        if brouillon != origine {
            let l = MD.purger(brouillon.texte, brouillon.lignes)
            if l != brouillon.lignes { brouillon.lignes = l }
        }
        enregistrer()
    }

    // MARK: - À côté de son PDF (A2210)

    /// On se met à écrire à côté du document : un protocole déjà publié se travaille désormais à part. Ce qui s'était écrit
    /// depuis l'ouverture n'est plus publié non plus : il passe du côté du travail en cours.
    public func commencerAtelier(document: String, page: Int) {
        if !aPart, !neuf, let la = bibliotheque.protocole(brouillon.id), la.commun.statut != .brouillon {
            suivreLesSources()
            ecriture?.cancel(); ecriture = nil
            if enregistre != origine, bibliotheque.arrivee(brouillon.id, depuis: vu, ecrit: .protocole(ecritIci)) == nil {
                bibliotheque.enregistrer(origine)
            }
            aPart = true
            bibliotheque.garderAPart(brouillon); enregistre = brouillon
        }
        bibliotheque.noterAtelier(brouillon.id) { $0.document = document; $0.page = page; $0.ouvert = true }
    }

    public enum FinAtelier: Equatable, Sendable { case fait, sansTitre, change, interdit }
    /// « Terminer » (`atlTermine`) : la mise à jour remplace le protocole publié, l'ancien reste dans « Versions ». `.change` :
    /// il a changé entre-temps, c'est à l'auteur de dire s'il le remplace.
    public func terminer(remplacer: Bool = false) -> FinAtelier {
        suivreLesSources(fin: true)
        guard aUnTitre else { return .sansTitre }
        let id = brouillon.id
        guard aPart else { quitter(); bibliotheque.fermerAtelier(id); return .fait }
        guard bibliotheque.ecritDans(brouillon.commun.bibliotheque) else { enregistrer(); return .interdit }
        let la = bibliotheque.protocole(id)
        if let la, !remplacer, Atelier.empreinte(la) != bibliotheque.atelier(id)?.empreinte { enregistrer(); return .change }
        ecriture?.cancel(); ecriture = nil
        if let la { bibliotheque.garderVersion(la) }
        brouillon.lignes = MD.purger(brouillon.texte, brouillon.lignes)
        bibliotheque.enregistrer(brouillon)
        bibliotheque.noterEcrit(.protocole, id)
        bibliotheque.fermerAtelier(id)
        poserPublie(bibliotheque.protocole(id) ?? brouillon)
        return .fait
    }
    /// « Repartir de la version enregistrée » : le travail en cours part, le protocole publié revient sous la main.
    public func repartirDuPublie() {
        guard aPart, let la = bibliotheque.protocole(brouillon.id) else { return }
        ecriture?.cancel(); ecriture = nil
        bibliotheque.fermerAtelier(la.id)
        poserPublie(la)
    }
    private func poserPublie(_ p: Protocole) { aPart = false; versionGardee = false; remplacer(p) }
}
