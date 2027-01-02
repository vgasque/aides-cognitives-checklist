import Foundation
import AidesModele

/// Le dernier calcul, et les sujets de chaque protocole : tant que rien n'a changé, un dessin ne refait rien.
final class MemoVeille {
    struct Cle: Equatable { var v: EtatVeille, q: EquipeVeille, a: [Aide], p: [Protocole], b: [BibliothequePartagee], j: String }
    var cle: Cle?, calcul: CalculVeille?
    var sujets: [String: (titre: String, texte: String, s: [String])] = [:]
}

extension Bibliotheque {
    /// `etatTic` : un geste fait ici dépasse toujours ce qu'il remplace, même si l'horloge d'un autre appareil avance.
    nonisolated static func tic(_ p: Double) -> Double { max((Date.now.timeIntervalSince1970 * 1000).rounded(.down), p + 1) }

    private func elementVeille(_ e: Element) -> ElementVeille {
        guard case .protocole(let p) = e else { return ElementVeille(e, sujets: []) }
        if let m = memoVeille.sujets[p.id], m.texte == p.texte { return ElementVeille(e, sujets: m.s) }
        let s = Veille.sujets(p.texte)
        memoVeille.sujets[p.id] = (p.commun.titre, p.texte, s)
        return ElementVeille(e, sujets: s)
    }
    /// Ce que la veille suit (`veilleEls`) : les éléments validés ou à relire que l'on peut modifier.
    public var calculVeille: CalculVeille {
        let k = MemoVeille.Cle(v: veille, q: equipeVeille, a: aides, p: protocoles, b: envoi.partagees, j: Suivi.aujourdhui())
        if let c = memoVeille.calcul, memoVeille.cle == k { return c }
        let els = (aides.map(Element.aide) + protocoles.map(Element.protocole))
            .filter { $0.commun.supprimeLe == nil && $0.commun.statut != .brouillon && ecritDans($0.commun.bibliotheque) }.map(elementVeille)
        let c = CalculVeille(veille, els, equipe: envoi.partagees.isEmpty ? nil : equipeVeille)
        memoVeille.cle = k; memoVeille.calcul = c
        return c
    }
    /// Un élément quel qu'il soit, brouillon compris : la rangée « Veille » des éditeurs.
    public func elementDeVeille(_ id: String) -> ElementVeille? { element(id).map(elementVeille) }

    /// `veilleSave` : un changement de réglage date le bloc, et part.
    public func reglerVeille(_ f: (inout EtatVeille) -> Void) {
        var v = veille; f(&v)
        if v.bloc != veille.bloc { v.cu = Self.tic(v.cu); etatSali("veille") }
        guard v != veille else { return }
        veille = v; enregistrerVeille()
    }
    /// Ce que la recherche écrit ; le disque suit tous les dix éléments.
    func poserVeille(enregistre: Bool = false, _ f: (inout EtatVeille) -> Void) {
        f(&veille)
        if enregistre { enregistrerVeille() }
    }

    // MARK: - Les gestes sur une parution

    private func marquer(_ L: [CalculVeille.Ligne], _ s: EtatVeille.Issue) {
        guard !L.isEmpty else { return }
        let at = Self.maintenant.rounded(.down)
        var v = veille, q = equipeVeille
        for l in L {
            var m = v.marques[l.id] ?? .init()
            m.s = s; m.a = at; m.u = Self.tic(m.u); v.marques[l.id] = m
            guard !envoi.partagees.isEmpty else { continue }
            q.noter(Veille.uniques(l.els.compactMap(\.bibliotheque)).filter(ecritDans), l.id, s, at)
        }
        veille = v; etatSali("veille"); enregistrerVeille()
        if q != equipeVeille { equipeVeille = q; enregistrerEquipeVeille() }
    }
    public func marquerLue(_ L: [CalculVeille.Ligne]) { marquer(L, .lue) }
    public func ecarter(_ l: CalculVeille.Ligne) { marquer([l], .ecartee) }
    /// « Remettre » : ce que l'app écarte d'office redevient à lire parce qu'on l'a demandé (A856).
    public func remettre(_ l: CalculVeille.Ligne) { marquer([l], l.p.rang == .reste ? .remise : .rien) }
    public func mettreEnAvant(_ id: String) {
        var m = veille.marques[id] ?? .init()
        m.enAvant.toggle(); if m.a == 0 { m.a = Self.maintenant.rounded(.down) }
        m.u = Self.tic(m.u)
        veille.marques[id] = m; etatSali("veille"); enregistrerVeille()
    }
    /// `veilleConfront` : la parution devient une tâche du suivi de l'élément. L'identifiant est déterministe : deux appareils
    /// qui font le même geste écrivent la même tâche.
    public func confronter(_ l: CalculVeille.Ligne, _ e: ElementVeille) {
        let pm = l.id.hasPrefix("pm:"), cle = pm ? String(l.id.dropFirst(3)) : String(l.id.filter { $0.isASCII && ($0.isLetter || $0.isNumber) })
        let id = "vw" + cle + "x" + Apprendre.prefixe(e.id, 48)
        if !suivi.contains(where: { $0.id == id }) {
            var t = ElementSuivi(ent: e.id, type: .confronter, corps: Apprendre.prefixe(l.p.titre, 300))
            t.id = id; t.lib = equipe(de: e.id)
            let ref = pm ? "PMID " + cle : l.id.hasPrefix("fx:afmu:") ? "DOI 10.1684/afmu." + l.id.dropFirst(8) : ""
            t.refTexte = Apprendre.prefixe([l.p.revue, Apprendre.prefixe(l.p.date, 4), ref].filter { !$0.isEmpty }.joined(separator: " · "), 200)
            ajouterTache(t)
        }
        marquer([l], .confronter)
    }

