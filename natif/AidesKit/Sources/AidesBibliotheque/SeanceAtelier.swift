import Foundation
import AidesModele

// ÉCRIRE À CÔTÉ DE SON PDF (A2210) : où va le prochain passage, et la page d'où vient chaque ligne.

/// `atlCible` : une ligne du texte. `touchee` : l'auteur l'a choisie, elle peut donc être remplacée ou complétée.
public struct CibleAtelier: Equatable, Sendable {
    public var ligne: Int, texte: String, touchee: Bool
    public init(ligne: Int, texte: String, touchee: Bool) { self.ligne = ligne; self.texte = texte; self.touchee = touchee }
}
/// Une source à montrer au bout d'une ligne. `dansLeBloc` : son rang dans le bloc ; `puce` : celui de la puce qui la porte, toutes
/// profondeurs, dans l'ordre du texte.
public struct OrigineLigne: Equatable, Sendable, Identifiable {
    public var id: String, dansLeBloc: Int, puce: Int?, ligne: Int, texte: String, source: Provenance, reformulee: Bool
    /// « p. 3 » ou « p. 3 · reformulée ».
    public var mot: String { (source.page.map { "p.\u{00A0}\($0 + 1)" } ?? "PDF") + (reformulee ? "\u{00A0}· reformulée" : "") }
}

extension SeanceBlocs {
    /// La ligne du curseur si un bloc est ouvert ; sinon la dernière touchée ou posée ; sinon la fin du texte.
    public var cible: CibleAtelier {
        let L = MD.decoupe(texte)
        if let o = ouvert {
            if MD.sansTexte(o.src) {
                let n = MD.plages(o.avant.joined(separator: "\n")).last.map { $0.e - 1 } ?? -1
                return CibleAtelier(ligne: n, texte: n >= 0 ? MD.nue(o.avant[n]) : "", touchee: false)
            }
            let src = o.src as NSString
            let k = MD.decoupe(src.substring(to: min(bornes.b, src.length))).count - 1
            let n = min(MD.assembler(o.avant, o.src, o.apres).a + k, max(0, L.count - 1)), t = MD.nue(L[n])
            return CibleAtelier(ligne: n, texte: t, touchee: !t.isEmpty)
        }
        if let i = choisis.max(), case let R = MD.plages(texte), R.indices.contains(i) {
            return CibleAtelier(ligne: R[i].e - 1, texte: MD.nue(L[R[i].e - 1]), touchee: false)
        }
        if var c = cibleTenue {
            if L.indices.contains(c.ligne), MD.nue(L[c.ligne]) == c.texte { return c }
            if !c.texte.isEmpty, let i = L.firstIndex(where: { MD.nue($0) == c.texte }) { c.ligne = i; return c }
        }
        let n = L.lastIndex { !$0.allSatisfy(\.isWhitespace) } ?? -1
        return CibleAtelier(ligne: n, texte: n >= 0 ? MD.nue(L[n]) : "", touchee: false)
    }
    /// Le PDF prend l'écran : la ligne où l'on écrivait reste celle où va le prochain passage (`atlTouche`).
    public func tenirLaCible() { if ouvert != nil { cibleTenue = cible } }
    public func tenir(_ c: CibleAtelier) { cibleTenue = c; choisis = [] }
    /// La ligne choisie se remplace-t-elle (un tableau, un média non) ?
    public var cibleModifiable: Bool { let c = cible; return c.touchee && MD.changerLigne(texte, c.ligne, "x", completer: false) != nil }

