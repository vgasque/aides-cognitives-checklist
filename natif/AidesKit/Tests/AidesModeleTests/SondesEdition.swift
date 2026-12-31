import Foundation
import Testing
@testable import AidesModele

/// L'ÉDITEUR joué au hasard, puis relu comme au lancement suivant : ce qui est écrit doit revenir entier.
@Suite("Éditeur au hasard") struct SondesEdition {
    static func relire(_ a: Aide) -> Aide { Migration.aide(LecteurJSON.lire(a.json.ecrire()) ?? .null) }

    /// Les défauts d'une aide en cours d'édition (vide : aucun).
    static func defauts(_ a: Aide) -> [String] {
        var d: [String] = []
        let ids = a.items.map(\.id), S = Set(ids)
        if S.count != ids.count { d.append("pool en double") }
        var vus = Set<String>()
        for b in a.blocs { for i in b.items ?? [] {
            if !S.contains(i) { d.append("étape citée absente") }
            if !vus.insert(i).inserted { d.append("étape dans deux blocs") }
        } }
        let B = Set(a.blocs.map(\.id))
        if B.count != a.blocs.count { d.append("bloc en double") }
        if a.blocs.isEmpty { d.append("plus de bloc") }
        if a.depart.map({ !B.contains($0) }) ?? true { d.append("départ absent") }
        for b in a.blocs {
            if let s = b.suivant, !B.contains(s) { d.append("suite absente") }
            for o in b.options ?? [] { if let c = o.cible, !B.contains(c) { d.append("réponse vers un bloc absent") } }
        }
        for e in a.excursions where !e.cible.isEmpty && !B.contains(e.cible) { d.append("complication vers un bloc absent") }
        for i in a.items {
            if let r = i.repereLie, !S.contains(r) { d.append("repère lié absent") }
            if let r = i.revue, !B.contains(r) { d.append("revue absente") }
        }
        for m in a.minuteurs {
            if let v = m.arretVers, !B.contains(v) { d.append("arrêt vers un bloc absent") }
            if let v = m.repriseVers, !B.contains(v) { d.append("reprise vers un bloc absent") }
        }
        return d
    }

