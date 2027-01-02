import Foundation
import AidesModele

/// Ce qu'une lecture de parution envoie, et sur quoi elle se vérifie (`iaLireD`).
public struct LectureDemandee: Sendable, Equatable {
    public var nom: String, texte: String
    /// nil : une parution de la HAS ou de la revue de la SFMU, qui ne se lit que sur l'article joint.
    public var pmid: String?
    public var titre: String, ref: String, parution: String

    public init(_ l: CalculVeille.Ligne, _ e: Element) {
        nom = Apprendre.nomDe(e); texte = Apprendre.texte(e); titre = l.p.titre
        pmid = l.id.hasPrefix("pm:") ? String(l.id.dropFirst(3)) : nil
        let d = l.p.date.isEmpty ? "" : Veille.moisAnnee(l.p.date)
        ref = [l.p.revue, d, pmid.map { "PMID " + $0 } ?? ""].filter { !$0.isEmpty }.joined(separator: " · ")
        parution = [l.p.titre, [l.p.revue, d].filter { !$0.isEmpty }.joined(separator: " · "),
                    pmid.map { "PubMed : " + $0 + " — https://pubmed.ncbi.nlm.nih.gov/" + $0 + "/" } ?? Veille.lien(l.id, l.p)].filter { !$0.isEmpty }.joined(separator: "\n")
    }
    public func prompt(_ consigne: String, article: Bool) -> String { IA.demandeLire(parution: parution, texte: texte, article: article, consigne: consigne) }
}

extension Bibliotheque {
    /// Une lecture aboutie, d'office ou `demandee` : la parution garde sa place dans « À lire », la lecture s'ajoute dessous. La
    /// marque et la lecture suivent le compte (A2206, A2207) : aucun appareil ne la refait d'office, et la rouvrir ne la repaie pas.
    public func lectureRecue(_ l: CalculVeille.Ligne, _ e: Element, _ D: LectureDemandee, _ r: IA.Lecture?, demandee: Bool = false) {
        let v = IA.verdict(r), at = Self.tic(veille.lectures[l.id]?.a ?? 0)
        if !demandee { reglerIA { let j = Suivi.aujourdhui(); if $0.officeJour != j { $0.officeJour = j; $0.officeFaites = 0 }; $0.officeFaites += 1 } }
        poserVeille(enregistre: true) {
            var m = $0.marques[l.id] ?? .init()
            m.u = Self.tic(m.u); m.ia = ["e": .string(e.id), "v": .string(v.rawValue), "at": .number(at)]
            $0.marques[l.id] = m
            if let r, v != .vide {
                $0.lectures[l.id] = IA.Gardee(el: e.id, a: at, titre: Apprendre.prefixe(l.p.titre, 220), ref: Apprendre.prefixe(D.ref, 200), lecture: r, demandee: demandee)
                $0.bornerLectures()
            }
        }
        etatSali("veille"); etatSali("lec")
    }
    /// `iaGarde` (A862) : « À confronter » garde la lecture en note du suivi.
    public func confronter(_ l: CalculVeille.Ligne, _ e: ElementVeille, lecture r: IA.Lecture, _ D: LectureDemandee) {
        confronter(l, e)
        guard !r.points.isEmpty || !r.absents.isEmpty else { return }
        var n = ElementSuivi(ent: e.id, corps: IA.note(r, titre: D.titre, ref: D.ref))
        n.k = .note; n.lib = equipe(de: e.id)
        ajouterTache(n)
    }
}