    // MARK: - Les réglages

    /// Le choix fait sur un élément, daté : il se fusionne seul (A1053). `nil` = Automatique.
    public func reglerElement(_ id: String, _ r: EtatVeille.Reglage?) {
        reglerVeille { $0.reglages[id] = r; $0.reglagesLe[id] = Self.tic($0.reglagesLe[id] ?? 0) }
    }
    /// `veilleElsLot` : plusieurs éléments en Automatique ou en Pas de veille ; rend le nombre changé.
    @discardableResult
    public func reglerElements(_ ids: Set<String>, suivre: Bool) -> Int {
        let L = calculVeille.els.map(\.id).filter(ids.contains).filter { id in
            switch veille.reglages[id] { case .pasDeVeille: suivre; case .aLaMain: true; default: !suivre }
        }
        guard !L.isEmpty else { return 0 }
        reglerVeille { v in for id in L { v.reglages[id] = suivre ? nil : .pasDeVeille; v.reglagesLe[id] = Self.tic(v.reglagesLe[id] ?? 0) } }
        return L.count
    }
    /// `veilleAddOk` : une revue de PubMed, ou une société suivie par un lien. Faux : il manque un nom, une revue ou une adresse.
    public func suivreSociete(nom: String, revue: String, site: String) -> Bool {
        let n = Apprendre.prefixe(Apprendre.trim(nom), 40), ta = Veille.terme(revue), s = Apprendre.trim(site), url = Veille.adresse(s) ? Apprendre.prefixe(s, 200) : ""
        guard !n.isEmpty, !ta.isEmpty || !url.isEmpty, veille.ajoutees.count < 20 else { return false }
        let id = "x" + String(String(Int64(Self.maintenant), radix: 36).suffix(10))
        guard !veille.societes.contains(where: { $0.id == id }) else { return false }
        reglerVeille { $0.ajoutees.append(SocieteVeille(id: id, nom: n, ta: ta, url: url)); $0.suivies.append(id) }
        return true
    }

    // MARK: - La synchro

    public func veilleRecue(_ d: JSON) -> Bool {
        let m = EtatVeille.fusion(veille, d)
        if m.change { veille = m.v; enregistrerVeille() }
        if m.pousse { etatSali("veille") }
        return m.recherche
    }
    /// Une fois par appareil, tout l'état du compte est relu : ses termes se confrontent à ceux trouvés ici (A1523).
    public func veilleConfrontee() { if !veille.confronte { veille.confronte = true; enregistrerVeille() } }

    /// `_syncVlu` : ce qui n'est plus à moi part, et un changement de mes bibliothèques fait tout relire.
    public func preparerEquipeVeille(_ miennes: [String]) {
        var q = equipeVeille
        q.st = q.st.filter { miennes.contains($0.key) }
        q.aEnvoyer = q.aEnvoyer.filter { EquipeVeille.separer($0).map { miennes.contains($0.0) } ?? false }
        let sig = miennes.joined(separator: ",")
        if q.bibliotheques != sig { q.bibliotheques = sig; q.curseur = "" }
        if q != equipeVeille { equipeVeille = q; enregistrerEquipeVeille() }
    }
    /// Un geste en attente n'est jamais écrasé par ce qu'on tire.
    public func equipeVeilleRecue(_ L: [(lib: String, pub: String, s: EtatVeille.Issue, a: Double)], curseur: String) {
        var q = equipeVeille
        for r in L where !q.aEnvoyer.contains(r.lib + "|" + r.pub) { q.st[r.lib, default: [:]][r.pub] = .init(s: r.s, a: r.a) }
        q.curseur = curseur
        if q != equipeVeille { equipeVeille = q; enregistrerEquipeVeille() }
    }
    /// Parti, ou refusé (rôle perdu) : le geste reste à moi, on ne le renvoie pas.
    public func equipeVeilleEnvoyee(_ L: [(cle: String, s: EtatVeille.Issue)], refus: Bool) {
        var q = equipeVeille
        for x in L { if let (l, p) = EquipeVeille.separer(x.cle), refus || q.st[l]?[p]?.s == x.s { q.aEnvoyer.remove(x.cle) } }
        equipeVeille = q; enregistrerEquipeVeille()
    }
}