    @Test(arguments: 0..<400) func suitesDeGestes(_ g: Int) throws {
        var h = Graine(e: UInt64(g)), a = Aide.vierge(id: "f-h", maintenant: 1), n = 0
        a.commun.titre = "T"
        func r(_ m: Int) -> Int { Int.random(in: 0..<max(1, m), using: &h) }
        func mot() -> String { n += 1; return ["", "⚠ ", "△ ", "! ", "é 😀 "][r(5)] + "j\(n)" + ["", " :: r\(n)", "  "][r(3)] }
        var journal: [String] = []
        for _ in 0..<60 {
            let b = a.blocs[r(a.blocs.count)].id, nb = a.bloc(b)?.items?.count ?? 0, l = Liste.allCases[r(5)], nl = a.items(de: l).count
            let op = r(34); journal.append("\(op)")
            switch op {
            case 0: a.ajouterEtape(b, r(nb + 1), mot())
            case 1: a.retirerEtape(b, r(nb + 1))
            case 2: a.deplacerEtape(de: b, r(nb + 1), vers: a.blocs[r(a.blocs.count)].id, r(6))
            case 3: _ = a.couperEtape(b, r(nb + 1), au: r(9))
            case 4: _ = a.recollerEtape(b, r(nb + 1))
            case 5: _ = a.collerEtapes(b, r(nb + 1), Aide.lignesCollees("- \(mot())\n2) \(mot())\n\n• \(mot())"))
            case 6: if a.bloc(b)?.nature != .decision { a.ecrireEtape(b, r(nb + 1), mot()) }
            case 7: a.ajouterBloc([.faire, .decision, .revue][r(3)], titre: mot(), apres: r(2) == 0 ? b : nil)
            case 8: a.supprimerBloc(b)
            case 9: a.deplacerBloc(b, vers: r(a.blocs.count + 1))
            case 10: _ = a.ajouterJalon(b)
            case 11: let v = a.blocs[r(a.blocs.count)].id; a.modifierBloc(b) { x in if x.nature == .faire { x.suivant = v } }
            case 12: let v = a.blocs[r(a.blocs.count)].id; a.modifierBloc(b) { x in if var o = x.options { o.append(Option(libelle: mot(), cible: v)); x.options = o } }
            case 13: a.ajouterMinuteur(r(2) == 0 ? .cycle : .chronometre, secondes: r(400), libelle: mot())
            case 14: a.ajouterCompteur(mot())
            case 15: if a.excursions.count < 8 { let v = a.ajouterBlocDetache(titre: mot()); a.ajouterComplication(mot(), cible: v) }
            case 16: if !a.minuteurs.isEmpty { _ = a.supprimerMinuteur(a.minuteurs[r(a.minuteurs.count)].id) }
            case 17: if !a.compteurs.isEmpty { _ = a.supprimerCompteur(a.compteurs[r(a.compteurs.count)].id) }
            case 18: _ = a.supprimerComplication(r(a.excursions.count + 1))
            case 19, 20: a.ajouter(l, mot())
            case 21: a.retirer(l, r(nl + 1))
            case 22: a.deplacer(l, de: r(nl + 1), vers: r(nl + 1))
            case 23: _ = a.inserer(l, apres: r(nl + 1), [mot(), mot()])
            case 24: a.reordonner(l, a.items(de: l).shuffled(using: &h))
            case 25: a.ajouterGroupe([.tous, .unSeul, .auMoins(3)][r(3)], titre: mot())
            case 26: let L = a.items(de: .criteres); if !L.isEmpty { a.reordonner(.criteres, Aide.degrouper(L, r(L.count))) }
            case 27: let L = a.items(de: .criteres); if !L.isEmpty {
                let i = r(L.count); a.reordonner(.criteres, Aide.deplacerEtendue(L, de: i, n: Aide.etendue(L, i), vers: r(L.count + 1))) }
            case 28: let L = a.items(de: .criteres).filter { $0.groupe == nil }; if !L.isEmpty {
                a.reordonner(.criteres, Aide.versGroupe(a.items(de: .criteres), [L[r(L.count)]], a.items(de: .criteres).first { $0.groupe != nil })) }
            case 29: if let i = a.bloc(b)?.items?.randomElement(using: &h) { let R = a.items(de: .reperes); a.modifierItem(i) { $0.repereLie = R.randomElement(using: &h)?.id } }
            case 30: if let i = a.bloc(b)?.items?.randomElement(using: &h) { let R = a.blocs.filter { $0.nature == .revue }; a.modifierItem(i) { $0.revue = R.randomElement(using: &h)?.id } }
            case 31: if let i = a.bloc(b)?.items?.randomElement(using: &h) { let m = a.minuteurs.randomElement(using: &h)?.id, c = a.compteurs.randomElement(using: &h)?.id
                a.modifierItem(i) { $0.lance = m; $0.compte = m == nil ? c : nil; $0.aPartirDe = c.map { Seuil(compteur: $0, n: 2) } } }
            case 32: if !a.minuteurs.isEmpty { let k = r(a.minuteurs.count); if a.minuteurs[k].nature == .cycle { a.minuteurs[k].boucle = true; a.minuteurs[k].arret = "RACS"; a.minuteurs[k].arretVers = b; a.minuteurs[k].reprise = "R"; a.minuteurs[k].repriseVers = b } }
            default: let c = a.compteurs.randomElement(using: &h)?.id, e = a.excursions.randomElement(using: &h)?.cible ?? ""
                a.modifierBloc(b) { x in if !x.jalons.isEmpty { x.jalons[0].texte = mot(); if let c { x.jalons[0].mesure = .compte; x.jalons[0].compteur = c }; x.jalons[0].renvoi = e } }
            }
        }
        let p = try a.publiable(maintenant: 1), q = Self.relire(p)
        let j = journal.joined(separator: " ")
        #expect(Self.defauts(p) == [], "graine \(g) : \(j)")
        // Relire ne change plus rien : ce que montre l'éditeur est ce qui reviendra au prochain lancement.
        if q != p { let A = p.aplatie(), B = q.aplatie()
            Issue.record("graine \(g) relu autrement : perdu \(A.filter { !B.contains($0) }.prefix(4)) gagné \(B.filter { !A.contains($0) }.prefix(4)) defauts brouillon \(Self.defauts(a)) \(Self.ecart(p, q))") }
    }
    /// A2083 : l'éditeur acceptait 2 000 caractères par étape, la relecture en garde 500. Tout champ, rempli au plus long,
    /// revient tel qu'il a été enregistré, emoji compris.
    @Test func ceQuiEstEnregistreRevientEntier() throws {
        for motif in ["abcdefghi", "é😀"] {
            let L = String(repeating: motif, count: 700)
            var a = Aide.vierge(id: "f-l", maintenant: 1)
            a.commun.titre = L; a.commun.discriminant = L; a.commun.code = L; a.commun.sources = [L]; a.local = L
            let b = a.blocs[0].id, d = a.ajouterBloc(.decision, titre: L)
            for i in a.items.indices { a.items[i].faire = L; a.items[i].attendu = L; a.items[i].note = L }
            for l in Liste.allCases { a.ajouter(l, L) }
            let c = a.ajouterCompteur(L), m = a.ajouterMinuteur(libelle: L)
            a.minuteurs[0].aEcheance = L; a.minuteurs[0].court = L; a.minuteurs[0].boucle = true; a.minuteurs[0].arret = L; a.minuteurs[0].reprise = L
            a.compteurs[0].court = L; a.items[0].compte = c; a.blocs[0].minuteur = m
            a.ajouterComplication(L, cible: a.blocs[0].id)
            _ = a.ajouterJalon(b); a.blocs[0].jalons[0].texte = L
            a.modifierBloc(b) { $0.libelleSuivant = L }
            a.modifierBloc(d) { $0.question = L; $0.options = [Option(libelle: L, cible: b)] }
            let p = try a.publiable(maintenant: 1), q = Self.relire(p)
            #expect(p == q, "\(Self.ecart(p, q))")
        }
    }
    static func ecart(_ p: Aide, _ q: Aide) -> String {
        var s = ""
        if p.items != q.items { s += "items " ; for (x, y) in zip(p.items, q.items) where x != y { s += "\(x) → \(y)"; break } ; s += "\(p.items.count)/\(q.items.count)" }
        if p.blocs != q.blocs { s += " blocs "; for (x, y) in zip(p.blocs, q.blocs) where x != y { s += "\(x) → \(y)"; break } }
        if p.minuteurs != q.minuteurs { s += " minuteurs" }
        if p.compteurs != q.compteurs { s += " compteurs" }
        if p.excursions != q.excursions { s += " excursions \(p.excursions.count)/\(q.excursions.count)" }
        if p.commun != q.commun { s += " commun" }
        return String(s.prefix(700))
    }
}
