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
    private var ouverture: Aide
    private var dernierEcrit: Aide
    private var versionGardee = false
    private var annulables: [Aide] = []
    private var refaisables: [Aide] = []
    private var derniereCle: String?
    private var derniereT = Date.distantPast
    private var attente: Task<Void, Never>?
    /// L'aide a été supprimée depuis l'éditeur : plus rien n'est écrit (une frappe en attente la ferait revenir).
    private var clos = false
    /// La dernière coupe de chaque champ : id du champ → (id de la ligne neuve, heure). Voir `ecrireLigne`.
    @ObservationIgnored private var coupes: [String: (neuf: String, t: Date)] = [:]
    /// Ce que la ligne neuve a valu pendant que l'ancien champ y versait sa frappe en retard : id → valeurs, dans l'ordre.
    @ObservationIgnored private var versees: [String: (vals: [String], t: Date)] = [:]
    /// Un champ neuf resté sur une valeur passée (`vue`) alors que la ligne a reçu plus (`base`) : id → (vue, base, heure).
    @ObservationIgnored private var decalages: [String: (vue: String, base: String, t: Date)] = [:]

    /// LA COUPE DIFFÉRÉE (essai iPad : « Poser une voie » devenu « Posvoie », troisième forme du même défaut). Changer de
    /// champ à Entrée pendant une frappe rapide perd des lettres que rien ne permet de deviner (elles n'arrivent dans
    /// aucun des deux champs, le temps que SwiftUI change le focus). Le champ garde donc son retour à la ligne le temps
    /// de la frappe : id → (texte brut, ce qu'il faut pour couper). La coupe et le focus se font d'un coup à la première
    /// pause (`pauseCoupe`), à la perte du focus, ou avant tout autre geste, l'enregistrement, ↶ ↷ et la sortie.
    /// Toute la frappe rapide reste dans un seul champ. `coupes`, `versees`, `decalages` restent le filet.
    private struct LigneEnAttente { let v: String; let cle: String; let max: Int; let creer: (inout Aide, [String]) -> String? }
    private var lignesEnAttente: [String: LigneEnAttente] = [:]
    public static let pauseCoupe: Duration = .milliseconds(300)

    /// Où poser le curseur dans la ligne neuve d'une coupe (en caractères depuis son début) : là où il était dans la
    /// dernière ligne du brut (essai iPhone : posé après la 1ʳᵉ lettre, la suite s'écrivait au milieu du mot).
    @ObservationIgnored private var curseurs: [String: Int] = [:]
    public func poserCurseur(_ id: String, _ position: Int) { curseurs[id] = position }
    public func prendreCurseur(_ id: String) -> Int? { curseurs.removeValue(forKey: id) }

    /// Couper le champ en attente, et retenir pour la ligne neuve la place du curseur (`curseur` : sa position dans le
    /// brut, en caractères ; `nil` = en fin de ligne).
    @discardableResult
    public func couperEnAttente(_ id: String, curseur: Int?, t: Date = .now) -> String? {
        let brut = texteDe(id)
        guard let n = couperEnAttente(id, t: t) else { return nil }
        let ligne = brouillon.item(n)?.faire ?? ""
        var pos = ligne.count
        if let c = curseur, c <= brut.count {
            let i = brut.index(brut.startIndex, offsetBy: c)
            if let nl = brut[..<i].lastIndex(where: \.isNewline) {
                pos = min(ligne.count, brut.distance(from: brut.index(after: nl), to: i))
            }
        }
        curseurs[n] = pos
        return n
    }

    /// Le texte d'un champ de ligne : le brut en attente de coupe, sinon celui de l'élément.
    public func texteDe(_ id: String) -> String { lignesEnAttente[id]?.v ?? brouillon.item(id)?.faire ?? "" }
    public var coupeEnAttente: Bool { !lignesEnAttente.isEmpty }

    /// Couper maintenant le champ en attente : rend l'id de la ligne neuve à focaliser.
    @discardableResult
    public func couperEnAttente(_ id: String, t: Date = .now) -> String? {
        guard let l = lignesEnAttente.removeValue(forKey: id) else { return nil }
        guard brouillon.item(id) != nil else { return nil }
        return ecrireLigne(id, l.v, cle: l.cle, t: t, max: l.max, creer: l.creer)
    }

    /// Couper tout ce qui attend (avant un autre geste, l'enregistrement, ↶ ↷), sauf le champ qu'on écrit (`sauf`).
    public func couperTout(sauf cle: String? = nil, t: Date = .now) {
        while let k = lignesEnAttente.first(where: { $0.value.cle != cle })?.key { couperEnAttente(k, t: t) }
    }

    public static let pauseFrappe: Duration = .milliseconds(420)
    public static let regroupement: TimeInterval = 1.5
    public static let anneauMax = 100

    public init(_ aide: Aide, bibliotheque: Bibliotheque) {
        self.bibliotheque = bibliotheque
        // Comme au rendu de l'éditeur de la PWA : une image de bloc absente de la galerie y entre, pour qu'on la
        // retrouve, la légende et la retire (A2005). Écrite avec le premier vrai geste, jamais seule.
        var a = aide
        a.reconcilierImages()
        brouillon = a
        ouverture = a
        dernierEcrit = a
        neuve = bibliotheque.aide(aide.id) == nil
        vu = aide.commun.modifieLe
        ecritIci = bibliotheque.aide(aide.id) ?? aide
    }
    /// La date de l'aide dans la bibliothèque, à l'ouverture puis après chaque écriture d'ici.
    @ObservationIgnored private var vu: Double = 0
    /// L'aide telle qu'elle y était alors : ce qui revient avec une autre date, mais le même texte, est la nôtre (A2152).
    @ObservationIgnored private var ecritIci: Aide

    /// Le brouillon n'est plus l'aide de l'ouverture (A2046) : ✕ demande avant de fermer.
    public var change: Bool { coupeEnAttente || brouillon != ouverture }
    public var peutAnnuler: Bool { !annulables.isEmpty }
    public var peutRefaire: Bool { !refaisables.isEmpty }

    /// Un geste sur le brouillon. `cle` regroupe la frappe d'un même champ en un seul point de reprise ; `nil` = un geste
    /// de structure (ajout, suppression, déplacement, réglage), qui fait son propre point et s'enregistre sans attendre.
    public func modifier(_ cle: String? = nil, t: Date = .now, _ geste: (inout Aide) -> Void) {
        if !lignesEnAttente.isEmpty { couperTout(sauf: cle, t: t) }
        var d = brouillon
        geste(&d)
        d.borner()   // jamais plus long que ce que la relecture garde (A2083)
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

    /// La frappe d'un champ de ligne (étape, critère, point d'une liste). Sans retour à la ligne : le texte du champ.
    /// Avec : le champ garde ce qui précède, la suite part dans une ligne neuve (`creer` l'insère et rend son id), un
    /// collage de plusieurs lignes en fait une par ligne. Rend l'id à focaliser.
    ///
    /// UN RETOUR NE COUPE QU'UNE FOIS. Un champ multiligne réécrit sa liaison plusieurs fois pour la même touche, et les
    /// premières lettres tapées avant que le focus ait changé arrivent encore dans l'ancien champ (« Poser… » + « P » +
    /// une ligne vide, constaté sur simulateur). Pendant `regroupement` après une coupe, le même champ qui revient avec un
    /// retour ne crée donc rien : ce qui suit le retour va dans la ligne neuve, si elle n'a pas déjà reçu plus.
    @discardableResult
    public func ecrireLigne(_ id: String, _ v: String, cle: String, t: Date = .now, max: Int = Aide.etapeMax, differer: Bool = false,
                            creer: @escaping (inout Aide, [String]) -> String?) -> String? {
        if differer {
            if v.contains(where: \.isNewline) {
                if !lignesEnAttente.isEmpty { couperTout(sauf: cle, t: t) }
                lignesEnAttente[id] = LigneEnAttente(v: String(v.prefix(max * 4)), cle: cle, max: max, creer: creer)
                etat = .aEnregistrer
                attente?.cancel(); attente = nil   // l'enregistrement d'avant couperait au milieu de la rafale
                return nil
            }
            lignesEnAttente[id] = nil   // le retour effacé avant la pause : rien à couper
        }
        guard v.contains(where: \.isNewline) else {
            let ecrit = String(recale(id, v, t: t).prefix(max))
            modifier(cle, t: t) { $0.modifierItem(id) { $0.faire = ecrit } }
            return nil
        }
        let parts = v.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline).map(String.init)
        if let c = coupes[id], t.timeIntervalSince(c.t) < Self.regroupement, let n = brouillon.item(c.neuf) {
            let suite = String(parts.dropFirst().joined(separator: " ").prefix(max))
            let deja = n.faire
            modifier("coupe:" + c.neuf, t: t) { a in
                a.modifierItem(id) { $0.faire = String(parts[0].prefix(max)) }
                if !suite.isEmpty && suite.count > deja.count && suite.hasPrefix(deja) { a.modifierItem(c.neuf) { $0.faire = suite } }
            }
            if let f = brouillon.item(c.neuf)?.faire, versees[c.neuf]?.vals.last != f {
                versees[c.neuf] = ((versees[c.neuf]?.vals ?? []) + [f], t)
            }
            coupes[id] = (c.neuf, t)
            return c.neuf
        }
        let reste = parts.count == 2 ? [parts[1]] : Aide.lignesCollees(parts.dropFirst().joined(separator: "\n"))
        var neuf: String?
        modifier(nil, t: t) { a in
            a.modifierItem(id) { $0.faire = String(parts[0].prefix(max)) }
            neuf = creer(&a, reste.isEmpty ? [""] : reste)
        }
        // Ce que la ligne neuve porte À SA NAISSANCE est aussi une valeur versée : la frappe rapide arrive groupée
        // (« …\nPos » d'un coup), le champ neuf s'affiche sur « Pos » et ne doit pas l'effacer (essai iPhone, « Posne voie »).
        if let neuf { coupes[id] = (neuf, t); let ne = brouillon.item(neuf)?.faire ?? ""; versees[neuf] = (ne.isEmpty ? [] : [ne], t) }
        return neuf
    }

    /// LA LIGNE NEUVE NE PERD PAS CE QUE L'ANCIEN CHAMP LUI A VERSÉ (essai iPhone, vidéo : « Poser une voie » tapé juste
    /// après Entrée devenait « Posie »). L'ancien champ, encore focalisé un instant, verse « Pos… er une vo » dans la ligne
    /// neuve ; le champ neuf, lui, est resté sur « Pos » et écrit « Pos » + « ie », qui effaçait le reste. Une frappe du
    /// champ neuf partie d'une valeur VERSÉE plus courte que la ligne s'ajoute donc à la ligne ; tant que le champ reste
    /// décalé, ses frappes suivantes aussi. Dès qu'il montre la ligne entière, il écrit normalement. PURE (hors l'état).
    private func recale(_ id: String, _ v: String, t: Date) -> String {
        let fenetre = Self.regroupement * 4
        if let d = decalages[id], t.timeIntervalSince(d.t) < fenetre {
            if v.hasPrefix(d.base) { decalages[id] = nil; return v }
            if v.hasPrefix(d.vue) { decalages[id]?.t = t; return d.base + v.dropFirst(d.vue.count) }
            decalages[id] = nil; return v
        }
        decalages[id] = nil
        // Un effacement (la frappe est un début de la ligne) ou une frappe tardive ne sont pas un décalage.
        guard let vs = versees[id], t.timeIntervalSince(vs.t) < Self.regroupement * 2,
              let ligne = brouillon.item(id)?.faire, !v.hasPrefix(ligne), !ligne.hasPrefix(v),
              let vue = vs.vals.filter({ $0.count < ligne.count && $0.count < v.count && ligne.hasPrefix($0) && v.hasPrefix($0) })
                .max(by: { $0.count < $1.count })
        else { return v }
        versees[id] = nil
        decalages[id] = (vue, ligne, t)
        return ligne + v.dropFirst(vue.count)
    }

    /// ↶ : le brouillon revient d'un geste ; ↷ le refait.
    public func annuler() {
        couperTout()
        guard let a = annulables.popLast() else { return }
        refaisables.append(brouillon)
        brouillon = a
        derniereCle = nil
        planifier(maintenant: true)
    }

    public func refaire() {
        couperTout()
        guard let r = refaisables.popLast() else { return }
        annulables.append(brouillon)
        brouillon = r
        derniereCle = nil
        planifier(maintenant: true)
    }

    /// Remplacer tout le brouillon (une version restaurée depuis l'éditeur, A707) : l'anneau repart de zéro.
    public func remplacer(_ aide: Aide) {
        lignesEnAttente.removeAll()
        attente?.cancel()
        brouillon = aide
        dernierEcrit = aide
        ecritIci = bibliotheque.aide(aide.id) ?? aide
        vu = ecritIci.commun.modifieLe
        ouverture = aide   // elle est déjà écrite : ✕ n'a plus rien à rendre d'avant elle
        annulables.removeAll(); refaisables.removeAll()
        derniereCle = nil
        etat = .aJour
    }

    /// `edCommit` : écrire maintenant ce qui a changé. Rend faux quand rien n'a pu entrer (sans titre).
    @discardableResult
    public func enregistrer() -> Bool {
        couperTout()
        attente?.cancel(); attente = nil
        guard !clos else { return true }
        guard brouillon != dernierEcrit else {
            if etat == .aEnregistrer { etat = .enregistre }
            return true
        }
        let d: Aide
        do { d = try brouillon.publiable() } catch {
            etat = .sansTitre
            // Sans titre, l'aide n'entre pas : elle est gardée en brouillon sur l'appareil (A2020, A1544).
            if neuve { bibliotheque.garderBrouillon(brouillon) }
            return false
        }
        if !neuve && !versionGardee { bibliotheque.garderVersion(ouverture); versionGardee = true }
        bibliotheque.garderCeQuiEstArrive(d.id, depuis: vu, ecrit: .aide(ecritIci))
        bibliotheque.enregistrer(d)
        if let a = bibliotheque.aide(d.id) { vu = a.commun.modifieLe; ecritIci = a }
        bibliotheque.noterEcrit(.aide, d.id)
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
        lignesEnAttente.removeAll()
        attente?.cancel(); attente = nil
        clos = true
        bibliotheque.oterBrouillon(brouillon.id)
    }

    /// ✕ sans garder (A2046, comme `EditeurProtocole.rendreOrigine`) : l'aide de l'ouverture revient, même si l'écriture
    /// automatique l'avait déjà remplacée ; une aide neuve déjà entrée dans la bibliothèque part à la corbeille.
    public func rendreOrigine() {
        let ecrit = bibliotheque.aide(brouillon.id) != nil && dernierEcrit != ouverture
        abandonner()
        guard ecrit else { return }
        // Une autre version est arrivée après la nôtre : elle est en place, il n'y a plus rien à rendre.
        if bibliotheque.arrivee(brouillon.id, depuis: vu, ecrit: .aide(ecritIci)) != nil { return }
        if neuve { bibliotheque.supprimer([brouillon.id]) } else { bibliotheque.enregistrer(ouverture) }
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
