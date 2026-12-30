import Foundation
import Testing
import AidesModele
@testable import AidesBibliotheque

/// « Rouvrir » une session terminée (`resumeSession`, audit U7).
@MainActor
@Suite struct RouvrirTests {
    @Test func uneSessionTermineeSeRouvreUneSeuleFois() throws {
        var a = Aide.vierge()
        a.commun.titre = "ACR"
        let b = Bibliotheque.essai(a, categories: [])
        defer { b.effacerEssai() }
        let s = b.demarrer(a)
        b.terminer(a)
        #expect(b.session(pour: a) == nil)
        #expect(b.historique.first?.id == s.id)
        #expect(b.peutRouvrir(b.historique[0]))
        #expect(b.rouvrir(s.id))
        #expect(b.session(pour: a)?.id == s.id)
        #expect(b.session(pour: a)?.estVive == true)
        #expect(b.historique.isEmpty)
        // Terminée de nouveau : une seule entrée, sous le même identifiant.
        b.terminer(a)
        #expect(b.historique.map(\.id) == [s.id])
    }

    @Test func refuseeQuandUneSessionVitDejaSurLAide() throws {
        var a = Aide.vierge()
        a.commun.titre = "ACR"
        let b = Bibliotheque.essai(a, categories: [])
        defer { b.effacerEssai() }
        let s = b.demarrer(a)
        b.terminer(a)
        let vive = b.demarrer(a)
        #expect(!b.peutRouvrir(b.historique[0]))
        #expect(!b.rouvrir(s.id))
        #expect(b.session(pour: a)?.id == vive.id)
        #expect(b.historique.map(\.id) == [s.id])
    }

    @Test func laLigneDuServeurNeRemetPasLaSessionRouverteDansLHistorique() throws {
        var a = Aide.vierge()
        a.commun.titre = "ACR"
        let b = Bibliotheque.essai(a, categories: [])
        defer { b.effacerEssai() }
        let s0 = b.demarrer(a)
        b.terminer(a)
        let s = b.historique[0]
        let ligne = Bibliotheque.ligneHistorique(s, proprietaire: "u", maintenant: 0)
        b.historiqueEnvoye([s.id: s.enregistreeLe.ms], tombes: [])
        #expect(b.rouvrir(s0.id))
        _ = b.historiqueRecu([ligne])
        #expect(b.historique.isEmpty)
        #expect(b.session(pour: a)?.estVive == true)
    }
}
