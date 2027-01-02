import Foundation
import Testing
@testable import AidesBibliotheque
@testable import AidesModele

/// A2210 : écrire un protocole à côté de son PDF.
@MainActor @Suite("Écrire à côté de son PDF")
struct AtelierTests {
    private func dossier() -> URL { FileManager.default.temporaryDirectory.appendingPathComponent("atelier-" + UUID().uuidString) }
    private let source = Provenance(["k": "pdf", "d": "a_doc", "p": 2, "q": "Adrénaline en première intention", "n": "SFAR.pdf"])!

    private func ouvrir(_ texte: String, statut: Statut = .brouillon, _ u: URL) -> (Bibliotheque, EditeurProtocole, SeanceBlocs) {
        let b = Bibliotheque(dossier: u)
        var p = Protocole.vierge(); p.commun.titre = "Choc"; p.commun.statut = statut; p.texte = texte
        b.enregistrer(p)
        let e = EditeurProtocole(b.protocole(p.id)!, neuf: false, bibliotheque: b)
        return (b, e, SeanceBlocs(e))
    }

    @Test("Un dessin du document entre en image, citée à sa place avec sa source, et s'annule d'un coup")
    func dessinEnImage() throws {
        let (_, e, s) = ouvrir("# T\n\nUn.\n\nDeux.", dossier())
        s.tenir(CibleAtelier(ligne: 2, texte: "Un.", touchee: false))
        #expect(s.prendreImage("data:image/png;base64,iVBORw0KGgo=", l: 40, h: 20, legende: "SFAR [2024] (v2), page 3", source) == .posee(lignes: [4], sansSource: false))
        let im = try #require(e.brouillon.commun.images.first)
        #expect(e.brouillon.texte == "# T\n\nUn.\n\n![SFAR 2024 v2 , page 3](img:\(im.id))\n\nDeux.")
        let o = try #require(s.originesParBloc.values.joined().first)
        #expect(o.ligne == 4 && !o.reformulee)
        s.annuler()
        #expect(e.brouillon.texte == "# T\n\nUn.\n\nDeux." && e.brouillon.commun.images.isEmpty && e.brouillon.lignes == nil)
    }

    @Test("Un passage se pose sous la ligne du curseur, avec sa source, en un seul pas de ↶")
    func poser() throws {
        let (b, e, s) = ouvrir("## Traitement\n\n- Oxygène\n- Remplissage\n\nFin.", dossier())
        s.toucher(1)   // la liste
        let n = ("- Oxygène" as NSString).length
        s.choisir(n, n)
        #expect(s.cible == CibleAtelier(ligne: 2, texte: "Oxygène", touchee: true))
        #expect(s.cibleModifiable)
        #expect(s.prendre(.poser(.puce), "• Adrénaline en première\nintention", source) == .posee(lignes: [3], sansSource: false))
        #expect(e.brouillon.texte == "## Traitement\n\n- Oxygène\n- Adrénaline en première intention\n- Remplissage\n\nFin.")
        let o = try #require(s.originesParBloc[1]?.first)
        #expect(o.mot == "p.\u{00A0}3" && o.dansLeBloc == 1 && o.puce == 1 && !o.reformulee)
        #expect(s.placeDeLaCible?.bloc == 1 && s.placeDeLaCible?.puce == 1)
        // Le passage suivant va sous celui-là, qui n'a pas été choisi par l'auteur.
        #expect(s.cible == CibleAtelier(ligne: 3, texte: "Adrénaline en première intention", touchee: false))
        s.annuler()
        #expect(e.brouillon.texte.contains("Adrénaline") == false && e.brouillon.lignes == nil)
        s.refaire()
        e.quitter()
        #expect(b.protocole(e.brouillon.id)?.lignes?.first?.texte == "Adrénaline en première intention")
    }

    @Test("Un bloc neuf vide : le passage prend sa place, rien ne reste")
    func blocVide() {
        let (_, e, s) = ouvrir("Un.\n\nDeux.", dossier())
        s.neuf(apres: 0); s.changer(.ul)
        #expect(s.cible == CibleAtelier(ligne: 0, texte: "Un.", touchee: false))
        _ = s.prendre(.poser(.texte), "Passage", source)
        #expect(e.brouillon.texte == "Un.\n\nPassage\n\nDeux.")
    }

    @Test("La source suit la ligne qu'on écrit ; récrite, elle est dite reformulée ; effacée, elle part en quittant")
    func suivre() throws {
        let (b, e, s) = ouvrir("Début.\n\nFin.", dossier())
        _ = s.prendre(.poser(.texte), "Adrénaline en première intention", source)   // à la fin
        #expect(e.brouillon.texte == "Début.\n\nFin.\n\nAdrénaline en première intention")
        s.toucher(2)
        // Tout effacé puis récrit, avec une pause entre les deux.
        s.frappe("", de: 0, a: 0); e.enregistrer()
        s.frappe("Adrénaline IM d’abord", de: 21, a: 21)
        s.termine()
        #expect(s.originesParBloc[2]?.first?.mot == "p.\u{00A0}3\u{00A0}· reformulée")
        s.choisis = [2]; s.supprimer()
        #expect(s.originesParBloc.isEmpty && e.brouillon.lignes?.count == 1)   // ↶ la retrouve
        e.quitter()
        let l = try #require(b.protocole(e.brouillon.id)).lignes
        #expect(l != nil && l!.isEmpty)   // « retirées exprès »
    }

