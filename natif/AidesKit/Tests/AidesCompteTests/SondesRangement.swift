import Foundation
import Testing
@testable import AidesModele
import AidesBibliotheque
@testable import AidesCompte
@Suite("Synchro · relecture du rangement (sondes)") @MainActor struct SondesRangement {
    // Premiere synchro interrompue apres premiereSynchro : l'utilisateur epingle, puis la synchro reprend.
    @Test func premierPassageInterrompu() async throws {
        let s = FauxServeur()
        s.tables["category_sets"] = ["personal:u1": ["scope_key": "personal:u1", "library_id": .null, "updated_at": "2026-12-01T10:00:00.000Z",
            "data": ["categories": [["id": "c9", "name": "Obstetrique", "color": "#aa3355"]], "pins": ["vraie1", "vraie2"], "colls": [["id": "k1", "name": "Garde", "ids": ["vraie1"]]], "prefs": ["theme": "dark"]]]]
        var x = Aide.vierge(); x.commun.titre = "Serveur"
        s.tables["cognitive_aids"]![x.id] = Synchro.ligne(.aide(x), proprietaire: "u1")
        let b = Bibliotheque(dossier: dossierNeuf()); let k = Compte(transport: s, coffre: CoffreMemoire())
        try await k.verifierCode("v@exemple.fr", "12345678"); let y = Synchronisation(compte: k, bibliotheque: b)
        b.premiereSynchro(serveurVide: false)          // le passage s'est arrete la (reseau coupe)
        let id = b.aides.first!.id
        b.ouvert(id)   // ouvrir une aide suffit
        await y.passer();
        let d = s.tables["category_sets"]!["personal:u1"]!["data"]

        #expect(d["pins"].tableau?.count == 2); #expect(d["prefs"]["theme"].chaine == "dark")
    }
    // Une bibliotheque rejointe : profil lu, son document de categories pas encore ; on ouvre une aide.
    @Test func bibliothequeRejointe() async throws {
        let b = Bibliotheque(dossier: dossierNeuf()); b.premiereSynchro(serveurVide: false)
        b.poserBibliotheques([BibliothequePartagee(id: "lib1", nom: "SMUR", role: .editeur)])
        b.ouvert(b.aides.first!.id)
        #expect((b.envoi.catsMaj["lib1"] ?? 0) == 0, "datee de maintenant : ecrasera les categories de l'equipe")
        #expect(b.envoi.catsSig["lib1"] == nil, "jamais reçu : il ne part que si le serveur répond un tableau vide")
    }
}
