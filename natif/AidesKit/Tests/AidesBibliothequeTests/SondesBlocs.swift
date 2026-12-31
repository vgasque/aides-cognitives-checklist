import Foundation
import Testing
import AidesModele
@testable import AidesBibliotheque

/// L'ÉCRITURE PAR BLOCS jouée au hasard : touches, types, habillage, dépôts, ↶ ↷. Aucun mot écrit ne disparaît, ↶ rend l'état d'avant.
@Suite("Blocs au hasard") @MainActor struct SondesBlocs {
    struct G: RandomNumberGenerator { var e: UInt64
        mutating func next() -> UInt64 { e &+= 0x9E37_79B9_7F4A_7C15; var z = e
            z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9; z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB; return z ^ (z >> 31) } }
    static let mots = try! NSRegularExpression(pattern: "m[0-9]+z")
    static func jetons(_ t: String) -> [String: Int] {
        var r: [String: Int] = [:]
        for m in mots.matches(in: t, range: NSRange(location: 0, length: t.utf16.count)) { r[(t as NSString).substring(with: m.range), default: 0] += 1 }
        return r
    }
    static let depart = "# m1z\n\nm2z texte **m3z**\n\n- m4z\n- m5z\n    - m6z\n\n> [!warn] m7z\n> m8z\n\n>m20z\n> > m21z\n\n> [!info] m22z\n\n| m9z | m10z |\n| --- | --- |\n| m11z | m12z |\n\n1. m13z\n2. m14z\n\n![m15z](img:a1){width=50%}\n\n---\n\n```\nm16z\n```\n\n- [ ] m17z\n\nm18z\nm19z"

