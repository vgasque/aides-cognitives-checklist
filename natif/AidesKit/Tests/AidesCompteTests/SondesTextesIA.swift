import Foundation
import Testing
import AidesModele
@testable import AidesBibliotheque
@testable import AidesCompte

/// Les textes de l'IA entre deux appareils : ce qui a été payé ne se perd pas.
@Suite("Synchro · textes de l'IA") @MainActor struct SondesTextesIA {
    func appareil(_ s: FauxServeur, _ d: URL) async throws -> (b: Bibliotheque, k: Compte, s: Synchronisation) {
        let b = Bibliotheque(dossier: d), k = Compte(transport: s, coffre: CoffreMemoire())
        try await k.verifierCode("v@exemple.fr", "12345678")
        return (b, k, Synchronisation(compte: k, bibliotheque: b))
    }

    /// L'app fermée pendant l'écriture, reprise et finie sur un autre appareil : rouvrir le premier ne remplace pas le texte par
    /// « interrompu ».
    @Test func rouvrirNEffacePasLeTexteFiniAilleurs() async throws {
        let s = FauxServeur(), d = dossierNeuf()
        let un = try await appareil(s, d), deux = try await appareil(s, dossierNeuf())
        await un.s.passer(); await deux.s.passer()
        let x = EcritureIA(etat: .ecrit, genre: .protocole, le: 1000, titre: "Choc")
        un.b.poserEcriture(x); un.b.ecritureIci(x.id, true)
        await un.s.releverTextes(); await deux.s.releverTextes()
        var y = try #require(deux.b.ecriture(x.id)); y.etat = .prete; y.texte = "# Choc\n\nRemplissage."
        try await Task.sleep(for: .milliseconds(20))
        deux.b.poserEcriture(y); await deux.s.releverTextes()
        try await Task.sleep(for: .milliseconds(20))
        let rouvert = try await appareil(s, d)
        #expect(rouvert.b.ecriture(x.id)?.code == "interrompu")
        await rouvert.s.releverTextes(); await deux.s.releverTextes()
        #expect(deux.b.ecriture(x.id)?.etat == .prete, "le texte fini a été remplacé")
        #expect(rouvert.b.ecriture(x.id)?.etat == .prete, "le texte fini n'est pas arrivé")
    }

    /// L'app seulement suspendue : à son réveil, l'envoi perdu finit en échec ; il ne remplace pas le texte fini ailleurs.
    @Test(arguments: [false, true]) func lEchecTardifNEffacePasLeTexteFiniAilleurs(_ repris: Bool) async throws {
        let s = FauxServeur()
        let un = try await appareil(s, dossierNeuf()), deux = try await appareil(s, dossierNeuf())
        let x = EcritureIA(etat: .ecrit, genre: .protocole, le: 1000, titre: "Choc")
        un.b.poserEcriture(x); un.b.ecritureIci(x.id, true)
        await un.s.releverTextes(); await deux.s.releverTextes()
        try await Task.sleep(for: .milliseconds(20))
        if repris { var y = try #require(deux.b.ecriture(x.id)); y.etat = .prete; y.texte = "# Choc\n\nRemplissage."; deux.b.poserEcriture(y); await deux.s.releverTextes() }
        try await Task.sleep(for: .milliseconds(20))
        await un.s.releverTextes()
        var z = try #require(un.b.ecriture(x.id)); z.etat = .echec; z.code = "reseau"; un.b.poserEcriture(z); un.b.ecritureIci(x.id, false)
        await un.s.releverTextes(); await deux.s.releverTextes()
        for b in [un.b, deux.b] { #expect(b.ecriture(x.id)?.etat == (repris ? .prete : .echec)) }
    }

    /// Personne ne l'a repris : « interrompu » arrive bien à l'autre appareil.
    @Test func interrompuSeDitAilleurs() async throws {
        let s = FauxServeur(), d = dossierNeuf()
        let un = try await appareil(s, d), deux = try await appareil(s, dossierNeuf())
        let x = EcritureIA(etat: .ecrit, genre: .protocole, le: 1000, titre: "Choc")
        un.b.poserEcriture(x); un.b.ecritureIci(x.id, true)
        await un.s.releverTextes(); await deux.s.releverTextes()
        let rouvert = try await appareil(s, d)
        await rouvert.s.releverTextes(); await deux.s.releverTextes()
        #expect(deux.b.ecriture(x.id)?.code == "interrompu")
    }

    /// Un autre compte se connecte pendant la relève : rien de son compte n'entre ici.
    @Test(arguments: ["user_state?select", "ia_textes?select=id,updated_at"]) func unAutreCompteArreteLaReleve(_ motif: String) async throws {
        let s = FauxServeur()
        let un = try await appareil(s, dossierNeuf()), deux = try await appareil(s, dossierNeuf())
        deux.b.poserEcriture(EcritureIA(etat: .echec, genre: .aide, le: 1, titre: "D'un autre"))
        deux.b.reglerIA { $0.poser(.normal) }
        await deux.s.passer()
        let k = un.k
        s.sous { s.apresMotif = motif; s.apresListe = { s.sous { s.apresListe = nil; s.uid = "u2" }; try? await k.verifierCode("w@exemple.fr", "12345678") } }
        if motif.hasPrefix("user") { #expect(await un.s.releverEtat() == false) } else { await un.s.releverTextes() }
        #expect(k.session?.utilisateur == "u2")
        #expect(!un.b.ia.active && un.b.ecritures.isEmpty, "entré du compte d'un autre")
    }
}
