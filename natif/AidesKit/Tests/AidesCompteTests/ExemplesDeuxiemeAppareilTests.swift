import Foundation
import Testing
@testable import AidesModele
@testable import AidesBibliotheque
@testable import AidesCompte

/// A2140 : les exemples d'un appareil neuf ne s'ajoutent pas à ceux du compte qu'il rejoint.
@MainActor @Suite("Synchro · exemples d'un second appareil") struct ExemplesDeuxiemeAppareilTests {
    private func appareil(_ s: FauxServeur) async throws -> (Bibliotheque, Synchronisation) {
        let b = Bibliotheque(dossier: dossierNeuf()), k = Compte(transport: s, coffre: CoffreMemoire())
        try await k.verifierCode("v@exemple.fr", "12345678")
        return (b, Synchronisation(compte: k, bibliotheque: b))
    }
    private func vives(_ b: Bibliotheque) -> Set<String> { Set(b.aides.filter { $0.commun.supprimeLe == nil }.map(\.id)) }

    @Test func troisAppareilsDeuxExemples() async throws {
        let s = FauxServeur()
        let (a, sa) = try await appareil(s); await sa.passer(); await sa.passer()
        #expect(vives(a).count == 2 && s.tables["cognitive_aids"]!.count == 2)
        for _ in 0..<2 {
            let (b, sb) = try await appareil(s); await sb.passer()
            #expect(vives(b) == vives(a), "dès le premier passage")
            await sb.passer()
            #expect(vives(b) == vives(a) && b.epingles == a.epingles)
        }
        await sa.passer()
        #expect(vives(a).count == 2 && s.tables["cognitive_aids"]!.count == 2)
    }

    @Test func compteSansExemples() async throws {
        let s = FauxServeur()
        var x = Aide.vierge(); x.commun.titre = "La mienne"; x.commun.categorie = "c9"
        s.tables["cognitive_aids"]![x.id] = Synchro.ligne(.aide(x), proprietaire: "u1")
        s.tables["category_sets"] = ["personal:u1": ["scope_key": "personal:u1", "library_id": .null, "updated_at": "2026-12-01T10:00:00.000Z",
            "data": ["categories": [["id": "c9", "name": "Obstetrique", "color": "#aa3355"]], "pins": [.string(x.id)], "colls": []]]]
        let (b, y) = try await appareil(s); await y.passer(); await y.passer()
        #expect(vives(b) == [x.id] && b.epingles == [x.id])
        #expect(b.categories.map(\.nom) == ["Obstetrique"])
        #expect(s.tables["category_sets"]!["personal:u1"]!["data"]["categories"].tableau?.count == 1)
    }

    /// Ce qui a servi ne disparaît jamais ; un exemple modifié est une aide de l'utilisateur, il part au compte.
    @Test func ceQuiAServiReste() async throws {
        let s = FauxServeur()
        var x = Aide.vierge(); x.commun.titre = "Serveur"
        s.tables["cognitive_aids"]![x.id] = Synchro.ligne(.aide(x), proprietaire: "u1")
        let (b, y) = try await appareil(s)
        let ids = b.aides.map(\.id)
        _ = b.demarrer(b.aide(ids[0])!)
        var m = b.aide(ids[1])!; m.commun.titre = "Modifié"; m.commun.modifieLe += 50; b.enregistrer(m)
        await y.passer(); await y.passer()
        #expect(vives(b) == [x.id, ids[0], ids[1]])
        #expect(s.tables["cognitive_aids"]![ids[1]] != nil && s.tables["cognitive_aids"]![ids[0]] == nil)
    }

    /// Un appareil qui a déjà les exemples en double (versions d'avant) se répare au passage suivant.
    @Test func doublonsDejaLaSeReparent() async throws {
        let s = FauxServeur()
        let (_, sa) = try await appareil(s); await sa.passer()
        let (b, sb) = try await appareil(s)
        b.premiereSynchro(serveurVide: false)
        b.poserCurseur("cognitive_aids", "2026-12-01T00:00:00.000Z")
        await sb.passer()
        #expect(vives(b) == Set(s.tables["cognitive_aids"]!.keys))
    }

    /// Une lecture qui n'est pas une liste (portail Wi-Fi), ou vide : rien ne s'efface.
    @Test func listeVideNeffaceRien() {
        let b = Bibliotheque(dossier: dossierNeuf()); b.premiereSynchro(serveurVide: true)
        b.retirerExemplesDIci(presents: ["autre"])
        #expect(b.aides.count == 2, "pas encore envoyés : ils doivent partir")
    }
}