    /// A2083 : un encadré importé sur une ligne, touché, puis « À la ligne » à la fin : l'app se fermait.
    @Test func aLaLigneDansUnEncadreDUneLigne() {
        let d = FileManager.default.temporaryDirectory.appending(path: "bl-" + UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: d) }
        var p = Protocole.vierge(id: "p1", maintenant: 1); p.commun.titre = "T"; p.texte = "Un\n\n> [!warn] Ne pas dépasser 3 mg"
        let ed = EditeurProtocole(p, neuf: true, bibliotheque: Bibliotheque(dossier: d)), s = SeanceBlocs(ed)
        s.toucher(1)
        #expect(s.texte == p.texte, "ouvrir n'écrit rien")
        #expect(s.touche(.aLaLigne))
        #expect(s.texte == "Un\n\n> [!warn]\n> Ne pas dépasser 3 mg\n>" || s.texte == "Un\n\n> [!warn]\n> Ne pas dépasser 3 mg\n> ", "\(s.texte.debugDescription)")
        ed.abandonner()
    }

    @Test(arguments: 0..<150) func rienNeSePerd(_ g: Int) {
        var h = G(e: UInt64(g) &* 7919 &+ 3), n = 100
        func r(_ m: Int) -> Int { Int.random(in: 0..<max(1, m), using: &h) }
        let d = FileManager.default.temporaryDirectory.appending(path: "bl-" + UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: d) }
        var p = Protocole.vierge(id: "p1", maintenant: 1); p.commun.titre = "T"; p.texte = Self.depart
        let ed = EditeurProtocole(p, neuf: true, bibliotheque: Bibliotheque(dossier: d)), s = SeanceBlocs(ed)
        var journal: [String] = []
        for _ in 0..<40 {
            let avant = s.texte, J = Self.jetons(avant), nb = MD.plages(avant).count, op = r(24)
            var attendu = J, compare = true
            journal.append("\(op)")
            if let o = s.ouvert, [5, 6, 7, 17].contains(op) { let k = r(2) == 0 ? 0 : o.champ.utf16.count; s.choisir(k, k) }
            switch op {
            case 0, 1: s.toucher(r(nb))
            case 2, 3, 4: if let o = s.ouvert {   // une frappe au curseur
                n += 1; let mot = " m\(n)z ", c = o.champ as NSString, k = min(s.selA, c.length)
                // Au milieu d'un mot, le mot se coupe : on se place à la fin ou au début.
                let q = r(3) == 0 ? 0 : (k == c.length ? k : c.length)
                s.frappe(c.replacingCharacters(in: NSRange(location: q, length: 0), with: mot), de: q + mot.utf16.count, a: q + mot.utf16.count); attendu["m\(n)z", default: 0] += 1 }
            case 5, 6: if s.ouvert != nil { _ = s.touche(.entree) }
            case 7: if s.ouvert != nil { _ = s.touche(.aLaLigne) }
            case 8: if s.ouvert != nil { s.choisir(0, 0); _ = s.touche(.effacer) }
            case 9: if s.ouvert != nil { _ = s.touche([.tab, .tabArriere][r(2)]) }
            case 10: if s.ouvert != nil { _ = s.touche([.haut, .bas, .echap][r(3)]) }
            case 11: if s.ouvert != nil { _ = s.touche([.monterLigne, .descendreLigne][r(2)]) }
            case 12: s.changer([.p, .h1, .h2, .h3, .ul, .ol, .q, .code][r(8)], tache: r(4) == 0)
            case 13: s.habiller(["", "info", "warn", "crit"][r(4)])
            case 14: s.niveau(sortir: r(2) == 0)
            case 15: s.ajouter([.p, .h2, .ul, .ol, .hr, .q][r(6)])
            case 16: s.ajouterMedia("![](img:b\(n))", dansLaPuce: r(2) == 0)
            case 17: s.entourer(["**", "*", "==", "~~"][r(4)])
            case 18: s.fermer(); if !MD.plages(s.texte).isEmpty { s.choisis = [r(MD.plages(s.texte).count)]
                let K = Self.jetons(MD.source(s.texte, MD.plages(s.texte)[s.choisis.first!])); s.dupliquer(); for (k, v) in K { attendu[k, default: 0] += v } }
            case 19, 20: s.termine(); let m = MD.plages(s.texte).count
                if m > 0 { s.deposer(r(3) == 0 ? .puce(bloc: r(m), k: r(4)) : .blocs(Array(Set([r(m), r(m)])).sorted()),
                    [.entre(r(m + 1)), .puce(bloc: r(m), k: r(4), apres: r(2) == 0), .dansPuce(bloc: r(m), k: r(3)), .dansCase(bloc: r(m), r: r(3), c: r(2))][r(4)]) }
            case 21: s.annuler(); compare = false
            case 22: s.refaire(); compare = false
            default: s.termine()
            }
            let apres = s.texte
            if compare, Self.jetons(apres) != attendu {
                let P = attendu.filter { Self.jetons(apres)[$0.key, default: 0] < $0.value }.map(\.key), D = Self.jetons(apres).filter { attendu[$0.key, default: 0] < $0.value }.map(\.key)
                Issue.record("graine \(g), geste \(op) (\(journal.suffix(5))) perdu \(P) doublé \(D)\n--- avant\n\(avant)\n--- après\n\(apres)"); break
            }
            if let o = s.ouvert {
                let L = o.champ.utf16.count
                if s.selDe < 0 || s.selA > L || s.selDe > L { Issue.record("graine \(g) curseur hors du champ \(s.selDe) \(s.selA) / \(L), geste \(op)"); break }
                if Self.jetons(MD.assembler(o.avant, o.src, o.apres).texte) != Self.jetons(apres) { Issue.record("graine \(g) : le bloc ouvert ne dit plus le texte, (\(journal.suffix(6)))\n\(MD.assembler(o.avant, o.src, o.apres).texte.debugDescription)\n\(apres.debugDescription)"); break }
            }
            if compare, apres != avant, r(3) == 0 {
                let t = s.texte; ed.annuler(); let u = s.texte; ed.refaire()
                if s.texte != t { Issue.record("graine \(g) ↶ ↷ ne revient pas, geste \(op), \(u.count)"); break }
            }
        }
        ed.abandonner()
    }
}