    /// Pose le passage choisi dans le document. Rend la dernière ligne posée, ou ce qu'il faut dire.
    public func prendre(_ prise: EditeurProtocole.Prise, _ brut: String, _ source: Provenance) -> EditeurProtocole.ResultatPrise {
        poser { ed.prendre(prise, brut, source, a: $0) }
    }
    /// Un dessin du document, en image avec son trait.
    public func prendreImage(_ donnees: String, l: Int, h: Int, legende: String, _ source: Provenance) -> EditeurProtocole.ResultatPrise {
        poser { ed.prendreImage(donnees, l: l, h: h, legende: legende, source, a: $0) }
    }
    private func poser(_ geste: (Int) -> EditeurProtocole.ResultatPrise) -> EditeurProtocole.ResultatPrise {
        let c = cible
        fermer(); choisis = []; plusieurs = false
        let r = geste(c.ligne)
        if case .posee(let lignes, _) = r, let n = lignes.last {
            cibleTenue = CibleAtelier(ligne: n, texte: MD.nue(MD.decoupe(texte)[n]), touchee: false)
            montrerLigne(n)
        }
        return r
    }
    public func montrerLigne(_ n: Int) {
        guard let i = MD.plages(texte).firstIndex(where: { n >= $0.a && n < $0.e }), let r = rangees.first(where: { $0.i == i }) else { return }
        montrer = r.id; eclair = i
    }

    /// Les sources de chaque bloc fermé, par rang (`srcPeins`). Tant qu'on écrit dans un bloc, celles des autres ne bougent pas :
    /// rien n'est recompté à la frappe.
    public var originesParBloc: [Int: [OrigineLigne]] {
        guard let S = ed.brouillon.lignes, !S.isEmpty else { return [:] }
        let t = texte
        let cle = ouvert.map { "\($0.ecriture)|\($0.avant.count)|\($0.apres.count)|\(S.count)" } ?? "-" + t + "\u{1}" + S.map { "\($0.id)\($0.provenances.count)" }.joined()
        if let o = origines, o.cle == cle { return o.par }
        let loc = MD.retrouver(t, S), L = MD.decoupe(t), R = MD.plages(t)
        var par: [Int: [OrigineLigne]] = [:]
        for l in S {
            guard let n = loc[l.id], let i = R.firstIndex(where: { n >= $0.a && n < $0.e }) else { continue }
            let nue = MD.nue(L[n]), puce = puceA(n, R[i])
            for (j, s) in l.provenances.enumerated() where s.sorte == "pdf" {
                par[i, default: []].append(OrigineLigne(id: "\(l.id)-\(j)", dansLeBloc: n - R[i].a, puce: puce, ligne: n, texte: nue, source: s,
                                                        reformulee: !MD.estUnMedia(L[n]) && (s.citation.map { !MD.fidele(nue, $0) } ?? false)))
            }
        }
        for i in par.keys { par[i]!.sort { $0.ligne < $1.ligne } }
        origines = (cle, par)
        return par
    }
    private func puceA(_ n: Int, _ r: MD.Plage) -> Int? {
        guard r.genre.liste else { return nil }
        return MD.elementA(MD.source(texte, r), n - r.a).map { $0.rang - 1 }
    }
    /// Où va le prochain passage, pour le marquer dans la page : le bloc, et la puce si c'en est une. Rien quand un bloc est
    /// ouvert, son curseur le dit.
    public var placeDeLaCible: (bloc: Int, puce: Int?)? {
        guard ouvert == nil, case let c = cible, c.ligne >= 0, case let R = MD.plages(texte),
              let i = R.firstIndex(where: { c.ligne >= $0.a && c.ligne < $0.e }) else { return nil }
        return (i, puceA(c.ligne, R[i]))
    }

    /// Les passages de ce document qui sont dans le protocole, et leur ligne : les crochets de la marge (`srcCrochets`).
    public func passagesPris(_ document: String) -> [OrigineLigne] {
        var vus = Set<[Double]>()
        return originesParBloc.sorted { $0.key < $1.key }.flatMap(\.value).filter {
            guard $0.source.document == document, $0.source.page != nil, let g = $0.source.places else { return false }
            return vus.insert([Double($0.source.page!)] + g.prefix(8)).inserted
        }
    }
}