    @Test("Compléter ajoute la source, remplacer la remplace ; un tableau ne se remplace pas")
    func changer() {
        let (_, e, s) = ouvrir("- Oxygène\n\n| a | b |\n|---|---|\n| c | d |", dossier())
        s.toucher(0)
        _ = s.prendre(.remplacer, "O2 15 L/min", source)
        s.toucher(0)
        _ = s.prendre(.completer, "au masque", source)
        #expect(e.brouillon.texte.hasPrefix("- O2 15 L/min\u{00A0}; au masque\n"))
        #expect(e.brouillon.lignes?.first?.provenances.count == 2)
        s.tenir(CibleAtelier(ligne: 4, texte: MD.nue("| c | d |"), touchee: true))
        #expect(!s.cibleModifiable)
    }

    @Test("Un protocole publié se travaille à part, se reprend, puis « Terminer » le remplace")
    func aPart() throws {
        let u = dossier()
        let (b, e, s) = ouvrir("Un.", statut: .validee, u)
        let id = e.brouillon.id
        e.modifier { $0.texte = "Un, corrigé." }; e.enregistrer()
        #expect(b.protocole(id)?.texte == "Un, corrigé.")
        e.commencerAtelier(document: "a_doc", page: 2)
        #expect(e.aPart && b.protocole(id)?.texte == "Un.")   // plus rien de publié avant la fin
        _ = s.prendre(.poser(.texte), "Passage", source)
        e.quitter()
        #expect(b.protocole(id)?.texte == "Un.")

        // L'app relancée : le travail est là.
        let b2 = Bibliotheque(dossier: u)
        #expect(b2.misesAJour.map(\.protocole.id) == [id])   // et « En cours » la montre
        #expect(b2.atelier(id)?.page == 2)
        let e2 = EditeurProtocole(b2.protocole(id)!, neuf: false, bibliotheque: b2)
        #expect(e2.aPart && e2.brouillon.texte == "Un, corrigé.\n\nPassage" && e2.brouillon.lignes?.count == 1)
        let avant = b2.versions(de: id).count
        #expect(e2.terminer() == .fait)
        #expect(b2.protocole(id)?.texte == "Un, corrigé.\n\nPassage" && b2.protocole(id)?.commun.statut == .validee)
        #expect(b2.misesAJour.isEmpty)
        #expect(b2.atelier(id) == nil && !e2.aPart && b2.versions(de: id).count == avant + 1)
    }

    @Test("Changé entre-temps, « Terminer » demande ; sans titre, il refuse ; on peut repartir du publié")
    func terminer() {
        let (b, e, _) = ouvrir("Un.", statut: .validee, dossier())
        let id = e.brouillon.id
        e.commencerAtelier(document: "a_doc", page: 0)
        e.modifier { $0.texte = "Le mien." }
        var autre = b.protocole(id)!; autre.texte = "Le leur."; b.enregistrer(autre)
        #expect(e.terminer() == .change && b.protocole(id)?.texte == "Le leur.")
        e.modifier { $0.commun.titre = " " }
        #expect(e.terminer(remplacer: true) == .sansTitre)
        e.modifier { $0.commun.titre = "Choc" }
        #expect(e.terminer(remplacer: true) == .fait && b.protocole(id)?.texte == "Le mien.")
        #expect(b.versions(de: id).contains { Migration.protocole($0.donnees).texte == "Le leur." })
        e.commencerAtelier(document: "a_doc", page: 0)
        e.modifier { $0.texte = "Raté." }; e.enregistrer()
        e.repartirDuPublie()
        #expect(e.brouillon.texte == "Le mien." && !e.aPart && b.atelier(id) == nil)
    }

    @Test("Un brouillon n'est pas travaillé à part : il s'enregistre comme d'habitude")
    func brouillon() {
        let (b, e, _) = ouvrir("Un.", dossier())
        e.commencerAtelier(document: "a_doc", page: 1)
        e.modifier { $0.texte = "Deux." }; e.quitter()
        #expect(!e.aPart && b.protocole(e.brouillon.id)?.texte == "Deux." && b.atelier(e.brouillon.id)?.document == "a_doc")
        #expect(e.terminer() == .fait && b.atelier(e.brouillon.id) == nil)
    }

    @Test("Un fichier forgé est assaini, un travail à part n'est jamais retiré")
    func lecture() {
        let m = Atelier.lire(["p_a": ["p": -3, "ln": 1.5, "on": 1, "d": "__proto__"], "__proto__": [:], "p_b": 4])
        #expect(m.count == 1 && m["p_a"]?.page == 0 && m["p_a"]?.ligne == -1 && m["p_a"]?.document == "" && m["p_a"]?.ouvert == false)
        var g: [String: Atelier] = [:]
        for i in 0..<70 { var a = Atelier(); a.le = Double(i); if i < 5 { a.travail = [:] }; g["p_\(i)"] = a }
        Atelier.borner(&g)
        #expect(g.count == 55 && g["p_0"] != nil && g["p_69"] != nil && g["p_10"] == nil)
    }

    @Test("La frappe reste vive avec 600 lignes sourcées")
    func vitesse() {
        let t = (0..<1500).map { "- Ligne numéro \($0) du protocole, avec **quelques** mots" }.joined(separator: "\n")
        let (_, e, s) = ouvrir("Tête.\n\n" + t, dossier())
        e.modifier { p in p.lignes = (0..<600).map { LigneSourcee(id: "l_\($0)", texte: MD.nue("- Ligne numéro \($0 * 2) du protocole, avec **quelques** mots"), section: nil, provenances: [source]) } }
        s.toucher(0)
        let c = ContinuousClock()
        let frappe = c.measure { for i in 0..<20 { s.frappe("Tête." + String(repeating: "x", count: i + 1), de: 1, a: 1); _ = s.originesParBloc; _ = s.rangees } }
        let pause = c.measure { e.suivreLesSources() }
        print("20 lettres :", frappe, "· à la pause :", pause)
    }
}
